//! A report of steps as one HTML file: the pictures of the screen beside the requests of the moment.
//!
//! It goes to others, so what lets somebody in is hidden (hide.rs) and everything that came over the
//! network is written as text. The file has no scripts and asks for nothing from outside, and says
//! so to the browser as well: a mistake here would still run nothing.

use std::io::{self, Write};

use base64::{engine::general_purpose::STANDARD, Engine};

use crate::api::model::{Header, ReportRequest, ReportStep, ReportWords};
use crate::export::header;
use crate::hide::{Hide, CLOSE, OPEN};
use crate::steps::{Shot, Side, StepView};
use crate::store::FlowStore;

/// So much of a body is shown, laid out.
const SHOWN: usize = 16 * 1024;
/// So much of one is read at all.
const READ: usize = 256 * 1024;
const DECODED: usize = 8 * 1024 * 1024;
const MESSAGES: usize = 30;

const STYLE: &str = include_str!("report.css");

struct Writer<'a> {
    store: &'a FlowStore,
    r: &'a ReportRequest,
    hide: Hide,
}

/// Writes the report `r` asks for, step by step; one deleted meanwhile is left out.
pub fn write(store: &FlowStore, r: &ReportRequest, out: &mut impl Write) -> io::Result<()> {
    let views = store.steps.list();
    let steps: Vec<(&ReportStep, &StepView)> = r.steps.iter().filter_map(|s| Some((s, views.iter().find(|v| v.id == s.id)?))).collect();
    let mut w = Writer { store, r, hide: Hide::new(!r.show_secrets) };
    // Twice: a secret may stand where nothing tells it is one, before it comes under its name.
    if !r.show_secrets {
        steps.iter().for_each(|(s, v)| drop(w.requests(s, v)));
        w.hide.know();
    }
    write!(
        out,
        concat!(
            "<!doctype html>\n<html lang=\"{}\">\n<head>\n<meta charset=\"utf-8\">\n",
            "<meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'; img-src data:; style-src 'unsafe-inline'; form-action 'none'; base-uri 'none'\">\n",
            "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n<meta name=\"referrer\" content=\"no-referrer\">\n",
            "<title>{}</title>\n<style>\n{}</style>\n</head>\n<body>\n<header>\n<h1>{}</h1>\n"
        ),
        w.text(&r.language),
        w.text(&r.title),
        STYLE,
        w.text(&r.title)
    )?;
    for line in &r.about {
        writeln!(out, "<p class=\"about\">{}</p>", w.text(line))?;
    }
    for line in &r.notes {
        writeln!(out, "<p class=\"note\">{}</p>", w.text(line))?;
    }
    out.write_all(b"</header>\n<main>\n")?;
    for (step, view) in &steps {
        write!(out, "<section class=\"step\">\n<h2>{} <time>{}</time></h2>\n<div class=\"shots\">\n", w.text(&step.title), w.text(&step.time))?;
        for side in [Side::Before, Side::After] {
            out.write_all(w.picture(step, view, side).as_bytes())?;
        }
        write!(out, "</div>\n<div class=\"flows\">\n{}</div>\n</section>\n", w.requests(step, view))?;
    }
    out.write_all(b"</main>\n</body>\n</html>\n")
}

