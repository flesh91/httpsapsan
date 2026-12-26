//! User- and community-written security rules, as JSON. They run beside the built-in checks
//! (findings.rs): each is a declarative match (a substring or a regex, over chosen parts of a
//! flow), never code, so loading somebody else's rules is safe. The list is kept as JSON on disk
//! and can be exported and imported whole.

use std::path::Path;
use std::collections::BTreeMap;
use std::hash::{Hash, Hasher};
use std::sync::atomic::{AtomicI32, Ordering};

use anyhow::{bail, Context, Result};
use once_cell::sync::Lazy;
use parking_lot::{Mutex, RwLock};
use regex::{Regex, RegexBuilder};
use serde::{Deserialize, Serialize};

use crate::api::model::{RiskLevel, RuleFault, RuleFaultKind};

const RULES_FILE: &str = "security_rules.json";
const SWITCHES_FILE: &str = "security_rules_switches.json";
const MAX_RULES: usize = 200;
const MAX_PATTERN: usize = 1000;
/// Every other text of a rule: each finding it makes carries a copy.
const MAX_TEXT: usize = 10_000;

/// Which part of a flow a rule looks at. Empty list means all of them.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Place {
    Url,
    RequestHeader,
    RequestBody,
    ResponseHeader,
    ResponseBody,
}

fn default_true() -> bool {
    true
}

/// One rule, exactly as it is written in JSON.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CustomRule {
    pub id: String,
    pub title: String,
    /// "low", "medium" or "high".
    pub level: String,
    #[serde(default = "default_true")]
    pub unproven: bool,
    #[serde(default)]
    pub why: String,
    #[serde(default)]
    pub fix: String,
    /// A host glob (e.g. `*.example.com`); empty matches any host.
    #[serde(default)]
    pub host: String,
    /// An HTTP method; empty matches any.
    #[serde(default)]
    pub method: String,
    /// Where to look; empty means everywhere.
    #[serde(default)]
    pub places: Vec<Place>,
    /// A plain substring to find. One of `contains` or `regex` is required.
    #[serde(default)]
    pub contains: String,
    /// A regular expression to match.
    #[serde(default)]
    pub regex: String,
    #[serde(default)]
    pub ignore_case: bool,
    /// The id of a built-in rule (`HS-1302`) whose check it runs, as Wazuh's `if_sid`: with its own
    /// level, title and host, and with its own words where they are given. No pattern then.
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub based_on: String,
    /// The words in place of the built-in ones, under the names they have in the built-in rule:
    /// `fields`, `values`, `value_parts`, `objects`, `headers`, `name_contains`, `path_without`.
    #[serde(flatten)]
    pub words: BTreeMap<String, serde_json::Value>,
    /// Turned off it stays in the list and finds nothing.
    #[serde(default = "default_true")]
    pub enabled: bool,
}

impl CustomRule {
    pub fn risk(&self) -> RiskLevel {
        match self.level.as_str() {
            "high" => RiskLevel::High,
            "low" => RiskLevel::Low,
            _ => RiskLevel::Medium,
        }
    }
}

/// What a rule looks by, made once.
pub enum Match {
    Pattern(Regex),
    Builtin(crate::findings::Base),
}

pub struct Compiled {
    pub rule: CustomRule,
    pub by: Match,
}

static RULES: Lazy<RwLock<Vec<Compiled>>> = Lazy::new(|| RwLock::new(Vec::new()));
/// What the rules and the switches are now, as a number: the same after a restart, another after a
/// change. Flows checked under another one are checked again (findings.rs).
static STATE: AtomicI32 = AtomicI32::new(0);
/// Held while the rules are saved: the file and the memory say the same, and nothing comes between
/// the check that the rules are those the page read and their change.
static SAVING: Mutex<()> = Mutex::new(());

/// The built-in rules the user turned on or off, by id. Those not here are as they come.
#[cfg(not(test))]
static SWITCHES: Lazy<RwLock<BTreeMap<String, bool>>> = Lazy::new(Default::default);
// Tests run side by side: a rule turned off in one must not be off in the others.
#[cfg(test)]
thread_local!(static SWITCHES: RwLock<BTreeMap<String, bool>> = Default::default());

#[cfg(not(test))]
fn switches<R>(f: impl FnOnce(&RwLock<BTreeMap<String, bool>>) -> R) -> R {
    f(&SWITCHES)
}
#[cfg(test)]
fn switches<R>(f: impl FnOnce(&RwLock<BTreeMap<String, bool>>) -> R) -> R {
    SWITCHES.with(f)
}

