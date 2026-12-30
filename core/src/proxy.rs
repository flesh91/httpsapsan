//! Handling of one TCP connection from an app: protocol detection, TLS interception,
//! HTTP/1.1 and HTTP/2 forwarding with recording, raw relay for everything else.
#![allow(deprecated)]

use tokio::sync::watch;
use std::net::SocketAddr;
use std::sync::Arc;
use std::time::{Duration, Instant};

use bytes::Bytes;
use http::{header, HeaderValue, Request, Response, StatusCode, Uri, Version};
use http_body_util::BodyExt;
use hyper::body::Incoming;
use hyper::client::conn::{http1 as client_h1, http2 as client_h2};
use hyper::server::conn::{http1 as server_h1, http2 as server_h2};
use hyper::service::service_fn;
use hyper_util::rt::{TokioExecutor, TokioIo};
use rustls::pki_types::ServerName;
use rustls::server::{ClientHello as RustlsHello, ResolvesServerCert};
use rustls::sign::CertifiedKey;
use rustls::ServerConfig;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt};
use tokio::net::TcpStream;
use tokio::sync::Mutex as AsyncMutex;
use tokio_rustls::{TlsAcceptor, TlsConnector};

use crate::api::model::{AppInfo, FlowDetail, FlowSummary, Header};
use crate::app_trust::UserCaTrust;
use crate::engine::{CaStore, GivenUp, Offer, ENGINE};
use crate::prefixed::Prefixed;
use crate::store::{ConnInfo, FlowStore, Part};
use crate::tee::{full, ProxyBody, TeeBody};
use crate::tls_hello::{cipher_name, read_client_hello, version_name, HelloTap};

pub trait Io: AsyncRead + AsyncWrite + Unpin + Send {}
impl<T: AsyncRead + AsyncWrite + Unpin + Send> Io for T {}
pub type BoxIo = Box<dyn Io>;

const CONNECT_TIMEOUT: Duration = Duration::from_secs(15);
/// How long to wait for the app to speak before the server is asked too: see [`first_words`].
const FIRST_BYTES_TIMEOUT: Duration = Duration::from_millis(800);

pub struct ConnCtx {
    pub src: SocketAddr,
    pub dst: SocketAddr,
    /// SNI, or the destination IP.
    pub host: String,
    pub tls: bool,
    pub sni: Option<String>,
    pub alpn: Option<String>,
    pub upstream_alpn: Vec<Vec<u8>>,
    pub app: Option<AppInfo>,
}

impl ConnCtx {
    /// The app's package, "" when it is not known.
    fn package(&self) -> &str {
        self.app.as_ref().map_or("", |a| &a.package)
    }

    /// The error of this connection when the app refused the certificate ([`rejection_text`]).
    fn rejection(&self, error: &str, store: CaStore) -> String {
        rejection_text(error, store)
    }

    fn base_detail(&self, protocol: &str) -> FlowDetail {
        FlowDetail {
            summary: FlowSummary {
                protocol: protocol.into(),
                scheme: if self.tls { "https" } else { "http" }.into(),
                host: self.host.clone(),
                port: self.dst.port() as i32,
                app: self.app.clone(),
                ..Default::default()
            },
            client_addr: self.src.to_string(),
            server_addr: self.dst.to_string(),
            tls_sni: self.sni.clone(),
            tls_alpn: self.alpn.clone(),
            ..Default::default()
        }
    }
}

fn store() -> Arc<FlowStore> {
    ENGINE.store.clone()
}

pub async fn handle_tcp<S>(mut client: S, src: SocketAddr, dst: SocketAddr)
where
    S: AsyncRead + AsyncWrite + Unpin + Send + 'static,
{
    let app = lookup_app(src, dst).await;

    let mut first = vec![0u8; 16 * 1024];
    let mut opened = None;
    let n = match tokio::time::timeout(FIRST_BYTES_TIMEOUT, client.read(&mut first)).await {
        Ok(Ok(0)) | Ok(Err(_)) => return,
        Ok(Ok(n)) => n,
        Err(_) => match first_words(&mut client, &mut first, dst).await {
            FirstWords::App(n) => n,
            FirstWords::Server(up) => {
                opened = Some(up);
                0
            }
            // The relay below tries once more and records why.
            FirstWords::Unreachable => 0,
            FirstWords::Closed => return,
        },
    };
    first.truncate(n);

    let mut ctx = ConnCtx {
        src,
        dst,
        host: dst.ip().to_string(),
        tls: false,
        sni: None,
        alpn: None,
        upstream_alpn: Vec::new(),
        app,
    };

    if !first.is_empty() && first[0] == 0x16 {
        let (bytes, hello) = match read_client_hello(&mut client, first).await {
            Ok(v) => v,
            Err(_) => return,
        };
        ctx.tls = true;
        let hello = hello.unwrap_or_default();
        if let Some(sni) = &hello.sni {
            ctx.host = sni.clone();
            ctx.sni = Some(sni.clone());
        }
        if !ENGINE.should_record(&ctx.host) {
            // Out of scope: pass through untouched and unrecorded.
            relay_raw(client, bytes, ctx, "TLS tunnel", None, false, None, None).await;
            return;
        }
        let may_decrypt = ENGINE.settings.read().decrypt_tls
            && ENGINE.ca().is_some()
            && dst.port() != 853
            && !ENGINE.is_user_bypassed(&ctx.host);
        // A tunnel that is there only because the app rejected the certificate earlier, or would,
        // can be closed once the app trusts the certificate, so the app reconnects and is
        // decrypted. Registered before the lists are looked at: a change while the decision is
        // made then closes it too.
        let tunnel = ctx.app.as_ref().map(|app| ENGINE.register_auto_tunnel(&app.package));
        let auto = ENGINE.is_auto_bypassed(ctx.package(), &ctx.host);
        let bypassed = auto || ENGINE.is_user_bypassed(&ctx.host);
        let untrusted = may_decrypt && !bypassed && would_refuse(&ctx).await;
        if !may_decrypt || bypassed || untrusted {
            let reason = if bypassed { Some("bypass list") } else { None };
            let (guard, stop) = tunnel.filter(|_| auto || untrusted).unzip();
            relay_raw(client, bytes, ctx, "TLS tunnel", reason, true, stop, None).await;
            drop(guard);
            return;
        }
        drop(tunnel);
        ctx.upstream_alpn = hello
            .alpn
            .iter()
            .filter(|p| p.as_slice() == b"h2" || p.as_slice() == b"http/1.1")
            .cloned()
            .collect();
        intercept_tls(Prefixed::new(bytes, client), ctx).await;
    } else if looks_like_http(&first) {
        if let Some(host) = host_header(&first) {
            ctx.host = host;
        }
        if !ENGINE.should_record(&ctx.host) {
            relay_raw(client, first, ctx, "TCP", None, false, None, None).await;
            return;
        }
        // HTTP/2 with prior knowledge over plain TCP (h2c, as gRPC without TLS does): served as
        // HTTP/2 on both sides. The HTTP/1.1 server would choke on the preface and drop it.
        let h2c = first.starts_with(H2_PREFACE);
        serve_http(Box::new(Prefixed::new(first, client)), Arc::new(ctx), None, h2c, None).await;
    } else {
        let record = ENGINE.should_record(&ctx.host);
        relay_raw(client, first, ctx, "TCP", None, record, None, opened).await;
    }
}

/// Who spoke on a connection the app opened and kept silent on.
enum FirstWords {
    /// The app: so many bytes were read from it.
    App(usize),
    /// The server, over this connection: a protocol where it goes first (SMTP, SSH, MySQL).
    Server(TcpStream),
    Unreachable,
    /// One of them closed it with nothing said.
    Closed,
}

/// Waits until the app or the server says something. Silence alone tells nothing: browsers open
/// connections ahead of need and send the first request seconds later, and every request over a
/// connection taken for a raw one would go by unseen.
async fn first_words<S>(client: &mut S, first: &mut [u8], dst: SocketAddr) -> FirstWords
where
    S: AsyncRead + Unpin,
{
    let server = async {
        let Ok(Ok(up)) = tokio::time::timeout(CONNECT_TIMEOUT, TcpStream::connect(dst)).await else {
            return FirstWords::Unreachable;
        };
        let mut start = [0u8; 5];
        match up.peek(&mut start).await {
            // An HTTP server that gives up waiting (408) does not make the protocol another one.
            Ok(n) if n > 0 && !start.starts_with(b"HTTP/") => FirstWords::Server(up),
            _ => FirstWords::Closed,
        }
    };
    tokio::select! {
        biased;
        read = client.read(first) => match read {
            Ok(n) if n > 0 => FirstWords::App(n),
            _ => FirstWords::Closed,
        },
        words = server => words,
    }
}

/// The app would refuse our certificate, by its own settings and where the CA is installed: then
/// it is not tried, which would cost the app a connection. Not known: false. The setting that lists
/// refusing hosts by themselves covers this too: turned off, every connection is tried.
async fn would_refuse(ctx: &ConnCtx) -> bool {
    let Some(app) = &ctx.app else { return false };
    if !ENGINE.settings.read().auto_bypass {
        return false;
    }
    let store = ENGINE.auto_bypass.lock().ca_store();
    if !matches!(store, CaStore::User | CaStore::None) {
        return false;
    }
    let package = app.package.clone();
    let answer = tokio::task::spawn_blocking(move || crate::android::user_ca_trust(&package)).await.ok().flatten();
    match answer.as_deref() {
        // Not known, or the build brings the certificate along.
        None | Some("" | "own") => false,
        // In no store nobody trusts it, whatever the app allows.
        Some(_) if store == CaStore::None => true,
        Some(text) => UserCaTrust::parse(text).is_some_and(|trust| !trust.trusts(&ctx.host)),
    }
}

async fn lookup_app(src: SocketAddr, dst: SocketAddr) -> Option<AppInfo> {
    tokio::task::spawn_blocking(move || crate::android::owner_app(src, dst))
        .await
        .ok()
        .flatten()
}

/// Host header of a plain HTTP request, without the port.
fn host_header(data: &[u8]) -> Option<String> {
    let text = std::str::from_utf8(&data[..data.len().min(8192)]).ok()?;
    let line = text.lines().find(|l| l.len() > 5 && l[..5].eq_ignore_ascii_case("host:"))?;
    let value = line[5..].trim();
    let host = if value.starts_with('[') {
        value.split(']').next()?.trim_start_matches('[')
    } else {
        value.split(':').next()?
    };
    (!host.is_empty()).then(|| host.to_owned())
}

/// The first line of the HTTP/2 connection preface (RFC 9113 3.4).
const H2_PREFACE: &[u8] = b"PRI * HTTP/2.0\r\n";

fn looks_like_http(data: &[u8]) -> bool {
    const METHODS: [&[u8]; 10] = [
        b"GET ", b"POST ", b"PUT ", b"HEAD ", b"DELETE ", b"OPTIONS ", b"PATCH ", b"CONNECT ",
        b"TRACE ", b"PRI * HTTP/2",
    ];
    METHODS.iter().any(|m| data.starts_with(m))
}

/// A connection to the real server, how it was made and, for TLS, the ALPN protocol it chose.
struct Connected {
    io: BoxIo,
    alpn: Option<Vec<u8>>,
    info: ConnInfo,
}

pub(crate) fn ms_since(at: Instant) -> Option<i64> {
    Some(at.elapsed().as_millis() as i64)
}

/// What a TLS connection to a server came to.
pub(crate) fn tls_info(info: &mut ConnInfo, tls: &rustls::ClientConnection) {
    info.tls_version = tls.protocol_version().map(version_name);
    info.tls_cipher = tls.negotiated_cipher_suite().map(|s| cipher_name(s.suite()));
}

async fn connect_upstream(ctx: &ConnCtx) -> std::io::Result<Connected> {
    let mut info = ConnInfo { dns_ms: crate::dns::take_lookup(&ctx.host), ..Default::default() };
    let at = Instant::now();
    let tcp = tokio::time::timeout(CONNECT_TIMEOUT, TcpStream::connect(ctx.dst))
        .await
        .map_err(|_| std::io::Error::new(std::io::ErrorKind::TimedOut, "connect timeout"))??;
    info.connect_ms = ms_since(at);
    let _ = tcp.set_nodelay(true);
    if !ctx.tls {
        return Ok(Connected { io: Box::new(tcp), alpn: None, info });
    }
    let at = Instant::now();
    let name = ServerName::try_from(ctx.host.clone())
        .or_else(|_| ServerName::try_from(ctx.dst.ip().to_string()))
        .map_err(|e| std::io::Error::new(std::io::ErrorKind::InvalidInput, e))?;
    let connector = TlsConnector::from(ENGINE.tls_client(ctx.upstream_alpn.clone()));
    let tls = tokio::time::timeout(CONNECT_TIMEOUT, connector.connect(name, tcp))
        .await
        .map_err(|_| std::io::Error::new(std::io::ErrorKind::TimedOut, "TLS handshake timeout"))??;
    info.tls_ms = ms_since(at);
    tls_info(&mut info, tls.get_ref().1);
    let alpn = tls.get_ref().1.alpn_protocol().map(|p| p.to_vec());
    Ok(Connected { io: Box::new(tls), alpn, info })
}

#[derive(Debug)]
struct FixedCert(Arc<CertifiedKey>);

impl ResolvesServerCert for FixedCert {
    fn resolve(&self, _: RustlsHello<'_>) -> Option<Arc<CertifiedKey>> {
        Some(self.0.clone())
    }
}

async fn intercept_tls<S>(mut client: Prefixed<S>, mut ctx: ConnCtx)
where
    S: AsyncRead + AsyncWrite + Unpin + Send + 'static,
{
    let st = store();
    let offer = ENGINE.offer(ctx.package(), &ctx.host);
    // Talk to the real server first: its ALPN choice is what we offer the app.
    let upstream = match connect_upstream(&ctx).await {
        Ok(v) => v,
        Err(e) => {
            let id = st.create(ctx.base_detail("TLS"));
            st.fail(id, format!("Cannot reach the server: {e}"));
            return;
        }
    };
    let negotiated = upstream.alpn.clone();
    ctx.alpn = negotiated.as_ref().map(|p| String::from_utf8_lossy(p).into_owned());
    ctx.upstream_alpn = negotiated.iter().cloned().collect();

    let Some(ca) = ENGINE.ca() else { return };
    let leaf = match ca.leaf_for(&ctx.host) {
        Ok(l) => l,
        Err(e) => {
            let id = st.create(ctx.base_detail("TLS"));
            st.fail(id, format!("Certificate: {e}"));
            return;
        }
    };
    let mut server = ServerConfig::builder()
        .with_no_client_auth()
        .with_cert_resolver(Arc::new(FixedCert(leaf)));
    server.alpn_protocols = negotiated.iter().cloned().collect();

    // Not when the app has cancelled the request, or lost patience, while the server was asked: it
    // cannot refuse a certificate it never saw.
    if !client.is_closed().await {
        offer.shown();
    }
    let tls = match tokio::time::timeout(
        CONNECT_TIMEOUT,
        TlsAcceptor::from(Arc::new(server)).accept(client),
    )
    .await
    {
        Ok(Ok(t)) => t,
        Ok(Err(e)) => {
            let mut detail = ctx.base_detail("TLS");
            upstream.info.describe(&mut detail, false);
            let id = st.create(detail);
            let store = ENGINE.auto_bypass.lock().ca_store();
            if refused_certificate(&e) {
                ENGINE.add_auto_bypass(ctx.package(), &ctx.host);
                st.fail(id, ctx.rejection(&e.to_string(), store));
            } else {
                // A dropped handshake is not a refusal by itself: browsers cancel requests all the
                // time. An app that refuses without an alert drops every one, so a few in a row
                // with none going through count as a refusal.
                if let GivenUp::Refused(drops) = offer.given_up() {
                    ENGINE.add_auto_bypass(ctx.package(), &ctx.host);
                    st.fail(id, ctx.rejection(&format!("{drops} handshakes dropped in a row: {e}"), store));
                } else {
                    st.fail(id, format!("{HANDSHAKE_DROPPED} ({e})."));
                }
            }
            return;
        }
        Err(_) => return,
    };

    // A handshake that went through says the app trusts the certificate chain, not that it
    // accepts the certificate: OkHttp checks its pins only now and, when they fail, closes the
    // connection with no alert and before any request. So the handshake counts as accepted once
    // the app sends a request (or, when it does not speak HTTP, anything at all) or keeps the
    // connection, and a close right away as a silent refusal.
    let accepted = std::time::Instant::now();
    let h2 = negotiated.as_deref() == Some(b"h2");
    let mut tls = tls;
    let mut first = vec![0u8; 16 * 1024];
    let mut upstream = upstream;
    let mut greeting = vec![0u8; 16 * 1024];
    // Whether the server still waits, and whether the app has kept the connection long enough.
    let (mut waits, mut kept) = (true, false);
    let keep = tokio::time::sleep(kept_unused());
    tokio::pin!(keep);
    let (n, greeted) = loop {
        tokio::select! {
            biased;
            read = tls.read(&mut first) => match read {
                Ok(n) if n > 0 => break (n, 0),
                _ => {
                    if accepted.elapsed() <= unused_close_max() {
                        closed_unused(&ctx, &offer).await;
                    }
                    return;
                }
            },
            // As in `first_words`: not HTTP only when the server is the one to speak first. On
            // HTTP/2 both sides do.
            read = upstream.io.read(&mut greeting), if waits && !h2 => match read {
                Ok(n) if n > 0 && !greeting.starts_with(b"HTTP/") => break (0, n),
                // The server gave up waiting. A request may still come: it gets a new connection.
                _ if kept => return,
                _ => waits = false,
            },
            _ = &mut keep, if !kept => {
                if h2 {
                    break (0, 0);
                }
                kept = true;
                offer.used();
                if !waits {
                    return;
                }
            }
        }
    };
    first.truncate(n);
    if greeted > 0 {
        greeting.truncate(greeted);
        upstream.io = Box::new(Prefixed::new(greeting, upstream.io));
    }
    let ctx = Arc::new(ctx);
    if h2 || looks_like_http(&first) {
        // First bytes are not a request yet: on HTTP/2 the app has sent its preface and settings
        // by the time a pin check in an interceptor fails. `serve_http` counts the handshake as
        // accepted at the first request; a connection closed right away without one is refused.
        let client = Box::new(Prefixed::new(first, tls));
        let used = serve_http(client, ctx.clone(), waits.then_some(upstream), h2, Some(&offer)).await;
        if !used && accepted.elapsed() <= unused_close_max() {
            closed_unused(&ctx, &offer).await;
        }
    } else {
        offer.used();
        relay_decrypted(Prefixed::new(first, tls), upstream, ctx).await;
    }
}

