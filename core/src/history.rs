//! Captured flows kept on disk, so the list is still there after the app is closed or updated.
//!
//! One SQLite file in the app's own storage, a row per flow: the details as JSON, both bodies as
//! blobs. A thread of its own writes what changed about a second later, many flows in one
//! transaction. At the start only the details are read; a body is read when its flow is opened.
//! Turned off, the file is deleted at once, while the flows on the screen stay until the app ends.

use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::time::{Duration, Instant};

use anyhow::Result;
use parking_lot::Mutex;
use rusqlite::{params, Connection, ErrorCode, OptionalExtension, Statement};

use crate::api::model::FlowDetail;
use crate::store::{now_ms, FlowStore};

/// Flows older than this are dropped at the start, pinned ones apart.
const KEEP_MS: i64 = 7 * 24 * 3600 * 1000;
/// How long changes gather before they are written.
const GATHER: Duration = Duration::from_millis(1200);
/// Deletions wait less: the app may be closed right after.
const GATHER_DELETED: Duration = Duration::from_millis(200);
/// Only flows still running are left to write: how soon to look again.
const RUNNING_AGAIN: Duration = Duration::from_secs(1);
/// After a failed write (the disk is full).
const RETRY: Duration = Duration::from_secs(30);

/// So many ids in a row that cannot be read end a pass over a damaged file: a page has far fewer,
/// but the ids of deleted flows are not used again.
const MAX_UNREAD: u32 = 100_000;
/// The search between two damaged ends: fewer ids than any kept list has, so many times.
const STEP: i64 = 64;
const MAX_STEPS: i64 = 1_000_000;

const VERSION: i32 = 1;

/// Bytes as Base64 in JSON.
pub mod b64 {
    use base64::{engine::general_purpose::STANDARD, Engine};
    use serde::{Deserialize, Deserializer, Serializer};

    pub fn serialize<S: Serializer>(v: &[u8], s: S) -> Result<S::Ok, S::Error> {
        s.serialize_str(&STANDARD.encode(v))
    }

    pub fn deserialize<'de, D: Deserializer<'de>>(d: D) -> Result<Vec<u8>, D::Error> {
        STANDARD.decode(String::deserialize(d)?).map_err(serde::de::Error::custom)
    }
}

/// One flow to write. `bodies` is None when they are in the file already.
pub struct Row {
    pub detail: FlowDetail,
    pub bodies: Option<(Vec<u8>, Vec<u8>)>,
}

/// One flow as read at the start: its bodies stay in the file.
pub struct Stored {
    pub detail: FlowDetail,
    pub body_len: usize,
}

pub struct History {
    conn: Mutex<Connection>,
    file: PathBuf,
}

/// The state of the switch, in the store.
#[derive(Default)]
pub struct Switch {
    on: bool,
    /// The open file. It stays open once turned off (deleted, but readable): flows restored from
    /// it still have their bodies there.
    history: Option<Arc<History>>,
    /// The file is damaged and there was no room to copy what can be read. The next start tries
    /// again, not every change of the settings.
    unrescued: bool,
}

impl Switch {
    pub fn history(&self) -> Option<Arc<History>> {
        self.history.clone()
    }

    pub fn is_on(&self) -> bool {
        self.on
    }
}

/// What a file just opened holds.
enum Kept {
    /// Flows of an earlier run, for the list.
    Loaded(Vec<Stored>),
    /// Flows of this run, by id.
    Copied(Vec<i64>),
}

fn delete_files(file: &Path) {
    let _ = std::fs::remove_file(file);
    delete_beside(file);
}

fn delete_beside(file: &Path) {
    for end in ["-wal", "-shm", "-journal"] {
        let mut name = file.as_os_str().to_owned();
        name.push(end);
        let _ = std::fs::remove_file(PathBuf::from(name));
    }
}

