//! Collections of requests, kept on the phone in Postman's format.
//!
//! One file each, `<data_dir>/collections/<id>.json`, whose content is a Postman Collection v2.1
//! document: what HttpSapsan does not know (scripts, descriptions, examples) goes through an import,
//! an edit and an export unchanged. Only an index is held in memory; the documents are read when
//! they are needed.
//!
//! An import comes from a stranger, so a document is measured before it is parsed ([`measure`]) and
//! its folders are at most [`MAX_DEPTH`] deep: walking them by recursion is safe from then on.

use std::collections::{BTreeMap, HashMap, HashSet};
use std::fmt;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};

use base64::{engine::general_purpose::STANDARD, Engine as _};
use parking_lot::Mutex;
use rand::Rng;
use serde_json::{json, Map, Value};

use crate::api::model::{
    CollectionAdded, CollectionHeader, CollectionInfo, CollectionNode, CollectionRequest, CollectionVariable, ComposeRequest, Header, VariableProposal,
};
use crate::engine::ENGINE;
use crate::mock::percent_decode;
use crate::postman::SCHEMA;
use crate::postman_request::{
    default_name, host_of, query_off, read_request, split_url, text, variable_at, write_request, SavedHeader, SavedRequest, INTERNAL,
};
use crate::store::{now_ms, FlowRecord};

pub(crate) mod proposals;
pub use proposals::is_secret;
use proposals::Picks;

/// The largest document to import, and the largest an edit may make.
pub const MAX_DOC: usize = 20 * 1024 * 1024;
/// A saved one may be a little larger: an import adds ids.
const MAX_SAVED: usize = MAX_DOC + 1024 * 1024;
pub const MAX_COLLECTIONS: usize = 100;
/// Folders in folders.
pub const MAX_DEPTH: usize = 20;
/// Folders and requests of one collection.
pub const MAX_ITEMS: usize = 10_000;
/// What a parsed document may take in memory; one of `{"":0}` over and over takes 80 times its size.
const MAX_PARSED: usize = 192 * 1024 * 1024;
/// serde_json gives up at 128.
const MAX_NESTING: usize = 120;
const MAX_NAME: usize = 200;
/// Variables in variables.
const MAX_NESTED: usize = 5;
/// Variables put in for one request, and the size they may make it: values that hold each other
/// many times over grow without end.
const MAX_REPLACED: usize = 200_000;
const MAX_RESOLVED: usize = 64 * 1024 * 1024;
const DIR: &str = "collections";

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Error {
    /// No such collection or item.
    NotFound(&'static str),
    Invalid(String),
    TooLarge(String),
    /// The phone's storage.
    Io(String),
}

impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Error::NotFound(what) => write!(f, "The {what} is not there"),
            Error::Invalid(e) | Error::TooLarge(e) | Error::Io(e) => f.write_str(e),
        }
    }
}

impl std::error::Error for Error {}

type Result<T> = std::result::Result<T, Error>;

fn invalid<T>(e: impl Into<String>) -> Result<T> {
    Err(Error::Invalid(e.into()))
}

/// A request of a collection, opened.
#[derive(Debug, Clone, PartialEq)]
pub struct OpenedItem {
    pub name: String,
    pub request: SavedRequest,
    /// Query parameters that are there but not sent.
    pub query_off: Vec<(String, String)>,
    /// The kind of auth added when it is sent.
    pub auth: Option<String>,
    /// The auth in force with its settings, "noauth" too; null when none is set anywhere.
    pub auth_set: Value,
    /// The item that sets it (this one or a folder); None: the collection does.
    pub auth_from: Option<String>,
    /// "fileFields", "fileBody": files the collection only names.
    pub notes: Vec<&'static str>,
    /// Variables without a value.
    pub missing: Vec<String>,
}

impl From<OpenedItem> for CollectionRequest {
    fn from(i: OpenedItem) -> Self {
        let r = i.request;
        CollectionRequest {
            method: r.method,
            url: r.url,
            headers: r.headers.into_iter().map(|h| CollectionHeader { name: h.name, value: h.value, disabled: h.disabled }).collect(),
            query_off: i.query_off.into_iter().map(|(name, value)| Header { name, value }).collect(),
            body: r.body,
            http1_only: r.http1_only,
            files: !i.notes.is_empty(),
        }
    }
}

impl From<CollectionRequest> for SavedRequest {
    fn from(r: CollectionRequest) -> Self {
        SavedRequest {
            method: r.method,
            url: r.url,
            headers: r.headers.into_iter().map(|h| SavedHeader { name: h.name, value: h.value, disabled: h.disabled }).collect(),
            body: r.body,
            http1_only: r.http1_only,
            query_off: Some(r.query_off.into_iter().map(|h| (h.name, h.value)).collect()),
        }
    }
}

/// A captured request on its way into a collection.
pub struct Captured {
    request: SavedRequest,
    truncated: bool,
}

#[derive(Default)]
struct State {
    dir: Option<PathBuf>,
    /// The files are read by whoever needs them first.
    loaded: bool,
    list: BTreeMap<String, CollectionInfo>,
}

pub struct Collections {
    state: Mutex<State>,
    /// The list as it was after the last change, for readers. Taken after `state`, never before.
    shown: Mutex<Option<Vec<CollectionInfo>>>,
    revision: AtomicU64,
}

impl Default for Collections {
    fn default() -> Self {
        Self::new()
    }
}

impl Collections {
    pub fn new() -> Self {
        Self { state: Mutex::new(State::default()), shown: Mutex::new(None), revision: AtomicU64::new(1) }
    }

    /// Grows with every change, so a client can tell that its copy is stale.
    pub fn revision(&self) -> u64 {
        self.revision.load(Ordering::SeqCst)
    }

    /// Where the collections are kept (at `core_init`); they are read at the first use.
    pub fn load(&self, data_dir: &Path) {
        let mut st = self.state.lock();
        *st = State { dir: Some(data_dir.join(DIR)), ..Default::default() };
        *self.shown.lock() = None;
        drop(st);
        self.revision.fetch_add(1, Ordering::SeqCst);
    }

