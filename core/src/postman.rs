//! Postman Collection v2.1 from captured flows: folders per app, then per host, one item per
//! request (or per endpoint, the latest call), each with the captured response as an example.

use std::collections::BTreeMap;

use serde_json::{json, Value};

use crate::api::model::Header;
use crate::engine::ENGINE;
use crate::export;
use crate::store::FlowRecord;

pub(crate) const SCHEMA: &str = "https://schema.getpostman.com/json/collection/v2.1.0/collection.json";
/// Text bodies longer than this are left out of the collection.
const MAX_BODY: usize = 1024 * 1024;

/// Headers Postman sets itself or that describe one connection, not the request.
pub(crate) fn skip_header(name: &str) -> bool {
    let n = name.to_ascii_lowercase();
    n.starts_with(':')
        || matches!(
            n.as_str(),
            "host" | "content-length" | "connection" | "keep-alive" | "proxy-connection" | "transfer-encoding" | "upgrade" | "te"
        )
}

fn headers_json(headers: &[Header]) -> Vec<Value> {
    headers
        .iter()
        .filter(|h| !skip_header(&h.name))
        .map(|h| json!({ "key": h.name, "value": h.value }))
        .collect()
}

/// The URL split as Postman stores it, with the raw form too.
pub(crate) fn url_json(url: &str) -> Value {
    let (scheme, rest) = url.split_once("://").unwrap_or(("https", url));
    let (authority, path_query) = match rest.find('/') {
        Some(i) => (&rest[..i], &rest[i..]),
        None => (rest, "/"),
    };
    let (path, query) = path_query.split_once('?').unwrap_or((path_query, ""));
    let (host, port) = match authority.rsplit_once(':') {
        Some((h, p)) if !h.ends_with(']') || p.chars().all(|c| c.is_ascii_digit()) => (h, Some(p)),
        _ => (authority, None),
    };
    let mut v = json!({
        "raw": url,
        "protocol": scheme,
        "host": host.split('.').collect::<Vec<_>>(),
        "path": path.trim_start_matches('/').split('/').filter(|s| !s.is_empty()).collect::<Vec<_>>(),
    });
    if let Some(p) = port {
        v["port"] = json!(p);
    }
    if !query.is_empty() {
        v["query"] = json!(query
            .split('&')
            .filter(|kv| !kv.is_empty())
            .map(|kv| {
                let (k, val) = kv.split_once('=').unwrap_or((kv, ""));
                json!({ "key": k, "value": val })
            })
            .collect::<Vec<_>>());
    }
    v
}

/// A text body (decoded from its Content-Encoding) in the mode Postman expects, or None.
fn body_json(raw: &[u8], headers: &[Header], truncated: bool) -> Option<Value> {
    if raw.is_empty() || truncated {
        return None;
    }
    let decoded = export::decode_body(raw, export::header(headers, "content-encoding"));
    let bytes = decoded.as_deref().unwrap_or(raw);
    if bytes.len() > MAX_BODY {
        return None;
    }
    let text = std::str::from_utf8(bytes).ok()?;
    Some(text_body_json(text, export::header(headers, "content-type").unwrap_or("")))
}

/// A text body of this Content-Type: form fields as they were sent, anything else raw with its language.
pub(crate) fn text_body_json(text: &str, content_type: &str) -> Value {
    let ct = content_type.to_ascii_lowercase();
    if ct.contains("x-www-form-urlencoded") {
        let fields: Vec<Value> = text
            .split('&')
            .filter(|kv| !kv.is_empty())
            .map(|kv| {
                let (k, v) = kv.split_once('=').unwrap_or((kv, ""));
                json!({ "key": k, "value": v })
            })
            .collect();
        return json!({ "mode": "urlencoded", "urlencoded": fields });
    }
    let language = if ct.contains("json") {
        "json"
    } else if ct.contains("xml") {
        "xml"
    } else if ct.contains("html") {
        "html"
    } else if ct.contains("javascript") {
        "javascript"
    } else {
        "text"
    };
    json!({ "mode": "raw", "raw": text, "options": { "raw": { "language": language } } })
}

fn text_of(raw: &[u8], headers: &[Header], truncated: bool) -> Option<String> {
    if truncated {
        return None;
    }
    let decoded = export::decode_body(raw, export::header(headers, "content-encoding"));
    let bytes = decoded.as_deref().unwrap_or(raw);
    (bytes.len() <= MAX_BODY).then(|| std::str::from_utf8(bytes).ok().map(str::to_owned)).flatten()
}

