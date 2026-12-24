//! TUN device from the VpnService file descriptor and the capture loop on top of ipstack.

use std::io;
use std::net::{IpAddr, Ipv4Addr, SocketAddr};
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd, RawFd};
use std::pin::Pin;
use std::task::{ready, Context, Poll};
use std::time::Duration;

use ipstack::{IpStack, IpStackConfig, IpStackStream};
use tokio::io::unix::AsyncFd;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt, ReadBuf};
use tokio::net::{TcpStream, UdpSocket};
use tokio::sync::watch;

use crate::engine::ENGINE;

/// Fake DNS server address announced in the VPN; queries to it go to the real resolver.
pub const FAKE_DNS: Ipv4Addr = Ipv4Addr::new(10, 111, 0, 53);

pub struct TunDevice {
    fd: AsyncFd<OwnedFd>,
}

impl TunDevice {
    /// Takes ownership of `raw` (a detached VpnService descriptor).
    pub fn from_raw_fd(raw: RawFd) -> io::Result<Self> {
        unsafe {
            let flags = libc::fcntl(raw, libc::F_GETFL);
            if flags < 0 || libc::fcntl(raw, libc::F_SETFL, flags | libc::O_NONBLOCK) < 0 {
                return Err(io::Error::last_os_error());
            }
            let fd = AsyncFd::register(OwnedFd::from_raw_fd(raw))
                .map_err(|e| io::Error::other(e.to_string()))?;
            Ok(Self { fd })
        }
    }
}

impl AsyncRead for TunDevice {
    fn poll_read(self: Pin<&mut Self>, cx: &mut Context<'_>, buf: &mut ReadBuf<'_>) -> Poll<io::Result<()>> {
        loop {
            let mut guard = ready!(self.fd.poll_read_ready(cx))?;
            let unfilled = buf.initialize_unfilled();
            let res = guard.try_io(|inner| {
                let n = unsafe {
                    libc::read(inner.as_raw_fd(), unfilled.as_mut_ptr() as *mut libc::c_void, unfilled.len())
                };
                if n < 0 {
                    Err(io::Error::last_os_error())
                } else {
                    Ok(n as usize)
                }
            });
            match res {
                Ok(Ok(n)) => {
                    buf.advance(n);
                    return Poll::Ready(Ok(()));
                }
                Ok(Err(e)) => return Poll::Ready(Err(e)),
                Err(_would_block) => continue,
            }
        }
    }
}

impl AsyncWrite for TunDevice {
    fn poll_write(self: Pin<&mut Self>, cx: &mut Context<'_>, buf: &[u8]) -> Poll<io::Result<usize>> {
        loop {
            let mut guard = ready!(self.fd.poll_write_ready(cx))?;
            let res = guard.try_io(|inner| {
                let n = unsafe {
                    libc::write(inner.as_raw_fd(), buf.as_ptr() as *const libc::c_void, buf.len())
                };
                if n < 0 {
                    Err(io::Error::last_os_error())
                } else {
                    Ok(n as usize)
                }
            });
            match res {
                Ok(r) => return Poll::Ready(r),
                Err(_would_block) => continue,
            }
        }
    }
    fn poll_flush(self: Pin<&mut Self>, _: &mut Context<'_>) -> Poll<io::Result<()>> {
        Poll::Ready(Ok(()))
    }
    fn poll_shutdown(self: Pin<&mut Self>, _: &mut Context<'_>) -> Poll<io::Result<()>> {
        Poll::Ready(Ok(()))
    }
}

pub async fn run<D>(device: D, mtu: u16, mut stop: watch::Receiver<bool>)
where
    D: AsyncRead + AsyncWrite + Unpin + Send + 'static,
{
    let mut config = IpStackConfig::default();
    config.mtu_unchecked(mtu);
    config.udp_timeout(Duration::from_secs(60));
    let mut stack = IpStack::new(config, device);
    loop {
        tokio::select! {
            accepted = stack.accept() => {
                let Ok(stream) = accepted else { break };
                match stream {
                    IpStackStream::Tcp(tcp) => {
                        let src = tcp.local_addr();
                        let dst = tcp.peer_addr();
                        tokio::spawn(handle_tcp_entry(tcp, src, dst));
                    }
                    IpStackStream::Udp(udp) => {
                        let src = udp.local_addr();
                        let dst = udp.peer_addr();
                        tokio::spawn(handle_udp(udp, src, dst));
                    }
                    IpStackStream::UnknownTransport(_) | IpStackStream::UnknownNetwork(_) => {}
                }
            }
            _ = stop.changed() => break,
        }
    }
    log::info!("capture loop stopped");
}

