//! Functions called from Dart through flutter_rust_bridge.

pub mod model;

use std::path::PathBuf;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::Arc;
use std::time::Duration;

use anyhow::{Context, Result};

use crate::ca::CertAuthority;
use crate::engine::ENGINE;
use crate::export;
use crate::frb_generated::StreamSink;
use crate::store::Part;
use model::*;

#[derive(Debug, Clone)]
pub struct FlowBatch {
    /// The list was cleared before these flows were added.
    pub cleared: bool,
    pub flows: Vec<FlowSummary>,
    /// Flows removed since the last batch (from the desktop web client, or evicted).
    pub removed: Vec<i64>,
    /// Requests held by intercept now.
    pub held_count: u32,
    /// Grows with every change of the held list: read `intercept_list` again when it does.
    pub held_generation: i64,
    /// Changes when a finding is saved, a saved one is deleted or marked, here or on the desktop page.
    pub saved_revision: i64,
    /// Changes with the steps and their pictures: read `steps_list` again when it does.
    pub steps_revision: i64,
}

#[flutter_rust_bridge::frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

/// Loads or creates the device CA in `data_dir`.
pub fn core_init(data_dir: String) -> Result<CaInfo> {
    let dir = PathBuf::from(&data_dir).join("ca");
    *ENGINE.data_dir.write() = Some(PathBuf::from(&data_dir));
    // Mock rules and their body files are kept by the core (the web client changes them too).
    ENGINE.mocks.load(&PathBuf::from(&data_dir));
    ENGINE.collections.load(&PathBuf::from(&data_dir));
    ENGINE.auto_bypass.lock().load(&PathBuf::from(&data_dir));
    ENGINE.store.saved.load(&PathBuf::from(&data_dir));
    ENGINE.findings.start(&ENGINE.store, &PathBuf::from(&data_dir));
    crate::security_rules::load(&PathBuf::from(&data_dir));
    let ca = CertAuthority::load_or_create(&dir).context("CA")?;
    *ENGINE.ca.write() = Some(Arc::new(ca));
    ca_info()
}

pub fn ca_info() -> Result<CaInfo> {
    let ca = ENGINE.ca().context("core_init was not called")?;
    Ok(CaInfo {
        pem: ca.cert_pem.clone(),
        der: ca.cert_der.to_vec(),
        common_name: ca.common_name(),
        subject_hash: ca.subject_hash_old()?,
    })
}

/// Makes a new CA. Apps will not trust it until it is installed again.
pub fn regenerate_ca() -> Result<CaInfo> {
    let dir = ENGINE.data_dir.read().clone().context("core_init was not called")?.join("ca");
    *ENGINE.ca.write() = Some(Arc::new(CertAuthority::regenerate(&dir)?));
    ca_info()
}

pub fn apply_settings(settings: CoreSettings) {
    ENGINE.apply_settings(settings);
}

/// Ends an earlier capture. Intercept never carries over from it, but turned on while nothing was
/// captured it stays on: it holds from the first request.
pub(crate) fn clear_for_start() {
    let armed = !is_capturing() && ENGINE.intercept.enabled();
    stop_capture();
    ENGINE.intercept.set_enabled(armed);
}

/// Starts capturing on a detached VpnService descriptor. Rust owns and closes it.
pub fn start_capture(tun_fd: i32, mtu: i32, dns_server: String) -> Result<()> {
    clear_for_start();
    if !dns_server.is_empty() {
        *ENGINE.dns_upstream.write() = dns_server;
    }
    let (tx, rx) = tokio::sync::watch::channel(false);
    *ENGINE.running.lock() = Some(tx);
    let (ready_tx, ready_rx) = std::sync::mpsc::channel();
    ENGINE.runtime.spawn(async move {
        match crate::tun::TunDevice::from_raw_fd(tun_fd) {
            Ok(dev) => {
                let _ = ready_tx.send(Ok(()));
                crate::tun::run(dev, mtu.clamp(576, 65535) as u16, rx).await;
            }
            Err(e) => {
                let _ = ready_tx.send(Err(e));
            }
        }
        ENGINE.running.lock().take();
    });
    ready_rx
        .recv_timeout(Duration::from_secs(5))
        .context("capture did not start")?
        .context("TUN descriptor")?;
    Ok(())
}

