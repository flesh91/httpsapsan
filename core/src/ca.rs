//! Device certificate authority: created on first start, kept in the app's private files,
//! signs a leaf certificate for every intercepted host.

use std::collections::HashMap;
use std::net::IpAddr;
use std::path::{Path, PathBuf};
use std::sync::Arc;

use anyhow::{Context, Result};
use md5::{Digest, Md5};
use parking_lot::Mutex;
use rcgen::{
    BasicConstraints, CertificateParams, DistinguishedName, DnType, ExtendedKeyUsagePurpose, IsCa,
    Issuer, KeyPair, KeyUsagePurpose, SanType, SerialNumber,
};
use rustls::pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer};
use rustls::sign::CertifiedKey;
use time::{Duration, OffsetDateTime};

const CA_CERT_FILE: &str = "ca.crt.pem";
const CA_KEY_FILE: &str = "ca.key.pem";

/// How long a leaf certificate stays valid after it is made (with a day before): see leaf_for.
const LEAF_DAYS_AHEAD: i64 = 45;

pub struct CertAuthority {
    /// The certificate exactly as written to disk: this is what the user installs.
    pub cert_pem: String,
    pub cert_der: CertificateDer<'static>,
    /// Issuer used for signing (same subject and key as `cert_der`).
    issuer: Issuer<'static, KeyPair>,
    /// One key for all leaf certificates: generating a key per host costs more than it gives.
    leaf_key: KeyPair,
    leaf_signing_key: Arc<dyn rustls::sign::SigningKey>,
    /// What makes the leaf certificates pass certificate transparency on Android 17.
    ct: crate::ct::LocalLogs,
    /// Leaf certificates by host, with the time to issue a fresh one.
    cache: Mutex<HashMap<String, (Arc<CertifiedKey>, OffsetDateTime)>>,
    pub dir: PathBuf,
}

impl CertAuthority {
    pub fn load_or_create(dir: &Path) -> Result<Self> {
        std::fs::create_dir_all(dir).context("create CA directory")?;
        let cert_path = dir.join(CA_CERT_FILE);
        let key_path = dir.join(CA_KEY_FILE);

        let read = |cert_pem: Vec<u8>, key_pem: Vec<u8>| -> Result<_> {
            let (cert_pem, key_pem) = (String::from_utf8(cert_pem)?, String::from_utf8(key_pem)?);
            let cert_der = CertificateDer::from(pem_to_der(&cert_pem)?);
            Ok((Issuer::from_ca_cert_pem(&cert_pem, KeyPair::from_pem(&key_pem)?)?, cert_der, cert_pem))
        };
        let mut kept = None;
        if cert_path.exists() && key_path.exists() {
            // Files that cannot be read now may be fine the next time; the ones that make no
            // certificate never will, and without one the app does not start.
            match read(std::fs::read(&cert_path)?, std::fs::read(&key_path)?) {
                Ok(v) => kept = Some(v),
                Err(e) => log::error!("CA: {e:#}; making a new one"),
            }
        }
        let (issuer, cert_der, cert_pem) = match kept {
            Some(v) => v,
            None => {
                let (cert_pem, key_pem) = create(dir)?;
                read(cert_pem.into(), key_pem.into())?
            }
        };

        let leaf_key = KeyPair::generate()?;
        let leaf_signing_key = rustls::crypto::ring::sign::any_supported_type(&PrivateKeyDer::Pkcs8(
            PrivatePkcs8KeyDer::from(leaf_key.serialize_der()),
        ))
        .map_err(|e| anyhow::anyhow!("leaf key: {e}"))?;

        let ct = crate::ct::LocalLogs::load_or_create(dir, issuer_spki(&cert_der)?)?;

        Ok(Self {
            ct,
            cert_pem,
            cert_der,
            issuer,
            leaf_key,
            leaf_signing_key,
            cache: Mutex::new(HashMap::new()),
            dir: dir.to_path_buf(),
        })
    }

