//! In-memory record of captured flows. Updates are batched and pushed to the UI, and to the
//! history on disk (history.rs) when it is on.

use std::collections::{HashMap, HashSet, VecDeque};
use std::sync::atomic::{AtomicI64, AtomicU64, Ordering};
use std::sync::mpsc::Sender;
use std::sync::Arc;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use once_cell::sync::OnceCell;
use parking_lot::{Condvar, Mutex};

use crate::api::model::{AppInfo, FlowChecks, FlowDetail, FlowSummary, Header, RiskLevel, Timings, WsMessage};
use crate::history::{Row, Stored, Switch};

const MAX_FLOWS: usize = 20_000;
const MAX_BODY_BYTES_TOTAL: usize = 512 * 1024 * 1024;
const MAX_WS_MESSAGES: usize = 5_000;
/// One transaction of the history: this many flows, or bodies of this size.
const SAVE_FLOWS: usize = 500;
const SAVE_BYTES: usize = 16 * 1024 * 1024;

#[derive(Default)]
pub struct FlowRecord {
    pub detail: FlowDetail,
    pub request_body: Vec<u8>,
    pub response_body: Vec<u8>,
    started: Option<std::time::Instant>,
    /// When the request began to go to the server, when it was all gone, and when the head of the
    /// response came (not for a WebSocket, whose "response" lasts as long as it is open).
    sending: Option<Instant>,
    sent: Option<Instant>,
    answered: Option<Instant>,
    /// The request broke off before its end.
    cut: bool,
    /// Another body went out than the app's, whole: what its headers say of the length is of the old one.
    replaced: bool,
    /// Store-wide sequence number of the last change, for the desktop web client.
    seq: u64,
    /// The bodies are in the history only, this long together: read when the flow is opened.
    on_disk: Option<usize>,
    /// When the history last wrote this flow.
    saved: Option<Instant>,
}

impl FlowRecord {
    /// A flow that ended, read from a file.
    pub(crate) fn stored(detail: FlowDetail, request_body: Vec<u8>, response_body: Vec<u8>) -> Self {
        Self { detail, request_body, response_body, ..Default::default() }
    }

    /// The recorded body is known not to be all of the request's: it is still coming, broke off, or
    /// was larger than what is kept.
    pub fn request_incomplete(&self) -> bool {
        if self.detail.request_body_truncated || self.cut {
            return true;
        }
        if self.replaced {
            return false;
        }
        let s = &self.detail.summary;
        let length = crate::export::header(&self.detail.request_headers, "content-length").and_then(|v| v.trim().parse::<i64>().ok());
        match length {
            Some(n) => s.request_size < n,
            None => s.state == "active" && self.sent.is_none() && s.request_size > 0,
        }
    }

    /// The head of the response has come: what the request took to go and the server to answer.
    pub fn answered(&mut self) {
        let Some(from) = self.sending else { return };
        let now = Instant::now();
        // A server may answer before it has the whole request.
        let sent = self.sent.unwrap_or(from).clamp(from, now);
        let t = self.detail.timings.get_or_insert_default();
        t.send_ms = Some((sent - from).as_millis() as i64);
        t.wait_ms = Some((now - sent).as_millis() as i64);
        if self.detail.summary.status != Some(101) {
            self.answered = Some(now);
        }
    }

    fn ended(&mut self) {
        if let (Some(at), Some(t)) = (self.answered.take(), &mut self.detail.timings) {
            t.receive_ms = Some(at.elapsed().as_millis() as i64);
        }
        if self.detail.summary.duration_ms.is_none() {
            self.detail.summary.duration_ms = self.started.map(|s| s.elapsed().as_millis() as i64);
        }
    }

    fn body_len(&self) -> usize {
        self.on_disk.unwrap_or(self.request_body.len() + self.response_body.len())
    }

    /// A flow still running was written not long ago: it waits, the longer the bigger it is, as
    /// each time it is written whole.
    fn save_later(&self, now: Instant) -> bool {
        let messages: usize = self.detail.ws_messages.iter().map(|m| m.payload.len() + 100).sum();
        let wait = Duration::from_secs(10 + ((self.body_len() + messages) / 200_000) as u64);
        self.detail.summary.state == "active" && self.saved.is_some_and(|at| now.duration_since(at) < wait)
    }
}

