//! Mocks and rewrites: rules that answer a request by themselves (Mock), change a request before
//! it is sent (RewriteRequest) or change a response before the app gets it (RewriteResponse).
//! They work without anyone watching, so there is no timeout race as with intercept.
//!
//! Matching is intercept's (`intercept::target_matches`) plus an optional query parameter. For
//! each action the first enabled rule that matches is applied, in this order in `proxy_request`:
//! rewrite the request, then intercept's hold (which sees the rewritten request), then Mock (the
//! server is not called), then rewrite the response.
//!
//! Safety:
//! - body files live in `<data dir>/mocks/<id>`; an id is 8 to 64 of `A-Z a-z 0-9 _ -`, so no
//!   rule, upload or path from the phone can name a file outside that folder;
//! - a file body is streamed from disk in 64 KB chunks, never read whole (at most 100 MB);
//! - find and replace buffers at most 16 MB of a body and decodes it to at most 64 MB; a bigger
//!   body, a streaming one (gRPC, server-sent events) or one in an unknown encoding is passed
//!   unchanged and the rule is recorded as skipped with the reason;
//! - edited headers and methods are checked like intercept's edits (no CR/LF/NUL), and headers
//!   that frame the message (Content-Length, Transfer-Encoding, Host, hop-by-hop) cannot be
//!   edited: the core sets the length itself;
//! - never applied to HttpSapsan's own traffic, to hosts on the bypass list (no decryption
//!   there), to WebSocket handshakes or to CONNECT.

use std::collections::{HashMap, HashSet};
use std::io::Read;
use std::path::{Path, PathBuf};
use std::pin::Pin;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Arc;
use std::task::{Context, Poll};
use std::time::{Duration, SystemTime};

use bytes::Bytes;
use http::request::Parts;
use http::{header, HeaderMap, HeaderName, HeaderValue, Method, Response, StatusCode, Uri};
use http_body::{Body, Frame, SizeHint};
use http_body_util::BodyExt;
use parking_lot::{Mutex, RwLock};
use serde_json::{json, Value};
use tokio::io::{AsyncRead, AsyncWriteExt, ReadBuf};

use crate::api::model::{
    Header, HeldRequest, MockAction, MockBody, MockBodyKind, MockFileRef, MockImportResult, MockOp, MockOpKind,
    MockReplace, MockRule, MockSettings, MockSkip, MockTrace, PathMatch, PathMatchKind, QueryMatch,
};
use crate::engine::{glob_match, ENGINE};
use crate::intercept::{boxed, buffer_body, held_body, strip_for_h2, target_covers, target_matches, valid_headers, Buffered, ChainBody, MatchInput};
use crate::store::{now_ms, FlowStore, Part};
use crate::tee::{empty, full, BoxError, ProxyBody, TeeBody};

/// Largest inline body.
pub const INLINE_MAX: usize = 1024 * 1024;
/// All inline bodies together: the rules as JSON (base64 for binary bodies) must still fit in
/// one web request (48 MB), so the web can save a change.
pub const INLINE_TOTAL_MAX: usize = 24 * 1024 * 1024;
/// Largest body file.
pub const FILE_MAX: u64 = 100 * 1024 * 1024;
/// Largest body find and replace reads (before decoding).
pub const EDIT_MAX: usize = 16 * 1024 * 1024;
/// Largest decoded body find and replace works on, and its largest result.
pub const DECODED_MAX: usize = 64 * 1024 * 1024;
pub const DELAY_MAX_MS: u32 = 60_000;
pub const MAX_RULES: usize = 200;
pub const MAX_REPLACEMENTS: usize = 50;
/// Longest find text and longest replacement.
pub const REPLACE_TEXT_MAX: usize = 64 * 1024;
pub const NAME_MAX: usize = 200;
/// All body files together.
pub const DIR_MAX: u64 = 1024 * 1024 * 1024;
/// Chunk of a file body.
pub const CHUNK: usize = 64 * 1024;
/// A file nobody's rule refers to is deleted once it is this old (an upload or a picked file
/// whose rule was never saved).
const ORPHAN_AGE: Duration = Duration::from_secs(60 * 60);
/// What of a replaced request body is kept to show as the original.
const TRACE_BODY_MAX: usize = 1024 * 1024;
const REQUEST_BODY_BUDGET: Duration = Duration::from_secs(10);
const TRACE_BODY_BUDGET: Duration = Duration::from_secs(5);
const RESPONSE_BODY_BUDGET: Duration = Duration::from_secs(30);
/// How long a body nobody needs is read to the end, so the connection stays usable.
const DRAIN_BUDGET: Duration = Duration::from_secs(60);
/// What of a server's body nobody needs is still read, and for how long, to keep the connection.
const UPSTREAM_DRAIN_MAX: usize = 64 * 1024;
const UPSTREAM_DRAIN_BUDGET: Duration = Duration::from_secs(1);
/// A web upload that sends nothing for this long is dropped.
const UPLOAD_IDLE: Duration = Duration::from_secs(30);
const REGEX_SIZE_LIMIT: usize = 1024 * 1024;
const OWN_PACKAGE: &str = "io.github.flesh91.httpsapsan";
/// HttpSapsan itself, of either build: the one for Google Play has a suffix.
pub fn is_own_package(package: &str) -> bool {
    package.strip_prefix(OWN_PACKAGE).is_some_and(|rest| rest.is_empty() || rest == ".play")
}
pub const FILES_DIR: &str = "mocks";
const RULES_FILE: &str = "mocks.json";
const PART_PREFIX: &str = ".part-";
pub const MARKER_VALUE: &str = "mock";
pub const FORMAT_VERSION: u64 = 1;

// ---------------------------------------------------------------- compiled rules

struct COp {
    kind: MockOpKind,
    name: HeaderName,
    value: HeaderValue,
}

struct CReplace {
    re: regex::bytes::Regex,
    rep: Vec<u8>,
    expand: bool,
}

enum CBody {
    Keep,
    Inline(Bytes),
    File(MockFileRef),
    Replace(Vec<CReplace>),
}

pub(crate) struct CRule {
    rule: MockRule,
    status: Option<StatusCode>,
    headers: Vec<(HeaderName, HeaderValue)>,
    ops: Vec<COp>,
    method: Option<Method>,
    body: CBody,
}

#[derive(Default)]
pub(crate) struct Compiled {
    enabled: bool,
    rules: Vec<CRule>,
}

impl Compiled {
    fn active(&self) -> bool {
        self.enabled && self.rules.iter().any(|r| r.rule.enabled)
    }

    fn find(&self, action: MockAction, m: &MatchInput) -> Option<&CRule> {
        self.rules.iter().find(|r| r.rule.enabled && r.rule.action == action && rule_matches(&r.rule, m))
    }
}

pub fn rule_matches(r: &MockRule, m: &MatchInput) -> bool {
    target_matches(&r.apps, &r.hosts, r.path.as_ref(), &r.methods, r.https_only, m) && query_matches(r.query.as_ref(), m.path)
}

/// The enabled rule that keeps the enabled rule at `i` from ever applying: the first of the same
/// action before it that covers it, or, for a response rewrite, a Mock anywhere in the list (the
/// server is not called then, so there is no response to rewrite). None for a rule that is off.
fn shadowed_by(rules: &[MockRule], i: usize) -> Option<u32> {
    let r = &rules[i];
    if !r.enabled {
        return None;
    }
    let covering = |o: &&MockRule| o.enabled && rule_covers(o, r);
    rules[..i].iter().filter(|o| o.action == r.action).find(covering).or_else(|| {
        let mocks = rules.iter().filter(|o| r.action == MockAction::RewriteResponse && o.action == MockAction::Mock);
        mocks.into_iter().find(covering)
    }).map(|o| o.id)
}

/// Whether `a` matches every request `b` matches. When it cannot tell, it says no: a rule that
/// applies to a part of the requests is not called useless.
fn rule_covers(a: &MockRule, b: &MockRule) -> bool {
    target_covers((&a.apps, &a.hosts, a.path.as_ref(), &a.methods, a.https_only), (&b.apps, &b.hosts, b.path.as_ref(), &b.methods, b.https_only))
        && match (&a.query, &b.query) {
            (None, _) => true,
            (Some(_), None) => false,
            (Some(x), Some(y)) => {
                x.name == y.name && x.value.as_deref().is_none_or(|v| glob_match(v, y.value.as_deref().unwrap_or("*")))
            }
        }
}

fn query_matches(q: Option<&QueryMatch>, path: &str) -> bool {
    let Some(q) = q else { return true };
    let Some((_, query)) = path.split_once('?') else { return false };
    query.split('&').filter(|kv| !kv.is_empty()).any(|kv| {
        let (k, v) = kv.split_once('=').unwrap_or((kv, ""));
        percent_decode(k) == q.name && q.value.as_deref().is_none_or(|want| glob_match(want, &percent_decode(v)))
    })
}

/// %XX and + decoding; invalid escapes stay as they are.
pub fn percent_decode(s: &str) -> String {
    String::from_utf8_lossy(&percent_decode_bytes(s)).into_owned()
}

pub fn percent_decode_bytes(s: &str) -> Vec<u8> {
    let b = s.as_bytes();
    let mut out = Vec::with_capacity(b.len());
    let mut i = 0;
    while i < b.len() {
        match b[i] {
            b'+' => out.push(b' '),
            b'%' if i + 2 < b.len() => match u8::from_str_radix(std::str::from_utf8(&b[i + 1..i + 3]).unwrap_or("zz"), 16) {
                Ok(v) => {
                    out.push(v);
                    i += 2;
                }
                Err(_) => out.push(b'%'),
            },
            c => out.push(c),
        }
        i += 1;
    }
    out
}

/// Escapes all but what a query name or value can carry as given: letters, digits,
/// `- . _ ~ ! $ ' ( ) * , ; : @ / ?` and `%` followed by two hex digits (escapes already there
/// stay). `&`, `=`, `+`, `#`, spaces, quotes, `< > [ ] { } | \ ^ ``, controls and non-ASCII are
/// escaped, so the URL always parses.
fn query_escape(s: &str) -> String {
    let b = s.as_bytes();
    let mut out = String::with_capacity(b.len());
    for (i, &c) in b.iter().enumerate() {
        let keep = match c {
            b'%' => b.len() > i + 2 && b[i + 1].is_ascii_hexdigit() && b[i + 2].is_ascii_hexdigit(),
            c if c.is_ascii_alphanumeric() => true,
            b'-' | b'.' | b'_' | b'~' | b'!' | b'$' | b'\'' | b'(' | b')' | b'*' | b',' | b';' | b':' | b'@' | b'/' | b'?' => true,
            _ => false,
        };
        if keep {
            out.push(c as char);
        } else {
            out.push_str(&format!("%{c:02X}"));
        }
    }
    out
}

/// A byte a new path can carry as given: letters, digits, `- . _ ~ ! $ & ' ( ) * + , ; = : @ /`
/// and `%` (escapes are the rule author's).
fn path_byte_ok(c: u8) -> bool {
    c.is_ascii_alphanumeric() || b"-._~!$&'()*+,;=:@/%".contains(&c)
}

/// Applies query changes; names are compared after decoding. Pairs not named stay as they were.
fn apply_query_ops(query: Option<&str>, ops: &[MockOp]) -> Option<String> {
    if ops.is_empty() {
        return query.map(str::to_owned);
    }
    let mut pairs: Vec<String> = query.unwrap_or("").split('&').filter(|p| !p.is_empty()).map(str::to_owned).collect();
    let name_of = |p: &str| percent_decode(p.split_once('=').map(|(k, _)| k).unwrap_or(p));
    for op in ops {
        let pair = format!("{}={}", query_escape(&op.name), query_escape(&op.value));
        match op.kind {
            MockOpKind::Set => match pairs.iter().position(|p| name_of(p) == op.name) {
                Some(at) => {
                    pairs[at] = pair;
                    let mut i = at + 1;
                    while i < pairs.len() {
                        if name_of(&pairs[i]) == op.name {
                            pairs.remove(i);
                        } else {
                            i += 1;
                        }
                    }
                }
                None => pairs.push(pair),
            },
            MockOpKind::Add => pairs.push(pair),
            MockOpKind::Remove => pairs.retain(|p| name_of(p) != op.name),
        }
    }
    (!pairs.is_empty()).then(|| pairs.join("&"))
}

fn apply_ops(h: &mut HeaderMap, ops: &[COp]) {
    for op in ops {
        match op.kind {
            MockOpKind::Set => {
                h.remove(&op.name);
                h.insert(op.name.clone(), op.value.clone());
            }
            MockOpKind::Add => {
                h.append(op.name.clone(), op.value.clone());
            }
            MockOpKind::Remove => {
                h.remove(&op.name);
            }
        }
    }
}

/// Headers a request rule cannot change: they frame the message or name the server.
fn request_header_locked(n: &str) -> bool {
    matches!(n, "host" | "content-length" | "transfer-encoding" | "connection" | "keep-alive" | "proxy-connection" | "upgrade" | "te" | "trailer")
}

/// Headers a response rule cannot change; the length comes from the body.
fn response_header_locked(n: &str) -> bool {
    matches!(n, "content-length" | "transfer-encoding" | "connection" | "keep-alive" | "proxy-connection" | "upgrade" | "trailer")
}

pub fn valid_file_id(id: &str) -> bool {
    (8..=64).contains(&id.len()) && id.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-')
}

fn new_file_id() -> String {
    use rand::Rng;
    let mut rng = rand::thread_rng();
    format!("m{}", (0..32).map(|_| format!("{:x}", rng.gen_range(0..16u8))).collect::<String>())
}

/// A Content-Type for a file by its name, when it has none of its own.
pub fn guess_mime(name: &str) -> Option<String> {
    let ext = name.rsplit_once('.')?.1.to_ascii_lowercase();
    Some(
        match ext.as_str() {
            "json" => "application/json",
            "xml" => "application/xml",
            "html" | "htm" => "text/html",
            "txt" | "log" => "text/plain",
            "csv" => "text/csv",
            "js" | "mjs" => "text/javascript",
            "css" => "text/css",
            "png" => "image/png",
            "jpg" | "jpeg" => "image/jpeg",
            "gif" => "image/gif",
            "webp" => "image/webp",
            "svg" => "image/svg+xml",
            "ico" => "image/x-icon",
            "mp4" => "video/mp4",
            "webm" => "video/webm",
            "mp3" => "audio/mpeg",
            "pdf" => "application/pdf",
            "zip" => "application/zip",
            "apk" => "application/vnd.android.package-archive",
            "pb" | "bin" => "application/octet-stream",
            "wasm" => "application/wasm",
            _ => return None,
        }
        .to_string(),
    )
}

/// A MIME type as given, if it can be a header value: `type/subtype` and parameters, no line
/// breaks.
fn clean_mime(m: Option<String>) -> Option<String> {
    let m = m?.trim().to_string();
    (!m.is_empty() && m.len() <= 200 && m.contains('/') && HeaderValue::from_str(&m).is_ok() && !m.bytes().any(|b| b.is_ascii_control()))
        .then_some(m)
}

/// A display name: the last part of a path, without control characters, at most 200 characters.
fn clean_name(n: &str) -> String {
    let n = n.rsplit(['/', '\\']).next().unwrap_or("").trim();
    let n: String = n.chars().filter(|c| !c.is_control()).take(NAME_MAX).collect();
    if n.is_empty() {
        "body".into()
    } else {
        n
    }
}

// ---------------------------------------------------------------- decoding and replacing

fn read_limited(r: impl Read, max: usize) -> Option<Vec<u8>> {
    let mut out = Vec::new();
    r.take(max as u64 + 1).read_to_end(&mut out).ok()?;
    (out.len() <= max).then_some(out)
}

