//! Global state of the capture engine.
// ring has no post-quantum key exchange; aws-lc-rs would add CMake and NASM to the Android build.
#![allow(deprecated)]

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::Arc;
use std::time::{Duration, Instant};

use once_cell::sync::Lazy;
use parking_lot::{Mutex, RwLock};
use rustls::pki_types::{CertificateDer, ServerName, UnixTime};
use rustls::{ClientConfig, DigitallySignedStruct, SignatureScheme};
use tokio::runtime::Runtime;
use tokio::sync::watch;

use crate::api::model::CoreSettings;
use crate::ca::CertAuthority;
use crate::store::FlowStore;

pub struct Engine {
    pub runtime: Runtime,
    pub ca: RwLock<Option<Arc<CertAuthority>>>,
    pub store: Arc<FlowStore>,
    pub settings: RwLock<CoreSettings>,
    pub auto_bypass: Mutex<AutoBypass>,
    /// Open tunnels to hosts on the automatic bypass list, per app, so they can be closed when
    /// the app comes to trust the certificate: apps keep a pooled connection (HTTP/2) for minutes,
    /// and only a new connection gets decrypted.
    auto_tunnels: Mutex<HashMap<u64, (String, watch::Sender<bool>)>>,
    next_tunnel: AtomicU64,
    next_offer: AtomicU64,
    pub running: Mutex<Option<watch::Sender<bool>>>,
    pub data_dir: RwLock<Option<PathBuf>>,
    pub dns_upstream: RwLock<String>,
    tls_client: RwLock<Option<Arc<ClientConfig>>>,
    /// Intercept settings, rules and the requests held now; next to the other settings, but
    /// set on their own (`intercept_set_settings`) and turned off at the end of every capture.
    pub intercept: crate::intercept::Intercept,
    /// Mock and rewrite rules; they stay on across captures (`mock_set_settings`).
    pub mocks: crate::mock::Mocks,
    /// Requests kept in Postman's format, with or without capture.
    pub collections: crate::collections::Collections,
    /// Security problems in what was captured, and what the user said of them.
    pub findings: crate::findings::Findings,
}

/// Where the HttpSapsan CA is trusted on the phone, by the app's last report.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum CaStore {
    /// Nothing reported yet (no app attached to this core).
    Unknown,
    /// In no store: no app trusts it.
    None,
    /// In the user store only: browsers and apps that allow user certificates trust it.
    User,
    /// In the system store: every app that does not pin trusts it.
    System,
    /// In the system store, but Android 17 does not know the transparency logs of this phone
    /// (ct.rs): apps built for it refuse the certificate, others trust it.
    NoLogs,
}

impl CaStore {
    /// The name the web client reads.
    pub fn name(self) -> &'static str {
        match self {
            CaStore::Unknown => "unknown",
            CaStore::None => "none",
            CaStore::User => "user",
            CaStore::System | CaStore::NoLogs => "system",
        }
    }
}

/// Hosts on which an app rejected the HttpSapsan certificate, tunnelled without decryption for that
/// app from then on. Per app: one that refuses says nothing about a browser on the same host.
///
/// The list belongs to one trust state of the CA (which certificate, and whether the user and
/// system stores hold it): a host that refused the certificate while only the user store had it
/// may accept it from the system store. So the list lasts across captures and runs of the app, and
/// is cleared only when that state changes, or when the user asks. A host stays [KEEP_S] at most:
/// then it is tried again, as its app may have changed.
#[derive(Default)]
pub struct AutoBypass {
    /// App and host (see [`entry`]) to when it was put on the list (Unix time, seconds).
    hosts: HashMap<String, u64>,
    /// Where the list is kept; None (tests, before `core_init`) keeps it in memory only.
    file: Option<PathBuf>,
    ca_state: Option<String>,
    /// Handshakes dropped by an app with no alert, per app and host, since its last good handshake.
    drops: HashMap<String, u32>,
    /// The connections open now on which our certificate is offered to an app, by number.
    offers: HashMap<u64, Offered>,
}

struct Offered {
    package: String,
    host: String,
    stage: Stage,
    /// Open beside one the app uses: given up, it says nothing about the certificate.
    spare: bool,
    /// How many were given up before it, when it decides whether those were refusals; or 0.
    before: u32,
}

enum Stage {
    /// The app has not seen the certificate yet.
    Opening,
    Shown(Instant),
    /// Since the app's first request.
    Used(Instant),
}

impl Offered {
    fn is(&self, package: &str, host: &str) -> bool {
        self.package == package && self.host.eq_ignore_ascii_case(host)
    }

    /// The app has the certificate and is about to use the connection or to give it up. One kept for
    /// longer with nothing sent was opened ahead of need.
    fn undecided(&self) -> bool {
        !self.spare && matches!(self.stage, Stage::Shown(at) if at.elapsed() < crate::proxy::unused_close_max())
    }
}

