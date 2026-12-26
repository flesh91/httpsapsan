//! Intercept: requests that match a rule are held before they go to the server, until someone
//! decides (forward, edit and forward, answer with a synthetic response, abort) or the timer runs
//! out and the automatic action runs.
//!
//! Safety rules (the plan's section 7), all enforced here:
//! - a request is held only while someone watches (a heartbeat no older than [OBSERVER_TTL], or
//!   a long poll of the web client in flight), and is let go once nobody does;
//! - every hold has a deadline (3 to 120 s, extended at most to 120 s from now);
//! - limits on held requests in total, per app and host, per body and on all bodies together;
//! - whoever takes the hold out of the registry ([Intercept::take]) owns the result: the phone,
//!   the web client, the timer, the Drop guard or HttpSapsan itself; the others are told
//!   AlreadyDecided or Gone;
//! - a request whose app went away, or whose capture stopped, is never sent;
//! - an edited request is validated (method token, header names, no CR/LF/NUL in values, the
//!   scheme and host unchanged) before the hold is taken, so a bad edit leaves it held;
//! - the same request dropped moments ago is dropped again the same way, not held again.

use std::collections::{HashMap, VecDeque};
use std::convert::Infallible;
use std::hash::{Hash, Hasher};
use std::pin::Pin;
use std::sync::atomic::{AtomicBool, AtomicU64, AtomicUsize, Ordering};
use std::task::{Context, Poll};
use std::time::{Duration, Instant};

use bytes::{Bytes, BytesMut};
use http::request::Parts;
use http::{header, HeaderMap, HeaderName, HeaderValue, Method, Response, StatusCode, Uri, Version};
use http_body::{Body, Frame, SizeHint};
use http_body_util::BodyExt;
use parking_lot::{Mutex, RwLock};
use tokio::sync::{oneshot, watch};

use crate::api::model::{
    AppInfo, AutoAction, DecideResult, DecideStatus, DecidedBy, DecisionKind, EditedRequest, Header, HeldDetail,
    HeldItem, HeldRequest, HoldInfo, HoldOutcome, InterceptDecision, InterceptRule, InterceptSettings,
    InterceptState, InterceptTrace, PathMatch, PathMatchKind, RuleAction, SyntheticResponse,
};
use crate::engine::glob_match;
use crate::store::{now_ms, FlowStore, Part};
use crate::tee::{full, BoxError, ProxyBody};

/// How long a heartbeat keeps its source counted as watching.
pub const OBSERVER_TTL: Duration = Duration::from_secs(3);
/// How long a dropped request is remembered, to drop its silent retries the same way.
pub const REPEAT_WINDOW: Duration = Duration::from_secs(5);
pub const MIN_TIMEOUT_S: u32 = 3;
pub const MAX_TIMEOUT_S: u32 = 120;
/// Largest body that can ever be held.
pub const MAX_BODY_CAP: i64 = 16 * 1024 * 1024;
const MAX_HELD_CAP: u32 = 50;
const MAX_HELD_BYTES_CAP: i64 = 512 * 1024 * 1024;
/// How long a body of unknown length may take to arrive before the request passes unheld.
const UNBOUNDED_BODY_BUDGET: Duration = Duration::from_secs(1);
/// The same for a body with a known length.
const BOUNDED_BODY_BUDGET: Duration = Duration::from_secs(5);
/// How often a held request checks that someone still watches.
const OBSERVER_CHECK: Duration = Duration::from_millis(500);
/// Decided holds remembered to answer a late decision with AlreadyDecided or Gone.
const FINISHED_KEEP: usize = 256;
const RECENT_DROPS_KEEP: usize = 64;

/// Tests that use the engine's intercept state (proxy and web) take turns on this.
#[cfg(test)]
pub(crate) static TEST_SERIAL: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

pub const DEFAULT_SYNTHETIC_STATUS: u16 = 502;
pub const DEFAULT_SYNTHETIC_BODY: &str = "Blocked by HttpSapsan\n";
pub const MARKER_HEADER: &str = "x-httpsapsan";

// ---------------------------------------------------------------- settings and matching

/// Settings with every value in its range and empty patterns dropped.
pub fn normalized(mut s: InterceptSettings) -> InterceptSettings {
    s.timeout_s = s.timeout_s.clamp(MIN_TIMEOUT_S, MAX_TIMEOUT_S);
    s.max_held = s.max_held.clamp(1, MAX_HELD_CAP);
    s.max_held_per_app_host = s.max_held_per_app_host.clamp(1, s.max_held);
    s.max_body_bytes = s.max_body_bytes.clamp(0, MAX_BODY_CAP);
    s.max_held_bytes = s.max_held_bytes.clamp(s.max_body_bytes, MAX_HELD_BYTES_CAP);
    let clean = |v: &mut Vec<String>| {
        for x in v.iter_mut() {
            *x = x.trim().to_string();
        }
        v.retain(|x| !x.is_empty());
    };
    for r in &mut s.rules {
        clean(&mut r.apps);
        clean(&mut r.hosts);
        clean(&mut r.methods);
        if let Some(p) = &mut r.path {
            p.pattern = p.pattern.trim().to_string();
        }
        if r.path.as_ref().is_some_and(|p| p.pattern.is_empty()) {
            r.path = None;
        }
    }
    s
}

/// What the matcher looks at.
#[derive(Debug, Clone, Copy)]
pub struct MatchInput<'a> {
    /// Package of the app; None when unknown.
    pub app: Option<&'a str>,
    pub host: &'a str,
    pub port: u16,
    pub method: &'a str,
    /// Path with its query.
    pub path: &'a str,
    /// Decrypted TLS (not plain HTTP).
    pub tls: bool,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Verdict {
    NoMatch,
    /// A Skip rule matched: never held, whatever Hold rules say.
    Skip,
    Hold,
}

/// Skip rules first, then Hold; within a rule the cheap checks first.
pub fn evaluate(rules: &[InterceptRule], m: &MatchInput) -> Verdict {
    let mut hold = false;
    for r in rules.iter().filter(|r| r.enabled) {
        if r.action == RuleAction::Hold && hold {
            continue;
        }
        if !rule_matches(r, m) {
            continue;
        }
        match r.action {
            RuleAction::Skip => return Verdict::Skip,
            RuleAction::Hold => hold = true,
        }
    }
    if hold {
        Verdict::Hold
    } else {
        Verdict::NoMatch
    }
}

pub fn rule_matches(r: &InterceptRule, m: &MatchInput) -> bool {
    target_matches(&r.apps, &r.hosts, r.path.as_ref(), &r.methods, r.https_only, m)
}

/// The matching shared by intercept rules and mock rules.
pub fn target_matches(apps: &[String], hosts: &[String], path: Option<&PathMatch>, methods: &[String], https_only: bool, m: &MatchInput) -> bool {
    (!https_only || m.tls)
        && app_matches(apps, m.app)
        && host_matches(hosts, m.host, m.port)
        && (methods.is_empty() || methods.iter().any(|x| x.trim().eq_ignore_ascii_case(m.method)))
        && path_matches(path, m.path)
}

fn app_matches(apps: &[String], app: Option<&str>) -> bool {
    if apps.is_empty() {
        return true;
    }
    match app {
        None => apps.iter().any(|a| a.trim() == "?"),
        Some(p) => {
            let p = p.to_ascii_lowercase();
            apps.iter().map(|a| a.trim()).any(|a| a != "?" && glob_match(&a.to_ascii_lowercase(), &p))
        }
    }
}

/// `host` or `host:port`; `[v6]` or `[v6]:port`; a bare IPv6 address has no port.
fn split_host_port(pattern: &str) -> (&str, Option<u16>) {
    if let Some(rest) = pattern.strip_prefix('[') {
        if let Some((host, after)) = rest.split_once(']') {
            return (host, after.strip_prefix(':').and_then(|p| p.parse().ok()));
        }
    }
    match pattern.rsplit_once(':') {
        Some((h, p)) if !h.contains(':') && !p.is_empty() && p.bytes().all(|b| b.is_ascii_digit()) => (h, p.parse().ok()),
        _ => (pattern, None),
    }
}

pub(crate) fn host_matches(hosts: &[String], host: &str, port: u16) -> bool {
    if hosts.is_empty() {
        return true;
    }
    let host = host.trim_start_matches('[').trim_end_matches(']').trim_end_matches('.').to_ascii_lowercase();
    hosts.iter().any(|h| {
        let h = h.trim().to_ascii_lowercase();
        let (pattern, want_port) = split_host_port(&h);
        want_port.is_none_or(|p| p == port) && glob_match(pattern.trim_end_matches('.'), &host)
    })
}

fn path_matches(pm: Option<&PathMatch>, path: &str) -> bool {
    let Some(pm) = pm else { return true };
    let pattern = pm.pattern.trim();
    if pattern.is_empty() {
        return true;
    }
    match pm.kind {
        PathMatchKind::Prefix => path.starts_with(pattern),
        PathMatchKind::Glob => {
            let target = if pattern.contains('?') { path } else { path.split('?').next().unwrap_or(path) };
            glob_match(pattern, target)
        }
    }
}

/// What a rule matches: apps, hosts, path, methods, decrypted TLS only.
type Target<'a> = (&'a [String], &'a [String], Option<&'a PathMatch>, &'a [String], bool);

/// Whether `a` matches every request `b` matches ([target_matches]); no when it cannot tell.
/// A glob covers another when it matches the other's text: its own `*` then takes the other's.
pub fn target_covers(a: Target, b: Target) -> bool {
    (!a.4 || b.4) && apps_cover(a.0, b.0) && hosts_cover(a.1, b.1) && methods_cover(a.3, b.3) && path_covers(a.2, b.2)
}

fn apps_cover(a: &[String], b: &[String]) -> bool {
    a.is_empty()
        || !b.is_empty()
            && b.iter().all(|y| match y.trim() {
                "?" => app_matches(a, None),
                y => app_matches(a, Some(y)),
            })
}

fn hosts_cover(a: &[String], b: &[String]) -> bool {
    let any = ["*".to_string()];
    let b = if b.is_empty() { &any } else { b };
    a.is_empty()
        || b.iter().all(|y| {
            let y = y.trim().to_ascii_lowercase();
            let (yh, yp) = split_host_port(&y);
            a.iter().any(|x| {
                let x = x.trim().to_ascii_lowercase();
                let (xh, xp) = split_host_port(&x);
                (xp.is_none() || xp == yp) && glob_match(xh.trim_end_matches('.'), yh.trim_end_matches('.'))
            })
        })
}

fn methods_cover(a: &[String], b: &[String]) -> bool {
    a.is_empty() || !b.is_empty() && b.iter().all(|y| a.iter().any(|x| x.trim().eq_ignore_ascii_case(y.trim())))
}

