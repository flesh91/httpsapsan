//! The findings the user saved. Each has a copy of the request that shows it, so it is still there
//! when the request, its host or its app leaves the list, and after a restart.
//!
//! A folder of its own: `list.json` with what the list shows, and for each copy its details and its
//! two bodies as files (`N.json`, `N.req`, `N.res`) that are read only when the copy is opened. The
//! copies have negative ids: `FlowStore` finds them by id like any other flow, while no list of the
//! traffic has them.

use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicI64, Ordering};

use anyhow::{Context, Result};
use parking_lot::Mutex;
use serde::{Deserialize, Serialize};

use crate::api::model::*;
use crate::disk::write_whole;
use crate::store::{FlowRecord, FlowStore};

#[derive(Default)]
pub struct Saved {
    inner: Mutex<Inner>,
    revision: AtomicI64,
}

#[derive(Default)]
struct Inner {
    dir: Option<PathBuf>,
    all: Vec<Kept>,
    /// The id of the copy made last, without its minus.
    last: i64,
}

#[derive(Clone, Serialize, Deserialize)]
struct Kept {
    key: String,
    group: String,
    path: String,
    found: FlowFinding,
    flow: FlowSummary,
}

/// What a copy has of its own on the disk.
const PARTS: [&str; 3] = ["json", "req", "res"];

fn part(dir: &Path, id: i64, part: &str) -> PathBuf {
    dir.join(format!("{}.{part}", -id))
}

fn remove_parts(dir: &Path, ids: impl IntoIterator<Item = i64>) {
    for id in ids {
        for p in PARTS {
            let _ = std::fs::remove_file(part(dir, id, p));
        }
    }
}

impl Inner {
    fn folder(&self) -> Result<PathBuf> {
        self.dir.clone().context("the saved findings cannot be read")
    }

    fn write(&self, all: &[Kept]) -> Result<()> {
        let dir = self.folder()?;
        let tmp = dir.join(TMP);
        let written = write_whole(&tmp, &serde_json::to_vec(all)?).and_then(|()| std::fs::rename(&tmp, dir.join("list.json")));
        if written.is_err() {
            let _ = std::fs::remove_file(&tmp);
        }
        written.context("saved findings")
    }
}

const TMP: &str = "list.json.tmp";

impl Saved {
    /// Reads what was saved before.
    pub fn load(&self, data: &Path) {
        let mut inner = self.inner.lock();
        if inner.dir.is_some() {
            return;
        }
        let dir = data.join("saved_findings");
        if let Err(e) = std::fs::create_dir_all(&dir) {
            log::warn!("saved findings: {e}");
        }
        let file = dir.join("list.json");
        let aside = dir.join("list.unread.json");
        let _ = std::fs::remove_file(dir.join(TMP));
        match std::fs::read(&file) {
            Ok(b) => match serde_json::from_slice::<Vec<Kept>>(&b) {
                Ok(all) => inner.all = all,
                Err(e) => {
                    log::warn!("saved findings: {e}");
                    // Kept aside with its copies, not written over by the next one saved.
                    if std::fs::rename(&file, &aside).is_err() {
                        return;
                    }
                }
            },
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => {}
            // It is there: nothing is saved or cleaned up until a start that can read it.
            Err(e) => {
                log::warn!("saved findings: {e}");
                return;
            }
        }
        let whole = !aside.exists();
        inner.last = inner.all.iter().map(|k| -k.flow.id).max().unwrap_or(0);
        for e in std::fs::read_dir(&dir).into_iter().flatten().flatten() {
            let Some(id) = Path::new(&e.file_name()).file_stem().and_then(|s| s.to_str()?.parse::<i64>().ok()) else { continue };
            // Of one that was being saved or deleted when the app ended.
            if whole && !inner.all.iter().any(|k| k.flow.id == -id) {
                let _ = std::fs::remove_file(e.path());
            } else {
                inner.last = inner.last.max(id);
            }
        }
        inner.dir = Some(dir);
    }

    /// Changes with every one saved, deleted or marked. Asked for all the time: not behind the lock
    /// that is held while the copies are written.
    pub fn revision(&self) -> i64 {
        self.revision.load(Ordering::Relaxed)
    }

    /// One of `keys` was marked: said to the app if it is a saved one, for its request may be gone.
    pub(crate) fn marked(&self, keys: &std::collections::HashSet<&str>) {
        if self.inner.lock().all.iter().any(|k| keys.contains(k.key.as_str())) {
            self.revision.fetch_add(1, Ordering::Relaxed);
        }
    }

