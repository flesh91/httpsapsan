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

        let (cert_pem, issuer_key) = if cert_path.exists() && key_path.exists() {
            let cert_pem = std::fs::read_to_string(&cert_path)?;
            let key = KeyPair::from_pem(&std::fs::read_to_string(&key_path)?)?;
            (cert_pem, key)
        } else {
            let key = KeyPair::generate()?;
            let cert = ca_params()?.self_signed(&key)?;
            let pem = cert.pem();
            std::fs::write(&key_path, key.serialize_pem())?;
            std::fs::write(&cert_path, &pem)?;
            restrict_permissions(&key_path);
            (pem, key)
        };

        let issuer = Issuer::from_ca_cert_pem(&cert_pem, issuer_key)?;
        let cert_der = CertificateDer::from(pem_to_der(&cert_pem)?);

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
        let _ = std::fs::remove_file(dir.join(CA_CERT_FILE));
        let _ = std::fs::remove_file(dir.join(CA_KEY_FILE));
        crate::ct::LocalLogs::remove(dir);
        Self::load_or_create(dir)
    }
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
}