fn path_covers(a: Option<&PathMatch>, b: Option<&PathMatch>) -> bool {
    let Some(a) = a.filter(|p| !p.pattern.trim().is_empty()) else { return true };
    // Every path starts with a slash.
    let (kind, y) = match b.map(|p| (p.kind, p.pattern.trim())) {
        Some((k, y)) if !y.is_empty() => (k, y),
        _ => (PathMatchKind::Prefix, "/"),
    };
    let x = a.pattern.trim();
    match (a.kind, kind) {
        (PathMatchKind::Prefix, PathMatchKind::Prefix) => y.starts_with(x),
        (PathMatchKind::Prefix, PathMatchKind::Glob) => y.split('*').next().unwrap_or("").starts_with(x),
        // The path with its query is compared: `y` and then anything.
        (PathMatchKind::Glob, PathMatchKind::Prefix) if x.contains('?') => glob_match(x, &format!("{y}*")),
        (PathMatchKind::Glob, PathMatchKind::Prefix) => match y.split_once('?') {
            Some((path, _)) => glob_match(x, path),
            None => glob_match(x, &format!("{y}*")),
        },
        (PathMatchKind::Glob, PathMatchKind::Glob) => match (x.contains('?'), y.split_once('?')) {
            (true, None) => false,
            (true, Some(_)) | (false, None) => glob_match(x, y),
            // Without its query: known up to the first `*` only, which may take a `?` too.
            (false, Some((path, _))) => match path.split_once('*') {
                None => glob_match(x, path),
                Some((start, _)) => glob_match(x, &format!("{start}*")),
            },
        },
    }
}

// ---------------------------------------------------------------- decisions

/// A decision from the phone or the web client.
#[derive(Debug, Clone)]
pub enum Decision {
    Forward(Option<EditedRequest>),
    Synthetic(Option<SyntheticResponse>),
    Abort,
    Extend(u32),
}

/// Seconds the editor opened from the notification adds to the deadline.
pub const NOTIFIED_EDIT_S: u32 = 60;

/// What the notification shows of the held requests, oldest first. The path goes without its
/// query, which may carry tokens.
fn notify_json(st: &InterceptState) -> String {
    let held: Vec<_> = st
        .held
        .iter()
        .map(|h| {
            let url = h.url.split(['?', '#']).next().unwrap_or("");
            let rest = url.split_once("://").map_or(url, |(_, rest)| rest);
            serde_json::json!({
                "hid": h.hid,
                "method": h.method,
                "host": h.host,
                "path": rest.find('/').map_or("/", |i| &rest[i..]),
                "app": h.app.as_ref().map_or("", |a| a.label.as_str()),
                "package": h.app.as_ref().map_or("", |a| a.package.as_str()),
                "deadline": h.deadline_ms,
            })
        })
        .collect();
    serde_json::json!({ "enabled": st.enabled, "generation": st.generation, "held": held }).to_string()
}

impl From<InterceptDecision> for Decision {
    fn from(d: InterceptDecision) -> Self {
        match d.kind {
            DecisionKind::Forward => Decision::Forward(d.edited),
            DecisionKind::Synthetic => Decision::Synthetic(d.synthetic),
            DecisionKind::Abort => Decision::Abort,
            DecisionKind::Extend => Decision::Extend(d.extend_s),
        }
    }
}

/// An edit checked against the held request, ready to apply.
#[derive(Debug, Clone)]
pub(crate) struct PreparedEdit {
    method: Method,
    /// The new URL and its path with query, when the URL changed.
    url: Option<(String, String)>,
    headers: Vec<(HeaderName, HeaderValue)>,
    body: Bytes,
}

#[derive(Debug, Clone)]
pub(crate) struct PreparedSynthetic {
    status: StatusCode,
    headers: Vec<(HeaderName, HeaderValue)>,
    body: Bytes,
}

impl PreparedSynthetic {
    fn default_block() -> Self {
        prepare_synthetic(None).expect("the default response is valid")
    }
}

/// What the held request's task does.
#[derive(Debug)]
pub(crate) enum Action {
    Forward(Option<PreparedEdit>),
    Synthetic(PreparedSynthetic),
    Abort,
    /// The app is gone or capture stopped: nothing is sent.
    ClientGone,
    /// Let go unchanged without a decision.
    Release,
}

#[derive(Debug)]
pub(crate) struct Decided {
    action: Action,
    by: DecidedBy,
}

pub(crate) fn valid_headers(headers: &[Header]) -> Result<Vec<(HeaderName, HeaderValue)>, String> {
    let mut out = Vec::with_capacity(headers.len());
    for h in headers {
        let name = h.name.trim();
        // Empty rows of an editor, and HTTP/2 pseudo-headers, which are not headers.
        if name.is_empty() || name.starts_with(':') {
            continue;
        }
        let n = HeaderName::from_bytes(name.as_bytes()).map_err(|_| format!("Invalid header name: {name:?}"))?;
        if h.value.bytes().any(|b| b == b'\r' || b == b'\n' || b == 0) {
            return Err(format!("The value of header {name} has a line break or NUL"));
        }
        let v = HeaderValue::from_bytes(h.value.as_bytes()).map_err(|_| format!("Invalid value of header {name}"))?;
        out.push((n, v));
    }
    Ok(out)
}

fn default_port(scheme: &str) -> u16 {
    if scheme.eq_ignore_ascii_case("https") {
        443
    } else {
        80
    }
}

/// Checks an edit against the held request. Only the method, the path and query, the headers and
/// the body can change: the connection is to the original server.
fn prepare_edit(e: &EditedRequest, held: &Held) -> Result<PreparedEdit, String> {
    let method_s = e.method.trim();
    let method = Method::from_bytes(method_s.as_bytes()).map_err(|_| format!("Invalid method: {method_s:?}"))?;
    if method_s.is_empty() || method == Method::CONNECT {
        return Err(format!("Invalid method: {method_s:?}"));
    }
    let url = e.url.trim();
    let url = if url == held.url {
        None
    } else {
        if url.bytes().any(|b| b.is_ascii_control() || b == b' ') {
            return Err("The URL has spaces or control characters".into());
        }
        let uri: Uri = url.parse().map_err(|_| "Invalid URL".to_string())?;
        let original: Uri = held.url.parse().map_err(|_| "Invalid URL".to_string())?;
        let same_scheme = uri.scheme_str().is_some_and(|s| Some(s.to_ascii_lowercase()) == original.scheme_str().map(|o| o.to_ascii_lowercase()));
        let scheme = original.scheme_str().unwrap_or("http");
        let same_host = match (uri.host(), original.host()) {
            (Some(a), Some(b)) => a.eq_ignore_ascii_case(b),
            _ => false,
        };
        let same_port = uri.port_u16().unwrap_or(default_port(scheme)) == original.port_u16().unwrap_or(default_port(scheme));
        if !(same_scheme && same_host && same_port) {
            return Err("Only the path and query can change: the scheme, host and port stay".into());
        }
        let pq = uri.path_and_query().map(|p| p.as_str().to_string()).filter(|p| !p.is_empty()).unwrap_or_else(|| "/".into());
        let pq = if pq.starts_with('/') { pq } else { format!("/{pq}") };
        Some((url.to_string(), pq))
    };
    Ok(PreparedEdit { method, url, headers: valid_headers(&e.headers)?, body: Bytes::from(e.body.clone()) })
}

/// Hop-by-hop headers a response we make never carries; the length comes from the body.
pub(crate) fn response_header_allowed(n: &HeaderName) -> bool {
    !matches!(n.as_str(), "connection" | "keep-alive" | "proxy-connection" | "transfer-encoding" | "upgrade" | "te" | "content-length" | "trailer")
}

fn prepare_synthetic(s: Option<SyntheticResponse>) -> Result<PreparedSynthetic, String> {
    let (status, headers, body) = match s {
        None => (
            DEFAULT_SYNTHETIC_STATUS as i32,
            vec![Header { name: "content-type".into(), value: "text/plain; charset=utf-8".into() }],
            DEFAULT_SYNTHETIC_BODY.as_bytes().to_vec(),
        ),
        Some(s) => (s.status, s.headers, s.body),
    };
    if !(200..=599).contains(&status) {
        return Err(format!("Status must be from 200 to 599, not {status}"));
    }
    let status = StatusCode::from_u16(status as u16).map_err(|_| format!("Invalid status {status}"))?;
    let mut headers: Vec<_> = valid_headers(&headers)?.into_iter().filter(|(n, _)| response_header_allowed(n)).collect();
    if !headers.iter().any(|(n, _)| n.as_str() == MARKER_HEADER) {
        headers.push((HeaderName::from_static(MARKER_HEADER), HeaderValue::from_static("blocked")));
    }
    Ok(PreparedSynthetic { status, headers, body: Bytes::from(body) })
}

// ---------------------------------------------------------------- registry

struct Held {
    flow_id: i64,
    tx: oneshot::Sender<Decided>,
    deadline_tx: watch::Sender<Instant>,
    deadline: Instant,
    deadline_ms: i64,
    created_ms: i64,
    auto_action: AutoAction,
    /// App package (None: unknown) and host, for the per-app-and-host limit.
    key: (Option<String>, String),
    app: Option<AppInfo>,
    host: String,
    method: String,
    url: String,
    headers: Vec<Header>,
    body: Bytes,
    http_version: &'static str,
    protocol: String,
    websocket: bool,
}

#[derive(Clone, Copy)]
struct Finished {
    hid: i64,
    flow_id: i64,
    by: DecidedBy,
    /// The app went away (or capture stopped): a late decision is told Gone, not AlreadyDecided.
    gone: bool,
    outcome: Option<HoldOutcome>,
}

#[derive(Default)]
struct Holds {
    map: HashMap<i64, Held>,
    bytes: usize,
    finished: VecDeque<Finished>,
    /// Grows when intercept is turned off or capture stops. A request that started before (and
    /// read its body meanwhile) is not registered: see [Intercept::process].
    epoch: u64,
    /// The epoch the last stop of capture began.
    stop_epoch: u64,
}

struct RecentDrop {
    key: u64,
    at: Instant,
    flow_id: i64,
    /// None: aborted.
    synthetic: Option<PreparedSynthetic>,
}

#[derive(Clone, Copy)]
struct Limits {
    max_held: usize,
    per_app_host: usize,
    max_body: usize,
    max_bytes: usize,
}

