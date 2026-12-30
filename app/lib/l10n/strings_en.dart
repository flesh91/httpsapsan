// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class StringsEn extends Strings {
  StringsEn([String locale = 'en']) : super(locale);

  @override
  String get searchHint => 'Host, path, status, app';

  @override
  String get clear => 'Clear';

  @override
  String get certificate => 'Certificate';

  @override
  String get appsToCapture => 'Apps to capture';

  @override
  String get settings => 'Settings';

  @override
  String get exportHar => 'Export all as HAR';

  @override
  String get certMissing =>
      'The HttpSapsan certificate is not installed, so HTTPS stays encrypted.';

  @override
  String get address => 'Address';

  @override
  String get copyAddress => 'Copy address';

  @override
  String get deleteRequest => 'Delete request';

  @override
  String get analyticsFilters => 'Analytics filters';

  @override
  String get exitAgain => 'Go back again to exit';

  @override
  String get addAppsShort => 'Add apps';

  @override
  String get waitingTitle => 'Waiting for traffic';

  @override
  String get waitingText =>
      'Open one of the picked apps, or refresh a page in it.';

  @override
  String get emptyOverviewTitle => 'Session overview';

  @override
  String get emptyOverviewText =>
      'The capture\'s state and the counters of requests, hosts and traffic will be here.';

  @override
  String get emptyTrafficTitle => 'Requests';

  @override
  String get emptyTrafficText =>
      'Every request of the picked apps will be here: method, path, status and timing.';

  @override
  String get emptyHostsTitle => 'Hosts';

  @override
  String get emptyHostsText =>
      'The servers the apps talk to will be here, with their endpoints, methods and statuses.';

  @override
  String get emptyAnalyticsTitle => 'Analytics';

  @override
  String get emptyAnalyticsText =>
      'Requests over time, top endpoints, statuses and latency will be here.';

  @override
  String get close => 'Close';

  @override
  String get certUserOnlyShort => 'Not every app is decrypted';

  @override
  String get certUserOnly =>
      'Certificate in the user store: browsers and apps that allow it are decrypted, other apps show metadata only.';

  @override
  String get setUp => 'Set up';

  @override
  String get retry => 'Retry';

  @override
  String get waiting => 'Waiting for traffic…';

  @override
  String get start => 'Start';

  @override
  String get stop => 'Stop';

  @override
  String savedTo(String p) {
    return 'Saved to $p';
  }

  @override
  String get wholePhone => 'Whole phone';

  @override
  String get wholePhoneTitle => 'All phone traffic';

  @override
  String get wholePhoneNote =>
      'Metadata only for apps that do not trust the certificate.';

  @override
  String get wholePhoneConfirmTitle => 'Capture the whole phone?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'The picked apps ($n) leave the list.';
  }

  @override
  String get pickScopeHint =>
      'To start, pick the apps to capture or the whole phone.';

  @override
  String get noScope => 'Nothing selected';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n apps selected',
      one: '$n app selected',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Choose';

  @override
  String get addApps => 'Add apps';

  @override
  String get addAppsHint =>
      'Pick the apps whose traffic you want to see, or the whole phone.';

  @override
  String get selectedApps => 'Apps to capture';

  @override
  String get addApp => 'Add an app';

  @override
  String appRemoved(String app) {
    return '$app removed from the list';
  }

  @override
  String get lastAppTitle => 'Stop capture?';

  @override
  String get lastAppText =>
      'With nothing picked there is nothing to capture, so capture stops.';

  @override
  String get stopCapture => 'Stop capture';

  @override
  String get undo => 'Undo';

  @override
  String hostRemoved(String host) {
    return '$host removed with its requests';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$app removed from the list with $n requests',
      one: '$app removed from the list with $n request',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Host filters';

  @override
  String get hostsFilterApps => 'Apps';

  @override
  String get hostsFilterStatusHint => 'Hosts with at least one such request';

  @override
  String get deleteShownHosts => 'Delete the hosts shown';

  @override
  String get deleteShownHostsTitle => 'Delete the hosts shown?';

  @override
  String get deleteShownFlows => 'Delete the requests shown';

  @override
  String get deleteShownFlowsTitle => 'Delete the requests shown?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requests will be deleted.',
      one: '$n request will be deleted.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Clear everything?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return '$hosts and $requests will be deleted.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'Pinned requests stay: $pinned.';
  }

  @override
  String get swipeToRemove => 'Swipe an app aside to remove it';

  @override
  String get vpnDenied => 'VPN permission was not granted';

  @override
  String get vpnFailed => 'Could not create the VPN interface';

  @override
  String get vpnNoApps =>
      'None of the chosen apps is on this phone any more. Choose apps again.';

  @override
  String get navOverview => 'Overview';

  @override
  String get navTraffic => 'Traffic';

  @override
  String get notCapturingTitle => 'Not capturing';

  @override
  String get capturingTitle => 'Capturing';

  @override
  String get certStateMissing =>
      'Certificate not installed: HTTPS stays encrypted';

  @override
  String get change => 'Change';

  @override
  String get capturedRequests => 'Captured requests';

  @override
  String perMinute(int n) {
    return '+$n req/min';
  }

  @override
  String get uniqueHosts => 'Unique hosts';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted decrypted · $metadata metadata only';
  }

  @override
  String get uploaded => 'Uploaded';

  @override
  String get uploadedText => 'From apps to servers';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get downloadedText => 'From servers to apps';

  @override
  String viewAll(String n) {
    return 'View all ($n)';
  }

  @override
  String get selectApps => 'Select apps';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Metadata only: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff => 'Decryption is off in Settings.';

  @override
  String get metadataOnlyNoteMissing => 'The certificate is not installed.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Their apps do not trust a user certificate, or the hosts are on the bypass list.';

  @override
  String get metadataOnlyNoteNone =>
      'Their apps most likely pin certificates, or the hosts are on the bypass list.';

  @override
  String get show => 'Show';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requests',
      one: '$n request',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Filters';

  @override
  String get apply => 'Apply';

  @override
  String get lawfulUse =>
      'Use HttpSapsan only with apps and services that are yours or that you are allowed to test.';

  @override
  String get supportDev => 'Support the development';

  @override
  String get supportDevText => 'Donate for new features and fixes';

  @override
  String get updateAsk => 'Check for new versions?';

  @override
  String get updateAskText =>
      'Once an hour HttpSapsan will ask GitHub for the latest version. What you capture stays on the phone.';

  @override
  String get updateAskYes => 'Check';

  @override
  String get updateAskNo => 'No, thanks';

  @override
  String updateOut(String version) {
    return 'Version $version is out';
  }

  @override
  String get updatesSetting => 'Check automatically';

  @override
  String get updatesSettingText => 'Once an hour, on GitHub.';

  @override
  String versionTitle(String version) {
    return 'Version $version';
  }

  @override
  String get versionCheck => 'Check for updates';

  @override
  String get versionChecking => 'Checking for updates…';

  @override
  String get versionLatest => 'You have the latest version';

  @override
  String get versionCheckedNow => 'Checked just now';

  @override
  String get versionNoAnswer => 'GitHub did not answer. Try again later';

  @override
  String get updates => 'Updates';

  @override
  String versionIsLatest(String version) {
    return 'Version $version, the latest';
  }

  @override
  String versionChecked(String when) {
    return 'Checked: $when';
  }

  @override
  String versionMine(String version) {
    return 'You have $version';
  }

  @override
  String get updateNow => 'Update';

  @override
  String get updateDownload => 'Download';

  @override
  String get updateInBrowser =>
      'The APK downloads in your browser. Open the file to install the new version. Your data stays.';

  @override
  String get whatsNew => 'What\'s new';

  @override
  String get updateStops => 'Updating stops the capture';

  @override
  String get noLinkApp => 'No app can open this link';

  @override
  String get licences => 'Third-party licences';

  @override
  String get licencesText =>
      'Components of the core, Flutter and Dart packages';

  @override
  String get resetFilters => 'Reset';

  @override
  String get fStatus => 'Status';

  @override
  String get fMethod => 'Method';

  @override
  String get fType => 'Content';

  @override
  String get fErrors => 'Errors';

  @override
  String get fOther => 'Other';

  @override
  String get fImages => 'Images';

  @override
  String get fText => 'Text';

  @override
  String get onlyPinned => 'Only pinned';

  @override
  String get hideTunnels => 'Hide undecrypted';

  @override
  String get pinned => 'Pinned';

  @override
  String get pin => 'Pin';

  @override
  String get unpin => 'Unpin';

  @override
  String get replay => 'Repeat';

  @override
  String get editAndSend => 'Edit and send';

  @override
  String get replayTimes => 'Repeat several times';

  @override
  String get replayCountTitle => 'How many times to repeat';

  @override
  String get replayCustom => 'Custom';

  @override
  String get replayCustomTitle => 'Number of repeats';

  @override
  String replayProgress(int done, int total) {
    return 'Repeating… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Repeated $ok/$total';
  }

  @override
  String get onlyThisApp => 'Only this app';

  @override
  String get onlyThisHost => 'Only this host';

  @override
  String get delete => 'Delete';

  @override
  String get replayTag => 'repeat';

  @override
  String get sending => 'Sending…';

  @override
  String shown(int a, int b) {
    return '$a of $b';
  }

  @override
  String get scope => 'Selected hosts';

  @override
  String get scopeOnly => 'Capture only selected hosts';

  @override
  String scopeOnlyChip(int n) {
    return 'Selected hosts only: $n';
  }

  @override
  String get scopeOnlyText =>
      'Other hosts pass straight through: not decrypted and not listed.';

  @override
  String get onlyScopeView => 'Show only selected hosts';

  @override
  String get addToScope => 'Add to selected hosts';

  @override
  String addedToScope(String h) {
    return '$h added to selected hosts';
  }

  @override
  String get hosts => 'Hosts';

  @override
  String get searchHosts => 'Search hosts';

  @override
  String get scopeEmpty =>
      'Nothing selected: all hosts are shown and captured.';

  @override
  String get hostsHint => 'Tick the hosts you work with.';

  @override
  String get pipOffTitle => 'Floating window is switched off';

  @override
  String get pipOffText =>
      'Picture-in-picture is turned off for HttpSapsan in Android settings, so the app cannot shrink into a floating window during capture.';

  @override
  String get notNow => 'Not now';

  @override
  String get openSettings => 'Open settings';

  @override
  String get noHostsYet =>
      'No hosts captured yet: start capture and open the app.';

  @override
  String get composer => 'Request';

  @override
  String get send => 'Send';

  @override
  String get params => 'Params';

  @override
  String get addRow => 'Add';

  @override
  String get name => 'Name';

  @override
  String get value => 'Value';

  @override
  String get formatJson => 'Format JSON';

  @override
  String get http1Only => 'HTTP/1.1 only';

  @override
  String get bodyHint => 'Request body';

  @override
  String get queryParams => 'Query parameters';

  @override
  String get cookies => 'Cookies';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Tree';

  @override
  String get timing => 'Timing';

  @override
  String get connection => 'Connection';

  @override
  String get overview => 'Overview';

  @override
  String get request => 'Request';

  @override
  String get response => 'Response';

  @override
  String messages(int n) {
    return 'Messages ($n)';
  }

  @override
  String get copyUrl => 'Copy URL';

  @override
  String get copyCurl => 'Copy as cURL';

  @override
  String get saveHar => 'Save as HAR';

  @override
  String get curlBodyFile =>
      'cURL copied. Save the binary body separately as body.bin';

  @override
  String copied(String what) {
    return '$what copied';
  }

  @override
  String get protocol => 'Protocol';

  @override
  String get status => 'Status';

  @override
  String get state => 'State';

  @override
  String get error => 'Error';

  @override
  String get started => 'Started';

  @override
  String get duration => 'Duration';

  @override
  String get sent => 'Sent';

  @override
  String get received => 'Received';

  @override
  String get contentType => 'Content type';

  @override
  String get app => 'App';

  @override
  String get client => 'Client';

  @override
  String get server => 'Server';

  @override
  String get live => 'live';

  @override
  String get noTls => 'no TLS';

  @override
  String bytes(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size bytes',
      one: '$size byte',
    );
    return '$_temp0';
  }

  @override
  String chars(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size characters',
      one: '$size character',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Show the value';

  @override
  String get hideValue => 'Hide the value';

  @override
  String get copyValue => 'Copy the value';

  @override
  String get base64Text => 'Text';

  @override
  String get base64Invalid => 'Not valid base64';

  @override
  String get base64Binary => 'Binary data, shown as hex';

  @override
  String get base64Open => 'Decode base64';

  @override
  String get base64Pad => 'Padding “=”';

  @override
  String get base64InBody => 'Base64 in the body';

  @override
  String get base64ShowInTree => 'Show in tree';

  @override
  String valueCopied(String name) {
    return '$name value copied';
  }

  @override
  String get showMore => 'Show more';

  @override
  String get showLess => 'Show less';

  @override
  String headers(int n) {
    return 'Headers ($n)';
  }

  @override
  String get body => 'Body';

  @override
  String get noBody => 'No body';

  @override
  String get waitingBody => 'Waiting for the body…';

  @override
  String get pretty => 'Pretty';

  @override
  String get text => 'Text';

  @override
  String get allShort => 'ALL';

  @override
  String get analytics => 'Analytics';

  @override
  String get desktopTitle => 'Desktop mode';

  @override
  String get desktopMode => 'Desktop mode';

  @override
  String get desktopModeText =>
      'The requests are also shown in a browser on your computer, in a large interface.';

  @override
  String get desktopWifi => 'Over Wi-Fi';

  @override
  String get desktopWifiText =>
      'Off: over USB only (adb). On: over Wi-Fi only, from a computer on the same network, with the code.';

  @override
  String get desktopAutoOff => 'Turn off if nobody uses it for an hour';

  @override
  String get desktopAutoOffText =>
      'A page counts while its browser tab is in view; a hidden tab or a minimized window does not.';

  @override
  String get desktopWaiting => 'Starting…';

  @override
  String get desktopWaitingWifi =>
      'Waiting for Wi-Fi: the server starts listening as soon as the phone joins a Wi-Fi network.';

  @override
  String get desktopOffIdle => 'Turned off: nobody used it for an hour.';

  @override
  String desktopFailed(String e) {
    return 'The server did not start: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Cannot open the port on the Wi-Fi address, trying again by itself: $e';
  }

  @override
  String get desktopNoNotification =>
      'Notifications are off for HttpSapsan: nothing outside the app shows that the server runs, and the notification cannot turn it off. Turn them on, or turn the desktop mode off when you are done.';

  @override
  String get desktopCode => 'Login code';

  @override
  String desktopRunning(String address, int sessions) {
    return 'Running on $address · browsers signed in: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Wrong codes entered: $n. If that was not you, turn \"Over Wi-Fi\" off here.';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Wrong codes entered: $n. If that was not you, turn the desktop mode off: an app on this phone or someone with adb access to it is trying codes.';
  }

  @override
  String get desktopUsbTitle => 'Over USB';

  @override
  String get desktopUsbStep1 => '1. Connect the phone with USB debugging on.';

  @override
  String get desktopUsbStep2 => '2. On the computer, run:';

  @override
  String get desktopUsbStep3 => '3. Open in the browser and enter the code:';

  @override
  String get desktopWifiTitle => 'Over Wi-Fi';

  @override
  String get desktopWifiStep =>
      'Open on a computer in the same network and enter the code:';

  @override
  String get desktopWifiNote =>
      'The connection is encrypted. The browser will warn once that it does not know the phone\'s certificate: go on to the page.';

  @override
  String get desktopFingerprint =>
      'To make sure nobody is in between, compare the certificate\'s SHA-256 fingerprint in the browser with this one:';

  @override
  String get desktopSecurity =>
      'Anyone with the code sees the captured traffic, passwords and tokens included. Five wrong codes change the code and lock logins for a while. The server runs while the switch is on, with or without capture, and a notification shows it.';

  @override
  String desktopBar(String code, int port) {
    return 'Desktop · code $code · port $port';
  }

  @override
  String get desktopBarWaiting => 'Desktop · waiting for Wi-Fi';

  @override
  String get minutes15 => '15 min';

  @override
  String get hour1 => '1 h';

  @override
  String get allTime => 'All';

  @override
  String get noDataInWindow => 'No requests in this period.';

  @override
  String get requestsOverTime => 'Requests over time';

  @override
  String peakAvg(int peak, String avg) {
    return 'Peak: $peak req/min · Avg: $avg req/min';
  }

  @override
  String get statusDistribution => 'HTTP status distribution';

  @override
  String get status2xx => '2xx Success';

  @override
  String get status3xx => '3xx Redirect / cache';

  @override
  String get status4xx => '4xx Client error';

  @override
  String get status5xx => '5xx Server error';

  @override
  String get statusErrors => 'Connection errors';

  @override
  String get latencyP50 => 'p50 latency';

  @override
  String get latencyP95 => 'p95 latency';

  @override
  String get latencyMax => 'Max';

  @override
  String get topEndpoints => 'Top endpoints';

  @override
  String inListN(int n) {
    return 'In the list: $n';
  }

  @override
  String userAppsN(int n) {
    return 'User ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'System ($n)';
  }

  @override
  String get systemBadge => 'System';

  @override
  String get addedBadge => 'Added';

  @override
  String get chosenBadge => 'Chosen';

  @override
  String get searchInBody => 'Search in the body…';

  @override
  String get noMatches => 'No matches';

  @override
  String get prevMatch => 'Previous match';

  @override
  String get nextMatch => 'Next match';

  @override
  String get clearSearch => 'Clear the search';

  @override
  String get wrapLines => 'Wrap long lines';

  @override
  String get highlightOffLarge =>
      'The formatted body is too large: shown without highlighting';

  @override
  String get highlightAll => 'Highlight all';

  @override
  String endpointsN(int n) {
    return 'Endpoints ($n)';
  }

  @override
  String hostsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hosts',
      one: '$n host',
    );
    return '$_temp0';
  }

  @override
  String get searchHostsHint => 'Search a domain or endpoint…';

  @override
  String allHostsN(int n) {
    return 'All ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Decrypted ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Metadata ($n)';
  }

  @override
  String get tunnelledBadge => 'Metadata only';

  @override
  String get trustYes => 'Content visible';

  @override
  String get trustYesText =>
      'This app accepts a certificate you install. With the HttpSapsan certificate installed, its requests are decrypted. Hosts it pins stay metadata only.';

  @override
  String get trustPart => 'Content visible for some hosts';

  @override
  String trustPartText(String hosts) {
    return 'This app accepts a certificate you install only for these hosts:\n$hosts\n\nThe others show metadata only.';
  }

  @override
  String get trustNoText =>
      'This app accepts only the certificates of the system, as most apps do since Android 7. You see its hosts, sizes and timing, but not the content. If it is your own app, allow user certificates in its debug build.';

  @override
  String get trustMaybe => 'Only trying will tell';

  @override
  String get trustMaybeText =>
      'This app checks certificates in its own way. HttpSapsan tries to decrypt it; a host that refuses goes through as metadata only.';

  @override
  String get hostRejectedNone =>
      'The app rejected the certificate: it most likely pins its own.';

  @override
  String get hostRejectedLogs =>
      'The app rejected the certificate: Android 17 checks it more strictly. Install the certificate again.';

  @override
  String get hostRejectedMissing =>
      'The certificate is not installed, so the content is not decrypted.';

  @override
  String get hostRejectedUserOnly =>
      'The app does not trust a user certificate.';

  @override
  String get hostTunnelText => 'Metadata only: the content is not decrypted.';

  @override
  String get endpointsShort => 'Endpoints';

  @override
  String get hideShort => 'Hide';

  @override
  String reqShort(int n) {
    return '$n req';
  }

  @override
  String get decoded => 'decoded';

  @override
  String get truncated => 'truncated';

  @override
  String get copy => 'Copy';

  @override
  String get cannotRenderImage => 'Cannot render the image';

  @override
  String get noMessages => 'No messages yet';

  @override
  String get notDecryptedTitle => 'Not decrypted';

  @override
  String get protocolTlsTunnel => 'TLS tunnel';

  @override
  String get protocolTlsNotHttp => 'TLS (not HTTP)';

  @override
  String get noHttpTitleNotHttp => 'Not HTTP';

  @override
  String get noHttpTitleDecrypted => 'Decrypted, not HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'This TLS connection went through without decryption, so its headers and body are not visible, only metadata. The certificate is in the system store, so the app most likely pins certificates, or the host is on the bypass list.';

  @override
  String get notDecryptedTunnelMissing =>
      'This TLS connection went through without decryption, so its headers and body are not visible, only metadata. The HttpSapsan certificate is not installed on this phone, so apps do not trust it; the host may also be on the bypass list.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'This TLS connection went through without decryption, so its headers and body are not visible, only metadata. Usually the app does not trust a user certificate; it may also pin certificates, or the host is on the bypass list.';

  @override
  String get notDecryptedTlsNotHttp =>
      'The connection was decrypted, but it does not carry HTTP (for example push notifications or MQTT), so there are no headers to show. If nothing was sent either way, the app closed it right after the handshake: some apps check the server\'s certificate themselves and leave.';

  @override
  String get notDecryptedTcp =>
      'This is a plain TCP connection, not HTTP: only its size is recorded.';

  @override
  String flowErrorCertMissing(String r) {
    return 'The app rejected the HttpSapsan certificate$r: it is not installed on this phone, so no app trusts it. Install it on the Certificate screen. The host now goes through without decryption, metadata only.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'The app rejected the HttpSapsan certificate$r although it is in the system store: it most likely pins certificates. The host now goes through without decryption, metadata only.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'The app rejected the HttpSapsan certificate$r: since Android 17 the system store alone is not enough. Install the certificate again, and HttpSapsan adds what is missing. For now the host goes through without decryption, metadata only.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'The app does not trust the HttpSapsan certificate in the user store$r. Since Android 7 most apps trust only system certificates unless they allow user ones; some also pin. The host now goes through without decryption, metadata only.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'The app closed the connection during the TLS handshake$r without refusing the certificate. Browsers often cancel requests like this; if the app keeps doing it on this host, the host will go through without decryption.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Cannot reach the server:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Upstream:$rest';
  }

  @override
  String get flowErrorTimeout => 'Connect timeout';

  @override
  String storeName(String n) {
    return 'System store name: $n';
  }

  @override
  String get userStore => 'User store';

  @override
  String get systemStore => 'System store';

  @override
  String get trustedYes => 'trusted';

  @override
  String get trustedNo => 'no';

  @override
  String get certIntro =>
      'The certificate was generated on this phone; its key never leaves it. Apps decrypt through HttpSapsan only when they trust this certificate.';

  @override
  String get withRoot => 'With root (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Waiting for your root manager…';

  @override
  String get rootGranted =>
      'Root access granted. The certificate goes to the system store (all apps) and the user store (Chrome).';

  @override
  String get rootPresent =>
      'su is on this phone, but HttpSapsan has no root access yet. Press the button and allow HttpSapsan in your root manager.';

  @override
  String get rootDenied =>
      'Root access was not given: refused, no answer in time, or su does not work on this device (as on emulators). Allow HttpSapsan in your root manager and try again.';

  @override
  String get rootMissing =>
      'Root was not found. KernelSU and APatch hide su from apps they do not allow: first allow HttpSapsan in the root manager. With Magisk, take HttpSapsan off the DenyList. Then press the button.';

  @override
  String get rootStillMissing =>
      'No root manager answered: su is not visible to HttpSapsan. In KernelSU or APatch allow HttpSapsan in the root manager, in Magisk take it off the DenyList, then try again.';

  @override
  String get checkRootAgain => 'Check again';

  @override
  String get rootLost =>
      'Root access no longer works: su is gone or refuses HttpSapsan.';

  @override
  String get askRoot => 'Allow root access';

  @override
  String get askRootAgain => 'Try again';

  @override
  String get iHaveRoot => 'I have root';

  @override
  String get rootNotGranted => 'Root access was not granted.';

  @override
  String get rootAccess => 'Root access';

  @override
  String get rootStateGrantedCa =>
      'Granted: the certificate can go into the system store';

  @override
  String get rootStatePresentCa =>
      'Not asked yet: needed to install the certificate into the system store';

  @override
  String get rootStateDenied =>
      'Not given: allow HttpSapsan in your root manager';

  @override
  String get rootStateMissing =>
      'Not found. KernelSU, APatch: allow HttpSapsan in the root manager first; Magisk: take it off the DenyList';

  @override
  String get systemInstallTitle => 'System store';

  @override
  String get reinstall => 'Install again';

  @override
  String get saveModuleShort => 'Magisk module';

  @override
  String get installNow => 'Install now';

  @override
  String get installNowHint =>
      'Takes effect at once, including apps that are already running. The system copy lasts until reboot, the user copy stays.';

  @override
  String get installedUntilReboot => 'Installed';

  @override
  String get removeCaQuestion => 'Remove the certificate?';

  @override
  String get removeCaText =>
      'It is removed from the system and user stores. HTTPS of every app stops being decrypted until you install it again.';

  @override
  String get removeShort => 'Remove';

  @override
  String get removedCa => 'Certificate removed';

  @override
  String moduleSaved(String p) {
    return 'Module saved to $p. Install it in the Magisk, KernelSU or APatch app and reboot.';
  }

  @override
  String get withoutRoot => 'Without root';

  @override
  String get withoutRootText =>
      'Android 7 and later only lets apps trust user certificates when they opt in (debuggable builds, apps that allow it, Chrome). Other apps show metadata only: hosts, sizes and timing, without the content.';

  @override
  String get userInstallSteps =>
      'In Settings: Security (and privacy) › More security settings › Encryption & credentials › Install a certificate › CA certificate › Install anyway, then pick the file from Download/HttpSapsan. Search Settings for \"CA certificate\" if the path differs.';

  @override
  String get stillRefuse => 'Apps that still refuse';

  @override
  String get stillRefuseText =>
      'Apps that pin certificates reject even a system CA. HttpSapsan notices this, tunnels the host without decryption so the app keeps working, and lists it in Settings › Hosts without decryption.';

  @override
  String get newCert => 'Make a new certificate';

  @override
  String get newCertQuestion => 'Make a new certificate?';

  @override
  String get newCertText =>
      'The current one stops working. Remove it in the Android settings yourself, then install the new one.';

  @override
  String get newCertRootText =>
      'The current one stops working and is taken out of the certificate stores. Then install the new one.';

  @override
  String get cancel => 'Cancel';

  @override
  String get leaveEditTitle => 'Discard the changes?';

  @override
  String get leaveEditText => 'What you changed here is not saved.';

  @override
  String get leaveEditStay => 'Keep editing';

  @override
  String get leaveEditLeave => 'Discard';

  @override
  String get makeNew => 'Make new';

  @override
  String get newCertDone => 'New certificate created';

  @override
  String get searchApps => 'Search apps';

  @override
  String get debuggable => 'debuggable';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'As on the phone';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeWarm => 'Dark, warm';

  @override
  String get themeDracula => 'Dracula';

  @override
  String get blur => 'Blur';

  @override
  String get blurText =>
      'What scrolls under the bars goes out of focus. Turn it off if scrolling stutters';

  @override
  String get floating => 'Floating window';

  @override
  String get holdNotify => 'Decide in notifications';

  @override
  String get holdNotifyText =>
      'A held request pops up over any app with Let through, Drop and Edit, instead of in the floating window.';

  @override
  String get holdNotifyBlocked =>
      'Notifications cannot pop up now: they are off for HttpSapsan, or Do Not Disturb is on.';

  @override
  String get holdNotifyBlockedFloating =>
      'Until then the floating window is used.';

  @override
  String get floatingText =>
      'When you leave during capture, HttpSapsan stays in a small window with the live list of requests.';

  @override
  String get shrink => 'Shrink to a floating window';

  @override
  String get deleted => 'Deleted';

  @override
  String get decryptHttps => 'Decrypt HTTPS';

  @override
  String get decryptHttpsText =>
      'Off: every TLS connection is only listed, not opened';

  @override
  String get autoBypass => 'Bypass hosts that reject the certificate';

  @override
  String get autoBypassText =>
      'The app keeps working; the host shows metadata only';

  @override
  String get blockQuic => 'Block QUIC (HTTP/3)';

  @override
  String get blockQuicText =>
      'Apps fall back to HTTP/2 over TCP, which can be decrypted';

  @override
  String get privateDnsNote =>
      'Private DNS is on: some hosts may stay encrypted';

  @override
  String get timeSend => 'Sending';

  @override
  String get timeWait => 'Waiting for the server';

  @override
  String get timeReceive => 'Receiving';

  @override
  String get connReused => 'The connection was already open';

  @override
  String get keepHistory => 'Keep requests';

  @override
  String get keepHistoryText => 'For up to 7 days, only on this phone';

  @override
  String get insecure => 'Accept any server certificate';

  @override
  String get insecureText =>
      'For servers with a self-signed certificate. Hides a real MITM.';

  @override
  String bodyLimit(int mb) {
    return 'Body kept per request: $mb MB';
  }

  @override
  String get undecryptedHosts => 'Hosts without decryption';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'Listed: $n · Automatic: $auto';
  }

  @override
  String get advancedSettings => 'Advanced';

  @override
  String get insecureOn => 'Any server certificate is accepted';

  @override
  String get neverDecrypt => 'Never decrypt these hosts';

  @override
  String get bypassHelper => 'One per line, * matches anything';

  @override
  String autoBypassed(int n) {
    return 'Auto-bypassed hosts ($n)';
  }

  @override
  String get autoBypassedText =>
      'Apps rejected the certificate for these. The list stays until the certificate is installed or changed; reset to try again now.';

  @override
  String get resetAll => 'Reset all';

  @override
  String get done => 'Done';

  @override
  String get unitB => 'B';

  @override
  String get unitKB => 'KB';

  @override
  String get unitMB => 'MB';

  @override
  String get unitMs => 'ms';

  @override
  String get unitS => 's';

  @override
  String get saveAsFile => 'Save as file';

  @override
  String get bodyParts => 'Parts';

  @override
  String binaryBody(String size) {
    return 'Binary body, $size';
  }

  @override
  String get binaryBodySent =>
      'Sent as is, byte for byte. Clear it to type a text body instead.';

  @override
  String savedTruncated(String p, String size) {
    return 'Saved to $p. The body was cut at the size limit: only the first $size are saved.';
  }

  @override
  String get savePart => 'Save';

  @override
  String get bodyModeRaw => 'Raw';

  @override
  String get bodyModeMultipart => 'Form (multipart)';

  @override
  String get pickFile => 'Choose file';

  @override
  String get replaceFile => 'Replace file';

  @override
  String get removeFile => 'Remove file';

  @override
  String fileTooLarge(String size) {
    return 'The file is larger than $size: it cannot be used as a body.';
  }

  @override
  String get fileReadFailed => 'The file could not be read.';

  @override
  String get formTextField => 'Text field';

  @override
  String get formFileField => 'File field';

  @override
  String get formNoFile => 'No file chosen';

  @override
  String get formUnnamedFile => 'Unnamed file';

  @override
  String get formEmpty => 'No fields yet. Add a text field or a file field.';

  @override
  String get formRemoveField => 'Remove field';

  @override
  String get interceptTitle => 'Intercept';

  @override
  String get interceptRulesMenu => 'Intercept rules';

  @override
  String get interceptToggle => 'Intercept';

  @override
  String get interceptOffText =>
      'Hold requests that match the rules until you decide here or in the desktop web page';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'On: $n rules hold requests',
      one: 'On: $n rule holds requests',
      zero: 'On, but no rule holds anything',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Holds from the first request after Start. Stop turns it off.';

  @override
  String get interceptShieldTooltip => 'Intercept is on';

  @override
  String get interceptNoDecider =>
      'Intercept is on, but the floating window and desktop mode are off. Once you leave HttpSapsan nobody can decide, so requests go through without being held.';

  @override
  String get interceptOpenDesktop => 'Desktop mode';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requests held',
      one: '$n request held',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Tap a request to decide on it, or let them all through unchanged.';

  @override
  String get interceptReleaseAll => 'Let all through';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requests let through',
      one: '$n request let through',
      zero: 'Nothing was held',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'Held requests appear at the top of Traffic. Let them through, edit or drop them here, in the floating window or in the web page on your computer (desktop mode). Requests are held only while one of these is open.';

  @override
  String get interceptQuicNote =>
      'While intercept is on, QUIC (HTTP/3) is blocked, so apps switch to HTTP/2 or HTTP/1.1, which can be held.';

  @override
  String get interceptRules => 'Rules';

  @override
  String get interceptNoRules =>
      'No rules yet. Without a rule that intercepts, nothing is held.';

  @override
  String get interceptAddRule => 'Add rule';

  @override
  String get interceptTimer => 'Time to decide';

  @override
  String interceptSeconds(int n) {
    return '$n s';
  }

  @override
  String get interceptTimerText =>
      'Apps usually wait 10 to 30 seconds for a response.';

  @override
  String get interceptAutoAction => 'When the time runs out';

  @override
  String get interceptAutoForward => 'Let it through unchanged';

  @override
  String get interceptAutoSynthetic => 'Drop with 502 Bad Gateway';

  @override
  String get interceptAutoSyntheticText =>
      'The app gets an error from HttpSapsan, the server gets nothing';

  @override
  String get interceptAutoAbort => 'Close the connection';

  @override
  String get interceptAutoAbortText =>
      'The app sees a broken connection and may send the request again';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'At most $held requests are held at once, $perAppHost per app and host, with bodies up to $mb MB. The rest goes through without waiting.';
  }

  @override
  String get interceptNewRule => 'New rule';

  @override
  String get interceptEditRule => 'Rule';

  @override
  String get interceptActionHold => 'Intercept';

  @override
  String get interceptActionSkip => 'Don\'t intercept';

  @override
  String get interceptActionHoldText =>
      'Matching requests wait for your decision.';

  @override
  String get interceptActionSkipText =>
      'Matching requests are never held, whatever other rules say.';

  @override
  String get interceptApp => 'App';

  @override
  String get interceptAnyApp => 'Any app';

  @override
  String get interceptAppPackageHint => 'Package, e.g. com.example.app';

  @override
  String get interceptAddPackage => 'Add package';

  @override
  String get interceptHost => 'Host';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Several separated by commas. Empty: any host. *.example.com covers subdomains, but not example.com itself.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'Not a host: $hosts. Enter a name like api.example.com, without https:// or a path; a port after a colon.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'Not a host: $hosts. Enter a name like api.example.com, without https:// or a path.';
  }

  @override
  String get interceptAnyHost => 'any host';

  @override
  String get interceptPath => 'Path';

  @override
  String get interceptPathPrefix => 'Starts with';

  @override
  String get interceptPathGlob => 'Mask with *';

  @override
  String get interceptPathHelp =>
      'Empty: any path. The start is compared together with the query string.';

  @override
  String get interceptPathPrefixStar =>
      '\"Starts with\" compares the text as it is, * included. For a mask choose \"Mask with *\".';

  @override
  String get interceptMethods => 'Methods';

  @override
  String get interceptAnyMethod => 'None picked: any method.';

  @override
  String get interceptHttpsOnly => 'HTTPS only';

  @override
  String get interceptHttpsOnlyText =>
      'Plain HTTP requests are not held by this rule';

  @override
  String get interceptSave => 'Save';

  @override
  String get interceptDeleteRule => 'Delete rule';

  @override
  String get interceptRuleDeleted => 'Rule deleted';

  @override
  String heldSection(int n) {
    return 'Held ($n)';
  }

  @override
  String get heldBadge => 'Held';

  @override
  String get heldForward => 'Let through';

  @override
  String get heldDrop => 'Drop';

  @override
  String get heldDropHint =>
      'Drop: the app gets 502 Bad Gateway, the server gets nothing';

  @override
  String get heldEdit => 'Edit';

  @override
  String get heldEditForward => 'Edit and let through';

  @override
  String get heldForwardUnchanged => 'Let through unchanged';

  @override
  String heldExtend(int n) {
    return '+$n s';
  }

  @override
  String get heldExtendHint =>
      'The app may stop waiting sooner: OkHttp usually waits 10 s';

  @override
  String get heldSkipHost => 'Don\'t hold this host';

  @override
  String get heldSkipPath => 'Don\'t hold this path';

  @override
  String get heldCopyToComposer => 'Open a copy in the editor';

  @override
  String get heldMore => 'More actions';

  @override
  String heldAutoForwardIn(int n) {
    return 'Goes through by itself in $n s';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Dropped by itself in $n s';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'The connection closes in $n s';
  }

  @override
  String get heldSendAnyway => 'Send anyway';

  @override
  String get heldSendCopy => 'Send a copy';

  @override
  String get heldGoneText =>
      'The app stopped waiting, so the request did not reach the server. HttpSapsan can send it itself; the answer appears in the list.';

  @override
  String get heldTruncatedTitle => 'The body was cut';

  @override
  String get heldTruncatedText =>
      'Only the start of the body was kept (the body size limit in Settings), and the full request left with the app. The server will get the cut body.';

  @override
  String get heldSendTruncated => 'Send it cut';

  @override
  String get heldOutcomeForwarded => 'Let through unchanged';

  @override
  String get heldOutcomeModified => 'Edited and let through';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Dropped: the app got $status';
  }

  @override
  String get heldOutcomeAborted => 'Connection closed';

  @override
  String get heldOutcomeAutoForwarded => 'Time ran out: let through unchanged';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'Time ran out: dropped, the app got $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'Time ran out: connection closed';

  @override
  String get heldOutcomeGone => 'The app no longer waits';

  @override
  String get heldOutcomeReleased => 'Let through without a decision';

  @override
  String get heldDecidedWeb => 'Decided in the web page';

  @override
  String get heldDecidedPhone => 'Decided on the phone';

  @override
  String heldInvalid(String error) {
    return 'Not accepted: $error';
  }

  @override
  String get heldErrUrlSpaces => 'the URL has spaces or control characters';

  @override
  String get heldErrOnlyPath =>
      'only the path and the query can change: the scheme, the host and the port stay';

  @override
  String heldErrHeaderValue(String name) {
    return 'the value of the header $name has a line break or a character that is not allowed';
  }

  @override
  String get heldNotHeld => 'This request is no longer held';

  @override
  String notJson(int line) {
    return 'This is not JSON: check line $line.';
  }

  @override
  String get rowNoName => 'Without a name it is neither sent nor saved.';

  @override
  String get urlWrong => 'The address of the request is wrong. Check it.';

  @override
  String requestNotSent(String error) {
    return 'The request was not sent: $error';
  }

  @override
  String get bodyNotSaved => 'The file could not be saved.';

  @override
  String interceptReleaseFailed(String error) {
    return 'The requests were not let through: $error';
  }

  @override
  String get heldEditsKept =>
      'Your changes did not go with it. They are still here: you can send them as a copy.';

  @override
  String get collVarNameFixed =>
      'Requests use this name. It can be changed in the variables of the collection.';

  @override
  String heldRuleAdded(String what) {
    return 'Rule added: $what is no longer held';
  }

  @override
  String get icClientGone =>
      'The app stopped waiting while the request was held; it was not sent';

  @override
  String get icRepeatAborted =>
      'Aborted by HttpSapsan: the same request was aborted moments ago';

  @override
  String get icStoppedBefore =>
      'Capture stopped before the request could be held; it was not sent';

  @override
  String get icAborted =>
      'Aborted by HttpSapsan intercept: the request was not sent';

  @override
  String get icStoppedHeld =>
      'Capture stopped while the request was held; it was not sent';

  @override
  String get mocksMenu => 'Mocks and rewrites';

  @override
  String get mocksTitle => 'Mocks and rewrites';

  @override
  String get mocksToggle => 'Mocks on';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n rules are on',
      one: '$n rule is on',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'On, but no rule is on';

  @override
  String get mocksOffText => 'Off: no rule changes anything';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mocks are on: $n rules',
      one: 'Mocks are on: $n rule',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Answer instead of the server, or change requests and responses by themselves, without holding them';

  @override
  String get mocksStayOnNote =>
      'Rules work by themselves and, unlike intercept, stay on across captures. Turn them off here when you are done.';

  @override
  String get mocksOrderNote =>
      'Rules apply in list order: of each kind, the first enabled rule that matches. Drag to reorder.';

  @override
  String get mocksBypassNote =>
      'Rules do not touch HttpSapsan\'s own traffic or hosts that pass through undecrypted (bypass).';

  @override
  String get mocksRules => 'Rules';

  @override
  String get mocksNoRules => 'No rules yet.';

  @override
  String get mockAddRule => 'Add rule';

  @override
  String get mockExport => 'Export rules';

  @override
  String get mockImport => 'Import rules';

  @override
  String get mockResetHits => 'Reset counters';

  @override
  String get mockImportTitle => 'Import rules';

  @override
  String mockImportText(String name) {
    return 'Add the rules from $name after the present ones, or put them in place of all rules?';
  }

  @override
  String get mockImportAppend => 'Add';

  @override
  String get mockImportReplace => 'Replace all';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n rules imported',
      one: '$n rule imported',
      zero: 'No rules imported',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n rules answer with files that are not on this phone. They are off: open each one and choose its file again.',
      one:
          '$n rule answers with a file that is not on this phone. It is off: open it and choose the file again.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson => 'Not a rules file (JSON expected).';

  @override
  String get mockGotIt => 'OK';

  @override
  String get mockActionMock => 'Mock response';

  @override
  String get mockActionMockText =>
      'HttpSapsan answers by itself; the server is not called.';

  @override
  String get mockActionRewriteResponse => 'Rewrite response';

  @override
  String get mockActionRewriteResponseText =>
      'The request goes to the server; its status, headers or body change on the way back.';

  @override
  String get mockActionRewriteRequest => 'Rewrite request';

  @override
  String get mockActionRewriteRequestText =>
      'Method, path, query, headers or body change before the request is sent.';

  @override
  String get mockNewRule => 'New rule';

  @override
  String get mockEditRule => 'Edit rule';

  @override
  String get mockDeleteRule => 'Delete rule';

  @override
  String get mockRuleDeleted => 'Rule deleted';

  @override
  String get mockDeleteTitle => 'Delete the rule?';

  @override
  String mockDeleteFileText(String name) {
    return 'Its body file $name is deleted with it. This cannot be undone.';
  }

  @override
  String mockRuleGone(int id) {
    return 'Rule #$id is no longer there';
  }

  @override
  String get mockName => 'Name';

  @override
  String get mockNameHint => 'Optional, for the list';

  @override
  String get mockMatchHeading => 'Which requests';

  @override
  String get mockQueryMatch => 'Query parameter';

  @override
  String get mockQueryMatchHelp =>
      'Optional. Empty value: any value. * matches any text.';

  @override
  String get mockQueryNameNeeded => 'Enter the parameter\'s name.';

  @override
  String get mockMatchesAll =>
      'No app, host or path set: the rule applies to every decrypted request.';

  @override
  String get mockResponseHeading => 'Response';

  @override
  String get mockRequestHeading => 'Request';

  @override
  String get mockStatus => 'Status';

  @override
  String get mockStatusKeep => 'As from the server';

  @override
  String get mockStatusHelpMock => '200 to 599. Empty: 200.';

  @override
  String get mockStatusHelpRewrite =>
      '200 to 599. Empty: the server\'s status stays.';

  @override
  String get mockStatusRange => 'A status from 200 to 599.';

  @override
  String get mockMethod => 'Method';

  @override
  String get mockKeep => 'Unchanged';

  @override
  String get mockMethodInvalid => 'Not a valid method.';

  @override
  String get mockNewPath => 'Path';

  @override
  String get mockNewPathHelp =>
      'A new path from /, without the query. Empty: unchanged.';

  @override
  String get mockNewPathInvalid =>
      'Start with /, without ?, #, spaces, quotes, braces, < > [ ] | \\ ^ ` or non-Latin characters (percent-encode them).';

  @override
  String get mockQueryOps => 'Query parameters';

  @override
  String get mockHeaders => 'Headers';

  @override
  String get mockHeaderOps => 'Header changes';

  @override
  String get mockHeadersHelp =>
      'Content-Length is set from the body. Without Content-Type it is detected from the text or the file.';

  @override
  String get mockHttpsOnlyText => 'Plain HTTP requests do not match this rule';

  @override
  String get mockResponseBodyHint => 'Response body';

  @override
  String get mockAddHeader => 'Add header';

  @override
  String get mockAddParam => 'Add parameter';

  @override
  String get mockRemoveRow => 'Remove';

  @override
  String get mockOpSet => 'Set';

  @override
  String get mockOpAdd => 'Add';

  @override
  String get mockOpRemove => 'Remove';

  @override
  String mockHeaderInvalid(String name) {
    return 'Not a header name: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return '$name is set by HttpSapsan and cannot be changed.';
  }

  @override
  String get mockValueBreak => 'The value cannot have line breaks.';

  @override
  String get mockQueryInvalid => 'No control characters in a parameter.';

  @override
  String get mockBodyNone => 'Empty';

  @override
  String get mockBodyInline => 'Text';

  @override
  String get mockBodyFile => 'File';

  @override
  String get mockBodyFindReplace => 'Find and replace';

  @override
  String get mockBodyNoneHelp => 'The response has no body.';

  @override
  String get mockBodyKeepHelp => 'The body goes as it is.';

  @override
  String mockInlineHelp(String size) {
    return '$size of 1 MB. For a larger body choose File.';
  }

  @override
  String get mockInlineTooLarge =>
      'Over 1 MB: choose File for a body this large.';

  @override
  String mockBodyBinary(String size) {
    return 'Binary body, $size';
  }

  @override
  String get mockClear => 'Clear';

  @override
  String get mockFileNone => 'No file chosen';

  @override
  String get mockPickFile => 'Choose file';

  @override
  String get mockReplaceFile => 'Choose another';

  @override
  String get mockFileHelp =>
      'Up to 100 MB. The file is copied into HttpSapsan, so the rule keeps working if the original is deleted. It is sent from disk, not held in memory.';

  @override
  String get mockFileTooLarge => 'The file is over 100 MB.';

  @override
  String get mockFilesFull =>
      'Body files take 1 GB already. Delete rules with files first.';

  @override
  String mockFileFailed(String error) {
    return 'The file could not be copied: $error';
  }

  @override
  String get mockFind => 'Find';

  @override
  String get mockReplaceWith => 'Replace with';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Ignore case';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 insert the groups found.';

  @override
  String get mockAddPair => 'Add pair';

  @override
  String get mockFindEmpty => 'Enter the text to find.';

  @override
  String mockTooManyPairs(int n) {
    return 'At most $n pairs.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Pairs apply in order to the unpacked body (gzip, br and others), up to 16 MB; the result goes uncompressed. If nothing is found, the body goes as it was.';

  @override
  String get mockDelay => 'Delay';

  @override
  String get mockNoDelay => 'None';

  @override
  String get mockDelayHelp =>
      'Holds the response back, up to 60 s: a slow network.';

  @override
  String get mockWarnSwitchOff =>
      'Mocks are off: the rule is saved but does nothing until they are turned on.';

  @override
  String get mockWarnOwnApp =>
      'HttpSapsan\'s own traffic is never changed: this rule never applies.';

  @override
  String get mockWarnNotCaptured =>
      'None of the rule\'s apps is being captured: it applies only once one of them is.';

  @override
  String mockWarnBypass(String hosts) {
    return 'In some or all apps these hosts pass through undecrypted (bypass), so the rule does not apply there: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Applied $n times',
      one: 'Applied once',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Not applied yet';

  @override
  String mockShadowed(String name) {
    return 'Has no effect: “$name” comes first for the same requests';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Has no effect: the mock “$name” answers these requests';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n headers',
      one: '$n header',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n parameters',
      one: '$n parameter',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Use the file\'s type: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n replacements',
      one: '$n replacement',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'no body';

  @override
  String mockBodyInlineSize(String size) {
    return 'body $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'file $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'delay $time';
  }

  @override
  String get mockTag => 'Mock';

  @override
  String get rewrittenTag => 'Rewritten';

  @override
  String get mockFromResponse => 'Create mock from this response';

  @override
  String get mockFromRequest => 'Create mock';

  @override
  String get mockTraceTitle => 'Mock rules';

  @override
  String mockTraceAnswered(String rule) {
    return 'Answered by rule $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Response rewritten by rule $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Request rewritten by rule $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'The server answered $status';
  }

  @override
  String get mockTraceBodyChanged => 'The body was changed.';

  @override
  String mockTraceDelay(String time) {
    return 'Held back $time';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'Rule $rule matched but was skipped: $reason';
  }

  @override
  String get mockTraceOriginalRequest => 'Request as the app sent it';

  @override
  String get mockTraceOriginalHeaders => 'Headers as the server sent them';

  @override
  String get mockSkipTooLarge => 'the body is over 16 MB';

  @override
  String get mockSkipSlow => 'the body came too slowly';

  @override
  String get mockSkipStreaming => 'a stream (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'the body cannot be unpacked';

  @override
  String get mockSkipFileMissing => 'the body file is missing';

  @override
  String get mockSkipClientBody => 'the request body could not be read';

  @override
  String get mockErrFileMissing => 'The body file is missing; choose it again.';

  @override
  String get mockErrNoFlow => 'The request is no longer in the list.';

  @override
  String get mockErrNoResponse => 'The request has no response to copy.';

  @override
  String get mockErrNotEnded => 'The response has not finished yet.';

  @override
  String get mockErrTruncated =>
      'The response body was cut at the capture limit, so it cannot be copied whole.';

  @override
  String get mockErrUndecodable => 'The response body cannot be unpacked.';

  @override
  String mockErrRegex(String detail) {
    return 'Invalid regular expression: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'At most $n rules.';
  }

  @override
  String get mockSkipBadUrl => 'the new URL could not be built';

  @override
  String get mockErrReplaceLong =>
      'A find or replace text is longer than 64 KB.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Text bodies of all rules together take more than $max MB. Save the big ones as files.';
  }

  @override
  String get welcomeTitle => 'Welcome to HttpSapsan!';

  @override
  String get welcomeAll => 'Where they connect';

  @override
  String get welcomeAllText =>
      'Pick an app and see which servers it talks to, when, and how much data it moves.';

  @override
  String get welcomeContentText =>
      'It\'s usually encrypted. To read the content you need a certificate, and we\'ll show you how to install it.';

  @override
  String get welcomeMetaText =>
      'Some apps don\'t trust a certificate like this. Their content won\'t open, but you\'ll still see their connections.';

  @override
  String get welcomeRootText => 'With root there will be far fewer of them.';

  @override
  String get welcomeVpn => 'Your data stays with you';

  @override
  String get welcomeVpnText =>
      'To see the traffic, HttpSapsan turns on a VPN right on this phone. Only the apps you pick go through it, and only after you press Start. HttpSapsan reads and records their traffic and passes it on to their servers. What you capture is not sent to the developer of HttpSapsan. The record stays on the phone and reaches a computer only if you turn on desktop mode yourself.';

  @override
  String get agree => 'Agree';

  @override
  String get caSave => 'Save the certificate';

  @override
  String get caInstall => 'Install it in Settings';

  @override
  String get caPick =>
      'At the end pick the saved file in Download/HttpSapsan. When you come back, this screen updates by itself.';

  @override
  String caOtherPath(String label) {
    return 'Not there? Search Settings for “$label”.';
  }

  @override
  String get caNeedsLock =>
      'This phone has no screen lock. Android may ask you to set one first.';

  @override
  String get caUserDone =>
      'Browsers, your debug builds and other apps that accept this certificate are decrypted. The rest show as “metadata only”.';

  @override
  String get caInstallTitle => 'Install the certificate';

  @override
  String get oldCaTitle => 'Remove the old certificate';

  @override
  String oldCaText(String name) {
    return '“$name” no longer works but stays among the user certificates. Open them and remove it.';
  }

  @override
  String get openCerts => 'Open certificates';

  @override
  String get ownApp => 'Your own app';

  @override
  String get ownAppText =>
      'Allow user certificates in its debug build, and its requests are decrypted without root. The release build stays as it is.';

  @override
  String get ownAppHave =>
      'If the app already has this file, add only the debug-overrides block to it.';

  @override
  String get ownAppPins =>
      'If the app pins certificates in code (CertificatePinner in OkHttp), turn that off in the debug build.';

  @override
  String get ownAppFlutter =>
      'Flutter: Dart does not read this file. Bundle the saved certificate with the debug build and pass it to SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'How to allow it';

  @override
  String get firefoxSteps =>
      'In Firefox, open Settings, About Firefox, tap the logo five times, then turn on “Use third party CA certificates” in Secret Settings.';

  @override
  String get newRequest => 'New request';

  @override
  String get urlNeeded => 'Enter the address of the request.';

  @override
  String get importCurl => 'Import cURL';

  @override
  String get curlImported => 'The request is filled in from cURL.';

  @override
  String curlIgnored(String options) {
    return 'Not carried over: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Choose again on the phone: $files.';
  }

  @override
  String get curlReplaces => 'What is filled in now will be replaced.';

  @override
  String get curlNotCurl => 'This is not a curl command.';

  @override
  String get curlNoUrl => 'There is no address in the command.';

  @override
  String get curlUnclosedQuote =>
      'A quote in the command is not closed: it may have been copied only in part.';

  @override
  String get curlFill => 'Fill in';

  @override
  String get collections => 'Collections';

  @override
  String get collEmptyTitle => 'No collections yet';

  @override
  String get collEmptyText =>
      'Keep requests here to send them again later, or import a Postman collection.';

  @override
  String get collNew => 'New collection';

  @override
  String get collName => 'Collection name';

  @override
  String get collImport => 'Import';

  @override
  String get collExport => 'Export for Postman';

  @override
  String get collRename => 'Rename';

  @override
  String get collCreate => 'Create';

  @override
  String collDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'The collection with its $n requests is deleted from the phone. This cannot be undone.',
      one:
          'The collection with its $n request is deleted from the phone. This cannot be undone.',
      zero: 'The empty collection is deleted from the phone. This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'The folder with its $n requests is deleted from the collection. This cannot be undone.',
      one:
          'The folder with its $n request is deleted from the collection. This cannot be undone.',
      zero: 'The empty folder is deleted from the collection. This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'The request is deleted from the collection. This cannot be undone.';

  @override
  String collImported(String name, String requests) {
    return 'Imported “$name”: $requests';
  }

  @override
  String get collNoRequests =>
      'No requests yet. Long-press a request in the traffic and choose “Save to collection”.';

  @override
  String get collSaveTo => 'Save to collection';

  @override
  String collSavedTo(String name) {
    return 'Saved to “$name”';
  }

  @override
  String collSavedNoBody(String name) {
    return 'Saved to “$name” without the body: it was not recorded whole';
  }

  @override
  String collAlreadyIn(String name) {
    return '“$name” already has this request';
  }

  @override
  String collAllIn(String name) {
    return '“$name” already has all these requests';
  }

  @override
  String collNoBodyN(int n) {
    return 'without a full body: $n';
  }

  @override
  String get collFlowGone =>
      'The request is no longer among the captured ones.';

  @override
  String get collFiles =>
      'Files are not kept in a Postman collection: choose them again before sending.';

  @override
  String get collSaved => 'Saved';

  @override
  String get collVars => 'Variables';

  @override
  String collVarsPick(String name) {
    return 'What is ticked becomes variables of “$name”. The values are already taken from the requests.';
  }

  @override
  String get collVarsOffer => 'Suggested';

  @override
  String get collVarsMore => 'Can be added';

  @override
  String collVarsSave(int n) {
    return 'Save, variables: $n';
  }

  @override
  String get collVarsNone => 'Without variables';

  @override
  String collVarInUrl(String name) {
    return '$name in the URL';
  }

  @override
  String get collVarUpdate => 'will be updated';

  @override
  String get collVarOld =>
      'The collection has another value, it will be replaced with this one.';

  @override
  String get collVarBefore => 'Before and after';

  @override
  String get collVarSkip => 'Not a variable';

  @override
  String get collVarTaken => 'This name is already taken';

  @override
  String get collVarBadName => 'A name cannot have braces in it';

  @override
  String collVarsHint(String example) {
    return 'Write $example in a request, and the value is put in when it is sent.';
  }

  @override
  String get collVarsEmpty => 'No variables yet';

  @override
  String get collVarAdd => 'Add a variable';

  @override
  String get collVarsFresh =>
      'Has a token expired? Save the host to this collection again or paste the new value here: it changes in all the requests.';

  @override
  String collVarDeleteText(int n) {
    return 'Requests that will not be sent without it: $n';
  }

  @override
  String get collVarOff => 'switched off';

  @override
  String get collVarOn => 'Switched on';

  @override
  String get collExportTitle => 'Export the values too?';

  @override
  String get collExportText =>
      'Variables may hold tokens and keys. What is written in the requests themselves goes into the file as it is.';

  @override
  String get collExportWith => 'With the values';

  @override
  String get collExportEmpty => 'Without the values';

  @override
  String collSavedVarsN(int n) {
    return 'variables: $n';
  }

  @override
  String get collErrGone => 'The collection is no longer there.';

  @override
  String get collErrItemGone => 'This item is no longer in the collection.';

  @override
  String collErrTooMany(int n) {
    return 'There can be at most $n collections. Delete one first.';
  }

  @override
  String collNoValue(String names) {
    return 'No value for: $names';
  }

  @override
  String get collErrUrl => 'The URL must start with http:// or https://';

  @override
  String get collErrNotJson => 'Not a collection file (JSON expected).';

  @override
  String get collErrFormat =>
      'Not a Postman collection of format v2.1 or v2.0.';

  @override
  String get collErrComplex => 'The collection file is broken or too complex.';

  @override
  String get collErrStorage =>
      'Could not write to the phone’s storage. Check for free space.';

  @override
  String collErrTooLarge(int mb) {
    return 'A collection can be at most $mb MB.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'A collection can have at most $n folders and requests.';
  }

  @override
  String get welcomeIntro => 'See what your apps are saying to the internet.';

  @override
  String get welcomeContent => 'What they send';

  @override
  String get welcomeMeta => 'What may stay closed';

  @override
  String get certInstall => 'Install the certificate';

  @override
  String get certWhy => 'Why you need a certificate';

  @override
  String get certWhyText =>
      'Apps encrypt almost everything they send. With this certificate HttpSapsan can show you the content, not just the addresses. It was made on your phone, and its key never leaves it.';

  @override
  String get certByRoot => 'Install with root';

  @override
  String get certByHand => 'Install by hand';

  @override
  String get certNext => 'Next';

  @override
  String get certSaveText =>
      'The file will appear in the Download/HttpSapsan folder. In the next step you\'ll pick it in the phone\'s settings.';

  @override
  String certPickFile(String name) {
    return 'Pick the file $name';
  }

  @override
  String get certNotYet =>
      'The certificate isn\'t there yet. Open Settings again and go through all the steps to the end.';

  @override
  String get certDone => 'Done, the certificate is installed';

  @override
  String get certDoneUser =>
      'You can now read the content of browsers and other apps that trust this certificate. The rest will show the address, time and size.';

  @override
  String get certDoneSystem =>
      'You can now read the content of most apps. After the phone restarts, the certificate has to be installed again. To avoid that, save the Magisk module on the Certificate screen.';

  @override
  String get findings => 'Security findings';

  @override
  String get findingsText =>
      'Looks for leaks and weak spots in the captured requests. Nothing leaves the phone.';

  @override
  String get findingsNone => 'Nothing found';

  @override
  String get findingsNoneText =>
      'Leaks and weak spots in the captured requests will show up here.';

  @override
  String get findingsHigh => 'High';

  @override
  String get findingsMedium => 'Medium';

  @override
  String get findingsLow => 'Low';

  @override
  String get findingsFalse => 'False';

  @override
  String get findingsSaveFalse => 'Save false ones to a file';

  @override
  String get findingsNoFalse => 'No finding is marked as false yet';

  @override
  String get findingsOpen => 'Open';

  @override
  String get findingsConfirmed => 'Confirmed';

  @override
  String get findingsNoOpen => 'No open findings';

  @override
  String get findingsNoOpenText => 'New ones will show up here.';

  @override
  String get findingsNoConfirmed => 'No confirmed findings yet';

  @override
  String get findingsNoConfirmedText =>
      'Open a finding and tap “Confirmed” if the problem is real.';

  @override
  String get findingsNoFalseText =>
      'Open a finding and tap “False” if there is no problem.';

  @override
  String get finding => 'Finding';

  @override
  String get findingCheck => 'to check';

  @override
  String get findingConfirmed => 'Confirmed';

  @override
  String get findingFalse => 'False';

  @override
  String get findingWhy => 'Why it matters';

  @override
  String get findingFix => 'How to fix it';

  @override
  String get findingRequests => 'Requests with this finding';

  @override
  String get findingSave => 'Save';

  @override
  String get findingSaved => 'Saved';

  @override
  String get findingSavedText =>
      'Saved with its request. It stays in “Saved findings” even if you delete the traffic.';

  @override
  String get findingsSaved => 'Saved findings';

  @override
  String get findingsSavedNone => 'No saved findings';

  @override
  String get findingsSavedNoneText =>
      'Open a finding and tap “Save”. It stays here even when its request, host or app is gone.';

  @override
  String get findingUnsaveTitle => 'Delete the saved finding?';

  @override
  String get findingUnsaveText =>
      'The requests saved with it are deleted, too.';

  @override
  String get findingRequestHeader => 'Request header';

  @override
  String get findingResponseHeader => 'Response header';

  @override
  String get riskHigh => 'High';

  @override
  String get riskMedium => 'Medium';

  @override
  String get riskLow => 'Low';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n high',
      one: '$n high',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n medium',
      one: '$n medium',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n low',
      one: '$n low',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'The app sends a secret $name key';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Secret $name key in a response';
  }

  @override
  String get fdSecretWhy =>
      'Anyone who sees this traffic can take the key and act on behalf of the service: read its data or spend its money.';

  @override
  String get fdSecretFix =>
      'Revoke the key, issue a new one and keep it on the server only.';

  @override
  String fdTokenElsewhere(String host) {
    return 'The $host token goes to another site';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Whoever receives the token can sign in as the user.';

  @override
  String get fdTokenElsewhereFix =>
      'Send the token only to the server that issued it.';

  @override
  String get fdPasswordUrl => 'Password in the URL';

  @override
  String get fdPasswordUrlWhy =>
      'URLs stay in server logs, and the password stays there with them.';

  @override
  String get fdPasswordUrlFix =>
      'Send the password in the body of a POST request.';

  @override
  String get fdTokenUrl => 'Access token in the URL';

  @override
  String get fdTokenUrlWhy =>
      'URLs stay in logs and history. Whoever reads them there gets into the account.';

  @override
  String get fdTokenUrlFix => 'Send the token in the Authorization header.';

  @override
  String get fdCleartextLogin => 'Sign-in without encryption';

  @override
  String get fdCleartextLoginWhy =>
      'Anyone on the same Wi-Fi sees the password or the session and can sign in as the user.';

  @override
  String get fdCleartext => 'Requests without encryption';

  @override
  String get fdCleartextWhy =>
      'Anyone on the same Wi-Fi can read and change them.';

  @override
  String get fdPersonalClear => 'Personal data without encryption';

  @override
  String get fdPersonalClearWhy =>
      'Anyone on the same Wi-Fi can read the user\'s phone, name or date of birth.';

  @override
  String get rulesTitle => 'Security rules';

  @override
  String get rulesBuiltin => 'Built-in rules';

  @override
  String get rulesBuiltinNote =>
      'What the analyzer runs by. Tap a rule to see it in full. They cannot be edited, but any can be turned off or taken as the start of your own.';

  @override
  String get ruleNotReported => 'Low level: off until you turn it on.';

  @override
  String get rulesSearchHint => 'Name, id, pattern or field';

  @override
  String get ruleDeleted => 'Rule deleted';

  @override
  String get ruleMakeOwn => 'Make my own from it';

  @override
  String get rulesNone => 'No rules yet';

  @override
  String get rulesNoneText =>
      'Add a rule, or import a shared set, to check the traffic for your own patterns.';

  @override
  String get ruleAdd => 'Add rule';

  @override
  String get ruleEdit => 'Edit rule';

  @override
  String get ruleTitleLabel => 'Finding title';

  @override
  String get ruleLevel => 'Level';

  @override
  String get rulePatternKind => 'Match';

  @override
  String get ruleContains => 'Contains';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Ignore case';

  @override
  String get ruleWhere => 'Where to look';

  @override
  String get ruleWhereHint => 'Leave empty to search everywhere.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'Request headers';

  @override
  String get ruleWhereReqBody => 'Request body';

  @override
  String get ruleWhereRespHeader => 'Response headers';

  @override
  String get ruleWhereRespBody => 'Response body';

  @override
  String get ruleHost => 'Host (optional)';

  @override
  String get ruleMethod => 'Method (optional)';

  @override
  String get ruleWhyLabel => 'Why it matters (optional)';

  @override
  String get ruleFixLabel => 'How to fix (optional)';

  @override
  String get ruleDelete => 'Delete';

  @override
  String get ruleNeedsPattern => 'A rule needs a title and a pattern';

  @override
  String get regexGroupUnclosed => 'The bracket ( is not closed';

  @override
  String get regexGroupUnopened => 'An extra bracket )';

  @override
  String get regexClassUnclosed => 'The bracket [ is not closed';

  @override
  String get regexNothingToRepeat => 'Nothing before it to repeat';

  @override
  String get regexLookAround => '(?=…), (?!…) and (?<=…) are not supported';

  @override
  String get regexBackReference =>
      'References to groups, as \\1, are not supported';

  @override
  String get regexEscape => 'Unknown sequence after \\';

  @override
  String get regexTooBig => 'The pattern is too big';

  @override
  String regexBad(String reason) {
    return 'A mistake in the regex: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, character $n';
  }

  @override
  String get rulesMine => 'My rules';

  @override
  String rulesOnN(int n) {
    return 'On ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Off ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return '$on of $n on';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n of $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Show more ($n)';
  }

  @override
  String get rulesSort => 'Sort';

  @override
  String get rulesSortId => 'By number';

  @override
  String get rulesSortName => 'By name';

  @override
  String get rulesSortLevel => 'High level first';

  @override
  String ruleBasedOn(String id) {
    return 'Based on $id';
  }

  @override
  String get ruleBasedOnText =>
      'The check is the same as in the built-in rule, conditions included. The title, level, host, method and the lists below are yours.';

  @override
  String get ruleWordsHint =>
      'Separated by commas. Empty: as in the built-in rule.';

  @override
  String get ruleNeedsTitle => 'A rule needs a title';

  @override
  String ruleBuiltinOn(String id) {
    return '$id is still on and will find the same';
  }

  @override
  String get ruleTurnOff => 'Turn off';

  @override
  String get rulesImport => 'Import';

  @override
  String get rulesExport => 'Export';

  @override
  String get rulesBadFile => 'That file is not a rules list';

  @override
  String get settingsRules => 'Security rules';

  @override
  String get settingsRulesText =>
      'Your own and community rules for the traffic check';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n rules added',
      one: '$n rule added',
      zero: 'No new rules',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Move to HTTPS and turn off plain HTTP in the app.';

  @override
  String get fdJwtUnsigned => 'Token without a signature';

  @override
  String fdJwtGuessable(String key) {
    return 'Token with a guessable key: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Anyone can make such a token for any user and sign in with it.';

  @override
  String get fdJwtForgeFix =>
      'Sign tokens with a long random key and refuse those without a signature.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'The token is valid for $n days',
      one: 'The token is valid for $n day',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'The token never expires';

  @override
  String get fdJwtLongWhy => 'A stolen token goes on working all that time.';

  @override
  String get fdJwtLongFix =>
      'Issue tokens for minutes or hours and renew them with a refresh token.';

  @override
  String get fdPasswordAnswer => 'Password in a response';

  @override
  String get fdPasswordAnswerWhy =>
      'A password should never come back from the server, not even as a hash: a hash can be cracked.';

  @override
  String get fdPasswordAnswerFix => 'Remove this field from the response.';

  @override
  String fdClientTrusted(String field) {
    return 'The app sets “$field” itself';
  }

  @override
  String get fdClientTrustedWhy =>
      'If the server believes it, anyone can put in their own value. Change it in the request and see what the server does.';

  @override
  String get fdClientTrustedFix =>
      'Work the value out on the server and ignore the one that came.';

  @override
  String fdObjectId(String name) {
    return 'Access by number: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'If the server does not check the owner, another number opens someone else\'s data. Try it with two accounts of your own.';

  @override
  String get fdObjectIdFix =>
      'Check on the server that the record belongs to the user.';

  @override
  String fdSharedLogin(String login) {
    return 'One login for every user: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'The app signs in as itself. Anyone can take this password out of the app and use the server in its name.';

  @override
  String get fdSharedLoginFix =>
      'Remove the password from the app, change it on the server and give access to each user separately.';

  @override
  String get fdUrlPhone => 'Phone number in the URL';

  @override
  String get fdUrlEmail => 'Email address in the URL';

  @override
  String get fdUrlPersonWhy =>
      'URLs stay in the logs of servers and proxies, and another number or address is easy to put in. Check what the server answers to it, with two accounts of your own.';

  @override
  String get fdUrlPersonFix =>
      'Send it in the request body and check on the server who is asking.';

  @override
  String get fdLookupPhone => 'A person is looked up by phone number';

  @override
  String get fdLookupEmail => 'A person is looked up by email';

  @override
  String get fdLookupWhy =>
      'If the server answers for any number or address, other people\'s data can be collected by trying them. Try it with two accounts of your own.';

  @override
  String get fdLookupFix =>
      'Return only the data of the user who is signed in.';

  @override
  String fdServerError(String what) {
    return 'The error gives away inner details: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'It shows how the code and the database are built, which makes an attack easier.';

  @override
  String get fdServerErrorFix =>
      'Answer with a general message and keep the details in the server log.';

  @override
  String get fdDatabase => 'Database address with its password';

  @override
  String get fdDatabaseWhy =>
      'Anyone who sees it can sign in to the database and read or change everything in it, if the database is open to the internet.';

  @override
  String get fdDatabaseFix =>
      'Change the password, keep the address on the server only and close the database to outside connections.';

  @override
  String fdServerFile(String what) {
    return 'The server gives out its own file: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Files of the server are not meant for users. One such file often means that others can be read too, passwords included.';

  @override
  String get fdServerFileFix =>
      'Do not build file paths from what the app sends, and check that code is run, not sent as text.';

  @override
  String get fdJavaObject => 'The app sends a Java object';

  @override
  String get fdJavaObjectWhy =>
      'If the server unpacks it without a check, a changed object can make it run someone else\'s code.';

  @override
  String get fdJavaObjectFix =>
      'Send plain data, such as JSON. If Java objects are needed, allow only known classes.';

  @override
  String get fdInternal => 'Internal address in a response';

  @override
  String get fdInternalWhy =>
      'It shows how the network behind the server is built.';

  @override
  String get fdInternalFix => 'Give out public addresses only.';

  @override
  String fdVersion(String version) {
    return 'The server tells its version: $version';
  }

  @override
  String get fdVersionWhy => 'Known holes of that version are easy to look up.';

  @override
  String get fdVersionFix => 'Hide the version in the server settings.';

  @override
  String get fdCard => 'Full card number in a response';

  @override
  String get fdCardWhy => 'Whoever gets the response gets the card number.';

  @override
  String get fdCardFix => 'Send only the last four digits.';

  @override
  String get fdTrackerEmail => 'E-mail address goes to analytics';

  @override
  String get fdTrackerPhone => 'Phone number goes to analytics';

  @override
  String get fdTrackerLocation => 'Location goes to analytics';

  @override
  String get fdTrackerIban => 'Bank account number goes to analytics';

  @override
  String get fdTrackerWhy =>
      'Another company gets the user\'s personal data, often without them knowing.';

  @override
  String get fdTrackerFix =>
      'Leave it out or send a random identifier instead.';

  @override
  String get steps => 'Steps';

  @override
  String get stepsEmptyTitle => 'No steps yet';

  @override
  String get stepsEmptyText =>
      'Turn on the pictures of the screen on the overview, press Start and use the app. Each step shows the screen and the requests of that moment.';

  @override
  String stepN(int n) {
    return 'Step $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requests',
      one: '$n request',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'Before';

  @override
  String get stepAfter => 'After';

  @override
  String stepBackgroundN(int n) {
    return 'In the background: $n';
  }

  @override
  String stepMoreN(int n) {
    return '$n more';
  }

  @override
  String get pictureProtected => 'The app does not let this screen be filmed';

  @override
  String get pictureHidden => 'The app was not on the screen';

  @override
  String get pictureStopped => 'The filming had ended';

  @override
  String get pictureGone => 'Deleted to free up space';

  @override
  String get filmScreen => 'Pictures of the screen';

  @override
  String get filmTitle => 'What was on the screen?';

  @override
  String get filmText =>
      'When the app sends requests, HttpSapsan takes a picture of the screen before them and after the answers. The pictures stay on this phone.';

  @override
  String get filmOneApp =>
      'Android will ask what to share. Choose one app: then no notifications or other apps get into the pictures.';

  @override
  String get filmWhole =>
      'The whole screen is filmed, with notifications and other apps. The floating window does not appear meanwhile.';

  @override
  String get filmEnded =>
      'The filming has ended, the capture goes on. Turn it on again for more pictures.';

  @override
  String get filmContinue => 'Continue';

  @override
  String get stepOnScreen => 'What was on the screen';

  @override
  String stepsSelectedN(int n) {
    return 'Selected: $n';
  }

  @override
  String get stepsSelectAll => 'Select all';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Delete $n steps?',
      one: 'Delete $n step?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'The pictures are deleted too. The requests stay in the list.';

  @override
  String get report => 'Report';

  @override
  String get reportReview =>
      'Everything on these pictures gets into the report. Paint over what others should not see, or take the picture out.';

  @override
  String get reportHide => 'Hide tokens and passwords';

  @override
  String get reportHideOn =>
      'Names, addresses and other personal data in the requests stay as they are.';

  @override
  String get reportHideOff =>
      'Whoever opens the report will see the tokens and passwords and may get into the account.';

  @override
  String get reportBodies => 'Bodies of requests and responses';

  @override
  String get reportPaint => 'Paint over';

  @override
  String get reportPaintHint =>
      'Draw a rectangle over what others should not see. Move and zoom with two fingers.';

  @override
  String get reportTakeOut => 'Take the picture out';

  @override
  String get reportPutBack => 'Put back';

  @override
  String get reportTakenOut => 'The picture was taken out';

  @override
  String get reportSave => 'Save';

  @override
  String get reportShare => 'Share';

  @override
  String get reportHidden => 'hidden';

  @override
  String reportCut(String size) {
    return 'Only the beginning is shown, $size in all';
  }

  @override
  String get reportNoteHidden =>
      'Tokens, passwords and cookies are hidden. The same number stands for the same value.';

  @override
  String get reportNoteTime =>
      'The pictures and the requests are matched by time only: it is not certain that this very screen sent them.';
}
