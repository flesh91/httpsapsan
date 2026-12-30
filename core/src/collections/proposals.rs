//! What of captured requests is worth keeping as variables of a collection: the address of the
//! server, tokens, keys and ids that go along with every request. [`propose`] finds them,
//! [`Picks`] puts `{{name}}` in their places when the requests are saved.
//!
//! A variable goes in as it is written there, escapes of a URL included, so that sending the saved
//! request gives the captured one byte for byte.

use std::collections::{BTreeMap, HashMap, HashSet};

use base64::{engine::general_purpose::STANDARD, Engine};
use serde_json::{json, Value};

use super::{auth_of, body_text, is_folder, item_at, list, read_request, request_host, variable_key, Captured, Variables};
use crate::api::model::{VariablePlace, VariableProposal};
use crate::postman_request::{host_of, split_url, text, variable_at, SavedHeader, SavedRequest, INTERNAL};

/// Proposals at most, and how many of them only "could be".
const MAX: usize = 100;
const MAX_OTHER: usize = 12;
const MAX_VALUE: usize = 16 * 1024;
/// A value this long is the same thing wherever it is; "1" is not.
const TELLING: usize = 8;

pub const BASE: &str = "base";
pub const HEADER: &str = "header";
pub const QUERY: &str = "query";

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
enum Kind {
    Base,
    /// A token, a key, a session.
    Credential,
    /// Of the device, the installation or the user.
    Id,
    Other,
    /// Different in every request, personal, or part of HTTP.
    No,
}

/// The letters and digits of a name: "X-Device-Id" is "xdeviceid".
pub(crate) fn plain(name: &str) -> String {
    name.chars().filter(|c| c.is_alphanumeric()).flat_map(char::to_lowercase).collect()
}

pub(crate) fn words(name: &str) -> Vec<String> {
    let mut out: Vec<String> = Vec::new();
    for part in name.split(|c: char| !c.is_alphanumeric()).filter(|p| !p.is_empty()) {
        if part.chars().all(|c| !c.is_lowercase()) {
            out.push(part.to_lowercase());
            continue;
        }
        let mut word = String::new();
        let mut before = ' ';
        for c in part.chars() {
            if c.is_uppercase() && before.is_lowercase() {
                out.push(std::mem::take(&mut word));
            }
            word.extend(c.to_lowercase());
            before = c;
        }
        out.push(word);
    }
    out
}

fn kind_of(name: &str, header: bool) -> Kind {
    const ONCE: &[&str] = &[
        "time", "timestamp", "ts", "date", "nonce", "signature", "sign", "sig", "hmac", "digest", "hash", "checksum", "trace", "traceid", "traceparent",
        "tracestate", "span", "correlation", "idempotency", "csrf", "xsrf", "random", "rnd", "rand", "cb", "otp", "pin", "code", "state", "challenge", "verifier", "baggage",
        "sentry", "newrelic", "b3",
    ];
    const PERSONAL: &[&str] = &[
        "phone", "msisdn", "email", "mail", "login", "password", "passwd", "pass", "pwd", "firstname", "lastname", "surname", "fullname", "username", "address",
        "street", "lat", "latitude", "lon", "lng", "longitude", "location", "birth", "birthday", "birthdate", "card", "iban", "passport", "cvv",
    ];
    const HTTP: &[&str] = &[
        "host", "accept", "acceptencoding", "acceptlanguage", "acceptcharset", "useragent", "connection", "cachecontrol", "pragma", "origin", "referer", "te", "expect",
        "range", "priority", "upgrade", "upgradeinsecurerequests", "keepalive", "transferencoding", "xrequestedwith", "proxyconnection", "dnt", "forwarded", "via", "from",
        "warning", "savedata", "contenttype", "contentlength", "contentencoding", "contentlanguage", "trailer",
    ];
    const LISTS: &[&str] = &[
        "page", "perpage", "pagesize", "limit", "offset", "size", "count", "sort", "sortby", "order", "orderby", "filter", "q", "query", "search", "cursor", "from", "to",
        "start", "end", "fields", "include", "expand",
    ];
    let (all, words) = (plain(name), words(name));
    let any = |set: &[&str]| set.contains(&all.as_str()) || words.iter().any(|w| set.contains(&w.as_str()));
    if all.is_empty() || (header && (HTTP.contains(&all.as_str()) || words[0] == "grpc" || all.starts_with("sec") && name.to_ascii_lowercase().starts_with("sec-") || all.starts_with("if") && words[0] == "if")) {
        return Kind::No;
    }
    let one_request = ["requestid", "messageid", "eventid"].iter().any(|s| all.ends_with(s));
    if one_request || any(ONCE) || any(PERSONAL) || (!header && any(LISTS)) {
        return Kind::No;
    }
    let has = |parts: &[&str]| parts.iter().any(|p| all.contains(p));
    if matches!(all.as_str(), "authorization" | "auth" | "key" | "cookie" | "sid" | "jwt")
        || has(&["token", "apikey", "accesskey", "subscriptionkey", "clientkey", "appkey", "authkey", "secret", "session", "xauth"])
    {
        return Kind::Credential;
    }
    let of = ["device", "install", "installation", "instance", "advertising", "ad", "mobile", "client", "user", "customer", "account", "profile", "member", "android", "app"];
    if has(&["uuid", "guid", "udid", "imei"]) || of.iter().any(|o| ["id", "uid"].iter().any(|id| all == format!("{o}{id}") || all == format!("x{o}{id}"))) {
        return Kind::Id;
    }
    Kind::Other
}