pub struct Intercept {
    settings: RwLock<InterceptSettings>,
    enabled: AtomicBool,
    holds: Mutex<Holds>,
    held_count: AtomicUsize,
    next_hid: AtomicU64,
    generation: watch::Sender<u64>,
    observers: Mutex<HashMap<&'static str, Instant>>,
    /// Long polls of the web client in flight: it is watching while one waits.
    pending_waits: AtomicUsize,
    drops: Mutex<VecDeque<RecentDrop>>,
    /// Tests only: a deadline shorter than the 3 s minimum, in ms (0: none).
    timeout_override_ms: AtomicU64,
}

impl Default for Intercept {
    fn default() -> Self {
        Self::new()
    }
}

/// Counts a web long poll as watching while it waits.
pub struct PendingWait<'a>(&'a Intercept);

impl Drop for PendingWait<'_> {
    fn drop(&mut self) {
        self.0.pending_waits.fetch_sub(1, Ordering::SeqCst);
        // The poll ended: the web counts for the usual TTL from now.
        self.0.heartbeat("web");
    }
}

impl Intercept {
    pub fn new() -> Self {
        Self {
            settings: RwLock::new(InterceptSettings::default()),
            enabled: AtomicBool::new(false),
            holds: Mutex::new(Holds::default()),
            held_count: AtomicUsize::new(0),
            next_hid: AtomicU64::new(1),
            generation: watch::channel(0).0,
            observers: Mutex::new(HashMap::new()),
            pending_waits: AtomicUsize::new(0),
            drops: Mutex::new(VecDeque::new()),
            timeout_override_ms: AtomicU64::new(0),
        }
    }

    pub fn settings(&self) -> InterceptSettings {
        self.settings.read().clone()
    }

    pub fn enabled(&self) -> bool {
        self.enabled.load(Ordering::SeqCst)
    }

    /// New settings (put in range). Turning intercept off lets every held request go unchanged.
    pub fn set_settings(&self, s: InterceptSettings) {
        let s = normalized(s);
        let enabled = s.enabled;
        *self.settings.write() = s;
        let was = self.enabled.swap(enabled, Ordering::SeqCst);
        if was && !enabled {
            self.holds.lock().epoch += 1;
            self.release_all(false, DecidedBy::System);
        }
        self.bump();
    }

    /// Capture stopped: the apps are cut off. Held requests are not sent, a request still reading
    /// its body is not held (nor sent), and intercept turns off.
    pub fn capture_stopped(&self) {
        {
            let mut holds = self.holds.lock();
            holds.epoch += 1;
            holds.stop_epoch = holds.epoch;
        }
        self.release_all(true, DecidedBy::System);
        let mut s = self.settings.write();
        s.enabled = false;
        self.enabled.store(false, Ordering::SeqCst);
        drop(s);
        self.bump();
    }

    /// The switch alone; the rest of the settings stays.
    pub fn set_enabled(&self, on: bool) {
        let mut s = self.settings();
        if s.enabled != on {
            s.enabled = on;
            self.set_settings(s);
        }
    }

    pub fn heartbeat(&self, source: &'static str) {
        self.observers.lock().insert(source, Instant::now());
    }

    fn source_alive(&self, source: &str, now: Instant) -> bool {
        self.observers.lock().get(source).is_some_and(|t| now.duration_since(*t) < OBSERVER_TTL)
    }

    pub fn phone_observing(&self) -> bool {
        self.source_alive("phone", Instant::now()) || self.source_alive("notification", Instant::now())
    }

    pub fn web_observing(&self) -> bool {
        self.pending_waits.load(Ordering::SeqCst) > 0 || self.source_alive("web", Instant::now())
    }

    /// Someone watches: only then are requests held.
    pub fn observed(&self) -> bool {
        if self.pending_waits.load(Ordering::SeqCst) > 0 {
            return true;
        }
        let now = Instant::now();
        self.observers.lock().values().any(|t| now.duration_since(*t) < OBSERVER_TTL)
    }

    /// Counts a web long poll as watching until the guard is dropped.
    pub fn begin_wait(&self) -> PendingWait<'_> {
        self.pending_waits.fetch_add(1, Ordering::SeqCst);
        self.heartbeat("web");
        PendingWait(self)
    }

    pub fn generation(&self) -> u64 {
        *self.generation.borrow()
    }

    pub fn subscribe(&self) -> watch::Receiver<u64> {
        self.generation.subscribe()
    }

    pub fn held_count(&self) -> usize {
        self.held_count.load(Ordering::SeqCst)
    }

    fn bump(&self) {
        self.generation.send_modify(|g| *g += 1);
    }

    #[doc(hidden)]
    pub fn set_timeout_override_ms(&self, ms: u64) {
        self.timeout_override_ms.store(ms, Ordering::SeqCst);
    }

    fn timeout(&self, timeout_s: u32) -> Duration {
        match self.timeout_override_ms.load(Ordering::SeqCst) {
            0 => Duration::from_secs(timeout_s as u64),
            ms => Duration::from_millis(ms),
        }
    }

    pub fn list(&self) -> InterceptState {
        let holds = self.holds.lock();
        let mut held: Vec<HeldItem> = holds
            .map
            .iter()
            .map(|(hid, h)| HeldItem {
                hid: *hid,
                flow_id: h.flow_id,
                method: h.method.clone(),
                url: h.url.clone(),
                host: h.host.clone(),
                app: h.app.clone(),
                created_ms: h.created_ms,
                deadline_ms: h.deadline_ms,
                auto_action: h.auto_action,
                body_size: h.body.len() as i64,
                protocol: h.protocol.clone(),
            })
            .collect();
        drop(holds);
        held.sort_by_key(|h| h.hid);
        InterceptState {
            enabled: self.enabled(),
            generation: self.generation() as i64,
            server_now_ms: now_ms(),
            held,
            observed: self.observed(),
            phone_observing: self.phone_observing(),
            web_observing: self.web_observing(),
        }
    }

    /// The held list for the Android notification, once it differs from generation `since` or
    /// after `timeout`: the notifier waits here instead of asking again and again.
    pub async fn wait_notify(&self, since: i64, timeout: Duration) -> String {
        let mut changes = self.subscribe();
        let _ = tokio::time::timeout(timeout, changes.wait_for(|g| *g as i64 != since)).await;
        notify_json(&self.list())
    }

    /// A button of the notification: "forward", "drop", or "edit" (the editor is opening: time to
    /// use it). False when the request is no longer held.
    pub fn decide_notified(&self, hid: i64, action: &str) -> bool {
        let decision = match action {
            "forward" => Decision::Forward(None),
            "drop" => Decision::Synthetic(None),
            "edit" => Decision::Extend(NOTIFIED_EDIT_S),
            _ => return false,
        };
        self.decide(hid, decision, DecidedBy::Phone).status == DecideStatus::Ok
    }

    pub fn held_detail(&self, hid: i64) -> Option<HeldDetail> {
        let holds = self.holds.lock();
        let h = holds.map.get(&hid)?;
        let find = |name: &str| h.headers.iter().find(|x| x.name.eq_ignore_ascii_case(name)).map(|x| x.value.clone());
        Some(HeldDetail {
            hid,
            flow_id: h.flow_id,
            method: h.method.clone(),
            url: h.url.clone(),
            headers: h.headers.clone(),
            body: h.body.to_vec(),
            content_type: find("content-type"),
            content_encoding: find("content-encoding"),
            http_version: h.http_version.to_string(),
            websocket: h.websocket,
            app: h.app.clone(),
            created_ms: h.created_ms,
            deadline_ms: h.deadline_ms,
            server_now_ms: now_ms(),
            auto_action: h.auto_action,
        })
    }

    /// Takes a hold out of the registry: whoever gets it owns the result.
    fn take_locked(&self, holds: &mut Holds, hid: i64, by: DecidedBy, gone: bool, outcome: Option<HoldOutcome>) -> Option<Held> {
        let held = holds.map.remove(&hid)?;
        holds.bytes = holds.bytes.saturating_sub(held.body.len());
        holds.finished.push_back(Finished { hid, flow_id: held.flow_id, by, gone, outcome });
        while holds.finished.len() > FINISHED_KEEP {
            holds.finished.pop_front();
        }
        self.held_count.store(holds.map.len(), Ordering::SeqCst);
        Some(held)
    }

    fn take(&self, hid: i64, by: DecidedBy, gone: bool, outcome: Option<HoldOutcome>) -> Option<Held> {
        let held = self.take_locked(&mut self.holds.lock(), hid, by, gone, outcome);
        if held.is_some() {
            self.bump();
        }
        held
    }

    fn finished_result(holds: &Holds, hid: i64) -> DecideResult {
        match holds.finished.iter().rev().find(|f| f.hid == hid) {
            Some(f) => DecideResult {
                status: if f.gone { DecideStatus::Gone } else { DecideStatus::AlreadyDecided },
                error: None,
                decided_by: Some(f.by),
                outcome: f.outcome,
                deadline_ms: None,
                flow_id: Some(f.flow_id),
            },
            None => result(DecideStatus::NotFound),
        }
    }

    /// A decision from the phone or the web client. An invalid edit or response leaves the
    /// request held; Extend keeps it held with a later deadline.
    pub fn decide(&self, hid: i64, decision: Decision, by: DecidedBy) -> DecideResult {
        let mut holds = self.holds.lock();
        let Some(held) = holds.map.get_mut(&hid) else { return Self::finished_result(&holds, hid) };
        let flow_id = held.flow_id;
        let (action, outcome) = match decision {
            Decision::Extend(secs) => {
                let now = Instant::now();
                let secs = secs.clamp(1, MAX_TIMEOUT_S) as u64;
                let max = now + Duration::from_secs(MAX_TIMEOUT_S as u64);
                let new = (held.deadline.max(now) + Duration::from_secs(secs)).min(max);
                let added = new.saturating_duration_since(held.deadline);
                held.deadline = new;
                held.deadline_ms += added.as_millis() as i64;
                held.deadline_tx.send_replace(new);
                let (deadline_ms, auto_action) = (held.deadline_ms, held.auto_action);
                // Under the lock: a hold decided right after this cannot have its mark put back
                // on a finished flow (the lock order is holds, then the store, everywhere).
                crate::engine::ENGINE.store.update(flow_id, |r| {
                    if r.detail.intercept.is_none() {
                        r.detail.summary.hold = Some(HoldInfo { hid, deadline_ms, auto_action });
                    }
                });
                drop(holds);
                self.bump();
                return DecideResult { deadline_ms: Some(deadline_ms), flow_id: Some(flow_id), ..result(DecideStatus::Ok) };
            }
            Decision::Forward(None) => (Action::Forward(None), HoldOutcome::Forwarded),
            Decision::Forward(Some(e)) => match prepare_edit(&e, held) {
                Ok(p) => (Action::Forward(Some(p)), HoldOutcome::Modified),
                Err(msg) => return DecideResult { error: Some(msg), flow_id: Some(flow_id), ..result(DecideStatus::Invalid) },
            },
            Decision::Synthetic(s) => match prepare_synthetic(s) {
                Ok(p) => (Action::Synthetic(p), HoldOutcome::Synthetic),
                Err(msg) => return DecideResult { error: Some(msg), flow_id: Some(flow_id), ..result(DecideStatus::Invalid) },
            },
            Decision::Abort => (Action::Abort, HoldOutcome::Aborted),
        };
        let held = self.take_locked(&mut holds, hid, by, false, Some(outcome)).expect("present under the lock");
        drop(holds);
        self.bump();
        match held.tx.send(Decided { action, by }) {
            Ok(()) => DecideResult { flow_id: Some(flow_id), ..result(DecideStatus::Ok) },
            // The task waiting for it is gone this very moment: its Drop guard records it.
            Err(_) => DecideResult { flow_id: Some(flow_id), decided_by: Some(DecidedBy::System), ..result(DecideStatus::Gone) },
        }
    }

    fn release_where(&self, gone: bool, by: DecidedBy, pick: impl Fn(&Held) -> bool) -> u32 {
        let mut holds = self.holds.lock();
        let hids: Vec<i64> = holds.map.iter().filter(|(_, h)| pick(h)).map(|(k, _)| *k).collect();
        let outcome = if gone { HoldOutcome::ClientGone } else { HoldOutcome::Released };
        // A late decision on a request let go is told it was decided (409); on one whose app is
        // gone, that it is gone (410).
        let taken: Vec<Held> =
            hids.into_iter().filter_map(|hid| self.take_locked(&mut holds, hid, by, gone, Some(outcome))).collect();
        drop(holds);
        let n = taken.len() as u32;
        for h in taken {
            let action = if gone { Action::ClientGone } else { Action::Release };
            let _ = h.tx.send(Decided { action, by });
        }
        if n > 0 {
            self.bump();
        }
        n
    }

    /// Lets every held request go: unchanged (`gone == false`), or not sent at all because the
    /// apps are gone (capture stopped). Returns how many.
    pub fn release_all(&self, gone: bool, by: DecidedBy) -> u32 {
        self.release_where(gone, by, |_| true)
    }

    /// The flows were deleted or evicted: their holds go unchanged.
    pub fn release_flows(&self, ids: &[i64]) {
        if self.held_count() == 0 || ids.is_empty() {
            return;
        }
        let ids: std::collections::HashSet<i64> = ids.iter().copied().collect();
        self.release_where(false, DecidedBy::System, |h| ids.contains(&h.flow_id));
    }

    fn limits(s: &InterceptSettings) -> Limits {
        Limits {
            max_held: s.max_held as usize,
            per_app_host: s.max_held_per_app_host as usize,
            max_body: s.max_body_bytes.max(0) as usize,
            max_bytes: s.max_held_bytes.max(0) as usize,
        }
    }

    /// Why a request with a body of `body_len` bytes cannot be held now, if it cannot.
    fn refusal(holds: &Holds, limits: &Limits, key: &(Option<String>, String), body_len: usize) -> Option<&'static str> {
        if holds.map.len() >= limits.max_held {
            return Some("queue_full");
        }
        if holds.map.values().filter(|h| &h.key == key).count() >= limits.per_app_host {
            return Some("app_host_full");
        }
        if holds.bytes + body_len > limits.max_bytes {
            return Some("bytes_full");
        }
        None
    }

    fn repeat_key(app: Option<&str>, method: &str, url: &str, body: &[u8]) -> u64 {
        let mut h = std::collections::hash_map::DefaultHasher::new();
        (app, method, url, body).hash(&mut h);
        h.finish()
    }

    fn recent_drop(&self, key: u64) -> Option<(i64, Option<PreparedSynthetic>)> {
        let mut drops = self.drops.lock();
        let now = Instant::now();
        drops.retain(|d| now.duration_since(d.at) < REPEAT_WINDOW);
        drops.iter().rev().find(|d| d.key == key).map(|d| (d.flow_id, d.synthetic.clone()))
    }

    fn note_drop(&self, key: u64, flow_id: i64, synthetic: Option<PreparedSynthetic>) {
        let mut drops = self.drops.lock();
        drops.push_back(RecentDrop { key, at: Instant::now(), flow_id, synthetic });
        while drops.len() > RECENT_DROPS_KEEP {
            drops.pop_front();
        }
    }

    #[doc(hidden)]
    pub fn reset_for_tests(&self) {
        self.release_all(false, DecidedBy::System);
        self.set_settings(InterceptSettings::default());
        self.observers.lock().clear();
        self.drops.lock().clear();
        self.timeout_override_ms.store(0, Ordering::SeqCst);
    }
}

