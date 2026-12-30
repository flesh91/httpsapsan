<p align="center"><img src="screenshots/hero.png" width="100%" alt="HttpSapsan: Android traffic in the palm of your hand"></p>

<p align="center">
  <a href="../../releases/latest"><img src="screenshots/button-download.png" height="52" alt="Download APK"></a>&nbsp;
  <a href="#see-every-request"><img src="screenshots/button-features.png" height="52" alt="Features"></a>
</p>

<p align="center"><b>Free and open source. No account. No ads.</b><br><a href="https://flesh91.github.io/httpsapsan/">Try it in your browser</a> · <a href="README.ua.md">Українською</a></p>

Usually, to see what an Android app sends, you need a computer, a proxy, and both on the same Wi-Fi. HttpSapsan needs only the phone. It captures the traffic of the apps you pick, decrypts HTTPS where the app allows it, and lets you repeat, change or hold a request, or mock the response, right there. When the screen gets too small, open the same capture in a browser on your computer.

## See every request

<table>
<tr>
<td width="300"><img src="screenshots/traffic.png" width="280" alt="List of requests"></td>
<td>

**One list, live.** Every request with its method, status, time and the app that sent it. Search by host, path, status or app, filter by method and errors, pin what matters.

**Only the apps you pick.** Choose one app, several, or the whole phone. The others keep their usual connection.

**Nothing to set up in the app.** HttpSapsan works as a local VPN, so it also sees apps that ignore proxy settings.

**HTTP/1.1, HTTP/2 and WebSocket.** Apps that use HTTP/3 are moved to HTTP/2 or HTTP/1.1, which can be read.

**A floating window.** Leave HttpSapsan, use the app you are testing, and watch the requests over it.

</td>
</tr>
</table>

## Read what is inside

<table>
<tr>
<td>

**Readable bodies.** JSON and XML as formatted text or a tree, HTML, JavaScript, CSS, forms, GraphQL, images and server-sent events. gzip, deflate, br and zstd are unpacked for you.

**Protobuf without a schema.** Field numbers and values are read straight from the bytes, gRPC included.

**Where the time went.** DNS, TCP, TLS, sending, waiting, receiving: each step has its own bar.

**What the connection was.** Server address, TLS version, cipher and ALPN. If a connection was not decrypted, HttpSapsan says why.

**The big picture.** Hosts with their endpoints and share of errors, request rate, statuses, p50 and p95 response times.

</td>
<td width="300"><img src="screenshots/response.png" width="280" alt="JSON response"></td>
</tr>
</table>

## Change it on the way

<table>
<tr>
<td width="300"><img src="screenshots/mocks.png" width="280" alt="Mocks and rewrites"></td>
<td>

**Mocks.** Return your own status, headers and body for the requests you choose. Check how the app handles a 503 error, an empty list or a three-second delay without touching the server.

**A mock from a real request.** Press and hold a request, choose Create mock, and the rule opens already filled in from it.

**Rewrites.** Change the method, path, headers or text in the body of a request before it is sent, or the status, headers or text in the body of a response on its way back.

**Edit and send again.** Repeat a request as it was, or change anything in it. You can also start from scratch or paste a curl command.

**Collections with variables.** Save a request or a whole host to use it later. HttpSapsan suggests variables for the server address, tokens and ids, so a new token is changed in one place.

</td>
</tr>
</table>

## Stop a request and decide

<table>
<tr>
<td>

**Hold it before it leaves.** Set a rule by app, host, path or method. A matching request waits for your decision, with a countdown. A few are held at a time, two per app and host; the rest go through, so the app is not blocked.

**Let it through, edit it or drop it.** Change the path, headers or body, and the server gets your version. A dropped request never reaches the server.

**Decide wherever you are.** In HttpSapsan or on the computer you can do all three. The floating window lets a request through or drops it. Notifications over other apps can be turned on in the settings.

**No endless waiting.** If you do not decide in time, the request goes on unchanged, unless you set it to be dropped.

</td>
<td width="300"><img src="screenshots/held.png" width="280" alt="Held request"></td>
</tr>
</table>

## Find leaks and weak spots

<table>
<tr>
<td width="300"><img src="screenshots/findings.png" width="280" alt="Security findings"></td>
<td>

**It looks while you test.** HttpSapsan checks the captured requests for secret keys, passwords and tokens in the URL, sign-in without encryption, errors that show inner details and more. It only reads: no requests of its own, and nothing leaves the phone.

