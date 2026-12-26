//! Certificate transparency on Android 17.
//!
//! Apps built for Android 17 accept a certificate that ends in a system CA only with marks (SCTs,
//! RFC 6962) of two logs of different operators from the phone's log list. No public log takes a
//! certificate made here, so every phone has two logs of its own: a key pair each, made next to the
//! CA and never leaving the phone. They sign the leaf certificates; with root the installer shows
//! apps a copy of the log list with these two added (ca-install.sh, ct-list.awk). The check stays on
//! for every other certificate.

use std::fmt::Write;
use std::path::Path;

use anyhow::{Context, Result};
use base64::{engine::general_purpose::STANDARD, Engine};
use rcgen::{CustomExtension, KeyPair, PublicKeyData, SigningKey, PKCS_ECDSA_P256_SHA256};
use ring::digest::{digest, SHA256};
use time::OffsetDateTime;

const KEYS_FILE: &str = "ct.key.pem";
/// What the installer adds to the log list: `<log id, base64> <public key, hex> <operator>` a line.
const LIST_FILE: &str = "ct-logs.txt";
/// Two different ones are asked for. CertInstaller.kt finds our logs in the list by this name.
const OPERATORS: [&str; 2] = ["HttpSapsan-1", "HttpSapsan-2"];
/// Signed certificate timestamps in a certificate.
const SCT_LIST_OID: &[u64] = &[1, 3, 6, 1, 4, 1, 11129, 2, 4, 2];

struct LocalLog {
    key: KeyPair,
    id: [u8; 32],
}

pub struct LocalLogs {
    logs: Vec<LocalLog>,
    issuer_key_hash: [u8; 32],
}

impl LocalLogs {
    /// `issuer_spki`: the public key of the CA that signs the certificates.
    pub fn load_or_create(dir: &Path, issuer_spki: Vec<u8>) -> Result<Self> {
        let path = dir.join(KEYS_FILE);
        let keys = match std::fs::read_to_string(&path).ok().and_then(|pem| parse_keys(&pem)) {
            Some(keys) => keys,
            // Also when the file is broken: the logs are worth nothing by themselves, and new ones
            // only ask for installing the certificate again.
            None => {
                let keys = OPERATORS.iter().map(|_| Ok(KeyPair::generate_for(&PKCS_ECDSA_P256_SHA256)?)).collect::<Result<Vec<_>>>()?;
                crate::disk::replace(&path, keys.iter().map(KeyPair::serialize_pem).collect::<String>().as_bytes()).context("save the log keys")?;
                crate::ca::restrict_permissions(&path);
                keys
            }
        };
        let logs: Vec<_> = keys.into_iter().map(|key| LocalLog { id: sha256(&key.subject_public_key_info()), key }).collect();
        let mut list = String::new();
        for (log, operator) in logs.iter().zip(OPERATORS) {
            let key: String = log.key.subject_public_key_info().iter().map(|b| format!("{b:02x}")).collect();
            let _ = writeln!(list, "{} {key} {operator}", STANDARD.encode(log.id));
        }
        // Made of the keys, so it is the same at every start: a full disk does not stop the app.
        let file = dir.join(LIST_FILE);
        if std::fs::read_to_string(&file).ok().as_deref() != Some(list.as_str()) {
            crate::disk::replace(&file, list.as_bytes()).context("save the logs")?;
        }
        Ok(Self { logs, issuer_key_hash: sha256(&issuer_spki) })
    }

    pub fn remove(dir: &Path) {
        for name in [KEYS_FILE, LIST_FILE] {
            let _ = std::fs::remove_file(dir.join(name));
        }
    }