/// What a connection the app gave up without a word says of our certificate.
#[derive(Debug, PartialEq, Eq)]
pub enum GivenUp {
    /// Nothing: the app has not seen it.
    Unseen,
    /// Nothing: the app uses another one.
    Spare,
    /// So many in a row, which is no refusal so far.
    Counted(u32),
    /// So many in a row: the app refuses the certificate.
    Refused(u32),
}

/// Connections an app gives up in a row, with no alert and none used in between, before the host
/// is taken for refused.
pub const SILENT_REFUSAL_DROPS: u32 = 3;

/// For how long after the app began to use a connection the others it opens are taken for spare
/// ones. Not for as long as that one is open: an app may have two clients of which only one pins,
/// and the other's connection stays in use for minutes.
pub(crate) fn spare_max() -> Duration {
    Duration::from_secs(if cfg!(test) { 1 } else { 5 })
}

/// How long a host stays on the automatic bypass list: a week.
const KEEP_S: u64 = 7 * 24 * 3600;

/// Raised when it changes what counts as a refusal. A list kept under other rules is forgotten, as
/// after an update: some of its hosts may never have refused, and those that do are found again.
/// 2: up to 1.4.2 connections that say nothing of the certificate were refusals too
/// ([`GivenUp::Unseen`], [`GivenUp::Spare`]).
const RULES: u64 = 2;

/// The key of `host` for an app ("" when it is not known): "package host".
fn entry(package: &str, host: &str) -> String {
    format!("{package} {}", host.to_ascii_lowercase())
}

fn unix_now() -> u64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map_or(0, |d| d.as_secs())
}

impl AutoBypass {
    /// Reads the list kept in `data_dir` and keeps it there from now on. An unreadable file is an
    /// empty list: the hosts are found again. Hosts already listed in this run stay.
    pub fn load(&mut self, data_dir: &Path) {
        let file = data_dir.join("auto_bypass.json");
        if let Some(saved) = std::fs::read(&file).ok().and_then(|b| serde_json::from_slice::<serde_json::Value>(&b).ok()) {
            let now = unix_now();
            let hosts = saved["hosts"].as_object().filter(|_| saved["rules"] == RULES);
            // A time ahead of the clock (it was set back) counts as now, not as for ever.
            for (host, at) in hosts.into_iter().flatten() {
                let Some(at) = at.as_u64() else { continue };
                if at.saturating_add(KEEP_S) > now {
                    self.hosts.entry(host.clone()).or_insert(at.min(now));
                }
            }
            if self.ca_state.is_none() {
                self.ca_state = saved["ca_state"].as_str().map(str::to_string);
            }
        }
        self.file = Some(file);
    }

    /// Writes the list whole to a new file that then takes the old one's place.
    fn save(&self) {
        let Some(file) = &self.file else { return };
        let saved = serde_json::json!({ "rules": RULES, "ca_state": self.ca_state, "hosts": self.hosts });
        let tmp = file.with_extension("json.tmp");
        let done = serde_json::to_vec(&saved)
            .map_err(std::io::Error::from)
            .and_then(|b| std::fs::write(&tmp, b))
            .and_then(|()| std::fs::rename(&tmp, file));
        if let Err(e) = done {
            log::warn!("the automatic bypass list was not saved: {e}");
        }
    }

    pub fn contains(&self, package: &str, host: &str) -> bool {
        self.hosts.contains_key(&entry(package, host))
    }

    pub fn insert(&mut self, package: &str, host: &str) {
        if let std::collections::hash_map::Entry::Vacant(e) = self.hosts.entry(entry(package, host)) {
            e.insert(unix_now());
            self.save();
        }
    }

    /// Tries again `host` (every host when None) in `package` (every app when None); the earlier
    /// dropped handshakes no longer count.
    pub fn forget(&mut self, package: Option<&str>, host: Option<&str>) {
        let host = host.map(str::to_ascii_lowercase);
        let keep = |key: &String| {
            let (p, h) = key.split_once(' ').unwrap_or(("", key));
            package.is_some_and(|x| x != p) || host.as_ref().is_some_and(|x| x != h)
        };
        self.drops.retain(|k, _| keep(k));
        for o in self.offers.values_mut().filter(|o| !keep(&entry(&o.package, &o.host))) {
            o.before = 0;
        }
        let before = self.hosts.len();
        self.hosts.retain(|k, _| keep(k));
        if self.hosts.len() != before {
            self.save();
        }
    }

    /// One more handshake the app dropped without an alert; returns how many in a row.
    fn note_drop(&mut self, package: &str, host: &str) -> u32 {
        let n = self.drops.entry(entry(package, host)).or_insert(0);
        *n += 1;
        *n
    }