/// Whether a value is to be covered on the screen: by the name it has, or for it looks like a key.
pub fn is_secret(name: &str, value: &str) -> bool {
    let key_like = || {
        value.len() >= 20
            && value.bytes().all(|b| b.is_ascii_alphanumeric() || b"-_.=+/~".contains(&b))
            && value.bytes().any(|b| b.is_ascii_digit())
            && value.bytes().any(|b| b.is_ascii_alphabetic())
    };
    !value.is_empty() && (matches!(kind_of(name, false), Kind::Credential | Kind::Id) || ["password", "pass", "pwd", "basicauth"].contains(&plain(name).as_str()) || key_like())
}

/// "X-Device-Id" as "deviceId".
fn variable_name(name: &str) -> String {
    let mut words = words(name);
    if words.len() > 1 && words[0] == "x" {
        words.remove(0);
    }
    let mut out = String::new();
    for (i, w) in words.iter().enumerate() {
        let mut c = w.chars();
        match c.next() {
            Some(first) if i > 0 => {
                out.extend(first.to_uppercase());
                out.push_str(c.as_str());
            }
            _ => out.push_str(w),
        }
    }
    out.chars().take(60).collect()
}

/// "https://api.shop.example" of a URL, as it is written.
fn base_of(url: &str) -> Option<&str> {
    let u = split_url(url);
    let scheme = u.scheme?;
    if u.authority.is_empty() || u.authority.contains(['@', '{', '}']) {
        return None;
    }
    Some(&url[..scheme.len() + 3 + u.authority.len()])
}

/// "Bearer " and what comes after it; an empty prefix for a value that is all of it.
fn split_scheme(value: &str) -> Option<(&str, &str)> {
    match value.split_once(' ') {
        None => Some(("", value)),
        Some((s, rest)) if s.bytes().all(|b| b.is_ascii_alphabetic()) && !rest.is_empty() && !rest.contains([' ', ',']) => Some((&value[..s.len() + 1], rest)),
        // Digest, AWS4-HMAC-SHA256 and others that sign one request.
        _ => None,
    }
}

/// One value found in one place of a request.
struct Seen {
    part: &'static str,
    name: String,
    prefix: String,
    value: String,
    kind: Kind,
    /// A new value takes the place of the old one: tokens expire.
    any: bool,
}

fn seen_in(r: &SavedRequest) -> Vec<Seen> {
    let mut out = Vec::new();
    let fits = |v: &str| !v.is_empty() && v.len() <= MAX_VALUE && !v.contains("{{") && !v.contains("}}");
    if let Some(base) = base_of(&r.url) {
        out.push(Seen { part: BASE, name: String::new(), prefix: String::new(), value: base.into(), kind: Kind::Base, any: false });
    }
    let expires = |name: &str| matches!(plain(name).as_str(), "auth" | "sid" | "jwt" | "cookie") || ["token", "session", "xauth"].iter().any(|p| plain(name).contains(p));
    for h in r.headers.iter().filter(|h| !h.disabled && !h.name.starts_with(':') && fits(&h.value)) {
        let kind = kind_of(&h.name, true);
        if kind == Kind::No {
            continue;
        }
        let whole = ("", h.value.as_str());
        let auth = h.name.eq_ignore_ascii_case("authorization") || h.name.eq_ignore_ascii_case("proxy-authorization");
        let (prefix, value) = match kind {
            Kind::Credential if !h.name.eq_ignore_ascii_case("cookie") => match split_scheme(&h.value) {
                Some(s) => s,
                None if auth => continue,
                None => whole,
            },
            _ => whole,
        };
        let any = if auth { !prefix.eq_ignore_ascii_case("basic ") } else { kind == Kind::Credential && expires(&h.name) };
        out.push(Seen { part: HEADER, name: h.name.to_ascii_lowercase(), prefix: prefix.into(), value: value.into(), kind, any });
    }
    for (name, value) in split_url(&r.url).query.unwrap_or("").split('&').filter_map(|p| p.split_once('=')) {
        let kind = kind_of(name, false);
        if kind != Kind::No && !name.is_empty() && fits(value) {
            out.push(Seen { part: QUERY, name: name.into(), prefix: String::new(), value: value.into(), kind, any: kind == Kind::Credential && expires(name) });
        }
    }
    out
}

