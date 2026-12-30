//! Desktop mode: a small web server inside the app that shows the captured flows in a desktop
//! browser, over USB (`adb forward`, bound to localhost) or over Wi-Fi (bound to the phone's
//! Wi-Fi address only, and only for computers on that Wi-Fi's own subnet: not mobile data, a
//! hotspot, tethering or a VPN). It runs on its own, with or without capture; the Android host
//! keeps the process alive with a notification while it does.
//!
//! Over Wi-Fi the page is HTTPS only, with the certificate of desktop_tls.rs; plain HTTP there
//! gets a redirect and nothing else. Over USB it is plain HTTP: it does not leave the cable.
//!
//! Captured traffic holds passwords and tokens, so nothing but the page itself is served without
//! a session: a browser gets one by entering the 6-digit code HttpSapsan shows on the phone.
//! Five wrong codes change the code and lock logins for a while (longer each time), and no code
//! is compared while logins are locked, however long ago the request started. Requests must name
//! the server by IP or "localhost" (no DNS rebinding), bodies are always sent as octet-stream and
//! every response carries a strict CSP, so captured content never runs as part of the page.
//! With auto-off, an hour without a signed-in request stops the server.

use std::collections::HashMap;
use std::net::{IpAddr, Ipv4Addr, SocketAddr};
use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering};
use std::sync::Arc;
use std::time::{Duration, Instant};

use anyhow::{Context, Result};
use bytes::Bytes;
use http::{header, HeaderValue, Method, Request, Response, StatusCode};
use http_body_util::{BodyExt, Full, Limited};
use hyper::body::Incoming;
use hyper::service::service_fn;
use hyper_util::rt::{TokioIo, TokioTimer};
use once_cell::sync::Lazy;
use parking_lot::Mutex;
use rand::Rng;
use serde_json::{json, Value};
use tokio::io::{AsyncRead, AsyncWrite};
use tokio::net::TcpStream;
use tokio::sync::{watch, Semaphore};

use crate::api::model::{
    CollectionNode, ComposeRequest, DecideResult, DecideStatus, DecidedBy, DesktopInfo, EditedRequest, FlowDetail, FlowSummary, Header,
    HeldDetail, HeldItem, HoldInfo, InterceptRule, InterceptTrace, PathMatchKind, RuleAction, SyntheticResponse,
};
use crate::api::model::{CollectionVariable, VariableProposal};
use crate::collections::Error as CollectionError;
use crate::desktop_tls::DesktopTls;
use crate::engine::ENGINE;
use crate::intercept::{auto_action_name, decided_by_name, outcome_name, Decision};
use crate::postman_request::{SavedHeader, SavedRequest};

const INDEX_HTML: &str = include_str!("../web/index.html");
/// The start of the page, which [`index_html`] gives the look of the phone's app.
const HTML_TAG: &str = "<html lang=\"en\">";
const LOOKS: [&str; 4] = ["light", "dark", "warm", "dracula"];
/// The look of the phone's app: a place in [`LOOKS`], or past its end until the app said it.
static LOOK: AtomicUsize = AtomicUsize::new(usize::MAX);
const APP_JS: &str = include_str!("../web/app.js");
const APP_CSS: &str = include_str!("../web/app.css");
const PROTOBUF_JS: &str = include_str!("../web/protobuf.js");
const FAVICON_PNG: &[u8] = include_bytes!("../web/favicon.png");
/// The falcons of the header, without the plate the favicon has.
const LOGO_DARK_PNG: &[u8] = include_bytes!("../web/logo-dark.png");
const LOGO_LIGHT_PNG: &[u8] = include_bytes!("../web/logo-light.png");

const CSP: &str = "default-src 'none'; script-src 'self'; style-src 'self'; img-src 'self' blob: data:; \
connect-src 'self'; font-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'";
const SESSION_COOKIE: &str = "hs_session";
/// The second half of a session: browsers send cookies to every port of a host (another local
/// server on localhost would get ours), but this header only comes from our own page, which keeps
/// the token in its tab.
const TOKEN_HEADER: &str = "x-hs-token";
const ATTEMPTS_PER_CODE: u32 = 5;
/// Largest JSON a browser may post: a composed request with its body in base64.
const MAX_POST_BYTES: usize = 48 * 1024 * 1024;
/// The user's security rules as a whole: 200 of them at most.
const MAX_RULES_BYTES: usize = 4 << 20;
/// Auto-off: how long the server may go without a signed-in request. The page polls about every
/// second while its tab is in view, and stops polling in a hidden tab or a minimized window: so
/// this runs out when no browser shows the page, even if a hidden tab still has it open.
pub const IDLE_LIMIT: Duration = Duration::from_secs(60 * 60);
/// The idle watch looks again at least this often: its timer stops while the phone sleeps, the
/// idle clock does not.
const IDLE_CHECK: Duration = Duration::from_secs(60);
/// Most connections open at once; a browser keeps about six. Past this new ones are closed right
/// away, so nobody can use up the file descriptors capture needs too.
const MAX_CONNECTIONS: usize = 64;
/// How long a client may take to send a request's headers; a kept-alive connection that sends
/// no new request for this long is closed too.
const HEADER_TIMEOUT: Duration = Duration::from_secs(20);
/// For the TLS handshake, its first byte included.
const HANDSHAKE_TIMEOUT: Duration = Duration::from_secs(20);
/// How long a login may take to send its body.
const LOGIN_BODY_TIMEOUT: Duration = Duration::from_secs(10);
/// Longest wait of `GET /api/intercept/wait`; under [HEADER_TIMEOUT], so the connection lives on.
const INTERCEPT_WAIT: Duration = Duration::from_secs(20);

struct Running {
    /// Grows with every start, so the host can tell which server a stop was about.
    generation: u64,
    port: u16,
    lan: bool,
    /// Over Wi-Fi: what the page is served with.
    tls: Option<Arc<DesktopTls>>,
    auto_off: bool,
    /// Ends the server: its listener, open connections and the idle watch. Dropping it does too.
    stop: watch::Sender<bool>,
    /// The accept loop; None while Wi-Fi mode has no Wi-Fi address or could not listen on it.
    listener: Option<Listener>,
    /// Why listening on the Wi-Fi address failed.
    error: Option<String>,
}

/// One accept loop on one address; dropping it stops accepting there (open connections stay).
struct Listener {
    ip: IpAddr,
    /// Over Wi-Fi: the Wi-Fi network, whose subnet alone may connect.
    wifi: Option<WifiNet>,
    _stop: watch::Sender<bool>,
}

/// The phone's Wi-Fi as the Android host reports it: its IPv4 address and the subnet's prefix.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct WifiNet {
    pub ip: Ipv4Addr,
    pub prefix: u8,
}

impl WifiNet {
    /// Whether `peer` is on this Wi-Fi's subnet. Linux takes a packet for any of the phone's own
    /// addresses on any interface (the weak host model), so a hotspot, USB or Bluetooth tethering
    /// or Wi-Fi Direct client reaches the Wi-Fi address too; its own address gives it away. It
    /// cannot pose as a Wi-Fi address either: the answers to one go out over the Wi-Fi.
    fn contains(&self, peer: IpAddr) -> bool {
        let IpAddr::V4(peer) = peer else { return false };
        let mask = u32::MAX.checked_shl(32 - u32::from(self.prefix)).unwrap_or(0);
        u32::from(peer) & mask == u32::from(self.ip) & mask
    }
}

struct Auth {
    code: String,
    attempts_left: u32,
    /// Session cookie -> the token the page sends with it.
    sessions: HashMap<String, String>,
    locked_until: Option<Instant>,
    lockouts: u32,
    failed_total: u32,
}

impl Auth {
    fn new() -> Self {
        Auth {
            code: new_code(),
            attempts_left: ATTEMPTS_PER_CODE,
            sessions: HashMap::new(),
            locked_until: None,
            lockouts: 0,
            failed_total: 0,
        }
    }
}

// Lock order: SERVER, then WIFI, then AUTH.
static SERVER: Lazy<Mutex<Option<Running>>> = Lazy::new(|| Mutex::new(None));
static AUTH: Lazy<Mutex<Auth>> = Lazy::new(|| Mutex::new(Auth::new()));
/// The phone's Wi-Fi as the Android host last reported it; None without Wi-Fi.
static WIFI: Lazy<Mutex<Option<WifiNet>>> = Lazy::new(|| Mutex::new(None));
/// Connections open now, of every server: see [MAX_CONNECTIONS].
static CONNECTIONS: Lazy<Arc<Semaphore>> = Lazy::new(|| Arc::new(Semaphore::new(MAX_CONNECTIONS)));
static GENERATION: AtomicU64 = AtomicU64::new(0);
/// When the server was last used (a signed-in request or a login), in [clock_ms].
static LAST_USED: AtomicU64 = AtomicU64::new(0);

fn new_code() -> String {
    format!("{:06}", rand::thread_rng().gen_range(0..1_000_000u32))
}

fn new_session() -> String {
    let bytes: [u8; 32] = rand::thread_rng().gen();
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}

/// Milliseconds on a clock that keeps counting while the phone sleeps (CLOCK_BOOTTIME), so an
/// hour unused is an hour on the wall, not an hour of the CPU being awake.
fn clock_ms() -> u64 {
    #[cfg(any(target_os = "linux", target_os = "android"))]
    {
        let mut ts = libc::timespec { tv_sec: 0, tv_nsec: 0 };
        // SAFETY: clock_gettime only writes the timespec it is given.
        if unsafe { libc::clock_gettime(libc::CLOCK_BOOTTIME, &mut ts) } == 0 {
            return ts.tv_sec as u64 * 1000 + ts.tv_nsec as u64 / 1_000_000;
        }
    }
    // Hosts without CLOCK_BOOTTIME (the tests on macOS).
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map_or(0, |d| d.as_millis() as u64)
}

/// A signed-in request or a login: the idle clock starts again.
fn touch() {
    LAST_USED.store(clock_ms(), Ordering::Relaxed);
}

/// How long until auto-off is due, or None when it is due now. Without auto-off nothing is ever
/// due; the watch just looks again later (it may be turned on).
fn idle_wait(auto_off: bool, last_used_ms: u64, now_ms: u64, limit: Duration) -> Option<Duration> {
    if !auto_off {
        return Some(IDLE_CHECK);
    }
    let idle = Duration::from_millis(now_ms.saturating_sub(last_used_ms));
    limit.checked_sub(idle).filter(|left| !left.is_zero())
}

/// Where the server listens: localhost over USB (reached with `adb forward`), the phone's Wi-Fi
/// address over Wi-Fi. None while Wi-Fi mode has no Wi-Fi: then nothing listens at all.
fn listen_ip(lan: bool, wifi: Option<WifiNet>) -> Option<IpAddr> {
    if lan {
        wifi.map(|w| IpAddr::V4(w.ip))
    } else {
        Some(Ipv4Addr::LOCALHOST.into())
    }
}

/// The Wi-Fi as the host reports it, "192.168.1.23/24" ("" when there is no Wi-Fi): a unicast
/// IPv4 address with its subnet's prefix. Without a prefix, or with one wider than a /8, there is
/// no subnet to keep other networks out by, so it counts as no Wi-Fi.
pub fn parse_wifi(s: &str) -> Option<WifiNet> {
    let (ip, prefix) = s.trim().split_once('/')?;
    let ip: Ipv4Addr = ip.parse().ok()?;
    let prefix: u8 = prefix.parse().ok().filter(|p| (8..=32).contains(p))?;
    (!ip.is_unspecified() && !ip.is_loopback() && !ip.is_multicast() && !ip.is_broadcast())
        .then_some(WifiNet { ip, prefix })
}

/// A listening socket on `ip:port`. A server stopped a moment ago may still hold the port while
/// its accept loop winds down, so a busy port is tried again for a short while.
fn bind(ip: IpAddr, port: u16) -> Result<tokio::net::TcpListener> {
    let addr = SocketAddr::new(ip, port);
    let mut tries = 0;
    let std_listener = loop {
        match std::net::TcpListener::bind(addr) {
            Ok(l) => break l,
            Err(e) if e.kind() == std::io::ErrorKind::AddrInUse && tries < 20 => {
                tries += 1;
                std::thread::sleep(Duration::from_millis(25));
            }
            Err(e) => return Err(e).with_context(|| format!("cannot listen on {addr}")),
        }
    };
    std_listener.set_nonblocking(true)?;
    let _guard = ENGINE.runtime.enter();
    Ok(tokio::net::TcpListener::from_std(std_listener)?)
}

/// Whether a connection from `peer` is served: over Wi-Fi only from the Wi-Fi's own subnet.
fn peer_ok(wifi: Option<WifiNet>, peer: IpAddr) -> bool {
    wifi.is_none_or(|w| w.contains(peer))
}

/// Accepts connections on `ip:port` until the listener is dropped or the server stops; over
/// Wi-Fi (`wifi`) only from its subnet. The connections belong to the server: they end when it
/// stops, not when the address changes. With `tls` they are HTTPS.
fn listen(ip: IpAddr, port: u16, wifi: Option<WifiNet>, tls: Option<Arc<DesktopTls>>, server_stop: &watch::Sender<bool>) -> Result<Listener> {
    let listener = bind(ip, port)?;
    let (tx, mut rx) = watch::channel(false);
    let mut server_rx = server_stop.subscribe();
    ENGINE.runtime.spawn(async move {
        loop {
            tokio::select! {
                _ = rx.changed() => break,
                _ = server_rx.changed() => break,
                accepted = listener.accept() => {
                    let (stream, peer) = match accepted {
                        Ok(a) => a,
                        Err(_) => {
                            // Out of file descriptors and the like: not in a busy loop.
                            tokio::time::sleep(Duration::from_millis(100)).await;
                            continue;
                        }
                    };
                    // Dropping the stream closes it.
                    if !peer_ok(wifi, peer.ip()) {
                        continue;
                    }
                    let Ok(permit) = CONNECTIONS.clone().try_acquire_owned() else { continue };
                    let _ = stream.set_nodelay(true);
                    let mut stop = server_rx.clone();
                    let tls = tls.clone();
                    tokio::spawn(async move {
                        let _permit = permit;
                        tokio::select! {
                            _ = serve(stream, tls) => {}
                            // Stopping the mode closes open connections too.
                            _ = stop.changed() => {}
                        }
                    });
                }
            }
        }
    });
    Ok(Listener { ip, wifi, _stop: tx })
}

/// One connection, to its end. With `tls` only HTTPS reaches the page: a browser that was given
/// the address without "https://" is sent there, before it sends anything worth hiding.
async fn serve(stream: TcpStream, tls: Option<Arc<DesktopTls>>) {
    let Some(tls) = tls else {
        return serve_http(stream, |r| handle(r, "http")).await;
    };
    // A TLS connection starts with a handshake record.
    let mut first = [0u8; 1];
    match tokio::time::timeout(HANDSHAKE_TIMEOUT, stream.peek(&mut first)).await {
        Ok(Ok(1)) if first[0] == 0x16 => {
            if let Ok(Ok(secure)) = tokio::time::timeout(HANDSHAKE_TIMEOUT, tls.acceptor.accept(stream)).await {
                serve_http(secure, |r| handle(r, "https")).await;
            }
        }
        Ok(Ok(1)) => serve_http(stream, to_https).await,
        _ => {}
    }
}

async fn serve_http<S, F, R>(stream: S, answer: F)
where
    S: AsyncRead + AsyncWrite + Unpin,
    F: Fn(Request<Incoming>) -> R,
    R: std::future::Future<Output = Result<Resp, std::convert::Infallible>>,
{
    let _ = hyper::server::conn::http1::Builder::new()
        .timer(TokioTimer::new())
        .header_read_timeout(HEADER_TIMEOUT)
        .serve_connection(TokioIo::new(stream), service_fn(answer))
        .await;
}

/// The answer to plain HTTP over Wi-Fi: the same address with "https://".
async fn to_https(req: Request<Incoming>) -> Result<Resp, std::convert::Infallible> {
    let host = req.headers().get(header::HOST).and_then(|h| h.to_str().ok()).unwrap_or("");
    let path = req.uri().path_and_query().map_or("/", |p| p.as_str());
    let to = HeaderValue::from_str(&format!("https://{host}{path}"));
    let mut r = match to {
        Ok(to) if host_ok(&req) && req.method() == Method::GET && path.starts_with('/') => {
            let mut r = empty(StatusCode::TEMPORARY_REDIRECT);
            r.headers_mut().insert(header::LOCATION, to);
            r
        }
        _ => empty(StatusCode::FORBIDDEN),
    };
    r.headers_mut().insert(header::CONNECTION, HeaderValue::from_static("close"));
    Ok(r)
}

/// Starts the server (stopping a running one first) with a fresh code and no sessions. Over
/// Wi-Fi without a Wi-Fi address it starts waiting and listens once the host reports one.
pub fn start(port: u16, lan: bool, auto_off: bool) -> Result<DesktopInfo> {
    let mut server = SERVER.lock();
    if let Some(old) = server.take() {
        let _ = old.stop.send(true);
    }
    let wifi = *WIFI.lock();
    *AUTH.lock() = Auth::new();
    let tls = if lan {
        let dir = ENGINE.data_dir.read().as_ref().map(|d| d.join("desktop"));
        Some(Arc::new(DesktopTls::load_or_create(dir.as_deref())?))
    } else {
        None
    };
    let (stop, _) = watch::channel(false);
    let listener = match listen_ip(lan, wifi) {
        Some(ip) => Some(listen(ip, port, wifi.filter(|_| lan), tls.clone(), &stop)?),
        None => None,
    };
    let generation = GENERATION.fetch_add(1, Ordering::SeqCst) + 1;
    touch();
    watch_idle(generation, stop.subscribe());
    *server = Some(Running { generation, port, lan, tls, auto_off, stop, listener, error: None });
    drop(server);
    Ok(info().expect("just started"))
}

pub fn stop() {
    stop_if(None);
}

/// Stops the server if it is `generation` (any server with None); returns the one stopped.
pub fn stop_if(generation: Option<u64>) -> Option<u64> {
    let mut server = SERVER.lock();
    if generation.is_some_and(|g| server.as_ref().map(|r| r.generation) != Some(g)) {
        return None;
    }
    let running = server.take()?;
    let _ = running.stop.send(true);
    // Sessions end with the server: the next start needs the new code.
    *AUTH.lock() = Auth::new();
    Some(running.generation)
}

