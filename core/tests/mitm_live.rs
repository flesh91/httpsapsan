//! Live check of the interception path (needs internet): an app-like client that trusts the
//! device CA talks to example.com through `proxy::handle_tcp`, over HTTP/1.1 and HTTP/2.
//! Run with `cargo test --test mitm_live -- --ignored --nocapture`.

use std::net::{SocketAddr, ToSocketAddrs};
use std::sync::Arc;

use http_body_util::{BodyExt, Empty};
use hyper_util::rt::{TokioExecutor, TokioIo};
use netsieve_core::api::{core_init, export_har, get_body};
use netsieve_core::engine::ENGINE;
use rustls::pki_types::{CertificateDer, ServerName};
use tokio::net::{TcpListener, TcpStream};

async fn client_tls(port: u16, alpn: &[u8]) -> tokio_rustls::client::TlsStream<TcpStream> {
    let ca = ENGINE.ca().unwrap();
    let mut roots = rustls::RootCertStore::empty();
    roots.add(CertificateDer::from(ca.cert_der.to_vec())).unwrap();
    let mut cfg = rustls::ClientConfig::builder().with_root_certificates(roots).with_no_client_auth();
    cfg.alpn_protocols = vec![alpn.to_vec()];
    let tcp = TcpStream::connect(("127.0.0.1", port)).await.unwrap();
    tokio_rustls::TlsConnector::from(Arc::new(cfg))
        .connect(ServerName::try_from("example.com").unwrap(), tcp)
        .await
        .expect("client trusts the leaf signed by our CA")
}

#[test]
#[ignore]
fn intercepts_https_h1_and_h2() {
    let dir = std::env::temp_dir().join(format!("netsieve-live-{}", std::process::id()));
    core_init(dir.to_string_lossy().into_owned()).unwrap();
    let dst: SocketAddr = ("example.com", 443)
        .to_socket_addrs()
        .unwrap()
        .find(|a| a.is_ipv4())
        .unwrap();

    ENGINE.runtime.block_on(async move {
        let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let port = listener.local_addr().unwrap().port();
        tokio::spawn(async move {
            loop {
                let (s, src) = listener.accept().await.unwrap();
                tokio::spawn(netsieve_core::proxy::handle_tcp(s, src, dst));
            }
        });

        // HTTP/1.1
        let tls = client_tls(port, b"http/1.1").await;
        let (mut send, conn) = hyper::client::conn::http1::handshake(TokioIo::new(tls)).await.unwrap();
        tokio::spawn(conn);
        let req = http::Request::get("/").header("host", "example.com").header("accept-encoding", "gzip")
            .body(Empty::<bytes::Bytes>::new()).unwrap();
        let resp = send.send_request(req).await.unwrap();
        assert_eq!(resp.status(), 200);
        let body = resp.into_body().collect().await.unwrap().to_bytes();
        assert!(!body.is_empty());

        // HTTP/2
        let tls = client_tls(port, b"h2").await;
        assert_eq!(tls.get_ref().1.alpn_protocol(), Some(&b"h2"[..]), "h2 negotiated end to end");
        let (mut send, conn) = hyper::client::conn::http2::handshake(TokioExecutor::new(), TokioIo::new(tls)).await.unwrap();
        tokio::spawn(conn);
        let req = http::Request::get("https://example.com/h2-check").body(Empty::<bytes::Bytes>::new()).unwrap();
        let resp = send.send_request(req).await.unwrap();
        let status = resp.status();
        let _ = resp.into_body().collect().await;
        assert!(status.as_u16() > 0);
        tokio::time::sleep(std::time::Duration::from_millis(200)).await;
    });

    let flows = ENGINE.store.all_summaries();
    for f in &flows {
        println!("#{} {} {} {}{} -> {:?} {} B {:?}", f.id, f.protocol, f.method, f.host, f.path, f.status, f.response_size, f.error);
    }
    let h1 = flows.iter().find(|f| f.protocol == "HTTP/1.1" && f.path == "/").expect("h1 flow");
    assert_eq!(h1.status, Some(200));
    assert_eq!(h1.state, "done");
    let body = get_body(h1.id, true, true).unwrap();
    assert!(String::from_utf8_lossy(&body.bytes).contains("Example Domain"), "decoded body readable");
    assert!(flows.iter().any(|f| f.protocol == "HTTP/2" && f.path == "/h2-check"));
    assert!(export_har(vec![]).contains("\"entries\""));
    std::fs::remove_dir_all(dir).ok();
}

#[test]
#[ignore]
fn replays_and_edits_a_request() {
    use netsieve_core::api::model::{ComposeRequest, Header};
    let dir = std::env::temp_dir().join(format!("netsieve-replay-{}", std::process::id()));
    core_init(dir.to_string_lossy().into_owned()).unwrap();
    let id = netsieve_core::api::send_request(ComposeRequest {
        method: "POST".into(),
        url: "https://httpbin.org/anything?from=netsieve".into(),
        headers: vec![Header { name: "Content-Type".into(), value: "application/json".into() }],
        body: br#"{"edited":true}"#.to_vec(),
        http1_only: false,
    })
    .unwrap();
    let d = netsieve_core::api::get_flow(id).unwrap();
    println!("{} {:?} {} {:?}", d.summary.protocol, d.summary.status, d.summary.state, d.summary.error);
    assert_eq!(d.summary.status, Some(200));
    assert_eq!(d.summary.tag.as_deref(), Some("replay"));
    let body = get_body(id, true, true).unwrap();
    assert!(String::from_utf8_lossy(&body.bytes).contains("\"edited\": true"));
    // Replay of the replay, unchanged, over HTTP/1.1 this time.
    let mut again = netsieve_core::api::compose_from(id).unwrap();
    again.http1_only = true;
    let id2 = netsieve_core::api::send_request(again).unwrap();
    assert_eq!(netsieve_core::api::get_flow(id2).unwrap().summary.status, Some(200));
    std::fs::remove_dir_all(dir).ok();
}