impl History {
    fn open(file: &Path) -> rusqlite::Result<Self> {
        let conn = Connection::open(file)?;
        // Before the first table; one process only, so no shared memory file is needed.
        conn.pragma_update(None, "auto_vacuum", "INCREMENTAL")?;
        conn.pragma_update(None, "locking_mode", "EXCLUSIVE")?;
        conn.pragma_update_and_check(None, "journal_mode", "WAL", |_| Ok(()))?;
        conn.pragma_update(None, "synchronous", "NORMAL")?;
        conn.pragma_update_and_check(None, "journal_size_limit", 4 * 1024 * 1024, |_| Ok(()))?;
        let version: i32 = conn.pragma_query_value(None, "user_version", |r| r.get(0))?;
        if version != VERSION {
            conn.execute_batch(
                "DROP TABLE IF EXISTS flows;
                 CREATE TABLE flows (
                     id INTEGER PRIMARY KEY,
                     started_ms INTEGER NOT NULL,
                     pinned INTEGER NOT NULL,
                     detail TEXT NOT NULL,
                     request BLOB NOT NULL,
                     response BLOB NOT NULL
                 );",
            )?;
            conn.pragma_update(None, "user_version", VERSION)?;
        }
        Ok(Self { conn: Mutex::new(conn), file: file.to_owned() })
    }

    /// Opens the file with what it holds, or a new one in place of a file that is no database. Any
    /// other failure (no room) leaves it for the next start.
    fn open_and_load(file: &Path, unrescued: &mut bool) -> Result<(Self, Vec<Stored>)> {
        let history = match Self::open(file) {
            Err(e) if damaged(&e) => {
                log::warn!("history: {e}; starting a new file");
                delete_files(file);
                Self::open(file)?
            }
            opened => opened?,
        };
        let (history, kept) = match history.load() {
            Err(e) if damaged(&e) => {
                log::warn!("history: {e}; taking what can be read");
                *unrescued = true;
                let history = history.rescue()?;
                *unrescued = false;
                let kept = history.load()?;
                (history, kept)
            }
            kept => (history, kept?),
        };
        Ok((history, kept))
    }

    /// The flows that can be read of a damaged file, in a new one in its place. The file stays as
    /// it is when that fails.
    fn rescue(self) -> Result<Self> {
        let tmp = rescue_file(&self.file);
        delete_files(&tmp);
        if let Err(e) = self.copy_readable(&tmp) {
            // Most likely no room: nothing of it may stay.
            delete_files(&tmp);
            return Err(e);
        }
        let file = self.file.clone();
        drop(self);
        delete_beside(&file);
        std::fs::rename(&tmp, &file)?;
        Ok(Self::open(&file)?)
    }

    /// Id by id, as a scan ends at the first damaged page: up from the first, down from the last
    /// where that finds nothing for long, and both ways from the middle where both do.
    fn copy_readable(&self, tmp: &Path) -> Result<()> {
        let copy = Self::open(tmp)?;
        let (from, mut to) = (self.conn.lock(), copy.conn.lock());
        // One file, which can take the place of the old one, and no journal of its size beside it.
        to.pragma_update_and_check(None, "journal_mode", "OFF", |_| Ok(()))?;
        let tx = to.transaction()?;
        {
            let mut put =
                tx.prepare("INSERT OR IGNORE INTO flows (id, started_ms, pinned, detail, request, response) VALUES (?1, ?2, ?3, ?4, ?5, ?6)")?;
            let mut row = from.prepare("SELECT id, started_ms, pinned, detail, request, response FROM flows WHERE id = ?1")?;
            // The id alone: a damaged body is not read again for every id that is missing before it.
            let mut up = from.prepare("SELECT id FROM flows WHERE id BETWEEN ?1 AND ?2 ORDER BY id LIMIT 1")?;
            let mut down = from.prepare("SELECT id FROM flows WHERE id BETWEEN ?1 AND ?2 ORDER BY id DESC LIMIT 1")?;
            // True when nothing is left between the two.
            let mut pass = |next: &mut Statement, first: &mut i64, last: &mut i64, up: bool| -> Result<bool> {
                let mut unread = 0;
                while *first <= *last && unread < MAX_UNREAD {
                    let mut id = if up { *first } else { *last };
                    match next.query_row([*first, *last], |r| r.get::<_, i64>(0)).optional() {
                        Ok(None) => return Ok(true),
                        Ok(Some(found)) => {
                            unread = 0;
                            id = found.clamp(*first, *last);
                            match row.query([id])?.next() {
                                Ok(Some(r)) => {
                                    put.execute(params![id, r.get_ref(1)?, r.get_ref(2)?, r.get_ref(3)?, r.get_ref(4)?, r.get_ref(5)?])?;
                                }
                                Ok(None) => {}
                                Err(e) if damaged(&e) => {}
                                Err(e) => return Err(e.into()),
                            }
                        }
                        Err(e) if damaged(&e) => unread += 1,
                        Err(e) => return Err(e.into()),
                    }
                    if up {
                        *first = id + 1;
                    } else {
                        *last = id - 1;
                    }
                }
                Ok(*first > *last)
            };
            let (mut first, mut last) = (1, i64::MAX - 1);
            if !pass(&mut up, &mut first, &mut last, true)? && !pass(&mut down, &mut first, &mut last, false)? {
                let found = (0..MAX_STEPS).find_map(|i| up.query_row([first + i * STEP, last], |r| r.get::<_, i64>(0)).ok());
                if let Some(mut middle) = found {
                    let mut after = middle + 1;
                    pass(&mut down, &mut first, &mut middle, false)?;
                    pass(&mut up, &mut after, &mut last, true)?;
                }
            }
        }
        tx.commit()?;
        Ok(())
    }

