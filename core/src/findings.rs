//! Security problems seen in the captured traffic. Nothing is sent anywhere: a thread of its own
//! reads each request once it has ended and keeps what the rules find with it. The same finding in
//! many requests is one line in the list, told from the others by its key; what the user says of it
//! (confirmed, or a mistake of the rule) is kept in a file and stays for later requests.

use std::borrow::Cow;
use std::collections::{BTreeMap, HashMap, HashSet};
use std::hash::{Hash, Hasher};
use std::net::IpAddr;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::Arc;

use anyhow::{Context, Result};
use base64::{engine::general_purpose::{STANDARD, URL_SAFE_NO_PAD}, Engine};
use once_cell::sync::Lazy;
use parking_lot::Mutex;
use regex::Regex;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};

use crate::api::model::*;
use crate::export::header;
use crate::store::{now_ms, FlowStore, Sample};

/// Grows with every change of the rules: the flows kept from before are checked again.
pub const VERSION: i32 = 7;

/// What flows are cached under: another number when the built-in rules, the custom ones or a switch
/// change, the same after a restart.
fn effective_version() -> i32 {
    VERSION.wrapping_mul(1_000_003) ^ crate::security_rules::state()
}

/// Bytes of a body that are looked at, as captured and unpacked.
const BODY_MAX: usize = 2 * 1024 * 1024;
const UNPACKED_MAX: usize = 4 * 1024 * 1024;
/// Values of one JSON body that are looked at.
const VALUES_MAX: usize = 50_000;
/// Findings of one rule in one flow.
const PER_RULE: usize = 3;
const TEXT_MAX: usize = 220;
/// Tokens whose site is remembered.
const HOMES_MAX: usize = 5_000;

#[derive(Default)]
pub struct Findings {
    on: AtomicBool,
    marks: Mutex<Marks>,
    /// The site each token was first used on, by app and token.
    homes: Mutex<HashMap<u64, String>>,
    /// Moves when the list may have changed: the desktop page reads it again then.
    revision: AtomicU64,
}

#[derive(Default)]
struct Marks {
    file: Option<PathBuf>,
    by_key: BTreeMap<String, Mark>,
}

/// What the user said of a finding, with an example that outlives the requests.
#[derive(Clone, Serialize, Deserialize)]
struct Mark {
    verdict: FindingVerdict,
    at_ms: i64,
    example: Value,
}

impl Findings {
    /// Reads what was marked before and starts the thread that checks.
    pub fn start(&self, store: &Arc<FlowStore>, dir: &Path) {
        let file = dir.join("findings.json");
        let mut marks = self.marks.lock();
        if marks.file.is_none() {
            if let Ok(b) = std::fs::read(&file) {
                match serde_json::from_slice(&b) {
                    Ok(m) => marks.by_key = m,
                    Err(e) => {
                        log::warn!("findings: {e}");
                        let _ = crate::disk::put_aside(&file);
                    }
                }
            }
            marks.file = Some(file);
        }
        drop(marks);
        let (tx, rx) = std::sync::mpsc::channel();
        if store.ended.set(tx).is_err() {
            return;
        }
        let store = store.clone();
        let _ = std::thread::Builder::new().name("findings".into()).spawn(move || {
            let findings = &crate::engine::ENGINE.findings;
            for id in rx {
                findings.check(&store, id);
            }
        });
    }

    /// Turned on, it also looks at what is in the list already.
    pub fn set_on(&self, store: &FlowStore, on: bool) {
        if self.on.swap(on, Ordering::Relaxed) != on {
            self.moved();
        }
        if on {
            store.check_all(effective_version());
        }
    }

    pub fn is_on(&self) -> bool {
        self.on.load(Ordering::Relaxed)
    }

    pub fn revision(&self) -> u64 {
        self.revision.load(Ordering::Relaxed)
    }

    fn moved(&self) {
        self.revision.fetch_add(1, Ordering::Relaxed);
    }

    /// Re-checks every flow (after the custom rules change).
    pub fn recheck(&self, store: &FlowStore) {
        if self.on.load(Ordering::Relaxed) {
            store.check_all(effective_version());
        }
    }

    pub(crate) fn check(&self, store: &FlowStore, id: i64) {
        if !self.on.load(Ordering::Relaxed) {
            return;
        }
        let Some(sample) = store.sample(id, BODY_MAX) else { return };
        let s = &sample.detail.summary;
        // Taken before the rules run: a change meanwhile makes this check an old one.
        let version = effective_version();
        if s.method.is_empty() || sample.detail.checks.as_ref().is_some_and(|c| c.version == version) {
            return;
        }
        let mut found = self.inspect(&sample);
        // Low ones (the server's version, plain HTTP) hid those worth a look: they are off until
        // turned on. The user's own rules stay: they chose the level.
        found.retain(|f| f.level > RiskLevel::Low || f.rule == FindingRule::Custom || low_on(f.rule));
        let checks = FlowChecks { version, findings: found };
        let risk = self.risk(s, &checks);
        // The same as before is no news: the rules changed, this flow's findings did not.
        let news = checks.findings != sample.detail.checks.as_ref().map(|c| c.findings.as_slice()).unwrap_or_default();
        store.set_checks(id, checks, risk);
        if news {
            self.moved();
        }
    }

    fn risk(&self, s: &FlowSummary, checks: &FlowChecks) -> Option<RiskLevel> {
        let marks = self.marks.lock();
        let wrong = |f: &FlowFinding| marks.by_key.get(&key(s, f)).is_some_and(|m| m.verdict == FindingVerdict::FalsePositive);
        checks.findings.iter().filter(|f| !wrong(f)).map(|f| f.level).max()
    }

    pub fn list(&self, store: &FlowStore) -> Vec<Finding> {
        let marks = self.marks.lock().by_key.iter().map(|(k, m)| (k.clone(), m.verdict)).collect::<HashMap<_, _>>();
        let mut all: HashMap<String, Finding> = HashMap::new();
        store.each_checked(|s, checks| {
            for f in &checks.findings {
                let key = key(s, f);
                let entry = all.entry(key.clone()).or_insert_with(|| Finding {
                    verdict: marks.get(&key).copied(),
                    key,
                    group: group(s, f),
                    method: s.method.clone(),
                    host: s.host.clone(),
                    path: if whole_host(f.custom.as_ref().and_then(|c| c.base).unwrap_or(f.rule)) { String::new() } else { path_shape(&s.path) },
                    app: None,
                    found: f.clone(),
                    flows: Vec::new(),
                    last_ms: 0,
                });
                entry.app = s.app.clone().or(entry.app.take());
                entry.found = f.clone();
                entry.last_ms = s.started_ms;
                if entry.flows.last() != Some(&s.id) {
                    entry.flows.push(s.id);
                }
            }
        });
        let mut out: Vec<Finding> = all.into_values().collect();
        sort(&mut out);
        out
    }

    /// Those the user saved, in the same order and with the same marks.
    pub fn saved(&self, store: &FlowStore) -> Vec<Finding> {
        let mut out = store.saved.list();
        let marks = self.marks.lock();
        out.iter_mut().for_each(|f| f.verdict = marks.by_key.get(&f.key).map(|m| m.verdict));
        drop(marks);
        sort(&mut out);
        out
    }

    /// Saves those of `keys` that are in the list, or deletes them from the saved ones.
    pub fn save(&self, store: &FlowStore, keys: &[impl AsRef<str>], on: bool) -> Result<()> {
        if on {
            let keys: HashSet<&str> = keys.iter().map(AsRef::as_ref).collect();
            let found: Vec<Finding> = self.list(store).into_iter().filter(|f| keys.contains(f.key.as_str())).collect();
            anyhow::ensure!(!found.is_empty(), "finding not found");
            store.saved.add(store, found)?;
        } else {
            store.saved.remove(keys)?;
        }
        self.moved();
        Ok(())
    }

    /// Marks those of `keys` that are in the list or saved, or takes their marks off.
    pub fn mark(&self, store: &FlowStore, keys: &[impl AsRef<str>], verdict: Option<FindingVerdict>) -> Result<()> {
        let keys: HashSet<&str> = keys.iter().map(AsRef::as_ref).collect();
        let new: Vec<(String, Mark)> = match verdict {
            Some(verdict) => {
                let found = self.saved(store).into_iter().chain(self.list(store)).filter(|f| keys.contains(f.key.as_str()));
                let new: Vec<_> = found.map(|f| (f.key.clone(), Mark { verdict, at_ms: now_ms(), example: example(&f) })).collect();
                anyhow::ensure!(!new.is_empty(), "finding not found");
                new
            }
            None => Vec::new(),
        };
        {
            let mut marks = self.marks.lock();
            let mut next = marks.by_key.clone();
            // One whose requests went meanwhile keeps the mark it had.
            next.retain(|k, _| verdict.is_some() || !keys.contains(k.as_str()));
            next.extend(new);
            // Not saved, not marked: it would come back after a restart.
            if let Some(file) = &marks.file {
                crate::disk::replace(file, &serde_json::to_vec(&next)?).context("findings.json")?;
            }
            marks.by_key = next;
        }
        // Their flows count as changed even when their level stays: the app and the desktop page
        // read the list again, whichever of them marked it.
        store.mark_risks(|s, c| self.risk(s, c), |s, c| c.findings.iter().any(|f| keys.contains(key(s, f).as_str())));
        store.saved.marked(&keys);
        self.moved();
        Ok(())
    }

    pub fn export_false(&self) -> String {
        let marks = self.marks.lock();
        let examples: Vec<&Value> =
            marks.by_key.values().filter(|m| m.verdict == FindingVerdict::FalsePositive).map(|m| &m.example).collect();
        serde_json::to_string_pretty(&json!({ "format": "httpsapsan-false-positives", "rules": VERSION, "examples": examples })).unwrap_or_default()
    }

    /// Runs the rules over one flow.
    fn inspect(&self, sample: &Sample) -> Vec<FlowFinding> {
        let d = &sample.detail;
        let s = &d.summary;
        // Sent by HttpSapsan itself, not by an app.
        if s.tag.as_deref() == Some("replay") {
            return Vec::new();
        }
        let mock = s.mock.clone().unwrap_or_default();
        let held = d.intercept.as_ref().map(|i| i.outcome);
        // What the user or a rule wrote says nothing about the app or its server.
        let own_request = mock.request_rule.is_none() && held != Some(HoldOutcome::Modified);
        let own_answer = mock.mock_rule.is_none()
            && mock.response_rule.is_none()
            && !matches!(held, Some(HoldOutcome::Synthetic | HoldOutcome::AutoSynthetic | HoldOutcome::RepeatDropped));
        let flow = Flow::new(sample, own_request, own_answer);
        let mut out = Out::default();
        self.builtin(&flow, &mut out);
        self.custom(&flow, &mut out);
        out.0
    }

    fn builtin(&self, flow: &Flow, out: &mut Out) {
        for rule in [secrets, url_words, cleartext, personal_cleartext, shared_login, person_in_url, tokens, password_in_answer, trusted_client, object_id, server_error, server_file, java_object, internal_address, server_version, card_number, trackers] {
            rule(flow, out);
        }
        if flow.own_request {
            self.token_elsewhere(flow, out);
        }
    }

    /// A token belongs to the site it was first used on as Authorization.
    fn token_elsewhere(&self, flow: &Flow, out: &mut Out) {
        let here = site(&flow.s.host);
        let app = flow.s.app.as_ref().map_or("", |a| a.package.as_str());
        let id = |token: &str| {
            let mut h = std::collections::hash_map::DefaultHasher::new();
            (app, token).hash(&mut h);
            h.finish()
        };
        let mut homes = self.homes.lock();
        let tracker = is_tracker(&flow.s.host);
        let own = flow.auth_token();
        let mut seen = |token: &str, place, text: String, shown: &str| {
            let Some(home) = homes.get(&id(token)) else { return };
            if *home == here || is_identity(home) || is_identity(&here) || same_owner(home, &here) {
                return;
            }
            let level = if tracker { RiskLevel::High } else { RiskLevel::Medium };
            if off("HS-1103") {
                return;
            }
            out.add(FindingRule::TokenElsewhere, level, !tracker, home, place, text, Some(shown));
        };
        if let Some((name, token)) = &own {
            seen(token, FindingPlace::RequestHeader, format!("{name}: {token}"), token);
        }
        for v in flow.request_values() {
            let token = v.text.strip_prefix("Bearer ").unwrap_or(&v.text);
            if token.len() >= 20 {
                seen(token, v.place, v.line(), token);
            }
        }
        if let Some((_, token)) = own.filter(|_| !tracker) {
            if homes.len() >= HOMES_MAX {
                homes.clear();
            }
            homes.entry(id(&token)).or_insert(here);
        }
    }
}

// ---------------------------------------------------------------- what the rules look at

/// A named value of a request or an answer: a field of JSON or of a form, a parameter of the URL.
struct Field {
    place: FindingPlace,
    /// The names of the objects around it, joined with dots.
    parents: String,
    depth: usize,
    name: String,
    text: String,
    json: bool,
    /// Not in quotes in JSON.
    number: bool,
    boolean: bool,
    /// Inside an object of schema.org: what a page says of itself.
    markup: bool,
}

impl Field {
    fn word(&self) -> String {
        plain(&self.name)
    }

    fn line(&self) -> String {
        match (self.json, self.number || self.boolean) {
            (true, true) => format!("\"{}\": {}", self.name, self.text),
            (true, false) => format!("\"{}\": \"{}\"", self.name, self.text),
            _ => format!("{}={}", self.name, self.text),
        }
    }
}

struct Flow<'a> {
    d: &'a FlowDetail,
    s: &'a FlowSummary,
    own_request: bool,
    own_answer: bool,
    query: Vec<Field>,
    /// The fields of a body, or its text when it is of another kind.
    request: Vec<Field>,
    request_text: Option<String>,
    answer: Vec<Field>,
    answer_text: Option<String>,
}

impl<'a> Flow<'a> {
    fn new(sample: &'a Sample, own_request: bool, own_answer: bool) -> Self {
        let d = &sample.detail;
        let query = d.summary.path.split_once('?').map_or("", |(_, q)| q);
        let (request, request_text) = match own_request {
            true => body(&sample.request, &d.request_headers, FindingPlace::RequestBody),
            false => Default::default(),
        };
        let (answer, answer_text) = match own_answer {
            true => body(&sample.response, &d.response_headers, FindingPlace::ResponseBody),
            false => Default::default(),
        };
        Self {
            d,
            s: &d.summary,
            own_request,
            own_answer,
            query: if own_request { form(query, FindingPlace::Url) } else { Vec::new() },
            request,
            request_text,
            answer,
            answer_text,
        }
    }

    fn ok(&self) -> bool {
        self.s.status.is_some_and(|c| (200..300).contains(&c))
    }

    fn request_values(&self) -> impl Iterator<Item = &Field> {
        self.query.iter().chain(&self.request)
    }

    /// The token of Authorization or of a header like it, with the header's name.
    fn auth_token(&self) -> Option<(String, String)> {
        let h = self.d.request_headers.iter().find(|h| {
            matches!(h.name.to_ascii_lowercase().as_str(), "authorization" | "x-auth-token" | "x-access-token" | "x-session-token")
        })?;
        let v = h.value.trim();
        let token = v.split_once(' ').map_or(v, |(_, t)| t.trim());
        (token.len() >= 16).then(|| (h.name.clone(), token.to_owned()))
    }

    fn cookies(&self) -> impl Iterator<Item = (&str, &str)> {
        let cookies = self.d.request_headers.iter().filter(|h| h.name.eq_ignore_ascii_case("cookie"));
        cookies.flat_map(|h| h.value.split(';')).filter_map(|c| c.trim().split_once('='))
    }
}

/// The findings of one flow so far.
#[derive(Default)]
struct Out(Vec<FlowFinding>);

impl Out {
    #[allow(clippy::too_many_arguments)]
    fn add(&mut self, rule: FindingRule, level: RiskLevel, unproven: bool, subject: &str, place: FindingPlace, text: String, secret: Option<&str>) {
        let same = |f: &&FlowFinding| f.rule == rule;
        if self.0.iter().filter(same).count() >= PER_RULE || self.0.iter().any(|f| f.rule == rule && f.subject == subject) {
            return;
        }
        let (text, secret) = shorten(text, secret);
        self.0.push(FlowFinding { rule, level, unproven, subject: subject.to_owned(), place, text, secret, custom: None });
    }
}

/// One line of at most [TEXT_MAX] characters, and what is left in it of the secret.
fn shorten(text: String, secret: Option<&str>) -> (String, Option<String>) {
    let text = text.replace(['\n', '\r', '\t'], " ");
    let secret = secret.map(|s| s.replace(['\n', '\r', '\t'], " ")).filter(|s| !s.is_empty());
    let start = secret.as_ref().and_then(|s| text.find(s.as_str()));
    let Some((cut, _)) = text.char_indices().nth(TEXT_MAX) else { return (text, secret) };
    let shown = format!("{}…", &text[..cut]);
    let left = match (secret, start) {
        (Some(s), Some(at)) if at < cut => Some(text[at..cut.min(at + s.len())].to_owned()),
        _ => None,
    };
    (shown, left)
}

