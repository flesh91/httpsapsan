//! Sending a request from HttpSapsan itself: replay of a captured flow, or an edited copy.
//! The exchange is recorded like captured traffic, tagged "replay".
#![allow(deprecated)]

use std::time::{Duration, Instant};

use anyhow::{bail, Context, Result};
use bytes::Bytes;
use http::{HeaderName, HeaderValue, Method, Request, Uri, Version};
use http_body_util::{BodyExt, Full};
use hyper::client::conn::{http1, http2};
use hyper_util::rt::{TokioExecutor, TokioIo};
use rustls::pki_types::ServerName;
use tokio::net::TcpStream;
use tokio_rustls::TlsConnector;

use crate::api::model::{ComposeRequest, FlowDetail, FlowSummary};
use crate::engine::ENGINE;
use crate::proxy::{ms_since, tls_info, BoxIo};
use crate::store::{ConnInfo, FlowStore, Part};
use crate::tee::{BoxError, TeeBody};

const TIMEOUT: Duration = Duration::from_secs(30);

/// Builds the editable request from a captured flow.
pub fn compose_from(id: i64) -> Option<ComposeRequest> {
    ENGINE.store.with_record(id, |rec| {
        let d = &rec.detail;
        ComposeRequest {
            method: d.summary.method.clone(),
            url: d.url.clone(),
            headers: d
                .request_headers
                .iter()
                .filter(|h| !h.name.starts_with(':'))
                .cloned()
                .collect(),
            body: rec.request_body.clone(),
            http1_only: false,
        }
    })
}

pub async fn send(req: ComposeRequest) -> Result<i64> {
    send_from(req, None).await
}

/// Like [send]; a request made from captured flow `source` (sent again, edited, cloned) keeps
/// that flow's app, so it is listed with the app's traffic rather than under no app.
pub async fn send_from(req: ComposeRequest, source: Option<i64>) -> Result<i64> {
    let app = source.and_then(|id| ENGINE.store.with_record(id, |rec| rec.detail.summary.app.clone())).flatten();
    let uri: Uri = req.url.trim().parse().context("URL")?;
    let tls = match uri.scheme_str() {
        Some("https") => true,
        Some("http") => false,
        _ => bail!("URL must start with http:// or https://"),
    };
    let host = uri.host().context("URL has no host")?.trim_matches(['[', ']']).to_owned();
    let port = uri.port_u16().unwrap_or(if tls { 443 } else { 80 });
    let method = Method::from_bytes(req.method.trim().to_ascii_uppercase().as_bytes()).context("method")?;
    let path = uri.path_and_query().map(|p| p.as_str().to_owned()).unwrap_or_else(|| "/".into());

    let st = ENGINE.store.clone();
    let mut detail = FlowDetail {
        summary: FlowSummary {
            protocol: "HTTP/1.1".into(),
            scheme: if tls { "https" } else { "http" }.into(),
            method: method.to_string(),
            host: host.clone(),
            port: port as i32,
            path: path.clone(),
            tag: Some("replay".into()),
            app,
            ..Default::default()
        },
        url: req.url.trim().to_owned(),
        client_addr: "HttpSapsan".into(),
        request_headers: req.headers.clone(),
        ..Default::default()
    };
    detail.http_version = "HTTP/1.1".into();
    let id = st.create(detail);
    match exchange(id, &st, req, uri, method, tls, host, port, path).await {
        Ok(()) => Ok(id),
        Err(e) => {
            st.fail(id, format!("{e:#}"));
            Ok(id)
        }
    }
}

/// The URI of an HTTP/2 request: a Host header names the site there too, as curl and OkHttp do it;
/// the connection still goes to the host of the URL. No name and password in it.
fn h2_uri(uri: &Uri, headers: &[crate::api::model::Header]) -> Result<Uri> {
    let named = headers.iter().find(|h| h.name.trim().eq_ignore_ascii_case("host")).map(|h| h.value.trim());
    let own = uri.authority().context("URL has no host")?.as_str();
    let authority = match named {
        Some(v) if !v.is_empty() => v,
        _ => own.rsplit_once('@').map_or(own, |(_, host)| host),
    };
    let mut parts = uri.clone().into_parts();
    parts.authority = Some(authority.parse().context("Host")?);
    Ok(Uri::from_parts(parts)?)
}

