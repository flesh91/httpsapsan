//! Types shared with Dart. What a flow is made of is also what the history keeps on disk
//! (history.rs): a field added to those needs a default for the flows kept before it.

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default)]
pub struct FlowSummary {
    pub id: i64,
    pub started_ms: i64,
    /// "HTTP/1.1", "HTTP/2", "WebSocket", "TLS tunnel", "TCP"
    pub protocol: String,
    pub scheme: String,
    pub method: String,
    pub host: String,
    pub port: i32,
    pub path: String,
    pub status: Option<i32>,
    pub content_type: Option<String>,
    pub request_size: i64,
    pub response_size: i64,
    pub duration_ms: Option<i64>,
    /// "active", "done", "error"
    pub state: String,
    pub error: Option<String>,
    pub app: Option<AppInfo>,
    /// Kept on top and survives "clear".
    pub pinned: bool,
    /// "replay" for requests sent from HttpSapsan itself.
    pub tag: Option<String>,
    /// Held by intercept now.
    #[serde(skip)]
    pub hold: Option<HoldInfo>,
    /// Mock and rewrite rules that changed this flow (the list shows a "Mock" or "Rewritten" tag).
    pub mock: Option<MockMark>,
    /// The highest level of its security findings (findings.rs), those marked false apart.
    pub risk: Option<RiskLevel>,
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default)]
pub struct AppInfo {
    pub uid: i32,
    pub package: String,
    pub label: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Header {
    pub name: String,
    pub value: String,
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default)]
pub struct FlowDetail {
    pub summary: FlowSummary,
    pub url: String,
    pub http_version: String,
    pub client_addr: String,
    pub server_addr: String,
    pub tls_sni: Option<String>,
    pub tls_alpn: Option<String>,
    /// The TLS the server chose ("TLS 1.3"), and its cipher suite by the standard name. In a
    /// tunnel read from the server's answer to the app.
    pub tls_version: Option<String>,
    pub tls_cipher: Option<String>,
    pub timings: Option<Timings>,
    pub request_headers: Vec<Header>,
    pub response_headers: Vec<Header>,
    pub request_body_truncated: bool,
    pub response_body_truncated: bool,
    pub response_reason: Option<String>,
    pub ws_messages: Vec<WsMessage>,
    /// What intercept did to this flow, if a rule matched it.
    pub intercept: Option<InterceptTrace>,
    /// What mock and rewrite rules did to this flow, if one matched it.
    pub mock_trace: Option<MockTrace>,
    /// What the security check found; None until it has looked at the flow.
    pub checks: Option<FlowChecks>,
}

/// A report of steps as one HTML file (report.rs). Its texts are in the language of the app and its
/// times in the zone of the phone: the core knows neither.
#[derive(Debug, Clone, Default, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ReportRequest {
    /// "uk"
    pub language: String,
    pub title: String,
    /// The lines under the title: the app, the phone, the time.
    pub about: Vec<String>,
    pub notes: Vec<String>,
    pub steps: Vec<ReportStep>,
    /// Tokens and passwords stay as they were sent.
    pub show_secrets: bool,
    /// What was sent and answered, not only the headers.
    pub bodies: bool,
    pub words: ReportWords,
}

#[derive(Debug, Clone, Default, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ReportStep {
    pub id: i64,
    /// "Step 3"
    pub title: String,
    pub time: String,
    /// "In the background: 2"
    pub background: String,
    pub before: ReportPicture,
    pub after: ReportPicture,
}

#[derive(Debug, Clone, Default, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ReportPicture {
    /// Why there is none; None: the picture of the step.
    pub instead: Option<String>,
    /// In place of the kept one: parts of it are painted over. Base64 from the desktop page.
    #[serde(default, deserialize_with = "crate::report::base64_bytes")]
    pub painted: Option<Vec<u8>>,
}

#[derive(Debug, Clone, Default, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ReportWords {
    pub before: String,
    pub after: String,
    pub request: String,
    pub response: String,
    pub messages: String,
    /// Stands for a token or a password, with its number.
    pub hidden: String,
    /// Under the first part of a body; `{size}`: how long it is.
    pub cut: String,
    pub not_decrypted: String,
    pub ms: String,
    pub s: String,
    pub b: String,
    pub kb: String,
    pub mb: String,
    /// "1.5" or "1,5"
    pub point: String,
}