/// The Android host reports the phone's Wi-Fi (None: no Wi-Fi) whenever it changes. A server in
/// Wi-Fi mode moves to the new address, or stops listening until there is one again; its code
/// and sessions stay. Reporting the Wi-Fi it listens on already changes nothing, after a failed
/// attempt (the port was taken) it tries again.
pub fn set_wifi(wifi: Option<WifiNet>) {
    let mut server = SERVER.lock();
    *WIFI.lock() = wifi;
    let Some(running) = server.as_mut().filter(|r| r.lan) else { return };
    if wifi.is_some() && wifi == running.listener.as_ref().and_then(|l| l.wifi) {
        return;
    }
    running.listener = None;
    running.error = None;
    if let Some(w) = wifi {
        match listen(IpAddr::V4(w.ip), running.port, Some(w), running.tls.clone(), &running.stop) {
            Ok(l) => running.listener = Some(l),
            Err(e) => running.error = Some(format!("{e:#}")),
        }
    }
}

/// Turns auto-off on or off for the running server; turning it on starts the hour again.
pub fn set_auto_off(on: bool) -> Option<DesktopInfo> {
    {
        let mut server = SERVER.lock();
        let running = server.as_mut()?;
        if on && !running.auto_off {
            touch();
        }
        running.auto_off = on;
    }
    info()
}

/// Stops server `generation` when auto-off is due, checked again under the lock (a request may
/// have just come in). The Android host hears of it before the server is gone, so whoever then
/// finds it gone also finds why.
fn idle_off(generation: u64) -> bool {
    let mut server = SERVER.lock();
    let due = server.as_ref().is_some_and(|r| {
        r.generation == generation
            && idle_wait(r.auto_off, LAST_USED.load(Ordering::Relaxed), clock_ms(), IDLE_LIMIT).is_none()
    });
    if !due {
        return false;
    }
    crate::android::desktop_stopping(generation as i64, "idle");
    if let Some(running) = server.take() {
        let _ = running.stop.send(true);
    }
    *AUTH.lock() = Auth::new();
    true
}

/// Watches server `generation` for an hour without use while it runs.
fn watch_idle(generation: u64, mut stop: watch::Receiver<bool>) {
    ENGINE.runtime.spawn(async move {
        loop {
            let wait = {
                let server = SERVER.lock();
                match server.as_ref() {
                    Some(r) if r.generation == generation => {
                        idle_wait(r.auto_off, LAST_USED.load(Ordering::Relaxed), clock_ms(), IDLE_LIMIT)
                    }
                    _ => break,
                }
            };
            match wait {
                Some(wait) => {
                    tokio::select! {
                        _ = stop.changed() => break,
                        _ = tokio::time::sleep(wait.min(IDLE_CHECK)) => {}
                    }
                }
                None => {
                    if idle_off(generation) {
                        break;
                    }
                }
            }
        }
    });
}

pub fn info() -> Option<DesktopInfo> {
    let server = SERVER.lock();
    let running = server.as_ref()?;
    let auth = AUTH.lock();
    Some(DesktopInfo {
        generation: running.generation as i64,
        port: running.port as i32,
        lan: running.lan,
        address: running.listener.as_ref().map(|l| l.ip.to_string()),
        fingerprint: running.tls.as_ref().map(|t| t.fingerprint.clone()),
        waiting_wifi: running.lan && running.listener.is_none() && running.error.is_none(),
        error: running.error.clone(),
        auto_off: running.auto_off,
        code: auth.code.clone(),
        failed_logins: auth.failed_total as i32,
        sessions: auth.sessions.len() as i32,
    })
}

/// The server for the Android notification, as tab-separated fields: generation, "usb" or
/// "wifi", port, the address listened on ("" when none) and "listening", "waiting" (for Wi-Fi)
/// or "error". Empty when it is off. Never the code: the notification shows on the lock screen.
pub fn status_line() -> String {
    info().map(|d| status_of(&d)).unwrap_or_default()
}

fn status_of(d: &DesktopInfo) -> String {
    let state = if d.error.is_some() {
        "error"
    } else if d.waiting_wifi {
        "waiting"
    } else {
        "listening"
    };
    format!(
        "{}\t{}\t{}\t{}\t{}",
        d.generation,
        if d.lan { "wifi" } else { "usb" },
        d.port,
        d.address.as_deref().unwrap_or(""),
        state
    )
}

pub(crate) type Resp = Response<Full<Bytes>>;

/// Any other name is ignored: the look goes into the page as it is.
pub fn set_look(look: &str) {
    if let Some(i) = LOOKS.iter().position(|l| *l == look) {
        LOOK.store(i, Ordering::Relaxed);
    }
}

fn look() -> Option<&'static str> {
    LOOKS.get(LOOK.load(Ordering::Relaxed)).copied()
}

/// The page in the phone's look from its first paint, before its script runs.
fn index_html() -> String {
    match look() {
        Some(l) => INDEX_HTML.replacen(HTML_TAG, &format!("<html lang=\"en\" data-theme=\"{l}\" data-phone=\"{l}\">"), 1),
        None => INDEX_HTML.to_string(),
    }
}

pub(crate) fn respond(status: StatusCode, content_type: &str, body: impl Into<Bytes>) -> Resp {
    let mut r = Response::new(Full::new(body.into()));
    *r.status_mut() = status;
    let h = r.headers_mut();
    h.insert(header::CONTENT_TYPE, HeaderValue::from_str(content_type).unwrap_or(HeaderValue::from_static("application/octet-stream")));
    h.insert(header::CONTENT_SECURITY_POLICY, HeaderValue::from_static(CSP));
    h.insert("x-content-type-options", HeaderValue::from_static("nosniff"));
    h.insert("x-frame-options", HeaderValue::from_static("DENY"));
    h.insert("referrer-policy", HeaderValue::from_static("no-referrer"));
    h.insert(header::CACHE_CONTROL, HeaderValue::from_static("no-store"));
    h.insert("cross-origin-opener-policy", HeaderValue::from_static("same-origin"));
    h.insert("cross-origin-resource-policy", HeaderValue::from_static("same-origin"));
    r
}

pub(crate) fn json_resp(status: StatusCode, v: &Value) -> Resp {
    respond(status, "application/json; charset=utf-8", serde_json::to_vec(v).unwrap_or_default())
}

pub(crate) fn empty(status: StatusCode) -> Resp {
    respond(status, "text/plain; charset=utf-8", Bytes::new())
}

/// Only an IP literal or localhost as Host: a page on another domain that resolves to the phone
/// (DNS rebinding) is turned away.
fn host_ok(req: &Request<Incoming>) -> bool {
    let Some(host) = req.headers().get(header::HOST).and_then(|h| h.to_str().ok()) else { return false };
    let name = if let Some(rest) = host.strip_prefix('[') {
        rest.split(']').next().unwrap_or("")
    } else {
        host.rsplit_once(':').map(|(h, p)| if p.chars().all(|c| c.is_ascii_digit()) { h } else { host }).unwrap_or(host)
    };
    name.eq_ignore_ascii_case("localhost") || name.parse::<IpAddr>().is_ok()
}

/// A state-changing request from another origin is refused (the cookie is SameSite=Strict too).
fn origin_ok(req: &Request<Incoming>, scheme: &str) -> bool {
    let Some(origin) = req.headers().get(header::ORIGIN).and_then(|h| h.to_str().ok()) else { return true };
    let host = req.headers().get(header::HOST).and_then(|h| h.to_str().ok()).unwrap_or("");
    origin == format!("{scheme}://{host}")
}

fn session_of(req: &Request<Incoming>) -> Option<String> {
    for value in req.headers().get_all(header::COOKIE) {
        let Ok(s) = value.to_str() else { continue };
        for part in s.split(';') {
            if let Some(v) = part.trim().strip_prefix(&format!("{SESSION_COOKIE}=")) {
                return Some(v.to_string());
            }
        }
    }
    None
}

fn authorized(req: &Request<Incoming>) -> bool {
    let (Some(s), Some(token)) = (session_of(req), req.headers().get(TOKEN_HEADER)) else { return false };
    let auth = AUTH.lock();
    auth.sessions
        .iter()
        .any(|(known, want)| constant_time_eq(known.as_bytes(), s.as_bytes()) & constant_time_eq(want.as_bytes(), token.as_bytes()))
}

fn constant_time_eq(a: &[u8], b: &[u8]) -> bool {
    if a.len() != b.len() {
        return false;
    }
    a.iter().zip(b).fold(0u8, |acc, (x, y)| acc | (x ^ y)) == 0
}

fn query_param<'a>(query: &'a str, key: &str) -> Option<&'a str> {
    query.split('&').find_map(|kv| {
        let (k, v) = kv.split_once('=').unwrap_or((kv, ""));
        (k == key).then_some(v)
    })
}

/// `scheme` is what the page was opened with: "https" over Wi-Fi, "http" over USB.
async fn handle(req: Request<Incoming>, scheme: &'static str) -> Result<Resp, std::convert::Infallible> {
    if !host_ok(&req) {
        return Ok(empty(StatusCode::FORBIDDEN));
    }
    let path = req.uri().path().to_string();
    let query = req.uri().query().unwrap_or("").to_string();
    let method = req.method().clone();
    Ok(match (method.clone(), path.as_str()) {
        (Method::GET, "/") | (Method::GET, "/index.html") => respond(StatusCode::OK, "text/html; charset=utf-8", index_html()),
        (Method::GET, "/app.js") => respond(StatusCode::OK, "text/javascript; charset=utf-8", APP_JS),
        (Method::GET, "/app.css") => respond(StatusCode::OK, "text/css; charset=utf-8", APP_CSS),
        (Method::GET, "/favicon.png") | (Method::GET, "/favicon.ico") => respond(StatusCode::OK, "image/png", FAVICON_PNG),
        (Method::GET, "/logo-dark.png") => respond(StatusCode::OK, "image/png", LOGO_DARK_PNG),
        (Method::GET, "/logo-light.png") => respond(StatusCode::OK, "image/png", LOGO_LIGHT_PNG),
        (Method::GET, "/protobuf.js") => respond(StatusCode::OK, "text/javascript; charset=utf-8", PROTOBUF_JS),
        (Method::POST, "/api/login") => {
            if !origin_ok(&req, scheme) {
                empty(StatusCode::FORBIDDEN)
            } else {
                login(req, scheme).await
            }
        }
        (Method::POST, "/api/logout") => {
            if let Some(s) = session_of(&req) {
                AUTH.lock().sessions.remove(&s);
            }
            let mut r = empty(StatusCode::NO_CONTENT);
            r.headers_mut().insert(
                header::SET_COOKIE,
                HeaderValue::from_str(&format!("{SESSION_COOKIE}=; HttpOnly; SameSite=Strict; Path=/; Max-Age=0")).unwrap(),
            );
            r
        }
        (_, p) if p.starts_with("/api/") => {
            if !authorized(&req) {
                json_resp(StatusCode::UNAUTHORIZED, &json!({ "error": "login required" }))
            } else if method == Method::GET {
                // A page in view polls for changes all the time: that keeps auto-off away. A
                // hidden tab does not poll, so it does not count. The intercept long poll does
                // not count either: a hidden tab keeps it (to notify about held requests), and a
                // page in view polls the rest anyway.
                if p == "/api/intercept/wait" {
                    intercept_wait(&query).await
                } else if p == "/api/collections" || p.starts_with("/api/collections/") {
                    touch();
                    collections_get(p).await
                } else {
                    touch();
                    api_get(p, &query)
                }
            } else if method == Method::POST || method == Method::PUT {
                // Sending requests from the phone: same origin and JSON only, so another page in
                // the browser cannot make the phone send anything. A mock body upload is the one
                // octet-stream POST: like every call here it needs X-HS-Token, a custom header,
                // which makes any cross-origin request a preflighted one this server never allows.
                let content_type = req.headers().get(header::CONTENT_TYPE).and_then(|v| v.to_str().ok()).unwrap_or("");
                let upload = method == Method::POST && p == "/api/mocks/file";
                let type_ok = if upload {
                    content_type.starts_with("application/octet-stream")
                } else {
                    content_type.starts_with("application/json")
                };
                if !origin_ok(&req, scheme) || !type_ok {
                    empty(StatusCode::FORBIDDEN)
                } else if method == Method::PUT {
                    touch();
                    api_put(p.to_string(), req).await
                } else {
                    touch();
                    api_post(p.to_string(), req).await
                }
            } else {
                empty(StatusCode::METHOD_NOT_ALLOWED)
            }
        }
        _ => empty(StatusCode::NOT_FOUND),
    })
}

/// What a login attempt came to.
#[derive(Debug, PartialEq, Eq)]
enum Attempt {
    /// Logins are locked for this many more seconds; the code was not looked at.
    Locked(u64),
    /// The right code: the session of the browser and the token its page sends.
    Ok { session: String, token: String },
    Wrong { attempts_left: u32, rotated: bool },
}

/// Seconds logins stay locked, if they are.
fn locked_for(auth: &Auth, now: Instant) -> Option<u64> {
    let until = auth.locked_until.filter(|u| now < *u)?;
    Some(until.saturating_duration_since(now).as_secs() + 1)
}

/// Checks a code under the same lock that counts the wrong ones. While logins are locked no code
/// is compared at all: a request sent before the lockout and finished during it (its body held
/// back on purpose) must not get a guess the lockout was meant to stop. `current` is the session
/// the browser came with: while it lives, the right code gives it back. All tabs share one cookie,
/// so a new session for a second tab would sign out the first.
fn attempt(auth: &mut Auth, current: Option<&str>, code: &str, now: Instant) -> Attempt {
    if let Some(secs) = locked_for(auth, now) {
        return Attempt::Locked(secs);
    }
    if !code.is_empty() && constant_time_eq(code.as_bytes(), auth.code.as_bytes()) {
        let known = current.and_then(|s| auth.sessions.iter().find(|(known, _)| constant_time_eq(known.as_bytes(), s.as_bytes())));
        let (session, token) = known.map_or_else(|| (new_session(), new_session()), |(s, t)| (s.clone(), t.clone()));
        auth.sessions.insert(session.clone(), token.clone());
        auth.attempts_left = ATTEMPTS_PER_CODE;
        auth.lockouts = 0;
        return Attempt::Ok { session, token };
    }
    auth.failed_total += 1;
    auth.attempts_left = auth.attempts_left.saturating_sub(1);
    let mut rotated = false;
    if auth.attempts_left == 0 {
        // A new code, and a lockout that doubles each time up to 10 minutes: guessing a
        // 6-digit code this way takes years.
        auth.code = new_code();
        auth.attempts_left = ATTEMPTS_PER_CODE;
        auth.lockouts += 1;
        let secs = (30u64 << (auth.lockouts - 1).min(5)).min(600);
        auth.locked_until = Some(now + Duration::from_secs(secs));
        rotated = true;
    }
    Attempt::Wrong { attempts_left: auth.attempts_left, rotated }
}

async fn login(req: Request<Incoming>, scheme: &str) -> Resp {
    // Early, so a locked server does not even wait for the body; checked again with the code.
    if let Some(secs) = locked_for(&AUTH.lock(), Instant::now()) {
        return json_resp(StatusCode::TOO_MANY_REQUESTS, &json!({ "retryAfter": secs }));
    }
    let current = session_of(&req);
    let body = match tokio::time::timeout(LOGIN_BODY_TIMEOUT, Limited::new(req.into_body(), 1024).collect()).await {
        Ok(Ok(b)) => b.to_bytes(),
        Ok(Err(_)) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
        Err(_) => return empty(StatusCode::REQUEST_TIMEOUT),
    };
    let code = serde_json::from_slice::<Value>(&body)
        .ok()
        .and_then(|v| v.get("code").and_then(|c| c.as_str()).map(|s| s.trim().to_string()))
        .unwrap_or_default();
    let result = attempt(&mut AUTH.lock(), current.as_deref(), &code, Instant::now());
    match result {
        Attempt::Locked(secs) => json_resp(StatusCode::TOO_MANY_REQUESTS, &json!({ "retryAfter": secs })),
        Attempt::Ok { session, token } => {
            touch();
            let mut r = json_resp(StatusCode::OK, &json!({ "token": token }));
            // Never sent over plain HTTP once it came over HTTPS.
            let secure = if scheme == "https" { "; Secure" } else { "" };
            r.headers_mut().insert(
                header::SET_COOKIE,
                HeaderValue::from_str(&format!("{SESSION_COOKIE}={session}; HttpOnly; SameSite=Strict; Path=/{secure}")).unwrap(),
            );
            r
        }
        Attempt::Wrong { attempts_left, rotated } => {
            json_resp(StatusCode::UNAUTHORIZED, &json!({ "attemptsLeft": attempts_left, "rotated": rotated }))
        }
    }
}