#[allow(clippy::too_many_arguments)]
async fn exchange(
    id: i64,
    st: &std::sync::Arc<FlowStore>,
    req: ComposeRequest,
    uri: Uri,
    method: Method,
    tls: bool,
    host: String,
    port: u16,
    path: String,
) -> Result<()> {
    let mut info = ConnInfo::default();
    let at = Instant::now();
    let addr = tokio::net::lookup_host((host.as_str(), port))
        .await
        .context("DNS")?
        .next()
        .context("DNS: no address")?;
    // An address in the URL is not looked up.
    if host.parse::<std::net::IpAddr>().is_err() {
        info.dns_ms = ms_since(at);
    }
    st.update(id, |r| r.detail.server_addr = addr.to_string());
    let at = Instant::now();
    let tcp = tokio::time::timeout(TIMEOUT, TcpStream::connect(addr)).await.context("connect timeout")??;
    info.connect_ms = ms_since(at);
    let _ = tcp.set_nodelay(true);

    let (io, h2): (BoxIo, bool) = if tls {
        let alpn: Vec<Vec<u8>> = if req.http1_only {
            vec![b"http/1.1".to_vec()]
        } else {
            vec![b"h2".to_vec(), b"http/1.1".to_vec()]
        };
        let name = ServerName::try_from(host.clone())?;
        let at = Instant::now();
        let stream = tokio::time::timeout(TIMEOUT, TlsConnector::from(ENGINE.tls_client(alpn)).connect(name, tcp))
            .await
            .context("TLS timeout")??;
        info.tls_ms = ms_since(at);
        tls_info(&mut info, stream.get_ref().1);
        let h2 = stream.get_ref().1.alpn_protocol() == Some(b"h2");
        (Box::new(stream), h2)
    } else {
        (Box::new(tcp), false)
    };

    let mut builder = Request::builder()
        .method(method)
        .uri(if h2 { h2_uri(&uri, &req.headers)? } else { path.parse::<Uri>()? })
        .version(if h2 { Version::HTTP_2 } else { Version::HTTP_11 });
    let mut has_host = false;
    for h in &req.headers {
        let name = h.name.trim();
        if name.is_empty() || name.starts_with(':') {
            continue;
        }
        let lower = name.to_ascii_lowercase();
        if lower == "host" {
            has_host = true;
            if h2 {
                continue;
            }
        }
        // The length comes from the body; connection headers are not allowed in HTTP/2.
        if lower == "content-length" || (h2 && matches!(lower.as_str(), "connection" | "keep-alive" | "transfer-encoding" | "upgrade")) {
            continue;
        }
        // from_bytes, not from_str: values with UTF-8 (Cyrillic and the like) go out as the bytes
        // apps send, which HTTP allows as obs-text.
        builder = builder.header(HeaderName::from_bytes(name.as_bytes())?, HeaderValue::from_bytes(h.value.trim().as_bytes())?);
    }
    if !h2 && !has_host {
        let value = if (tls && port == 443) || (!tls && port == 80) { host.clone() } else { format!("{host}:{port}") };
        builder = builder.header("host", value);
    }
    let body = Bytes::from(req.body.clone());
    let request = builder.body(TeeBody::new(Full::new(body), st.clone(), id, Part::Request).map_err(|never| -> BoxError { match never {} }))?;
    st.update(id, |r| {
        r.detail.summary.protocol = if h2 { "HTTP/2" } else { "HTTP/1.1" }.into();
        r.detail.http_version = format!("{:?}", request.version());
        r.detail.request_headers = FlowStore::summary_headers(request.headers());
    });

    let resp = if h2 {
        let (mut send, conn) = http2::handshake(TokioExecutor::new(), TokioIo::new(io)).await?;
        tokio::spawn(conn);
        st.sending(id, &info, false);
        tokio::time::timeout(TIMEOUT, send.send_request(request)).await.context("response timeout")??
    } else {
        let (mut send, conn) = http1::handshake(TokioIo::new(io)).await?;
        tokio::spawn(conn);
        st.sending(id, &info, false);
        tokio::time::timeout(TIMEOUT, send.send_request(request)).await.context("response timeout")??
    };

    let status = resp.status();
    let content_type = resp
        .headers()
        .get(http::header::CONTENT_TYPE)
        .and_then(|v| v.to_str().ok())
        .map(str::to_owned);
    st.update(id, |r| {
        r.detail.summary.status = Some(status.as_u16() as i32);
        r.detail.summary.content_type = content_type;
        r.detail.response_reason = status.canonical_reason().map(str::to_owned);
        r.detail.response_headers = FlowStore::summary_headers(resp.headers());
        r.answered();
    });
    let body = TeeBody::new(resp.into_body(), st.clone(), id, Part::Response)
        .map_err(|e| Box::new(e) as BoxError);
    tokio::time::timeout(Duration::from_secs(120), body.collect()).await.context("body timeout")?.map_err(|e| anyhow::anyhow!(e))?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::model::Header;

    #[test]
    fn an_h2_request_names_the_site_of_its_host_header() {
        let host = |v: &str| vec![Header { name: "Host".into(), value: v.into() }];
        let uri: Uri = "https://me:pw@10.0.0.5:8443/a?b=1".parse().unwrap();
        assert_eq!(h2_uri(&uri, &[]).unwrap(), "https://10.0.0.5:8443/a?b=1");
        assert_eq!(h2_uri(&uri, &host("app.example.com")).unwrap(), "https://app.example.com/a?b=1");
        assert_eq!(h2_uri(&uri, &host("")).unwrap(), "https://10.0.0.5:8443/a?b=1");
        assert!(h2_uri(&uri, &host("a b")).is_err());
        let bare: Uri = "https://a.example".parse().unwrap();
        assert_eq!(h2_uri(&bare, &[]).unwrap().path(), "/");
    }
}