/// How long an app keeps a decrypted connection with nothing sent before it counts as accepted.
fn kept_unused() -> Duration {
    if cfg!(test) {
        Duration::from_secs(1)
    } else {
        Duration::from_secs(30)
    }
}

/// How soon after the handshake a close with nothing sent counts as a refusal. An app whose pins
/// fail closes within milliseconds; a browser gives up a connection it opened ahead of need only
/// after seconds, and that says nothing about the certificate.
pub(crate) fn unused_close_max() -> Duration {
    if cfg!(test) {
        Duration::from_millis(400)
    } else {
        Duration::from_secs(2)
    }
}

/// The app completed the handshake and closed the connection at once, before any request (on
/// HTTP/2, after its preface and settings), as an app that pins certificates does. One such close
/// is not a refusal (requests get cancelled), nor is that of a connection the app has to spare; a
/// few in a row on a host with none used in between are, like handshakes dropped in silence: the
/// host goes on the automatic bypass list and the reason is recorded once.
async fn closed_unused(ctx: &ConnCtx, offer: &Offer) {
    let given_up = offer.given_up();
    log::info!("{}: closed right after the handshake, no request ({given_up:?})", ctx.host);
    let GivenUp::Refused(drops) = given_up else { return };
    let ca_store = ENGINE.auto_bypass.lock().ca_store();
    ENGINE.add_auto_bypass(ctx.package(), &ctx.host);
    let st = store();
    let id = st.create(ctx.base_detail("TLS"));
    let detail = format!("{drops} connections closed right after the handshake, before any request");
    st.fail(id, ctx.rejection(&detail, ca_store));
}

// ---------------------------------------------------------------- HTTP

enum Sender {
    H1(client_h1::SendRequest<ProxyBody>),
    H2(client_h2::SendRequest<ProxyBody>),
}

/// The connection, unless the server has closed it. What the server sent by now (the first frames
/// of HTTP/2) is kept for whoever reads next.
async fn still_open(mut c: Connected) -> Option<Connected> {
    let mut early = Vec::new();
    let mut chunk = [0u8; 4096];
    let open = std::future::poll_fn(|cx| {
        while early.len() < 64 * 1024 {
            let mut buf = tokio::io::ReadBuf::new(&mut chunk);
            match std::pin::Pin::new(&mut c.io).poll_read(cx, &mut buf) {
                std::task::Poll::Pending => break,
                std::task::Poll::Ready(Ok(())) if !buf.filled().is_empty() => early.extend_from_slice(buf.filled()),
                std::task::Poll::Ready(_) => return std::task::Poll::Ready(false),
            }
        }
        std::task::Poll::Ready(true)
    })
    .await;
    if !open {
        return None;
    }
    if !early.is_empty() {
        c.io = Box::new(Prefixed::new(early, c.io));
    }
    Some(c)
}

struct Upstream {
    ctx: Arc<ConnCtx>,
    h2: bool,
    initial: AsyncMutex<Option<Connected>>,
    /// The connection requests go over now, and how it was made.
    sender: AsyncMutex<Option<(Sender, ConnInfo)>>,
}

impl Upstream {
    async fn connected(&self) -> std::io::Result<Connected> {
        let initial = self.initial.lock().await.take();
        if let Some(io) = initial {
            if let Some(io) = still_open(io).await {
                return Ok(io);
            }
        }
        connect_upstream(&self.ctx).await
    }

    /// Sends a request on the pooled connection. The lock is held only while the connection is
    /// readied, never while a request is held by intercept: the hold point is before this call.
    /// The flow `id` is told how the connection was made and when the request starts to go.
    ///
    /// The server may have closed the connection while it stood idle, or while the request was
    /// held: the one made before the app's handshake waits as long as its first request does. A
    /// request hyper hands back never left, so it goes once more, on a new connection.
    async fn send(&self, id: i64, mut req: Request<ProxyBody>) -> anyhow::Result<Response<Incoming>> {
        let mut again = true;
        loop {
            let mut guard = self.ready(id).await?;
            let refused = match guard.as_mut() {
                Some((Sender::H1(s), _)) => {
                    let fut = s.try_send_request(req);
                    drop(guard);
                    fut.await
                }
                Some((Sender::H2(s), _)) => {
                    let mut s = s.clone();
                    drop(guard);
                    s.try_send_request(req).await
                }
                None => anyhow::bail!("no upstream connection"),
            };
            let mut e = match refused {
                Ok(resp) => return Ok(resp),
                Err(e) => e,
            };
            match e.take_message() {
                Some(back) if again => req = back,
                _ => return Err(e.into_error().into()),
            }
            again = false;
        }
    }

    /// The connection for the next request: the one in use while the server keeps it, or a new one.
    async fn ready(&self, id: i64) -> anyhow::Result<tokio::sync::MutexGuard<'_, Option<(Sender, ConnInfo)>>> {
        let mut guard = self.sender.lock().await;
        let mut reused = true;
        for last in [false, true] {
            let usable = match guard.as_mut() {
                Some((Sender::H1(s), _)) => s.ready().await.is_ok(),
                Some((Sender::H2(s), _)) => s.ready().await.is_ok(),
                None => false,
            };
            if usable {
                break;
            }
            let Connected { io, info, .. } = self.connected().await?;
            let io = TokioIo::new(io);
            reused = false;
            let sender = if self.h2 {
                let (s, conn) = match client_h2::handshake(TokioExecutor::new(), io).await {
                    Ok(v) => v,
                    // The connection made ahead of the request may be gone by now.
                    Err(_) if !last => continue,
                    Err(e) => return Err(e.into()),
                };
                tokio::spawn(async move {
                    let _ = conn.await;
                });
                Sender::H2(s)
            } else {
                let (s, conn) = client_h1::Builder::new()
                    .preserve_header_case(true)
                    .handshake(io)
                    .await?;
                tokio::spawn(async move {
                    let _ = conn.with_upgrades().await;
                });
                Sender::H1(s)
            };
            *guard = Some((sender, info));
        }
        if let Some((_, info)) = guard.as_ref() {
            store().sending(id, info, reused);
        }
        Ok(guard)
    }
}

/// Serves the app's side of a connection until it ends; true when a request came on it. `offer` is
/// there when the app was shown our certificate.
async fn serve_http(client: BoxIo, ctx: Arc<ConnCtx>, initial: Option<Connected>, h2: bool, offer: Option<&Offer>) -> bool {
    let upstream = Arc::new(Upstream {
        ctx: ctx.clone(),
        h2,
        initial: AsyncMutex::new(initial),
        sender: AsyncMutex::new(None),
    });
    let used = Arc::new(std::sync::atomic::AtomicBool::new(false));
    let seen = used.clone();
    let svc = service_fn(move |req| {
        if !seen.swap(true, std::sync::atomic::Ordering::Relaxed) {
            if let Some(offer) = offer {
                offer.used();
            }
        }
        let upstream = upstream.clone();
        let ctx = ctx.clone();
        proxy_request(req, upstream, ctx)
    });
    let io = TokioIo::new(client);
    if h2 {
        let _ = server_h2::Builder::new(TokioExecutor::new()).serve_connection(io, svc).await;
    } else {
        let _ = server_h1::Builder::new()
            .preserve_header_case(true)
            .serve_connection(io, svc)
            .with_upgrades()
            .await;
    }
    used.load(std::sync::atomic::Ordering::Relaxed)
}

/// Drops an HTTP/1.1 offer to switch to h2c ("Upgrade: h2c" with HTTP2-Settings). The proxy keeps
/// HTTP/1.1 on both sides, and a server that took the offer would answer 101 and then talk HTTP/2,
/// which this connection cannot carry. A server may always ignore the offer (RFC 9110 7.8), so the
/// client simply goes on in HTTP/1.1.
fn strip_h2c_upgrade(headers: &mut http::HeaderMap) {
    let offers_h2c = headers
        .get_all(header::UPGRADE)
        .iter()
        .filter_map(|v| v.to_str().ok())
        .any(|v| v.split(',').any(|p| p.trim().eq_ignore_ascii_case("h2c")));
    if !offers_h2c {
        return;
    }
    headers.remove(header::UPGRADE);
    headers.remove("http2-settings");
    let kept: Vec<String> = headers
        .get_all(header::CONNECTION)
        .iter()
        .filter_map(|v| v.to_str().ok())
        .flat_map(|v| v.split(','))
        .map(str::trim)
        .filter(|t| !t.is_empty() && !t.eq_ignore_ascii_case("upgrade") && !t.eq_ignore_ascii_case("http2-settings"))
        .map(str::to_owned)
        .collect();
    headers.remove(header::CONNECTION);
    if !kept.is_empty() {
        if let Ok(v) = HeaderValue::from_str(&kept.join(", ")) {
            headers.insert(header::CONNECTION, v);
        }
    }
}

fn is_websocket(req: &Request<Incoming>) -> bool {
    req.version() == Version::HTTP_11
        && req
            .headers()
            .get(header::UPGRADE)
            .and_then(|v| v.to_str().ok())
            .is_some_and(|v| v.eq_ignore_ascii_case("websocket"))
}

/// The error of a request intercept aborted. On HTTP/2 hyper resets the stream with the reason it
/// finds in the error's sources: CANCEL, which clients (OkHttp) do not retry on their own, unlike
/// INTERNAL_ERROR or REFUSED_STREAM. On HTTP/1.1 the connection is closed.
#[derive(Debug)]
pub struct InterceptAbort(h2::Error);

impl InterceptAbort {
    fn new() -> Self {
        Self(h2::Error::from(h2::Reason::CANCEL))
    }
}

impl std::fmt::Display for InterceptAbort {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("request aborted by HttpSapsan intercept")
    }
}

impl std::error::Error for InterceptAbort {
    fn source(&self) -> Option<&(dyn std::error::Error + 'static)> {
        Some(&self.0)
    }
}

/// The host of an authority, without the port: `host`, `[v6]` (kept in brackets) or a bare IPv6
/// address (which has no port).
fn authority_host(authority: &str) -> &str {
    if authority.starts_with('[') {
        return authority.find(']').map(|i| &authority[..=i]).unwrap_or(authority);
    }
    match authority.rsplit_once(':') {
        Some((h, p)) if !h.contains(':') && p.chars().all(|c| c.is_ascii_digit()) => h,
        _ => authority,
    }
}

async fn proxy_request(
    mut req: Request<Incoming>,
    upstream: Arc<Upstream>,
    ctx: Arc<ConnCtx>,
) -> Result<Response<ProxyBody>, InterceptAbort> {
    let st = store();
    let websocket = is_websocket(&req);
    let client_upgrade = websocket.then(|| hyper::upgrade::on(&mut req));

    let authority = req
        .uri()
        .authority()
        .map(|a| a.to_string())
        .or_else(|| req.headers().get(header::HOST).and_then(|h| h.to_str().ok()).map(str::to_owned))
        .unwrap_or_else(|| {
            let default = if ctx.tls { 443 } else { 80 };
            if ctx.dst.port() == default {
                ctx.host.clone()
            } else {
                format!("{}:{}", ctx.host, ctx.dst.port())
            }
        });
    let path = req.uri().path_and_query().map(|p| p.as_str().to_owned()).unwrap_or_else(|| "/".into());
    let scheme = if ctx.tls { "https" } else { "http" };
    let url = format!("{scheme}://{authority}{path}");
    let host_only = authority_host(&authority).to_owned();

    let mut detail = ctx.base_detail(match req.version() {
        Version::HTTP_2 => "HTTP/2",
        _ if websocket => "WebSocket",
        _ => "HTTP/1.1",
    });
    detail.summary.method = req.method().to_string();
    detail.summary.host = host_only.clone();
    detail.summary.path = path.clone();
    detail.url = url.clone();
    detail.http_version = format!("{:?}", req.version());
    detail.request_headers = FlowStore::summary_headers(req.headers());
    let id = st.create(detail);

    let (mut parts, body) = req.into_parts();
    if !upstream.h2 && !websocket {
        strip_h2c_upgrade(&mut parts.headers);
    }
    parts.uri = if upstream.h2 {
        url.parse::<Uri>().unwrap_or(parts.uri)
    } else {
        path.parse::<Uri>().unwrap_or(parts.uri)
    };
    if upstream.h2 {
        parts.version = Version::HTTP_2;
    }
    // Rules name an IPv6 host without brackets.
    let host_bare = host_only.trim_start_matches('[').trim_end_matches(']').to_owned();
    // Mocks and rewrites: never on HttpSapsan's own traffic, hosts on the bypass list (plain
    // HTTP to them included: the list means "leave alone"), WebSocket handshakes or CONNECT.
    let mocks = ENGINE.mocks.snapshot().filter(|_| {
        !websocket
            && parts.method != http::Method::CONNECT
            && parts.extensions.get::<hyper::ext::Protocol>().is_none()
            && ctx.app.as_ref().is_none_or(|a| !crate::mock::is_own_package(&a.package))
            && !ENGINE.is_bypassed(ctx.package(), &host_bare)
    });
    let origin = format!("{scheme}://{authority}");
    let mcx = crate::mock::MockCtx {
        flow_id: id,
        app: ctx.app.as_ref().map(|a| a.package.as_str()),
        host: &host_bare,
        port: ctx.dst.port(),
        tls: ctx.tls,
        h2: upstream.h2,
        origin: &origin,
    };
    let mut fm = crate::mock::FlowMock::default();
    let mut url = url;
    // The first mock point: rewrite the request, before intercept holds it (it shows the
    // rewritten request).
    let body: ProxyBody = match &mocks {
        Some(m) => match crate::mock::rewrite_request(m, &mcx, &mut parts, body, &mut fm).await {
            Ok((body, new_url)) => {
                if let Some(u) = new_url {
                    url = u;
                }
                body
            }
            Err(()) => return Err(InterceptAbort::new()),
        },
        None => TeeBody::new(body, st.clone(), id, Part::Request).map_err(|e| Box::new(e) as crate::tee::BoxError).boxed(),
    };
    // The hold point: before the request goes to the server, and before the upstream lock.
    let (parts, body) = if ENGINE.intercept.enabled() {
        let cx = crate::intercept::HoldCtx {
            flow_id: id,
            app: ctx.app.clone(),
            host: host_bare.clone(),
            port: ctx.dst.port(),
            tls: ctx.tls,
            h2: upstream.h2,
            websocket,
            url: url.clone(),
            protocol: if upstream.h2 { "HTTP/2" } else if websocket { "WebSocket" } else { "HTTP/1.1" }.into(),
        };
        match ENGINE.intercept.process(cx, parts, body).await {
            crate::intercept::Processed::Send(parts, body) => (parts, body),
            crate::intercept::Processed::Respond(r) => return Ok(r),
            crate::intercept::Processed::Abort => return Err(InterceptAbort::new()),
        }
    } else {
        (parts, body)
    };
    let head = parts.method == http::Method::HEAD;
    // The second mock point: answer by the rule, the server is not called (intercept has held
    // the request already, if a rule of its said so).
    let response_rule = match &mocks {
        Some(m) => {
            if let Some(rule) = crate::mock::find(m, crate::api::model::MockAction::Mock, &mcx, &parts) {
                return Ok(crate::mock::serve_mock(rule, &mcx, body, &mut fm).await);
            }
            crate::mock::find(m, crate::api::model::MockAction::RewriteResponse, &mcx, &parts)
        }
        None => None,
    };
    let out = Request::from_parts(parts, body);

    let mut resp = match upstream.send(id, out).await {
        Ok(r) => r,
        Err(e) => {
            st.fail(id, format!("Upstream: {e}"));
            let mut r = Response::new(full(format!("HttpSapsan: upstream error: {e}\n")));
            *r.status_mut() = StatusCode::BAD_GATEWAY;
            r.headers_mut().insert(header::CONTENT_TYPE, HeaderValue::from_static("text/plain"));
            return Ok(r);
        }
    };

    let status = resp.status();
    let content_type = resp
        .headers()
        .get(header::CONTENT_TYPE)
        .and_then(|v| v.to_str().ok())
        .map(str::to_owned);
    st.update(id, |r| {
        r.detail.summary.status = Some(status.as_u16() as i32);
        r.detail.summary.content_type = content_type;
        r.detail.response_reason = status.canonical_reason().map(str::to_owned);
        r.detail.response_headers = FlowStore::summary_headers(resp.headers());
        r.answered();
    });

    if status == StatusCode::SWITCHING_PROTOCOLS {
        if let Some(client_upgrade) = client_upgrade {
            let up_upgrade = hyper::upgrade::on(&mut resp);
            tokio::spawn(async move {
                if let (Ok(c), Ok(u)) = (client_upgrade.await, up_upgrade.await) {
                    crate::ws::relay(TokioIo::new(c), TokioIo::new(u), id).await;
                }
                store().finish(id);
            });
        }
        let (parts, _) = resp.into_parts();
        return Ok(Response::from_parts(parts, crate::tee::empty()));
    }

    let (parts, body) = resp.into_parts();
    // The third mock point: rewrite the response.
    if let Some(rule) = response_rule {
        return Ok(crate::mock::rewrite_response(rule, &mcx, head, parts, body, &mut fm).await);
    }
    // The delay of a request rule.
    fm.delay().await;
    let body = TeeBody::new(body, st, id, Part::Response)
        .map_err(|e| Box::new(e) as crate::tee::BoxError)
        .boxed();
    Ok(Response::from_parts(parts, body))
}

