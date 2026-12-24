//! One request of a Postman collection as something to edit and send, and back again.
//!
//! The Postman document stays what is kept: reading makes a [`SavedRequest`] out of the many forms
//! the format allows, writing changes only the parts that were edited. What the format has no place
//! for (a body that is not text, "HTTP/1.1 only") goes into [`INTERNAL`], which an export leaves out.

use std::collections::{HashMap, VecDeque};

use base64::{engine::general_purpose::STANDARD, Engine as _};
use md5::{Digest, Md5};
use serde_json::{json, Map, Value};

use crate::api::model::{ComposeRequest, Header};
use crate::mock::{decode_limited, percent_decode_bytes};
use crate::postman::{skip_header, text_body_json, url_json};

/// The key of a request that holds what Postman has no place for.
pub const INTERNAL: &str = "_httpsapsan";
/// The most a body may grow to when its Content-Encoding is removed.
const MAX_BODY: usize = 20 * 1024 * 1024;
const MAX_PARTS: usize = 10_000;

#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct SavedHeader {
    pub name: String,
    pub value: String,
    pub disabled: bool,
}

/// A request in the form the composer edits; unlike [`ComposeRequest`] it knows disabled headers.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct SavedRequest {
    pub method: String,
    pub url: String,
    pub headers: Vec<SavedHeader>,
    pub body: Vec<u8>,
    pub http1_only: bool,
    /// The disabled query parameters, which the URL does not show. None from an editor that does
    /// not know of them: those there stay.
    pub query_off: Option<Vec<(String, String)>>,
}

impl From<ComposeRequest> for SavedRequest {
    fn from(c: ComposeRequest) -> Self {
        SavedRequest {
            method: c.method,
            url: c.url,
            headers: c.headers.into_iter().map(|h| SavedHeader { name: h.name, value: h.value, disabled: false }).collect(),
            body: c.body,
            http1_only: c.http1_only,
            query_off: None,
        }
    }
}

impl SavedRequest {
    /// The request as it is sent: without its disabled headers.
    pub fn compose(self) -> ComposeRequest {
        ComposeRequest {
            method: self.method,
            url: self.url,
            headers: self
                .headers
                .into_iter()
                .filter(|h| !h.disabled)
                .map(|h| Header { name: h.name, value: h.value })
                .collect(),
            body: self.body,
            http1_only: self.http1_only,
        }
    }

    /// The method in capitals, no blank header rows; an error for what no request could have.
    /// The URL may still hold variables, so its scheme is only looked at when it is sent.
    pub fn checked(mut self) -> Result<Self, String> {
        self.method = self.method.trim().to_ascii_uppercase();
        self.url = self.url.trim().to_string();
        if self.method.len() > 40 || http::Method::from_bytes(self.method.as_bytes()).is_err() {
            return Err("The method is not valid".into());
        }
        if self.url.is_empty() {
            return Err("The request has no URL".into());
        }
        if self.url.chars().any(char::is_control) {
            return Err("The URL has a line break or another control character".into());
        }
        self.headers.retain(|h| !h.name.trim().is_empty());
        for h in &mut self.headers {
            h.name = h.name.trim().to_string();
            if h.name.chars().any(char::is_control) || h.value.contains(['\r', '\n', '\0']) {
                return Err(format!("The header {} has a line break in it", h.name.escape_debug()));
            }
        }
        Ok(self)
    }

    /// The value of an enabled header.
    pub fn header(&self, name: &str) -> Option<&str> {
        self.headers.iter().find(|h| !h.disabled && h.name.eq_ignore_ascii_case(name)).map(|h| h.value.as_str())
    }

    fn set_header(&mut self, name: &str, value: String) {
        match self.headers.iter_mut().find(|h| !h.disabled && h.name.eq_ignore_ascii_case(name)) {
            Some(h) => h.value = value,
            None => self.headers.push(SavedHeader { name: name.into(), value, disabled: false }),
        }
    }

    /// The same for two captures of one request: method, URL and body, whose multipart boundary
    /// is another one each time.
    pub fn fingerprint(&self) -> [u8; 16] {
        let mut h = Md5::new();
        h.update(self.method.as_bytes());
        h.update([0]);
        h.update(self.url.as_bytes());
        h.update([0]);
        let boundary = self.header("content-type").and_then(boundary_of);
        match boundary.as_deref().and_then(|b| parse_multipart(&self.body, b)) {
            Some(parts) => {
                for (head, data) in parts {
                    h.update((head.len() as u64).to_le_bytes());
                    h.update(head);
                    h.update((data.len() as u64).to_le_bytes());
                    h.update(data);
                }
            }
            None => h.update(&self.body),
        }
        h.finalize().into()
    }
}

/// What of a request could not be read: file contents a collection only names.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct Notes {
    pub file_fields: bool,
    pub file_body: bool,
}

/// Any JSON value where the format wants a text: numbers and flags as they are written.
pub fn text(v: &Value) -> String {
    match v {
        Value::String(s) => s.clone(),
        Value::Null => String::new(),
        v => v.to_string(),
    }
}

fn is_set(v: &Value, key: &str) -> bool {
    v[key].as_bool() == Some(true)
}

// ---------------------------------------------------------------- URLs

/// A URL that may start with a variable: "{{base}}/a?b" has no scheme and "{{base}}" as authority.
pub struct UrlParts<'a> {
    pub scheme: Option<&'a str>,
    pub authority: &'a str,
    pub path: &'a str,
    pub query: Option<&'a str>,
    pub hash: Option<&'a str>,
}

pub fn split_url(url: &str) -> UrlParts<'_> {
    let (scheme, rest) = match url.find(['/', '?', '#']) {
        // "://" further on belongs to the path or the query.
        Some(i) if i > 0 && url[..i].ends_with(':') && url[i..].starts_with("//") => (Some(&url[..i - 1]), &url[i + 2..]),
        _ => (None, url),
    };
    let (rest, hash) = rest.split_once('#').map_or((rest, None), |(r, h)| (r, Some(h)));
    let (rest, query) = rest.split_once('?').map_or((rest, None), |(r, q)| (r, Some(q)));
    let at = rest.find('/').unwrap_or(rest.len());
    UrlParts { scheme, authority: &rest[..at], path: &rest[at..], query, hash }
}

fn without_user(authority: &str) -> &str {
    authority.rsplit_once('@').map_or(authority, |(_, h)| h)
}

/// The host of a URL in lower case, without name, password and port.
pub fn host_of(url: &str) -> String {
    let host = without_user(split_url(url).authority);
    let host = match host.rsplit_once(':') {
        Some((h, p)) if p.bytes().all(|b| b.is_ascii_digit()) && (!h.contains(':') || h.ends_with(']')) => h,
        _ => host,
    };
    // A name in {{..}} stays as written: variables tell capitals apart.
    if host.contains("{{") { host.to_string() } else { host.to_ascii_lowercase() }
}