fn result(status: DecideStatus) -> DecideResult {
    DecideResult { status, error: None, decided_by: None, outcome: None, deadline_ms: None, flow_id: None }
}

// ---------------------------------------------------------------- bodies

/// A body read in full while held: the data, then the trailers if there were any.
pub(crate) struct HeldBody {
    data: Option<Bytes>,
    trailers: Option<HeaderMap>,
}

impl Body for HeldBody {
    type Data = Bytes;
    type Error = Infallible;

    fn poll_frame(mut self: Pin<&mut Self>, _: &mut Context<'_>) -> Poll<Option<Result<Frame<Bytes>, Infallible>>> {
        if let Some(d) = self.data.take().filter(|d| !d.is_empty()) {
            return Poll::Ready(Some(Ok(Frame::data(d))));
        }
        Poll::Ready(self.trailers.take().map(|t| Ok(Frame::trailers(t))))
    }

    fn is_end_stream(&self) -> bool {
        self.data.as_ref().is_none_or(|d| d.is_empty()) && self.trailers.is_none()
    }

    fn size_hint(&self) -> SizeHint {
        SizeHint::with_exact(self.data.as_ref().map_or(0, |d| d.len() as u64))
    }
}

pub(crate) fn held_body(data: Bytes, trailers: Option<HeaderMap>) -> ProxyBody {
    HeldBody { data: Some(data), trailers }.map_err(|never| match never {}).boxed()
}

/// What was read of a body that is not held, then the rest of it: no byte is lost.
pub(crate) struct ChainBody<B> {
    pub(crate) prefix: Option<Bytes>,
    pub(crate) rest: B,
}

impl<B> Body for ChainBody<B>
where
    B: Body<Data = Bytes> + Unpin,
    B::Error: Into<BoxError>,
{
    type Data = Bytes;
    type Error = BoxError;

    fn poll_frame(mut self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<Option<Result<Frame<Bytes>, BoxError>>> {
        if let Some(p) = self.prefix.take().filter(|p| !p.is_empty()) {
            return Poll::Ready(Some(Ok(Frame::data(p))));
        }
        Pin::new(&mut self.rest).poll_frame(cx).map_err(Into::into)
    }

    fn is_end_stream(&self) -> bool {
        self.prefix.as_ref().is_none_or(|p| p.is_empty()) && self.rest.is_end_stream()
    }

    fn size_hint(&self) -> SizeHint {
        let extra = self.prefix.as_ref().map_or(0, |p| p.len() as u64);
        let inner = self.rest.size_hint();
        let mut hint = SizeHint::new();
        hint.set_lower(inner.lower() + extra);
        if let Some(u) = inner.upper() {
            hint.set_upper(u + extra);
        }
        hint
    }
}

pub(crate) enum Buffered<B> {
    Complete(Bytes, Option<HeaderMap>),
    /// The body did not end within the limit or the time: what was read, the rest, and why.
    Partial(Bytes, B, &'static str),
    Failed(String),
}

/// Reads a body up to `limit` bytes within `budget`. Frames are read whole, so a body that goes
/// past the limit keeps every byte read (in the prefix).
pub(crate) async fn buffer_body<B>(mut body: B, limit: usize, budget: Duration, unbounded: bool) -> Buffered<B>
where
    B: Body<Data = Bytes> + Unpin,
    B::Error: std::fmt::Display,
{
    let mut buf = BytesMut::new();
    let mut trailers = None;
    let deadline = tokio::time::Instant::now() + budget;
    while !body.is_end_stream() {
        // Cancel-safe: a frame not yet ready is not taken from the body.
        let frame = match tokio::time::timeout_at(deadline, body.frame()).await {
            Err(_) => return Buffered::Partial(buf.freeze(), body, if unbounded { "body_unbounded" } else { "body_slow" }),
            Ok(None) => break,
            Ok(Some(Err(e))) => return Buffered::Failed(e.to_string()),
            Ok(Some(Ok(f))) => f,
        };
        match frame.into_data() {
            Ok(d) => {
                buf.extend_from_slice(&d);
                if buf.len() > limit {
                    return Buffered::Partial(buf.freeze(), body, "body_too_large");
                }
            }
            Err(f) => {
                if let Ok(t) = f.into_trailers() {
                    trailers = Some(t);
                }
            }
        }
    }
    Buffered::Complete(buf.freeze(), trailers)
}

// ---------------------------------------------------------------- the hold point

/// The request at the hold point, as `proxy_request` knows it.
pub(crate) struct HoldCtx {
    pub flow_id: i64,
    pub app: Option<AppInfo>,
    /// Host without the port.
    pub host: String,
    pub port: u16,
    pub tls: bool,
    /// The upstream speaks HTTP/2 (and so does the app).
    pub h2: bool,
    pub websocket: bool,
    /// As the app sent it.
    pub url: String,
    pub protocol: String,
}

pub(crate) enum Processed {
    /// Send this to the server.
    Send(Parts, ProxyBody),
    /// Answer the app with this; nothing goes to the server.
    Respond(Response<ProxyBody>),
    /// Close the connection (HTTP/1.1) or reset the stream with CANCEL (HTTP/2).
    Abort,
}

pub(crate) fn boxed<B>(body: B) -> ProxyBody
where
    B: Body<Data = Bytes> + Send + Sync + 'static,
    B::Error: Into<BoxError>,
{
    body.map_err(Into::into).boxed()
}

fn store() -> std::sync::Arc<FlowStore> {
    crate::engine::ENGINE.store.clone()
}

fn trace(outcome: HoldOutcome) -> InterceptTrace {
    InterceptTrace {
        outcome,
        decided_by: None,
        reason: None,
        repeat_of: None,
        held_ms: 0,
        original_request: None,
        synthetic_status: None,
    }
}

fn set_trace(flow_id: i64, t: InterceptTrace) {
    store().update(flow_id, |r| {
        r.detail.summary.hold = None;
        r.detail.intercept = Some(t);
    });
}

/// Requests that are never held: gRPC and server-sent events (streams the app reads as they
/// come), and CONNECT (HTTP/2 extended CONNECT tunnels).
fn excluded(parts: &Parts) -> bool {
    let has = |name: header::HeaderName, what: &str| {
        parts.headers.get_all(name).iter().any(|v| v.to_str().is_ok_and(|s| s.to_ascii_lowercase().contains(what)))
    };
    parts.method == Method::CONNECT
        || parts.extensions.get::<hyper::ext::Protocol>().is_some()
        || parts
            .headers
            .get(header::CONTENT_TYPE)
            .and_then(|v| v.to_str().ok())
            .is_some_and(|v| v.trim().to_ascii_lowercase().starts_with("application/grpc"))
        || has(header::ACCEPT, "text/event-stream")
}

/// Answers the app with `s` and records it as the flow's response.
fn synthetic_response(flow_id: i64, s: &PreparedSynthetic) -> Response<ProxyBody> {
    let mut r = Response::new(full(s.body.clone()));
    *r.status_mut() = s.status;
    for (n, v) in &s.headers {
        r.headers_mut().append(n.clone(), v.clone());
    }
    let st = store();
    let content_type = r.headers().get(header::CONTENT_TYPE).and_then(|v| v.to_str().ok()).map(str::to_owned);
    let headers = FlowStore::summary_headers(r.headers());
    st.update(flow_id, |rec| {
        rec.detail.summary.status = Some(s.status.as_u16() as i32);
        rec.detail.summary.content_type = content_type;
        rec.detail.response_reason = s.status.canonical_reason().map(str::to_owned);
        rec.detail.response_headers = headers;
    });
    st.append_body(flow_id, Part::Response, &s.body);
    st.finish(flow_id);
    r
}

/// Takes the hold and records the app as gone if the task is dropped while it waits (the app
/// reset the stream or closed the connection).
struct HoldGuard<'a> {
    ic: &'a Intercept,
    hid: i64,
    flow_id: i64,
    started: Instant,
    armed: bool,
}

impl Drop for HoldGuard<'_> {
    fn drop(&mut self) {
        if !self.armed {
            return;
        }
        // Whatever someone decided meanwhile, nobody waits for the answer now: nothing is sent.
        self.ic.take(self.hid, DecidedBy::System, true, Some(HoldOutcome::ClientGone));
        let mut t = trace(HoldOutcome::ClientGone);
        t.decided_by = Some(DecidedBy::System);
        t.held_ms = self.started.elapsed().as_millis() as i64;
        set_trace(self.flow_id, t);
        store().fail(self.flow_id, "The app stopped waiting while the request was held; it was not sent");
    }
}