**Every finding explains itself.** Where it is, why it matters and how to fix it, with the requests it came from. Secrets stay covered until you want to see them.

**You decide.** Mark a finding as confirmed or false, or save it with a copy of its request: it stays even when you clear the list. What the traffic alone does not prove is marked "to check".

**74 rules, and your own.** Turn off any rule, write one with plain text or a regex, or start from a built-in one. Share your rules as a JSON file.

</td>
</tr>
</table>

## See the screen behind the requests

<table>
<tr>
<td>

**What was on the screen.** Turn on Pictures of the screen, and HttpSapsan takes one before the requests and one after the answers. Each step shows both, with the requests of that moment.

**From a request to the screen.** Open a request and see what you had in front of you when it was sent.

**One app only.** On Android 14 and later you share a single app, so notifications and other apps stay out of the pictures. A screen its app protects is not filmed.

**A report to share.** One HTML file with the pictures and the requests. Tokens and passwords are hidden, and what others should not see you paint over with a finger.

</td>
<td width="300"><img src="screenshots/steps.png" width="280" alt="Steps: the screen and its requests"></td>
</tr>
</table>

## The same capture on a big screen

<p align="center"><img src="screenshots/desktop.png" width="100%" alt="Desktop mode in a browser"></p>

Turn on desktop mode and open the address from the phone in any browser. Over Wi-Fi there is nothing to install on the computer; over USB it needs only `adb`.

- The live list on the left, the request and its response on the right, one above the other or side by side.
- Every request opens in a tab, ready to change and send. The original stays as it was.
- Collections kept on the phone: a folder for each host with its routes, in the Postman format, with import and export. A whole host is saved at once: hold it in Hosts, or right-click it in the tree.
- A tree of apps, hosts and endpoints, and mocks.
- Security findings and their rules, the same as on the phone.
- Steps: large pictures of the screen with the requests of each moment. A report can be made here too, and what others should not see you paint over with the mouse.
- Holding requests is switched on and off here too, and a held request comes up as a card with its countdown.
- Export to HAR and to a Postman collection, for all requests or only the selected ones.
- Over USB or over Wi-Fi. Sign-in is by a code shown on the phone.

> [!NOTE]
> Over Wi-Fi the page is encrypted (HTTPS) with a certificate made on your phone, so the browser warns once. The phone shows the certificate's fingerprint: compare it with the one in the browser to be sure nobody is in between.

## Start in three steps

1. **Install the certificate.** On the first start HttpSapsan creates it on your phone and guides you through the Android settings.
2. **Pick the apps** and press Start. Android asks to allow the VPN.
3. **Use the app** and read its requests.

## What can be decrypted

Android lets each app decide which certificates it trusts, so the result depends on the app.

