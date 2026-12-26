//! Body decoding for display, cURL commands and HAR export.

use std::io::Read;

use base64_lite::encode as b64;
use serde_json::{json, Value};

use crate::api::model::{FlowDetail, Header};
use crate::store::FlowRecord;

pub fn header<'a>(headers: &'a [Header], name: &str) -> Option<&'a str> {
    headers.iter().find(|h| h.name.eq_ignore_ascii_case(name)).map(|h| h.value.as_str())
}

/// Removes Content-Encoding layers; `None` if an encoding is unknown or the data is broken.
pub fn decode_body(data: &[u8], encoding: Option<&str>) -> Option<Vec<u8>> {
    let Some(encoding) = encoding else { return Some(data.to_vec()) };
    let mut current = data.to_vec();
    for layer in encoding.split(',').map(|e| e.trim().to_ascii_lowercase()).rev() {
        current = match layer.as_str() {
            "" | "identity" => current,
            "gzip" | "x-gzip" => read_all(flate2::read::MultiGzDecoder::new(&current[..]))?,
            "deflate" => read_all(flate2::read::ZlibDecoder::new(&current[..]))
                .or_else(|| read_all(flate2::read::DeflateDecoder::new(&current[..])))?,
            "br" => read_all(brotli::Decompressor::new(&current[..], 64 * 1024))?,
            "zstd" => zstd::stream::decode_all(&current[..]).ok()?,
            _ => return None,
        };
    }
    Some(current)
}

fn read_all(mut r: impl Read) -> Option<Vec<u8>> {
    let mut out = Vec::new();
    r.read_to_end(&mut out).ok()?;
    Some(out)
}

fn shell_quote(s: &str) -> String {
    format!("'{}'", s.replace('\'', "'\\''"))
}

/// Whether a Host header says what curl says by itself for this address.
fn is_host_of(value: &str, url: &str) -> bool {
    let plain = |s: &str, port: &str| s.trim().strip_suffix(port).unwrap_or(s.trim()).to_ascii_lowercase();
    let (port, rest) = match url.split_once("://") {
        Some((s, rest)) if s.eq_ignore_ascii_case("https") => (":443", rest),
        Some((_, rest)) => (":80", rest),
        None => (":80", url),
    };
    let authority = rest.split(['/', '?', '#']).next().unwrap_or_default();
    let host = authority.rsplit_once('@').map_or(authority, |(_, h)| h);
    value.trim().is_empty() || plain(value, port) == plain(host, port)
}

pub fn curl(rec: &FlowRecord) -> String {
    let d = &rec.detail;
    let has_body = !rec.request_body.is_empty();
    let mut parts = vec!["curl".to_owned()];
    // Its own patterns: {a,b} would send two requests, [x] is an error.
    if d.url.contains(['[', ']', '{', '}']) {
        parts.push("-g".into());
    }
    match d.summary.method.as_str() {
        // With a body curl sends a POST unless it is told otherwise.
        "GET" if !has_body => {}
        // After -X HEAD curl waits for a body that never comes; -I takes no data, though.
        "HEAD" if !has_body => parts.push("-I".into()),
        m if m.bytes().all(|b| b.is_ascii_alphabetic()) => parts.push(format!("-X {m}")),
        // A method may have ` and $ in it, which a shell would run.
        m => parts.push(format!("-X {}", shell_quote(m))),
    }
    parts.push(shell_quote(&d.url));
    for h in &d.request_headers {
        let name = h.name.to_ascii_lowercase();
        if name.starts_with(':') || name == "content-length" || (name == "host" && is_host_of(&h.value, &d.url)) {
            continue;
        }
        // "Name:" would take the header out: one without a value is written "Name;".
        let line = if h.value.trim().is_empty() { format!("{};", h.name) } else { format!("{}: {}", h.name, h.value) };
        parts.push(format!("-H {}", shell_quote(&line)));
    }
    if has_body {
        // Else curl says it is a form.
        if header(&d.request_headers, "content-type").is_none() {
            parts.push("-H 'Content-Type:'".into());
        }
        match std::str::from_utf8(&rec.request_body) {
            Ok(text) => parts.push(format!("--data-raw {}", shell_quote(text))),
            Err(_) => parts.push("--data-binary @body.bin".into()),
        }
    }
    if header(&d.request_headers, "accept-encoding").is_some() {
        parts.push("--compressed".into());
    }
    if d.http_version.contains('2') {
        parts.push("--http2".into());
    }
    parts.join(" \\\n  ")
}