pub fn state() -> i32 {
    STATE.load(Ordering::Relaxed)
}

fn note_state() {
    let mut h = std::collections::hash_map::DefaultHasher::new();
    json().hash(&mut h);
    switches(|s| s.read().hash(&mut h));
    STATE.store(h.finish() as i32, Ordering::Relaxed);
}

/// What the user set for a built-in rule, if anything.
pub fn switched(id: &str) -> Option<bool> {
    switches(|s| s.read().get(id).copied())
}

/// The switches as JSON: `{"HS-1001": false}`.
pub fn switches_json() -> String {
    switches(|s| serde_json::to_string(&*s.read())).unwrap_or_else(|_| "{}".to_owned())
}

/// Turns a built-in rule on or off, and keeps that.
pub fn switch(id: &str, on: bool, dir: Option<&Path>) -> Result<()> {
    let _saving = SAVING.lock();
    let mut next = switches(|s| s.read().clone());
    next.insert(id.to_owned(), on);
    if let Some(dir) = dir {
        crate::disk::replace(&dir.join(SWITCHES_FILE), &serde_json::to_vec(&next)?).context("cannot save the rules")?;
    }
    switches(|s| *s.write() = next);
    note_state();
    Ok(())
}

/// Compiles the rules and checks them; returns a readable error for the UI.
fn compile(rules: Vec<CustomRule>) -> Result<Vec<Compiled>> {
    if rules.len() > MAX_RULES {
        bail!("too many rules (at most {MAX_RULES})");
    }
    let mut seen = std::collections::HashSet::new();
    let mut out = Vec::new();
    for r in rules {
        if r.id.trim().is_empty() || r.title.trim().is_empty() {
            bail!("a rule needs an id and a title");
        }
        if [&r.id, &r.title, &r.why, &r.fix, &r.host, &r.method].iter().any(|s| s.len() > MAX_TEXT) {
            bail!("a rule has too long a text");
        }
        if !seen.insert(r.id.clone()) {
            bail!("two rules share the id \"{}\"", r.id);
        }
        if !r.based_on.is_empty() {
            if !r.contains.is_empty() || !r.regex.is_empty() {
                bail!("rule \"{}\": based_on goes without a contains or a regex", r.id);
            }
            let base = crate::findings::Base::new(&r.based_on, &r.words).with_context(|| format!("rule \"{}\"", r.id))?;
            out.push(Compiled { rule: r, by: Match::Builtin(base) });
            continue;
        }
        if r.contains.is_empty() && r.regex.is_empty() {
            bail!("rule \"{}\" needs a contains or a regex", r.id);
        }
        if r.contains.len() > MAX_PATTERN || r.regex.len() > MAX_PATTERN {
            bail!("rule \"{}\" has too long a pattern", r.id);
        }
        // A plain `contains` becomes an escaped regex, so there is one matching path.
        let pattern = if r.regex.is_empty() { regex::escape(&r.contains) } else { r.regex.clone() };
        let regex = RegexBuilder::new(&pattern)
            .case_insensitive(r.ignore_case)
            .size_limit(1 << 20)
            .build()
            .with_context(|| format!("rule \"{}\": bad regex", r.id))?;
        out.push(Compiled { rule: r, by: Match::Pattern(regex) });
    }
    Ok(out)
}

/// What is wrong with one rule, if anything.
pub fn fault(json: &str) -> Option<RuleFault> {
    let other = |e: &anyhow::Error| Some(RuleFault { kind: RuleFaultKind::Rule, reason: format!("{e:#}"), at: None });
    let rule: CustomRule = match serde_json::from_str(json) {
        Ok(r) => r,
        Err(e) => return other(&e.into()),
    };
    // One too long is not even read: a short text can stand for a huge class.
    if rule.regex.len() <= MAX_PATTERN {
        let bad = regex_fault(&rule.regex);
        if bad.is_some() {
            return bad;
        }
    }
    let e = compile(vec![rule]).err()?;
    match e.downcast_ref::<regex::Error>() {
        // It reads well, so it is its size.
        Some(regex::Error::CompiledTooBig(_)) => Some(RuleFault { kind: RuleFaultKind::TooBig, reason: "the pattern is too big".to_owned(), at: None }),
        Some(e) => Some(RuleFault { kind: RuleFaultKind::Regex, reason: e.to_string(), at: None }),
        None => other(&e),
    }
}