    /// Reads the files, once. One that cannot be read stays on the disk and is left out.
    fn open(&self) -> parking_lot::MutexGuard<'_, State> {
        let mut st = self.state.lock();
        if st.loaded {
            return st;
        }
        st.loaded = true;
        let Some(dir) = st.dir.clone() else { return st };
        for e in std::fs::read_dir(&dir).into_iter().flatten().flatten() {
            let name = e.file_name().to_string_lossy().into_owned();
            // A write that was killed; nothing else writes now.
            if name.strip_suffix(".json.tmp").is_some_and(valid_id) {
                let _ = std::fs::remove_file(e.path());
                continue;
            }
            let Some(id) = name.strip_suffix(".json").filter(|id| valid_id(id)) else { continue };
            match read_doc(&e.path()).and_then(|doc| index(id, &doc)) {
                Ok(mut info) => {
                    let changed = e.metadata().ok().and_then(|m| m.modified().ok());
                    info.updated_ms = changed
                        .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
                        .map_or(0, |d| d.as_millis() as i64);
                    st.list.insert(id.to_string(), info);
                }
                Err(e) => log::warn!("collections: {name} cannot be read and is left out: {e}"),
            }
        }
        st
    }

    /// Every collection, by name. Does not wait for a change that is being written.
    pub fn list(&self) -> Vec<CollectionInfo> {
        if let Some(all) = self.shown.lock().clone() {
            return all;
        }
        let st = self.open();
        self.publish(&st)
    }

    /// Makes the list what `list` gives.
    fn publish(&self, st: &State) -> Vec<CollectionInfo> {
        let mut all: Vec<_> = st.list.values().cloned().collect();
        all.sort_by_cached_key(|c| (c.name.to_lowercase(), c.id.clone()));
        *self.shown.lock() = Some(all.clone());
        all
    }

    /// A new document in a file of its own.
    fn add(&self, doc: &Value) -> Result<CollectionInfo> {
        let mut st = self.open();
        if st.list.len() >= MAX_COLLECTIONS {
            return invalid(format!("There are {MAX_COLLECTIONS} collections already"));
        }
        let dir = st.dir.clone().ok_or_else(no_storage)?;
        std::fs::create_dir_all(&dir).map_err(io)?;
        // Not the name of a file that could not be read either.
        let id = loop {
            let id = format!("{:016x}", rand::thread_rng().gen::<u64>());
            if !file(&dir, &id).exists() {
                break id;
            }
        };
        let info = write_doc(&dir, &id, doc, MAX_SAVED)?;
        st.list.insert(id, info.clone());
        self.publish(&st);
        self.revision.fetch_add(1, Ordering::SeqCst);
        Ok(info)
    }

    fn view<T>(&self, id: &str, f: impl FnOnce(&Value) -> Result<T>) -> Result<T> {
        let doc = {
            let st = self.open();
            read_doc(&known(&st, id)?)?
        };
        f(&doc)
    }

    /// Changes a document and saves it; when `f` fails, or says it changed nothing, the file stays
    /// as it is.
    fn change<T>(&self, id: &str, f: impl FnOnce(&mut Value) -> Result<(T, bool)>) -> Result<T> {
        let mut st = self.open();
        let mut doc = read_doc(&known(&st, id)?)?;
        let (out, changed) = f(&mut doc)?;
        if changed {
            let dir = st.dir.clone().ok_or_else(no_storage)?;
            // No larger than what can be imported again; one that is already may still be renamed.
            let old = std::fs::metadata(file(&dir, id)).map_or(0, |m| m.len() as usize);
            let info = write_doc(&dir, id, &doc, MAX_DOC.max(old + 1024).min(MAX_SAVED))?;
            st.list.insert(id.to_string(), info);
            self.publish(&st);
            self.revision.fetch_add(1, Ordering::SeqCst);
        }
        Ok(out)
    }

    // ------------------------------------------------------------ collections

    pub fn create(&self, name: &str) -> Result<String> {
        let id = new_item_id();
        let doc = json!({ "info": { "_postman_id": id, "name": clean_name(name)?, "schema": SCHEMA }, "item": [] });
        Ok(self.add(&doc)?.id)
    }

    pub fn import(&self, json: &str) -> Result<CollectionInfo> {
        self.add(&parse_import(json)?)
    }

    /// The document as Postman reads it; without `values` its variables are there, but have none.
    pub fn export(&self, id: &str, values: bool) -> Result<String> {
        self.view(id, |doc| {
            let mut doc = doc.clone();
            strip_internal(&mut doc);
            if !values {
                // Not an empty one: that is a value, and would be sent.
                for v in doc["variable"].as_array_mut().into_iter().flatten().filter_map(Value::as_object_mut) {
                    v.remove("value");
                }
            }
            let pretty = serde_json::to_string_pretty(&doc).map_err(|e| Error::Io(e.to_string()))?;
            // Indented it may be too large to come back.
            Ok(if pretty.len() > MAX_DOC { doc.to_string() } else { pretty })
        })
    }

    pub fn rename(&self, id: &str, name: &str) -> Result<()> {
        let name = clean_name(name)?;
        self.change(id, |doc| {
            doc["info"]["name"] = json!(name);
            Ok(((), true))
        })
    }

    pub fn delete(&self, id: &str) -> Result<()> {
        let mut st = self.open();
        let file = known(&st, id)?;
        match std::fs::remove_file(file) {
            Err(e) if e.kind() != std::io::ErrorKind::NotFound => return Err(io(e)),
            _ => {}
        }
        st.list.remove(id);
        self.publish(&st);
        self.revision.fetch_add(1, Ordering::SeqCst);
        Ok(())
    }

    pub fn variables(&self, id: &str) -> Result<Vec<CollectionVariable>> {
        self.view(id, |doc| {
            let uses = proposals::uses(doc);
            Ok(list(&doc["variable"])
                .iter()
                .filter(|v| v.is_object())
                .map(|v| (variable_key(v), text(&v["value"]), v["disabled"] == true))
                .filter(|(key, ..)| !key.is_empty())
                .map(|(key, value, disabled)| CollectionVariable {
                    secret: is_secret(&key, &value),
                    uses: uses.get(&key).copied().unwrap_or(0),
                    was: Some(key.clone()),
                    key,
                    value,
                    disabled,
                })
                .collect())
        })
    }

    /// Puts these variables in the place of all; one that was there keeps its type and description,
    /// also under a new name, which the requests then have too.
    pub fn set_variables(&self, id: &str, variables: Vec<CollectionVariable>) -> Result<()> {
        if variables.len() > MAX_ITEMS {
            return invalid(format!("A collection has at most {MAX_ITEMS} variables"));
        }
        for v in &variables {
            valid_variable(&v.key)?;
        }
        self.change(id, |doc| {
            let there: HashSet<String> = list(&doc["variable"]).iter().filter(|v| v.is_object()).map(variable_key).collect();
            let kept: HashSet<&str> = variables.iter().map(|v| v.key.trim()).collect();
            // A name that another variable still has stays with that one.
            let names: BTreeMap<String, String> = variables
                .iter()
                .filter_map(|v| Some((v.was.as_deref()?.trim().to_string(), v.key.trim().to_string())))
                .filter(|(was, key)| was != key && there.contains(was) && (!kept.contains(was.as_str()) || variables.iter().any(|v| v.key.trim() == was && v.was.as_deref().is_some_and(|w| w.trim() != was))))
                .collect();
            let mut before: HashMap<String, Value> = HashMap::new();
            for v in list(&doc["variable"]).iter().filter(|v| v.is_object()) {
                before.entry(variable_key(v)).or_insert_with(|| v.clone());
            }
            let new = variables
                .into_iter()
                .map(|v| {
                    let key = v.key.trim();
                    let was = v.was.as_deref().map(str::trim).filter(|w| names.contains_key(*w)).unwrap_or(key);
                    let mut out = before.remove(was).unwrap_or_else(|| json!({ "value": "" }));
                    out["key"] = json!(key);
                    // One without a value reads as an empty one, and stays without.
                    if text(&out["value"]) != v.value {
                        out["value"] = json!(v.value);
                    }
                    if v.disabled {
                        out["disabled"] = json!(true);
                    } else if let Some(o) = out.as_object_mut() {
                        o.remove("disabled");
                    }
                    out
                })
                .collect();
            doc["variable"] = Value::Array(new);
            if !names.is_empty() {
                for key in ["variable", "item", "auth"] {
                    proposals::rename(&mut doc[key], &names);
                }
                if doc["auth"].is_null() {
                    doc.as_object_mut().map(|o| o.remove("auth"));
                }
            }
            Ok(((), true))
        })
    }

    // ------------------------------------------------------------ items

    pub fn add_folder(&self, id: &str, name: &str, parent: Option<&str>) -> Result<String> {
        let name = clean_name(name)?;
        self.change(id, |doc| {
            let at = match parent {
                Some(p) => folder(doc, p)?,
                None => Vec::new(),
            };
            Ok((push(doc, &at, json!({ "name": name, "item": [] })), true))
        })
    }

    /// Adds a request, without `parent` into the folder of its host. Returns its id.
    pub fn add_request(&self, id: &str, name: Option<&str>, parent: Option<&str>, request: SavedRequest) -> Result<String> {
        self.add_request_with(id, name, parent, request, None)
    }

    /// The same with an `auth` of its own (see [checked_auth]). An empty `parent` is the collection
    /// itself: there the request has no other auth than that of the collection.
    pub fn add_request_with(&self, id: &str, name: Option<&str>, parent: Option<&str>, request: SavedRequest, auth: Option<&Value>) -> Result<String> {
        let request = request.checked().map_err(Error::Invalid)?;
        let name = match name {
            Some(n) => clean_name(n)?,
            None => short(&default_name(&request.method, &request.url)),
        };
        self.change(id, |doc| {
            let at = match parent {
                Some("") => Vec::new(),
                Some(p) => folder(doc, p)?,
                None => host_folder(doc, &request_host(doc, &request.url)),
            };
            let mut inner = Value::Null;
            write_request(&mut inner, &request);
            if let Some(a) = auth {
                inner["auth"] = a.clone();
            }
            Ok((push(doc, &at, json!({ "name": name, "request": inner, "response": [] })), true))
        })
    }

    /// What of these requests can be variables of the collection.
    pub fn propose(&self, id: &str, flows: impl Iterator<Item = Captured>) -> Result<Vec<VariableProposal>> {
        self.view(id, |doc| Ok(proposals::propose(doc, flows)))
    }

    /// Adds captured requests, each into the folder of its host, one for each method, URL and body.
    /// What was picked becomes variables, also in the ones that are there already.
    pub fn add_flows(&self, id: &str, flows: impl Iterator<Item = Captured>, picks: &[VariableProposal]) -> Result<CollectionAdded> {
        for p in picks {
            valid_variable(&p.key)?;
        }
        self.change(id, |doc| {
            for (i, p) in picks.iter().enumerate() {
                let taken = !p.known && list(&doc["variable"]).iter().any(|v| variable_key(v) == p.key && text(&v["value"]) != p.value);
                if taken || picks[..i].iter().any(|q| q.key == p.key) {
                    return invalid(format!("There is another variable with the name \"{}\"", p.key));
                }
            }
            let picks = Picks(picks);
            let mut added = CollectionAdded { added: 0, same: 0, without_body: 0, variables: 0 };
            let mut changed = false;
            // The folder of a host, and what is in it already: where each request is.
            let mut hosts: HashMap<String, (Vec<usize>, HashMap<[u8; 16], Vec<usize>>)> = HashMap::new();
            let mut size = 0;
            for flow in flows {
                let Ok(request) = flow.request.checked() else { continue };
                let host = host_of(&request.url);
                let name = short(&default_name(&request.method, &request.url));
                let mut inner = Value::Null;
                write_request(&mut inner, &request);
                let (at, seen) = hosts.entry(host.clone()).or_insert_with_key(|host| {
                    let at = host_folder(doc, host);
                    let mut seen = HashMap::new();
                    fingerprints(doc, &at, &mut seen);
                    (at, seen)
                });
                // Compared as it reads back: without its Content-Encoding.
                let mut request = read_request(&inner).0;
                let as_sent = request.fingerprint();
                let put = picks.put(&mut request, &host);
                let as_kept = if put { request.fingerprint() } else { as_sent };
                if let Some(there) = seen.get(&as_sent).or_else(|| seen.get(&as_kept)).cloned() {
                    added.same += 1;
                    let kept = &mut item_at_mut(doc, &there)["request"];
                    let mut request = read_request(kept).0;
                    if picks.put(&mut request, &host) {
                        write_request(kept, &request);
                        changed = true;
                    }
                    continue;
                }
                if put {
                    write_request(&mut inner, &request);
                }
                // Before everything is in memory: the captured bodies may take hundreds of megabytes.
                size += inner.to_string().len();
                if size > MAX_DOC {
                    return Err(too_large());
                }
                push(doc, at, json!({ "name": name, "request": inner, "response": [] }));
                let mut place = at.clone();
                place.push(list(&item_at(doc, at)["item"]).len() - 1);
                seen.insert(as_sent, place.clone());
                seen.insert(as_kept, place);
                added.added += 1;
                added.without_body += u32::from(flow.truncated);
            }
            // Nothing was there to save: no variables of nothing.
            if added.added + added.same > 0 {
                added.variables = picks.save(doc);
            }
            let changed = changed || added.added > 0 || added.variables > 0;
            Ok((added, changed))
        })
    }

    pub fn item(&self, id: &str, item: &str) -> Result<OpenedItem> {
        self.view(id, |doc| {
            let at = locate(doc, item)?;
            let it = item_at(doc, &at);
            if is_folder(it) {
                return invalid("This is a folder, not a request");
            }
            let (request, found) = read_request(&it["request"]);
            let mut notes = Vec::new();
            if found.file_fields {
                notes.push("fileFields");
            }
            if found.file_body {
                notes.push("fileBody");
            }
            let mut vars = Variables::of(doc);
            // Too long with its variables: the error comes when it is sent.
            let _ = apply(doc, &at, None, request.clone().compose(), &mut vars);
            let (auth_set, auth_from) = auth_set(doc, &at);
            Ok(OpenedItem {
                name: display_name(it),
                request,
                query_off: query_off(request_url(it)),
                auth: auth_of(doc, &at).map(|(kind, _)| kind.to_string()).filter(|k| ["bearer", "basic", "apikey"].contains(&k.as_str())),
                auth_set,
                auth_from,
                notes,
                missing: vars.missing,
            })
        })
    }

    /// Renames an item, puts an edited request into it, or both.
    pub fn edit_item(&self, id: &str, item: &str, name: Option<&str>, request: Option<SavedRequest>) -> Result<()> {
        let name = name.map(clean_name).transpose()?;
        let request = request.map(SavedRequest::checked).transpose().map_err(Error::Invalid)?;
        self.change(id, |doc| {
            let at = locate(doc, item)?;
            let it = item_at_mut(doc, &at);
            if let Some(r) = &request {
                if is_folder(it) {
                    return invalid("This is a folder, not a request");
                }
                write_request(&mut it["request"], r);
            }
            if let Some(n) = &name {
                it["name"] = json!(n);
            }
            Ok(((), name.is_some() || request.is_some()))
        })
    }

    /// Deletes a request, or a folder with everything in it.
    pub fn delete_item(&self, id: &str, item: &str) -> Result<()> {
        self.change(id, |doc| {
            let at = locate(doc, item)?;
            let Some((last, parent)) = at.split_last() else { return Err(Error::NotFound("item")) };
            if let Some(items) = item_at_mut(doc, parent)["item"].as_array_mut() {
                items.remove(*last);
            }
            Ok(((), true))
        })
    }

    /// The request as it goes out: variables and auth of the collection (and of `item`) put in.
    pub fn resolve(&self, id: &str, item: Option<&str>, request: ComposeRequest) -> Result<ComposeRequest> {
        self.resolve_with(id, item, request, None)
    }

    /// The same with `auth` (see [checked_auth]) in place of the one the item has.
    pub fn resolve_with(&self, id: &str, item: Option<&str>, request: ComposeRequest, auth: Option<&Value>) -> Result<ComposeRequest> {
        self.view(id, |doc| {
            let at = match item {
                Some(i) => locate(doc, i)?,
                None => Vec::new(),
            };
            let mut vars = Variables::of(doc);
            let mut request = request;
            let login = take_login(&mut request.url);
            let mut out = apply(doc, &at, auth, request, &mut vars)?;
            if let Some(login) = login.filter(|_| crate::export::header(&out.headers, "authorization").is_none()) {
                let login = vars.put(&percent_decode(&login.replace('+', "%2B")), Escape::None)?;
                let colon = if login.contains(':') { "" } else { ":" };
                out.headers.push(Header { name: "Authorization".into(), value: format!("Basic {}", STANDARD.encode(login + colon)) });
            }
            if !vars.missing.is_empty() {
                return invalid(format!("No value for: {}", vars.missing.join(", ")));
            }
            // As Postman does with "localhost:3000/x".
            if !out.url.contains("://") && !split_url(&out.url).authority.is_empty() {
                out.url.insert_str(0, "http://");
            }
            let lower = out.url.get(..8).unwrap_or(&out.url).to_ascii_lowercase();
            match ["http://", "https://"].iter().find(|s| lower.starts_with(*s)) {
                Some(s) => out.url.replace_range(..s.len(), s),
                None => return invalid("The URL must start with http:// or https://"),
            }
            out.url = sendable(out.url);
            Ok(out)
        })
    }
}

/// The captured requests with these ids, read one by one; those that are not HTTP are left out.
pub fn captured(ids: &[i64]) -> impl Iterator<Item = Captured> + '_ {
    ids.iter().filter_map(|id| ENGINE.store.with_record(*id, from_flow).flatten())
}

/// The same, the oldest first: the latest value of a token is the one that works.
pub fn captured_in_order(ids: &[i64]) -> impl Iterator<Item = Captured> {
    let mut ids = ids.to_vec();
    ids.sort_unstable();
    ids.into_iter().filter_map(|id| ENGINE.store.with_record(id, from_flow).flatten())
}

fn from_flow(rec: &FlowRecord) -> Option<Captured> {
    let d = &rec.detail;
    let s = &d.summary;
    if s.method.is_empty() || s.method == "CONNECT" || s.protocol == "WebSocket" || !d.url.starts_with("http") {
        return None;
    }
    let truncated = rec.request_incomplete();
    let mut headers: Vec<SavedHeader> = Vec::with_capacity(d.request_headers.len());
    for h in &d.request_headers {
        // The encoding of a body that is not there.
        if truncated && h.name.eq_ignore_ascii_case("content-encoding") {
            continue;
        }
        // HTTP/2 may send each cookie in a header of its own; together they are one.
        if h.name.eq_ignore_ascii_case("cookie") {
            if let Some(first) = headers.iter_mut().find(|h| h.name.eq_ignore_ascii_case("cookie")) {
                first.value = format!("{}; {}", first.value, h.value);
                continue;
            }
        }
        headers.push(SavedHeader { name: h.name.clone(), value: h.value.clone(), disabled: false });
    }
    Some(Captured {
        request: SavedRequest {
            method: s.method.clone(),
            url: d.url.clone(),
            headers,
            body: if truncated { Vec::new() } else { rec.request_body.clone() },
            http1_only: false,
            query_off: None,
        },
        truncated,
    })
}

// ---------------------------------------------------------------- files

fn no_storage() -> Error {
    Error::Io("There is no storage yet".into())
}

fn io(e: std::io::Error) -> Error {
    Error::Io(format!("The storage of the phone: {e}"))
}

fn too_large() -> Error {
    Error::TooLarge("A collection takes at most 20 MB".into())
}