    /// A handshake on `host` went through: earlier drops were not a refusal.
    fn note_ok(&mut self, package: &str, host: &str) {
        if !self.drops.is_empty() {
            self.drops.remove(&entry(package, host));
        }
    }

    fn offer(&mut self, id: u64, package: &str, host: &str) {
        let spare = self
            .offers
            .values()
            .any(|o| o.is(package, host) && matches!(o.stage, Stage::Used(at) if at.elapsed() < spare_max()));
        let (package, host) = (package.to_string(), host.to_string());
        self.offers.insert(id, Offered { package, host, stage: Stage::Opening, spare, before: 0 });
    }

    fn shown(&mut self, id: u64) {
        if let Some(o) = self.offers.get_mut(&id) {
            o.stage = Stage::Shown(Instant::now());
        }
    }

    fn used(&mut self, id: u64) {
        let Some(mut used) = self.offers.remove(&id) else { return };
        for other in self.offers.values_mut().filter(|o| o.is(&used.package, &used.host)) {
            other.spare = true;
        }
        self.note_ok(&used.package, &used.host);
        used.stage = Stage::Used(Instant::now());
        self.offers.insert(id, used);
    }

    /// An app that pins certificates gives up every connection, so a few in a row are a refusal.
    ///
    /// Spare ones do not count. For requests that start together an HTTP/2 client (OkHttp,
    /// Chromium) opens a connection each, keeps the first and closes the rest at once, often before
    /// its first request is out. So a full count is no refusal yet while the app has others
    /// undecided: it goes over to them, and either one is used or the last is given up as well.
    fn given_up(&mut self, id: u64) -> GivenUp {
        let Some(gone) = self.offers.remove(&id).filter(|o| !o.spare) else { return GivenUp::Spare };
        if matches!(gone.stage, Stage::Opening) {
            return GivenUp::Unseen;
        }
        let drops = match gone.before {
            0 => self.note_drop(&gone.package, &gone.host),
            n => n + 1,
        };
        if drops < SILENT_REFUSAL_DROPS {
            return GivenUp::Counted(drops);
        }
        let mut goes_over = false;
        for other in self.offers.values_mut().filter(|o| o.is(&gone.package, &gone.host) && o.undecided()) {
            // Once only: an app that tries again and again always has one more open.
            if gone.before == 0 || other.before > 0 {
                other.before = drops;
                goes_over = true;
            }
        }
        if !goes_over {
            return GivenUp::Refused(drops);
        }
        self.drops.remove(&entry(&gone.package, &gone.host));
        GivenUp::Counted(drops)
    }

    /// Where the CA is trusted, by the last state recorded.
    pub fn ca_store(&self) -> CaStore {
        let Some((_, stores)) = self.ca_state.as_deref().and_then(|s| s.split_once(':')) else {
            return CaStore::Unknown;
        };
        let has = |name: &str| stores.split(',').any(|x| x == name);
        if has("system") && has("no-logs") {
            CaStore::NoLogs
        } else if has("system") {
            CaStore::System
        } else if has("user") {
            CaStore::User
        } else {
            CaStore::None
        }
    }

    /// The hosts, whatever the app, sorted.
    pub fn hosts(&self) -> Vec<String> {
        let mut v: Vec<String> = self.hosts.keys().filter_map(|k| Some(k.split_once(' ')?.1.to_string())).collect();
        v.sort();
        v.dedup();
        v
    }

    /// Records the CA's trust state, a key from the app: `<subject hash>:<stores>`, the stores a
    /// comma list of `user` and `system`. A change from the state recorded before clears the list
    /// and returns true; the first state only is recorded (the list was filled under no known
    /// state, which keeps it).
    pub fn note_ca_state(&mut self, state: &str) -> bool {
        if self.ca_state.as_deref() == Some(state) {
            return false;
        }
        let changed = self.ca_state.is_some();
        self.ca_state = Some(state.to_string());
        let mut cleared = false;
        if changed {
            self.drops.clear();
            self.offers.values_mut().for_each(|o| o.before = 0);
            cleared = !self.hosts.is_empty();
            self.hosts.clear();
        }
        self.save();
        cleared
    }
}

pub static ENGINE: Lazy<Engine> = Lazy::new(|| {
    let _ = rustls::crypto::ring::default_provider().install_default();
    Engine {
        runtime: tokio::runtime::Builder::new_multi_thread()
            .worker_threads(4)
            .thread_name("httpsapsan")
            .enable_all()
            .build()
            .expect("tokio runtime"),
        ca: RwLock::new(None),
        store: Arc::new(FlowStore::new()),
        settings: RwLock::new(CoreSettings::default()),
        auto_bypass: Mutex::new(AutoBypass::default()),
        auto_tunnels: Mutex::new(HashMap::new()),
        next_tunnel: AtomicU64::new(1),
        next_offer: AtomicU64::new(1),
        running: Mutex::new(None),
        data_dir: RwLock::new(None),
        dns_upstream: RwLock::new("1.1.1.1".into()),
        tls_client: RwLock::new(None),
        intercept: crate::intercept::Intercept::new(),
        mocks: crate::mock::Mocks::new(),
        collections: crate::collections::Collections::new(),
        findings: crate::findings::Findings::default(),
    }
});

