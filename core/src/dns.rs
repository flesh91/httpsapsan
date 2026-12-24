//! What the capture does with the apps' DNS queries on their way to the real resolver: it times
//! the lookups, for the "DNS" step of a flow, and answers the HTTPS records of hosts it decrypts
//! itself, with "none". Those records carry the keys of Encrypted Client Hello: an app that has
//! them hides the host's name in the handshake, and the host can no longer be told or decrypted.

use std::collections::HashMap;
use std::time::{Duration, Instant};

use once_cell::sync::Lazy;
use parking_lot::Mutex;

use crate::engine::ENGINE;

const A: u16 = 1;
const AAAA: u16 = 28;
const SVCB: u16 = 64;
const HTTPS: u16 = 65;

/// A connection made this long after its lookup is not said to have waited for it.
const FRESH: Duration = Duration::from_secs(10);
const MAX_LOOKUPS: usize = 512;

#[derive(Debug, PartialEq, Eq)]
struct Question {
    id: u16,
    response: bool,
    name: String,
    kind: u16,
    /// Where the question section ends.
    end: usize,
}

/// The only question of a message; None when it is not one question, or not DNS.
fn question(msg: &[u8]) -> Option<Question> {
    let u16_at = |p: usize| Some(u16::from_be_bytes([*msg.get(p)?, *msg.get(p + 1)?]));
    if u16_at(4)? != 1 {
        return None;
    }
    let mut name = String::new();
    let mut p = 12;
    loop {
        let len = *msg.get(p)? as usize;
        p += 1;
        if len == 0 {
            break;
        }
        // A name in a question is written out; a pointer or a longer label is not one.
        if len > 63 || name.len() + len > 255 {
            return None;
        }
        if !name.is_empty() {
            name.push('.');
        }
        name.push_str(&String::from_utf8_lossy(msg.get(p..p + len)?).to_ascii_lowercase());
        p += len;
    }
    Some(Question { id: u16_at(0)?, response: msg[2] & 0x80 != 0, kind: u16_at(p)?, name, end: p + 4 })
        .filter(|q| q.end <= msg.len())
}

/// "The name exists, with no such record": the query's own question sent back with no answers.
fn no_data(query: &[u8], q: &Question) -> Vec<u8> {
    let mut out = query[..q.end].to_vec();
    // A response, "recursion desired" as asked, "recursion available", no error.
    out[2] = 0x80 | (query[2] & 0x01);
    out[3] = 0x80;
    // One question and nothing else.
    out[6..12].fill(0);
    out
}

/// The queries of one flow to the resolver that wait for their answers.
#[derive(Default)]
pub struct Watch {
    asked: HashMap<(u16, String), Instant>,
}

impl Watch {
    /// A datagram from the app: Some with the answer when the resolver is not to be asked.
    pub fn from_app(&mut self, msg: &[u8]) -> Option<Vec<u8>> {
        let q = question(msg).filter(|q| !q.response)?;
        match q.kind {
            HTTPS | SVCB if hides_name(&q.name) => return Some(no_data(msg, &q)),
            // Asked again with no answer yet: the wait goes on from the first time.
            A | AAAA if self.asked.len() < MAX_LOOKUPS => {
                self.asked.entry((q.id, q.name)).or_insert_with(Instant::now);
            }
            _ => {}
        }
        None
    }

    /// A datagram from the resolver.
    pub fn from_net(&mut self, msg: &[u8]) {
        let Some(q) = question(msg).filter(|q| q.response) else { return };
        if let Some(at) = self.asked.remove(&(q.id, q.name.clone())) {
            LOOKUPS.lock().note(q.name, at, Instant::now());
        }
    }
}

/// Whether [name] would be decrypted, so its encrypted-hello keys are kept from the app.
fn hides_name(name: &str) -> bool {
    ENGINE.settings.read().decrypt_tls && ENGINE.ca().is_some() && ENGINE.should_record(name) && !ENGINE.is_user_bypassed(name)
}

#[derive(Default)]
struct Lookups(HashMap<String, (Instant, Instant)>);