/// "METHOD /path", the name of a request that was given none.
pub fn default_name(method: &str, url: &str) -> String {
    let path = split_url(url).path;
    format!("{method} {}", if path.is_empty() { "/" } else { path })
}

fn read_url(v: &Value) -> String {
    match v {
        Value::String(s) => s.trim().to_string(),
        Value::Object(_) => match v["raw"].as_str().map(str::trim) {
            Some(raw) if !raw.is_empty() => raw.to_string(),
            _ => url_from_parts(v),
        },
        _ => String::new(),
    }
}

/// A list of texts, or of `{value}` as the path may have it, put together; a text as it is.
fn joined(v: &Value, by: &str) -> String {
    match v {
        Value::Array(a) => a
            .iter()
            .map(|s| if s.is_object() { text(&s["value"]) } else { text(s) })
            .collect::<Vec<_>>()
            .join(by),
        v => text(v),
    }
}

fn url_from_parts(v: &Value) -> String {
    let mut url = String::new();
    let protocol = text(&v["protocol"]);
    if !protocol.is_empty() {
        url.push_str(protocol.trim_end_matches("://"));
        url.push_str("://");
    }
    url.push_str(&joined(&v["host"], "."));
    let port = text(&v["port"]);
    if !port.is_empty() {
        url.push(':');
        url.push_str(&port);
    }
    let path = joined(&v["path"], "/");
    if !path.is_empty() {
        if !path.starts_with('/') {
            url.push('/');
        }
        url.push_str(&path);
    }
    let mut mark = '?';
    for q in v["query"].as_array().into_iter().flatten().filter(|q| !is_set(q, "disabled")) {
        url.push(mark);
        mark = '&';
        url.push_str(&text(&q["key"]));
        if !q["value"].is_null() {
            url.push('=');
            url.push_str(&text(&q["value"]));
        }
    }
    let hash = text(&v["hash"]);
    if !hash.is_empty() {
        url.push('#');
        url.push_str(&hash);
    }
    url
}

/// The disabled query parameters of a URL.
pub fn query_off(url: &Value) -> Vec<(String, String)> {
    let query = url["query"].as_array().into_iter().flatten();
    query.filter(|q| is_set(q, "disabled")).map(|q| (text(&q["key"]), text(&q["value"]))).collect()
}

/// A new URL in the place of `old`: the values of path variables, which the URL itself does not
/// show, stay. So do the disabled query parameters, unless `off` lists them anew.
fn write_url(old: &Value, url: &str, off: Option<&[(String, String)]>) -> Value {
    let p = split_url(url);
    let host = without_user(p.authority);
    let plain = format!("{}://{host}/{}", p.scheme.unwrap_or("https"), p.query.map(|q| format!("?{q}")).unwrap_or_default());
    let mut v = url_json(&plain);
    v["raw"] = json!(url);
    // Every part of the path, also the empty one a slash at the end makes.
    v["path"] = json!(p.path.strip_prefix('/').map(|s| s.split('/').collect::<Vec<_>>()).unwrap_or_default());
    // Postman puts the URL together from its parts: "https://{{base}}" would have two schemes.
    if let (None, Some(o)) = (p.scheme, v.as_object_mut()) {
        o.remove("protocol");
    }
    if let Some((ip, port)) = host.strip_prefix('[').and_then(|h| h.split_once(']')) {
        v["host"] = json!([format!("[{ip}]")]);
        set(&mut v, "port", port.strip_prefix(':').map(|p| json!(p)));
    }
    if let Some((user, _)) = p.authority.rsplit_once('@') {
        let (user, password) = user.split_once(':').unwrap_or((user, ""));
        v["auth"] = json!({ "user": user, "password": password });
    }
    if let Some(h) = p.hash {
        v["hash"] = json!(h);
    }
    if old["variable"].is_array() {
        v["variable"] = old["variable"].clone();
    }
    let mut before: Vec<Value> = old["query"].as_array().into_iter().flatten().cloned().collect();
    if let Some(query) = v.get_mut("query").and_then(Value::as_array_mut) {
        keep_rest(&mut before, query);
    }
    let off: Vec<Value> = match off {
        None => before.into_iter().filter(|q| is_set(q, "disabled")).collect(),
        // One that was there keeps what else it had (a description).
        Some(off) => off
            .iter()
            .map(|(key, value)| {
                let at = before.iter().position(|q| text(&q["key"]) == *key && q.is_object());
                let mut q = at.map(|i| before.remove(i)).unwrap_or_else(|| json!({ "key": key }));
                q["value"] = json!(value);
                q["disabled"] = json!(true);
                q
            })
            .collect(),
    };
    if !off.is_empty() {
        let mut query = v["query"].as_array().cloned().unwrap_or_default();
        query.extend(off);
        v["query"] = Value::Array(query);
    }
    v
}

/// Entries that were there before (switched on, of the same name and kind) keep what else they had,
/// a description. Those found are taken out of `before`.
fn keep_rest(before: &mut Vec<Value>, new: &mut [Value]) {
    for n in new.iter_mut() {
        let same = |o: &Value| o.is_object() && !is_set(o, "disabled") && text(&o["key"]) == text(&n["key"]) && is_file_field(o) == is_file_field(n);
        let Some(at) = before.iter().position(same) else { continue };
        let mut old = before.remove(at);
        if let (Some(o), Some(new)) = (old.as_object_mut(), n.as_object_mut()) {
            for gone in ["value", "src", "type", "contentType", "disabled"] {
                o.remove(gone);
            }
            o.append(new);
        }
        *n = old;
    }
}

// ---------------------------------------------------------------- headers

/// "Name: value"; Postman's old text form marks a disabled one with "//".
fn header_line(line: &str) -> Option<SavedHeader> {
    let line = line.trim();
    let (line, disabled) = line.strip_prefix("//").map_or((line, false), |l| (l, true));
    let (name, value) = line.split_once(':')?;
    let name = name.trim();
    (!name.is_empty()).then(|| SavedHeader { name: name.into(), value: value.trim().into(), disabled })
}

fn read_headers(v: &Value) -> Vec<SavedHeader> {
    match v {
        Value::String(s) => s.lines().filter_map(header_line).collect(),
        Value::Array(a) => a
            .iter()
            .filter_map(|h| match h {
                Value::String(s) => header_line(s),
                h => {
                    let name = text(&h["key"]).trim().to_string();
                    (!name.is_empty()).then(|| SavedHeader { name, value: text(&h["value"]), disabled: is_set(h, "disabled") })
                }
            })
            .collect(),
        _ => Vec::new(),
    }
}