impl Engine {
    pub fn ca(&self) -> Option<Arc<CertAuthority>> {
        self.ca.read().clone()
    }

    pub fn is_bypassed(&self, package: &str, host: &str) -> bool {
        self.is_auto_bypassed(package, host) || self.is_user_bypassed(host)
    }

    /// The host matches the user's own bypass list.
    pub fn is_user_bypassed(&self, host: &str) -> bool {
        let host = host.to_ascii_lowercase();
        self.settings.read().bypass_hosts.iter().any(|p| glob_match(&p.to_ascii_lowercase(), &host))
    }

    /// False only when "scope only" is on and the host matches no scope pattern.
    pub fn should_record(&self, host: &str) -> bool {
        let settings = self.settings.read();
        if !settings.scope_only || settings.scope_hosts.is_empty() {
            return true;
        }
        let host = host.to_ascii_lowercase();
        settings.scope_hosts.iter().any(|p| {
            let p = p.trim().to_ascii_lowercase();
            // "example.com" also covers its subdomains.
            glob_match(&p, &host) || (!p.contains('*') && host.ends_with(&format!(".{p}")))
        })
    }

    /// Drop UDP to port 443: by the setting, and always while intercept is on (rules would never
    /// see QUIC traffic).
    pub fn block_quic(&self) -> bool {
        // Rules never see QUIC: while intercept or mocks are on, apps fall back to TCP.
        self.settings.read().block_quic || self.intercept.enabled() || self.mocks.active()
    }

    pub fn is_auto_bypassed(&self, package: &str, host: &str) -> bool {
        self.auto_bypass.lock().contains(package, host)
    }

    /// Records where the CA is trusted now ([`AutoBypass::note_ca_state`]). A change also closes the
    /// tunnels that were there for want of trust: a browser keeps one for minutes, and would show
    /// nothing long after the certificate was installed.
    pub fn note_ca_trust(&self, state: &str) -> bool {
        let (changed, cleared) = {
            let mut list = self.auto_bypass.lock();
            let changed = list.ca_state.as_deref().is_some_and(|s| s != state);
            (changed, list.note_ca_state(state))
        };
        if changed {
            for (_, tx) in self.auto_tunnels.lock().values() {
                let _ = tx.send(true);
            }
        }
        cleared
    }

    /// Registers a tunnel of `package` that is there because the app refused our certificate, or
    /// would; it is closed when its receiver changes. The guard unregisters it.
    pub fn register_auto_tunnel(&self, package: &str) -> (AutoTunnelGuard, watch::Receiver<bool>) {
        let (tx, rx) = watch::channel(false);
        let id = self.next_tunnel.fetch_add(1, Ordering::Relaxed);
        self.auto_tunnels.lock().insert(id, (package.to_string(), tx));
        (AutoTunnelGuard(id), rx)
    }

    /// Closes such tunnels of these apps. Returns how many.
    pub fn close_auto_tunnels(&self, packages: &[String]) -> usize {
        let tunnels = self.auto_tunnels.lock();
        let mut n = 0;
        for (package, tx) in tunnels.values() {
            if packages.iter().any(|p| p == package) {
                let _ = tx.send(true);
                n += 1;
            }
        }
        n
    }

    /// Our certificate is going to be offered to `package` on a connection to `host`.
    pub fn offer(&self, package: &str, host: &str) -> Offer {
        let id = self.next_offer.fetch_add(1, Ordering::Relaxed);
        self.auto_bypass.lock().offer(id, package, host);
        Offer(id)
    }

    pub fn add_auto_bypass(&self, package: &str, host: &str) {
        if self.settings.read().auto_bypass {
            self.auto_bypass.lock().insert(package, host);
        }
    }

    /// TLS client settings for connections to real servers, with the client's ALPN list.
    pub fn tls_client(&self, alpn: Vec<Vec<u8>>) -> Arc<ClientConfig> {
        let base = {
            let cached = self.tls_client.read().clone();
            match cached {
                Some(c) => c,
                None => {
                    let built = Arc::new(build_client_config(self.settings.read().upstream_insecure));
                    *self.tls_client.write() = Some(built.clone());
                    built
                }
            }
        };
        let mut cfg = (*base).clone();
        cfg.alpn_protocols = alpn;
        Arc::new(cfg)
    }