/// The built-in rules with their ids, patterns and word lists, as the analyzer reads them.
#[flutter_rust_bridge::frb(sync)]
pub fn builtin_rules() -> String {
    crate::findings::BUILTIN.to_owned()
}

/// The built-in rules the user turned on or off, as JSON by id. Others are on, the low ones off.
#[flutter_rust_bridge::frb(sync)]
pub fn rule_switches() -> String {
    crate::security_rules::switches_json()
}

/// Turns a built-in rule on or off and checks the captured flows again.
pub fn set_rule_enabled(id: String, enabled: bool) -> Result<()> {
    let dir = ENGINE.data_dir.read().clone();
    crate::security_rules::switch(&id, enabled, dir.as_deref())?;
    ENGINE.findings.recheck(&ENGINE.store);
    Ok(())
}

/// The user's and community security rules as JSON (security_rules.rs), for export.
pub fn security_rules() -> String {
    crate::security_rules::json()
}

/// What is wrong with one rule, given as JSON, if anything: the editor asks before it closes.
#[flutter_rust_bridge::frb(sync)]
pub fn check_security_rule(json: String) -> Option<RuleFault> {
    crate::security_rules::fault(&json)
}

/// Replaces the security rules from JSON (import, add or remove). Validates first; on an error
/// nothing changes. Re-checks the captured flows so the list updates at once.
pub fn set_security_rules(json: String) -> Result<()> {
    let dir = ENGINE.data_dir.read().clone();
    crate::security_rules::set(&json, dir.as_deref())?;
    ENGINE.findings.recheck(&ENGINE.store);
    Ok(())
}

pub fn stop_capture() {
    if let Some(tx) = ENGINE.running.lock().take() {
        let _ = tx.send(true);
    }
    // The apps are cut off: a held request is not sent, nobody would read its answer, and
    // intercept turns off (a request still reading its body is not held either).
    ENGINE.intercept.capture_stopped();
}

/// The steps, oldest first (`steps.rs`).
pub fn steps_list() -> Vec<StepInfo> {
    ENGINE.store.steps.list().into_iter().map(Into::into).collect()
}

/// A picture of a step (WebP): the screen before its requests, or `after` them.
pub fn step_picture(step: i64, after: bool) -> Option<Vec<u8>> {
    let side = if after { crate::steps::Side::After } else { crate::steps::Side::Before };
    ENGINE.store.steps.shot(step, side)
}

/// Writes the steps to `path` as one HTML file (`report.rs`).
pub fn steps_report(report: ReportRequest, path: String) -> Result<()> {
    use std::io::Write;
    let mut out = std::io::BufWriter::new(std::fs::File::create(path)?);
    crate::report::write(&ENGINE.store, &report, &mut out)?;
    Ok(out.flush()?)
}

/// Deletes steps with their pictures; the requests stay in the list.
pub fn steps_delete(ids: Vec<i64>) {
    ENGINE.store.steps.remove(&ids);
}

#[flutter_rust_bridge::frb(sync)]
pub fn is_capturing() -> bool {
    ENGINE.running.lock().is_some()
}

static PUMP_GENERATION: AtomicU64 = AtomicU64::new(0);

