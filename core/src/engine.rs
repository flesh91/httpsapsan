//! Global state of the capture engine.
// ring has no post-quantum key exchange; aws-lc-rs would add CMake and NASM to the Android build.
#![allow(deprecated)]

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::Arc;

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
}

/// How long a host stays on the automatic bypass list: a week.
const KEEP_S: u64 = 7 * 24 * 3600;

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
            // A time ahead of the clock (it was set back) counts as now, not as for ever.
            for (host, at) in saved["hosts"].as_object().into_iter().flatten() {
                let Some(at) = at.as_u64() else { continue };
                // Written before the list told apps apart: whose refusal it was is not known.
                if !host.contains(' ') {
                    continue;
                }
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
        let saved = serde_json::json!({ "ca_state": self.ca_state, "hosts": self.hosts });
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
        let before = self.hosts.len();
        self.hosts.retain(|k, _| keep(k));
        if self.hosts.len() != before {
            self.save();
        }
    }

    /// One more handshake the app dropped without an alert; returns how many in a row.
    pub fn note_drop(&mut self, package: &str, host: &str) -> u32 {
        let n = self.drops.entry(entry(package, host)).or_insert(0);
        *n += 1;
        *n
    }

    /// A handshake on `host` went through: earlier drops were not a refusal.
    pub fn note_ok(&mut self, package: &str, host: &str) {
        if !self.drops.is_empty() {
            self.drops.remove(&entry(package, host));
        }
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

#[cfg(test)]
mod auto_bypass_tests {
    use super::{AutoBypass, CaStore};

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
        std::fs::write(&file, format!(r#"{{"ca_state":null,"hosts":{{"app.a old.test":{},"app.a new.test":{},"app.a ahead.test":{},"before.test":9999999999}}}}"#, now - super::KEEP_S - 1, now - 60, now + 999_999)).unwrap();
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

    #[test]
    fn hosts_are_case_insensitive() {
        let mut list = AutoBypass::default();
        list.insert("app.a", "Mixed.Example.com");
        assert!(list.contains("app.a", "mixed.example.COM"));
        list.forget(None, Some("MIXED.example.com"));
        assert!(!list.contains("app.a", "mixed.example.com"));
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