/// The ids this file makes, and nothing that could name another file.
fn valid_id(id: &str) -> bool {
    id.len() == 16 && id.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

fn file(dir: &Path, id: &str) -> PathBuf {
    dir.join(format!("{id}.json"))
}

fn known(st: &State, id: &str) -> Result<PathBuf> {
    match &st.dir {
        Some(dir) if valid_id(id) && st.list.contains_key(id) => Ok(file(dir, id)),
        _ => Err(Error::NotFound("collection")),
    }
}

fn read_doc(path: &Path) -> Result<Value> {
    if std::fs::metadata(path).map_err(io)?.len() > MAX_SAVED as u64 {
        return Err(too_large());
    }
    let json = std::fs::read_to_string(path).map_err(io)?;
    measure(&json)?;
    serde_json::from_str(&json).map_err(|e| Error::Io(format!("The collection cannot be read: {e}")))
}

/// Checks a document as reading it back would, then writes it whole to a new file that takes the
/// old one's place.
fn write_doc(dir: &Path, id: &str, doc: &Value, max: usize) -> Result<CollectionInfo> {
    let mut info = index(id, doc)?;
    let json = doc.to_string();
    if json.len() > max {
        return Err(too_large());
    }
    measure(&json)?;
    let path = file(dir, id);
    let tmp = path.with_extension("json.tmp");
    let written = std::fs::File::create(&tmp)
        .and_then(|mut f| f.write_all(json.as_bytes()).and_then(|()| f.sync_all()))
        .and_then(|()| std::fs::rename(&tmp, &path));
    if let Err(e) = written {
        let _ = std::fs::remove_file(&tmp);
        return Err(io(e));
    }
    info.updated_ms = now_ms();
    Ok(info)
}

/// Refuses JSON that would take too much memory once parsed, or nests too deep, by its brackets
/// and commas alone.
fn measure(json: &str) -> Result<()> {
    let (mut depth, mut cost, mut quoted, mut escaped) = (0usize, json.len(), false, false);
    for b in json.bytes() {
        if quoted {
            match b {
                _ if escaped => escaped = false,
                b'\\' => escaped = true,
                b'"' => quoted = false,
                _ => {}
            }
            continue;
        }
        match b {
            b'"' => quoted = true,
            b'{' | b'[' => {
                depth += 1;
                if depth > MAX_NESTING {
                    return invalid("The file is nested too deep");
                }
                // The first entry of an object allocates a node of eleven.
                cost += if b == b'{' { 640 } else { 96 };
            }
            b'}' | b']' => depth = depth.saturating_sub(1),
            b',' => cost += 96,
            _ => {}
        }
    }
    if cost > MAX_PARSED {
        return Err(Error::TooLarge("The collection has too many parts".into()));
    }
    Ok(())
}

// ---------------------------------------------------------------- the document

fn list(v: &Value) -> &[Value] {
    v.as_array().map_or(&[], Vec::as_slice)
}

fn is_folder(item: &Value) -> bool {
    item["item"].is_array()
}

/// UUIDs, as Postman gives its items.
fn new_item_id() -> String {
    let mut b: [u8; 16] = rand::random();
    b[6] = b[6] & 0x0f | 0x40;
    b[8] = b[8] & 0x3f | 0x80;
    let h: String = b.iter().map(|b| format!("{b:02x}")).collect();
    format!("{}-{}-{}-{}-{}", &h[..8], &h[8..12], &h[12..16], &h[16..20], &h[20..])
}

/// An id that goes into the path of a URL as it is.
fn valid_item_id(id: &str) -> bool {
    id.len() <= 100
        && id.bytes().any(|b| b.is_ascii_alphanumeric())
        && id.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.'))
}

fn short(name: &str) -> String {
    name.chars().filter(|c| !c.is_control()).take(MAX_NAME).collect()
}

fn clean_name(name: &str) -> Result<String> {
    let name = short(name.trim());
    if name.is_empty() {
        return invalid("A name is needed");
    }
    Ok(name)
}

/// The name of an item, or what stands for one it does not have.
fn display_name(item: &Value) -> String {
    match item["name"].as_str().map(str::trim) {
        Some(n) if !n.is_empty() => n.to_string(),
        _ if is_folder(item) => "Folder".into(),
        _ => {
            let (r, _) = read_request(&json!({ "method": item["request"]["method"], "url": request_url(item) }));
            short(&default_name(&r.method, &r.url))
        }
    }
}

/// The URL of an item; a request may be nothing but its URL.
fn request_url(item: &Value) -> &Value {
    if item["request"].is_string() { &item["request"] } else { &item["request"]["url"] }
}

/// What the lists show of a document; an error when its items are not ones we can work with.
fn index(id: &str, doc: &Value) -> Result<CollectionInfo> {
    fn walk<'a>(items: &'a [Value], parent: Option<&str>, depth: usize, ids: &mut HashSet<&'a str>, out: &mut Vec<CollectionNode>) -> Result<()> {
        for it in items {
            let id = it["id"].as_str().filter(|id| ids.insert(id));
            let Some(id) = id else { return invalid("An item has no id of its own") };
            if out.len() >= MAX_ITEMS {
                return invalid(format!("A collection has at most {MAX_ITEMS} folders and requests"));
            }
            let folder = is_folder(it);
            let (r, _) = if folder {
                Default::default()
            } else {
                read_request(&json!({ "method": it["request"]["method"], "url": request_url(it) }))
            };
            out.push(CollectionNode {
                id: id.to_string(),
                parent: parent.map(str::to_string),
                name: display_name(it),
                folder,
                method: r.method,
                url: r.url,
            });
            if folder {
                if depth >= MAX_DEPTH {
                    return invalid(format!("Folders go at most {MAX_DEPTH} levels deep"));
                }
                walk(list(&it["item"]), Some(id), depth + 1, ids, out)?;
            }
        }
        Ok(())
    }
    let (Some(name), Some(items)) = (doc["info"]["name"].as_str(), doc["item"].as_array()) else {
        return invalid("This is not a collection");
    };
    let mut nodes = Vec::new();
    walk(items, None, 0, &mut HashSet::new(), &mut nodes)?;
    let count = nodes.iter().filter(|n| !n.folder).count() as u32;
    Ok(CollectionInfo { id: id.into(), name: name.into(), count, updated_ms: 0, nodes })
}

/// Where an item is: its place in the list of every folder on the way.
fn locate(doc: &Value, id: &str) -> Result<Vec<usize>> {
    fn walk(items: &[Value], id: &str, at: &mut Vec<usize>) -> bool {
        items.iter().enumerate().any(|(i, it)| {
            at.push(i);
            let here = it["id"] == id || walk(list(&it["item"]), id, at);
            if !here {
                at.pop();
            }
            here
        })
    }
    let mut at = Vec::new();
    walk(list(&doc["item"]), id, &mut at).then_some(at).ok_or(Error::NotFound("item"))
}

fn folder(doc: &Value, id: &str) -> Result<Vec<usize>> {
    let at = locate(doc, id)?;
    if !is_folder(item_at(doc, &at)) {
        return invalid("This is a request, not a folder");
    }
    Ok(at)
}

fn item_at<'a>(doc: &'a Value, at: &[usize]) -> &'a Value {
    at.iter().fold(doc, |v, i| &v["item"][*i])
}

fn item_at_mut<'a>(doc: &'a mut Value, at: &[usize]) -> &'a mut Value {
    at.iter().fold(doc, |v, i| &mut v["item"][*i])
}

/// Puts an item at the end of a folder (of the collection for an empty `at`) and returns its id.
fn push(doc: &mut Value, at: &[usize], mut item: Value) -> String {
    let id = new_item_id();
    item["id"] = json!(id);
    if let Some(items) = item_at_mut(doc, at)["item"].as_array_mut() {
        items.push(item);
    }
    id
}

/// The folder of a host among the outermost ones, made when it is not there.
fn host_folder(doc: &mut Value, host: &str) -> Vec<usize> {
    let name = if host.is_empty() { "Requests" } else { host };
    let items = list(&doc["item"]);
    let there = items.iter().position(|it| is_folder(it) && it["name"].as_str().is_some_and(|n| n.trim().eq_ignore_ascii_case(name)));
    let at = there.unwrap_or(items.len());
    if there.is_none() {
        push(doc, &[], json!({ "name": name, "item": [] }));
    }
    vec![at]
}

/// The host a request goes to, also when it is in a variable; one without a value stays `{{name}}`.
fn request_host(doc: &Value, url: &str) -> String {
    let mut vars = Variables::of(doc);
    match vars.put(url, Escape::None) {
        Ok(u) if vars.missing.is_empty() || !split_url(&u).authority.contains("{{") => host_of(&u),
        _ => host_of(url),
    }
}

/// The requests in the folder at `at` and in its folders: as they are kept, and as they go out
/// with the variables of the collection.
fn fingerprints(doc: &Value, at: &[usize], out: &mut HashMap<[u8; 16], Vec<usize>>) {
    for (i, it) in list(&item_at(doc, at)["item"]).iter().enumerate() {
        let mut at = at.to_vec();
        at.push(i);
        if is_folder(it) {
            fingerprints(doc, &at, out);
            continue;
        }
        let request = read_request(&it["request"]).0;
        if let Some(filled) = proposals::filled(doc, &request) {
            out.entry(filled.fingerprint()).or_insert_with(|| at.clone());
        }
        out.entry(request.fingerprint()).or_insert(at);
    }
}

/// The name of a variable, as it can stand between the braces.
fn valid_variable(key: &str) -> Result<()> {
    if key.trim().is_empty() || key.contains(['{', '}']) || key.chars().any(char::is_control) {
        return invalid(format!("Not a name of a variable: \"{}\"", key.escape_debug()));
    }
    Ok(())
}

/// Removes what only HttpSapsan reads, wherever it is.
fn strip_internal(v: &mut Value) {
    match v {
        Value::Object(o) => {
            o.remove(INTERNAL);
            o.values_mut().for_each(strip_internal);
        }
        Value::Array(a) => a.iter_mut().for_each(strip_internal),
        _ => {}
    }
}

// ---------------------------------------------------------------- import

/// A Postman collection of format v2.1 or v2.0, also as Postman's API wraps it, as we keep it.
fn parse_import(json: &str) -> Result<Value> {
    if json.len() > MAX_DOC {
        return Err(Error::TooLarge("The file is larger than 20 MB".into()));
    }
    let json = json.trim_start_matches('\u{feff}');
    measure(json)?;
    let mut doc: Value = serde_json::from_str(json).map_err(|e| Error::Invalid(format!("The file is not JSON: {e}")))?;
    if doc["info"].is_null() && doc["collection"].is_object() {
        doc = doc["collection"].take();
    }
    let schema = doc["info"]["schema"].as_str().unwrap_or("");
    let old = schema.contains("/collection/v2.0.");
    if !old && !schema.contains("/collection/v2.1.") {
        return invalid(if doc["requests"].is_array() || schema.contains("/collection/v1") {
            "This collection has the old format v1: export it from Postman as v2.1"
        } else if doc["values"].is_array() {
            "This is a Postman environment, not a collection"
        } else {
            "This is not a Postman collection of format v2.1 or v2.0"
        });
    }
    if !doc["item"].is_array() {
        return invalid("The collection has no list of items");
    }
    // Not from us: it could show one body and send another.
    strip_internal(&mut doc);
    let mut ids = HashSet::new();
    let mut count = 0;
    prepare(&mut doc, 0, old, &mut ids, &mut count)?;
    if old {
        doc.as_object_mut().into_iter().for_each(convert_auth);
    }
    doc["info"]["schema"] = json!(SCHEMA);
    let name = doc["info"]["name"].as_str().map(|n| short(n.trim())).filter(|n| !n.is_empty());
    doc["info"]["name"] = json!(name.unwrap_or_else(|| "Imported collection".into()));
    Ok(doc)
}

/// Gives every item in `of` an id of its own; from v2.0 also the auth of v2.1.
fn prepare(of: &mut Value, depth: usize, old: bool, ids: &mut HashSet<String>, count: &mut usize) -> Result<()> {
    for it in of["item"].as_array_mut().into_iter().flatten() {
        let Some(o) = it.as_object_mut() else { return invalid("The collection is broken: an item is not an object") };
        *count += 1;
        if *count > MAX_ITEMS {
            return invalid(format!("A collection has at most {MAX_ITEMS} folders and requests"));
        }
        match o.get("id").and_then(Value::as_str) {
            Some(id) if valid_item_id(id) && ids.insert(id.to_string()) => {}
            _ => {
                let id = new_item_id();
                ids.insert(id.clone());
                o.insert("id".into(), json!(id));
            }
        }
        let folder = match o.get("item") {
            None | Some(Value::Null) => false,
            Some(Value::Array(_)) => true,
            Some(_) => return invalid("The collection is broken: the items of a folder are not a list"),
        };
        if old {
            convert_auth(o);
            o.get_mut("request").and_then(Value::as_object_mut).into_iter().for_each(convert_auth);
            for r in o.get_mut("response").and_then(Value::as_array_mut).into_iter().flatten() {
                r.get_mut("originalRequest").and_then(Value::as_object_mut).into_iter().for_each(convert_auth);
            }
        }
        if folder {
            if depth >= MAX_DEPTH {
                return invalid(format!("Folders go at most {MAX_DEPTH} levels deep"));
            }
            prepare(it, depth + 1, old, ids, count)?;
        }
    }
    Ok(())
}

fn convert_auth(o: &mut Map<String, Value>) {
    if let Some(a) = o.get_mut("auth") {
        auth_to_v21(a);
    }
}

/// `{"token": "x"}` of v2.0 as the `[{"key": "token", "value": "x"}]` of v2.1.
fn auth_to_v21(auth: &mut Value) {
    for (_, v) in auth.as_object_mut().into_iter().flatten().filter(|(k, _)| *k != "type") {
        if let Value::Object(o) = v {
            *v = o
                .iter()
                .map(|(k, v)| {
                    let kind = if v.is_boolean() { "boolean" } else if v.is_string() { "string" } else { "any" };
                    json!({ "key": k, "value": v, "type": kind })
                })
                .collect();
        }
    }
}

// ---------------------------------------------------------------- sending

/// Old documents name a variable by its id.
fn variable_key(v: &Value) -> String {
    let key = if v["key"].is_null() { &v["id"] } else { &v["key"] };
    text(key).trim().to_string()
}

#[derive(Clone, Copy, PartialEq)]
enum Escape {
    None,
    /// In a form body a value must not end its field.
    Form,
}

struct Variables {
    /// None: there, but without a value, as an export without the values leaves them.
    values: HashMap<String, Option<String>>,
    missing: Vec<String>,
    replaced: usize,
    size: usize,
}

impl Variables {
    fn of(doc: &Value) -> Self {
        let values = list(&doc["variable"])
            .iter()
            .filter(|v| v.is_object() && v["disabled"] != true)
            // The last of a name counts, as in Postman.
            .map(|v| (variable_key(v), (!v["value"].is_null()).then(|| text(&v["value"]))))
            .collect();
        Self { values, missing: Vec::new(), replaced: 0, size: 0 }
    }

    fn miss(&mut self, name: &str) {
        if !self.missing.iter().any(|m| m == name) {
            self.missing.push(name.to_string());
        }
    }

    /// `s` with every `{{name}}` replaced; one without a value stays and is noted in `missing`.
    fn put(&mut self, s: &str, escape: Escape) -> Result<String> {
        if !s.contains("{{") {
            return Ok(s.to_string());
        }
        let mut out = String::with_capacity(s.len());
        self.expand(s, escape, 0, &mut out)?;
        Ok(out)
    }

    fn grow(&mut self, by: usize) -> Result<()> {
        self.size += by;
        if self.size > MAX_RESOLVED || self.replaced > MAX_REPLACED {
            return invalid("The request gets too long with its variables");
        }
        Ok(())
    }

    fn expand(&mut self, s: &str, escape: Escape, depth: usize, out: &mut String) -> Result<()> {
        let mut rest = s;
        while let Some(i) = rest.find("{{") {
            self.grow(i)?;
            out.push_str(&rest[..i]);
            rest = &rest[i..];
            // No name has a brace in it: of many in a row only the last two can begin one.
            let braces = rest.bytes().take_while(|b| *b == b'{').count();
            let named = variable_at(&rest[braces - 2..]);
            let plain = if named.is_some() { braces - 2 } else { braces };
            self.grow(plain)?;
            out.push_str(&rest[..plain]);
            rest = &rest[plain..];
            let Some((name, len)) = named else { continue };
            self.replaced += 1;
            let value = match name {
                "$guid" => Some(new_item_id()),
                "$timestamp" => Some((now_ms() / 1000).to_string()),
                "$randomInt" => Some(rand::thread_rng().gen_range(0..=1000).to_string()),
                // Deeper than this a variable most likely holds itself.
                _ if depth > MAX_NESTED => None,
                _ => self.values.get(name).cloned().flatten(),
            };
            match value {
                Some(v) if escape == Escape::Form => {
                    let mut plain = String::new();
                    self.expand(&v, Escape::None, depth + 1, &mut plain)?;
                    self.grow(plain.len())?;
                    escape_into(&plain, |b| b.is_ascii_alphanumeric() || b"-._*".contains(&b), out);
                }
                Some(v) => self.expand(&v, escape, depth + 1, out)?,
                None => {
                    self.miss(name);
                    out.push_str(&rest[..len]);
                }
            }
            rest = &rest[len..];
        }
        self.grow(rest.len())?;
        out.push_str(rest);
        Ok(())
    }
}