fn har_headers(headers: &[Header]) -> Value {
    Value::Array(headers.iter().map(|h| json!({"name": h.name, "value": h.value})).collect())
}

fn har_query(url: &str) -> Value {
    let query = url.split_once('?').map(|(_, q)| q).unwrap_or("");
    Value::Array(
        query
            .split('&')
            .filter(|p| !p.is_empty())
            .map(|p| {
                let (n, v) = p.split_once('=').unwrap_or((p, ""));
                json!({"name": n, "value": v})
            })
            .collect(),
    )
}

fn har_content(body: &[u8], mime: &str) -> Value {
    match std::str::from_utf8(body) {
        Ok(text) => json!({"size": body.len(), "mimeType": mime, "text": text}),
        Err(_) => json!({"size": body.len(), "mimeType": mime, "text": b64(body), "encoding": "base64"}),
    }
}

pub fn har_entry(rec: &FlowRecord) -> Option<Value> {
    let d: &FlowDetail = &rec.detail;
    if d.summary.method.is_empty() {
        return None;
    }
    let started = time::OffsetDateTime::from_unix_timestamp_nanos(d.summary.started_ms as i128 * 1_000_000)
        .ok()?
        .format(&time::format_description::well_known::Rfc3339)
        .ok()?;
    let resp_encoding = header(&d.response_headers, "content-encoding");
    let resp_body = decode_body(&rec.response_body, resp_encoding).unwrap_or_else(|| rec.response_body.clone());
    let req_mime = header(&d.request_headers, "content-type").unwrap_or("");
    let resp_mime = header(&d.response_headers, "content-type").unwrap_or("");
    let http_version = if d.http_version.contains('2') { "HTTP/2.0" } else { "HTTP/1.1" };
    let mut request = json!({
        "method": d.summary.method,
        "url": d.url,
        "httpVersion": http_version,
        "cookies": [],
        "headers": har_headers(&d.request_headers),
        "queryString": har_query(&d.url),
        "headersSize": -1,
        "bodySize": d.summary.request_size,
    });
    if !rec.request_body.is_empty() {
        // HAR 1.2 has "encoding" for answers only, so the comment says it too.
        request["postData"] = match std::str::from_utf8(&rec.request_body) {
            Ok(text) => json!({"mimeType": req_mime, "text": text}),
            Err(_) => json!({"mimeType": req_mime, "text": b64(&rec.request_body), "encoding": "base64", "comment": "A binary body, in base64"}),
        };
    }
    // HAR counts the making of the connection into the entry's time, and TLS into "connect"; the
    // rest of the duration that no step took (held by intercept, a delay of a rule) is "blocked".
    let t = d.timings.clone().unwrap_or_default();
    let ms = |v: Option<i64>| v.unwrap_or(0);
    let connect = t.connect_ms.map(|c| c + ms(t.tls_ms));
    let duration = ms(d.summary.duration_ms);
    let wait = t.wait_ms.unwrap_or(duration);
    let blocked = (duration - ms(t.send_ms) - wait - ms(t.receive_ms)).max(0);
    let total = ms(t.dns_ms) + ms(connect) + blocked + ms(t.send_ms) + wait + ms(t.receive_ms);
    let step = |v: Option<i64>| v.unwrap_or(-1);
    Some(json!({
        "startedDateTime": started,
        "time": total,
        "request": request,
        "response": {
            "status": d.summary.status.unwrap_or(0),
            "statusText": d.response_reason.clone().unwrap_or_default(),
            "httpVersion": http_version,
            "cookies": [],
            "headers": har_headers(&d.response_headers),
            "content": har_content(&resp_body, resp_mime),
            "redirectURL": header(&d.response_headers, "location").unwrap_or(""),
            "headersSize": -1,
            "bodySize": d.summary.response_size,
        },
        "cache": {},
        "timings": {
            "blocked": blocked,
            "dns": step(t.dns_ms),
            "connect": step(connect),
            "ssl": step(t.tls_ms),
            "send": ms(t.send_ms),
            "wait": wait,
            "receive": ms(t.receive_ms),
        },
        "serverIPAddress": d.server_addr.rsplit_once(':').map(|(ip, _)| ip.trim_matches(['[', ']'])).unwrap_or(""),
        "_app": d.summary.app.as_ref().map(|a| a.package.clone()),
    }))
}