    /// The extension with a mark of every log for the certificate `bare`, which has to become the
    /// last one of the same certificate: whoever checks takes it out and compares the rest.
    pub fn extension(&self, bare: &[u8], now: OffsetDateTime) -> Result<CustomExtension> {
        let (_, cert) = x509_parser::parse_x509_certificate(bare).map_err(|e| anyhow::anyhow!("parse leaf: {e}"))?;
        let tbs: &[u8] = cert.tbs_certificate.as_ref();
        let timestamp = u64::try_from(now.unix_timestamp_nanos() / 1_000_000)?;

        let mut signed = vec![0, 0]; // v1, certificate_timestamp
        signed.extend(timestamp.to_be_bytes());
        signed.extend([0, 1]); // precert_entry
        signed.extend(self.issuer_key_hash);
        signed.extend(&u32::try_from(tbs.len())?.to_be_bytes()[1..]);
        signed.extend(tbs);
        signed.extend([0, 0]); // no extensions

        let mut list = Vec::new();
        for log in &self.logs {
            let signature = log.key.sign(&signed)?;
            let mut sct = vec![0]; // v1
            sct.extend(log.id);
            sct.extend(timestamp.to_be_bytes());
            sct.extend([0, 0]); // no extensions
            sct.extend([4, 3]); // SHA-256, ECDSA
            with_length(&mut sct, &signature)?;
            with_length(&mut list, &sct)?;
        }
        let mut value = Vec::new();
        with_length(&mut value, &list)?;
        // The value is an OCTET STRING of its own inside the one every extension has.
        let mut content = vec![0x04];
        match value.len() {
            n @ 0..=127 => content.push(n as u8),
            n @ 128..=255 => content.extend([0x81, n as u8]),
            n => {
                content.push(0x82);
                content.extend(u16::try_from(n)?.to_be_bytes());
            }
        }
        content.extend(value);
        Ok(CustomExtension::from_oid_content(SCT_LIST_OID, content))
    }
}

fn parse_keys(pem: &str) -> Option<Vec<KeyPair>> {
    const END: &str = "-----END PRIVATE KEY-----";
    let keys: Option<Vec<_>> = pem.split_inclusive(END).filter(|p| p.contains(END)).map(|p| KeyPair::from_pem(p.trim()).ok()).collect();
    keys.filter(|k| k.len() == OPERATORS.len())
}

fn sha256(data: &[u8]) -> [u8; 32] {
    digest(&SHA256, data).as_ref().try_into().expect("32 bytes")
}