// ---------------------------------------------------------------- raw relay

async fn relay_raw<S>(
    client: S,
    prefix: Vec<u8>,
    ctx: ConnCtx,
    protocol: &str,
    note: Option<&str>,
    record: bool,
    stop: Option<watch::Receiver<bool>>,
    opened: Option<TcpStream>,
) where
    S: AsyncRead + AsyncWrite + Unpin + Send + 'static,
{
    let connect = async {
        match opened {
            Some(up) => Ok(up),
            None => TcpStream::connect(ctx.dst).await,
        }
    };
    if !record {
        if let Ok(Ok(mut up)) = tokio::time::timeout(CONNECT_TIMEOUT, connect).await {
            let _ = up.set_nodelay(true);
            if prefix.is_empty() || up.write_all(&prefix).await.is_ok() {
                let mut client = client;
                let _ = tokio::io::copy_bidirectional(&mut client, &mut up).await;
            }
        }
        return;
    }
    let st = store();
    let mut detail = ctx.base_detail(protocol);
    detail.summary.scheme = if ctx.tls { "tls" } else { "tcp" }.into();
    detail.summary.method = "".into();
    if let Some(note) = note {
        detail.summary.path = format!("({note})");
    }
    let id = st.create(detail);
    let mut info = ConnInfo { dns_ms: crate::dns::take_lookup(&ctx.host), ..Default::default() };
    let at = Instant::now();
    let up = match tokio::time::timeout(CONNECT_TIMEOUT, connect).await {
        Ok(Ok(s)) => s,
        Ok(Err(e)) => return st.fail(id, format!("Cannot reach the server: {e}")),
        Err(_) => return st.fail(id, "Connect timeout"),
    };
    info.connect_ms = ms_since(at);
    st.update(id, |r| info.describe(&mut r.detail, false));
    let _ = up.set_nodelay(true);
    let seen = st.clone();
    let mut up = HelloTap::new(up, ctx.tls.then_some(move |hello: crate::tls_hello::ServerHello| {
        seen.update(id, |r| {
            r.detail.tls_version = Some(hello.version);
            r.detail.tls_cipher = Some(hello.cipher);
            r.detail.tls_alpn = hello.alpn;
        })
    }));
    if !prefix.is_empty() && up.write_all(&prefix).await.is_err() {
        return st.fail(id, "Write failed");
    }
    let mut client = client;
    let result = match stop {
        Some(mut stop) => tokio::select! {
            r = tokio::io::copy_bidirectional(&mut client, &mut up) => r,
            _ = stop.changed() => Ok((0, 0)),
        },
        None => tokio::io::copy_bidirectional(&mut client, &mut up).await,
    };
    let (sent, received) = result.unwrap_or((0, 0));
    st.update(id, |r| {
        r.detail.summary.request_size = sent as i64 + prefix.len() as i64;
        r.detail.summary.response_size = received as i64;
    });
    st.finish(id);
}

async fn relay_decrypted<S>(mut client: S, mut upstream: Connected, ctx: Arc<ConnCtx>)
where
    S: AsyncRead + AsyncWrite + Unpin + Send + 'static,
{
    let st = store();
    let mut detail = ctx.base_detail("TLS (not HTTP)");
    detail.summary.scheme = "tls".into();
    upstream.info.describe(&mut detail, false);
    let id = st.create(detail);
    let (sent, received) = tokio::io::copy_bidirectional(&mut client, &mut upstream.io)
        .await
        .unwrap_or((0, 0));
    st.update(id, |r| {
        r.detail.summary.request_size = sent as i64;
        r.detail.summary.response_size = received as i64;
    });
    st.finish(id);
}

#[allow(dead_code)]
fn headers_vec(map: &http::HeaderMap) -> Vec<Header> {
    FlowStore::summary_headers(map)
}

#[allow(dead_code)]
async fn collect(body: Incoming) -> Bytes {
    body.collect().await.map(|c| c.to_bytes()).unwrap_or_default()
}

/// The start of the error of a handshake the app dropped without saying why; the clients find it
/// by these words.
pub(crate) const HANDSHAKE_DROPPED: &str = "The app closed the connection during the TLS handshake without refusing the certificate";

/// The app answered our certificate with an alert about it (unknown CA, bad or unknown
/// certificate and the like), as TLS clients do when they do not trust it. Anything else (the
/// connection closed or reset, a timeout, another alert) is not a refusal by itself.
fn refused_certificate(e: &std::io::Error) -> bool {
    use rustls::AlertDescription as A;
    let Some(rustls::Error::AlertReceived(alert)) = e.get_ref().and_then(|i| i.downcast_ref::<rustls::Error>()) else {
        return false;
    };
    matches!(
        alert,
        A::BadCertificate
            | A::UnsupportedCertificate
            | A::CertificateRevoked
            | A::CertificateExpired
            | A::CertificateUnknown
            | A::UnknownCA
            | A::AccessDenied
            | A::BadCertificateStatusResponse
            | A::CertificateRequired
    )
}

/// The error of a connection on which the app refused the HttpSapsan certificate. The clients
/// find it by its first words and tell the reason by a mark: with the CA in the system store,
/// pinning, unless Android 17 misses its logs (ct.rs); in no store, the certificate is not installed; otherwise (the user store, or no
/// state reported) apps that do not trust user certificates.
pub(crate) fn rejection_text(error: &str, store: CaStore) -> String {
    match store {
        CaStore::System => format!(
            "The app rejected the HttpSapsan certificate ({error}) although it is in the system store: the app most likely pins certificates. The host is now tunnelled without decryption."
        ),
        CaStore::NoLogs => format!(
            "The app rejected the HttpSapsan certificate ({error}): it is in the system store, but Android 17 does not know its transparency logs. Install the certificate again. The host is now tunnelled without decryption."
        ),
        CaStore::None => format!(
            "The app rejected the HttpSapsan certificate ({error}): it is not installed on the phone, so no app trusts it. The host is now tunnelled without decryption."
        ),
        CaStore::User | CaStore::Unknown => format!(
            "The app rejected the HttpSapsan certificate ({error}). Most apps do not trust a certificate in the user store; others pin certificates. The host is now tunnelled without decryption."
        ),
    }
}

#[cfg(test)]
mod tests {
    use super::{refused_certificate, rejection_text};

    #[test]
    fn only_certificate_alerts_are_refusals() {
        let alert = |a| std::io::Error::new(std::io::ErrorKind::InvalidData, rustls::Error::AlertReceived(a));
        assert!(refused_certificate(&alert(rustls::AlertDescription::UnknownCA)));
        assert!(refused_certificate(&alert(rustls::AlertDescription::CertificateUnknown)));
        assert!(refused_certificate(&alert(rustls::AlertDescription::BadCertificate)));
        assert!(!refused_certificate(&alert(rustls::AlertDescription::UserCanceled)));
        assert!(!refused_certificate(&alert(rustls::AlertDescription::CloseNotify)));
        assert!(!refused_certificate(&std::io::Error::new(std::io::ErrorKind::UnexpectedEof, "tls handshake eof")));
        assert!(!refused_certificate(&std::io::Error::from(std::io::ErrorKind::ConnectionReset)));
    }
    use crate::engine::CaStore;

    #[test]
    fn rejection_names_the_likely_reason() {
        // The clients recognise the error by its first words and read the reason in brackets.
        let prefix = "The app rejected the HttpSapsan certificate (bad cert)";
        let user = rejection_text("bad cert", CaStore::User);
        let system = rejection_text("bad cert", CaStore::System);
        let none = rejection_text("bad cert", CaStore::None);
        assert!(user.starts_with(prefix) && system.starts_with(prefix) && none.starts_with(prefix));
        assert!(user.contains("user store") && !user.contains("system store"));
        assert!(system.contains("although it is in the system store"));
        let logs = rejection_text("bad cert", CaStore::NoLogs);
        assert!(logs.starts_with(prefix) && logs.contains("does not know its transparency logs"));
        assert!(!logs.contains("although") && !logs.contains("not installed") && !logs.contains("pins"));
        // Not installed anywhere: neither store is named as the reason.
        assert!(none.contains("it is not installed") && !none.contains("store"));
        assert_eq!(rejection_text("bad cert", CaStore::Unknown), user);
    }
}

/// An app's TLS connections through `handle_tcp`, with a local TLS server behind it.
#[cfg(test)]
mod app_tls_tests {
    use super::*;
    use crate::engine::{spare_max, SILENT_REFUSAL_DROPS};
    use crate::android::test_host::{set_app, set_trust};
    use crate::ca::CertAuthority;
    use tokio::net::TcpListener;

    const HOST: &str = "app.test";

    /// The test's own server ("the real one", with its own CA) and the engine's CA, set once.
    async fn setup() -> (SocketAddr, Arc<CertAuthority>, Arc<CertAuthority>) {
        let _ = rustls::crypto::ring::default_provider().install_default();
        let dir = std::env::temp_dir().join(format!("httpsapsan-tls-{}", std::process::id()));
        let real = Arc::new(CertAuthority::load_or_create(&dir.join("real")).unwrap());
        let ours = Arc::new(CertAuthority::load_or_create(&dir.join("ours")).unwrap());
        *ENGINE.ca.write() = Some(ours.clone());
        let mut server = ServerConfig::builder()
            .with_no_client_auth()
            .with_cert_resolver(Arc::new(FixedCert(real.leaf_for(HOST).unwrap())));
        // Chosen only when the app offers them: a client without ALPN gets none, as before.
        server.alpn_protocols = vec![b"h2".to_vec(), b"http/1.1".to_vec()];
        let acceptor = TlsAcceptor::from(Arc::new(server));
        let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let dst = listener.local_addr().unwrap();
        tokio::spawn(async move {
            while let Ok((tcp, _)) = listener.accept().await {
                let acceptor = acceptor.clone();
                tokio::spawn(async move {
                    if let Ok(mut tls) = acceptor.accept(tcp).await {
                        if tls.get_ref().1.alpn_protocol() == Some(b"h2") {
                            let answer = service_fn(|_| async { Ok::<_, std::convert::Infallible>(Response::new(full("ok"))) });
                            let _ = server_h2::Builder::new(TokioExecutor::new()).serve_connection(TokioIo::new(tls), answer).await;
                            return;
                        }
                        let mut buf = [0u8; 1024];
                        while matches!(tls.read(&mut buf).await, Ok(n) if n > 0) {}
                    }
                });
            }
        });
        (dst, real, ours)
    }

    /// One connection of an app that trusts `ca` only: whether the handshake went through.
    async fn handshake(dst: SocketAddr, ca: &CertAuthority) -> bool {
        let mut roots = rustls::RootCertStore::empty();
        roots.add(rustls::pki_types::CertificateDer::from(ca.cert_der.to_vec())).unwrap();
        let cfg = rustls::ClientConfig::builder().with_root_certificates(roots).with_no_client_auth();
        let (app, proxy) = tokio::io::duplex(1 << 16);
        tokio::spawn(handle_tcp(proxy, "127.0.0.1:3".parse().unwrap(), dst));
        let name = ServerName::try_from(HOST).unwrap();
        let connected =
            tokio::time::timeout(Duration::from_secs(8), TlsConnector::from(Arc::new(cfg)).connect(name, app))
                .await
                .expect("the handshake ended");
        match connected {
            // Kept for a while, as an app keeps a connection it means to use: closed at once it
            // would look like a failed pin check.
            Ok(tls) => {
                tokio::spawn(async move {
                    tokio::time::sleep(unused_close_max() * 2).await;
                    drop(tls);
                });
                true
            }
            Err(_) => false,
        }
    }

    /// One connection of an app that trusts `ca`, completes the handshake and then does what
    /// `then` says: closes after a moment (a failed pin check: the handshake is over on both
    /// sides by then), closes after `Hold`, or sends bytes.
    enum Then {
        FailPins,
        /// The same over HTTP/2: the preface and the settings are out before the pins fail.
        FailPinsH2,
        Hold(Duration),
        Send,
    }

    /// What a pin check takes: enough for the proxy to see the handshake through.
    const PIN_CHECK: Duration = Duration::from_millis(60);

    type AppTls = tokio_rustls::client::TlsStream<tokio::io::DuplexStream>;

    /// The handshake of such a connection; what serves it on the proxy's side comes along.
    async fn open_with(dst: SocketAddr, ca: &CertAuthority, h2: bool) -> (AppTls, tokio::task::JoinHandle<()>) {
        let mut roots = rustls::RootCertStore::empty();
        roots.add(rustls::pki_types::CertificateDer::from(ca.cert_der.to_vec())).unwrap();
        let mut cfg = rustls::ClientConfig::builder().with_root_certificates(roots).with_no_client_auth();
        if h2 {
            cfg.alpn_protocols = vec![b"h2".to_vec()];
        }
        let (app, proxy) = tokio::io::duplex(1 << 16);
        let served = tokio::spawn(handle_tcp(proxy, "127.0.0.1:3".parse().unwrap(), dst));
        let name = ServerName::try_from(HOST).unwrap();
        let tls = tokio::time::timeout(Duration::from_secs(8), TlsConnector::from(Arc::new(cfg)).connect(name, app))
            .await
            .expect("the handshake ended")
            .expect("our certificate is trusted");
        (tls, served)
    }

    async fn close(mut tls: AppTls, served: tokio::task::JoinHandle<()>) {
        let _ = tls.shutdown().await;
        drop(tls);
        tokio::time::timeout(Duration::from_secs(3), served).await.expect("ends with the app").unwrap();
    }

    async fn connection(dst: SocketAddr, ca: &CertAuthority, then: Then) {
        let (mut tls, served) = open_with(dst, ca, matches!(then, Then::FailPinsH2)).await;
        match then {
            Then::FailPins => tokio::time::sleep(PIN_CHECK).await,
            Then::FailPinsH2 => {
                assert_eq!(tls.get_ref().1.alpn_protocol(), Some(&b"h2"[..]), "HTTP/2 was agreed on");
                // The client preface and an empty SETTINGS frame, and no request after them.
                tls.write_all(b"PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n\x00\x00\x00\x04\x00\x00\x00\x00\x00").await.unwrap();
                tls.flush().await.unwrap();
                tokio::time::sleep(PIN_CHECK).await;
            }
            Then::Hold(d) => tokio::time::sleep(d).await,
            Then::Send => {
                // Not HTTP, so it is relayed as it is and leaves no request waiting for an answer.
                tls.write_all(b"\x00\x01ping").await.unwrap();
                tls.flush().await.unwrap();
                tokio::time::sleep(Duration::from_millis(50)).await;
            }
        }
        close(tls, served).await;
    }

    async fn last_error(package: &str) -> String {
        for _ in 0..200 {
            let all = ENGINE.store.all_summaries();
            let mine = all.iter().rev().find(|s| s.app.as_ref().is_some_and(|a| a.package == package));
            if let Some(e) = mine.and_then(|s| s.error.clone()) {
                return e;
            }
            tokio::time::sleep(Duration::from_millis(10)).await;
        }
        panic!("no failed flow of {package}");
    }

    async fn last_flow(package: &str, ready: impl Fn(&FlowDetail) -> bool) -> FlowDetail {
        for _ in 0..200 {
            let all = ENGINE.store.all_summaries();
            let mine = all.iter().rev().find(|s| s.app.as_ref().is_some_and(|a| a.package == package));
            if let Some(d) = mine.and_then(|s| ENGINE.store.detail(s.id)).filter(&ready) {
                return d;
            }
            tokio::time::sleep(Duration::from_millis(10)).await;
        }
        panic!("no such flow of {package}");
    }