/// Stream of flow changes, sent in batches about seven times a second.
/// The first batch holds every flow already captured.
pub fn flow_updates(sink: StreamSink<FlowBatch>) -> Result<()> {
    let generation = PUMP_GENERATION.fetch_add(1, Ordering::SeqCst) + 1;
    let _ = ENGINE.store.take_changes();
    let initial = ENGINE.store.all_summaries();
    let held = |gen: u64| (ENGINE.intercept.held_count() as u32, gen as i64);
    let mut held_gen = ENGINE.intercept.generation();
    let (held_count, held_generation) = held(held_gen);
    let mut saved_revision = ENGINE.store.saved.revision();
    let mut steps_revision = ENGINE.store.steps.revision() as i64;
    let first = FlowBatch { cleared: true, flows: initial, removed: Vec::new(), held_count, held_generation, saved_revision, steps_revision };
    if sink.add(first).is_err() {
        return Ok(());
    }
    ENGINE.runtime.spawn(async move {
        let mut tick = tokio::time::interval(Duration::from_millis(150));
        loop {
            tick.tick().await;
            if PUMP_GENERATION.load(Ordering::SeqCst) != generation {
                break;
            }
            let (cleared, flows, removed) = ENGINE.store.take_changes();
            let gen = ENGINE.intercept.generation();
            let held_changed = gen != held_gen;
            held_gen = gen;
            let (held_count, held_generation) = held(gen);
            let saved = ENGINE.store.saved.revision();
            let saved_changed = std::mem::replace(&mut saved_revision, saved) != saved;
            let steps = ENGINE.store.steps.revision() as i64;
            let steps_changed = std::mem::replace(&mut steps_revision, steps) != steps;
            if (cleared || !flows.is_empty() || !removed.is_empty() || held_changed || saved_changed || steps_changed)
                && sink
                    .add(FlowBatch { cleared, flows, removed, held_count, held_generation, saved_revision, steps_revision })
                    .is_err()
            {
                break;
            }
        }
    });
    Ok(())
}

pub fn get_flow(id: i64) -> Option<FlowDetail> {
    ENGINE.store.detail(id)
}

/// Body of a request (`response == false`) or response; `decode` removes Content-Encoding.
pub fn get_body(id: i64, response: bool, decode: bool) -> Option<BodyView> {
    ENGINE.store.with_record(id, |rec| {
        let (raw, headers, truncated) = if response {
            (&rec.response_body, &rec.detail.response_headers, rec.detail.response_body_truncated)
        } else {
            (&rec.request_body, &rec.detail.request_headers, rec.detail.request_body_truncated)
        };
        let content_type = export::header(headers, "content-type").map(str::to_owned);
        let encoding = export::header(headers, "content-encoding");
        let decoded = if decode && encoding.is_some() && !truncated {
            export::decode_body(raw, encoding)
        } else {
            None
        };
        BodyView {
            decoded: decoded.is_some(),
            bytes: decoded.unwrap_or_else(|| raw.clone()),
            truncated,
            content_type,
        }
    })
}

/// Pins a flow on top of the list; pinned flows survive "clear".
pub fn pin_flow(id: i64, pinned: bool) {
    ENGINE.store.set_pinned(id, pinned);
}

/// The request of a captured flow, ready to edit and send again.
pub fn compose_from(id: i64) -> Option<ComposeRequest> {
    crate::replay::compose_from(id)
}

/// Sends a request and records it as a new flow tagged "replay"; returns its id.
pub fn send_request(request: ComposeRequest) -> Result<i64> {
    ENGINE.runtime.block_on(crate::replay::send(request))
}

/// Like [send_request] for a request made from captured flow `source` (an edited copy, a held
/// request the app no longer waits for): the new flow keeps that flow's app.
pub fn send_request_from(request: ComposeRequest, source: i64) -> Result<i64> {
    ENGINE.runtime.block_on(crate::replay::send_from(request, Some(source)))
}

/// Sends the request of a captured flow again, unchanged.
pub fn replay_flow(id: i64) -> Result<i64> {
    let request = crate::replay::compose_from(id).context("flow not found")?;
    ENGINE.runtime.block_on(crate::replay::send_from(request, Some(id)))
}

/// Deletes single flows (swipe in the list).
pub fn delete_flows(ids: Vec<i64>) {
    ENGINE.store.remove(&ids);
}

pub fn clear_flows() {
    ENGINE.store.clear();
}

pub fn flow_curl(id: i64) -> Option<String> {
    ENGINE.store.with_record(id, export::curl)
}

/// The security findings of all the flows, the worst first, and those marked false last.
pub fn findings_list() -> Vec<Finding> {
    ENGINE.findings.list(&ENGINE.store)
}

/// Marks findings, or takes their marks off (None).
pub fn findings_mark(keys: Vec<String>, verdict: Option<FindingVerdict>) -> Result<()> {
    ENGINE.findings.mark(&ENGINE.store, &keys, verdict)
}

