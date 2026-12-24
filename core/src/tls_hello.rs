//! Minimal TLS ClientHello reader: SNI and ALPN, without consuming the bytes for good
//! (the caller replays them either to rustls or to the real server). And what the server chose,
//! read from its hello as a tunnel passes it on.

use std::io;
use std::pin::Pin;
use std::task::{ready, Context, Poll};
use std::time::Duration;

use rustls::{CipherSuite, ProtocolVersion};
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, ReadBuf};

#[derive(Debug, Default, Clone)]
pub struct ClientHello {
    pub sni: Option<String>,
    pub alpn: Vec<Vec<u8>>,
}

const MAX_HELLO: usize = 64 * 1024;

/// `initial` holds bytes already read and starts with 0x16. Reads more until the whole
/// ClientHello handshake message is available. Returns every byte read so far.
pub async fn read_client_hello<R: AsyncRead + Unpin>(
    stream: &mut R,
    mut buf: Vec<u8>,
) -> std::io::Result<(Vec<u8>, Option<ClientHello>)> {
    loop {
        match try_parse(&buf) {
            Parse::Done(hello) => return Ok((buf, Some(hello))),
            Parse::Invalid => return Ok((buf, None)),
            Parse::NeedMore => {}
        }
        if buf.len() >= MAX_HELLO {
            return Ok((buf, None));
        }
        let mut chunk = [0u8; 4096];
        let n = tokio::time::timeout(Duration::from_secs(10), stream.read(&mut chunk))
            .await
            .map_err(|_| std::io::Error::new(std::io::ErrorKind::TimedOut, "ClientHello timeout"))??;
        if n == 0 {
            return Ok((buf, None));
        }
        buf.extend_from_slice(&chunk[..n]);
    }
}

enum Parse<T> {
    Done(T),
    NeedMore,
    Invalid,
}

fn try_parse(data: &[u8]) -> Parse<ClientHello> {
    parse_handshake(data, 0x01, parse_body)
}

/// The first handshake message of a side, when it is of type `kind`.
fn parse_handshake<T>(data: &[u8], kind: u8, body: fn(&[u8]) -> Option<T>) -> Parse<T> {
    // Concatenate handshake-record payloads.
    let mut handshake = Vec::new();
    let mut pos = 0;
    let mut other = false;
    while pos + 5 <= data.len() {
        if data[pos] != 0x16 {
            // What follows a server's hello (TLS 1.3 goes on encrypted), often in the same read.
            other = true;
            break;
        }
        let len = u16::from_be_bytes([data[pos + 3], data[pos + 4]]) as usize;
        if pos + 5 + len > data.len() {
            handshake.extend_from_slice(&data[pos + 5..]);
            break;
        }
        handshake.extend_from_slice(&data[pos + 5..pos + 5 + len]);
        pos += 5 + len;
    }
    // Another record in the middle of the message, or in place of it.
    let more = if other { Parse::Invalid } else { Parse::NeedMore };
    if handshake.len() < 4 {
        return more;
    }
    if handshake[0] != kind {
        return Parse::Invalid;
    }
    let body_len = ((handshake[1] as usize) << 16) | ((handshake[2] as usize) << 8) | handshake[3] as usize;
    if handshake.len() < 4 + body_len {
        return more;
    }
    match body(&handshake[4..4 + body_len]) {
        Some(h) => Parse::Done(h),
        None => Parse::Invalid,
    }
}

struct Cursor<'a> {
    d: &'a [u8],
    p: usize,
}

impl<'a> Cursor<'a> {
    fn take(&mut self, n: usize) -> Option<&'a [u8]> {
        let s = self.d.get(self.p..self.p + n)?;
        self.p += n;
        Some(s)
    }
    fn u8(&mut self) -> Option<usize> {
        self.take(1).map(|b| b[0] as usize)
    }
    fn u16(&mut self) -> Option<usize> {
        self.take(2).map(|b| u16::from_be_bytes([b[0], b[1]]) as usize)
    }
}

fn parse_body(body: &[u8]) -> Option<ClientHello> {
    let mut c = Cursor { d: body, p: 0 };
    c.take(2 + 32)?; // version, random
    let sid = c.u8()?;
    c.take(sid)?;
    let suites = c.u16()?;
    c.take(suites)?;
    let comp = c.u8()?;
    c.take(comp)?;
    let mut hello = ClientHello::default();
    if c.p == body.len() {
        return Some(hello);
    }
    let ext_len = c.u16()?;
    let exts = c.take(ext_len)?;
    let mut e = Cursor { d: exts, p: 0 };
    while e.p < exts.len() {
        let typ = e.u16()?;
        let len = e.u16()?;
        let data = e.take(len)?;
        match typ {
            0 => hello.sni = parse_sni(data),
            16 => hello.alpn = parse_alpn(data).unwrap_or_default(),
            _ => {}
        }
    }
    Some(hello)
}