    /// The same for HTTPS: a decrypted connection first used after a long silence.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_decrypted_connection_opened_ahead_is_read_as_http() {
        let _s = crate::intercept::TEST_SERIAL.lock().await;
        let saved = ENGINE.settings.read().clone();
        ENGINE.apply_settings(crate::api::model::CoreSettings { upstream_insecure: true, ..saved.clone() });
        let (dst, _real, ours) = setup().await;
        ENGINE.auto_bypass.lock().forget(None, None);
        let app = "test.tls.ahead";
        set_app(dst, app);
        let (mut tls, served) = open_with(dst, &ours, false).await;
        tokio::time::sleep(kept_unused() + Duration::from_millis(300)).await;
        tls.write_all(b"GET /ahead HTTP/1.1\r\nhost: app.test\r\n\r\n").await.unwrap();
        tls.flush().await.unwrap();
        let d = last_flow(app, |d| d.summary.path == "/ahead").await;
        assert_eq!(d.summary.method, "GET");
        drop(tls);
        let _ = tokio::time::timeout(Duration::from_secs(3), served).await;
        ENGINE.auto_bypass.lock().forget(None, None);
        ENGINE.apply_settings(saved);
    }

    /// The server's choice of TLS is told for a decrypted connection, a refused one and a tunnel.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn the_tls_the_server_chose_is_told() {
        let _s = crate::intercept::TEST_SERIAL.lock().await;
        let saved = ENGINE.settings.read().clone();
        ENGINE.apply_settings(crate::api::model::CoreSettings { upstream_insecure: true, ..saved.clone() });
        let (dst, real, ours) = setup().await;
        ENGINE.auto_bypass.lock().forget(None, None);
        let app = "test.tls.told";
        set_app(dst, app);
        let told = |d: &FlowDetail| {
            assert_eq!(d.tls_version.as_deref(), Some("TLS 1.3"));
            assert!(d.tls_cipher.as_deref().is_some_and(|c| c.starts_with("TLS_") && c.contains("_SHA")), "{:?}", d.tls_cipher);
            assert!(d.timings.as_ref().is_some_and(|t| t.connect_ms.is_some() && !t.reused));
        };
        connection(dst, &ours, Then::Send).await;
        let d = last_flow(app, |d| d.summary.protocol == "TLS (not HTTP)").await;
        told(&d);
        assert!(d.timings.unwrap().tls_ms.is_some());
        // Refused: the app trusts another CA.
        assert!(!handshake(dst, &real).await);
        told(&last_flow(app, |d| d.summary.error.is_some()).await);
        // And let through: the hello is read on its way, the handshake is the app's own.
        ENGINE.settings.write().bypass_hosts = vec![HOST.into()];
        assert!(handshake(dst, &real).await);
        let d = last_flow(app, |d| d.summary.protocol == "TLS tunnel" && d.tls_version.is_some()).await;
        told(&d);
        assert_eq!(d.timings.unwrap().tls_ms, None);
        ENGINE.auto_bypass.lock().forget(None, None);
        ENGINE.apply_settings(saved);
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn an_app_that_would_refuse_the_certificate_is_tunnelled_from_the_start() {
        let _s = crate::intercept::TEST_SERIAL.lock().await;
        let saved = ENGINE.settings.read().clone();
        ENGINE.apply_settings(crate::api::model::CoreSettings { upstream_insecure: true, ..saved.clone() });
        let (dst, real, ours) = setup().await;
        *ENGINE.auto_bypass.lock() = Default::default();
        ENGINE.note_ca_trust("abcd1234:user");
        let failures = |app: &str| {
            ENGINE.store.all_summaries().iter().filter(|s| s.app.as_ref().is_some_and(|a| a.package == app) && s.error.is_some()).count()
        };

        // Its settings allow only the system's certificates: no connection is lost on trying.
        let app = "test.trust.no";
        set_app(dst, app);
        set_trust(app, "no +other.test");
        assert!(handshake(dst, &real).await, "tunnelled to the real server");
        assert_eq!(failures(app), 0);
        assert!(!ENGINE.is_auto_bypassed(app, HOST), "nothing refused: not on the list");
        // With the list of refusals turned off, every connection is tried.
        ENGINE.settings.write().auto_bypass = false;
        assert!(handshake(dst, &ours).await);
        ENGINE.settings.write().auto_bypass = true;

        // An app that allows the user's certificates for this host, and one nothing is known of.
        let app = "test.trust.host";
        set_app(dst, app);
        set_trust(app, &format!("no +{HOST}"));
        assert!(handshake(dst, &ours).await);
        set_app(dst, "test.trust.unknown");
        assert!(handshake(dst, &ours).await);

        // The certificate in no store: nobody trusts it, whatever the settings say.
        ENGINE.note_ca_trust("abcd1234:");
        set_app(dst, app);
        assert!(handshake(dst, &real).await);
        set_app(dst, "test.trust.maybe");
        set_trust("test.trust.maybe", "maybe");
        assert!(handshake(dst, &real).await);
        // Except in a build that carries it.
        set_app(dst, "test.trust.own");
        set_trust("test.trust.own", "own");
        assert!(handshake(dst, &ours).await);
        ENGINE.note_ca_trust("abcd1234:user");
        set_app(dst, "test.trust.maybe");
        assert!(handshake(dst, &ours).await, "only trying tells");
        // In the system store the forecast is void: it speaks of the user store.
        ENGINE.note_ca_trust("abcd1234:system");
        set_app(dst, "test.trust.no");
        assert!(handshake(dst, &ours).await);

        *ENGINE.auto_bypass.lock() = Default::default();
        *ENGINE.ca.write() = None;
        ENGINE.apply_settings(saved);
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn closing_right_after_the_handshake_counts_as_pinning() {
        let _s = crate::intercept::TEST_SERIAL.lock().await;
        let saved = ENGINE.settings.read().clone();
        ENGINE.apply_settings(crate::api::model::CoreSettings { upstream_insecure: true, ..saved.clone() });
        let (dst, real, ours) = setup().await;
        ENGINE.auto_bypass.lock().forget(None, None);
        // An app that trusts our certificate chain but pins (OkHttp checks
        // pins after the handshake and closes without an alert).
        let app = "test.pin.after";
        set_app(dst, app);
        let failures = || {
            ENGINE.store.all_summaries().iter().filter(|s| s.app.as_ref().is_some_and(|a| a.package == app) && s.error.is_some()).count()
        };

        // Two closes and then a connection the app uses: not a refusal, and nothing is listed.
        connection(dst, &ours, Then::FailPins).await;
        connection(dst, &ours, Then::FailPins).await;
        connection(dst, &ours, Then::Send).await;
        connection(dst, &ours, Then::FailPins).await;
        connection(dst, &ours, Then::FailPins).await;
        assert!(!ENGINE.is_auto_bypassed(app, HOST));
        // A connection given up later, unused, says nothing either way.
        connection(dst, &ours, Then::Hold(unused_close_max() * 2)).await;
        assert!(!ENGINE.is_auto_bypassed(app, HOST));
        let listed: Vec<String> = ENGINE
            .store
            .all_summaries()
            .iter()
            .filter(|s| s.app.as_ref().is_some_and(|a| a.package == app))
            .map(|s| format!("{} {:?}", s.protocol, s.error))
            .collect();
        assert_eq!(failures(), 0, "{listed:#?}");

        // The third close in a row: the host is tunnelled from now on and the reason told once.
        connection(dst, &ours, Then::FailPins).await;
        assert!(ENGINE.is_auto_bypassed(app, HOST));
        let e = last_error(app).await;
        assert!(e.starts_with("The app rejected the HttpSapsan certificate (3 connections closed right after the handshake"), "{e}");
        assert_eq!(failures(), 1);
        assert!(handshake(dst, &real).await, "tunnelled to the real server");

        // HTTP/2: what the app sent before its pins failed is no request, so it counts the same.
        ENGINE.auto_bypass.lock().forget(None, None);
        let app = "test.pin.h2";
        set_app(dst, app);
        for _ in 0..SILENT_REFUSAL_DROPS - 1 {
            connection(dst, &ours, Then::FailPinsH2).await;
        }
        assert!(!ENGINE.is_auto_bypassed(app, HOST));
        connection(dst, &ours, Then::FailPinsH2).await;
        assert!(ENGINE.is_auto_bypassed(app, HOST));
        let e = last_error(app).await;
        assert!(e.starts_with("The app rejected the HttpSapsan certificate (3 connections closed right after the handshake"), "{e}");

        ENGINE.auto_bypass.lock().forget(None, None);
        *ENGINE.ca.write() = None;
        ENGINE.apply_settings(saved);
    }

    type AppH2 = client_h2::SendRequest<ProxyBody>;
    type Opened = (AppTls, tokio::task::JoinHandle<()>);

    /// Runs a test with the engine decrypting what goes to the server of [`setup`].
    async fn decrypting(test: impl AsyncFnOnce(SocketAddr, Arc<CertAuthority>)) {
        let _s = crate::intercept::TEST_SERIAL.lock().await;
        let saved = ENGINE.settings.read().clone();
        ENGINE.apply_settings(crate::api::model::CoreSettings { upstream_insecure: true, ..saved.clone() });
        let (dst, _real, ours) = setup().await;
        ENGINE.auto_bypass.lock().forget(None, None);
        test(dst, ours).await;
        ENGINE.auto_bypass.lock().forget(None, None);
        *ENGINE.ca.write() = None;
        ENGINE.apply_settings(saved);
    }

    /// Connections an HTTP/2 client opens for requests that start together, one each.
    async fn open_together(dst: SocketAddr, ca: &Arc<CertAuthority>, n: usize) -> Vec<Opened> {
        let opening: Vec<_> = (0..n)
            .map(|_| {
                let ca = ca.clone();
                tokio::spawn(async move { open_with(dst, &ca, true).await })
            })
            .collect();
        let mut open = Vec::new();
        for one in opening {
            open.push(one.await.unwrap());
        }
        open
    }

    /// The one the client keeps, for all of its requests.
    async fn keep((tls, _served): Opened) -> AppH2 {
        let (requests, conn) = client_h2::handshake(TokioExecutor::new(), TokioIo::new(tls)).await.unwrap();
        tokio::spawn(conn);
        requests
    }

    async fn get(kept: &mut AppH2) {
        let request = Request::get(format!("https://{HOST}/image")).body(crate::tee::empty()).unwrap();
        let answer = tokio::time::timeout(Duration::from_secs(5), kept.send_request(request)).await.expect("answered");
        assert_eq!(answer.unwrap().status(), StatusCode::OK);
    }

    /// The others: closed with the preface and the settings out and no request.
    async fn close_unused(mut open: Vec<Opened>) {
        for (tls, _) in &mut open {
            tls.write_all(b"PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n\x00\x00\x00\x04\x00\x00\x00\x00\x00").await.unwrap();
            tls.flush().await.unwrap();
        }
        tokio::time::sleep(PIN_CHECK).await;
        for (tls, served) in open {
            close(tls, served).await;
        }
    }

    /// A connection of an app, with the first bytes of its handshake out.
    async fn begin(dst: SocketAddr, ca: &CertAuthority) -> (tokio::io::DuplexStream, tokio::task::JoinHandle<()>) {
        let mut roots = rustls::RootCertStore::empty();
        roots.add(rustls::pki_types::CertificateDer::from(ca.cert_der.to_vec())).unwrap();
        let cfg = rustls::ClientConfig::builder().with_root_certificates(roots).with_no_client_auth();
        let mut tls = rustls::ClientConnection::new(Arc::new(cfg), ServerName::try_from(HOST).unwrap()).unwrap();
        let mut hello = Vec::new();
        tls.write_tls(&mut hello).unwrap();
        let (mut app, proxy) = tokio::io::duplex(1 << 16);
        let served = tokio::spawn(handle_tcp(proxy, "127.0.0.1:3".parse().unwrap(), dst));
        app.write_all(&hello).await.unwrap();
        (app, served)
    }

    /// An app that drops the connection when it sees our certificate, with no alert.
    async fn drop_handshake(dst: SocketAddr, ca: &CertAuthority) {
        let (mut app, served) = begin(dst, ca).await;
        assert!(app.read(&mut [0u8; 1024]).await.unwrap() > 0, "our certificate came");
        drop(app);
        tokio::time::timeout(Duration::from_secs(3), served).await.expect("ends with the app").unwrap();
    }

    fn errors(package: &str) -> Vec<String> {
        let all = ENGINE.store.all_summaries();
        all.into_iter().filter(|s| s.app.as_ref().is_some_and(|a| a.package == package)).filter_map(|s| s.error).collect()
    }

    const NONE: [&str; 0] = [];

    /// OkHttp loads six pictures in four threads: four connections at once, one of them used.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn spare_connections_are_not_refusals() {
        decrypting(async |dst, ours| {
            let app = "test.spare.after";
            set_app(dst, app);
            // Every screen of the app does so.
            for _ in 0..2 {
                let mut open = open_together(dst, &ours, 4).await;
                let mut kept = keep(open.remove(0)).await;
                get(&mut kept).await;
                close_unused(open).await;
                assert!(!ENGINE.is_auto_bypassed(app, HOST), "{:?}", errors(app));
                get(&mut kept).await;
            }
            assert_eq!(errors(app), NONE);
        })
        .await;
    }

    /// The first request comes when the others are closed already.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn spare_connections_closed_before_the_first_request_are_not_refusals() {
        decrypting(async |dst, ours| {
            let app = "test.spare.before";
            set_app(dst, app);
            let mut open = open_together(dst, &ours, 6).await;
            let kept = open.remove(0);
            close_unused(open).await;
            get(&mut keep(kept).await).await;
            assert!(!ENGINE.is_auto_bypassed(app, HOST), "{:?}", errors(app));
            assert_eq!(errors(app), NONE);
        })
        .await;
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn handshakes_dropped_beside_a_connection_in_use_are_not_refusals() {
        decrypting(async |dst, ours| {
            let app = "test.drop.beside";
            set_app(dst, app);
            let mut kept = keep(open_with(dst, &ours, true).await).await;
            get(&mut kept).await;
            for _ in 0..SILENT_REFUSAL_DROPS + 1 {
                drop_handshake(dst, &ours).await;
            }
            assert!(!ENGINE.is_auto_bypassed(app, HOST));
            assert!(errors(app).iter().all(|e| e.starts_with(HANDSHAKE_DROPPED)), "{:?}", errors(app));

            // With none in use they are.
            let app = "test.drop.all";
            set_app(dst, app);
            for _ in 0..SILENT_REFUSAL_DROPS {
                assert!(!ENGINE.is_auto_bypassed(app, HOST));
                drop_handshake(dst, &ours).await;
            }
            assert!(ENGINE.is_auto_bypassed(app, HOST));
            let e = last_error(app).await;
            assert!(e.starts_with("The app rejected the HttpSapsan certificate (3 handshakes dropped in a row"), "{e}");
        })
        .await;
    }

    /// Search as you type on a slow network: the app cancels each request for the next one while the
    /// server is still asked. It has not seen our certificate, so it has not refused it.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn requests_cancelled_before_the_certificate_are_not_refusals() {
        decrypting(async |dst, ours| {
            let app = "test.cancel.early";
            let server = TcpListener::bind("127.0.0.1:0").await.unwrap();
            let slow = server.local_addr().unwrap();
            set_app(slow, app);
            for _ in 0..SILENT_REFUSAL_DROPS + 1 {
                let (request, served) = begin(slow, &ours).await;
                let (mut asked, _) = server.accept().await.unwrap();
                drop(request);
                // Only now the server answers.
                tokio::spawn(async move {
                    let mut answer = TcpStream::connect(dst).await.unwrap();
                    let _ = tokio::io::copy_bidirectional(&mut asked, &mut answer).await;
                });
                tokio::time::timeout(Duration::from_secs(3), served).await.expect("ends with the app").unwrap();
                assert!(!ENGINE.is_auto_bypassed(app, HOST), "{:?}", errors(app));
            }
            // Each is told as a dropped handshake.
            let e = errors(app);
            assert_eq!(e.len() as u32, SILENT_REFUSAL_DROPS + 1, "{e:?}");
            assert!(e.iter().all(|e| e.starts_with(HANDSHAKE_DROPPED)), "{e:?}");
        })
        .await;
    }

    /// An app with two clients of which one pins, on the same host: the connection of the other is
    /// in use all the time, and the refusals are found all the same.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_client_that_pins_is_found_beside_one_that_does_not() {
        decrypting(async |dst, ours| {
            let app = "test.pin.beside";
            set_app(dst, app);
            let mut other = keep(open_with(dst, &ours, true).await).await;
            get(&mut other).await;
            let begun = Instant::now();
            while begun.elapsed() <= spare_max() {
                get(&mut other).await;
                tokio::time::sleep(Duration::from_millis(50)).await;
            }
            for _ in 0..SILENT_REFUSAL_DROPS {
                assert!(!ENGINE.is_auto_bypassed(app, HOST));
                connection(dst, &ours, Then::FailPinsH2).await;
                get(&mut other).await;
            }
            assert!(ENGINE.is_auto_bypassed(app, HOST));
            let e = errors(app);
            assert_eq!(e.len(), 1, "{e:?}");
            assert!(e[0].starts_with("The app rejected the HttpSapsan certificate (3 connections closed right after the handshake"), "{e:?}");
        })
        .await;
    }

    /// An app that pins and opens several connections at once: the last one closed decides, and
    /// the reason is told once.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn connections_refused_together_count_as_pinning() {
        decrypting(async |dst, ours| {
            let app = "test.pin.together";
            set_app(dst, app);
            close_unused(open_together(dst, &ours, 4).await).await;
            assert!(ENGINE.is_auto_bypassed(app, HOST));
            let e = errors(app);
            assert_eq!(e.len(), 1, "{e:?}");
            assert!(e[0].starts_with("The app rejected the HttpSapsan certificate (4 connections closed right after the handshake"), "{e:?}");
        })
        .await;
    }
}

/// Intercept end to end: an app-like client talks to `serve_http` over an in-memory pipe, and
/// the proxy talks to a local plain HTTP server (HTTP/1.1, or HTTP/2 with prior knowledge) that
/// records what reached it.
#[cfg(test)]
mod intercept_tests {
    use super::*;
    use crate::api::model::{
        DecideStatus, DecidedBy, EditedRequest, HeldItem, HoldOutcome, InterceptRule, InterceptSettings, InterceptTrace,
        PathMatch, PathMatchKind, RuleAction,
    };
    use crate::intercept::Decision;
    use http_body::{Body, Frame};
    use http_body_util::Full;
    use std::convert::Infallible;
    use std::pin::Pin;
    use std::task::{Context, Poll};
    use tokio::net::TcpListener;

    /// The tests share the engine's intercept state, so they take turns.
    use crate::intercept::TEST_SERIAL as SERIAL;

    #[derive(Debug, Clone)]
    struct Seen {
        method: String,
        path: String,
        headers: http::HeaderMap,
        body: Bytes,
    }

    type Log = Arc<parking_lot::Mutex<Vec<Seen>>>;

    async fn upstream(h2: bool) -> (SocketAddr, Log) {
        let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = listener.local_addr().unwrap();
        let log: Log = Arc::default();
        let log2 = log.clone();
        tokio::spawn(async move {
            loop {
                let Ok((tcp, _)) = listener.accept().await else { return };
                let log = log2.clone();
                tokio::spawn(async move {
                    let svc = service_fn(move |req: Request<Incoming>| {
                        let log = log.clone();
                        async move {
                            let (p, b) = req.into_parts();
                            let body = b.collect().await.map(|c| c.to_bytes()).unwrap_or_default();
                            let path = p.uri.path_and_query().map(|x| x.as_str().to_string()).unwrap_or_default();
                            log.lock().push(Seen { method: p.method.to_string(), path: path.clone(), headers: p.headers, body });
                            Ok::<_, Infallible>(Response::new(Full::new(Bytes::from(format!("ok {} {path}", p.method)))))
                        }
                    });
                    let io = TokioIo::new(tcp);
                    if h2 {
                        let _ = server_h2::Builder::new(TokioExecutor::new()).serve_connection(io, svc).await;
                    } else {
                        let _ = server_h1::Builder::new().serve_connection(io, svc).await;
                    }
                });
            }
        });
        (addr, log)
    }