impl Writer<'_> {
    fn words(&self) -> &ReportWords {
        &self.r.words
    }

    /// Anything, as the text of a page or in the quotes of an attribute.
    fn text(&self, text: &str) -> String {
        let mut out = String::with_capacity(text.len() + text.len() / 8);
        for c in text.chars() {
            match c {
                '&' => out.push_str("&amp;"),
                '<' => out.push_str("&lt;"),
                '>' => out.push_str("&gt;"),
                '"' => out.push_str("&quot;"),
                '\'' => out.push_str("&#39;"),
                OPEN => out.push_str(&format!("<span class=\"x\">{} ", self.text(&Hide::clean(&self.words().hidden)))),
                CLOSE => out.push_str("</span>"),
                // Those that turn the text around would show another address than there is.
                '\u{202A}'..='\u{202E}' | '\u{2066}'..='\u{2069}' => out.push('\u{FFFD}'),
                c if c.is_control() && !matches!(c, '\n' | '\t') => out.push('\u{FFFD}'),
                c => out.push(c),
            }
        }
        out
    }

    fn picture(&self, step: &ReportStep, view: &StepView, side: Side) -> String {
        let (asked, shot, name) = match side {
            Side::Before => (&step.before, &view.before, &self.words().before),
            Side::After => (&step.after, &view.after, &self.words().after),
        };
        let name = self.text(name);
        let bytes = match (&asked.instead, shot) {
            (None, Shot::Taken { .. }) => asked.painted.clone().or_else(|| self.store.steps.shot(view.id, side)),
            _ => None,
        };
        let inside = match (bytes, shot) {
            (Some(bytes), Shot::Taken { width, height, .. }) => format!(
                "<label style=\"aspect-ratio:{width}/{height}\"><input type=\"checkbox\" aria-label=\"{name}\"><img alt=\"{name}\" width=\"{width}\" height=\"{height}\" src=\"data:{};base64,{}\"></label>",
                kind(&bytes),
                STANDARD.encode(&bytes)
            ),
            _ => format!("<p class=\"none\">{}</p>", self.text(asked.instead.as_deref().unwrap_or_default())),
        };
        format!("<figure>{inside}<figcaption>{name}</figcaption></figure>\n")
    }

    fn requests(&mut self, step: &ReportStep, view: &StepView) -> String {
        let mut out: String = view.flows.iter().map(|id| self.flow(*id)).collect();
        let background: String = view.background.iter().map(|id| self.flow(*id)).collect();
        if !background.is_empty() {
            out.push_str(&format!("<details class=\"back\"><summary>{}</summary>\n{background}</details>\n", self.text(&step.background)));
        }
        out
    }

    fn flow(&mut self, id: i64) -> String {
        // Copied out: the capture waits for the list while it is held.
        let Some((d, sent, came)) = self.store.with_record(id, |r| (r.detail.clone(), r.request_body.clone(), r.response_body.clone())) else {
            return String::new();
        };
        let s = &d.summary;
        if s.method.is_empty() {
            return format!(
                "<p class=\"flow\"><span class=\"m\">TLS</span><span class=\"p\">{}:{}</span><span class=\"w\">{}</span></p>\n",
                self.text(&s.host),
                s.port,
                self.text(&self.words().not_decrypted)
            );
        }
        let failed = s.state == "error";
        let (status, class) = match s.status {
            Some(n) if !failed => (n.to_string(), ["", "", "ok", "info", "warn", "bad"].get(n as usize / 100).copied().unwrap_or("")),
            Some(n) => (format!("{n} ✕"), "bad"),
            None if failed => ("✕".to_owned(), "bad"),
            None => ("···".to_owned(), ""),
        };
        let method = ["get", "post", "put", "patch", "delete"].into_iter().find(|m| s.method.eq_ignore_ascii_case(m)).unwrap_or("");
        let path = self.hide.url(if s.path.is_empty() { "/" } else { &s.path });
        let size = if s.response_size > 0 { s.response_size } else { s.request_size };
        let small: Vec<String> = [Some(s.host.clone()), s.duration_ms.map(|ms| self.duration(ms)), Some(self.size(size))].into_iter().flatten().collect();
        let url = self.hide.url(&d.url);
        let mut out = format!(
            "<details class=\"flow\"><summary><span class=\"m {method}\">{}</span><span class=\"p\">{}</span><span class=\"s {class}\">{status}</span><span class=\"w\">{}</span></summary>\n<div class=\"in\">\n<h3>{}</h3>\n<p class=\"u\">{}</p>\n",
            self.text(&s.method),
            self.text(&path),
            self.text(&small.join(" · ")),
            self.text(&self.words().request),
            self.text(&url),
        );
        out.push_str(&self.headers(&d.request_headers));
        out.push_str(&self.body(&sent, &d.request_headers, d.request_body_truncated, None));
        let reason = d.response_reason.as_deref().unwrap_or_default();
        out.push_str(&format!("<h3>{} <span>{} {}</span></h3>\n", self.text(&self.words().response), s.status.map(|n| n.to_string()).unwrap_or_default(), self.text(reason)));
        if let Some(e) = &s.error {
            let error = self.hide.line(e);
            out.push_str(&format!("<p class=\"error\">{}</p>\n", self.text(&error)));
        }
        out.push_str(&self.headers(&d.response_headers));
        out.push_str(&self.body(&came, &d.response_headers, d.response_body_truncated, Some(&s.path)));
        if self.r.bodies && !d.ws_messages.is_empty() {
            let mut lines = String::new();
            for m in d.ws_messages.iter().take(MESSAGES) {
                let text = match readable(&m.payload, true).filter(|_| m.kind == "text") {
                    Some(t) => {
                        let line = self.hide.line(t);
                        let (t, more) = begin(&line, 1024);
                        format!("{t}{}", if more { "…" } else { "" })
                    }
                    None => format!("{} · {}", m.kind, self.size(m.payload.len() as i64)),
                };
                lines.push_str(&format!("{} {text}\n", if m.from_client { '↑' } else { '↓' }));
            }
            if d.ws_messages.len() > MESSAGES {
                lines.push('…');
            }
            out.push_str(&format!("<h3>{} <span>{}</span></h3>\n<pre>{}</pre>\n", self.text(&self.words().messages), d.ws_messages.len(), self.text(&lines)));
        }
        out.push_str("</div></details>\n");
        out
    }

    fn headers(&mut self, headers: &[Header]) -> String {
        let mut rows = String::new();
        // Those of HTTP/2 with a colon are the address again.
        for h in headers.iter().filter(|h| !h.name.starts_with(':')) {
            let value = self.hide.header(&h.name, &h.value);
            rows.push_str(&format!("<tr><th>{}</th><td>{}</td></tr>\n", self.text(&h.name), self.text(&value)));
        }
        if rows.is_empty() { rows } else { format!("<table>\n{rows}</table>\n") }
    }

    /// `answer_to`: the path a response is for.
    fn body(&mut self, raw: &[u8], headers: &[Header], cut: bool, answer_to: Option<&str>) -> String {
        if raw.is_empty() || !self.r.bodies {
            return String::new();
        }
        let kind = header(headers, "content-type").unwrap_or_default().to_owned();
        let encoding = header(headers, "content-encoding");
        let decoded = if cut && encoding.is_some() { None } else { crate::mock::decode_limited(raw, encoding, DECODED) };
        let all = self.size(decoded.as_ref().map_or(raw.len(), Vec::len) as i64);
        let Some(text) = decoded.as_deref().and_then(|b| readable(b, cut)) else {
            let what = kind.split(';').next().unwrap_or_default().trim();
            let what: Vec<&str> = [what, all.as_str()].into_iter().filter(|t| !t.is_empty()).collect();
            return format!("<p class=\"w\">{}</p>\n", self.text(&what.join(" · ")));
        };
        let (read, long) = begin(text, READ);
        let hidden = match answer_to.and_then(|path| self.hide.answer_to(path, read)) {
            Some(whole) => whole,
            None => self.hide.body(read, &kind),
        };
        let (shown, more) = begin(&hidden, SHOWN);
        let note = if more || long || cut { format!("<p class=\"w\">{}</p>\n", self.text(&self.words().cut.replace("{size}", &all))) } else { String::new() };
        format!("<pre>{}</pre>\n{note}", self.text(shown))
    }

    fn size(&self, bytes: i64) -> String {
        let w = self.words();
        match bytes {
            ..1024 => format!("{bytes} {}", w.b),
            ..1_048_576 => self.decimal(bytes as f64 / 1024.0, &w.kb),
            _ => self.decimal(bytes as f64 / 1_048_576.0, &w.mb),
        }
    }

    fn duration(&self, ms: i64) -> String {
        if ms < 1000 { format!("{ms} {}", self.words().ms) } else { self.decimal(ms as f64 / 1000.0, &self.words().s) }
    }

    fn decimal(&self, n: f64, unit: &str) -> String {
        format!("{n:.1} {unit}").replacen('.', &self.words().point, 1)
    }
}

