//! Steps: what was on the screen, and the requests of that moment.
//!
//! A step begins with the first request after a quiet time and has those that follow it. The host
//! (Kotlin) films the screen while the user lets it, and asks here what to keep: the frame from
//! before the first request, and the one from after the answers. Only the time ties a picture to a
//! request, so nothing here may say that a screen sent one.
//!
//! On the disk a folder of its own beside the history: `list.json` and two pictures a step. The
//! list may be behind the flows: read at the start, it is held against those the history has. With
//! the history off the pictures are in memory only.
//!
//! The capture is never kept waiting: whatever touches the disk does so without the lock, on the
//! threads of the host and the interface.

use std::collections::{BTreeMap, HashMap, HashSet, VecDeque};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::time::Duration;

use parking_lot::{Condvar, Mutex};
use serde::{Deserialize, Serialize};

use crate::api::model::{FlowSummary, PictureState, StepInfo, StepPicture};
use crate::store::{now_ms, FlowStore};

/// So long without a request, begun or running, ends a step.
const QUIET_MS: i64 = 1_000;
/// An answer is not waited for longer than this after the last request of the step.
const ANSWER_MS: i64 = 5_000;
/// No step is longer: a list scrolled for a minute is several.
const STEP_MS: i64 = 15_000;
/// A request seen this long ago is not the one before.
const SEEN_MS: i64 = 10 * 60_000;
const SEEN_MAX: usize = 500;
/// Asked at even times so often, whatever the screen does, a request is a timer's.
const EVEN_GAPS: usize = 3;
/// What a tap changes on the screen begins no earlier than this before its request.
const TAP_MS: i64 = 500;
/// A background request this long after the last one of a step is not of its moment.
const BACKGROUND_MS: i64 = 15_000;
/// Android opens the app to be filmed first, and lets it be filmed then: the requests of that time
/// are a step too.
const OPENING_MS: i64 = 5_000;
/// All the pictures together, on the disk and in memory.
const DISK_MAX: usize = 200 * 1024 * 1024;
const MEMORY_MAX: usize = 48 * 1024 * 1024;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Side {
    /// The last frame before the first request.
    Before,
    /// The frame once the answers are in.
    After,
}

/// Why a step has no picture.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum NoShot {
    /// The app does not let its screen be filmed.
    Protected,
    /// The app was not on the screen.
    Hidden,
    /// The filming ended first.
    Stopped,
    /// Deleted to make room.
    Gone,
}

#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Shot {
    #[default]
    Awaited,
    Taken { width: i32, height: i32, bytes: usize },
    None(NoShot),
}

/// What the host is to keep: the last frame not after `at_ms`, or for `After` the first one from
/// then on that holds still.
#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct Shoot {
    pub step: i64,
    pub side: Side,
    pub at_ms: i64,
}

/// A step as the interface shows it. Ids of flows, oldest first.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StepView {
    /// Grows with time, never used again.
    pub id: i64,
    pub started_ms: i64,
    pub flows: Vec<i64>,
    /// Trackers and what the app asks for by itself again and again.
    pub background: Vec<i64>,
    pub before: Shot,
    pub after: Shot,
}

impl From<StepView> for StepInfo {
    fn from(s: StepView) -> Self {
        let picture = |shot: &Shot| {
            let (state, width, height) = match shot {
                Shot::Awaited => (PictureState::Awaited, 0, 0),
                Shot::Taken { width, height, .. } => (PictureState::Taken, *width, *height),
                Shot::None(NoShot::Protected) => (PictureState::Protected, 0, 0),
                Shot::None(NoShot::Hidden) => (PictureState::Hidden, 0, 0),
                Shot::None(NoShot::Stopped) => (PictureState::Stopped, 0, 0),
                Shot::None(NoShot::Gone) => (PictureState::Gone, 0, 0),
            };
            StepPicture { state, width, height }
        };
        StepInfo {
            before: picture(&s.before),
            after: picture(&s.after),
            id: s.id,
            started_ms: s.started_ms,
            flows: s.flows,
            background: s.background,
        }
    }
}

/// A flow, and when it began: ids are given out anew once the history is empty.
type FlowRef = (i64, i64);

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default)]
struct Kept {
    id: i64,
    started_ms: i64,
    flows: Vec<FlowRef>,
    background: Vec<FlowRef>,
    before: Shot,
    after: Shot,
}

impl Kept {
    fn shot(&mut self, side: Side) -> &mut Shot {
        match side {
            Side::Before => &mut self.before,
            Side::After => &mut self.after,
        }
    }
}

/// A request beside those before it.
#[derive(PartialEq)]
enum Asked {
    New,
    /// As some time ago: by the user once more, or by the app itself. The screen will tell.
    Again,
    /// By the app itself.
    Itself,
}

/// The step new requests go to.
struct Open {
    id: i64,
    /// Something of it is asked for the first time, or the screen moves with it. Until then it may
    /// be the app's own doing, and is neither shown nor filmed.
    sure: bool,
    running: HashSet<i64>,
    began: i64,
    last_begun: i64,
    last_moved: i64,
}

impl Open {
    /// When it ends, if nothing more comes.
    fn ends(&self) -> i64 {
        let quiet = if self.running.is_empty() { self.last_moved + QUIET_MS } else { i64::MAX };
        quiet.min(self.last_begun + ANSWER_MS).min(self.began + STEP_MS)
    }
}

