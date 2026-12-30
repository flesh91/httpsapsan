//! Hides what lets somebody in (tokens, passwords, cookies, keys, card numbers) in requests that go
//! to others (report.rs). Known by the name of its field or by its own form; one that is known is
//! hidden wherever else it stands. The same value has the same number, so that it can still be
//! followed from one request to the next.
//!
//! What a person is called or where they live is not hidden: nothing here can tell.

use std::collections::HashMap;

use aho_corasick::{AhoCorasick, MatchKind};
use base64::{engine::general_purpose::STANDARD, Engine};
use once_cell::sync::Lazy;
use regex::{Captures, Regex};
use serde::de::IgnoredAny;

use crate::collections::proposals::{plain, words};
use crate::findings::{is_card, secret_keys, unescape};

/// A hidden value: its number between these two, which no text of a request has ([`Hide::clean`]).
pub const OPEN: char = '\u{E000}';
pub const CLOSE: char = '\u{E001}';

/// What the name of a field says of its value.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
enum Named {
    /// It is about a secret: "token_type", "session_expires_at".
    About,
    /// Nothing.
    No,
    /// "key", "code": hidden when it looks like one that lets somebody in.
    Maybe,
    /// In an object with such a name: beside a token there may be the name of a phone.
    Inside,
    /// A token, a session. A short number is a count of them.
    Yes,
    /// A password, a PIN: a short number too.
    Short,
}

fn named(name: &str) -> Named {
    const PARTS: &[&str] = &[
        "token", "secret", "session", "apikey", "accesskey", "privatekey", "authkey", "clientkey", "appkey", "subscriptionkey", "credential", "csrf", "xsrf",
        "authorization", "cookie", "signature",
    ];
    const WORDS: &[&str] = &["auth", "jwt", "sid", "sess", "bearer"];
    const SHORT_PARTS: &[&str] = &[
        "password", "passwd", "passphrase", "passcode", "pwd", "pincode", "securitycode", "smscode", "verificationcode", "verifycode", "confirmationcode",
        "confirmcode", "onetimecode", "authcode", "logincode",
    ];
    const SHORT_WORDS: &[&str] = &["pin", "otp", "totp", "cvv", "cvc", "cvv2", "cvc2"];
    const MAYBE: &[&str] = &["key", "code", "sig", "sign", "ticket", "assertion", "verifier", "refresh", "access", "grant"];
    // Said of a secret, not the secret.
    const ABOUT: &[&str] = &[
        "type", "method", "url", "uri", "endpoint", "expires", "expiry", "expiration", "expire", "exp", "ttl", "lifetime", "age", "count", "length", "duration",
        "status", "enabled", "required", "format", "policy", "at", "in", "date", "time", "timeout", "start", "started", "end", "max", "min", "limit", "name",
        "names", "number", "version", "scope", "issuer", "strength", "hint", "accepted", "consent",
    ];
    let (all, words) = (plain(name), words(name));
    let Some(last) = words.last().map(String::as_str) else { return Named::No };
    if ABOUT.contains(&last) {
        return Named::About;
    }
    let any = |set: &[&str]| words.iter().any(|w| set.contains(&w.as_str()));
    let has = |set: &[&str]| set.iter().any(|p| all.contains(p));
    match () {
        _ if has(SHORT_PARTS) || any(SHORT_WORDS) || all == "pass" || all == "userpass" => Named::Short,
        _ if has(PARTS) || any(WORDS) => Named::Yes,
        _ if MAYBE.contains(&last) => Named::Maybe,
        _ => Named::No,
    }
}

/// Whether a value with such a name is one to hide.
fn secret(says: Named, name: &str, value: &str) -> bool {
    match says {
        Named::About | Named::No => false,
        Named::Maybe => key_like(name, value),
        Named::Inside => value.len() >= 8 && !value.contains(char::is_whitespace) && credential(value),
        Named::Yes | Named::Short => !value.trim().is_empty(),
    }
}

/// Letters and digits with nothing else a sentence or a path would have.
fn key_like(name: &str, value: &str) -> bool {
    let of = |b: u8| b.is_ascii_alphanumeric() || b"-_=+~".contains(&b) || (b"./".contains(&b) && plain(name).ends_with("code"));
    value.len() >= 16 && value.bytes().all(of) && value.bytes().any(|b| b.is_ascii_digit()) && value.bytes().any(|b| b.is_ascii_alphabetic())
}