fn api_get(path: &str, query: &str) -> Resp {
    let rest = path.trim_start_matches("/api/");
    let parts: Vec<&str> = rest.split('/').collect();
    match parts.as_slice() {
        ["status"] => {
            let ch = ENGINE.store.web_changes(u64::MAX, u64::MAX);
            json_resp(
                StatusCode::OK,
                &json!({
                    "capturing": crate::api::is_capturing(),
                    // Where the phone trusts the CA: the client explains undecrypted traffic by it.
                    "caStore": ENGINE.auto_bypass.lock().ca_store().name(),
                    "flows": ENGINE.store.len(),
                    "epoch": ch.epoch,
                    "seq": ch.seq,
                    "version": env!("CARGO_PKG_VERSION"),
                    // How the phone's app looks: an open page follows it.
                    "look": look(),
                    "interceptEnabled": ENGINE.intercept.enabled(),
                    "heldCount": ENGINE.intercept.held_count(),
                    "mocksActive": ENGINE.mocks.active(),
                    "mocksRevision": ENGINE.mocks.revision(),
                    "collectionsRevision": ENGINE.collections.revision(),
                    "security": crate::web_checks::state_json(),
                    "steps": crate::web_steps::state_json(),
                }),
            )
        }
        ["flows"] => {
            let ch = ENGINE.store.web_changes(0, u64::MAX);
            json_resp(
                StatusCode::OK,
                &json!({ "epoch": ch.epoch, "seq": ch.seq, "flows": ch.flows.iter().map(summary_json).collect::<Vec<_>>() }),
            )
        }
        ["changes"] => {
            let since = query_param(query, "since").and_then(|v| v.parse().ok()).unwrap_or(0);
            let epoch = query_param(query, "epoch").and_then(|v| v.parse().ok()).unwrap_or(u64::MAX);
            let ch = ENGINE.store.web_changes(since, epoch);
            json_resp(
                StatusCode::OK,
                &json!({
                    "epoch": ch.epoch,
                    "seq": ch.seq,
                    "reset": ch.reset,
                    "flows": ch.flows.iter().map(summary_json).collect::<Vec<_>>(),
                    "removed": ch.removed,
                    // The page reads GET /api/intercept again when the generation moves.
                    "heldCount": ENGINE.intercept.held_count(),
                    "heldGeneration": ENGINE.intercept.generation(),
                    // And GET /api/collections when this one does.
                    "collectionsRevision": ENGINE.collections.revision(),
                    // GET /api/findings and GET /api/rules.
                    "security": crate::web_checks::state_json(),
                    // GET /api/steps.
                    "steps": crate::web_steps::state_json(),
                }),
            )
        }
        ["har"] => {
            let ids: Vec<i64> = query_param(query, "ids")
                .map(|v| v.split(',').filter_map(|s| s.trim().parse().ok()).collect())
                .unwrap_or_default();
            let mut r = respond(StatusCode::OK, "application/json; charset=utf-8", crate::api::export_har(ids));
            r.headers_mut().insert(
                header::CONTENT_DISPOSITION,
                HeaderValue::from_static("attachment; filename=\"httpsapsan.har\""),
            );
            r
        }
        ["postman"] => {
            let ids: Vec<i64> = query_param(query, "ids")
                .map(|v| v.split(',').filter_map(|s| s.trim().parse().ok()).collect())
                .unwrap_or_default();
            let per_endpoint = query_param(query, "perEndpoint") == Some("1");
            let name = query_param(query, "name").map(percent_decode).unwrap_or_default();
            let collection = crate::postman::collection(&ids, per_endpoint, &name);
            let mut r = json_resp(StatusCode::OK, &collection);
            r.headers_mut().insert(
                header::CONTENT_DISPOSITION,
                HeaderValue::from_static("attachment; filename=\"httpsapsan.postman_collection.json\""),
            );
            r
        }
        // Intercept: the state, the rules (changed on the phone only in this version)
        // and the held requests. Polling these makes the page count as watching.
        ["intercept"] => {
            ENGINE.intercept.heartbeat("web");
            json_resp(StatusCode::OK, &intercept_state_json())
        }
        ["intercept", hid] => {
            ENGINE.intercept.heartbeat("web");
            match hid.parse::<i64>().ok().and_then(|h| ENGINE.intercept.held_detail(h)) {
                Some(d) => json_resp(StatusCode::OK, &held_detail_json(&d)),
                None => json_resp(StatusCode::NOT_FOUND, &json!({ "error": "not held" })),
            }
        }
        // Off the threads that serve capture: a long list, rules to compile, files to write.
        ["findings", rest @ ..] => tokio::task::block_in_place(|| crate::web_checks::findings_get(rest)),
        ["rules"] => crate::web_checks::rules_get(),
        ["steps", rest @ ..] => tokio::task::block_in_place(|| crate::web_steps::get(rest)),
        ["mocks"] => json_resp(StatusCode::OK, &mocks_json()),
        ["mocks", "export"] => {
            let mut r = respond(StatusCode::OK, "application/json; charset=utf-8", ENGINE.mocks.export());
            r.headers_mut().insert(
                header::CONTENT_DISPOSITION,
                HeaderValue::from_static("attachment; filename=\"httpsapsan-mocks.json\""),
            );
            r
        }
        ["mocks", "from-flow", id] => match id.parse::<i64>() {
            Err(_) => empty(StatusCode::NOT_FOUND),
            Ok(id) if ENGINE.store.detail(id).is_none() => empty(StatusCode::NOT_FOUND),
            Ok(id) => match ENGINE.mocks.rule_from_flow(id) {
                Ok(r) => json_resp(StatusCode::OK, &json!({ "rule": crate::mock::rule_to_json(&r, true) })),
                Err(e) => json_resp(StatusCode::UNPROCESSABLE_ENTITY, &json!({ "error": e })),
            },
        },
        ["flows", id] => match id.parse::<i64>().ok().and_then(crate::api::get_flow) {
            Some(d) => json_resp(StatusCode::OK, &detail_json(&d)),
            None => empty(StatusCode::NOT_FOUND),
        },
        ["flows", id, "compose"] => match id.parse::<i64>().ok().and_then(crate::api::compose_from) {
            Some(c) => json_resp(StatusCode::OK, &compose_json(&c)),
            None => empty(StatusCode::NOT_FOUND),
        },
        ["flows", id, "curl"] => match id.parse::<i64>().ok().and_then(crate::api::flow_curl) {
            Some(c) => respond(StatusCode::OK, "text/plain; charset=utf-8", c),
            None => empty(StatusCode::NOT_FOUND),
        },
        ["flows", id, "body", side] if *side == "request" || *side == "response" => {
            let decode = query_param(query, "decode") == Some("1");
            match id.parse::<i64>().ok().and_then(|id| crate::api::get_body(id, *side == "response", decode)) {
                Some(b) => {
                    // Always octet-stream: the page reads the bytes and shows them itself.
                    let mut r = respond(StatusCode::OK, "application/octet-stream", b.bytes);
                    let h = r.headers_mut();
                    if let Some(ct) = b.content_type.as_deref().and_then(|c| HeaderValue::from_str(c).ok()) {
                        h.insert("x-body-content-type", ct);
                    }
                    h.insert("x-body-decoded", HeaderValue::from_static(if b.decoded { "1" } else { "0" }));
                    h.insert("x-body-truncated", HeaderValue::from_static(if b.truncated { "1" } else { "0" }));
                    h.insert(header::CONTENT_DISPOSITION, HeaderValue::from_static("attachment"));
                    r
                }
                None => empty(StatusCode::NOT_FOUND),
            }
        }
        _ => empty(StatusCode::NOT_FOUND),
    }
}

/// Sends a request from the phone: a composed one (new, edited or cloned) or a captured one
/// again. Each becomes a new flow tagged "replay"; its id is returned.
async fn api_post(path: String, req: Request<Incoming>) -> Resp {
    let rest = path.trim_start_matches("/api/").to_string();
    let parts: Vec<&str> = rest.split('/').collect();
    // Clearing and deleting change the phone's own list too: there is one store.
    match parts.as_slice() {
        ["clear"] => {
            crate::api::clear_flows();
            return empty(StatusCode::NO_CONTENT);
        }
        ["flows", "delete"] => {
            let body = match Limited::new(req.into_body(), 1 << 20).collect().await {
                Ok(b) => b.to_bytes(),
                Err(_) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
            };
            let ids: Option<Vec<i64>> = serde_json::from_slice::<Value>(&body)
                .ok()
                .and_then(|v| v.get("ids")?.as_array()?.iter().map(|x| x.as_i64()).collect());
            return match ids {
                Some(ids) if !ids.is_empty() => {
                    crate::api::delete_flows(ids);
                    empty(StatusCode::NO_CONTENT)
                }
                _ => json_resp(StatusCode::BAD_REQUEST, &json!({ "error": "bad request" })),
            };
        }
        // Decisions on held requests. CSRF: these change live traffic of the phone, and like
        // every POST here they pass `authorized()` (the session cookie, SameSite=Strict, plus the
        // X-HS-Token header only our page has) and must be JSON. A custom header and a JSON
        // content type make any cross-origin request a preflighted one, which this server never
        // answers with CORS headers, so a request without Origin is acceptable; with an Origin
        // it must be our own (`origin_ok`).
        ["intercept", "release-all"] => {
            let n = ENGINE.intercept.release_all(false, DecidedBy::Web);
            return json_resp(StatusCode::OK, &json!({ "released": n }));
        }
        // The switch, as on the phone's screen: off lets every held request go unchanged. The rules
        // stay the phone's. The phone's app reads the new state when the generation moves.
        ["intercept", "enabled"] => {
            let body = match Limited::new(req.into_body(), MAX_POST_BYTES).collect().await {
                Ok(b) => b.to_bytes(),
                Err(_) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
            };
            let on = serde_json::from_slice::<Value>(&body).ok().and_then(|v| v.get("enabled")?.as_bool());
            let Some(on) = on else {
                return json_resp(StatusCode::BAD_REQUEST, &json!({ "error": "bad request" }));
            };
            ENGINE.intercept.heartbeat("web");
            ENGINE.intercept.set_enabled(on);
            return json_resp(StatusCode::OK, &json!({ "enabled": ENGINE.intercept.enabled() }));
        }
        ["intercept", hid, action] => {
            let (hid, action) = (hid.to_string(), action.to_string());
            return intercept_post(&hid, &action, req).await;
        }
        ["collections", rest @ ..] => return collections_post(rest, req).await,
        ["findings", "mark"] | ["findings", "save"] | ["rules", "switch"] | ["rules", "check"] => {
            let body = match Limited::new(req.into_body(), 1 << 20).collect().await {
                Ok(b) => b.to_bytes(),
                Err(_) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
            };
            let v = serde_json::from_slice::<Value>(&body).unwrap_or_default();
            return tokio::task::block_in_place(|| match parts[1] {
                "mark" => crate::web_checks::mark(&v),
                "save" => crate::web_checks::save(&v),
                "switch" => crate::web_checks::switch(&v),
                _ => crate::web_checks::check(&v),
            });
        }
        ["steps", "delete"] => {
            let body = match Limited::new(req.into_body(), 1 << 20).collect().await {
                Ok(b) => b.to_bytes(),
                Err(_) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
            };
            let v = serde_json::from_slice::<Value>(&body).unwrap_or_default();
            return tokio::task::block_in_place(|| crate::web_steps::delete(&v));
        }
        ["steps", "report"] => {
            // It brings the pictures that were painted over.
            let body = match Limited::new(req.into_body(), MAX_POST_BYTES).collect().await {
                Ok(b) => b.to_bytes(),
                Err(_) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
            };
            return tokio::task::block_in_place(|| crate::web_steps::report(&body));
        }
        ["mocks", "file"] => return mock_upload(req).await,
        ["mocks", "import"] => {
            let replace = query_param(req.uri().query().unwrap_or(""), "mode") == Some("replace");
            let body = match Limited::new(req.into_body(), MAX_POST_BYTES).collect().await {
                Ok(b) => b.to_bytes(),
                Err(_) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
            };
            let Ok(text) = std::str::from_utf8(&body) else {
                return json_resp(StatusCode::BAD_REQUEST, &json!({ "error": "bad request" }));
            };
            return match ENGINE.mocks.import(text, replace) {
                Ok(r) => {
                    let mut v = mocks_json();
                    v["added"] = json!(r.added);
                    v["missingFiles"] = json!(r.missing_files);
                    json_resp(StatusCode::OK, &v)
                }
                Err(e) => json_resp(StatusCode::UNPROCESSABLE_ENTITY, &json!({ "error": e })),
            };
        }
        _ => {}
    }
    // `fromId`: the captured flow a draft was made from, whose app the new flow keeps.
    let (compose, source) = match parts.as_slice() {
        ["send"] => {
            let body = match Limited::new(req.into_body(), MAX_POST_BYTES).collect().await {
                Ok(b) => b.to_bytes(),
                Err(_) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
            };
            let v = serde_json::from_slice::<Value>(&body).ok();
            let source = v.as_ref().and_then(|v| v.get("fromId")?.as_i64());
            // From a collection: its variables and auth are put in first.
            let of = v.as_ref().and_then(|v| v.get("collection")).filter(|c| !c.is_null()).cloned();
            if let (Some(of), Some(v)) = (of, &v) {
                match resolve_from_json(of, v).await {
                    Ok(c) => (c, source),
                    Err(e) => return collection_error(&e),
                }
            } else {
                match v.as_ref().and_then(compose_from_json) {
                    Some(c) => (c, source),
                    None => return json_resp(StatusCode::BAD_REQUEST, &json!({ "error": "bad request" })),
                }
            }
        }
        ["flows", id, "replay"] => {
            let id = id.parse::<i64>().ok();
            match id.and_then(crate::api::compose_from) {
                Some(c) => (c, id),
                None => return empty(StatusCode::NOT_FOUND),
            }
        }
        _ => return empty(StatusCode::NOT_FOUND),
    };
    match crate::replay::send_from(compose, source).await {
        Ok(id) => json_resp(StatusCode::OK, &json!({ "id": id })),
        Err(e) => json_resp(StatusCode::BAD_GATEWAY, &json!({ "error": e.to_string() })),
    }
}

// ---------------------------------------------------------------- mocks

/// `GET /api/mocks`: the switch, the rules with counters and bypass conflicts, and the limits.
fn mocks_json() -> Value {
    let s = ENGINE.mocks.settings();
    let mut bypass: Vec<String> = ENGINE.settings.read().bypass_hosts.clone();
    bypass.extend(ENGINE.auto_bypass.lock().hosts());
    let mut v = crate::mock::settings_to_json(&s, true);
    v["version"] = json!(crate::mock::FORMAT_VERSION);
    v["active"] = json!(ENGINE.mocks.active());
    v["revision"] = json!(ENGINE.mocks.revision());
    v["bypassHosts"] = json!(bypass);
    v["limits"] = json!({
        "maxRules": crate::mock::MAX_RULES,
        "inlineMaxBytes": crate::mock::INLINE_MAX,
        "fileMaxBytes": crate::mock::FILE_MAX,
        "uploadMaxBytes": crate::mock::FILE_MAX,
        "filesTotalMaxBytes": crate::mock::DIR_MAX,
        "findReplaceMaxBytes": crate::mock::EDIT_MAX,
        "maxReplacements": crate::mock::MAX_REPLACEMENTS,
        "delayMaxMs": crate::mock::DELAY_MAX_MS,
        "putMaxBytes": MAX_POST_BYTES,
        "inlineTotalMaxBytes": crate::mock::INLINE_TOTAL_MAX,
    });
    v
}

/// `PUT /api/...`: the mock rules or the user's security rules, replaced as a whole.
async fn api_put(path: String, req: Request<Incoming>) -> Resp {
    if path != "/api/mocks" && path != "/api/rules" {
        return empty(StatusCode::NOT_FOUND);
    }
    let most = if path == "/api/rules" { MAX_RULES_BYTES } else { MAX_POST_BYTES };
    let body = match Limited::new(req.into_body(), most).collect().await {
        Ok(b) => b.to_bytes(),
        Err(_) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
    };
    let Ok(v) = serde_json::from_slice::<Value>(&body) else {
        return json_resp(StatusCode::BAD_REQUEST, &json!({ "error": "bad request" }));
    };
    if path == "/api/rules" {
        return tokio::task::block_in_place(|| crate::web_checks::rules_put(&v));
    }
    let settings = match crate::mock::settings_from_json(&v) {
        Ok(s) => s,
        Err(e) => return json_resp(StatusCode::BAD_REQUEST, &json!({ "error": e })),
    };
    match ENGINE.mocks.set_settings(settings) {
        Ok(_) => json_resp(StatusCode::OK, &mocks_json()),
        Err(e) => json_resp(StatusCode::UNPROCESSABLE_ENTITY, &json!({ "error": e })),
    }
}

/// `POST /api/mocks/file?name=..&mime=..`: an octet-stream body written to a new body file as it
/// arrives (never held in memory whole), at most 100 MB. The file is deleted in an hour unless a
/// rule refers to it by then.
async fn mock_upload(req: Request<Incoming>) -> Resp {
    let query = req.uri().query().unwrap_or("").to_string();
    let name = query_param(&query, "name").map(percent_decode).unwrap_or_else(|| "body".into());
    let mime = query_param(&query, "mime").map(percent_decode);
    let declared = req.headers().get(header::CONTENT_LENGTH).and_then(|v| v.to_str().ok()).and_then(|v| v.parse::<u64>().ok());
    use crate::mock::UploadError as E;
    match ENGINE.mocks.store_upload(req.into_body(), &name, mime, declared).await {
        Ok(f) => json_resp(StatusCode::CREATED, &json!({ "file": crate::mock::file_to_json(&f) })),
        Err(E::TooLarge) => json_resp(StatusCode::PAYLOAD_TOO_LARGE, &json!({ "error": "larger than 100 MB" })),
        Err(E::NoSpace) => json_resp(StatusCode::INSUFFICIENT_STORAGE, &json!({ "error": "body files take 1 GB already" })),
        Err(E::NoStorage) => json_resp(StatusCode::SERVICE_UNAVAILABLE, &json!({ "error": "no storage" })),
        Err(E::Io(e)) => json_resp(StatusCode::INTERNAL_SERVER_ERROR, &json!({ "error": e })),
        Err(E::Body(e)) => json_resp(StatusCode::BAD_REQUEST, &json!({ "error": e })),
    }
}

// ---------------------------------------------------------------- collections

/// Work on a collection reads and writes a whole file, which may be large: off the threads that
/// serve capture.
async fn collections_work<T: Send + 'static>(f: impl FnOnce() -> Result<T, CollectionError> + Send + 'static) -> Result<T, CollectionError> {
    tokio::task::spawn_blocking(f).await.unwrap_or_else(|e| Err(CollectionError::Io(e.to_string())))
}

fn collection_error(e: &CollectionError) -> Resp {
    let status = match e {
        CollectionError::NotFound(_) => StatusCode::NOT_FOUND,
        CollectionError::Invalid(_) => StatusCode::UNPROCESSABLE_ENTITY,
        CollectionError::TooLarge(_) => StatusCode::PAYLOAD_TOO_LARGE,
        CollectionError::Io(_) => StatusCode::INTERNAL_SERVER_ERROR,
    };
    json_resp(status, &json!({ "error": e.to_string() }))
}

fn collection_answer(r: Result<Value, CollectionError>) -> Resp {
    match r {
        Ok(v) => json_resp(StatusCode::OK, &v),
        Err(e) => collection_error(&e),
    }
}

/// The flat list of a collection as the tree the page shows; at most 20 folders deep.
fn nodes_json(nodes: &[CollectionNode]) -> Vec<Value> {
    fn under(parent: Option<&str>, children: &HashMap<Option<&str>, Vec<&CollectionNode>>) -> Vec<Value> {
        children
            .get(&parent)
            .into_iter()
            .flatten()
            .map(|n| {
                if n.folder {
                    json!({ "id": n.id, "name": n.name, "items": under(Some(&n.id), children) })
                } else {
                    json!({ "id": n.id, "name": n.name, "method": n.method, "url": n.url })
                }
            })
            .collect()
    }
    let mut children: HashMap<Option<&str>, Vec<&CollectionNode>> = HashMap::new();
    for n in nodes {
        children.entry(n.parent.as_deref()).or_default().push(n);
    }
    under(None, &children)
}

/// A download named after the collection: plain letters for old browsers, the whole name in UTF-8.
fn download_name(name: &str) -> HeaderValue {
    let plain: String = name.chars().map(|c| if c.is_ascii_alphanumeric() || " ._-".contains(c) { c } else { '_' }).collect();
    let mut full = String::new();
    for b in name.bytes() {
        if b.is_ascii_alphanumeric() || b"._-".contains(&b) {
            full.push(b as char);
        } else {
            full.push_str(&format!("%{b:02X}"));
        }
    }
    const EXT: &str = ".postman_collection.json";
    HeaderValue::from_str(&format!("attachment; filename=\"{plain}{EXT}\"; filename*=UTF-8''{full}{EXT}"))
        .unwrap_or(HeaderValue::from_static("attachment; filename=\"collection.postman_collection.json\""))
}