fn parse_sni(data: &[u8]) -> Option<String> {
    let mut c = Cursor { d: data, p: 0 };
    let list = c.u16()?;
    let end = c.p + list;
    while c.p < end {
        let kind = c.u8()?;
        let len = c.u16()?;
        let name = c.take(len)?;
        if kind == 0 {
            return String::from_utf8(name.to_vec()).ok();
        }
    }
    None
}

fn parse_alpn(data: &[u8]) -> Option<Vec<Vec<u8>>> {
    let mut c = Cursor { d: data, p: 0 };
    let list = c.u16()?;
    let end = c.p + list;
    let mut out = Vec::new();
    while c.p < end {
        let len = c.u8()?;
        out.push(c.take(len)?.to_vec());
    }
    Some(out)
}

/// What the server chose for the connection. TLS 1.3 encrypts its ALPN.
#[derive(Debug, Default, Clone, PartialEq, Eq)]
pub struct ServerHello {
    pub version: String,
    pub cipher: String,
    pub alpn: Option<String>,
}

fn parse_server_body(body: &[u8]) -> Option<ServerHello> {
    let mut c = Cursor { d: body, p: 0 };
    let mut version = c.u16()? as u16;
    c.take(32)?; // random
    let sid = c.u8()?;
    c.take(sid)?;
    let cipher = c.u16()? as u16;
    c.take(1)?; // compression
    let mut alpn = None;
    if c.p < body.len() {
        let ext_len = c.u16()?;
        let mut e = Cursor { d: c.take(ext_len)?, p: 0 };
        while e.p < e.d.len() {
            let typ = e.u16()?;
            let len = e.u16()?;
            let data = e.take(len)?;
            match typ {
                16 => alpn = parse_alpn(data).and_then(|l| l.first().map(|p| String::from_utf8_lossy(p).into_owned())),
                // TLS 1.3 names itself here; the field before it stays at 1.2.
                43 if len == 2 => version = u16::from_be_bytes([data[0], data[1]]),
                _ => {}
            }
        }
    }
    Some(ServerHello { version: version_name(version.into()), cipher: cipher_name(cipher.into()), alpn })
}

pub fn version_name(v: ProtocolVersion) -> String {
    match v {
        ProtocolVersion::TLSv1_3 => "TLS 1.3".into(),
        ProtocolVersion::TLSv1_2 => "TLS 1.2".into(),
        ProtocolVersion::TLSv1_1 => "TLS 1.1".into(),
        ProtocolVersion::TLSv1_0 => "TLS 1.0".into(),
        ProtocolVersion::SSLv3 => "SSL 3.0".into(),
        other => format!("0x{:04x}", u16::from(other)),
    }
}

/// The standard (IANA) name of a cipher suite, its number when it has none here.
pub fn cipher_name(c: CipherSuite) -> String {
    match c.as_str() {
        Some(name) => name.replacen("TLS13_", "TLS_", 1),
        None => format!("0x{:04x}", u16::from(c)),
    }
}

/// Bytes of the server kept while its hello is not whole.
const MAX_SERVER_HELLO: usize = 16 * 1024;

/// A tunnel's connection to the server: passes everything on and reads the server's hello by the
/// way, for `found`, once.
pub struct HelloTap<S, F> {
    inner: S,
    seen: Vec<u8>,
    found: Option<F>,
}

impl<S, F: FnOnce(ServerHello)> HelloTap<S, F> {
    pub fn new(inner: S, found: Option<F>) -> Self {
        Self { inner, seen: Vec::new(), found }
    }

    fn look(&mut self, data: &[u8]) {
        if self.found.is_none() || data.is_empty() {
            return;
        }
        self.seen.extend_from_slice(data);
        match parse_handshake(&self.seen, 0x02, parse_server_body) {
            Parse::NeedMore if self.seen.len() < MAX_SERVER_HELLO => return,
            Parse::Done(hello) => {
                if let Some(found) = self.found.take() {
                    found(hello);
                }
            }
            _ => self.found = None,
        }
        self.seen = Vec::new();
    }
}

impl<S: AsyncRead + Unpin, F: FnOnce(ServerHello) + Unpin> AsyncRead for HelloTap<S, F> {
    fn poll_read(mut self: Pin<&mut Self>, cx: &mut Context<'_>, buf: &mut ReadBuf<'_>) -> Poll<io::Result<()>> {
        let before = buf.filled().len();
        ready!(Pin::new(&mut self.inner).poll_read(cx, buf))?;
        self.look(&buf.filled()[before..]);
        Poll::Ready(Ok(()))
    }
}