/// The findings the user saved. In `flows` is the id of a copy of the request, below zero: the
/// copy opens like any other request, but no list of the traffic has it.
pub fn findings_saved() -> Vec<Finding> {
    ENGINE.findings.saved(&ENGINE.store)
}

/// Saves findings with a copy of their latest request, or deletes them from the saved ones.
pub fn findings_save(keys: Vec<String>, on: bool) -> Result<()> {
    ENGINE.findings.save(&ENGINE.store, &keys, on)
}

/// The findings marked false as JSON, for tuning the rules: secrets are replaced by their shape.
pub fn findings_false_export() -> String {
    ENGINE.findings.export_false()
}

/// HAR 1.2 for the given flows, or for all of them when `ids` is empty.
pub fn export_har(ids: Vec<i64>) -> String {
    let ids = if ids.is_empty() { ENGINE.store.ids() } else { ids };
    let entries = ids
        .into_iter()
        .filter_map(|id| ENGINE.store.with_record(id, export::har_entry).flatten())
        .collect();
    export::har(entries)
}

/// Starts the desktop mode's web server on `port`: over Wi-Fi (`lan`) on the phone's Wi-Fi
/// address only, waiting while there is none; otherwise on localhost only (USB with
/// `adb forward`). With `auto_off` it stops by itself after an hour nobody used it.
pub fn desktop_start(port: i32, lan: bool, auto_off: bool) -> Result<DesktopInfo> {
    let port = u16::try_from(port).context("bad port")?;
    crate::web::start(port, lan, auto_off)
}

pub fn desktop_stop() {
    crate::web::stop();
}

/// The running server, with the current login code; None when it is off.
pub fn desktop_info() -> Option<DesktopInfo> {
    crate::web::info()
}

/// Turns auto-off on or off for the running server without restarting it.
pub fn desktop_set_auto_off(enabled: bool) -> Option<DesktopInfo> {
    crate::web::set_auto_off(enabled)
}

/// How the app looks on the phone now ("light", "dark", "warm" or "dracula"): the web page opens so too, until
/// another theme is picked on it.
pub fn desktop_set_look(look: String) {
    crate::web::set_look(&look);
}

/// Hosts added to the bypass list because an app rejected the certificate.
pub fn auto_bypassed_hosts() -> Vec<String> {
    ENGINE.auto_bypass.lock().hosts()
}

/// Tells the core where the CA is trusted now (`state` is any key that changes with the
/// certificate or its stores). When it differs from the last one, hosts that rejected the
/// certificate are tried again; returns true then. The list is otherwise kept across captures.
pub fn note_ca_trust(state: String) -> bool {
    ENGINE.note_ca_trust(&state)
}

/// Closes the open tunnels these apps have for want of trust in the certificate, so the apps
/// reconnect. Returns how many were closed.
pub fn close_auto_tunnels(packages: Vec<String>) -> u32 {
    ENGINE.close_auto_tunnels(&packages) as u32
}

/// Tries again the hosts that rejected the certificate: only `host`, only those of `package`.
pub fn forget_auto_bypass(host: Option<String>, package: Option<String>) {
    ENGINE.auto_bypass.lock().forget(package.as_deref(), host.as_deref());
}

// ---------------------------------------------------------------- intercept

/// Intercept settings and rules as the core has them.
pub fn intercept_get_settings() -> InterceptSettings {
    ENGINE.intercept.settings()
}

/// New intercept settings; values out of range are put in range (timer 3 to 120 s and the
/// limits). Turning intercept off lets every held request go unchanged. While it is on, QUIC is
/// blocked whatever `CoreSettings.block_quic` says. The end of capture turns it off.
pub fn intercept_set_settings(settings: InterceptSettings) -> Result<()> {
    ENGINE.intercept.set_settings(settings);
    Ok(())
}

/// The requests held now, oldest first, with the server's clock for the countdown.
pub fn intercept_list() -> InterceptState {
    ENGINE.intercept.list()
}

/// A held request in full, with its body from the hold's buffer (not the store's copy).
pub fn intercept_held_detail(hid: i64) -> Result<HeldDetail> {
    ENGINE.intercept.held_detail(hid).context("the request is no longer held")
}