    pub fn apply_settings(&self, settings: CoreSettings) {
        self.store
            .body_limit
            .store(settings.body_limit, std::sync::atomic::Ordering::Relaxed);
        let (keep_history, find_problems) = (settings.keep_history, settings.find_problems);
        *self.settings.write() = settings;
        *self.tls_client.write() = None;
        if let Some(dir) = self.data_dir.read().clone() {
            self.store.set_history(&dir, keep_history);
            self.store.keep_steps(&dir, keep_history);
        }
        self.findings.set_on(&self.store, find_problems);
    }
}

fn build_client_config(insecure: bool) -> ClientConfig {
    let builder = ClientConfig::builder();
    let mut cfg = if insecure {
        builder
            .dangerous()
            .with_custom_certificate_verifier(Arc::new(NoVerify))
            .with_no_client_auth()
    } else {
        let mut roots = rustls::RootCertStore::empty();
        roots.extend(webpki_roots::TLS_SERVER_ROOTS.iter().cloned());
        builder.with_root_certificates(roots).with_no_client_auth()
    };
    cfg.enable_sni = true;
    cfg
}

/// Simple `*` glob: `*.example.com`, `api.*`, `*`.
pub fn glob_match(pattern: &str, text: &str) -> bool {
    if pattern == "*" {
        return true;
    }
    let parts: Vec<&str> = pattern.split('*').collect();
    if parts.len() == 1 {
        return pattern == text;
    }
    let mut pos = 0;
    for (i, part) in parts.iter().enumerate() {
        if part.is_empty() {
            continue;
        }
        if i == 0 {
            if !text.starts_with(part) {
                return false;
            }
            pos = part.len();
        } else if i == parts.len() - 1 {
            return text.len() >= pos + part.len() && text.ends_with(part);
        } else {
            match text[pos..].find(part) {
                Some(found) => pos += found + part.len(),
                None => return false,
            }
        }
    }
    true
}

#[derive(Debug)]
struct NoVerify;

impl rustls::client::danger::ServerCertVerifier for NoVerify {
    fn verify_server_cert(
        &self,
        _: &CertificateDer<'_>,
        _: &[CertificateDer<'_>],
        _: &ServerName<'_>,
        _: &[u8],
        _: UnixTime,
    ) -> Result<rustls::client::danger::ServerCertVerified, rustls::Error> {
        Ok(rustls::client::danger::ServerCertVerified::assertion())
    }
    fn verify_tls12_signature(
        &self,
        _: &[u8],
        _: &CertificateDer<'_>,
        _: &DigitallySignedStruct,
    ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        Ok(rustls::client::danger::HandshakeSignatureValid::assertion())
    }
    fn verify_tls13_signature(
        &self,
        _: &[u8],
        _: &CertificateDer<'_>,
        _: &DigitallySignedStruct,
    ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        Ok(rustls::client::danger::HandshakeSignatureValid::assertion())
    }
    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        rustls::crypto::ring::default_provider()
            .signature_verification_algorithms
            .supported_schemes()
    }
}

#[cfg(test)]
mod tests {
    use super::{glob_match, ENGINE};
    use crate::api::model::CoreSettings;

    #[test]
    fn scope() {
        assert!(ENGINE.should_record("anything.com"), "no scope: record all");
        ENGINE.apply_settings(CoreSettings {
            scope_hosts: vec!["shop.co.example".into(), "*.links.example".into()],
            scope_only: true,
            ..Default::default()
        });
        assert!(ENGINE.should_record("shop.co.example"));
        assert!(ENGINE.should_record("ws.shop.co.example"));
        assert!(ENGINE.should_record("api2.links.example"));
        assert!(!ENGINE.should_record("graph.other.example"));
        assert!(!ENGINE.should_record("evilshop.co.example"));
        ENGINE.apply_settings(CoreSettings::default());
    }

    #[test]
    fn globs() {
        assert!(glob_match("*.example.com", "api.example.com"));
        assert!(!glob_match("*.example.com", "example.org"));
        assert!(glob_match("api.*", "api.example.com"));
        assert!(glob_match("a*c*e", "abcde"));
        assert!(glob_match("example.com", "example.com"));
    }
}

/// Takes a tunnel off the list of closable ones when it ends.
pub struct AutoTunnelGuard(u64);

impl Drop for AutoTunnelGuard {
    fn drop(&mut self) {
        ENGINE.auto_tunnels.lock().remove(&self.0);
    }
}

/// Our certificate offered to an app: one connection, from before the server is asked until it ends.
pub struct Offer(u64);

impl Offer {
    /// The certificate goes to the app.
    pub fn shown(&self) {
        ENGINE.auto_bypass.lock().shown(self.0);
    }

    /// The app uses the connection: neither those it gave up before nor the others it has open now
    /// are refusals.
    pub fn used(&self) {
        ENGINE.auto_bypass.lock().used(self.0);
    }