/// The first `max` bytes of a text or a little less, and whether there are more: neither a character
/// nor a hidden value is cut in two.
fn begin(text: &str, max: usize) -> (&str, bool) {
    if text.len() <= max {
        return (text, false);
    }
    let mut end = (0..=max).rev().find(|i| text.is_char_boundary(*i)).unwrap_or(0);
    if let Some(open) = text[..end].rfind(OPEN).filter(|at| !text[*at..end].contains(CLOSE)) {
        end = open;
    }
    (&text[..end], true)
}

/// Bytes that are text; `cut`: the last character may be a part of one.
fn readable(bytes: &[u8], cut: bool) -> Option<&str> {
    let text = match std::str::from_utf8(bytes) {
        Ok(t) => t,
        Err(e) if cut && e.error_len().is_none() => std::str::from_utf8(&bytes[..e.valid_up_to()]).ok()?,
        Err(_) => return None,
    };
    (!text.bytes().any(|b| b < 0x20 && !matches!(b, b'\t' | b'\n' | b'\r'))).then_some(text)
}

/// A painted picture as the desktop page sends it.
pub(crate) fn base64_bytes<'de, D: serde::Deserializer<'de>>(d: D) -> Result<Option<Vec<u8>>, D::Error> {
    use serde::{de::Error, Deserialize};
    let text = Option::<String>::deserialize(d)?;
    text.map(|t| STANDARD.decode(t).map_err(D::Error::custom)).transpose()
}