/// How a connection to a server was made.
#[derive(Debug, Clone, Default)]
pub struct ConnInfo {
    pub dns_ms: Option<i64>,
    pub connect_ms: Option<i64>,
    pub tls_ms: Option<i64>,
    pub tls_version: Option<String>,
    pub tls_cipher: Option<String>,
}

impl ConnInfo {
    /// Puts it into a flow; one over a connection already open did not wait for its making.
    pub fn describe(&self, d: &mut FlowDetail, reused: bool) {
        d.tls_version = self.tls_version.clone();
        d.tls_cipher = self.tls_cipher.clone();
        let made = |ms: Option<i64>| ms.filter(|_| !reused);
        d.timings = Some(Timings {
            dns_ms: made(self.dns_ms),
            connect_ms: made(self.connect_ms),
            tls_ms: made(self.tls_ms),
            reused,
            ..Default::default()
        });
    }
}

/// What the history writes next.
pub struct Unsaved {
    pub gone: Vec<i64>,
    pub rows: Vec<Row>,
    /// More than one transaction takes.
    pub more: bool,
}

#[derive(Clone, Copy, PartialEq, Eq)]
pub enum Part {
    Request,
    Response,
}

pub struct FlowStore {
    inner: Mutex<Inner>,
    next_id: AtomicI64,
    pub body_limit: AtomicI64,
    pub(crate) history: Mutex<Switch>,
    /// Copies of requests with a saved finding, under negative ids.
    pub(crate) saved: crate::saved::Saved,
    /// What was on the screen with the requests.
    pub steps: crate::steps::Steps,
    /// Takes the ids of the flows that ended, for the security check (findings.rs).
    pub(crate) ended: OnceCell<Sender<i64>>,
    /// Moves when flows with findings leave the list or come back from the disk.
    risky_moved: AtomicU64,
}

/// A copy of a flow for the security check, its bodies no longer than asked for.
pub struct Sample {
    pub detail: FlowDetail,
    pub request: Vec<u8>,
    pub response: Vec<u8>,
}

#[derive(Default)]
struct Inner {
    flows: HashMap<i64, FlowRecord>,
    order: VecDeque<i64>,
    body_bytes: usize,
    dirty: HashSet<i64>,
    removed_all: bool,
    /// Change sequence and clear epoch for the desktop web client, which polls with them and
    /// must not take the app's own changes (`take_changes`).
    seq: u64,
    epoch: u64,
    /// Ids removed one by one (swipe, eviction), with the sequence they were removed at.
    removed_log: VecDeque<(u64, i64)>,
    /// Removals before this sequence fell out of the log: a client behind it reloads.
    removed_floor: u64,
    /// Ids removed one by one since the app last took its changes (from the desktop web client,
    /// a swipe, eviction): the app drops them from its list.
    app_removed: Vec<i64>,
    /// The history is on: `unsaved` changed since it was written, `gone` are to be deleted there.
    saving: bool,
    /// Grows each time the history is turned on or off: a thread of an earlier time ends.
    save_run: u64,
    unsaved: HashSet<i64>,
    gone: Vec<i64>,
    /// A batch is taken and may not be in the file yet.
    #[cfg(test)]
    writing: bool,
    save_wake: Arc<Condvar>,
}

const REMOVED_LOG_MAX: usize = 50_000;

impl Inner {
    fn touch(&mut self, id: i64) {
        self.seq += 1;
        let seq = self.seq;
        if let Some(r) = self.flows.get_mut(&id) {
            r.seq = seq;
        }
        self.dirty.insert(id);
        if self.saving {
            self.unsaved.insert(id);
            self.save_wake.notify_all();
        }
    }

    /// A flow left the list, whichever way.
    fn forget(&mut self, id: i64) {
        self.unsaved.remove(&id);
        if self.saving {
            self.gone.push(id);
            self.save_wake.notify_all();
        }
    }

    fn log_removed(&mut self, id: i64) {
        self.seq += 1;
        self.removed_log.push_back((self.seq, id));
        if self.app_removed.len() < REMOVED_LOG_MAX {
            self.app_removed.push(id);
        } else {
            // The app has not taken its changes for long: it reloads the whole list instead.
            self.app_removed.clear();
            self.removed_all = true;
            self.dirty = self.order.iter().copied().collect();
        }
        while self.removed_log.len() > REMOVED_LOG_MAX {
            if let Some((s, _)) = self.removed_log.pop_front() {
                self.removed_floor = s;
            }
        }
    }
}