/// Decides on a held request from the phone. The first decision wins: later ones get
/// AlreadyDecided (or Gone when the app went away). An invalid edit (Invalid) leaves it held.
pub fn intercept_decide(hid: i64, decision: InterceptDecision) -> DecideResult {
    ENGINE.intercept.decide(hid, decision.into(), DecidedBy::Phone)
}

/// Lets every held request go unchanged; returns how many.
pub fn intercept_release_all() -> u32 {
    ENGINE.intercept.release_all(false, DecidedBy::Phone)
}

/// The app's UI is in front: call about once a second while it is (resumed). Requests are held
/// only while someone watches; a heartbeat counts for three seconds.
#[flutter_rust_bridge::frb(sync)]
pub fn intercept_heartbeat() {
    ENGINE.intercept.heartbeat("phone");
}

// ---------------------------------------------------------------- mocks and rewrites

/// The rules with their hit counters. They are kept by the core in `<filesDir>/mocks.json`
/// and stay on across captures (only the `enabled` switch turns them all off).
pub fn mock_get_settings() -> MockSettings {
    ENGINE.mocks.settings()
}

/// Puts these rules in place of all of them, checked as a whole: an error names the rule and
/// changes nothing. Rules with id 0 get a new id. The body files of rules that are gone are
/// deleted. Returns the rules as kept (normalized, with counters).
pub fn mock_set_settings(settings: MockSettings) -> Result<MockSettings> {
    ENGINE.mocks.set_settings(settings).map_err(anyhow::Error::msg)
}

/// Checks one rule for the editor; None when it is valid, otherwise the error text.
pub fn mock_validate_rule(rule: MockRule) -> Option<String> {
    ENGINE.mocks.validate_rule(rule)
}

/// A draft Mock rule from a captured flow's response (not saved). A body over 1 MB is written to
/// a body file; that file is deleted in an hour unless a saved rule refers to it.
pub fn mock_rule_from_flow(flow_id: i64) -> Result<MockRule> {
    ENGINE.mocks.rule_from_flow(flow_id).map_err(anyhow::Error::msg)
}

/// The rules as JSON for another device: inline bodies inside, body files by reference only.
pub fn mock_export() -> String {
    ENGINE.mocks.export()
}

/// Adds the rules of an export after the present ones, or puts them in their place
/// (`replace`). Rules whose body file is not on this device are kept off and listed: their file
/// must be picked again.
pub fn mock_import(json: String, replace: bool) -> Result<MockImportResult> {
    ENGINE.mocks.import(&json, replace).map_err(anyhow::Error::msg)
}

/// Takes a file `Host.copyPickedFile` put in the mocks folder as a body file. Refuses a path
/// outside `<filesDir>/mocks` or a name that is not a body file id.
pub fn mock_adopt_file(path: String, name: String, mime: Option<String>) -> Result<MockFileRef> {
    ENGINE.mocks.adopt_file(&path, &name, mime).map_err(anyhow::Error::msg)
}

/// `<filesDir>/mocks`, where body files are.
pub fn mock_files_dir() -> Result<String> {
    let dir = ENGINE.mocks.files_dir().context("core_init was not called")?;
    Ok(dir.to_string_lossy().into_owned())
}

/// The switch is on and at least one rule is: show that mocks are active.
#[flutter_rust_bridge::frb(sync)]
pub fn mock_active() -> bool {
    ENGINE.mocks.active()
}

/// The revision of the rules: it changes whenever they change (on the phone, the web or by an
/// import), so a copy with another revision is stale. Counters do not change it.
#[flutter_rust_bridge::frb(sync)]
pub fn mock_revision() -> u64 {
    ENGINE.mocks.revision()
}

/// Sets the hit counter of one rule (or of all) back to zero.
pub fn mock_reset_hits(id: Option<u32>) {
    ENGINE.mocks.reset_hits(id)
}

/// Bypass patterns (set and automatic) that a rule's hosts would hit: those requests are never
/// decrypted, so the rule never applies to them. Empty when there is no conflict.
pub fn mock_bypass_conflicts(hosts: Vec<String>) -> Vec<String> {
    crate::mock::bypass_conflicts(&hosts)
}

// ---------------------------------------------------------------- collections