/// `data` after its length in two bytes.
fn with_length(out: &mut Vec<u8>, data: &[u8]) -> Result<()> {
    out.extend(u16::try_from(data.len())?.to_be_bytes());
    out.extend(data);
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ca::CertAuthority;
    use ring::signature::{UnparsedPublicKey, ECDSA_P256_SHA256_ASN1};
    use x509_parser::prelude::*;

    fn tlv(tag: u8, body: &[u8]) -> Vec<u8> {
        let mut out = vec![tag];
        match body.len() {
            n @ 0..=127 => out.push(n as u8),
            n @ 128..=255 => out.extend([0x81, n as u8]),
            n => {
                out.push(0x82);
                out.extend((n as u16).to_be_bytes());
            }
        }
        out.extend(body);
        out
    }

    /// Tag, length of the header, whole length.
    fn head(der: &[u8]) -> (u8, usize, usize) {
        let (header, len) = match der[1] {
            0x81 => (3, der[2] as usize),
            0x82 => (4, u16::from_be_bytes([der[2], der[3]]) as usize),
            n => (2, n as usize),
        };
        (der[0], header, header + len)
    }

    fn items(mut der: &[u8]) -> Vec<&[u8]> {
        let mut out = Vec::new();
        while !der.is_empty() {
            let (item, rest) = der.split_at(head(der).2);
            out.push(item);
            der = rest;
        }
        out
    }

    /// The certificate without the marks, put together anew as the phone does it.
    fn without_marks(tbs: &[u8]) -> Vec<u8> {
        let mut fields: Vec<Vec<u8>> = items(&tbs[head(tbs).1..]).into_iter().map(<[u8]>::to_vec).collect();
        let last = fields.pop().unwrap();
        assert_eq!(last[0], 0xa3);
        let list = &last[head(&last).1..];
        let oid = [0x06, 0x0a, 0x2b, 0x06, 0x01, 0x04, 0x01, 0xd6, 0x79, 0x02, 0x04, 0x02];
        let kept: Vec<u8> = items(&list[head(list).1..])
            .into_iter()
            .filter(|e| !e.windows(oid.len()).any(|w| w == oid))
            .flatten()
            .copied()
            .collect();
        fields.push(tlv(0xa3, &tlv(0x30, &kept)));
        tlv(0x30, &fields.concat())
    }

    #[test]
    fn both_logs_mark_the_certificate_the_phone_sees() {
        let dir = std::env::temp_dir().join(format!("httpsapsan-ct-{}", rand::random::<u32>()));
        let ca = CertAuthority::load_or_create(&dir).unwrap();
        let list = std::fs::read_to_string(dir.join(LIST_FILE)).unwrap();
        let logs: Vec<Vec<&str>> = list.lines().map(|l| l.split(' ').collect()).collect();
        assert_eq!(logs.len(), 2);
        assert_ne!(logs[0][2], logs[1][2], "two operators");

        for host in ["example.com", "10.0.0.1", &format!("{}.example.com", "a".repeat(60))] {
            let leaf = ca.leaf_for(host).unwrap();
            let (_, cert) = X509Certificate::from_der(&leaf.cert[0]).unwrap();
            let (_, issuer) = X509Certificate::from_der(&leaf.cert[1]).unwrap();
            cert.verify_signature(Some(issuer.public_key())).unwrap();
            let ext = cert.extensions().iter().find(|e| e.oid.to_id_string() == "1.3.6.1.4.1.11129.2.4.2").unwrap();
            assert!(!ext.critical);
            let ParsedExtension::SCT(marks) = ext.parsed_extension() else { panic!("not read as marks") };
            assert_eq!(marks.len(), 2);
            let tbs = without_marks(cert.tbs_certificate.as_ref());
            for (mark, log) in marks.iter().zip(&logs) {
                assert_eq!(STANDARD.encode(mark.id.key_id), log[0]);
                let key: Vec<u8> = (0..log[1].len()).step_by(2).map(|i| u8::from_str_radix(&log[1][i..i + 2], 16).unwrap()).collect();
                assert_eq!(STANDARD.encode(sha256(&key)), log[0]);
                let mut signed = vec![0, 0];
                signed.extend(mark.timestamp.to_be_bytes());
                signed.extend([0, 1]);
                signed.extend(sha256(issuer.public_key().raw));
                signed.extend([0, (tbs.len() >> 8) as u8, tbs.len() as u8]);
                signed.extend(&tbs);
                signed.extend([0, 0]);
                // The point is the last 65 bytes of a P-256 public key.
                UnparsedPublicKey::new(&ECDSA_P256_SHA256_ASN1, &key[key.len() - 65..]).verify(&signed, mark.signature.data).unwrap();
            }
        }
        std::fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn the_logs_are_kept_and_go_with_the_ca() {
        let dir = std::env::temp_dir().join(format!("httpsapsan-ct-{}", rand::random::<u32>()));
        let read = || std::fs::read_to_string(dir.join(LIST_FILE)).unwrap();
        CertAuthority::load_or_create(&dir).unwrap();
        let first = read();
        CertAuthority::load_or_create(&dir).unwrap();
        assert_eq!(read(), first);
        // A CA from before the logs gets them, and a broken file does not stop the app.
        std::fs::write(dir.join(KEYS_FILE), "broken").unwrap();
        CertAuthority::load_or_create(&dir).unwrap();
        let second = read();
        assert_ne!(second, first);
        CertAuthority::regenerate(&dir).unwrap();
        assert_ne!(read(), second);
        std::fs::remove_dir_all(dir).unwrap();
    }

    fn u32_at(b: &[u8], at: usize) -> usize {
        u32::from_le_bytes(b[at..at + 4].try_into().unwrap()) as usize
    }

    /// Where field `n` of the table at `t` is.
    fn field(b: &[u8], t: usize, n: usize) -> usize {
        let vtable = (t as i64 - i64::from(i32::from_le_bytes(b[t..t + 4].try_into().unwrap()))) as usize;
        t + usize::from(u16::from_le_bytes([b[vtable + 4 + n * 2], b[vtable + 5 + n * 2]]))
    }

    fn bytes_at(b: &[u8], field: usize) -> &[u8] {
        let at = field + u32_at(b, field);
        &b[at + 4..at + 4 + u32_at(b, at)]
    }

    /// The timestamp and (id, key, operator, state) of every log, read as Android reads the list.
    fn read_list(b: &[u8]) -> (u64, Vec<(String, Vec<u8>, String, u8)>) {
        assert_eq!(&b[4..8], b"CTFB");
        let root = u32_at(b, 0);
        let time = field(b, root, 2);
        assert_eq!(time % 8, 0);
        let vector = field(b, root, 3) + u32_at(b, field(b, root, 3));
        let logs = (0..u32_at(b, vector)).map(|i| {
            let at = vector + 4 + i * 4;
            let log = at + u32_at(b, at);
            let text = |n| String::from_utf8(bytes_at(b, field(b, log, n)).to_vec()).unwrap();
            (text(0), bytes_at(b, field(b, log, 1)).to_vec(), text(2), b[field(b, log, 4)])
        });
        (u64::from_le_bytes(b[time..time + 8].try_into().unwrap()), logs.collect())
    }

    /// A list as the phone has it, with one table for the fields of all logs.
    fn write_list(ids: &[&str]) -> Vec<u8> {
        let mut b = vec![0; 8 + 12];
        b[4..8].copy_from_slice(b"CTFB");
        b[8..20].copy_from_slice(&[12, 0, 32, 0, 8, 0, 16, 0, 24, 0, 4, 0]);
        b.resize(24, 0);
        b[0] = 24;
        b.extend(16u32.to_le_bytes()); // root at 24
        b.extend(28u32.to_le_bytes()); // to the vector at 56
        for n in [101u64, 7, 1_797_947_126_000] {
            b.extend(n.to_le_bytes());
        }
        b.extend((ids.len() as u32).to_le_bytes());
        let places = b.len();
        b.resize(places + ids.len() * 4, 0);
        let vtable = b.len();
        for n in [16u16, 32, 4, 8, 12, 16, 17, 24] {
            b.extend(n.to_le_bytes());
        }
        for (i, id) in ids.iter().enumerate() {
            b.resize(b.len().next_multiple_of(8), 0);
            let log = b.len();
            b[places + i * 4..places + i * 4 + 4].copy_from_slice(&((log - places - i * 4) as u32).to_le_bytes());
            b.extend(((log - vtable) as u32).to_le_bytes());
            b.resize(log + 32, 0);
            b[log + 16] = 1;
            b[log + 17] = 3;
            for (n, data) in [id.as_bytes(), &[7, 8, 9], b"Someone"].into_iter().enumerate() {
                b.resize(b.len().next_multiple_of(4), 0);
                let to = (b.len() - log - 4 - n * 4) as u32;
                b[log + 4 + n * 4..log + 8 + n * 4].copy_from_slice(&to.to_le_bytes());
                b.extend((data.len() as u32).to_le_bytes());
                b.extend(data);
                b.push(0);
            }
        }
        b
    }

    /// Runs ct-list.awk the way ca-install.sh does; None when it refuses the list.
    fn merge(dir: &Path, list: &[u8]) -> Option<Vec<u8>> {
        let decimal: String = list.chunks(16).map(|l| l.iter().map(|b| format!(" {b:3}")).collect::<String>() + "\n").collect();
        std::fs::write(dir.join("list.txt"), decimal).unwrap();
        let script = Path::new(env!("CARGO_MANIFEST_DIR")).join("../app/android/app/src/root/assets/ct-list.awk");
        let run = std::process::Command::new("awk").arg("-f").arg(script).arg(dir.join(LIST_FILE)).arg(dir.join("list.txt")).output().unwrap();
        let text = String::from_utf8(run.stdout).unwrap();
        let body = text.strip_suffix("end\n").filter(|_| run.status.success())?;
        let octal = body.replace('\n', "");
        Some(octal.split('\\').skip(1).map(|o| u8::from_str_radix(o, 8).unwrap()).collect())
    }

    #[test]
    fn the_installer_adds_the_logs_to_the_list_of_the_phone() {
        let dir = std::env::temp_dir().join(format!("httpsapsan-ct-{}", rand::random::<u32>()));
        CertAuthority::load_or_create(&dir).unwrap();
        let ours = std::fs::read_to_string(dir.join(LIST_FILE)).unwrap();
        // Sorted by bytes, as the phone searches it: + / 0 A a.
        for ids in [&["+a", "/b", "0c", "Ad", "ae"][..], &["+"], &["zz"]] {
            let old = write_list(ids);
            let (time, before) = read_list(&old);
            let merged = merge(&dir, &old).unwrap();
            let (new_time, after) = read_list(&merged);
            assert_eq!(new_time, time);
            assert_eq!(after.len(), before.len() + 2);
            assert!(after.windows(2).all(|w| w[0].0.as_bytes() < w[1].0.as_bytes()), "sorted");
            assert!(before.iter().all(|log| after.contains(log)), "the old logs as they were");
            for line in ours.lines() {
                let id = line.split(' ').next().unwrap();
                let log = after.iter().find(|l| l.0 == id).unwrap();
                assert_eq!(STANDARD.encode(sha256(&log.1)), id);
                assert!(line.ends_with(&log.2) && log.3 == 3);
            }
        }
        // Anything else than such a list is left alone.
        let good = write_list(&["+a", "/b"]);
        assert!(merge(&dir, &write_list(&["b", "a"])).is_none(), "not sorted");
        assert!(merge(&dir, &good[..60]).is_none(), "cut");
        assert!(merge(&dir, b"").is_none());
        assert!(merge(&dir, &[0; 200]).is_none());
        std::fs::remove_dir_all(dir).unwrap();
    }
}