/// After "Bearer" or "token:" in a sentence: "abc123", not "expired".
fn credential(value: &str) -> bool {
    value.len() >= 24 || value.bytes().any(|b| b.is_ascii_digit())
}

/// One that is no other word by chance: looked for wherever it may stand.
fn telling(value: &str) -> bool {
    let (digit, letter) = (value.bytes().any(|b| b.is_ascii_digit()), value.bytes().any(|b| b.is_ascii_alphabetic()));
    value.len() >= 8 && letter && (digit || value.len() >= 20) && !value.contains(char::is_whitespace)
}

macro_rules! re {
    ($name:ident, $re:expr) => {
        static $name: Lazy<Regex> = Lazy::new(|| Regex::new($re).unwrap());
    };
}

re!(PEM, r"(?s)-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----(.*?)(?:-----END|$)");
// A JWT, or JSON in base64: what is in it cannot be told apart.
re!(CODED, r"eyJ[0-9A-Za-z_+/-]{10,}(?:\.[0-9A-Za-z_-]*){0,4}={0,2}");
re!(SCHEME, r"(?i)\b(?:bearer|basic|token|apikey|negotiate|ntlm)\s+([0-9A-Za-z._~+/-]{8,}={0,2})");
re!(LOGIN_IN_URL, r"://[^/\s:@?#]*:([^/\s@?#\x{E000}\x{E001}]+)@");
re!(QUOTED, r#"["']([0-9A-Za-z_.\-]{2,64})\\?["']\s*:\s*\\?["']([^"'\\\x{E000}\x{E001}]+)"#);
re!(EQUALS, r#"([0-9A-Za-z_.\-\[\]%$]{2,64})=([^\s&"'<>;,\x{E000}\x{E001}]+)"#);
re!(COLON, r#"([0-9A-Za-z_.\-]{2,64}):\s*([^\s&"'<>;,\x{E000}\x{E001}]+)"#);
re!(CARD, r"[0-9](?:[ -]?[0-9]){14,15}");
re!(ELEMENT, r"<(?:[\w.-]+:)?([\w.-]+)(?:\s[^<>]*)?>([^<\x{E000}\x{E001}]+)</");
re!(TAG, r"<[A-Za-z][^<>]*>");
re!(ATTRIBUTE, r#"([\w:.-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')"#);
re!(PART, r#"(?s)\bname="([^"\r\n]{1,64})"[^\r\n]*\r?\n(?:[^\r\n]+\r?\n)*\r?\n(.*?)(?:\r?\n--|$)"#);
re!(FORM, r"^[0-9A-Za-z_.\-\[\]%$]{1,64}=[^\s<>{}]*(?:&[0-9A-Za-z_.\-\[\]%$]{1,64}(?:=[^\s<>{}]*)?)*$");

pub struct Hide {
    on: bool,
    /// Each with its number, from 1.
    known: HashMap<String, usize>,
    /// Those looked for everywhere, as they may be written there, and the number of each.
    everywhere: Option<(AhoCorasick, Vec<usize>)>,
}

/// An object or an array being read.
struct Level {
    array: bool,
    /// What the names it stands under say of all that is in it.
    under: Named,
    key: String,
    /// A value comes next, not a name.
    value: bool,
    items: usize,
    /// {"name": "token", "value": "…"}: one of its values is such a name, and where the values are.
    names_one: bool,
    values: Vec<(usize, String)>,
}

impl Level {
    fn says(&self) -> Named {
        match self.array.then_some(Named::No).unwrap_or_else(|| named(&self.key)) {
            Named::About => Named::No,
            own => self.under.max(own),
        }
    }
}

impl Hide {
    /// With `on` false it only lays the bodies out.
    pub fn new(on: bool) -> Self {
        Self { on, known: HashMap::new(), everywhere: None }
    }

    /// Text of a request, without the two characters that mean something here.
    pub fn clean(text: &str) -> String {
        text.replace([OPEN, CLOSE], "\u{FFFD}")
    }

    /// Everything was seen once: from now on what is known is hidden wherever it is.
    pub fn know(&mut self) {
        let mut all: Vec<(String, usize)> = Vec::new();
        for (secret, n) in self.known.iter().filter(|(s, _)| telling(s)) {
            let in_json = quoted(secret);
            let ways = [secret.clone(), in_json[1..in_json.len() - 1].to_owned(), escape(secret, false), escape(secret, true)];
            all.extend(ways.into_iter().map(|w| (w, *n)));
        }
        all.sort();
        all.dedup();
        let search = AhoCorasick::builder().match_kind(MatchKind::LeftmostLongest).build(all.iter().map(|(way, _)| way));
        self.everywhere = search.ok().map(|search| (search, all.into_iter().map(|(_, n)| n).collect()));
    }

    fn cover(&mut self, secret: &str) -> String {
        if secret.is_empty() || secret.contains([OPEN, CLOSE]) {
            return secret.to_owned();
        }
        let next = self.known.len() + 1;
        let n = *self.known.entry(secret.to_owned()).or_insert(next);
        format!("{OPEN}{n}{CLOSE}")
    }

    fn everywhere(&self, text: String) -> String {
        let Some((search, numbers)) = self.everywhere.as_ref().filter(|(search, _)| search.is_match(&text)) else { return text };
        let mut out = String::with_capacity(text.len());
        search.replace_all_with(&text, &mut out, |found, _, out| {
            out.push_str(&format!("{OPEN}{}{CLOSE}", numbers[found.pattern()]));
            true
        });
        out
    }

    /// Hides group `group` of the matches that `is` one, told what stands before and after it.
    fn groups(&mut self, text: String, re: &Regex, group: usize, is: impl Fn(&Captures, &str, &str) -> bool) -> String {
        if !re.is_match(&text) {
            return text;
        }
        let mut out = String::with_capacity(text.len());
        let mut last = 0;
        for c in re.captures_iter(&text) {
            let Some(m) = c.get(group).filter(|m| !m.is_empty() && is(&c, &text[..m.start()], &text[m.end()..])) else { continue };
            out.push_str(&text[last..m.start()]);
            out.push_str(&self.cover(m.as_str()));
            last = m.end();
        }
        out.push_str(&text[last..]);
        out
    }

    /// A header's value.
    pub fn header(&mut self, name: &str, value: &str) -> String {
        let value = Self::clean(value);
        if !self.on {
            return value;
        }
        let out = match name.to_ascii_lowercase().as_str() {
            "cookie" => value.split(';').map(|p| self.pair(p)).collect::<Vec<_>>().join(";"),
            "set-cookie" => {
                let (first, rest) = value.split_once(';').map_or((value.as_str(), None), |(f, r)| (f, Some(r)));
                let first = self.pair(first);
                match rest {
                    Some(rest) => format!("{first};{}", self.text(rest)),
                    None => first,
                }
            }
            "authorization" | "proxy-authorization" => match value.trim().split_once(' ') {
                Some((scheme, rest)) if scheme.len() <= 20 => {
                    // The password of a login in base64 may be somewhere else as it is.
                    let login = STANDARD.decode(rest.trim()).ok().and_then(|b| String::from_utf8(b).ok());
                    if let Some((_, password)) = login.as_deref().filter(|_| scheme.eq_ignore_ascii_case("basic")).and_then(|l| l.split_once(':')) {
                        self.cover(password);
                    }
                    format!("{scheme} {}", self.cover(rest.trim()))
                }
                _ => self.cover(value.trim()),
            },
            "www-authenticate" | "proxy-authenticate" => value,
            _ if secret(named(name), name, &value) => self.cover(value.trim()),
            _ if value.contains("://") || value.starts_with('/') => self.url(&value),
            _ => self.text(&value),
        };
        self.everywhere(out)
    }

    /// " sid=abc" of a cookie: its name stays.
    fn pair(&mut self, pair: &str) -> String {
        match pair.split_once('=') {
            Some((name, value)) => format!("{name}={}", self.cover(value.trim())),
            None => self.cover(pair.trim()),
        }
    }

    /// An address, or a path with its query.
    pub fn url(&mut self, url: &str) -> String {
        let url = Self::clean(url);
        if !self.on {
            return url;
        }
        let (rest, fragment) = url.split_once('#').map_or((url.as_str(), None), |(a, b)| (a, Some(b)));
        let (head, query) = rest.split_once('?').map_or((rest, None), |(a, b)| (a, Some(b)));
        let head = self.groups(head.to_owned(), &LOGIN_IN_URL, 1, |_, _, _| true);
        let mut before = Named::No;
        let head: Vec<String> = head
            .split('/')
            .map(|part| {
                let says = std::mem::replace(&mut before, named(part));
                // "/reset-password/8f1c…": a word after a word is no key.
                if says > Named::No && key_like("code", part) { self.cover(part) } else { self.text(part) }
            })
            .collect();
        let mut out = head.join("/");
        for (sign, part) in [('?', query), ('#', fragment)] {
            if let Some(part) = part {
                out.push(sign);
                out.push_str(&self.query(part));
            }
        }
        self.everywhere(out)
    }

    fn query(&mut self, query: &str) -> String {
        let pairs: Vec<String> = query
            .split('&')
            .map(|pair| {
                let Some((name, raw)) = pair.split_once('=') else { return self.text(pair) };
                let value = unescape(raw);
                let hidden = self.field(&unescape(name), &value);
                if hidden == value { pair.to_owned() } else { format!("{name}={}", escape(&hidden, false)) }
            })
            .collect();
        pairs.join("&")
    }

    /// The value of a field with a name.
    fn field(&mut self, name: &str, value: &str) -> String {
        self.value(named(name), name, value)
    }

    fn value(&mut self, says: Named, name: &str, value: &str) -> String {
        if !self.on {
            return value.to_owned();
        }
        if secret(says, name, value) {
            return self.cover(value);
        }
        // JSON as the text of a field.
        if value.starts_with(['{', '[']) && serde_json::from_str::<IgnoredAny>(value).is_ok() {
            return self.json(value, false);
        }
        self.text(value)
    }

    /// A body: hidden, and laid out to be read. `kind`: its Content-Type.
    pub fn body(&mut self, text: &str, kind: &str) -> String {
        let clean = Self::clean(text);
        let text = clean.trim_start_matches('\u{feff}').trim();
        let kind = kind.to_ascii_lowercase();
        let json = text.starts_with(['{', '[', '"'])
            && (kind.contains("json") || ["{\"", "[{", "[\"", "[["].iter().any(|s| text.starts_with(s)) || serde_json::from_str::<IgnoredAny>(text).is_ok());
        let out = if json {
            self.json(text, true)
        } else if kind.contains("x-www-form-urlencoded") || (!kind.contains("html") && FORM.is_match(text)) {
            let lines: Vec<String> = text
                .split('&')
                .map(|pair| match pair.split_once('=') {
                    Some((name, value)) => {
                        let name = unescape(name);
                        let value = self.field(&name, &unescape(value));
                        format!("{name} = {value}")
                    }
                    None => self.text(&unescape(pair)),
                })
                .collect();
            lines.join("\n")
        } else {
            let mut text = text.to_owned();
            if self.on && kind.contains("multipart") {
                text = self.groups(text, &PART, 2, |c, _, _| secret(named(&c[1]), &c[1], &c[2]));
            }
            if self.on && text.starts_with('<') {
                text = self.markup(text);
            }
            self.text(&text)
        };
        self.everywhere(out)
    }

    /// A message or an error on one line.
    pub fn line(&mut self, text: &str) -> String {
        let text = Self::clean(text);
        let out = self.value(Named::No, "", &text);
        self.everywhere(out)
    }

    /// A body that is one word: what is asked for at "/csrf-token" is one.
    pub fn answer_to(&mut self, path: &str, body: &str) -> Option<String> {
        let word = body.trim().trim_matches('"');
        let last = path.split(['?', '#']).next()?.trim_end_matches('/').rsplit('/').next()?;
        let one = (8..=4096).contains(&word.len()) && !word.contains(char::is_whitespace) && !word.starts_with(['{', '[', '<']);
        (self.on && one && named(last) >= Named::Yes).then(|| self.cover(word))
    }

    /// XML and HTML: elements and attributes with such names, `<input name="csrf" value="…">`.
    fn markup(&mut self, text: String) -> String {
        let text = self.groups(text, &ELEMENT, 2, |c, _, _| secret(named(&c[1]), &c[1], c[2].trim()));
        let mut out = String::with_capacity(text.len());
        let mut last = 0;
        for tag in TAG.find_iter(&text) {
            let value = |c: &Captures| c.get(2).or(c.get(3)).map_or("", |v| v.as_str()).to_owned();
            let names_one = ATTRIBUTE.captures_iter(tag.as_str()).any(|c| ["name", "id", "property"].contains(&&c[1]) && named(&value(&c)) >= Named::Yes);
            let is = |c: &Captures| secret(named(&c[1]), &c[1], &value(c)) || (names_one && ["value", "content"].contains(&&c[1]));
            let mut hidden = tag.as_str().to_owned();
            for quotes in [2, 3] {
                hidden = self.groups(hidden, &ATTRIBUTE, quotes, |c, _, _| is(c));
            }
            out.push_str(&text[last..tag.start()]);
            out.push_str(&hidden);
            last = tag.end();
        }
        out.push_str(&text[last..]);
        out
    }

    /// Text of any kind: by the form of what is in it, and `name=value`, `"name": "value"`.
    pub fn text(&mut self, text: &str) -> String {
        if !self.on || text.len() < 4 {
            return text.to_owned();
        }
        let mut text = self.groups(text.to_owned(), &PEM, 1, |_, _, _| true);
        for key in secret_keys(&text) {
            let hidden = self.cover(&key);
            text = text.replace(&key, &hidden);
        }
        text = self.groups(text, &CODED, 0, |_, _, _| true);
        // `Bearer realm="…"` of a server is no token.
        text = self.groups(text, &SCHEME, 1, |c, _, after| credential(&c[1]) && !(c[1].ends_with('=') && after.starts_with(['"', '\''])) && !after.starts_with('='));
        text = self.groups(text, &LOGIN_IN_URL, 1, |_, _, _| true);
        let is = |c: &Captures| secret(named(&unescape(&c[1])), &c[1], &c[2]);
        if text.contains(['"', '\'']) {
            text = self.groups(text, &QUOTED, 2, |c, _, _| is(c));
        }
        text = self.groups(text, &EQUALS, 2, |c, _, _| is(c));
        // "Invalid token: expired" says what went wrong.
        text = self.groups(text, &COLON, 2, |c, _, _| is(c) && credential(&c[2]));
        self.groups(text, &CARD, 0, |c, before, after| {
            let part = |c: char| c.is_ascii_alphanumeric() || c == '.';
            let digits: String = c[0].chars().filter(char::is_ascii_digit).collect();
            !before.ends_with(part) && !after.starts_with(part) && is_card(&digits)
        })
    }

    /// JSON, whole or cut off, piece by piece: the order, the numbers and the signs stay as they
    /// were sent.
    fn json(&mut self, text: &str, lay_out: bool) -> String {
        let b = text.as_bytes();
        let mut out: Vec<String> = Vec::new();
        let mut open: Vec<Level> = Vec::new();
        let line = |depth: usize| format!("\n{}", "  ".repeat(depth.min(40)));
        // Before a name of an object, a value of an array and the next of several texts.
        let begin = |out: &mut Vec<String>, open: &mut Vec<Level>| match open.last_mut() {
            Some(l) if l.array || !l.value => {
                l.items += 1;
                if lay_out {
                    out.push(line(open.len()));
                }
            }
            None if lay_out && !out.is_empty() => out.push("\n".into()),
            _ => {}
        };
        let mut i = 0;
        while i < b.len() {
            match b[i] {
                b' ' | b'\t' | b'\r' | b'\n' => i += 1,
                c @ (b'{' | b'[') => {
                    let says = open.last().map_or(Named::No, Level::says);
                    begin(&mut out, &mut open);
                    let under = match says {
                        _ if c == b'[' => says,
                        // A "key" with an object in it is no key.
                        Named::Maybe => Named::No,
                        Named::Yes => Named::Inside,
                        _ => says,
                    };
                    open.push(Level { array: c == b'[', under, key: String::new(), value: c == b'[', items: 0, names_one: false, values: Vec::new() });
                    out.push((c as char).into());
                    i += 1;
                }
                c @ (b'}' | b']') => {
                    if let Some(l) = open.pop() {
                        if l.names_one {
                            for (at, value) in l.values {
                                out[at] = quoted(&self.cover(&value));
                            }
                        }
                        if lay_out && l.items > 0 {
                            out.push(line(open.len()));
                        }
                    }
                    out.push((c as char).into());
                    i += 1;
                }
                b',' => {
                    if let Some(l) = open.last_mut() {
                        l.value = l.array;
                    }
                    out.push(",".into());
                    i += 1;
                }
                b':' => {
                    if let Some(l) = open.last_mut() {
                        l.value = true;
                    }
                    out.push(if lay_out { ": " } else { ":" }.into());
                    i += 1;
                }
                b'"' => {
                    let mut end = i + 1;
                    while end < b.len() && b[end] != b'"' {
                        end += if b[end] == b'\\' { 2 } else { 1 };
                    }
                    let whole = end < b.len();
                    let raw = if whole { &text[i..=end] } else { &text[i..] };
                    let read = serde_json::from_str::<String>(raw).or_else(|_| serde_json::from_str(&format!("{raw}\"")));
                    let value = read.unwrap_or_else(|_| raw.trim_matches('"').to_owned());
                    begin(&mut out, &mut open);
                    let at = out.len();
                    let hidden = match open.last_mut() {
                        Some(l) if !l.value => {
                            l.key = value.clone();
                            self.text(&value)
                        }
                        Some(l) => {
                            let (says, key) = (l.says(), l.key.clone());
                            if !l.array && ["name", "key", "id", "field", "header", "param"].contains(&key.as_str()) {
                                l.names_one |= named(&value) >= Named::Yes;
                            }
                            if !l.array && ["value", "val", "content", "data"].contains(&key.as_str()) && !value.is_empty() {
                                l.values.push((at, value.clone()));
                            }
                            self.value(says, &key, &value)
                        }
                        None => self.text(&value),
                    };
                    out.push(if hidden == value { raw.to_owned() } else { quoted(&hidden) });
                    i = end.saturating_add(1);
                }
                _ => {
                    let end = b[i..].iter().position(|c| b" \t\r\n,:{}[]\"".contains(c)).map_or(b.len(), |n| i + n);
                    let raw = &text[i..end];
                    let digits = raw.bytes().filter(u8::is_ascii_digit).count();
                    let says = open.last().map_or(Named::No, Level::says);
                    begin(&mut out, &mut open);
                    let secret = digits > 0 && (says == Named::Short || (says == Named::Yes && digits >= 6) || is_card(raw));
                    out.push(if self.on && secret { quoted(&self.cover(raw)) } else { raw.to_owned() });
                    i = end;
                }
            }
        }
        out.concat()
    }
}

fn quoted(text: &str) -> String {
    serde_json::to_string(text).unwrap_or_default()
}

/// Percent signs for a query, `plus` for its spaces; what is hidden stays readable.
fn escape(text: &str, plus: bool) -> String {
    let mut out = String::with_capacity(text.len());
    for c in text.chars() {
        match c {
            ' ' if plus => out.push('+'),
            c if c.is_ascii_alphanumeric() || "-._~".contains(c) || c == OPEN || c == CLOSE => out.push(c),
            c => c.encode_utf8(&mut [0; 4]).bytes().for_each(|b| out.push_str(&format!("%{b:02X}"))),
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    /// What stands for the hidden value `n`.
    fn h(n: usize) -> String {
        format!("{OPEN}{n}{CLOSE}")
    }

    fn json(text: &str) -> String {
        Hide::new(true).json(text, false)
    }

    #[test]
    fn headers_keep_the_scheme_and_the_names_of_cookies() {
        let mut hide = Hide::new(true);
        assert_eq!(hide.header("Authorization", "Bearer abc.def"), format!("Bearer {}", h(1)));
        assert_eq!(hide.header("Cookie", "sid=11aa; theme=dark"), format!("sid={}; theme={}", h(2), h(3)));
        assert_eq!(hide.header("Set-Cookie", "sid=11aa; Path=/; HttpOnly"), format!("sid={}; Path=/; HttpOnly", h(2)));
        assert_eq!(hide.header("X-Api-Key", "0011"), h(4));
        assert_eq!(hide.header("X-Shop-Session", " 22bb "), h(5));
        // Nothing to hide in these.
        for (name, value) in [
            ("Content-Type", "multipart/form-data; boundary=----Form7MA4YWxkTrZu0gW"),
            ("Accept", "text/html;q=0.9, */*;q=0.8"),
            ("WWW-Authenticate", "Bearer realm=\"shop\", error=\"invalid_token\""),
            ("X-Token-Type", "opaque"),
            ("X-Ratelimit-Limit", "100"),
            ("X-Request-Id", "550e8400-e29b-41d4-a716-446655440000"),
        ] {
            assert_eq!(hide.header(name, value), value, "{name}");
        }
    }

    #[test]
    fn a_login_in_base64_hides_its_password_elsewhere() {
        let mut hide = Hide::new(true);
        let coded = STANDARD.encode("anna:Winter2026");
        assert_eq!(hide.header("Authorization", &format!("Basic {coded}")), format!("Basic {}", h(2)));
        hide.know();
        assert_eq!(hide.text("signed in with Winter2026"), "signed in with Winter2026");
        assert_eq!(hide.body("signed in with Winter2026", "text/plain"), format!("signed in with {}", h(1)));
    }

    #[test]
    fn an_address_hides_values_keys_and_logins() {
        let mut hide = Hide::new(true);
        assert_eq!(
            hide.url("https://anna:pw@api.shop.example/v1/items?limit=10&access_token=a%2Bb&q=red%20shoes#frag"),
            format!("https://anna:{}@api.shop.example/v1/items?limit=10&access_token={}&q=red%20shoes#frag", h(1), h(2))
        );
        assert_eq!(hide.url("/reset-password/8f1c2d3e4a5b6c7d8e9f"), format!("/reset-password/{}", h(3)));
        assert_eq!(hide.url("/auth/login?next=/home"), "/auth/login?next=/home");
        assert_eq!(hide.url("/cb#id_token=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.sig"), format!("/cb#id_token={}", h(4)));
        // GraphQL with GET: JSON in the query.
        assert_eq!(hide.url("/graphql?variables=%7B%22pin%22%3A1234%7D"), format!("/graphql?variables=%7B%22pin%22%3A%22{}%22%7D", h(5)));
    }

    #[test]
    fn json_hides_by_name_and_keeps_the_rest_as_it_was() {
        assert_eq!(json(r#"{"b":1.50,"a":"x","access_token":"t1","n":12345678901234567890}"#), format!(r#"{{"b":1.50,"a":"x","access_token":"{}","n":12345678901234567890}}"#, h(1)));
        // Of any depth; the name of a phone beside a token stays.
        assert_eq!(
            json(r#"{"session":{"id":"9f8e7d6c5b","device":"Pixel 9","expires_at":"2027-01-01T00:00:00Z"},"tokens":["aa","bb"]}"#),
            format!(r#"{{"session":{{"id":"{}","device":"Pixel 9","expires_at":"2027-01-01T00:00:00Z"}},"tokens":["{}","{}"]}}"#, h(1), h(2), h(3))
        );
        // A PIN is short, a count of tokens is no secret, nor is what is said of one.
        assert_eq!(json(r#"{"pin":1234,"total_tokens":523,"token_type":"Bearer","password_set":true,"password":null}"#), format!(r#"{{"pin":"{}","total_tokens":523,"token_type":"Bearer","password_set":true,"password":null}}"#, h(1)));
        // Pairs of a name and a value, in either order.
        assert_eq!(json(r#"[{"name":"password","value":"p"},{"value":"q","name":"password"},{"name":"city","value":"Lviv"}]"#), format!(r#"[{{"name":"password","value":"{}"}},{{"value":"{}","name":"password"}},{{"name":"city","value":"Lviv"}}]"#, h(1), h(2)));
        // JSON in the text of a field.
        assert_eq!(json(r#"{"payload":"{\"secret\":\"s\",\"n\":1}"}"#), format!(r#"{{"payload":"{{\"secret\":\"{}\",\"n\":1}}"}}"#, h(1)));
        // What went wrong can still be read.
        let error = r#"{"error":"Token verification failed","field":"password","message":"Invalid token: expired"}"#;
        assert_eq!(json(error), error);
    }

    #[test]
    fn json_cut_off_hides_the_part_of_a_secret() {
        assert_eq!(json(r#"{"items":[1,2],"refresh_token":"abcdef"#), format!(r#"{{"items":[1,2],"refresh_token":"{}""#, h(1)));
        assert_eq!(json(r#"{"a":"\"#), r#"{"a":"\"#);
        assert_eq!(json(r#"]}{"a""#), r#"]}{"a""#);
    }

    #[test]
    fn a_body_is_laid_out_to_be_read() {
        let mut hide = Hide::new(true);
        assert_eq!(hide.body(r#"{"a":[],"b":{"c":[1,{"d":"x"}]}}"#, "application/json"), "{\n  \"a\": [],\n  \"b\": {\n    \"c\": [\n      1,\n      {\n        \"d\": \"x\"\n      }\n    ]\n  }\n}");
        // Several of them, one after another.
        assert_eq!(hide.body("{\"a\":1}\n{\"a\":2}", "application/x-ndjson"), "{\n  \"a\": 1\n}\n{\n  \"a\": 2\n}");
        assert_eq!(hide.body("login=anna%40shop.example&password=p%40ss+1&n=", "application/x-www-form-urlencoded"), format!("login = anna@shop.example\npassword = {}\nn = ", h(1)));
        assert_eq!(hide.body("[INFO] started", "text/plain"), "[INFO] started");
    }

    #[test]
    fn markup_and_parts_hide_by_name() {
        let mut hide = Hide::new(true);
        assert_eq!(
            hide.body("<r><ns:Password type=\"x\">p1</ns:Password><user token='t1'>anna</user></r>", "text/xml"),
            format!("<r><ns:Password type=\"x\">{}</ns:Password><user token='{}'>anna</user></r>", h(1), h(2))
        );
        assert_eq!(
            hide.body("<input type=\"hidden\" value=\"v1\" name=\"csrf_token\"><meta name='csrf-token' content='v2'><input name=\"city\" value=\"Lviv\">", "text/html"),
            format!("<input type=\"hidden\" value=\"{}\" name=\"csrf_token\"><meta name='csrf-token' content='{}'><input name=\"city\" value=\"Lviv\">", h(3), h(4))
        );
        let form = "--B\r\nContent-Disposition: form-data; name=\"login\"\r\n\r\nanna\r\n--B\r\nContent-Disposition: form-data; name=\"password\"\r\nContent-Type: text/plain\r\n\r\np 2\r\n--B--";
        assert_eq!(hide.body(form, "multipart/form-data; boundary=B"), form.replace("p 2", &h(5)));
        assert_eq!(hide.body("window.state={\"apiKey\": \"k1\", \"lang\": \"uk\"}", "application/javascript"), format!("window.state={{\"apiKey\": \"{}\", \"lang\": \"uk\"}}", h(6)));
    }

    #[test]
    fn known_by_its_form_whatever_it_is_called() {
        let mut hide = Hide::new(true);
        let jwt = "eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.c2lnbmF0dXJl";
        assert_eq!(hide.text(&format!("saw {jwt}, went on")), format!("saw {}, went on", h(1)));
        assert_eq!(hide.text("curl -H 'X: Bearer 0a1b2c3d4e'"), format!("curl -H 'X: Bearer {}'", h(2)));
        assert_eq!(hide.text("card 4111 1111 1111 1111, order 4111111111111112"), format!("card {}, order 4111111111111112", h(3)));
        assert_eq!(hide.text("-----BEGIN PRIVATE KEY-----\nMIIB\n-----END PRIVATE KEY-----"), format!("-----BEGIN PRIVATE KEY-----{}-----END PRIVATE KEY-----", h(4)));
        assert_eq!(hide.text("glpat-0123456789abcdefghij"), h(5));
        assert_eq!(hide.text("Bearer authentication required; see docs"), "Bearer authentication required; see docs");
    }

    #[test]
    fn once_known_hidden_everywhere_with_the_same_number() {
        let mut hide = Hide::new(true);
        let first = |hide: &mut Hide| hide.body(r#"{"data":"zx81-Spectrum","note":"hello"}"#, "application/json");
        assert!(first(&mut hide).contains("zx81"));
        assert_eq!(hide.header("X-Auth", "zx81-Spectrum"), h(1));
        hide.know();
        assert_eq!(first(&mut hide), format!("{{\n  \"data\": \"{}\",\n  \"note\": \"hello\"\n}}", h(1)));
        assert_eq!(hide.url("/u/zx81-Spectrum/list?x=zx81-Spectrum"), format!("/u/{}/list?x={}", h(1), h(1)));
        // As it is written in an address, and a word that says nothing.
        hide.header("X-Auth", "p@ss w0rd!");
        hide.header("X-Pin-Code", "password");
        hide.know();
        assert_eq!(hide.url("/a?q=zx81%2DSpectrum&password_hint=password"), "/a?q=zx81%2DSpectrum&password_hint=password");
    }

    #[test]
    fn the_whole_answer_may_be_a_secret() {
        let mut hide = Hide::new(true);
        assert_eq!(hide.answer_to("/v1/csrf-token?x=1", "a1b2c3d4e5\n"), Some(h(1)));
        assert_eq!(hide.answer_to("/v1/version", "a1b2c3d4e5"), None);
        assert_eq!(hide.answer_to("/v1/token", "{\"a\":1}"), None);
    }

    #[test]
    fn turned_off_it_hides_nothing() {
        let mut hide = Hide::new(false);
        assert_eq!(hide.header("Authorization", "Bearer abc"), "Bearer abc");
        assert_eq!(hide.url("/a?token=1"), "/a?token=1");
        assert_eq!(hide.body(r#"{"password":"p","pin":1234}"#, ""), "{\n  \"password\": \"p\",\n  \"pin\": 1234\n}");
        assert_eq!(hide.body("password=p&b=1", ""), "password = p\nb = 1");
        assert_eq!(hide.answer_to("/token", "a1b2c3d4e5"), None);
        // The two characters of ours never come from outside.
        assert_eq!(hide.body("a\u{E000}1\u{E001}b", ""), "a\u{FFFD}1\u{FFFD}b");
    }
}
