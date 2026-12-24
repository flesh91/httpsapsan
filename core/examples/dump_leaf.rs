//! Writes a CA and a leaf for `host` into `dir` for inspection with openssl.
fn main() {
    let mut args = std::env::args().skip(1);
    let dir = std::path::PathBuf::from(args.next().expect("dir"));
    let host = args.next().unwrap_or_else(|| "example.com".into());
    let ca = netsieve_core::ca::CertAuthority::load_or_create(&dir).unwrap();
    let leaf = ca.leaf_for(&host).unwrap();
    let pem = |der: &[u8]| {
        let b64 = der.chunks(48).map(|c| { use std::fmt::Write; let mut s = String::new(); for ch in c.chunks(3) { let _ = write!(s, "{}", b64(ch)); } s }).collect::<Vec<_>>().join("\n");
        format!("-----BEGIN CERTIFICATE-----\n{b64}\n-----END CERTIFICATE-----\n")
    };
    std::fs::write(dir.join("leaf.pem"), pem(&leaf.cert[0])).unwrap();
}
fn b64(c: &[u8]) -> String {
    const A: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let b = [c[0], *c.get(1).unwrap_or(&0), *c.get(2).unwrap_or(&0)];
    let n = ((b[0] as u32) << 16) | ((b[1] as u32) << 8) | b[2] as u32;
    let mut s = String::new();
    s.push(A[(n >> 18) as usize & 63] as char);
    s.push(A[(n >> 12) as usize & 63] as char);
    s.push(if c.len() > 1 { A[(n >> 6) as usize & 63] as char } else { '=' });
    s.push(if c.len() > 2 { A[n as usize & 63] as char } else { '=' });
    s
}
