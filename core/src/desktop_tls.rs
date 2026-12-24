//! The certificate the desktop mode's page is served with over Wi-Fi.
//!
//! It vouches for itself and has nothing to do with the certificate authority of ca.rs: a browser
//! warns about it once, and the phone shows its SHA-256 fingerprint to compare with. It cannot
//! sign other certificates, so whoever takes its key from the phone gets this page and no other
//! site. Kept on disk, or the browser would warn after every start.

use std::io::Write;
use std::path::Path;
use std::sync::Arc;

use anyhow::{Context, Result};
use rcgen::{CertificateParams, DistinguishedName, DnType, ExtendedKeyUsagePurpose, IsCa, KeyPair, KeyUsagePurpose, SerialNumber};
use ring::digest::{digest, SHA256};
use rustls::pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer};
use time::{Duration, OffsetDateTime};
use tokio_rustls::TlsAcceptor;

const CERT_FILE: &str = "page.crt.der";
const KEY_FILE: &str = "page.key.der";
/// Safari takes no server certificate valid for longer than 825 days.
const DAYS: i64 = 800;
/// A new one is made when this little is left at a start.
const RENEW_DAYS: i64 = 30;

pub struct DesktopTls {
    pub acceptor: TlsAcceptor,
    /// SHA-256 of the certificate, 64 lowercase hex digits: what a browser shows for it.
    pub fingerprint: String,
}

impl DesktopTls {
    /// The certificate kept in `dir`, or a new one when there is none, it is about to expire or
    /// cannot be used. Without `dir` it lasts for this start only.
    pub fn load_or_create(dir: Option<&Path>) -> Result<Self> {
        if let Some(found) = dir.and_then(|d| Self::load(d).ok()) {
            return Ok(found);
        }
        let (cert, key) = create()?;
        if let Some(dir) = dir {
            std::fs::create_dir_all(dir).context("create the page certificate's directory")?;
            write_private(&dir.join(KEY_FILE), &key)?;
            std::fs::write(dir.join(CERT_FILE), &cert)?;
        }
        Self::new(cert, key)
    }

    fn load(dir: &Path) -> Result<Self> {
        let cert = std::fs::read(dir.join(CERT_FILE))?;
        let key = std::fs::read(dir.join(KEY_FILE))?;
        let (_, parsed) = x509_parser::parse_x509_certificate(&cert).map_err(|e| anyhow::anyhow!("page certificate: {e}"))?;
        let left = parsed.validity().not_after.timestamp() - OffsetDateTime::now_utc().unix_timestamp();
        anyhow::ensure!(left > RENEW_DAYS * 86_400, "the page certificate is about to expire");
        // Fails too when the key is not the certificate's.
        Self::new(cert, key)
    }

    fn new(cert: Vec<u8>, key: Vec<u8>) -> Result<Self> {
        let fingerprint = digest(&SHA256, &cert).as_ref().iter().map(|b| format!("{b:02x}")).collect();
        let provider = Arc::new(rustls::crypto::ring::default_provider());
        let mut config = rustls::ServerConfig::builder_with_provider(provider)
            .with_safe_default_protocol_versions()?
            .with_no_client_auth()
            .with_single_cert(vec![CertificateDer::from(cert)], PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(key)))
            .context("page certificate")?;
        config.alpn_protocols = vec![b"http/1.1".to_vec()];
        Ok(Self { acceptor: TlsAcceptor::from(Arc::new(config)), fingerprint })
    }
}

/// A new certificate and its key, both DER. It names no address: the phone's changes, and a
/// browser that was told to trust this certificate does not mind.
fn create() -> Result<(Vec<u8>, Vec<u8>)> {
    let key = KeyPair::generate()?;
    let mut params = CertificateParams::new(vec!["httpsapsan.local".to_string()])?;
    let mut dn = DistinguishedName::new();
    dn.push(DnType::CommonName, "HttpSapsan desktop mode");
    dn.push(DnType::OrganizationName, "HttpSapsan");
    params.distinguished_name = dn;
    params.is_ca = IsCa::ExplicitNoCa;
    params.key_usages = vec![KeyUsagePurpose::DigitalSignature];
    params.extended_key_usages = vec![ExtendedKeyUsagePurpose::ServerAuth];
    let now = OffsetDateTime::now_utc();
    params.not_before = now - Duration::days(2);
    params.not_after = now + Duration::days(DAYS - 2);
    params.serial_number = Some(SerialNumber::from(rand::random::<[u8; 16]>().to_vec()));
    let cert = params.self_signed(&key)?;
    Ok((cert.der().to_vec(), key.serialize_der()))
}

/// Readable by the app alone from the moment it exists.
fn write_private(file: &Path, bytes: &[u8]) -> Result<()> {
    let _ = std::fs::remove_file(file);
    let mut options = std::fs::OpenOptions::new();
    options.write(true).create_new(true);
    #[cfg(unix)]
    {
        use std::os::unix::fs::OpenOptionsExt;
        options.mode(0o600);
    }
    options.open(file)?.write_all(bytes).context("write the page certificate's key")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_certificate_stays_until_it_cannot_be_used() {
        let dir = std::env::temp_dir().join(format!("httpsapsan-page-{}", rand::random::<u32>()));
        let first = DesktopTls::load_or_create(Some(&dir)).unwrap();
        assert_eq!(first.fingerprint.len(), 64);
        assert_eq!(DesktopTls::load_or_create(Some(&dir)).unwrap().fingerprint, first.fingerprint);

        let der = std::fs::read(dir.join(CERT_FILE)).unwrap();
        let (_, cert) = x509_parser::parse_x509_certificate(&der).unwrap();
        assert!(!cert.is_ca(), "it must not sign for other sites");
        assert!(cert.validity().not_after.timestamp() - cert.validity().not_before.timestamp() <= 825 * 86_400);
        #[cfg(unix)]
        {
            use std::os::unix::fs::PermissionsExt;
            assert_eq!(std::fs::metadata(dir.join(KEY_FILE)).unwrap().permissions().mode() & 0o777, 0o600);
        }

        // Another certificate's key, then no key at all.
        std::fs::write(dir.join(KEY_FILE), create().unwrap().1).unwrap();
        let second = DesktopTls::load_or_create(Some(&dir)).unwrap();
        assert_ne!(second.fingerprint, first.fingerprint);
        std::fs::remove_file(dir.join(KEY_FILE)).unwrap();
        assert_ne!(DesktopTls::load_or_create(Some(&dir)).unwrap().fingerprint, second.fingerprint);
        std::fs::remove_dir_all(dir).unwrap();
    }
}