/// Removes Content-Encoding layers (gzip, deflate, br, zstd), the result at most `max` bytes.
/// None for an unknown encoding, a broken body or a bigger result.
pub fn decode_limited(data: &[u8], encoding: Option<&str>, max: usize) -> Option<Vec<u8>> {
    let Some(encoding) = encoding else {
        return (data.len() <= max).then(|| data.to_vec());
    };
    let mut cur = data.to_vec();
    for layer in encoding.split(',').map(|e| e.trim().to_ascii_lowercase()).rev() {
        cur = match layer.as_str() {
            "" | "identity" => cur,
            "gzip" | "x-gzip" => read_limited(flate2::read::MultiGzDecoder::new(&cur[..]), max)?,
            "deflate" => read_limited(flate2::read::ZlibDecoder::new(&cur[..]), max)
                .or_else(|| read_limited(flate2::read::DeflateDecoder::new(&cur[..]), max))?,
            "br" => read_limited(brotli::Decompressor::new(&cur[..], 64 * 1024), max)?,
            "zstd" => read_limited(zstd::stream::read::Decoder::new(&cur[..]).ok()?, max)?,
            _ => return None,
        };
    }
    (cur.len() <= max).then_some(cur)
}

/// The Content-Type of a body file: what it was given, else by its name. Text that says no charset
/// and is UTF-8 (by its first 64 KB) says so: a browser would read it in the wrong one.
fn file_type(path: &Path, name: &str, mime: Option<String>) -> Option<String> {
    use std::io::Read;
    let m = clean_mime(mime).or_else(|| guess_mime(name))?;
    if !m.to_ascii_lowercase().starts_with("text/") || m.contains(';') {
        return Some(m);
    }
    let mut head = Vec::new();
    let read = std::fs::File::open(path).and_then(|f| f.take(64 * 1024).read_to_end(&mut head));
    let utf8 = match std::str::from_utf8(&head) {
        Ok(_) => true,
        // Only a character cut at the end of the sample.
        Err(e) => e.error_len().is_none() && head.len() == 64 * 1024,
    };
    Some(if read.is_ok() && utf8 { format!("{m}; charset=utf-8") } else { m })
}

/// A Content-Type for a text typed into a rule that names none: JSON clients want to see JSON, and
/// a browser reads text without a charset in the wrong one. None for what is not text.
fn guess_text_mime(b: &[u8]) -> Option<String> {
    let s = std::str::from_utf8(b).ok()?.trim_start_matches('\u{feff}').trim();
    if s.is_empty() {
        return None;
    }
    let starts = |p: &str| s.get(..p.len()).is_some_and(|h| h.eq_ignore_ascii_case(p));
    Some(
        if s.starts_with(['{', '[']) && serde_json::from_str::<serde_json::Value>(s).is_ok() {
            "application/json"
        } else if starts("<!doctype html") || starts("<html") {
            "text/html; charset=utf-8"
        } else if starts("<?xml") {
            "application/xml"
        } else {
            "text/plain; charset=utf-8"
        }
        .to_string(),
    )
}

/// The replacement text of a regular expression as people write it, in the form [regex] expands.
/// There `$1st` is a group named "1st" and an unknown group is an empty text, so "$1st" and "$5.00"
/// would lose characters. Here `$1` takes only its digits, and a `$` that names no group of the
/// pattern stays a `$`.
fn group_refs(re: &regex::bytes::Regex, rep: &str) -> Vec<u8> {
    let named = |n: &str| re.capture_names().flatten().any(|x| x == n);
    let numbered = |n: &str| n.parse::<usize>().is_ok_and(|n| n < re.captures_len());
    let mut out = String::with_capacity(rep.len() + 8);
    let mut rest = rep;
    while let Some(i) = rest.find('$') {
        out.push_str(&rest[..i]);
        rest = &rest[i + 1..];
        if let Some(r) = rest.strip_prefix('$') {
            out.push_str("$$");
            rest = r;
            continue;
        }
        if let Some((name, r)) = rest.strip_prefix('{').and_then(|r| r.split_once('}')) {
            if named(name) || numbered(name) {
                out.push_str(&format!("${{{name}}}"));
                rest = r;
                continue;
            }
        }
        let word = &rest[..rest.find(|c: char| !c.is_ascii_alphanumeric() && c != '_').unwrap_or(rest.len())];
        let digits = word.bytes().take_while(u8::is_ascii_digit).count();
        // The longest number that is a group: "$10" with one group is "$1" and a "0".
        let n = if named(word) { word.len() } else { (1..=digits).rev().find(|n| numbered(&word[..*n])).unwrap_or(0) };
        if n == 0 {
            out.push_str("$$");
        } else {
            out.push_str(&format!("${{{}}}", &rest[..n]));
            rest = &rest[n..];
        }
    }
    out.push_str(rest);
    out.into_bytes()
}

/// The result and whether anything was replaced; None when it grows past [DECODED_MAX]. The
/// result is built match by match and given up as soon as it passes the limit, so a pattern that
/// matches everywhere (`x*` matches between every two bytes) with a long replacement never gets
/// to allocate more than about the limit.
fn replace_all(data: Vec<u8>, reps: &[CReplace]) -> Option<(Vec<u8>, bool)> {
    let mut cur = data;
    let mut changed = false;
    for r in reps {
        let mut out: Vec<u8> = Vec::new();
        let mut last = 0;
        let mut found = false;
        if r.expand {
            for caps in r.re.captures_iter(&cur) {
                let m = caps.get(0).expect("group 0 is the match");
                if !found {
                    found = true;
                    out.reserve(cur.len().min(DECODED_MAX));
                }
                out.extend_from_slice(&cur[last..m.start()]);
                caps.expand(&r.rep, &mut out);
                last = m.end();
                if out.len() > DECODED_MAX {
                    return None;
                }
            }
        } else {
            for m in r.re.find_iter(&cur) {
                if !found {
                    found = true;
                    out.reserve(cur.len().min(DECODED_MAX));
                }
                if out.len() + (m.start() - last) + r.rep.len() > DECODED_MAX {
                    return None;
                }
                out.extend_from_slice(&cur[last..m.start()]);
                out.extend_from_slice(&r.rep);
                last = m.end();
            }
        }
        if !found {
            continue;
        }
        if out.len() + (cur.len() - last) > DECODED_MAX {
            return None;
        }
        out.extend_from_slice(&cur[last..]);
        changed |= out != cur;
        cur = out;
    }
    Some((cur, changed))
}

fn encoding_of(h: &HeaderMap) -> Option<String> {
    let v: Vec<&str> = h.get_all(header::CONTENT_ENCODING).iter().filter_map(|v| v.to_str().ok()).collect();
    (!v.is_empty()).then(|| v.join(","))
}

/// A body read as it comes, not as a whole: gRPC and server-sent events.
fn streaming(h: &HeaderMap) -> bool {
    let has = |name: header::HeaderName, what: &str| {
        h.get_all(name).iter().any(|v| v.to_str().is_ok_and(|s| s.to_ascii_lowercase().contains(what)))
    };
    has(header::CONTENT_TYPE, "application/grpc") || has(header::CONTENT_TYPE, "text/event-stream") || has(header::ACCEPT, "text/event-stream")
}

// ---------------------------------------------------------------- file body

/// A file read in [CHUNK]s as the peer takes them: never in memory whole.
pub(crate) struct FileBody {
    file: tokio::fs::File,
    remaining: u64,
    buf: Box<[u8]>,
}

impl FileBody {
    pub(crate) async fn open(path: &Path) -> std::io::Result<(FileBody, u64)> {
        let file = tokio::fs::File::open(path).await?;
        let meta = file.metadata().await?;
        if !meta.is_file() {
            return Err(std::io::Error::new(std::io::ErrorKind::InvalidInput, "not a file"));
        }
        if meta.len() > FILE_MAX {
            return Err(std::io::Error::new(std::io::ErrorKind::InvalidData, "the file is larger than 100 MB"));
        }
        Ok((FileBody { file, remaining: meta.len(), buf: vec![0u8; CHUNK].into_boxed_slice() }, meta.len()))
    }
}

impl Body for FileBody {
    type Data = Bytes;
    type Error = std::io::Error;

    fn poll_frame(mut self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<Option<Result<Frame<Bytes>, std::io::Error>>> {
        let this = &mut *self;
        if this.remaining == 0 {
            return Poll::Ready(None);
        }
        let want = this.remaining.min(CHUNK as u64) as usize;
        let mut rb = ReadBuf::new(&mut this.buf[..want]);
        match Pin::new(&mut this.file).poll_read(cx, &mut rb) {
            Poll::Pending => Poll::Pending,
            Poll::Ready(Err(e)) => Poll::Ready(Some(Err(e))),
            Poll::Ready(Ok(())) => {
                let n = rb.filled().len();
                if n == 0 {
                    return Poll::Ready(Some(Err(std::io::Error::new(std::io::ErrorKind::UnexpectedEof, "the file got shorter"))));
                }
                this.remaining -= n as u64;
                Poll::Ready(Some(Ok(Frame::data(Bytes::copy_from_slice(rb.filled())))))
            }
        }
    }

    fn is_end_stream(&self) -> bool {
        self.remaining == 0
    }

    fn size_hint(&self) -> SizeHint {
        SizeHint::with_exact(self.remaining)
    }
}

/// Reads a body nobody needs to its end (within [DRAIN_BUDGET]) in the background: the app's
/// request body, so its connection stays usable.
fn drain<B>(body: B)
where
    B: Body<Data = Bytes> + Send + Unpin + 'static,
{
    tokio::spawn(async move {
        let mut body = body;
        let _ = tokio::time::timeout(DRAIN_BUDGET, async {
            while let Some(Ok(_)) = body.frame().await {}
        })
        .await;
    });
}

/// A server's body nobody needs: read to its end only when that is a little ([UPSTREAM_DRAIN_MAX]
/// within [UPSTREAM_DRAIN_BUDGET]), so the keep-alive connection can be used again; otherwise it is
/// dropped, the connection closes and the next request opens a new one instead of waiting for a
/// big or endless body to be read for nothing.
fn discard_upstream<B>(body: B)
where
    B: Body<Data = Bytes> + Send + Unpin + 'static,
{
    if body.is_end_stream() || body.size_hint().lower() > UPSTREAM_DRAIN_MAX as u64 {
        return;
    }
    tokio::spawn(async move {
        let mut body = body;
        let mut read = 0usize;
        let _ = tokio::time::timeout(UPSTREAM_DRAIN_BUDGET, async {
            while let Some(Ok(f)) = body.frame().await {
                read += f.data_ref().map_or(0, |d| d.len());
                if read > UPSTREAM_DRAIN_MAX {
                    break;
                }
            }
        })
        .await;
    });
}

// ---------------------------------------------------------------- applying, per flow

/// The request at the mock points, as `proxy_request` knows it.
pub(crate) struct MockCtx<'a> {
    pub flow_id: i64,
    pub app: Option<&'a str>,
    /// Without brackets around IPv6 and without the port.
    pub host: &'a str,
    pub port: u16,
    pub tls: bool,
    pub h2: bool,
    /// `scheme://authority`
    pub origin: &'a str,
}

impl MockCtx<'_> {
    fn input<'p>(&'p self, parts: &'p Parts) -> MatchInput<'p> {
        MatchInput {
            app: self.app,
            host: self.host,
            port: self.port,
            method: parts.method.as_str(),
            path: parts.uri.path_and_query().map(|p| p.as_str()).unwrap_or("/"),
            tls: self.tls,
        }
    }
}

/// What the rules did to one flow, saved to the store as it goes.
#[derive(Default)]
pub(crate) struct FlowMock {
    trace: MockTrace,
    delay_ms: u32,
}

impl FlowMock {
    fn applied(&mut self, rule: &CRule) {
        self.delay_ms = self.delay_ms.max(rule.rule.delay_ms);
        self.trace.delay_ms = self.delay_ms as i64;
        ENGINE.mocks.hit(rule.rule.id);
    }

    fn skip(&mut self, rule: &CRule, reason: &str) {
        self.trace.skipped.push(MockSkip { rule_id: rule.rule.id, reason: reason.to_string() });
    }

    fn save(&self, flow_id: i64) {
        let m = &self.trace.mark;
        let mark = (m.request_rule.is_some() || m.mock_rule.is_some() || m.response_rule.is_some()).then(|| m.clone());
        let trace = self.trace.clone();
        store().update(flow_id, |r| {
            r.detail.summary.mock = mark;
            r.detail.mock_trace = Some(trace);
        });
    }

    /// The delay of the rules applied so far, before the response goes to the app.
    pub(crate) async fn delay(&self) {
        if self.delay_ms > 0 {
            tokio::time::sleep(Duration::from_millis(self.delay_ms as u64)).await;
        }
    }
}

fn store() -> Arc<FlowStore> {
    ENGINE.store.clone()
}

fn tee_request(b: ProxyBody, flow_id: i64) -> ProxyBody {
    boxed(TeeBody::new(b, store(), flow_id, Part::Request))
}

fn tee_response(b: ProxyBody, flow_id: i64) -> ProxyBody {
    boxed(TeeBody::new(b, store(), flow_id, Part::Response))
}

fn skip_reason(r: &str) -> &'static str {
    if r == "body_too_large" {
        "body_too_large"
    } else {
        "body_slow"
    }
}

/// The first enabled rule of `action` that matches the request in `parts`.
pub(crate) fn find<'c>(c: &'c Compiled, action: MockAction, cx: &MockCtx<'_>, parts: &Parts) -> Option<&'c CRule> {
    c.find(action, &cx.input(parts))
}

/// Up to [TRACE_BODY_MAX] of a body that is replaced, to show as the original; the rest is read
/// and dropped in the background. The flag says whether it was cut.
async fn take_for_trace<B>(body: B) -> (Bytes, bool)
where
    B: Body<Data = Bytes> + Send + Sync + Unpin + 'static,
    B::Error: std::fmt::Display,
{
    let unbounded = body.size_hint().exact().is_none();
    match buffer_body(body, TRACE_BODY_MAX, TRACE_BODY_BUDGET, unbounded).await {
        Buffered::Complete(d, _) => (d, false),
        Buffered::Partial(prefix, rest, _) => {
            drain(rest);
            (prefix, true)
        }
        Buffered::Failed(_) => (Bytes::new(), true),
    }
}

enum NewBody {
    Bytes(Bytes, Option<HeaderMap>),
    File(FileBody, u64),
}