async fn handle_tcp_entry<S>(stream: S, src: SocketAddr, dst: SocketAddr)
where
    S: AsyncRead + AsyncWrite + Unpin + Send + 'static,
{
    if dst.ip() == IpAddr::V4(FAKE_DNS) {
        if dst.port() == 53 {
            dns_over_tcp(stream).await;
        }
        // DNS over TLS to the fake server would never work: refuse so Android falls back.
        return;
    }
    crate::proxy::handle_tcp(stream, src, dst).await;
}

fn dns_upstream() -> IpAddr {
    ENGINE
        .dns_upstream
        .read()
        .parse()
        .unwrap_or(IpAddr::V4(Ipv4Addr::new(1, 1, 1, 1)))
}

async fn dns_over_tcp<S: AsyncRead + AsyncWrite + Unpin>(mut stream: S) {
    if let Ok(Ok(mut up)) = tokio::time::timeout(
        Duration::from_secs(10),
        TcpStream::connect(SocketAddr::new(dns_upstream(), 53)),
    )
    .await
    {
        let _ = tokio::io::copy_bidirectional(&mut stream, &mut up).await;
    }
}

async fn handle_udp<S>(stream: S, _src: SocketAddr, dst: SocketAddr)
where
    S: AsyncRead + AsyncWrite + Unpin + Send + 'static,
{
    let target = if dst.ip() == IpAddr::V4(FAKE_DNS) {
        if dst.port() != 53 {
            return;
        }
        SocketAddr::new(dns_upstream(), 53)
    } else {
        if dst.port() == 443 && ENGINE.block_quic() {
            // Dropping QUIC makes apps retry over TCP, where we can decrypt.
            return;
        }
        dst
    };
    let quic = target.port() == 443 && dst.ip() != IpAddr::V4(FAKE_DNS);
    let dns = dst.ip() == IpAddr::V4(FAKE_DNS);
    relay_udp(stream, target, quic, dns.then(Default::default)).await;
}