/// The header list; an entry whose name was there before keeps what else it had (a description).
fn write_headers(old: &Value, headers: &[SavedHeader], url: &str, drop: &[&str]) -> Value {
    let mut before: HashMap<String, VecDeque<&Value>> = HashMap::new();
    for h in old.as_array().into_iter().flatten().filter(|h| h.is_object()) {
        before.entry(text(&h["key"])).or_default().push_back(h);
    }
    let authority = without_user(split_url(url).authority).to_ascii_lowercase();
    let list = headers
        .iter()
        .filter(|h| {
            if h.disabled {
                return true;
            }
            let name = h.name.to_ascii_lowercase();
            // A Host that names another site than the URL was put there on purpose.
            let own_host = name == "host" && ![authority.as_str(), &host_of(url)].contains(&h.value.trim().to_ascii_lowercase().as_str());
            (!skip_header(&name) || own_host) && !drop.contains(&name.as_str())
        })
        .map(|h| {
            let mut v = before.get_mut(&h.name).and_then(VecDeque::pop_front).cloned().unwrap_or_else(|| json!({ "key": h.name }));
            v["value"] = json!(h.value);
            if h.disabled {
                v["disabled"] = json!(true);
            } else if let Some(o) = v.as_object_mut() {
                o.remove("disabled");
            }
            v
        })
        .collect();
    Value::Array(list)
}

// ---------------------------------------------------------------- bodies

fn is_multipart(content_type: &str) -> bool {
    content_type.trim_start().to_ascii_lowercase().starts_with("multipart/form-data")
}

fn boundary_of(content_type: &str) -> Option<String> {
    if !is_multipart(content_type) {
        return None;
    }
    content_type.split(';').skip(1).find_map(|p| {
        let (k, v) = p.split_once('=')?;
        let v = v.trim().trim_matches('"');
        (k.trim().eq_ignore_ascii_case("boundary") && !v.is_empty() && v.len() <= 200).then(|| v.to_string())
    })
}

fn find(data: &[u8], what: &[u8], from: usize) -> Option<usize> {
    let first = *what.first()?;
    let mut at = from;
    while let Some(i) = data.get(at..)?.iter().position(|b| *b == first) {
        at += i;
        if data[at..].starts_with(what) {
            return Some(at);
        }
        at += 1;
    }
    None
}

/// The parts (their headers as text, their content) of a well-formed multipart body.
fn parse_multipart<'a>(body: &'a [u8], boundary: &str) -> Option<Vec<(&'a str, &'a [u8])>> {
    let next = format!("\r\n--{boundary}");
    let mut parts = Vec::new();
    let mut at = body.starts_with(&next.as_bytes()[2..]).then_some(next.len() - 2)?;
    loop {
        let rest = &body[at..];
        if rest.starts_with(b"--") {
            return Some(parts);
        }
        if !rest.starts_with(b"\r\n") || parts.len() >= MAX_PARTS {
            return None;
        }
        let end = find(body, next.as_bytes(), at + 2)?;
        let part = &body[at + 2..end];
        let head = find(part, b"\r\n\r\n", 0)?;
        parts.push((std::str::from_utf8(&part[..head]).ok()?, &part[head + 4..]));
        at = end + next.len();
    }
}

fn disposition(head: &str, param: &str) -> Option<String> {
    let line = part_header(head, "content-disposition")?;
    // Up to the closing quote: a file name may hold a ";".
    let start = line.find(&format!("; {param}=\""))? + param.len() + 4;
    let value = line[start..].split('"').next()?;
    Some(value.replace("%22", "\"").replace("%0D", "\r").replace("%0A", "\n"))
}

fn part_header<'a>(head: &'a str, name: &str) -> Option<&'a str> {
    head.split("\r\n").find_map(|l| {
        let (k, v) = l.split_once(':')?;
        k.trim().eq_ignore_ascii_case(name).then(|| v.trim())
    })
}

/// The fields as Postman lists them; None when a part has no name.
fn multipart_fields(parts: &[(&str, &[u8])]) -> Option<Vec<Value>> {
    parts
        .iter()
        .map(|(head, data)| {
            let key = disposition(head, "name")?;
            let file = disposition(head, "filename");
            let mut field = match std::str::from_utf8(data) {
                Ok(value) if file.is_none() => json!({ "key": key, "value": value, "type": "text" }),
                _ => json!({ "key": key, "type": "file", "src": file }),
            };
            if let Some(ct) = part_header(head, "content-type") {
                field["contentType"] = json!(ct);
            }
            Some(field)
        })
        .collect()
}

/// The text fields as parts, without the closing line; empty when there are none.
fn multipart_parts(fields: &Value, boundary: &str, notes: &mut Notes) -> String {
    let quoted = |s: &str| s.replace('"', "%22").replace('\r', "%0D").replace('\n', "%0A");
    let mut out = String::new();
    for f in fields.as_array().into_iter().flatten().filter(|f| f.is_object() && !is_set(f, "disabled")) {
        if is_file_field(f) {
            notes.file_fields = true;
            continue;
        }
        out.push_str(&format!("--{boundary}\r\nContent-Disposition: form-data; name=\"{}\"\r\n", quoted(&text(&f["key"]))));
        let ct = text(&f["contentType"]);
        if !ct.is_empty() && !ct.contains(['\r', '\n']) {
            out.push_str(&format!("Content-Type: {ct}\r\n"));
        }
        out.push_str(&format!("\r\n{}\r\n", text(&f["value"])));
    }
    out
}

fn is_file_field(f: &Value) -> bool {
    f["type"] == "file" || (f["value"].is_null() && !f["src"].is_null())
}

/// The form fields of a request that its body, as it is read, does not have: disabled ones and
/// files that are only named.
fn hidden_fields(request: &Value) -> Vec<Value> {
    let body = &request["body"];
    let Some(mode @ ("formdata" | "urlencoded")) = body["mode"].as_str() else { return Vec::new() };
    let kept = &request[INTERNAL];
    let exact = kept["bodyBase64"].as_str().and_then(|b| STANDARD.decode(b).ok()).unwrap_or_default();
    let boundary = kept["contentType"].as_str().and_then(boundary_of);
    // The files whose contents are kept.
    let mut whole: Vec<String> = boundary
        .and_then(|b| parse_multipart(&exact, &b))
        .into_iter()
        .flatten()
        .filter(|(head, data)| disposition(head, "filename").is_some() || std::str::from_utf8(data).is_err())
        .filter_map(|(head, _)| disposition(head, "name"))
        .collect();
    let fields = body[mode].as_array().into_iter().flatten().filter(|f| f.is_object());
    fields
        .filter(|f| {
            if is_set(f, "disabled") {
                return true;
            }
            if mode != "formdata" || !is_file_field(f) {
                return false;
            }
            let at = whole.iter().position(|n| *n == text(&f["key"]));
            at.map(|i| whole.remove(i)).is_none()
        })
        .cloned()
        .collect()
}

/// Puts the fields nobody saw while editing back into the new body; a file chosen for one of them
/// takes its place.
fn keep_hidden(hidden: Vec<Value>, mode: &str, body: &mut Option<Value>) {
    if hidden.is_empty() {
        return;
    }
    let body = body.get_or_insert_with(|| {
        let mut b = json!({ "mode": mode });
        b[mode] = json!([]);
        b
    });
    if body["mode"] != mode {
        return;
    }
    if let Some(fields) = body[mode].as_array_mut() {
        let new = fields.len();
        for f in hidden {
            let taken = !is_set(&f, "disabled") && fields[..new].iter().any(|n| is_file_field(n) && n["key"] == f["key"]);
            if !taken {
                fields.push(f);
            }
        }
    }
}