/// What changed for a desktop web client since its last poll.
pub struct WebChanges {
    pub epoch: u64,
    pub seq: u64,
    /// The client must replace its list with `flows` (cleared, or it fell behind).
    pub reset: bool,
    pub flows: Vec<FlowSummary>,
    pub removed: Vec<i64>,
}

pub fn now_ms() -> i64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0)
}

impl FlowStore {
    pub fn new() -> Self {
        Self {
            inner: Mutex::new(Inner::default()),
            next_id: AtomicI64::new(1),
            body_limit: AtomicI64::new(16 * 1024 * 1024),
            history: Mutex::new(Switch::default()),
            saved: Default::default(),
            steps: Default::default(),
            ended: OnceCell::new(),
            risky_moved: AtomicU64::new(0),
        }
    }

    /// See `risky_moved`: with it the desktop page knows that its findings are to be read again.
    pub(crate) fn risky_moved(&self) -> u64 {
        self.risky_moved.load(Ordering::Relaxed)
    }

    fn note_risky(&self, detail: &FlowDetail) {
        if detail.checks.as_ref().is_some_and(|c| !c.findings.is_empty()) {
            self.risky_moved.fetch_add(1, Ordering::Relaxed);
        }
    }

    pub fn create(&self, mut detail: FlowDetail) -> i64 {
        let id = self.next_id.fetch_add(1, Ordering::Relaxed);
        detail.summary.id = id;
        if detail.summary.started_ms == 0 {
            detail.summary.started_ms = now_ms();
        }
        if detail.summary.state.is_empty() {
            detail.summary.state = "active".into();
        }
        let begun = self.steps.on().then(|| detail.summary.clone());
        let mut inner = self.inner.lock();
        inner.flows.insert(
            id,
            FlowRecord { detail, started: Some(Instant::now()), ..Default::default() },
        );
        inner.order.push_back(id);
        inner.touch(id);
        let mut guard = 0;
        let mut evicted = Vec::new();
        while (inner.order.len() > MAX_FLOWS || inner.body_bytes > MAX_BODY_BYTES_TOTAL) && guard < MAX_FLOWS {
            guard += 1;
            let Some(old) = inner.order.pop_front() else { break };
            if inner.flows.get(&old).is_some_and(|r| r.detail.summary.pinned) {
                inner.order.push_back(old);
                continue;
            }
            if let Some(rec) = inner.flows.remove(&old) {
                self.note_risky(&rec.detail);
                inner.body_bytes = inner
                    .body_bytes
                    .saturating_sub(rec.body_len());
                inner.log_removed(old);
                inner.forget(old);
                evicted.push(old);
            }
        }
        drop(inner);
        // An evicted flow that is still held is let go.
        crate::engine::ENGINE.intercept.release_flows(&evicted);
        self.steps.forget(&evicted);
        if let Some(s) = begun {
            self.steps.began(&s);
        }
        id
    }

    pub fn update(&self, id: i64, f: impl FnOnce(&mut FlowRecord)) {
        let mut inner = self.inner.lock();
        if let Some(rec) = inner.flows.get_mut(&id) {
            f(rec);
            inner.touch(id);
        }
    }

    pub fn set_app(&self, id: i64, app: Option<AppInfo>) {
        if app.is_some() {
            self.update(id, |r| r.detail.summary.app = app);
        }
    }

    pub fn append_body(&self, id: i64, part: Part, data: &[u8]) {
        let limit = self.body_limit.load(Ordering::Relaxed).max(0) as usize;
        let mut inner = self.inner.lock();
        let mut added = 0;
        if let Some(rec) = inner.flows.get_mut(&id) {
            let (body, truncated, size) = match part {
                Part::Request => (
                    &mut rec.request_body,
                    &mut rec.detail.request_body_truncated,
                    &mut rec.detail.summary.request_size,
                ),
                Part::Response => (
                    &mut rec.response_body,
                    &mut rec.detail.response_body_truncated,
                    &mut rec.detail.summary.response_size,
                ),
            };
            *size += data.len() as i64;
            let room = limit.saturating_sub(body.len());
            let take = room.min(data.len());
            body.extend_from_slice(&data[..take]);
            added = take;
            if take < data.len() {
                *truncated = true;
            }
        }
        inner.body_bytes += added;
        if inner.flows.contains_key(&id) {
            inner.touch(id);
        }
    }