/// The collections of requests with what is in them, by name. They are kept by the core in
/// `<filesDir>/collections`, in Postman's format, whether or not anything is captured.
pub fn collections_list() -> Vec<CollectionInfo> {
    ENGINE.collections.list()
}

/// Changes whenever a collection does (on the phone or the web): a copy with another revision is
/// stale.
#[flutter_rust_bridge::frb(sync)]
pub fn collections_revision() -> u64 {
    ENGINE.collections.revision()
}

/// A new empty collection; returns its id.
pub fn collection_create(name: String) -> Result<String> {
    Ok(ENGINE.collections.create(&name)?)
}

pub fn collection_rename(id: String, name: String) -> Result<()> {
    Ok(ENGINE.collections.rename(&id, &name)?)
}

pub fn collection_delete(id: String) -> Result<()> {
    Ok(ENGINE.collections.delete(&id)?)
}

/// Adds the collection of a Postman file (v2.1 or v2.0, at most 20 MB).
pub fn collection_import(json: String) -> Result<CollectionInfo> {
    Ok(ENGINE.collections.import(&json)?)
}

/// The collection as a Postman v2.1 file; without `values` its variables are empty in there.
pub fn collection_export(id: String, values: bool) -> Result<String> {
    Ok(ENGINE.collections.export(&id, values)?)
}

/// Adds captured requests, each into the folder of its host. One that is there already (the same
/// method, URL and body) is not added again; flows that are not HTTP are left out. `variables` are
/// those of [`collection_propose`] that were chosen.
pub fn collection_add_flows(id: String, flow_ids: Vec<i64>, variables: Vec<VariableProposal>) -> Result<CollectionAdded> {
    Ok(ENGINE.collections.add_flows(&id, crate::collections::captured(&flow_ids), &variables)?)
}

/// What of these requests can be variables of the collection: the address, tokens, keys, ids.
pub fn collection_propose(id: String, flow_ids: Vec<i64>) -> Result<Vec<VariableProposal>> {
    Ok(ENGINE.collections.propose(&id, crate::collections::captured_in_order(&flow_ids))?)
}

/// The variables of a collection, each with the number of requests that have it.
pub fn collection_variables(id: String) -> Result<Vec<CollectionVariable>> {
    Ok(ENGINE.collections.variables(&id)?)
}

/// Puts these in the place of all the variables; a renamed one gets its new name in the requests.
pub fn collection_set_variables(id: String, variables: Vec<CollectionVariable>) -> Result<()> {
    Ok(ENGINE.collections.set_variables(&id, variables)?)
}

/// A request of a collection, ready to edit, with its variables as they are.
pub fn collection_item_compose(id: String, item: String) -> Result<CollectionRequest> {
    Ok(ENGINE.collections.item(&id, &item)?.into())
}

/// Saves a request into `item`, or as a new one into the folder of its host; returns its id.
/// All else the item has stays (auth, scripts, examples).
pub fn collection_item_save(id: String, item: Option<String>, name: Option<String>, request: CollectionRequest) -> Result<String> {
    match item {
        Some(item) => {
            ENGINE.collections.edit_item(&id, &item, name.as_deref(), Some(request.into()))?;
            Ok(item)
        }
        None => Ok(ENGINE.collections.add_request(&id, name.as_deref(), None, request.into())?),
    }
}

/// Renames a request or a folder.
pub fn collection_item_rename(id: String, item: String, name: String) -> Result<()> {
    Ok(ENGINE.collections.edit_item(&id, &item, Some(&name), None)?)
}

/// Deletes a request, or a folder with everything in it.
pub fn collection_item_delete(id: String, item: String) -> Result<()> {
    Ok(ENGINE.collections.delete_item(&id, &item)?)
}

/// The request as it is to be sent: the variables and the auth of the collection put in. An error
/// names the variables without a value.
pub fn collection_resolve(id: String, item: Option<String>, request: ComposeRequest) -> Result<ComposeRequest> {
    Ok(ENGINE.collections.resolve(&id, item.as_deref(), request)?)
}

#[allow(dead_code)]
fn part(response: bool) -> Part {
    if response {
        Part::Response
    } else {
        Part::Request
    }
}