/// The first mock point: a RewriteRequest rule that matches changes the request. Returns the body
/// to send (recorded in the store), and the new URL when it changed; Err when the app's body
/// failed (the flow is failed, nothing is sent).
pub(crate) async fn rewrite_request<B>(c: &Compiled, cx: &MockCtx<'_>, parts: &mut Parts, body: B, fm: &mut FlowMock) -> Result<(ProxyBody, Option<String>), ()>
where
    B: Body<Data = Bytes> + Send + Sync + Unpin + 'static,
    B::Error: Into<BoxError> + std::fmt::Display,
{
    let id = cx.flow_id;
    let Some(rule) = find(c, MockAction::RewriteRequest, cx, parts) else {
        return Ok((tee_request(boxed(body), id), None));
    };
    let st = store();
    let pq = parts.uri.path_and_query().map(|p| p.as_str().to_string()).unwrap_or_else(|| "/".into());
    let mut original = HeldRequest {
        method: parts.method.to_string(),
        url: format!("{}{pq}", cx.origin),
        headers: FlowStore::summary_headers(&parts.headers),
        body: Vec::new(),
    };
    // The new URL first: one that does not parse skips the rule whole, before the body is
    // touched, so the flow never shows a URL the server did not get.
    let new_pq = if rule.rule.new_path.is_none() && rule.rule.query_ops.is_empty() {
        pq.clone()
    } else {
        let (path, query) = match pq.split_once('?') {
            Some((p, q)) => (p.to_string(), Some(q)),
            None => (pq.clone(), None),
        };
        let path = rule.rule.new_path.clone().unwrap_or(path);
        match apply_query_ops(query, &rule.rule.query_ops) {
            Some(q) => format!("{path}?{q}"),
            None => path,
        }
    };
    let mut new_uri = None;
    if new_pq != pq {
        let url = format!("{}{new_pq}", cx.origin);
        let target = if cx.h2 { url.as_str() } else { new_pq.as_str() };
        match target.parse::<Uri>() {
            Ok(uri) => new_uri = Some((uri, url)),
            Err(_) => {
                fm.skip(rule, "bad_url");
                fm.save(id);
                return Ok((tee_request(boxed(body), id), None));
            }
        }
    }
    let body_edit = !matches!(rule.body, CBody::Keep);
    if body_edit && streaming(&parts.headers) {
        fm.skip(rule, "streaming");
        fm.save(id);
        return Ok((tee_request(boxed(body), id), None));
    }

    // The body first: a rule whose body cannot be read or changed is skipped whole.
    let mut drop_encoding = false;
    let (new_body, keep): (Option<NewBody>, Option<B>) = match &rule.body {
        CBody::Keep => (None, Some(body)),
        CBody::Inline(b) => {
            let (orig, _) = take_for_trace(body).await;
            original.body = orig.to_vec();
            drop_encoding = true;
            (Some(NewBody::Bytes(b.clone(), None)), None)
        }
        CBody::File(f) => match ENGINE.mocks.open_file(f).await {
            Ok((fb, len)) => {
                let (orig, _) = take_for_trace(body).await;
                original.body = orig.to_vec();
                drop_encoding = true;
                (Some(NewBody::File(fb, len)), None)
            }
            Err(_) => {
                fm.skip(rule, "file_missing");
                fm.save(id);
                return Ok((tee_request(boxed(body), id), None));
            }
        },
        CBody::Replace(reps) => {
            let hint = body.size_hint();
            if hint.lower() > EDIT_MAX as u64 {
                fm.skip(rule, "body_too_large");
                fm.save(id);
                return Ok((tee_request(boxed(body), id), None));
            }
            match buffer_body(body, EDIT_MAX, REQUEST_BODY_BUDGET, hint.exact().is_none()).await {
                Buffered::Complete(d, t) => {
                    let enc = encoding_of(&parts.headers);
                    let Some(decoded) = decode_limited(&d, enc.as_deref(), DECODED_MAX) else {
                        fm.skip(rule, "undecodable");
                        fm.save(id);
                        return Ok((tee_request(held_body(d, t), id), None));
                    };
                    let Some((out, _)) = replace_all(decoded, reps) else {
                        fm.skip(rule, "body_too_large");
                        fm.save(id);
                        return Ok((tee_request(held_body(d, t), id), None));
                    };
                    original.body = d.to_vec();
                    drop_encoding = enc.is_some();
                    (Some(NewBody::Bytes(Bytes::from(out), t)), None)
                }
                Buffered::Partial(prefix, rest, reason) => {
                    fm.skip(rule, skip_reason(reason));
                    fm.save(id);
                    return Ok((tee_request(boxed(ChainBody { prefix: Some(prefix), rest }), id), None));
                }
                Buffered::Failed(e) => {
                    fm.skip(rule, "client_body");
                    fm.save(id);
                    st.fail(id, format!("Client body: {e}"));
                    return Err(());
                }
            }
        }
    };

    if let Some(m) = &rule.method {
        parts.method = m.clone();
    }
    let mut new_url = None;
    if let Some((uri, url)) = new_uri {
        parts.uri = uri;
        new_url = Some(url);
    }
    apply_ops(&mut parts.headers, &rule.ops);
    let request_body_changed = new_body.is_some();
    let out = match new_body {
        None => tee_request(boxed(keep.expect("the body is kept")), id),
        Some(nb) => {
            parts.headers.remove(header::TRANSFER_ENCODING);
            parts.headers.remove(header::EXPECT);
            if drop_encoding {
                parts.headers.remove(header::CONTENT_ENCODING);
            }
            match nb {
                NewBody::Bytes(b, t) => {
                    parts.headers.insert(header::CONTENT_LENGTH, HeaderValue::from(b.len()));
                    st.replace_request_body(id, &b);
                    // Trailers go with HTTP/2 only: an HTTP/1.1 body now has a length.
                    held_body(b, if cx.h2 { t } else { None })
                }
                NewBody::File(fb, len) => {
                    parts.headers.insert(header::CONTENT_LENGTH, HeaderValue::from(len));
                    st.replace_request_body(id, &[]);
                    tee_request(boxed(fb), id)
                }
            }
        }
    };
    if cx.h2 {
        strip_for_h2(&mut parts.headers);
    }
    let headers = FlowStore::summary_headers(&parts.headers);
    let method = parts.method.to_string();
    let url = new_url.clone();
    st.update(id, |r| {
        r.detail.summary.method = method;
        r.detail.summary.path = new_pq;
        if let Some(u) = url {
            r.detail.url = u;
        }
        r.detail.request_headers = headers;
    });
    fm.trace.mark.request_rule = Some(rule.rule.id);
    fm.trace.original_request = Some(original);
    fm.trace.request_body_changed = request_body_changed;
    fm.applied(rule);
    fm.save(id);
    Ok((out, new_url))
}

fn body_forbidden(status: StatusCode) -> bool {
    status.is_informational() || status == StatusCode::NO_CONTENT || status == StatusCode::NOT_MODIFIED
}

fn record_response(flow_id: i64, status: StatusCode, headers: &HeaderMap) {
    let content_type = headers.get(header::CONTENT_TYPE).and_then(|v| v.to_str().ok()).map(str::to_owned);
    let hs = FlowStore::summary_headers(headers);
    store().update(flow_id, |r| {
        r.detail.summary.status = Some(status.as_u16() as i32);
        r.detail.summary.content_type = content_type;
        r.detail.response_reason = status.canonical_reason().map(str::to_owned);
        r.detail.response_headers = hs;
    });
}

/// The second mock point: answers with the rule's response; nothing goes to the server. The
/// app's body is read to its end in the background (and recorded).
pub(crate) async fn serve_mock(rule: &CRule, cx: &MockCtx<'_>, request_body: ProxyBody, fm: &mut FlowMock) -> Response<ProxyBody> {
    let id = cx.flow_id;
    drain(request_body);
    let status = rule.status.unwrap_or(StatusCode::OK);
    let (body, len, body_mime) = match &rule.body {
        CBody::Inline(b) => (full(b.clone()), b.len() as u64, guess_text_mime(b)),
        CBody::Keep | CBody::Replace(_) => (empty(), 0, None),
        CBody::File(f) => match ENGINE.mocks.open_file(f).await {
            Ok((fb, len)) => (boxed(fb), len, f.mime.clone().or_else(|| guess_mime(&f.name))),
            Err(_) => {
                fm.skip(rule, "file_missing");
                fm.save(id);
                let text = format!("HttpSapsan: the body file of mock rule {} is missing\n", rule.rule.id);
                let mut r = Response::new(full(text.clone()));
                *r.status_mut() = StatusCode::BAD_GATEWAY;
                r.headers_mut().insert(header::CONTENT_TYPE, HeaderValue::from_static("text/plain; charset=utf-8"));
                r.headers_mut().insert(HeaderName::from_static(crate::intercept::MARKER_HEADER), HeaderValue::from_static("mock-error"));
                record_response(id, StatusCode::BAD_GATEWAY, r.headers());
                let (p, b) = r.into_parts();
                return Response::from_parts(p, tee_response(b, id));
            }
        },
    };
    let (body, len) = if body_forbidden(status) { (empty(), 0) } else { (body, len) };
    let mut r = Response::new(body);
    *r.status_mut() = status;
    let h = r.headers_mut();
    for (n, v) in &rule.headers {
        h.append(n.clone(), v.clone());
    }
    if !h.contains_key(header::CONTENT_TYPE) {
        if let Some(v) = body_mime.filter(|_| !body_forbidden(status)).and_then(|m| HeaderValue::from_str(&m).ok()) {
            h.insert(header::CONTENT_TYPE, v);
        }
    }
    if !h.contains_key(crate::intercept::MARKER_HEADER) {
        h.insert(HeaderName::from_static(crate::intercept::MARKER_HEADER), HeaderValue::from_static(MARKER_VALUE));
    }
    if !body_forbidden(status) {
        h.insert(header::CONTENT_LENGTH, HeaderValue::from(len));
    }
    fm.trace.mark.mock_rule = Some(rule.rule.id);
    fm.applied(rule);
    fm.save(id);
    record_response(id, status, r.headers());
    fm.delay().await;
    let (p, b) = r.into_parts();
    Response::from_parts(p, tee_response(b, id))
}

/// The third mock point: a RewriteResponse rule changes the server's response. The store has the
/// server's status and headers already; they move to the trace, and the store gets what the app
/// gets.
pub(crate) async fn rewrite_response<B>(rule: &CRule, cx: &MockCtx<'_>, head: bool, mut parts: http::response::Parts, body: B, fm: &mut FlowMock) -> Response<ProxyBody>
where
    B: Body<Data = Bytes> + Send + Sync + Unpin + 'static,
    B::Error: Into<BoxError> + std::fmt::Display,
{
    let id = cx.flow_id;
    let skip = |parts: http::response::Parts, b: ProxyBody, fm: &mut FlowMock, reason: &str| {
        fm.skip(rule, reason);
        fm.save(id);
        Response::from_parts(parts, tee_response(b, id))
    };
    let original_status = parts.status;
    let original_headers = FlowStore::summary_headers(&parts.headers);
    let new_status = rule.status.unwrap_or(parts.status);
    let old_no_body = body_forbidden(parts.status);
    let new_no_body = body_forbidden(new_status);

    // The body first: a rule whose body cannot be read or changed is skipped whole.
    let mut drop_encoding = false;
    let mut file_mime = None;
    let mut body_changed = false;
    // What the app gets, and its length when it is not the server's.
    let (out, new_len): (ProxyBody, Option<u64>) = if head || (old_no_body && new_no_body) {
        (boxed(body), None)
    } else if new_no_body {
        // The new status carries no body: the server's is dropped.
        discard_upstream(body);
        parts.headers.remove(header::CONTENT_LENGTH);
        parts.headers.remove(header::TRANSFER_ENCODING);
        parts.headers.remove(header::CONTENT_ENCODING);
        (empty(), None)
    } else if old_no_body {
        // A status with a body in place of one without (304 to 200): the server sent none, so the
        // app gets the rule's body, or an empty one with Content-Length: 0.
        drop(body);
        drop_encoding = true;
        match &rule.body {
            CBody::Inline(b) => {
                body_changed = true;
                (full(b.clone()), Some(b.len() as u64))
            }
            CBody::File(f) => match ENGINE.mocks.open_file(f).await {
                Ok((fb, len)) => {
                    body_changed = true;
                    file_mime = f.mime.clone().or_else(|| guess_mime(&f.name));
                    (boxed(fb), Some(len))
                }
                Err(_) => return skip(parts, empty(), fm, "file_missing"),
            },
            CBody::Keep | CBody::Replace(_) => (empty(), Some(0)),
        }
    } else {
        match &rule.body {
            CBody::Keep => (boxed(body), None),
            CBody::Inline(b) => {
                discard_upstream(body);
                drop_encoding = true;
                body_changed = true;
                (full(b.clone()), Some(b.len() as u64))
            }
            CBody::File(f) => match ENGINE.mocks.open_file(f).await {
                Ok((fb, len)) => {
                    discard_upstream(body);
                    drop_encoding = true;
                    body_changed = true;
                    file_mime = f.mime.clone().or_else(|| guess_mime(&f.name));
                    (boxed(fb), Some(len))
                }
                Err(_) => return skip(parts, boxed(body), fm, "file_missing"),
            },
            CBody::Replace(reps) => {
                if streaming(&parts.headers) {
                    return skip(parts, boxed(body), fm, "streaming");
                }
                let hint = body.size_hint();
                if hint.lower() > EDIT_MAX as u64 {
                    return skip(parts, boxed(body), fm, "body_too_large");
                }
                match buffer_body(body, EDIT_MAX, RESPONSE_BODY_BUDGET, hint.exact().is_none()).await {
                    Buffered::Complete(d, t) => {
                        let enc = encoding_of(&parts.headers);
                        let Some(decoded) = decode_limited(&d, enc.as_deref(), DECODED_MAX) else {
                            return skip(parts, held_body(d, t), fm, "undecodable");
                        };
                        match replace_all(decoded, reps) {
                            None => return skip(parts, held_body(d, t), fm, "body_too_large"),
                            // Nothing found: the body goes as it came, still encoded.
                            Some((_, false)) => (held_body(d, t), None),
                            Some((out, true)) => {
                                drop_encoding = enc.is_some();
                                body_changed = true;
                                let len = out.len() as u64;
                                (held_body(Bytes::from(out), if cx.h2 { t } else { None }), Some(len))
                            }
                        }
                    }
                    Buffered::Partial(prefix, rest, reason) => {
                        return skip(parts, boxed(ChainBody { prefix: Some(prefix), rest }), fm, skip_reason(reason));
                    }
                    Buffered::Failed(e) => {
                        store().fail(id, format!("Upstream body: {e}"));
                        return skip(parts, empty(), fm, "body_slow");
                    }
                }
            }
        }
    };

    parts.status = new_status;
    apply_ops(&mut parts.headers, &rule.ops);
    if let Some(len) = new_len {
        parts.headers.remove(header::TRANSFER_ENCODING);
        if drop_encoding {
            parts.headers.remove(header::CONTENT_ENCODING);
        }
        parts.headers.insert(header::CONTENT_LENGTH, HeaderValue::from(len));
        let rule_sets_type = rule.ops.iter().any(|o| o.name == header::CONTENT_TYPE);
        if let (false, Some(v)) = (rule_sets_type, file_mime.and_then(|m| HeaderValue::from_str(&m).ok())) {
            parts.headers.insert(header::CONTENT_TYPE, v);
        }
    }
    if cx.h2 {
        strip_for_h2(&mut parts.headers);
    }
    record_response(id, parts.status, &parts.headers);
    fm.trace.mark.response_rule = Some(rule.rule.id);
    fm.trace.original_status = Some(original_status.as_u16() as i32);
    fm.trace.original_response_headers = original_headers;
    fm.trace.response_body_changed = body_changed;
    fm.applied(rule);
    fm.save(id);
    fm.delay().await;
    Response::from_parts(parts, tee_response(out, id))
}

// ---------------------------------------------------------------- the registry

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Mode {
    /// From the phone or the web: any problem is an error.
    Strict,
    /// An import: a rule whose file is not here is turned off; other problems are errors.
    Import,
    /// The saved rules at start: a broken rule is dropped, one whose file is gone turned off.
    Load,
}

enum RuleError {
    Invalid(String),
    MissingFile,
}

/// Mock and rewrite rules, their hit counters and the body files. Unlike intercept they stay on
/// across captures; the core keeps them in `<data dir>/mocks.json`.
pub struct Mocks {
    state: RwLock<Arc<Compiled>>,
    settings: RwLock<MockSettings>,
    hits: Mutex<HashMap<u32, (i64, i64)>>,
    dir: RwLock<Option<PathBuf>>,
    active: AtomicBool,
    /// Changes one at a time: validation, the file on disk, deleting body files.
    change: Mutex<()>,
    /// Body files of saved rules that could not be read at start: never deleted as orphans.
    protected: Mutex<HashSet<String>>,
    /// The saved rules could not be read at all: no file is deleted as an orphan.
    keep_orphans: AtomicBool,
    /// Bytes promised to body files being written (uploads, copies, files made from flows) and
    /// not yet in the folder; checked with the folder's size under this lock, so writes at the
    /// same time cannot pass the 1 GB limit together.
    reserved: Mutex<u64>,
    /// Goes up with every change of the rules (from the phone, the web, an import), so a client
    /// can tell that its copy is stale without comparing every field.
    revision: std::sync::atomic::AtomicU64,
    /// Body files made from flows, by flow: making a mock from the same flow again reuses it.
    from_flow: Mutex<HashMap<i64, (MockFileRef, u64)>>,
}

impl Default for Mocks {
    fn default() -> Self {
        Self::new()
    }
}

impl Mocks {
    pub fn new() -> Self {
        Self {
            state: RwLock::new(Arc::new(Compiled::default())),
            settings: RwLock::new(MockSettings { enabled: true, rules: Vec::new() }),
            hits: Mutex::new(HashMap::new()),
            dir: RwLock::new(None),
            active: AtomicBool::new(false),
            change: Mutex::new(()),
            protected: Mutex::new(HashSet::new()),
            keep_orphans: AtomicBool::new(false),
            reserved: Mutex::new(0),
            from_flow: Mutex::new(HashMap::new()),
            revision: std::sync::atomic::AtomicU64::new(1),
        }
    }

    /// The switch is on and at least one rule is: the phone and the web show that mocks are
    /// active, and QUIC is blocked (rules never see QUIC).
    pub fn active(&self) -> bool {
        self.active.load(Ordering::SeqCst)
    }

    /// The revision of the rules: it changes whenever they do (not when only counters move).
    pub fn revision(&self) -> u64 {
        self.revision.load(Ordering::SeqCst)
    }

    pub(crate) fn snapshot(&self) -> Option<Arc<Compiled>> {
        if !self.active() {
            return None;
        }
        Some(self.state.read().clone())
    }

    fn hit(&self, id: u32) {
        let mut hits = self.hits.lock();
        let e = hits.entry(id).or_insert((0, 0));
        e.0 += 1;
        e.1 = now_ms();
    }

    /// The rules with their counters and what keeps them from applying.
    pub fn settings(&self) -> MockSettings {
        let mut s = self.settings.read().clone();
        let hits = self.hits.lock();
        for r in &mut s.rules {
            if let Some((n, at)) = hits.get(&r.id) {
                r.hits = *n;
                r.last_hit_ms = Some(*at);
            }
        }
        let shadows: Vec<Option<u32>> = (0..s.rules.len()).map(|i| shadowed_by(&s.rules, i)).collect();
        for (r, by) in s.rules.iter_mut().zip(shadows) {
            r.shadowed_by = by;
        }
        s
    }

    /// New rules, checked as a whole: an error names the rule and changes nothing. Files of
    /// rules that are gone are deleted. Returns the rules as kept.
    pub fn set_settings(&self, s: MockSettings) -> Result<MockSettings, String> {
        self.apply(s, Mode::Strict)?;
        Ok(self.settings())
    }

    /// Checks one rule as `set_settings` would (for the editor); None when it is valid.
    pub fn validate_rule(&self, mut r: MockRule) -> Option<String> {
        normalize(&mut r);
        match compile(&mut r, self.files_dir().as_deref()) {
            Ok(_) => None,
            Err(RuleError::Invalid(e)) => Some(e),
            Err(RuleError::MissingFile) => Some(format!("Rule {}: the body file is missing; pick it again", r.id)),
        }
    }

    /// Applies the rules; returns the ids turned off because their file is missing.
    fn apply(&self, s: MockSettings, mode: Mode) -> Result<Vec<u32>, String> {
        let _one = self.change.lock();
        let dir = self.files_dir();
        let (s, compiled, disabled) = validate(s, dir.as_deref(), mode)?;
        let old_refs = file_refs(&self.settings.read());
        let new_refs = file_refs(&s);
        self.active.store(compiled.active(), Ordering::SeqCst);
        *self.state.write() = Arc::new(compiled);
        self.hits.lock().retain(|id, _| s.rules.iter().any(|r| r.id == *id));
        *self.settings.write() = s.clone();
        self.revision.fetch_add(1, Ordering::SeqCst);
        if mode != Mode::Load {
            self.persist(&s);
        }
        self.gc(&old_refs, &new_refs);
        Ok(disabled)
    }

    /// Reads the saved rules from `data_dir` (at `core_init`). Rules are read one by one: one
    /// that cannot be read (an action of a newer version, a wrong type) is dropped alone and the
    /// others stay. When anything is dropped, or the file cannot be read at all, a copy is kept
    /// as `mocks.json.bad` and the body files the dropped rules name are not deleted as orphans;
    /// a file that cannot be read at all is not overwritten until the rules are changed.
    pub fn load(&self, data_dir: &Path) {
        *self.dir.write() = Some(data_dir.to_path_buf());
        let _ = std::fs::create_dir_all(data_dir.join(FILES_DIR));
        let path = data_dir.join(RULES_FILE);
        let text = std::fs::read_to_string(&path).ok();
        let keep_bad = || {
            if let Err(e) = std::fs::copy(&path, data_dir.join(format!("{RULES_FILE}.bad"))) {
                log::warn!("mocks: cannot keep a copy of the saved rules: {e}");
            }
        };
        let saved = match text.as_deref().map(serde_json::from_str::<Value>) {
            None => MockSettings { enabled: true, rules: Vec::new() },
            Some(Ok(v)) => match settings_from_json_lenient(&v) {
                Some((s, dropped, files)) => {
                    if dropped > 0 {
                        log::warn!("mocks: {dropped} saved rule(s) could not be read and were dropped");
                        keep_bad();
                        self.protected.lock().extend(files);
                    }
                    s
                }
                None => {
                    log::warn!("mocks: the saved rules cannot be read; keeping a copy, body files stay");
                    keep_bad();
                    self.keep_orphans.store(true, Ordering::SeqCst);
                    MockSettings { enabled: true, rules: Vec::new() }
                }
            },
            Some(Err(e)) => {
                log::warn!("mocks: the saved rules are not JSON ({e}); keeping a copy, body files stay");
                keep_bad();
                self.keep_orphans.store(true, Ordering::SeqCst);
                MockSettings { enabled: true, rules: Vec::new() }
            }
        };
        // Files named by rules that validation drops stay too.
        let named = file_refs(&saved);
        self.protected.lock().extend(named.iter().cloned());
        if let Err(e) = self.apply(saved, Mode::Load) {
            log::warn!("mocks: {e}");
        }
        let kept = file_refs(&self.settings.read());
        self.protected.lock().retain(|id| !kept.contains(id));
        if named.difference(&kept).next().is_some() {
            keep_bad();
        }
    }

    /// `<data dir>/mocks`, where body files are.
    pub fn files_dir(&self) -> Option<PathBuf> {
        self.dir.read().as_ref().map(|d| d.join(FILES_DIR))
    }

    fn persist(&self, s: &MockSettings) {
        let Some(dir) = self.dir.read().clone() else { return };
        let mut v = settings_to_json(s, false);
        v["version"] = json!(FORMAT_VERSION);
        let tmp = dir.join(format!("{RULES_FILE}.tmp"));
        let text = serde_json::to_string(&v).unwrap_or_default();
        if let Err(e) = std::fs::write(&tmp, text).and_then(|_| std::fs::rename(&tmp, dir.join(RULES_FILE))) {
            log::warn!("mocks: cannot save the rules: {e}");
        }
    }

    /// Deletes the files of rules that are gone, and files nobody's rule refers to (unfinished
    /// uploads among them) once they are an hour old.
    fn gc(&self, old: &HashSet<String>, new: &HashSet<String>) {
        let Some(dir) = self.files_dir() else { return };
        for id in old.difference(new) {
            let _ = std::fs::remove_file(dir.join(id));
        }
        self.sweep_orphans(&dir, new);
    }

    /// Deletes unfinished writes and files nobody's rule refers to, once they are an hour old.
    /// Runs on every change of the rules and before a new body file is written.
    fn sweep_orphans(&self, dir: &Path, new: &HashSet<String>) {
        let keep_orphans = self.keep_orphans.load(Ordering::SeqCst);
        let protected = self.protected.lock().clone();
        let Ok(rd) = std::fs::read_dir(dir) else { return };
        for e in rd.flatten() {
            let name = e.file_name().to_string_lossy().into_owned();
            let old_enough = e
                .metadata()
                .and_then(|m| m.modified())
                .ok()
                .and_then(|t| SystemTime::now().duration_since(t).ok())
                .is_some_and(|age| age > ORPHAN_AGE);
            let orphan = valid_file_id(&name) && !new.contains(&name) && !keep_orphans && !protected.contains(&name);
            if old_enough && (name.starts_with(PART_PREFIX) || orphan) {
                let _ = std::fs::remove_file(e.path());
            }
        }
    }

    pub(crate) async fn open_file(&self, f: &MockFileRef) -> std::io::Result<(FileBody, u64)> {
        let dir = self.files_dir().ok_or_else(|| std::io::Error::new(std::io::ErrorKind::NotFound, "no storage"))?;
        if !valid_file_id(&f.id) {
            return Err(std::io::Error::new(std::io::ErrorKind::InvalidInput, "bad file id"));
        }
        FileBody::open(&dir.join(&f.id)).await
    }

    /// Takes a file the Android host copied into the mocks folder (`copyPickedFile`) as a body
    /// file. Only a file right in that folder with a valid id is taken: a path elsewhere (`..`,
    /// a link out of it) is refused.
    pub fn adopt_file(&self, path: &str, name: &str, mime: Option<String>) -> Result<MockFileRef, String> {
        let dir = self.files_dir().ok_or("core_init was not called")?;
        let dir = std::fs::canonicalize(&dir).map_err(|_| "The mocks folder does not exist".to_string())?;
        let p = std::fs::canonicalize(path).map_err(|_| "No such file".to_string())?;
        if p.parent() != Some(dir.as_path()) {
            return Err("The file is not in the mocks folder".into());
        }
        let id = p.file_name().and_then(|n| n.to_str()).filter(|n| valid_file_id(n)).ok_or("Not a body file name")?.to_string();
        let meta = std::fs::metadata(&p).map_err(|e| e.to_string())?;
        if !meta.is_file() {
            return Err("Not a file".into());
        }
        if meta.len() > FILE_MAX {
            let _ = std::fs::remove_file(&p);
            return Err("The file is larger than 100 MB".into());
        }
        // The copy is in the folder already: with the writes in progress it must still fit.
        {
            let r = self.reserved.lock();
            if Self::dir_size(&dir) + *r > DIR_MAX {
                let _ = std::fs::remove_file(&p);
                return Err("Body files take 1 GB already; delete some rules first".into());
            }
        }
        Ok(MockFileRef { mime: file_type(&p, name, mime), id, name: clean_name(name), size: meta.len() as i64 })
    }

    /// The body files in the folder, unfinished writes (`.part-`) left out: those are counted by
    /// what they reserved.
    fn dir_size(dir: &Path) -> u64 {
        std::fs::read_dir(dir)
            .map(|rd| {
                rd.flatten()
                    .filter(|e| !e.file_name().to_string_lossy().starts_with(PART_PREFIX))
                    .filter_map(|e| e.metadata().ok())
                    .filter(|m| m.is_file())
                    .map(|m| m.len())
                    .sum()
            })
            .unwrap_or(0)
    }

    /// Reserves `n` bytes for a body file being written; false when the folder, the other writes
    /// in progress and `n` together would pass [DIR_MAX].
    fn reserve(&self, dir: &Path, n: u64) -> bool {
        let mut r = self.reserved.lock();
        if Self::dir_size(dir) + *r + n > DIR_MAX {
            return false;
        }
        *r += n;
        true
    }

    /// Gives back what a write reserved, once its file is in the folder (or gone).
    fn release(&self, n: u64) {
        let mut r = self.reserved.lock();
        *r = r.saturating_sub(n);
    }

    /// Writes a body file from memory (a mock made from a flow whose body is too big to inline).
    fn write_file(&self, data: &[u8], name: &str, mime: Option<String>) -> Result<MockFileRef, String> {
        let dir = self.files_dir().ok_or("core_init was not called")?;
        std::fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
        if data.len() as u64 > FILE_MAX {
            return Err("The body is larger than 100 MB".into());
        }
        self.sweep_orphans(&dir, &file_refs(&self.settings.read()));
        let n = data.len() as u64;
        if !self.reserve(&dir, n) {
            return Err("Body files take 1 GB already; delete some rules first".into());
        }
        let id = new_file_id();
        let tmp = dir.join(format!("{PART_PREFIX}{id}"));
        let written = std::fs::write(&tmp, data).and_then(|_| std::fs::rename(&tmp, dir.join(&id)));
        self.release(n);
        written.map_err(|e| {
            let _ = std::fs::remove_file(&tmp);
            e.to_string()
        })?;
        Ok(MockFileRef { mime: file_type(&dir.join(&id), name, mime), id, name: clean_name(name), size: data.len() as i64 })
    }

    /// Writes an uploaded body (the web client) to a new file as it arrives, never in memory
    /// whole: at most 100 MB, and 1 GB for all files together. Space is reserved as the file
    /// grows, so uploads at the same time see each other.
    pub async fn store_upload<B>(&self, body: B, name: &str, mime: Option<String>, declared: Option<u64>) -> Result<MockFileRef, UploadError>
    where
        B: Body<Data = Bytes> + Unpin,
        B::Error: std::fmt::Display,
    {
        /// Space is reserved in steps of this much, so the folder is not listed for every chunk.
        const STEP: u64 = 8 * 1024 * 1024;
        let dir = self.files_dir().ok_or(UploadError::NoStorage)?;
        tokio::fs::create_dir_all(&dir).await.map_err(|e| UploadError::Io(e.to_string()))?;
        if declared.is_some_and(|d| d > FILE_MAX) {
            return Err(UploadError::TooLarge);
        }
        self.sweep_orphans(&dir, &file_refs(&self.settings.read()));
        let mut reserved = declared.unwrap_or(0);
        if !self.reserve(&dir, reserved) {
            return Err(UploadError::NoSpace);
        }
        let id = new_file_id();
        let tmp = dir.join(format!("{PART_PREFIX}{id}"));
        let result: Result<u64, UploadError> = async {
            let mut file = tokio::fs::File::create(&tmp).await.map_err(|e| UploadError::Io(e.to_string()))?;
            let mut body = body;
            let mut written = 0u64;
            loop {
                let frame = match tokio::time::timeout(UPLOAD_IDLE, body.frame()).await {
                    Err(_) => return Err(UploadError::Body("the upload stalled".into())),
                    Ok(None) => break,
                    Ok(Some(Err(e))) => return Err(UploadError::Body(e.to_string())),
                    Ok(Some(Ok(f))) => f,
                };
                let Ok(data) = frame.into_data() else { continue };
                written += data.len() as u64;
                if written > FILE_MAX {
                    return Err(UploadError::TooLarge);
                }
                if written > reserved {
                    let need = written - reserved;
                    let step = need.max(STEP.min(FILE_MAX - reserved));
                    let more = if self.reserve(&dir, step) {
                        step
                    } else if self.reserve(&dir, need) {
                        need
                    } else {
                        return Err(UploadError::NoSpace);
                    };
                    reserved += more;
                }
                file.write_all(&data).await.map_err(|e| UploadError::Io(e.to_string()))?;
            }
            file.flush().await.map_err(|e| UploadError::Io(e.to_string()))?;
            drop(file);
            std::fs::rename(&tmp, dir.join(&id)).map_err(|e| UploadError::Io(e.to_string()))?;
            Ok(written)
        }
        .await;
        self.release(reserved);
        match result {
            Ok(written) => Ok(MockFileRef { mime: file_type(&dir.join(&id), name, mime), id, name: clean_name(name), size: written as i64 }),
            Err(e) => {
                let _ = tokio::fs::remove_file(&tmp).await;
                Err(e)
            }
        }
    }

    /// The rules as JSON to move to another device: inline bodies inside, files by reference.
    pub fn export(&self) -> String {
        let mut v = settings_to_json(&self.settings.read(), false);
        v["format"] = json!("httpsapsan-mocks");
        v["version"] = json!(FORMAT_VERSION);
        v["exportedMs"] = json!(now_ms());
        serde_json::to_string_pretty(&v).unwrap_or_default()
    }

    /// Adds the rules of an export after the present ones (new ids), or puts them in place of
    /// the present ones (`replace`, with the export's switch). A rule whose file is not on this
    /// device is kept off and listed.
    pub fn import(&self, json: &str, replace: bool) -> Result<MockImportResult, String> {
        let v: Value = serde_json::from_str(json).map_err(|_| "Not a JSON file".to_string())?;
        let imported = settings_from_json(&v)?;
        let current = self.settings.read().clone();
        let (mut rules, enabled) = if replace { (Vec::new(), imported.enabled) } else { (current.rules, current.enabled) };
        let mut next = rules.iter().map(|r| r.id).max().unwrap_or(0) + 1;
        let mut ids = HashSet::new();
        let added = imported.rules.len() as u32;
        for mut r in imported.rules {
            if !replace || r.id == 0 || !ids.insert(r.id) {
                while rules.iter().any(|x| x.id == next) || ids.contains(&next) {
                    next += 1;
                }
                r.id = next;
                ids.insert(next);
                next += 1;
            }
            rules.push(r);
        }
        let missing_files = self.apply(MockSettings { enabled, rules }, Mode::Import)?;
        Ok(MockImportResult { added, missing_files })
    }

    pub fn reset_hits(&self, id: Option<u32>) {
        match id {
            Some(id) => {
                self.hits.lock().remove(&id);
            }
            None => self.hits.lock().clear(),
        }
    }

    /// A new Mock rule from a captured flow's response: its host, method, path without the
    /// query, status, headers (without hop-by-hop, Content-Length and Content-Encoding) and its
    /// decoded body (in a file when it is over 1 MB). Not saved: the editor shows it first.
    pub fn rule_from_flow(&self, flow_id: i64) -> Result<MockRule, String> {
        let (d, body) = ENGINE.store.with_record(flow_id, |r| (r.detail.clone(), r.response_body.clone())).ok_or("No such flow")?;
        // Without a response (the server did not answer, or has not yet) the mock starts from the
        // request alone: what it matches is filled in, the answer is an empty 200 to type into.
        let answered = d.summary.status.is_some();
        let status = d.summary.status.unwrap_or(200);
        if answered && d.summary.state == "active" {
            return Err("The response has not ended yet".into());
        }
        if answered && d.response_body_truncated {
            return Err("The response body was cut at the body limit, so it cannot be copied whole".into());
        }
        let header = |name: &str| d.response_headers.iter().find(|h| h.name.eq_ignore_ascii_case(name)).map(|h| h.value.clone());
        let decoded = if answered {
            decode_limited(&body, header("content-encoding").as_deref(), DECODED_MAX).ok_or("The response body cannot be decoded")?
        } else {
            Vec::new()
        };
        let headers: Vec<Header> = d
            .response_headers
            .iter()
            .filter(|h| {
                let n = h.name.to_ascii_lowercase();
                !n.starts_with(':') && !response_header_locked(&n) && !matches!(n.as_str(), "content-encoding" | "te")
                    // The time of that one answer: a mock answers later, again and again.
                    && !matches!(n.as_str(), "date" | "age")
            })
            .cloned()
            .collect();
        let host = d.summary.host.trim_start_matches('[').trim_end_matches(']').to_string();
        let default_port = if d.summary.scheme == "https" { 443 } else { 80 };
        let host = if d.summary.port != default_port && d.summary.port > 0 {
            if host.contains(':') {
                format!("[{host}]:{}", d.summary.port)
            } else {
                format!("{host}:{}", d.summary.port)
            }
        } else {
            host
        };
        let path = d.summary.path.split('?').next().unwrap_or("/").to_string();
        let content_type = header("content-type");
        let body = if decoded.len() <= INLINE_MAX {
            MockBody { kind: MockBodyKind::Inline, inline: decoded, file: None, replacements: Vec::new() }
        } else {
            let ext = content_type.as_deref().map(|c| c.split(';').next().unwrap_or("").trim().to_ascii_lowercase()).and_then(|c| {
                Some(match c.as_str() {
                    "application/json" => "json",
                    "text/html" => "html",
                    "text/plain" => "txt",
                    "application/xml" | "text/xml" => "xml",
                    "image/png" => "png",
                    "image/jpeg" => "jpg",
                    "image/webp" => "webp",
                    "video/mp4" => "mp4",
                    _ => return None,
                })
            });
            let name = match ext {
                Some(e) => format!("response-{flow_id}.{e}"),
                None => format!("response-{flow_id}"),
            };
            // Made from this flow before (the editor opened again): the same file is used, so
            // "mock from this response" pressed again does not fill the folder.
            let digest = {
                use std::hash::{Hash, Hasher};
                let mut h = std::collections::hash_map::DefaultHasher::new();
                decoded.hash(&mut h);
                h.finish()
            };
            let dir = self.files_dir();
            let cached = self.from_flow.lock().get(&flow_id).cloned().filter(|(f, d)| {
                *d == digest && dir.as_ref().is_some_and(|dir| std::fs::metadata(dir.join(&f.id)).is_ok_and(|m| m.is_file() && m.len() == decoded.len() as u64))
            });
            let f = match cached {
                Some((f, _)) => f,
                None => {
                    let f = self.write_file(&decoded, &name, content_type.clone())?;
                    self.from_flow.lock().insert(flow_id, (f.clone(), digest));
                    f
                }
            };
            MockBody { kind: MockBodyKind::File, inline: Vec::new(), file: Some(f), replacements: Vec::new() }
        };
        let next = self.settings.read().rules.iter().map(|r| r.id).max().unwrap_or(0) + 1;
        let name: String = format!("{} {}{}", d.summary.method, host, path).chars().take(NAME_MAX).collect();
        Ok(MockRule {
            id: next,
            enabled: true,
            name,
            // Only the app the request came from; the editor shows it, to widen when needed.
            apps: d.summary.app.iter().map(|a| a.package.clone()).filter(|p| !p.is_empty()).collect(),
            hosts: vec![host],
            path: Some(PathMatch { kind: PathMatchKind::Glob, pattern: path }),
            methods: if d.summary.method.is_empty() { Vec::new() } else { vec![d.summary.method.clone()] },
            https_only: false,
            query: None,
            action: MockAction::Mock,
            status: Some(status),
            headers,
            header_ops: Vec::new(),
            method: None,
            new_path: None,
            query_ops: Vec::new(),
            body,
            delay_ms: 0,
            hits: 0,
            last_hit_ms: None,
            shadowed_by: None,
        })
    }

    #[cfg(test)]
    pub(crate) fn reset_for_tests(&self) {
        let dir = std::env::temp_dir().join(format!("netsieve-mock-tests-{}", std::process::id()));
        std::fs::create_dir_all(dir.join(FILES_DIR)).unwrap();
        *self.dir.write() = Some(dir);
        let _ = self.apply(MockSettings { enabled: true, rules: Vec::new() }, Mode::Strict);
        self.hits.lock().clear();
    }
}

/// Why an upload was refused.
#[derive(Debug)]
pub enum UploadError {
    TooLarge,
    NoSpace,
    NoStorage,
    Io(String),
    Body(String),
}

/// Patterns of the bypass list (set and automatic) that `hosts` of a rule would hit: those
/// requests are never decrypted, so the rule never applies to them.
pub fn bypass_conflicts(hosts: &[String]) -> Vec<String> {
    let mut bypass: Vec<String> = ENGINE.settings.read().bypass_hosts.clone();
    bypass.extend(ENGINE.auto_bypass.lock().hosts());
    let bare = |h: &str| -> String {
        let h = h.trim().to_ascii_lowercase();
        if let Some(rest) = h.strip_prefix('[') {
            return rest.split(']').next().unwrap_or("").to_string();
        }
        match h.rsplit_once(':') {
            Some((a, p)) if !a.contains(':') && p.bytes().all(|b| b.is_ascii_digit()) => a.to_string(),
            _ => h,
        }
    };
    let mut out: Vec<String> = Vec::new();
    for b in bypass {
        let bl = b.trim().to_ascii_lowercase();
        if bl.is_empty() || out.contains(&b) {
            continue;
        }
        if hosts.iter().map(|h| bare(h)).filter(|h| !h.is_empty()).any(|h| glob_match(&bl, &h) || glob_match(&h, &bl)) {
            out.push(b);
        }
    }
    out
}

fn file_refs(s: &MockSettings) -> HashSet<String> {
    s.rules
        .iter()
        .filter(|r| r.body.kind == MockBodyKind::File)
        .filter_map(|r| r.body.file.as_ref().map(|f| f.id.clone()))
        .collect()
}

fn normalize(r: &mut MockRule) {
    let clean = |v: &mut Vec<String>| {
        for x in v.iter_mut() {
            *x = x.trim().to_string();
        }
        v.retain(|x| !x.is_empty());
    };
    clean(&mut r.apps);
    clean(&mut r.hosts);
    clean(&mut r.methods);
    r.name = r.name.trim().to_string();
    if let Some(p) = &mut r.path {
        p.pattern = p.pattern.trim().to_string();
    }
    if r.path.as_ref().is_some_and(|p| p.pattern.is_empty()) {
        r.path = None;
    }
    if let Some(q) = &mut r.query {
        q.name = q.name.trim().to_string();
    }
    if r.query.as_ref().is_some_and(|q| q.name.is_empty()) {
        r.query = None;
    }
    if r.method.as_ref().is_some_and(|m| m.trim().is_empty()) {
        r.method = None;
    }
    if let Some(p) = &mut r.new_path {
        *p = p.trim().to_string();
    }
    if r.new_path.as_ref().is_some_and(|p| p.is_empty()) {
        r.new_path = None;
    }
    r.header_ops.retain(|o| !o.name.trim().is_empty());
    r.query_ops.retain(|o| !o.name.trim().is_empty());
    // Only what the body kind uses is kept: a text left from another kind would be saved and
    // sent with every listing for nothing.
    if r.body.kind != MockBodyKind::Inline {
        r.body.inline.clear();
    }
    if r.body.kind != MockBodyKind::File {
        r.body.file = None;
    }
    if r.body.kind != MockBodyKind::FindReplace {
        r.body.replacements.clear();
    }
    r.hits = 0;
    r.last_hit_ms = None;
    r.shadowed_by = None;
}

fn validate(s: MockSettings, dir: Option<&Path>, mode: Mode) -> Result<(MockSettings, Compiled, Vec<u32>), String> {
    if s.rules.len() > MAX_RULES {
        return Err(format!("At most {MAX_RULES} rules"));
    }
    let mut next = s.rules.iter().map(|r| r.id).max().unwrap_or(0) + 1;
    let mut seen = HashSet::new();
    let mut rules = Vec::with_capacity(s.rules.len());
    let mut compiled = Vec::with_capacity(s.rules.len());
    let mut disabled = Vec::new();
    for mut r in s.rules {
        if r.id == 0 {
            r.id = next;
            next += 1;
        }
        if !seen.insert(r.id) {
            if mode == Mode::Load {
                continue;
            }
            return Err(format!("Two rules have id {}", r.id));
        }
        normalize(&mut r);
        match compile(&mut r, dir) {
            Ok(c) => {
                compiled.push(c);
                rules.push(r);
            }
            Err(RuleError::MissingFile) if mode != Mode::Strict || !r.enabled => {
                if r.enabled {
                    disabled.push(r.id);
                }
                r.enabled = false;
                rules.push(r);
            }
            Err(RuleError::MissingFile) => return Err(format!("Rule {}: the body file is missing; pick it again", r.id)),
            Err(RuleError::Invalid(e)) => {
                if mode == Mode::Load {
                    log::warn!("mocks: dropped: {e}");
                    continue;
                }
                return Err(e);
            }
        }
    }
    let inline_total: usize = rules.iter().map(|r| r.body.inline.len()).sum();
    if inline_total > INLINE_TOTAL_MAX {
        let msg = format!(
            "Inline bodies of all rules take {:.1} MB together, more than {} MB; save big bodies as files",
            inline_total as f64 / (1024.0 * 1024.0),
            INLINE_TOTAL_MAX / (1024 * 1024)
        );
        if mode != Mode::Load {
            return Err(msg);
        }
        log::warn!("mocks: {msg}");
    }
    Ok((MockSettings { enabled: s.enabled, rules }, Compiled { enabled: s.enabled, rules: compiled }, disabled))
}

fn compile(r: &mut MockRule, dir: Option<&Path>) -> Result<CRule, RuleError> {
    let id = r.id;
    let err = |m: &str| RuleError::Invalid(format!("Rule {id}: {m}"));
    if r.name.chars().count() > NAME_MAX {
        return Err(err("the name is longer than 200 characters"));
    }
    if r.delay_ms > DELAY_MAX_MS {
        return Err(err("the delay is longer than 60 s"));
    }
    let status = match r.status {
        None => None,
        Some(s) if (200..=599).contains(&s) => Some(StatusCode::from_u16(s as u16).map_err(|_| err("invalid status"))?),
        Some(s) => return Err(err(&format!("status must be from 200 to 599, not {s}"))),
    };
    let headers = if r.action == MockAction::Mock {
        valid_headers(&r.headers)
            .map_err(|e| err(&e))?
            .into_iter()
            .filter(|(n, _)| crate::intercept::response_header_allowed(n))
            .collect()
    } else {
        Vec::new()
    };
    let mut ops = Vec::new();
    if r.action != MockAction::Mock {
        for o in &r.header_ops {
            let name = o.name.trim().to_ascii_lowercase();
            if name.starts_with(':') {
                return Err(err(&format!("{name} is not a header")));
            }
            let n = HeaderName::from_bytes(name.as_bytes()).map_err(|_| err(&format!("invalid header name {name:?}")))?;
            let locked = if r.action == MockAction::RewriteRequest { request_header_locked(&name) } else { response_header_locked(&name) };
            if locked {
                return Err(err(&format!("{name} cannot be changed: HttpSapsan sets it")));
            }
            let value = if o.kind == MockOpKind::Remove {
                HeaderValue::from_static("")
            } else {
                if o.value.bytes().any(|b| b == b'\r' || b == b'\n' || b == 0) {
                    return Err(err(&format!("the value of header {name} has a line break or NUL")));
                }
                HeaderValue::from_bytes(o.value.as_bytes()).map_err(|_| err(&format!("invalid value of header {name}")))?
            };
            ops.push(COp { kind: o.kind, name: n, value });
        }
    }
    let mut method = None;
    if r.action == MockAction::RewriteRequest {
        if let Some(m) = &r.method {
            let m = m.trim();
            let parsed = Method::from_bytes(m.as_bytes()).map_err(|_| err(&format!("invalid method {m:?}")))?;
            if parsed == Method::CONNECT || m.len() > 32 {
                return Err(err(&format!("invalid method {m:?}")));
            }
            method = Some(parsed);
        }
        if let Some(p) = &r.new_path {
            let p = p.trim();
            if !p.starts_with('/') || p.len() > 8192 || !p.bytes().all(path_byte_ok) {
                return Err(err("the new path must start with / and have no query, spaces, quotes, < > [ ] { } | \\ ^ ` or control characters; escape them as %XX"));
            }
        }
        for o in &r.query_ops {
            if o.name.chars().chain(o.value.chars()).any(|c| c.is_control()) || o.name.len() + o.value.len() > 8192 {
                return Err(err("a query parameter has control characters or is too long"));
            }
        }
    }
    let body = match r.body.kind {
        MockBodyKind::Keep => CBody::Keep,
        MockBodyKind::Inline => {
            if r.body.inline.len() > INLINE_MAX {
                return Err(err("an inline body is at most 1 MB; use a file"));
            }
            CBody::Inline(Bytes::from(r.body.inline.clone()))
        }
        MockBodyKind::File => {
            let f = r.body.file.as_mut().ok_or_else(|| err("no body file chosen"))?;
            if !valid_file_id(&f.id) {
                return Err(err("invalid body file id"));
            }
            let dir = dir.ok_or_else(|| err("no storage for body files (core_init was not called)"))?;
            let path = dir.join(&f.id);
            let meta = match std::fs::symlink_metadata(&path) {
                Ok(m) if m.is_file() => m,
                _ => return Err(RuleError::MissingFile),
            };
            if meta.len() > FILE_MAX {
                return Err(err("the body file is larger than 100 MB"));
            }
            f.size = meta.len() as i64;
            f.name = clean_name(&f.name);
            f.mime = clean_mime(f.mime.take());
            CBody::File(f.clone())
        }
        MockBodyKind::FindReplace => {
            if r.action == MockAction::Mock {
                return Err(err("a mock answers with a whole body; find and replace is for rewrites"));
            }
            if r.body.replacements.is_empty() || r.body.replacements.len() > MAX_REPLACEMENTS {
                return Err(err(&format!("find and replace needs 1 to {MAX_REPLACEMENTS} pairs")));
            }
            let mut reps = Vec::new();
            for x in &r.body.replacements {
                if x.find.is_empty() {
                    return Err(err("a find text is empty"));
                }
                if x.find.len() > REPLACE_TEXT_MAX || x.replace.len() > REPLACE_TEXT_MAX {
                    return Err(err("a find or replace text is longer than 64 KB"));
                }
                let pattern = if x.regex { x.find.clone() } else { regex::escape(&x.find) };
                let re = regex::bytes::RegexBuilder::new(&pattern)
                    .case_insensitive(x.ignore_case)
                    .size_limit(REGEX_SIZE_LIMIT)
                    .build()
                    .map_err(|e| err(&format!("invalid regular expression: {}", e.to_string().lines().last().unwrap_or(""))))?;
                let rep = if x.regex { group_refs(&re, &x.replace) } else { x.replace.as_bytes().to_vec() };
                reps.push(CReplace { re, rep, expand: x.regex });
            }
            CBody::Replace(reps)
        }
    };
    Ok(CRule { rule: r.clone(), status, headers, ops, method, body })
}

// ---------------------------------------------------------------- JSON

fn action_name(a: MockAction) -> &'static str {
    match a {
        MockAction::Mock => "mock",
        MockAction::RewriteResponse => "rewriteResponse",
        MockAction::RewriteRequest => "rewriteRequest",
    }
}

fn op_name(k: MockOpKind) -> &'static str {
    match k {
        MockOpKind::Set => "set",
        MockOpKind::Add => "add",
        MockOpKind::Remove => "remove",
    }
}

