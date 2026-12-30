# HttpSapsan architecture

HttpSapsan captures the traffic of other apps on the same Android phone through a local `VpnService`, runs its own TCP/IP stack on the TUN device and decrypts TLS with a CA generated on the phone. A Rust core does the networking, TLS, recording and intercept; a Flutter UI and a small Kotlin host sit on top, and the core can also serve the same capture to a desktop browser.

This document describes the code as it is. Links are relative to `docs/`; other paths in the text are relative to the repository root, except paths on the phone such as `ca/`.

## Layers

```
 ┌──────────────────────────────── Flutter UI (Dart, app/lib) ────────────────────────────────┐
 │ screens/  widgets/  capture.dart (state, settings.json)  body viewers  protobuf            │
 └───────┬────────────────────────────────────────────────────────────┬───────────────────────┘
         │ flutter_rust_bridge 2.11.1 (FFI, StreamSink)               │ MethodChannel "netsieve/host"
         ▼                                                            ▼
 ┌───────────────────────────────────────┐   JNI (both ways)   ┌──────────────────────────────┐
 │ Rust core: libnetsieve_core.so        │◀───────────────────▶│ Kotlin host (app/android)    │
 │  api/       functions for Dart (FRB)  │ ownerUid,           │  CaptureVpnService           │
 │  tun.rs     TUN fd + ipstack, UDP/DNS │ describeUid,        │  NativeBridge (JNI)          │
 │  proxy.rs   TCP, TLS MITM, h1/h2      │ userCaTrust,        │  RootAccess, CertInstaller   │
 │  tls_hello  SNI + ALPN                │ desktopStopping /   │  DesktopService              │
 │  ca.rs      device CA, leaf certs     │ stopCapture,        │  MainActivity (PiP), Texts   │
 │  intercept  hold and decide           │ stopDesktop,        └──────────────────────────────┘
 │  store/tee  flows and bodies          │ setDesktopWifi,
 │  ws.rs      WebSocket frames          │ desktopStatus
 │  replay.rs  send from the phone       │
 │  export/postman  cURL, HAR, Postman   │
 │  collections  saved requests          │
 │  web.rs     desktop server + core/web │
 │  engine.rs  global state, settings    │
 └───────▲──────────────────┬────────────┘
         │ TUN fd (owned)   │
         │                  │ HTTP (USB: localhost, Wi-Fi: subnet)
         │                  ▼
   apps on the phone     desktop browser (core/web/app.js)
```

### Flutter UI ([../app/lib/](../app/lib/))