    /// Puts `data` in place of the recorded request body (an edited request was sent instead).
    pub fn replace_request_body(&self, id: i64, data: &[u8]) {
        let limit = self.body_limit.load(Ordering::Relaxed).max(0) as usize;
        let mut inner = self.inner.lock();
        let Some(rec) = inner.flows.get_mut(&id) else { return };
        let old = rec.request_body.len();
        let take = limit.min(data.len());
        rec.request_body = data[..take].to_vec();
        (rec.replaced, rec.cut) = (true, false);
        rec.detail.request_body_truncated = take < data.len();
        rec.detail.summary.request_size = data.len() as i64;
        inner.body_bytes = inner.body_bytes.saturating_sub(old) + take;
        inner.touch(id);
    }

    pub fn finish(&self, id: i64) {
        self.update(id, |r| {
            if r.detail.summary.state == "active" {
                r.detail.summary.state = "done".into();
            }
            r.ended();
        });
        self.over(id);
    }

    pub fn fail(&self, id: i64, error: impl Into<String>) {
        let error = error.into();
        self.update(id, |r| {
            r.detail.summary.state = "error".into();
            r.detail.summary.error = Some(error);
            r.ended();
        });
        self.over(id);
    }

    /// It is over: for the steps and the security check.
    fn over(&self, id: i64) {
        self.steps.ended(id);
        self.to_check(id);
    }

    fn to_check(&self, id: i64) {
        if let Some(q) = self.ended.get() {
            let _ = q.send(id);
        }
    }

    /// Asks for the check of every ended flow that other rules than `version` looked at, or none.
    pub(crate) fn check_all(&self, version: i32) {
        let ids: Vec<i64> = {
            let inner = self.inner.lock();
            let due = |r: &FlowRecord| {
                let s = &r.detail.summary;
                s.state != "active" && !s.method.is_empty() && r.detail.checks.as_ref().is_none_or(|c| c.version != version)
            };
            inner.order.iter().copied().filter(|id| inner.flows.get(id).is_some_and(due)).collect()
        };
        ids.into_iter().for_each(|id| self.to_check(id));
    }

    /// A flow for the check. Bodies of an earlier run are read from the file and not kept in memory.
    pub(crate) fn sample(&self, id: i64, max: usize) -> Option<Sample> {
        let part = |b: &[u8]| b[..b.len().min(max)].to_vec();
        let mut sample = {
            let inner = self.inner.lock();
            let r = inner.flows.get(&id)?;
            let sample = Sample { detail: r.detail.clone(), request: part(&r.request_body), response: part(&r.response_body) };
            if r.on_disk.is_none() {
                return Some(sample);
            }
            sample
        };
        let history = self.history.lock().history();
        if let Some((request, response)) = history.and_then(|h| h.bodies(id)) {
            (sample.request, sample.response) = (part(&request), part(&response));
        }
        Some(sample)
    }

    /// What the check found. A flow with nothing to show is only written down as checked.
    pub(crate) fn set_checks(&self, id: i64, checks: FlowChecks, risk: Option<RiskLevel>) {
        let mut inner = self.inner.lock();
        let Some(r) = inner.flows.get_mut(&id) else { return };
        let shown = r.detail.summary.risk != risk || r.detail.checks.as_ref().is_some_and(|c| c.findings != checks.findings);
        r.detail.summary.risk = risk;
        r.detail.checks = Some(checks);
        if shown {
            inner.touch(id);
        } else if inner.saving {
            inner.unsaved.insert(id);
            inner.save_wake.notify_all();
        }
    }

    /// Reads the findings of every flow, oldest first.
    pub(crate) fn each_checked(&self, mut f: impl FnMut(&FlowSummary, &FlowChecks)) {
        let inner = self.inner.lock();
        for r in inner.order.iter().filter_map(|id| inner.flows.get(id)) {
            if let Some(c) = r.detail.checks.as_ref().filter(|c| !c.findings.is_empty()) {
                f(&r.detail.summary, c);
            }
        }
    }