impl<S: AsyncWrite + Unpin, F: Unpin> AsyncWrite for HelloTap<S, F> {
    fn poll_write(mut self: Pin<&mut Self>, cx: &mut Context<'_>, buf: &[u8]) -> Poll<io::Result<usize>> {
        Pin::new(&mut self.inner).poll_write(cx, buf)
    }
    fn poll_flush(mut self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<io::Result<()>> {
        Pin::new(&mut self.inner).poll_flush(cx)
    }
    fn poll_shutdown(mut self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<io::Result<()>> {
        Pin::new(&mut self.inner).poll_shutdown(cx)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn server_hello(version: Option<u16>, cipher: u16, alpn: Option<&str>) -> Vec<u8> {
        let mut exts = Vec::new();
        if let Some(v) = version {
            exts.extend([0, 43, 0, 2]);
            exts.extend(v.to_be_bytes());
        }
        if let Some(p) = alpn {
            exts.extend([0, 16, 0, p.len() as u8 + 3, 0, p.len() as u8 + 1, p.len() as u8]);
            exts.extend(p.as_bytes());
        }
        let mut body = vec![3, 3];
        body.extend([0u8; 32]);
        body.push(0);
        body.extend(cipher.to_be_bytes());
        body.push(0);
        body.extend((exts.len() as u16).to_be_bytes());
        body.extend(exts);
        let mut rec = vec![0x16, 3, 3, 0, body.len() as u8 + 4, 2, 0, 0, body.len() as u8];
        rec.extend(body);
        rec
    }

    #[tokio::test]
    async fn a_tunnel_tells_what_the_server_chose() {
        let hello = |v: &str, c: &str, a: Option<&str>| ServerHello { version: v.into(), cipher: c.into(), alpn: a.map(Into::into) };
        for (data, want) in [
            (server_hello(Some(0x0304), 0x1301, None), Some(hello("TLS 1.3", "TLS_AES_128_GCM_SHA256", None))),
            (server_hello(None, 0xc02f, Some("h2")), Some(hello("TLS 1.2", "TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256", Some("h2")))),
            (server_hello(None, 0x5a5a, None), Some(hello("TLS 1.2", "0x5a5a", None))),
            // An alert in place of a hello.
            (vec![0x15, 3, 3, 0, 2, 2, 40], None),
        ] {
            let mut all = data.clone();
            all.extend_from_slice(b"what follows the hello");
            let (mut server, client) = tokio::io::duplex(7);
            let sent = all.clone();
            tokio::spawn(async move { tokio::io::AsyncWriteExt::write_all(&mut server, &sent).await });
            let mut got = None;
            let mut out = Vec::new();
            HelloTap::new(client, Some(|h| got = Some(h))).read_to_end(&mut out).await.unwrap();
            assert_eq!(out, all, "passed on as it came");
            assert_eq!(got, want);
        }
    }

    fn hello_with(sni: &str, alpn: &[&str]) -> Vec<u8> {
        let mut exts = Vec::new();
        let mut sni_ext = Vec::new();
        sni_ext.extend_from_slice(&((sni.len() + 3) as u16).to_be_bytes());
        sni_ext.push(0);
        sni_ext.extend_from_slice(&(sni.len() as u16).to_be_bytes());
        sni_ext.extend_from_slice(sni.as_bytes());
        exts.extend_from_slice(&0u16.to_be_bytes());
        exts.extend_from_slice(&(sni_ext.len() as u16).to_be_bytes());
        exts.extend_from_slice(&sni_ext);
        let mut list = Vec::new();
        for p in alpn {
            list.push(p.len() as u8);
            list.extend_from_slice(p.as_bytes());
        }
        exts.extend_from_slice(&16u16.to_be_bytes());
        exts.extend_from_slice(&((list.len() + 2) as u16).to_be_bytes());
        exts.extend_from_slice(&(list.len() as u16).to_be_bytes());
        exts.extend_from_slice(&list);

        let mut body = vec![3, 3];
        body.extend_from_slice(&[0u8; 32]);
        body.push(0);
        body.extend_from_slice(&[0, 2, 0x13, 0x01]);
        body.extend_from_slice(&[1, 0]);
        body.extend_from_slice(&(exts.len() as u16).to_be_bytes());
        body.extend_from_slice(&exts);
        let mut hs = vec![1, 0, (body.len() >> 8) as u8, body.len() as u8];
        hs.extend_from_slice(&body);
        let mut rec = vec![0x16, 3, 1];
        rec.extend_from_slice(&(hs.len() as u16).to_be_bytes());
        rec.extend_from_slice(&hs);
        rec
    }

    #[test]
    fn parses_sni_and_alpn() {
        let data = hello_with("api.example.com", &["h2", "http/1.1"]);
        match try_parse(&data) {
            Parse::Done(h) => {
                assert_eq!(h.sni.as_deref(), Some("api.example.com"));
                assert_eq!(h.alpn, vec![b"h2".to_vec(), b"http/1.1".to_vec()]);
            }
            _ => panic!("not parsed"),
        }
        assert!(matches!(try_parse(&data[..20]), Parse::NeedMore));
    }
}