fn body_kind_name(k: MockBodyKind) -> &'static str {
    match k {
        MockBodyKind::Keep => "keep",
        MockBodyKind::Inline => "inline",
        MockBodyKind::File => "file",
        MockBodyKind::FindReplace => "findReplace",
    }
}

fn file_json(f: &MockFileRef) -> Value {
    json!({ "id": f.id, "name": f.name, "mime": f.mime, "size": f.size })
}

pub fn file_from_json(v: &Value) -> Option<MockFileRef> {
    Some(MockFileRef {
        id: v.get("id")?.as_str()?.to_string(),
        name: v.get("name").and_then(|n| n.as_str()).unwrap_or("body").to_string(),
        mime: v.get("mime").and_then(|m| m.as_str()).map(str::to_owned),
        size: v.get("size").and_then(|s| s.as_i64()).unwrap_or(0),
    })
}

pub fn file_to_json(f: &MockFileRef) -> Value {
    file_json(f)
}

/// One rule; `runtime` adds the counters and the bypass patterns it would hit.
pub fn rule_to_json(r: &MockRule, runtime: bool) -> Value {
    let ops = |v: &Vec<MockOp>| -> Vec<Value> { v.iter().map(|o| json!({ "op": op_name(o.kind), "name": o.name, "value": o.value })).collect() };
    let mut body = json!({
        "kind": body_kind_name(r.body.kind),
        "file": r.body.file.as_ref().map(file_json),
        "replacements": r.body.replacements.iter().map(|x| json!({
            "find": x.find, "replace": x.replace, "regex": x.regex, "ignoreCase": x.ignore_case,
        })).collect::<Vec<_>>(),
    });
    match std::str::from_utf8(&r.body.inline) {
        Ok(t) => body["inlineText"] = json!(t),
        Err(_) => body["inlineBase64"] = json!(crate::web::base64(&r.body.inline)),
    }
    let mut v = json!({
        "id": r.id,
        "enabled": r.enabled,
        "name": r.name,
        "action": action_name(r.action),
        "apps": r.apps,
        "hosts": r.hosts,
        "methods": r.methods,
        "path": r.path.as_ref().map(|p| json!({
            "kind": match p.kind { PathMatchKind::Prefix => "prefix", PathMatchKind::Glob => "glob" },
            "pattern": p.pattern,
        })),
        "query": r.query.as_ref().map(|q| json!({ "name": q.name, "value": q.value })),
        "httpsOnly": r.https_only,
        "status": r.status,
        "headers": r.headers.iter().map(|h| json!({ "name": h.name, "value": h.value })).collect::<Vec<_>>(),
        "headerOps": ops(&r.header_ops),
        "method": r.method,
        "newPath": r.new_path,
        "queryOps": ops(&r.query_ops),
        "body": body,
        "delayMs": r.delay_ms,
    });
    if runtime {
        v["hits"] = json!(r.hits);
        v["lastHitMs"] = json!(r.last_hit_ms);
        v["shadowedBy"] = json!(r.shadowed_by);
        v["bypassConflicts"] = json!(bypass_conflicts(&r.hosts));
    }
    v
}