/// The first mistake in the syntax of a regex.
fn regex_fault(pattern: &str) -> Option<RuleFault> {
    use regex_syntax::ast::ErrorKind as K;
    use RuleFaultKind as F;
    let at = |offset: usize| pattern.get(..offset).map(|s| s.chars().count() as u32 + 1);
    match regex_syntax::parse(pattern).err()? {
        regex_syntax::Error::Parse(e) => {
            let kind = match e.kind() {
                K::GroupUnclosed => F::GroupUnclosed,
                K::GroupUnopened => F::GroupUnopened,
                K::ClassUnclosed => F::ClassUnclosed,
                K::RepetitionMissing => F::NothingToRepeat,
                K::UnsupportedLookAround => F::LookAround,
                K::UnsupportedBackreference => F::BackReference,
                K::EscapeUnrecognized | K::EscapeUnexpectedEof => F::Escape,
                _ => F::Regex,
            };
            Some(RuleFault { kind, reason: e.kind().to_string(), at: at(e.span().start.offset) })
        }
        regex_syntax::Error::Translate(e) => Some(RuleFault { kind: F::Regex, reason: e.kind().to_string(), at: at(e.span().start.offset) }),
        e => Some(RuleFault { kind: F::Regex, reason: e.to_string(), at: None }),
    }
}

/// Replaces the whole list from JSON, saving it. Validates first; on an error nothing changes.
pub fn set(json: &str, dir: Option<&Path>) -> Result<()> {
    set_from(None, json, dir).map(|_| ())
}

/// As `set`, but only while the rules are still at the state `from`; false when they are not.
pub fn set_from(from: Option<i32>, json: &str, dir: Option<&Path>) -> Result<bool> {
    let rules: Vec<CustomRule> = if json.trim().is_empty() {
        Vec::new()
    } else {
        serde_json::from_str(json).context("the rules are not valid JSON")?
    };
    let _saving = SAVING.lock();
    if from.is_some_and(|s| s != state()) {
        return Ok(false);
    }
    let compiled = compile(rules)?;
    if let Some(dir) = dir {
        crate::disk::replace(&dir.join(RULES_FILE), json.as_bytes()).context("cannot save the rules")?;
    }
    *RULES.write() = compiled;
    note_state();
    Ok(true)
}

/// The rules as JSON, for export.
pub fn json() -> String {
    let guard = RULES.read();
    let rules: Vec<&CustomRule> = guard.iter().map(|c| &c.rule).collect();
    serde_json::to_string_pretty(&rules).unwrap_or_else(|_| "[]".to_owned())
}

/// Reads the saved rules at start. A broken file is put aside, not fatal.
pub fn load(dir: &Path) {
    let read = |name: &str, put: &dyn Fn(&str) -> Result<()>| {
        let file = dir.join(name);
        let Ok(bytes) = std::fs::read(&file) else { return };
        if let Err(e) = std::str::from_utf8(&bytes).map_err(Into::into).and_then(put) {
            log::warn!("{name}: {e}");
            let _ = crate::disk::put_aside(&file);
        }
    };
    read(RULES_FILE, &|text| set(text, None));
    read(SWITCHES_FILE, &|text| {
        let m = serde_json::from_str(text)?;
        switches(|s| *s.write() = m);
        Ok(())
    });
    note_state();
}

/// Runs `f` over the compiled rules.
pub fn with<R>(f: impl FnOnce(&[Compiled]) -> R) -> R {
    f(&RULES.read())
}

/// Forgets every rule (tests, and a fresh start).
#[cfg(test)]
pub fn clear() {
    *RULES.write() = Vec::new();
    switches(|s| s.write().clear());
    note_state();
}