    /// Everything kept, oldest first, after dropping what is too old.
    fn load(&self) -> rusqlite::Result<Vec<Stored>> {
        let conn = self.conn.lock();
        if conn.execute("DELETE FROM flows WHERE pinned = 0 AND started_ms < ?1", [now_ms() - KEEP_MS])? > 0 {
            shrink(&conn)?;
        }
        let mut q = conn.prepare("SELECT detail, length(request) + length(response), id FROM flows ORDER BY id")?;
        let mut rows = q.query([])?;
        let mut out = Vec::new();
        while let Some(r) = rows.next()? {
            let text = r.get_ref(0)?.as_str().unwrap_or_default();
            match serde_json::from_str::<FlowDetail>(text) {
                Ok(detail) => out.push(Stored { detail, body_len: r.get::<_, i64>(1)? as usize }),
                Err(e) => log::warn!("history: flow {}: {e}", r.get::<_, i64>(2)?),
            }
        }
        Ok(out)
    }

    fn ids(&self) -> rusqlite::Result<Vec<i64>> {
        let conn = self.conn.lock();
        let mut q = conn.prepare("SELECT id FROM flows")?;
        let ids = q.query_map([], |r| r.get(0))?;
        ids.collect()
    }

    pub fn bodies(&self, id: i64) -> Option<(Vec<u8>, Vec<u8>)> {
        self.conn
            .lock()
            .query_row("SELECT request, response FROM flows WHERE id = ?1", [id], |r| Ok((r.get(0)?, r.get(1)?)))
            .optional()
            .unwrap_or_else(|e| {
                log::warn!("history: body of {id}: {e}");
                None
            })
    }

    /// Writes one batch, unless `current` says history was turned off meanwhile.
    fn write(&self, gone: &[i64], rows: &[Row], current: impl Fn() -> bool) -> rusqlite::Result<()> {
        let mut conn = self.conn.lock();
        if !current() {
            return Ok(());
        }
        let tx = conn.transaction()?;
        {
            let mut del = tx.prepare_cached("DELETE FROM flows WHERE id = ?1")?;
            for id in gone {
                del.execute([id])?;
            }
            let mut put = tx.prepare_cached(
                "INSERT OR REPLACE INTO flows (id, started_ms, pinned, detail, request, response) VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
            )?;
            let mut change = tx.prepare_cached("UPDATE flows SET pinned = ?2, detail = ?3 WHERE id = ?1")?;
            for row in rows {
                let s = &row.detail.summary;
                let Ok(text) = serde_json::to_string(&row.detail) else { continue };
                match &row.bodies {
                    Some((request, response)) => put.execute(params![s.id, s.started_ms, s.pinned, text, request, response])?,
                    None => change.execute(params![s.id, s.pinned, text])?,
                };
            }
        }
        tx.commit()?;
        if !gone.is_empty() {
            shrink(&conn)?;
        }
        Ok(())
    }