    /// Leaf certificate for a host name or an IP address.
    pub fn leaf_for(&self, host: &str) -> Result<Arc<CertifiedKey>> {
        let host = host.trim_end_matches('.').to_ascii_lowercase();
        let now = OffsetDateTime::now_utc();
        if let Some((found, renew)) = self.cache.lock().get(&host) {
            if now < *renew {
                return Ok(found.clone());
            }
        }
        let mut params = CertificateParams::default();
        let mut dn = DistinguishedName::new();
        dn.push(DnType::CommonName, host.clone());
        dn.push(DnType::OrganizationName, "HttpSapsan");
        params.distinguished_name = dn;
        params.subject_alt_names = vec![match host.parse::<IpAddr>() {
            Ok(ip) => SanType::IpAddress(ip),
            Err(_) => SanType::DnsName(host.clone().try_into()?),
        }];
        // Chromium (WebView, which takes our CA in the system store for a public root) refuses
        // leaf certificates valid for longer than 200 days from 15.03.2026, 100 from 15.03.2027
        // and 47 from 15.03.2029 (ERR_CERT_VALIDITY_TOO_LONG, SslError.SSL_INVALID in the app):
        // 46 days in all, a day of it back for clocks running late.
        params.not_before = now - Duration::days(1);
        params.not_after = now + Duration::days(LEAF_DAYS_AHEAD);
        params.serial_number = Some(SerialNumber::from(rand::random::<[u8; 16]>().to_vec()));
        params.key_usages = vec![KeyUsagePurpose::DigitalSignature];
        params.extended_key_usages = vec![ExtendedKeyUsagePurpose::ServerAuth];
        params.use_authority_key_identifier_extension = true;

        // Signed twice: the marks are made over the certificate without them, and then go into it.
        let bare = params.clone().signed_by(&self.leaf_key, &self.issuer)?;
        params.custom_extensions.push(self.ct.extension(bare.der(), now)?);
        let leaf = params.signed_by(&self.leaf_key, &self.issuer)?;
        let certified = Arc::new(CertifiedKey::new(
            vec![leaf.der().clone(), self.cert_der.clone()],
            self.leaf_signing_key.clone(),
        ));
        let mut cache = self.cache.lock();
        if cache.len() > 2048 {
            cache.clear();
        }
        cache.insert(host, (certified.clone(), now + Duration::days(LEAF_DAYS_AHEAD - 7)));
        Ok(certified)
    }

    /// OpenSSL `subject_hash_old`: the file name Android expects in its system CA store.
    pub fn subject_hash_old(&self) -> Result<String> {
        let (_, cert) = x509_parser::parse_x509_certificate(&self.cert_der)
            .map_err(|e| anyhow::anyhow!("parse CA: {e}"))?;
        let digest = Md5::digest(cert.tbs_certificate.subject.as_raw());
        let value = u32::from_le_bytes([digest[0], digest[1], digest[2], digest[3]]);
        Ok(format!("{value:08x}"))
    }

    pub fn common_name(&self) -> String {
        x509_parser::parse_x509_certificate(&self.cert_der)
            .ok()
            .and_then(|(_, c)| {
                c.subject()
                    .iter_common_name()
                    .next()
                    .and_then(|cn| cn.as_str().ok().map(str::to_owned))
            })
            .unwrap_or_default()
    }

    /// Throw the CA away and make a new one (the user has to install it again).
    pub fn regenerate(dir: &Path) -> Result<Self> {
        create(dir)?;
        crate::ct::LocalLogs::remove(dir);
        Self::load_or_create(dir)
    }
}

/// Makes a certificate and its key and puts them in the place of the ones in `dir`, which stay when
/// there is no room for the new. A pair broken off halfway has no certificate, so it is made again.
fn create(dir: &Path) -> Result<(String, String)> {
    let key = KeyPair::generate()?;
    let (cert_pem, key_pem) = (ca_params()?.self_signed(&key)?.pem(), key.serialize_pem());
    let (cert_path, key_path) = (dir.join(CA_CERT_FILE), dir.join(CA_KEY_FILE));
    let (new_cert, new_key) = (dir.join("ca.crt.new"), dir.join("ca.key.new"));
    let written = crate::disk::write_whole(&new_key, key_pem.as_bytes()).and_then(|()| {
        restrict_permissions(&new_key);
        crate::disk::write_whole(&new_cert, cert_pem.as_bytes())?;
        let _ = std::fs::remove_file(&cert_path);
        std::fs::rename(&new_key, &key_path)?;
        std::fs::rename(&new_cert, &cert_path)
    });
    if written.is_err() {
        let _ = std::fs::remove_file(&new_key);
        let _ = std::fs::remove_file(&new_cert);
    }
    written.context("save the certificate")?;
    Ok((cert_pem, key_pem))
}