/// A form value as sent, for Postman, which escapes what it sends: as people read it, but as it
/// was when that would not give the same bytes again (not text, a `%41` in it, a `{{name}}`).
fn form_value(sent: &str) -> String {
    let bytes = percent_decode_bytes(sent);
    if let Ok(read) = std::str::from_utf8(&bytes) {
        let mut again = String::new();
        form_escape(read, &mut again);
        if percent_decode_bytes(&again) == bytes && (sent.contains("{{") || !read.contains("{{")) {
            return read.to_string();
        }
    }
    sent.replace('+', "%20")
}

/// A form value as Postman sends it: escaped, but for escapes already there and `{{names}}`.
fn form_escape(s: &str, out: &mut String) {
    let b = s.as_bytes();
    let mut i = 0;
    while i < b.len() {
        if let Some((_, len)) = variable_at(&s[i..]) {
            out.push_str(&s[i..i + len]);
            i += len;
            continue;
        }
        // Whole characters, so that slicing above never cuts one.
        let len = s[i..].chars().next().map_or(1, char::len_utf8);
        for &c in &b[i..i + len] {
            let escaped = c == b'%' && b.len() > i + 2 && b[i + 1].is_ascii_hexdigit() && b[i + 2].is_ascii_hexdigit();
            match c {
                b' ' => out.push('+'),
                c if escaped || c.is_ascii_alphanumeric() || matches!(c, b'-' | b'.' | b'_' | b'*') => out.push(c as char),
                c => out.push_str(&format!("%{c:02X}")),
            }
        }
        i += len;
    }
}

/// A `{{name}}` at the very start of `s`: the name and the length of the whole.
pub fn variable_at(s: &str) -> Option<(&str, usize)> {
    let rest = s.strip_prefix("{{")?;
    // A bounded look ahead: "{{{{{{.." must not be read to its end from every place.
    let end = rest.bytes().take(200).position(|b| matches!(b, b'{' | b'}' | b'\n' | b'\r'))?;
    let name = rest[..end].trim();
    (rest[end..].starts_with("}}") && !name.is_empty()).then_some((name, end + 4))
}

/// The body and the Content-Type it needs when the request names none.
fn read_body(v: &Value, notes: &mut Notes) -> (Vec<u8>, Option<String>) {
    if is_set(v, "disabled") {
        return (Vec::new(), None);
    }
    let mode = v["mode"].as_str().unwrap_or(if v["raw"].is_string() { "raw" } else { "" });
    match mode {
        "raw" => {
            let ct = match v["options"]["raw"]["language"].as_str() {
                Some("json") => Some("application/json"),
                Some("xml") => Some("application/xml"),
                Some("html") => Some("text/html"),
                Some("javascript") => Some("application/javascript"),
                Some("text") => Some("text/plain"),
                _ => None,
            };
            let body = text(&v["raw"]).into_bytes();
            let ct = ct.filter(|_| !body.is_empty()).map(str::to_string);
            (body, ct)
        }
        "urlencoded" => {
            let mut out = String::new();
            // Postman's oldest form is the text itself.
            if let Some(s) = v["urlencoded"].as_str() {
                out.push_str(s);
            }
            for f in v["urlencoded"].as_array().into_iter().flatten().filter(|f| f.is_object() && !is_set(f, "disabled")) {
                if !out.is_empty() {
                    out.push('&');
                }
                form_escape(&text(&f["key"]), &mut out);
                out.push('=');
                form_escape(&text(&f["value"]), &mut out);
            }
            let ct = (!out.is_empty()).then(|| "application/x-www-form-urlencoded".to_string());
            (out.into_bytes(), ct)
        }
        "formdata" => {
            // Made from the fields, so that reading twice gives the same body.
            let digest = Md5::digest(multipart_parts(&v["formdata"], "", notes));
            let boundary = format!("----HttpSapsan{}", digest.iter().map(|b| format!("{b:02x}")).collect::<String>());
            let mut out = multipart_parts(&v["formdata"], &boundary, notes);
            if out.is_empty() {
                return (Vec::new(), None);
            }
            out.push_str(&format!("--{boundary}--\r\n"));
            (out.into_bytes(), Some(format!("multipart/form-data; boundary={boundary}")))
        }
        "graphql" => {
            let g = &v["graphql"];
            let variables = match &g["variables"] {
                // As it is: a long number read and written again would be another one.
                Value::String(s) if serde_json::from_str::<serde::de::IgnoredAny>(s).is_ok() => s.trim().to_string(),
                // `{"id": {{id}}}` is JSON only once its variables are in.
                Value::String(s) if s.contains("{{") => s.clone(),
                Value::String(_) => "{}".into(),
                Value::Null => "{}".into(),
                v => v.to_string(),
            };
            let mut out = format!("{{\"query\":{},\"variables\":{variables}", json!(text(&g["query"])));
            if let Some(name) = g["operationName"].as_str().filter(|n| !n.is_empty()) {
                out.push_str(&format!(",\"operationName\":{}", json!(name)));
            }
            out.push('}');
            (out.into_bytes(), Some("application/json".into()))
        }
        "file" => match v["file"]["content"].as_str() {
            Some(s) => (s.as_bytes().to_vec(), None),
            None => {
                notes.file_body = true;
                (Vec::new(), None)
            }
        },
        _ => (Vec::new(), None),
    }
}

/// A body on its way into a Postman request.
#[derive(Default)]
struct WrittenBody {
    json: Option<Value>,
    /// The exact bytes, when the Postman form does not give them back.
    exact: Option<String>,
    /// The Content-Type that goes with `exact`, when the header list must not have it.
    exact_type: Option<String>,
    drop: Vec<&'static str>,
}