/// `GET /api/collections...`: the list, one as a file, its variables, one request.
async fn collections_get(path: &str) -> Resp {
    let parts: Vec<String> = path.trim_start_matches("/api/").split('/').skip(1).map(str::to_string).collect();
    let parts: Vec<&str> = parts.iter().map(String::as_str).collect();
    let all = &ENGINE.collections;
    match parts.as_slice() {
        [] => {
            // The revision first: a change in between is then seen as one more change.
            let revision = all.revision();
            let r = collections_work(move || {
                let list = all.list();
                let list: Vec<Value> = list
                    .iter()
                    .map(|c| json!({ "id": c.id, "name": c.name, "count": c.count, "updatedMs": c.updated_ms, "items": nodes_json(&c.nodes) }))
                    .collect();
                Ok(json!({ "revision": revision, "collections": list }))
            });
            collection_answer(r.await)
        }
        [id, kind @ ("export" | "export-empty")] => {
            // "export-empty": without the values of the variables.
            let values = *kind == "export";
            let id = id.to_string();
            let r = collections_work(move || {
                let name = all.list().into_iter().find(|c| c.id == id).map(|c| c.name).unwrap_or_default();
                Ok((all.export(&id, values)?, name))
            });
            match r.await {
                Ok((text, name)) => {
                    let mut r = respond(StatusCode::OK, "application/json; charset=utf-8", text);
                    r.headers_mut().insert(header::CONTENT_DISPOSITION, download_name(&name));
                    r
                }
                Err(e) => collection_error(&e),
            }
        }
        [id, "variables"] => {
            let id = id.to_string();
            let r = collections_work(move || {
                let vars = all.variables(&id)?;
                let vars: Vec<Value> =
                    vars.iter().map(|v| json!({ "key": v.key, "value": v.value, "disabled": v.disabled, "secret": v.secret, "uses": v.uses })).collect();
                Ok(json!({ "variables": vars }))
            });
            collection_answer(r.await)
        }
        [id, "items", item] => {
            let (id, item) = (id.to_string(), item.to_string());
            let r = collections_work(move || {
                let i = all.item(&id, &item)?;
                Ok(json!({
                    "name": i.name,
                    "request": saved_json(&i.request),
                    "auth": i.auth,
                    "authSet": i.auth_set,
                    "authFrom": i.auth_from,
                    "notes": i.notes,
                    "missing": i.missing,
                }))
            });
            collection_answer(r.await)
        }
        _ => empty(StatusCode::NOT_FOUND),
    }
}

/// The page's composer request, with the headers that are turned off.
fn saved_json(r: &SavedRequest) -> Value {
    let headers: Vec<Value> = r
        .headers
        .iter()
        .map(|h| {
            let mut v = json!({ "name": h.name, "value": h.value });
            if h.disabled {
                v["disabled"] = json!(true);
            }
            v
        })
        .collect();
    json!({ "method": r.method, "url": r.url, "headers": headers, "bodyBase64": base64(&r.body), "http1Only": r.http1_only })
}

/// The shape only: the core checks the rest. Unlike in [compose_from_json] the URL may start with
/// a variable.
fn saved_from_json(v: &Value) -> Result<SavedRequest, CollectionError> {
    let bad = || CollectionError::Invalid("The request is not valid".into());
    let headers = match v.get("headers") {
        None | Some(Value::Null) => Vec::new(),
        Some(h) => h
            .as_array()
            .ok_or_else(bad)?
            .iter()
            .map(|h| {
                Some(SavedHeader {
                    name: h.get("name")?.as_str()?.to_string(),
                    value: h.get("value")?.as_str()?.to_string(),
                    disabled: h.get("disabled").and_then(|d| d.as_bool()).unwrap_or(false),
                })
            })
            .collect::<Option<Vec<_>>>()
            .ok_or_else(bad)?,
    };
    let body = match v.get("bodyBase64") {
        None | Some(Value::Null) => Vec::new(),
        Some(b) => b.as_str().and_then(unbase64).ok_or_else(bad)?,
    };
    Ok(SavedRequest {
        method: v.get("method").and_then(|m| m.as_str()).ok_or_else(bad)?.to_string(),
        url: v.get("url").and_then(|u| u.as_str()).ok_or_else(bad)?.to_string(),
        headers,
        body,
        http1_only: v.get("http1Only").and_then(|b| b.as_bool()).unwrap_or(false),
        query_off: None,
    })
}

/// The request of `POST /api/send` with `collection: {id, item?, auth?}`, its variables and auth
/// put in: `auth` counts more than that of the item.
async fn resolve_from_json(of: Value, request: &Value) -> Result<ComposeRequest, CollectionError> {
    let request = saved_from_json(request)?.checked().map_err(CollectionError::Invalid)?.compose();
    collections_work(move || {
        let id = of["id"].as_str().ok_or_else(|| CollectionError::Invalid("The collection has no id".into()))?;
        ENGINE.collections.resolve_with(id, optional_text(&of, "item")?, request, optional_auth(&of)?.as_ref())
    })
    .await
}

fn optional_text<'a>(v: &'a Value, key: &str) -> Result<Option<&'a str>, CollectionError> {
    match &v[key] {
        Value::Null => Ok(None),
        Value::String(s) => Ok(Some(s)),
        _ => Err(CollectionError::Invalid(format!("\"{key}\" must be a text"))),
    }
}

fn optional_auth(v: &Value) -> Result<Option<Value>, CollectionError> {
    v.get("auth").filter(|a| !a.is_null()).map(crate::collections::checked_auth).transpose()
}

fn needed_text<'a>(v: &'a Value, key: &str) -> Result<&'a str, CollectionError> {
    optional_text(v, key)?.ok_or_else(|| CollectionError::Invalid(format!("\"{key}\" is missing")))
}

/// `POST /api/collections...`; `parts` is the path after that.
async fn collections_post(parts: &[&str], req: Request<Incoming>) -> Resp {
    let body = match Limited::new(req.into_body(), MAX_POST_BYTES).collect().await {
        Ok(b) => b.to_bytes(),
        Err(_) => return collection_error(&CollectionError::TooLarge("The request is too large".into())),
    };
    let parts: Vec<String> = parts.iter().map(|p| p.to_string()).collect();
    let r = collections_work(move || {
        let parts: Vec<&str> = parts.iter().map(String::as_str).collect();
        collections_change(&parts, &body)
    });
    match r.await {
        Ok(Some(v)) => json_resp(StatusCode::OK, &v),
        Ok(None) => empty(StatusCode::NOT_FOUND),
        Err(e) => collection_error(&e),
    }
}

/// What a `POST` asks for; None when there is no such route.
fn collections_change(parts: &[&str], body: &[u8]) -> Result<Option<Value>, CollectionError> {
    /// Only the text: anything else in there is not even put in memory.
    #[derive(serde::Deserialize)]
    struct Import {
        json: String,
    }
    let bad = || CollectionError::Invalid("The request is not valid".into());
    let all = &ENGINE.collections;
    if parts == ["import"] {
        let import: Import = serde_json::from_slice(body).map_err(|_| bad())?;
        let c = all.import(&import.json)?;
        return Ok(Some(json!({ "id": c.id, "name": c.name, "count": c.count })));
    }
    let v: Value = if body.iter().all(|b| b.is_ascii_whitespace()) {
        json!({})
    } else {
        serde_json::from_slice(body).ok().filter(Value::is_object).ok_or_else(bad)?
    };
    let done = Ok(Some(json!({})));
    match parts {
        [] => Ok(Some(json!({ "id": all.create(needed_text(&v, "name")?)? }))),
        [id] => {
            all.rename(id, needed_text(&v, "name")?)?;
            done
        }
        [id, "delete"] => {
            all.delete(id)?;
            done
        }
        [id, "variables"] => {
            let vars = v["variables"].as_array().ok_or_else(bad)?;
            let vars = vars
                .iter()
                .map(|v| {
                    Ok(CollectionVariable {
                        key: needed_text(v, "key")?.to_string(),
                        value: optional_text(v, "value")?.unwrap_or("").to_string(),
                        disabled: v["disabled"].as_bool().unwrap_or(false),
                        was: optional_text(v, "was")?.map(str::to_string),
                        ..Default::default()
                    })
                })
                .collect::<Result<Vec<_>, CollectionError>>()?;
            all.set_variables(id, vars)?;
            done
        }
        [id, "folder"] => Ok(Some(json!({ "item": all.add_folder(id, needed_text(&v, "name")?, optional_text(&v, "parent")?)? }))),
        [id, "request"] => {
            let request = saved_from_json(&v["request"])?;
            Ok(Some(json!({ "item": all.add_request_with(id, optional_text(&v, "name")?, optional_text(&v, "parent")?, request, optional_auth(&v)?.as_ref())? })))
        }
        [id, "flows"] => {
            let ids: Vec<i64> = v["ids"].as_array().and_then(|a| a.iter().map(Value::as_i64).collect()).ok_or_else(bad)?;
            let picks: Vec<VariableProposal> = match &v["variables"] {
                Value::Null => Vec::new(),
                p => serde_json::from_value(p.clone()).map_err(|_| bad())?,
            };
            let a = all.add_flows(id, crate::collections::captured(&ids), &picks)?;
            Ok(Some(json!({ "added": a.added, "same": a.same, "withoutBody": a.without_body, "variables": a.variables })))
        }
        [id, "propose"] => {
            let ids: Vec<i64> = v["ids"].as_array().and_then(|a| a.iter().map(Value::as_i64).collect()).ok_or_else(bad)?;
            Ok(Some(json!({ "variables": all.propose(id, crate::collections::captured_in_order(&ids))? })))
        }
        [id, "items", item] => {
            let request = v.get("request").filter(|r| !r.is_null()).map(saved_from_json).transpose()?;
            all.edit_item(id, item, optional_text(&v, "name")?, request)?;
            done
        }
        [id, "items", item, "delete"] => {
            all.delete_item(id, item)?;
            done
        }
        _ => Ok(None),
    }
}

// ---------------------------------------------------------------- intercept

fn rule_json(r: &InterceptRule) -> Value {
    json!({
        "id": r.id,
        "enabled": r.enabled,
        "action": match r.action { RuleAction::Hold => "hold", RuleAction::Skip => "skip" },
        "apps": r.apps,
        "hosts": r.hosts,
        "path": r.path.as_ref().map(|p| json!({
            "kind": match p.kind { PathMatchKind::Prefix => "prefix", PathMatchKind::Glob => "glob" },
            "pattern": p.pattern,
        })),
        "methods": r.methods,
        "httpsOnly": r.https_only,
    })
}

fn app_json(a: &Option<crate::api::model::AppInfo>) -> Value {
    a.as_ref().map(|a| json!({ "uid": a.uid, "package": a.package, "label": a.label })).unwrap_or(Value::Null)
}

fn held_item_json(h: &HeldItem) -> Value {
    json!({
        "hid": h.hid,
        "flowId": h.flow_id,
        "method": h.method,
        "url": h.url,
        "host": h.host,
        "app": app_json(&h.app),
        "createdMs": h.created_ms,
        "deadlineMs": h.deadline_ms,
        "autoAction": auto_action_name(h.auto_action),
        "bodySize": h.body_size,
        "protocol": h.protocol,
    })
}

fn intercept_state_json() -> Value {
    let s = ENGINE.intercept.settings();
    let st = ENGINE.intercept.list();
    json!({
        "enabled": st.enabled,
        "timeoutS": s.timeout_s,
        "autoAction": auto_action_name(s.auto_action),
        "limits": {
            "maxHeld": s.max_held,
            "maxHeldPerAppHost": s.max_held_per_app_host,
            "maxBodyBytes": s.max_body_bytes,
            "maxHeldBytes": s.max_held_bytes,
        },
        "rules": s.rules.iter().map(rule_json).collect::<Vec<_>>(),
        // Rules change on the phone only in this version.
        "rulesReadOnly": true,
        "quicBlocked": ENGINE.block_quic(),
        "capturing": crate::api::is_capturing(),
        "observed": st.observed,
        "phoneObserving": st.phone_observing,
        "webObserving": st.web_observing,
        "generation": st.generation,
        "serverNowMs": st.server_now_ms,
        "heldCount": st.held.len(),
        "held": st.held.iter().map(held_item_json).collect::<Vec<_>>(),
    })
}

/// A held request in the format of the page's composer (`compose_json`), plus the hold.
fn held_detail_json(d: &HeldDetail) -> Value {
    json!({
        "hid": d.hid,
        "flowId": d.flow_id,
        "method": d.method,
        "url": d.url,
        "headers": d.headers.iter().map(|h| json!({ "name": h.name, "value": h.value })).collect::<Vec<_>>(),
        "bodyBase64": base64(&d.body),
        "http1Only": d.http_version != "HTTP/2",
        "httpVersion": d.http_version,
        "contentType": d.content_type,
        "contentEncoding": d.content_encoding,
        "websocket": d.websocket,
        "app": app_json(&d.app),
        "createdMs": d.created_ms,
        "deadlineMs": d.deadline_ms,
        "serverNowMs": d.server_now_ms,
        "autoAction": auto_action_name(d.auto_action),
    })
}

fn hold_json(h: &HoldInfo) -> Value {
    json!({ "hid": h.hid, "deadlineMs": h.deadline_ms, "autoAction": auto_action_name(h.auto_action) })
}

fn trace_json(t: &InterceptTrace) -> Value {
    let headers = |hs: &Vec<Header>| -> Vec<Value> { hs.iter().map(|h| json!({ "name": h.name, "value": h.value })).collect() };
    json!({
        "outcome": outcome_name(t.outcome),
        "decidedBy": t.decided_by.map(decided_by_name),
        "reason": t.reason,
        "repeatOf": t.repeat_of,
        "heldMs": t.held_ms,
        "syntheticStatus": t.synthetic_status,
        "originalRequest": t.original_request.as_ref().map(|r| json!({
            "method": r.method,
            "url": r.url,
            "headers": headers(&r.headers),
            "bodyBase64": base64(&r.body),
        })),
    })
}

/// A long poll: answers at once when the held list changed since `since` (its generation),
/// otherwise when it changes or after 20 s; with the same body as `GET /api/intercept`. The page
/// counts as watching while a poll waits.
async fn intercept_wait(query: &str) -> Resp {
    let since = query_param(query, "since").and_then(|v| v.parse::<u64>().ok());
    let ic = &ENGINE.intercept;
    let _watching = ic.begin_wait();
    let mut rx = ic.subscribe();
    if since.is_some_and(|s| s == *rx.borrow_and_update()) {
        let _ = tokio::time::timeout(INTERCEPT_WAIT, rx.changed()).await;
    }
    json_resp(StatusCode::OK, &intercept_state_json())
}

/// The page's composer draft (`draftPayload`) as an edit. The method and headers are checked by
/// the core (it answers Invalid); here only the shape.
fn edited_from_json(v: &Value) -> Option<EditedRequest> {
    let headers = match v.get("headers") {
        None | Some(Value::Null) => Vec::new(),
        Some(h) => h
            .as_array()?
            .iter()
            .map(|h| Some(Header { name: h.get("name")?.as_str()?.to_string(), value: h.get("value")?.as_str()?.to_string() }))
            .collect::<Option<Vec<_>>>()?,
    };
    let body = match v.get("bodyBase64").and_then(|b| b.as_str()) {
        Some(b) => unbase64(b)?,
        None => Vec::new(),
    };
    Some(EditedRequest {
        method: v.get("method")?.as_str()?.trim().to_string(),
        url: v.get("url")?.as_str()?.trim().to_string(),
        headers,
        body,
    })
}

fn synthetic_from_json(v: &Value) -> Option<Option<SyntheticResponse>> {
    if v.get("status").is_none() && v.get("headers").is_none() && v.get("bodyBase64").is_none() {
        return Some(None);
    }
    let status = match v.get("status") {
        None | Some(Value::Null) => crate::intercept::DEFAULT_SYNTHETIC_STATUS as i32,
        Some(s) => i32::try_from(s.as_i64()?).ok()?,
    };
    let e = edited_from_json(&json!({
        "method": "GET",
        "url": "",
        "headers": v.get("headers").cloned().unwrap_or(Value::Null),
        "bodyBase64": v.get("bodyBase64").cloned().unwrap_or(Value::Null),
    }))?;
    Some(Some(SyntheticResponse { status, headers: e.headers, body: e.body }))
}

fn decide_json(r: &DecideResult) -> Resp {
    let draft = || r.flow_id.and_then(crate::api::compose_from).map(|c| compose_json(&c));
    let mut v = json!({
        "decidedBy": r.decided_by.map(decided_by_name),
        "outcome": r.outcome.map(outcome_name),
        "deadlineMs": r.deadline_ms,
        "flowId": r.flow_id,
    });
    let (status, extra) = match r.status {
        DecideStatus::Ok => (StatusCode::OK, json!({ "ok": true })),
        // The page keeps the draft open with "Send a copy through Compose".
        DecideStatus::AlreadyDecided => (StatusCode::CONFLICT, json!({ "error": "already decided", "draft": draft() })),
        DecideStatus::Gone => (StatusCode::GONE, json!({ "error": "client gone", "draft": draft() })),
        DecideStatus::Invalid => (StatusCode::UNPROCESSABLE_ENTITY, json!({ "error": r.error })),
        DecideStatus::NotFound => (StatusCode::NOT_FOUND, json!({ "error": "not held" })),
    };
    if let (Some(v), Value::Object(extra)) = (v.as_object_mut(), extra) {
        v.extend(extra);
    }
    json_resp(status, &v)
}

/// `POST /api/intercept/{hid}/forward|drop|extend`.
async fn intercept_post(hid: &str, action: &str, req: Request<Incoming>) -> Resp {
    let Ok(hid) = hid.parse::<i64>() else { return empty(StatusCode::NOT_FOUND) };
    if !matches!(action, "forward" | "drop" | "extend") {
        return empty(StatusCode::NOT_FOUND);
    }
    let body = match Limited::new(req.into_body(), MAX_POST_BYTES).collect().await {
        Ok(b) => b.to_bytes(),
        Err(_) => return empty(StatusCode::PAYLOAD_TOO_LARGE),
    };
    let v: Value = if body.iter().all(|b| b.is_ascii_whitespace()) {
        json!({})
    } else {
        match serde_json::from_slice(&body) {
            Ok(v @ Value::Object(_)) => v,
            _ => return json_resp(StatusCode::BAD_REQUEST, &json!({ "error": "bad request" })),
        }
    };
    ENGINE.intercept.heartbeat("web");
    let invalid = || json_resp(StatusCode::UNPROCESSABLE_ENTITY, &json!({ "error": "invalid request" }));
    let decision = match action {
        // `{}`: unchanged; a draft (`draftPayload`): sent as edited.
        "forward" if v.get("method").is_none() => Decision::Forward(None),
        "forward" => match edited_from_json(&v) {
            Some(e) => Decision::Forward(Some(e)),
            None => return invalid(),
        },
        "drop" => match v.get("mode").and_then(|m| m.as_str()).unwrap_or("synthetic") {
            "abort" => Decision::Abort,
            "synthetic" => match synthetic_from_json(&v) {
                Some(s) => Decision::Synthetic(s),
                None => return invalid(),
            },
            _ => return invalid(),
        },
        _ => Decision::Extend(v.get("seconds").and_then(|s| s.as_u64()).unwrap_or(15).min(120) as u32),
    };
    decide_json(&ENGINE.intercept.decide(hid, decision, DecidedBy::Web))
}