/// `is_admin`, `isAdmin` and `is-admin` as one word.
fn plain(name: &str) -> String {
    name.chars().filter(|c| c.is_alphanumeric()).flat_map(char::to_lowercase).collect()
}

pub(crate) fn unescape(s: &str) -> String {
    let b = s.as_bytes();
    let mut out = Vec::with_capacity(b.len());
    let mut i = 0;
    while i < b.len() {
        let hex = |at: usize| b.get(at).and_then(|c| (*c as char).to_digit(16));
        match (b[i], hex(i + 1), hex(i + 2)) {
            (b'%', Some(h), Some(l)) => {
                out.push((h * 16 + l) as u8);
                i += 3;
                continue;
            }
            (b'+', ..) => out.push(b' '),
            (c, ..) => out.push(c),
        }
        i += 1;
    }
    String::from_utf8_lossy(&out).into_owned()
}

fn form(text: &str, place: FindingPlace) -> Vec<Field> {
    let pairs = text.split('&').filter_map(|p| p.split_once('='));
    let field = |(k, v): (&str, &str)| Field {
        place,
        parents: String::new(),
        depth: 0,
        name: unescape(k),
        text: unescape(v),
        json: false,
        number: false,
        boolean: false,
        markup: false,
    };
    pairs.take(500).map(field).collect()
}

/// The fields of a body, or its text when it has none.
fn body(raw: &[u8], headers: &[Header], place: FindingPlace) -> (Vec<Field>, Option<String>) {
    if raw.is_empty() {
        return Default::default();
    }
    let kind = header(headers, "content-type").unwrap_or("").to_ascii_lowercase();
    let not_text = ["image/", "audio/", "video/", "font/", "octet-stream", "javascript", "css", "protobuf", "grpc", "zip", "pdf", "multipart/"];
    if not_text.iter().any(|t| kind.contains(t)) {
        return Default::default();
    }
    let Some(bytes) = crate::mock::decode_limited(raw, header(headers, "content-encoding"), UNPACKED_MAX) else { return Default::default() };
    let text = match String::from_utf8(bytes) {
        Ok(t) => t,
        // A character cut at the end is one thing, a binary body another.
        Err(e) if e.utf8_error().error_len().is_none() => String::from_utf8_lossy(e.as_bytes()).into_owned(),
        Err(_) => return Default::default(),
    };
    if kind.contains("x-www-form-urlencoded") {
        return (form(&text, place), None);
    }
    if text.trim_start().starts_with(['{', '[']) {
        if let Ok(v) = serde_json::from_str::<Value>(&text) {
            let mut fields = Vec::new();
            walk(&v, "", "", 0, place, false, &mut fields);
            return (fields, None);
        }
    }
    let xml = (kind.contains("xml") && !kind.contains("xhtml") && !kind.contains("dash")) || text.trim_start().starts_with("<?xml");
    if xml {
        let mut fields = Vec::new();
        walk_xml(&text, "", 0, place, &mut fields);
        if !fields.is_empty() {
            return (fields, None);
        }
    }
    (Vec::new(), Some(text))
}