/// The security check of one flow (findings.rs).
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct FlowChecks {
    /// The rules that looked at it: with newer ones the flow is checked again.
    pub version: i32,
    pub findings: Vec<FlowFinding>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
pub enum RiskLevel {
    Low,
    Medium,
    High,
}

/// What a finding is about; the app has a title, a reason and a remedy for each.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum FindingRule {
    /// A secret key of another service (`subject`: whose) in a request or an answer.
    SecretKey,
    /// The token of one site sent to another (`subject`: the site it belongs to).
    TokenElsewhere,
    PasswordInUrl,
    TokenInUrl,
    /// A password or a session over plain HTTP.
    CleartextLogin,
    Cleartext,
    /// A token with no signature, or signed with a secret from a list.
    JwtForgeable,
    /// `subject`: for how many days it is valid; empty: for ever.
    JwtLong,
    PasswordInResponse,
    /// The app sends what the server should decide itself (`subject`: the field).
    ClientTrusted,
    /// The id of a person's object can be counted through (`subject`: what object).
    ObjectId,
    /// An answer with a stack trace or a database error (`subject`: of what).
    ServerError,
    InternalAddress,
    /// `subject`: the name and version the server tells.
    ServerVersion,
    CardNumber,
    /// `subject`: "email", "phone", "location" or "iban".
    PersonalToTracker,
    /// The app signs in as itself, with one password for everybody (`subject`: the login).
    SharedLogin,
    /// Somebody is looked up by what others know of them (`subject`: "phone" or "email").
    PersonLookup,
    /// A phone or an email address in the URL (`subject`: which), whatever it is there for.
    PersonalInUrl,
    /// A person's phone, name or date of birth over plain HTTP.
    PersonalCleartext,
    /// The address of a database with the password in it.
    DatabaseLogin,
    /// An answer that is a file of the server itself (`subject`: which, or "PHP" for its code).
    ServerFile,
    /// A serialized Java object in a request: a server that unpacks it may run what is inside.
    JavaObject,
    /// A user- or community-written rule (security_rules.rs); its text travels in FlowFinding.custom.
    Custom,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum FindingPlace {
    Url,
    RequestHeader,
    RequestBody,
    ResponseHeader,
    ResponseBody,
}

/// One finding in one flow.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct FlowFinding {
    pub rule: FindingRule,
    pub level: RiskLevel,
    /// The traffic alone does not prove it: somebody has to try.
    pub unproven: bool,
    pub subject: String,
    pub place: FindingPlace,
    /// Where it is, in short: `"stripeKey": "sk_live_..."`.
    pub text: String,
    /// The part of `text` to cover until it is asked for.
    pub secret: Option<String>,
    /// For a Custom rule: its title, reason and remedy (the app has none built in for it).
    #[serde(default)]
    pub custom: Option<CustomFinding>,
}

/// The wording of a Custom-rule finding, carried from the rule itself.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CustomFinding {
    pub title: String,
    pub why: String,
    pub fix: String,
    /// The built-in check it goes by: what it says stands where the rule says nothing.
    #[serde(default)]
    pub base: Option<FindingRule>,
}

/// Why a rule cannot be saved.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RuleFault {
    pub kind: RuleFaultKind,
    /// In English, from the parser of the patterns.
    pub reason: String,
    /// The character of the regex it is about, from 1.
    pub at: Option<u32>,
}

/// The usual mistakes in a regex, to be said in the user's language.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum RuleFaultKind {
    GroupUnclosed,
    GroupUnopened,
    ClassUnclosed,
    NothingToRepeat,
    LookAround,
    BackReference,
    Escape,
    TooBig,
    /// Another mistake in the regex.
    Regex,
    /// Not in the regex.
    Rule,
}

/// What the user says of a finding.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum FindingVerdict {
    Confirmed,
    /// A mistake of the rule: it leaves the list and the marks of the requests.
    FalsePositive,
}

/// The same finding in all the requests it was seen in.
#[derive(Debug, Clone)]
pub struct Finding {
    /// Tells it from the others, also after a restart.
    pub key: String,
    /// The same for the same problem of a host in its other endpoints: the lists show them as one.
    pub group: String,
    pub method: String,
    pub host: String,
    /// The path with its ids replaced by `{id}`; empty where it is about the whole host.
    pub path: String,
    pub app: Option<AppInfo>,
    /// From the latest request.
    pub found: FlowFinding,
    pub verdict: Option<FindingVerdict>,
    /// The requests, oldest first.
    pub flows: Vec<i64>,
    pub last_ms: i64,
}