/// The host, the part, the name and the prefix of a place, and the variable in it.
type Places = BTreeMap<(String, &'static str, String, String), String>;

/// Which variable the saved requests of a host have in a place: `{{token}}` after "Bearer ".
fn in_place(doc: &Value) -> Places {
    fn whole(s: &str) -> Option<&str> {
        variable_at(s).filter(|(name, len)| *len == s.len() && !name.starts_with('$')).map(|(name, _)| name)
    }
    /// `guess`: of requests whose address has no value, by the folder they were saved into; None
    /// where they have different ones.
    fn walk(doc: &Value, items: &[Value], folder: &str, out: &mut Places, guess: &mut BTreeMap<(String, &'static str, String, String), Option<String>>) {
        for it in items {
            if is_folder(it) {
                let name = if folder.is_empty() { text(&it["name"]).trim().to_lowercase() } else { folder.to_string() };
                walk(doc, list(&it["item"]), &name, out, guess);
                continue;
            }
            if !it["request"].to_string().contains("{{") {
                continue;
            }
            let (r, _) = read_request(&it["request"]);
            let host = request_host(doc, &r.url);
            let mut put = |part, name: String, prefix: String, var: &str| {
                if !host.contains("{{") {
                    out.insert((host.clone(), part, name, prefix), var.to_string());
                    return;
                }
                let one = guess.entry((folder.to_string(), part, name, prefix)).or_insert_with(|| Some(var.to_string()));
                if one.as_deref() != Some(var) {
                    *one = None;
                }
            };
            if let Some((name, len)) = variable_at(&r.url) {
                if matches!(r.url.as_bytes().get(len), None | Some(b'/' | b'?' | b'#')) {
                    put(BASE, String::new(), String::new(), name);
                }
            }
            for h in r.headers.iter().filter(|h| !h.disabled) {
                let (prefix, rest) = match h.value.find("{{") {
                    Some(i) => h.value.split_at(i),
                    None => continue,
                };
                if let Some(name) = whole(rest) {
                    put(HEADER, h.name.to_ascii_lowercase(), prefix.to_ascii_lowercase(), name);
                }
            }
            for (k, v) in split_url(&r.url).query.unwrap_or("").split('&').filter_map(|p| p.split_once('=')) {
                if let Some(name) = whole(v) {
                    put(QUERY, k.into(), String::new(), name);
                }
            }
        }
    }
    let (mut out, mut guess) = (BTreeMap::new(), BTreeMap::new());
    walk(doc, list(&doc["item"]), "", &mut out, &mut guess);
    for (place, var) in guess {
        if let Some(var) = var {
            out.entry(place).or_insert(var);
        }
    }
    out
}

struct Found {
    kind: Kind,
    any: bool,
    /// The latest one counts.
    value: String,
    values: HashSet<String>,
    requests: u32,
    order: usize,
}

/// What of `flows` (the oldest first) can be variables of the collection `doc`.
pub(super) fn propose(doc: &Value, flows: impl Iterator<Item = Captured>) -> Vec<VariableProposal> {
    let mut found: BTreeMap<(String, &'static str, String, String, String), Found> = BTreeMap::new();
    let mut all = 0;
    for flow in flows {
        let Ok(r) = flow.request.checked() else { continue };
        all += 1;
        let host = host_of(&r.url);
        let mut here = HashSet::new();
        for s in seen_in(&r) {
            // Another port or scheme is another address; other places have one value at a time.
            let own = if s.part == BASE { s.value.clone() } else { String::new() };
            let key = (host.clone(), s.part, s.name, s.prefix.to_ascii_lowercase(), own);
            let order = found.len();
            let first = here.insert(key.clone());
            let f = found.entry(key).or_insert(Found { kind: s.kind, any: s.any, value: String::new(), values: HashSet::new(), requests: 0, order });
            f.requests += u32::from(first && (s.any || f.value.is_empty() || f.value == s.value));
            if !s.any && !f.value.is_empty() && f.value != s.value {
                f.requests = 1;
            }
            f.values.insert(s.value.clone());
            f.value = s.value;
        }
    }

    let known = in_place(doc);
    // An id is the same id under any other name.
    let told: HashSet<String> =
        found.values().filter(|f| matches!(f.kind, Kind::Credential | Kind::Id) && f.value.len() >= TELLING).map(|f| f.value.clone()).collect();
    let mut found: Vec<_> = found
        .into_iter()
        .filter(|((host, part, name, prefix, _), f)| {
            f.kind != Kind::Other
                || told.contains(&f.value)
                || known.contains_key(&(host.clone(), *part, name.clone(), prefix.clone()))
                || (f.requests > 1 && f.values.len() == 1 && f.value.len() > 1 && !matches!(f.value.as_str(), "true" | "false" | "null") && !f.value.contains("://"))
        })
        .collect();
    found.sort_by_key(|(_, f)| (f.kind, f.order));

    let vars: BTreeMap<String, String> =
        list(&doc["variable"]).iter().filter(|v| v.is_object() && v["disabled"] != true).map(|v| (variable_key(v), text(&v["value"]))).collect();
    // Not the empty ones: an empty value is a value.
    let unset: HashSet<String> =
        list(&doc["variable"]).iter().filter(|v| v.is_object() && v["disabled"] != true && v["value"].is_null()).map(variable_key).collect();
    let bases = found.iter().filter(|(_, f)| f.kind == Kind::Base).count();
    let mut addresses: HashMap<String, usize> = HashMap::new();
    for ((host, ..), _) in found.iter().filter(|(_, f)| f.kind == Kind::Base) {
        *addresses.entry(host.clone()).or_default() += 1;
    }
    let mut out: Vec<VariableProposal> = Vec::new();
    for ((host, part, name, prefix, _), f) in found {
        let place = VariablePlace { host: host.clone(), kind: part.into(), name: name.clone(), prefix: prefix.clone(), any: f.any, requests: f.requests };
        let there = known.get(&(host.clone(), part, name.clone(), prefix.clone())).filter(|k| vars.contains_key(*k) && !out.iter().any(|p| p.key == **k));
        // One without a value waits for it, but not for either of two: http and https of a host.
        let there = there.filter(|k| f.kind != Kind::Base || vars[*k] == f.value || (unset.contains(*k) && addresses[&host] == 1));
        let waits = there.filter(|k| unset.contains(*k));
        // The same long value elsewhere is the same variable: the one that waits for it, if any.
        if f.value.len() >= TELLING && f.kind != Kind::Base {
            let same = out.iter_mut().find(|p| p.value == f.value && !p.places.iter().any(|x| x.kind == BASE));
            if let Some(p) = same.filter(|p| waits.is_none() || !p.known) {
                if let Some(k) = waits {
                    p.key = k.clone();
                    p.known = true;
                }
                p.places.push(place);
                p.ticked |= f.kind != Kind::Other || waits.is_some();
                continue;
            }
        }
        let wanted = match (f.kind, prefix.as_str()) {
            // A second host of the collection is named after itself, as several at once are.
            (Kind::Base, _) if bases == 1 && vars.get("baseUrl").is_none_or(|v| *v == f.value) => "baseUrl".to_string(),
            (Kind::Base, _) => variable_name(&format!("{} url", host.rsplit_once('.').map_or(host.as_str(), |(h, _)| h))),
            (_, "basic ") => "basicAuth".into(),
            _ if name == "authorization" => "token".into(),
            _ => variable_name(&name),
        };
        let wanted = if wanted.is_empty() { "value".into() } else { wanted };
        let key = match there {
            Some(k) => k.clone(),
            // A name taken by something else gets a number.
            None => (1..)
                .map(|i| if i == 1 { wanted.clone() } else { format!("{wanted}{i}") })
                .find(|k| !out.iter().any(|p| p.key == *k) && vars.get(k).is_none_or(|v| *v == f.value) && !(vars.get(k).is_none() && is_off(doc, k)))
                .unwrap_or(wanted),
        };
        let before = vars.get(&key);
        let ticked = f.kind != Kind::Other && name != "cookie" || waits.is_some() || before.is_some_and(|v| *v == f.value);
        out.push(VariableProposal {
            secret: f.kind != Kind::Base && is_secret(&key, &f.value) || matches!(f.kind, Kind::Credential | Kind::Id),
            known: before.is_some(),
            update: waits.is_none() && before.is_some_and(|v| *v != f.value),
            key,
            found: f.value.clone(),
            value: f.value,
            ticked,
            requests: 0,
            places: vec![place],
        });
    }
    let mut others = 0;
    out.retain(|p| {
        others += usize::from(!p.ticked);
        p.ticked || others <= MAX_OTHER
    });
    out.truncate(MAX);
    for p in &mut out {
        p.requests = p.places.iter().map(|x| x.requests).max().unwrap_or(0).min(all);
        p.places.sort_by_key(|x| std::cmp::Reverse(x.requests));
    }
    out
}

/// A name that is there but switched off: not to be used again by chance.
fn is_off(doc: &Value, key: &str) -> bool {
    list(&doc["variable"]).iter().any(|v| variable_key(v) == key && v["disabled"] == true)
}

/// The proposals that were taken, on their way into the requests.
pub(super) struct Picks<'a>(pub &'a [VariableProposal]);

impl Picks<'_> {
    /// Puts `{{name}}` into the places of the request; `host` is where it goes. True when it did.
    pub fn put(&self, r: &mut SavedRequest, host: &str) -> bool {
        let mut done = false;
        for p in self.0 {
            let var = format!("{{{{{}}}}}", p.key);
            for place in p.places.iter().filter(|x| x.host == host) {
                let fits = |v: &str| !v.contains("{{") && (place.any || v == p.found);
                match place.kind.as_str() {
                    BASE => {
                        if base_of(&r.url).is_some_and(|b| b == p.found) {
                            r.url.replace_range(..p.found.len(), &var);
                            done = true;
                        }
                    }
                    HEADER if place.name == "cookie" => {
                        // The value is that of all of them: saved before, there may be several.
                        let ours = |h: &SavedHeader| !h.disabled && h.name.eq_ignore_ascii_case("cookie");
                        let all: Vec<&str> = r.headers.iter().filter(|h| ours(h)).map(|h| h.value.as_str()).collect();
                        let all = all.join("; ");
                        if !all.is_empty() && fits(&all) {
                            let mut first = true;
                            r.headers.retain(|h| !ours(h) || std::mem::take(&mut first));
                            if let Some(h) = r.headers.iter_mut().find(|h| ours(h)) {
                                h.value = var.clone();
                            }
                            done = true;
                        }
                    }
                    HEADER => {
                        for h in r.headers.iter_mut().filter(|h| !h.disabled && h.name.eq_ignore_ascii_case(&place.name)) {
                            let at = place.prefix.len();
                            if !h.value.get(..at).is_some_and(|s| s.eq_ignore_ascii_case(&place.prefix)) {
                                continue;
                            }
                            // Another scheme is another login.
                            let bare = !place.any || at > 0 || !h.value.contains(' ');
                            if bare && !h.value[at..].is_empty() && fits(&h.value[at..]) {
                                h.value.replace_range(at.., &var);
                                done = true;
                            }
                        }
                    }
                    QUERY => {
                        let Some(q) = split_url(&r.url).query else { continue };
                        let start = q.as_ptr() as usize - r.url.as_ptr() as usize;
                        let new: Vec<String> = q
                            .split('&')
                            .map(|s| match s.split_once('=') {
                                Some((k, v)) if k == place.name && !v.is_empty() && fits(v) => format!("{k}={var}"),
                                _ => s.to_string(),
                            })
                            .collect();
                        let (new, end) = (new.join("&"), start + q.len());
                        if new != r.url[start..end] {
                            r.url.replace_range(start..end, &new);
                            done = true;
                        }
                    }
                    _ => {}
                }
            }
        }
        done
    }

    /// Puts their values among the variables of the collection; how many are new or changed.
    pub fn save(&self, doc: &mut Value) -> u32 {
        let mut n = 0;
        if !self.0.is_empty() && !doc["variable"].is_array() {
            doc["variable"] = json!([]);
        }
        let Some(vars) = doc["variable"].as_array_mut() else { return 0 };
        for p in self.0 {
            // The last of a name counts.
            match vars.iter_mut().rfind(|v| v.is_object() && v["disabled"] != true && variable_key(v) == p.key) {
                Some(v) if text(&v["value"]) == p.value => {}
                Some(v) => {
                    v["value"] = json!(p.value);
                    n += 1;
                }
                None => {
                    vars.push(json!({ "key": p.key, "value": p.value }));
                    n += 1;
                }
            }
        }
        n
    }
}

/// How many requests each variable is in: named by the request, by the auth in force for it, or by
/// the value of another variable it needs.
pub(super) fn uses(doc: &Value) -> BTreeMap<String, u32> {
    fn names(v: &Value, out: &mut HashSet<String>) {
        match v {
            Value::String(s) => each_name(s, |name| {
                out.insert(name.to_string());
            }),
            Value::Array(a) => a.iter().for_each(|v| names(v, out)),
            Value::Object(o) => o.iter().filter(|(k, _)| *k != INTERNAL && *k != "description").for_each(|(_, v)| names(v, out)),
            _ => {}
        }
    }
    fn walk(doc: &Value, at: &mut Vec<usize>, inside: &HashMap<String, HashSet<String>>, out: &mut BTreeMap<String, u32>) {
        for (i, it) in list(&item_at(doc, at)["item"]).iter().enumerate() {
            at.push(i);
            if is_folder(it) {
                walk(doc, at, inside, out);
            } else {
                let mut here = HashSet::new();
                names(&it["request"], &mut here);
                if let Some((_, auth)) = auth_of(doc, at) {
                    names(auth, &mut here);
                }
                let mut next: Vec<String> = here.iter().cloned().collect();
                while let Some(name) = next.pop() {
                    for name in inside.get(&name).into_iter().flatten() {
                        if here.insert(name.clone()) {
                            next.push(name.clone());
                        }
                    }
                }
                here.into_iter().for_each(|n| *out.entry(n).or_default() += 1);
            }
            at.pop();
        }
    }
    // The last of a name counts.
    let inside = list(&doc["variable"])
        .iter()
        .filter(|v| v.is_object() && v["disabled"] != true)
        .map(|v| {
            let mut named = HashSet::new();
            names(&v["value"], &mut named);
            (variable_key(v), named)
        })
        .collect();
    let mut out = BTreeMap::new();
    walk(doc, &mut Vec::new(), &inside, &mut out);
    out
}

fn each_name(s: &str, mut f: impl FnMut(&str)) {
    let mut rest = s;
    while let Some(i) = rest.find("{{") {
        rest = &rest[i..];
        match variable_at(rest) {
            Some((name, len)) => {
                f(name);
                rest = &rest[len..];
            }
            None => rest = &rest[1..],
        }
    }
}

fn renamed(s: &str, names: &BTreeMap<String, String>) -> String {
    let mut out = String::with_capacity(s.len());
    let mut rest = s;
    while let Some(i) = rest.find("{{") {
        out.push_str(&rest[..i]);
        rest = &rest[i..];
        let len = match variable_at(rest) {
            Some((name, len)) => {
                match names.get(name) {
                    Some(new) => out.push_str(&format!("{{{{{new}}}}}")),
                    None => out.push_str(&rest[..len]),
                }
                len
            }
            None => {
                out.push('{');
                1
            }
        };
        rest = &rest[len..];
    }
    out + rest
}

/// Gives variables other names wherever they are used: in requests, auth and other variables.
pub(super) fn rename(v: &mut Value, names: &BTreeMap<String, String>) {
    match v {
        Value::String(s) if s.contains("{{") => *s = renamed(s, names),
        Value::Array(a) => a.iter_mut().for_each(|v| rename(v, names)),
        Value::Object(o) => {
            for (key, v) in o {
                rename(v, names);
                // The exact bytes of a body are what is sent, whatever the form beside them says.
                let Some(kept) = v.get_mut("bodyBase64").filter(|_| key == INTERNAL) else { continue };
                let body = kept.as_str().and_then(|b| STANDARD.decode(b).ok()).unwrap_or_default();
                if let Some(s) = body_text(&body).filter(|s| s.contains("{{")) {
                    *kept = json!(STANDARD.encode(renamed(s, names)));
                }
            }
        }
        _ => {}
    }
}

/// The request with the variables of the collection in it, as it was captured: only what
/// [`SavedRequest::fingerprint`] looks at.
pub(super) fn filled(doc: &Value, r: &SavedRequest) -> Option<SavedRequest> {
    if !r.url.contains("{{") {
        return None;
    }
    let mut vars = Variables::of(doc);
    let url = vars.put(&r.url, super::Escape::None).ok()?;
    vars.missing.is_empty().then(|| SavedRequest { url, ..r.clone() })
}