/// One piece of XML: a comment, CDATA, a declaration, or a tag with its name and attributes.
static XML_PIECE: Lazy<Regex> =
    Lazy::new(|| Regex::new(r#"(?s)<!--.*?-->|<!\[CDATA\[(.*?)\]\]>|<[?!][^>]*>|<(/?)([A-Za-z_][\w:.-]*)((?:[^<>"']|"[^"]*"|'[^']*')*?)(/?)>"#).unwrap());
static XML_ATTR: Lazy<Regex> = Lazy::new(|| Regex::new(r#"([A-Za-z_][\w:.-]*)\s*=\s*(?:"([^"]*)"|'([^']*)')"#).unwrap());

fn xml_text(s: &str) -> String {
    if !s.contains('&') {
        return s.trim().to_owned();
    }
    let s = s.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&apos;", "'").replace("&#39;", "'").replace("&#34;", "\"");
    s.replace("&amp;", "&").trim().to_owned()
}

/// The attributes and the texts of XML, as the fields of JSON are. A web service often answers with
/// XML or JSON inside a string: that is looked into, too.
fn walk_xml(text: &str, parents: &str, depth: usize, place: FindingPlace, out: &mut Vec<Field>) {
    let local = |n: &str| n.rsplit(':').next().unwrap_or(n).to_owned();
    let mut open: Vec<String> = Vec::new();
    let mut last = 0;
    let path = |open: &[String]| [parents].into_iter().filter(|p| !p.is_empty()).chain(open.iter().map(String::as_str)).collect::<Vec<_>>().join(".");
    let field = |name: String, text: String, open: &[String]| Field {
        place,
        parents: path(open),
        depth: depth + open.len(),
        name,
        text,
        json: false,
        number: false,
        boolean: false,
        markup: false,
    };
    let value = |raw: String, open: &[String], out: &mut Vec<Field>| {
        let Some((name, outer)) = open.split_last().filter(|_| !raw.is_empty()) else { return };
        if raw.starts_with('<') && raw.ends_with('>') && depth == 0 {
            return walk_xml(&raw, &path(open), depth + open.len(), place, out);
        }
        if raw.starts_with(['{', '[']) {
            if let Ok(v) = serde_json::from_str::<Value>(&raw) {
                return walk(&v, name, &path(outer), depth + open.len(), place, false, out);
            }
        }
        out.push(field(name.clone(), raw, outer));
    };
    for m in XML_PIECE.captures_iter(text) {
        if out.len() >= VALUES_MAX {
            return;
        }
        let whole = m.get(0).unwrap();
        value(xml_text(&text[last..whole.start()]), &open, out);
        last = whole.end();
        if let Some(raw) = m.get(1) {
            value(raw.as_str().trim().to_owned(), &open, out);
        }
        let Some(name) = m.get(3) else { continue };
        if !m[2].is_empty() {
            open.pop();
            continue;
        }
        open.push(local(name.as_str()));
        for a in XML_ATTR.captures_iter(&m[4]) {
            if !a[1].starts_with("xmlns") {
                let v = a.get(2).or(a.get(3)).map_or("", |v| v.as_str());
                out.push(field(local(&a[1]), xml_text(v), &open));
            }
        }
        if !m[5].is_empty() {
            open.pop();
        }
    }
}

fn is_schema_org(m: &serde_json::Map<String, Value>) -> bool {
    m.get("@context").is_some_and(|c| c.to_string().contains("schema.org"))
}

fn walk(v: &Value, name: &str, parents: &str, depth: usize, place: FindingPlace, markup: bool, out: &mut Vec<Field>) {
    if out.len() >= VALUES_MAX {
        return;
    }
    let text = match v {
        Value::Object(m) => {
            let inside = if parents.is_empty() { name.to_owned() } else { format!("{parents}.{name}") };
            // The whole body in the words of schema.org is an event of the app, not a page.
            let markup = markup || (depth > 0 && is_schema_org(m));
            return m.iter().for_each(|(k, v)| walk(v, k, &inside, depth + 1, place, markup, out));
        }
        Value::Array(a) => return a.iter().for_each(|v| walk(v, name, parents, depth, place, markup, out)),
        Value::Null => return,
        Value::String(s) => s.clone(),
        other => other.to_string(),
    };
    out.push(Field { place, parents: parents.to_owned(), depth, name: name.to_owned(), text, json: true, number: v.is_number(), boolean: v.is_boolean(), markup });
}

// ---------------------------------------------------------------- hosts

fn is_ip(host: &str) -> bool {
    host.trim_matches(['[', ']']).parse::<IpAddr>().is_ok()
}

/// On the phone itself or in its own network.
fn is_local(host: &str) -> bool {
    match host.trim_matches(['[', ']']).parse::<IpAddr>() {
        Ok(IpAddr::V4(a)) => a.is_private() || a.is_loopback() || a.is_link_local(),
        Ok(IpAddr::V6(a)) => a.is_loopback() || (a.segments()[0] & 0xfe00) == 0xfc00 || (a.segments()[0] & 0xffc0) == 0xfe80,
        Err(_) => host == "localhost" || [".local", ".localhost", ".lan", ".home.arpa"].iter().any(|e| host.ends_with(e)),
    }
}

/// `api.shop.co.uk` and `cdn.shop.co.uk` are one site. No list of public suffixes: a short second
/// level under a country counts as one.
fn site(host: &str) -> String {
    let host = host.to_ascii_lowercase();
    if is_ip(&host) {
        return host;
    }
    let parts: Vec<&str> = host.rsplit('.').collect();
    let second = ["co", "com", "gov", "org", "net", "edu", "ac", "in", "or", "ne", "go"];
    let n = if parts.len() > 2 && parts[0].len() == 2 && second.contains(&parts[1]) { 3 } else { 2 };
    parts.into_iter().take(n).collect::<Vec<_>>().into_iter().rev().collect::<Vec<_>>().join(".")
}

fn under(host: &str, names: &[&str]) -> bool {
    let host = host.to_ascii_lowercase();
    names.iter().any(|n| host == *n || host.strip_suffix(n).is_some_and(|h| h.ends_with('.')))
}

/// Analytics, advertising and crash reports.
pub(crate) fn is_tracker(host: &str) -> bool {
    const NAMES: &[&str] = &[
        "google-analytics.com", "app-measurement.com", "googletagmanager.com", "doubleclick.net", "googlesyndication.com",
        "googleadservices.com", "crashlytics.com", "firebaselogging-pa.googleapis.com", "amplitude.com", "mixpanel.com", "appsflyer.com",
        "appsflyersdk.com", "adjust.com", "adjust.io", "branch.io", "segment.io", "segment.com", "sentry.io", "bugsnag.com",
        "datadoghq.com", "datadoghq.eu", "newrelic.com", "nr-data.net", "onesignal.com", "clevertap.com", "clevertap-prod.com",
        "braze.com", "braze.eu", "appboy.com", "graph.facebook.com", "appmetrica.yandex.net", "appmetrica.yandex.ru", "mc.yandex.ru",
        "flurry.com", "hotjar.com", "fullstory.com", "smartlook.com", "smartlook.cloud", "uxcam.com", "instabug.com", "unity3d.com",
        "applovin.com", "ironsrc.com", "supersonicads.com", "vungle.com", "criteo.com", "moengage.com", "leanplum.com", "posthog.com",
        "clarity.ms", "logrocket.com", "logrocket.io", "analytics.tiktok.com", "tr.snapchat.com", "esputnik.com", "kochava.com",
        "singular.net", "adcolony.com", "chartboost.com", "inmobi.com",
    ];
    under(host, NAMES)
}

/// Sign-in services: a token of theirs goes to the app's own server on purpose.
fn is_identity(host: &str) -> bool {
    const NAMES: &[&str] = &[
        "auth0.com", "okta.com", "amazoncognito.com", "amazonaws.com", "microsoftonline.com", "b2clogin.com", "googleapis.com",
        "google.com", "apple.com", "facebook.com", "firebaseapp.com",
    ];
    under(host, NAMES)
}

fn same_owner(a: &str, b: &str) -> bool {
    const OWNERS: &[&[&str]] = &[
        &["google.com", "googleapis.com", "youtube.com", "gstatic.com", "gvt1.com", "gvt2.com", "googleusercontent.com", "android.com"],
        &["facebook.com", "instagram.com", "whatsapp.com", "whatsapp.net", "fbcdn.net", "messenger.com", "meta.com"],
        &["microsoft.com", "live.com", "office.com", "office365.com", "outlook.com", "skype.com", "windows.net", "azure.com"],
        &["amazon.com", "amazonaws.com", "media-amazon.com"],
        &["apple.com", "icloud.com", "mzstatic.com"],
    ];
    if OWNERS.iter().any(|o| o.contains(&a) && o.contains(&b)) {
        return true;
    }
    // shop.com and shop.io, shop.com and shop-cdn.net.
    let name = |h: &str| h.split('.').next().unwrap_or("").to_owned();
    let (a, b) = (name(a), name(b));
    a.len() >= 4 && b.len() >= 4 && (a.starts_with(&b) || b.starts_with(&a))
}

// ---------------------------------------------------------------- the rules

/// The patterns and the word lists of the built-in rules, with an id for each rule. The checks below
/// read them from here, and the app shows this very file: what is shown is what runs.
pub const BUILTIN: &str = include_str!("builtin_rules.json");

#[derive(Deserialize)]
struct BuiltinRule {
    id: String,
    rule: String,
    level: String,
    #[serde(default)]
    subject: String,
    #[serde(default)]
    regex: String,
    #[serde(default)]
    near_regex: String,
    /// Its lists of words, and what is there only to be shown.
    #[serde(flatten)]
    words: HashMap<String, Value>,
}

#[derive(Deserialize)]
struct Builtin {
    lists: HashMap<String, Vec<String>>,
    rules: Vec<BuiltinRule>,
}

static RULES: Lazy<Builtin> = Lazy::new(|| serde_json::from_str(BUILTIN).expect("builtin_rules.json"));

/// A built-in check run for one of the user's rules: only that check, with the words of the rule
/// in place of the lists it names.
pub struct Base {
    id: &'static str,
    lists: HashMap<&'static str, Vec<String>>,
}

thread_local!(static BASE: std::cell::Cell<Option<*const Base>> = const { std::cell::Cell::new(None) });

const WORDS_MAX: usize = 500;

impl Base {
    pub fn new(id: &str, words: &BTreeMap<String, Value>) -> Result<Self> {
        let rule = RULES.rules.iter().find(|r| r.id == id).with_context(|| format!("there is no built-in rule {id}"))?;
        let mut lists = HashMap::new();
        for (key, given) in words {
            // Only where every word comes from a list: some rules tell their fields apart.
            let names: Option<Vec<&'static str>> =
                rule.words.get(key).and_then(Value::as_array).and_then(|a| a.iter().map(|v| v.as_str()?.strip_prefix('$')).collect());
            let names = names.with_context(|| format!("{id} has no \"{key}\" to change"))?;
            let given = given.as_array().and_then(|a| a.iter().map(Value::as_str).collect::<Option<Vec<_>>>());
            let given = given.filter(|g| g.len() <= WORDS_MAX && g.iter().all(|w| w.len() <= 200)).with_context(|| format!("\"{key}\" is not a list of at most {WORDS_MAX} words"))?;
            for name in names {
                // As the checks compare them: names of fields without case and signs, secrets as they are.
                let own = given.iter().map(|w| match key.as_str() {
                    "fields" | "objects" | "name_contains" => plain(w),
                    _ if name == "weak_secrets" => (*w).to_owned(),
                    _ => w.trim().to_lowercase(),
                });
                lists.insert(name, own.filter(|w| !w.is_empty()).collect());
            }
        }
        Ok(Self { id: &rule.id, lists })
    }

    /// Runs `f` with this check alone turned on.
    fn alone<R>(&self, f: impl FnOnce() -> R) -> R {
        struct Back;
        impl Drop for Back {
            fn drop(&mut self) {
                BASE.set(None);
            }
        }
        let _back = Back;
        BASE.set(Some(self));
        f()
    }

    /// The one that runs now on this thread.
    fn now<R>(f: impl FnOnce(Option<&Base>) -> R) -> R {
        // SAFETY: set only in `alone`, which holds the reference until it is taken back.
        f(BASE.get().map(|b| unsafe { &*b }))
    }
}

fn list(name: &str) -> std::borrow::Cow<'static, [String]> {
    Base::now(|b| match b.and_then(|b| b.lists.get(name)) {
        Some(own) => own.clone().into(),
        None => RULES.lists[name].as_slice().into(),
    })
}

fn listed(name: &str, word: &str) -> bool {
    Base::now(|b| b.and_then(|b| b.lists.get(name)).unwrap_or(&RULES.lists[name]).iter().any(|w| w == word))
}

fn pattern(id: &str, key: &str) -> Regex {
    let r = RULES.rules.iter().find(|r| r.id == id).expect(id);
    Regex::new(if key == "near_regex" { &r.near_regex } else { &r.regex }).unwrap()
}

/// The user turned this rule off, or a rule of the user's runs another one.
fn off(id: &str) -> bool {
    Base::now(|b| b.map(|b| b.id != id)).unwrap_or_else(|| crate::security_rules::switched(id) == Some(false))
}

/// The user turned on the low rule that makes such findings.
fn low_on(rule: FindingRule) -> bool {
    let name = format!("{rule:?}");
    let low = RULES.rules.iter().filter(|r| r.level == "low" && r.rule.eq_ignore_ascii_case(&name));
    low.into_iter().any(|r| crate::security_rules::switched(&r.id) == Some(true))
}

/// The patterns of one kind of finding, each with its rule's id and what it finds. AWS needs two
/// and is apart.
type Patterns = Vec<(&'static str, &'static str, Regex)>;

fn patterns_of(rule: &str) -> Patterns {
    let of = RULES.rules.iter().filter(|r| r.rule == rule && r.near_regex.is_empty());
    of.map(|r| (r.id.as_str(), r.subject.as_str(), Regex::new(&r.regex).unwrap())).collect()
}

/// Keys that only a server may have, by their form. Those meant to be in an app (Google's `AIza`,
/// Stripe's `pk_live`) are not here. The key is the first group.
static SECRETS: Lazy<Patterns> = Lazy::new(|| patterns_of("secretKey"));
/// Any of the above may be here: most values are passed over with one search.
static SECRET_HINT: Lazy<Regex> = Lazy::new(|| {
    Regex::new(r"[sr]k_live_|gh[pousr]_|github_pat_|glpat-|xox[abprs]-|hooks\.slack|/api/webhooks/|SG\.|sk-|:AA|shp(?:at|ca|pa|ss)_|sq0csp-|npm_|dop_v1_|key-|GOCSPX-|PRIVATE KEY|hf_|gsk_|xai-|pplx-|r8_|sb_secret_|sbp_|ABSK|AccountKey=|SharedAccessKey=|hvs\.|ntn_|pat[0-9A-Za-z]{14}\.|figd_|ATAT|PMAK-|dckr_pat_|dapi|re_|xkeysib-|os_v2_|pdl_live_|sk\.eyJ").unwrap()
});
/// Addresses of databases with a login and a password in them.
static DATABASES: Lazy<Patterns> = Lazy::new(|| patterns_of("databaseLogin"));
static DATABASE_HINT: Lazy<Regex> = Lazy::new(|| Regex::new(r"(?i)jdbc:|mongodb(?:\+srv)?://|postgres(?:ql)?://|mysql://|mariadb://|rediss?://").unwrap());
static AWS_ID: Lazy<Regex> = Lazy::new(|| pattern("HS-1018", "near_regex"));
static AWS_SECRET: Lazy<Regex> = Lazy::new(|| pattern("HS-1018", "regex"));

/// The keys and the logins of databases in a text, whatever rules are turned off.
pub(crate) fn secret_keys(text: &str) -> Vec<String> {
    let kinds = [(&SECRETS, &SECRET_HINT), (&DATABASES, &DATABASE_HINT)];
    let here = kinds.into_iter().filter(|(_, hint)| hint.is_match(text)).flat_map(|(patterns, _)| patterns.iter());
    // The line that says what a PEM is goes on to the key itself.
    let keys = here.filter(|p| p.1 != "PEM").flat_map(|(_, _, re)| re.captures_iter(text));
    keys.filter_map(|c| Some(c.get(1)?.as_str().to_owned())).collect()
}

fn secrets(f: &Flow, out: &mut Out) {
    let mut look = |text: &str, place, line: &dyn Fn() -> String| {
        if text.len() < 16 {
            return;
        }
        let kinds = [(FindingRule::SecretKey, &SECRETS, &SECRET_HINT), (FindingRule::DatabaseLogin, &DATABASES, &DATABASE_HINT)];
        for (rule, patterns, _) in kinds.into_iter().filter(|(_, _, hint)| hint.is_match(text)) {
            for (_, who, re) in patterns.iter().filter(|p| !off(p.0)) {
                // The listening key of a notification hub is given to apps on purpose.
                let found = re.captures_iter(text).find(|c| !c[0].contains("DefaultListen"));
                if let Some(m) = found.and_then(|c| c.get(1)) {
                    let line = line();
                    // A long value: only the part around the key.
                    let line = if line.len() > TEXT_MAX { around(text, m.start(), m.end()) } else { line };
                    out.add(rule, RiskLevel::High, false, who, place, line, (*who != "PEM").then_some(m.as_str()));
                }
            }
        }
    };
    if f.own_request {
        let url = unescape(&f.s.path);
        look(&url, FindingPlace::Url, &|| url.clone());
        for h in &f.d.request_headers {
            look(&h.value, FindingPlace::RequestHeader, &|| format!("{}: {}", h.name, h.value));
        }
    }
    for (fields, text, place) in [(&f.request, &f.request_text, FindingPlace::RequestBody), (&f.answer, &f.answer_text, FindingPlace::ResponseBody)] {
        for v in fields.iter() {
            look(&v.text, place, &|| v.line());
        }
        if let Some(t) = text {
            look(t, place, &|| t.clone());
        }
    }
    // An AWS id alone is no secret, and signed links are full of them: the secret must be beside it.
    for fields in [&f.request, &f.answer] {
        if !off("HS-1018") && fields.iter().any(|v| AWS_ID.is_match(&v.text)) {
            if let Some(v) = fields.iter().find(|v| v.word().contains("secret") && AWS_SECRET.is_match(&v.text)) {
                out.add(FindingRule::SecretKey, RiskLevel::High, false, "AWS", v.place, v.line(), Some(&v.text));
            }
        }
    }
}

/// The line of `text` around a match, 60 characters to each side at most.
fn around(text: &str, start: usize, end: usize) -> String {
    let left = text[..start].char_indices().rev().take(60).take_while(|(_, c)| *c != '\n').last().map_or(start, |(i, _)| i);
    let right = text[end..].char_indices().take(60).take_while(|(_, c)| *c != '\n').last().map_or(end, |(i, c)| end + i + c.len_utf8());
    text[left..right].trim().to_owned()
}

fn is_password(word: &str) -> bool {
    listed("password_fields", word)
}

fn filled(v: &str) -> bool {
    v.len() >= 4 && !matches!(v, "null" | "true" | "false" | "undefined") && !v.chars().all(|c| "*•xX.".contains(c))
}

fn url_words(f: &Flow, out: &mut Out) {
    let kind = f.s.content_type.as_deref().unwrap_or("");
    let file = f.s.path.split('?').next().unwrap_or("").rsplit('/').next().is_some_and(|n| n.contains('.'));
    // Links to files are signed this way on purpose.
    let link = file || ["image/", "video/", "audio/", "octet-stream", "mpegurl"].iter().any(|t| kind.contains(t));
    for q in &f.query {
        let word = q.word();
        if (is_password(&word) || listed("password_url_fields", &word)) && filled(&q.text) && !off("HS-1101") {
            out.add(FindingRule::PasswordInUrl, RiskLevel::Medium, false, &q.name, FindingPlace::Url, q.line(), Some(&q.text));
        }
        let token = listed("token_url_fields", &word);
        if token && !off("HS-1102") && !link && q.text.len() >= 16 && !is_tracker(&f.s.host) {
            out.add(FindingRule::TokenInUrl, RiskLevel::Medium, false, &q.name, FindingPlace::Url, q.line(), Some(&q.text));
        }
    }
}

fn is_session(name: &str) -> bool {
    let n = plain(name);
    ["sess", "token", "jwt", "auth"].iter().any(|w| n.contains(w)) || n == "sid" || n == "connectsid"
}

fn cleartext(f: &Flow, out: &mut Out) {
    if f.s.scheme != "http" || is_local(&f.s.host) || !f.own_request {
        return;
    }
    let host = f.s.host.to_ascii_lowercase();
    let path = f.s.path.to_ascii_lowercase();
    // Checks of the network and of certificates have to go without TLS.
    if ["connectivitycheck.", "ocsp.", "crl.", "captive.", "detectportal."].iter().any(|h| host.starts_with(h))
        || ["generate_204", "gen_204", "/ocsp", ".crl", ".crt", ".cer"].iter().any(|p| path.contains(p))
        || f.s.content_type.as_deref().is_some_and(|t| t.contains("ocsp") || t.contains("pkix"))
    {
        return;
    }
    let password = f.request_values().find(|v| is_password(&v.word()) && filled(&v.text));
    let login = if let Some(v) = password {
        Some((v.place, v.line(), v.text.clone()))
    } else if let Some((name, token)) = f.auth_token() {
        Some((FindingPlace::RequestHeader, format!("{name}: {token}"), token))
    } else {
        let cookie = f.cookies().find(|(n, v)| is_session(n) && v.len() >= 16);
        cookie.map(|(n, v)| (FindingPlace::RequestHeader, format!("cookie: {n}={v}"), v.to_owned()))
    };
    match login {
        Some(_) if off("HS-1901") => {}
        Some((place, line, secret)) => out.add(FindingRule::CleartextLogin, RiskLevel::High, false, "", place, line, Some(&secret)),
        None if off("HS-1903") => {}
        None => out.add(FindingRule::Cleartext, RiskLevel::Low, false, "", FindingPlace::Url, format!("http://{}{}", f.s.host, path_shape(&f.s.path)), None),
    }
}

/// `mobile`, `android-app`, `api_client1`: the name of a program, not of a person.
fn is_service_name(login: &str) -> bool {
    // They say nothing alone: people try an app as "test".
    let login = login.trim().to_ascii_lowercase();
    let parts: Vec<&str> = login.split(['-', '_', '.', ' ']).map(|p| p.trim_end_matches(|c: char| c.is_ascii_digit())).filter(|p| !p.is_empty()).collect();
    parts.iter().any(|p| listed("service_names", p)) && parts.iter().all(|p| listed("service_names", p) || listed("service_words", p))
}

/// A sign-in the server took, as a program: its password is in every copy of the app.
fn shared_login(f: &Flow, out: &mut Out) {
    // The admin of a router at home is a person.
    if off("HS-1302") || !f.ok() || !f.own_request || is_local(&f.s.host) || is_tracker(&f.s.host) {
        return;
    }
    let is_login = |w: &str| listed("login_fields", w);
    for v in f.request_values().filter(|v| is_login(&v.word()) && is_service_name(&v.text)) {
        let beside = f.request_values().find(|p| p.place == v.place && p.parents == v.parents && is_password(&p.word()) && filled(&p.text));
        if let Some(p) = beside {
            let text = format!("{}, {}", v.line(), p.line());
            out.add(FindingRule::SharedLogin, RiskLevel::High, true, v.text.trim(), v.place, text, Some(&p.text));
        }
    }
    let basic = f.d.request_headers.iter().filter(|h| h.name.eq_ignore_ascii_case("authorization"));
    for (h, coded) in basic.filter_map(|h| Some((h, h.value.trim().split_once(' ').filter(|(k, _)| k.eq_ignore_ascii_case("basic"))?.1.trim()))) {
        let Some(pair) = STANDARD.decode(coded).ok().and_then(|b| String::from_utf8(b).ok()) else { continue };
        if let Some((login, _)) = pair.split_once(':').filter(|(l, p)| is_service_name(l) && filled(p)) {
            out.add(FindingRule::SharedLogin, RiskLevel::High, true, login, FindingPlace::RequestHeader, format!("{}: {}", h.name, h.value), Some(coded));
        }
    }
}

static JWT: Lazy<Regex> = Lazy::new(|| pattern("HS-1201", "regex"));


fn json_part(b64: &str) -> Option<Value> {
    serde_json::from_slice(&URL_SAFE_NO_PAD.decode(b64).ok()?).ok()
}

fn tokens(f: &Flow, out: &mut Out) {
    let mut look = |text: &str, place, name: &str, line: &dyn Fn(&str) -> String| {
        let Some(m) = JWT.find(text) else { return };
        let token = m.as_str();
        let mut parts = token.split('.');
        let (Some(h), Some(p), Some(sig)) = (parts.next(), parts.next(), parts.next()) else { return };
        let (Some(head), Some(claims)) = (json_part(h), json_part(p)) else { return };
        let alg = head["alg"].as_str().unwrap_or("").to_ascii_lowercase();
        if off("HS-1201") {
            // The other JWT rule goes on.
        } else if alg == "none" {
            out.add(FindingRule::JwtForgeable, RiskLevel::High, false, "alg none", place, line(token), Some(token));
        } else if let (Some(alg), Ok(sig)) = (hmac_of(&alg), URL_SAFE_NO_PAD.decode(sig)) {
            let signed = &token.as_bytes()[..h.len() + 1 + p.len()];
            let secrets = list("weak_secrets");
            let found = secrets.iter().find(|s| ring::hmac::verify(&ring::hmac::Key::new(alg, s.as_bytes()), signed, &sig).is_ok());
            if let Some(secret) = found {
                out.add(FindingRule::JwtForgeable, RiskLevel::High, false, &format!("\"{secret}\""), place, line(token), Some(token));
            }
        }
        // A refresh token lives long, and a key of the app itself (Supabase) has no person in it.
        if off("HS-1202") || plain(name).contains("refresh") || matches!(claims["role"].as_str(), Some("anon")) || claims["typ"].as_str().is_some_and(|t| t.eq_ignore_ascii_case("refresh")) {
            return;
        }
        let from = claims["iat"].as_f64().unwrap_or(f.s.started_ms as f64 / 1000.0);
        let days = claims["exp"].as_f64().map(|exp| ((exp - from) / 86400.0).round() as i64);
        if days.is_none_or(|d| d > 90) {
            let days = days.map(|d| d.to_string()).unwrap_or_default();
            out.add(FindingRule::JwtLong, RiskLevel::Low, false, &days, place, line(token), Some(token));
        }
    };
    if f.own_request {
        if let Some((name, token)) = f.auth_token() {
            look(&token, FindingPlace::RequestHeader, "", &|t| format!("{name}: {t}"));
        }
        for (n, v) in f.cookies() {
            look(v, FindingPlace::RequestHeader, n, &|t| format!("cookie: {n}={t}"));
        }
    }
    for v in f.query.iter().chain(&f.answer).filter(|v| v.text.len() > 40) {
        look(&v.text, v.place, &v.name, &|_| v.line());
    }
}

fn hmac_of(alg: &str) -> Option<ring::hmac::Algorithm> {
    Some(match alg {
        "hs256" => ring::hmac::HMAC_SHA256,
        "hs384" => ring::hmac::HMAC_SHA384,
        "hs512" => ring::hmac::HMAC_SHA512,
        _ => return None,
    })
}

static PASSWORD_HASH: Lazy<Regex> = Lazy::new(|| pattern("HS-1301", "regex"));

fn password_in_answer(f: &Flow, out: &mut Out) {
    if off("HS-1301") {
        return;
    }
    for v in f.answer.iter().filter(|v| !v.number && !v.boolean) {
        let word = v.word();
        let hash = PASSWORD_HASH.is_match(&v.text);
        if !hash {
            let named = is_password(&word) || listed("password_hash_fields", &word);
            // The words of a form and the messages of a check have these names too.
            let words = v.text.contains(' ') || !v.text.is_ascii() || v.text.chars().all(|c| c.is_ascii_alphabetic()) || v.text.contains("://");
            let about = ["error", "message", "translation", "label", "valid", "locale", "string"].iter().any(|w| v.parents.to_ascii_lowercase().contains(w));
            if !named || words || about || !filled(&v.text) {
                continue;
            }
        }
        out.add(FindingRule::PasswordInResponse, RiskLevel::Medium, !hash, &v.name, v.place, v.line(), Some(&v.text));
    }
}

fn trusted_client(f: &Flow, out: &mut Out) {
    if !matches!(f.s.method.as_str(), "POST" | "PUT" | "PATCH") || is_tracker(&f.s.host) {
        return;
    }
    for v in f.request.iter().filter(|v| v.depth <= 4) {
        let word = v.word();
        let number = v.number || (!v.json && !v.text.is_empty() && v.text.parse::<f64>().is_ok());
        let yes_no = v.boolean || (!v.json && matches!(v.text.as_str(), "true" | "false" | "0" | "1"));
        // Chats with a language model name the sides so.
        let chat = || ["messages", "contents", "input"].iter().any(|w| v.parents.contains(w)) || matches!(v.text.as_str(), "user" | "assistant" | "system");
        let odd = (yes_no && listed("flag_fields", &word) && !off("HS-1401"))
            || (number && listed("money_fields", &word) && !off("HS-1402"))
            || (listed("role_fields", &word) && !off("HS-1403") && !v.text.is_empty() && !chat());
        if odd {
            out.add(FindingRule::ClientTrusted, RiskLevel::Medium, true, &v.name, v.place, v.line(), None);
        }
    }
}


/// `GetCustomerOrders` and `get-customer-orders` as their words.
fn words(name: &str) -> Vec<String> {
    let mut out = vec![String::new()];
    let mut small = false;
    for c in name.chars() {
        if !c.is_alphanumeric() || (c.is_uppercase() && small) {
            out.push(String::new());
        }
        if c.is_alphanumeric() {
            out.last_mut().unwrap().extend(c.to_lowercase());
        }
        small = c.is_lowercase() || c.is_ascii_digit();
    }
    out.retain(|w| !w.is_empty());
    out
}

fn owned(word: &str) -> bool {
    let one = word.strip_suffix("ies").map(|w| format!("{w}y"));
    let less = [Some(word.to_owned()), one, word.strip_suffix("es").map(str::to_owned), word.strip_suffix('s').map(str::to_owned)];
    less.into_iter().flatten().any(|w| listed("owned_objects", &w))
}

fn object_id(f: &Flow, out: &mut Out) {
    if off("HS-1404") || !f.ok() || !f.own_request || is_tracker(&f.s.host) {
        return;
    }
    // A picture or a page by number is not somebody's data.
    if f.s.method == "GET" && f.answer.is_empty() {
        return;
    }
    let countable = |t: &str| (2..=12).contains(&t.len()) && t.bytes().all(|b| b.is_ascii_digit());
    let path = f.s.path.split('?').next().unwrap_or("");
    let parts: Vec<&str> = path.split('/').filter(|p| !p.is_empty()).collect();
    for w in parts.windows(2) {
        // The last word is what it is: `user-orders`, not `order-statuses`.
        if countable(w[1]) && (owned(&plain(w[0])) || words(w[0]).last().is_some_and(|w| owned(w))) {
            out.add(FindingRule::ObjectId, RiskLevel::Medium, true, w[0], FindingPlace::Url, path.to_owned(), None);
        }
    }
    for q in &f.query {
        let word = q.word();
        // An OAuth client id is no person.
        if word != "clientid" && word.strip_suffix("id").is_some_and(owned) && countable(&q.text) {
            out.add(FindingRule::ObjectId, RiskLevel::Medium, true, &q.name, FindingPlace::Url, q.line(), None);
        }
    }
}

/// What a value names a person by. A phone needs its plus or a name that says so: a bar code is
/// as long.
fn person_by(name: &str, text: &str) -> Option<&'static str> {
    if EMAIL.find(text).is_some_and(|m| m.len() == text.len()) {
        return Some("email");
    }
    let digits = text.bytes().filter(u8::is_ascii_digit).count();
    let named = ["phone", "msisdn", "mobile"].iter().any(|w| name.contains(w)) || name == "tel";
    // People sign in with a phone, often written without its plus. A shorter number may be an id.
    let login = matches!(name, "login" | "username" | "userlogin" | "loginname") && (10..=13).contains(&digits);
    // A plus that was not escaped reads as a space.
    let phone = (9..=15).contains(&digits) && text.bytes().all(|b| b.is_ascii_digit() || b"+-() ".contains(&b)) && (named || login || text.starts_with(['+', ' ']));
    phone.then_some("phone")
}

/// What a field with this name says of a person.
fn about_person(name: &str) -> Option<&'static str> {
    Some(match name {
        w if listed("name_fields", w) => "name",
        w if listed("birth_fields", w) => "birth",
        w if listed("phone_fields", w) => "phone",
        "email" => "email",
        "address" => "address",
        _ => return None,
    })
}

/// A person's data anybody on the way can read. The user's own phone or address is enough in a
/// request; in an answer a phone alone may be a shop's, so two different things about a person.
fn personal_cleartext(f: &Flow, out: &mut Out) {
    if off("HS-1902") || f.s.scheme != "http" || is_local(&f.s.host) || out.0.iter().any(|o| o.rule == FindingRule::CleartextLogin) {
        return;
    }
    let mut add = |v: &Field| out.add(FindingRule::PersonalCleartext, RiskLevel::High, false, "", v.place, v.line(), Some(&v.text));
    if let Some(v) = f.request_values().find(|v| person_by(&v.word(), &v.text).is_some()) {
        return add(v);
    }
    // What stands together: the fields of one object and of those inside it.
    let known: Vec<(&Field, &str)> = f.answer.iter().filter(|v| filled(&v.text)).filter_map(|v| Some((v, about_person(&v.word())?))).collect();
    let near = |a: &Field, b: &Field| b.parents.starts_with(&a.parents);
    let person = known.iter().find(|(a, what)| matches!(*what, "name" | "birth") && known.iter().any(|(b, other)| other != what && near(a, b)));
    if let Some((v, _)) = person {
        add(v);
    }
}

/// A phone number or an address in the URL: it stays in the logs of every server on the way, and
/// another one is easily put in its place. Where people's data is asked for by it, that is said
/// instead.
fn person_in_url(f: &Flow, out: &mut Out) {
    if !f.own_request || is_tracker(&f.s.host) || is_local(&f.s.host) {
        return;
    }
    let path = unescape(&f.s.path.split('?').next().unwrap_or("").replace('+', "%2B"));
    let parts: Vec<&str> = path.split('/').filter(|p| !p.is_empty()).collect();
    let in_query = f.query.iter().filter_map(|q| Some((person_by(&q.word(), &q.text)?, q.line(), q.text.as_str())));
    let in_path = parts.iter().filter_map(|p| Some((person_by("", p)?, path.clone(), *p)));
    let lookup = is_lookup(f, &path, &parts);
    if off(if lookup { "HS-1805" } else { "HS-1804" }) {
        return;
    }
    for (what, text, who) in in_query.chain(in_path) {
        let rule = if lookup { FindingRule::PersonLookup } else { FindingRule::PersonalInUrl };
        out.add(rule, RiskLevel::Medium, true, what, FindingPlace::Url, text, Some(who));
    }
}

/// People's data is asked for: phones and addresses are known to others and can be tried.
fn is_lookup(f: &Flow, path: &str, parts: &[&str]) -> bool {
    if f.s.method != "GET" || !f.ok() || is_identity(&f.s.host) {
        return false;
    }
    let low = path.to_ascii_lowercase();
    // Signing in and signing up start with a phone, too.
    if list("sign_in_words").iter().any(|w| low.contains(w.as_str())) {
        return false;
    }
    let personal = |v: &Field| filled(&v.text) && (v.word() == "name" || about_person(&v.word()).is_some());
    parts.iter().any(|p| words(p).iter().any(|w| owned(w))) || f.answer.iter().any(personal)
}

static ERRORS: Lazy<Patterns> = Lazy::new(|| patterns_of("serverError"));

fn server_error(f: &Flow, out: &mut Out) {
    // A page about programming is full of these: only that of an error, or data.
    let page = f.answer_text.iter().filter(|_| !f.ok());
    for text in f.answer.iter().map(|v| &v.text).filter(|t| t.len() >= 12).chain(page) {
        for (_, what, re) in ERRORS.iter().filter(|p| !off(p.0)) {
            if let Some(m) = re.find(text) {
                let text = around(text, m.start(), m.end());
                return out.add(FindingRule::ServerError, RiskLevel::Medium, false, what, FindingPlace::ResponseBody, text, None);
            }
        }
    }
}

static FILES: Lazy<Patterns> = Lazy::new(|| patterns_of("serverFile"));

/// The answer is a file nobody should get from a server: its list of users, or code that should
/// have been run. A page that explains one looks the same, so somebody has to look.
fn server_file(f: &Flow, out: &mut Out) {
    let html = f.s.content_type.as_deref().is_some_and(|k| k.contains("html"));
    let whole = f.answer_text.as_ref();
    for (_, what, re) in FILES.iter().filter(|p| !off(p.0)) {
        let code = *what == "PHP";
        let fields = f.answer.iter().map(|v| &v.text).filter(|t| !code && t.len() >= 12);
        let Some((text, m)) = fields.chain(whole.filter(|_| code || !html || !f.ok())).find_map(|t| Some((t, re.find(t)?))) else { continue };
        let what = if m.as_str().starts_with(';') { "win.ini" } else { what };
        let level = if code { RiskLevel::Medium } else { RiskLevel::High };
        out.add(FindingRule::ServerFile, level, true, what, FindingPlace::ResponseBody, around(text, m.start(), m.end()), None);
    }
}

static JAVA_OBJECT: Lazy<Regex> = Lazy::new(|| pattern("HS-1509", "regex"));

/// An object packed by Java begins with the same bytes, `rO0ABX` in base64.
fn java_object(f: &Flow, out: &mut Out) {
    if off("HS-1509") || !f.own_request {
        return;
    }
    let mut add = |place, text: String| out.add(FindingRule::JavaObject, RiskLevel::Medium, true, "", place, text, None);
    let url = unescape(&f.s.path);
    if let Some(m) = JAVA_OBJECT.captures(&url).and_then(|c| c.get(1)) {
        return add(FindingPlace::Url, around(&url, m.start(), m.end()));
    }
    for h in &f.d.request_headers {
        let kind = h.name.eq_ignore_ascii_case("content-type") && h.value.to_ascii_lowercase().contains("java-serialized-object");
        if kind || JAVA_OBJECT.is_match(&h.value) {
            return add(FindingPlace::RequestHeader, format!("{}: {}", h.name, h.value));
        }
    }
    if let Some(v) = f.request.iter().find(|v| JAVA_OBJECT.is_match(&v.text)) {
        return add(v.place, v.line());
    }
    if let Some((t, m)) = f.request_text.as_ref().and_then(|t| Some((t, JAVA_OBJECT.captures(t)?.get(1)?))) {
        add(FindingPlace::RequestBody, around(t, m.start(), m.end()));
    }
}

static INTERNAL: Lazy<Regex> = Lazy::new(|| {
    pattern("HS-1601", "regex")
});

fn internal_address(f: &Flow, out: &mut Out) {
    if off("HS-1601") || is_local(&f.s.host) || !f.own_answer {
        return;
    }
    let location = header(&f.d.response_headers, "location");
    if let Some(l) = location.filter(|l| INTERNAL.is_match(l)) {
        out.add(FindingRule::InternalAddress, RiskLevel::Low, false, "", FindingPlace::ResponseHeader, format!("location: {l}"), None);
    }
    if let Some(v) = f.answer.iter().find(|v| INTERNAL.is_match(&v.text)) {
        out.add(FindingRule::InternalAddress, RiskLevel::Low, false, "", FindingPlace::ResponseBody, v.line(), None);
    } else if let Some(t) = &f.answer_text {
        if let Some(m) = INTERNAL.find(t) {
            out.add(FindingRule::InternalAddress, RiskLevel::Low, false, "", FindingPlace::ResponseBody, around(t, m.start(), m.end()), None);
        }
    }
}

fn server_version(f: &Flow, out: &mut Out) {
    static VERSIONED: Lazy<Regex> = Lazy::new(|| pattern("HS-1602", "regex"));
    if off("HS-1602") || !f.own_answer {
        return;
    }
    for name in list("version_headers").iter() {
        if let Some(v) = header(&f.d.response_headers, name).filter(|v| VERSIONED.is_match(v)) {
            return out.add(FindingRule::ServerVersion, RiskLevel::Low, false, v, FindingPlace::ResponseHeader, format!("{name}: {v}"), None);
        }
    }
}

pub(crate) fn is_card(digits: &str) -> bool {
    let known = match digits.len() {
        16 => digits.starts_with('4') || ("51".."56").contains(&&digits[..2]) || ("2221".."2721").contains(&&digits[..4]),
        15 => digits.starts_with("34") || digits.starts_with("37"),
        _ => false,
    };
    let luhn = digits.bytes().rev().enumerate().map(|(i, b)| match ((b - b'0') as u32, i % 2) {
        (d, 0) => d,
        (d, _) => d * 2 / 10 + d * 2 % 10,
    });
    known && luhn.sum::<u32>() % 10 == 0
}

fn card_number(f: &Flow, out: &mut Out) {
    if off("HS-1701") {
        return;
    }
    for v in &f.answer {
        if !(15..=19).contains(&v.text.len()) || !v.text.bytes().all(|b| b.is_ascii_digit() || b" -".contains(&b)) {
            continue;
        }
        let digits: String = v.text.chars().filter(char::is_ascii_digit).collect();
        let word = v.word();
        // One long number in ten passes the check by chance: its name must say what it is.
        let named = list("card_words").iter().any(|w| word.contains(w.as_str()));
        if named && is_card(&digits) {
            out.add(FindingRule::CardNumber, RiskLevel::Medium, false, &v.name, v.place, v.line(), Some(&v.text));
        }
    }
}

static EMAIL: Lazy<Regex> = Lazy::new(|| pattern("HS-1801", "regex"));

static IBAN: Lazy<Regex> = Lazy::new(|| pattern("HS-1806", "regex"));
/// How long the number is in each country, with its two letters (the registry of ISO 13616).
const IBAN_LENGTHS: &str = "AD24 AE23 AL28 AT20 AZ28 BA20 BE16 BG22 BH22 BI27 BR29 BY28 CH21 CR22 CY28 CZ24 DE22 DJ27 DK18 DO28 EE20 EG29 \
    ES24 FI18 FK18 FO18 FR27 GB22 GE22 GI23 GL18 GR27 GT28 HN28 HR21 HU28 IE22 IL23 IQ23 IS26 IT27 JO30 KW30 KZ20 LB28 LC32 LI21 LT20 LU20 \
    LV21 LY25 MC27 MD24 ME22 MK19 MN20 MR27 MT31 MU30 NI28 NL18 NO15 OM23 PK24 PL28 PS29 PT25 QA29 RO24 RS22 RU33 SA24 SC31 SD18 SE24 SI19 \
    SK24 SM27 SO23 ST25 SV28 TL23 TN24 TR26 UA29 VA22 VG24 XK20 YE30";

fn is_iban(text: &str) -> bool {
    let t: String = text.chars().filter(|c| *c != ' ').collect();
    let country = format!("{}{}", &t[..2], t.len());
    // The country and the check digits go last, a letter is a number from 10 on.
    let sum = t[4..].chars().chain(t[..4].chars()).filter_map(|c| c.to_digit(36)).fold(0, |n, d| (n * if d > 9 { 100 } else { 10 } + d) % 97);
    IBAN_LENGTHS.split_whitespace().any(|c| c == country) && sum == 1
}

/// What a page says of itself to search engines and social networks, by the name a pixel sends it under.
fn page_markup(name: &str) -> bool {
    let name = plain(name);
    ["jsonld", "microdata", "opengraph"].iter().any(|n| name.ends_with(n))
}

/// [text] without the objects of schema.org in its JSON. Any other text as it is.
fn without_markup(text: &str) -> Cow<'_, str> {
    fn clear(v: &mut Value) {
        match v {
            Value::Object(m) if is_schema_org(m) => *v = Value::Null,
            Value::Object(m) => m.values_mut().for_each(clear),
            Value::Array(a) => a.iter_mut().for_each(clear),
            Value::String(s) => {
                if let Cow::Owned(left) = without_markup(s) {
                    *s = left;
                }
            }
            _ => {}
        }
    }
    if !text.contains("schema.org") || !text.trim_start().starts_with(['{', '[']) {
        return Cow::Borrowed(text);
    }
    let Ok(mut v) = serde_json::from_str(text) else { return Cow::Borrowed(text) };
    clear(&mut v);
    Cow::Owned(v.to_string())
}