#[derive(Default)]
struct Inner {
    /// Set while the history is on.
    dir: Option<PathBuf>,
    all: BTreeMap<i64, Kept>,
    last_id: i64,
    /// The first step of this filming: background requests go to none before it.
    since: i64,
    open: Option<Open>,
    to_shoot: VecDeque<Shoot>,
    /// By app, method, host and path: when it was asked last, oldest first.
    seen: HashMap<String, VecDeque<i64>>,
    /// When the screen last looked different; 0: not known.
    screen_ms: i64,
    memory: HashMap<(i64, Side), Vec<u8>>,
    /// The list on the disk is behind.
    unsaved: bool,
    /// Pictures of what is gone: deleted once the lock is let go.
    trash: Vec<PathBuf>,
}

impl std::hash::Hash for Side {
    fn hash<H: std::hash::Hasher>(&self, state: &mut H) {
        (*self as u8).hash(state);
    }
}

#[derive(Default)]
pub struct Steps {
    on: AtomicBool,
    inner: Mutex<Inner>,
    wake: Condvar,
    /// Moves with every change the interface shows.
    revision: AtomicU64,
    /// Held while the folder is written, so that an older list never comes after a newer one.
    disk: Mutex<()>,
}

const SIDES: [Side; 2] = [Side::Before, Side::After];
const LIST: &str = "list.json";

fn picture(dir: &Path, step: i64, side: Side) -> PathBuf {
    dir.join(format!("{step}-{}.webp", if side == Side::Before { "a" } else { "b" }))
}

impl Inner {
    /// Ends the open step when its time is over.
    fn advance(&mut self, now: i64) -> bool {
        let Some(open) = self.open.take_if(|o| o.ends() <= now) else { return false };
        if open.sure {
            self.to_shoot.push_back(Shoot { step: open.id, side: Side::After, at_ms: open.ends() });
            self.unsaved = true;
        } else if let Some(step) = self.all.remove(&open.id) {
            // No step after all: its requests are the background of the one before.
            if let Some(last) = self.latest(open.began) {
                last.background.extend(step.flows.iter().chain(&step.background));
                self.unsaved = true;
            }
        }
        true
    }

    /// The open step is one for certain: what was on the screen before it is wanted.
    fn settle(&mut self) -> bool {
        let Some(open) = self.open.as_mut().filter(|o| !o.sure) else { return false };
        open.sure = true;
        if let Some(step) = self.all.get(&open.id) {
            self.to_shoot.push_back(Shoot { step: step.id, side: Side::Before, at_ms: step.started_ms });
        }
        true
    }

    /// The screen moves with the open step; so it does as far as one can tell, when nothing is known.
    fn moves(&self) -> bool {
        self.open.as_ref().is_some_and(|o| self.screen_ms == 0 || self.screen_ms >= o.began - TAP_MS)
    }

    /// The step a background request at `now` belongs to.
    fn latest(&mut self, now: i64) -> Option<&mut Kept> {
        let (_, step) = self.all.range_mut(self.since..).next_back()?;
        step.flows.last().is_some_and(|(_, at)| now - at < BACKGROUND_MS).then_some(step)
    }

    /// What is asked at even times, the app asks by itself.
    fn asked(&mut self, flow: &FlowSummary, now: i64) -> Asked {
        let app = flow.app.as_ref().map_or("", |a| a.package.as_str());
        let path = flow.path.split(['?', '#']).next().unwrap_or_default();
        let key = format!("{app} {} {}:{}{path}", flow.method, flow.host, flow.port);
        if self.seen.len() >= SEEN_MAX && !self.seen.contains_key(&key) {
            self.seen.retain(|_, at| at.back().is_some_and(|t| now - t < SEEN_MS));
            if self.seen.len() >= SEEN_MAX {
                self.seen.clear();
            }
        }
        let at = self.seen.entry(key).or_default();
        let before = at.back().copied().filter(|t| now - t < SEEN_MS);
        at.push_back(now);
        while at.len() > EVEN_GAPS + 1 {
            at.pop_front();
        }
        // Pages of one list, or a second try: a part of what goes on.
        if before.is_none_or(|t| now - t < QUIET_MS) {
            return Asked::New;
        }
        let gaps: Vec<i64> = at.iter().zip(at.iter().skip(1)).map(|(a, b)| b - a).collect();
        match (gaps.iter().min(), gaps.iter().max()) {
            (Some(min), Some(max)) if gaps.len() == EVEN_GAPS && *min >= QUIET_MS && (max - min) * 10 <= *max => Asked::Itself,
            _ => Asked::Again,
        }
    }

    fn began(&mut self, flow: &FlowSummary, now: i64) {
        self.advance(now);
        let this = (flow.id, flow.started_ms);
        // A connection that is no request says nothing of the moment: apps keep them ready.
        if flow.method.is_empty() {
            if let Some(step) = self.open.as_ref().and_then(|o| self.all.get_mut(&o.id)) {
                step.flows.push(this);
            }
            return;
        }
        let asked = if crate::findings::is_tracker(&flow.host) { Asked::Itself } else { self.asked(flow, now) };
        if asked == Asked::Itself {
            if let Some(step) = self.latest(now) {
                step.background.push(this);
                self.unsaved = true;
            }
            return;
        }
        if self.open.is_none() {
            let id = now.max(self.last_id + 1);
            self.last_id = id;
            self.all.insert(id, Kept { id, started_ms: flow.started_ms, ..Default::default() });
            self.open = Some(Open { id, sure: false, running: HashSet::new(), began: now, last_begun: now, last_moved: now });
        }
        if asked == Asked::New || self.moves() {
            self.settle();
        }
        let Some(open) = &mut self.open else { return };
        (open.last_begun, open.last_moved) = (now, now);
        // One that stays open is not waited for.
        if flow.protocol != "WebSocket" {
            open.running.insert(flow.id);
        }
        if let Some(step) = self.all.get_mut(&open.id) {
            step.flows.push(this);
        }
    }