/// How long each step of a request took, in ms; None for a step that was not there or not seen.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct Timings {
    /// The app's lookup of the host, before the connection.
    pub dns_ms: Option<i64>,
    /// The connection to the server, made before the request: the duration leaves it out.
    pub connect_ms: Option<i64>,
    pub tls_ms: Option<i64>,
    /// The request, from its first byte to its last.
    pub send_ms: Option<i64>,
    /// From the request's last byte to the head of the response.
    pub wait_ms: Option<i64>,
    pub receive_ms: Option<i64>,
    /// Went over a connection an earlier request had opened.
    pub reused: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WsMessage {
    pub time_ms: i64,
    pub from_client: bool,
    /// "text", "binary", "ping", "pong", "close"
    pub kind: String,
    #[serde(with = "crate::history::b64")]
    pub payload: Vec<u8>,
}

/// The desktop mode's web server: where it listens and the code a browser logs in with.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DesktopInfo {
    /// Grows with every start, so a stop reported for an older server can be told apart.
    pub generation: i64,
    pub port: i32,
    /// Wi-Fi mode: listening on the phone's Wi-Fi address only; otherwise on localhost only
    /// (USB, adb forward).
    pub lan: bool,
    /// The address listened on; None while Wi-Fi mode waits for Wi-Fi or could not listen.
    pub address: Option<String>,
    /// Wi-Fi mode: SHA-256 of the certificate the page is served with, 64 lowercase hex digits,
    /// to compare with what the browser shows. None over USB, where the page is plain HTTP.
    pub fingerprint: Option<String>,
    /// Wi-Fi mode while the phone has no Wi-Fi: nothing listens until it joins one.
    pub waiting_wifi: bool,
    /// Listening on the new Wi-Fi address failed (the port is taken there).
    pub error: Option<String>,
    /// Stops by itself after an hour without a signed-in request.
    pub auto_off: bool,
    /// 6-digit login code shown on the phone; it changes after five wrong tries.
    pub code: String,
    pub failed_logins: i32,
    pub sessions: i32,
}

#[derive(Debug, Clone)]
pub struct BodyView {
    pub bytes: Vec<u8>,
    /// Content-Encoding was removed for display.
    pub decoded: bool,
    pub truncated: bool,
    pub content_type: Option<String>,
}

#[derive(Debug, Clone)]
pub struct CaInfo {
    pub pem: String,
    pub der: Vec<u8>,
    pub common_name: String,
    /// File name for the Android system store: `<hash>.0`
    pub subject_hash: String,
}

#[derive(Debug, Clone)]
pub struct CoreSettings {
    /// Bytes kept per request or response body.
    pub body_limit: i64,
    /// Hosts never decrypted (glob, e.g. `*.googleapis.com`).
    pub bypass_hosts: Vec<String>,
    /// Do not check the real server's certificate.
    pub upstream_insecure: bool,
    /// Decrypt TLS at all; when off, every TLS connection is a tunnel.
    pub decrypt_tls: bool,
    /// Add hosts whose apps reject our certificate to the bypass list automatically.
    pub auto_bypass: bool,
    /// Drop UDP to port 443 so apps fall back from QUIC to TCP.
    pub block_quic: bool,
    /// Hosts of interest (glob, e.g. `*.example.com`).
    pub scope_hosts: Vec<String>,
    /// Record and decrypt only hosts in scope; the rest passes through unseen.
    pub scope_only: bool,
    /// Keep the captured flows on disk (history.rs); off, those kept are deleted.
    pub keep_history: bool,
    /// Look for security problems in what was captured (findings.rs).
    pub find_problems: bool,
}

impl Default for CoreSettings {
    fn default() -> Self {
        Self {
            body_limit: 16 * 1024 * 1024,
            bypass_hosts: Vec::new(),
            upstream_insecure: false,
            decrypt_tls: true,
            auto_bypass: true,
            block_quic: true,
            scope_hosts: Vec::new(),
            scope_only: false,
            keep_history: false,
            find_problems: false,
        }
    }
}