    #[derive(Clone)]
    pub(super) enum Client {
        H1(Arc<AsyncMutex<client_h1::SendRequest<ProxyBody>>>),
        H2(client_h2::SendRequest<ProxyBody>),
    }

    pub(super) struct Conn {
        client: Client,
        pub(super) h2: bool,
        dst: SocketAddr,
        /// The client side of the connection: aborting it closes the pipe.
        task: tokio::task::JoinHandle<()>,
    }

    pub(super) async fn connect(h2: bool, dst: SocketAddr) -> Conn {
        connect_over(h2, dst, None).await
    }

    /// As [connect], with the connection to the server already made, as it is under TLS.
    async fn connect_over(h2: bool, dst: SocketAddr, initial: Option<Connected>) -> Conn {
        let (app, proxy) = tokio::io::duplex(1 << 20);
        let ctx = ConnCtx {
            src: "127.0.0.1:1".parse().unwrap(),
            dst,
            host: "127.0.0.1".into(),
            tls: false,
            sni: None,
            alpn: None,
            upstream_alpn: Vec::new(),
            app: None,
        };
        tokio::spawn(serve_http(Box::new(proxy), Arc::new(ctx), initial, h2, None));
        let io = TokioIo::new(app);
        let (client, task) = if h2 {
            let (s, conn) = client_h2::handshake(TokioExecutor::new(), io).await.unwrap();
            (Client::H2(s), tokio::spawn(async move { let _ = conn.await; }))
        } else {
            let (s, conn) = client_h1::handshake(io).await.unwrap();
            (Client::H1(Arc::new(AsyncMutex::new(s))), tokio::spawn(async move { let _ = conn.await; }))
        };
        Conn { client, h2, dst, task }
    }

    fn body(data: &'static str) -> ProxyBody {
        full(data)
    }

    impl Conn {
        pub(super) fn request(&self, method: &str, path: &str, headers: &[(&str, &str)], body: ProxyBody) -> Request<ProxyBody> {
            let uri = if self.h2 { format!("http://{}{path}", self.dst) } else { path.to_string() };
            let mut b = Request::builder().method(method).uri(uri);
            if !self.h2 {
                b = b.header("host", self.dst.to_string());
            }
            for (n, v) in headers {
                b = b.header(*n, *v);
            }
            b.body(body).unwrap()
        }

        /// Sends in the background; the handle gives the status and body, or the error.
        pub(super) fn send(&self, req: Request<ProxyBody>) -> tokio::task::JoinHandle<Result<(u16, http::HeaderMap, Bytes), hyper::Error>> {
            let client = self.client.clone();
            tokio::spawn(async move {
                let resp = match client {
                    Client::H1(s) => {
                        let mut s = s.lock().await;
                        s.ready().await?;
                        s.send_request(req).await?
                    }
                    Client::H2(mut s) => s.send_request(req).await?,
                };
                let status = resp.status().as_u16();
                let headers = resp.headers().clone();
                let body = resp.into_body().collect().await?.to_bytes();
                Ok((status, headers, body))
            })
        }
    }

    pub(super) fn hold_rule(prefix: &str) -> InterceptRule {
        InterceptRule {
            id: 1,
            enabled: true,
            action: RuleAction::Hold,
            apps: vec![],
            hosts: vec!["127.0.0.1".into()],
            path: Some(PathMatch { kind: PathMatchKind::Prefix, pattern: prefix.into() }),
            methods: vec![],
            https_only: false,
        }
    }

    fn enable(prefix: &str, tweak: impl FnOnce(&mut InterceptSettings)) {
        let mut s = InterceptSettings { enabled: true, rules: vec![hold_rule(prefix)], ..Default::default() };
        tweak(&mut s);
        ENGINE.intercept.set_settings(s);
    }

    /// The phone's UI in front: a heartbeat every 200 ms while the handle lives.
    pub(super) struct Watching(tokio::task::JoinHandle<()>);
    impl Drop for Watching {
        fn drop(&mut self) {
            self.0.abort();
        }
    }
    pub(super) fn watching() -> Watching {
        ENGINE.intercept.heartbeat("phone");
        Watching(tokio::spawn(async {
            loop {
                ENGINE.intercept.heartbeat("phone");
                tokio::time::sleep(Duration::from_millis(200)).await;
            }
        }))
    }

    pub(super) async fn held(n: usize) -> Vec<HeldItem> {
        for _ in 0..300 {
            let held = ENGINE.intercept.list().held;
            if held.len() >= n {
                return held;
            }
            tokio::time::sleep(Duration::from_millis(10)).await;
        }
        panic!("nothing held");
    }

    async fn trace(flow: i64) -> InterceptTrace {
        for _ in 0..300 {
            if let Some(t) = ENGINE.store.detail(flow).and_then(|d| d.intercept) {
                return t;
            }
            tokio::time::sleep(Duration::from_millis(10)).await;
        }
        panic!("no intercept trace on flow {flow}");
    }

    pub(super) fn flow_by_path(path: &str) -> i64 {
        ENGINE.store.all_summaries().iter().rev().find(|s| s.path == path).expect("the flow").id
    }