/// HTTP/2 forbids connection-specific headers; the authority comes from the URI.
pub(crate) fn strip_for_h2(headers: &mut HeaderMap) {
    for n in ["connection", "keep-alive", "proxy-connection", "transfer-encoding", "upgrade", "host"] {
        headers.remove(n);
    }
    if headers.get(header::TE).is_some_and(|v| !v.as_bytes().eq_ignore_ascii_case(b"trailers")) {
        headers.remove(header::TE);
    }
}

/// Applies the edited header list as a difference: names whose values did not change are left
/// alone (with their original case on HTTP/1.1). Returns whether anything changed.
fn apply_header_diff(headers: &mut HeaderMap, edited: &[(HeaderName, HeaderValue)]) -> bool {
    let mut grouped: Vec<(HeaderName, Vec<HeaderValue>)> = Vec::new();
    for (n, v) in edited {
        match grouped.iter_mut().find(|(g, _)| g == n) {
            Some((_, vals)) => vals.push(v.clone()),
            None => grouped.push((n.clone(), vec![v.clone()])),
        }
    }
    let mut changed = false;
    let present: Vec<HeaderName> = headers.keys().cloned().collect();
    for n in present {
        if !grouped.iter().any(|(g, _)| g == n) {
            headers.remove(&n);
            changed = true;
        }
    }
    for (n, vals) in grouped {
        let cur: Vec<HeaderValue> = headers.get_all(&n).iter().cloned().collect();
        // The editor shows values as text: bytes that are not UTF-8 come back as U+FFFD. A value
        // equal to what the editor was shown is the original, with its original bytes.
        let vals: Vec<HeaderValue> = vals
            .into_iter()
            .enumerate()
            .map(|(i, v)| match cur.get(i) {
                Some(o) if *o != v && shown_as(o, &v) => o.clone(),
                _ => v,
            })
            .collect();
        let same = cur.len() == vals.len() && cur.iter().zip(&vals).all(|(a, b)| a == b);
        if !same {
            headers.remove(&n);
            for v in vals {
                headers.append(n.clone(), v);
            }
            changed = true;
        }
    }
    changed
}

/// The editor got `original` as `edited` (lossy UTF-8, as `FlowStore::summary_headers` shows it).
fn shown_as(original: &HeaderValue, edited: &HeaderValue) -> bool {
    std::str::from_utf8(original.as_bytes()).is_err() && String::from_utf8_lossy(original.as_bytes()).as_bytes() == edited.as_bytes()
}

fn is_protected_ws_header(n: &HeaderName) -> bool {
    matches!(n.as_str(), "upgrade" | "connection") || n.as_str().starts_with("sec-websocket-")
}

/// Applies an edit to the request. Returns whether anything changed.
fn apply_edit(parts: &mut Parts, p: &PreparedEdit, cx: &HoldCtx, original_body: &Bytes) -> bool {
    let original_headers = parts.headers.clone();
    let mut changed = false;
    if parts.method != p.method {
        parts.method = p.method.clone();
        changed = true;
    }
    if let Some((url, pq)) = &p.url {
        let target = if cx.h2 { url } else { pq };
        if let Ok(uri) = target.parse::<Uri>() {
            parts.uri = uri;
            changed = true;
        }
    }
    let mut edited = p.headers.clone();
    if cx.websocket {
        edited.retain(|(n, _)| !is_protected_ws_header(n));
        for (n, v) in original_headers.iter().filter(|(n, _)| is_protected_ws_header(n)) {
            edited.push((n.clone(), v.clone()));
        }
    }
    changed |= apply_header_diff(&mut parts.headers, &edited);
    changed |= p.body != *original_body;
    if changed {
        parts.headers.remove(header::TRANSFER_ENCODING);
        parts.headers.remove(header::EXPECT);
        if !p.body.is_empty() || parts.headers.contains_key(header::CONTENT_LENGTH) {
            parts.headers.insert(header::CONTENT_LENGTH, HeaderValue::from(p.body.len()));
        }
        if cx.h2 {
            strip_for_h2(&mut parts.headers);
        }
    }
    changed
}

fn request_of(parts: &Parts, url: &str, body: &Bytes) -> HeldRequest {
    HeldRequest {
        method: parts.method.to_string(),
        url: url.to_string(),
        headers: FlowStore::summary_headers(&parts.headers),
        body: body.to_vec(),
    }
}