pub fn settings_to_json(s: &MockSettings, runtime: bool) -> Value {
    json!({ "enabled": s.enabled, "rules": s.rules.iter().map(|r| rule_to_json(r, runtime)).collect::<Vec<_>>() })
}

fn strings(v: Option<&Value>, what: &str) -> Result<Vec<String>, String> {
    match v {
        None | Some(Value::Null) => Ok(Vec::new()),
        Some(Value::Array(a)) => a.iter().map(|x| x.as_str().map(str::to_owned).ok_or_else(|| format!("{what} must be strings"))).collect(),
        Some(_) => Err(format!("{what} must be a list")),
    }
}

fn opt_str(v: &Value, key: &str) -> Result<Option<String>, String> {
    match v.get(key) {
        None | Some(Value::Null) => Ok(None),
        Some(Value::String(s)) => Ok(Some(s.clone())),
        Some(_) => Err(format!("{key} must be text")),
    }
}

fn ops_from_json(v: Option<&Value>, what: &str) -> Result<Vec<MockOp>, String> {
    let Some(a) = v.filter(|v| !v.is_null()) else { return Ok(Vec::new()) };
    let a = a.as_array().ok_or_else(|| format!("{what} must be a list"))?;
    a.iter()
        .map(|o| {
            let kind = match o.get("op").and_then(|k| k.as_str()).unwrap_or("set") {
                "set" => MockOpKind::Set,
                "add" => MockOpKind::Add,
                "remove" => MockOpKind::Remove,
                k => return Err(format!("unknown {what} op {k:?}")),
            };
            Ok(MockOp {
                kind,
                name: o.get("name").and_then(|n| n.as_str()).ok_or_else(|| format!("{what}: a name is missing"))?.to_string(),
                value: o.get("value").and_then(|n| n.as_str()).unwrap_or("").to_string(),
            })
        })
        .collect()
}