    /// Sets the levels the list shows anew, after a finding was marked: `has` tells its flows.
    pub(crate) fn mark_risks(
        &self,
        risk: impl Fn(&FlowSummary, &FlowChecks) -> Option<RiskLevel>,
        has: impl Fn(&FlowSummary, &FlowChecks) -> bool,
    ) {
        let mut inner = self.inner.lock();
        let mut changed = Vec::new();
        for r in inner.flows.values_mut() {
            let Some(c) = r.detail.checks.as_ref().filter(|c| !c.findings.is_empty()) else { continue };
            let now = risk(&r.detail.summary, c);
            if now != r.detail.summary.risk || has(&r.detail.summary, c) {
                r.detail.summary.risk = now;
                changed.push(r.detail.summary.id);
            }
        }
        changed.into_iter().for_each(|id| inner.touch(id));
    }

    /// The request starts to go to the server, over a connection made as [conn] says.
    pub fn sending(&self, id: i64, conn: &ConnInfo, reused: bool) {
        self.update(id, |r| {
            conn.describe(&mut r.detail, reused);
            r.sending = Some(Instant::now());
        });
    }

    /// The last byte of the request is on its way (nothing to show yet: no change of the flow).
    pub fn sent(&self, id: i64) {
        if let Some(rec) = self.inner.lock().flows.get_mut(&id) {
            rec.sent = Some(Instant::now());
        }
    }

    /// The request broke off: what is recorded of its body is a part.
    pub fn cut(&self, id: i64) {
        if let Some(rec) = self.inner.lock().flows.get_mut(&id) {
            rec.cut = true;
        }
    }

    pub fn push_ws(&self, id: i64, msg: WsMessage) {
        self.update(id, |r| {
            if r.detail.ws_messages.len() < MAX_WS_MESSAGES {
                r.detail.ws_messages.push(msg);
            }
        });
    }

    pub fn summary_headers(headers: &http::HeaderMap) -> Vec<Header> {
        headers
            .iter()
            .map(|(k, v)| Header {
                name: k.as_str().to_owned(),
                value: String::from_utf8_lossy(v.as_bytes()).into_owned(),
            })
            .collect()
    }

    pub fn detail(&self, id: i64) -> Option<FlowDetail> {
        if id < 0 {
            return self.saved.detail(id);
        }
        self.inner.lock().flows.get(&id).map(|r| {
            let mut detail = r.detail.clone();
            // One that broke off is a part too; one still coming is not known to be.
            detail.request_body_truncated |= detail.summary.state != "active" && r.request_incomplete();
            detail
        })
    }

    pub fn with_record<T>(&self, id: i64, f: impl FnOnce(&FlowRecord) -> T) -> Option<T> {
        if id < 0 {
            return self.saved.record(id).map(|r| f(&r));
        }
        self.load_bodies(id);
        self.inner.lock().flows.get(&id).map(f)
    }

    /// Reads the bodies of a flow kept from an earlier run, once.
    fn load_bodies(&self, id: i64) {
        if self.inner.lock().flows.get(&id).is_none_or(|r| r.on_disk.is_none()) {
            return;
        }
        // Not while the list is locked: the file may be busy with a write.
        let history = self.history.lock().history();
        let bodies = history.and_then(|h| h.bodies(id));
        let mut inner = self.inner.lock();
        let Some(rec) = inner.flows.get_mut(&id) else { return };
        let Some(len) = rec.on_disk.take() else { return };
        match bodies {
            Some((request, response)) => {
                rec.request_body = request;
                rec.response_body = response;
            }
            None => {
                rec.detail.request_body_truncated |= rec.detail.summary.request_size > 0;
                rec.detail.response_body_truncated |= rec.detail.summary.response_size > 0;
            }
        }
        let now = rec.body_len();
        inner.body_bytes = inner.body_bytes.saturating_sub(len) + now;
    }

    #[cfg(test)]
    pub(crate) fn set_next_id(&self, id: i64) {
        self.next_id.store(id, Ordering::Relaxed);
    }

    /// Puts the flows kept on disk before those captured since; their ids go on from there.
    pub(crate) fn restore(&self, kept: Vec<Stored>) {
        let mut inner = self.inner.lock();
        let mut ids = VecDeque::with_capacity(kept.len());
        for Stored { mut detail, body_len } in kept {
            let id = detail.summary.id;
            if inner.flows.contains_key(&id) {
                continue;
            }
            // Its connection ended with the app.
            if detail.summary.state == "active" {
                detail.summary.state = "done".into();
            }
            self.next_id.fetch_max(id + 1, Ordering::Relaxed);
            inner.body_bytes += body_len;
            self.note_risky(&detail);
            inner.flows.insert(id, FlowRecord { detail, on_disk: Some(body_len), ..Default::default() });
            ids.push_back(id);
        }
        ids.extend(std::mem::take(&mut inner.order));
        inner.order = ids;
        inner.dirty = inner.order.iter().copied().collect();
        inner.removed_all = true;
        // A web page from before the restart counts its changes anew.
        inner.epoch = now_ms() as u64;
        inner.seq += 1;
    }