fn compose_json(c: &ComposeRequest) -> Value {
    json!({
        "method": c.method,
        "url": c.url,
        "headers": c.headers.iter().map(|h| json!({ "name": h.name, "value": h.value })).collect::<Vec<_>>(),
        "bodyBase64": base64(&c.body),
        "http1Only": c.http1_only,
    })
}

fn compose_from_json(v: &Value) -> Option<ComposeRequest> {
    let method = v.get("method")?.as_str()?.trim().to_ascii_uppercase();
    let mut url = v.get("url")?.as_str()?.trim().to_string();
    if method.is_empty() || !method.bytes().all(|b| b.is_ascii_alphabetic()) {
        return None;
    }
    // The scheme in any case (HTTPS://), sent lowercase.
    let lower = url.to_ascii_lowercase();
    if lower.starts_with("http://") {
        url.replace_range(..7, "http://");
    } else if lower.starts_with("https://") {
        url.replace_range(..8, "https://");
    } else {
        return None;
    }
    let headers = v
        .get("headers")
        .and_then(|h| h.as_array())
        .map(|a| {
            a.iter()
                .filter(|h| h.get("disabled").and_then(|d| d.as_bool()) != Some(true))
                .filter_map(|h| {
                    let name = h.get("name")?.as_str()?.trim().to_string();
                    let value = h.get("value")?.as_str()?.to_string();
                    (!name.is_empty()).then_some(Header { name, value })
                })
                .collect()
        })
        .unwrap_or_default();
    let body = match v.get("bodyBase64").and_then(|b| b.as_str()) {
        Some(b) => unbase64(b)?,
        None => Vec::new(),
    };
    Some(ComposeRequest {
        method,
        url,
        headers,
        body,
        http1_only: v.get("http1Only").and_then(|b| b.as_bool()).unwrap_or(false),
    })
}

/// %XX and + decoding of a query value; invalid escapes stay as they are.
fn percent_decode(s: &str) -> String {
    let b = s.as_bytes();
    let mut out = Vec::with_capacity(b.len());
    let mut i = 0;
    while i < b.len() {
        match b[i] {
            b'+' => out.push(b' '),
            b'%' if i + 2 < b.len() => {
                match u8::from_str_radix(std::str::from_utf8(&b[i + 1..i + 3]).unwrap_or("zz"), 16) {
                    Ok(v) => {
                        out.push(v);
                        i += 2;
                    }
                    Err(_) => out.push(b'%'),
                }
            }
            c => out.push(c),
        }
        i += 1;
    }
    String::from_utf8_lossy(&out).into_owned()
}

pub(crate) fn unbase64(s: &str) -> Option<Vec<u8>> {
    fn val(c: u8) -> Option<u32> {
        Some(match c {
            b'A'..=b'Z' => c - b'A',
            b'a'..=b'z' => c - b'a' + 26,
            b'0'..=b'9' => c - b'0' + 52,
            b'+' | b'-' => 62,
            b'/' | b'_' => 63,
            _ => return None,
        } as u32)
    }
    let clean: Vec<u8> = s.bytes().filter(|c| !c.is_ascii_whitespace() && *c != b'=').collect();
    let mut out = Vec::with_capacity(clean.len() * 3 / 4);
    for chunk in clean.chunks(4) {
        if chunk.len() == 1 {
            return None;
        }
        let mut n = 0u32;
        for (i, c) in chunk.iter().enumerate() {
            n |= val(*c)? << (18 - 6 * i);
        }
        out.push((n >> 16) as u8);
        if chunk.len() > 2 {
            out.push((n >> 8) as u8);
        }
        if chunk.len() > 3 {
            out.push(n as u8);
        }
    }
    Some(out)
}

pub(crate) fn summary_json(s: &FlowSummary) -> Value {
    json!({
        "id": s.id,
        "startedMs": s.started_ms,
        "protocol": s.protocol,
        "scheme": s.scheme,
        "method": s.method,
        "host": s.host,
        "port": s.port,
        "path": s.path,
        "status": s.status,
        "contentType": s.content_type,
        "requestSize": s.request_size,
        "responseSize": s.response_size,
        "durationMs": s.duration_ms,
        "state": s.state,
        "error": s.error,
        "app": s.app.as_ref().map(|a| json!({ "uid": a.uid, "package": a.package, "label": a.label })),
        "pinned": s.pinned,
        "tag": s.tag,
        // Held by intercept now: the page shows it in "Held" with a countdown to deadlineMs.
        "hold": s.hold.as_ref().map(hold_json),
        // Changed by mock rules: the page tags it "Mock" or "Rewritten".
        "mock": s.mock.as_ref().map(mock_mark_json),
        // The worst of its findings: "High", "Medium" or "Low".
        "risk": s.risk,
    })
}

fn detail_json(d: &FlowDetail) -> Value {
    let headers = |hs: &Vec<crate::api::model::Header>| -> Vec<Value> {
        hs.iter().map(|h| json!({ "name": h.name, "value": h.value })).collect()
    };
    json!({
        "summary": summary_json(&d.summary),
        "url": d.url,
        "httpVersion": d.http_version,
        "clientAddr": d.client_addr,
        "serverAddr": d.server_addr,
        "tlsSni": d.tls_sni,
        "tlsAlpn": d.tls_alpn,
        "tlsVersion": d.tls_version,
        "tlsCipher": d.tls_cipher,
        // The steps of the request in ms; null for one that was not there or not seen.
        "timings": d.timings.as_ref().map(|t| json!({
            "dnsMs": t.dns_ms,
            "connectMs": t.connect_ms,
            "tlsMs": t.tls_ms,
            "sendMs": t.send_ms,
            "waitMs": t.wait_ms,
            "receiveMs": t.receive_ms,
            "reused": t.reused,
        })),
        "requestHeaders": headers(&d.request_headers),
        "responseHeaders": headers(&d.response_headers),
        "requestBodyTruncated": d.request_body_truncated,
        "responseBodyTruncated": d.response_body_truncated,
        "responseReason": d.response_reason,
        "wsMessages": d.ws_messages.iter().map(|m| json!({
            "timeMs": m.time_ms,
            "fromClient": m.from_client,
            "kind": m.kind,
            "payloadBase64": base64(&m.payload),
        })).collect::<Vec<_>>(),
        "intercept": d.intercept.as_ref().map(trace_json),
        "mockTrace": d.mock_trace.as_ref().map(mock_trace_json),
    })
}

fn mock_mark_json(m: &crate::api::model::MockMark) -> Value {
    json!({ "requestRule": m.request_rule, "mockRule": m.mock_rule, "responseRule": m.response_rule })
}

fn mock_trace_json(t: &crate::api::model::MockTrace) -> Value {
    let headers = |hs: &Vec<Header>| -> Vec<Value> { hs.iter().map(|h| json!({ "name": h.name, "value": h.value })).collect() };
    json!({
        "mark": mock_mark_json(&t.mark),
        "originalRequest": t.original_request.as_ref().map(|r| json!({
            "method": r.method,
            "url": r.url,
            "headers": headers(&r.headers),
            "bodyBase64": base64(&r.body),
        })),
        "requestBodyChanged": t.request_body_changed,
        "originalStatus": t.original_status,
        "originalResponseHeaders": headers(&t.original_response_headers),
        "responseBodyChanged": t.response_body_changed,
        "delayMs": t.delay_ms,
        "skipped": t.skipped.iter().map(|s| json!({ "ruleId": s.rule_id, "reason": s.reason })).collect::<Vec<_>>(),
    })
}