impl Lookups {
    fn note(&mut self, name: String, asked: Instant, answered: Instant) {
        if self.0.len() >= MAX_LOOKUPS {
            self.0.retain(|_, (_, done)| answered.duration_since(*done) < FRESH);
        }
        if self.0.len() >= MAX_LOOKUPS {
            return;
        }
        // IPv4 and IPv6 are asked for together: one lookup, from the first question to the last
        // answer.
        let from = match self.0.get(&name) {
            Some((from, done)) if asked < *done => (*from).min(asked),
            _ => asked,
        };
        self.0.insert(name, (from, answered));
    }

    fn take(&mut self, name: &str, now: Instant) -> Option<i64> {
        let (from, done) = self.0.remove(&name.to_ascii_lowercase())?;
        (now.duration_since(done) < FRESH).then(|| done.duration_since(from).as_millis() as i64)
    }
}

static LOOKUPS: Lazy<Mutex<Lookups>> = Lazy::new(Default::default);

/// How long the app waited for the address of [host], for the first connection after the lookup.
pub fn take_lookup(host: &str) -> Option<i64> {
    LOOKUPS.lock().take(host, Instant::now())
}

#[cfg(test)]
pub(crate) mod tests {
    use super::*;

    pub(crate) fn query(id: u16, name: &str, kind: u16) -> Vec<u8> {
        let mut out = id.to_be_bytes().to_vec();
        // Recursion desired, one question, one additional record (EDNS, as Android sends it).
        out.extend([1, 0, 0, 1, 0, 0, 0, 0, 0, 1]);
        for label in name.split('.') {
            out.push(label.len() as u8);
            out.extend(label.as_bytes());
        }
        out.push(0);
        out.extend(kind.to_be_bytes());
        out.extend([0, 1]);
        out.extend([0, 0, 41, 4, 0, 0, 0, 0, 0, 0, 0]);
        out
    }

    fn answer(query: &[u8]) -> Vec<u8> {
        let mut out = query.to_vec();
        out[2] |= 0x80;
        out
    }

    #[test]
    fn a_question_is_read_and_answered_with_no_data() {
        let msg = query(7, "API.example.com", HTTPS);
        let q = question(&msg).unwrap();
        assert_eq!((q.id, q.name.as_str(), q.kind, q.response), (7, "api.example.com", HTTPS, false));
        let out = no_data(&msg, &q);
        let back = question(&out).unwrap();
        assert!(back.response && back.id == 7 && back.end == out.len(), "the question alone");
        assert_eq!((out[2], out[3], &out[4..12]), (0x81, 0x80, &[0, 1, 0, 0, 0, 0, 0, 0][..]));
        for cut in 0..q.end {
            assert_eq!(question(&msg[..cut]), None);
        }
        let mut pointer = msg.clone();
        pointer[12] = 0xc0;
        assert_eq!(question(&pointer), None);
    }

    #[test]
    fn a_lookup_is_timed_once_from_the_first_question_to_the_last_answer() {
        let mut l = Lookups::default();
        let t = Instant::now();
        let ms = Duration::from_millis;
        l.note("a.example".into(), t, t + ms(20));
        l.note("a.example".into(), t + ms(1), t + ms(35));
        assert_eq!(l.take("A.example", t + ms(40)), Some(35));
        assert_eq!(l.take("a.example", t + ms(41)), None, "the next connection did not wait for it");
        // A later lookup is one of its own, and an old one says nothing about a new connection.
        l.note("a.example".into(), t, t + ms(20));
        l.note("a.example".into(), t + ms(500), t + ms(507));
        assert_eq!(l.take("a.example", t + ms(510)), Some(7));
        l.note("a.example".into(), t, t + ms(20));
        assert_eq!(l.take("a.example", t + FRESH + ms(20)), None);
    }

    #[test]
    fn answers_are_matched_to_their_queries() {
        let mut w = Watch::default();
        let q = query(9, "dns-watch.example", A);
        assert_eq!(w.from_app(&q), None);
        w.from_net(&answer(&query(9, "other.example", A)));
        w.from_net(&answer(&query(8, "dns-watch.example", A)));
        assert_eq!(take_lookup("dns-watch.example"), None);
        w.from_net(&answer(&q));
        assert!(take_lookup("dns-watch.example").is_some());
        assert!(w.asked.is_empty());
    }
}