    fn ended(&mut self, id: i64, now: i64) {
        self.advance(now);
        if let Some(open) = self.open.as_mut().filter(|o| o.running.contains(&id)) {
            open.running.remove(&id);
            open.last_moved = now;
        }
    }

    /// The film begins, after the requests `before` (oldest first). Those since `opened` the app sent
    /// as it was opened. None of it was filmed, but what the last of these steps left on the screen
    /// still can be.
    fn open_with(&mut self, before: &[FlowSummary], opened: i64) {
        let (earlier, opening): (Vec<_>, Vec<_>) = before.iter().partition(|f| f.started_ms < opened);
        // What the app asked for by itself before, it goes on asking for.
        for flow in earlier.into_iter().filter(|f| !f.method.is_empty()) {
            self.asked(flow, flow.started_ms);
        }
        let ends = opening.iter().filter_map(|f| Some((f.started_ms + f.duration_ms?, true, *f)));
        let mut all: Vec<_> = opening.iter().map(|f| (f.started_ms, false, *f)).chain(ends).collect();
        all.sort_by_key(|(at, end, _)| (*at, *end));
        for (at, end, flow) in all {
            if end { self.ended(flow.id, at) } else { self.began(flow, at) }
        }
        for shoot in std::mem::take(&mut self.to_shoot) {
            if shoot.side == Side::After && shoot.step == self.last_id {
                self.to_shoot.push_back(shoot);
            } else if let Some(step) = self.all.get_mut(&shoot.step) {
                *step.shot(shoot.side) = Shot::None(NoShot::Hidden);
            }
        }
    }

    /// Takes flows out, and the steps nothing is left of. True when there were any.
    fn drop_flows(&mut self, gone: impl Fn(&FlowRef) -> bool) -> bool {
        let mut changed = false;
        let mut empty = Vec::new();
        for step in self.all.values_mut() {
            let had = step.flows.len() + step.background.len();
            step.flows.retain(|f| !gone(f));
            step.background.retain(|f| !gone(f));
            changed |= had != step.flows.len() + step.background.len();
            if step.flows.is_empty() {
                empty.push(step.id);
            }
        }
        empty.iter().for_each(|id| self.remove(*id));
        self.unsaved |= changed || !empty.is_empty();
        changed || !empty.is_empty()
    }

    fn remove(&mut self, id: i64) {
        self.all.remove(&id);
        self.open.take_if(|o| o.id == id);
        self.to_shoot.retain(|s| s.step != id);
        for side in SIDES {
            self.memory.remove(&(id, side));
            self.trash.extend(self.dir.as_ref().map(|dir| picture(dir, id, side)));
        }
    }

    /// The oldest pictures go first, those of a pinned request last of all: never.
    fn make_room(&mut self, max: usize, pinned: &HashSet<i64>) {
        let size = |s: &Shot| if let Shot::Taken { bytes, .. } = s { *bytes } else { 0 };
        let mut all: usize = self.all.values().map(|s| size(&s.before) + size(&s.after)).sum();
        for step in self.all.values_mut() {
            if all <= max {
                return;
            }
            if step.flows.iter().any(|(id, _)| pinned.contains(id)) {
                continue;
            }
            for side in SIDES {
                let shot = step.shot(side);
                let bytes = size(shot);
                if bytes == 0 {
                    continue;
                }
                *shot = Shot::None(NoShot::Gone);
                all -= bytes;
                self.memory.remove(&(step.id, side));
                self.trash.extend(self.dir.as_ref().map(|dir| picture(dir, step.id, side)));
            }
        }
    }
}

impl Steps {
    pub fn on(&self) -> bool {
        self.on.load(Ordering::Relaxed)
    }

    pub fn revision(&self) -> u64 {
        self.revision.load(Ordering::Relaxed)
    }

    fn changed(&self) {
        self.revision.fetch_add(1, Ordering::Relaxed);
        self.wake.notify_all();
    }

    /// See `FlowStore::film`.
    fn set_on(&self, on: bool, before: &[FlowSummary]) {
        if self.on.swap(on, Ordering::Relaxed) == on {
            return;
        }
        {
            let inner = &mut *self.inner.lock();
            // It was not written while it was open.
            inner.unsaved |= inner.open.take().is_some();
            inner.to_shoot.clear();
            inner.seen.clear();
            inner.screen_ms = 0;
            let opened = now_ms() - OPENING_MS;
            inner.since = opened.max(inner.last_id + 1);
            if on {
                inner.open_with(before, opened);
            } else {
                for step in inner.all.values_mut() {
                    for side in SIDES {
                        if *step.shot(side) == Shot::Awaited {
                            *step.shot(side) = Shot::None(NoShot::Stopped);
                            inner.unsaved = true;
                        }
                    }
                }
            }
        }
        self.changed();
        self.save();
    }

    pub(crate) fn began(&self, flow: &FlowSummary) {
        // Sent from here, not by the app.
        if self.on() && flow.tag.is_none() {
            self.inner.lock().began(flow, now_ms());
            self.changed();
        }
    }

    pub(crate) fn ended(&self, id: i64) {
        if self.on() {
            self.inner.lock().ended(id, now_ms());
            self.wake.notify_all();
        }
    }

    /// The screen looks different from `at_ms` on.
    pub fn screen_changed(&self, at_ms: i64) {
        let mut inner = self.inner.lock();
        inner.screen_ms = inner.screen_ms.max(at_ms);
        if inner.moves() && inner.settle() {
            self.changed();
        }
    }