/// One rule from JSON; the shape only (`set_settings` checks the rest). Unknown keys are
/// ignored, missing ones take defaults; `hits` and the like are ignored.
pub fn rule_from_json(v: &Value) -> Result<MockRule, String> {
    if !v.is_object() {
        return Err("A rule must be an object".into());
    }
    let id = match v.get("id") {
        None | Some(Value::Null) => 0,
        Some(x) => x.as_u64().and_then(|n| u32::try_from(n).ok()).ok_or("id must be a number")?,
    };
    let e = |m: String| format!("Rule {id}: {m}");
    let action = match v.get("action").and_then(|a| a.as_str()).unwrap_or("mock") {
        "mock" => MockAction::Mock,
        "rewriteResponse" => MockAction::RewriteResponse,
        "rewriteRequest" => MockAction::RewriteRequest,
        a => return Err(e(format!("unknown action {a:?}"))),
    };
    let path = match v.get("path") {
        None | Some(Value::Null) => None,
        Some(p) => Some(PathMatch {
            kind: match p.get("kind").and_then(|k| k.as_str()).unwrap_or("prefix") {
                "prefix" => PathMatchKind::Prefix,
                "glob" => PathMatchKind::Glob,
                k => return Err(e(format!("unknown path kind {k:?}"))),
            },
            pattern: p.get("pattern").and_then(|x| x.as_str()).unwrap_or("").to_string(),
        }),
    };
    let query = match v.get("query") {
        None | Some(Value::Null) => None,
        Some(q) => Some(QueryMatch {
            name: q.get("name").and_then(|x| x.as_str()).unwrap_or("").to_string(),
            value: q.get("value").and_then(|x| x.as_str()).map(str::to_owned),
        }),
    };
    let status = match v.get("status") {
        None | Some(Value::Null) => None,
        Some(s) => Some(s.as_i64().and_then(|n| i32::try_from(n).ok()).ok_or_else(|| e("status must be a number".into()))?),
    };
    let headers = match v.get("headers") {
        None | Some(Value::Null) => Vec::new(),
        Some(h) => h
            .as_array()
            .ok_or_else(|| e("headers must be a list".into()))?
            .iter()
            .map(|h| {
                Some(Header { name: h.get("name")?.as_str()?.to_string(), value: h.get("value").and_then(|x| x.as_str()).unwrap_or("").to_string() })
            })
            .collect::<Option<Vec<_>>>()
            .ok_or_else(|| e("a header needs a name".into()))?,
    };
    let b = v.get("body").cloned().unwrap_or(Value::Null);
    let kind = match b.get("kind").and_then(|k| k.as_str()).unwrap_or("keep") {
        "keep" => MockBodyKind::Keep,
        "inline" => MockBodyKind::Inline,
        "file" => MockBodyKind::File,
        "findReplace" => MockBodyKind::FindReplace,
        k => return Err(e(format!("unknown body kind {k:?}"))),
    };
    let inline = match (b.get("inlineBase64").and_then(|x| x.as_str()), b.get("inlineText").and_then(|x| x.as_str())) {
        (Some(b64), _) => crate::web::unbase64(b64).ok_or_else(|| e("inlineBase64 is not base64".into()))?,
        (None, Some(t)) => t.as_bytes().to_vec(),
        (None, None) => Vec::new(),
    };
    let replacements = match b.get("replacements") {
        None | Some(Value::Null) => Vec::new(),
        Some(a) => a
            .as_array()
            .ok_or_else(|| e("replacements must be a list".into()))?
            .iter()
            .map(|x| MockReplace {
                find: x.get("find").and_then(|s| s.as_str()).unwrap_or("").to_string(),
                replace: x.get("replace").and_then(|s| s.as_str()).unwrap_or("").to_string(),
                regex: x.get("regex").and_then(|s| s.as_bool()).unwrap_or(false),
                ignore_case: x.get("ignoreCase").and_then(|s| s.as_bool()).unwrap_or(false),
            })
            .collect(),
    };
    let delay_ms = match v.get("delayMs") {
        None | Some(Value::Null) => 0,
        Some(d) => d.as_u64().and_then(|n| u32::try_from(n).ok()).ok_or_else(|| e("delayMs must be a number".into()))?,
    };
    Ok(MockRule {
        id,
        enabled: v.get("enabled").and_then(|x| x.as_bool()).unwrap_or(true),
        name: v.get("name").and_then(|x| x.as_str()).unwrap_or("").to_string(),
        apps: strings(v.get("apps"), "apps").map_err(e)?,
        hosts: strings(v.get("hosts"), "hosts").map_err(e)?,
        path,
        methods: strings(v.get("methods"), "methods").map_err(e)?,
        https_only: v.get("httpsOnly").and_then(|x| x.as_bool()).unwrap_or(false),
        query,
        action,
        status,
        headers,
        header_ops: ops_from_json(v.get("headerOps"), "headerOps").map_err(e)?,
        method: opt_str(v, "method").map_err(e)?,
        new_path: opt_str(v, "newPath").map_err(e)?,
        query_ops: ops_from_json(v.get("queryOps"), "queryOps").map_err(e)?,
        body: MockBody { kind, inline, file: b.get("file").and_then(file_from_json), replacements },
        delay_ms,
        hits: 0,
        last_hit_ms: None,
        shadowed_by: None,
    })
}

pub fn settings_from_json(v: &Value) -> Result<MockSettings, String> {
    if !v.is_object() {
        return Err("Mock rules must be a JSON object".into());
    }
    let rules = match v.get("rules") {
        None | Some(Value::Null) => Vec::new(),
        Some(Value::Array(a)) => a.iter().map(rule_from_json).collect::<Result<Vec<_>, _>>()?,
        Some(_) => return Err("rules must be a list".into()),
    };
    Ok(MockSettings { enabled: v.get("enabled").and_then(|x| x.as_bool()).unwrap_or(true), rules })
}