/// A request to send from HttpSapsan (replay or edited copy of a captured one).
#[derive(Debug, Clone, Default)]
pub struct ComposeRequest {
    pub method: String,
    pub url: String,
    pub headers: Vec<Header>,
    pub body: Vec<u8>,
    /// Force HTTP/1.1 even when the server offers HTTP/2.
    pub http1_only: bool,
}

// ---------------------------------------------------------------- intercept

/// What a matching rule does: hold the request, or keep it from being held by any other rule.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RuleAction {
    Hold,
    Skip,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PathMatchKind {
    /// The path (with its query) starts with the pattern.
    Prefix,
    /// `*` matches any run of characters; matched against the path without its query, unless the
    /// pattern itself has a `?`.
    Glob,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PathMatch {
    pub kind: PathMatchKind,
    pub pattern: String,
}

/// One intercept rule. Empty lists match anything.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct InterceptRule {
    pub id: u32,
    pub enabled: bool,
    pub action: RuleAction,
    /// Package names (`*` allowed); `?` matches requests whose app is unknown. An unknown app
    /// matches only an empty list or one with `?`.
    pub apps: Vec<String>,
    /// `api.example.com`, `*.example.com`, `*`; `host:port` for one port only.
    pub hosts: Vec<String>,
    pub path: Option<PathMatch>,
    /// Upper or lower case.
    pub methods: Vec<String>,
    /// Decrypted TLS only; plain HTTP matches too when off.
    pub https_only: bool,
}

/// What happens to a held request nobody decided on in time.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AutoAction {
    Forward,
    Synthetic,
    Abort,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct InterceptSettings {
    /// Turned off at the end of every capture; it may be turned on before the next one.
    pub enabled: bool,
    /// 3 to 120 seconds.
    pub timeout_s: u32,
    pub auto_action: AutoAction,
    pub rules: Vec<InterceptRule>,
    /// Requests held at once.
    pub max_held: u32,
    /// Requests held at once for one app and host.
    pub max_held_per_app_host: u32,
    /// Largest request body held (at most 16 MB); bigger ones pass unheld.
    pub max_body_bytes: i64,
    /// All held bodies together.
    pub max_held_bytes: i64,
}

impl Default for InterceptSettings {
    fn default() -> Self {
        Self {
            enabled: false,
            timeout_s: 8,
            auto_action: AutoAction::Forward,
            rules: Vec::new(),
            max_held: 10,
            max_held_per_app_host: 2,
            max_body_bytes: 4 * 1024 * 1024,
            max_held_bytes: 64 * 1024 * 1024,
        }
    }
}