#[cfg(test)]
pub static TEST_GUARD: parking_lot::ReentrantMutex<()> = parking_lot::ReentrantMutex::new(());

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_mistake_in_a_regex_is_named_with_its_place() {
        use RuleFaultKind as F;
        let of = |regex: &str| fault(&serde_json::json!({ "id": "a", "title": "T", "level": "low", "regex": regex }).to_string());
        for (regex, kind, at) in [
            ("ab(c", F::GroupUnclosed, Some(3)),
            ("ab)", F::GroupUnopened, Some(3)),
            ("[a-z", F::ClassUnclosed, Some(1)),
            ("*a", F::NothingToRepeat, Some(1)),
            ("a(?=b)", F::LookAround, Some(2)),
            ("(?<!a)b", F::LookAround, Some(1)),
            (r"(a)\1", F::BackReference, Some(4)),
            (r"a\y", F::Escape, Some(2)),
            // Characters are counted, not bytes.
            ("ключ(", F::GroupUnclosed, Some(5)),
            ("a{2,1}", F::Regex, Some(2)),
            (r"\w{1000}{1000}", F::TooBig, None),
        ] {
            let f = of(regex).unwrap_or_else(|| panic!("{regex}"));
            assert_eq!((f.kind, f.at), (kind, at), "{regex}: {}", f.reason);
        }
        // Every one that the list would refuse is refused here, and the good ones pass.
        for regex in [r"sk_live_[0-9a-z]+", r"(?i)token=\w{8,}", "a|b"] {
            assert_eq!(of(regex), None, "{regex}");
        }
        let other = fault(r#"{"id":"a","title":"T","level":"low","based_on":"HS-1"}"#).unwrap();
        assert_eq!(other.kind, F::Rule);
        assert_eq!(of(&"a".repeat(MAX_PATTERN + 1)).unwrap().kind, F::Rule);
        assert_eq!(fault(r#"{"id":"a","title":"T","level":"low","contains":"a(b"}"#), None);
    }

    #[test]
    fn set_validates_and_json_round_trips() {
        let _g = TEST_GUARD.lock();
        clear();
        let ok = r#"[{"id":"a","title":"Secret key","level":"high","regex":"sk_live_[0-9a-z]+","places":["response_body"]}]"#;
        set(ok, None).unwrap();
        assert!(json().contains("sk_live_"));
        with(|rs| {
            assert_eq!(rs.len(), 1);
            assert_eq!(rs[0].rule.risk(), RiskLevel::High);
            assert!(rs[0].rule.unproven, "unproven defaults to true");
            assert!(matches!(&rs[0].by, Match::Pattern(re) if re.is_match("sk_live_abc")));
        });

        let before = json();
        assert!(set(r#"[{"id":"b","title":"x","level":"high","regex":"("}]"#, None).is_err(), "bad regex rejected");
        assert!(set(r#"[{"id":"c","title":"x","level":"high"}]"#, None).is_err(), "no pattern rejected");
        assert!(set(r#"[{"id":"d","title":"x","level":"high","contains":"a"},{"id":"d","title":"y","level":"low","contains":"b"}]"#, None).is_err(), "duplicate id rejected");
        assert_eq!(json(), before, "a rejected set changes nothing");

        let was = state();
        set("", None).unwrap();
        with(|rs| assert!(rs.is_empty()));
        assert_ne!(state(), was, "a change is seen");
    }

    #[test]
    fn saves_and_reads_back_from_disk() {
        let _g = TEST_GUARD.lock();
        clear();
        let dir = std::env::temp_dir().join(format!("hs-rules-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        set(r#"[{"id":"k","title":"T","level":"medium","contains":"token="}]"#, Some(&dir)).unwrap();
        switch("HS-1001", false, Some(&dir)).unwrap();
        let was = state();
        clear();
        assert_ne!(state(), was);
        load(&dir);
        with(|rs| assert!(rs.len() == 1 && rs[0].rule.enabled));
        assert_eq!((switched("HS-1001"), switched("HS-1002")), (Some(false), None));
        assert_eq!(state(), was, "the same after a restart: nothing is checked twice");
        // Files that cannot be read are kept beside the ones the next save makes.
        clear();
        for name in [RULES_FILE, SWITCHES_FILE] {
            std::fs::write(dir.join(name), "[{").unwrap();
        }
        load(&dir);
        switch("HS-1003", true, Some(&dir)).unwrap();
        set("[]", Some(&dir)).unwrap();
        let mut names: Vec<_> = std::fs::read_dir(&dir).unwrap().map(|e| e.unwrap().file_name().into_string().unwrap()).collect();
        names.sort();
        assert_eq!(names, [RULES_FILE.to_owned(), format!("{RULES_FILE}.unread"), SWITCHES_FILE.to_owned(), format!("{SWITCHES_FILE}.unread")]);
        assert_eq!(switched("HS-1001"), None);
        clear();
        std::fs::remove_dir_all(&dir).ok();
    }
}
