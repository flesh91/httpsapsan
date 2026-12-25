//! The desktop page's part of the security checks: the findings and their marks, and the rules.
//! Reached through web.rs, after its session and origin checks.

use http::{header, HeaderValue, StatusCode};
use serde_json::{json, Value};

use crate::api::model::{Finding, FindingVerdict};
use crate::engine::ENGINE;
use crate::web::{empty, json_resp, respond, Resp};

/// What a page polls: it reads the findings or the rules again when one of these moves.
pub fn state_json() -> Value {
    json!({
        "on": ENGINE.findings.is_on(),
        "revision": ENGINE.findings.revision() + ENGINE.store.risky_moved(),
        "rules": crate::security_rules::state(),
    })
}

fn finding_json(f: &Finding) -> Value {
    json!({
        "key": f.key,
        "method": f.method,
        "host": f.host,
        "path": f.path,
        "app": f.app.as_ref().map(|a| json!({ "package": a.package, "label": a.label })),
        "found": f.found,
        "verdict": f.verdict,
        "flows": f.flows,
        "lastMs": f.last_ms,
    })
}

/// `GET /api/findings[/false]`.
pub fn findings_get(rest: &[&str]) -> Resp {
    match rest {
        [] => {
            // Taken first: what changes meanwhile is read again.
            let state = state_json();
            let list: Vec<Value> = ENGINE.findings.list(&ENGINE.store).iter().map(finding_json).collect();
            json_resp(StatusCode::OK, &json!({ "state": state, "findings": list }))
        }
        ["false"] => {
            let mut r = respond(StatusCode::OK, "application/json; charset=utf-8", ENGINE.findings.export_false());
            r.headers_mut().insert(header::CONTENT_DISPOSITION, HeaderValue::from_static("attachment; filename=\"httpsapsan-false.json\""));
            r
        }
        _ => empty(StatusCode::NOT_FOUND),
    }
}

/// `POST /api/findings/mark`: `{"key", "verdict": "Confirmed" | "FalsePositive" | null}`.
pub fn mark(v: &Value) -> Resp {
    let verdict = match v.get("verdict") {
        Some(Value::Null) => Some(None),
        Some(x) => serde_json::from_value::<FindingVerdict>(x.clone()).ok().map(Some),
        None => None,
    };
    let (Some(key), Some(verdict)) = (v.get("key").and_then(|k| k.as_str()), verdict) else { return bad() };
    match ENGINE.findings.mark(&ENGINE.store, key, verdict) {
        Ok(()) => findings_get(&[]),
        Err(e) => refused(&e),
    }
}

/// 500 when the phone could not save it, else 422. A mistake in a regex is drawn over several
/// lines: the page shows it in one.
fn refused(e: &anyhow::Error) -> Resp {
    let status = if e.downcast_ref::<std::io::Error>().is_some() { StatusCode::INTERNAL_SERVER_ERROR } else { StatusCode::UNPROCESSABLE_ENTITY };
    let error = format!("{e:#}").split_whitespace().collect::<Vec<_>>().join(" ");
    json_resp(status, &json!({ "error": error }))
}

fn bad() -> Resp {
    json_resp(StatusCode::BAD_REQUEST, &json!({ "error": "bad request" }))
}

fn builtin() -> Value {
    serde_json::from_str(crate::findings::BUILTIN).unwrap_or(Value::Null)
}

/// `GET /api/rules`: the built-in ones as they are in the file, what is switched, the user's own.
pub fn rules_get() -> Resp {
    let state = state_json();
    json_resp(
        StatusCode::OK,
        &json!({
            "state": state,
            "builtin": builtin(),
            "switches": serde_json::from_str::<Value>(&crate::security_rules::switches_json()).unwrap_or_default(),
            "mine": serde_json::from_str::<Value>(&crate::security_rules::json()).unwrap_or_default(),
        }),
    )
}

/// `POST /api/rules/switch`: `{"id": "HS-1001", "enabled": false}`.
pub fn switch(v: &Value) -> Resp {
    let (Some(id), Some(on)) = (v.get("id").and_then(|x| x.as_str()), v.get("enabled").and_then(|x| x.as_bool())) else { return bad() };
    if !builtin()["rules"].as_array().is_some_and(|all| all.iter().any(|r| r["id"] == id)) {
        return empty(StatusCode::NOT_FOUND);
    }
    match crate::api::set_rule_enabled(id.to_owned(), on) {
        Ok(()) => rules_get(),
        Err(e) => refused(&e),
    }
}

/// `POST /api/rules/check`: `{"rule": {...}}`; what is wrong with it, or null.
pub fn check(v: &Value) -> Resp {
    let Some(rule) = v.get("rule").filter(|r| r.is_object()) else { return bad() };
    json_resp(StatusCode::OK, &json!({ "fault": crate::security_rules::fault(&rule.to_string()) }))
}

/// `PUT /api/rules`: `{"state": n, "mine": [...]}`, the user's rules as a whole. 409 when they
/// changed since the page read them (on the phone, in another tab): it reads them and tries again.
pub fn rules_put(v: &Value) -> Resp {
    let Some(mine) = v.get("mine").filter(|m| m.is_array()) else { return bad() };
    let Some(state) = v.get("state").and_then(|s| s.as_i64()).and_then(|s| i32::try_from(s).ok()) else { return bad() };
    let dir = ENGINE.data_dir.read().clone();
    match crate::security_rules::set_from(Some(state), &mine.to_string(), dir.as_deref()) {
        Ok(true) => {
            ENGINE.findings.recheck(&ENGINE.store);
            rules_get()
        }
        Ok(false) => json_resp(StatusCode::CONFLICT, &json!({ "error": "the rules have changed" })),
        Err(e) => refused(&e),
    }
}