impl Intercept {
    /// The hold point, called by `proxy_request` before the request goes to the server.
    pub(crate) async fn process<B>(&self, cx: HoldCtx, parts: Parts, body: B) -> Processed
    where
        B: Body<Data = Bytes> + Send + Sync + Unpin + 'static,
        B::Error: Into<BoxError> + std::fmt::Display,
    {
        if !self.enabled() {
            return Processed::Send(parts, boxed(body));
        }
        // Checked again on registration: intercept turned off or capture stopped meanwhile.
        let epoch = self.holds.lock().epoch;
        let path = parts.uri.path_and_query().map(|p| p.as_str()).unwrap_or("/");
        let (verdict, timeout, auto_action, limits) = {
            let s = self.settings.read();
            if !s.enabled {
                return Processed::Send(parts, boxed(body));
            }
            let m = MatchInput {
                app: cx.app.as_ref().map(|a| a.package.as_str()),
                host: &cx.host,
                port: cx.port,
                method: parts.method.as_str(),
                path,
                tls: cx.tls,
            };
            (evaluate(&s.rules, &m), self.timeout(s.timeout_s), s.auto_action, Self::limits(&s))
        };
        if verdict != Verdict::Hold {
            return Processed::Send(parts, boxed(body));
        }
        let flow_id = cx.flow_id;
        let not_held = |reason: &str| {
            let mut t = trace(HoldOutcome::NotHeld);
            t.reason = Some(reason.to_string());
            set_trace(flow_id, t);
        };
        if excluded(&parts) {
            not_held("excluded");
            return Processed::Send(parts, boxed(body));
        }
        if !self.observed() {
            not_held("no_observer");
            return Processed::Send(parts, boxed(body));
        }
        let hint = body.size_hint();
        if hint.lower() > limits.max_body as u64 {
            not_held("body_too_large");
            return Processed::Send(parts, boxed(body));
        }
        let key = (cx.app.as_ref().map(|a| a.package.clone()), cx.host.to_ascii_lowercase());
        // A first look before reading the body; the counts are checked again on registration.
        if let Some(reason) = Self::refusal(&self.holds.lock(), &limits, &key, 0) {
            not_held(reason);
            return Processed::Send(parts, boxed(body));
        }
        let unbounded = hint.exact().is_none();
        let budget = if unbounded { UNBOUNDED_BODY_BUDGET } else { BOUNDED_BODY_BUDGET };
        let (data, trailers) = match buffer_body(body, limits.max_body, budget, unbounded).await {
            Buffered::Complete(d, t) => (d, t),
            Buffered::Partial(prefix, rest, reason) => {
                not_held(reason);
                return Processed::Send(parts, boxed(ChainBody { prefix: Some(prefix), rest }));
            }
            Buffered::Failed(e) => {
                store().fail(flow_id, format!("Client body: {e}"));
                return Processed::Abort;
            }
        };

        // The same request dropped moments ago: the app retries on its own. Drop it again.
        let repeat = Self::repeat_key(key.0.as_deref(), parts.method.as_str(), &cx.url, &data);
        if let Some((prev, synthetic)) = self.recent_drop(repeat) {
            let mut t = trace(HoldOutcome::RepeatDropped);
            t.repeat_of = Some(prev);
            t.decided_by = Some(DecidedBy::System);
            t.synthetic_status = synthetic.as_ref().map(|s| s.status.as_u16() as i32);
            set_trace(flow_id, t);
            return match synthetic {
                Some(s) => Processed::Respond(synthetic_response(flow_id, &s)),
                None => {
                    store().fail(flow_id, "Aborted by HttpSapsan: the same request was aborted moments ago");
                    Processed::Abort
                }
            };
        }

        // Register.
        let started = Instant::now();
        let (hid, mut rx, dl_rx, deadline_ms) = {
            let mut holds = self.holds.lock();
            if holds.stop_epoch > epoch {
                // Capture stopped while the body was read: the app is cut off, nothing is sent.
                drop(holds);
                let mut t = trace(HoldOutcome::ClientGone);
                t.decided_by = Some(DecidedBy::System);
                set_trace(flow_id, t);
                store().fail(flow_id, "Capture stopped before the request could be held; it was not sent");
                return Processed::Abort;
            }
            if holds.epoch != epoch || !self.enabled() {
                // Intercept was turned off meanwhile: the request goes as it came.
                drop(holds);
                return Processed::Send(parts, held_body(data, trailers));
            }
            if let Some(reason) = Self::refusal(&holds, &limits, &key, data.len()) {
                drop(holds);
                not_held(reason);
                return Processed::Send(parts, held_body(data, trailers));
            }
            let hid = self.next_hid.fetch_add(1, Ordering::SeqCst) as i64;
            let deadline = started + timeout;
            let created_ms = now_ms();
            let deadline_ms = created_ms + timeout.as_millis() as i64;
            let (tx, rx) = oneshot::channel();
            let (deadline_tx, dl_rx) = watch::channel(deadline);
            holds.bytes += data.len();
            holds.map.insert(
                hid,
                Held {
                    flow_id,
                    tx,
                    deadline_tx,
                    deadline,
                    deadline_ms,
                    created_ms,
                    auto_action,
                    key: key.clone(),
                    app: cx.app.clone(),
                    host: cx.host.clone(),
                    method: parts.method.to_string(),
                    url: cx.url.clone(),
                    headers: FlowStore::summary_headers(&parts.headers),
                    body: data.clone(),
                    http_version: if parts.version == Version::HTTP_2 || cx.h2 { "HTTP/2" } else { "HTTP/1.1" },
                    protocol: cx.protocol.clone(),
                    websocket: cx.websocket,
                },
            );
            self.held_count.store(holds.map.len(), Ordering::SeqCst);
            (hid, rx, dl_rx, deadline_ms)
        };
        store().update(flow_id, |r| r.detail.summary.hold = Some(HoldInfo { hid, deadline_ms, auto_action }));
        self.bump();

        let mut guard = HoldGuard { ic: self, hid, flow_id, started, armed: true };
        let decided = self.wait(hid, &mut rx, dl_rx, auto_action).await;
        guard.armed = false;
        drop(guard);

        let mut t = trace(HoldOutcome::Forwarded);
        t.decided_by = Some(decided.by);
        t.held_ms = started.elapsed().as_millis() as i64;
        let by_timer = decided.by == DecidedBy::Timer;
        match decided.action {
            Action::Forward(None) | Action::Release => {
                t.outcome = if matches!(decided.action, Action::Release) {
                    HoldOutcome::Released
                } else if by_timer {
                    HoldOutcome::AutoForwarded
                } else {
                    HoldOutcome::Forwarded
                };
                set_trace(flow_id, t);
                // Sent as it came; Expect is answered already (the body was read).
                let mut parts = parts;
                parts.headers.remove(header::EXPECT);
                Processed::Send(parts, held_body(data, trailers))
            }
            Action::Forward(Some(p)) => {
                let original = request_of(&parts, &cx.url, &data);
                let mut parts = parts;
                if !apply_edit(&mut parts, &p, &cx, &data) {
                    set_trace(flow_id, t);
                    parts.headers.remove(header::EXPECT);
                    return Processed::Send(parts, held_body(data, trailers));
                }
                t.outcome = HoldOutcome::Modified;
                t.original_request = Some(original);
                let url = p.url.as_ref().map(|(u, _)| u.clone()).unwrap_or_else(|| cx.url.clone());
                let path = p.url.as_ref().map(|(_, pq)| pq.clone());
                let headers = FlowStore::summary_headers(&parts.headers);
                let method = parts.method.to_string();
                let st = store();
                st.update(flow_id, |r| {
                    r.detail.summary.hold = None;
                    r.detail.summary.method = method;
                    if let Some(path) = path {
                        r.detail.summary.path = path;
                    }
                    r.detail.url = url;
                    r.detail.request_headers = headers;
                    r.detail.intercept = Some(t);
                });
                st.replace_request_body(flow_id, &p.body);
                // Trailers go with HTTP/2 only: an HTTP/1.1 body now has a length.
                let trailers = if cx.h2 { trailers } else { None };
                Processed::Send(parts, held_body(p.body.clone(), trailers))
            }
            Action::Synthetic(s) => {
                t.outcome = if by_timer { HoldOutcome::AutoSynthetic } else { HoldOutcome::Synthetic };
                t.synthetic_status = Some(s.status.as_u16() as i32);
                set_trace(flow_id, t);
                self.note_drop(repeat, flow_id, Some(s.clone()));
                Processed::Respond(synthetic_response(flow_id, &s))
            }
            Action::Abort => {
                t.outcome = if by_timer { HoldOutcome::AutoAborted } else { HoldOutcome::Aborted };
                set_trace(flow_id, t);
                self.note_drop(repeat, flow_id, None);
                store().fail(flow_id, "Aborted by HttpSapsan intercept: the request was not sent");
                Processed::Abort
            }
            Action::ClientGone => {
                t.outcome = HoldOutcome::ClientGone;
                set_trace(flow_id, t);
                store().fail(flow_id, "Capture stopped while the request was held; it was not sent");
                Processed::Abort
            }
        }
    }

    /// Waits for a decision, the deadline (moved by Extend) or nobody watching any more. Whoever
    /// takes the hold owns the result: a branch that finds it taken waits for the decision
    /// already in the channel.
    async fn wait(
        &self,
        hid: i64,
        rx: &mut oneshot::Receiver<Decided>,
        mut dl: watch::Receiver<Instant>,
        auto_action: AutoAction,
    ) -> Decided {
        let released = || Decided { action: Action::Release, by: DecidedBy::System };
        let mut check = tokio::time::interval(OBSERVER_CHECK);
        check.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
        check.tick().await;
        loop {
            let deadline = *dl.borrow_and_update();
            tokio::select! {
                r = &mut *rx => return r.unwrap_or_else(|_| released()),
                _ = tokio::time::sleep_until(deadline.into()) => {
                    let outcome = match auto_action {
                        AutoAction::Forward => HoldOutcome::AutoForwarded,
                        AutoAction::Synthetic => HoldOutcome::AutoSynthetic,
                        AutoAction::Abort => HoldOutcome::AutoAborted,
                    };
                    if self.take(hid, DecidedBy::Timer, false, Some(outcome)).is_some() {
                        let action = match auto_action {
                            AutoAction::Forward => Action::Forward(None),
                            AutoAction::Synthetic => Action::Synthetic(PreparedSynthetic::default_block()),
                            AutoAction::Abort => Action::Abort,
                        };
                        return Decided { action, by: DecidedBy::Timer };
                    }
                    return (&mut *rx).await.unwrap_or_else(|_| released());
                }
                changed = dl.changed() => {
                    if changed.is_err() {
                        // The hold was taken: its decision is on the way.
                        return (&mut *rx).await.unwrap_or_else(|_| released());
                    }
                }
                _ = check.tick() => {
                    if !self.observed() {
                        if self.take(hid, DecidedBy::System, false, Some(HoldOutcome::Released)).is_some() {
                            return released();
                        }
                        return (&mut *rx).await.unwrap_or_else(|_| released());
                    }
                }
            }
        }
    }
}

// ---------------------------------------------------------------- names for the web client

pub fn auto_action_name(a: AutoAction) -> &'static str {
    match a {
        AutoAction::Forward => "forward",
        AutoAction::Synthetic => "synthetic",
        AutoAction::Abort => "abort",
    }
}

pub fn decided_by_name(b: DecidedBy) -> &'static str {
    match b {
        DecidedBy::Phone => "phone",
        DecidedBy::Web => "web",
        DecidedBy::Timer => "timer",
        DecidedBy::System => "system",
    }
}