    /// What to keep of the film, in turn: as soon as there is something, nothing after `timeout` or
    /// once it is off. Blocks: from the host's own thread only.
    pub fn wait(&self, timeout: Duration) -> Vec<Shoot> {
        let until = now_ms() + timeout.as_millis() as i64;
        let out = {
            let mut inner = self.inner.lock();
            loop {
                let now = now_ms();
                if inner.advance(now) {
                    self.revision.fetch_add(1, Ordering::Relaxed);
                }
                if !inner.to_shoot.is_empty() || !self.on() || now >= until {
                    break inner.to_shoot.drain(..).collect();
                }
                let next = inner.open.as_ref().map_or(until, |o| o.ends().min(until));
                self.wake.wait_for(&mut inner, Duration::from_millis((next - now).max(1) as u64));
            }
        };
        self.sweep();
        self.save();
        out
    }

    /// The picture asked for (WebP), or why there is none. `pinned`: see `make_room`.
    fn put(&self, step: i64, side: Side, shot: Result<(i32, i32, Vec<u8>), NoShot>, pinned: &HashSet<i64>) {
        let dir = {
            let inner = self.inner.lock();
            if !inner.all.contains_key(&step) {
                return;
            }
            inner.dir.clone()
        };
        let written = match (&dir, &shot) {
            (Some(dir), Ok((_, _, bytes))) => {
                let _disk = self.disk.lock();
                crate::disk::replace(&picture(dir, step, side), bytes).inspect_err(|e| log::warn!("steps: {e}")).is_ok()
            }
            _ => false,
        };
        {
            let inner = &mut *self.inner.lock();
            // Deleted, or the history turned off, while it was written.
            let here = inner.all.contains_key(&step);
            if written && (!here || inner.dir != dir) {
                dir.iter().for_each(|d| drop(std::fs::remove_file(picture(d, step, side))));
            }
            let kept = written && inner.dir == dir;
            let Some(s) = inner.all.get_mut(&step) else { return };
            *s.shot(side) = match shot {
                // No room on the disk.
                Ok(_) if !kept && inner.dir.is_some() => Shot::None(NoShot::Gone),
                Ok((width, height, bytes)) => {
                    let taken = Shot::Taken { width, height, bytes: bytes.len() };
                    if !kept {
                        inner.memory.insert((step, side), bytes);
                    }
                    taken
                }
                Err(why) => Shot::None(why),
            };
            let max = if inner.dir.is_some() { DISK_MAX } else { MEMORY_MAX };
            inner.make_room(max, pinned);
            inner.unsaved = true;
        }
        self.sweep();
        self.changed();
        self.save();
    }

    pub fn list(&self) -> Vec<StepView> {
        let ids = |f: &[FlowRef]| f.iter().map(|(id, _)| *id).collect();
        let view = |s: &Kept| StepView {
            id: s.id,
            started_ms: s.started_ms,
            flows: ids(&s.flows),
            background: ids(&s.background),
            before: s.before.clone(),
            after: s.after.clone(),
        };
        let inner = self.inner.lock();
        let doubtful = inner.open.as_ref().filter(|o| !o.sure).map(|o| o.id);
        inner.all.values().filter(|s| Some(s.id) != doubtful).map(view).collect()
    }

    pub fn shot(&self, step: i64, side: Side) -> Option<Vec<u8>> {
        let file = {
            let inner = self.inner.lock();
            if let Some(bytes) = inner.memory.get(&(step, side)) {
                return Some(bytes.clone());
            }
            picture(inner.dir.as_ref().filter(|_| inner.all.contains_key(&step))?, step, side)
        };
        std::fs::read(file).ok()
    }

    /// Deletes a step with its pictures; its requests stay in the list.
    pub fn remove(&self, ids: &[i64]) {
        {
            let mut inner = self.inner.lock();
            ids.iter().for_each(|id| inner.remove(*id));
            inner.unsaved = true;
        }
        self.sweep();
        self.changed();
        self.save();
    }

    /// Flows left the list. Their pictures go at once, the list of steps is written later: read
    /// again, it is held against the flows there are.
    pub(crate) fn forget(&self, ids: &[i64]) {
        if ids.is_empty() {
            return;
        }
        let ids: HashSet<i64> = ids.iter().copied().collect();
        if self.inner.lock().drop_flows(|(id, _)| ids.contains(id)) {
            self.sweep();
            self.changed();
        }
    }

    fn sweep(&self) {
        let trash = std::mem::take(&mut self.inner.lock().trash);
        trash.iter().for_each(|file| drop(std::fs::remove_file(file)));
    }

    /// Writes the list if it changed.
    fn save(&self) {
        let _disk = self.disk.lock();
        let (dir, text) = {
            let mut inner = self.inner.lock();
            let Some(dir) = inner.dir.clone().filter(|_| inner.unsaved) else { return };
            inner.unsaved = false;
            // The step that is open is there once it ends.
            let open = inner.open.as_ref().map(|o| o.id);
            let steps: Vec<&Kept> = inner.all.values().filter(|s| Some(s.id) != open).collect();
            let Ok(text) = serde_json::to_vec(&steps) else { return };
            (dir, text)
        };
        if let Err(e) = crate::disk::replace(&dir.join(LIST), &text) {
            log::warn!("steps: {e}");
            self.inner.lock().unsaved = true;
        }
    }