fn escape_into(s: &str, keep: impl Fn(u8) -> bool, out: &mut String) {
    for b in s.bytes() {
        if keep(b) {
            out.push(b as char);
        } else {
            out.push_str(&format!("%{b:02X}"));
        }
    }
}

/// The auth in force at `at`: of the item, else of the nearest folder, else of the collection.
/// "noauth" is one too: it ends the search. With it the id of what sets it, if not the collection.
fn auth_at<'a>(doc: &'a Value, at: &[usize]) -> Option<(&'a Value, Option<&'a str>)> {
    let own = |v: &'a Value| Some(&v["auth"]).filter(|a| a["type"].is_string());
    let mut found = own(doc).map(|a| (a, None));
    let mut v = doc;
    for i in at {
        v = &v["item"][*i];
        found = own(if is_folder(v) { v } else { &v["request"] }).map(|a| (a, v["id"].as_str())).or(found);
    }
    found
}

/// The type of an auth and its settings, unless it is "noauth".
fn auth_kind(auth: &Value) -> Option<(&str, &Value)> {
    auth["type"].as_str().filter(|kind| *kind != "noauth").map(|kind| (kind, &auth[kind]))
}

fn auth_of<'a>(doc: &'a Value, at: &[usize]) -> Option<(&'a str, &'a Value)> {
    auth_at(doc, at).and_then(|(a, _)| auth_kind(a))
}

/// [auth_at] for a request that is to keep it elsewhere: only its type and the settings of that.
fn auth_set(doc: &Value, at: &[usize]) -> (Value, Option<String>) {
    match auth_at(doc, at) {
        Some((a, from)) => (checked_auth(a).unwrap_or(Value::Null), from.map(str::to_string)),
        None => (Value::Null, None),
    }
}

/// An auth from outside as a collection has it: `{"type": "bearer", "bearer": [{"key", "value"}]}`,
/// for "noauth" only the type.
pub fn checked_auth(auth: &Value) -> Result<Value> {
    let Some(kind) = auth["type"].as_str().filter(|k| !k.is_empty() && *k != "type" && valid_auth_kind(k)) else {
        return invalid("The authorization is not valid");
    };
    let mut out = json!({ "type": kind });
    match &auth[kind] {
        Value::Null => {}
        v @ (Value::Array(_) | Value::Object(_)) => {
            out[kind] = v.clone();
            auth_to_v21(&mut out);
        }
        _ => return invalid("The authorization is not valid"),
    }
    Ok(out)
}

fn valid_auth_kind(kind: &str) -> bool {
    kind.len() <= 40 && kind.bytes().all(|b| b.is_ascii_alphanumeric())
}

/// A setting of an auth, in the form of v2.1 or of v2.0.
fn setting(auth: &Value, key: &str) -> String {
    match auth {
        Value::Array(a) => a.iter().find(|p| p["key"] == key).map(|p| text(&p["value"])).unwrap_or_default(),
        v => text(&v[key]),
    }
}

/// Text that variables may be in: not bytes that happen to be valid UTF-8.
fn body_text(body: &[u8]) -> Option<&str> {
    std::str::from_utf8(body).ok().filter(|s| !s.bytes().any(|b| b < 0x20 && !matches!(b, b'\t' | b'\n' | b'\r')))
}

/// Puts variables and auth into a request (`auth`, else the one in force at `at`); names without a
/// value are left in `vars.missing`.
fn apply(doc: &Value, at: &[usize], auth: Option<&Value>, mut req: ComposeRequest, vars: &mut Variables) -> Result<ComposeRequest> {
    req.url = vars.put(req.url.trim(), Escape::None)?;
    if !at.is_empty() {
        req.url = put_path_variables(&req.url, &item_at(doc, at)["request"]["url"]["variable"], vars)?;
    }
    for h in &mut req.headers {
        h.name = vars.put(&h.name, Escape::None)?;
        h.value = vars.put(&h.value, Escape::None)?;
    }
    if let Some(s) = body_text(&req.body).filter(|s| s.contains("{{")) {
        let ct = crate::export::header(&req.headers, "content-type").unwrap_or("").to_ascii_lowercase();
        let escape = if ct.contains("x-www-form-urlencoded") { Escape::Form } else { Escape::None };
        req.body = vars.put(s, escape)?.into_bytes();
    }

    let Some((kind, auth)) = auth.map_or_else(|| auth_of(doc, at), auth_kind) else { return Ok(req) };
    let has = |req: &ComposeRequest, name: &str| crate::export::header(&req.headers, name).is_some();
    let mut get = |key: &str| vars.put(&setting(auth, key), Escape::None);
    match kind {
        "bearer" if !has(&req, "authorization") => {
            let token = get("token")?;
            if !token.is_empty() {
                req.headers.push(Header { name: "Authorization".into(), value: format!("Bearer {token}") });
            }
        }
        "basic" if !has(&req, "authorization") => {
            let pair = format!("{}:{}", get("username")?, get("password")?);
            if pair != ":" {
                req.headers.push(Header { name: "Authorization".into(), value: format!("Basic {}", STANDARD.encode(pair)) });
            }
        }
        "apikey" => {
            let name = get("key")?.trim().to_string();
            if name.is_empty() {
                return Ok(req);
            }
            if get("in")? == "query" {
                let mut escaped = String::new();
                let keep = |b: u8| b.is_ascii_alphanumeric() || b"-._~".contains(&b);
                escape_into(&name, keep, &mut escaped);
                let query = split_url(&req.url).query.unwrap_or("");
                if !query.split('&').any(|p| p.split('=').next() == Some(&escaped)) {
                    let value = get("value")?;
                    let (url, hash) = req.url.split_once('#').map_or((req.url.as_str(), None), |(u, h)| (u, Some(h)));
                    let mark = match url.split_once('?') {
                        None => "?",
                        Some((_, q)) if q.is_empty() || q.ends_with('&') => "",
                        Some(_) => "&",
                    };
                    let mut out = format!("{url}{mark}{escaped}=");
                    escape_into(&value, keep, &mut out);
                    if let Some(h) = hash {
                        out.push('#');
                        out.push_str(h);
                    }
                    req.url = out;
                }
            } else if !has(&req, &name) {
                let value = get("value")?;
                req.headers.push(Header { name, value });
            }
        }
        _ => {}
    }
    Ok(req)
}

/// `/users/:id`: whole segments of the path named in the request's own list. One without a value
/// is missing; a name that is not in the list is no variable.
fn put_path_variables(url: &str, variables: &Value, vars: &mut Variables) -> Result<String> {
    let path = split_url(url).path;
    if list(variables).is_empty() || !path.contains("/:") {
        return Ok(url.to_string());
    }
    let values: HashMap<String, String> =
        list(variables).iter().filter(|v| v.is_object() && v["disabled"] != true).map(|v| (variable_key(v), text(&v["value"]))).collect();
    let mut out = Vec::new();
    for segment in path.split('/') {
        let Some((name, value)) = segment.strip_prefix(':').and_then(|n| values.get_key_value(n)) else {
            out.push(segment.to_string());
            continue;
        };
        if value.is_empty() {
            vars.miss(&format!(":{name}"));
            out.push(segment.to_string());
            continue;
        }
        let value = vars.put(value, Escape::None)?;
        vars.grow(value.len())?;
        out.push(value.replace('?', "%3F").replace('#', "%23"));
    }
    let start = path.as_ptr() as usize - url.as_ptr() as usize;
    Ok(format!("{}{}{}", &url[..start], out.join("/"), &url[start + path.len()..]))
}

/// Takes the name and password out of `https://name:password@host/`: they go into a header. Before
/// the variables are put in, whose values may have any character.
fn take_login(url: &mut String) -> Option<String> {
    let authority = split_url(url).authority;
    let (login, _) = authority.rsplit_once('@')?;
    let (login, start) = (login.to_string(), authority.as_ptr() as usize - url.as_ptr() as usize);
    url.replace_range(start..start + login.len() + 1, "");
    Some(login)
}