/// The saved rules, read rule by rule: one that cannot be read is dropped alone (with a
/// warning). Returns the rules, how many were dropped and the body file ids the dropped ones
/// name; None when the file is not rules at all.
fn settings_from_json_lenient(v: &Value) -> Option<(MockSettings, usize, Vec<String>)> {
    if !v.is_object() {
        return None;
    }
    let raw = match v.get("rules") {
        None | Some(Value::Null) => Vec::new(),
        Some(Value::Array(a)) => a.clone(),
        Some(_) => return None,
    };
    let mut rules = Vec::with_capacity(raw.len());
    let mut dropped = 0;
    let mut files = Vec::new();
    for r in &raw {
        match rule_from_json(r) {
            Ok(r) => rules.push(r),
            Err(e) => {
                log::warn!("mocks: a saved rule was dropped: {e}");
                dropped += 1;
                if let Some(id) = r.pointer("/body/file/id").and_then(|x| x.as_str()).filter(|id| valid_file_id(id)) {
                    files.push(id.to_string());
                }
            }
        }
    }
    Some((MockSettings { enabled: v.get("enabled").and_then(|x| x.as_bool()).unwrap_or(true), rules }, dropped, files))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn both_builds_are_httpsapsan_itself() {
        assert!(is_own_package("io.github.flesh91.httpsapsan"));
        assert!(is_own_package("io.github.flesh91.httpsapsan.play"));
        assert!(!is_own_package("io.github.flesh91.httpsapsan2"));
        assert!(!is_own_package("com.example.app"));
    }
    use std::sync::atomic::AtomicUsize;

    static DIRS: AtomicUsize = AtomicUsize::new(0);

    /// A registry of its own in a fresh folder: these tests leave the engine's alone.
    fn fresh() -> (Mocks, PathBuf) {
        let dir = std::env::temp_dir().join(format!("netsieve-mock-unit-{}-{}", std::process::id(), DIRS.fetch_add(1, Ordering::SeqCst)));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let m = Mocks::new();
        m.load(&dir);
        (m, dir)
    }

    #[test]
    fn a_text_body_gets_a_type() {
        let g = |s: &str| guess_text_mime(s.as_bytes());
        assert_eq!(g(" {\"a\":1}\n").as_deref(), Some("application/json"));
        assert_eq!(g("[1,2]").as_deref(), Some("application/json"));
        assert_eq!(g("{not json").as_deref(), Some("text/plain; charset=utf-8"));
        assert_eq!(g("<!DOCTYPE HTML><p>їжак").as_deref(), Some("text/html; charset=utf-8"));
        assert_eq!(g("<?xml version=\"1.0\"?><a/>").as_deref(), Some("application/xml"));
        assert_eq!(g("їжак").as_deref(), Some("text/plain; charset=utf-8"));
        assert_eq!(g(""), None);
        assert_eq!(guess_text_mime(&[0xff, 0xfe, 0x00]), None);
    }

    #[test]
    fn a_text_file_in_utf8_says_so() {
        let (m, dir) = fresh();
        let t = |data: &[u8], name: &str, mime: Option<&str>| m.write_file(data, name, mime.map(str::to_owned)).unwrap().mime;
        let uk = "<p>їжак</p>".as_bytes();
        assert_eq!(t(uk, "a.html", Some("text/html")).as_deref(), Some("text/html; charset=utf-8"));
        assert_eq!(t(uk, "a.html", None).as_deref(), Some("text/html; charset=utf-8"));
        assert_eq!(t(uk, "a.html", Some("text/html; charset=windows-1251")).as_deref(), Some("text/html; charset=windows-1251"));
        assert_eq!(t(&[0xbf, 0xe6, 0xe0, 0xea], "a.txt", None).as_deref(), Some("text/plain"));
        assert_eq!(t(b"{}", "a.json", None).as_deref(), Some("application/json"));
        // The sample ends inside a two-byte character.
        let long = format!("a{}", "ї".repeat(40_000));
        assert_eq!(t(long.as_bytes(), "a.txt", None).as_deref(), Some("text/plain; charset=utf-8"));
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn a_dollar_means_a_group_only_when_there_is_one() {
        let run = |pat: &str, rep: &str, text: &str| {
            let re = regex::bytes::Regex::new(pat).unwrap();
            let rep = group_refs(&re, rep);
            String::from_utf8(re.replace_all(text.as_bytes(), &rep[..]).into_owned()).unwrap()
        };
        assert_eq!(run("a(b)", "$1st", "ab"), "bst");
        assert_eq!(run("a(b)", "${1}st", "ab"), "bst");
        assert_eq!(run("a(b)", "$10", "ab"), "b0");
        assert_eq!(run("a(b)", "$0!", "ab"), "ab!");
        assert_eq!(run("\\d+", "$5.00", "price 7"), "price $5.00");
        assert_eq!(run("a", "$USD ${x} $", "a"), "$USD ${x} $");
        assert_eq!(run("a", "$$1", "a"), "$1");
        assert_eq!(run("(?P<w>a)", "$w-${w}", "a"), "a-a");
        assert_eq!(run("a", "ціна $є", "a"), "ціна $є");
    }

    fn rule(id: u32, action: MockAction) -> MockRule {
        MockRule {
            id,
            enabled: true,
            name: String::new(),
            apps: vec![],
            hosts: vec!["api.example.com".into()],
            path: None,
            methods: vec![],
            https_only: false,
            query: None,
            action,
            status: None,
            headers: vec![],
            header_ops: vec![],
            method: None,
            new_path: None,
            query_ops: vec![],
            body: MockBody { kind: MockBodyKind::Keep, inline: vec![], file: None, replacements: vec![] },
            delay_ms: 0,
            hits: 0,
            last_hit_ms: None,
            shadowed_by: None,
        }
    }

    fn set(m: &Mocks, rules: Vec<MockRule>) -> Result<MockSettings, String> {
        m.set_settings(MockSettings { enabled: true, rules })
    }

    fn op(kind: MockOpKind, name: &str, value: &str) -> MockOp {
        MockOp { kind, name: name.into(), value: value.into() }
    }

    fn file_rule(id: u32, file_id: &str) -> MockRule {
        let mut r = rule(id, MockAction::Mock);
        r.body = MockBody {
            kind: MockBodyKind::File,
            inline: vec![],
            file: Some(MockFileRef { id: file_id.into(), name: "a.json".into(), mime: None, size: 0 }),
            replacements: vec![],
        };
        r
    }

    #[test]
    fn invalid_rules_are_refused_with_the_rule_named() {
        let (m, _dir) = fresh();
        let bad = |f: &dyn Fn(&mut MockRule), action: MockAction| {
            let mut r = rule(5, action);
            f(&mut r);
            set(&m, vec![r]).expect_err("refused")
        };
        assert!(bad(&|r| r.status = Some(101), MockAction::Mock).starts_with("Rule 5: status"));
        assert!(bad(&|r| r.status = Some(600), MockAction::RewriteResponse).contains("200 to 599"));
        assert!(bad(&|r| r.delay_ms = 60_001, MockAction::Mock).contains("60 s"));
        assert!(bad(&|r| r.name = "x".repeat(201), MockAction::Mock).contains("200 characters"));
        assert!(bad(&|r| r.headers = vec![Header { name: "x-a".into(), value: "a\r\nb: c".into() }], MockAction::Mock).contains("line break"));
        assert!(bad(&|r| r.headers = vec![Header { name: "bad name".into(), value: "1".into() }], MockAction::Mock).contains("Invalid header name"));
        for locked in ["content-length", "Transfer-Encoding", "host", "connection"] {
            assert!(bad(&|r| r.header_ops = vec![op(MockOpKind::Set, locked, "1")], MockAction::RewriteRequest).contains("cannot be changed"), "{locked}");
        }
        assert!(bad(&|r| r.header_ops = vec![op(MockOpKind::Set, "content-length", "1")], MockAction::RewriteResponse).contains("cannot be changed"));
        assert!(bad(&|r| r.header_ops = vec![op(MockOpKind::Add, "x-a", "1\n2")], MockAction::RewriteResponse).contains("line break"));
        assert!(bad(&|r| r.header_ops = vec![op(MockOpKind::Set, ":path", "/")], MockAction::RewriteRequest).contains("not a header"));
        assert!(bad(&|r| r.method = Some("G ET".into()), MockAction::RewriteRequest).contains("invalid method"));
        assert!(bad(&|r| r.method = Some("CONNECT".into()), MockAction::RewriteRequest).contains("invalid method"));
        assert!(bad(&|r| r.new_path = Some("/a?b=1".into()), MockAction::RewriteRequest).contains("new path"));
        assert!(bad(&|r| r.new_path = Some("relative".into()), MockAction::RewriteRequest).contains("new path"));
        assert!(bad(&|r| r.query_ops = vec![op(MockOpKind::Set, "a", "x\ny")], MockAction::RewriteRequest).contains("control"));
        assert!(bad(&|r| r.body = MockBody { kind: MockBodyKind::Inline, inline: vec![0; INLINE_MAX + 1], file: None, replacements: vec![] }, MockAction::Mock).contains("1 MB"));
        let fr = |find: &str, regex: bool| MockBody {
            kind: MockBodyKind::FindReplace,
            inline: vec![],
            file: None,
            replacements: vec![MockReplace { find: find.into(), replace: "x".into(), regex, ignore_case: false }],
        };
        assert!(bad(&|r| r.body = fr("a", false), MockAction::Mock).contains("whole body"));
        assert!(bad(&|r| r.body = fr("(", true), MockAction::RewriteResponse).contains("regular expression"));
        assert!(bad(&|r| r.body = fr("", false), MockAction::RewriteResponse).contains("empty"));
        assert!(bad(&|r| r.body = MockBody { kind: MockBodyKind::FindReplace, inline: vec![], file: None, replacements: vec![] }, MockAction::RewriteResponse).contains("1 to"));
        assert!(bad(&|r| r.body.kind = MockBodyKind::File, MockAction::Mock).contains("no body file"));
        // Two rules with one id; too many rules.
        assert!(set(&m, vec![rule(1, MockAction::Mock), rule(1, MockAction::Mock)]).unwrap_err().contains("id 1"));
        assert!(set(&m, (1..=MAX_RULES as u32 + 1).map(|i| rule(i, MockAction::Mock)).collect()).is_err());
        // Nothing was kept from the refused ones.
        assert!(m.settings().rules.is_empty());
        // id 0 gets a new one; patterns are trimmed.
        let mut r = rule(0, MockAction::Mock);
        r.hosts = vec![" a.example ".into(), " ".into()];
        let kept = set(&m, vec![rule(3, MockAction::Mock), r]).unwrap();
        assert_eq!(kept.rules[1].id, 4);
        assert_eq!(kept.rules[1].hosts, vec!["a.example".to_string()]);
        assert!(m.active());
        assert_eq!(m.validate_rule(rule(9, MockAction::RewriteResponse)), None);
    }

    #[test]
    fn a_body_file_must_be_in_the_mocks_folder() {
        let (m, dir) = fresh();
        let files = dir.join(FILES_DIR);
        std::fs::write(files.join("mgoodfile0001"), b"{}").unwrap();
        std::fs::write(dir.join("secret"), b"x").unwrap();
        std::fs::write(files.join("short"), b"x").unwrap();
        // Rules can name only ids: no paths.
        for id in ["../secret", "../../etc/passwd", "/etc/passwd", "mgood/../x", "a.b.c.d.e.f", ""] {
            assert!(set(&m, vec![file_rule(1, id)]).unwrap_err().contains("invalid body file id"), "{id}");
        }
        // Adopting a file: only one right in the folder, with an id for a name.
        let outside = dir.join("secret");
        assert!(m.adopt_file(outside.to_str().unwrap(), "x", None).unwrap_err().contains("not in the mocks folder"));
        assert!(m.adopt_file(files.join("../secret").to_str().unwrap(), "x", None).unwrap_err().contains("not in the mocks folder"));
        assert!(m.adopt_file("/etc/passwd", "x", None).is_err());
        assert!(m.adopt_file(files.join("short").to_str().unwrap(), "x", None).unwrap_err().contains("body file name"));
        #[cfg(unix)]
        {
            std::os::unix::fs::symlink(&outside, files.join("mlinkout00001")).unwrap();
            assert!(m.adopt_file(files.join("mlinkout00001").to_str().unwrap(), "x", None).unwrap_err().contains("not in the mocks folder"));
            // A link planted in the folder is not a body file either.
            assert!(set(&m, vec![file_rule(1, "mlinkout00001")]).unwrap_err().contains("missing"));
        }
        let f = m.adopt_file(files.join("mgoodfile0001").to_str().unwrap(), "C:\\Users\\me\\data.json", Some("application/json".into())).unwrap();
        assert_eq!((f.id.as_str(), f.name.as_str(), f.mime.as_deref(), f.size), ("mgoodfile0001", "data.json", Some("application/json"), 2));
        // A rule on it; on a missing file only while off.
        let kept = set(&m, vec![file_rule(1, "mgoodfile0001")]).unwrap();
        assert_eq!(kept.rules[0].body.file.as_ref().unwrap().size, 2);
        assert!(set(&m, vec![file_rule(2, "mmissing00001")]).unwrap_err().contains("missing"));
        let mut off = file_rule(2, "mmissing00001");
        off.enabled = false;
        set(&m, vec![off]).unwrap();
        // Deleting the rule deleted its file.
        assert!(!files.join("mgoodfile0001").exists());
    }

    #[test]
    fn a_rule_that_never_applies_names_the_one_before_it() {
        let m = Mocks::new();
        let path = |r: &mut MockRule, kind, p: &str| r.path = Some(PathMatch { kind, pattern: p.into() });
        let mut a = rule(1, MockAction::RewriteResponse);
        a.status = Some(200);
        path(&mut a, PathMatchKind::Prefix, "/v3/catalog");
        let mut b = a.clone();
        b.id = 2;
        let by = |rules: &[&MockRule]| -> Vec<Option<u32>> {
            let s = set(&m, rules.iter().map(|r| (*r).clone()).collect()).unwrap();
            // The counters and this are the core's: not kept when they come back.
            assert_eq!(set(&m, s.rules.clone()).unwrap(), s);
            s.rules.iter().map(|r| r.shadowed_by).collect()
        };
        assert_eq!(by(&[&a, &b]), [None, Some(1)]);
        assert_eq!(by(&[&b, &a]), [None, Some(2)]);
        // Off rules shadow nothing and are not shadowed.
        let mut off = a.clone();
        off.enabled = false;
        assert_eq!(by(&[&off, &b]), [None, None]);
        assert_eq!(by(&[&b, &off]), [None, None]);
        // The first may take only a part: the second still applies to the rest.
        let mut narrow = a.clone();
        path(&mut narrow, PathMatchKind::Prefix, "/v3/catalog/one");
        assert_eq!(by(&[&narrow, &b]), [None, None]);
        assert_eq!(by(&[&b, &narrow]), [None, Some(2)]);
        // Another route, another host, a query the other does not ask for.
        let mut other = b.clone();
        path(&mut other, PathMatchKind::Prefix, "/v3/feed");
        assert_eq!(by(&[&a, &other]), [None, None]);
        other = b.clone();
        other.hosts = vec!["b.example.com".into()];
        assert_eq!(by(&[&a, &other]), [None, None]);
        let mut asks = b.clone();
        asks.query = Some(QueryMatch { name: "id".into(), value: None });
        assert_eq!(by(&[&a, &asks]), [None, Some(1)]);
        let mut five = asks.clone();
        five.id = 3;
        five.query = Some(QueryMatch { name: "id".into(), value: Some("5".into()) });
        assert_eq!(by(&[&asks, &five, &a]), [None, Some(2), None]);
        assert_eq!(by(&[&five, &asks]), [None, None]);
        // Another kind of rule works beside it, but a Mock leaves no response to rewrite, wherever it is.
        let mut req = rule(4, MockAction::RewriteRequest);
        req.delay_ms = 5;
        assert_eq!(by(&[&req, &a]), [None, None]);
        let mock = rule(5, MockAction::Mock);
        assert_eq!(by(&[&a, &mock]), [Some(5), None]);
        let v = settings_to_json(&m.settings(), true);
        assert_eq!(v["rules"][0]["shadowedBy"], json!(5));
        assert!(settings_to_json(&m.settings(), false)["rules"][0].get("shadowedBy").is_none());
    }

    #[test]
    fn query_matching_and_changes() {
        let q = |name: &str, value: Option<&str>| QueryMatch { name: name.into(), value: value.map(str::to_owned) };
        assert!(query_matches(Some(&q("id", None)), "/a?x=1&id=5"));
        assert!(query_matches(Some(&q("id", Some("5"))), "/a?id=5"));
        assert!(query_matches(Some(&q("q", Some("hello world"))), "/a?q=hello+world"));
        assert!(query_matches(Some(&q("q", Some("he*"))), "/a?q=hello%20there"));
        assert!(query_matches(Some(&q("flag", None)), "/a?flag"));
        assert!(!query_matches(Some(&q("id", Some("5"))), "/a?id=6"));
        assert!(!query_matches(Some(&q("id", None)), "/a"));
        assert!(query_matches(None, "/a"));

        let ops = vec![op(MockOpKind::Set, "a", "9"), op(MockOpKind::Remove, "b", ""), op(MockOpKind::Add, "c", "x y&z")];
        assert_eq!(apply_query_ops(Some("a=1&b=2&a=3&d=%20"), &ops).as_deref(), Some("a=9&d=%20&c=x%20y%26z"));
        assert_eq!(apply_query_ops(None, &[op(MockOpKind::Set, "k", "v")]).as_deref(), Some("k=v"));
        assert_eq!(apply_query_ops(Some("b=1"), &[op(MockOpKind::Remove, "b", "")]), None);
        assert_eq!(apply_query_ops(Some("keep=%41"), &[]).as_deref(), Some("keep=%41"));
        assert_eq!(query_escape("100%"), "100%25");
        assert_eq!(query_escape("%41ok"), "%41ok");
    }

    #[test]
    fn find_and_replace_text_and_regex() {
        let c = |find: &str, rep: &str, regex: bool, ignore_case: bool| {
            let pattern = if regex { find.to_string() } else { regex::escape(find) };
            CReplace {
                re: regex::bytes::RegexBuilder::new(&pattern).case_insensitive(ignore_case).build().unwrap(),
                rep: rep.as_bytes().to_vec(),
                expand: regex,
            }
        };
        let run = |data: &str, reps: Vec<CReplace>| String::from_utf8(replace_all(data.as_bytes().to_vec(), &reps).unwrap().0).unwrap();
        assert_eq!(run(r#"{"id":1,"id":22}"#, vec![c(r#""id":(\d+)"#, r#""id":"$1""#, true, false)]), r#"{"id":"1","id":"22"}"#);
        assert_eq!(run("a.b.c", vec![c(".", "$1", false, false)]), "a$1b$1c", "text: no groups, dots are dots");
        assert_eq!(run("Admin ADMIN", vec![c("admin", "user", false, true)]), "user user");
        assert_eq!(run("x", vec![c("x", "yy", false, false), c("y", "z", false, false)]), "zz", "in order");
        assert!(!replace_all(b"abc".to_vec(), &[c("zzz", "y", false, false)]).unwrap().1);
        // Growth past the limit stops.
        assert!(replace_all(vec![b'a'; 1024], &[c("a", &"b".repeat(DECODED_MAX / 1000), false, false)]).is_none());
    }

    #[test]
    fn decoding_is_limited() {
        let mut e = flate2::write::GzEncoder::new(Vec::new(), flate2::Compression::default());
        std::io::Write::write_all(&mut e, &vec![0u8; 1024 * 1024]).unwrap();
        let packed = e.finish().unwrap();
        assert_eq!(decode_limited(&packed, Some("gzip"), 2 * 1024 * 1024).unwrap().len(), 1024 * 1024);
        assert!(decode_limited(&packed, Some("gzip"), 1024).is_none(), "a bomb stops at the limit");
        assert!(decode_limited(b"x", Some("compress"), 10).is_none());
        assert_eq!(decode_limited(b"plain", None, 10).unwrap(), b"plain");
        assert!(decode_limited(b"garbage", Some("gzip"), 100).is_none());
    }

    #[test]
    fn json_round_trip_export_and_import() {
        let (m, dir) = fresh();
        std::fs::write(dir.join(FILES_DIR).join("mfileexport01"), b"abc").unwrap();
        let mut r1 = rule(1, MockAction::RewriteRequest);
        r1.name = "Rewrite".into();
        r1.methods = vec!["POST".into()];
        r1.path = Some(PathMatch { kind: PathMatchKind::Glob, pattern: "/v1/*".into() });
        r1.query = Some(QueryMatch { name: "id".into(), value: Some("5".into()) });
        r1.method = Some("PUT".into());
        r1.new_path = Some("/v2".into());
        r1.query_ops = vec![op(MockOpKind::Add, "x", "1")];
        r1.header_ops = vec![op(MockOpKind::Remove, "x-a", "")];
        r1.body = MockBody {
            kind: MockBodyKind::FindReplace,
            inline: vec![],
            file: None,
            replacements: vec![MockReplace { find: "a(b)".into(), replace: "$1".into(), regex: true, ignore_case: true }],
        };
        r1.delay_ms = 1500;
        let mut r2 = rule(2, MockAction::Mock);
        r2.status = Some(404);
        r2.headers = vec![Header { name: "content-type".into(), value: "application/octet-stream".into() }];
        r2.body = MockBody { kind: MockBodyKind::Inline, inline: vec![0, 159, 146, 150], file: None, replacements: vec![] };
        let mut r3 = file_rule(3, "mfileexport01");
        r3.hosts = vec!["files.example.com".into()]; // or the mock before it would shadow it
        let kept = set(&m, vec![r1, r2, r3]).unwrap();
        let back = settings_from_json(&settings_to_json(&kept, true)).unwrap();
        assert_eq!(back, MockSettings { enabled: true, rules: kept.rules.clone() });

        // Saved on disk and read again at start.
        let again = Mocks::new();
        again.load(&dir);
        assert_eq!(again.settings().rules, kept.rules);

        // Export to another device without the file: the file rule comes off, the others work.
        let export = m.export();
        assert!(export.contains("\"format\": \"httpsapsan-mocks\""));
        let (other, _odir) = fresh();
        set(&other, vec![rule(1, MockAction::Mock)]).unwrap();
        let r = other.import(&export, false).unwrap();
        assert_eq!(r.added, 3);
        assert_eq!(r.missing_files, vec![4]);
        let s = other.settings();
        assert_eq!(s.rules.iter().map(|r| r.id).collect::<Vec<_>>(), vec![1, 2, 3, 4]);
        assert!(!s.rules[3].enabled && s.rules[3].body.file.is_some());
        assert_eq!(s.rules[2].body.inline, vec![0, 159, 146, 150]);
        // Replace keeps the export's ids.
        let r = other.import(&export, true).unwrap();
        assert_eq!(r.missing_files, vec![3]);
        assert_eq!(other.settings().rules.iter().map(|r| r.id).collect::<Vec<_>>(), vec![1, 2, 3]);
        // Broken imports change nothing.
        assert!(other.import("{", false).is_err());
        assert!(other.import(r#"{"rules":[{"id":1,"action":"explode"}]}"#, false).unwrap_err().contains("unknown action"));
        assert_eq!(other.settings().rules.len(), 3);
    }

    #[test]
    fn broken_saved_rules_are_dropped_at_start() {
        let (_, dir) = fresh();
        std::fs::write(
            dir.join(RULES_FILE),
            r#"{"enabled":true,"rules":[{"id":1,"status":42},{"id":2,"action":"mock","body":{"kind":"file","file":{"id":"mgonegone0001"}}},{"id":3,"action":"mock","body":{"kind":"inline","inlineText":"hi"}}]}"#,
        )
        .unwrap();
        let m = Mocks::new();
        m.load(&dir);
        let s = m.settings();
        assert_eq!(s.rules.iter().map(|r| (r.id, r.enabled)).collect::<Vec<_>>(), vec![(2, false), (3, true)]);
        assert!(m.active());
    }

    #[tokio::test]
    async fn uploads_are_written_as_they_come() {
        let (m, dir) = fresh();
        let body = Chunks((0..10).map(|i| Bytes::from(vec![i as u8; 100_000])).collect());
        let f = m.store_upload(body, "../../x.png", Some("image/png\r\nX: 1".into()), None).await.unwrap();
        assert_eq!(f.size, 1_000_000);
        assert_eq!(f.name, "x.png");
        assert_eq!(f.mime.as_deref(), Some("image/png"), "a bad type is replaced by a guess from the name");
        let data = std::fs::read(dir.join(FILES_DIR).join(&f.id)).unwrap();
        assert_eq!(data.len(), 1_000_000);
        assert_eq!(data[999_999], 9);
        // Declared too large: refused before reading.
        let r = m.store_upload(http_body_util::Full::new(Bytes::from_static(b"x")), "a", None, Some(FILE_MAX + 1)).await;
        assert!(matches!(r, Err(UploadError::TooLarge)));
        // No half-written files are left.
        assert!(std::fs::read_dir(dir.join(FILES_DIR)).unwrap().flatten().all(|e| !e.file_name().to_string_lossy().starts_with(PART_PREFIX)));
    }

    /// A pattern that matches between every two bytes, with a long replacement, stops at the
    /// limit as the result grows, not after it was built whole.
    #[test]
    fn replacing_everywhere_stops_at_the_limit_as_it_grows() {
        let re = |p: &str, rep: usize, expand: bool| CReplace { re: regex::bytes::Regex::new(p).unwrap(), rep: vec![b'z'; rep], expand };
        let data = vec![b'a'; 1024 * 1024];
        assert!(replace_all(data.clone(), &[re("x*", 1500, true)]).is_none());
        assert!(replace_all(data.clone(), &[re("x*", 1500, false)]).is_none());
        assert!(replace_all(data.clone(), &[re("a", 100, false)]).is_none());
        // Small growth is fine; empty matches insert between bytes as the regex crate does.
        assert_eq!(replace_all(b"ab".to_vec(), &[re("x*", 1, false)]).unwrap().0, b"zazbz");
        assert_eq!(replace_all(b"ab".to_vec(), &[re("x*", 1, true)]).unwrap().0, b"zazbz");
        // Long texts are refused when the rule is saved.
        let (m, _dir) = fresh();
        let mut r = rule(1, MockAction::RewriteResponse);
        r.body = MockBody {
            kind: MockBodyKind::FindReplace,
            inline: vec![],
            file: None,
            replacements: vec![MockReplace { find: "a".into(), replace: "b".repeat(REPLACE_TEXT_MAX + 1), regex: false, ignore_case: false }],
        };
        assert!(set(&m, vec![r]).unwrap_err().contains("64 KB"));
    }

    #[test]
    fn rewritten_urls_always_parse() {
        let q = apply_query_ops(Some("x=1"), &[op(MockOpKind::Set, "filter", r#"{"id":5} <a|b> `^[]\"#)]).unwrap();
        assert_eq!(q, "x=1&filter=%7B%22id%22:5%7D%20%3Ca%7Cb%3E%20%60%5E%5B%5D%5C");
        assert!(format!("/q/a?{q}").parse::<Uri>().is_ok());
        assert!(format!("http://h{}", format!("/q/a?{q}")).parse::<Uri>().is_ok());
        let (m, _dir) = fresh();
        for bad in ["/a\"b", "/a<b>", "/a{b}", "/a|b", "/a\\b", "/a^b", "/a`b", "/a[b]", "/a b"] {
            let mut r = rule(1, MockAction::RewriteRequest);
            r.new_path = Some(bad.into());
            assert!(set(&m, vec![r]).unwrap_err().contains("new path"), "{bad}");
        }
        let mut r = rule(1, MockAction::RewriteRequest);
        r.new_path = Some(" /v2/a%20b;x=1@c ".into());
        let kept = set(&m, vec![r]).unwrap();
        assert_eq!(kept.rules[0].new_path.as_deref(), Some("/v2/a%20b;x=1@c"));
    }

    /// A rule of a newer version (an unknown action) is dropped alone at start: the others and
    /// their body files stay, and a copy of the file is kept.
    #[test]
    fn an_unreadable_saved_rule_does_not_take_the_others_with_it() {
        let (_, dir) = fresh();
        let files = dir.join(FILES_DIR);
        for id in ["mgoodfile0001", "mremotefile01"] {
            std::fs::write(files.join(id), b"{}").unwrap();
            let old = SystemTime::now() - Duration::from_secs(2 * 60 * 60);
            std::fs::File::options().write(true).open(files.join(id)).unwrap().set_modified(old).unwrap();
        }
        std::fs::write(
            dir.join(RULES_FILE),
            r#"{"enabled":true,"rules":[{"id":1,"action":"mock","body":{"kind":"file","file":{"id":"mgoodfile0001"}}},{"id":2,"action":"mapRemote","body":{"kind":"file","file":{"id":"mremotefile01"}}},{"id":3,"delayMs":"x"}]}"#,
        )
        .unwrap();
        let m = Mocks::new();
        m.load(&dir);
        assert_eq!(m.settings().rules.iter().map(|r| r.id).collect::<Vec<_>>(), vec![1]);
        assert!(files.join("mgoodfile0001").exists());
        assert!(files.join("mremotefile01").exists(), "the dropped rule's file stays");
        assert!(dir.join("mocks.json.bad").exists());
        // A change saves the rules that were read; the dropped rule's file still stays.
        set(&m, m.settings().rules).unwrap();
        assert!(files.join("mremotefile01").exists());

        // A file that is not rules at all: nothing is deleted.
        let (_, dir) = fresh();
        let files = dir.join(FILES_DIR);
        std::fs::write(files.join("mgoodfile0002"), b"{}").unwrap();
        let old = SystemTime::now() - Duration::from_secs(2 * 60 * 60);
        std::fs::File::options().write(true).open(files.join("mgoodfile0002")).unwrap().set_modified(old).unwrap();
        std::fs::write(dir.join(RULES_FILE), r#"{"rules":{"broken":true}}"#).unwrap();
        let m = Mocks::new();
        m.load(&dir);
        assert!(m.settings().rules.is_empty());
        set(&m, vec![]).unwrap();
        assert!(files.join("mgoodfile0002").exists());
        assert!(dir.join("mocks.json.bad").exists());
    }

    #[tokio::test]
    async fn uploads_at_the_same_time_share_the_space() {
        let (m, _dir) = fresh();
        // Another write holds all but 150 bytes.
        *m.reserved.lock() = DIR_MAX - 150;
        let small = Chunks((0..1).map(|_| Bytes::from(vec![1u8; 100])).collect());
        let f = m.store_upload(small, "a", None, None).await.unwrap();
        assert_eq!(f.size, 100);
        let big = Chunks((0..1).map(|_| Bytes::from(vec![1u8; 100])).collect());
        assert!(matches!(m.store_upload(big, "b", None, None).await, Err(UploadError::NoSpace)));
        assert!(matches!(m.store_upload(Chunks(Default::default()), "c", None, Some(100)).await, Err(UploadError::NoSpace)));
        // What the uploads reserved is given back.
        assert_eq!(*m.reserved.lock(), DIR_MAX - 150);
        *m.reserved.lock() = 0;
    }

    #[test]
    fn inline_bodies_have_a_total_limit_and_unused_body_fields_are_dropped() {
        let (m, _dir) = fresh();
        let big = |id: u32| {
            let mut r = rule(id, MockAction::Mock);
            r.body = MockBody { kind: MockBodyKind::Inline, inline: vec![b'a'; INLINE_MAX], file: None, replacements: vec![] };
            r
        };
        let n = (INLINE_TOTAL_MAX / INLINE_MAX) as u32;
        set(&m, (1..=n).map(big).collect()).unwrap();
        assert!(set(&m, (1..=n + 1).map(big).collect()).unwrap_err().contains("save big bodies as files"));
        let mut r = rule(1, MockAction::RewriteResponse);
        r.body = MockBody {
            kind: MockBodyKind::Keep,
            inline: b"left from inline".to_vec(),
            file: Some(MockFileRef { id: "mleftover0001".into(), name: "x".into(), mime: None, size: 1 }),
            replacements: vec![MockReplace { find: "a".into(), replace: "b".into(), regex: false, ignore_case: false }],
        };
        let kept = set(&m, vec![r]).unwrap();
        assert_eq!(kept.rules[0].body, MockBody { kind: MockBodyKind::Keep, inline: vec![], file: None, replacements: vec![] });
    }

    /// A body in ready chunks.
    struct Chunks(std::collections::VecDeque<Bytes>);
    impl Body for Chunks {
        type Data = Bytes;
        type Error = std::convert::Infallible;
        fn poll_frame(mut self: Pin<&mut Self>, _: &mut Context<'_>) -> Poll<Option<Result<Frame<Bytes>, Self::Error>>> {
            Poll::Ready(self.0.pop_front().map(|b| Ok(Frame::data(b))))
        }
    }
}