    /// Deletes the file; this connection still reads what was in it.
    fn delete(&self) {
        let conn = self.conn.lock();
        // Everything into the main file, and no journal beside it any more.
        if let Err(e) = conn.pragma_update_and_check(None, "journal_mode", "DELETE", |_| Ok(())) {
            log::warn!("history: {e}");
        }
        delete_files(&self.file);
    }

    /// The flows of a deleted file in a new one, turned on again.
    fn copy_to(&self, file: &Path) -> rusqlite::Result<Self> {
        delete_files(file);
        self.conn.lock().execute("VACUUM INTO ?1", [file.to_string_lossy()])?;
        Self::open(file)
    }
}

fn damaged(e: &rusqlite::Error) -> bool {
    matches!(e.sqlite_error_code(), Some(ErrorCode::DatabaseCorrupt | ErrorCode::NotADatabase))
}

fn rescue_file(file: &Path) -> PathBuf {
    file.with_extension("new.db")
}

/// Gives the space of deleted flows back to the phone.
fn shrink(conn: &Connection) -> rusqlite::Result<()> {
    let mut q = conn.prepare("PRAGMA incremental_vacuum")?;
    let mut rows = q.query([])?;
    while rows.next()?.is_some() {}
    Ok(())
}

impl FlowStore {
    /// Turns keeping the flows in `dir` on or off. The first time it is on, the flows kept there
    /// come back into the list.
    pub fn set_history(self: &Arc<Self>, dir: &Path, on: bool) {
        let mut switch = self.history.lock();
        let file = dir.join("history").join("flows.db");
        // Of a rescue that broke off.
        delete_files(&rescue_file(&file));
        if !on {
            if switch.on {
                self.stop_saving();
                switch.on = false;
            }
            switch.unrescued = false;
            match &switch.history {
                Some(h) => h.delete(),
                None => delete_files(&file),
            }
            return;
        }
        if switch.on || switch.unrescued {
            return;
        }
        let Switch { history, unrescued, .. } = &mut *switch;
        let opened = std::fs::create_dir_all(dir.join("history")).map_err(|e| e.to_string()).and_then(|()| {
            match history {
                // Without the flows deleted while it was off.
                Some(old) => old.copy_to(&file).and_then(|h| {
                    let ids = h.ids()?;
                    Ok((h, Kept::Copied(ids)))
                }),
                None => return History::open_and_load(&file, unrescued).map(|(h, kept)| (h, Kept::Loaded(kept))).map_err(|e| format!("{e:#}")),
            }
            .map_err(|e| e.to_string())
        });
        let (history, kept) = match opened {
            Ok(v) => v,
            Err(e) => {
                log::error!("history: {e}");
                return;
            }
        };
        let history = Arc::new(history);
        switch.history = Some(history.clone());
        switch.on = true;
        let copied = match kept {
            Kept::Loaded(flows) => {
                self.restore(flows);
                Vec::new()
            }
            Kept::Copied(ids) => ids,
        };
        let run = self.start_saving(copied);
        let store = self.clone();
        let _ = std::thread::Builder::new().name("history".into()).spawn(move || save_loop(&store, &history, run));
    }
}