/// A flow being held now (in [FlowSummary]).
#[derive(Debug, Clone)]
pub struct HoldInfo {
    pub hid: i64,
    /// When the automatic action runs, epoch ms.
    pub deadline_ms: i64,
    pub auto_action: AutoAction,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum DecidedBy {
    Phone,
    Web,
    Timer,
    /// HttpSapsan itself: capture stopped, intercept turned off, nobody watching, the flow deleted.
    System,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum HoldOutcome {
    /// Sent unchanged on a decision.
    Forwarded,
    /// Sent with changes.
    Modified,
    /// Answered by HttpSapsan, not sent.
    Synthetic,
    /// The connection (HTTP/1.1) or stream (HTTP/2, CANCEL) was closed, not sent.
    Aborted,
    AutoForwarded,
    AutoSynthetic,
    AutoAborted,
    /// The app stopped waiting (or capture stopped): not sent.
    ClientGone,
    /// Let go unchanged without a decision: intercept off, release all, nobody watching, deleted.
    Released,
    /// A rule matched, but the request was not held; `reason` says why.
    NotHeld,
    /// The same request was dropped moments ago: dropped again the same way, not held.
    RepeatDropped,
}

/// A request as held or as sent.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct HeldRequest {
    pub method: String,
    pub url: String,
    pub headers: Vec<Header>,
    #[serde(with = "crate::history::b64")]
    pub body: Vec<u8>,
}

/// What intercept did to a flow (in [FlowDetail]).
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InterceptTrace {
    pub outcome: HoldOutcome,
    pub decided_by: Option<DecidedBy>,
    /// For NotHeld: `no_observer`, `queue_full`, `app_host_full`, `bytes_full`, `body_too_large`,
    /// `body_unbounded`, `excluded`.
    pub reason: Option<String>,
    /// For RepeatDropped: the flow dropped before.
    pub repeat_of: Option<i64>,
    /// How long the request was held.
    pub held_ms: i64,
    /// For Modified: the request as the app sent it. The flow's own request fields (method, URL,
    /// headers, body) then show what was sent.
    pub original_request: Option<HeldRequest>,
    /// For Synthetic and AutoSynthetic (and RepeatDropped by one): the status answered.
    pub synthetic_status: Option<i32>,
}

/// A held request in the list.
#[derive(Debug, Clone)]
pub struct HeldItem {
    pub hid: i64,
    pub flow_id: i64,
    pub method: String,
    pub url: String,
    pub host: String,
    pub app: Option<AppInfo>,
    pub created_ms: i64,
    pub deadline_ms: i64,
    pub auto_action: AutoAction,
    pub body_size: i64,
    /// "HTTP/1.1", "HTTP/2", "WebSocket"
    pub protocol: String,
}

#[derive(Debug, Clone)]
pub struct InterceptState {
    pub enabled: bool,
    /// Grows with every change of the held list (new, decided, extended).
    pub generation: i64,
    pub server_now_ms: i64,
    /// Oldest first.
    pub held: Vec<HeldItem>,
    /// Someone counts as watching now: requests are held only then.
    pub observed: bool,
    pub phone_observing: bool,
    pub web_observing: bool,
}

/// A held request in full, for the editor: the body from the hold's own buffer.
#[derive(Debug, Clone)]
pub struct HeldDetail {
    pub hid: i64,
    pub flow_id: i64,
    pub method: String,
    /// As the app sent it (the query bytes untouched).
    pub url: String,
    pub headers: Vec<Header>,
    pub body: Vec<u8>,
    pub content_type: Option<String>,
    pub content_encoding: Option<String>,
    /// "HTTP/1.1" or "HTTP/2"
    pub http_version: String,
    /// A WebSocket handshake: Upgrade, Connection and Sec-WebSocket-* cannot change.
    pub websocket: bool,
    pub app: Option<AppInfo>,
    pub created_ms: i64,
    pub deadline_ms: i64,
    pub server_now_ms: i64,
    pub auto_action: AutoAction,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DecisionKind {
    /// Send it on, with `edited` changes if given.
    Forward,
    /// Answer with `synthetic` (502 Bad Gateway when None), not sending it.
    Synthetic,
    /// Close the connection (HTTP/1.1) or reset the stream with CANCEL (HTTP/2), not sending it.
    Abort,
    /// Move the deadline `extend_s` seconds on.
    Extend,
}

/// The request to send instead. The scheme and host cannot change; the URL is used as given only
/// when it differs from the held one (otherwise the original bytes go out).
#[derive(Debug, Clone)]
pub struct EditedRequest {
    pub method: String,
    pub url: String,
    pub headers: Vec<Header>,
    pub body: Vec<u8>,
}

#[derive(Debug, Clone)]
pub struct SyntheticResponse {
    /// 200 to 599.
    pub status: i32,
    pub headers: Vec<Header>,
    pub body: Vec<u8>,
}

#[derive(Debug, Clone)]
pub struct InterceptDecision {
    pub kind: DecisionKind,
    pub edited: Option<EditedRequest>,
    pub synthetic: Option<SyntheticResponse>,
    pub extend_s: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DecideStatus {
    Ok,
    /// Someone else decided first (`decided_by`).
    AlreadyDecided,
    /// The app stopped waiting, or the request was let go.
    Gone,
    /// The edit or response is not valid (`error`); the hold stays.
    Invalid,
    /// No such hold.
    NotFound,
}

#[derive(Debug, Clone)]
pub struct DecideResult {
    pub status: DecideStatus,
    pub error: Option<String>,
    pub decided_by: Option<DecidedBy>,
    /// For a decided hold: what came of it.
    pub outcome: Option<HoldOutcome>,
    /// After Extend: the new deadline.
    pub deadline_ms: Option<i64>,
    /// The flow of the hold, when known: a request that is gone can still be copied to Compose.
    pub flow_id: Option<i64>,
}

// ---------------------------------------------------------------- mocks and rewrites

/// What a mock rule does.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MockAction {
    /// Answers by itself with `status`, `headers` and `body`; the server is not called.
    Mock,
    /// The request goes to the server; its response gets `status`, `header_ops` and `body`.
    RewriteResponse,
    /// The request gets `method`, `new_path`, `query_ops`, `header_ops` and `body` before it is
    /// sent (and before intercept holds it).
    RewriteRequest,
}

/// A query parameter the request must have.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct QueryMatch {
    /// Compared after %-decoding, case-sensitive.
    pub name: String,
    /// None: any value (or none); otherwise the decoded value, `*` allowed.
    pub value: Option<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MockOpKind {
    /// Replaces every value of the name with `value` (adds it when absent).
    Set,
    /// Adds one more value.
    Add,
    /// Removes every value of the name; `value` is ignored.
    Remove,
}

/// A change to a header or a query parameter, applied in list order.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MockOp {
    pub kind: MockOpKind,
    pub name: String,
    pub value: String,
}

/// A body file in the app's storage (`<filesDir>/mocks/<id>`).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MockFileRef {
    /// File name in the mocks folder: 8 to 64 of `A-Z a-z 0-9 _ -`.
    pub id: String,
    /// The original file name, for display and for guessing Content-Type.
    pub name: String,
    pub mime: Option<String>,
    /// Bytes, as the core found the file.
    pub size: i64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MockBodyKind {
    /// Unchanged (for Mock: empty).
    Keep,
    /// `inline`, at most 1 MB.
    Inline,
    /// `file`, at most 100 MB, streamed from disk.
    File,
    /// `replacements` applied in order to the decoded body (rewrites only).
    FindReplace,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MockReplace {
    pub find: String,
    /// With `regex`, `$1` and `${name}` refer to groups.
    pub replace: String,
    pub regex: bool,
    pub ignore_case: bool,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MockBody {
    pub kind: MockBodyKind,
    pub inline: Vec<u8>,
    pub file: Option<MockFileRef>,
    pub replacements: Vec<MockReplace>,
}

/// One mock or rewrite rule. Matching is the same as intercept's (empty lists match anything);
/// the fields after `action` are read by the actions named in their comments.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MockRule {
    pub id: u32,
    pub enabled: bool,
    /// Free text for the list, at most 200 characters.
    pub name: String,
    pub apps: Vec<String>,
    pub hosts: Vec<String>,
    pub path: Option<PathMatch>,
    pub methods: Vec<String>,
    pub https_only: bool,
    pub query: Option<QueryMatch>,
    pub action: MockAction,
    /// Mock: the status (200 when None); RewriteResponse: the new status (None keeps it). 200-599.
    pub status: Option<i32>,
    /// Mock: the response headers. Content-Length and hop-by-hop headers are ignored; without
    /// Content-Type a file body gets its own.
    pub headers: Vec<Header>,
    /// RewriteResponse, RewriteRequest: header changes.
    pub header_ops: Vec<MockOp>,
    /// RewriteRequest: the new method (None keeps it).
    pub method: Option<String>,
    /// RewriteRequest: the new path, without the query (None keeps it).
    pub new_path: Option<String>,
    /// RewriteRequest: query parameter changes.
    pub query_ops: Vec<MockOp>,
    pub body: MockBody,
    /// Delay of the response, 0 to 60000 ms; any action.
    pub delay_ms: u32,
    /// Read only (the core fills it in; ignored on set): times the rule was applied.
    pub hits: i64,
    /// Read only: when it was applied last, epoch ms.
    pub last_hit_ms: Option<i64>,
    /// Read only: the enabled rule that takes every request this one would, so this one never
    /// applies: one of the same action before it, or a Mock for a response rewrite.
    pub shadowed_by: Option<u32>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MockSettings {
    /// The master switch. Unlike intercept it stays on across captures.
    pub enabled: bool,
    /// In order: the first enabled rule of each action that matches is applied.
    pub rules: Vec<MockRule>,
}

/// The rules that changed a flow (in [FlowSummary]).
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct MockMark {
    pub request_rule: Option<u32>,
    pub mock_rule: Option<u32>,
    pub response_rule: Option<u32>,
}

/// A rule that matched but was not applied.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MockSkip {
    pub rule_id: u32,
    /// `body_too_large`, `body_slow`, `streaming`, `undecodable`, `file_missing`, `client_body`, `bad_url`.
    pub reason: String,
}

/// What mock and rewrite rules did to a flow (in [FlowDetail]). The flow's own fields show what
/// was sent and answered.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct MockTrace {
    pub mark: MockMark,
    /// RewriteRequest: the request as the app sent it. Its body is there only when the rule
    /// changed the body (at most 1 MB of it, or 16 MB for find and replace).
    pub original_request: Option<HeldRequest>,
    pub request_body_changed: bool,
    /// RewriteResponse: the status and headers as the server sent them.
    pub original_status: Option<i32>,
    pub original_response_headers: Vec<Header>,
    pub response_body_changed: bool,
    /// The delay applied, ms.
    pub delay_ms: i64,
    pub skipped: Vec<MockSkip>,
}

/// What an import did.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MockImportResult {
    pub added: u32,
    /// Rules (their new ids) whose body file is not on this device: they are off until a file is
    /// picked again.
    pub missing_files: Vec<u32>,
}