pub(crate) fn base64(data: &[u8]) -> String {
    const T: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = String::with_capacity(data.len().div_ceil(3) * 4);
    for chunk in data.chunks(3) {
        let b = [chunk[0], *chunk.get(1).unwrap_or(&0), *chunk.get(2).unwrap_or(&0)];
        let n = (b[0] as u32) << 16 | (b[1] as u32) << 8 | b[2] as u32;
        out.push(T[(n >> 18) as usize & 63] as char);
        out.push(T[(n >> 12) as usize & 63] as char);
        out.push(if chunk.len() > 1 { T[(n >> 6) as usize & 63] as char } else { '=' });
        out.push(if chunk.len() > 2 { T[n as usize & 63] as char } else { '=' });
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::{Read, Write};
    use std::net::TcpStream;

    /// The tests that run a server share its global state, so they take turns.
    static SERVER_TESTS: Mutex<()> = parking_lot::const_mutex(());

    fn free_port() -> u16 {
        std::net::TcpListener::bind("127.0.0.1:0").unwrap().local_addr().unwrap().port()
    }

    /// The status of the next response on `s`.
    fn status(s: &mut TcpStream) -> u16 {
        let mut got = Vec::new();
        let mut buf = [0u8; 512];
        while !got.windows(2).any(|w| w == b"\r\n") {
            let n = s.read(&mut buf).expect("a response");
            assert!(n > 0, "closed without a response");
            got.extend_from_slice(&buf[..n]);
        }
        let line = String::from_utf8_lossy(&got);
        line.split(' ').nth(1).and_then(|c| c.parse().ok()).expect("a status line")
    }

    /// A code that is not the one in use now.
    fn wrong_code() -> String {
        if AUTH.lock().code == "000000" { "111111" } else { "000000" }.to_string()
    }

    #[test]
    fn base64_matches_known_values() {
        assert_eq!(base64(b""), "");
        assert_eq!(base64(b"f"), "Zg==");
        assert_eq!(base64(b"fo"), "Zm8=");
        assert_eq!(base64(b"foo"), "Zm9v");
        assert_eq!(base64(b"foobar"), "Zm9vYmFy");
    }

    #[test]
    fn base64_round_trips() {
        for data in [&b""[..], b"f", b"fo", b"foo", b"foob", b"\x00\xff\x10binary\x80"] {
            assert_eq!(unbase64(&base64(data)).as_deref(), Some(data));
        }
        assert_eq!(unbase64("Zg"), Some(b"f".to_vec()));
        assert!(unbase64("Z").is_none());
        assert!(unbase64("Zm9v!").is_none());
    }

    #[test]
    fn compose_json_is_validated() {
        assert!(compose_from_json(&json!({ "method": "GET", "url": "file:///etc/passwd" })).is_none());
        assert!(compose_from_json(&json!({ "method": "G ET", "url": "https://a" })).is_none());
        assert_eq!(compose_from_json(&json!({ "method": "GET", "url": "HTTPS://a/B" })).unwrap().url, "https://a/B");
        let c = compose_from_json(&json!({
            "method": "post", "url": "https://a/b",
            "headers": [{ "name": "x", "value": "1" }, { "name": " ", "value": "2" }],
            "bodyBase64": "aGk=",
        }))
        .unwrap();
        assert_eq!(c.method, "POST");
        assert_eq!(c.headers.len(), 1);
        assert_eq!(c.body, b"hi");
        let off = json!({ "method": "GET", "url": "https://a", "headers": [{ "name": "x", "value": "1", "disabled": true }] });
        assert!(compose_from_json(&off).unwrap().headers.is_empty(), "a header turned off is not sent");
    }

    #[test]
    fn query_values_are_decoded() {
        assert_eq!(percent_decode("My+API%20%D0%A1%D1%96%D0%BB%D1%8C%D0%BF%D0%BE"), "My API Сільпо");
        assert_eq!(percent_decode("100%"), "100%");
        assert_eq!(percent_decode("%zz"), "%zz");
    }

    #[test]
    fn usb_listens_on_localhost_and_wifi_on_the_wifi_address_only() {
        let wifi = Some(WifiNet { ip: Ipv4Addr::new(192, 168, 1, 23), prefix: 24 });
        assert_eq!(listen_ip(false, None), Some(IpAddr::from([127, 0, 0, 1])));
        // USB stays on localhost whatever the Wi-Fi is.
        assert_eq!(listen_ip(false, wifi), Some(IpAddr::from([127, 0, 0, 1])));
        assert_eq!(listen_ip(true, wifi), Some(IpAddr::from([192, 168, 1, 23])));
        // No Wi-Fi: nothing listens, not even 0.0.0.0.
        assert_eq!(listen_ip(true, None), None);
    }

    #[test]
    fn wifi_addresses_are_unicast_ipv4_with_a_subnet() {
        assert_eq!(parse_wifi("192.168.1.23/24"), Some(WifiNet { ip: Ipv4Addr::new(192, 168, 1, 23), prefix: 24 }));
        assert_eq!(parse_wifi(" 10.0.0.5/8\n"), Some(WifiNet { ip: Ipv4Addr::new(10, 0, 0, 5), prefix: 8 }));
        assert_eq!(parse_wifi("10.0.0.5/32"), Some(WifiNet { ip: Ipv4Addr::new(10, 0, 0, 5), prefix: 32 }));
        for bad in [
            "", "0.0.0.0/24", "127.0.0.1/8", "255.255.255.255/32", "224.0.0.1/24", "fe80::1/64", "::1/128", "wlan0",
            "192.168.1/24",
            // No subnet, or one too wide to keep anything out.
            "192.168.1.23", "192.168.1.23/", "192.168.1.23/0", "192.168.1.23/7", "192.168.1.23/33", "192.168.1.23/x",
        ] {
            assert_eq!(parse_wifi(bad), None, "{bad}");
        }
    }

    #[test]
    fn over_wifi_only_its_own_subnet_may_connect() {
        let wifi = parse_wifi("192.168.1.23/24");
        let ok = |s: &str| peer_ok(wifi, s.parse().unwrap());
        // Computers on the same Wi-Fi, and the phone itself.
        assert!(ok("192.168.1.50") && ok("192.168.1.1") && ok("192.168.1.23"));
        // A hotspot guest, Wi-Fi Direct, USB and Bluetooth tethering, mobile data, a VPN, IPv6.
        for other in ["192.168.43.5", "192.168.49.2", "192.168.42.129", "192.168.44.3", "10.64.12.7", "10.0.0.2", "fe80::1"] {
            assert!(!ok(other), "{other}");
        }
        let narrow = parse_wifi("10.1.2.3/30");
        assert!(peer_ok(narrow, "10.1.2.0".parse().unwrap()) && peer_ok(narrow, "10.1.2.2".parse().unwrap()));
        assert!(!peer_ok(narrow, "10.1.2.4".parse().unwrap()));
        let alone = parse_wifi("10.1.2.3/32");
        assert!(peer_ok(alone, "10.1.2.3".parse().unwrap()) && !peer_ok(alone, "10.1.2.2".parse().unwrap()));
        // USB listens on localhost: no filter there.
        assert!(peer_ok(None, "127.0.0.1".parse().unwrap()));
    }

    #[test]
    fn a_lockout_stops_every_guess_until_it_ends() {
        let mut auth = Auth::new();
        let t0 = Instant::now();
        let first = auth.code.clone();
        let wrong = if first == "000000" { "111111" } else { "000000" };
        for left in (1..ATTEMPTS_PER_CODE).rev() {
            assert_eq!(attempt(&mut auth, None, wrong, t0), Attempt::Wrong { attempts_left: left, rotated: false });
        }
        assert_eq!(attempt(&mut auth, None, wrong, t0), Attempt::Wrong { attempts_left: ATTEMPTS_PER_CODE, rotated: true });
        assert_eq!(auth.failed_total, ATTEMPTS_PER_CODE);
        // Locked: not even the new code is looked at, and nothing is counted.
        let code = auth.code.clone();
        assert_eq!(attempt(&mut auth, None, &code, t0 + Duration::from_secs(29)), Attempt::Locked(2));
        assert_eq!(attempt(&mut auth, None, wrong, t0 + Duration::from_secs(29)), Attempt::Locked(2));
        assert_eq!((auth.failed_total, auth.attempts_left), (ATTEMPTS_PER_CODE, ATTEMPTS_PER_CODE));
        assert!(auth.sessions.is_empty());
        // Once it is over the new code works.
        assert!(matches!(attempt(&mut auth, None, &code, t0 + Duration::from_secs(30)), Attempt::Ok { .. }));
        assert_eq!(auth.sessions.len(), 1);
    }

    /// Logins sent before a lockout whose bodies arrive during it: the five wrong codes lock
    /// logins, and from then on no code is compared, the right one included.
    #[test]
    fn held_back_logins_get_no_guess_during_a_lockout() {
        let _serial = SERVER_TESTS.lock();
        let port = free_port();
        start(port, false, true).unwrap();
        let body_len = r#"{"code":"000000"}"#.len();
        let mut held: Vec<TcpStream> = (0..12)
            .map(|_| {
                let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
                s.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
                write!(
                    s,
                    "POST /api/login HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nContent-Type: application/json\r\nContent-Length: {body_len}\r\n\r\n"
                )
                .unwrap();
                s
            })
            .collect();
        // Every request gets past the early lock check and waits for its body.
        std::thread::sleep(Duration::from_millis(300));
        let last = held.pop().unwrap();
        let statuses: Vec<u16> = held
            .iter_mut()
            .map(|s| {
                write!(s, r#"{{"code":"{}"}}"#, wrong_code()).unwrap();
                status(s)
            })
            .collect();
        assert_eq!(statuses[..5], [401; 5]);
        assert!(statuses[5..].iter().all(|s| *s == 429), "{statuses:?}");
        // The code in use now (it changed with the lockout) gets no session either.
        let mut last = last;
        let code = AUTH.lock().code.clone();
        write!(last, r#"{{"code":"{code}"}}"#).unwrap();
        assert_eq!(status(&mut last), 429);
        let d = info().unwrap();
        assert_eq!((d.sessions, d.failed_logins), (0, 5));
        stop();
    }

    #[test]
    fn connections_past_the_limit_are_closed() {
        let _serial = SERVER_TESTS.lock();
        let port = free_port();
        start(port, false, true).unwrap();
        // Connections of the tests before may take a moment to give their places back.
        std::thread::sleep(Duration::from_millis(200));
        let held: Vec<TcpStream> = (0..MAX_CONNECTIONS).map(|_| TcpStream::connect(("127.0.0.1", port)).unwrap()).collect();
        std::thread::sleep(Duration::from_millis(300));
        let mut extra = TcpStream::connect(("127.0.0.1", port)).unwrap();
        extra.set_read_timeout(Some(Duration::from_secs(3))).unwrap();
        let mut b = [0u8; 1];
        match extra.read(&mut b) {
            Ok(0) => {}
            Err(e) if e.kind() == std::io::ErrorKind::ConnectionReset => {}
            other => panic!("the connection past the limit stayed open: {other:?}"),
        }
        // A place comes free once a connection ends.
        drop(held);
        std::thread::sleep(Duration::from_millis(300));
        let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
        s.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
        write!(s, "GET /favicon.png HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\n\r\n").unwrap();
        assert_eq!(status(&mut s), 200);
        stop();
    }

    #[test]
    fn the_page_opens_in_the_look_of_the_phone() {
        assert_eq!(INDEX_HTML.matches(HTML_TAG).count(), 1);
        for l in LOOKS {
            set_look(l);
            // A name that is none of them changes nothing.
            set_look("\"><script>");
            assert_eq!(look(), Some(l));
            let page = index_html();
            assert!(page.contains(&format!("<html lang=\"en\" data-theme=\"{l}\" data-phone=\"{l}\">")));
            assert!(!page.contains(HTML_TAG));
        }
    }

    #[test]
    fn auto_off_is_due_after_an_hour_unused() {
        let hour = IDLE_LIMIT.as_millis() as u64;
        let start = 5_000_000;
        assert_eq!(idle_wait(true, start, start, IDLE_LIMIT), Some(IDLE_LIMIT));
        assert_eq!(idle_wait(true, start, start + hour - 1000, IDLE_LIMIT), Some(Duration::from_secs(1)));
        assert_eq!(idle_wait(true, start, start + hour, IDLE_LIMIT), None);
        assert_eq!(idle_wait(true, start, start + 3 * hour, IDLE_LIMIT), None);
        // A request a minute ago puts it off by an hour from then.
        let used = start + 2 * hour;
        assert_eq!(idle_wait(true, used, used + 60_000, IDLE_LIMIT), Some(IDLE_LIMIT - Duration::from_secs(60)));
        // Without auto-off it is never due, however long nobody used it.
        assert_eq!(idle_wait(false, start, start + 10 * hour, IDLE_LIMIT), Some(IDLE_CHECK));
        // A clock that went back counts as just used.
        assert_eq!(idle_wait(true, start, start - 1000, IDLE_LIMIT), Some(IDLE_LIMIT));
    }

    #[test]
    fn status_line_never_carries_the_code() {
        let mut d = DesktopInfo {
            generation: 3,
            port: 8899,
            lan: true,
            address: Some("192.168.1.23".into()),
            fingerprint: None,
            waiting_wifi: false,
            error: None,
            auto_off: true,
            code: "123456".into(),
            failed_logins: 0,
            sessions: 1,
        };
        assert_eq!(status_of(&d), "3\twifi\t8899\t192.168.1.23\tlistening");
        d.address = None;
        d.waiting_wifi = true;
        assert_eq!(status_of(&d), "3\twifi\t8899\t\twaiting");
        d.waiting_wifi = false;
        d.error = Some("cannot listen".into());
        assert_eq!(status_of(&d), "3\twifi\t8899\t\terror");
        d.lan = false;
        d.error = None;
        d.address = Some("127.0.0.1".into());
        assert_eq!(status_of(&d), "3\tusb\t8899\t127.0.0.1\tlistening");
        assert!(!status_of(&d).contains("123456"));
    }

    /// The whole life of a Wi-Fi server, on loopback only (127.0.0.1 stands in for the Wi-Fi
    /// address, a free port for 8899). The only test that touches the server's global state.
    #[test]
    fn wifi_server_follows_the_address_and_keeps_code_and_sessions() {
        let _serial = SERVER_TESTS.lock();
        let port = free_port();
        // 127.0.0.1 is no Wi-Fi address parse_wifi would take, but the server does not mind.
        let lo = WifiNet { ip: Ipv4Addr::LOCALHOST, prefix: 8 };
        set_wifi(None);
        let d = start(port, true, true).unwrap();
        assert!(d.waiting_wifi && d.address.is_none() && d.error.is_none());
        let gen = d.generation as u64;
        AUTH.lock().sessions.insert("s".into(), "t".into());

        set_wifi(Some(lo));
        let up = info().unwrap();
        assert_eq!(up.address.as_deref(), Some("127.0.0.1"));
        assert!(!up.waiting_wifi);
        assert_eq!((up.generation, up.code.as_str(), up.sessions), (d.generation, d.code.as_str(), 1));
        assert!(TcpStream::connect(("127.0.0.1", port)).is_ok());
        // The same address again changes nothing.
        set_wifi(Some(lo));
        assert_eq!(info().unwrap(), up);

        // Wi-Fi gone: waiting, still the same code and session.
        set_wifi(None);
        let waiting = info().unwrap();
        assert!(waiting.waiting_wifi && waiting.address.is_none());
        assert_eq!((waiting.code.as_str(), waiting.sessions), (d.code.as_str(), 1));

        // Another app took the port meanwhile: the Wi-Fi comes back, the server cannot listen.
        let blocker = (0..40)
            .find_map(|_| {
                std::net::TcpListener::bind(("127.0.0.1", port))
                    .map_err(|_| std::thread::sleep(Duration::from_millis(25)))
                    .ok()
            })
            .expect("the old listener lets the port go");
        set_wifi(Some(lo));
        let failed = info().unwrap();
        assert!(failed.error.is_some() && failed.address.is_none() && !failed.waiting_wifi);
        assert!(status_line().ends_with("\terror"));
        // The port is free again: the same Wi-Fi reported once more is tried again.
        drop(blocker);
        set_wifi(Some(lo));
        let back = info().unwrap();
        assert_eq!(back.address.as_deref(), Some("127.0.0.1"));
        assert!(back.error.is_none() && !back.waiting_wifi);
        assert_eq!((back.code.as_str(), back.sessions), (d.code.as_str(), 1));
        set_wifi(None);

        // Auto-off: not due yet; then nobody used it for an hour.
        assert!(!idle_off(gen));
        LAST_USED.store(clock_ms().saturating_sub(IDLE_LIMIT.as_millis() as u64 + 1), Ordering::Relaxed);
        assert!(set_auto_off(false).is_some());
        assert!(!idle_off(gen), "auto-off is off");
        // Turning it on starts the hour again.
        assert!(set_auto_off(true).is_some());
        assert!(!idle_off(gen));
        LAST_USED.store(clock_ms().saturating_sub(IDLE_LIMIT.as_millis() as u64 + 1), Ordering::Relaxed);
        assert!(!idle_off(gen + 1), "another server");
        assert!(idle_off(gen));
        assert!(info().is_none());
        assert!(AUTH.lock().sessions.is_empty());

        // A stop meant for an older server leaves the new one alone.
        let usb = start(port, false, false).unwrap();
        assert_eq!(usb.address.as_deref(), Some("127.0.0.1"));
        assert!(usb.generation as u64 > gen);
        assert_eq!(stop_if(Some(gen)), None);
        assert!(info().is_some());
        // USB ignores Wi-Fi changes.
        set_wifi(None);
        assert_eq!(info().unwrap().address.as_deref(), Some("127.0.0.1"));
        assert_eq!(stop_if(None), Some(usb.generation as u64));
        assert!(info().is_none() && status_line().is_empty());
    }

    /// Takes any certificate and keeps it, as a browser does once its warning was accepted.
    #[derive(Debug)]
    struct KeepCert(Mutex<Option<Vec<u8>>>);

    impl rustls::client::danger::ServerCertVerifier for KeepCert {
        fn verify_server_cert(
            &self,
            cert: &rustls::pki_types::CertificateDer<'_>,
            _: &[rustls::pki_types::CertificateDer<'_>],
            _: &rustls::pki_types::ServerName<'_>,
            _: &[u8],
            _: rustls::pki_types::UnixTime,
        ) -> Result<rustls::client::danger::ServerCertVerified, rustls::Error> {
            *self.0.lock() = Some(cert.to_vec());
            Ok(rustls::client::danger::ServerCertVerified::assertion())
        }
        fn verify_tls12_signature(
            &self,
            m: &[u8],
            c: &rustls::pki_types::CertificateDer<'_>,
            d: &rustls::DigitallySignedStruct,
        ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
            rustls::crypto::verify_tls12_signature(m, c, d, &rustls::crypto::ring::default_provider().signature_verification_algorithms)
        }
        fn verify_tls13_signature(
            &self,
            m: &[u8],
            c: &rustls::pki_types::CertificateDer<'_>,
            d: &rustls::DigitallySignedStruct,
        ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
            rustls::crypto::verify_tls13_signature(m, c, d, &rustls::crypto::ring::default_provider().signature_verification_algorithms)
        }
        fn supported_verify_schemes(&self) -> Vec<rustls::SignatureScheme> {
            rustls::crypto::ring::default_provider().signature_verification_algorithms.supported_schemes()
        }
    }

    /// `raw` sent over TLS: the whole answer in lowercase, and the certificate it came with.
    fn over_tls(port: u16, raw: &str) -> (String, Vec<u8>) {
        let keep = Arc::new(KeepCert(Mutex::new(None)));
        let config = rustls::ClientConfig::builder_with_provider(Arc::new(rustls::crypto::ring::default_provider()))
            .with_safe_default_protocol_versions()
            .unwrap()
            .dangerous()
            .with_custom_certificate_verifier(keep.clone())
            .with_no_client_auth();
        let name = rustls::pki_types::ServerName::from(IpAddr::V4(Ipv4Addr::LOCALHOST));
        let tcp = TcpStream::connect(("127.0.0.1", port)).unwrap();
        tcp.set_read_timeout(Some(Duration::from_secs(10))).unwrap();
        let mut s = rustls::StreamOwned::new(rustls::ClientConnection::new(Arc::new(config), name).unwrap(), tcp);
        s.write_all(raw.as_bytes()).unwrap();
        let mut got = Vec::new();
        let _ = s.read_to_end(&mut got);
        let cert = keep.0.lock().clone().expect("a certificate");
        (String::from_utf8_lossy(&got).to_ascii_lowercase(), cert)
    }

    #[test]
    fn over_wifi_the_page_is_https_only() {
        let _serial = SERVER_TESTS.lock();
        let port = free_port();
        set_wifi(Some(WifiNet { ip: Ipv4Addr::LOCALHOST, prefix: 8 }));
        let d = start(port, true, true).unwrap();
        let login = |origin: &str| {
            let body = format!(r#"{{"code":"{}"}}"#, d.code);
            format!(
                "POST /api/login HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nOrigin: {origin}\r\nConnection: close\r\nContent-Length: {}\r\n\r\n{body}",
                body.len()
            )
        };

        let (page, cert) = over_tls(port, &format!("GET / HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nConnection: close\r\n\r\n"));
        assert!(page.starts_with("http/1.1 200"), "{page}");
        let sha: String = ring::digest::digest(&ring::digest::SHA256, &cert).as_ref().iter().map(|b| format!("{b:02x}")).collect();
        assert_eq!(d.fingerprint.as_deref(), Some(sha.as_str()), "the phone shows the certificate the browser gets");

        let (foreign, _) = over_tls(port, &login(&format!("http://127.0.0.1:{port}")));
        assert!(foreign.starts_with("http/1.1 403"), "{foreign}");
        let (signed_in, _) = over_tls(port, &login(&format!("https://127.0.0.1:{port}")));
        assert!(signed_in.starts_with("http/1.1 200"), "{signed_in}");
        assert!(signed_in.contains("; secure"), "the cookie stays off plain HTTP");

        // Plain HTTP: the way to HTTPS for the page, nothing for the rest.
        let (status, head, _) = call(port, "GET", "/?a=1", None, "");
        assert_eq!(status, 307);
        assert!(head.contains(&format!("location: https://127.0.0.1:{port}/?a=1")), "{head}");
        assert_eq!(call(port, "POST", "/api/login", None, &format!(r#"{{"code":"{}"}}"#, d.code)).0, 403);
        let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
        write!(s, "GET / HTTP/1.1\r\nHost: evil.example\r\n\r\n").unwrap();
        assert_eq!(super::tests::status(&mut s), 403);

        // Over USB nothing changes: plain HTTP, no certificate.
        assert_eq!(start(port, false, true).unwrap().fingerprint, None);
        assert_eq!(call(port, "GET", "/", None, "").0, 200);
        stop();
        set_wifi(None);
    }

    /// One request on its own connection: status, headers (lowercase names) and body.
    fn call(port: u16, method: &str, path: &str, auth: Option<(&str, &str)>, body: &str) -> (u16, String, Value) {
        let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
        s.set_read_timeout(Some(Duration::from_secs(10))).unwrap();
        let mut head = format!("{method} {path} HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nConnection: close\r\n");
        if let Some((cookie, token)) = auth {
            head.push_str(&format!("Cookie: {SESSION_COOKIE}={cookie}\r\nX-HS-Token: {token}\r\n"));
        }
        if method == "POST" {
            head.push_str(&format!("Content-Type: application/json\r\nContent-Length: {}\r\n", body.len()));
        }
        write!(s, "{head}\r\n{body}").unwrap();
        let mut raw = Vec::new();
        let _ = s.read_to_end(&mut raw);
        let text = String::from_utf8_lossy(&raw).into_owned();
        let (head, body) = text.split_once("\r\n\r\n").unwrap_or((&text, ""));
        let status = head.split(' ').nth(1).and_then(|c| c.parse().ok()).unwrap_or(0);
        (status, head.to_ascii_lowercase(), serde_json::from_str(body).unwrap_or(Value::Null))
    }

    fn login(port: u16) -> (String, String) {
        let code = AUTH.lock().code.clone();
        let (status, head, body) = call(port, "POST", "/api/login", None, &format!(r#"{{"code":"{code}"}}"#));
        assert_eq!(status, 200);
        let cookie = head.split(&format!("{SESSION_COOKIE}=")).nth(1).unwrap().split(';').next().unwrap().to_string();
        (cookie, body["token"].as_str().unwrap().to_string())
    }

    /// Tabs share the cookie, and each has a token of its own: the second one gets the session of
    /// the first, not one in its place.
    #[test]
    fn a_second_tab_does_not_sign_the_first_out() {
        let _serial = SERVER_TESTS.lock();
        let port = free_port();
        start(port, false, true).unwrap();
        let (cookie, token) = login(port);
        let again = |cookie: &str, code: &str| {
            let (status, head, body) = call(port, "POST", "/api/login", Some((cookie, "")), &format!(r#"{{"code":"{code}"}}"#));
            let set = head.split(&format!("{SESSION_COOKIE}=")).nth(1).map(|s| s.split(';').next().unwrap().to_string());
            (status, set, body["token"].as_str().map(str::to_string))
        };
        let code = AUTH.lock().code.clone();
        assert_eq!(again(&cookie, &code), (200, Some(cookie.clone()), Some(token.clone())));
        assert_eq!(call(port, "GET", "/api/status", Some((&cookie, &token)), "").0, 200);
        assert_eq!(info().unwrap().sessions, 1);
        // The session alone opens nothing: without the code there is no token, and it is counted.
        assert_eq!(again(&cookie, &wrong_code()), (401, None, None));
        assert_eq!(AUTH.lock().attempts_left, ATTEMPTS_PER_CODE - 1);
        // One that is not here, or no longer, is never taken over.
        let (status, set, new) = again("0123", &code);
        assert!(status == 200 && set.as_deref() != Some("0123") && set.as_ref() != Some(&cookie) && new.as_ref() != Some(&token));
        assert_eq!(call(port, "POST", "/api/logout", Some((&cookie, &token)), "{}").0, 204);
        let (_, set, new) = again(&cookie, &code);
        assert!(set.as_ref() != Some(&cookie) && new.as_ref() != Some(&token));
        stop();
    }

    #[test]
    fn intercept_routes_need_a_session_and_answer_by_the_spec() {
        let _intercept = crate::intercept::TEST_SERIAL.blocking_lock();
        let _serial = SERVER_TESTS.lock();
        ENGINE.intercept.reset_for_tests();
        let port = free_port();
        start(port, false, true).unwrap();
        assert_eq!(call(port, "GET", "/api/intercept", None, "").0, 401);
        assert_eq!(call(port, "POST", "/api/intercept/release-all", None, "{}").0, 401);
        let (cookie, token) = login(port);
        let auth = Some((cookie.as_str(), token.as_str()));

        let (status, _, v) = call(port, "GET", "/api/intercept", auth, "");
        assert_eq!(status, 200);
        assert_eq!((v["enabled"].as_bool(), v["timeoutS"].as_u64(), v["autoAction"].as_str()), (Some(false), Some(8), Some("forward")));
        assert_eq!(v["rulesReadOnly"], Value::Bool(true));
        assert_eq!(v["limits"]["maxHeld"], 10);
        assert!(v["serverNowMs"].as_i64().unwrap() > 0 && v["held"].as_array().unwrap().is_empty());
        // Polling counts the page as watching.
        assert!(ENGINE.intercept.web_observing());

        // The long poll answers at once when the generation moved, and wakes up on a change.
        let gen = v["generation"].as_u64().unwrap();
        // A hidden tab keeps the long poll: it does not keep auto-off away.
        let unused_since = clock_ms().saturating_sub(10 * 60 * 1000);
        LAST_USED.store(unused_since, Ordering::Relaxed);
        let (status, _, v) = call(port, "GET", &format!("/api/intercept/wait?since={}", gen + 100), auth, "");
        assert_eq!((status, v["generation"].as_u64()), (200, Some(gen)));
        assert_eq!(LAST_USED.load(Ordering::Relaxed), unused_since, "the long poll is not a use");
        touch();
        let waiter = {
            let (cookie, token) = (cookie.clone(), token.clone());
            std::thread::spawn(move || call(port, "GET", &format!("/api/intercept/wait?since={gen}"), Some((&cookie, &token)), ""))
        };
        std::thread::sleep(Duration::from_millis(300));
        assert!(ENGINE.intercept.web_observing() && ENGINE.intercept.observed());
        let t0 = Instant::now();
        let mut s = ENGINE.intercept.settings();
        s.rules = vec![InterceptRule {
            id: 7,
            enabled: true,
            action: RuleAction::Hold,
            apps: vec![],
            hosts: vec!["api.example.com".into()],
            path: None,
            methods: vec!["POST".into()],
            https_only: true,
        }];
        ENGINE.intercept.set_settings(s);
        let (status, _, v) = waiter.join().unwrap();
        assert!(t0.elapsed() < Duration::from_secs(5));
        assert_eq!(status, 200);
        assert!(v["generation"].as_u64().unwrap() > gen);
        assert_eq!(v["rules"][0]["hosts"][0], "api.example.com");
        assert_eq!((v["rules"][0]["action"].as_str(), v["rules"][0]["httpsOnly"].as_bool()), (Some("hold"), Some(true)));

        // Unknown holds, bad bodies, wrong methods.
        assert_eq!(call(port, "GET", "/api/intercept/12345", auth, "").0, 404);
        assert_eq!(call(port, "POST", "/api/intercept/12345/forward", auth, "{}").0, 404);
        assert_eq!(call(port, "POST", "/api/intercept/12345/drop", auth, r#"{"mode":"explode"}"#).0, 422);
        assert_eq!(call(port, "POST", "/api/intercept/12345/forward", auth, r#"{"method":"GET","url":"x","bodyBase64":"!!"}"#).0, 422);
        assert_eq!(call(port, "POST", "/api/intercept/12345/forward", auth, "[1]").0, 400);
        assert_eq!(call(port, "POST", "/api/intercept/12345/nope", auth, "{}").0, 404);
        let (status, _, v) = call(port, "POST", "/api/intercept/release-all", auth, "");
        assert_eq!((status, v["released"].as_u64()), (200, Some(0)));

        // The switch: a session, our own page and a real boolean; the rules stay as they were.
        assert_eq!(call(port, "POST", "/api/intercept/enabled", None, r#"{"enabled":true}"#).0, 401);
        assert_eq!(call_raw(port, "POST", "/api/intercept/enabled", auth, "text/plain", br#"{"enabled":true}"#).0, 403);
        for bad in ["", "{}", "[true]", r#"{"enabled":1}"#, r#"{"enabled":"true"}"#] {
            assert_eq!(call(port, "POST", "/api/intercept/enabled", auth, bad).0, 400, "{bad}");
        }
        assert!(!ENGINE.intercept.enabled());
        for on in [true, false] {
            let before = ENGINE.intercept.generation();
            let (status, _, v) = call(port, "POST", "/api/intercept/enabled", auth, &format!(r#"{{"enabled":{on}}}"#));
            assert_eq!((status, v["enabled"].as_bool()), (200, Some(on)));
            assert_eq!(ENGINE.intercept.enabled(), on);
            assert!(ENGINE.intercept.generation() > before, "the phone and the other pages hear of it");
            assert_eq!(ENGINE.intercept.settings().rules.len(), 1);
        }
        let (status, _, v) = call(port, "GET", "/api/changes?since=0", auth, "");
        assert_eq!(status, 200);
        assert!(v["heldCount"].is_u64() && v["heldGeneration"].is_u64());
        stop();
        ENGINE.intercept.reset_for_tests();
    }

    /// A request with any method and content type.
    fn call_raw(port: u16, method: &str, path: &str, auth: Option<(&str, &str)>, content_type: &str, body: &[u8]) -> (u16, String, Value) {
        let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
        s.set_read_timeout(Some(Duration::from_secs(10))).unwrap();
        let mut head = format!("{method} {path} HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nConnection: close\r\n");
        if let Some((cookie, token)) = auth {
            head.push_str(&format!("Cookie: {SESSION_COOKIE}={cookie}\r\nX-HS-Token: {token}\r\n"));
        }
        head.push_str(&format!("Content-Type: {content_type}\r\nContent-Length: {}\r\n\r\n", body.len()));
        s.write_all(head.as_bytes()).unwrap();
        s.write_all(body).unwrap();
        let mut raw = Vec::new();
        let _ = s.read_to_end(&mut raw);
        let text = String::from_utf8_lossy(&raw).into_owned();
        let (head, body) = text.split_once("\r\n\r\n").unwrap_or((&text, ""));
        let status = head.split(' ').nth(1).and_then(|c| c.parse().ok()).unwrap_or(0);
        (status, head.to_ascii_lowercase(), serde_json::from_str(body).unwrap_or(Value::Null))
    }

    #[test]
    fn mock_routes_need_a_session_and_answer_by_the_spec() {
        let _intercept = crate::intercept::TEST_SERIAL.blocking_lock();
        let _serial = SERVER_TESTS.lock();
        ENGINE.mocks.reset_for_tests();
        let port = free_port();
        start(port, false, true).unwrap();
        let json = "application/json";
        assert_eq!(call(port, "GET", "/api/mocks", None, "").0, 401);
        assert_eq!(call_raw(port, "PUT", "/api/mocks", None, json, b"{}").0, 401);
        assert_eq!(call_raw(port, "POST", "/api/mocks/file", None, "application/octet-stream", b"x").0, 401);
        let (cookie, token) = login(port);
        let auth = Some((cookie.as_str(), token.as_str()));

        let (status, _, v) = call(port, "GET", "/api/mocks", auth, "");
        assert_eq!(status, 200);
        assert_eq!((v["enabled"].as_bool(), v["active"].as_bool()), (Some(true), Some(false)));
        assert_eq!(v["limits"]["fileMaxBytes"], 100 * 1024 * 1024);
        assert!(v["rules"].as_array().unwrap().is_empty() && v["bypassHosts"].is_array());

        // Upload: octet-stream only, written to a file; JSON is refused there, and elsewhere
        // octet-stream is.
        assert_eq!(call_raw(port, "POST", "/api/mocks/file?name=a.json", auth, json, b"{}").0, 403);
        assert_eq!(call_raw(port, "PUT", "/api/mocks", auth, "text/plain", b"{}").0, 403);
        let (status, _, v) = call_raw(port, "POST", "/api/mocks/file?name=data%20file.json", auth, "application/octet-stream", br#"{"a":1}"#);
        assert_eq!(status, 201);
        let file = v["file"].clone();
        assert_eq!((file["name"].as_str(), file["mime"].as_str(), file["size"].as_i64()), (Some("data file.json"), Some("application/json"), Some(7)));

        // Full replacement, checked: an error names the rule and changes nothing.
        let bad = json!({ "enabled": true, "rules": [{ "id": 3, "action": "mock", "status": 99 }] });
        let (status, _, v) = call_raw(port, "PUT", "/api/mocks", auth, json, bad.to_string().as_bytes());
        assert_eq!(status, 422);
        assert!(v["error"].as_str().unwrap().starts_with("Rule 3:"));
        assert_eq!(call_raw(port, "PUT", "/api/mocks", auth, json, br#"{"rules":[{"action":"nope"}]}"#).0, 400);
        assert_eq!(call_raw(port, "PUT", "/api/mocks", auth, json, b"[1]").0, 400);
        let traversal = json!({ "rules": [{ "id": 1, "action": "mock", "body": { "kind": "file", "file": { "id": "../mocks.json" } } }] });
        assert_eq!(call_raw(port, "PUT", "/api/mocks", auth, json, traversal.to_string().as_bytes()).0, 422);
        let good = json!({ "enabled": true, "rules": [
            { "id": 1, "action": "mock", "hosts": ["api.example.com"], "status": 200,
              "headers": [{ "name": "x-a", "value": "1" }], "body": { "kind": "file", "file": file } },
            { "id": 2, "action": "rewriteResponse", "hosts": ["api.example.com"], "headerOps": [{ "op": "remove", "name": "server" }],
              "body": { "kind": "findReplace", "replacements": [{ "find": "a", "replace": "b" }] } },
        ]});
        let (status, _, v) = call_raw(port, "PUT", "/api/mocks", auth, json, good.to_string().as_bytes());
        assert_eq!(status, 200);
        assert_eq!(v["active"], Value::Bool(true));
        assert_eq!(v["rules"][0]["body"]["file"]["size"], 7);
        assert_eq!((v["rules"][0]["hits"].as_i64(), v["rules"][1]["action"].as_str()), (Some(0), Some("rewriteResponse")));
        assert!(v["rules"][0]["bypassConflicts"].as_array().unwrap().is_empty());
        let (status, _, v) = call(port, "GET", "/api/status", auth, "");
        assert_eq!((status, v["mocksActive"].as_bool()), (200, Some(true)));

        // Export as a download; import appends with new ids.
        let (status, head, v) = call(port, "GET", "/api/mocks/export", auth, "");
        assert_eq!(status, 200);
        assert!(head.contains("attachment"));
        assert_eq!(v["format"], "httpsapsan-mocks");
        let (status, _, v) = call(port, "POST", "/api/mocks/import?mode=append", auth, &v.to_string());
        assert_eq!(status, 200);
        assert_eq!((v["added"].as_u64(), v["rules"].as_array().unwrap().len()), (Some(2), 4));
        assert!(v["missingFiles"].as_array().unwrap().is_empty(), "the file is here");

        // A mock from a flow that does not exist.
        assert_eq!(call(port, "GET", "/api/mocks/from-flow/987654321", auth, "").0, 404);
        assert_eq!(call(port, "GET", "/api/mocks/from-flow/x", auth, "").0, 404);
        stop();
        ENGINE.mocks.reset_for_tests();
    }

    #[test]
    fn collection_routes_need_a_session_and_answer_by_the_spec() {
        let _serial = SERVER_TESTS.lock();
        let dir = std::env::temp_dir().join(format!("netsieve-web-collections-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        ENGINE.collections.load(&dir);
        let port = free_port();
        start(port, false, true).unwrap();
        let json = "application/json";
        assert_eq!(call(port, "GET", "/api/collections", None, "").0, 401);
        for path in ["", "/import", "/x", "/x/delete", "/x/flows", "/x/items/y"] {
            assert_eq!(call(port, "POST", &format!("/api/collections{path}"), None, r#"{"name":"x"}"#).0, 401, "{path}");
        }
        let (cookie, token) = login(port);
        let auth = Some((cookie.as_str(), token.as_str()));
        let get = |path: &str| call(port, "GET", &format!("/api/collections{path}"), auth, "");
        let post = |path: &str, body: Value| {
            let (status, _, v) = call(port, "POST", &format!("/api/collections{path}"), auth, &body.to_string());
            (status, v)
        };

        // Another content type, another origin, another method.
        assert_eq!(call_raw(port, "POST", "/api/collections", auth, "text/plain", br#"{"name":"x"}"#).0, 403);
        assert_eq!(call_raw(port, "POST", "/api/collections/import", auth, "application/octet-stream", b"{}").0, 403);
        let foreign = format!("{json}\r\nOrigin: http://evil.example");
        assert_eq!(call_raw(port, "POST", "/api/collections", auth, &foreign, br#"{"name":"x"}"#).0, 403);
        let own = format!("{json}\r\nOrigin: http://127.0.0.1:{port}");
        assert_eq!(call_raw(port, "PUT", "/api/collections", auth, json, b"{}").0, 404);
        assert_eq!(call_raw(port, "DELETE", "/api/collections/x", auth, json, b"").0, 405);
        let (status, _, v) = get("");
        assert_eq!((status, v["collections"].as_array().unwrap().len()), (200, 0));

        let (status, _, v) = call_raw(port, "POST", "/api/collections", auth, &own, br#"{"name":"Zoo"}"#);
        assert_eq!(status, 200);
        let id = v["id"].as_str().unwrap().to_string();
        let revision = || call(port, "GET", "/api/status", auth, "").2["collectionsRevision"].as_u64().unwrap();
        let before = revision();
        let (_, folder) = post(&format!("/{id}/folder"), json!({ "name": "Folder" }));
        let folder = folder["item"].as_str().unwrap().to_string();
        assert!(revision() > before);
        assert_eq!(call(port, "GET", "/api/changes?since=0", auth, "").2["collectionsRevision"].as_u64().unwrap(), revision());
        let req = json!({ "method": "post", "url": "{{base}}/v1/a?x=1", "bodyBase64": "aGk=", "http1Only": true,
            "headers": [{ "name": "X-Key", "value": "{{k}}" }, { "name": "X-Off", "value": "1", "disabled": true }] });
        let (status, v) = post(&format!("/{id}/request"), json!({ "parent": folder, "request": req }));
        assert_eq!(status, 200);
        let item = v["item"].as_str().unwrap().to_string();
        let (_, _, v) = get("");
        assert_eq!(v["revision"].as_u64().unwrap(), revision());
        let c = &v["collections"][0];
        assert_eq!((&c["name"], &c["count"]), (&json!("Zoo"), &json!(1)));
        assert!(c["updatedMs"].as_i64().unwrap() > 0);
        assert_eq!(c["items"], json!([{ "id": folder, "name": "Folder", "items": [{ "id": item, "name": "POST /v1/a", "method": "POST", "url": "{{base}}/v1/a?x=1" }] }]));

        let (status, _, v) = get(&format!("/{id}/items/{item}"));
        assert_eq!(status, 200);
        let mut shown = req.clone();
        shown["method"] = json!("POST");
        assert_eq!(v, json!({ "name": "POST /v1/a", "request": shown, "auth": null, "authSet": null, "authFrom": null, "notes": [], "missing": ["base", "k"] }));
        assert_eq!(post(&format!("/{id}/items/{item}"), json!({ "name": "A" })), (200, json!({})));

        // Sent through the collection: without a value an error, with one the value.
        let send = |of: Value| {
            let mut body = shown.clone();
            body["collection"] = of;
            let (status, _, v) = call(port, "POST", "/api/send", auth, &body.to_string());
            (status, v)
        };
        assert_eq!(send(json!({ "id": id, "item": item })), (422, json!({ "error": "No value for: base, k" })));
        assert_eq!(send(json!({ "id": "../x" })).0, 404);
        assert_eq!(send(json!({ "id": id, "item": "../x" })).0, 404);
        assert_eq!(send(json!({})).0, 422);
        assert_eq!(send(json!({ "id": id, "auth": 5 })), (422, json!({ "error": "The authorization is not valid" })));
        let site = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let base = format!("http://{}", site.local_addr().unwrap());
        let vars = json!({ "variables": [{ "key": "base", "value": base, "disabled": false }, { "key": "k", "value": "v1", "disabled": false }] });
        assert_eq!(post(&format!("/{id}/variables"), vars.clone()), (200, json!({})));
        let mut there = get(&format!("/{id}/variables")).2;
        for v in there["variables"].as_array_mut().unwrap() {
            let v = v.as_object_mut().unwrap();
            assert_eq!((v.remove("uses"), v.remove("secret")), (Some(json!(1)), Some(json!(false))));
        }
        assert_eq!(there, vars);
        let seen = std::thread::spawn(move || {
            let (mut s, _) = site.accept().unwrap();
            s.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
            let mut got = Vec::new();
            let mut buf = [0u8; 1024];
            while !got.ends_with(b"\r\n\r\nhi") {
                let n = s.read(&mut buf).unwrap();
                assert!(n > 0);
                got.extend_from_slice(&buf[..n]);
            }
            s.write_all(b"HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n").unwrap();
            String::from_utf8(got).unwrap()
        });
        let (status, v) = send(json!({ "id": id, "item": item, "auth": { "type": "bearer", "bearer": [{ "key": "token", "value": "{{k}}" }] } }));
        assert_eq!(status, 200);
        let seen = seen.join().unwrap();
        assert!(seen.starts_with("POST /v1/a?x=1 HTTP/1.1\r\n") && seen.contains("x-key: v1\r\n") && seen.contains("authorization: Bearer v1\r\n") && !seen.contains("x-off"), "{seen}");

        // The flow it made goes back in as a captured one.
        let flow = v["id"].as_i64().unwrap();
        let add = || post(&format!("/{id}/flows"), json!({ "ids": [flow, 987_654_321] }));
        assert_eq!(add(), (200, json!({ "added": 1, "same": 0, "withoutBody": 0, "variables": 0 })));
        assert_eq!(add(), (200, json!({ "added": 0, "same": 1, "withoutBody": 0, "variables": 0 })));
        // The same with the address in a variable: the request that is there gets it too.
        let (status, v) = post(&format!("/{id}/propose"), json!({ "ids": [flow] }));
        assert_eq!(status, 200);
        let base = v["variables"].as_array().unwrap().iter().find(|p| p["places"][0]["kind"] == "base").unwrap().clone();
        assert!(base["ticked"] == true && base["value"].as_str().unwrap().starts_with("http://127.0.0.1:"), "{base}");
        let mut own = base.clone();
        own["key"] = json!("site");
        assert_eq!(post(&format!("/{id}/flows"), json!({ "ids": [flow], "variables": [own] })), (200, json!({ "added": 0, "same": 1, "withoutBody": 0, "variables": 1 })));
        let all = get(&format!("/{id}/variables")).2["variables"].as_array().unwrap().clone();
        let site = all.iter().find(|v| v["key"] == "site").unwrap();
        assert!(site["value"] == base["value"] && site["uses"] == 1 && site["secret"] == false, "{site}");
        let (status, _, v) = get(&format!("/{id}/export-empty"));
        assert!(status == 200 && v["variable"].as_array().unwrap().iter().all(|v| v["key"].is_string() && v.get("value").is_none()) && v.to_string().contains("{{site}}"));

        // Out as a file, and in again.
        let (status, head, v) = get(&format!("/{id}/export"));
        assert_eq!(status, 200);
        assert!(head.contains("attachment; filename=\"zoo.postman_collection.json\""), "{head}");
        assert_eq!(v["info"]["schema"], crate::postman::SCHEMA);
        assert!(v.to_string().contains("X-Off") && !v.to_string().contains("_httpsapsan"));
        let (status, v) = post("/import", json!({ "json": v.to_string() }));
        assert_eq!((status, &v["name"], &v["count"]), (200, &json!("Zoo"), &json!(2)));
        let copy = v["id"].as_str().unwrap().to_string();
        assert_ne!(copy, id);

        // Unknown ones are 404, bad values 422, both with a reason; a large file is 413.
        for path in ["/x", "/x/delete", "/..%2Fx/delete", "/0123456789abcdef"] {
            let (status, v) = post(path, json!({ "name": "x" }));
            assert!(status == 404 && v["error"].is_string(), "{path}");
        }
        assert_eq!(get("/0123456789abcdef/export").0, 404);
        assert_eq!(get(&format!("/{id}/items/nope")).0, 404);
        assert_eq!(get(&format!("/{id}/nope")).0, 404);
        assert_eq!(post(&format!("/{id}/nope"), json!({})).0, 404);
        assert_eq!(post(&format!("/{id}/folder"), json!({ "name": "x", "parent": "nope" })).0, 404);
        for (path, body) in [
            (String::new(), json!({})), (String::new(), json!({ "name": 5 })), (String::new(), json!([1])), (format!("/{id}"), json!({ "name": " " })),
            ("/import".into(), json!({ "json": "{}" })), ("/import".into(), json!({ "json": {} })),
            (format!("/{id}/request"), json!({})), (format!("/{id}/request"), json!({ "request": { "method": "GET", "url": "https://a", "bodyBase64": "!" } })),
            (format!("/{id}/request"), json!({ "request": { "method": "G T", "url": "https://a" } })), (format!("/{id}/flows"), json!({ "ids": ["1"] })),
            (format!("/{id}/flows"), json!({ "ids": [flow], "variables": [{ "key": "a" }] })), (format!("/{id}/propose"), json!({})),
            (format!("/{id}/variables"), json!({ "variables": [{ "key": "" }] })), (format!("/{id}/items/{folder}"), json!({ "request": req })),
        ] {
            let (status, v) = post(&path, body.clone());
            assert!(status == 422 && v["error"].is_string(), "{path} {body}: {status} {v}");
        }
        let large = format!(r#"{{"json":"{}"}}"#, " ".repeat(crate::collections::MAX_DOC + 1));
        let (status, _, v) = call_raw(port, "POST", "/api/collections/import", auth, json, large.as_bytes());
        assert!(status == 413 && v["error"].is_string());

        assert_eq!(post(&format!("/{id}/items/{folder}/delete"), json!({})), (200, json!({})));
        assert_eq!(get(&format!("/{id}/items/{item}")).0, 404);
        assert_eq!(post(&format!("/{id}"), json!({ "name": "Ant" })), (200, json!({})));
        assert_eq!(get("").2["collections"][0]["name"], "Ant");
        for id in [&id, &copy] {
            assert_eq!(post(&format!("/{id}/delete"), json!({})), (200, json!({})));
        }
        assert!(get("").2["collections"].as_array().unwrap().is_empty());
        stop();
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn a_download_is_named_after_its_collection() {
        let h = download_name("Мій \"API\"\r\nX: 1");
        let h = h.to_str().unwrap();
        assert!(h.starts_with("attachment; filename=\"___ _API___X_ 1.postman_collection.json\"; filename*=UTF-8''%D0%9C"), "{h}");
        assert!(!h.contains(['\r', '\n']));
    }

    #[test]
    fn intercept_decisions_map_to_http_statuses() {
        let r = |status| DecideResult { status, error: Some("why".into()), decided_by: Some(DecidedBy::Phone), outcome: None, deadline_ms: None, flow_id: None };
        assert_eq!(decide_json(&r(DecideStatus::Ok)).status(), StatusCode::OK);
        assert_eq!(decide_json(&r(DecideStatus::AlreadyDecided)).status(), StatusCode::CONFLICT);
        assert_eq!(decide_json(&r(DecideStatus::Gone)).status(), StatusCode::GONE);
        assert_eq!(decide_json(&r(DecideStatus::Invalid)).status(), StatusCode::UNPROCESSABLE_ENTITY);
        assert_eq!(decide_json(&r(DecideStatus::NotFound)).status(), StatusCode::NOT_FOUND);
        // The composer's draft is an edit; its shape only is checked here.
        let e = edited_from_json(&json!({
            "method": "PUT", "url": "https://a/b", "headers": [{ "name": "x", "value": "1" }], "bodyBase64": "aGk=", "http1Only": true, "fromId": 3,
        }))
        .unwrap();
        assert_eq!((e.method.as_str(), e.url.as_str(), e.headers.len(), &e.body[..]), ("PUT", "https://a/b", 1, &b"hi"[..]));
        assert!(edited_from_json(&json!({ "method": "PUT", "url": "https://a/b", "headers": [{ "name": 1 }] })).is_none());
        assert!(matches!(synthetic_from_json(&json!({ "mode": "synthetic" })), Some(None)));
        let s = synthetic_from_json(&json!({ "status": 500, "bodyBase64": "aGk=" })).unwrap().unwrap();
        assert_eq!((s.status, &s.body[..]), (500, &b"hi"[..]));
        let s = synthetic_from_json(&json!({ "headers": [{ "name": "x", "value": "1" }] })).unwrap().unwrap();
        assert_eq!(s.status, 502);
        assert!(synthetic_from_json(&json!({ "status": "x" })).is_none());
    }

    #[test]
    fn codes_are_six_digits() {
        for _ in 0..100 {
            let c = new_code();
            assert_eq!(c.len(), 6);
            assert!(c.chars().all(|ch| ch.is_ascii_digit()));
        }
    }

    /// A finished request of an app, checked for findings.
    fn checked(package: &str, method: &str, url: &str, answer: &Value) -> i64 {
        let (scheme, rest) = url.split_once("://").unwrap();
        let at = rest.find('/').unwrap();
        let summary = FlowSummary {
            method: method.into(),
            scheme: scheme.into(),
            host: rest[..at].into(),
            port: 443,
            path: rest[at..].into(),
            status: Some(200),
            content_type: Some("application/json".into()),
            app: Some(crate::api::model::AppInfo { uid: 7, package: package.into(), label: "Shop".into() }),
            ..Default::default()
        };
        let head = |name: &str, value: &str| Header { name: name.into(), value: value.into() };
        let id = ENGINE.store.create(FlowDetail {
            summary,
            url: url.into(),
            request_headers: vec![head("Authorization", "Bearer test"), head("Accept", "application/json")],
            response_headers: vec![head("content-type", "application/json")],
            ..Default::default()
        });
        ENGINE.store.append_body(id, crate::store::Part::Response, answer.to_string().as_bytes());
        ENGINE.store.finish(id);
        ENGINE.findings.check(&ENGINE.store, id);
        id
    }

    #[test]
    fn steps_need_a_session_and_answer_by_the_spec() {
        use crate::steps::Side;
        let _serial = SERVER_TESTS.lock();
        let port = free_port();
        start(port, false, true).unwrap();
        for (method, path) in [
            ("GET", "/api/steps"),
            ("GET", "/api/steps/about"),
            ("GET", "/api/steps/1/before"),
            ("POST", "/api/steps/delete"),
            ("POST", "/api/steps/report"),
        ] {
            assert_eq!(call(port, method, path, None, "{}").0, 401, "{method} {path}");
        }
        let (cookie, token) = login(port);
        let auth = Some((cookie.as_str(), token.as_str()));
        let get = |path: &str| call(port, "GET", path, auth, "");
        let post = |path: &str, body: Value| call(port, "POST", path, auth, &body.to_string());
        let revision = || get("/api/changes?since=0&epoch=0").2["steps"]["revision"].as_u64().unwrap();

        // A step comes with a revision for the page to read it by.
        let before = revision();
        ENGINE.store.film(true);
        assert_eq!(get("/api/status").2["steps"]["on"], true);
        let flow = checked("com.example.steps", "POST", "https://api.steps.test/login", &json!({ "access_token": "Tr0ub4dor-3x" }));
        assert!(revision() > before);
        // Other tests may add to the store meanwhile.
        let step = || {
            let list = get("/api/steps").2;
            list["steps"].as_array().unwrap().iter().find(|s| s["flows"].as_array().unwrap().contains(&json!(flow))).cloned()
        };
        let made = step().unwrap();
        let id = made["id"].as_i64().unwrap();
        // Which of the two it is depends on what the other tests have just added.
        assert!(["awaited", "hidden"].contains(&made["before"]["state"].as_str().unwrap()), "nothing was filmed: {made}");
        assert_eq!(get(&format!("/api/steps/{id}/before")).0, 404, "none yet");
        ENGINE.store.put_shot(id, Side::Before, Ok((540, 1200, b"RIFF-before".to_vec())));
        ENGINE.store.put_shot(id, Side::After, Err(crate::steps::NoShot::Protected));
        ENGINE.store.film(false);
        let made = step().unwrap();
        assert_eq!(made["before"], json!({ "state": "taken", "width": 540, "height": 1200 }));
        assert_eq!(made["after"]["state"], "protected");

        // The browser is to do nothing with a picture by itself.
        let (status, head, _) = get(&format!("/api/steps/{id}/before"));
        assert_eq!(status, 200);
        assert!(head.contains("content-type: application/octet-stream") && head.contains("content-disposition: attachment"), "{head}");
        for path in [format!("/api/steps/{id}/after"), format!("/api/steps/{id}/other"), "/api/steps/x/before".into(), "/api/steps/999999/before".into()] {
            assert_eq!(get(&path).0, 404, "{path}");
        }
        let about = get("/api/steps/about").2;
        assert!(about["apps"].as_array().unwrap().iter().any(|a| a["package"] == "com.example.steps"), "{about}");

        // The report: what lets somebody in is hidden unless it is asked for, a painted picture
        // takes the place of the kept one, one taken out does not get in.
        let request = |show: bool, before: Value| {
            let words = ["before", "after", "request", "response", "messages", "hidden", "cut", "notDecrypted", "ms", "s", "b", "kb", "mb", "point"];
            json!({
                "language": "uk", "title": "Shop <b>", "about": ["Shop 1.0"], "notes": [], "showSecrets": show, "bodies": true,
                "steps": [{ "id": id, "title": "Step 1", "time": "10:00:00", "background": "", "before": before, "after": { "instead": "No picture" } }],
                "words": words.iter().map(|w| (w.to_string(), json!(w))).collect::<serde_json::Map<_, _>>(),
            })
        };
        let file = |r: Value| {
            let (status, head, body) = call_raw(port, "POST", "/api/steps/report", auth, "application/json", r.to_string().as_bytes());
            assert_eq!(status, 200, "{body}");
            assert!(head.contains("content-type: application/octet-stream") && head.contains("content-disposition: attachment"), "{head}");
            head
        };
        file(request(false, json!({})));
        let html = |r: Value| {
            let mut out = Vec::new();
            crate::report::write(&ENGINE.store, &serde_json::from_value(r).unwrap(), &mut out).unwrap();
            String::from_utf8(out).unwrap()
        };
        let own = base64(b"RIFF-before");
        let hidden = html(request(false, json!({})));
        assert!(hidden.contains(&own) && hidden.contains("Shop &lt;b&gt;") && !hidden.contains("Tr0ub4dor") && !hidden.contains("Bearer test"));
        assert!(html(request(true, json!({}))).contains("Tr0ub4dor"));
        let painted = base64(&[0x89, b'P', b'N', b'G', 1]);
        let over = html(request(false, json!({ "painted": painted })));
        assert!(over.contains(&painted) && over.contains("data:image/png") && !over.contains(&own));
        assert!(!html(request(false, json!({ "instead": "Taken out" }))).contains(&own));
        // The sign a hidden value begins with, in the page's own words: it does not call itself.
        let mut sign = request(false, json!({}));
        sign["title"] = json!("\u{E000}");
        sign["words"]["hidden"] = json!("\u{E000}");
        file(sign);
        let mut short = request(false, json!({}));
        short.as_object_mut().unwrap().remove("showSecrets");
        for bad in [json!({}), json!([]), short, request(false, json!({ "painted": "***" }))] {
            assert_eq!(post("/api/steps/report", bad.clone()).0, 400, "{bad}");
        }

        for bad in [json!({}), json!({ "ids": [] }), json!({ "ids": ["1"] })] {
            assert_eq!(post("/api/steps/delete", bad).0, 400);
        }
        assert_eq!(post("/api/steps/delete", json!({ "ids": [id] })).0, 200);
        assert!(step().is_none());
        assert_eq!(get(&format!("/api/steps/{id}/before")).0, 404);
        assert!(ENGINE.store.detail(flow).is_some(), "the request stays");
        assert_eq!(post("/api/steps", json!({})).0, 404);
        stop();
    }

    #[test]
    fn findings_and_rules_need_a_session_and_answer_by_the_spec() {
        let _serial = SERVER_TESTS.lock();
        let _rules = crate::security_rules::TEST_GUARD.lock();
        crate::security_rules::clear();
        ENGINE.findings.set_on(&ENGINE.store, true);
        let port = free_port();
        start(port, false, true).unwrap();
        let json = "application/json";
        for (method, path) in [
            ("GET", "/api/findings"),
            ("GET", "/api/findings/false"),
            ("GET", "/api/rules"),
            ("POST", "/api/findings/mark"),
            ("POST", "/api/findings/save"),
            ("POST", "/api/rules/switch"),
            ("POST", "/api/rules/check"),
            ("PUT", "/api/rules"),
        ] {
            assert_eq!(call_raw(port, method, path, None, json, b"{}").0, 401, "{method} {path}");
        }
        let (cookie, token) = login(port);
        let auth = Some((cookie.as_str(), token.as_str()));
        let send = |method: &str, path: &str, body: Value| {
            let (status, _, v) = call_raw(port, method, path, auth, json, body.to_string().as_bytes());
            (status, v)
        };
        let get = |path: &str| call(port, "GET", path, auth, "");
        let revision = || get("/api/changes?since=0&epoch=0").2["security"]["revision"].as_u64().unwrap();

        // A finding comes with a revision for the page to read it by, and marks its request.
        let before = revision();
        let id = checked("com.example.web", "GET", "https://api.web-findings.test/v2/me", &json!({ "password": "Tr0ub4dor-3x" }));
        assert!(revision() > before);
        let list = get("/api/findings").2;
        let mine = |v: &Value| v["findings"].as_array().unwrap().iter().find(|f| f["host"] == "api.web-findings.test").cloned().unwrap();
        let f = mine(&list);
        assert_eq!((&f["found"]["rule"], &f["found"]["level"], &f["verdict"], &f["flows"]), (&json!("PasswordInResponse"), &json!("Medium"), &Value::Null, &json!([id])));
        assert_eq!(get(&format!("/api/flows/{id}")).2["summary"]["risk"], "Medium");

        // Marked false: said by the list, gone from the request, kept in the file; and back.
        let seen = revision();
        let (status, v) = send("POST", "/api/findings/mark", json!({ "keys": [f["key"]], "verdict": "FalsePositive" }));
        assert_eq!((status, &mine(&v)["verdict"]), (200, &json!("FalsePositive")));
        assert!(revision() > seen);
        assert_eq!(get(&format!("/api/flows/{id}")).2["summary"]["risk"], Value::Null);
        let (status, head, v) = get("/api/findings/false");
        assert!(status == 200 && head.contains("attachment") && v["examples"].as_array().unwrap().iter().any(|e| e["host"] == "api.web-findings.test"));
        assert_eq!(mine(&send("POST", "/api/findings/mark", json!({ "keys": [f["key"]], "verdict": null })).1)["verdict"], Value::Null);
        for bad in [json!({}), json!({ "keys": [f["key"]] }), json!({ "keys": [f["key"]], "verdict": "Maybe" }), json!({ "verdict": null }), json!({ "keys": [], "verdict": null }), json!({ "keys": [1], "verdict": null })] {
            assert_eq!(send("POST", "/api/findings/mark", bad.clone()).0, 400, "{bad}");
        }
        assert_eq!(send("POST", "/api/findings/mark", json!({ "keys": ["no such"], "verdict": "Confirmed" })).0, 422);
        assert_eq!(get("/api/findings/x").0, 404);

        // Saved, with a copy of its request.
        let dir = std::env::temp_dir().join(format!("httpsapsan-web-saved-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        ENGINE.store.saved.load(&dir);
        let seen = revision();
        let (status, v) = send("POST", "/api/findings/save", json!({ "keys": [f["key"]], "saved": true }));
        assert_eq!((status, &v["saved"][0]["key"], v["findings"].as_array().unwrap().is_empty()), (200, &f["key"], false));
        assert!(revision() > seen);
        for bad in [json!({ "keys": [f["key"]] }), json!({ "saved": true }), json!({ "keys": [], "saved": false })] {
            assert_eq!(send("POST", "/api/findings/save", bad.clone()).0, 400, "{bad}");
        }
        assert_eq!(send("POST", "/api/findings/save", json!({ "keys": ["no such"], "saved": true })).0, 422);

        // Its request gone from the list, the page is told to read the findings again.
        let seen = revision();
        ENGINE.store.remove(&[id]);
        assert!(revision() > seen);
        let v = get("/api/findings").2;
        assert!(!v["findings"].as_array().unwrap().iter().any(|f| f["host"] == "api.web-findings.test"));

        // The saved one is still there, and its request opens; no list of the traffic has it.
        let flow = &v["saved"][0]["flow"];
        assert_eq!((&flow["host"], flow["id"].as_i64().unwrap()), (&json!("api.web-findings.test"), v["saved"][0]["flows"][0].as_i64().unwrap()));
        let copy = flow["id"].as_i64().unwrap();
        assert!(copy < 0 && get(&format!("/api/flows/{copy}")).2["summary"]["path"] == "/v2/me");
        assert_eq!(get(&format!("/api/flows/{copy}/body/response")).0, 200);
        assert!(!ENGINE.store.all_summaries().iter().any(|s| s.id == copy));
        assert_eq!(send("POST", "/api/findings/mark", json!({ "keys": [f["key"]], "verdict": "Confirmed" })).1["saved"][0]["verdict"], "Confirmed");
        assert_eq!(send("POST", "/api/findings/save", json!({ "keys": [f["key"]], "saved": false })).1["saved"], json!([]));
        assert_eq!(get(&format!("/api/flows/{copy}")).0, 404);
        let _ = std::fs::remove_dir_all(&dir);

        // The built-in rules: read, and switched by a known id.
        let rules = get("/api/rules").2;
        assert!(rules["builtin"]["rules"].as_array().unwrap().len() > 40 && rules["builtin"]["lists"].is_object());
        assert_eq!(rules["mine"], json!([]));
        assert_eq!(send("POST", "/api/rules/switch", json!({ "id": "HS-1301", "enabled": false })).1["switches"]["HS-1301"], false);
        assert_eq!(send("POST", "/api/rules/switch", json!({ "id": "HS-1301", "enabled": true })).1["switches"]["HS-1301"], true);
        assert_eq!(send("POST", "/api/rules/switch", json!({ "id": "HS-9999", "enabled": true })).0, 404);
        assert_eq!(send("POST", "/api/rules/switch", json!({ "id": "HS-1301" })).0, 400);

        // One's own: checked, saved, refused with a mistake or when they changed meanwhile.
        let rule = json!({ "id": "w1", "title": "Mine", "level": "high", "regex": "abc+" });
        assert_eq!(send("POST", "/api/rules/check", json!({ "rule": rule })), (200, json!({ "fault": null })));
        let fault = send("POST", "/api/rules/check", json!({ "rule": { "id": "w1", "title": "Mine", "level": "high", "regex": "ab(c" } })).1;
        assert_eq!((&fault["fault"]["kind"], &fault["fault"]["at"]), (&json!("GroupUnclosed"), &json!(3)));
        assert_eq!(send("POST", "/api/rules/check", json!({ "rule": 5 })).0, 400);
        let long = send("POST", "/api/rules/check", json!({ "rule": { "id": "w1", "title": "Mine", "level": "high", "regex": "\\w".repeat(300_000) } }));
        assert_eq!((long.0, &long.1["fault"]["kind"]), (200, &json!("Rule")), "refused by its length, not read");
        let state = get("/api/rules").2["state"]["rules"].clone();
        let (status, v) = send("PUT", "/api/rules", json!({ "state": state, "mine": [rule] }));
        assert_eq!((status, &v["mine"][0]["title"]), (200, &json!("Mine")));
        assert_eq!(send("PUT", "/api/rules", json!({ "state": state, "mine": [] })).0, 409, "read before the last change");
        let state = v["state"]["rules"].clone();
        assert_eq!(send("PUT", "/api/rules", json!({ "state": state, "mine": [{ "id": "w2", "title": "x", "level": "low", "regex": "(" }] })).0, 422);
        assert_eq!(get("/api/rules").2["mine"].as_array().unwrap().len(), 1, "a refused list changes nothing");
        assert_eq!(send("PUT", "/api/rules", json!({ "state": state })).0, 400);
        assert_eq!(call_raw(port, "PUT", "/api/rules", auth, "text/plain", b"{}").0, 403);
        crate::security_rules::clear();
        stop();
        ENGINE.findings.set_on(&ENGINE.store, false);
    }

}