fn save_loop(store: &FlowStore, history: &History, run: u64) {
    loop {
        let Some(deleted) = store.wait_unsaved(run) else { return };
        std::thread::sleep(if deleted { GATHER_DELETED } else { GATHER });
        loop {
            let Some(batch) = store.take_unsaved(run, Instant::now()) else { return };
            if batch.gone.is_empty() && batch.rows.is_empty() {
                // Only flows still running, written not long ago.
                std::thread::sleep(RUNNING_AGAIN);
                break;
            }
            if let Err(e) = history.write(&batch.gone, &batch.rows, || store.saving(run)) {
                log::warn!("history: {e}");
                store.not_saved(run, batch);
                std::thread::sleep(RETRY);
                break;
            }
            if !batch.more {
                break;
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::model::*;
    use crate::store::Part;

    fn dir(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("httpsapsan-history-{name}-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&d);
        std::fs::create_dir_all(&d).unwrap();
        d
    }

    fn open(dir: &Path) -> Arc<FlowStore> {
        let store = Arc::new(FlowStore::new());
        store.set_history(dir, true);
        store
    }

    fn flow(store: &FlowStore, path: &str, body: &[u8]) -> i64 {
        let id = store.create(FlowDetail {
            summary: FlowSummary { method: "POST".into(), host: "api.example.com".into(), path: path.into(), ..Default::default() },
            request_headers: vec![Header { name: "Accept".into(), value: "*/*".into() }],
            ..Default::default()
        });
        store.append_body(id, Part::Request, b"ask");
        store.append_body(id, Part::Response, body);
        store.finish(id);
        id
    }

    /// The process was killed: whatever reached the file by then is what is left. Waits for the
    /// writer first, then lets go of the file.
    fn end(store: Arc<FlowStore>) {
        let t = Instant::now();
        while store.save_pending() {
            assert!(t.elapsed() < Duration::from_secs(20), "not written");
            std::thread::sleep(Duration::from_millis(20));
        }
        let history = store.history.lock().history().unwrap();
        store.stop_saving();
        // The writer's own copy of the file goes when its thread ends.
        *store.history.lock() = Switch::default();
        while Arc::strong_count(&history) > 1 {
            assert!(t.elapsed() < Duration::from_secs(20), "the writer goes on");
            std::thread::sleep(Duration::from_millis(20));
        }
    }

    fn bodies(store: &FlowStore, id: i64) -> (Vec<u8>, Vec<u8>) {
        store.with_record(id, |r| (r.request_body.clone(), r.response_body.clone())).unwrap()
    }

    #[test]
    fn flows_are_back_after_a_restart_with_their_bodies() {
        let d = dir("back");
        let a = open(&d);
        let one = flow(&a, "/one", b"first");
        let two = a.create(FlowDetail {
            summary: FlowSummary {
                path: "/two".into(),
                app: Some(AppInfo { uid: 7, package: "com.a".into(), label: "A".into() }),
                hold: Some(HoldInfo { hid: 1, deadline_ms: 2, auto_action: AutoAction::Forward }),
                mock: Some(MockMark { mock_rule: Some(3), ..Default::default() }),
                ..Default::default()
            },
            intercept: Some(InterceptTrace {
                outcome: HoldOutcome::Modified,
                decided_by: Some(DecidedBy::Phone),
                reason: None,
                repeat_of: None,
                held_ms: 5,
                original_request: Some(HeldRequest { method: "GET".into(), url: "/".into(), headers: vec![], body: vec![0, 255, 10] }),
                synthetic_status: None,
            }),
            ..Default::default()
        });
        a.push_ws(two, WsMessage { time_ms: 1, from_client: true, kind: "binary".into(), payload: vec![0, 200, 7] });
        end(a);

        let b = open(&d);
        assert_eq!(b.ids(), [one, two]);
        let (cleared, flows, _) = b.take_changes();
        assert!(cleared && flows.len() == 2, "the list is sent anew");
        let s = b.detail(one).unwrap();
        assert_eq!((s.summary.state.as_str(), s.summary.response_size, s.request_headers.len()), ("done", 5, 1));
        assert_eq!(bodies(&b, one), (b"ask".to_vec(), b"first".to_vec()));
        let t = b.detail(two).unwrap();
        assert_eq!(t.summary.state, "done", "its connection is gone");
        assert!(t.summary.hold.is_none());
        assert_eq!(t.summary.app.unwrap().package, "com.a");
        assert_eq!(t.summary.mock.unwrap().mock_rule, Some(3));
        assert_eq!(t.intercept.unwrap().original_request.unwrap().body, [0, 255, 10]);
        assert_eq!(t.ws_messages[0].payload, [0, 200, 7]);
        // New flows go on from there.
        assert!(flow(&b, "/three", b"") > two);
        end(b);
        assert_eq!(open(&d).ids().len(), 3);
    }

    #[test]
    fn a_request_that_broke_off_is_a_part_after_a_restart_too() {
        let d = dir("cut");
        let a = open(&d);
        let (whole, part) = (flow(&a, "/whole", b""), a.create(FlowDetail::default()));
        a.append_body(part, Part::Request, b"half");
        a.cut(part);
        a.finish(part);
        end(a);
        let b = open(&d);
        let of = |id| b.with_record(id, |r| (r.request_incomplete(), r.request_body.len())).unwrap();
        assert_eq!((of(whole), of(part)), ((false, 3), (true, 4)));
    }

    #[test]
    fn a_damaged_page_takes_only_the_flows_on_it() {
        let d = dir("damaged");
        let file = d.join("history/flows.db");
        let a = open(&d);
        let ids: Vec<i64> = (0..200).map(|i| flow(&a, "/x", format!("body {i}").as_bytes())).collect();
        end(a);
        let mut bytes = std::fs::read(&file).unwrap();
        let middle = bytes.len() / 4096 / 2 * 4096;
        bytes[middle..middle + 4096].fill(0xab);
        std::fs::write(&file, bytes).unwrap();

        let b = open(&d);
        let back = b.ids();
        assert!(back.len() > 150 && back.len() < 200, "{}", back.len());
        assert_eq!((back[0], *back.last().unwrap()), (ids[0], ids[199]));
        assert_eq!(bodies(&b, ids[199]).1, b"body 199");
        let new = flow(&b, "/new", b"later");
        end(b);
        let c = open(&d);
        assert_eq!((c.ids().len(), bodies(&c, new).1), (back.len() + 1, b"later".to_vec()));
        assert!(!rescue_file(&file).exists());
    }

    #[test]
    fn damage_in_several_places_takes_only_what_is_there() {
        let d = dir("damaged-more");
        let file = d.join("history/flows.db");
        let a = open(&d);
        // As after a long use: the first ids are far from 1.
        a.set_next_id(3_000_000);
        let ids: Vec<i64> = (0..300).map(|i| flow(&a, "/x", format!("body {i}").as_bytes())).collect();
        end(a);
        let whole = std::fs::read(&file).unwrap();
        let pages = whole.len() / 4096;
        let break_pages = |at: &[usize]| {
            let mut bytes = whole.clone();
            for p in at {
                bytes[p * 4096..(p + 1) * 4096].fill(0xab);
            }
            std::fs::write(&file, bytes).unwrap();
        };
        for at in [vec![pages / 4, pages / 2, pages * 3 / 4], vec![3, pages / 2], vec![pages / 2, pages - 1], vec![3, pages / 2, pages - 1]] {
            break_pages(&at);
            let b = open(&d);
            let back = b.ids();
            assert!(back.len() > 240 && back.len() < 300 && back.iter().all(|id| ids.contains(id)), "{at:?}: {}", back.len());
            assert!(back.iter().all(|id| bodies(&b, *id).1 == format!("body {}", id - ids[0]).as_bytes()));
            end(b);
        }

        // It cannot be copied: the file stays, one start tries it once, and the next one again.
        break_pages(&[pages / 2]);
        std::fs::create_dir(rescue_file(&file)).unwrap();
        let b = open(&d);
        assert_eq!((b.ids().len(), std::fs::metadata(&file).unwrap().len()), (0, whole.len() as u64));
        std::fs::remove_dir(rescue_file(&file)).unwrap();
        b.set_history(&d, true);
        assert!(b.ids().is_empty() && !b.history.lock().on);
        drop(b);
        assert!(open(&d).ids().len() > 280);
    }

    #[test]
    fn a_pin_keeps_the_bodies_and_deleted_flows_stay_deleted() {
        let d = dir("pin");
        let a = open(&d);
        let ids: Vec<i64> = (0..4).map(|i| flow(&a, "/x", format!("body {i}").as_bytes())).collect();
        end(a);
        let b = open(&d);
        // The body was not read yet: only the details are written.
        b.set_pinned(ids[0], true);
        b.remove(&[ids[1]]);
        end(b);
        let c = open(&d);
        assert_eq!(c.ids(), [ids[0], ids[2], ids[3]]);
        assert!(c.detail(ids[0]).unwrap().summary.pinned);
        assert_eq!(bodies(&c, ids[0]).1, b"body 0");
        c.clear();
        end(c);
        let e = open(&d);
        assert_eq!(e.ids(), [ids[0]], "the pinned one survives Clear");
        assert_eq!(bodies(&e, ids[0]).1, b"body 0");
    }

    #[test]
    fn turned_off_the_file_is_gone_and_the_list_stays() {
        let d = dir("off");
        let file = d.join("history/flows.db");
        let a = open(&d);
        let one = flow(&a, "/one", b"first");
        let two = flow(&a, "/two", b"second");
        end(a);
        assert!(file.exists());
        let b = open(&d);
        b.set_history(&d, false);
        assert_eq!(std::fs::read_dir(d.join("history")).unwrap().count(), 0);
        let three = flow(&b, "/three", b"third");
        assert_eq!(bodies(&b, one).1, b"first");
        b.remove(&[one]);
        // On again: what the list has now, the body only the deleted file held included.
        b.set_history(&d, true);
        end(b);
        let c = open(&d);
        assert_eq!(c.ids(), [two, three]);
        assert_eq!(bodies(&c, two).1, b"second");
        assert_eq!(bodies(&c, three).1, b"third");
        end(c);
        // Off from the start: nothing comes back.
        let e = Arc::new(FlowStore::new());
        e.set_history(&d, false);
        assert!(e.ids().is_empty() && !file.exists());
    }

    #[test]
    fn old_flows_go_and_a_broken_file_is_replaced() {
        let d = dir("old");
        let a = open(&d);
        let old = flow(&a, "/old", b"x");
        let kept = flow(&a, "/kept", b"y");
        let new = flow(&a, "/new", b"z");
        for id in [old, kept] {
            a.update(id, |r| r.detail.summary.started_ms = now_ms() - KEEP_MS - 1000);
        }
        a.set_pinned(kept, true);
        end(a);
        let b = open(&d);
        assert_eq!(b.ids(), [kept, new]);
        end(b);
        std::fs::write(d.join("history/flows.db"), b"not a database at all, just some text ".repeat(200)).unwrap();
        let c = open(&d);
        assert!(c.ids().is_empty());
        let id = flow(&c, "/again", b"w");
        end(c);
        assert_eq!(bodies(&open(&d), id).1, b"w");
    }

    #[test]
    fn details_of_an_older_version_are_read() {
        let d: FlowDetail = serde_json::from_str(r#"{"summary":{"id":4,"host":"a.b"},"url":"https://a.b/","unknown":1}"#).unwrap();
        assert_eq!((d.summary.id, d.summary.host.as_str(), d.summary.pinned), (4, "a.b", false));
    }

    #[test]
    fn a_running_flow_is_not_written_at_every_change() {
        let store = Arc::new(FlowStore::new());
        let run = store.start_saving(Vec::new());
        let id = store.create(FlowDetail::default());
        let t = Instant::now();
        assert_eq!(store.take_unsaved(run, t).unwrap().rows.len(), 1);
        store.append_body(id, Part::Response, b"more");
        assert_eq!(store.take_unsaved(run, t + Duration::from_secs(5)).unwrap().rows.len(), 0);
        assert_eq!(store.take_unsaved(run, t + Duration::from_secs(11)).unwrap().rows.len(), 1);
        store.finish(id);
        assert_eq!(store.take_unsaved(run, t + Duration::from_secs(12)).unwrap().rows.len(), 1, "finished: at once");
        store.stop_saving();
        assert!(store.take_unsaved(run, t).is_none());
    }

    /// Not a check but a measure: `cargo test --release history::tests::speed -- --ignored --nocapture`.
    #[test]
    #[ignore]
    fn speed() {
        let d = dir("speed");
        let a = open(&d);
        let body = vec![b'x'; 8 * 1024];
        let t = Instant::now();
        for i in 0..20_000 {
            let id = flow(&a, &format!("/v1/items/{i}"), &body);
            a.update(id, |r| {
                r.detail.response_headers = (0..15).map(|n| Header { name: format!("x-header-{n}"), value: "some value of a usual length".into() }).collect()
            });
        }
        println!("captured in {:?}", t.elapsed());
        end(a);
        println!("written in {:?}, {} MB", t.elapsed(), std::fs::metadata(d.join("history/flows.db")).unwrap().len() / 1_000_000);
        let t = Instant::now();
        let b = open(&d);
        println!("{} flows read in {:?}", b.len(), t.elapsed());
        let t = Instant::now();
        b.clear();
        end(b);
        println!("cleared in {:?}, {} MB", t.elapsed(), std::fs::metadata(d.join("history/flows.db")).unwrap().len() / 1_000_000);
        let _ = std::fs::remove_dir_all(&d);
    }
}