    /// As the findings of the traffic, each with the id of its copy; `verdict` is not known here.
    pub fn list(&self) -> Vec<Finding> {
        let inner = self.inner.lock();
        let one = |k: &Kept| {
            let s = &k.flow;
            Finding {
                key: k.key.clone(),
                group: k.group.clone(),
                method: s.method.clone(),
                host: s.host.clone(),
                path: k.path.clone(),
                app: s.app.clone(),
                found: k.found.clone(),
                verdict: None,
                flows: vec![s.id],
                last_ms: s.started_ms,
            }
        };
        inner.all.iter().map(one).collect()
    }

    /// Adds those of `found` that are not saved yet, each with its latest request.
    pub fn add(&self, store: &FlowStore, found: Vec<Finding>) -> Result<()> {
        let mut inner = self.inner.lock();
        let dir = inner.folder()?;
        let mut all = inner.all.clone();
        let (from, mut last) = (inner.last, inner.last);
        let copied = found.into_iter().try_for_each(|f| -> Result<()> {
            if all.iter().any(|k| k.key == f.key) {
                return Ok(());
            }
            let copy = |r: &FlowRecord| {
                let mut detail = r.detail.clone();
                // One that broke off is not to pass for a whole one.
                detail.request_body_truncated |= r.request_incomplete();
                (detail, r.request_body.clone(), r.response_body.clone())
            };
            let (mut flow, request, response) = f.flows.last().and_then(|id| store.with_record(*id, copy)).context("finding not found")?;
            last += 1;
            flow.summary.id = -last;
            flow.summary.pinned = false;
            flow.summary.hold = None;
            if flow.summary.state == "active" {
                flow.summary.state = "done".into();
            }
            for (name, bytes) in PARTS.into_iter().zip([serde_json::to_vec(&flow)?, request, response]) {
                if !bytes.is_empty() {
                    write_whole(&part(&dir, -last, name), &bytes).context("saved findings")?;
                }
            }
            all.push(Kept { key: f.key, group: f.group, path: f.path, found: f.found, flow: flow.summary });
            Ok(())
        });
        // Not written, not saved: it would be gone after a restart.
        if let Err(e) = copied.and_then(|()| inner.write(&all)) {
            remove_parts(&dir, (from + 1..=last).map(|n| -n));
            return Err(e);
        }
        (inner.all, inner.last) = (all, last);
        self.revision.fetch_add(1, Ordering::Relaxed);
        Ok(())
    }

    pub fn remove(&self, keys: &[impl AsRef<str>]) -> Result<()> {
        let mut inner = self.inner.lock();
        let dir = inner.folder()?;
        let (gone, left): (Vec<Kept>, Vec<Kept>) = inner.all.iter().cloned().partition(|k| keys.iter().any(|x| x.as_ref() == k.key));
        inner.write(&left)?;
        remove_parts(&dir, gone.iter().map(|k| k.flow.id));
        inner.all = left;
        self.revision.fetch_add(1, Ordering::Relaxed);
        Ok(())
    }

    pub fn summary(&self, id: i64) -> Option<FlowSummary> {
        self.inner.lock().all.iter().find(|k| k.flow.id == id).map(|k| k.flow.clone())
    }

    pub fn detail(&self, id: i64) -> Option<FlowDetail> {
        self.summary(id)?;
        let dir = self.inner.lock().dir.clone()?;
        let read = std::fs::read(part(&dir, id, "json")).map_err(anyhow::Error::from);
        read.and_then(|b| Ok(serde_json::from_slice(&b)?)).map_err(|e| log::warn!("saved finding {id}: {e}")).ok()
    }

    /// The copy with its bodies. One whose file cannot be read is shown as cut.
    pub(crate) fn record(&self, id: i64) -> Option<FlowRecord> {
        let mut detail = self.detail(id)?;
        let dir = self.inner.lock().dir.clone()?;
        let [request, response] = ["req", "res"].map(|p| std::fs::read(part(&dir, id, p)).ok());
        detail.request_body_truncated |= request.is_none() && detail.summary.request_size > 0;
        detail.response_body_truncated |= response.is_none() && detail.summary.response_size > 0;
        Some(FlowRecord::stored(detail, request.unwrap_or_default(), response.unwrap_or_default()))
    }
}