fn write_body(req: &SavedRequest) -> WrittenBody {
    let mut out = WrittenBody::default();
    if req.body.is_empty() {
        return out;
    }
    let decoded = req.header("content-encoding").and_then(|e| decode_limited(&req.body, Some(e), MAX_BODY));
    if decoded.is_some() {
        out.drop.push("content-encoding");
    }
    let bytes = decoded.as_deref().unwrap_or(&req.body);
    let ct = req.header("content-type").unwrap_or("");
    let mut notes = Notes::default();

    if let Some(b) = boundary_of(ct) {
        if let Some(fields) = parse_multipart(bytes, &b).and_then(|p| multipart_fields(&p)).filter(|f| !f.is_empty()) {
            let fields = Value::Array(fields);
            let again = format!("{}--{b}--\r\n", multipart_parts(&fields, &b, &mut notes));
            if again.as_bytes() != bytes {
                out.exact = Some(STANDARD.encode(bytes));
                out.exact_type = Some(ct.to_string());
            }
            // Postman makes a boundary of its own; one in the headers would be the wrong one.
            out.drop.push("content-type");
            out.json = Some(json!({ "mode": "formdata", "formdata": fields }));
            return out;
        }
    }
    let Ok(s) = std::str::from_utf8(bytes) else {
        out.exact = Some(STANDARD.encode(bytes));
        out.json = Some(json!({ "mode": "file", "file": { "src": null } }));
        return out;
    };
    let mut body = text_body_json(s, ct);
    // Not by index: that would put a null there.
    if let Some(fields) = body.get_mut("urlencoded").and_then(Value::as_array_mut) {
        for v in fields.iter_mut().flat_map(|f| f.as_object_mut()).flat_map(|f| f.values_mut()) {
            *v = json!(form_value(v.as_str().unwrap_or("")));
        }
    } else if let (true, Some(o)) = (ct.is_empty(), body.as_object_mut()) {
        // A language would add the Content-Type this request does not have.
        o.remove("options");
    }
    if read_body(&body, &mut notes).0 != bytes {
        out.exact = Some(STANDARD.encode(bytes));
    }
    out.json = Some(body);
    out
}

// ---------------------------------------------------------------- the request

/// Reads the `request` of an item: an object, or only its URL.
pub fn read_request(v: &Value) -> (SavedRequest, Notes) {
    let mut notes = Notes::default();
    if !v.is_object() {
        return (SavedRequest { method: "GET".into(), url: read_url(v), ..Default::default() }, notes);
    }
    let method = text(&v["method"]).trim().to_ascii_uppercase();
    let mut req = SavedRequest {
        method: if method.is_empty() { "GET".into() } else { method },
        url: read_url(&v["url"]),
        headers: read_headers(&v["header"]),
        body: Vec::new(),
        http1_only: is_set(&v[INTERNAL], "http1Only"),
        query_off: None,
    };
    let kept = &v[INTERNAL];
    if let Some(body) = kept["bodyBase64"].as_str().and_then(|b| STANDARD.decode(b).ok()) {
        req.body = body;
        if let Some(ct) = kept["contentType"].as_str() {
            req.set_header("Content-Type", ct.to_string());
        }
        notes.file_fields = hidden_fields(v).iter().any(|f| !is_set(f, "disabled"));
        return (req, notes);
    }
    let (body, ct) = read_body(&v["body"], &mut notes);
    req.body = body;
    if let Some(ct) = ct {
        // A multipart type the request names has another boundary, or none.
        if req.header("content-type").is_none_or(|have| is_multipart(have) && is_multipart(&ct)) {
            req.set_header("Content-Type", ct);
        }
    }
    (req, notes)
}

/// Puts an edited request into `request` (null for a new one). A part that is still what reading
/// it gave stays as it was, so a form with files or a GraphQL query outlives a change of the URL.
pub fn write_request(request: &mut Value, new: &SavedRequest) {
    let (old, _) = read_request(request);
    let fresh = !request.is_object();
    if fresh {
        *request = json!({ "method": "GET", "header": [], "url": request.as_str().unwrap_or("") });
    }
    if old.method != new.method || fresh {
        request["method"] = json!(new.method);
    }
    let off = new.query_off.as_deref();
    if old.url != new.url || off.is_some_and(|o| o != query_off(&request["url"])) {
        request["url"] = write_url(&request["url"], &new.url, off);
    }

    let same_headers = old.headers == new.headers;
    let same_type = ["content-type", "content-encoding"].iter().all(|h| old.header(h) == new.header(h));
    // No body before and after: one that could not be read (a file) stays too.
    let same_body = old.body == new.body && (same_type || new.body.is_empty());

    let mut kept = request[INTERNAL].as_object().cloned().unwrap_or_default();
    let mut drop = Vec::new();
    if same_body {
        if request["body"]["mode"] == "formdata" && new.header("content-type").is_some_and(is_multipart) {
            drop.push("content-type");
        }
    } else {
        let mut written = write_body(new);
        drop = written.drop;
        let mode = request["body"]["mode"].as_str().unwrap_or("").to_string();
        if let Some(fields) = written.json.as_mut().filter(|b| b["mode"] == mode.as_str()).and_then(|b| b.get_mut(&mode)?.as_array_mut()) {
            let mut before = request["body"][&mode].as_array().cloned().unwrap_or_default();
            keep_rest(&mut before, fields);
        }
        keep_hidden(hidden_fields(request), &mode, &mut written.json);
        set(request, "body", written.json);
        set_in(&mut kept, "bodyBase64", written.exact.map(Value::String));
        set_in(&mut kept, "contentType", written.exact_type.map(Value::String));
    }
    if !same_headers || !same_body {
        request["header"] = write_headers(&request["header"], &new.headers, &new.url, &drop);
    }
    set_in(&mut kept, "http1Only", new.http1_only.then_some(Value::Bool(true)));
    set(request, INTERNAL, (!kept.is_empty()).then_some(Value::Object(kept)));
}

fn set(v: &mut Value, key: &str, to: Option<Value>) {
    if let Some(o) = v.as_object_mut() {
        set_in(o, key, to);
    }
}

fn set_in(o: &mut Map<String, Value>, key: &str, to: Option<Value>) {
    match to {
        Some(to) => o.insert(key.into(), to),
        None => o.remove(key),
    };
}

#[cfg(test)]
mod tests {
    use super::*;

    fn header(name: &str, value: &str) -> SavedHeader {
        SavedHeader { name: name.into(), value: value.into(), disabled: false }
    }

    fn request(content_type: &str, body: &[u8]) -> SavedRequest {
        SavedRequest {
            method: "POST".into(),
            url: "https://api.example.com/v1/a?b=1".into(),
            headers: if content_type.is_empty() { vec![] } else { vec![header("Content-Type", content_type)] },
            body: body.to_vec(),
            http1_only: false,
            query_off: None,
        }
    }

    fn written(r: &SavedRequest) -> Value {
        let mut v = Value::Null;
        write_request(&mut v, r);
        v
    }

    #[test]
    fn a_url_is_read_from_every_form() {
        let url = |v: Value| read_request(&json!({ "url": v })).0.url;
        assert_eq!(read_request(&json!("https://a.example/x")).0.url, "https://a.example/x");
        assert_eq!(url(json!("{{base}}/x")), "{{base}}/x");
        assert_eq!(url(json!({ "raw": "https://a/b?c", "host": ["other"] })), "https://a/b?c");
        assert_eq!(
            url(json!({
                "protocol": "https", "host": ["api", "example", "com"], "port": 8443, "path": ["v1", { "type": "string", "value": "x" }, ":id"],
                "query": [{ "key": "a", "value": "1" }, { "key": "off", "value": "2", "disabled": true }, { "key": "flag", "value": null }],
                "hash": "top",
            })),
            "https://api.example.com:8443/v1/x/:id?a=1&flag#top"
        );
        assert_eq!(url(json!({ "raw": "", "host": "{{base}}", "path": "/a/b" })), "{{base}}/a/b");
        for odd in [json!(null), json!(7), json!([1]), json!({ "host": 5, "path": {} })] {
            let _ = url(odd);
        }
    }