    /// The first request on a connection waited for it to be made, the next one did not; what the
    /// server takes to answer is told apart from the rest.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn the_steps_of_a_request_are_timed_h1_and_h2() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        for h2 in [false, true] {
            let (dst, _) = upstream(h2).await;
            let c = connect(h2, dst).await;
            for (path, first) in [("/timed/1", true), ("/timed/2", false)] {
                let path = format!("{path}/{h2}");
                let (status, _, _) = c.send(c.request("POST", &path, &[], body("four"))).await.unwrap().unwrap();
                assert_eq!(status, 200);
                let mut t = None;
                for _ in 0..200 {
                    t = ENGINE.store.detail(flow_by_path(&path)).unwrap().timings.filter(|t| t.receive_ms.is_some());
                    if t.is_some() {
                        break;
                    }
                    tokio::time::sleep(Duration::from_millis(10)).await;
                }
                let t = t.expect("timed to the end");
                assert_eq!((t.reused, t.connect_ms.is_some()), (!first, first));
                assert!(t.send_ms.is_some() && t.wait_ms.is_some() && t.tls_ms.is_none() && t.dns_ms.is_none());
            }
        }
    }

    fn h2_reason(e: &hyper::Error) -> Option<h2::Reason> {
        let mut cur: Option<&(dyn std::error::Error + 'static)> = Some(e);
        while let Some(x) = cur {
            if let Some(h) = x.downcast_ref::<h2::Error>() {
                return h.reason();
            }
            cur = x.source();
        }
        None
    }

    /// A body the test feeds frame by frame, with no length known up front.
    struct ChanBody(tokio::sync::mpsc::Receiver<Bytes>);
    impl Body for ChanBody {
        type Data = Bytes;
        type Error = crate::tee::BoxError;
        fn poll_frame(mut self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<Option<Result<Frame<Bytes>, Self::Error>>> {
            self.0.poll_recv(cx).map(|o| o.map(|b| Ok(Frame::data(b))))
        }
    }

    pub(super) fn decide(hid: i64, d: Decision) -> DecideStatus {
        ENGINE.intercept.decide(hid, d, DecidedBy::Phone).status
    }

    /// HTTP/2 with prior knowledge over plain TCP (h2c) enters through `handle_tcp` like any app
    /// connection, is served as HTTP/2 on both sides and recorded, instead of being dropped by the
    /// HTTP/1.1 server.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn h2c_prior_knowledge_is_served_as_http2() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let (dst, log) = upstream(true).await;
        let (app, proxy) = tokio::io::duplex(1 << 20);
        tokio::spawn(handle_tcp(proxy, "127.0.0.1:2".parse().unwrap(), dst));
        let (mut s, conn) = client_h2::handshake(TokioExecutor::new(), TokioIo::new(app)).await.unwrap();
        tokio::spawn(async move {
            let _ = conn.await;
        });
        let req = Request::builder()
            .method("GET")
            .uri(format!("http://{dst}/h2c/ping?x=1"))
            .body(full(""))
            .unwrap();
        let resp = tokio::time::timeout(Duration::from_secs(10), s.send_request(req)).await.unwrap().unwrap();
        assert_eq!(resp.status(), 200);
        assert_eq!(resp.version(), Version::HTTP_2);
        let body = resp.into_body().collect().await.unwrap().to_bytes();
        assert_eq!(&body[..], b"ok GET /h2c/ping?x=1");
        assert_eq!(log.lock()[0].path, "/h2c/ping?x=1");
        let flow = ENGINE
            .store
            .all_summaries()
            .into_iter()
            .rev()
            .find(|f| f.path == "/h2c/ping?x=1")
            .expect("the h2c request is recorded");
        assert_eq!(flow.protocol, "HTTP/2");
    }

    /// A browser opens connections ahead of need. What it sends over one after a silence is HTTP
    /// like any other, and was once let by unseen, as raw TCP.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn requests_over_a_connection_opened_ahead_are_recorded() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let (dst, _log) = upstream(false).await;
        let (app, proxy) = tokio::io::duplex(1 << 20);
        tokio::spawn(handle_tcp(proxy, "127.0.0.1:2".parse().unwrap(), dst));
        tokio::time::sleep(FIRST_BYTES_TIMEOUT + Duration::from_millis(400)).await;
        let (mut s, conn) = client_h1::handshake(TokioIo::new(app)).await.unwrap();
        tokio::spawn(async move {
            let _ = conn.await;
        });
        for path in ["/ahead/1", "/ahead/2"] {
            let req = Request::builder().uri(path).header("host", dst.to_string()).body(full("")).unwrap();
            let resp = tokio::time::timeout(Duration::from_secs(10), s.send_request(req)).await.unwrap().unwrap();
            assert_eq!(resp.status(), 200);
            resp.into_body().collect().await.unwrap();
            let all = ENGINE.store.all_summaries();
            let flow = all.iter().find(|f| f.path == path).expect("the request is recorded");
            assert_eq!((flow.protocol.as_str(), flow.method.as_str()), ("HTTP/1.1", "GET"));
        }
        let raw = ENGINE.store.all_summaries().into_iter().any(|f| f.protocol == "TCP" && f.port == dst.port() as i32);
        assert!(!raw, "no raw connection beside them");
    }

    /// A protocol where the server goes first still works, and is told as raw TCP.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_server_that_speaks_first_is_relayed() {
        let _s = SERIAL.lock().await;
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let dst = listener.local_addr().unwrap();
        tokio::spawn(async move {
            while let Ok((mut tcp, _)) = listener.accept().await {
                tokio::spawn(async move {
                    tcp.write_all(b"220 mail ready\r\n").await.unwrap();
                    let mut buf = [0u8; 64];
                    let n = tcp.read(&mut buf).await.unwrap();
                    tcp.write_all(&buf[..n]).await.unwrap();
                });
            }
        });
        let (mut app, proxy) = tokio::io::duplex(1 << 16);
        let served = tokio::spawn(handle_tcp(proxy, "127.0.0.1:2".parse().unwrap(), dst));
        let mut buf = [0u8; 64];
        let n = tokio::time::timeout(Duration::from_secs(5), app.read(&mut buf)).await.unwrap().unwrap();
        assert_eq!(&buf[..n], b"220 mail ready\r\n");
        app.write_all(b"EHLO me\r\n").await.unwrap();
        let n = tokio::time::timeout(Duration::from_secs(5), app.read(&mut buf)).await.unwrap().unwrap();
        assert_eq!(&buf[..n], b"EHLO me\r\n");
        drop(app);
        tokio::time::timeout(Duration::from_secs(5), served).await.unwrap().unwrap();
        let all = ENGINE.store.all_summaries();
        let flow = all.iter().find(|f| f.port == dst.port() as i32).expect("recorded");
        assert_eq!((flow.protocol.as_str(), flow.response_size > 0), ("TCP", true));
    }

    /// An HTTP/1.1 offer to switch to h2c does not reach the server: it would answer 101 and then
    /// talk HTTP/2 over a connection the proxy keeps in HTTP/1.1. Other headers and other
    /// Connection options stay.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn h1_upgrade_to_h2c_is_not_offered_upstream() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let (dst, log) = upstream(false).await;
        let c = connect(false, dst).await;
        let resp = c.send(c.request(
            "GET",
            "/upgrade",
            &[("upgrade", "h2c"), ("http2-settings", "AAMAAABkAAQAAP__"), ("connection", "Upgrade, HTTP2-Settings, x-keep"), ("x-other", "1")],
            body(""),
        ));
        let (status, _, _) = resp.await.unwrap().unwrap();
        assert_eq!(status, 200);
        let seen = log.lock()[0].clone();
        assert!(seen.headers.get("upgrade").is_none());
        assert!(seen.headers.get("http2-settings").is_none());
        assert_eq!(seen.headers.get("x-other").unwrap(), "1");
        let conn = seen.headers.get("connection").map(|v| v.to_str().unwrap().to_ascii_lowercase()).unwrap_or_default();
        assert!(!conn.contains("upgrade") && !conn.contains("http2-settings"), "{conn}");
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn forward_unchanged_keeps_the_raw_request_h1_and_h2() {
        let _s = SERIAL.lock().await;
        for h2 in [false, true] {
            ENGINE.intercept.reset_for_tests();
            let _w = watching();
            enable("/fwd", |_| {});
            let (dst, log) = upstream(h2).await;
            let c = connect(h2, dst).await;
            let path = format!("/fwd/a?sig=%2Fx%2b&y=1&h2={h2}");
            let resp = c.send(c.request("POST", &path, &[("x-case", "A")], body("hello")));
            let h = held(1).await;
            assert_eq!(log.lock().len(), 0, "held: nothing reached the server");
            let d = ENGINE.intercept.held_detail(h[0].hid).unwrap();
            assert_eq!(d.body, b"hello");
            assert!(d.url.ends_with(&path), "{}", d.url);
            assert!(d.headers.iter().any(|x| x.name == "x-case" && x.value == "A"));
            assert_eq!(decide(h[0].hid, Decision::Forward(None)), DecideStatus::Ok);
            let (status, _, _) = resp.await.unwrap().unwrap();
            assert_eq!(status, 200);
            let seen = log.lock()[0].clone();
            assert_eq!((seen.method.as_str(), seen.path.as_str(), &seen.body[..]), ("POST", path.as_str(), &b"hello"[..]));
            let t = trace(h[0].flow_id).await;
            assert_eq!((t.outcome, t.decided_by), (HoldOutcome::Forwarded, Some(DecidedBy::Phone)));
            assert!(ENGINE.store.detail(h[0].flow_id).unwrap().summary.hold.is_none());
            // A second decision comes too late.
            let late = ENGINE.intercept.decide(h[0].hid, Decision::Abort, DecidedBy::Web);
            assert_eq!((late.status, late.decided_by), (DecideStatus::AlreadyDecided, Some(DecidedBy::Phone)));
        }
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn forward_with_edits_h1_and_h2() {
        let _s = SERIAL.lock().await;
        for h2 in [false, true] {
            ENGINE.intercept.reset_for_tests();
            let _w = watching();
            enable("/edit", |_| {});
            let (dst, log) = upstream(h2).await;
            let c = connect(h2, dst).await;
            let resp = c.send(c.request("POST", "/edit/orig?x=1", &[("x-remove", "1"), ("x-keep", "k")], body("orig")));
            let h = held(1).await;
            let mut headers: Vec<Header> = ENGINE.intercept.held_detail(h[0].hid).unwrap().headers;
            headers.retain(|x| x.name != "x-remove");
            headers.push(Header { name: "X-New".into(), value: "n".into() });
            headers.retain(|x| x.name != "content-length");
            headers.push(Header { name: "content-length".into(), value: "999".into() });
            let edited = EditedRequest {
                method: "PUT".into(),
                url: format!("http://{dst}/edit/changed?x=2"),
                headers,
                body: b"changed body".to_vec(),
            };
            // A header with a line break is refused and the request stays held.
            let mut bad = edited.clone();
            bad.headers.push(Header { name: "x-evil".into(), value: "a\r\nInjected: 1".into() });
            let r = ENGINE.intercept.decide(h[0].hid, Decision::Forward(Some(bad)), DecidedBy::Web);
            assert_eq!(r.status, DecideStatus::Invalid);
            assert!(r.error.unwrap().contains("line break"));
            assert_eq!(ENGINE.intercept.list().held.len(), 1);
            // So is another host.
            let mut other = edited.clone();
            other.url = "http://example.com/edit/changed".into();
            assert_eq!(decide(h[0].hid, Decision::Forward(Some(other))), DecideStatus::Invalid);

            assert_eq!(decide(h[0].hid, Decision::Forward(Some(edited))), DecideStatus::Ok);
            let (status, _, _) = resp.await.unwrap().unwrap();
            assert_eq!(status, 200);
            let seen = log.lock()[0].clone();
            assert_eq!((seen.method.as_str(), seen.path.as_str(), &seen.body[..]), ("PUT", "/edit/changed?x=2", &b"changed body"[..]));
            assert_eq!(seen.headers.get("x-new").unwrap(), "n");
            assert_eq!(seen.headers.get("x-keep").unwrap(), "k");
            assert!(seen.headers.get("x-remove").is_none());
            assert_eq!(seen.headers.get("content-length").unwrap(), "12", "the length is counted again");
            let t = trace(h[0].flow_id).await;
            assert_eq!(t.outcome, HoldOutcome::Modified);
            let original = t.original_request.unwrap();
            assert_eq!((original.method.as_str(), &original.body[..]), ("POST", &b"orig"[..]));
            assert!(original.headers.iter().any(|x| x.name == "x-remove"));
            // The flow shows what was sent.
            let d = ENGINE.store.detail(h[0].flow_id).unwrap();
            assert_eq!((d.summary.method.as_str(), d.summary.path.as_str()), ("PUT", "/edit/changed?x=2"));
            assert_eq!(crate::api::get_body(h[0].flow_id, false, false).unwrap().bytes, b"changed body");
        }
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn synthetic_502_then_repeats_are_dropped_the_same_way() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/syn", |_| {});
        let (dst, log) = upstream(false).await;
        let c = connect(false, dst).await;
        let resp = c.send(c.request("POST", "/syn/pay", &[], body("amount=1")));
        let h = held(1).await;
        assert_eq!(decide(h[0].hid, Decision::Synthetic(None)), DecideStatus::Ok);
        let (status, headers, b) = resp.await.unwrap().unwrap();
        assert_eq!(status, 502);
        assert_eq!(headers.get("x-httpsapsan").unwrap(), "blocked");
        assert_eq!(&b[..], crate::intercept::DEFAULT_SYNTHETIC_BODY.as_bytes());
        let t = trace(h[0].flow_id).await;
        assert_eq!((t.outcome, t.synthetic_status), (HoldOutcome::Synthetic, Some(502)));
        let s = ENGINE.store.detail(h[0].flow_id).unwrap().summary;
        assert_eq!((s.status, s.state.as_str()), (Some(502), "done"));
        assert_eq!(crate::api::get_body(h[0].flow_id, true, false).unwrap().bytes, crate::intercept::DEFAULT_SYNTHETIC_BODY.as_bytes());

        // The app retries the same request: answered the same way at once, not held.
        let (status, _, _) = c.send(c.request("POST", "/syn/pay", &[], body("amount=1"))).await.unwrap().unwrap();
        assert_eq!(status, 502);
        assert!(ENGINE.intercept.list().held.is_empty());
        let again = ENGINE.store.all_summaries().iter().rev().find(|s| s.path == "/syn/pay").unwrap().id;
        assert_ne!(again, h[0].flow_id);
        let t = trace(again).await;
        assert_eq!((t.outcome, t.repeat_of), (HoldOutcome::RepeatDropped, Some(h[0].flow_id)));
        // Another body is another request: held again.
        let other = c.send(c.request("POST", "/syn/pay", &[], body("amount=2")));
        let h2 = held(1).await;
        assert_eq!(decide(h2[0].hid, Decision::Forward(None)), DecideStatus::Ok);
        assert_eq!(other.await.unwrap().unwrap().0, 200);
        assert_eq!(log.lock().len(), 1, "only the forwarded one reached the server");
    }

    /// The connection made before the app's handshake waits as long as its first request is held.
    /// A server that closed it by then (silently, or with a 408) still gets the request, once.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_request_held_past_the_servers_patience_goes_on_a_new_connection() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/late", |_| {});
        let farewell: &[u8] = b"HTTP/1.1 408 Request Timeout\r\nConnection: close\r\n\r\n";
        for (h2, last_words) in [(false, &b""[..]), (false, farewell), (true, &b""[..])] {
            let (dst, log) = upstream(h2).await;
            let gone = TcpListener::bind("127.0.0.1:0").await.unwrap();
            let tcp = TcpStream::connect(gone.local_addr().unwrap()).await.unwrap();
            let (mut server, _) = gone.accept().await.unwrap();
            let c = connect_over(h2, dst, Some(Connected { io: Box::new(tcp), alpn: None, info: ConnInfo::default() })).await;
            let resp = c.send(c.request("PUT", "/late/profile", &[], body("{\"bonus\":120}")));
            let h = held(1).await;
            server.write_all(last_words).await.unwrap();
            drop(server);
            tokio::time::sleep(Duration::from_millis(50)).await;
            assert_eq!(decide(h[0].hid, Decision::Forward(None)), DecideStatus::Ok);
            let (status, _, _) = resp.await.unwrap().unwrap();
            assert_eq!(status, 200, "h2: {h2}, last words: {}", last_words.len());
            let seen = log.lock();
            assert_eq!(seen.len(), 1, "sent once");
            assert_eq!(seen[0].body, Bytes::from("{\"bonus\":120}"));
        }
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn abort_resets_h2_with_cancel_and_closes_h1() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/abort", |_| {});
        let (dst, log) = upstream(true).await;
        let c = connect(true, dst).await;
        let resp = c.send(c.request("POST", "/abort/h2", &[], body("x")));
        let h = held(1).await;
        assert_eq!(decide(h[0].hid, Decision::Abort), DecideStatus::Ok);
        let err = resp.await.unwrap().expect_err("the stream is reset");
        assert_eq!(h2_reason(&err), Some(h2::Reason::CANCEL), "{err:?}");
        assert_eq!(trace(h[0].flow_id).await.outcome, HoldOutcome::Aborted);
        // The connection is still usable for other streams.
        let (status, _, _) = c.send(c.request("GET", "/other", &[], body(""))).await.unwrap().unwrap();
        assert_eq!(status, 200);

        let (dst1, log1) = upstream(false).await;
        let c1 = connect(false, dst1).await;
        let resp = c1.send(c1.request("POST", "/abort/h1", &[], body("x")));
        let h = held(1).await;
        assert_eq!(decide(h[0].hid, Decision::Abort), DecideStatus::Ok);
        assert!(resp.await.unwrap().is_err(), "the connection is closed");
        assert_eq!(log.lock().iter().filter(|s| s.path.starts_with("/abort")).count(), 0);
        assert_eq!(log1.lock().len(), 0);
        let s = ENGINE.store.detail(h[0].flow_id).unwrap().summary;
        assert_eq!(s.state, "error");
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn the_timer_runs_the_automatic_action() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        ENGINE.intercept.set_timeout_override_ms(300);
        enable("/timer", |_| {});
        let (dst, log) = upstream(false).await;
        let c = connect(false, dst).await;
        let t0 = std::time::Instant::now();
        let (status, _, _) = c.send(c.request("GET", "/timer/a", &[], body(""))).await.unwrap().unwrap();
        assert_eq!(status, 200);
        assert!(t0.elapsed() >= Duration::from_millis(250), "it was held until the deadline");
        let t = trace(flow_by_path("/timer/a")).await;
        assert_eq!((t.outcome, t.decided_by), (HoldOutcome::AutoForwarded, Some(DecidedBy::Timer)));
        assert_eq!(log.lock().len(), 1);

        enable("/timer", |s| s.auto_action = crate::api::model::AutoAction::Synthetic);
        let (status, headers, _) = c.send(c.request("GET", "/timer/b", &[], body(""))).await.unwrap().unwrap();
        assert_eq!((status, headers.get("x-httpsapsan").unwrap().to_str().unwrap()), (502, "blocked"));
        assert_eq!(trace(flow_by_path("/timer/b")).await.outcome, HoldOutcome::AutoSynthetic);
        assert_eq!(log.lock().len(), 1);

        // Extend moves the deadline on.
        enable("/timer", |_| {});
        let resp = c.send(c.request("GET", "/timer/c", &[], body("")));
        let h = held(1).await;
        let r = ENGINE.intercept.decide(h[0].hid, Decision::Extend(1), DecidedBy::Web);
        assert_eq!(r.status, DecideStatus::Ok);
        assert!(r.deadline_ms.unwrap() >= h[0].deadline_ms + 900);
        tokio::time::sleep(Duration::from_millis(600)).await;
        assert_eq!(ENGINE.intercept.list().held.len(), 1, "still held past the first deadline");
        assert_eq!(ENGINE.store.detail(h[0].flow_id).unwrap().summary.hold.unwrap().deadline_ms, r.deadline_ms.unwrap());
        assert_eq!(resp.await.unwrap().unwrap().0, 200);
        assert_eq!(trace(h[0].flow_id).await.outcome, HoldOutcome::AutoForwarded);
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_request_whose_app_went_away_is_never_sent() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/gone", |_| {});
        // HTTP/2: the app resets the stream.
        let (dst, log) = upstream(true).await;
        let c = connect(true, dst).await;
        let resp = c.send(c.request("POST", "/gone/h2", &[], body("pay")));
        let h = held(1).await;
        resp.abort();
        let t = trace(h[0].flow_id).await;
        assert_eq!(t.outcome, HoldOutcome::ClientGone);
        assert!(ENGINE.intercept.list().held.is_empty());
        assert_eq!(decide(h[0].hid, Decision::Forward(None)), DecideStatus::Gone);
        // HTTP/1.1: the app closes the connection.
        let (dst1, log1) = upstream(false).await;
        let c1 = connect(false, dst1).await;
        let resp = c1.send(c1.request("POST", "/gone/h1", &[], body("pay")));
        let h = held(1).await;
        resp.abort();
        c1.task.abort();
        drop(c1);
        assert_eq!(trace(h[0].flow_id).await.outcome, HoldOutcome::ClientGone);
        // Capture stopped: nothing is sent either.
        let (dst2, log2) = upstream(false).await;
        let c2 = connect(false, dst2).await;
        let resp = c2.send(c2.request("POST", "/gone/stop", &[], body("pay")));
        let h = held(1).await;
        crate::api::stop_capture();
        assert!(resp.await.unwrap().is_err());
        let t = trace(h[0].flow_id).await;
        assert_eq!((t.outcome, t.decided_by), (HoldOutcome::ClientGone, Some(DecidedBy::System)));
        tokio::time::sleep(Duration::from_millis(200)).await;
        assert_eq!(log.lock().len() + log1.lock().len() + log2.lock().len(), 0);
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn nothing_is_held_without_someone_watching() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        enable("/nobody", |_| {});
        let (dst, log) = upstream(false).await;
        let c = connect(false, dst).await;
        let (status, _, _) = c.send(c.request("GET", "/nobody/a", &[], body(""))).await.unwrap().unwrap();
        assert_eq!(status, 200);
        let t = trace(flow_by_path("/nobody/a")).await;
        assert_eq!((t.outcome, t.reason.as_deref()), (HoldOutcome::NotHeld, Some("no_observer")));
        assert_eq!(log.lock().len(), 1);

        // Watching stops while a request is held: it is let go unchanged.
        let w = watching();
        let resp = c.send(c.request("GET", "/nobody/b", &[], body("")));
        let h = held(1).await;
        drop(w);
        assert_eq!(resp.await.unwrap().unwrap().0, 200);
        let t = trace(h[0].flow_id).await;
        assert_eq!((t.outcome, t.decided_by), (HoldOutcome::Released, Some(DecidedBy::System)));
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn limits_let_requests_pass_with_every_byte() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/lim", |s| {
            s.max_held_per_app_host = 1;
            s.max_body_bytes = 10;
        });
        let (dst, log) = upstream(true).await;
        let c = connect(true, dst).await;
        let first = c.send(c.request("POST", "/lim/first", &[], body("1")));
        let h = held(1).await;
        // One per app and host: the next passes at once.
        let (status, _, _) = c.send(c.request("POST", "/lim/second", &[], body("2"))).await.unwrap().unwrap();
        assert_eq!(status, 200);
        let t = trace(flow_by_path("/lim/second")).await;
        assert_eq!(t.reason.as_deref(), Some("app_host_full"));
        assert_eq!(decide(h[0].hid, Decision::Forward(None)), DecideStatus::Ok);
        assert_eq!(first.await.unwrap().unwrap().0, 200);

        // A known length over the limit: not held, not even read first.
        let big = "x".repeat(100);
        let (status, _, _) = c
            .send(c.request("POST", "/lim/big", &[("content-length", "100")], full(big.clone())))
            .await
            .unwrap()
            .unwrap();
        assert_eq!(status, 200);
        assert_eq!(trace(flow_by_path("/lim/big")).await.reason.as_deref(), Some("body_too_large"));

        // No length, and it grows past the limit: what was read goes on, then the rest.
        let (tx, rx) = tokio::sync::mpsc::channel(4);
        let resp = c.send(c.request("POST", "/lim/stream", &[], ChanBody(rx).boxed()));
        for chunk in ["aaaaaaaa", "bbbbbbbb", "cccccccc"] {
            tx.send(Bytes::from(chunk)).await.unwrap();
        }
        drop(tx);
        assert_eq!(resp.await.unwrap().unwrap().0, 200);
        assert_eq!(trace(flow_by_path("/lim/stream")).await.reason.as_deref(), Some("body_too_large"));

        // No length, and it does not end within a second: it goes on unheld.
        let (tx, rx) = tokio::sync::mpsc::channel(4);
        let resp = c.send(c.request("POST", "/lim/slow", &[], ChanBody(rx).boxed()));
        tx.send(Bytes::from("12345")).await.unwrap();
        tokio::time::sleep(Duration::from_millis(1300)).await;
        tx.send(Bytes::from("678")).await.unwrap();
        drop(tx);
        assert_eq!(resp.await.unwrap().unwrap().0, 200);
        assert_eq!(trace(flow_by_path("/lim/slow")).await.reason.as_deref(), Some("body_unbounded"));

        let log = log.lock();
        let body_of = |p: &str| log.iter().find(|s| s.path == p).unwrap().body.clone();
        assert_eq!(&body_of("/lim/big")[..], big.as_bytes());
        assert_eq!(&body_of("/lim/stream")[..], b"aaaaaaaabbbbbbbbcccccccc");
        assert_eq!(&body_of("/lim/slow")[..], b"12345678");
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_held_h2_stream_does_not_stop_its_neighbours() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/n/hold", |_| {});
        let (dst, _log) = upstream(true).await;
        let c = connect(true, dst).await;
        let held_resp = c.send(c.request("POST", "/n/hold", &[], full("y".repeat(200_000))));
        let h = held(1).await;
        let t0 = std::time::Instant::now();
        let (status, _, b) = c.send(c.request("POST", "/n/free", &[], full("z".repeat(200_000)))).await.unwrap().unwrap();
        assert_eq!((status, &b[..]), (200, &b"ok POST /n/free"[..]));
        assert!(t0.elapsed() < Duration::from_secs(2));
        assert_eq!(ENGINE.intercept.list().held.len(), 1, "the first is still held");
        assert_eq!(decide(h[0].hid, Decision::Forward(None)), DecideStatus::Ok);
        assert_eq!(held_resp.await.unwrap().unwrap().0, 200);
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn deleting_the_flow_or_turning_intercept_off_lets_it_go() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/rel", |_| {});
        let (dst, log) = upstream(false).await;
        let c = connect(false, dst).await;
        let resp = c.send(c.request("GET", "/rel/a", &[], body("")));
        let h = held(1).await;
        crate::api::delete_flows(vec![h[0].flow_id]);
        assert_eq!(resp.await.unwrap().unwrap().0, 200);
        // Let go by HttpSapsan: a late decision is told it was decided, and by whom.
        let late = ENGINE.intercept.decide(h[0].hid, Decision::Abort, DecidedBy::Web);
        assert_eq!((late.status, late.decided_by, late.outcome), (DecideStatus::AlreadyDecided, Some(DecidedBy::System), Some(HoldOutcome::Released)));

        let resp = c.send(c.request("GET", "/rel/b", &[], body("")));
        let h = held(1).await;
        let mut s = ENGINE.intercept.settings();
        s.enabled = false;
        ENGINE.intercept.set_settings(s);
        assert_eq!(resp.await.unwrap().unwrap().0, 200);
        let t = trace(h[0].flow_id).await;
        assert_eq!(t.outcome, HoldOutcome::Released);
        assert_eq!(log.lock().len(), 2);
        // Not enabled: a matching request just passes, unmarked.
        let (status, _, _) = c.send(c.request("GET", "/rel/c", &[], body(""))).await.unwrap().unwrap();
        assert_eq!(status, 200);
        assert!(ENGINE.store.detail(flow_by_path("/rel/c")).unwrap().intercept.is_none());
        // Turned on before a capture it stays on for it, with its rules.
        enable("/rel", |_| {});
        assert!(ENGINE.intercept.enabled() && ENGINE.block_quic());
        crate::api::clear_for_start();
        assert!(ENGINE.intercept.enabled() && !ENGINE.intercept.settings().rules.is_empty());
        // From one capture into the next it does not carry over.
        let (tx, _rx) = tokio::sync::watch::channel(false);
        *ENGINE.running.lock() = Some(tx);
        crate::api::clear_for_start();
        assert!(!ENGINE.intercept.enabled() && !crate::api::is_capturing());
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn grpc_and_event_streams_are_never_held() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/ex", |_| {});
        let (dst, _log) = upstream(true).await;
        let c = connect(true, dst).await;
        let (status, _, _) =
            c.send(c.request("POST", "/ex/grpc", &[("content-type", "application/grpc+proto")], body("x"))).await.unwrap().unwrap();
        assert_eq!(status, 200);
        let (status, _, _) = c.send(c.request("GET", "/ex/sse", &[("accept", "text/event-stream")], body(""))).await.unwrap().unwrap();
        assert_eq!(status, 200);
        assert_eq!(trace(flow_by_path("/ex/grpc")).await.reason.as_deref(), Some("excluded"));
        assert_eq!(trace(flow_by_path("/ex/sse")).await.reason.as_deref(), Some("excluded"));
    }

    /// Waits until a flow with `path` is in the store (the request reached the proxy).
    async fn flow_seen(path: &str) -> i64 {
        for _ in 0..300 {
            if let Some(s) = ENGINE.store.all_summaries().iter().rev().find(|s| s.path == path) {
                return s.id;
            }
            tokio::time::sleep(Duration::from_millis(10)).await;
        }
        panic!("no flow {path}");
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_request_reading_its_body_when_capture_stops_is_not_held_nor_sent() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/epoch", |_| {});
        let (dst, log) = upstream(false).await;
        let c = connect(false, dst).await;
        let (tx, rx) = tokio::sync::mpsc::channel(4);
        let resp = c.send(c.request("POST", "/epoch/stop", &[("content-length", "6")], ChanBody(rx).boxed()));
        tx.send(Bytes::from("abc")).await.unwrap();
        let flow = flow_seen("/epoch/stop").await;
        tokio::time::sleep(Duration::from_millis(100)).await;
        crate::api::stop_capture();
        assert!(!ENGINE.intercept.enabled(), "stopping capture turns intercept off");
        let _ = tx.send(Bytes::from("def")).await;
        drop(tx);
        assert!(resp.await.unwrap().is_err(), "the app gets no answer");
        let t = trace(flow).await;
        assert_eq!((t.outcome, t.decided_by), (HoldOutcome::ClientGone, Some(DecidedBy::System)));
        assert!(ENGINE.intercept.list().held.is_empty());
        tokio::time::sleep(Duration::from_millis(400)).await;
        assert_eq!(log.lock().len(), 0, "nothing reached the server");
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_request_reading_its_body_when_intercept_turns_off_goes_unheld() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/epoch", |_| {});
        let (dst, log) = upstream(true).await;
        let c = connect(true, dst).await;
        let (tx, rx) = tokio::sync::mpsc::channel(4);
        let resp = c.send(c.request("POST", "/epoch/off", &[("content-length", "6")], ChanBody(rx).boxed()));
        tx.send(Bytes::from("abc")).await.unwrap();
        let flow = flow_seen("/epoch/off").await;
        tokio::time::sleep(Duration::from_millis(100)).await;
        let mut s = ENGINE.intercept.settings();
        s.enabled = false;
        ENGINE.intercept.set_settings(s);
        let t0 = std::time::Instant::now();
        tx.send(Bytes::from("def")).await.unwrap();
        drop(tx);
        let (status, _, _) = resp.await.unwrap().unwrap();
        assert_eq!(status, 200);
        assert!(t0.elapsed() < Duration::from_secs(2), "not held until the timer");
        assert!(ENGINE.intercept.list().held.is_empty());
        assert!(ENGINE.store.detail(flow).unwrap().intercept.is_none(), "passed as if intercept were off");
        assert_eq!(&log.lock()[0].body[..], b"abcdef");
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn an_ipv6_host_matches_its_rule() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        let (dst, log) = upstream(false).await;
        for pattern in ["::1".to_string(), "[::1]".to_string(), format!("[::1]:{}", dst.port())] {
            let mut rule = hold_rule("/v6");
            rule.hosts = vec![pattern.clone()];
            ENGINE.intercept.set_settings(InterceptSettings { enabled: true, rules: vec![rule], ..Default::default() });
            let c = connect(false, dst).await;
            // An authority with an IPv6 literal, as an app sends it.
            let req = Request::builder().method("GET").uri("/v6/a").header("host", format!("[::1]:{}", dst.port())).body(body("")).unwrap();
            let resp = c.send(req);
            let h = held(1).await;
            assert_eq!(h[0].host, "::1", "{pattern}");
            assert_eq!(decide(h[0].hid, Decision::Forward(None)), DecideStatus::Ok);
            assert_eq!(resp.await.unwrap().unwrap().0, 200);
        }
        assert_eq!(log.lock().len(), 3);
        assert_eq!(authority_host("[::1]"), "[::1]");
        assert_eq!(authority_host("[::1]:443"), "[::1]");
        assert_eq!(authority_host("fe80::1"), "fe80::1");
        assert_eq!(authority_host("a.com:8080"), "a.com");
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_header_that_is_not_utf8_keeps_its_bytes_through_an_edit() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/latin", |_| {});
        let (dst, log) = upstream(false).await;
        let c = connect(false, dst).await;
        let mut req = c.request("POST", "/latin/a", &[], body("orig"));
        req.headers_mut().insert("x-latin", http::HeaderValue::from_bytes(b"caf\xE9").unwrap());
        let resp = c.send(req);
        let h = held(1).await;
        let d = ENGINE.intercept.held_detail(h[0].hid).unwrap();
        // Only the body changes; the headers are those the editor was given.
        let edited = EditedRequest { method: d.method, url: d.url, headers: d.headers, body: b"changed".to_vec() };
        assert_eq!(decide(h[0].hid, Decision::Forward(Some(edited))), DecideStatus::Ok);
        assert_eq!(resp.await.unwrap().unwrap().0, 200);
        let seen = log.lock()[0].clone();
        assert_eq!(seen.headers.get("x-latin").unwrap().as_bytes(), b"caf\xE9");
        assert_eq!(&seen.body[..], b"changed");
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn extend_racing_a_decision_leaves_no_hold_mark() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _w = watching();
        enable("/race", |_| {});
        let (dst, _log) = upstream(true).await;
        let c = connect(true, dst).await;
        for i in 0..20 {
            let resp = c.send(c.request("GET", &format!("/race/{i}"), &[], body("")));
            let h = held(1).await;
            let hid = h[0].hid;
            let a = tokio::spawn(async move { ENGINE.intercept.decide(hid, Decision::Extend(5), DecidedBy::Phone) });
            let b = tokio::spawn(async move { ENGINE.intercept.decide(hid, Decision::Forward(None), DecidedBy::Web) });
            let _ = (a.await.unwrap(), b.await.unwrap());
            assert_eq!(resp.await.unwrap().unwrap().0, 200);
            trace(h[0].flow_id).await;
            tokio::time::sleep(Duration::from_millis(5)).await;
            assert!(ENGINE.store.detail(h[0].flow_id).unwrap().summary.hold.is_none(), "round {i}");
        }
    }
}