// ---------------------------------------------------------------- collections

/// A collection of requests as the lists show it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CollectionInfo {
    pub id: String,
    pub name: String,
    /// Requests, without the folders.
    pub count: u32,
    pub updated_ms: i64,
    /// Every folder and request in order, a folder before what is in it.
    pub nodes: Vec<CollectionNode>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CollectionNode {
    pub id: String,
    /// The folder it is in; None at the top.
    pub parent: Option<String>,
    pub name: String,
    pub folder: bool,
    /// Empty for a folder, as the URL.
    pub method: String,
    pub url: String,
}

/// A request of a collection as it is edited: with what is there but not sent.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct CollectionRequest {
    pub method: String,
    pub url: String,
    pub headers: Vec<CollectionHeader>,
    /// The disabled query parameters; the URL has only the others.
    pub query_off: Vec<Header>,
    pub body: Vec<u8>,
    pub http1_only: bool,
    /// Files are only named there, so the body is without them. Not read when it is saved.
    pub files: bool,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CollectionHeader {
    pub name: String,
    pub value: String,
    pub disabled: bool,
}

/// What adding captured requests came to.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CollectionAdded {
    pub added: u32,
    /// There already: the same method, URL and body.
    pub same: u32,
    /// Added without their body, which was not recorded whole.
    pub without_body: u32,
    /// Variables that are new or got another value.
    pub variables: u32,
}