    #[test]
    fn a_url_is_split_with_or_without_a_scheme() {
        assert_eq!(host_of("https://me:pw@API.example.com:8443/a?u=https://x/y"), "api.example.com");
        assert_eq!(host_of("{{Base}}/r?u=https://x/y"), "{{Base}}");
        assert_eq!(host_of("https://[::1]:8080/a"), "[::1]");
        assert_eq!(host_of("https://a.example?x=/1"), "a.example");
        assert_eq!(default_name("GET", "https://a.example"), "GET /");
        assert_eq!(default_name("GET", "{{base}}/a/b?c#d"), "GET /a/b");
        // Postman puts the URL together from its parts.
        let v = write_url(&Value::Null, "{{base}}/v1/users/?a=1#top", None);
        assert_eq!((v.get("protocol"), &v["host"], &v["path"]), (None, &json!(["{{base}}"]), &json!(["v1", "users", ""])));
        assert_eq!((&v["query"], &v["hash"]), (&json!([{ "key": "a", "value": "1" }]), &json!("top")));
        let v = write_url(&Value::Null, "https://me:pw@[::1]:8080/a", None);
        assert_eq!((&v["host"], &v["port"], &v["auth"]["user"]), (&json!(["[::1]"]), &json!("8080"), &json!("me")));
    }

    #[test]
    fn headers_are_read_from_a_list_and_from_text() {
        let (r, _) = read_request(&json!({ "url": "https://a", "header": [
            { "key": "A", "value": "1" }, { "key": "B", "value": 2, "disabled": true }, { "key": "" }, "C: 3", null, 5,
        ]}));
        assert_eq!(r.headers, vec![header("A", "1"), SavedHeader { name: "B".into(), value: "2".into(), disabled: true }, header("C", "3")]);
        let (r, _) = read_request(&json!({ "url": "https://a", "header": "A: 1\r\n// B: x:y\nnonsense\n" }));
        assert_eq!(r.headers, vec![header("A", "1"), SavedHeader { name: "B".into(), value: "x:y".into(), disabled: true }]);
        assert_eq!(r.clone().compose().headers.len(), 1, "a disabled header is not sent");
    }