/// One request item with its captured response as an example; None for non-HTTP flows.
fn item(rec: &FlowRecord) -> Option<Value> {
    let d = &rec.detail;
    let s = &d.summary;
    if s.method.is_empty() || d.url.is_empty() {
        return None;
    }
    let mut request = json!({
        "method": s.method,
        "header": headers_json(&d.request_headers),
        "url": url_json(&d.url),
    });
    if let Some(body) = body_json(&rec.request_body, &d.request_headers, d.request_body_truncated) {
        request["body"] = body;
    }
    let path = s.path.split('?').next().unwrap_or("/");
    let mut it = json!({ "name": format!("{} {}", s.method, if path.is_empty() { "/" } else { path }), "request": request.clone() });
    if let Some(code) = s.status {
        let mut example = json!({
            "name": format!("{} {}", code, d.response_reason.clone().unwrap_or_default()).trim().to_string(),
            "originalRequest": request,
            "code": code,
            "status": d.response_reason.clone().unwrap_or_default(),
            "header": d.response_headers.iter().map(|h| json!({ "key": h.name, "value": h.value })).collect::<Vec<_>>(),
        });
        if let Some(text) = text_of(&rec.response_body, &d.response_headers, d.response_body_truncated) {
            example["body"] = json!(text);
            let ct = export::header(&d.response_headers, "content-type").unwrap_or("").to_ascii_lowercase();
            example["_postman_previewlanguage"] = json!(if ct.contains("json") { "json" } else if ct.contains("html") { "html" } else if ct.contains("xml") { "xml" } else { "text" });
        }
        it["response"] = json!([example]);
    } else {
        it["response"] = json!([]);
    }
    Some(it)
}

/// The collection for `ids` (all flows when empty). With `per_endpoint`, one item per method and
/// path (the latest call) instead of one per request.
pub fn collection(ids: &[i64], per_endpoint: bool, name: &str) -> Value {
    let ids: Vec<i64> = if ids.is_empty() { ENGINE.store.ids() } else { ids.to_vec() };
    // app -> host -> key -> item; BTreeMap keeps folders sorted.
    let mut tree: BTreeMap<String, BTreeMap<String, Vec<(String, Value)>>> = BTreeMap::new();
    for id in ids {
        let Some(Some((app, host, key, value))) = ENGINE.store.with_record(id, |rec| {
            let s = &rec.detail.summary;
            let app = s.app.as_ref().map(|a| a.label.clone()).unwrap_or_else(|| "—".into());
            let path = s.path.split('?').next().unwrap_or("/").to_string();
            let key = if per_endpoint { format!("{} {}", s.method, path) } else { format!("#{}", s.id) };
            item(rec).map(|v| (app, s.host.clone(), key, v))
        }) else {
            continue;
        };
        let list = tree.entry(app).or_default().entry(host).or_default();
        match list.iter_mut().find(|(k, _)| *k == key) {
            // Ids come oldest first: a later call of the same endpoint replaces the earlier one.
            Some(slot) => slot.1 = value,
            None => list.push((key, value)),
        }
    }
    let item: Vec<Value> = tree
        .into_iter()
        .map(|(app, hosts)| {
            json!({
                "name": app,
                "item": hosts
                    .into_iter()
                    .map(|(host, items)| json!({ "name": host, "item": items.into_iter().map(|(_, v)| v).collect::<Vec<_>>() }))
                    .collect::<Vec<_>>(),
            })
        })
        .collect();
    let id: [u8; 16] = rand::random();
    let hex: String = id.iter().map(|b| format!("{b:02x}")).collect();
    json!({
        "info": {
            "_postman_id": format!("{}-{}-{}-{}-{}", &hex[0..8], &hex[8..12], &hex[12..16], &hex[16..20], &hex[20..32]),
            "name": if name.trim().is_empty() { "HttpSapsan" } else { name.trim() },
            "description": "Captured with HttpSapsan.",
            "schema": SCHEMA,
        },
        "item": item,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn url_is_split_for_postman() {
        let u = url_json("https://api.example.com:8443/v1/users?id=7&x");
        assert_eq!(u["protocol"], "https");
        assert_eq!(u["host"], json!(["api", "example", "com"]));
        assert_eq!(u["port"], "8443");
        assert_eq!(u["path"], json!(["v1", "users"]));
        assert_eq!(u["query"][0]["key"], "id");
        assert_eq!(u["query"][1]["value"], "");
        let root = url_json("https://example.com");
        assert_eq!(root["path"], json!([] as [&str; 0]));
    }

    #[test]
    fn connection_headers_are_left_out() {
        let hs = vec![
            Header { name: ":authority".into(), value: "a".into() },
            Header { name: "Host".into(), value: "a".into() },
            Header { name: "content-length".into(), value: "3".into() },
            Header { name: "authorization".into(), value: "Bearer t".into() },
        ];
        let out = headers_json(&hs);
        assert_eq!(out.len(), 1);
        assert_eq!(out[0]["key"], "authorization");
    }

    #[test]
    fn bodies_take_the_right_mode() {
        let json_ct = vec![Header { name: "content-type".into(), value: "application/json".into() }];
        assert_eq!(body_json(b"{\"a\":1}", &json_ct, false).unwrap()["options"]["raw"]["language"], "json");
        let form = vec![Header { name: "Content-Type".into(), value: "application/x-www-form-urlencoded".into() }];
        assert_eq!(body_json(b"a=1&b=2", &form, false).unwrap()["urlencoded"][1]["key"], "b");
        assert!(body_json(&[0xff, 0xfe, 0x00], &json_ct, false).is_none());
        assert!(body_json(b"{}", &json_ct, true).is_none());
    }
}