/// Mocks and rewrites end to end: an app connection through `serve_http` to a test server.
#[cfg(test)]
mod mock_tests {
    use super::intercept_tests::{connect, decide, held, hold_rule, watching};
    use super::*;
    use crate::api::model::{
        FlowDetail, HoldOutcome, InterceptSettings, MockAction, MockBody, MockBodyKind, MockFileRef, MockMark, MockOp, MockOpKind,
        MockReplace, MockRule, MockSettings, PathMatch, PathMatchKind,
    };
    use crate::intercept::{Decision, TEST_SERIAL as SERIAL};
    use http_body_util::Full;
    use std::convert::Infallible;
    use std::io::Write;
    use tokio::net::TcpListener;

    #[derive(Debug, Clone)]
    struct Seen {
        method: String,
        path: String,
        headers: http::HeaderMap,
        body: Bytes,
    }

    type Log = Arc<parking_lot::Mutex<Vec<Seen>>>;
    type Handler = Arc<dyn Fn(&Seen) -> Response<Full<Bytes>> + Send + Sync>;

    async fn upstream_with(h2: bool, handler: Handler) -> (SocketAddr, Log) {
        let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = listener.local_addr().unwrap();
        let log: Log = Arc::default();
        let log2 = log.clone();
        tokio::spawn(async move {
            loop {
                let Ok((tcp, _)) = listener.accept().await else { return };
                let (log, handler) = (log2.clone(), handler.clone());
                tokio::spawn(async move {
                    let svc = service_fn(move |req: Request<Incoming>| {
                        let (log, handler) = (log.clone(), handler.clone());
                        async move {
                            let (p, b) = req.into_parts();
                            let body = b.collect().await.map(|c| c.to_bytes()).unwrap_or_default();
                            let path = p.uri.path_and_query().map(|x| x.as_str().to_string()).unwrap_or_default();
                            let seen = Seen { method: p.method.to_string(), path, headers: p.headers, body };
                            let resp = handler(&seen);
                            log.lock().push(seen);
                            Ok::<_, Infallible>(resp)
                        }
                    });
                    let io = TokioIo::new(tcp);
                    if h2 {
                        let _ = server_h2::Builder::new(TokioExecutor::new()).serve_connection(io, svc).await;
                    } else {
                        let _ = server_h1::Builder::new().serve_connection(io, svc).await;
                    }
                });
            }
        });
        (addr, log)
    }

    fn ok_handler() -> Handler {
        Arc::new(|s: &Seen| Response::new(Full::new(Bytes::from(format!("ok {} {}", s.method, s.path)))))
    }

    /// The mock rules in force; when dropped, none (and the counters cleared).
    struct Rules;
    impl Drop for Rules {
        fn drop(&mut self) {
            ENGINE.mocks.reset_for_tests();
        }
    }
    fn rules(enabled: bool, list: Vec<MockRule>) -> Rules {
        ENGINE.mocks.reset_for_tests();
        ENGINE.mocks.set_settings(MockSettings { enabled, rules: list }).unwrap();
        Rules
    }

    fn keep() -> MockBody {
        MockBody { kind: MockBodyKind::Keep, inline: vec![], file: None, replacements: vec![] }
    }
    fn inline(b: &[u8]) -> MockBody {
        MockBody { kind: MockBodyKind::Inline, inline: b.to_vec(), ..keep() }
    }
    fn replace(find: &str, rep: &str, regex: bool) -> MockBody {
        MockBody {
            kind: MockBodyKind::FindReplace,
            replacements: vec![MockReplace { find: find.into(), replace: rep.into(), regex, ignore_case: false }],
            ..keep()
        }
    }
    fn op(kind: MockOpKind, name: &str, value: &str) -> MockOp {
        MockOp { kind, name: name.into(), value: value.into() }
    }

    fn rule(id: u32, action: MockAction, prefix: &str) -> MockRule {
        MockRule {
            id,
            enabled: true,
            name: String::new(),
            apps: vec![],
            hosts: vec!["127.0.0.1".into()],
            path: Some(PathMatch { kind: PathMatchKind::Prefix, pattern: prefix.into() }),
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
            body: keep(),
            delay_ms: 0,
            hits: 0,
            last_hit_ms: None,
            shadowed_by: None,
        }
    }

    fn hits(id: u32) -> i64 {
        ENGINE.mocks.settings().rules.iter().find(|r| r.id == id).unwrap().hits
    }

    /// The flow of `path` once it has ended.
    async fn finished(path: &str) -> FlowDetail {
        for _ in 0..500 {
            if let Some(s) = ENGINE.store.all_summaries().iter().rev().find(|s| s.path == path) {
                if s.state != "active" {
                    return ENGINE.store.detail(s.id).unwrap();
                }
            }
            tokio::time::sleep(Duration::from_millis(10)).await;
        }
        panic!("the flow of {path} did not end");
    }

    fn gzip(data: &[u8]) -> Vec<u8> {
        let mut e = flate2::write::GzEncoder::new(Vec::new(), flate2::Compression::default());
        e.write_all(data).unwrap();
        e.finish().unwrap()
    }

    fn brotli_enc(data: &[u8]) -> Vec<u8> {
        let mut out = Vec::new();
        {
            let mut w = brotli::CompressorWriter::new(&mut out, 4096, 5, 22);
            w.write_all(data).unwrap();
        }
        out
    }