    /// From now on every change is written; all there is now, too. `written` are in the file
    /// already: those no longer in the list go.
    pub(crate) fn start_saving(&self, written: Vec<i64>) -> u64 {
        let mut inner = self.inner.lock();
        inner.gone = written.into_iter().filter(|id| !inner.flows.contains_key(id)).collect();
        inner.saving = true;
        inner.save_run += 1;
        // Those read from the file just now are in it as they are.
        inner.unsaved = inner.flows.iter().filter(|(_, r)| r.seq > 0 || r.on_disk.is_none()).map(|(id, _)| *id).collect();
        inner.save_wake.notify_all();
        inner.save_run
    }

    pub(crate) fn stop_saving(&self) {
        let mut inner = self.inner.lock();
        inner.saving = false;
        inner.save_run += 1;
        inner.unsaved.clear();
        inner.gone.clear();
        inner.save_wake.notify_all();
    }

    pub(crate) fn saving(&self, run: u64) -> bool {
        let inner = self.inner.lock();
        inner.saving && inner.save_run == run
    }

    /// Waits for something to write: true when flows were deleted, None once `run` is over.
    pub(crate) fn wait_unsaved(&self, run: u64) -> Option<bool> {
        let mut inner = self.inner.lock();
        let wake = inner.save_wake.clone();
        // The batch taken before is written, or back among the unsaved.
        #[cfg(test)]
        {
            inner.writing = false;
        }
        loop {
            if !inner.saving || inner.save_run != run {
                return None;
            }
            if !inner.gone.is_empty() || !inner.unsaved.is_empty() {
                return Some(!inner.gone.is_empty());
            }
            wake.wait(&mut inner);
        }
    }

    /// Copies what one transaction takes; None once `run` is over.
    pub(crate) fn take_unsaved(&self, run: u64, now: Instant) -> Option<Unsaved> {
        let mut inner = self.inner.lock();
        if !inner.saving || inner.save_run != run {
            return None;
        }
        let gone = std::mem::take(&mut inner.gone);
        let mut ids: Vec<i64> = inner.unsaved.iter().copied().collect();
        ids.sort_unstable();
        let (mut rows, mut bytes, mut more) = (Vec::new(), 0, false);
        for id in ids {
            let Some(rec) = inner.flows.get_mut(&id) else {
                inner.unsaved.remove(&id);
                continue;
            };
            if rec.save_later(now) {
                continue;
            }
            if rows.len() >= SAVE_FLOWS || bytes >= SAVE_BYTES {
                more = true;
                break;
            }
            let bodies = rec.on_disk.is_none().then(|| (rec.request_body.clone(), rec.response_body.clone()));
            bytes += rec.request_body.len() + rec.response_body.len();
            rec.saved = Some(now);
            let mut detail = rec.detail.clone();
            // One that broke off is not to pass for a whole one after a restart.
            detail.request_body_truncated |= rec.request_incomplete();
            rows.push(Row { detail, bodies });
            inner.unsaved.remove(&id);
        }
        #[cfg(test)]
        {
            inner.writing = !gone.is_empty() || !rows.is_empty();
        }
        Some(Unsaved { gone, rows, more })
    }

    #[cfg(test)]
    pub(crate) fn save_pending(&self) -> bool {
        let inner = self.inner.lock();
        inner.writing || !inner.unsaved.is_empty() || !inner.gone.is_empty()
    }

    /// A batch that could not be written waits for the next try.
    pub(crate) fn not_saved(&self, run: u64, batch: Unsaved) {
        let mut inner = self.inner.lock();
        if inner.saving && inner.save_run == run {
            inner.gone.extend(batch.gone);
            let ids: Vec<i64> = batch.rows.iter().map(|r| r.detail.summary.id).filter(|id| inner.flows.contains_key(id)).collect();
            inner.unsaved.extend(ids);
        }
    }

    pub fn ids(&self) -> Vec<i64> {
        self.inner.lock().order.iter().copied().collect()
    }