    /// The history was turned on (`dir`: its folder for the steps; those kept there come back, as
    /// far as their flows did) or off: the folder is deleted.
    fn set_dir(&self, dir: &Path, on: bool, started: &HashMap<i64, i64>, pinned: &HashSet<i64>) {
        let _disk = self.disk.lock();
        if self.inner.lock().dir.is_some() == on {
            if !on {
                let _ = std::fs::remove_dir_all(dir);
            }
            return;
        }
        if !on {
            let inner = &mut *self.inner.lock();
            // What the list still shows stays until the app ends, as far as there is room.
            let shown: Vec<(i64, Side)> =
                inner.all.keys().flat_map(|id| SIDES.map(|s| (*id, s))).filter(|k| !inner.memory.contains_key(k)).collect();
            inner.make_room(MEMORY_MAX, pinned);
            for (id, side) in shown {
                if let Ok(bytes) = std::fs::read(picture(dir, id, side)) {
                    inner.memory.insert((id, side), bytes);
                }
            }
            inner.dir = None;
            inner.trash.clear();
            let _ = std::fs::remove_dir_all(dir);
            return;
        }
        if let Err(e) = std::fs::create_dir_all(dir) {
            log::warn!("steps: {e}");
            return;
        }
        // Without its list a picture belongs to nothing.
        let kept: Vec<Kept> = std::fs::read(dir.join(LIST)).ok().and_then(|t| serde_json::from_slice(&t).ok()).unwrap_or_default();
        let inner = &mut *self.inner.lock();
        inner.dir = Some(dir.to_owned());
        for step in kept {
            inner.last_id = inner.last_id.max(step.id);
            inner.all.entry(step.id).or_insert(step);
        }
        inner.drop_flows(|(id, at)| started.get(id) != Some(at));
        let mut known = HashSet::from([dir.join(LIST)]);
        let memory = std::mem::take(&mut inner.memory);
        for step in inner.all.values_mut() {
            let open = inner.open.as_ref().is_some_and(|o| o.id == step.id);
            for side in SIDES {
                let file = picture(dir, step.id, side);
                let there = match memory.get(&(step.id, side)) {
                    Some(bytes) => crate::disk::write_whole(&file, bytes).is_ok(),
                    None => file.exists(),
                };
                let shot = step.shot(side);
                match shot {
                    Shot::Taken { .. } if there => drop(known.insert(file)),
                    Shot::Taken { .. } => *shot = Shot::None(NoShot::Gone),
                    // The app ended before it came.
                    Shot::Awaited if !open => *shot = Shot::None(NoShot::Stopped),
                    _ => {}
                }
            }
        }
        for file in std::fs::read_dir(dir).into_iter().flatten().flatten().map(|f| f.path()) {
            if !known.contains(&file) {
                let _ = std::fs::remove_file(file);
            }
        }
        inner.make_room(DISK_MAX, pinned);
        inner.unsaved = true;
        self.revision.fetch_add(1, Ordering::Relaxed);
    }
}

impl FlowStore {
    /// The screen is filmed from now on, or no more.
    pub fn film(&self, on: bool) {
        let from = now_ms() - SEEN_MS;
        let mut before = self.pick(|s| (on && s.started_ms >= from && s.tag.is_none()).then(|| s.clone()));
        before.sort_by_key(|s| s.started_ms);
        self.steps.set_on(on, &before);
    }

    /// See `Steps::put`.
    pub fn put_shot(&self, step: i64, side: Side, shot: Result<(i32, i32, Vec<u8>), NoShot>) {
        self.steps.put(step, side, shot, &self.pinned());
    }

    /// With the history, `dir` being the app's own folder.
    pub(crate) fn keep_steps(&self, dir: &Path, on: bool) {
        // It could not be opened and is left for the next start: so are its steps.
        if on && !self.history.lock().is_on() {
            return;
        }
        let started = self.pick(|s| Some((s.id, s.started_ms))).into_iter().collect();
        self.steps.set_dir(&dir.join("steps"), on, &started, &self.pinned());
        self.steps.sweep();
        self.steps.save();
    }