pub fn har(entries: Vec<Value>) -> String {
    serde_json::to_string_pretty(&json!({
        "log": {
            "version": "1.2",
            "creator": {"name": "HttpSapsan", "version": env!("CARGO_PKG_VERSION")},
            "entries": entries,
        }
    }))
    .unwrap_or_default()
}

mod base64_lite {
    const ALPHABET: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

    pub fn encode(data: &[u8]) -> String {
        let mut out = String::with_capacity(data.len().div_ceil(3) * 4);
        for chunk in data.chunks(3) {
            let b = [chunk[0], *chunk.get(1).unwrap_or(&0), *chunk.get(2).unwrap_or(&0)];
            let n = ((b[0] as u32) << 16) | ((b[1] as u32) << 8) | b[2] as u32;
            out.push(ALPHABET[(n >> 18) as usize & 63] as char);
            out.push(ALPHABET[(n >> 12) as usize & 63] as char);
            out.push(if chunk.len() > 1 { ALPHABET[(n >> 6) as usize & 63] as char } else { '=' });
            out.push(if chunk.len() > 2 { ALPHABET[n as usize & 63] as char } else { '=' });
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;

    /// The HAR files and the desktop page say the version of the app.
    #[test]
    fn the_core_has_the_version_of_the_app() {
        let app = include_str!("../../app/pubspec.yaml").lines().find_map(|l| l.strip_prefix("version: ")).unwrap();
        assert_eq!(app.split('+').next(), Some(env!("CARGO_PKG_VERSION")));
    }

    #[test]
    fn a_har_entry_times_its_steps() {
        use crate::api::model::{FlowSummary, Timings};
        let mut rec = FlowRecord::default();
        rec.detail = FlowDetail {
            summary: FlowSummary { method: "GET".into(), duration_ms: Some(100), ..Default::default() },
            timings: Some(Timings {
                dns_ms: Some(5),
                connect_ms: Some(10),
                tls_ms: Some(20),
                send_ms: Some(1),
                wait_ms: Some(60),
                receive_ms: Some(9),
                reused: false,
            }),
            ..Default::default()
        };
        let e = har_entry(&rec).unwrap();
        // TLS is a part of "connect"; the 30 ms no step took were spent held.
        assert_eq!(e["timings"], json!({"blocked": 30, "dns": 5, "connect": 30, "ssl": 20, "send": 1, "wait": 60, "receive": 9}));
        assert_eq!(e["time"], 135);
        // Kept from before the steps were timed: the whole as the wait.
        rec.detail.timings = None;
        let e = har_entry(&rec).unwrap();
        assert_eq!(e["timings"], json!({"blocked": 0, "dns": -1, "connect": -1, "ssl": -1, "send": 0, "wait": 100, "receive": 0}));
        assert_eq!(e["time"], 100);
    }

    fn sent(method: &str, url: &str, headers: &[(&str, &str)], body: &[u8]) -> FlowRecord {
        let mut rec = FlowRecord::default();
        rec.detail.summary.method = method.into();
        rec.detail.url = url.into();
        rec.detail.request_headers = headers.iter().map(|(n, v)| Header { name: (*n).into(), value: (*v).into() }).collect();
        rec.request_body = body.to_vec();
        rec
    }

    #[test]
    fn a_curl_command_sends_the_same_request() {
        let of = |method: &str, url: &str, headers: &[(&str, &str)], body: &[u8]| curl(&sent(method, url, headers, body)).replace(" \\\n  ", " ");
        assert_eq!(of("GET", "https://a.example/x", &[], b""), "curl 'https://a.example/x'");
        assert_eq!(of("GET", "https://a.example/{a,b}", &[], b""), "curl -g 'https://a.example/{a,b}'");
        assert_eq!(of("GET", r#"https://a.example/?f=[{"a":1}]"#, &[], b""), r#"curl -g 'https://a.example/?f=[{"a":1}]'"#);
        assert_eq!(of("HEAD", "https://a.example/", &[], b""), "curl -I 'https://a.example/'");
        assert_eq!(of("X`id`", "https://a.example/", &[], b""), "curl -X 'X`id`' 'https://a.example/'");
        assert_eq!(of("HEAD", "https://a.example/", &[("content-type", "a/b")], b"x"), "curl -X HEAD 'https://a.example/' -H 'content-type: a/b' --data-raw 'x'");
        assert_eq!(of("GET", "https://a.example/", &[("content-type", "a/b")], b"x"), "curl -X GET 'https://a.example/' -H 'content-type: a/b' --data-raw 'x'");
        // A Host of its own goes along; the one curl writes itself does not.
        assert_eq!(of("GET", "http://a.example:81/", &[("Host", "b.example")], b""), "curl 'http://a.example:81/' -H 'Host: b.example'");
        for (url, host) in [("http://a.example:81/", "a.example:81"), ("https://a.example/", "A.example:443"), ("https://u:p@a.example?x", "a.example"), ("http://[::1]:80/", "[::1]")] {
            assert!(!of("GET", url, &[("host", host)], b"").contains("-H"), "{url} {host}");
        }
        assert_eq!(of("GET", "https://a.example/", &[("X-Empty", ""), ("X-A", "1")], b""), "curl 'https://a.example/' -H 'X-Empty;' -H 'X-A: 1'");
        assert_eq!(of("POST", "https://a.example/", &[], b"hi"), "curl -X POST 'https://a.example/' -H 'Content-Type:' --data-raw 'hi'");
        assert_eq!(of("POST", "https://a.example/", &[], b""), "curl -X POST 'https://a.example/'");
        assert_eq!(of("POST", "https://a.example/", &[("content-type", "a/b")], b"\xff"), "curl -X POST 'https://a.example/' -H 'content-type: a/b' --data-binary @body.bin");
    }

    #[test]
    fn a_har_keeps_the_bytes_of_a_binary_request() {
        let post = |body: &[u8]| har_entry(&sent("POST", "https://a.example/", &[("content-type", "a/b")], body)).unwrap()["request"]["postData"].clone();
        let bytes = [0x00, 0xff, 0xfe, 0x0a, 0x0d, 0x80, 0x41, 0x42];
        let v = post(&bytes);
        assert_eq!((&v["text"], &v["encoding"], &v["mimeType"]), (&json!(b64(&bytes)), &json!("base64"), &json!("a/b")));
        assert_eq!(post("я".as_bytes()), json!({"mimeType": "a/b", "text": "я"}));
    }

    #[test]
    fn gzip_roundtrip() {
        let mut enc = flate2::write::GzEncoder::new(Vec::new(), flate2::Compression::default());
        enc.write_all(b"{\"ok\":true}").unwrap();
        let gz = enc.finish().unwrap();
        assert_eq!(decode_body(&gz, Some("gzip")).unwrap(), b"{\"ok\":true}");
        assert_eq!(base64_lite::encode(b"hi!?"), "aGkhPw==");
    }
}