- [capture.dart](../app/lib/capture.dart) holds the app state: settings (saved as `settings.json` in the app's files), the flow list fed by the core's update stream, intercept state and heartbeat, the desktop mode and root.
- [screens/](../app/lib/screens/): overview, traffic, hosts, analytics, request details, composer, certificate, settings, apps picker, intercept rules, security findings and rules, collections, desktop mode. [widgets/](../app/lib/widgets/) has the code view, JSON and XML trees, the held-request panel and the picture-in-picture view ([pip_view.dart](../app/lib/widgets/pip_view.dart)).
- Body handling without Flutter, testable on its own: [body_file.dart](../app/lib/body_file.dart), [syntax.dart](../app/lib/syntax.dart), [protobuf.dart](../app/lib/protobuf.dart) (schema-less decoding). [body_doc.dart](../app/lib/body_doc.dart) prepares large bodies in an isolate and uses no widgets itself, but it imports the XML parser from [widgets/xml.dart](../app/lib/widgets/xml.dart), which imports Flutter. [root.dart](../app/lib/root.dart) holds root-related decisions.
- [updates.dart](../app/lib/updates.dart) asks GitHub for the latest version once an hour, only if the user agreed. The button in Settings asks at once, also without that agreement. The APK of a new version is left to the browser: with `REQUEST_INSTALL_PACKAGES`, which the app would need to install it itself, Google Play Protect takes HttpSapsan for malware and blocks it (1.3.0 to 1.4.1 had that permission). The APK of a release has to be named `HttpSapsan-<version>-arm64.apk` and its tag `v<version>`: the app makes the address from them.
- [host.dart](../app/lib/host.dart) wraps the MethodChannel `netsieve/host` to Kotlin. The generated FRB bindings live in [src/rust/](../app/lib/src/rust/).

### Rust core ([../core/src/](../core/src/))

| File | Role |
|---|---|
| [tun.rs](../core/src/tun.rs) | Wraps the detached VpnService descriptor as a non-blocking async device, runs `ipstack` on it, dispatches TCP to `proxy.rs`, relays UDP and DNS. |
| [proxy.rs](../core/src/proxy.rs) | One TCP connection from an app: protocol detection, TLS interception, HTTP/1.1 and HTTP/2 on both sides through hyper, raw relay for the rest, automatic bypass on certificate refusal. |
| [dns.rs](../core/src/dns.rs) | Times the apps' lookups for the "DNS" step of a flow; answers HTTPS (type 65) and SVCB queries for decrypted hosts with no data, so apps get no Encrypted Client Hello keys. |
| [tls_hello.rs](../core/src/tls_hello.rs) | Reads the ClientHello (SNI, ALPN) without consuming it; the bytes are replayed later through [prefixed.rs](../core/src/prefixed.rs). In a tunnel, reads the version, cipher suite and ALPN from the ServerHello as it passes. |
| [ca.rs](../core/src/ca.rs) | Device CA: created on first start, leaf certificates per host, `subject_hash_old` for the system store file name. |
| [desktop_tls.rs](../core/src/desktop_tls.rs) | The certificate of the desktop mode's page over Wi-Fi. |
| [store.rs](../core/src/store.rs), [tee.rs](../core/src/tee.rs) | In-memory flow store with limits and change tracking; `TeeBody` streams a body through and copies it into the store. |
| [history.rs](../core/src/history.rs) | The same flows on disk (SQLite), so the list outlives the process. |
| [engine.rs](../core/src/engine.rs) | Global `ENGINE`: tokio runtime (4 worker threads), CA, store, settings, bypass and scope checks, automatic bypass list, upstream TLS client config. |
| [intercept.rs](../core/src/intercept.rs) | Intercept: rules, the hold registry, observers, decisions, limits. |
| [mock.rs](../core/src/mock.rs) | Mocks and rewrites: rules that answer a request, or change a request or a response, by themselves. Its header describes the order and the limits. |
| [findings.rs](../core/src/findings.rs) | Security findings: checks each finished flow by the rules, groups the same finding of several flows, keeps the marks. It only reads. |
| [security_rules.rs](../core/src/security_rules.rs), [builtin_rules.json](../core/src/builtin_rules.json) | The rules: the built-in ones with their switches, and the user's own as JSON. A rule is a pattern with conditions, never code. |
| [saved.rs](../core/src/saved.rs) | The findings the user saved, each with a copy of its request that outlives the list. |
| [steps.rs](../core/src/steps.rs) | Steps: groups of requests with the picture of the screen from before them and from after their answers. Says which frame to keep; its header describes the times and the limits. |
| [report.rs](../core/src/report.rs), [hide.rs](../core/src/hide.rs) | A report of steps as one HTML file without scripts; hides tokens, passwords, cookies, keys and card numbers in it. |
| [collections.rs](../core/src/collections.rs), [collections/proposals.rs](../core/src/collections/proposals.rs) | Collections of requests kept on the phone, each a Postman Collection v2.1 file; variables, import and export. Which values of captured requests are worth a variable. |
| [disk.rs](../core/src/disk.rs) | Writes a small file whole or not at all, and puts aside one that cannot be read. |
| [replay.rs](../core/src/replay.rs) | Sends a request from the phone (repeat or composer) and records it as a new flow tagged `replay`. |
| [ws.rs](../core/src/ws.rs) | WebSocket relay that parses frames in both directions. |
| [export.rs](../core/src/export.rs), [postman.rs](../core/src/postman.rs), [postman_request.rs](../core/src/postman_request.rs) | Content-Encoding decoding (gzip, deflate, br, zstd), cURL, HAR 1.2; Postman Collection v2.1 and what a request in it means. |
| [web_checks.rs](../core/src/web_checks.rs) | The desktop page's API for findings and rules. |
| [web_steps.rs](../core/src/web_steps.rs) | The desktop page's API for steps: the list, the pictures, deleting, the report. |
| [web.rs](../core/src/web.rs) | Desktop mode server; serves [../core/web/](../core/web/) embedded at compile time (`include_str!`). |
| [android.rs](../core/src/android.rs) | JNI: `JNI_OnLoad`, calls into `NativeBridge` (owner UID, app label and version, the phone's name, whether an app trusts user certificates, desktop stopping) and functions Kotlin calls in the core. |
| [api/](../core/src/api/) | The API Dart calls through flutter_rust_bridge ([mod.rs](../core/src/api/mod.rs)) and its types ([model.rs](../core/src/api/model.rs)). [frb_generated.rs](../core/src/frb_generated.rs) is generated. |

The crate is `netsieve_core` ([../core/Cargo.toml](../core/Cargo.toml)). Kotlin loads it with `System.loadLibrary("netsieve_core")` first so `JNI_OnLoad` runs on a thread that sees the app's class loader; Dart opens the same library afterwards ([NativeBridge.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/NativeBridge.kt)).

Calls from Dart to the core go through FRB: `core_init`, `apply_settings`, `start_capture`/`stop_capture`, `flow_updates` (a stream), bodies, compose and send, export, desktop server control, auto-bypass, intercept. Kotlin calls the core through JNI only for things that happen without the Flutter UI: stopping capture from the VPN notification, stopping the desktop server, reporting the Wi-Fi address and the desktop notification text, waiting for held requests and answering them from their notification, and the HAR export.

### Kotlin host ([../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/))

- [CaptureVpnService.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/CaptureVpnService.kt): builds the VPN and hands the descriptor over (see the packet path). Foreground notification with a Stop action; on stop or revoke it calls `NativeBridge.stopCapture()`.
- Source app: [NativeBridge.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/NativeBridge.kt) `ownerUid` calls `ConnectivityManager.getConnectionOwnerUid` (Android 10 and later, -1 before) and `describeUid` maps a UID to package and label (UID 0 and 1000 get fixed names). The core calls them per TCP connection from a blocking task and caches the result per UID ([android.rs](../core/src/android.rs)).
- Root: [RootAccess.kt](../app/android/app/src/root/kotlin/io/github/flesh91/httpsapsan/RootAccess.kt) keeps one of four states (`absent`, `present`, `granted`, `denied`) and runs `su -c id` only after the user asks. [RootCalls.kt](../app/android/app/src/root/kotlin/io/github/flesh91/httpsapsan/RootCalls.kt) refuses every root method of the channel until root is granted.
- CA install: [CertInstaller.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/CertInstaller.kt) reads the trust state, saves files to `Download/HttpSapsan`, and opens the system installer. With root, [SystemCa.kt](../app/android/app/src/root/kotlin/io/github/flesh91/httpsapsan/SystemCa.kt) runs the root scripts and builds the boot module (see Certificates).
- Desktop: [DesktopService.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/DesktopService.kt) keeps the process alive with a notification while the server runs (the code is never shown there), reports the Wi-Fi address and prefix to the core, follows Wi-Fi changes and writes a marker when the server stops outside the UI so Dart can turn the setting off.
- Picture-in-picture: [MainActivity.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/MainActivity.kt) enters PiP when the user leaves during capture and adds `RemoteAction` buttons (clear, stop or resume, and forward or drop for a held request); the actions go back to Dart, which decides. The window content is the Flutter `PipView`.
- Pictures of the screen: [ScreenFilmService.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/ScreenFilmService.kt) films the screen (`MediaProjection`) after the user allows it, keeps the last few frames in memory and gives the core the ones it asks for. [ScreenLook.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/ScreenLook.kt) tells whether two frames differ, so a clock or a cursor is no change.
- [Texts.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/Texts.kt): texts of notifications and PiP actions.

## Packet path

1. **VPN.** Dart calls `Host.startVpn` with the picked packages ([capture.dart](../app/lib/capture.dart)). `CaptureVpnService` sets address `10.111.0.2/32`, route `0.0.0.0/0`, DNS server `10.111.0.53`, MTU 1500, and `fd6e:7365::2/128` with route `::/0` only when the current network has a global IPv6 address. With picked apps it uses `addAllowedApplication` for each (HttpSapsan is never listed); in whole-phone mode it uses `addDisallowedApplication(packageName)`. Either way the core's own sockets bypass the VPN.
2. **Handover.** Kotlin detaches the descriptor and returns it to Dart, which calls `start_capture(tun_fd, mtu, dns_server)` ([api/mod.rs](../core/src/api/mod.rs)). From then on Rust owns and closes it. `dns_server` is the first IPv4 resolver of the active network other than the fake one; the core falls back to `1.1.1.1`. Every start also turns intercept off.
3. **IP stack.** [tun.rs](../core/src/tun.rs) runs `ipstack` (UDP timeout 60 s) and spawns a task per TCP or UDP stream.
4. **DNS and UDP.** UDP and TCP to `10.111.0.53:53` are relayed to the real resolver; other ports on the fake address are refused (so DNS over TLS to it fails and Android falls back). Over UDP [dns.rs](../core/src/dns.rs) watches the messages: it times A and AAAA lookups and answers HTTPS/SVCB queries itself for hosts that would be decrypted. A private DNS provider named in Android's settings is asked directly over TLS, past all this; `privateDns` (MainActivity) tells the UI, which shows a line on the overview. DNS is not listed. UDP to port 443 (QUIC) is dropped while `block_quic` is on (default) and always while intercept is on; an established QUIC flow ends at its next datagram once blocking starts. Other UDP is relayed until 60 s idle and is not recorded.
5. **First bytes.** [proxy.rs](../core/src/proxy.rs) `handle_tcp` looks up the source app, then waits for the first bytes. After 800 ms of silence it connects to the server and waits for whichever side speaks first: browsers open connections ahead of time and send a request over them later. A first byte `0x16` means TLS; an HTTP method means plain HTTP/1.1 (host from the `Host` header), and an HTTP/2 connection preface means h2c with prior knowledge, served as HTTP/2 on both sides; an HTTP/1.1 offer to upgrade to h2c is removed before the request goes upstream, so the server answers in HTTP/1.1; anything else is relayed as raw TCP and listed with sizes only, and so is a connection where the server speaks first and not in HTTP, or cannot be reached.
6. **ClientHello.** [tls_hello.rs](../core/src/tls_hello.rs) reads the whole ClientHello (up to 64 KiB, 10 s per read) and returns SNI and ALPN; the host becomes the SNI or the destination IP.
7. **Decrypt or tunnel.** Out of scope ("scope only" on and no scope match): relayed untouched and not recorded. Not decrypted, recorded as a "TLS tunnel": decryption off, no CA, port 853, the user's bypass globs, or the automatic bypass list. Tunnels to automatically bypassed hosts are registered per app so they can be closed once the app comes to trust the certificate (it then reconnects and is decrypted).
8. **Upstream first.** For a decrypted host the core connects to the real server first (15 s connect and handshake timeout) with rustls (ring provider, TLS 1.2 and 1.3), Mozilla roots from `webpki-roots`, SNI on, and the app's ALPN list filtered to `h2` and `http/1.1`. With "accept any server certificate" (`upstream_insecure`) the verifier accepts everything.
9. **Leaf to the app.** It then finishes the handshake with the app using a leaf certificate for the host from [ca.rs](../core/src/ca.rs), offering only the ALPN the server chose. So both sides speak the same protocol and no h1/h2 translation is needed.
10. **HTTP.** After the handshake the core waits for the app or the server to speak. A connection kept open for 30 s counts the certificate as accepted; HTTP/2 is handed to hyper then, HTTP/1.1 goes on waiting. HTTP/2, or bytes that look like HTTP, go to hyper (`serve_http`): the server side faces the app, the client side reuses the upstream connection made in step 8 and reconnects when it is no longer usable. TLS that is not HTTP is relayed decrypted and listed as "TLS (not HTTP)" with sizes. HTTP/1.1 keeps header case on both sides.
11. **Recording.** `proxy_request` creates a flow (method, URL, headers, SNI, ALPN, addresses, app), wraps the request body in `TeeBody`, passes the intercept hold point (see Intercept), sends upstream and wraps the response body the same way. Bodies stream through to the other side while the copy goes into the store up to the per-body limit. An upstream error is answered with `502` and recorded on the flow. `Timings` holds the steps: DNS, connect and TLS from the making of the connection (only on its first request; later ones are `reused`), send and wait from `FlowStore::sending`/`sent`/`FlowRecord::answered`, receive at the end. The flow's duration starts at the request, so it leaves out the first three.
12. **WebSocket.** An HTTP/1.1 request with `Upgrade: websocket` that gets `101` is relayed by [ws.rs](../core/src/ws.rs), which parses frames in both directions and stores messages.
13. **Updates.** The store marks changed flows; `flow_updates` sends batches every 150 ms (the first batch holds every flow) with the held count. The web client polls `/api/changes` with its own sequence and epoch.

### Forecast: apps that would refuse

With the CA only in the user store, most apps would refuse it, and trying costs the app a connection per host. So before answering, the core asks Kotlin whether the app accepts a user certificate ([UserCaTrust.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/UserCaTrust.kt), [app_trust.rs](../core/src/app_trust.rs), `would_refuse` in [proxy.rs](../core/src/proxy.rs)):

- Kotlin reads the app's manifest and network security config from its APK (no root needed) by Android's rules: defaults by target SDK, base and nested domain configs, pins, debug overrides. The answer is cached until the app is updated.
- "no" (or no for this host): a tunnel from the start, metadata only. "yes": decrypted. "maybe" (Firefox, Flutter apps that allow it or are debuggable, browsers whose config does not say so): tried. "own" (a build that bundles the HttpSapsan CA): always tried.
- With the CA in no store every app but "own" is tunnelled. The forecast is not used with the CA in the system store, with root granted, for apps sharing a UID that differ, or with "bypass hosts that reject the certificate" off.
- When the trust state changes, such tunnels are closed so the apps reconnect and are decrypted.
- The app picker and the Overview show it as a lock ([app_trust.dart](../app/lib/widgets/app_trust.dart)).

### Automatic bypass on refusal

When the app's side of the handshake fails, the core decides whether the app refused the certificate ([proxy.rs](../core/src/proxy.rs), [engine.rs](../core/src/engine.rs)):

- A TLS alert about the certificate (`bad_certificate`, `unknown_ca`, `certificate_unknown` and similar) is a refusal: the host goes on the automatic bypass list for that app (if the setting is on) and the flow fails with a text chosen by where the CA is trusted, as last reported by Dart (`note_ca_trust`): system store, likely pinning, or the transparency logs of Android 17 are missing (below); user store or unknown, the app likely does not trust user CAs or pins; no store, the CA is not installed.
- A handshake dropped without an alert is not a refusal by itself. Three in a row on one host with none succeeding count as one. So does a connection the app closes within 2 seconds of a completed handshake, before any request: OkHttp checks its pins only after the handshake and sends no alert, so with the CA in the system store this is how a pinned host looks (`closed_unused`). On HTTP/2 the app's preface and settings do not count as a request: a pin check in an interceptor fails after them. Only a connection the app goes on to use (a request, or any bytes when it is not HTTP) resets the count; one given up later, unused, says nothing either way. Nor does one the app closed before our certificate was sent to it, a request cancelled or out of time while the server was asked (`Prefixed::is_closed` looks right before that).
- Spare connections do not count (`AutoBypass::given_up`). For requests that start together an HTTP/2 client (OkHttp, Chromium) opens a connection each, keeps the first and closes the rest right after the handshake, or during it. So a connection given up says nothing when it was open as the app first used another one to the same host, or was opened within 5 seconds after that with the other still open. Not for longer: an app may have two clients of which only one pins. Spare ones are often closed before the first request is out, so when the count is full while the app has other connections undecided (shown the certificate within the last 2 seconds, neither used nor closed), those decide: one is used, or the last is given up as well.
- The list holds pairs of app and host: an app that refuses says nothing about a browser on the same host. It is kept in `auto_bypass.json` with the CA state it belongs to and the time of each host; after a week a host is tried again. A list kept under other rules of what a refusal is (`RULES` in engine.rs) is forgotten: up to 1.4.2 connections that say nothing of the certificate were taken for refusals.
- The list is per trust state of the CA (subject hash plus stores). It is cleared when that state changes or the user resets it.

## Certificates

- **Device CA** ([ca.rs](../core/src/ca.rs)): created by `core_init` on first start with rcgen's default key (ECDSA P-256), subject `HttpSapsan CA <6 random characters>`, O `HttpSapsan`, OU `Generated on this device`, valid from 2 days before creation until 3650 days after it. Stored as `ca/ca.crt.pem` and `ca/ca.key.pem` in the app's files directory, the key with mode 0600. No key ships in the APK. `regenerate_ca` deletes and recreates both.
- **Leaf certificates**: one per host (lowercased, trailing dot removed), SAN is the DNS name or the IP address, EKU server auth, valid from 1 day back to 45 days ahead (46 days in all). The reason is in the code: Chromium (and WebView) refuses leaf certificates valid longer than 200 days from 15.03.2026, 100 from 15.03.2027 and 47 from 15.03.2029. All leaves share one key generated when the CA is loaded. They are cached in memory and reissued 7 days before expiry; the cache is cleared when it grows past 2048 hosts.
- **User store**: the certificate is saved to `Download/HttpSapsan`, and as a separate step the security settings open (`CertInstaller.openInstaller`; before Android 11 the system installer, directly). The way through Settings is shown by the names this phone uses: [CaGuide.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/CaGuide.kt) reads them from the resources of the Settings app in the phone's language, with a route for Samsung and one for stock Android; for other makers, or when any name is missing, a general text. On return the trust state is read again. Without root an old CA cannot be removed by the app: after a new one is made, a dialog opens the user certificates in Settings. Only apps that trust user CAs decrypt.
- **System store with root, until reboot**: [ca-install.sh](../app/android/app/src/root/assets/ca-install.sh) copies the store as zygote sees it plus `<subject_hash_old>.0` into a staging folder under `/data/local/tmp`, refuses to continue with 50 or fewer certificates, and bind-mounts it over `/system/etc/security/cacerts` and `/apex/com.android.conscrypt/cacerts` (where present) in the mount namespaces of init, zygote and running apps. It then checks what zygote sees and rolls everything back if the store looks incomplete. It also puts the CA into the user store (`/data/misc/user/0/cacerts-added`), which Chrome needs. [ca-remove.sh](../app/android/app/src/root/assets/ca-remove.sh) undoes it.
- **Certificate transparency** ([ct.rs](../core/src/ct.rs)): apps built for Android 17 (target SDK 37) that trust only system CAs also want marks (SCTs) of two logs of different operators from the phone's log list in every certificate. No public log takes a certificate made here, so each phone has two logs of its own: P-256 keys in `ca/ct.key.pem` (mode 0600), made with the CA and replaced with it. Every leaf carries a mark of each. `ca/ct-logs.txt` holds what goes on the list: ids, public keys, names. With root, `ca-install.sh` makes a copy of `/data/misc/keychain/ct/v3/current/log_list.ctfb` with these two added ([ct-list.awk](../app/android/app/src/root/assets/ct-list.awk)) and binds it over `/data/misc/keychain/ct/v3` in the namespaces of zygote and apps. Init and the system server keep the real one, which the system goes on updating. The check stays on for every other certificate. The copy is as old as the installation: after 70 days without a reboot (with the module) or a new installation, Android stops using it, and with it the check. When the list cannot be extended it is left alone and only these apps go on refusing. Without root nothing changes: such an app does not trust a user CA in the first place, and one that allows user CAs is not checked.
- **System store with root, every boot**: `SystemCa.buildModule` builds a Magisk, KernelSU or APatch module zip: the certificate under `system/etc/security/cacerts/` for the overlay, and the logs, and a `service.sh` that, where the conscrypt APEX exists, waits for boot to complete and runs the same `ca-install.sh`, with the system's own tools and not the BusyBox of the root manager. Apps on Magisk's enforced deny list may start without the CA: Magisk takes changes like this away from them.
- `CertInstaller.trustState` reports whether the CA is in the user and system stores and whether Android 17 misses the logs; Dart turns that into the trust key for the automatic bypass list.

## First start

[welcome.dart](../app/lib/screens/welcome.dart) says what the capture shows and what happens to the traffic, before the notification permission and the certificate wizard ([cert_wizard.dart](../app/lib/screens/cert_wizard.dart): one step on the screen at a time; Overview opens it too while the certificate is missing). The answer is kept as `vpnAgreed`. After a no the app works, and Start asks again before the VPN (`startCapture`). Settings of versions that did not ask yet count as agreed.

[own_app.dart](../app/lib/screens/own_app.dart) shows the network security config that lets a debug build accept user certificates (see [debug-builds.md](debug-builds.md)).

## Intercept

Requests that match a rule are held before they go to the server until someone decides or a timer runs out.

- **Rules** ([api/model.rs](../core/src/api/model.rs), [intercept.rs](../core/src/intercept.rs)): apps (packages, `*`, `?` for unknown), hosts (`host`, `*.host`, `host:port`), path (prefix, or `*` glob without the query unless the pattern has `?`), methods, HTTPS only. Action `Hold` or `Skip`; any matching `Skip` wins. Rules, timer and automatic action are kept in Dart's `settings.json`; the switch itself is never kept: turned on before a capture it holds from the first request, and the end of the capture turns it off (`clear_for_start`, `capture_stopped`).
- **Hold point**: in `proxy_request` after the flow is created and before the upstream send ([proxy.rs](../core/src/proxy.rs)), so the upstream connection is never locked while a request waits. The body is buffered first (1 s budget for a body of unknown length, 5 s for a known one); a body that does not fit or arrive in time passes unheld with the part already read.
- **Observers**: a request is held only while someone watches. The phone sends `intercept_heartbeat` every second while its UI (or the PiP window) is in front; the web client counts while it reads `/api/intercept` or keeps the long poll `/api/intercept/wait` (up to 20 s) open. A heartbeat counts for 3 s; held requests check every 500 ms and are let go once nobody watches.
- **Decisions**: forward, forward edited (validated before the hold is taken; scheme and host cannot change), synthetic response (default `502`, `Blocked by HttpSapsan`, header `x-httpsapsan: blocked`), abort (HTTP/1.1 connection closed, HTTP/2 stream reset with `CANCEL`), extend. The first decision wins; later ones get `AlreadyDecided` or `Gone`. Decided by phone, web, timer or the system. The flow keeps a trace (outcome, who, reason, held time, the original request for an edit).
- **Safeguards and limits** (defaults, with caps in `normalized`): timer 3 to 120 s (8 by default), automatic action forward, synthetic or abort; 10 held at once (cap 50), 2 per app and host, 4 MiB per body (cap 16 MiB), 64 MiB for all held bodies (cap 512 MiB). `CONNECT`, extended CONNECT, `application/grpc*` and `Accept: text/event-stream` are never held. QUIC is blocked while intercept is on. Stopping capture or turning intercept off lets everything go; a request whose app stopped waiting is never sent; the same request dropped again within 5 s is dropped the same way without a hold; a deleted or evicted flow is released.
- The web page decides on held requests and turns intercept on and off (`POST /api/intercept/enabled`); the phone reads the switch again when the generation moves, so both show the same. Rules are read-only there: `web.rs` has no route that changes them.

## Collections

Requests worth keeping are saved in collections ([collections.rs](../core/src/collections.rs)), one Postman Collection v2.1 file each in `files/collections/`, so a collection goes to Postman and back as it is. Captured requests are saved into a folder for their host, named by their route. What the app does not use (scripts, saved responses, descriptions) stays in the file.

- A captured request is saved from its menu. A whole host is saved from a long press on it in Hosts, or from the page's tree (an app too): the latest request of every endpoint (method and path without the query), into a new collection named after the host unless another is chosen.
- While captured requests are saved, the core offers what can be a variable: the address of the host, tokens, keys, ids of the device and the user, and values that repeat. What is chosen goes into the new requests and into the ones already there; a newer token found later replaces the value of its variable.
- A request opens in the composer with its variables: `{{name}}` is filled in from the collection when the request is sent, and a variable with no value is named instead of being sent. Authorization set on the collection or a folder applies to the requests in it.
- The phone and the web page work on the same files through the core; every change moves a revision number the clients watch.

## Desktop mode

[web.rs](../core/src/web.rs) is a hyper HTTP/1.1 server inside the core, started by `desktop_start(port, lan, auto_off)` with or without capture. The default port in the app is 8899 ([capture.dart](../app/lib/capture.dart)).

- **USB**: listens on `127.0.0.1` only; the computer uses `adb forward`.
- **Wi-Fi**: listens on the phone's Wi-Fi IPv4 address only, as reported by `DesktopService` (`setDesktopWifi`, "address/prefix", prefix 8 to 32), and drops connections from outside that subnet. Without Wi-Fi nothing listens until an address arrives. HTTPS only: a connection whose first byte is not a TLS handshake gets a redirect to `https://` for a GET and 403 for anything else.
- **Certificate** ([desktop_tls.rs](../core/src/desktop_tls.rs)): self-signed, made at the first start over Wi-Fi, apart from the device CA and not able to sign (`CA:FALSE`), valid 800 days and replaced when under 30 are left. It is kept in `desktop/`, so a browser's exception for it lasts; the app shows its SHA-256 fingerprint. It names no address, because the phone's changes.
- **Authentication**: every start makes a new 6-digit code and drops all sessions. A correct code gives an `hs_session` cookie (HttpOnly, SameSite=Strict, over Wi-Fi also Secure, no expiry) and a separate token the page keeps in `sessionStorage` and sends as `x-hs-token`; both must match. Five wrong codes make a new code and lock logins for 30 s, doubling up to 600 s; while locked no code is compared. Login bodies are limited to 1 KiB and 10 s.
- **Request checks**: `Host` must be an IP literal or `localhost` (no DNS rebinding); signed-in POSTs and PUTs must be `application/json` (`/api/mocks/file` alone `application/octet-stream`) and carry no foreign `Origin` (a missing `Origin` is accepted); login checks only `Origin`, logout nothing; bodies of `/api/send` and intercept decisions are limited to 48 MiB, `/api/flows/delete` to 1 MiB; at most 64 open connections; 20 s header timeout. Every response carries a strict CSP, `nosniff`, `X-Frame-Options: DENY`, `no-store`; bodies are served as attachments.
- **Auto-off**: with it on, an hour without a signed-in request (on `CLOCK_BOOTTIME`, so sleep counts) stops the server; the intercept long poll does not count as use. The core tells Kotlin (`desktopStopping`) just before it stops.
- **Routes**. Without a session: `/`, `/index.html`, `/app.js`, `/app.css`, `/protobuf.js`, `/favicon.png`, `/favicon.ico`, `/logo-dark.png`, `/logo-light.png`, `POST /api/login`, `POST /api/logout`. With a session, GET: `/api/status`, `/api/flows`, `/api/changes`, `/api/har`, `/api/postman`, `/api/intercept`, `/api/intercept/wait`, `/api/intercept/{hid}`, `/api/flows/{id}`, `/api/flows/{id}/compose`, `/api/flows/{id}/curl`, `/api/flows/{id}/body/{request|response}`, `/api/mocks`, `/api/mocks/export`, `/api/mocks/from-flow/{id}`, `/api/collections…`, `/api/findings`, `/api/findings/false` (the ones marked false, to share), `/api/rules`, `/api/steps`, `/api/steps/{id}/{before|after}` (a picture), `/api/steps/about` (the phone and the versions of the apps, for a report). PUT: `/api/mocks`, `/api/rules`. POST: `/api/findings/mark`, `/api/findings/save`, `/api/rules/switch`, `/api/rules/check`, `/api/steps/delete`, `/api/steps/report`, `/api/clear`, `/api/flows/delete`, `/api/send`, `/api/flows/{id}/replay`, `/api/intercept/release-all`, `/api/intercept/{hid}/{forward|drop|extend}`, `/api/mocks/file`, `/api/mocks/import`, `/api/collections…` (everything that changes a collection: `collections_change` in web.rs).
- The page ([../core/web/app.js](../core/web/app.js)) keeps composer drafts in `sessionStorage` and only UI preferences in `localStorage`.

## Data and limits

Captured data lives in the core's memory ([store.rs](../core/src/store.rs)). With `keep_history` (on by default, a switch in Settings) it is also kept on disk ([history.rs](../core/src/history.rs)):

- One SQLite file, `files/history/flows.db`: a row per flow with its details as JSON and both bodies as blobs. It is left out of cloud backups and device transfers.
- A thread of its own writes what changed about a second later, up to 500 flows or 16 MiB of bodies in one transaction. A flow still running is written again at most every 10 s, less often the bigger it is. So a killed process loses about the last second.
- The first `apply_settings` after the start reads the details of every flow; a body is read when its flow is opened. Flow ids go on from the last one kept. Flows that were still running count as done.
- What leaves the list (a swipe, Clear, eviction) leaves the file. Flows older than 7 days go at the start, pinned ones apart.
- Turned off, the file is deleted at once; its open descriptor still serves the bodies of the flows on the screen until the process ends.

| Limit | Value | Where |
|---|---|---|
| Flows kept | 20,000 (oldest evicted first, pinned ones kept) | `MAX_FLOWS` |
| All bodies together | 512 MiB | `MAX_BODY_BYTES_TOTAL` |
| One body | 16 MiB by default, a setting | `CoreSettings.body_limit` |
| WebSocket messages per flow | 5,000 | `MAX_WS_MESSAGES` |
| Pictures of the screen | 200 MiB on disk, 48 MiB with the history off | [steps.rs](../core/src/steps.rs) `DISK_MAX`, `MEMORY_MAX` |
| A report made on the desktop page | 64 MiB | [web_steps.rs](../core/src/web_steps.rs) `REPORT_MAX` |
| One WebSocket message | 1 MiB | [ws.rs](../core/src/ws.rs) `MAX_MESSAGE` |
| Leaf certificate cache | 2048 hosts | [ca.rs](../core/src/ca.rs) |
| Replay timeout | 30 s | [replay.rs](../core/src/replay.rs) |
| Postman body | 1 MiB | [postman.rs](../core/src/postman.rs) |

Saved on disk:

- In the app's files: the CA (`ca/`), Dart's `settings.json` (including intercept rules), Kotlin preferences (root state, notification language, the marker of a desktop stop outside the UI).
- `files/collections/`: the collections, a file each.
- `files/mocks.json` and `files/mocks/`: the mocks and rewrites, and their body files.
- `files/findings.json`: the marks of the findings. `files/saved_findings/`: the saved ones, with the requests and both bodies.
- `files/security_rules.json` and `files/security_rules_switches.json`: the user's own rules and the switches of the built-in ones.
- Files the user saves to `Download/HttpSapsan`.
- With root: copies of the CA store in `/data/local/tmp/httpsapsan-ca-<time>`, the boot module's log in `/data/local/tmp/httpsapsan-ca.log`.
- `files/history/flows.db`: the captured flows, while the switch is on (above).
- `files/steps/`: the list of the steps and two pictures for each, while the same switch is on.

Not saved: held requests, desktop sessions and code, the intercept switch.

## Localization

- App: ARB files in [../app/lib/l10n/](../app/lib/l10n/) (`app_en.arb` is the template, [l10n.yaml](../app/l10n.yaml)), generated into `strings*.dart` by `flutter gen-l10n`; `t` in [l10n.dart](../app/lib/l10n.dart) wraps it. Languages: en, uk, es, pt_BR (with `app_pt.arb` as its base), de, fr, tr, id, pl, ru.
- Desktop page: the `L` object at the top of [../core/web/app.js](../core/web/app.js).
- Android notifications and PiP actions: [Texts.kt](../app/android/app/src/main/kotlin/io/github/flesh91/httpsapsan/Texts.kt), same ten languages.
- Core errors are English; the clients recognise known errors by their first words (for example the refusal text) and show a translation.
- [../scripts/check-l10n.js](../scripts/check-l10n.js) checks the ARB files and `L` (keys, placeholders, plural forms); it does not cover `Texts.kt`.

## Build and dependencies

- Product flavors: `free`, with optional root for the certificate in the system store, and `play`, for Google Play, without any root code. Root code is in [src/root](../app/android/app/src/root/); the Kotlin side reaches it through one class, `RootFeatures`, which each flavor has its own version of. In Dart the constant `rootBuild` ([root.dart](../app/lib/root.dart)) stands before every use of root, so the compiler drops those screens and texts. `app/test/free_test.dart` and `app/test/play_test.dart` (run with `--flavor`) check the screens.
- The core is built by cargokit ([../app/rust_builder/](../app/rust_builder/)) during the Gradle build for `arm64-v8a` and `x86_64` (`minSdk 29`, [build.gradle.kts](../app/android/app/build.gradle.kts)). Release profile: thin LTO, one codegen unit, stripped.
- flutter_rust_bridge is pinned to 2.11.1 in both [Cargo.toml](../core/Cargo.toml) and [pubspec.yaml](../app/pubspec.yaml); [flutter_rust_bridge.yaml](../app/flutter_rust_bridge.yaml) takes `crate::api` and writes `app/lib/src/rust`.
- Main Rust dependencies: tokio, ipstack 1.1, hyper 1 (h1, h2), h2 0.4, rustls 0.23 with ring (aws-lc-rs would need CMake and NASM in the Android build), tokio-rustls, webpki-roots, rcgen 0.14, x509-parser, flate2, brotli, zstd, jni 0.21.
- Tests: core unit tests next to the code, a live MITM test in [../core/tests/mitm_live.rs](../core/tests/mitm_live.rs) (ignored by default, needs internet), Flutter tests in `app/test/`.
- Third-party licences: [../THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md) (the fonts and the Rust crates), regenerated by [../scripts/gen-notices.py](../scripts/gen-notices.py). Flutter and Dart packages are listed in the app.

## Longer-term directions

Planned, not implemented:

- An HTTP proxy mode for other devices on the LAN.
- Holding responses, and editing intercept rules from the web page.
- Sending a request to another host by a rule.