/// Relays datagrams between the app and `target` until either side ends or 60 s pass idle. A
/// `quic` flow (UDP to 443) ends as soon as QUIC is blocked; `dns` watches one to the resolver.
async fn relay_udp<S>(mut stream: S, target: SocketAddr, quic: bool, mut dns: Option<crate::dns::Watch>)
where
    S: AsyncRead + AsyncWrite + Unpin + Send + 'static,
{
    let bind: SocketAddr = if target.is_ipv4() { "0.0.0.0:0" } else { "[::]:0" }.parse().unwrap();
    let Ok(socket) = UdpSocket::bind(bind).await else { return };
    if socket.connect(target).await.is_err() {
        return;
    }
    let mut from_app = vec![0u8; 65535];
    let mut from_net = vec![0u8; 65535];
    loop {
        tokio::select! {
            r = stream.read(&mut from_app) => match r {
                Ok(0) | Err(_) => break,
                Ok(n) => {
                    // QUIC can become blocked mid-flow (intercept turned on during capture): an
                    // established session ends at its next datagram, so the app moves to TCP.
                    if quic && ENGINE.block_quic() {
                        break;
                    }
                    if let Some(answer) = dns.as_mut().and_then(|d| d.from_app(&from_app[..n])) {
                        if stream.write_all(&answer).await.is_err() { break }
                        continue;
                    }
                    if socket.send(&from_app[..n]).await.is_err() { break }
                }
            },
            r = socket.recv(&mut from_net) => match r {
                Ok(n) => {
                    if quic && ENGINE.block_quic() {
                        break;
                    }
                    if let Some(d) = &mut dns {
                        d.from_net(&from_net[..n]);
                    }
                    if stream.write_all(&from_net[..n]).await.is_err() { break }
                }
                Err(_) => break,
            },
            _ = tokio::time::sleep(Duration::from_secs(60)) => break,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::model::InterceptSettings;

    /// The HTTPS record of a host is answered here, with none, while the TLS of apps is decrypted;
    /// addresses, and the record with decryption off, come from the resolver.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn the_keys_that_hide_a_host_are_kept_from_apps() {
        let _s = crate::intercept::TEST_SERIAL.lock().await;
        if ENGINE.ca().is_none() {
            let dir = std::env::temp_dir().join(format!("httpsapsan-dns-{}", std::process::id()));
            *ENGINE.ca.write() = Some(std::sync::Arc::new(crate::ca::CertAuthority::load_or_create(&dir).unwrap()));
        }
        let resolver = UdpSocket::bind("127.0.0.1:0").await.unwrap();
        let target = resolver.local_addr().unwrap();
        tokio::spawn(async move {
            let mut buf = [0u8; 1500];
            while let Ok((n, from)) = resolver.recv_from(&mut buf).await {
                buf[2] |= 0x80;
                let _ = resolver.send_to(&buf[..n], from).await;
            }
        });
        let (mut app, relay) = tokio::io::duplex(1 << 16);
        tokio::spawn(relay_udp(relay, target, false, Some(Default::default())));
        let mut ask = async |id: u16, kind: u16| {
            let query = crate::dns::tests::query(id, "keys.example", kind);
            app.write_all(&query).await.unwrap();
            let mut buf = [0u8; 512];
            let n = tokio::time::timeout(Duration::from_secs(2), app.read(&mut buf)).await.unwrap().unwrap();
            assert_eq!(&buf[..2], &id.to_be_bytes());
            // The resolver of the test sends the whole query back, additional record and all.
            n == query.len()
        };
        assert!(ask(1, 1).await, "an address is asked of the resolver");
        assert!(crate::dns::take_lookup("keys.example").is_some());
        assert!(!ask(2, 65).await, "the HTTPS record is not");
        let decrypt = std::mem::replace(&mut ENGINE.settings.write().decrypt_tls, false);
        let passed = ask(3, 65).await;
        ENGINE.settings.write().decrypt_tls = decrypt;
        assert!(passed, "nothing is decrypted: left alone");
    }

    /// An established QUIC flow ends once intercept is turned on (QUIC is blocked from then on),
    /// not only flows that start later.
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_quic_flow_ends_once_quic_is_blocked() {
        let _s = crate::intercept::TEST_SERIAL.lock().await;
        ENGINE.intercept.reset_for_tests();
        let quic_setting = std::mem::replace(&mut ENGINE.settings.write().block_quic, false);
        assert!(!ENGINE.block_quic(), "QUIC allowed by the settings, intercept off");
        let echo = UdpSocket::bind("127.0.0.1:0").await.unwrap();
        let target = echo.local_addr().unwrap();
        tokio::spawn(async move {
            let mut buf = [0u8; 1500];
            while let Ok((n, from)) = echo.recv_from(&mut buf).await {
                let _ = echo.send_to(&buf[..n], from).await;
            }
        });
        let (mut app, relay) = tokio::io::duplex(1 << 16);
        let task = tokio::spawn(relay_udp(relay, target, true, None));
        let mut buf = [0u8; 16];
        app.write_all(b"one").await.unwrap();
        let n = tokio::time::timeout(Duration::from_secs(2), app.read(&mut buf)).await.unwrap().unwrap();
        assert_eq!(&buf[..n], b"one", "relayed while QUIC is allowed");

        ENGINE.intercept.set_settings(InterceptSettings { enabled: true, ..Default::default() });
        assert!(ENGINE.block_quic());
        app.write_all(b"two").await.unwrap();
        tokio::time::timeout(Duration::from_secs(2), task).await.expect("the flow ended").unwrap();
        ENGINE.intercept.reset_for_tests();
        ENGINE.settings.write().block_quic = quic_setting;
    }
}