fn trackers(f: &Flow, out: &mut Out) {
    if !is_tracker(&f.s.host) {
        return;
    }
    // The pixel of a shop sends the markup of its page along. The email, the phone and the place in it
    // are the shop's, for everybody to see.
    let in_markup = |v: &Field| v.markup || page_markup(&v.name) || v.parents.split('.').any(page_markup);
    let mut add = |what, v: &Field, secret: &str| out.add(FindingRule::PersonalToTracker, RiskLevel::Medium, false, what, v.place, v.line(), Some(secret));
    for v in f.request_values().filter(|v| !in_markup(v)) {
        let word = v.word();
        let text = if v.text.len() < 4096 { without_markup(&v.text) } else { Cow::Borrowed("") };
        if let Some(m) = EMAIL.find(&text).filter(|_| !off("HS-1801")) {
            add("email", v, m.as_str());
        }
        if !off("HS-1806") {
            if let Some(m) = IBAN.find_iter(&text).find(|m| is_iban(m.as_str())) {
                add("iban", v, m.as_str());
            }
        }
        let digits = v.text.bytes().filter(u8::is_ascii_digit).count();
        let phone = (word.ends_with("phone") || word.ends_with("phonenumber") || word == "msisdn") && (9..=15).contains(&digits);
        if phone && !off("HS-1802") && v.text.bytes().all(|b| b.is_ascii_digit() || b"+-() ".contains(&b)) {
            add("phone", v, &v.text);
        }
        let place = listed("location_fields", &word) && !off("HS-1803");
        // Three digits after the point are about a hundred metres.
        if place && v.text.split_once('.').is_some_and(|(_, d)| d.len() >= 3) && v.text.parse::<f64>().is_ok_and(|n| n != 0.0) {
            add("location", v, &v.text);
        }
    }
}

// ---------------------------------------------------------------- the list

/// About the server, not one of its endpoints.
fn whole_host(rule: FindingRule) -> bool {
    matches!(rule, FindingRule::ServerVersion | FindingRule::Cleartext | FindingRule::PersonalCleartext)
}

/// `/v2/orders/20417` as `/v2/orders/{id}`.
fn path_shape(path: &str) -> String {
    let path = path.split('?').next().unwrap_or("");
    let id = |p: &str| {
        let digits = p.bytes().filter(u8::is_ascii_digit).count();
        // A phone and an address are somebody's, as a number is.
        !p.is_empty() && (digits == p.len() || (p.len() >= 16 && digits >= 2) || person_by("", &unescape(&p.replace('+', "%2B"))).is_some())
    };
    let parts: Vec<&str> = path.split('/').map(|p| if id(p) { "{id}" } else { p }).collect();
    parts.join("/")
}

fn key(s: &FlowSummary, f: &FlowFinding) -> String {
    let kind = f.custom.as_ref().and_then(|c| c.base).unwrap_or(f.rule);
    match whole_host(kind) {
        true => group(s, f),
        false => [&format!("{:?}", f.rule), subject(f), &s.method, &s.host, &path_shape(&s.path)].join("|"),
    }
}

/// The worst first, those marked false last.
fn sort(all: &mut [Finding]) {
    all.sort_by(|a, b| {
        let rank = |f: &Finding| (f.verdict == Some(FindingVerdict::FalsePositive), std::cmp::Reverse(f.found.level), f.found.unproven);
        rank(a).cmp(&rank(b)).then(b.last_ms.cmp(&a.last_ms)).then_with(|| a.key.cmp(&b.key))
    });
}