    /// A body file in the mocks folder.
    fn body_file(id: &str, data: &[u8]) -> MockFileRef {
        let dir = ENGINE.mocks.files_dir().unwrap();
        std::fs::create_dir_all(&dir).unwrap();
        std::fs::write(dir.join(id), data).unwrap();
        MockFileRef { id: id.into(), name: "big.json".into(), mime: None, size: data.len() as i64 }
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn mock_answers_without_the_server_h1_and_h2() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        for h2 in [false, true] {
            let mut r = rule(1, MockAction::Mock, "/m/");
            r.status = Some(201);
            r.headers = vec![
                Header { name: "content-type".into(), value: "application/json".into() },
                Header { name: "content-length".into(), value: "999".into() },
                Header { name: "x-a".into(), value: "1".into() },
            ];
            r.body = inline(br#"{"ok":true}"#);
            let _r = rules(true, vec![r]);
            let (dst, log) = upstream_with(h2, ok_handler()).await;
            let c = connect(h2, dst).await;
            let path = format!("/m/x{h2}?q=1");
            let (status, headers, body) = c.send(c.request("POST", &path, &[], full("payload"))).await.unwrap().unwrap();
            assert_eq!(status, 201);
            assert_eq!(&body[..], br#"{"ok":true}"#);
            assert_eq!(headers.get("content-type").unwrap(), "application/json");
            assert_eq!(headers.get("content-length").unwrap(), "11", "the length comes from the body, h2={h2}");
            assert_eq!(headers.get("x-a").unwrap(), "1");
            assert_eq!(headers.get("x-httpsapsan").unwrap(), "mock");
            assert!(log.lock().is_empty(), "the server is not called");
            let d = finished(&path).await;
            assert_eq!(d.summary.mock, Some(MockMark { mock_rule: Some(1), ..Default::default() }));
            assert_eq!(d.summary.status, Some(201));
            assert_eq!(d.mock_trace.unwrap().mark.mock_rule, Some(1));
            assert_eq!(hits(1), 1);
            // The app's body is read in the background and recorded.
            let mut got = Vec::new();
            for _ in 0..200 {
                got = crate::api::get_body(d.summary.id, false, false).unwrap().bytes;
                if !got.is_empty() {
                    break;
                }
                tokio::time::sleep(Duration::from_millis(10)).await;
            }
            assert_eq!(got, b"payload");
        }
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn mock_file_is_streamed_h1_and_h2() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let data: Vec<u8> = (0..3 * 1024 * 1024 + 123).map(|i| (i % 251) as u8).collect();
        for h2 in [false, true] {
            let mut r = rule(2, MockAction::Mock, "/file/");
            r.body = MockBody { kind: MockBodyKind::File, file: Some(body_file("mtestbigfile01", &data)), ..keep() };
            let _r = rules(true, vec![r]);
            let (dst, log) = upstream_with(h2, ok_handler()).await;
            let c = connect(h2, dst).await;
            let path = format!("/file/{h2}");
            let (status, headers, body) = c.send(c.request("GET", &path, &[], full(""))).await.unwrap().unwrap();
            assert_eq!(status, 200);
            assert_eq!(body.len(), data.len());
            assert!(body[..] == data[..], "the file's bytes, h2={h2}");
            assert_eq!(headers.get("content-length").unwrap().to_str().unwrap(), data.len().to_string());
            assert_eq!(headers.get("content-type").unwrap(), "application/json", "by the file's name");
            assert!(log.lock().is_empty());
            assert_eq!(finished(&path).await.summary.response_size, data.len() as i64);
        }
    }

    /// A file body goes out in chunks of at most 64 KB as they are read: never whole in memory.
    #[tokio::test]
    async fn a_file_body_is_read_in_chunks() {
        let dir = std::env::temp_dir().join(format!("netsieve-filebody-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("f");
        let len = 5 * 1024 * 1024 + 7;
        std::fs::write(&path, vec![7u8; len]).unwrap();
        let (mut fb, size) = crate::mock::FileBody::open(&path).await.unwrap();
        assert_eq!(size, len as u64);
        assert_eq!(http_body::Body::size_hint(&fb).exact(), Some(len as u64));
        let (mut frames, mut total, mut biggest) = (0, 0, 0);
        while let Some(f) = fb.frame().await {
            let d = f.unwrap().into_data().unwrap();
            biggest = biggest.max(d.len());
            total += d.len();
            frames += 1;
        }
        assert_eq!(total, len);
        assert!(biggest <= crate::mock::CHUNK, "{biggest}");
        assert_eq!(frames, len.div_ceil(crate::mock::CHUNK));
        let _ = std::fs::remove_dir_all(dir);
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn rewrite_response_changes_status_headers_and_body_h1_and_h2() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let handler: Handler = Arc::new(|_s: &Seen| {
            Response::builder().header("x-server", "1").header("x-drop", "1").body(Full::new(Bytes::from_static(b"server body"))).unwrap()
        });
        for h2 in [false, true] {
            let mut r = rule(3, MockAction::RewriteResponse, "/rr/");
            r.status = Some(418);
            r.header_ops = vec![op(MockOpKind::Set, "X-Server", "2"), op(MockOpKind::Remove, "x-drop", ""), op(MockOpKind::Add, "x-new", "a")];
            r.body = inline(b"new");
            let _r = rules(true, vec![r]);
            let (dst, log) = upstream_with(h2, handler.clone()).await;
            let c = connect(h2, dst).await;
            let path = format!("/rr/{h2}");
            let (status, headers, body) = c.send(c.request("GET", &path, &[], full(""))).await.unwrap().unwrap();
            assert_eq!((status, &body[..]), (418, &b"new"[..]));
            assert_eq!(headers.get("content-length").unwrap(), "3");
            assert_eq!(headers.get("x-server").unwrap(), "2");
            assert!(headers.get("x-drop").is_none());
            assert_eq!(headers.get("x-new").unwrap(), "a");
            assert_eq!(log.lock().len(), 1, "the server is called");
            let d = finished(&path).await;
            assert_eq!(d.summary.status, Some(418));
            assert_eq!(d.summary.mock.as_ref().unwrap().response_rule, Some(3));
            let t = d.mock_trace.unwrap();
            assert_eq!(t.original_status, Some(200));
            assert!(t.original_response_headers.iter().any(|h| h.name == "x-drop"));
            assert!(t.response_body_changed);
            assert_eq!(crate::api::get_body(d.summary.id, true, false).unwrap().bytes, b"new");
        }
    }

    /// A compressed response is decoded for find and replace and goes out plain, with its new
    /// length (on HTTP/2 too); a body where nothing is found goes out as it came.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn rewrite_response_find_and_replace_in_a_compressed_body_h1_and_h2() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let json = br#"{"admin": false, "name":"a"}"#;
        for (enc, packed) in [("gzip", gzip(json)), ("br", brotli_enc(json))] {
            for h2 in [false, true] {
                let packed2 = packed.clone();
                let handler: Handler = Arc::new(move |_s: &Seen| {
                    Response::builder()
                        .header("content-encoding", enc)
                        .header("content-type", "application/json")
                        .body(Full::new(Bytes::from(packed2.clone())))
                        .unwrap()
                });
                let mut r = rule(4, MockAction::RewriteResponse, "/fr/");
                r.body = replace(r#""admin":\s*false"#, r#""admin": true"#, true);
                let mut miss = rule(5, MockAction::RewriteResponse, "/miss/");
                miss.body = replace("zzz", "y", false);
                let _r = rules(true, vec![r, miss]);
                let (dst, _log) = upstream_with(h2, handler).await;
                let c = connect(h2, dst).await;
                let path = format!("/fr/{enc}{h2}");
                let (status, headers, body) = c.send(c.request("GET", &path, &[], full(""))).await.unwrap().unwrap();
                assert_eq!(status, 200);
                assert_eq!(&body[..], br#"{"admin": true, "name":"a"}"#, "{enc} h2={h2}");
                assert!(headers.get("content-encoding").is_none());
                assert_eq!(headers.get("content-length").unwrap().to_str().unwrap(), body.len().to_string(), "{enc} h2={h2}");
                assert!(finished(&path).await.mock_trace.unwrap().response_body_changed);

                let path = format!("/miss/{enc}{h2}");
                let (_, headers, body) = c.send(c.request("GET", &path, &[], full(""))).await.unwrap().unwrap();
                assert_eq!(headers.get("content-encoding").unwrap(), enc, "nothing found: still compressed");
                assert_eq!(&body[..], &packed[..]);
                let d = finished(&path).await;
                assert_eq!(d.summary.mock.unwrap().response_rule, Some(5));
                assert!(!d.mock_trace.unwrap().response_body_changed);
            }
        }
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_body_too_big_for_find_and_replace_skips_the_rule() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let big = Bytes::from(vec![b'a'; crate::mock::EDIT_MAX + 10]);
        let big2 = big.clone();
        let handler: Handler = Arc::new(move |_s: &Seen| Response::builder().header("x-server", "1").body(Full::new(big2.clone())).unwrap());
        let mut r = rule(6, MockAction::RewriteResponse, "/big/");
        r.status = Some(500);
        r.body = replace("a", "b", false);
        let _r = rules(true, vec![r]);
        let (dst, _log) = upstream_with(false, handler).await;
        let c = connect(false, dst).await;
        let (status, _, body) = c.send(c.request("GET", "/big/x", &[], full(""))).await.unwrap().unwrap();
        assert_eq!(status, 200, "skipped whole: the status stays too");
        assert_eq!(body.len(), big.len());
        assert!(body.iter().all(|&b| b == b'a'));
        let d = finished("/big/x").await;
        assert!(d.summary.mock.is_none());
        let t = d.mock_trace.unwrap();
        assert_eq!((t.skipped[0].rule_id, t.skipped[0].reason.as_str()), (6, "body_too_large"));
        assert_eq!(hits(6), 0);
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn rewrite_request_h1_and_h2() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        for h2 in [false, true] {
            let mut r = rule(7, MockAction::RewriteRequest, "/rq/");
            r.method = Some("PUT".into());
            r.new_path = Some("/rq2/done".into());
            r.query_ops = vec![op(MockOpKind::Set, "a", "9"), op(MockOpKind::Remove, "b", ""), op(MockOpKind::Add, "c", "x y")];
            r.header_ops = vec![op(MockOpKind::Set, "x-a", "new"), op(MockOpKind::Remove, "x-del", ""), op(MockOpKind::Add, "x-add", "1")];
            r.body = replace(r#""id":(\d+)"#, r#""id":"$1""#, true);
            let _r = rules(true, vec![r]);
            let (dst, log) = upstream_with(h2, ok_handler()).await;
            let c = connect(h2, dst).await;
            let path = format!("/rq/x{h2}?a=1&b=2&a=3");
            let (status, _, body) = c
                .send(c.request("POST", &path, &[("x-a", "old"), ("x-del", "1"), ("content-type", "application/json")], full(r#"{"id":42}"#)))
                .await
                .unwrap()
                .unwrap();
            assert_eq!(status, 200);
            assert_eq!(&body[..], b"ok PUT /rq2/done?a=9&c=x%20y");
            let seen = log.lock()[0].clone();
            assert_eq!(seen.method, "PUT");
            assert_eq!(&seen.body[..], br#"{"id":"42"}"#);
            assert_eq!(seen.headers.get("content-length").unwrap(), "11", "h2={h2}");
            assert_eq!(seen.headers.get("x-a").unwrap(), "new");
            assert!(seen.headers.get("x-del").is_none());
            assert_eq!(seen.headers.get("x-add").unwrap(), "1");
            let d = finished("/rq2/done?a=9&c=x%20y").await;
            assert_eq!(d.summary.method, "PUT");
            assert!(d.url.ends_with("/rq2/done?a=9&c=x%20y"));
            assert_eq!(d.summary.mock.as_ref().unwrap().request_rule, Some(7));
            let t = d.mock_trace.unwrap();
            let o = t.original_request.unwrap();
            assert_eq!(o.method, "POST");
            assert!(o.url.ends_with(&path), "{}", o.url);
            assert_eq!(o.body, br#"{"id":42}"#);
            assert!(t.request_body_changed);
            assert_eq!(crate::api::get_body(d.summary.id, false, false).unwrap().bytes, br#"{"id":"42"}"#);
            assert_eq!(hits(7), 1);
            log.lock().clear();
        }
    }

    /// Rewrite the request, then hold it (the hold shows the rewritten request), then the mock
    /// answers: the server is never called.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn the_order_is_rewrite_hold_mock() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let mut rw = rule(8, MockAction::RewriteRequest, "/ord/");
        rw.new_path = Some("/held/x".into());
        let mut mock = rule(9, MockAction::Mock, "/held/");
        mock.body = inline(b"mocked");
        let _r = rules(true, vec![rw, mock]);
        let _w = watching();
        ENGINE.intercept.set_settings(InterceptSettings { enabled: true, rules: vec![hold_rule("/held/")], ..Default::default() });
        let (dst, log) = upstream_with(true, ok_handler()).await;
        let c = connect(true, dst).await;
        let resp = c.send(c.request("GET", "/ord/a", &[], full("")));
        let h = held(1).await;
        let detail = ENGINE.intercept.held_detail(h[0].hid).unwrap();
        assert!(detail.url.ends_with("/held/x"), "the hold shows the rewritten request: {}", detail.url);
        assert_eq!(decide(h[0].hid, Decision::Forward(None)), crate::api::model::DecideStatus::Ok);
        let (status, _, body) = resp.await.unwrap().unwrap();
        assert_eq!((status, &body[..]), (200, &b"mocked"[..]));
        assert!(log.lock().is_empty());
        let d = finished("/held/x").await;
        assert_eq!(d.summary.mock, Some(MockMark { request_rule: Some(8), mock_rule: Some(9), response_rule: None }));
        assert_eq!(d.intercept.unwrap().outcome, HoldOutcome::Forwarded);
        ENGINE.intercept.reset_for_tests();
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn the_delay_holds_the_response_back() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let mut r = rule(10, MockAction::Mock, "/slow/");
        r.delay_ms = 400;
        let mut rw = rule(11, MockAction::RewriteRequest, "/slow2/");
        rw.delay_ms = 300;
        let _r = rules(true, vec![r, rw]);
        let (dst, _log) = upstream_with(false, ok_handler()).await;
        let c = connect(false, dst).await;
        let t0 = std::time::Instant::now();
        let (status, _, _) = c.send(c.request("GET", "/slow/x", &[], full(""))).await.unwrap().unwrap();
        assert_eq!(status, 200);
        assert!(t0.elapsed() >= Duration::from_millis(400), "{:?}", t0.elapsed());
        assert_eq!(finished("/slow/x").await.mock_trace.unwrap().delay_ms, 400);
        let t0 = std::time::Instant::now();
        let (_, _, body) = c.send(c.request("GET", "/slow2/y", &[], full(""))).await.unwrap().unwrap();
        assert_eq!(&body[..], b"ok GET /slow2/y", "a request rule's delay on the server's answer");
        assert!(t0.elapsed() >= Duration::from_millis(300));
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn switched_off_rules_and_bypassed_hosts_change_nothing() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let mut r = rule(12, MockAction::Mock, "/off/");
        r.body = inline(b"mocked");
        let (dst, log) = upstream_with(false, ok_handler()).await;
        let c = connect(false, dst).await;

        // The switch off.
        let _r = rules(false, vec![r.clone()]);
        assert!(!ENGINE.mocks.active());
        let (_, _, body) = c.send(c.request("GET", "/off/a", &[], full(""))).await.unwrap().unwrap();
        assert_eq!(&body[..], b"ok GET /off/a");
        // The rule off.
        let mut off = r.clone();
        off.enabled = false;
        let _r = rules(true, vec![off]);
        assert!(!ENGINE.mocks.active());
        let (_, _, body) = c.send(c.request("GET", "/off/b", &[], full(""))).await.unwrap().unwrap();
        assert_eq!(&body[..], b"ok GET /off/b");
        // On, but the host is on the bypass list.
        let _r = rules(true, vec![r]);
        assert!(ENGINE.mocks.active() && ENGINE.block_quic(), "mocks block QUIC");
        let saved = std::mem::replace(&mut ENGINE.settings.write().bypass_hosts, vec!["127.0.0.1".into()]);
        assert_eq!(crate::mock::bypass_conflicts(&["127.0.0.1:8080".into()]), vec!["127.0.0.1".to_string()]);
        let (_, _, body) = c.send(c.request("GET", "/off/c", &[], full(""))).await.unwrap().unwrap();
        ENGINE.settings.write().bypass_hosts = saved;
        assert_eq!(&body[..], b"ok GET /off/c");
        assert_eq!(log.lock().len(), 3);
        for p in ["/off/a", "/off/b", "/off/c"] {
            let d = finished(p).await;
            assert!(d.summary.mock.is_none() && d.mock_trace.is_none(), "{p}");
        }
        assert_eq!(hits(12), 0);
        // And on for a host off the list.
        let (_, _, body) = c.send(c.request("GET", "/off/d", &[], full(""))).await.unwrap().unwrap();
        assert_eq!(&body[..], b"mocked");
        assert_eq!(hits(12), 1);
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_mock_made_from_a_flow_copies_its_response() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let _r = rules(true, vec![]);
        let small = br#"{"user":1}"#.to_vec();
        let large: Vec<u8> = (0..crate::mock::INLINE_MAX + 100).map(|i| b'a' + (i % 26) as u8).collect();
        let (s2, l2) = (small.clone(), large.clone());
        let handler: Handler = Arc::new(move |s: &Seen| {
            let body = if s.path.starts_with("/copy/small") { gzip(&s2) } else { gzip(&l2) };
            Response::builder()
                .status(203)
                .header("content-encoding", "gzip")
                .header("content-type", "application/json")
                .header("connection", "keep-alive")
                .header("x-keep", "1")
                .body(Full::new(Bytes::from(body)))
                .unwrap()
        });
        let (dst, _log) = upstream_with(false, handler).await;
        let c = connect(false, dst).await;
        c.send(c.request("GET", "/copy/small?token=1", &[], full(""))).await.unwrap().unwrap();
        let d = finished("/copy/small?token=1").await;
        let r = crate::api::mock_rule_from_flow(d.summary.id).unwrap();
        assert_eq!(r.action, MockAction::Mock);
        assert_eq!(r.hosts, vec![format!("127.0.0.1:{}", dst.port())]);
        assert_eq!(r.methods, vec!["GET".to_string()]);
        assert_eq!(r.path, Some(PathMatch { kind: PathMatchKind::Glob, pattern: "/copy/small".into() }));
        assert_eq!(r.status, Some(203));
        assert_eq!(r.body.kind, MockBodyKind::Inline);
        assert_eq!(r.body.inline, small, "decoded");
        let names: Vec<&str> = r.headers.iter().map(|h| h.name.as_str()).collect();
        assert!(names.contains(&"x-keep") && names.contains(&"content-type"), "{names:?}");
        assert!(!names.iter().any(|n| matches!(*n, "content-encoding" | "content-length" | "connection")), "{names:?}");
        // Saved, it answers the same request.
        ENGINE.mocks.set_settings(MockSettings { enabled: true, rules: vec![r] }).unwrap();
        let (status, _, body) = c.send(c.request("GET", "/copy/small?token=2", &[], full(""))).await.unwrap().unwrap();
        assert_eq!((status, &body[..]), (203, &small[..]));

        // A request the server never answered: what it matches, and an empty 200 to fill in.
        let id = d.summary.id;
        ENGINE.store.update(id, |r| {
            r.detail.summary.status = None;
            r.detail.summary.state = "error".into();
            r.detail.summary.app = Some(crate::api::model::AppInfo { uid: 10001, package: "com.bank.app".into(), label: "Bank".into() });
        });
        let r = crate::api::mock_rule_from_flow(id).unwrap();
        assert_eq!((r.status, r.body.kind, r.body.inline.len()), (Some(200), MockBodyKind::Inline, 0));
        assert_eq!(r.path.as_ref().unwrap().pattern, "/copy/small");
        assert_eq!(r.apps, vec!["com.bank.app".to_string()]);

        // A body over 1 MB goes to a file.
        c.send(c.request("GET", "/copy/large", &[], full(""))).await.unwrap().unwrap();
        let d = finished("/copy/large").await;
        let r = crate::api::mock_rule_from_flow(d.summary.id).unwrap();
        assert_eq!(r.body.kind, MockBodyKind::File);
        let f = r.body.file.unwrap();
        assert_eq!(f.size, large.len() as i64);
        assert_eq!(std::fs::read(ENGINE.mocks.files_dir().unwrap().join(&f.id)).unwrap(), large);
        assert!(f.name.ends_with(".json"));
    }
    /// A server answering 304 (with the Content-Length of the full body, as servers do) to a
    /// rule that sets 200: the app gets the rule's body, or an empty one with Content-Length 0;
    /// never a 200 that promises a body it does not send.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_status_with_a_body_in_place_of_304_h1_and_h2() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        for h2 in [false, true] {
            let handler: Handler = Arc::new(|_s: &Seen| {
                Response::builder().status(304).header("content-length", "50").header("etag", "\"v1\"").body(Full::new(Bytes::new())).unwrap()
            });
            let mut fresh = rule(31, MockAction::RewriteResponse, "/nm/inline");
            fresh.status = Some(200);
            fresh.body = inline(b"fresh body");
            let mut kept = rule(32, MockAction::RewriteResponse, "/nm/keep");
            kept.status = Some(200);
            let _r = rules(true, vec![fresh, kept]);
            let (dst, _log) = upstream_with(h2, handler).await;
            let c = connect(h2, dst).await;
            let path = format!("/nm/inline{h2}");
            let (status, headers, body) = c.send(c.request("GET", &path, &[("if-none-match", "\"v1\"")], full(""))).await.unwrap().unwrap();
            assert_eq!((status, &body[..]), (200, &b"fresh body"[..]), "h2={h2}");
            assert_eq!(headers.get("content-length").unwrap(), "10");
            assert!(finished(&path).await.mock_trace.unwrap().response_body_changed);
            let path = format!("/nm/keep{h2}");
            let (status, headers, body) = c.send(c.request("GET", &path, &[("if-none-match", "\"v1\"")], full(""))).await.unwrap().unwrap();
            assert_eq!((status, body.len()), (200, 0), "h2={h2}");
            if !h2 {
                assert_eq!(headers.get("content-length").unwrap(), "0");
            }
            let t = finished(&path).await.mock_trace.unwrap();
            assert_eq!(t.original_status, Some(304));
            assert!(!t.response_body_changed);
        }
    }

    /// A query value with quotes and braces is escaped, so the server gets the URL the flow shows.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_query_value_with_quotes_reaches_the_server_h1_and_h2() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        for h2 in [false, true] {
            let mut r = rule(33, MockAction::RewriteRequest, "/q/");
            r.query_ops = vec![op(MockOpKind::Set, "filter", r#"{"id":5} <a|b>"#)];
            r.header_ops = vec![op(MockOpKind::Set, "x-rewritten", "1")];
            let _r = rules(true, vec![r]);
            let (dst, log) = upstream_with(h2, ok_handler()).await;
            let c = connect(h2, dst).await;
            let path = format!("/q/a{h2}?x=1");
            let (status, _, _) = c.send(c.request("GET", &path, &[], full(""))).await.unwrap().unwrap();
            assert_eq!(status, 200);
            let seen = log.lock().last().cloned().unwrap();
            let want = format!("/q/a{h2}?x=1&filter=%7B%22id%22:5%7D%20%3Ca%7Cb%3E");
            assert_eq!(seen.path, want, "h2={h2}");
            assert_eq!(seen.headers.get("x-rewritten").unwrap(), "1");
            let d = finished(&want).await;
            assert_eq!(d.summary.mock.unwrap().request_rule, Some(33));
        }
    }

    /// A server body a rule replaces is not read for long: the next request on the same
    /// connection gets its answer at once, not after the endless body was read for a minute.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_replaced_endless_body_does_not_hold_the_next_request() {
        let _s = SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let dst = listener.local_addr().unwrap();
        tokio::spawn(async move {
            loop {
                let Ok((mut tcp, _)) = listener.accept().await else { return };
                tokio::spawn(async move {
                    loop {
                        let mut head = Vec::new();
                        let mut b = [0u8; 1];
                        while !head.ends_with(b"\r\n\r\n") {
                            if tcp.read(&mut b).await.unwrap_or(0) == 0 {
                                return;
                            }
                            head.push(b[0]);
                        }
                        if head.starts_with(b"GET /slow") {
                            let _ = tcp.write_all(b"HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\n\r\n5\r\nhello\r\n").await;
                            loop {
                                tokio::time::sleep(Duration::from_millis(300)).await;
                                if tcp.write_all(b"5\r\nmore!\r\n").await.is_err() {
                                    return;
                                }
                            }
                        }
                        if tcp.write_all(b"HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nok").await.is_err() {
                            return;
                        }
                    }
                });
            }
        });
        let mut r = rule(34, MockAction::RewriteResponse, "/slow");
        r.body = inline(b"mocked");
        let _r = rules(true, vec![r]);
        let c = connect(false, dst).await;
        let (_, _, body) = c.send(c.request("GET", "/slow", &[], full(""))).await.unwrap().unwrap();
        assert_eq!(&body[..], b"mocked");
        let started = std::time::Instant::now();
        let next = tokio::time::timeout(Duration::from_secs(10), c.send(c.request("GET", "/next", &[], full("")))).await;
        let (_, _, body) = next.expect("the next request was held").unwrap().unwrap();
        assert_eq!(&body[..], b"ok");
        assert!(started.elapsed() < Duration::from_secs(5), "{:?}", started.elapsed());
    }
}