    /// The app gave the connection up without a word: it dropped the handshake with no alert, or
    /// closed the connection right after it with nothing sent.
    pub fn given_up(&self) -> GivenUp {
        ENGINE.auto_bypass.lock().given_up(self.0)
    }
}

impl Drop for Offer {
    fn drop(&mut self) {
        ENGINE.auto_bypass.lock().offers.remove(&self.0);
    }
}

#[cfg(test)]
mod auto_bypass_tests {
    use super::{spare_max, AutoBypass, CaStore, GivenUp, Stage, SILENT_REFUSAL_DROPS};
    use crate::proxy::unused_close_max;
    use std::time::Instant;

    #[test]
    fn tells_the_three_trust_states_apart() {
        let mut list = AutoBypass::default();
        assert_eq!(list.ca_store(), CaStore::Unknown);
        // Regenerated or removed: in no store at all, not "the user store".
        list.note_ca_state("abcd1234:");
        assert_eq!(list.ca_store(), CaStore::None);
        list.note_ca_state("abcd1234:user");
        assert_eq!(list.ca_store(), CaStore::User);
        list.note_ca_state("abcd1234:system");
        assert_eq!(list.ca_store(), CaStore::System);
        // Android 17 does not know the logs; without the system store that says nothing.
        list.note_ca_state("abcd1234:system,no-logs");
        assert_eq!(list.ca_store(), CaStore::NoLogs);
        list.note_ca_state("abcd1234:user,no-logs");
        assert_eq!(list.ca_store(), CaStore::User);
    }

    #[test]
    fn lasts_until_the_ca_state_changes() {
        let mut list = AutoBypass::default();
        list.insert("app.a", "API.example.com");
        // The first state is only recorded: hosts that refused before it are kept.
        assert!(!list.note_ca_state("abcd1234:user"));
        assert!(list.contains("app.a", "api.example.com"));
        // A new capture with the same state keeps the list.
        assert!(!list.note_ca_state("abcd1234:user"));
        assert!(list.contains("app.a", "api.example.com"));
        assert_eq!(list.ca_store(), CaStore::User);
        // Installed in the system store: hosts are tried again.
        assert!(list.note_ca_state("abcd1234:user,system"));
        assert_eq!(list.ca_store(), CaStore::System);
        assert!(!list.contains("app.a", "api.example.com"));
        assert!(list.hosts().is_empty());
    }

    #[test]
    fn a_new_ca_clears_the_list() {
        let mut list = AutoBypass::default();
        list.note_ca_state("abcd1234:user");
        list.insert("app.a", "b.example.com");
        list.insert("app.a", "a.example.com");
        assert_eq!(list.hosts(), vec!["a.example.com", "b.example.com"]);
        assert!(list.note_ca_state("ffff0000:"));
        assert!(list.hosts().is_empty());
        // Nothing to clear: no change reported.
        assert!(!list.note_ca_state("ffff0000:user"));
    }