    /// Removes flows; the UI drops them from its list itself.
    pub fn remove(&self, ids: &[i64]) {
        let mut inner = self.inner.lock();
        for id in ids {
            if let Some(rec) = inner.flows.remove(id) {
                self.note_risky(&rec.detail);
                inner.body_bytes = inner
                    .body_bytes
                    .saturating_sub(rec.body_len());
                inner.dirty.remove(id);
                inner.log_removed(*id);
                inner.forget(*id);
            }
        }
        let flows = &inner.flows;
        let kept: std::collections::VecDeque<i64> = inner.order.iter().copied().filter(|id| flows.contains_key(id)).collect();
        inner.order = kept;
        drop(inner);
        // Deleting a held flow lets it go unchanged.
        crate::engine::ENGINE.intercept.release_flows(ids);
        self.steps.forget(ids);
    }

    /// Removes every flow except pinned ones.
    pub fn clear(&self) {
        let mut inner = self.inner.lock();
        let drop: Vec<i64> = inner
            .flows
            .iter()
            .filter(|(_, r)| !r.detail.summary.pinned)
            .map(|(id, _)| *id)
            .collect();
        for id in &drop {
            if let Some(rec) = inner.flows.remove(id) {
                self.note_risky(&rec.detail);
                inner.body_bytes = inner
                    .body_bytes
                    .saturating_sub(rec.body_len());
                inner.forget(*id);
            }
        }
        let flows = &inner.flows;
        let kept: VecDeque<i64> = inner.order.iter().copied().filter(|id| flows.contains_key(id)).collect();
        inner.order = kept.clone();
        // The UI rebuilds its list: send the pinned ones again.
        inner.dirty = kept.into_iter().collect();
        inner.removed_all = true;
        inner.epoch += 1;
        inner.seq += 1;
        std::mem::drop(inner);
        // Held flows cleared away are let go unchanged.
        crate::engine::ENGINE.intercept.release_flows(&drop);
        self.steps.forget(&drop);
    }

    pub fn set_pinned(&self, id: i64, pinned: bool) {
        self.update(id, |r| r.detail.summary.pinned = pinned);
    }

    /// Summaries changed since the last call, oldest first; `true` if the list was cleared; the
    /// ids removed one by one meanwhile.
    pub fn take_changes(&self) -> (bool, Vec<FlowSummary>, Vec<i64>) {
        let mut inner = self.inner.lock();
        let cleared = std::mem::take(&mut inner.removed_all);
        let removed = std::mem::take(&mut inner.app_removed);
        let dirty: Vec<i64> = inner.dirty.drain().collect();
        let mut out: Vec<FlowSummary> = dirty
            .into_iter()
            .filter_map(|id| inner.flows.get(&id).map(|r| r.detail.summary.clone()))
            .collect();
        out.sort_by_key(|s| s.id);
        (cleared, out, if cleared { Vec::new() } else { removed })
    }

    /// Changes for a desktop web client that last saw `since` in `epoch`.
    pub fn web_changes(&self, since: u64, epoch: u64) -> WebChanges {
        let inner = self.inner.lock();
        let reset = epoch != inner.epoch || since < inner.removed_floor || since > inner.seq;
        let mut flows: Vec<FlowSummary> = if reset {
            inner.order.iter().filter_map(|id| inner.flows.get(id).map(|r| r.detail.summary.clone())).collect()
        } else {
            inner.flows.values().filter(|r| r.seq > since).map(|r| r.detail.summary.clone()).collect()
        };
        if !reset {
            flows.sort_by_key(|s| s.id);
        }
        let removed = if reset {
            Vec::new()
        } else {
            inner.removed_log.iter().filter(|(s, _)| *s > since).map(|(_, id)| *id).collect()
        };
        WebChanges { epoch: inner.epoch, seq: inner.seq, reset, flows, removed }
    }

    pub fn len(&self) -> usize {
        self.inner.lock().flows.len()
    }

    pub fn all_summaries(&self) -> Vec<FlowSummary> {
        self.pick(|s| Some(s.clone()))
    }

    /// What `f` takes from the flows, in their order. Under the lock: `f` is to be short.
    pub(crate) fn pick<T>(&self, f: impl Fn(&FlowSummary) -> Option<T>) -> Vec<T> {
        let inner = self.inner.lock();
        inner.order.iter().filter_map(|id| f(&inner.flows.get(id)?.detail.summary)).collect()
    }
}