| App | Community, without root | Community, with root | Premium, with root |
|---|---|---|---|
| Chrome and similar browsers, your own debug builds set up [as shown below](#your-own-app-without-root), apps that accept user certificates | ✅ Everything | ✅ Everything | ✅ Everything |
| Other apps without certificate pinning | Host, size and time | ✅ Everything | ✅ Everything |
| Apps with certificate pinning or their own list of trusted certificates | Host, size and time | Host, size and time | 🧪 Possible, beta |

**Community Edition** is what you find here: free, with open source. **[Premium](#premium)** also tries to get past SSL pinning, which needs root, and lists the API routes written in the code of an app.

Without root, the list of apps shows what to expect from most of them before you start. If an app rejects the certificate, its first connections to that host may fail; after that the host is passed through without decryption, and the app works as before.

**Root is optional.** Magisk, KernelSU and APatch are supported. HttpSapsan asks for root only when you press the root button, and uses it for one thing: to put its certificate into the system store. It stays there until you reboot, or comes back on every boot if you install the module HttpSapsan makes for you. The Community Edition does not get around certificate pinning.

### Your own app without root

<details>
<summary>Two steps for a debug build</summary>

Add this to `res/xml/network_security_config.xml` and point `android:networkSecurityConfig` in the manifest at it. Release builds ignore the block. If the app pins certificates in code, turn that off in the debug build.

```xml
<network-security-config>
    <debug-overrides>
        <trust-anchors>
            <certificates src="system" />
            <certificates src="user" />
        </trust-anchors>
    </debug-overrides>
</network-security-config>
```

Flutter does not read this file: bundle the saved certificate with the debug build and pass it to `SecurityContext.defaultContext.setTrustedCertificatesBytes`.

</details>

## Your data stays with you

- **Kept on the phone.** There is no HttpSapsan server and no account, and nothing you capture is sent to us. Traffic goes on to the servers your apps use. Host names are looked up at your network's DNS server, or at 1.1.1.1 if the network offers no IPv4 one.
- **New versions are checked only if you agree.** HttpSapsan asks once. If you say yes, it asks GitHub for the latest version once an hour while it is open or captures. The requests carry nothing about you or the phone; like any website, GitHub sees the IP address. You can turn the check off in Settings, Updates; the **Check for updates** button there asks once. When there is a newer version, the app also asks GitHub how big its APK is. It downloads nothing itself: the button for that opens your browser.
- **Your own certificate.** Its key is made on your phone and never leaves it, not even in an Android backup.
- **History under control.** Requests older than 7 days are deleted when HttpSapsan starts; pinned ones stay until you delete them. You can clear the list at any time (pinned requests stay), or turn the history off, which deletes the saved requests. Findings and collections you saved stay until you delete them.
- **Pictures of the screen only when you want them.** Nothing is filmed until you turn it on and allow it in Android, which asks every time. The pictures stay on the phone, outside the gallery and the backup, and go together with their requests.

A capture holds passwords and tokens. Look through a HAR file or a report before you give it to anyone, and remove the certificate when you no longer need it.

## Install

You need Android 10 or later and an arm64 phone, which means almost any recent phone.

1. Download the APK from [Releases](../../releases/latest).
2. Open it. Android asks to allow installs from your browser or file manager.

To update, open **Settings**, **Updates**, press **Check for updates**, then **Download**. Your browser downloads the new APK from Releases; open it, and Android installs it over the old version. Your data stays. Turn on **Check automatically** there to be told about new versions.

The app speaks English, Ukrainian, Spanish, Portuguese, German, French, Turkish, Indonesian, Polish and Russian, and has light, dark, warm dark and Dracula themes.

## Questions

<details>
<summary><b>Is it a real VPN?</b></summary>

No. On Android an app can see the traffic of other apps only through the VPN interface, so HttpSapsan uses it. There is no VPN server, your IP address does not change, and another VPN cannot run at the same time.

</details>

<details>
<summary><b>Why do I see only the host of some apps?</b></summary>

The app does not trust the certificate you installed, or accepts only its own. See [What can be decrypted](#what-can-be-decrypted).

</details>

<details>
<summary><b>Is the source code open?</b></summary>

The Community Edition is, under [GPL-3.0](LICENSE). You may use, read, change and share it; a changed version you give to others must stay open under the same licence. [How to build it](CONTRIBUTING.md#building), [how it works inside](docs/ARCHITECTURE.md).

</details>

<details>
<summary><b>Where do I report a bug?</b></summary>

In [Issues](../../issues). Name the phone, the Android version and the version of HttpSapsan. Remove tokens and personal data from logs and screenshots first.

</details>

## Premium

Everything the Community Edition has and two more features. It is a separate build with closed source.

- **A way past certificate pinning**, also known as SSL pinning. It needs root and is in beta: it does not get past every kind of pinning yet. We keep improving it.
- **A list of API routes.** Premium reads the APK of an app, lists the routes written in its code and shows which of them the app has not called yet. Admin and debug routes, test servers, old API versions and addresses without encryption are marked. It works without root: open **Hosts** and tap **From code**.

More about both is in the [manual](https://flesh91.github.io/httpsapsan/manual/premium/).

**How to get it.** [Support the developer](https://donatello.to/flesh91) with $20 or more, and you get the APK. Put the email to send it to in the message of the donation. Others may see that message, so if you would rather keep the email private, write in Telegram: [@username3r42](https://t.me/username3r42).

News, questions and help are in the Telegram group: [t.me/httpSapsan](https://t.me/httpSapsan).

## Support the project

HttpSapsan is made by one person in their free time. If it saves you time, you can chip in for new features and test phones.

<p align="center"><a href="https://donatello.to/flesh91"><img src="screenshots/button-support.png" height="52" alt="Support the developer"></a></p>

---

Use HttpSapsan only with devices, apps and services you own or are allowed to test. The apps and data in the pictures are made up.

## Licence

Copyright (c) 2026 flesh91. HttpSapsan is free software under the [GNU General Public License, version 3](LICENSE), and comes with no warranty. The name HttpSapsan and the falcon logo are not part of that: give your changed version a name and a logo of its own.

[Contributing](CONTRIBUTING.md) · [Third-party software](THIRD_PARTY_NOTICES.md)