    #[test]
    fn a_body_gets_the_type_postman_would_send() {
        let read = |body: Value| read_request(&json!({ "method": "POST", "url": "https://a", "body": body }));
        let (r, _) = read(json!({ "mode": "raw", "raw": "{}", "options": { "raw": { "language": "json" } } }));
        assert_eq!((r.header("content-type"), &r.body[..]), (Some("application/json"), &b"{}"[..]));
        let (r, _) = read(json!({ "mode": "raw", "raw": "x" }));
        assert_eq!(r.header("content-type"), None);
        let (r, _) = read(json!({ "mode": "urlencoded", "urlencoded": [
            { "key": "a b", "value": "1&2+3" }, { "key": "off", "value": "x", "disabled": true }, { "key": "t", "value": "{{tok}}%20é" },
        ]}));
        assert_eq!(std::str::from_utf8(&r.body).unwrap(), "a+b=1%262%2B3&t={{tok}}%20%C3%A9");
        assert_eq!(r.header("content-type"), Some("application/x-www-form-urlencoded"));
        let (r, _) = read(json!({ "mode": "graphql", "graphql": { "query": "query Q { a }", "variables": "{\"id\": 7}", "operationName": "Q" } }));
        assert_eq!(serde_json::from_slice::<Value>(&r.body).unwrap(), json!({ "query": "query Q { a }", "variables": { "id": 7 }, "operationName": "Q" }));
        assert_eq!(r.header("content-type"), Some("application/json"));
        let (r, _) = read(json!({ "mode": "graphql", "graphql": { "query": "q", "variables": " {\"id\": 12345678901234567890123, \"p\": 1.10}" } }));
        assert!(String::from_utf8(r.body).unwrap().contains("{\"id\": 12345678901234567890123, \"p\": 1.10}"));
        let (r, _) = read(json!({ "mode": "graphql", "graphql": { "query": "q", "variables": "{\"id\": {{id}}}" } }));
        assert_eq!(&r.body[..], br#"{"query":"q","variables":{"id": {{id}}}}"#);
        let (r, n) = read(json!({ "mode": "file", "file": { "src": "/home/x/a.bin" } }));
        assert!(r.body.is_empty() && n.file_body);
        let (r, n) = read(json!({ "mode": "raw", "raw": "x", "disabled": true }));
        assert!(r.body.is_empty() && !n.file_body);
        for odd in [json!(5), json!({ "mode": "nope" }), json!({ "mode": "formdata", "formdata": 7 }), json!({ "mode": "graphql" }), json!({ "mode": "urlencoded", "urlencoded": [null, 3] })] {
            let _ = read(odd);
        }
    }

    #[test]
    fn a_multipart_body_is_made_with_a_new_boundary() {
        let v = json!({ "method": "POST", "url": "https://a", "header": [{ "key": "Content-Type", "value": "multipart/form-data" }],
            "body": { "mode": "formdata", "formdata": [
                { "key": "na\"me", "value": "v 1", "type": "text" },
                { "key": "j", "value": "{}", "type": "text", "contentType": "application/json" },
                { "key": "photo", "type": "file", "src": "/x/a.png" },
                { "key": "off", "value": "x", "disabled": true },
            ]}});
        let (r, n) = read_request(&v);
        assert!(n.file_fields, "a file the collection only names is reported");
        let b = boundary_of(r.header("content-type").unwrap()).unwrap();
        assert_eq!(
            String::from_utf8(r.body.clone()).unwrap(),
            format!("--{b}\r\nContent-Disposition: form-data; name=\"na%22me\"\r\n\r\nv 1\r\n--{b}\r\nContent-Disposition: form-data; name=\"j\"\r\nContent-Type: application/json\r\n\r\n{{}}\r\n--{b}--\r\n")
        );
        assert_eq!(r.headers.len(), 1);
        assert_eq!(read_request(&v).0, r, "the same each time");
        // Only the URL changed: the form with its file stays.
        let mut edited = v.clone();
        write_request(&mut edited, &SavedRequest { url: "https://b/c".into(), ..r });
        assert_eq!(edited["body"], v["body"]);
        assert_eq!(edited["url"]["raw"], "https://b/c");
    }

    #[test]
    fn a_captured_multipart_body_becomes_fields_and_keeps_its_bytes() {
        let ct = "multipart/form-data; boundary=\"XyZ\"";
        // Text only: the fields say it all.
        let plain = request(ct, b"--XyZ\r\nContent-Disposition: form-data; name=\"a\"\r\n\r\n1\r\n--XyZ--\r\n");
        let v = written(&plain);
        assert_eq!(v["body"], json!({ "mode": "formdata", "formdata": [{ "key": "a", "value": "1", "type": "text" }] }));
        assert!(v.get(INTERNAL).is_none());
        assert_eq!(v["header"], json!([]), "Postman makes the boundary");
        let (r, _) = read_request(&v);
        assert_ne!(r.body, plain.body);
        assert_eq!(r.fingerprint(), plain.fingerprint(), "the boundary does not count");
        // A file: its content is only in the exact bytes.
        let file = request(ct, b"--XyZ\r\nContent-Disposition: form-data; name=\"f\"; filename=\"a;b.bin\"\r\nContent-Type: image/png\r\n\r\n\xff\x00\r\n--XyZ--\r\n");
        let v = written(&file);
        assert_eq!(v["body"]["formdata"], json!([{ "key": "f", "type": "file", "src": "a;b.bin", "contentType": "image/png" }]));
        let (r, n) = read_request(&v);
        assert_eq!((r.body, r.headers, n), (file.body.clone(), file.headers.clone(), Notes::default()));
        let other = SavedRequest { body: file.body.iter().map(|b| if *b == 0xff { 0xfe } else { *b }).collect(), ..file.clone() };
        assert_ne!(other.fingerprint(), file.fingerprint());
        // Broken ones are kept as they are.
        for body in [&b"--XyZ"[..], b"--XyZ\r\n", b"--XyZ\r\nno head\r\n--XyZ--", b"--XyZ--", b"\xff--XyZ\r\n", b"--XyZ\r\nA: b\r\n\r\nx\r\n--XyZ--\r\n"] {
            let r = request(ct, body);
            assert_eq!(read_request(&written(&r)).0.body, body, "{body:?}");
        }
    }

    #[test]
    fn a_body_reads_back_as_it_was() {
        for (ct, body, mode, exact) in [
            ("application/json", &b"{\"a\":1}"[..], "raw", false),
            ("", b"plain", "raw", false),
            ("text/plain", "текст\r\n".as_bytes(), "raw", false),
            ("application/x-www-form-urlencoded", b"a=1&b=x+y%26", "urlencoded", false),
            // Escaped another way than we do, a field without "=".
            ("application/x-www-form-urlencoded", b"a=x%20y&flag", "urlencoded", true),
            ("application/x-www-form-urlencoded", b"{\"not\":\"a form\"}", "urlencoded", true),
            ("application/x-protobuf", b"\x08\xff\x01", "file", true),
        ] {
            let r = request(ct, body);
            let v = written(&r);
            assert_eq!(v["body"]["mode"], mode, "{ct}");
            assert_eq!(v[INTERNAL]["bodyBase64"].is_string(), exact, "{ct}");
            assert_eq!(read_request(&v), (r, Notes::default()), "{ct}");
        }
        let v = written(&request("application/x-www-form-urlencoded", b"a=x+y%26"));
        assert_eq!(v["body"]["urlencoded"][0]["value"], "x y&", "as Postman wants it");
        let v = written(&SavedRequest { http1_only: true, ..request("", b"") });
        assert_eq!(v[INTERNAL], json!({ "http1Only": true }));
        assert!(read_request(&v).0.http1_only && v.get("body").is_none());
    }

    #[test]
    fn an_encoded_body_is_kept_decoded() {
        use std::io::Write;
        let mut enc = flate2::write::GzEncoder::new(Vec::new(), flate2::Compression::default());
        enc.write_all(b"{\"ok\":true}").unwrap();
        let mut r = request("application/json", &enc.finish().unwrap());
        r.headers.push(header("Content-Encoding", "gzip"));
        let v = written(&r);
        assert_eq!(v["body"]["raw"], "{\"ok\":true}");
        assert_eq!(v["header"], json!([{ "key": "Content-Type", "value": "application/json" }]));
        // Not what its header says: both stay.
        r.body = b"plain".to_vec();
        let (back, _) = read_request(&written(&r));
        assert_eq!(back, r);
    }

    #[test]
    fn an_edit_leaves_what_it_did_not_touch() {
        let kept = json!({
            "method": "POST", "description": "why", "auth": { "type": "noauth" },
            "url": { "raw": "https://a/users/:id", "host": ["a"], "path": ["users", ":id"], "variable": [{ "key": "id", "value": "7" }],
                     "query": [{ "key": "off", "value": "1", "disabled": true }] },
            "header": [{ "key": "X", "value": "1", "description": "about X" }, { "key": "Y", "value": "2", "disabled": true }],
            "body": { "mode": "graphql", "graphql": { "query": "q", "variables": "" } },
        });
        let (r, _) = read_request(&kept);
        let mut v = kept.clone();
        write_request(&mut v, &r);
        assert_eq!(v, kept, "nothing changed");
        let (phone, _) = read_request(&v);
        write_request(&mut v, &phone);
        assert_eq!(v, kept);
        let mut edited = phone;
        edited.headers[0].value = "9".into();
        edited.url = "https://a/people/:id?q=1".into();
        write_request(&mut v, &edited);
        assert_eq!(v["header"][0], json!({ "key": "X", "value": "9", "description": "about X" }));
        assert_eq!(v["header"][1], json!({ "key": "Y", "value": "2", "disabled": true }));
        assert_eq!((&v["description"], &v["auth"], &v["body"]), (&kept["description"], &kept["auth"], &kept["body"]));
        assert_eq!(v["url"]["variable"], kept["url"]["variable"]);
        assert_eq!(v["url"]["query"], json!([{ "key": "q", "value": "1" }, { "key": "off", "value": "1", "disabled": true }]));
        // Its editor shows the switched-off header, so there it can go.
        edited.headers.retain(|h| !h.disabled);
        write_request(&mut v, &edited);
        assert_eq!(v["header"].as_array().unwrap().len(), 2);
    }

    /// `edit` of the fields as they are read, saved back.
    fn after(v: &Value, body: &[u8]) -> Value {
        let mut v = v.clone();
        let (r, _) = read_request(&v);
        write_request(&mut v, &SavedRequest { body: body.to_vec(), ..r });
        v
    }

    #[test]
    fn form_fields_nobody_saw_outlive_an_edit() {
        let photo = json!({ "key": "photo", "type": "file", "src": "photo.jpg", "description": "of the shop" });
        let old = json!({ "key": "old", "value": "1", "type": "text", "disabled": true });
        let v = json!({ "method": "POST", "url": "https://a/upload", "header": [], "body": { "mode": "formdata",
            "formdata": [{ "key": "title", "value": "one", "type": "text" }, photo, old] } });
        let (r, notes) = read_request(&v);
        assert!(notes.file_fields);
        let edited = String::from_utf8(r.body.clone()).unwrap().replace("\r\none\r\n", "\r\ntwo\r\n");
        let w = after(&v, edited.as_bytes());
        assert_eq!(w["body"]["formdata"], json!([{ "key": "title", "value": "two", "type": "text" }, photo, old]));
        assert!(read_request(&w).1.file_fields);
        // All that was seen is gone, the rest is not.
        assert_eq!(after(&v, b"")["body"]["formdata"], json!([photo, old]));
        // A file chosen for the field takes its place, and is known from then on.
        let b = boundary_of(r.header("content-type").unwrap()).unwrap();
        let with_file = format!("--{b}\r\nContent-Disposition: form-data; name=\"photo\"; filename=\"new.jpg\"\r\n\r\nJPEG\r\n--{b}--\r\n");
        let w = after(&v, with_file.as_bytes());
        assert_eq!(w["body"]["formdata"], json!([{ "key": "photo", "description": "of the shop", "type": "file", "src": "new.jpg" }, old]));
        let (r, notes) = read_request(&w);
        assert_eq!((r.body.as_slice(), notes.file_fields), (with_file.as_bytes(), false));
        // Removed where it was shown, it is gone.
        assert_eq!(after(&w, b"")["body"]["formdata"], json!([old]));
        // Another kind of body has no such fields.
        let mut raw = v.clone();
        write_request(&mut raw, &SavedRequest { body: b"{}".to_vec(), headers: vec![header("Content-Type", "application/json")], ..read_request(&v).0 });
        assert_eq!(raw["body"]["mode"], "raw");
        let v = json!({ "method": "POST", "url": "https://a", "body": { "mode": "urlencoded", "urlencoded": [{ "key": "a", "value": "1" }, old] } });
        assert_eq!(after(&v, b"a=2")["body"]["urlencoded"], json!([{ "key": "a", "value": "2" }, old]));
    }

    #[test]
    fn a_request_is_checked_before_it_is_kept() {
        let ok = request("", b"");
        assert_eq!(SavedRequest { method: " post ".into(), ..ok.clone() }.checked().unwrap().method, "POST");
        for bad in [
            SavedRequest { method: "G ET".into(), ..ok.clone() },
            SavedRequest { method: "".into(), ..ok.clone() },
            SavedRequest { url: " ".into(), ..ok.clone() },
            SavedRequest { url: "https://a/\r\nX: 1".into(), ..ok.clone() },
            SavedRequest { headers: vec![header("A", "1\r\nB: 2")], ..ok.clone() },
        ] {
            assert!(bad.checked().is_err());
        }
        let r = SavedRequest { headers: vec![header(" ", "x"), header(" A ", "1")], ..ok };
        assert_eq!(r.checked().unwrap().headers, vec![header("A", "1")]);
        // Host and length are of the connection, unless the Host names another site.
        let hosts = |h: &str| {
            let r = SavedRequest { headers: vec![header("Host", h), header("Content-Length", "3"), header(":path", "/")], ..request("", b"") };
            written(&r)["header"].as_array().unwrap().len()
        };
        assert_eq!((hosts("API.example.com"), hosts("other.example")), (0, 1));
    }

    #[test]
    fn variables_are_found_only_where_they_are() {
        assert_eq!(variable_at("{{a}}b"), Some(("a", 5)));
        assert_eq!(variable_at("{{ $guid }}"), Some(("$guid", 11)));
        for none in ["{{}}", "{{a}", "{{a", "{{{a}}}", "{a}", "{{a\nb}}", ""] {
            assert_eq!(variable_at(none), None, "{none}");
        }
        assert_eq!(variable_at(&format!("{{{{{}}}}}", "x".repeat(300))), None);
    }

    #[test]
    fn a_form_goes_out_as_it_came_without_our_own_bytes() {
        for body in ["sig=%FF%FE&x=1", "next=%2525", "p=100%2541", "a=b+c%2Bd&e=%25", "t=%7B%7Ba%7D%7D", "n=%D1%97&v=1%2F2"] {
            let new = SavedRequest {
                method: "POST".into(),
                url: "https://a.example/".into(),
                headers: vec![SavedHeader { name: "Content-Type".into(), value: "application/x-www-form-urlencoded".into(), disabled: false }],
                body: body.into(),
                ..Default::default()
            };
            let mut v = Value::Null;
            write_request(&mut v, &new);
            v.as_object_mut().unwrap().remove(INTERNAL);
            let again = read_request(&v).0.body;
            assert_eq!(percent_decode_bytes(std::str::from_utf8(&again).unwrap()), percent_decode_bytes(body), "{body}");
            assert_eq!(again.windows(2).any(|w| w == b"{{"), false, "{body}");
        }
    }

    #[test]
    fn a_raw_body_is_only_that() {
        let mut v = Value::Null;
        let json = SavedHeader { name: "Content-Type".into(), value: "application/json".into(), disabled: false };
        write_request(&mut v, &SavedRequest { method: "POST".into(), url: "https://a".into(), headers: vec![json], body: b"{}".to_vec(), ..Default::default() });
        assert_eq!(v["body"], json!({ "mode": "raw", "raw": "{}", "options": { "raw": { "language": "json" } } }));
    }

    #[test]
    fn descriptions_outlive_an_edit() {
        let mut v = json!({ "method": "POST", "url": { "raw": "https://a.example/v1?q=1&z=2&off=3", "query": [
                { "key": "q", "value": "1", "description": "dq" }, { "key": "z", "value": "2" }, { "key": "off", "value": "3", "disabled": true, "description": "doff" }] },
            "body": { "mode": "urlencoded", "urlencoded": [{ "key": "a", "value": "1", "description": "about" }, { "key": "gone", "value": "2", "description": "x" }] } });
        let mut new = read_request(&v).0;
        new.url = "https://a.example/v2?q=5".into();
        new.body = b"a=2&b=3".to_vec();
        write_request(&mut v, &new);
        assert_eq!(v["url"]["query"], json!([{ "key": "q", "value": "5", "description": "dq" }, { "key": "off", "value": "3", "disabled": true, "description": "doff" }]));
        assert_eq!(v["body"]["urlencoded"], json!([{ "key": "a", "value": "2", "description": "about" }, { "key": "b", "value": "3" }]));
    }

    #[test]
    fn bytes_in_a_part_without_a_file_name_are_there() {
        let ct = "multipart/form-data; boundary=B";
        let part = |name: &str, data: &[u8]| [format!("--B\r\nContent-Disposition: form-data; name=\"{name}\"\r\n\r\n").as_bytes(), data, b"\r\n"].concat();
        let mut new = SavedRequest {
            method: "POST".into(),
            url: "https://a.example/".into(),
            headers: vec![SavedHeader { name: "Content-Type".into(), value: ct.into(), disabled: false }],
            body: [part("blob", b"\xff\x00"), b"--B--\r\n".to_vec()].concat(),
            ..Default::default()
        };
        let mut v = Value::Null;
        write_request(&mut v, &new);
        assert!(!read_request(&v).1.file_fields);
        new.body = [part("other", b"1"), b"--B--\r\n".to_vec()].concat();
        write_request(&mut v, &new);
        assert_eq!(v["body"]["formdata"], json!([{ "key": "other", "value": "1", "type": "text" }]));
    }
}
