//! The desktop page's part of the steps: their list, the pictures and the report.
//! Reached through web.rs, after its session and origin checks.

use std::collections::{BTreeSet, HashSet};
use std::io::{self, Write};

use http::{header, HeaderValue, StatusCode};
use serde_json::{json, Value};

use crate::api::model::{PictureState, ReportRequest, StepInfo, StepPicture};
use crate::engine::ENGINE;
use crate::steps::Side;
use crate::web::{empty, json_resp, respond, Resp};

/// A report is put together in the phone's memory before it goes out: no longer than this.
const REPORT_MAX: usize = 64 << 20;

/// What a page polls: it reads the steps again when the revision moves. `on`: the screen is filmed.
pub fn state_json() -> Value {
    json!({ "on": ENGINE.store.steps.on(), "revision": ENGINE.store.steps.revision() })
}

fn picture_json(p: StepPicture) -> Value {
    let state = match p.state {
        PictureState::Awaited => "awaited",
        PictureState::Taken => "taken",
        PictureState::Protected => "protected",
        PictureState::Hidden => "hidden",
        PictureState::Stopped => "stopped",
        PictureState::Gone => "gone",
    };
    json!({ "state": state, "width": p.width, "height": p.height })
}

/// `GET /api/steps[/about | /{id}/before | /{id}/after]`.
pub fn get(rest: &[&str]) -> Resp {
    match rest {
        [] => {
            // Taken first: what changes meanwhile is read again.
            let state = state_json();
            let steps: Vec<Value> = ENGINE
                .store
                .steps
                .list()
                .into_iter()
                .map(|s| {
                    let s = StepInfo::from(s);
                    json!({
                        "id": s.id,
                        "startedMs": s.started_ms,
                        "flows": s.flows,
                        "background": s.background,
                        "before": picture_json(s.before),
                        "after": picture_json(s.after),
                    })
                })
                .collect();
            json_resp(StatusCode::OK, &json!({ "state": state, "steps": steps }))
        }
        ["about"] => about(),
        [id, side @ ("before" | "after")] => {
            let side = if *side == "after" { Side::After } else { Side::Before };
            match id.parse().ok().and_then(|id| ENGINE.store.steps.shot(id, side)) {
                // Not as a picture: the page takes the bytes and shows them itself.
                Some(bytes) => download(bytes, "attachment"),
                None => empty(StatusCode::NOT_FOUND),
            }
        }
        _ => empty(StatusCode::NOT_FOUND),
    }
}

/// What a report says of where it was made: the phone, and the versions of the apps the steps have
/// requests of. Not of others: the page is not a list of what is installed.
fn about() -> Resp {
    let ids: HashSet<i64> = ENGINE.store.steps.list().into_iter().flat_map(|s| s.flows).collect();
    // From the summaries: the bodies of an earlier run stay on the disk.
    let packages: BTreeSet<String> = ENGINE.store.pick(|s| s.app.as_ref().filter(|_| ids.contains(&s.id)).map(|a| a.package.clone())).into_iter().collect();
    let apps: Vec<Value> = packages.iter().map(|p| json!({ "package": p, "version": crate::android::app_version(p) })).collect();
    json_resp(StatusCode::OK, &json!({ "phone": crate::android::phone(), "apps": apps }))
}

/// `POST /api/steps/delete`: `{"ids": [...]}`; the requests stay.
pub fn delete(v: &Value) -> Resp {
    let ids: Option<Vec<i64>> = v.get("ids").and_then(Value::as_array).and_then(|ids| ids.iter().map(Value::as_i64).collect());
    match ids {
        Some(ids) if !ids.is_empty() => {
            ENGINE.store.steps.remove(&ids);
            get(&[])
        }
        _ => bad(),
    }
}

/// `POST /api/steps/report`: a [`ReportRequest`] as JSON, painted pictures in Base64; the HTML file.
pub fn report(body: &[u8]) -> Resp {
    let Ok(r) = serde_json::from_slice::<ReportRequest>(body) else { return bad() };
    let mut out = Capped(Vec::new());
    match crate::report::write(&ENGINE.store, &r, &mut out) {
        Ok(()) => download(out.0, "attachment; filename=\"httpsapsan-steps.html\""),
        // Nothing else can fail: it is written to memory.
        Err(_) => empty(StatusCode::PAYLOAD_TOO_LARGE),
    }
}

/// Bytes the browser is to do nothing with by itself.
fn download(bytes: Vec<u8>, disposition: &'static str) -> Resp {
    let mut r = respond(StatusCode::OK, "application/octet-stream", bytes);
    r.headers_mut().insert(header::CONTENT_DISPOSITION, HeaderValue::from_static(disposition));
    r
}

fn bad() -> Resp {
    json_resp(StatusCode::BAD_REQUEST, &json!({ "error": "bad request" }))
}

struct Capped(Vec<u8>);

impl Write for Capped {
    fn write(&mut self, bytes: &[u8]) -> io::Result<usize> {
        if self.0.len() + bytes.len() > REPORT_MAX {
            return Err(io::ErrorKind::OutOfMemory.into());
        }
        self.0.extend_from_slice(bytes);
        Ok(bytes.len())
    }

    fn flush(&mut self) -> io::Result<()> {
        Ok(())
    }
}