/// The same problem of the same host, whichever of its endpoints it is in.
fn group(s: &FlowSummary, f: &FlowFinding) -> String {
    [&format!("{:?}", f.rule), subject(f), &s.host].join("|")
}

/// The days of a token change with every token.
fn subject(f: &FlowFinding) -> &str {
    if f.rule == FindingRule::JwtLong { "" } else { &f.subject }
}

/// The form of a secret without the secret: its first characters, then `a`, `A` and `0` for the rest.
fn secret_shape(secret: &str) -> String {
    let shape: String = secret
        .chars()
        .take(80)
        .enumerate()
        .map(|(i, c)| match c {
            _ if i < 4 && secret.len() >= 16 => c,
            c if c.is_ascii_digit() => '0',
            c if c.is_uppercase() => 'A',
            c if c.is_alphabetic() => 'a',
            c => c,
        })
        .collect();
    format!("{shape} ({})", secret.chars().count())
}

fn example(f: &Finding) -> Value {
    let text = match &f.found.secret {
        Some(s) => f.found.text.replace(s.as_str(), &secret_shape(s)),
        None => f.found.text.clone(),
    };
    json!({
        "rule": f.found.rule, "rules": VERSION, "level": f.found.level, "unproven": f.found.unproven, "subject": f.found.subject,
        "method": f.method, "host": f.host, "path": f.path, "place": f.found.place, "text": text, "requests": f.flows.len(),
    })
}

/// A finding from a user/community rule (security_rules.rs): its wording travels with it.
impl Out {
    fn add_custom(&mut self, id: &str, level: RiskLevel, unproven: bool, place: FindingPlace, text: String, secret: Option<String>, custom: CustomFinding) {
        if self.0.iter().any(|f| f.rule == FindingRule::Custom && f.subject == id) {
            return;
        }
        let (text, secret) = shorten(text, secret.as_deref());
        self.0.push(FlowFinding { rule: FindingRule::Custom, level, unproven, subject: id.to_owned(), place, text, secret, custom: Some(custom) });
    }
}

const CUSTOM_PLACES: &[crate::security_rules::Place] = &[
    crate::security_rules::Place::Url,
    crate::security_rules::Place::RequestHeader,
    crate::security_rules::Place::RequestBody,
    crate::security_rules::Place::ResponseHeader,
    crate::security_rules::Place::ResponseBody,
];

fn custom_place(p: crate::security_rules::Place) -> FindingPlace {
    use crate::security_rules::Place as P;
    match p {
        P::Url => FindingPlace::Url,
        P::RequestHeader => FindingPlace::RequestHeader,
        P::RequestBody => FindingPlace::RequestBody,
        P::ResponseHeader => FindingPlace::ResponseHeader,
        P::ResponseBody => FindingPlace::ResponseBody,
    }
}

fn hay_fields(fields: &[Field]) -> String {
    fields.iter().map(|v| format!("{}={}", v.name, v.text)).collect::<Vec<_>>().join("\n")
}

/// The text a custom rule searches in a given place; None when there is nothing to search.
fn custom_haystack(f: &Flow, place: crate::security_rules::Place) -> Option<String> {
    use crate::security_rules::Place as P;
    let text = match place {
        P::Url => f.d.url.clone(),
        P::RequestHeader => f.d.request_headers.iter().map(|h| format!("{}: {}", h.name, h.value)).collect::<Vec<_>>().join("\n"),
        P::ResponseHeader => f.d.response_headers.iter().map(|h| format!("{}: {}", h.name, h.value)).collect::<Vec<_>>().join("\n"),
        P::RequestBody => {
            if !f.own_request {
                return None;
            }
            [hay_fields(&f.request), f.request_text.clone().unwrap_or_default()].into_iter().filter(|s| !s.is_empty()).collect::<Vec<_>>().join("\n")
        }
        P::ResponseBody => {
            if !f.own_answer {
                return None;
            }
            [hay_fields(&f.answer), f.answer_text.clone().unwrap_or_default()].into_iter().filter(|s| !s.is_empty()).collect::<Vec<_>>().join("\n")
        }
    };
    (!text.is_empty()).then_some(text)
}

/// Whether a rule asks for this method: one, or several as the editor's hint writes them,
/// "GET / POST".
fn method_fits(rule: &str, method: &str) -> bool {
    let mut any = true;
    for m in rule.split(|c: char| matches!(c, '/' | ',') || c.is_whitespace()).filter(|m| !m.is_empty()) {
        if m.eq_ignore_ascii_case(method) {
            return true;
        }
        any = false;
    }
    any
}

/// Whether a rule asks for this host: names or masks, with a port or without, or addresses
/// pasted whole; several with commas or spaces between them.
fn host_fits(rule: &str, s: &FlowSummary) -> bool {
    let hosts: Vec<String> = rule
        .split(|c: char| c == ',' || c.is_whitespace())
        .map(|h| h.split_once("://").map_or(h, |(_, rest)| rest))
        .filter_map(|h| h.split(['/', '?', '#']).next())
        .filter(|h| !h.is_empty())
        .map(str::to_owned)
        .collect();
    crate::intercept::host_matches(&hosts, &s.host, s.port as u16)
}

/// The line the match sits on, trimmed, as the finding's text.
fn match_line(hay: &str, start: usize, end: usize) -> String {
    let from = hay[..start].rfind('\n').map_or(0, |i| i + 1);
    let to = hay[end..].find('\n').map_or(hay.len(), |i| end + i);
    hay[from..to].trim().to_owned()
}