pub fn outcome_name(o: HoldOutcome) -> &'static str {
    match o {
        HoldOutcome::Forwarded => "forwarded",
        HoldOutcome::Modified => "modified",
        HoldOutcome::Synthetic => "synthetic",
        HoldOutcome::Aborted => "aborted",
        HoldOutcome::AutoForwarded => "auto_forwarded",
        HoldOutcome::AutoSynthetic => "auto_synthetic",
        HoldOutcome::AutoAborted => "auto_aborted",
        HoldOutcome::ClientGone => "client_gone",
        HoldOutcome::Released => "released",
        HoldOutcome::NotHeld => "not_held",
        HoldOutcome::RepeatDropped => "repeat_dropped",
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rule(action: RuleAction) -> InterceptRule {
        InterceptRule {
            id: 1,
            enabled: true,
            action,
            apps: vec![],
            hosts: vec![],
            path: None,
            methods: vec![],
            https_only: false,
        }
    }

    fn input<'a>(app: Option<&'a str>, host: &'a str, method: &'a str, path: &'a str) -> MatchInput<'a> {
        MatchInput { app, host, port: 443, method, path, tls: true }
    }

    #[test]
    fn the_notification_gets_the_path_without_its_query() {
        let item = |hid, url: &str| HeldItem {
            hid,
            flow_id: 7,
            method: "POST".into(),
            url: url.into(),
            host: "a.com".into(),
            app: (hid == 1).then(|| AppInfo { uid: 10_123, package: "com.shop".into(), label: "Shop".into() }),
            created_ms: 1,
            deadline_ms: 9_000,
            auto_action: AutoAction::Forward,
            body_size: 0,
            protocol: "HTTP/2".into(),
        };
        let st = InterceptState {
            enabled: true,
            generation: 5,
            server_now_ms: 1_000,
            held: vec![item(1, "https://a.com/v1/pay?token=s3cret"), item(2, "https://a.com?x=/y")],
            observed: true,
            phone_observing: true,
            web_observing: false,
        };
        let text = notify_json(&st);
        assert!(!text.contains("s3cret"));
        let v: serde_json::Value = serde_json::from_str(&text).unwrap();
        assert_eq!((v["enabled"].as_bool(), v["generation"].as_i64()), (Some(true), Some(5)));
        assert_eq!(v["held"][0]["path"], "/v1/pay");
        assert_eq!(v["held"][0]["deadline"], 9_000);
        assert_eq!(v["held"][1]["path"], "/");
        assert_eq!((v["held"][0]["app"].as_str(), v["held"][0]["package"].as_str()), (Some("Shop"), Some("com.shop")));
        assert_eq!(v["held"][1]["package"], "", "an unknown app has no icon");
    }

    #[tokio::test]
    async fn the_notification_waits_for_a_change() {
        let i = Intercept::new();
        let started = Instant::now();
        i.wait_notify(i.generation() as i64, Duration::from_millis(80)).await;
        assert!(started.elapsed() >= Duration::from_millis(80));
        // Behind already, or changed while waiting: at once.
        let started = Instant::now();
        i.wait_notify(-1, Duration::from_secs(20)).await;
        let since = i.generation() as i64;
        let (text, ()) = tokio::join!(i.wait_notify(since, Duration::from_secs(20)), async {
            tokio::time::sleep(Duration::from_millis(20)).await;
            i.set_settings(InterceptSettings { enabled: true, ..InterceptSettings::default() });
        });
        assert!(started.elapsed() < Duration::from_secs(5));
        assert!(text.contains("\"enabled\":true"));
    }

    #[test]
    fn the_buttons_of_the_notification() {
        let ic = Intercept::new();
        assert!(!ic.decide_notified(1, "forward"), "nothing is held");
        for hid in [1, 2] {
            let mut h = held("https://api.example.com/a");
            h.deadline = Instant::now() + Duration::from_secs(8);
            h.deadline_ms = 1_000;
            // The receiver is kept: a dropped one would mean the app left.
            let (tx, rx) = oneshot::channel();
            h.tx = tx;
            std::mem::forget(rx);
            ic.holds.lock().map.insert(hid, h);
        }
        assert!(!ic.decide_notified(1, "nonsense"));
        assert!(ic.decide_notified(1, "edit"));
        assert_eq!(ic.holds.lock().map[&1].deadline_ms, 61_000);
        assert_eq!(ic.holds.lock().map.len(), 2);
        assert!(ic.decide_notified(1, "forward"));
        assert!(ic.decide_notified(2, "drop"));
        let outcome = |hid| ic.decide(hid, Decision::Abort, DecidedBy::Web).outcome;
        assert_eq!((outcome(1), outcome(2)), (Some(HoldOutcome::Forwarded), Some(HoldOutcome::Synthetic)));
        assert!(!ic.decide_notified(1, "forward"), "decided already");
    }

    #[test]
    fn empty_rule_matches_everything_and_disabled_nothing() {
        let r = rule(RuleAction::Hold);
        assert_eq!(evaluate(std::slice::from_ref(&r), &input(None, "a.com", "GET", "/")), Verdict::Hold);
        let mut off = r;
        off.enabled = false;
        assert_eq!(evaluate(&[off], &input(None, "a.com", "GET", "/")), Verdict::NoMatch);
        assert_eq!(evaluate(&[], &input(None, "a.com", "GET", "/")), Verdict::NoMatch);
    }

    /// Every pair of short path patterns against every short path: a pattern said to cover another
    /// matches all it matches.
    #[test]
    fn a_covering_path_matches_all_the_other_does() {
        let words = |first: &[&str], rest: &[&str], max: usize| {
            let mut all: Vec<String> = first.iter().map(|s| s.to_string()).collect();
            let mut last = all.clone();
            for _ in 1..max {
                last = last.iter().flat_map(|w| rest.iter().map(move |c| format!("{w}{c}"))).collect();
                all.extend(last.iter().cloned());
            }
            all
        };
        let paths = words(&["/"], &["a", "b", "?"], 6);
        let mut patterns = vec![None];
        for w in words(&["/", "*"], &["a", "?", "*"], 4) {
            for kind in [PathMatchKind::Prefix, PathMatchKind::Glob] {
                patterns.push(Some(PathMatch { kind, pattern: w.clone() }));
            }
        }
        let hits: Vec<Vec<bool>> = patterns.iter().map(|p| paths.iter().map(|x| path_matches(p.as_ref(), x)).collect()).collect();
        let mut covered = 0;
        for (i, a) in patterns.iter().enumerate() {
            assert!(path_covers(a.as_ref(), a.as_ref()) || a.as_ref().is_some_and(|p| p.pattern.contains('*')), "{a:?} covers itself");
            for (j, b) in patterns.iter().enumerate() {
                if path_covers(a.as_ref(), b.as_ref()) {
                    covered += 1;
                    let miss = (0..paths.len()).find(|&k| hits[j][k] && !hits[i][k]);
                    assert!(miss.is_none(), "{a:?} does not cover {b:?}: {}", paths[miss.unwrap()]);
                }
            }
        }
        assert!(covered > patterns.len());
    }

    #[test]
    fn covering_apps_hosts_methods_and_tls() {
        let v = |x: &[&str]| x.iter().map(|s| s.to_string()).collect::<Vec<_>>();
        let hosts = |a: &[&str], b: &[&str]| hosts_cover(&v(a), &v(b));
        assert!(hosts(&[], &["a.com"]) && hosts(&[], &[]) && hosts(&["*"], &[]));
        assert!(hosts(&["*.a.com"], &["x.a.com", "*.y.a.com"]) && hosts(&["A.com."], &["a.com"]));
        assert!(hosts(&["a.com"], &["a.com:8443"]) && !hosts(&["a.com:8443"], &["a.com"]));
        assert!(!hosts(&["a.com"], &["*.com"]) && !hosts(&["a.com"], &["a.com", "b.com"]) && !hosts(&["a.com"], &[]));
        assert!(hosts(&["a.com", "b.com"], &["b.com"]) && hosts(&["[::1]"], &["::1", "[::1]:443"]));
        let apps = |a: &[&str], b: &[&str]| apps_cover(&v(a), &v(b));
        assert!(apps(&[], &["x.y"]) && apps(&["x.*"], &["X.y"]) && apps(&["?", "x.y"], &["?"]));
        // An unknown app is matched by `?` or an empty list only.
        assert!(!apps(&["*"], &[]) && !apps(&["*"], &["?"]) && !apps(&["?"], &["x.y"]));
        let methods = |a: &[&str], b: &[&str]| methods_cover(&v(a), &v(b));
        assert!(methods(&[], &["GET"]) && methods(&["get", "POST"], &["GET"]) && !methods(&["GET"], &[]) && !methods(&["GET"], &["GET", "PUT"]));
        let t = |https| -> Target<'static> { (&[], &[], None, &[], https) };
        assert!(target_covers(t(false), t(true)) && target_covers(t(true), t(true)) && !target_covers(t(true), t(false)));
    }

    #[test]
    fn hosts_with_wildcards_and_ports() {
        let mut r = rule(RuleAction::Hold);
        r.hosts = vec!["*.Example.com".into(), "api.test:8443".into(), "[::1]:8080".into()];
        let at = |host: &str, port: u16| rule_matches(&r, &MatchInput { port, ..input(None, host, "GET", "/") });
        assert!(at("api.example.com", 443));
        assert!(at("API.EXAMPLE.COM.", 443));
        assert!(!at("example.com", 443), "*.x does not cover x itself");
        assert!(!at("example.org", 443));
        assert!(at("api.test", 8443));
        assert!(!at("api.test", 443), "a port in the pattern is required");
        assert!(at("::1", 8080) && !at("::1", 80));
        // The proxy may pass the host in brackets, as in the URL; every pattern form matches.
        for p in ["::1", "[::1]", "[::1]:8080"] {
            let mut r6 = rule(RuleAction::Hold);
            r6.hosts = vec![p.into()];
            let at6 = |host: &str| rule_matches(&r6, &MatchInput { port: 8080, ..input(None, host, "GET", "/") });
            assert!(at6("[::1]") && at6("::1"), "{p}");
        }
        r.hosts = vec!["*".into()];
        assert!(rule_matches(&r, &input(None, "anything", "GET", "/")));
        assert_eq!(split_host_port("fe80::1"), ("fe80::1", None));
    }

    #[test]
    fn apps_unknown_only_by_question_mark() {
        let mut r = rule(RuleAction::Hold);
        r.apps = vec!["com.bank.*".into()];
        assert!(rule_matches(&r, &input(Some("com.bank.app"), "a", "GET", "/")));
        assert!(!rule_matches(&r, &input(Some("org.other"), "a", "GET", "/")));
        assert!(!rule_matches(&r, &input(None, "a", "GET", "/")), "unknown app needs `?` or no apps");
        r.apps.push("?".into());
        assert!(rule_matches(&r, &input(None, "a", "GET", "/")));
        r.apps.clear();
        assert!(rule_matches(&r, &input(None, "a", "GET", "/")));
    }

    #[test]
    fn methods_paths_and_https_only() {
        let mut r = rule(RuleAction::Hold);
        r.methods = vec!["post".into(), "PUT".into()];
        r.path = Some(PathMatch { kind: PathMatchKind::Prefix, pattern: "/v1/transfer".into() });
        assert!(rule_matches(&r, &input(None, "a", "POST", "/v1/transfer?x=1")));
        assert!(rule_matches(&r, &input(None, "a", "PUT", "/v1/transfers")));
        assert!(!rule_matches(&r, &input(None, "a", "GET", "/v1/transfer")));
        assert!(!rule_matches(&r, &input(None, "a", "POST", "/v2/transfer")));
        r.path = Some(PathMatch { kind: PathMatchKind::Glob, pattern: "/v*/user/*/delete".into() });
        assert!(rule_matches(&r, &input(None, "a", "POST", "/v3/user/42/delete?force=1")));
        assert!(!rule_matches(&r, &input(None, "a", "POST", "/v3/user/42/edit")));
        r.path = Some(PathMatch { kind: PathMatchKind::Glob, pattern: "/search?q=*".into() });
        assert!(rule_matches(&r, &input(None, "a", "POST", "/search?q=x")));
        r.path = None;
        r.https_only = true;
        assert!(!rule_matches(&r, &MatchInput { tls: false, ..input(None, "a", "POST", "/") }));
        r.https_only = false;
        assert!(rule_matches(&r, &MatchInput { tls: false, ..input(None, "a", "POST", "/") }), "plain HTTP by default");
    }

    #[test]
    fn skip_wins_over_hold_in_any_order() {
        let hold = rule(RuleAction::Hold);
        let mut skip = rule(RuleAction::Skip);
        skip.hosts = vec!["*.google.com".into()];
        let i = input(None, "play.google.com", "GET", "/");
        assert_eq!(evaluate(&[hold.clone(), skip.clone()], &i), Verdict::Skip);
        assert_eq!(evaluate(&[skip.clone(), hold.clone()], &i), Verdict::Skip);
        assert_eq!(evaluate(&[hold, skip], &input(None, "bank.com", "GET", "/")), Verdict::Hold);
    }

    #[test]
    fn settings_are_put_in_range() {
        let s = normalized(InterceptSettings {
            timeout_s: 0,
            max_held: 0,
            max_held_per_app_host: 99,
            max_body_bytes: i64::MAX,
            max_held_bytes: 1,
            rules: vec![InterceptRule {
                hosts: vec![" a.com ".into(), "  ".into()],
                path: Some(PathMatch { kind: PathMatchKind::Prefix, pattern: " ".into() }),
                ..rule(RuleAction::Hold)
            }],
            ..Default::default()
        });
        assert_eq!(s.timeout_s, MIN_TIMEOUT_S);
        assert_eq!(s.max_held, 1);
        assert_eq!(s.max_held_per_app_host, 1);
        assert_eq!(s.max_body_bytes, MAX_BODY_CAP);
        assert_eq!(s.max_held_bytes, MAX_BODY_CAP);
        assert_eq!(s.rules[0].hosts, vec!["a.com".to_string()]);
        assert!(s.rules[0].path.is_none());
        assert_eq!(normalized(InterceptSettings { timeout_s: 1000, ..Default::default() }).timeout_s, MAX_TIMEOUT_S);
        let d = InterceptSettings::default();
        assert_eq!((d.timeout_s, d.auto_action, d.max_held, d.max_held_per_app_host), (8, AutoAction::Forward, 10, 2));
        assert_eq!((d.max_body_bytes, d.max_held_bytes), (4 << 20, 64 << 20));
    }

    fn held(url: &str) -> Held {
        Held {
            flow_id: 1,
            tx: oneshot::channel().0,
            deadline_tx: watch::channel(Instant::now()).0,
            deadline: Instant::now(),
            deadline_ms: 0,
            created_ms: 0,
            auto_action: AutoAction::Forward,
            key: (None, "a".into()),
            app: None,
            host: "api.example.com".into(),
            method: "POST".into(),
            url: url.into(),
            headers: vec![],
            body: Bytes::new(),
            http_version: "HTTP/1.1",
            protocol: "HTTP/1.1".into(),
            websocket: false,
        }
    }

    fn edit(method: &str, url: &str, headers: &[(&str, &str)]) -> EditedRequest {
        EditedRequest {
            method: method.into(),
            url: url.into(),
            headers: headers.iter().map(|(n, v)| Header { name: n.to_string(), value: v.to_string() }).collect(),
            body: vec![],
        }
    }

    #[test]
    fn edits_are_validated() {
        let h = held("https://api.example.com/a?sig=%2Fx");
        // The same URL: the original bytes stay.
        assert!(prepare_edit(&edit("POST", "https://api.example.com/a?sig=%2Fx", &[]), &h).unwrap().url.is_none());
        let p = prepare_edit(&edit("PUT", "https://API.example.com:443/b?x=1", &[("X-A", "1"), (":authority", "x"), ("", "")]), &h).unwrap();
        assert_eq!(p.url.unwrap().1, "/b?x=1");
        assert_eq!(p.method, Method::PUT);
        assert_eq!(p.headers.len(), 1);
        for bad in [
            edit("PO ST", "https://api.example.com/a", &[]),
            edit("", "https://api.example.com/a", &[]),
            edit("CONNECT", "https://api.example.com/a", &[]),
            edit("POST", "https://evil.com/a", &[]),
            edit("POST", "http://api.example.com/a", &[]),
            edit("POST", "https://api.example.com:8443/a", &[]),
            edit("POST", "https://api.example.com/a b", &[]),
            edit("POST", "https://api.example.com/a\r\nX: 1", &[]),
            edit("POST", "https://api.example.com/a", &[("X-A", "1\r\nInjected: yes")]),
            edit("POST", "https://api.example.com/a", &[("X-A", "1\nx")]),
            edit("POST", "https://api.example.com/a", &[("X-A", "nul\0")]),
            edit("POST", "https://api.example.com/a", &[("Bad Name", "1")]),
            edit("POST", "https://api.example.com/a", &[("X:A", "1")]),
        ] {
            assert!(prepare_edit(&bad, &h).is_err(), "{bad:?}");
        }
        // UTF-8 in a value is passed as bytes.
        assert!(prepare_edit(&edit("POST", "https://api.example.com/a", &[("X-Name", "Сільпо")]), &h).is_ok());
    }

    #[test]
    fn synthetic_responses_are_validated() {
        let d = prepare_synthetic(None).unwrap();
        assert_eq!(d.status, StatusCode::BAD_GATEWAY);
        assert!(d.headers.iter().any(|(n, v)| n == MARKER_HEADER && v == "blocked"));
        assert_eq!(d.body, DEFAULT_SYNTHETIC_BODY.as_bytes());
        let s = |status, headers: Vec<Header>| prepare_synthetic(Some(SyntheticResponse { status, headers, body: vec![] }));
        assert!(s(101, vec![]).is_err() && s(600, vec![]).is_err() && s(199, vec![]).is_err());
        let ok = s(500, vec![
            Header { name: "Transfer-Encoding".into(), value: "chunked".into() },
            Header { name: "X-Test".into(), value: "1".into() },
        ])
        .unwrap();
        assert!(!ok.headers.iter().any(|(n, _)| n == "transfer-encoding"));
        assert!(ok.headers.iter().any(|(n, _)| n == MARKER_HEADER));
        assert!(s(500, vec![Header { name: "X".into(), value: "a\rb".into() }]).is_err());
    }

    #[test]
    fn header_edits_apply_as_a_difference() {
        let mut h = HeaderMap::new();
        h.append("x-keep", HeaderValue::from_static("1"));
        h.append("x-multi", HeaderValue::from_static("a"));
        h.append("x-multi", HeaderValue::from_static("b"));
        h.append("x-gone", HeaderValue::from_static("1"));
        let same: Vec<(HeaderName, HeaderValue)> = h.iter().map(|(n, v)| (n.clone(), v.clone())).collect();
        assert!(!apply_header_diff(&mut h.clone(), &same), "the same list changes nothing");
        let edited = vec![
            (HeaderName::from_static("x-keep"), HeaderValue::from_static("1")),
            (HeaderName::from_static("x-multi"), HeaderValue::from_static("b")),
            (HeaderName::from_static("x-new"), HeaderValue::from_static("2")),
        ];
        assert!(apply_header_diff(&mut h, &edited));
        assert_eq!(h.get("x-keep").unwrap(), "1");
        assert_eq!(h.get_all("x-multi").iter().collect::<Vec<_>>(), vec!["b"]);
        assert!(h.get("x-gone").is_none());
        assert_eq!(h.get("x-new").unwrap(), "2");

        // A value that is not UTF-8 comes back from the editor as U+FFFD: still unchanged.
        let mut h = HeaderMap::new();
        h.append("x-latin", HeaderValue::from_bytes(b"caf\xE9").unwrap());
        h.append("x-latin", HeaderValue::from_bytes(b"na\xEFve").unwrap());
        let shown: Vec<(HeaderName, HeaderValue)> = FlowStore::summary_headers(&h)
            .into_iter()
            .map(|x| (HeaderName::from_bytes(x.name.as_bytes()).unwrap(), HeaderValue::from_bytes(x.value.as_bytes()).unwrap()))
            .collect();
        assert!(!apply_header_diff(&mut h.clone(), &shown), "the editor's own view changes nothing");
        // Only the second value edited: the first keeps its bytes.
        let mut edited = shown.clone();
        edited[1].1 = HeaderValue::from_static("plain");
        assert!(apply_header_diff(&mut h, &edited));
        let vals: Vec<&[u8]> = h.get_all("x-latin").iter().map(|v| v.as_bytes()).collect();
        assert_eq!(vals, vec![&b"caf\xE9"[..], &b"plain"[..]]);
    }

    #[test]
    fn decide_take_and_extend() {
        let ic = Intercept::new();
        assert_eq!(ic.decide(99, Decision::Abort, DecidedBy::Web).status, DecideStatus::NotFound);
        let (tx, mut rx) = oneshot::channel();
        let (dtx, mut drx) = watch::channel(Instant::now() + Duration::from_secs(8));
        let mut h = held("https://api.example.com/a");
        h.tx = tx;
        h.deadline_tx = dtx;
        h.deadline = *drx.borrow_and_update();
        h.deadline_ms = 1_000;
        ic.holds.lock().map.insert(7, h);
        // Extend moves the deadline and keeps the hold; it never goes past 120 s from now.
        let r = ic.decide(7, Decision::Extend(15), DecidedBy::Web);
        assert_eq!((r.status, r.deadline_ms), (DecideStatus::Ok, Some(16_000)));
        assert!(drx.has_changed().unwrap());
        let r = ic.decide(7, Decision::Extend(120), DecidedBy::Web);
        assert!(r.deadline_ms.unwrap() <= 1_000 + 121_000);
        // A bad edit leaves it held.
        let bad = edit("POST", "https://api.example.com/a", &[("X", "1\r\n2")]);
        assert_eq!(ic.decide(7, Decision::Forward(Some(bad)), DecidedBy::Web).status, DecideStatus::Invalid);
        assert_eq!(ic.holds.lock().map.len(), 1);
        // First one wins; the second is told who decided.
        assert_eq!(ic.decide(7, Decision::Forward(None), DecidedBy::Phone).status, DecideStatus::Ok);
        let late = ic.decide(7, Decision::Abort, DecidedBy::Web);
        assert_eq!((late.status, late.decided_by, late.outcome), (DecideStatus::AlreadyDecided, Some(DecidedBy::Phone), Some(HoldOutcome::Forwarded)));
        let got = rx.try_recv().unwrap();
        assert!(matches!((got.action, got.by), (Action::Forward(None), DecidedBy::Phone)));
    }

    #[test]
    fn observers_expire_and_long_polls_count() {
        let ic = Intercept::new();
        assert!(!ic.observed());
        ic.heartbeat("phone");
        assert!(ic.observed() && ic.phone_observing() && !ic.web_observing());
        ic.observers.lock().insert("phone", Instant::now() - OBSERVER_TTL - Duration::from_millis(1));
        assert!(!ic.observed(), "an old heartbeat does not count");
        {
            let _w = ic.begin_wait();
            ic.observers.lock().clear();
            assert!(ic.observed() && ic.web_observing());
        }
        // The poll just ended: the web counts for the TTL from now.
        assert!(ic.web_observing());
    }

    #[test]
    fn repeats_are_remembered_for_a_while() {
        let ic = Intercept::new();
        let k = Intercept::repeat_key(Some("a"), "POST", "https://x/y", b"body");
        assert_ne!(k, Intercept::repeat_key(Some("a"), "POST", "https://x/y", b"other"));
        assert!(ic.recent_drop(k).is_none());
        ic.note_drop(k, 5, None);
        assert_eq!(ic.recent_drop(k).map(|r| r.0), Some(5));
        ic.drops.lock()[0].at = Instant::now() - REPEAT_WINDOW;
        assert!(ic.recent_drop(k).is_none());
    }
}