/// A variable of a collection.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct CollectionVariable {
    pub key: String,
    pub value: String,
    pub disabled: bool,
    /// The name it had: under a new one the requests are changed too. None for a new variable.
    pub was: Option<String>,
    /// To be covered on the screen. Not read when it is saved, as the number of requests.
    pub secret: bool,
    /// Requests that have it.
    pub uses: u32,
}

/// Something of captured requests that can be a variable of the collection they go into. Saving
/// takes the chosen ones, whose name and value may have been changed.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct VariableProposal {
    pub key: String,
    pub value: String,
    /// The value as it is in the requests.
    pub found: String,
    /// Chosen unless the user says otherwise.
    pub ticked: bool,
    pub secret: bool,
    /// The collection has this variable; `update`: with another value.
    pub known: bool,
    pub update: bool,
    /// Requests that have it.
    pub requests: u32,
    pub places: Vec<VariablePlace>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct VariablePlace {
    pub host: String,
    /// "base" (the address), "header" or "query".
    pub kind: String,
    /// Of the header or the parameter.
    pub name: String,
    /// What stands before the value: "bearer ".
    pub prefix: String,
    /// Any value there is replaced: a token that has expired too.
    pub any: bool,
    pub requests: u32,
}

/// A step: what was on the screen, and the requests of that moment (`steps.rs`).
#[derive(Debug, Clone)]
pub struct StepInfo {
    /// Grows with time, never used again.
    pub id: i64,
    pub started_ms: i64,
    /// Ids of flows, oldest first.
    pub flows: Vec<i64>,
    /// Trackers and what the app asks for by itself again and again.
    pub background: Vec<i64>,
    /// The screen before the first request.
    pub before: StepPicture,
    /// The screen once the answers are in.
    pub after: StepPicture,
}

/// A picture of a step, with its size once it is taken.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct StepPicture {
    pub state: PictureState,
    pub width: i32,
    pub height: i32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PictureState {
    Awaited,
    Taken,
    /// The app does not let its screen be filmed.
    Protected,
    /// The app was not on the screen.
    Hidden,
    /// The filming ended first.
    Stopped,
    /// Deleted to make room.
    Gone,
}