    fn pinned(&self) -> HashSet<i64> {
        self.pick(|s| s.pinned.then_some(s.id)).into_iter().collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::model::{AppInfo, FlowDetail};
    use std::sync::Arc;

    fn flow(id: i64, method: &str, host: &str, path: &str, at: i64) -> FlowSummary {
        FlowSummary {
            id,
            started_ms: at,
            method: method.into(),
            host: host.into(),
            path: path.into(),
            protocol: "HTTP/2".into(),
            app: Some(AppInfo { package: "com.example.shop".into(), ..Default::default() }),
            ..Default::default()
        }
    }

    /// A film with a clock of its own.
    struct Film {
        inner: Inner,
        next: i64,
    }

    impl Film {
        fn new() -> Self {
            Self { inner: Inner::default(), next: 0 }
        }

        fn ask(&mut self, method: &str, host: &str, path: &str, at: i64) -> i64 {
            self.next += 1;
            self.inner.began(&flow(self.next, method, host, path, at), at);
            self.next
        }

        /// A request with its answer.
        fn get(&mut self, path: &str, at: i64, took: i64) -> i64 {
            let id = self.ask("GET", "api.shop.example", path, at);
            self.inner.ended(id, at + took);
            id
        }

        fn steps(&self) -> Vec<(Vec<i64>, Vec<i64>)> {
            let ids = |f: &[FlowRef]| f.iter().map(|(id, _)| *id).collect();
            self.inner.all.values().map(|s| (ids(&s.flows), ids(&s.background))).collect()
        }

        fn shoot(&mut self, now: i64) -> Vec<(Side, i64)> {
            self.inner.advance(now);
            self.inner.to_shoot.drain(..).map(|s| (s.side, s.at_ms)).collect()
        }
    }

    #[test]
    fn each_tap_is_a_step_with_its_requests() {
        let mut f = Film::new();
        // Opens a product, puts it in the cart, pays.
        f.get("/items/7", 10_000, 200);
        f.get("/items/7/reviews", 10_250, 300);
        assert_eq!(f.shoot(11_000), [(Side::Before, 10_000)]);
        assert_eq!(f.shoot(11_550), [(Side::After, 11_550)]);
        f.get("/cart", 20_000, 100);
        f.get("/payments", 30_000, 100);
        assert_eq!(f.steps(), [(vec![1, 2], vec![]), (vec![3], vec![]), (vec![4], vec![])]);
        assert_eq!(f.shoot(40_000), [(Side::Before, 20_000), (Side::After, 21_100), (Side::Before, 30_000), (Side::After, 31_100)]);
    }

    #[test]
    fn a_slow_answer_keeps_the_step_open_but_not_for_ever() {
        let mut f = Film::new();
        let slow = f.ask("POST", "api.shop.example", "/orders", 10_000);
        assert_eq!(f.shoot(13_000), [(Side::Before, 10_000)]);
        // What it leads to is of the same step.
        f.inner.ended(slow, 13_000);
        f.get("/orders/1", 13_100, 100);
        assert_eq!(f.steps(), [(vec![1, 2], vec![])]);
        assert_eq!(f.shoot(14_200), [(Side::After, 14_200)]);
        // One without an end, and one that stays open.
        f.ask("GET", "api.shop.example", "/stream", 20_000);
        assert_eq!(f.shoot(24_999), [(Side::Before, 20_000)]);
        assert_eq!(f.shoot(25_000), [(Side::After, 25_000)]);
        let mut ws = flow(90, "GET", "api.shop.example", "/chat", 30_000);
        ws.protocol = "WebSocket".into();
        f.inner.began(&ws, 30_000);
        assert_eq!(f.shoot(31_000), [(Side::Before, 30_000), (Side::After, 31_000)]);
    }

    #[test]
    fn a_long_scroll_is_several_steps() {
        let mut f = Film::new();
        for i in 0..40 {
            f.get(&format!("/photos/{i}"), 10_000 + i * 500, 100);
        }
        assert_eq!(f.steps().iter().map(|s| s.0.len()).collect::<Vec<_>>(), [30, 10]);
    }

    #[test]
    fn trackers_and_timers_make_no_steps() {
        let mut f = Film::new();
        f.ask("POST", "app-measurement.com", "/a", 5_000);
        assert!(f.steps().is_empty());
        f.get("/home", 10_000, 100);
        f.ask("POST", "app-measurement.com", "/a", 10_100);
        f.inner.screen_ms = 10_300;
        // Nothing new on the screen since it was asked last.
        f.get("/unread", 20_000, 50);
        f.get("/unread", 23_000, 50);
        f.get("/unread", 27_500, 50);
        assert_eq!(f.shoot(29_000), [(Side::Before, 10_000), (Side::After, 11_100), (Side::Before, 20_000), (Side::After, 21_050)]);
        assert_eq!(f.steps(), [(vec![2], vec![3]), (vec![4], vec![5, 6])]);
        // The same after a tap is a request of the user's.
        f.inner.screen_ms = 39_900;
        f.get("/unread", 40_000, 50);
        assert_eq!(f.steps().len(), 3);
    }

    #[test]
    fn a_timer_under_a_moving_screen_is_known_by_its_even_times() {
        let mut f = Film::new();
        for i in 0..8 {
            let at = 10_000 + i * 5_000 + (i % 2) * 120;
            f.inner.screen_ms = at - 10;
            f.get("/position", at, 50);
        }
        assert_eq!(f.steps().len(), 3);
        // A person is not that even.
        let mut f = Film::new();
        for at in [10_000, 14_000, 21_000, 24_500, 31_000] {
            f.inner.screen_ms = at - 10;
            f.get("/search?q=a", at, 50);
        }
        assert_eq!(f.steps().len(), 5);
    }

    #[test]
    fn a_request_repeated_on_a_still_screen_is_no_step() {
        let mut f = Film::new();
        f.get("/home", 10_000, 100);
        f.get("/unread", 10_100, 50);
        assert_eq!(f.shoot(11_200), [(Side::Before, 10_000), (Side::After, 11_150)]);
        f.inner.screen_ms = 11_000;
        // The timer: no picture of it is wanted.
        f.get("/unread", 14_000, 50);
        assert_eq!(f.shoot(15_100), []);
        assert_eq!(f.steps(), [(vec![1, 2], vec![3])]);
        // After a tap: the screen shows it, be it only once the request is under way.
        f.get("/unread", 16_500, 50);
        assert_eq!(f.shoot(16_510), []);
        f.inner.screen_ms = 16_520;
        assert!(f.inner.moves() && f.inner.settle());
        assert_eq!(f.shoot(17_600), [(Side::Before, 16_500), (Side::After, 17_550)]);
        assert_eq!(f.steps(), [(vec![1, 2], vec![3]), (vec![4], vec![])]);
        // Or something else is asked for with it.
        f.get("/unread", 19_000, 50);
        f.get("/items/9", 19_020, 50);
        assert_eq!(f.shoot(19_030), [(Side::Before, 19_000)]);
    }

    #[test]
    fn a_background_request_long_after_a_step_is_not_of_it() {
        let mut f = Film::new();
        f.get("/home", 10_000, 100);
        f.ask("POST", "app-measurement.com", "/a", 24_999);
        f.ask("POST", "app-measurement.com", "/a", 25_000);
        assert_eq!(f.steps(), [(vec![1], vec![2])]);
    }

    #[test]
    fn what_the_app_asks_for_as_it_opens_is_a_step() {
        let mut f = Film::new();
        let took = |id: i64, path: &str, at: i64, took: Option<i64>| {
            let mut s = flow(id, "GET", "api.shop.example", path, at);
            s.duration_ms = took;
            s
        };
        let opening = [took(1, "/token", 10_000, Some(50)), took(2, "/home", 12_000, Some(400)), took(3, "/news", 12_100, None)];
        f.inner.open_with(&opening, 9_000);
        assert_eq!(f.steps(), [(vec![1], vec![]), (vec![2, 3], vec![])]);
        let hidden = Shot::None(NoShot::Hidden);
        let shots: Vec<_> = f.inner.all.values().map(|s| (s.before.clone(), s.after.clone())).collect();
        assert_eq!(shots, [(hidden.clone(), hidden.clone()), (hidden, Shot::Awaited)]);
        // The film goes on from there.
        f.inner.ended(3, 13_000);
        assert_eq!(f.shoot(14_000), [(Side::After, 14_000)]);
        // Over before the film began: what it left is still there.
        let mut f = Film::new();
        f.inner.open_with(&[took(1, "/home", 10_000, Some(100))], 9_000);
        assert_eq!(f.shoot(12_000), [(Side::After, 11_100)]);
    }

    #[test]
    fn a_timer_from_before_the_film_begins_no_step() {
        let earlier = |times: &[i64]| -> Vec<_> { times.iter().map(|at| flow(*at, "GET", "api.shop.example", "/unread", *at)).collect() };
        let mut f = Film::new();
        f.inner.open_with(&earlier(&[2_000, 9_000]), 12_000);
        assert!(f.steps().is_empty());
        f.inner.screen_ms = 17_000;
        f.get("/unread", 18_000, 50);
        assert_eq!((f.shoot(20_000), f.steps()), (vec![], vec![]));
        // With a tap it is one, and something never asked for is one at once.
        f.inner.screen_ms = 23_900;
        f.get("/unread", 24_000, 50);
        f.get("/items/9", 30_000, 50);
        assert_eq!(f.steps(), [(vec![2], vec![]), (vec![3], vec![])]);
        // Known by its even times, it is the app's whatever the screen does.
        let mut f = Film::new();
        f.inner.open_with(&earlier(&[2_000, 6_000, 10_000]), 12_000);
        f.inner.screen_ms = 13_900;
        f.get("/unread", 14_000, 50);
        assert!(f.steps().is_empty());
    }

    #[test]
    fn pages_asked_together_are_no_timer() {
        let mut f = Film::new();
        f.inner.screen_ms = 1;
        f.get("/items?page=1", 10_000, 50);
        f.get("/items?page=2", 10_100, 50);
        f.get("/items?page=3", 10_200, 50);
        assert_eq!(f.steps(), [(vec![1, 2, 3], vec![])]);
    }

    #[test]
    fn a_bare_connection_begins_nothing() {
        let mut f = Film::new();
        f.ask("", "api.shop.example", "", 10_000);
        assert!(f.steps().is_empty());
        f.get("/home", 20_000, 100);
        f.ask("", "cdn.shop.example", "", 20_050);
        assert_eq!(f.steps(), [(vec![2, 3], vec![])]);
        assert_eq!(f.shoot(21_100), [(Side::Before, 20_000), (Side::After, 21_100)]);
    }

    fn ask(store: &FlowStore, path: &str, tag: Option<&str>) -> i64 {
        let mut summary = flow(0, "GET", "api.shop.example", path, 0);
        summary.tag = tag.map(Into::into);
        store.create(FlowDetail { summary, ..Default::default() })
    }

    fn jpg(n: u8) -> Result<(i32, i32, Vec<u8>), NoShot> {
        Ok((540, 1200, vec![n; 100]))
    }

    fn wait_saved(store: &FlowStore) {
        for _ in 0..200 {
            if !store.save_pending() {
                return;
            }
            std::thread::sleep(Duration::from_millis(25));
        }
        panic!("not saved");
    }

    fn folder(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("steps-{name}-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        dir
    }

    fn files(dir: &Path) -> Vec<String> {
        let mut all: Vec<String> =
            std::fs::read_dir(dir.join("steps")).into_iter().flatten().flatten().map(|f| f.file_name().to_string_lossy().into_owned()).collect();
        all.sort();
        all
    }

    #[test]
    fn off_it_does_nothing() {
        let store = FlowStore::new();
        let id = ask(&store, "/a", None);
        store.finish(id);
        assert!(store.steps.list().is_empty() && store.steps.revision() == 0);
        assert!(store.steps.wait(Duration::from_secs(5)).is_empty());
        // Nor for a request sent from here, before or later.
        ask(&store, "/a", Some("replay"));
        store.film(true);
        ask(&store, "/a", Some("replay"));
        assert_eq!(store.steps.list().iter().map(|s| s.flows.clone()).collect::<Vec<_>>(), [vec![id]]);
    }

    #[test]
    fn the_host_is_told_what_to_keep() {
        let store = Arc::new(FlowStore::new());
        store.film(true);
        let waiting = store.clone();
        let host = std::thread::spawn(move || (waiting.steps.wait(Duration::from_secs(5)), waiting.steps.wait(Duration::from_secs(5))));
        std::thread::sleep(Duration::from_millis(50));
        let id = ask(&store, "/a", None);
        store.finish(id);
        let (first, then) = host.join().unwrap();
        let step = store.steps.list()[0].clone();
        assert_eq!(first, [Shoot { step: step.id, side: Side::Before, at_ms: step.started_ms }]);
        assert_eq!(then.len(), 1);
        assert!(then[0].side == Side::After && then[0].at_ms >= step.started_ms + QUIET_MS);
        // Turned off while it waits: it hears of it at once, and what never came is said so.
        let waiting = store.clone();
        let host = std::thread::spawn(move || waiting.steps.wait(Duration::from_secs(30)));
        std::thread::sleep(Duration::from_millis(50));
        store.put_shot(step.id, Side::Before, jpg(1));
        store.film(false);
        assert!(host.join().unwrap().is_empty());
        let step = &store.steps.list()[0];
        assert_eq!((&step.before, &step.after), (&Shot::Taken { width: 540, height: 1200, bytes: 100 }, &Shot::None(NoShot::Stopped)));
        assert_eq!(store.steps.shot(step.id, Side::Before), Some(vec![1; 100]));
    }

    #[test]
    fn a_step_in_doubt_is_shown_once_the_screen_moves() {
        let store = Arc::new(FlowStore::new());
        store.film(true);
        store.finish(ask(&store, "/a", None));
        store.steps.screen_changed(now_ms());
        std::thread::sleep(Duration::from_millis(QUIET_MS as u64 + 50));
        store.finish(ask(&store, "/a", None));
        assert_eq!(store.steps.list().len(), 1);
        store.steps.wait(Duration::ZERO);
        let waiting = store.clone();
        let host = std::thread::spawn(move || waiting.steps.wait(Duration::from_millis(500)));
        std::thread::sleep(Duration::from_millis(50));
        let revision = store.steps.revision();
        store.steps.screen_changed(now_ms());
        assert!(store.steps.revision() > revision);
        assert_eq!(store.steps.list().len(), 2);
        assert_eq!(host.join().unwrap().iter().map(|s| s.side).collect::<Vec<_>>(), [Side::Before]);
    }

    #[test]
    fn steps_come_back_with_their_flows_and_go_with_them() {
        let dir = folder("kept");
        let a = Arc::new(FlowStore::new());
        a.set_history(&dir, true);
        a.keep_steps(&dir, true);
        a.film(true);
        let first = ask(&a, "/a", None);
        a.finish(first);
        std::thread::sleep(Duration::from_millis(QUIET_MS as u64 + 50));
        let second = ask(&a, "/b", None);
        a.finish(second);
        a.set_pinned(second, true);
        let ids: Vec<i64> = a.steps.list().iter().map(|s| s.id).collect();
        assert_eq!(ids.len(), 2);
        for id in &ids {
            a.put_shot(*id, Side::Before, jpg(1));
            a.put_shot(*id, Side::After, jpg(2));
        }
        a.film(false);
        wait_saved(&a);
        assert_eq!(files(&dir).len(), 5);
        let before = a.steps.list();
        std::fs::write(dir.join("steps").join("7-a.webp"), b"of nothing").unwrap();
        // The next start.
        let b = Arc::new(FlowStore::new());
        std::fs::create_dir_all(folder("copy")).unwrap();
        let copy = folder("copy");
        std::process::Command::new("cp").arg("-R").arg(&dir).arg(&copy).status().unwrap();
        b.set_history(&copy, true);
        b.keep_steps(&copy, true);
        assert_eq!(b.steps.list(), before);
        assert_eq!(files(&copy).len(), 5);
        assert_eq!(b.steps.shot(ids[0], Side::After), Some(vec![2; 100]));
        // Clear leaves the pinned one, with its pictures; nothing of the other is on the disk.
        b.clear();
        assert_eq!(b.steps.list().iter().map(|s| s.id).collect::<Vec<_>>(), [ids[1]]);
        assert_eq!(files(&copy).len(), 3);
        b.remove(&[second]);
        assert_eq!(files(&copy), [LIST]);
        // The first store: with the history off the pictures stay in memory only.
        a.set_history(&dir, false);
        a.keep_steps(&dir, false);
        assert!(!dir.join("steps").exists());
        assert_eq!(a.steps.shot(ids[0], Side::Before), Some(vec![1; 100]));
        a.set_history(&dir, true);
        a.keep_steps(&dir, true);
        assert_eq!(files(&dir).len(), 5);
        for d in [dir, copy] {
            let _ = std::fs::remove_dir_all(d);
        }
    }

    #[test]
    fn a_flow_with_the_id_of_a_deleted_one_gets_no_picture_of_it() {
        let dir = folder("ids");
        std::fs::create_dir_all(dir.join("steps")).unwrap();
        let old = Kept { id: 5, started_ms: 100, flows: vec![(1, 100)], before: Shot::Taken { width: 1, height: 1, bytes: 3 }, ..Default::default() };
        std::fs::write(dir.join("steps").join(LIST), serde_json::to_vec(&[old]).unwrap()).unwrap();
        std::fs::write(dir.join("steps").join("5-a.webp"), b"old").unwrap();
        let store = Arc::new(FlowStore::new());
        assert_eq!(ask(&store, "/new", None), 1);
        store.set_history(&dir, true);
        store.keep_steps(&dir, true);
        assert!(store.steps.list().is_empty());
        assert_eq!(files(&dir), [LIST]);
        let _ = std::fs::remove_dir_all(dir);
    }

    #[test]
    fn a_history_that_does_not_open_leaves_the_steps_alone() {
        let dir = folder("closed");
        std::fs::create_dir_all(dir.join("steps")).unwrap();
        std::fs::write(dir.join("steps").join("5-a.webp"), b"old").unwrap();
        // A file where its folder should be.
        std::fs::write(dir.join("history"), b"").unwrap();
        let store = Arc::new(FlowStore::new());
        store.set_history(&dir, true);
        store.keep_steps(&dir, true);
        assert_eq!(files(&dir), ["5-a.webp"]);
        let _ = std::fs::remove_dir_all(dir);
    }

    #[test]
    fn the_oldest_pictures_make_room_but_not_those_of_a_pinned_request() {
        let mut inner = Inner::default();
        for id in 1..=4 {
            let taken = Shot::Taken { width: 1, height: 1, bytes: 10 };
            inner.all.insert(id, Kept { id, flows: vec![(id, 0)], before: taken.clone(), after: taken, ..Default::default() });
        }
        inner.make_room(45, &HashSet::from([1]));
        let left: Vec<bool> = inner.all.values().flat_map(|s| [&s.before, &s.after]).map(|s| matches!(s, Shot::Taken { .. })).collect();
        assert_eq!(left, [true, true, false, false, false, false, true, true]);
    }
}