fn ca_params() -> Result<CertificateParams> {
    let id: String = (0..6)
        .map(|_| char::from(b"ABCDEFGHJKLMNPQRSTUVWXYZ23456789"[rand::random::<usize>() % 32]))
        .collect();
    let mut params = CertificateParams::default();
    let mut dn = DistinguishedName::new();
    dn.push(DnType::CommonName, format!("HttpSapsan CA {id}"));
    dn.push(DnType::OrganizationName, "HttpSapsan");
    dn.push(DnType::OrganizationalUnitName, "Generated on this device");
    params.distinguished_name = dn;
    params.is_ca = IsCa::Ca(BasicConstraints::Unconstrained);
    params.key_usages = vec![
        KeyUsagePurpose::KeyCertSign,
        KeyUsagePurpose::CrlSign,
        KeyUsagePurpose::DigitalSignature,
    ];
    let now = OffsetDateTime::now_utc();
    params.not_before = now - Duration::days(2);
    params.not_after = now + Duration::days(3650);
    params.serial_number = Some(SerialNumber::from(rand::random::<[u8; 16]>().to_vec()));
    Ok(params)
}

fn pem_to_der(pem: &str) -> Result<Vec<u8>> {
    let (_, parsed) = x509_parser::pem::parse_x509_pem(pem.as_bytes())
        .map_err(|e| anyhow::anyhow!("CA PEM: {e}"))?;
    Ok(parsed.contents)
}

/// The public key of the CA as it stands in its certificate (SubjectPublicKeyInfo).
fn issuer_spki(cert: &CertificateDer<'_>) -> Result<Vec<u8>> {
    let (_, cert) = x509_parser::parse_x509_certificate(cert).map_err(|e| anyhow::anyhow!("parse CA: {e}"))?;
    Ok(cert.tbs_certificate.subject_pki.raw.to_vec())
}

pub(crate) fn restrict_permissions(path: &Path) {
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        let _ = std::fs::set_permissions(path, std::fs::Permissions::from_mode(0o600));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn creates_reloads_and_signs() {
        let dir = std::env::temp_dir().join(format!("httpsapsan-ca-{}", rand::random::<u32>()));
        let ca = CertAuthority::load_or_create(&dir).unwrap();
        let again = CertAuthority::load_or_create(&dir).unwrap();
        assert_eq!(ca.cert_pem, again.cert_pem);
        assert_eq!(ca.subject_hash_old().unwrap().len(), 8);
        let leaf = again.leaf_for("example.com").unwrap();
        assert_eq!(leaf.cert.len(), 2);
        again.leaf_for("10.0.0.1").unwrap();
        std::fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn a_broken_pair_is_made_again_and_a_new_one_leaves_nothing_behind() {
        let dir = std::env::temp_dir().join(format!("httpsapsan-ca-broken-{}", rand::random::<u32>()));
        let mut last = CertAuthority::load_or_create(&dir).unwrap().cert_pem;
        for file in [CA_KEY_FILE, CA_CERT_FILE] {
            for text in [&b""[..], b"half", &[0xab; 300]] {
                std::fs::write(dir.join(file), text).unwrap();
                let made = CertAuthority::load_or_create(&dir).unwrap();
                assert_ne!(made.cert_pem, last);
                made.leaf_for("example.com").unwrap();
                last = made.cert_pem;
                assert_eq!(CertAuthority::load_or_create(&dir).unwrap().cert_pem, last);
            }
        }
        let new = CertAuthority::regenerate(&dir).unwrap();
        assert_ne!(new.cert_pem, last);
        let mut names: Vec<_> = std::fs::read_dir(&dir).unwrap().map(|e| e.unwrap().file_name().into_string().unwrap()).collect();
        names.sort();
        assert_eq!(names, ["ca.crt.pem", "ca.key.pem", "ct-logs.txt", "ct.key.pem"]);
        std::fs::remove_dir_all(dir).unwrap();
    }
}