/// The kind of a picture by its first bytes.
fn kind(bytes: &[u8]) -> &'static str {
    match bytes {
        [0x89, b'P', b'N', b'G', ..] => "image/png",
        [0xFF, 0xD8, ..] => "image/jpeg",
        _ => "image/webp",
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::model::{AppInfo, FlowDetail, FlowSummary, ReportPicture, WsMessage};
    use crate::store::Part;

    const PASSWORD: &str = "Tr0ub4dor&3";
    const TOKEN: &str = "k7Qw-zx81-Spectrum-48";

    fn headers(all: &[(&str, &str)]) -> Vec<Header> {
        all.iter().map(|(n, v)| Header { name: (*n).into(), value: (*v).into() }).collect()
    }

    /// A request with its answer.
    fn ask(store: &FlowStore, method: &str, path: &str, sent: (&[(&str, &str)], &[u8]), came: (&[(&str, &str)], &[u8])) -> i64 {
        let summary = FlowSummary {
            started_ms: crate::store::now_ms(),
            method: method.into(),
            scheme: "https".into(),
            host: "api.shop.example".into(),
            port: 443,
            path: path.into(),
            status: Some(200),
            state: "active".into(),
            app: Some(AppInfo { package: "com.example.shop".into(), label: "Shop".into(), uid: 1 }),
            ..Default::default()
        };
        let id = store.create(FlowDetail {
            url: format!("https://api.shop.example{path}"),
            request_headers: headers(sent.0),
            response_headers: headers(came.0),
            response_reason: Some("OK".into()),
            summary,
            ..Default::default()
        });
        store.append_body(id, Part::Request, sent.1);
        store.append_body(id, Part::Response, came.1);
        store.finish(id);
        id
    }

    fn html(store: &FlowStore, r: &ReportRequest) -> String {
        let mut out = Vec::new();
        write(store, r, &mut out).unwrap();
        String::from_utf8(out).unwrap()
    }

    fn words() -> ReportWords {
        ReportWords {
            before: "Before".into(),
            after: "After".into(),
            request: "Request".into(),
            response: "Response".into(),
            messages: "Messages".into(),
            hidden: "hidden".into(),
            cut: "Only the beginning, {size} in all".into(),
            not_decrypted: "Not decrypted".into(),
            ms: "ms".into(),
            s: "s".into(),
            b: "B".into(),
            kb: "KB".into(),
            mb: "MB".into(),
            point: ",".into(),
        }
    }

    /// The report of all steps of a store.
    fn asked(store: &FlowStore) -> ReportRequest {
        let step = |v: &StepView| ReportStep { id: v.id, title: "Step 1".into(), time: "09:47:01".into(), background: "In the background: 1".into(), ..Default::default() };
        ReportRequest {
            language: "en".into(),
            title: "Shop".into(),
            about: vec!["Shop 1.0 <b>".into()],
            notes: vec!["Tokens & passwords are hidden".into()],
            steps: store.steps.list().iter().map(step).collect(),
            show_secrets: false,
            bodies: true,
            words: words(),
        }
    }

    fn filmed() -> FlowStore {
        let store = FlowStore::new();
        store.film(true);
        store
    }

    #[test]
    fn a_token_and_a_password_are_nowhere_in_it() {
        let store = filmed();
        let json: &[(&str, &str)] = &[("Content-Type", "application/json")];
        let form: &[(&str, &str)] = &[("content-type", "application/x-www-form-urlencoded")];
        let bearer = format!("Bearer {TOKEN}");
        let basic = format!("Basic {}", STANDARD.encode(format!("anna:{PASSWORD}")));
        let cookie = format!("sid={TOKEN}; Path=/");
        // First where nothing tells what it is.
        ask(&store, "GET", &format!("/seen/{TOKEN}?x={TOKEN}"), (&[("X-Trace", TOKEN)], b""), (json, format!("{{\"data\":\"{TOKEN}\",\"note\":\"{PASSWORD}\"}}").as_bytes()));
        ask(&store, "POST", "/login", (json, format!("{{\"login\":\"anna\",\"password\":\"{PASSWORD}\"}}").as_bytes()), (json, format!("{{\"accessToken\":\"{TOKEN}\",\"items\":[1]}}").as_bytes()));
        ask(&store, "POST", "/form", (form, b"login=anna&password=Tr0ub4dor%263"), (&[("Set-Cookie", &cookie)], b""));
        ask(&store, "GET", &format!("/list?access_token={TOKEN}"), (&[("Authorization", &bearer), ("Cookie", &cookie)], b""), (&[("Content-Type", "text/html")], format!("<input name='csrf' value='{TOKEN}'>").as_bytes()));
        let last = ask(&store, "GET", "/basic", (&[("Authorization", &basic)], b""), (json, b"{}"));
        for text in [format!("{{\"auth\":\"{TOKEN}\"}}"), format!("hello {PASSWORD}")] {
            store.push_ws(last, WsMessage { time_ms: 0, from_client: true, kind: "text".into(), payload: text.into_bytes() });
        }
        let page = html(&store, &asked(&store));
        for secret in [TOKEN, PASSWORD, "Tr0ub4dor", "zx81", &STANDARD.encode(format!("anna:{PASSWORD}"))] {
            assert!(!page.contains(secret), "{secret} is in the report");
        }
        // The same one has the same number, and the rest is there.
        assert!(page.contains("<th>Authorization</th><td>Bearer <span class=\"x\">hidden 2</span></td>"), "{page}");
        assert!(page.contains("&quot;accessToken&quot;: &quot;<span class=\"x\">hidden 2</span>&quot;"));
        assert!(page.contains("login = anna\npassword = <span class=\"x\">hidden 1</span>"));
        assert!(page.contains("&quot;login&quot;: &quot;anna&quot;") && page.contains("/basic"));
        // Asked for as they are, they are there.
        let open = html(&store, &ReportRequest { show_secrets: true, ..asked(&store) });
        assert!(open.contains(TOKEN) && open.contains("Tr0ub4dor&amp;3") && !open.contains("class=\"x\""));
        // Without the bodies the headers stay.
        let short = html(&store, &ReportRequest { bodies: false, ..asked(&store) });
        assert!(!short.contains("<pre>") && short.contains("<th>Authorization</th>") && !short.contains(TOKEN));
    }

    #[test]
    fn what_came_over_the_network_is_text() {
        let store = filmed();
        let evil = "<script>alert(1)</script><img src=x onerror=alert(2)>\"'></pre>";
        let id = ask(&store, "GET", &format!("/a?q={evil}"), (&[("X-<b>", evil)], b""), (&[("Content-Type", "text/html")], evil.as_bytes()));
        store.update(id, |r| {
            r.detail.summary.method = "<i>\u{202E}".into();
            r.detail.summary.host = evil.into();
            r.detail.response_reason = Some(evil.into());
            r.detail.summary.error = Some(evil.into());
        });
        let page = html(&store, &ReportRequest { title: evil.into(), language: "\"><script>".into(), ..asked(&store) });
        for tag in ["<script", "<img src=x", "<i>", "<b>", "\u{202E}"] {
            assert!(!page.contains(tag), "{tag}");
        }
        assert!(page.contains("&lt;script&gt;alert(1)&lt;/script&gt;"));
        // Nothing is asked for from outside, and the browser is told so.
        assert!(page.contains("default-src 'none'"));
        assert!(!page.contains("href=") && !page.contains("url(") && !page.contains("@import") && !page.contains("src=\"http"));
    }

    #[test]
    fn a_long_body_is_cut_and_bytes_are_only_told_of() {
        let store = filmed();
        let long = format!("{{\"a\":\"{}\",\"token\":\"{TOKEN}\"}}", "є".repeat(20_000));
        ask(&store, "GET", "/long", (&[], b""), (&[("Content-Type", "application/json")], long.as_bytes()));
        ask(&store, "GET", "/photo", (&[], b""), (&[("Content-Type", "image/webp; q=1")], &[0xFF; 2048]));
        let zip = {
            use std::io::Write;
            let mut e = flate2::write::GzEncoder::new(Vec::new(), flate2::Compression::fast());
            e.write_all(b"{\"n\":1}").unwrap();
            e.finish().unwrap()
        };
        ask(&store, "GET", "/zip", (&[], b""), (&[("Content-Encoding", "gzip"), ("Content-Type", "application/json")], &zip));
        let page = html(&store, &asked(&store));
        assert!(page.contains("Only the beginning, 39,1 KB in all"));
        assert!(page.contains("<p class=\"w\">image/webp · 2,0 KB</p>"));
        assert!(page.contains("&quot;n&quot;: 1"));
        assert!(page.len() < 60_000, "{}", page.len());
        // Neither a letter nor a hidden value is cut in two.
        assert_eq!(begin("aє", 2), ("a", true));
        assert_eq!(begin(&format!("ab{OPEN}12{CLOSE}"), 6), ("ab", true));
        assert_eq!(begin(&format!("{OPEN}1{CLOSE}bcd"), 9), (format!("{OPEN}1{CLOSE}bc").as_str(), true));
    }

    #[test]
    fn pictures_are_those_of_the_step_painted_or_left_out() {
        let store = filmed();
        ask(&store, "GET", "/a", (&[], b""), (&[], b""));
        let id = store.steps.list()[0].id;
        store.put_shot(id, Side::Before, Ok((540, 1200, b"RIFF-before".to_vec())));
        store.put_shot(id, Side::After, Ok((540, 1200, b"RIFF-after".to_vec())));
        let of = |bytes: &[u8]| STANDARD.encode(bytes);
        let page = html(&store, &asked(&store));
        assert!(page.contains(&format!("data:image/webp;base64,{}", of(b"RIFF-before"))) && page.contains(&of(b"RIFF-after")));
        assert!(page.contains("aspect-ratio:540/1200"));
        let mut r = asked(&store);
        r.steps[0].before = ReportPicture { painted: Some(b"\x89PNG-painted".to_vec()), ..Default::default() };
        r.steps[0].after = ReportPicture { instead: Some("Taken out <b>".into()), ..Default::default() };
        let page = html(&store, &r);
        assert!(page.contains(&format!("data:image/png;base64,{}", of(b"\x89PNG-painted"))));
        assert!(page.contains("<p class=\"none\">Taken out &lt;b&gt;</p>"));
        assert!(!page.contains(&of(b"RIFF-before")) && !page.contains(&of(b"RIFF-after")));
        // A step that is gone is left out, one without a picture says why.
        r.steps[0].id = 7;
        assert!(!html(&store, &r).contains("<section"));
    }
}