impl Findings {
    /// User- and community-written rules (security_rules.rs): a pattern in a chosen part of the
    /// flow, or a built-in check with the user's own words. Declarative, never code.
    fn custom(&self, f: &Flow, out: &mut Out) {
        use crate::security_rules::Match;
        crate::security_rules::with(|rules| {
            for c in rules {
                let r = &c.rule;
                if !r.enabled || !host_fits(&r.host, &f.s) || !method_fits(&r.method, &f.s.method) {
                    continue;
                }
                let say = |base| CustomFinding { title: r.title.clone(), why: r.why.clone(), fix: r.fix.clone(), base };
                match &c.by {
                    Match::Pattern(regex) => {
                        let places = if r.places.is_empty() { CUSTOM_PLACES } else { &r.places };
                        for &place in places {
                            let Some(hay) = custom_haystack(f, place) else { continue };
                            let find = |hay: &str| regex.find(hay).map(|m| (match_line(hay, m.start(), m.end()), m.as_str().to_owned()));
                            // A pattern for the beginning of the path does not fit the whole address.
                            let path = || (place == crate::security_rules::Place::Url).then(|| find(&f.s.path)).flatten();
                            if let Some((text, matched)) = find(&hay).or_else(path) {
                                out.add_custom(&r.id, r.risk(), r.unproven, custom_place(place), text, Some(matched), say(None));
                                break;
                            }
                        }
                    }
                    Match::Builtin(base) => {
                        let mut found = Out::default();
                        base.alone(|| self.builtin(f, &mut found));
                        for b in found.0 {
                            // The days of a token change with every token.
                            let id = if b.rule == FindingRule::JwtLong { r.id.clone() } else { format!("{} {}", r.id, b.subject) };
                            out.add_custom(id.trim_end(), r.risk(), b.unproven, b.place, b.text, b.secret, say(Some(b.rule)));
                        }
                    }
                }
            }
        });
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::store::Part;
    use FindingRule::*;

    struct Req {
        d: FlowDetail,
        request: Vec<u8>,
        response: Vec<u8>,
    }

    /// `POST https://api.shop.example/v1/login`
    fn req(line: &str) -> Req {
        let (method, url) = line.split_once(' ').unwrap();
        let (scheme, rest) = url.split_once("://").unwrap();
        let at = rest.find('/').unwrap();
        let summary = FlowSummary {
            method: method.into(),
            scheme: scheme.into(),
            host: rest[..at].into(),
            path: rest[at..].into(),
            status: Some(200),
            started_ms: 1_800_000_000_000,
            app: Some(AppInfo { uid: 1, package: "com.shop".into(), label: "Shop".into() }),
            ..Default::default()
        };
        Req { d: FlowDetail { summary, url: url.into(), ..Default::default() }, request: vec![], response: vec![] }
    }

    impl Req {
        fn head(mut self, name: &str, value: &str) -> Self {
            self.d.request_headers.push(Header { name: name.into(), value: value.into() });
            self
        }
        fn send(mut self, json: Value) -> Self {
            self.request = json.to_string().into_bytes();
            self.head("content-type", "application/json")
        }
        fn send_form(mut self, form: &str) -> Self {
            self.request = form.into();
            self.head("content-type", "application/x-www-form-urlencoded")
        }
        fn answer(self, json: Value) -> Self {
            let text = json.to_string();
            self.answer_as("application/json", &text)
        }
        fn answer_as(mut self, kind: &str, text: &str) -> Self {
            self.d.response_headers.push(Header { name: "content-type".into(), value: kind.into() });
            self.d.summary.content_type = Some(kind.into());
            self.response = text.as_bytes().to_vec();
            self
        }
        fn answer_head(mut self, name: &str, value: &str) -> Self {
            self.d.response_headers.push(Header { name: name.into(), value: value.into() });
            self
        }
        fn status(mut self, code: i32) -> Self {
            self.d.summary.status = Some(code);
            self
        }
        fn found(&self) -> Vec<FlowFinding> {
            self.found_by(&Findings::default())
        }
        fn found_by(&self, f: &Findings) -> Vec<FlowFinding> {
            // The rules are one for all the tests: none runs while another one changes them.
            let _g = crate::security_rules::TEST_GUARD.lock();
            f.inspect(&Sample { detail: self.d.clone(), request: self.request.clone(), response: self.response.clone() })
        }
        fn rules(&self) -> Vec<FindingRule> {
            self.found().iter().map(|f| f.rule).collect()
        }
        fn put(self, store: &FlowStore) -> i64 {
            let id = store.create(self.d);
            store.append_body(id, Part::Request, &self.request);
            store.append_body(id, Part::Response, &self.response);
            store.finish(id);
            id
        }
    }

    const API: &str = "GET https://api.shop.example/v2/config";

    fn jwt(head: Value, claims: Value, secret: Option<&str>) -> String {
        let part = |v: Value| URL_SAFE_NO_PAD.encode(v.to_string());
        let signed = format!("{}.{}", part(head), part(claims));
        let sig = secret.map(|s| ring::hmac::sign(&ring::hmac::Key::new(ring::hmac::HMAC_SHA256, s.as_bytes()), signed.as_bytes()));
        format!("{signed}.{}", sig.map(|s| URL_SAFE_NO_PAD.encode(s)).unwrap_or_default())
    }

    // Put together here: GitHub refuses a push with a key in it, a made-up one too.
    fn stripe() -> String {
        format!("sk_{}_{}", "live", "a1B2".repeat(6))
    }

    #[test]
    fn a_secret_key_is_found_wherever_it_is() {
        let f = req(API).answer(json!({ "currency": "USD", "pay": { "stripeKey": stripe() } })).found();
        assert_eq!(f.len(), 1);
        assert_eq!((f[0].rule, f[0].level, f[0].subject.as_str(), f[0].place), (SecretKey, RiskLevel::High, "Stripe", FindingPlace::ResponseBody));
        assert_eq!(f[0].text, format!("\"stripeKey\": \"{}\"", stripe()));
        assert_eq!(f[0].secret, Some(stripe()));
        let bot = format!("123456789:AA{}", "x".repeat(33));
        let f = req(&format!("GET https://api.telegram.org/bot{bot}/sendMessage")).found();
        assert_eq!((f[0].subject.as_str(), f[0].place, f[0].secret.as_deref()), ("Telegram", FindingPlace::Url, Some(bot.as_str())));
        assert_eq!(req("GET https://api.stripe.com/v1/charges").head("Authorization", &format!("Bearer {}", stripe())).rules(), [SecretKey]);
        let page = format!("<html>{}<script>k='{}'</script></html>", "a ".repeat(400), stripe());
        let f = req(API).answer_as("text/html", &page).found();
        assert!(f[0].text.len() < 200 && f[0].text.contains(&stripe()), "{}", f[0].text);
        // Unpacked first.
        let mut packed = flate2::write::GzEncoder::new(Vec::new(), flate2::Compression::fast());
        std::io::Write::write_all(&mut packed, json!({ "k": stripe() }).to_string().as_bytes()).unwrap();
        let mut r = req(API).answer(json!({})).answer_head("content-encoding", "gzip");
        r.response = packed.finish().unwrap();
        assert_eq!(r.rules(), [SecretKey]);
    }

    /// A made-up key of each kind: `a`, `h` and `d` in it stand for that many letters and digits,
    /// so the source holds nothing that looks like a key.
    fn made_up(parts: &[(&str, usize)]) -> String {
        parts.iter().map(|(what, n)| match *what {
            "a" => "aB3dE7gH9k".chars().cycle().take(*n).collect::<String>(),
            "l" => "aBcDeFgHkM".chars().cycle().take(*n).collect(),
            "h" => "0a1b2c3d4e5f".chars().cycle().take(*n).collect(),
            "d" => "2345678912".chars().cycle().take(*n).collect(),
            "b" => "abcdefgh234567".chars().cycle().take(*n).collect(),
            s => s.to_owned(),
        }).collect()
    }

    #[test]
    fn keys_of_other_services() {
        let keys: &[(&str, &[(&str, usize)])] = &[
            ("Hugging Face", &[("hf_", 0), ("l", 34)]),
            ("Groq", &[("gsk_", 0), ("a", 52)]),
            ("OpenRouter", &[("sk-or-", 0), ("v1-", 0), ("h", 64)]),
            ("xAI", &[("xai-", 0), ("a", 80)]),
            ("Perplexity", &[("pplx-", 0), ("a", 48)]),
            ("Replicate", &[("r8_", 0), ("a", 37)]),
            ("Supabase", &[("sb_", 0), ("secret_", 0), ("a", 31)]),
            ("Supabase", &[("sbp_", 0), ("h", 40)]),
            ("AWS Bedrock", &[("ABSK", 0), ("a", 128), ("=", 0)]),
            ("HashiCorp Vault", &[("hvs.", 0), ("a", 95)]),
            ("Notion", &[("ntn_", 0), ("d", 11), ("a", 35)]),
            ("Airtable", &[("pat", 0), ("a", 14), (".", 0), ("h", 64)]),
            ("Figma", &[("figd_", 0), ("a", 40)]),
            ("Atlassian", &[("ATATT3", 0), ("a", 180), ("=", 0), ("h", 8)]),
            ("Postman", &[("PMAK-", 0), ("h", 24), ("-", 0), ("h", 34)]),
            ("Docker Hub", &[("dckr_", 0), ("pat_", 0), ("a", 27)]),
            ("Databricks", &[("dapi", 0), ("h", 32)]),
            ("Resend", &[("re_", 0), ("a", 8), ("_", 0), ("a", 24)]),
            ("Brevo", &[("xkeysib-", 0), ("h", 64), ("-", 0), ("a", 16)]),
            ("OneSignal", &[("os_v2_", 0), ("app_", 0), ("b", 103)]),
            ("Paddle", &[("pdl_live_", 0), ("apikey_", 0), ("b", 26), ("_", 0), ("a", 22), ("_", 0), ("a", 3)]),
            ("Mapbox", &[("sk.", 0), ("eyJ1Ijoi", 0), ("a", 40), (".", 0), ("a", 21), ("w", 0)]),
        ];
        for (who, parts) in keys {
            let key = made_up(parts);
            let ways = [
                req(API).answer(json!({ "config": { "key": key } })),
                req(API).answer_as("text/html", &format!("<script>k='{key}';</script>")),
                req(API).head("Authorization", &format!("Bearer {key}")),
            ];
            for r in ways {
                let f = r.found();
                assert_eq!(f.iter().map(|f| (f.rule, f.subject.as_str(), f.level)).collect::<Vec<_>>(), [(SecretKey, *who, RiskLevel::High)], "{who}");
                assert_eq!(f[0].secret.as_deref(), Some(key.as_str()), "{who}");
            }
            // Cut in two it is no key: a word that only begins like one.
            let half = &key[..key.len() / 2];
            assert!(req(API).answer(json!({ "k": half })).rules().is_empty(), "{who}: a half");
        }
        let storage = format!("DefaultEndpointsProtocol=https;AccountName=shop;AccountKey={}==;EndpointSuffix=core.windows.net", made_up(&[("a", 86)]));
        let f = req(API).answer(json!({ "files": storage })).found();
        assert_eq!((f[0].subject.as_str(), f[0].secret.clone()), ("Azure Storage", Some(format!("{}==", made_up(&[("a", 86)])))));
        let bus = |who: &str| json!({ "bus": format!("Endpoint=sb://shop.servicebus.windows.net/;SharedAccessKeyName={who};SharedAccessKey={}=", made_up(&[("a", 43)])) });
        assert_eq!(req(API).answer(bus("RootManageSharedAccessKey")).found()[0].subject, "Azure Service Bus");
        assert!(req(API).answer(bus("DefaultListenSharedAccessSignature")).rules().is_empty(), "given to apps");
        // What an app may have, and words that begin the same way.
        let public = ["pk.eyJ1Ijoic2hvcCIsImEiOiJjbDEifQ.aB3dE7gH9kaB3dE7gH9kaw", "sb_publishable_aB3dE7gH9kaB3dE7gH9kaB3dE7gH9ka", "more_1234567_things_to_read_and_do_later",
            "https://api.example/pattern12345678.abcdef", "dapifico", "core_aBcDeFgH_note", "SharedAccessKey=<your key>", "rzp_live_aB3dE7gH9kaB3d"];
        for text in public {
            assert!(req(API).answer(json!({ "k": text })).rules().is_empty(), "{text}");
        }
        // The search that comes first lets every one of them through.
        assert_eq!(SECRETS.len(), 40);
    }

    #[test]
    fn a_database_address_with_its_password() {
        let at = |scheme: &str, rest: &str| format!("{scheme}://{rest}");
        for url in [at("mongodb+srv", "shop:Qw7xy1@c0.ab1cd.mongodb.net/shop?retryWrites=true"), at("postgres", "shop:Qw7xy1@db.shop.example:5432/shop"), at("redis", ":Qw7xy1@10.0.0.5:6379"),
            "jdbc:mysql://db.shop.example:3306/shop?user=shop&password=Qw7xy1".into(), "jdbc:sqlserver://db.shop.example;database=shop;user=shop;Password=Qw7xy1;encrypt=true".into(),
            "jdbc:oracle:thin:shop/Qw7xy1@db.shop.example:1521:orcl".into()] {
            let f = req(API).answer(json!({ "db": url })).found();
            assert_eq!(f.iter().map(|f| (f.rule, f.level)).collect::<Vec<_>>(), [(DatabaseLogin, RiskLevel::High)], "{url}");
            assert!(f[0].secret.as_ref().unwrap().contains("Qw7xy1"), "covered: {url}");
        }
        for url in ["mongodb://localhost:27017/shop", "postgres://db.shop.example:5432/shop", "mongodb://<user>:<password>@host/db", "postgres://${USER}:${PASS}@db/shop",
            "jdbc:mysql://db.shop.example:3306/shop?useSSL=true", "https://ann:Qw7xy1@shop.example/", "mysql: ann@shop.example"] {
            assert!(!req(API).answer(json!({ "db": url })).rules().contains(&DatabaseLogin), "{url}");
        }
    }

    #[test]
    fn files_of_the_server_and_objects_of_java() {
        let passwd = "root:x:0:0:root:/root:/bin/bash\ndaemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin\n";
        let what = |r: Req| r.found().into_iter().map(|f| (f.rule, f.level, f.unproven, f.subject)).collect::<Vec<_>>();
        let file = |level, name: &str| vec![(ServerFile, level, true, name.to_owned())];
        assert_eq!(what(req(API).answer_as("text/plain", passwd)), file(RiskLevel::High, "/etc/passwd"));
        assert_eq!(what(req(API).answer(json!({ "content": passwd }))), file(RiskLevel::High, "/etc/passwd"));
        assert_eq!(what(req(API).answer_as("text/plain", "; for 16-bit app support\r\n[fonts]\r\n")), file(RiskLevel::High, "win.ini"));
        assert_eq!(what(req(API).answer_as("text/html", "<?php\nrequire 'db.php';")), file(RiskLevel::Medium, "PHP"));
        let page = format!("<html><pre>{passwd}</pre></html>");
        assert_eq!(what(req(API).answer_as("text/html", &page).status(500)), file(RiskLevel::High, "/etc/passwd"));
        assert!(req(API).answer_as("text/html", &page).rules().is_empty(), "an article about it");
        assert!(req(API).answer_as("text/html", "<html>Write <?php echo 1; ?> here</html>").rules().is_empty(), "a lesson");
        assert!(req(API).answer(json!({ "snippet": "<?php echo 1;", "user": "root: the first one", "path": "/root:0:0" })).rules().is_empty());

        let object = format!("rO0ABX{}", "NyABFqYXZhLnV0aWwuSGFzaE1hcA");
        let java = |r: Req| r.found().into_iter().map(|f| (f.rule, f.level, f.unproven, f.place)).collect::<Vec<_>>();
        let seen = |place| vec![(JavaObject, RiskLevel::Medium, true, place)];
        assert_eq!(java(req("POST https://api.shop.example/v1/cart").send(json!({ "state": object }))), seen(FindingPlace::RequestBody));
        assert_eq!(java(req(API).head("Cookie", &format!("state={object}"))), seen(FindingPlace::RequestHeader));
        assert_eq!(java(req(&format!("GET https://api.shop.example/v1/x?state={object}"))), seen(FindingPlace::Url));
        assert_eq!(java(req("POST https://api.shop.example/v1/cart").head("Content-Type", "application/x-java-serialized-object")), seen(FindingPlace::RequestHeader));
        assert!(req("POST https://api.shop.example/v1/cart").send(json!({ "photo": format!("iVBORw0KGgo{object}") })).rules().is_empty(), "inside other data");
        assert!(req(API).answer(json!({ "state": object })).rules().is_empty(), "the server's own");
    }

    #[test]
    fn a_bank_account_sent_to_analytics() {
        let to = |host: &str, text: &str| req(&format!("POST https://{host}/2/httpapi")).send(json!({ "account": text })).found();
        for iban in ["GB82 WEST 1234 5698 7654 32", "DE89370400440532013000", "UA213223130000026007233566001", "NO9386011117947"] {
            let f = to("api2.amplitude.com", &format!("to {iban}, today"));
            assert_eq!((f.len(), f[0].rule, f[0].subject.as_str(), f[0].secret.as_deref()), (1, PersonalToTracker, "iban", Some(iban)));
            assert!(to("api.shop.example", iban).is_empty(), "the app's own server");
        }
        for quiet in ["GB82WEST12345698765433", "DE8937040044053201300", "ZZ89370400440532013000", "AB12CD34EF56AB78CD90"] {
            assert!(to("api2.amplitude.com", quiet).is_empty(), "{quiet}");
        }
    }

    #[test]
    fn keys_meant_for_apps_are_no_secrets() {
        let public = json!({ "stripe": format!("pk_{}_{}", "live", "a1B2".repeat(6)), "maps": format!("AIza{}", "b".repeat(35)), "note": "task-key-list sk-learn" });
        assert!(req(API).answer(public).rules().is_empty());
        let id = format!("AKIA{}", "Q7".repeat(8));
        let link = json!({ "photo": format!("https://b.s3.amazonaws.com/a.jpg?X-Amz-Credential={id}/eu") });
        assert!(req(API).answer(link).rules().is_empty(), "a signed link");
        let both = json!({ "accessKeyId": id, "secretAccessKey": "wJalr/UtnFEMI+K7MDENGbPxRfiCYzzzzzzzzzzz" });
        assert_eq!(req(API).answer(both).found()[0].subject, "AWS");
    }

    #[test]
    fn passwords_and_tokens_in_the_url() {
        let f = req("POST https://api.shop.example/v1/login?user=a&password=hunter%2122").found();
        assert_eq!((f[0].rule, f[0].text.as_str(), f[0].secret.as_deref()), (PasswordInUrl, "password=hunter!22", Some("hunter!22")));
        let long = "0123456789abcdef0123";
        assert_eq!(req(&format!("GET https://api.shop.example/me?access_token={long}")).rules(), [TokenInUrl]);
        assert!(req(&format!("GET https://cdn.shop.example/a.jpg?token={long}")).rules().is_empty(), "a signed link");
        assert!(req("GET https://api.shop.example/me?token=short&password=").rules().is_empty());
    }

    #[test]
    fn plain_http() {
        let f = req("POST http://api.shop.example/login").send(json!({ "password": "hunter22" })).found();
        assert_eq!((f[0].rule, f[0].level), (CleartextLogin, RiskLevel::High));
        assert_eq!(req("GET http://api.shop.example/me").head("Cookie", "a=b; session_id=0123456789abcdef").rules(), [CleartextLogin]);
        assert_eq!(req("GET http://shop.example/news").rules(), [Cleartext]);
        for quiet in ["http://192.168.0.5/me", "http://localhost/", "http://connectivitycheck.gstatic.com/generate_204", "http://ocsp.digicert.com/x"] {
            assert!(req(&format!("GET {quiet}")).rules().is_empty(), "{quiet}");
        }
    }

    #[test]
    fn tokens_that_can_be_forged_or_live_long() {
        let day = 86_400;
        let (hs, short) = (json!({ "alg": "HS256" }), json!({ "sub": 1, "iat": 1_800_000_000, "exp": 1_800_000_000 + day }));
        let with = |t: String| req("GET https://api.shop.example/me").head("Authorization", &format!("Bearer {t}"));
        assert!(with(jwt(hs.clone(), short.clone(), Some("k9$2mfLq0-unlikely"))).rules().is_empty());
        let f = with(jwt(hs.clone(), short.clone(), Some("secret"))).found();
        assert_eq!((f[0].rule, f[0].subject.as_str(), f[0].level), (JwtForgeable, "\"secret\"", RiskLevel::High));
        assert_eq!(with(jwt(json!({ "alg": "None" }), short, None)).found()[0].subject, "alg none");
        let year = json!({ "iat": 1_800_000_000, "exp": 1_800_000_000 + 365 * day });
        let f = with(jwt(hs.clone(), year.clone(), Some("unlikely-1"))).found();
        assert_eq!((f[0].rule, f[0].subject.as_str(), f[0].level), (JwtLong, "365", RiskLevel::Low));
        assert_eq!(with(jwt(hs.clone(), json!({ "sub": 1 }), Some("unlikely-1"))).found()[0].subject, "", "for ever");
        let refresh = req(API).answer(json!({ "refresh_token": jwt(hs, year, Some("unlikely-1")) }));
        assert!(refresh.rules().is_empty(), "a refresh token lives long on purpose");
    }

    #[test]
    fn a_password_in_the_answer_but_not_the_words_of_a_form() {
        let hash = format!("$2b$10${}", "a".repeat(53));
        let f = req(API).answer(json!({ "user": { "pw": hash } })).found();
        assert_eq!((f[0].rule, f[0].unproven), (PasswordInResponse, false));
        assert!(req(API).answer(json!({ "password": "hunter22" })).found()[0].unproven);
        for quiet in [
            json!({ "password": "Password" }), json!({ "password": "Пароль" }), json!({ "password": "********" }), json!({ "password": true }),
            json!({ "errors": { "password": "too_short.8" } }), json!({ "password": ["is too short"] }), json!({ "password": null }),
        ] {
            assert!(req(API).answer(quiet.clone()).rules().is_empty(), "{quiet}");
        }
    }

    #[test]
    fn what_the_server_should_decide() {
        let put = "PUT https://api.pizza.example/v1/profile";
        let f = req(put).send(json!({ "name": "Alex", "bonus": 120 })).found();
        assert_eq!((f[0].rule, f[0].subject.as_str(), f[0].unproven, f[0].text.as_str()), (ClientTrusted, "bonus", true, "\"bonus\": 120"));
        assert_eq!(req(put).send(json!({ "user": { "is_admin": false, "role": "client" } })).found().len(), 2);
        for quiet in [json!({ "bonus": "the text" }), json!({ "messages": [{ "role": "tool" }] }), json!({ "premium": "monthly plan" })] {
            assert!(req(put).send(quiet.clone()).rules().is_empty(), "{quiet}");
        }
        assert!(req("POST https://api.amplitude.com/2/httpapi").send(json!({ "price": 5 })).rules().is_empty(), "analytics");
    }

    #[test]
    fn ids_that_can_be_counted_through() {
        let order = json!({ "total": 5 });
        let f = req("GET https://api.shop.example/v2/orders/20417").answer(order.clone()).found();
        assert_eq!((f[0].rule, f[0].subject.as_str(), f[0].unproven), (ObjectId, "orders", true));
        assert_eq!(req("GET https://api.shop.example/bill?userId=5521").answer(order.clone()).rules(), [ObjectId]);
        assert_eq!(req("DELETE https://api.shop.example/addresses/12").rules(), [ObjectId]);
        for quiet in ["orders/9b2f8c1e-aaaa-4bbb-8ccc-121212121212", "products/20417", "bill?client_id=5521"] {
            assert!(req(&format!("GET https://api.shop.example/{quiet}")).answer(json!({ "a": 1 })).rules().is_empty(), "{quiet}");
        }
        assert!(req("GET https://api.shop.example/v2/orders/20417").answer(order).status(403).rules().is_empty(), "refused");
    }

    #[test]
    fn what_a_server_tells_of_itself() {
        let trace = json!({ "error": "x", "trace": "java.lang.NullPointerException\n\tat com.shop.Api.get(Api.java:42)" });
        assert_eq!(req(API).answer(trace).status(500).found()[0].subject, "Java");
        let sql = "<b>SQLSTATE[42S02]: Base table or view not found</b>";
        assert_eq!(req(API).answer_as("text/html", sql).status(500).found()[0].subject, "SQL");
        assert!(req(API).answer_as("text/html", sql).rules().is_empty(), "an article about it");
        assert_eq!(req(API).answer(json!({ "next": "http://10.0.3.7:8080/v2" })).rules(), [InternalAddress]);
        assert_eq!(req(API).answer(json!({ "u": "https://users.svc.cluster.local/x" })).rules(), [InternalAddress]);
        assert!(req(API).answer(json!({ "version": "10.0.3.7", "u": "https://my.internal.example.com/" })).rules().is_empty());
        assert_eq!(req(API).answer_head("Server", "nginx/1.18.0").found()[0].subject, "nginx/1.18.0");
        assert!(req(API).answer_head("Server", "cloudflare").answer_head("X-Powered-By", "Express").rules().is_empty());
    }

    #[test]
    fn cards_and_personal_data() {
        assert_eq!(req(API).answer(json!({ "cardNumber": "4111 1111 1111 1111" })).rules(), [CardNumber]);
        for quiet in [json!({ "cardNumber": "4111111111111112" }), json!({ "id": "4111111111111111" }), json!({ "cardNumber": "411111******1111" })] {
            assert!(req(API).answer(quiet.clone()).rules().is_empty(), "{quiet}");
        }
        let event = json!({ "user": { "mail": "a.baker@example.com", "phone": "+1 555 010 0142" }, "lat": 50.4501 });
        let f = req("POST https://api2.amplitude.com/2/httpapi").send(event.clone()).found();
        let mut what: Vec<&str> = f.iter().map(|f| f.subject.as_str()).collect();
        what.sort_unstable();
        assert_eq!(what, ["email", "location", "phone"]);
        assert!(req("POST https://api.shop.example/profile").send(event).rules().is_empty(), "the app's own server");
    }

    #[test]
    fn the_markup_of_a_page_is_nobodys_data() {
        let shop = json!({ "@context": "https://schema.org", "@type": "Store", "email": "hello@shop.example", "telephone": "+1 555 010 0142",
            "geo": { "latitude": "50.4501", "longitude": "30.5234" }, "founder": [{ "@type": "Person", "email": "owner@shop.example" }] });
        let mine = json!({ "email": "a.baker@example.com" });
        let to = |body: Value| {
            let f = req("POST https://analytics.tiktok.com/api/v2/pixel").send(body).found();
            f.into_iter().map(|f| (f.subject, f.secret.unwrap_or_default())).collect::<Vec<_>>()
        };
        let email = vec![("email".to_owned(), "a.baker@example.com".to_owned())];
        // As text in the JSON, as an object in it, and by its name when the context is not sent.
        let bare = json!({ "@type": "Store", "email": "hello@shop.example" });
        for page in [
            json!({ "json_ld": json!([shop]).to_string() }),
            json!({ "data": json!([shop]).to_string() }),
            json!({ "data": json!({ "page": json!([shop]).to_string() }).to_string() }),
            json!({ "json_ld": [shop] }),
            json!({ "pageInfo": shop }),
            json!({ "JSON-LD": bare }),
            json!({ "microdata": json!([{ "type": "http://schema.org/Store", "properties": { "email": "hello@shop.example" } }]).to_string() }),
        ] {
            assert_eq!(to(json!({ "event": "Metadata", "metadata": page })), [], "{page}");
            // The user's own beside it is found all the same, in another field and in the same text.
            assert_eq!(to(json!({ "metadata": page, "user": mine })), email, "{page}");
        }
        // Too long to be shown whole, so only what it is about.
        assert_eq!(to(json!({ "data": json!({ "page": shop, "user": mine }).to_string() }))[0].0, "email");
        let events = json!([{ "type": "track", "properties": shop }, { "type": "track", "properties": mine }]);
        assert_eq!(to(json!({ "batch": events })), email, "the next event of the same list");
        // An address that speaks of schema.org is not its markup.
        assert_eq!(to(json!({ "data": "a.baker@example.com read https://schema.org" })), email);
        assert_eq!(to(json!({ "@context": "https://schema.org", "agent": mine })), email, "an event in the words of schema.org");
        let form = |v: &str| req("POST https://analytics.tiktok.com/p").send_form(&format!("ev=Microdata&cd[JSON-LD]={v}")).found();
        assert!(form("[{\"email\":\"hello@shop.example\"}]").is_empty());
    }

    #[test]
    fn a_token_that_goes_to_another_site() {
        let findings = Findings::default();
        let token = "0123456789abcdef0123456789";
        let to = |host: &str| req(&format!("GET https://{host}/x")).head("Authorization", &format!("Bearer {token}")).found_by(&findings);
        assert!(to("api.shop.example").is_empty());
        assert!(to("img.shop.example").is_empty(), "the same site");
        assert!(to("shop-cdn.net").is_empty(), "the same owner by its name");
        let f = to("stats.other.net");
        assert_eq!((f[0].rule, f[0].level, f[0].unproven, f[0].subject.as_str()), (TokenElsewhere, RiskLevel::Medium, true, "shop.example"));
        let f = req("POST https://api2.amplitude.com/2/httpapi").send(json!({ "session": token })).found_by(&findings);
        assert_eq!((f[0].rule, f[0].level, f[0].unproven), (TokenElsewhere, RiskLevel::High, false));
        // Another app's token is another token.
        let mut other = req("GET https://api.else.example/x").head("Authorization", &format!("Bearer {token}"));
        other.d.summary.app.as_mut().unwrap().package = "com.other".into();
        assert!(other.found_by(&findings).is_empty());
    }

    #[test]
    fn what_the_user_wrote_is_not_the_apps() {
        let mut r = req(API).answer(json!({ "k": stripe() }));
        r.d.summary.mock = Some(MockMark { mock_rule: Some(1), ..Default::default() });
        assert!(r.rules().is_empty(), "a mock's answer");
        let mut r = req("PUT https://api.pizza.example/v1/profile").send(json!({ "bonus": 5000 }));
        r.d.summary.tag = Some("replay".into());
        assert!(r.rules().is_empty(), "sent from HttpSapsan");
        r.d.summary.tag = None;
        assert_eq!(r.rules(), [ClientTrusted]);
    }

    fn on(store: &FlowStore) -> Findings {
        let f = Findings::default();
        f.set_on(store, true);
        f
    }

    #[test]
    fn the_same_finding_is_one_line_and_a_false_one_goes() {
        let _g = crate::security_rules::TEST_GUARD.lock();
        let store = FlowStore::new();
        let findings = on(&store);
        let order = |n: i32| req(&format!("GET https://api.shop.example/v2/orders/{n}")).answer(json!({ "total": n }));
        let ids = [order(20417).put(&store), order(20418).put(&store), req(API).answer(json!({ "k": stripe() })).put(&store)];
        ids.iter().for_each(|id| findings.check(&store, *id));
        let list = findings.list(&store);
        assert_eq!(list.len(), 2);
        assert_eq!(list[0].found.rule, SecretKey, "the worst first");
        assert_eq!((list[1].path.as_str(), &list[1].flows[..]), ("/v2/orders/{id}", &ids[..2]));
        assert_eq!(store.detail(ids[0]).unwrap().summary.risk, Some(RiskLevel::Medium));

        let _ = store.take_changes();
        findings.mark(&store, &[&list[1].key], Some(FindingVerdict::FalsePositive)).unwrap();
        assert_eq!(store.take_changes().1.iter().map(|s| (s.id, s.risk)).collect::<Vec<_>>(), [(ids[0], None), (ids[1], None)]);
        // A later request of the same kind is known to be a mistake, too.
        let next = order(20419).put(&store);
        findings.check(&store, next);
        assert_eq!(store.detail(next).unwrap().summary.risk, None);
        let list = findings.list(&store);
        assert_eq!((list[1].verdict, list[1].flows.len()), (Some(FindingVerdict::FalsePositive), 3));

        findings.mark(&store, &[&list[1].key], None).unwrap();
        assert_eq!(store.detail(next).unwrap().summary.risk, Some(RiskLevel::Medium));
        assert!(findings.mark(&store, &["no such"], Some(FindingVerdict::Confirmed)).is_err());
    }

    #[test]
    fn one_problem_in_many_endpoints_is_one_group_and_is_marked_at_once() {
        let _g = crate::security_rules::TEST_GUARD.lock();
        let store = FlowStore::new();
        let findings = on(&store);
        let put = |path: &str| {
            let id = req(&format!("GET https://api.shop.example{path}")).answer(json!({ "total": 5 })).put(&store);
            findings.check(&store, id);
            id
        };
        let ids = ["/v2/orders/20417", "/v2/orders/20417/items", "/v3/orders/20417/state", "/v2/accounts/20417"].map(put);
        let list = findings.list(&store);
        assert_eq!(list.len(), 4, "each endpoint has a mark of its own");
        let orders: Vec<&Finding> = list.iter().filter(|f| f.found.subject == "orders").collect();
        assert!(orders.len() == 3 && orders.iter().all(|f| f.group == orders[0].group));
        assert_eq!(list.iter().filter(|f| f.group == orders[0].group).count(), 3);
        let other = req("GET https://pay.shop.example/v2/orders/20417").answer(json!({ "total": 5 })).put(&store);
        findings.check(&store, other);
        assert!(findings.list(&store).iter().any(|f| f.host == "pay.shop.example" && f.group != orders[0].group));

        let keys: Vec<&str> = orders.iter().map(|f| f.key.as_str()).chain(["no longer there"]).collect();
        findings.mark(&store, &keys, Some(FindingVerdict::FalsePositive)).unwrap();
        let risk = |id: i64| store.detail(id).unwrap().summary.risk;
        assert_eq!(ids.map(risk), [None, None, None, Some(RiskLevel::Medium)]);
        // An endpoint seen later was not looked at: it is not hidden with them.
        let later = put("/v2/orders/20417/invoice");
        assert_eq!(risk(later), Some(RiskLevel::Medium));
        let now = findings.list(&store);
        assert!(now.iter().any(|f| f.verdict.is_none() && f.path.ends_with("/invoice") && f.group == orders[0].group));
        findings.mark(&store, &keys, None).unwrap();
        assert!(findings.list(&store).iter().all(|f| f.verdict.is_none()));
    }

    #[test]
    fn a_saved_finding_stays_with_its_request() {
        let _g = crate::security_rules::TEST_GUARD.lock();
        let dir = std::env::temp_dir().join(format!("httpsapsan-saved-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        let store = FlowStore::new();
        let findings = on(&store);
        let put = |path: &str| {
            let id = req(&format!("GET https://api.shop.example{path}")).answer(json!({ "total": 5 })).put(&store);
            findings.check(&store, id);
            id
        };
        let ids = ["/v2/orders/20417", "/v3/orders/20417/state"].map(put);
        let keys: Vec<String> = findings.list(&store).into_iter().map(|f| f.key).collect();
        assert!(findings.save(&store, &keys, true).is_err() && findings.saved(&store).is_empty(), "there is no folder yet");
        store.saved.load(&dir);
        findings.save(&store, &keys, true).unwrap();
        findings.save(&store, &keys, true).unwrap();
        let saved = findings.saved(&store);
        assert_eq!(saved.iter().flat_map(|f| f.flows.clone()).collect::<HashSet<i64>>(), HashSet::from([-1, -2]), "each once");
        assert!(findings.save(&store, &["no such"], true).is_err());

        // The copy is no request of the list, and the request going takes nothing from it.
        assert_eq!(store.all_summaries().len(), 2);
        store.remove(&ids);
        assert!(findings.list(&store).is_empty());
        store.remove(&[-1, -2]);
        store.clear();
        let copy = findings.saved(&store).into_iter().find(|f| f.path == "/v2/orders/{id}").unwrap();
        let id = copy.flows[0];
        assert_eq!(store.detail(id).unwrap().summary.path, "/v2/orders/20417");
        assert_eq!(store.with_record(id, |r| r.response_body.clone()).unwrap(), br#"{"total":5}"#);
        assert!(store.with_record(id, crate::export::curl).unwrap().contains("https://api.shop.example/v2/orders/20417"));

        // It can be marked without its request, and is there after a restart.
        let told = store.saved.revision();
        findings.mark(&store, &["another"], None).unwrap();
        assert_eq!(store.saved.revision(), told);
        findings.mark(&store, &[&copy.key], Some(FindingVerdict::Confirmed)).unwrap();
        assert_ne!(store.saved.revision(), told, "the app reads it again though no request of it is left");
        assert_eq!(findings.saved(&store).iter().filter(|f| f.verdict == Some(FindingVerdict::Confirmed)).count(), 1);
        let files = |dir: &std::path::Path| std::fs::read_dir(dir.join("saved_findings")).unwrap().flatten().filter(|e| !e.file_name().to_string_lossy().starts_with("list")).count();
        assert_eq!(files(&dir), 4, "the details and the answer of each");
        std::fs::write(dir.join("saved_findings/9.res"), "left by a crash").unwrap();
        std::fs::write(dir.join("saved_findings/list.json.tmp"), "left by a crash").unwrap();
        let later = FlowStore::new();
        later.saved.load(&dir);
        assert_eq!((later.saved.list().len(), files(&dir)), (2, 4));
        assert!(!dir.join("saved_findings/list.json.tmp").exists());
        assert_eq!(later.with_record(id, |r| r.response_body.len()), Some(11));

        // Deleted: its request goes from the disk with it.
        findings.save(&store, &[&copy.key], false).unwrap();
        assert!(findings.saved(&store).len() == 1 && store.detail(id).is_none() && files(&dir) == 2);

        // A list that is there but does not open: nothing of it is cleaned up or written over.
        let (list, away) = (dir.join("saved_findings/list.json"), dir.join("away"));
        std::fs::rename(&list, &away).unwrap();
        std::fs::create_dir(&list).unwrap();
        let shut = FlowStore::new();
        shut.saved.load(&dir);
        assert!(shut.saved.remove(&["any"]).is_err() && files(&dir) == 2);
        std::fs::remove_dir(&list).unwrap();
        std::fs::rename(&away, &list).unwrap();


        // A list that cannot be read is put aside, and the next copy does not take its files.
        std::fs::write(dir.join("saved_findings/list.json"), "{").unwrap();
        let broken = FlowStore::new();
        broken.saved.load(&dir);
        assert_eq!((broken.saved.list().len(), files(&dir)), (0, 2));
        let id = req("GET https://api.shop.example/v2/orders/20417").answer(json!({ "total": 5 })).put(&broken);
        broken.cut(id);
        let findings = on(&broken);
        findings.check(&broken, id);
        let key = findings.list(&broken)[0].key.clone();
        findings.save(&broken, &[&key], true).unwrap();
        assert_eq!(files(&dir), 4);
        assert!(dir.join("saved_findings/list.unread.json").exists());
        // Its request had broken off: the copy knows.
        assert!(broken.with_record(broken.saved.list()[0].flows[0], |r| r.request_incomplete()).unwrap());
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn one_login_for_every_copy_of_the_app() {
        let sign_in = |login: &str| req("POST https://api.shop.example/auth/api/signin").send(json!({ "login": login, "password": "Qw7$xy#1" }));
        let f = sign_in("mobile").found();
        assert_eq!((f.len(), f[0].rule, f[0].level, f[0].unproven, f[0].subject.as_str()), (1, SharedLogin, RiskLevel::High, true, "mobile"));
        assert_eq!((f[0].text.as_str(), f[0].secret.as_deref()), ("\"login\": \"mobile\", \"password\": \"Qw7$xy#1\"", Some("Qw7$xy#1")));
        for name in ["Android-App", "api_client2", "mobile.user", "admin"] {
            assert_eq!(sign_in(name).rules(), [SharedLogin], "{name}");
        }
        for name in ["ann", "ann@app.example", "+380441112233", "mobilla", "test", "user", "app.annie", ""] {
            assert!(sign_in(name).rules().is_empty(), "{name}");
        }
        assert!(sign_in("mobile").status(401).rules().is_empty(), "refused");
        let home = req("POST https://192.168.0.1/login").send(json!({ "username": "admin", "password": "Qw7$xy#1" }));
        assert!(home.rules().is_empty(), "a router at home");
        let basic = |pair: &str| req(API).head("Authorization", &format!("Basic {}", STANDARD.encode(pair)));
        assert_eq!(basic("mobile:Qw7$xy#1").rules(), [SharedLogin]);
        assert!(basic("ann:Qw7$xy#1").rules().is_empty());
        assert!(basic("mobile:").rules().is_empty(), "no password");
    }

    #[test]
    fn a_person_looked_up_by_phone_or_email() {
        let f = req("GET https://api.shop.example/data/client?query=%2B380441112233").answer(json!([])).found();
        assert_eq!((f.len(), f[0].rule, f[0].level, f[0].unproven, f[0].subject.as_str()), (1, PersonLookup, RiskLevel::Medium, true, "phone"));
        assert_eq!((f[0].text.as_str(), f[0].secret.as_deref()), ("query=+380441112233", Some("+380441112233")));
        let who = json!({ "name": "Ann Example" });
        let found = |url: &str, answer: &Value| req(url).answer(answer.clone()).found().into_iter().map(|f| (f.rule, f.subject)).collect::<Vec<_>>();
        let phone = [(PersonLookup, "phone".to_owned())];
        let email = [(PersonLookup, "email".to_owned())];
        assert_eq!(found("GET https://api.shop.example/find?phone=0441112233", &who), phone);
        assert_eq!(found("GET https://api.shop.example/find?q=+380441112233", &who), phone, "a plus as it is");
        assert_eq!(found("GET https://api.shop.example/users/ann%40mail.example", &who), email);
        assert_eq!(found("GET https://api.shop.example/users/+380441112233", &who), phone);
        // Nobody's data is asked for, but the phone is in the URL all the same.
        let in_url = [(PersonalInUrl, "phone".to_owned())];
        for url in ["auth/check?phone=0441112233", "otp?phone=0441112233", "shops?phone=0441112233", "GetLoginExists?Login=%2B380441112233", "GetLoginExists?Login=380441112233"] {
            assert_eq!(found(&format!("GET https://api.shop.example/{url}"), &json!({ "total": 5 })), in_url, "{url}");
        }
        assert_eq!(req("POST https://api.shop.example/users?email=ann@mail.example").status(500).rules(), [PersonalInUrl], "whatever the answer");
        for url in ["search?q=4820024700016", "news?q=ann", "orders?id=380441112233", "enter?login=20417", "enter?login=ann1990"] {
            assert!(!found(&format!("GET https://api.shop.example/{url}"), &json!({ "total": 5 })).iter().any(|(r, _)| matches!(r, PersonLookup | PersonalInUrl)), "{url}");
        }
        assert_eq!(path_shape("/users/+380441112233/cards"), "/users/{id}/cards");
        assert_eq!(path_shape("/users/ann%40mail.example"), "/users/{id}");
    }

    #[test]
    fn xml_is_read_as_json_is() {
        let fields = |xml: &str| {
            let mut out = Vec::new();
            walk_xml(xml, "", 0, FindingPlace::ResponseBody, &mut out);
            out.into_iter().map(|f| format!("{}/{}={}", f.parents, f.name, f.text)).collect::<Vec<_>>()
        };
        let plain = r#"<?xml version="1.0"?><!-- <a b="c"/> --><s:Envelope xmlns:s="x"><Customer FIO="Ann &amp; Co" Note='a > b'><Phone Number="044"/><City>Kyiv</City></Customer></s:Envelope>"#;
        let read = ["Envelope.Customer/FIO=Ann & Co", "Envelope.Customer/Note=a > b", "Envelope.Customer.Phone/Number=044", "Envelope.Customer/City=Kyiv"];
        assert_eq!(fields(plain), read);
        assert_eq!(fields("<string>&lt;Customer FIO=&quot;Ann&quot;/&gt;</string>"), ["string.Customer/FIO=Ann"], "XML in a string");
        assert_eq!(fields(r#"<string>{"fio": "Ann"}</string>"#), ["string/fio=Ann"], "JSON in a string");
        assert_eq!(fields("<a><![CDATA[x < y]]></a>"), ["/a=x < y"]);
        assert!(fields("<a><b></a> < > <c d=").is_empty(), "broken");
        let r = req(API).answer_as("text/xml; charset=utf-8", &format!("<Config><Pay key=\"{}\"/></Config>", stripe()));
        assert_eq!(r.found()[0].text, format!("key={}", stripe()));
        assert_eq!(words("GetCustomerOrders_v2"), ["get", "customer", "orders", "v2"]);
    }

    #[test]
    fn personal_data_over_plain_http() {
        let card = r#"<?xml version="1.0"?><string xmlns="w"><Customer Login="380441112233" FIO="Anna" DateOfBirth="01.02.1990"/></string>"#;
        let url = "http://ws.shop.example:65004/Operator.asmx/GetCustomer?Login=380441112233&Phone=380441112233";
        let f = req(&format!("GET {url}")).answer_as("text/xml", card).found();
        let rules: Vec<_> = f.iter().filter(|f| f.level > RiskLevel::Low).map(|f| (f.rule, f.level, f.text.as_str())).collect();
        assert_eq!(rules, [(PersonalCleartext, RiskLevel::High, "Login=380441112233"), (PersonLookup, RiskLevel::Medium, "Login=380441112233")]);
        let rules = |r: Req| r.found().into_iter().filter(|f| f.level > RiskLevel::Low).map(|f| f.rule).collect::<Vec<_>>();
        assert_eq!(rules(req("GET http://ws.shop.example/me").answer_as("text/xml", card)), [PersonalCleartext], "in the answer alone");
        assert_eq!(rules(req(&format!("GET {}", url.replace("http:", "https:"))).answer_as("text/xml", card)), [PersonLookup], "encrypted");
        let shop = json!({ "shops": [{ "name": "Center", "phone": "+380441112233", "address": "Main street 1" }] });
        assert!(rules(req("GET http://api.shop.example/shops").answer(shop)).is_empty(), "a shop is no person");
        assert!(rules(req("GET http://192.168.0.5/me").answer_as("text/xml", card)).is_empty(), "at home");
        let sign_in = req("POST http://api.shop.example/enter").send(json!({ "phone": "+380441112233", "password": "hunter!22" }));
        assert_eq!(rules(sign_in), [CleartextLogin], "said once");
        let id = |path: &str| rules(req(&format!("GET https://api.shop.example/{path}/20417")).answer(json!({ "total": 5 })));
        assert_eq!((id("GetOrder"), id("order-statuses")), (vec![ObjectId], vec![]));
    }

    #[test]
    fn the_shown_rules_are_those_that_run() {
        let all: Value = serde_json::from_str(BUILTIN).unwrap();
        let rules = all["rules"].as_array().unwrap();
        let ids: std::collections::HashSet<_> = rules.iter().map(|r| r["id"].as_str().unwrap()).collect();
        assert_eq!(ids.len(), rules.len(), "an id is taken twice");
        // The levels in the file are those the code gives.
        let code = include_str!("findings.rs");
        let gives = Regex::new(r"out\.add\(FindingRule::(\w+), RiskLevel::(\w+)").unwrap();
        let mut seen = 0;
        for c in gives.captures_iter(code) {
            let name = c[1][..1].to_lowercase() + &c[1][1..];
            for r in rules.iter().filter(|r| r["rule"] == name.as_str()) {
                assert_eq!(r["level"], c[2].to_lowercase().as_str(), "{name}");
                seen += 1;
            }
        }
        assert!(seen > 30, "{seen}");
        for r in rules {
            for key in ["regex", "near_regex"] {
                Regex::new(r[key].as_str().unwrap_or("")).unwrap();
            }
        }
    }

    #[test]
    fn a_rule_turned_off_finds_nothing_and_a_low_one_turned_on_is_shown() {
        use crate::security_rules::{switch, TEST_GUARD};
        let _g = TEST_GUARD.lock();
        // Every rule has its switch in the code; those of the pattern tables go by their id.
        let code = include_str!("findings.rs");
        for r in RULES.rules.iter().filter(|r| !(["secretKey", "serverError", "databaseLogin", "serverFile"].contains(&r.rule.as_str()) && r.near_regex.is_empty())) {
            assert!(code.contains(&format!("off(\"{}\")", r.id)) || code.contains(&format!("{{ \"{}\" }}", r.id)), "{}", r.id);
        }
        let store = Arc::new(FlowStore::new());
        let findings = on(&store);
        let id = req(API).answer(json!({ "k": stripe(), "error": "Traceback (most recent call last)" })).put(&store);
        let old = req("GET http://api.shop.example/v2/config").put(&store);
        let look = || {
            [id, old].iter().for_each(|i| findings.check(&store, *i));
            let mut rules: Vec<_> = findings.list(&store).into_iter().map(|f| format!("{:?}", f.found.rule)).collect();
            rules.sort();
            rules
        };
        assert_eq!(look(), ["SecretKey", "ServerError"]);
        switch("HS-1001", false, None).unwrap();
        assert_eq!(look(), ["ServerError"], "checked again at once");
        switch("HS-1503", false, None).unwrap();
        switch("HS-1903", true, None).unwrap();
        assert_eq!(look(), ["Cleartext"]);
        switch("HS-1001", true, None).unwrap();
        assert_eq!(look(), ["Cleartext", "SecretKey"]);
        // One of the user's own, off.
        crate::security_rules::clear();
        crate::security_rules::set(r#"[{"id":"zz3","title":"T","level":"high","contains":"Traceback","enabled":false}]"#, None).unwrap();
        assert_eq!(look(), ["SecretKey", "ServerError"]);
        crate::security_rules::clear();
    }

    #[test]
    fn a_rule_of_the_users_runs_a_builtin_check_with_its_own_words() {
        use crate::security_rules::{clear, set, switch, TEST_GUARD};
        let _g = TEST_GUARD.lock();
        clear();
        let store = Arc::new(FlowStore::new());
        let findings = on(&store);
        let look = |id: i64| {
            findings.check(&store, id);
            let of = |f: &Finding| (f.found.custom.as_ref().map_or(String::new(), |c| c.title.clone()), format!("{:?}", f.found.custom.as_ref().and_then(|c| c.base).unwrap_or(f.found.rule)), f.found.level);
            let mut all: Vec<_> = findings.list(&store).iter().filter(|f| f.flows.contains(&id)).map(of).collect();
            all.sort_by(|a, b| a.0.cmp(&b.0));
            all
        };
        let vip = req("POST https://api.shop.example/v2/me").send(json!({ "is_golden": true, "is_admin": true })).put(&store);
        let own = |more: &str| format!(r#"[{{"id":"r1","title":"VIP","level":"high","based_on":"HS-1401"{more}}}]"#);
        let builtin = || (String::new(), "ClientTrusted".to_owned(), RiskLevel::Medium);
        let mine = || ("VIP".to_owned(), "ClientTrusted".to_owned(), RiskLevel::High);
        // The same words as the built-in rule: beside it, and without it when it is off.
        set(&own(""), None).unwrap();
        assert_eq!(look(vip), [builtin(), mine()]);
        switch("HS-1401", false, None).unwrap();
        assert_eq!(look(vip), [mine()]);
        assert!(findings.list(&store)[0].found.text.contains("is_admin"));
        // Its own words, written as in the app's code; another host or method.
        set(&own(r#","fields":["isGolden"]"#), None).unwrap();
        assert_eq!(look(vip), [mine()]);
        assert!(findings.list(&store)[0].found.text.contains("is_golden"));
        for more in [r#","host":"*.other.example""#, r#","method":"PUT""#, r#","fields":["nothing"]"#, r#","enabled":false"#] {
            set(&own(more), None).unwrap();
            assert_eq!(look(vip), [], "{more}");
        }
        // Words of one list do not leak into the others, and the built-in rules keep theirs.
        set(r#"[{"id":"r1","title":"R","level":"low","based_on":"HS-1403","fields":["is_golden"]}]"#, None).unwrap();
        switch("HS-1401", true, None).unwrap();
        assert_eq!(look(vip), [builtin(), ("R".to_owned(), "ClientTrusted".to_owned(), RiskLevel::Low)]);
        // Any built-in rule can be a base, and as it is it finds what the rule finds.
        clear();
        for r in &RULES.rules {
            set(&format!(r#"[{{"id":"r1","title":"T","level":"low","based_on":"{}"}}]"#, r.id), None).unwrap();
            assert!(!look(vip).iter().any(|f| f.0 == "T") || r.id == "HS-1401", "{}", r.id);
        }
        let plain = req("GET http://api.shop.example/v2/config").put(&store);
        set(r#"[{"id":"r1","title":"T","level":"medium","based_on":"HS-1903"}]"#, None).unwrap();
        assert_eq!(look(plain), [("T".to_owned(), "Cleartext".to_owned(), RiskLevel::Medium)]);
        // What cannot be, said.
        let bad = |json: &str| format!("{:#}", set(json, None).unwrap_err());
        assert!(bad(&own(r#","regex":"a""#)).contains("goes without"));
        assert!(bad(&own(r#","objects":["a"]"#)).contains("has no \"objects\""));
        assert!(bad(&own(r#","fields":"a""#)).contains("not a list"));
        assert!(bad(r#"[{"id":"a","title":"T","level":"low","based_on":"HS-1"}]"#).contains("no built-in rule"));
        assert!(bad(r#"[{"id":"a","title":"T","level":"low","based_on":"HS-1902","fields":["a"]}]"#).contains("has no \"fields\""));
        // It comes back as it was written.
        set(&own(r#","fields":["isGolden"]"#), None).unwrap();
        let back: Value = serde_json::from_str(&crate::security_rules::json()).unwrap();
        assert_eq!((&back[0]["based_on"], &back[0]["fields"]), (&json!("HS-1401"), &json!(["isGolden"])));
        clear();
    }

    #[test]
    fn a_low_rule_of_the_users_is_kept() {
        let _g = crate::security_rules::TEST_GUARD.lock();
        crate::security_rules::set(r#"[{"id":"zz2","title":"Low one","level":"low","contains":"ZZLOWZZ"}]"#, None).unwrap();
        let store = Arc::new(FlowStore::new());
        let findings = on(&store);
        let id = req(API).answer(json!({ "mode": "ZZLOWZZ" })).put(&store);
        findings.check(&store, id);
        let rules: Vec<_> = findings.list(&store).into_iter().map(|f| f.found.rule).collect();
        crate::security_rules::clear();
        assert_eq!(rules, [Custom]);
    }

    #[test]
    fn a_custom_rule_makes_a_finding() {
        let _g = crate::security_rules::TEST_GUARD.lock();
        crate::security_rules::set(
            r#"[{"id":"zz1","title":"Debug flag on","level":"high","fix":"Turn it off","places":["response_body"],"contains":"ZZDEBUGZZ"}]"#,
            None,
        )
        .unwrap();
        let c: Vec<_> = req(API).answer(json!({ "mode": "ZZDEBUGZZ" })).found().into_iter().filter(|x| x.rule == Custom).collect();
        assert_eq!((c.len(), c[0].level, c[0].subject.as_str()), (1, RiskLevel::High, "zz1"));
        assert_eq!(c[0].custom.as_ref().unwrap().title, "Debug flag on");
        assert!(req(API).answer(json!({ "mode": "ok" })).found().iter().all(|x| x.rule != Custom), "no false match");
        crate::security_rules::clear();
    }

    #[test]
    fn a_custom_rule_looks_in_the_whole_address() {
        let _g = crate::security_rules::TEST_GUARD.lock();
        let found = |rule: Value, line: &str| {
            crate::security_rules::set(&json!([rule]).to_string(), None).unwrap();
            let c: Vec<_> = req(line).found().into_iter().filter(|x| x.rule == Custom).collect();
            crate::security_rules::clear();
            c
        };
        let regex = |regex: &str| json!({ "id": "zz4", "title": "T", "level": "high", "regex": regex, "places": ["url"] });
        // The example of the guide.
        let c = found(regex(r"https?://(dev|test|stage)\."), "GET https://test.example.com/api?a=1");
        assert_eq!((c.len(), c[0].place, c[0].text.as_str()), (1, FindingPlace::Url, "https://test.example.com/api?a=1"));
        assert!(found(regex(r"https?://(dev|test|stage)\."), "GET https://api.example.com/test.").is_empty());
        let host = json!({ "id": "zz4", "title": "T", "level": "high", "contains": "test.example.com", "places": ["url"] });
        assert_eq!(found(host, "GET https://test.example.com/api").len(), 1);
        // Rules for the path work as before.
        assert_eq!(found(regex("^/v1/"), "GET https://a.example/v1/x")[0].text, "/v1/x");
        assert_eq!(found(regex("[?&]debug=1$"), "GET https://a.example/v1/x?debug=1").len(), 1);
        assert!(found(regex("^/v1/"), "GET https://a.example/v2/v1/").is_empty());
    }

    #[test]
    fn a_custom_rule_takes_several_methods_and_a_host_with_a_port() {
        let _g = crate::security_rules::TEST_GUARD.lock();
        let hits = |host: &str, method: &str, asked: &str| {
            let rule = json!([{ "id": "zz5", "title": "T", "level": "high", "contains": "/v2/", "places": ["url"], "host": host, "method": method }]);
            crate::security_rules::set(&rule.to_string(), None).unwrap();
            let mut r = req(&format!("{asked} https://api.shop.example/v2/x"));
            r.d.summary.port = 8801;
            let hit = r.found().iter().any(|x| x.rule == Custom);
            crate::security_rules::clear();
            hit
        };
        for method in ["", " ", "POST", "post", "GET, POST", "GET / POST", "GET/POST", "GET POST"] {
            assert!(hits("", method, "POST"), "{method}");
        }
        assert!(!hits("", "GET / PUT", "POST") && !hits("", "GET", "POST"));
        for host in ["api.shop.example", "*.Shop.example", "api.shop.example:8801", "https://api.shop.example:8801/v2", "a.example:1, api.shop.example:8801", "a.example api.shop.example", " https://api.shop.example/v2?a=1 "] {
            assert!(hits(host, "", "GET"), "{host}");
        }
        for host in ["shop.example", "api.shop.example:443", "https://pay.shop.example/v2", "a.example, api.shop.example:443"] {
            assert!(!hits(host, "", "GET"), "{host}");
        }
    }

    #[test]
    fn what_is_low_is_not_reported() {
        let _g = crate::security_rules::TEST_GUARD.lock();
        let store = FlowStore::new();
        let findings = on(&store);
        let versioned = |url: &str| {
            let mut r = req(url).answer(json!({ "total": 5 }));
            r.d.response_headers.push(Header { name: "server".into(), value: "nginx/1.18.0".into() });
            assert!(r.rules().contains(&ServerVersion));
            r.put(&store)
        };
        let ids = [versioned(API), versioned("GET https://api.shop.example/v2/orders/20417")];
        ids.iter().for_each(|id| findings.check(&store, *id));
        assert_eq!(findings.list(&store).iter().map(|f| f.found.rule).collect::<Vec<_>>(), [ObjectId]);
        assert_eq!(ids.map(|id| store.detail(id).unwrap().summary.risk), [None, Some(RiskLevel::Medium)]);
    }

    #[test]
    fn the_export_has_the_form_of_a_secret_and_not_the_secret() {
        let _g = crate::security_rules::TEST_GUARD.lock();
        let dir = std::env::temp_dir().join(format!("httpsapsan-findings-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let store = Arc::new(FlowStore::new());
        let findings = on(&store);
        findings.marks.lock().file = Some(dir.join("findings.json"));
        let id = req(API).answer(json!({ "k": stripe() })).put(&store);
        findings.check(&store, id);
        let key = findings.list(&store)[0].key.clone();
        findings.mark(&store, &[&key], Some(FindingVerdict::FalsePositive)).unwrap();
        store.clear();
        // Another run of the app: the requests are gone, the example is not.
        let later = Findings::default();
        later.start(&Arc::new(FlowStore::new()), &dir);
        let out: Value = serde_json::from_str(&later.export_false()).unwrap();
        assert_eq!(out["examples"][0]["rule"], "SecretKey");
        assert_eq!(out["examples"][0]["host"], "api.shop.example");
        let text = out["examples"][0]["text"].as_str().unwrap();
        assert!(text.contains("sk_laaa_a0A0a0A0") && !text.contains("a1B2"), "{text}");
        assert!(!std::fs::read_to_string(dir.join("findings.json")).unwrap().contains("a1B2"));
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn flows_from_before_are_checked_once() {
        // Hold the rules guard: a concurrent rule change would shift effective_version() mid-test.
        let _g = crate::security_rules::TEST_GUARD.lock();
        let dir = std::env::temp_dir().join(format!("httpsapsan-findings-old-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let written = |s: &FlowStore| while s.save_pending() { std::thread::sleep(std::time::Duration::from_millis(20)) };
        let store = Arc::new(FlowStore::new());
        store.set_history(&dir, true);
        let ids = [req(API).answer(json!({ "k": stripe() })).put(&store), req(API).answer(json!({ "k": 1 })).put(&store)];
        written(&store);
        let findings = on(&store);
        for id in ids {
            // The body is in the file only, and stays there.
            findings.check(&store, id);
        }
        assert_eq!(findings.list(&store).len(), 1);
        written(&store);
        let (tx, rx) = std::sync::mpsc::channel();
        assert!(store.ended.set(tx).is_ok());
        store.check_all(effective_version());
        assert_eq!(rx.try_iter().count(), 0, "both looked at");
        store.check_all(effective_version() + 1);
        assert_eq!(rx.try_iter().collect::<Vec<_>>(), ids, "newer rules look again");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn a_big_answer_does_not_take_long() {
        let items: Vec<Value> = (0..20_000).map(|i| json!({ "id": i, "name": format!("item number {i}"), "url": format!("https://img.shop.example/{i}.jpg") })).collect();
        let r = req(API).answer(json!(items));
        let t = std::time::Instant::now();
        assert!(r.rules().is_empty());
        println!("{} bytes in {:?}", r.response.len(), t.elapsed());
        assert!(t.elapsed() < std::time::Duration::from_secs(10));
    }

    #[test]
    fn long_texts_are_cut_with_their_secrets() {
        let (text, secret) = shorten(format!("k: {}", "é".repeat(400)), Some(&"é".repeat(400)));
        assert_eq!(text.chars().count(), TEXT_MAX + 1);
        assert_eq!(secret.unwrap().chars().count(), TEXT_MAX - 3);
        assert!(around("абв\nгде key жзи", 14, 17).starts_with("где"));
    }
}