/// Collections have spaces and letters of any language in their URLs; those are escaped. Else one
/// that can be sent as it is stays so.
fn sendable(url: String) -> String {
    let from = url.find("://").map_or(0, |i| i + 3);
    let start = url[from..].find(['/', '?', '#']).map_or(url.len(), |i| from + i);
    let escaped = |keep: fn(u8) -> bool| {
        let mut out = url[..start].to_string();
        escape_into(&url[start..], keep, &mut out);
        out
    };
    // http::Uri takes letters outside ASCII, which servers refuse.
    let out = escaped(|b| b.is_ascii());
    if out.parse::<http::Uri>().is_ok() {
        return out;
    }
    escaped(|b| b.is_ascii_graphic() && !b"\"<>\\^`{|}".contains(&b))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::atomic::AtomicUsize;

    static DIRS: AtomicUsize = AtomicUsize::new(0);

    /// Gone with the test.
    struct Dir(PathBuf);

    impl std::ops::Deref for Dir {
        type Target = Path;
        fn deref(&self) -> &Path {
            &self.0
        }
    }

    impl Drop for Dir {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.0);
        }
    }

    fn fresh() -> (Collections, Dir) {
        let n = DIRS.fetch_add(1, Ordering::SeqCst);
        let dir = std::env::temp_dir().join(format!("netsieve-collections-{}-{n}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let c = Collections::new();
        c.load(&dir);
        (c, Dir(dir))
    }

    fn doc(item: Value) -> Value {
        json!({ "info": { "name": "Shop", "schema": SCHEMA }, "item": item })
    }

    fn get(url: &str) -> ComposeRequest {
        ComposeRequest { method: "GET".into(), url: url.into(), ..Default::default() }
    }

    fn header<'a>(r: &'a ComposeRequest, name: &str) -> Option<&'a str> {
        crate::export::header(&r.headers, name)
    }

    fn flow(method: &str, url: &str, content_type: &str, body: &[u8]) -> FlowRecord {
        let mut rec = FlowRecord::default();
        rec.detail.summary.method = method.into();
        rec.detail.summary.protocol = "HTTP/2".into();
        rec.detail.url = url.into();
        rec.detail.request_headers = vec![Header { name: ":authority".into(), value: "x".into() }];
        if !content_type.is_empty() {
            rec.detail.request_headers.push(Header { name: "content-type".into(), value: content_type.into() });
        }
        rec.request_body = body.to_vec();
        rec
    }

    #[test]
    fn a_document_keeps_what_we_do_not_know() {
        let (c, dir) = fresh();
        let mut original = doc(json!([
            { "id": "f1", "name": "Users", "description": "about", "x-odd": [1, { "a": null }], "event": [{ "listen": "prerequest", "script": { "exec": ["a()"] } }],
              "item": [
                { "id": "r1", "name": "One", "event": [{ "listen": "test", "script": { "exec": ["pm.test()"], "type": "text/javascript" } }],
                  "request": { "method": "GET", "auth": { "type": "oauth2", "oauth2": [{ "key": "accessToken", "value": "t" }] }, "header": [], "url": { "raw": "https://a.example/1", "variable": [] } },
                  "response": [{ "name": "200", "code": 200, "body": "{}", "originalRequest": {} }], "protocolProfileBehavior": { "followRedirects": false } },
              ] },
        ]));
        original["variable"] = json!([{ "key": "base", "value": "https://a.example", "type": "string", "description": "d" }]);
        original["auth"] = json!({ "type": "bearer", "bearer": [{ "key": "token", "value": "{{t}}", "type": "string" }] });
        original["info"]["_postman_id"] = json!("abc");
        original["info"]["description"] = json!("Мої запити");
        let info = c.import(&serde_json::to_string_pretty(&original).unwrap()).unwrap();
        assert_eq!((info.name.as_str(), info.count, info.nodes.len()), ("Shop", 1, 2));
        assert_eq!((info.nodes[1].parent.as_deref(), info.nodes[1].url.as_str()), (Some("f1"), "https://a.example/1"));
        let back: Value = serde_json::from_str(&c.export(&info.id, true).unwrap()).unwrap();
        assert_eq!(back, original);

        // An edit touches the request only, and all of it is there after a restart.
        let mut r = c.item(&info.id, "r1").unwrap();
        assert_eq!((r.auth.as_deref(), r.name.as_str()), (None, "One"), "a kind we do not add");
        r.request.url = "https://a.example/2".into();
        c.edit_item(&info.id, "r1", Some("Two"), Some(r.request)).unwrap();
        let again = Collections::new();
        again.load(&dir);
        assert_eq!(again.list()[0].nodes, c.list()[0].nodes);
        assert!(again.list()[0].updated_ms > 0);
        let mut back: Value = serde_json::from_str(&again.export(&info.id, true).unwrap()).unwrap();
        let item = &mut back["item"][0]["item"][0];
        assert_eq!((&item["name"], &item["request"]["url"]["raw"]), (&json!("Two"), &json!("https://a.example/2")));
        item["name"] = json!("One");
        item["request"]["url"] = original["item"][0]["item"][0]["request"]["url"].clone();
        assert_eq!(back, original);
    }

    #[test]
    fn a_v20_document_becomes_v21() {
        let (c, _dir) = fresh();
        let old = json!({ "collection": {
            "info": { "name": "Old", "schema": "https://schema.getpostman.com/json/collection/v2.0.0/collection.json" },
            "auth": { "type": "bearer", "bearer": { "token": "T" } },
            "item": [
                { "name": "in", "auth": { "type": "basic", "basic": { "username": "u", "password": "p", "showPassword": false } },
                  "item": [{ "name": "a", "request": { "method": "GET", "url": "https://a.example/a", "header": "X: 1" } }] },
                { "name": "b", "request": "https://b.example/b" },
                { "id": 7, "name": "c", "request": { "url": "https://c", "auth": { "type": "apikey", "apikey": { "key": "k", "value": "v", "in": "query" } } } },
            ],
        }});
        let info = c.import(&format!("\u{feff}{old}")).unwrap();
        assert_eq!((info.name.as_str(), info.count), ("Old", 3));
        let out: Value = serde_json::from_str(&c.export(&info.id, true).unwrap()).unwrap();
        assert_eq!(out["info"]["schema"], SCHEMA);
        assert_eq!(out["auth"], json!({ "type": "bearer", "bearer": [{ "key": "token", "value": "T", "type": "string" }] }));
        assert_eq!(out["item"][0]["auth"]["basic"].as_array().unwrap().len(), 3);
        let id = |n: &str| info.nodes.iter().find(|x| x.name == n).unwrap().id.clone();
        assert!(info.nodes.iter().all(|n| valid_item_id(&n.id)));
        let send = |n: &str, url: &str| c.resolve(&info.id, Some(&id(n)), get(url)).unwrap();
        assert_eq!(header(&send("a", "https://a"), "authorization"), Some("Basic dTpw"));
        assert_eq!(header(&send("b", "https://b"), "authorization"), Some("Bearer T"));
        assert_eq!(send("c", "https://c").url, "https://c?k=v");
        assert_eq!(c.item(&info.id, &id("b")).unwrap().request.url, "https://b.example/b");
        // A request that was only a URL can be edited too.
        c.edit_item(&info.id, &id("b"), None, Some(get("https://b.example/2").into())).unwrap();
        assert_eq!(c.item(&info.id, &id("b")).unwrap().request.url, "https://b.example/2");
    }

    #[test]
    fn flows_go_into_the_folder_of_their_host_once() {
        let (c, _dir) = fresh();
        let id = c.create("Captured").unwrap();
        let json = "application/json";
        let mut cut = flow("PUT", "https://api.example.com/v1/big", json, b"{\"par");
        cut.detail.request_body_truncated = true;
        cut.detail.request_headers.push(Header { name: "content-encoding".into(), value: "br".into() });
        let mut socket = flow("GET", "https://api.example.com/ws", "", b"");
        socket.detail.summary.protocol = "WebSocket".into();
        let part = |b: &str| (format!("multipart/form-data; boundary={b}"), format!("--{b}\r\nContent-Disposition: form-data; name=\"f\"; filename=\"x\"\r\n\r\n\r\n--{b}--\r\n"));
        let ((ct1, b1), (ct2, b2)) = (part("one"), part("two"));
        let flows = [
            flow("GET", "https://api.example.com/v1/users?page=1", "", b""),
            flow("GET", "https://api.example.com/v1/users?page=2", "", b""),
            flow("GET", "https://api.example.com/v1/users?page=1", "", b""),
            flow("POST", "https://API.example.com:8443/v1/users", json, b"{\"a\":1}"),
            flow("POST", "https://API.example.com:8443/v1/users", json, b"{\"a\":2}"),
            cut,
            flow("POST", "http://other.example/up", &ct1, b1.as_bytes()),
            flow("POST", "http://other.example/up", &ct2, b2.as_bytes()),
            flow("POST", "http://other.example/bin", "application/x-protobuf", b"\x08\xff"),
            socket,
            flow("", "", "", b""),
        ];
        let add = || c.add_flows(&id, flows.iter().filter_map(from_flow), &[]).unwrap();
        assert_eq!(add(), CollectionAdded { added: 7, same: 2, without_body: 1, variables: 0 });
        let nodes = c.list()[0].nodes.clone();
        let tree: Vec<(Option<&str>, &str)> =
            nodes.iter().map(|n| (n.parent.as_ref().map(|p| nodes.iter().find(|x| x.id == *p).unwrap().name.as_str()), n.name.as_str())).collect();
        let (api, other) = (Some("api.example.com"), Some("other.example"));
        assert_eq!(
            tree,
            [
                (None, "api.example.com"), (api, "GET /v1/users"), (api, "GET /v1/users"), (api, "POST /v1/users"), (api, "POST /v1/users"),
                (api, "PUT /v1/big"), (None, "other.example"), (other, "POST /up"), (other, "POST /bin"),
            ]
        );
        // All of them are there already: nothing changes.
        let revision = c.revision();
        assert_eq!(add(), CollectionAdded { added: 0, same: 9, without_body: 0, variables: 0 });
        assert_eq!(c.revision(), revision);
        // The binary body is there to send, but not in the export.
        let bin = &nodes.last().unwrap().id;
        assert_eq!(c.item(&id, bin).unwrap().request.body, b"\x08\xff");
        assert_eq!(c.resolve(&id, Some(bin), c.item(&id, bin).unwrap().request.compose()).unwrap().body, b"\x08\xff");
        let out = c.export(&id, true).unwrap();
        assert!(!out.contains(INTERNAL) && !out.contains("content-encoding") && !out.contains(":authority"));
        let copy = c.import(&out).unwrap();
        assert_eq!(c.item(&copy.id, bin).unwrap().notes, ["fileBody"]);
        // An edited one is another request: the captured one comes back.
        let first = &nodes[1].id;
        c.edit_item(&id, first, None, Some(get("https://api.example.com/v2").into())).unwrap();
        assert_eq!(add().added, 1);
    }

    #[test]
    fn what_repeats_is_offered_as_a_variable() {
        let (c, _dir) = fresh();
        let id = c.create("Shop").unwrap();
        let token = |n: u32| ["Bearer ey", "JhbGciOi", &n.to_string()].concat();
        let device = "5c0e7d1a-3b77-4c1e";
        let make = |path: &str, headers: &[(&str, &str)]| {
            let mut f = flow("GET", &format!("https://api.shop.example{path}"), "", b"");
            f.detail.request_headers.extend(headers.iter().map(|(n, v)| Header { name: (*n).into(), value: (*v).into() }));
            f
        };
        let flows = |n: u32, more: &[(&str, &str)]| {
            let (old, new) = (token(n), token(n + 1));
            let mut first = vec![("Authorization", old.as_str()), ("X-Device-Id", device), ("X-App-Version", "4.2.1"), ("X-Request-Id", "aaaa1111"), ("Accept", "*/*"), ("Host", "api.shop.example")];
            first.extend(more);
            let second = [("authorization", new.as_str()), ("X-Device-Id", device), ("X-App-Version", "4.2.1"), ("X-Request-Id", "bbbb2222"), ("X-Timestamp", "1700000000")];
            [make("/v2/cart?store_id=1024&page=1&ts=17", &first), make(&format!("/v2/orders?client={device}&store_id=1024&email=a@b.example&page=1"), &second), make("/v2/flags", &[])]
        };
        let propose = |flows: &[FlowRecord]| c.propose(&id, flows.iter().filter_map(from_flow)).unwrap();
        let add = |flows: &[FlowRecord], picks: &[VariableProposal]| c.add_flows(&id, flows.iter().filter_map(from_flow), picks).unwrap();
        let brief = |p: &[VariableProposal]| p.iter().map(|p| (p.key.clone(), p.value.clone(), p.ticked, p.requests, p.known, p.update)).collect::<Vec<_>>();
        let row = |k: &str, v: &str, ticked, n, known, update| (k.to_string(), v.to_string(), ticked, n, known, update);
        let bare = |n: u32| token(n)["Bearer ".len()..].to_string();

        let first = flows(1, &[]);
        let found = propose(&first);
        assert_eq!(
            brief(&found),
            [
                row("baseUrl", "https://api.shop.example", true, 3, false, false),
                row("token", &bare(2), true, 2, false, false),
                row("deviceId", device, true, 2, false, false),
                row("appVersion", "4.2.1", false, 2, false, false),
                row("storeId", "1024", false, 2, false, false),
            ]
        );
        assert_eq!(found[2].places.iter().map(|p| (p.kind.as_str(), p.name.as_str())).collect::<Vec<_>>(), [("header", "x-device-id"), ("query", "client")]);
        assert!(found[1].secret && !found[0].secret && !found[4].secret);
        let ticked: Vec<_> = found.into_iter().filter(|p| p.ticked).collect();
        assert_eq!(add(&first, &ticked), CollectionAdded { added: 3, same: 0, without_body: 0, variables: 3 });

        let nodes = c.list()[0].nodes.clone();
        assert_eq!(
            nodes.iter().map(|n| n.url.as_str()).collect::<Vec<_>>(),
            ["", "{{baseUrl}}/v2/cart?store_id=1024&page=1&ts=17", "{{baseUrl}}/v2/orders?client={{deviceId}}&store_id=1024&email=a@b.example&page=1", "{{baseUrl}}/v2/flags"]
        );
        assert_eq!((nodes[0].name.as_str(), nodes[1].name.as_str()), ("api.shop.example", "GET /v2/cart"));
        let kept = c.item(&id, &nodes[1].id).unwrap().request;
        assert_eq!((kept.header("authorization"), kept.header("x-device-id"), kept.header("x-app-version"), kept.header("host")), (Some("Bearer {{token}}"), Some("{{deviceId}}"), Some("4.2.1"), None));
        // It goes out as it was captured, with the token that is good now.
        let out = c.resolve(&id, Some(&nodes[2].id), c.item(&id, &nodes[2].id).unwrap().request.compose()).unwrap();
        assert_eq!((out.url.as_str(), header(&out, "authorization")), (first[1].detail.url.as_str(), Some(token(2).as_str())));
        assert_eq!(c.variables(&id).unwrap().iter().map(|v| (v.key.as_str(), v.uses, v.secret)).collect::<Vec<_>>(), [("baseUrl", 3, false), ("token", 2, true), ("deviceId", 2, true)]);

        // Again: nothing new, neither with variables nor without.
        let revision = c.revision();
        assert!(propose(&first).iter().filter(|p| p.ticked).all(|p| p.known && !p.update));
        assert_eq!(add(&first, &ticked), CollectionAdded { added: 0, same: 3, without_body: 0, variables: 0 });
        assert_eq!(add(&first, &[]).same, 3);
        assert_eq!(c.revision(), revision);
        // With another token: the same requests, and the variable gets the new one.
        let later = flows(7, &[]);
        let found = propose(&later);
        assert_eq!(brief(&found)[1], row("token", &bare(8), true, 2, true, true));
        assert_eq!(add(&later, &found.into_iter().filter(|p| p.ticked).collect::<Vec<_>>()), CollectionAdded { added: 0, same: 3, without_body: 0, variables: 1 });
        assert_eq!(c.variables(&id).unwrap()[1].value, bare(8));

        // A new name goes everywhere, and an export can be without the values.
        let mut vars = c.variables(&id).unwrap();
        vars[1].key = "access".into();
        c.set_variables(&id, vars).unwrap();
        assert_eq!(c.item(&id, &nodes[1].id).unwrap().request.header("authorization"), Some("Bearer {{access}}"));
        assert_eq!(c.variables(&id).unwrap()[1].uses, 2);
        assert!(propose(&later).iter().any(|p| p.key == "access" && p.known && !p.update));
        assert!(c.export(&id, true).unwrap().contains(&bare(8)));
        let out = c.export(&id, false).unwrap();
        assert!(!out.contains(&bare(8)) && !out.contains(device) && out.contains("{{access}}"));
    }

    #[test]
    fn cookies_in_headers_of_their_own_are_one_variable() {
        let (c, _dir) = fresh();
        let id = c.create("Shop").unwrap();
        let mut f = flow("GET", "https://a.example/v1", "", b"");
        for (name, value) in [("cookie", "sid=12345678"), ("accept", "*/*"), ("Cookie", "lang=en"), ("cookie", "ab=1")] {
            f.detail.request_headers.push(Header { name: name.into(), value: value.into() });
        }
        let all = "sid=12345678; lang=en; ab=1";
        let one = || std::iter::once(from_flow(&f).unwrap());
        let sent = one().next().unwrap().request.headers;
        assert_eq!(sent.iter().filter(|h| h.value != "x").map(|h| h.value.as_str()).collect::<Vec<_>>(), [all, "*/*"]);
        let picks: Vec<_> = c.propose(&id, one()).unwrap().into_iter().filter(|p| p.key == "cookie").collect();
        assert_eq!((picks.len(), picks[0].value.as_str()), (1, all));

        // One saved before with a header for each: they become one too.
        let mut before = one().next().unwrap();
        let header = |value: &str, disabled| SavedHeader { name: "Cookie".into(), value: value.into(), disabled };
        before.request.headers = vec![header("off=1", true), header("sid=12345678", false), header("lang=en", false), header("ab=1", false)];
        let other = c.create("Other").unwrap();
        c.add_flows(&other, std::iter::once(before), &[]).unwrap();
        for (id, same) in [(&id, 0), (&other, 1)] {
            assert_eq!(c.add_flows(id, one(), &picks).unwrap().same, same);
            let node = c.list().into_iter().find(|i| i.id == *id).unwrap().nodes[1].id.clone();
            let kept = c.item(id, &node).unwrap().request;
            let on: Vec<_> = kept.headers.iter().filter(|h| !h.disabled && h.name.eq_ignore_ascii_case("cookie")).map(|h| h.value.as_str()).collect();
            assert_eq!(on, ["{{cookie}}"]);
            assert_eq!(kept.headers.iter().filter(|h| h.disabled).count(), same as usize);
            let out = c.resolve(id, Some(&node), kept.compose()).unwrap();
            assert_eq!(crate::export::header(&out.headers, "cookie"), Some(all));
        }
    }

    #[test]
    fn a_new_name_of_a_variable_is_in_the_exact_bytes_of_a_body_too() {
        let (c, _dir) = fresh();
        let part = "--b\r\nContent-Disposition: form-data; name=\"f\"; filename=\"a.txt\"\r\nContent-Type: text/plain\r\n\r\nx={{t}}\r\n--b--\r\n";
        for (ct, body) in [("application/x-www-form-urlencoded", "q=a%20b&t={{t}}&u={{other}}"), ("multipart/form-data; boundary=b", part)] {
            let mut d = doc(json!([]));
            d["variable"] = json!([{ "key": "t", "value": "1" }, { "key": "other", "value": "2" }]);
            let id = c.import(&d.to_string()).unwrap().id;
            let headers = vec![SavedHeader { name: "Content-Type".into(), value: ct.into(), disabled: false }];
            let request = SavedRequest { method: "POST".into(), url: "https://a.example/v1".into(), headers, body: body.into(), ..Default::default() };
            let item = c.add_request(&id, Some("r"), None, request).unwrap();
            let mut vars = c.variables(&id).unwrap();
            vars[0].key = "token".into();
            c.set_variables(&id, vars).unwrap();
            let kept = c.item(&id, &item).unwrap().request;
            assert_eq!(String::from_utf8(kept.body.clone()).unwrap(), body.replace("{{t}}", "{{token}}"));
            let sent = c.resolve(&id, Some(&item), kept.compose()).unwrap().body;
            assert_eq!(String::from_utf8(sent).unwrap(), body.replace("{{t}}", "1").replace("{{other}}", "2"));
        }
    }

    #[test]
    fn a_collection_that_came_without_values_gets_them_from_the_traffic() {
        let (c, _dir) = fresh();
        let id = c.create("Shop").unwrap();
        let mut f = flow("GET", "https://api.shop.example/v1?api_key=k-12345678&store_id=1024", "", b"");
        for (name, value) in [("Authorization", "Bearer abcdef0123456789"), ("Cookie", "sid=1"), ("X-Store", "1024")] {
            f.detail.request_headers.push(Header { name: name.into(), value: value.into() });
        }
        let one = || std::iter::once(from_flow(&f).unwrap());
        let two = || [from_flow(&f).unwrap(), from_flow(&f).unwrap()].into_iter();
        let mut picks = c.propose(&id, two()).unwrap();
        picks.retain(|p| ["baseUrl", "token", "apiKey", "cookie", "storeId"].contains(&p.key.as_str()));
        c.add_flows(&id, one(), &picks).unwrap();
        let keys = |id: &str| c.variables(id).unwrap().into_iter().map(|v| (v.key, v.value)).collect::<Vec<_>>();
        let full = keys(&id);
        assert_eq!(full.iter().map(|(k, _)| k.as_str()).collect::<Vec<_>>(), ["baseUrl", "token", "cookie", "apiKey", "storeId"]);

        let bare = c.import(&c.export(&id, false).unwrap()).unwrap().id;
        let picks = c.propose(&bare, one()).unwrap();
        assert!(picks.len() == 5 && picks.iter().all(|p| p.known && !p.update && p.ticked), "{picks:?}");
        assert_eq!(c.add_flows(&bare, one(), &picks).unwrap(), CollectionAdded { added: 0, same: 1, without_body: 0, variables: 5 });
        assert_eq!(keys(&bare), full);

        // Nothing of another host is put into the variables of this one: its token would go there.
        let bare = c.import(&c.export(&id, false).unwrap()).unwrap().id;
        let mut other = flow("GET", "https://cdn.example/a", "", b"");
        other.detail.request_headers.push(Header { name: "Authorization".into(), value: "Bearer zyxwvu9876543210".into() });
        let picks = c.propose(&bare, std::iter::once(from_flow(&other).unwrap())).unwrap();
        assert_eq!(picks.iter().map(|p| (p.key.as_str(), p.known)).collect::<Vec<_>>(), [("cdnUrl", false), ("token2", false)]);
    }

    #[test]
    fn a_variable_that_waits_gets_the_value_another_host_sent_first() {
        let (c, _dir) = fresh();
        let with = |url: &str| {
            let mut f = flow("GET", url, "", b"");
            for (name, value) in [("Authorization", "Bearer abcdef0123456789"), ("X-Device-Id", "device-0123456789"), ("Cookie", "sid=1")] {
                f.detail.request_headers.push(Header { name: name.into(), value: value.into() });
            }
            f
        };
        let (api, auth) = (with("https://api.shop.example/v1"), with("https://auth.shop.example/me"));
        let id = c.create("Shop").unwrap();
        let picks = c.propose(&id, std::iter::once(from_flow(&api).unwrap())).unwrap();
        c.add_flows(&id, std::iter::once(from_flow(&api).unwrap()), &picks).unwrap();
        let bare = c.import(&c.export(&id, false).unwrap()).unwrap().id;
        let picks = c.propose(&bare, [&auth, &api].into_iter().filter_map(from_flow)).unwrap();
        let of = |key: &str| picks.iter().find(|p| p.key == key).map(|p| (p.known, p.update, p.ticked, p.places.len()));
        assert_eq!((of("token"), of("deviceId")), (Some((true, false, true, 2)), Some((true, false, true, 2))), "{picks:?}");
        assert!(of("token2").is_none() && of("deviceId2").is_none());

        // An empty value is one: a cookie taken out by hand does not come back by itself.
        let mut vars = c.variables(&id).unwrap();
        let cookie = vars.iter_mut().find(|v| v.key == "cookie").unwrap();
        cookie.value.clear();
        c.set_variables(&id, vars).unwrap();
        let picks = c.propose(&id, std::iter::once(from_flow(&api).unwrap())).unwrap();
        let cookie = picks.iter().find(|p| p.key == "cookie").unwrap();
        assert_eq!((cookie.known, cookie.update, cookie.ticked), (true, true, false));
    }

    #[test]
    fn two_addresses_of_a_host_without_values_are_not_swapped() {
        let (c, _dir) = fresh();
        let id = c.create("Shop").unwrap();
        let both = [flow("GET", "http://shop.example/", "", b""), flow("GET", "https://shop.example/api", "", b"")];
        let flows = || both.iter().filter_map(from_flow);
        let picks = c.propose(&id, flows()).unwrap();
        assert_eq!(picks.iter().map(|p| p.key.as_str()).collect::<Vec<_>>(), ["shopUrl", "shopUrl2"]);
        c.add_flows(&id, flows(), &picks).unwrap();
        let bare = c.import(&c.export(&id, false).unwrap()).unwrap().id;
        for flows in [&both[..], &both[..1]] {
            let picks = c.propose(&bare, flows.iter().filter_map(from_flow)).unwrap();
            assert!(picks.iter().all(|p| !p.known && !["shopUrl", "shopUrl2"].contains(&p.key.as_str())), "{picks:?}");
        }
    }

    #[test]
    fn requests_saved_before_get_their_variables_too() {
        let (c, _dir) = fresh();
        let id = c.create("Shop").unwrap();
        let mut f = flow("POST", "https://a.example/v1?key=k-12345678", "application/json", b"{\"a\":1}");
        f.detail.request_headers.push(Header { name: "X-Token".into(), value: "t-1".into() });
        let one = || std::iter::once(from_flow(&f).unwrap());
        c.add_flows(&id, one(), &[]).unwrap();
        let mut picks = c.propose(&id, one()).unwrap();
        assert_eq!(picks.iter().map(|p| p.key.as_str()).collect::<Vec<_>>(), ["baseUrl", "token", "key"]);
        // The name and the value can be other ones.
        picks[1].key = "mine".into();
        picks[1].value = "t-2".into();
        assert_eq!(c.add_flows(&id, one(), &picks).unwrap(), CollectionAdded { added: 0, same: 1, without_body: 0, variables: 3 });
        let node = c.list()[0].nodes[1].clone();
        assert_eq!(node.url, "{{baseUrl}}/v1?key={{key}}");
        let r = c.item(&id, &node.id).unwrap().request;
        assert_eq!((r.header("x-token"), r.body.as_slice()), (Some("{{mine}}"), &b"{\"a\":1}"[..]));
        // A second host has an address of its own; a name that is taken is not given twice.
        let mut other = flow("GET", "https://img.b.example/x", "", b"");
        other.detail.request_headers.push(Header { name: "x-mine".into(), value: "other".into() });
        other.detail.request_headers.push(Header { name: "authorization".into(), value: "Basic dTpw".into() });
        let both = [&other, &other].into_iter().filter_map(from_flow).collect::<Vec<_>>();
        let found = c.propose(&id, both.into_iter()).unwrap();
        assert_eq!(found.iter().map(|p| (p.key.as_str(), p.known)).collect::<Vec<_>>(), [("imgBUrl", false), ("basicAuth", false), ("mine2", false)]);
        let mut bad = found[2].clone();
        bad.key = "mine".into();
        assert!(c.add_flows(&id, one(), &[bad]).unwrap_err().to_string().contains("another variable"));
        // One-time signatures are no variables.
        let mut signed = flow("GET", "https://s3.example/x", "", b"");
        signed.detail.request_headers.push(Header { name: "Authorization".into(), value: "AWS4-HMAC-SHA256 Credential=a, Signature=b".into() });
        assert_eq!(c.propose(&id, std::iter::once(from_flow(&signed).unwrap())).unwrap().len(), 1);
    }

    #[test]
    fn a_big_host_saved_without_variables_gets_them_when_saved_again() {
        let (c, _dir) = fresh();
        let id = c.create("Shop").unwrap();
        let flows: Vec<_> = (0..78).map(|i| flow(if i % 3 == 0 { "POST" } else { "GET" }, &format!("https://api.shop.example/v1/r{i}"), "", b"")).collect();
        let all = || flows.iter().filter_map(from_flow);
        assert_eq!(c.add_flows(&id, all(), &[]).unwrap().added, 78);
        let picks = c.propose(&id, all()).unwrap();
        assert_eq!(picks.iter().map(|p| (p.key.as_str(), p.ticked, p.requests)).collect::<Vec<_>>(), [("baseUrl", true, 78)]);
        assert_eq!(c.add_flows(&id, all(), &picks).unwrap(), CollectionAdded { added: 0, same: 78, without_body: 0, variables: 1 });
        let nodes = c.list()[0].nodes.clone();
        assert_eq!(nodes.len(), 79);
        assert!(nodes[1..].iter().all(|n| n.url.starts_with("{{baseUrl}}/v1/")));
    }

    #[test]
    fn requests_and_folders_are_added_changed_and_deleted() {
        let (c, dir) = fresh();
        let id = c.create("  My API  ").unwrap();
        assert!(c.create(" \n ").is_err());
        let revision = c.revision();
        let a = c.add_request(&id, None, None, get("https://api.example.com/v1/a?x=1").into()).unwrap();
        let b = c.add_request(&id, Some("B"), None, get("https://api.example.com/b").into()).unwrap();
        assert!(c.revision() > revision);
        let nodes = c.list()[0].nodes.clone();
        assert_eq!(nodes.iter().map(|n| n.name.as_str()).collect::<Vec<_>>(), ["api.example.com", "GET /v1/a", "B"]);
        let sub = c.add_folder(&id, "Sub", Some(&nodes[0].id)).unwrap();
        c.add_request(&id, None, Some(&sub), get("{{base}}/deep").into()).unwrap();
        assert!(matches!(c.add_folder(&id, "x", Some(&a)), Err(Error::Invalid(_))), "a request is no folder");
        assert!(matches!(c.add_folder(&id, "x", Some("nope")), Err(Error::NotFound(_))));
        // The host in a variable: with a value it is that host, without one it stays a name.
        c.add_request(&id, None, None, get("{{base}}/c").into()).unwrap();
        c.set_variables(&id, vec![CollectionVariable { key: "base".into(), value: "https://API.example.com/v3".into(), ..Default::default() }]).unwrap();
        c.add_request(&id, None, None, get("{{base}}/d").into()).unwrap();
        let nodes = c.list()[0].nodes.clone();
        let parent = |name: &str| nodes.iter().find(|n| n.name == name).and_then(|n| n.parent.clone()).and_then(|p| nodes.iter().find(|n| n.id == p)).map(|n| n.name.clone());
        assert_eq!((parent("GET /c").as_deref(), parent("GET /d").as_deref()), (Some("{{base}}"), Some("api.example.com")));

        c.edit_item(&id, &sub, Some("Renamed"), None).unwrap();
        assert!(c.edit_item(&id, &sub, None, Some(get("https://a").into())).is_err());
        assert!(c.item(&id, &sub).is_err());
        c.delete_item(&id, &b).unwrap();
        assert_eq!(c.item(&id, &b), Err(Error::NotFound("item")));
        assert_eq!(c.item(&id, &a).unwrap().name, "GET /v1/a");
        // A folder goes with what is in it.
        c.delete_item(&id, &nodes[0].id).unwrap();
        assert_eq!(c.list()[0].nodes.len(), 2);
        c.rename(&id, "Other").unwrap();
        assert_eq!(c.list()[0].name, "Other");
        c.delete(&id).unwrap();
        assert!(c.list().is_empty());
        assert_eq!(std::fs::read_dir(dir.join(DIR)).unwrap().count(), 0, "no file is left");
        assert_eq!(c.delete(&id), Err(Error::NotFound("collection")));
    }

    #[test]
    fn variables_are_put_in() {
        let (c, _dir) = fresh();
        let mut d = doc(json!([{ "id": "r", "request": { "method": "GET", "url": {
            "raw": "{{base}}/users/:id/:part/:none", "variable": [{ "key": "id", "value": "{{uid}}" }, { "key": "part", "value": "a?b" }] } } }]));
        d["variable"] = json!([
            { "key": "base", "value": "{{scheme}}://{{host}}/v1" }, { "key": "scheme", "value": "https" }, { "id": "host", "value": "h.example" },
            { "key": "uid", "value": 42 }, { "key": "tok", "value": "a&b c" }, { "key": "off", "value": "x", "disabled": true }, { "key": "empty" },
            { "key": "loop", "value": "{{loop}}" }, { "key": "twice", "value": "1" }, { "key": "twice", "value": "2" },
            { "key": "n1", "value": "{{n2}}" }, { "key": "n2", "value": "{{n3}}" }, { "key": "n3", "value": "{{n4}}" }, { "key": "n4", "value": "{{n5}}" },
            { "key": "n5", "value": "{{n6}}" }, { "key": "n6", "value": "end" }, { "key": "n0", "value": "{{n1}}" },
        ]);
        let id = c.import(&d.to_string()).unwrap().id;
        let mut r = get("{{base}}/users/:id/:part/:none?t={{ twice }}");
        r.headers = vec![Header { name: "X-{{twice}}".into(), value: "{{n1}} {{$randomInt}} {{$timestamp}} {{$guid}}".into() }];
        r.body = "{\"a\":\"{{tok}}\",\"b\":{{{uid}}}}".into();
        let out = c.resolve(&id, Some("r"), r.clone()).unwrap();
        assert_eq!(out.url, "https://h.example/v1/users/42/a%3Fb/:none?t=2");
        let v: Vec<&str> = header(&out, "x-2").unwrap().split(' ').collect();
        assert_eq!((v[0], v[3].len()), ("end", 36));
        assert!(v[1].parse::<u32>().unwrap() <= 1000 && v[2].parse::<i64>().unwrap() > 1_700_000_000);
        assert_eq!(std::str::from_utf8(&out.body).unwrap(), "{\"a\":\"a&b c\",\"b\":{42}}");
        // In a form a value stays in its field.
        r.headers = vec![Header { name: "content-type".into(), value: "application/x-www-form-urlencoded".into() }];
        r.body = b"t={{tok}}&u=1".to_vec();
        assert_eq!(c.resolve(&id, Some("r"), r.clone()).unwrap().body, b"t=a%26b%20c&u=1");
        // Bytes are never touched.
        for body in [&b"\xff{{tok}}"[..], b"\x08\x01{{tok}}"] {
            r.body = body.to_vec();
            assert_eq!(c.resolve(&id, None, ComposeRequest { url: "https://a".into(), ..r.clone() }).unwrap().body, body);
        }
        // Everything without a value is named, once.
        let mut r = get("https://a/{{off}}/{{nope}}/{{nope}}");
        r.headers = vec![Header { name: "A".into(), value: "{{empty}} {{loop}} {{n0}}".into() }];
        assert_eq!(c.resolve(&id, None, r).unwrap_err().to_string(), "No value for: off, nope, empty, loop, n6");
        // A letter or a space that cannot be in a URL is escaped, the rest left alone.
        assert_eq!(c.resolve(&id, None, get("HTTPS://a.example?q=a b&c=%20é")).unwrap().url, "https://a.example?q=a%20b&c=%20%C3%A9");
        assert!(c.resolve(&id, None, get("ftp://a")).unwrap_err().to_string().contains("http://"));
        assert!(c.resolve(&id, None, get("/x")).is_err());
        assert_eq!(c.resolve(&id, None, get("localhost:3000/x?u=http")).unwrap().url, "http://localhost:3000/x?u=http");
    }

    #[test]
    fn letters_of_any_language_in_a_url_are_escaped() {
        let (c, _dir) = fresh();
        let mut d = doc(json!([]));
        d["variable"] = json!([{ "key": "base", "value": "https://a.example" }, { "key": "name", "value": "привіт" }]);
        let id = c.import(&d.to_string()).unwrap().id;
        let url = |url: &str| c.resolve(&id, None, get(url)).unwrap().url;
        assert_eq!(url("{{base}}/я?d=1&n={{name}}"), "https://a.example/%D1%8F?d=1&n=%D0%BF%D1%80%D0%B8%D0%B2%D1%96%D1%82");
        // What is escaped already is not escaped again, and what could go before still does.
        assert_eq!(url("{{base}}/%D1%8F/я?f={a:[1]}|%7B"), "https://a.example/%D1%8F/%D1%8F?f={a:[1]}|%7B");
        assert_eq!(url("{{base}}/x?f={a:[1]}|"), "https://a.example/x?f={a:[1]}|");
    }

    #[test]
    fn a_variable_without_a_value_is_named_and_an_empty_one_is_sent() {
        let (c, _dir) = fresh();
        let mut d = doc(json!([{ "id": "r", "request": { "method": "GET", "url": "{{base}}/x", "header": [{ "key": "X-Id", "value": "{{device}}" }] } }]));
        d["auth"] = json!({ "type": "bearer", "bearer": [{ "key": "token", "value": "{{token}}" }] });
        d["variable"] = json!([{ "key": "base", "value": "https://a.example" }, { "key": "device", "value": "d1" }, { "key": "token", "value": "t1" }]);
        let full = c.import(&d.to_string()).unwrap().id;
        let id = c.import(&c.export(&full, false).unwrap()).unwrap().id;
        let send = |id: &str| {
            let node = c.list().into_iter().find(|i| i.id == id).unwrap().nodes[0].id.clone();
            c.resolve(id, Some(&node), c.item(id, &node).unwrap().request.compose()).map_err(|e| e.to_string())
        };
        assert_eq!(send(&full).unwrap().url, "https://a.example/x");
        assert_eq!(send(&id).unwrap_err(), "No value for: base, device, token");
        let mut vars = c.variables(&id).unwrap();
        vars[0].value = "https://a.example".into();
        c.set_variables(&id, vars).unwrap();
        assert_eq!(send(&id).unwrap_err(), "No value for: device, token");
        // Saved from the list as it was shown: still without one. An empty value is a value.
        d["variable"][1]["value"] = json!("");
        let id = c.import(&d.to_string()).unwrap().id;
        assert_eq!(send(&id).unwrap().headers[0].value, "");
        c.set_variables(&id, c.variables(&id).unwrap()).unwrap();
        assert_eq!(send(&id).unwrap().headers[0].value, "");
    }

    #[test]
    fn a_variable_in_the_auth_of_a_collection_or_a_folder_is_used() {
        let (c, _dir) = fresh();
        let bearer = |v: &str| json!({ "type": "bearer", "bearer": [{ "key": "token", "value": v }] });
        let request = |url: &str, auth: Value| json!({ "request": { "method": "GET", "url": url, "auth": auth } });
        let mut d = doc(json!([
            request("https://a.example/{{token}}", Value::Null),
            request("https://a.example/", Value::Null),
            request("https://a.example/", json!({ "type": "noauth" })),
            request("https://a.example/", bearer("{{own}}")),
            { "name": "f", "auth": bearer("{{folder}}"), "item": [request("https://a.example/", Value::Null), { "name": "g", "item": [request("https://a.example/", Value::Null)] }] },
        ]));
        d["auth"] = bearer("{{token}}");
        d["variable"] = json!([
            { "key": "token", "value": "{{inner}}" }, { "key": "inner", "value": "{{token}}{{last}}" }, { "key": "last", "value": "1" },
            { "key": "folder", "value": "2" }, { "key": "own", "value": "3" }, { "key": "idle", "value": "{{last}}" },
        ]);
        let id = c.import(&d.to_string()).unwrap().id;
        let uses: Vec<_> = c.variables(&id).unwrap().into_iter().map(|v| (v.key, v.uses)).collect();
        let want = [("token", 2), ("inner", 2), ("last", 2), ("folder", 2), ("own", 1), ("idle", 0)];
        assert_eq!(uses, want.map(|(k, n)| (k.to_string(), n)));
    }

    #[test]
    fn a_login_in_the_url_goes_into_a_header_with_its_variables() {
        let (c, _dir) = fresh();
        let mut d = doc(json!([]));
        d["variable"] = json!([{ "key": "user", "value": "ann" }, { "key": "pass", "value": "p@s/s:%41" }]);
        let id = c.import(&d.to_string()).unwrap().id;
        let login = |url: &str| {
            let out = c.resolve(&id, None, get(url)).unwrap();
            (out.url.clone(), header(&out, "authorization").map(|h| String::from_utf8(STANDARD.decode(&h[6..]).unwrap()).unwrap()))
        };
        assert_eq!(login("https://{{user}}:{{pass}}@a.example/x?m=b@c"), ("https://a.example/x?m=b@c".into(), Some("ann:p@s/s:%41".into())));
        assert_eq!(login("https://a%20b@a.example/"), ("https://a.example/".into(), Some("a b:".into())));
        assert_eq!(login("https://a.example/x@y"), ("https://a.example/x@y".into(), None));
        // One that the request has itself stays.
        let mut r = get("https://{{user}}@a.example/");
        r.headers = vec![Header { name: "Authorization".into(), value: "Bearer 1".into() }];
        assert_eq!(c.resolve(&id, None, r).unwrap().headers.len(), 1);
        assert!(c.resolve(&id, None, get("https://{{nobody}}@a.example/")).is_err());
    }

    #[test]
    fn what_is_switched_off_goes_to_the_editor_and_back() {
        let (c, _dir) = fresh();
        let request = json!({ "method": "POST", "url": { "raw": "https://a.example/x?q=1", "query": [
                { "key": "q", "value": "1" }, { "key": "off", "value": "2", "disabled": true, "description": "about off" }] },
            "header": [{ "key": "A", "value": "1", "disabled": true }, { "key": "B", "value": "2" }],
            "body": { "mode": "formdata", "formdata": [{ "key": "title", "value": "t", "type": "text" }, { "key": "photo", "type": "file", "src": "photo.jpg" }] } });
        let id = c.import(&doc(json!([{ "id": "r", "request": request }])).to_string()).unwrap().id;
        let open = || CollectionRequest::from(c.item(&id, "r").unwrap());
        let save = |r: CollectionRequest| c.edit_item(&id, "r", None, Some(r.into())).unwrap();
        let kept = || serde_json::from_str::<Value>(&c.export(&id, true).unwrap()).unwrap()["item"][0]["request"].clone();
        let mut r = open();
        assert!(r.files && r.headers[0].disabled && !r.headers[1].disabled);
        assert_eq!(r.query_off, vec![Header { name: "off".into(), value: "2".into() }]);
        save(r.clone());
        assert_eq!(kept(), request, "saved as it was opened");
        // One header and one parameter on, the others off.
        r.headers[0].disabled = false;
        r.headers[1].disabled = true;
        r.url = "https://a.example/x?off=2".into();
        r.query_off = vec![Header { name: "q".into(), value: "1".into() }];
        save(r.clone());
        assert_eq!((open().headers, open().url, open().query_off), (r.headers.clone(), r.url.clone(), r.query_off.clone()));
        r.query_off.clear();
        r.headers.retain(|h| h.name != "B");
        save(r);
        assert_eq!((kept()["url"]["query"].as_array().unwrap().len(), kept()["header"].as_array().unwrap().len()), (1, 1));
    }

    #[test]
    fn a_path_variable_without_a_value_is_missing() {
        let (c, _dir) = fresh();
        let d = doc(json!([{ "id": "r", "request": { "url": { "raw": "{{base}}/:id/x", "variable": [{ "key": "id", "value": "" }] } } }]));
        let id = c.import(&d.to_string()).unwrap().id;
        assert_eq!(c.item(&id, "r").unwrap().missing, ["base", ":id"]);
        assert_eq!(c.resolve(&id, Some("r"), get("https://a/:id")).unwrap_err().to_string(), "No value for: :id");
    }

    #[test]
    fn values_that_grow_without_end_are_refused() {
        let (c, _dir) = fresh();
        let mut d = doc(json!([]));
        let many = |name: &str| format!("{{{{{name}}}}}").repeat(2000);
        d["variable"] = json!([{ "key": "a", "value": many("b") }, { "key": "b", "value": many("c") }, { "key": "c", "value": many("d") }, { "key": "d", "value": "" },
            { "key": "big", "value": "x".repeat(1 << 20) }, { "key": "open", "value": "{".repeat(1 << 20) }]);
        let id = c.import(&d.to_string()).unwrap().id;
        let t = std::time::Instant::now();
        for body in [many("a"), many("big"), many("open"), "{".repeat(1 << 20)] {
            let r = ComposeRequest { body: body.clone().into(), ..get("https://a") };
            assert_eq!(c.resolve(&id, None, r).is_err(), body.contains('}'));
        }
        assert!(t.elapsed().as_secs() < 20);
    }

    #[test]
    fn auth_comes_from_the_nearest() {
        let (c, _dir) = fresh();
        let request = |id: &str, auth: Value| json!({ "id": id, "request": { "method": "GET", "url": "https://a.example/x", "auth": auth } });
        let key = |place: &str| json!({ "type": "apikey", "apikey": [{ "key": "key", "value": "X Key" }, { "key": "value", "value": "{{k}} &" }, { "key": "in", "value": place }] });
        let mut d = doc(json!([
            request("top", Value::Null),
            { "id": "f", "name": "f", "auth": { "type": "basic", "basic": [{ "key": "username", "value": "me" }, { "key": "password", "value": "{{k}}" }] }, "item": [
                request("in", Value::Null), request("none", json!({ "type": "noauth" })), request("other", json!({ "type": "awsv4", "awsv4": [] })),
                { "id": "g", "name": "g", "item": [request("deep", Value::Null)] },
            ]},
            request("header", key("header")), request("query", key("query")), request("own", json!({ "type": "bearer", "bearer": [{ "key": "token", "value": "{{nope}}" }] })),
        ]));
        d["auth"] = json!({ "type": "bearer", "bearer": [{ "key": "token", "value": "{{k}}" }] });
        d["variable"] = json!([{ "key": "k", "value": "K" }]);
        let id = c.import(&d.to_string()).unwrap().id;
        let send = |item: Option<&str>| c.resolve(&id, item, get("https://a.example/x?a=1#top")).unwrap();
        let sent = |item: &str| header(&send(Some(item)), "authorization").map(str::to_string);
        assert_eq!(header(&send(None), "authorization"), Some("Bearer K"));
        assert_eq!(sent("top").as_deref(), Some("Bearer K"));
        assert_eq!((sent("in").as_deref(), sent("deep").as_deref()), (Some("Basic bWU6Sw=="), Some("Basic bWU6Sw==")));
        assert_eq!((sent("none"), sent("other")), (None, None), "neither inherits");
        assert_eq!(header(&send(Some("header")), "x key"), Some("K &"));
        assert_eq!(send(Some("query")).url, "https://a.example/x?a=1&X%20Key=K%20%26#top");
        let auth = |item: &str| c.item(&id, item).unwrap().auth;
        assert_eq!((auth("top").as_deref(), auth("deep").as_deref(), auth("none"), auth("other")), (Some("bearer"), Some("basic"), None, None));
        assert_eq!(c.item(&id, "own").unwrap().missing, ["nope"]);
        assert!(c.resolve(&id, Some("own"), get("https://a")).is_err());
        // What the request says itself counts.
        let mut r = get("https://a.example/x?X%20Key=mine");
        r.headers = vec![Header { name: "authorization".into(), value: "mine".into() }];
        let out = c.resolve(&id, Some("own"), r.clone()).unwrap();
        assert_eq!((out.headers.len(), header(&out, "Authorization")), (1, Some("mine")));
        assert_eq!(c.resolve(&id, Some("query"), r).unwrap().url, "https://a.example/x?X%20Key=mine");
    }

    #[test]
    fn a_request_takes_its_auth_along() {
        let (c, _dir) = fresh();
        let bearer = |t: &str| json!({ "type": "bearer", "bearer": [{ "key": "token", "value": t }] });
        let request = |id: &str, auth: Value| json!({ "id": id, "request": { "method": "GET", "url": "https://a.example/x", "auth": auth } });
        let mut d = doc(json!([
            { "id": "f", "name": "f", "auth": bearer("folder"), "item": [request("in", Value::Null), request("none", json!({ "type": "noauth" }))] },
            { "id": "h", "name": "A.example", "auth": bearer("host"), "item": [] }, request("top", Value::Null), request("own", bearer("{{k}}")),
        ]));
        d["auth"] = bearer("all");
        d["variable"] = json!([{ "key": "k", "value": "K" }]);
        let id = c.import(&d.to_string()).unwrap().id;
        let set = |item: &str| c.item(&id, item).map(|i| (i.auth_set, i.auth_from)).unwrap();
        assert_eq!(set("in"), (bearer("folder"), Some("f".into())));
        assert_eq!(set("none"), (json!({ "type": "noauth" }), Some("none".into())));
        assert_eq!((set("top"), set("own")), ((bearer("all"), None), (bearer("{{k}}"), Some("own".into()))));
        let sent = |item: Option<&str>, auth: Option<&Value>| header(&c.resolve_with(&id, item, get("https://a.example/x"), auth).unwrap(), "authorization").map(str::to_string);
        assert_eq!(sent(None, Some(&json!({ "type": "noauth" }))), None);
        assert_eq!(sent(Some("in"), Some(&bearer("{{k}}"))).as_deref(), Some("Bearer K"));
        assert_eq!(sent(Some("f"), None).as_deref(), Some("Bearer folder"));
        // Saved: with its own, beside the one it was made from, or as before in the folder of its host.
        let add = |parent: Option<&str>, auth: Option<&Value>| c.add_request_with(&id, None, parent, get("https://a.example/x").into(), auth).unwrap();
        assert_eq!(sent(Some(&add(None, Some(&json!({ "type": "noauth" })))), None), None);
        assert_eq!(sent(Some(&add(Some("f"), Some(&bearer("mine")))), None).as_deref(), Some("Bearer mine"));
        assert_eq!(sent(Some(&add(Some(""), None)), None).as_deref(), Some("Bearer all"));
        assert_eq!(sent(Some(&add(None, None)), None).as_deref(), Some("Bearer host"));
        // The form of v2.0, and what is none.
        assert_eq!(checked_auth(&json!({ "type": "bearer", "bearer": { "token": "x" }, "other": 1 })).unwrap()["bearer"][0]["value"], "x");
        for bad in [json!("x"), json!({}), json!({ "type": 5 }), json!({ "type": "type" }), json!({ "type": "a b" }), json!({ "type": "bearer", "bearer": "x" })] {
            assert!(checked_auth(&bad).is_err(), "{bad}");
        }
    }

    #[test]
    fn variables_keep_what_the_page_does_not_show() {
        let (c, _dir) = fresh();
        let mut d = doc(json!([]));
        d["variable"] = json!([{ "key": "a", "value": 5, "type": "number" }, { "key": "none", "description": "fill in" }, { "key": "gone", "value": "x" }]);
        let id = c.import(&d.to_string()).unwrap().id;
        let mut vars = c.variables(&id).unwrap();
        vars.retain(|v| v.key != "gone");
        vars.push(CollectionVariable { key: " new ".into(), value: "1".into(), disabled: true, ..Default::default() });
        c.set_variables(&id, vars).unwrap();
        let out: Value = serde_json::from_str(&c.export(&id, true).unwrap()).unwrap();
        assert_eq!(
            out["variable"],
            json!([{ "key": "a", "value": 5, "type": "number" }, { "key": "none", "description": "fill in" }, { "key": "new", "value": "1", "disabled": true }])
        );
        for bad in ["", "a}}", "a\nb"] {
            assert!(c.set_variables(&id, vec![CollectionVariable { key: bad.into(), ..Default::default() }]).is_err());
        }
    }

    #[test]
    fn broken_files_are_refused_with_a_reason() {
        let (c, dir) = fresh();
        let error = |s: &str| c.import(s).unwrap_err().to_string();
        assert!(error("").contains("not JSON"));
        assert!(error("{\"info\":").contains("not JSON"));
        assert!(error("[1]").contains("not a Postman collection"));
        assert!(error("7").contains("not a Postman collection"));
        assert!(error(r#"{"info":{"schema":5},"item":[]}"#).contains("not a Postman collection"));
        assert!(error(r#"{"collection":{"collection":{}}}"#).contains("not a Postman collection"));
        assert!(error(r#"{"id":"x","name":"old","requests":[]}"#).contains("v1"));
        assert!(error(r#"{"name":"env","values":[]}"#).contains("environment"));
        let mut d = doc(json!([null]));
        assert!(error(&d.to_string()).contains("not an object"));
        d["item"] = json!([{ "item": 5 }]);
        assert!(error(&d.to_string()).contains("not a list"));
        d["item"] = json!({});
        assert!(error(&d.to_string()).contains("no list"));
        assert!(c.list().is_empty() && !dir.join(DIR).exists(), "nothing was written");
        // Odd values where the format wants others are read as far as they go.
        let odd = doc(json!([{}, { "request": null }, { "request": 5 }, { "request": { "url": [], "header": {}, "body": [], "auth": 3 } }, { "item": null, "name": 7 }]));
        let info = c.import(&odd.to_string()).unwrap();
        for n in &info.nodes {
            let i = c.item(&info.id, &n.id).unwrap();
            assert!(c.resolve(&info.id, Some(&n.id), i.request.compose()).is_err());
        }
    }

    #[test]
    fn ids_are_given_where_they_are_missing_or_unfit() {
        let (c, _dir) = fresh();
        let d = doc(json!([
            { "id": "same", "name": "1" }, { "id": "same", "name": "2" }, { "name": "3" }, { "id": "../x", "name": "4" }, { "id": "..", "name": "5" },
            { "id": "a/b", "name": "6", "item": [{ "id": "same", "name": "7" }] }, { "id": 5, "name": "8" }, { "id": "Good-1_a.b", "name": "9" },
        ]));
        let info = c.import(&d.to_string()).unwrap();
        let ids: HashSet<_> = info.nodes.iter().map(|n| n.id.as_str()).collect();
        assert_eq!(ids.len(), 9);
        assert!(ids.contains("same") && ids.contains("Good-1_a.b") && ids.iter().all(|i| valid_item_id(i)));
    }

    #[test]
    fn a_body_that_is_not_whole_is_left_out() {
        let up = |change: fn(&mut FlowRecord)| {
            let mut rec = flow("POST", "https://a.example/up", "application/json", b"{\"half\":");
            rec.detail.summary.request_size = rec.request_body.len() as i64;
            change(&mut rec);
            from_flow(&rec).unwrap().truncated
        };
        assert!(!up(|_| {}));
        assert!(up(|r| r.detail.request_headers.push(Header { name: "Content-Length".into(), value: "1000".into() })));
        assert!(!up(|r| r.detail.request_headers.push(Header { name: "Content-Length".into(), value: "8".into() })));
        // No length: still on its way.
        assert!(up(|r| r.detail.summary.state = "active".into()));
        assert!(!up(|r| r.detail.summary.state = "done".into()));
    }

    #[test]
    fn a_killed_write_leaves_nothing() {
        let (c, dir) = fresh();
        let id = c.create("a").unwrap();
        let tmp = dir.join(DIR).join(format!("{id}.json.tmp"));
        let other = dir.join(DIR).join("notes.json.tmp");
        std::fs::write(&tmp, "{").unwrap();
        std::fs::write(&other, "{").unwrap();
        c.load(&dir);
        assert_eq!(c.list().len(), 1);
        assert!(!tmp.exists() && other.exists());
    }

    #[test]
    fn what_can_be_saved_can_be_imported() {
        let (c, _dir) = fresh();
        let id = c.create("big").unwrap();
        let mut n = 0;
        while c.add_request(&id, None, None, ComposeRequest { body: vec![b'x'; 4_300_000], ..get(&format!("https://a/{n}")) }.into()).is_ok() {
            n += 1;
        }
        assert_eq!(n, 4);
        c.rename(&id, "Big").unwrap();
        c.import(&c.export(&id, true).unwrap()).unwrap();
    }

    #[test]
    fn limits_hold() {
        // On a small stack, as a thread of the runtime may have.
        std::thread::Builder::new()
            .stack_size(512 * 1024)
            .spawn(|| {
                let (c, _dir) = fresh();
                let nested = |levels: usize| {
                    let mut item = json!({ "name": "r", "request": "https://a" });
                    for _ in 0..levels {
                        item = json!({ "name": "f", "item": [item] });
                    }
                    doc(json!([item])).to_string()
                };
                let deep = c.import(&nested(MAX_DEPTH)).unwrap();
                assert!(c.import(&nested(MAX_DEPTH + 1)).unwrap_err().to_string().contains("levels"));
                let last = deep.nodes.iter().rfind(|n| n.folder).unwrap();
                assert!(c.add_folder(&deep.id, "x", Some(&last.id)).is_err());
                assert_eq!(c.list()[0].nodes.len(), MAX_DEPTH + 1, "a refused change leaves the file");
                // Nested far beyond what a parser on a stack takes.
                let brackets = format!("{{\"info\":{}", "[".repeat(1_000_000));
                assert!(c.import(&brackets).unwrap_err().to_string().contains("too deep"));

                let many = |n: usize| doc(json!(vec![json!({ "request": "https://a" }); n])).to_string();
                assert!(c.import(&many(MAX_ITEMS + 1)).is_err());
                let full = c.import(&many(MAX_ITEMS)).unwrap();
                assert!(matches!(c.add_request(&full.id, None, None, get("https://a").into()), Err(Error::Invalid(_))));

                // Small on the disk, large in memory.
                let bomb = format!("{{\"a\":[{}0]}}", "{\"\":0},".repeat(1_000_000));
                assert!(matches!(c.import(&bomb), Err(Error::TooLarge(_))));
                assert!(matches!(c.import(&" ".repeat(MAX_DOC + 1)), Err(Error::TooLarge(_))));
                let big = "x".repeat(8 * 1024 * 1024);
                let id = c.create("big").unwrap();
                for (n, fits) in [(1, true), (2, true), (3, false)] {
                    let r = ComposeRequest { body: big.clone().into(), ..get(&format!("https://a/{n}")) };
                    assert_eq!(c.add_request(&id, None, None, r.into()).is_ok(), fits, "{n}");
                }
                while c.list().len() < MAX_COLLECTIONS {
                    c.create("x").unwrap();
                }
                assert!(c.create("one more").unwrap_err().to_string().contains("100"));
            })
            .unwrap()
            .join()
            .unwrap();
    }

    #[test]
    fn a_file_that_cannot_be_read_is_left_alone() {
        let (c, dir) = fresh();
        let id = c.create("Good").unwrap();
        let folder = dir.join(DIR);
        let bad = folder.join("0123456789abcdef.json");
        std::fs::write(&bad, "{\"info\":").unwrap();
        std::fs::write(folder.join("notes.json"), "{}").unwrap();
        std::fs::write(dir.join("secret.json"), doc(json!([])).to_string()).unwrap();
        let again = Collections::new();
        again.load(&dir);
        assert_eq!(again.list().iter().map(|c| c.id.as_str()).collect::<Vec<_>>(), [id.as_str()]);
        assert_eq!(std::fs::read_to_string(&bad).unwrap(), "{\"info\":");
        // Nothing outside the folder, nothing that was left out, no other form of an id.
        for wrong in ["../secret", "..", "", "0123456789abcdef", "notes", &id.to_uppercase(), &format!("{id}.json"), "../x"] {
            if wrong == id {
                continue;
            }
            let nf = Err(Error::NotFound("collection"));
            assert_eq!(again.export(wrong, true).map(|_| ()), nf, "{wrong}");
            assert_eq!(again.delete(wrong), nf);
            assert_eq!(again.rename(wrong, "x"), nf);
            assert_eq!(again.item(wrong, "../x").map(|_| ()), nf);
        }
        assert_eq!(again.item(&id, "../x").map(|_| ()), Err(Error::NotFound("item")));
        assert!(bad.exists() && dir.join("secret.json").exists());
        // One that broke while the app runs is not overwritten either.
        std::fs::write(folder.join(format!("{id}.json")), "broken").unwrap();
        assert!(again.rename(&id, "x").is_err());
        assert_eq!(std::fs::read_to_string(folder.join(format!("{id}.json"))).unwrap(), "broken");
        // Without a place to keep them nothing is made, and nothing breaks.
        let nowhere = Collections::new();
        assert!(nowhere.list().is_empty() && nowhere.create("x").is_err());
    }

    #[test]
    fn a_strangers_internal_key_is_dropped() {
        let (c, _dir) = fresh();
        let d = doc(json!([{ "id": "r", "request": { "url": "https://a", "body": { "mode": "raw", "raw": "seen" }, INTERNAL: { "bodyBase64": "aGlkZGVu" } } }]));
        let id = c.import(&d.to_string()).unwrap().id;
        assert_eq!(c.item(&id, "r").unwrap().request.body, b"seen");
    }

    #[test]
    fn collections_are_listed_by_name() {
        let (c, _dir) = fresh();
        for n in ["beta", "Alpha", "Ґанок", "alpha 2"] {
            c.create(n).unwrap();
        }
        assert_eq!(c.list().iter().map(|c| c.name.as_str()).collect::<Vec<_>>(), ["Alpha", "alpha 2", "beta", "Ґанок"]);
    }
}