    #[test]
    fn outlives_a_restart_for_a_week() {
        let dir = std::env::temp_dir().join(format!("httpsapsan-bypass-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let load = || {
            let mut l = AutoBypass::default();
            l.load(&dir);
            l
        };
        let mut list = load();
        assert!(list.hosts().is_empty());
        list.note_ca_state("abcd1234:system");
        list.insert("app.a", "a.example.com");
        list.insert("app.a", "b.example.com");
        list.forget(None, Some("b.example.com"));
        let mut next = load();
        assert_eq!(next.hosts(), vec!["a.example.com"]);
        // The certificate changed while the app was closed: tried again.
        assert_eq!(next.ca_store(), CaStore::System);
        assert!(next.note_ca_state("ffff0000:system"));
        assert!(load().hosts().is_empty());
        // Older than a week: tried again. From a clock since set back: kept, a week from now.
        let now = super::unix_now();
        let file = dir.join("auto_bypass.json");
        std::fs::write(&file, format!(r#"{{"rules":{},"ca_state":null,"hosts":{{"app.a old.test":{},"app.a new.test":{},"app.a ahead.test":{}}}}}"#, super::RULES, now - super::KEEP_S - 1, now - 60, now + 999_999)).unwrap();
        assert_eq!(load().hosts(), vec!["ahead.test", "new.test"]);
        assert!(load().hosts["app.a ahead.test"] <= super::unix_now());
        // Unreadable: an empty list, and it is kept again from the next host on.
        std::fs::write(&file, "{").unwrap();
        let mut list = load();
        assert!(list.hosts().is_empty());
        list.insert("app.a", "c.example.com");
        assert_eq!(load().hosts(), vec!["c.example.com"]);
        std::fs::remove_dir_all(&dir).unwrap();
    }

    /// Versions up to 1.4.2 listed hosts that never refused: an update frees them all, once.
    #[test]
    fn a_list_kept_under_other_rules_is_forgotten() {
        let dir = std::env::temp_dir().join(format!("httpsapsan-rules-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let file = dir.join("auto_bypass.json");
        let load = || {
            let mut l = AutoBypass::default();
            l.load(&dir);
            l
        };
        // As 1.4.2 writes it, with a host from before the list told apps apart.
        let now = super::unix_now();
        std::fs::write(&file, format!(r#"{{"ca_state":"abcd1234:system","hosts":{{"app.a cdn.test":{now},"before.test":{now}}}}}"#)).unwrap();
        let mut list = load();
        assert!(list.hosts().is_empty());
        // Where the certificate is trusted is still known.
        assert_eq!(list.ca_store(), CaStore::System);
        assert!(!list.note_ca_state("abcd1234:system"));
        // What refuses from now on is kept.
        list.insert("app.a", "pinned.test");
        assert_eq!(load().hosts(), vec!["pinned.test"]);
        std::fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn hosts_are_case_insensitive() {
        let mut list = AutoBypass::default();
        list.insert("app.a", "Mixed.Example.com");
        assert!(list.contains("app.a", "mixed.example.COM"));
        list.forget(None, Some("MIXED.example.com"));
        assert!(!list.contains("app.a", "mixed.example.com"));
    }

    /// Connections of an app that it has been shown our certificate on.
    fn shown(list: &mut AutoBypass, app: &str, ids: std::ops::Range<u64>) {
        for id in ids {
            list.offer(id, app, "x.test");
            list.shown(id);
        }
    }

    #[test]
    fn connections_given_up_beside_one_in_use_are_spare() {
        let mut list = AutoBypass::default();
        shown(&mut list, "app.a", 0..3);
        // Given up before the other is used: counted, and forgiven when it is.
        assert_eq!(list.given_up(0), GivenUp::Counted(1));
        list.used(1);
        assert_eq!(list.given_up(2), GivenUp::Spare);
        // Opened while it is in use: spare for a while, whatever the letters of the host.
        list.offer(3, "app.a", "X.Test");
        assert_eq!(list.given_up(3), GivenUp::Spare);
        // Another app's, or another host's, is not.
        shown(&mut list, "app.b", 4..5);
        list.offer(5, "app.a", "y.test");
        list.shown(5);
        assert_eq!(list.given_up(4), GivenUp::Counted(1));
        assert_eq!(list.given_up(5), GivenUp::Counted(1));
        // In use for long: it may belong to another client of the app.
        list.offers.get_mut(&1).unwrap().stage = Stage::Used(Instant::now() - spare_max());
        shown(&mut list, "app.a", 6..9);
        assert_eq!(list.given_up(6), GivenUp::Counted(1));
        assert_eq!(list.given_up(7), GivenUp::Counted(2));
        assert_eq!(list.given_up(8), GivenUp::Refused(3));
    }

    /// Cancelled while the server was asked: neither a refusal nor a sign that the others were none.
    #[test]
    fn a_connection_closed_before_the_certificate_came_says_nothing() {
        let mut list = AutoBypass::default();
        for id in 0..SILENT_REFUSAL_DROPS {
            list.offer(id.into(), "app.a", "x.test");
            assert_eq!(list.given_up(id.into()), GivenUp::Unseen);
        }
        assert!(list.drops.is_empty());
        shown(&mut list, "app.a", 10..12);
        assert_eq!(list.given_up(10), GivenUp::Counted(1));
        assert_eq!(list.given_up(11), GivenUp::Counted(2));
        list.offer(12, "app.a", "x.test");
        assert_eq!(list.given_up(12), GivenUp::Unseen);
        shown(&mut list, "app.a", 13..14);
        assert_eq!(list.given_up(13), GivenUp::Refused(3));
    }

    #[test]
    fn a_full_count_waits_for_the_connections_still_undecided() {
        // One is used in the end: none of the others was refused.
        let mut list = AutoBypass::default();
        shown(&mut list, "app.a", 0..6);
        for (id, n) in (1..6).zip(1..) {
            assert_eq!(list.given_up(id), GivenUp::Counted(n));
        }
        list.used(0);
        assert!(list.drops.is_empty());

        // The last one is given up as well: a refusal.
        let mut list = AutoBypass::default();
        shown(&mut list, "app.a", 0..5);
        for (id, n) in (0..4).zip(1..) {
            assert_eq!(list.given_up(id), GivenUp::Counted(n));
        }
        assert_eq!(list.given_up(4), GivenUp::Refused(5));

        // An app that opens the next connection before it gives up the last one always has one
        // undecided: only those open when the count was full are waited for.
        let mut list = AutoBypass::default();
        shown(&mut list, "app.a", 0..2);
        for id in 0..SILENT_REFUSAL_DROPS {
            assert_eq!(list.given_up(id.into()), GivenUp::Counted(id + 1));
            shown(&mut list, "app.a", u64::from(id) + 2..u64::from(id) + 3);
        }
        assert_eq!(list.given_up(3), GivenUp::Refused(4));
    }

    #[test]
    fn a_full_count_is_forgotten_with_the_list() {
        let full = || {
            let mut list = AutoBypass::default();
            list.note_ca_state("abcd1234:user");
            shown(&mut list, "app.a", 0..4);
            for (id, n) in (0..3).zip(1..) {
                assert_eq!(list.given_up(id), GivenUp::Counted(n));
            }
            list
        };
        let mut list = full();
        list.forget(Some("app.b"), None);
        assert_eq!(list.given_up(3), GivenUp::Refused(4));
        let mut list = full();
        list.forget(Some("app.a"), Some("X.test"));
        assert_eq!(list.given_up(3), GivenUp::Counted(1));
        let mut list = full();
        list.note_ca_state("abcd1234:system");
        assert_eq!(list.given_up(3), GivenUp::Counted(1));
    }

    #[test]
    fn a_connection_opened_ahead_of_need_decides_nothing() {
        // Kept for a while with nothing sent: not waited for.
        let mut list = AutoBypass::default();
        shown(&mut list, "app.a", 0..4);
        list.offers.get_mut(&0).unwrap().stage = Stage::Shown(Instant::now() - unused_close_max());
        assert_eq!(list.given_up(1), GivenUp::Counted(1));
        assert_eq!(list.given_up(2), GivenUp::Counted(2));
        assert_eq!(list.given_up(3), GivenUp::Refused(3));

        // Waited for, and then closed late and unused: the count is gone with it, so the spare
        // connections of the next requests do not end it.
        let mut list = AutoBypass::default();
        shown(&mut list, "app.a", 0..4);
        for (id, n) in (1..4).zip(1..) {
            assert_eq!(list.given_up(id), GivenUp::Counted(n));
        }
        list.offers.remove(&0);
        shown(&mut list, "app.a", 4..8);
        for (id, n) in (5..8).zip(1..) {
            assert_eq!(list.given_up(id), GivenUp::Counted(n));
        }
        list.used(4);
        assert!(list.drops.is_empty());
    }

    #[test]
    fn one_apps_refusal_is_not_anothers() {
        let mut list = AutoBypass::default();
        list.insert("app.a", "x.test");
        assert!(!list.contains("app.b", "x.test"));
        assert!(!list.contains("", "x.test"));
        list.insert("app.b", "x.test");
        list.insert("app.b", "y.test");
        assert_eq!(list.hosts(), vec!["x.test", "y.test"]);
        assert_eq!(list.note_drop("app.a", "z.test"), 1);
        assert_eq!(list.note_drop("app.b", "z.test"), 1);
        // An app's own hosts, and nobody else's.
        list.forget(Some("app.b"), None);
        assert!(list.contains("app.a", "x.test"));
        assert_eq!(list.hosts(), vec!["x.test"]);
        assert_eq!(list.note_drop("app.a", "z.test"), 2);
        assert_eq!(list.note_drop("app.b", "z.test"), 1);
        list.insert("app.b", "x.test");
        list.forget(Some("app.b"), Some("X.test"));
        assert!(list.contains("app.a", "x.test") && !list.contains("app.b", "x.test"));
        list.forget(None, None);
        assert!(list.hosts().is_empty());
    }
}

#[cfg(test)]
mod auto_tunnel_tests {
    use super::ENGINE;

    #[test]
    fn closes_only_the_given_apps_tunnels() {
        let _s = crate::intercept::TEST_SERIAL.blocking_lock();
        let (a_guard, a) = ENGINE.register_auto_tunnel("test.app.a");
        let (_b_guard, b) = ENGINE.register_auto_tunnel("test.app.b");
        assert_eq!(ENGINE.close_auto_tunnels(&["test.app.a".to_string()]), 1);
        assert!(*a.borrow());
        assert!(!*b.borrow());
        drop(a_guard);
        // A finished tunnel is gone from the list.
        assert_eq!(ENGINE.close_auto_tunnels(&["test.app.a".to_string()]), 0);
    }

    #[test]
    fn a_change_of_trust_closes_them() {
        let _s = crate::intercept::TEST_SERIAL.blocking_lock();
        *ENGINE.auto_bypass.lock() = Default::default();
        ENGINE.note_ca_trust("abcd1234:");
        let (_guard, rx) = ENGINE.register_auto_tunnel("test.app.c");
        ENGINE.note_ca_trust("abcd1234:");
        assert!(!*rx.borrow());
        ENGINE.note_ca_trust("abcd1234:user");
        assert!(*rx.borrow());
        *ENGINE.auto_bypass.lock() = Default::default();
    }
}
