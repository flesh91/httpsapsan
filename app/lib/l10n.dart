import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'l10n/strings.dart';
import 'root.dart';

/// The start of the core's error for a connection on which the app refused the HttpSapsan
/// certificate (proxy.rs).
const certRejectionPrefix = 'The app rejected the HttpSapsan certificate';

/// In that error when the CA was in the system store at the time (then the app pins).
const certRejectionSystemMark = 'although it is in the system store';

/// In that error when the CA was in no store at the time (it is not installed).
const certRejectionMissingMark = 'it is not installed';

/// In the system store, but without the transparency logs Android 17 asks for.
const certRejectionLogsMark = 'does not know its transparency logs';

/// The start of the error of a handshake the app dropped without refusing the certificate
/// (proxy.rs HANDSHAKE_DROPPED): not a refusal by itself.
const handshakeDroppedPrefix = 'The app closed the connection during the TLS handshake without refusing the certificate';

/// The errors of a connection whose server could not be reached (proxy.rs).
const _unreachablePrefix = 'Cannot reach the server:', _connectTimeout = 'Connect timeout';

/// The server did not answer, broke the connection off or has a certificate that does not fit it:
/// nothing the app or the HttpSapsan certificate decides.
bool isUnreachable(String? error) => error != null && (error.startsWith(_unreachablePrefix) || error == _connectTimeout);

/// The app refused the HttpSapsan certificate on this connection; the host is tunnelled since.
bool isCertRejection(String? error) => error != null && error.startsWith(certRejectionPrefix);

/// The languages of the interface, as codes kept in Settings ("en", "uk", "pt-BR"): the ones that
/// have a translation file (lib/l10n/app_*.arb) and a name in [languageNames], in the order of
/// [languageNames]. A base file gen-l10n needs only for a regional one (app_pt.arb for
/// app_pt_BR.arb) has no name, so it is not offered.
final List<String> appLanguages = [
  for (final code in languageNames.keys)
    if (Strings.supportedLocales.any((l) => _codeOf(l) == code)) code,
];

/// The name of each language in itself, for the language picker, in the picker's order. A language
/// shows up in the picker only once it has a translation file ([appLanguages]).
const languageNames = {
  'en': 'English',
  'uk': 'Українська',
  'es': 'Español',
  'pt-BR': 'Português (Brasil)',
  'de': 'Deutsch',
  'fr': 'Français',
  'tr': 'Türkçe',
  'id': 'Bahasa Indonesia',
  'pl': 'Polski',
  'ru': 'Русский',
};

String _codeOf(Locale l) => l.countryCode == null || l.countryCode!.isEmpty ? l.languageCode : '${l.languageCode}-${l.countryCode}';

Locale _localeOf(String code) {
  final parts = code.split(RegExp('[-_]'));
  return parts.length > 1 ? Locale(parts[0], parts[1]) : Locale(parts[0]);
}

/// The language of the interface for the phone's languages, in their order: the same language and
/// region ("pt-BR"), else the same language, else English.
String _systemLanguage(List<Locale> phone) {
  for (final l in phone) {
    final exact = _codeOf(l);
    if (appLanguages.contains(exact)) return exact;
    final same = appLanguages.where((c) => _localeOf(c).languageCode == l.languageCode);
    if (same.isNotEmpty) return same.first;
  }
  return 'en';
}

/// UI strings. The texts live in lib/l10n/app_LANGUAGE.arb (flutter gen-l10n makes
/// lib/l10n/strings*.dart from them); `t` follows the language chosen in Settings ("system" or a
/// code from [appLanguages]).
T t = T(false);

/// Changes when the language changes, so the app can rebuild.
final languageChanged = ValueNotifier<String>('');

void setLanguage(String code) {
  final lang = appLanguages.contains(code) ? code : _systemLanguage(PlatformDispatcher.instance.locales);
  t = T.of(lang);
  languageChanged.value = '$code:$lang';
}

/// The texts of one language. Getters and methods keep the names of the keys in the ARB files;
/// the ones with logic pick a key, or put counted words into a text.
class T {
  /// English, or Ukrainian when [uk].
  T(bool uk) : this.of(uk ? 'uk' : 'en');
  T.of(this.lang) : _s = lookupStrings(_localeOf(lang));

  /// The language code: "en", "uk", "pt-BR".
  final String lang;
  final Strings _s;

  bool get uk => lang == 'uk';

  Locale get locale => _localeOf(lang);

  // Home
  String get searchHint => _s.searchHint;
  String get clear => _s.clear;
  String get certificate => _s.certificate;
  String get appsToCapture => _s.appsToCapture;
  String get settings => _s.settings;
  String get exportHar => _s.exportHar;
  String get certMissing => _s.certMissing;
  String get address => _s.address;
  String get copyAddress => _s.copyAddress;
  String get deleteRequest => _s.deleteRequest;
  String get analyticsFilters => _s.analyticsFilters;
  String get exitAgain => _s.exitAgain;
  String get addAppsShort => _s.addAppsShort;
  String get waitingTitle => _s.waitingTitle;
  String get waitingText => _s.waitingText;
  String get emptyOverviewTitle => _s.emptyOverviewTitle;
  String get emptyOverviewText => _s.emptyOverviewText;
  String get emptyTrafficTitle => _s.emptyTrafficTitle;
  String get emptyTrafficText => _s.emptyTrafficText;
  String get emptyHostsTitle => _s.emptyHostsTitle;
  String get emptyHostsText => _s.emptyHostsText;
  String get emptyAnalyticsTitle => _s.emptyAnalyticsTitle;
  String get emptyAnalyticsText => _s.emptyAnalyticsText;
  String get close => _s.close;
  String get certUserOnlyShort => _s.certUserOnlyShort;
  String get certUserOnly => _s.certUserOnly;
  String get setUp => _s.setUp;
  String get retry => _s.retry;
  String get waiting => _s.waiting;
  String get start => _s.start;
  String get stop => _s.stop;
  String savedTo(String p) => _s.savedTo(p);
  /// The scope that covers every app of the phone, chosen on purpose.
  String get wholePhone => _s.wholePhone;
  String get wholePhoneTitle => _s.wholePhoneTitle;
  String get wholePhoneNote => _s.wholePhoneNote;
  String get wholePhoneConfirmTitle => _s.wholePhoneConfirmTitle;
  String wholePhoneConfirmText(int n) => _s.wholePhoneConfirmText(n);
  /// Nothing to capture yet: what Start needs, as an invitation rather than an error.
  String get pickScopeHint => _s.pickScopeHint;
  String get noScope => _s.noScope;
  String appsSelected(int n) => _s.appsSelected(n);
  String get choose => _s.choose;
  String get addApps => _s.addApps;
  String get addAppsHint => _s.addAppsHint;
  String get selectedApps => _s.selectedApps;
  String get addApp => _s.addApp;
  String appRemoved(String app) => _s.appRemoved(app);
  String get lastAppTitle => _s.lastAppTitle;
  String get lastAppText => _s.lastAppText;
  String get stopCapture => _s.stopCapture;
  String get undo => _s.undo;
  /// A host swiped away with its requests; the [pinned] ones stay.
  String hostRemoved(String host, [int pinned = 0]) =>
      pinned == 0 ? _s.hostRemoved(host) : '${_s.hostRemoved(host)}. ${_s.deleteHostsPinned(pinned)}';
  /// An app taken out of the list together with its [n] captured requests.
  String appRemovedWithFlows(String app, int n) => _s.appRemovedWithFlows(app, n);
  String get hostsFilters => _s.hostsFilters;
  String get hostsFilterApps => _s.hostsFilterApps;
  String get hostsFilterStatusHint => _s.hostsFilterStatusHint;
  String get deleteShownHosts => _s.deleteShownHosts;
  String get deleteShownHostsTitle => _s.deleteShownHostsTitle;
  String get clearAllTitle => _s.clearAllTitle;
  /// What the Hosts section's delete button removes: [hosts] with [requests]; [pinned] stay.
  String deleteHostsText(int hosts, int requests, int pinned) {
    final what = _s.deleteHostsText(hostsN(hosts), requestsN(requests));
    if (pinned == 0) return what;
    return '$what ${_s.deleteHostsPinned(pinned)}';
  }
  String pinnedStay(int n) => _s.deleteHostsPinned(n);
  String get deleteShownFlows => _s.deleteShownFlows;
  String get deleteShownFlowsTitle => _s.deleteShownFlowsTitle;
  /// What the traffic's Clear removes while the list is narrowed down: [requests]; [pinned] stay.
  String deleteFlowsText(int requests, int pinned) =>
      [_s.deleteFlowsText(requests), if (pinned > 0) _s.deleteHostsPinned(pinned)].join(' ');
  String get swipeToRemove => _s.swipeToRemove;
  String get vpnDenied => _s.vpnDenied;
  String get vpnFailed => _s.vpnFailed;
  String get vpnNoApps => _s.vpnNoApps;
  // Navigation and the overview
  String get navOverview => _s.navOverview;
  String get navTraffic => _s.navTraffic;
  /// The overview's title before Start: nothing runs yet, which is not the same as stopped.
  String get notCapturingTitle => _s.notCapturingTitle;
  String get capturingTitle => _s.capturingTitle;
  /// The certificate line of the overview.
  String get certStateMissing => _s.certStateMissing;
  /// Opens the scope of capture from the overview.
  String get change => _s.change;
  String get capturedRequests => _s.capturedRequests;
  String perMinute(int n) => _s.perMinute(n);
  String get uniqueHosts => _s.uniqueHosts;
  String hostsSplit(int decrypted, int metadata) => _s.hostsSplit(decrypted, metadata);
  String get uploaded => _s.uploaded;
  String get uploadedText => _s.uploadedText;
  String get downloaded => _s.downloaded;
  String get downloadedText => _s.downloadedText;
  /// [n] comes formatted, with the thousands separated as on the tiles.
  String viewAll(String n) => _s.viewAll(n);
  String get selectApps => _s.selectApps;
  /// Why [n] hosts show metadata only, by the decryption setting and where the CA is trusted.
  String metadataOnlyNote(int n, {required bool decrypt, required CertNotice ca}) {
    final reason = !decrypt
        ? _s.metadataOnlyNoteOff
        : switch (ca) {
            CertNotice.missing => _s.metadataOnlyNoteMissing,
            CertNotice.userOnly => _s.metadataOnlyNoteUserOnly,
            CertNotice.none => _s.metadataOnlyNoteNone,
          };
    return _s.metadataOnlyNote(hostsN(n), reason);
  }
  String get show => _s.show;
  // List, filters, actions
  String requestsN(int n) => _s.requestsN(n);
  String get filters => _s.filters;
  String get apply => _s.apply;
  String get done => _s.done;
  String get lawfulUse => _s.lawfulUse;
  String get supportDev => _s.supportDev;
  String get supportDevText => _s.supportDevText;
  String get updateAsk => _s.updateAsk;
  String get updateAskText => _s.updateAskText;
  String get updateAskYes => _s.updateAskYes;
  String get updateAskNo => _s.updateAskNo;
  String updateOut(String version) => _s.updateOut(version);
  String get updatesSetting => _s.updatesSetting;
  String get updatesSettingText => _s.updatesSettingText;
  String versionTitle(String version) => _s.versionTitle(version);
  String get versionCheck => _s.versionCheck;
  String get versionChecking => _s.versionChecking;
  String get versionLatest => _s.versionLatest;
  String get versionCheckedNow => _s.versionCheckedNow;
  String get versionNoAnswer => _s.versionNoAnswer;
  String get updates => _s.updates;
  String versionIsLatest(String version) => _s.versionIsLatest(version);
  String versionChecked(String when) => _s.versionChecked(when);
  String versionMine(String version) => _s.versionMine(version);
  String get updateNow => _s.updateNow;
  String get updateDownload => _s.updateDownload;
  String get updateInBrowser => _s.updateInBrowser;
  String get whatsNew => _s.whatsNew;
  String get updateStops => _s.updateStops;
  String get noLinkApp => _s.noLinkApp;
  String get licences => _s.licences;
  String get licencesText => _s.licencesText;
  String get resetFilters => _s.resetFilters;
  String get fStatus => _s.fStatus;
  String get fMethod => _s.fMethod;
  String get fType => _s.fType;
  String get fErrors => _s.fErrors;
  String get fOther => _s.fOther;
  String get fImages => _s.fImages;
  String get fText => _s.fText;
  String get onlyPinned => _s.onlyPinned;
  String get hideTunnels => _s.hideTunnels;
  String get pinned => _s.pinned;
  String get pin => _s.pin;
  String get unpin => _s.unpin;
  String get replay => _s.replay;
  String get editAndSend => _s.editAndSend;
  String get replayTimes => _s.replayTimes;
  String get replayCountTitle => _s.replayCountTitle;
  String get replayCustom => _s.replayCustom;
  String get replayCustomTitle => _s.replayCustomTitle;
  String replayProgress(int done, int total) => _s.replayProgress(done, total);
  String replayDoneN(int ok, int total) => _s.replayDoneN(ok, total);
  String get onlyThisApp => _s.onlyThisApp;
  String get onlyThisHost => _s.onlyThisHost;
  String get delete => _s.delete;
  String get replayTag => _s.replayTag;
  String get sending => _s.sending;
  String shown(int a, int b) => _s.shown(a, b);
  // Selected hosts (the scope)
  String get scope => _s.scope;
  String get privateDnsNote => _s.privateDnsNote;
  String get timeSend => _s.timeSend;
  String get timeWait => _s.timeWait;
  String get timeReceive => _s.timeReceive;
  String get connReused => _s.connReused;
  String get keepHistory => _s.keepHistory;
  String get keepHistoryText => _s.keepHistoryText;
  String get scopeOnly => _s.scopeOnly;
  String scopeOnlyChip(int n) => _s.scopeOnlyChip(n);
  String get scopeOnlyText => _s.scopeOnlyText;
  String get onlyScopeView => _s.onlyScopeView;
  String get addToScope => _s.addToScope;
  String addedToScope(String h) => _s.addedToScope(h);
  String get hosts => _s.hosts;
  String get searchHosts => _s.searchHosts;
  String get scopeEmpty => _s.scopeEmpty;
  String get hostsHint => _s.hostsHint;
  String get pipOffTitle => _s.pipOffTitle;
  String get pipOffText => _s.pipOffText;
  String get notNow => _s.notNow;
  String get openSettings => _s.openSettings;
  String get noHostsYet => _s.noHostsYet;
  // Composer
  String get composer => _s.composer;
  String get newRequest => _s.newRequest;
  String get urlNeeded => _s.urlNeeded;
  String get importCurl => _s.importCurl;
  String get curlImported => _s.curlImported;
  String curlIgnored(String options) => _s.curlIgnored(options);
  String curlFiles(String files) => _s.curlFiles(files);
  String get curlReplaces => _s.curlReplaces;
  String get curlNotCurl => _s.curlNotCurl;
  String get curlNoUrl => _s.curlNoUrl;
  String get curlUnclosedQuote => _s.curlUnclosedQuote;
  String get curlFill => _s.curlFill;
  String get send => _s.send;
  String get params => _s.params;
  String get addRow => _s.addRow;
  String get name => _s.name;
  String get value => _s.value;
  String get formatJson => _s.formatJson;
  String get http1Only => _s.http1Only;
  String get bodyHint => _s.bodyHint;
  // Flow details
  String get queryParams => _s.queryParams;
  String get cookies => _s.cookies;
  String get setCookies => _s.setCookies;
  String get tree => _s.tree;
  String get timing => _s.timing;
  String get connection => _s.connection;
  String get overview => _s.overview;
  String get request => _s.request;
  String get response => _s.response;
  String messages(int n) => _s.messages(n);
  String get copyUrl => _s.copyUrl;
  String get copyCurl => _s.copyCurl;
  String get saveHar => _s.saveHar;
  String get curlBodyFile => _s.curlBodyFile;
  String copied(String what) => _s.copied(what);
  String get protocol => _s.protocol;
  String get status => _s.status;
  String get state => _s.state;
  String get error => _s.error;
  String get started => _s.started;
  String get duration => _s.duration;
  String get sent => _s.sent;
  String get received => _s.received;
  String get contentType => _s.contentType;
  String get app => _s.app;
  String get client => _s.client;
  String get server => _s.server;
  String get live => _s.live;
  String get noTls => _s.noTls;
  /// [n] grouped by thousands: "1,234" in English, "1 234" (no-break space) in Ukrainian.
  String count(int n) {
    final s = n.abs().toString();
    final b = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(groupSeparator);
      b.write(s[i]);
    }
    return b.toString();
  }

  /// The thousands separator of the language: "," in English, a no-break space in Ukrainian.
  String get groupSeparator => _groupSeparators[lang.split('-').first] ?? ',';
  static const _groupSeparators = {
    'en': ',', 'uk': '\u00A0', 'ru': '\u00A0', 'pl': '\u00A0', 'fr': '\u202F',
    'de': '.', 'es': '.', 'pt': '.', 'tr': '.', 'id': '.',
  };
  /// [v] with [digits] digits after the language's decimal separator, the whole part grouped like
  /// [count]: "1.5" in English, "1,5" in the other languages of the app.
  String decimal(double v, int digits) {
    final s = v.abs().toStringAsFixed(digits);
    final dot = s.indexOf('.');
    final whole = count(int.parse(dot < 0 ? s : s.substring(0, dot)));
    final sign = v < 0 && double.parse(s) != 0 ? '-' : '';
    return dot < 0 ? '$sign$whole' : '$sign$whole$decimalSeparator${s.substring(dot + 1)}';
  }

  /// The decimal separator of the language: "." in English, "," in the others.
  String get decimalSeparator => lang.split('-').first == 'en' ? '.' : ',';

  // Units after sizes and durations (lib/format.dart).
  String get unitB => _s.unitB;
  String get unitKB => _s.unitKB;
  String get unitMB => _s.unitMB;
  String get unitMs => _s.unitMs;
  String get unitS => _s.unitS;
  String bytes(int n) => _s.bytes(n, count(n));
  String chars(int n) => _s.chars(n, count(n));
  // Header and parameter values
  String get showValue => _s.showValue;
  String get hideValue => _s.hideValue;
  String get copyValue => _s.copyValue;
  String get base64Text => _s.base64Text;
  String get base64Invalid => _s.base64Invalid;
  String get base64Binary => _s.base64Binary;
  String get base64Open => _s.base64Open;
  String get base64Pad => _s.base64Pad;
  String get base64InBody => _s.base64InBody;
  String get base64ShowInTree => _s.base64ShowInTree;
  String valueCopied(String name) => _s.valueCopied(name);
  String get showMore => _s.showMore;
  String get showLess => _s.showLess;
  String headers(int n) => _s.headers(n);
  String get body => _s.body;
  String get noBody => _s.noBody;
  String get waitingBody => _s.waitingBody;
  String get pretty => _s.pretty;
  String get text => _s.text;
  /// A technical name, the same in every language.
  String get hex => 'Hex';
  String get allShort => _s.allShort;
  String get analytics => _s.analytics;
  String get desktopTitle => _s.desktopTitle;
  String get desktopMode => _s.desktopMode;
  String get desktopModeText => _s.desktopModeText;
  String get desktopWifi => _s.desktopWifi;
  String get desktopWifiText => _s.desktopWifiText;
  String get desktopAutoOff => _s.desktopAutoOff;
  String get desktopAutoOffText => _s.desktopAutoOffText;
  String get desktopWaiting => _s.desktopWaiting;
  String get desktopWaitingWifi => _s.desktopWaitingWifi;
  String get desktopOffIdle => _s.desktopOffIdle;
  String desktopFailed(String e) => _s.desktopFailed(e);
  String desktopCannotListen(String e) => _s.desktopCannotListen(e);
  String get desktopNoNotification => _s.desktopNoNotification;
  String get desktopCode => _s.desktopCode;
  String desktopRunning(String address, int sessions) => _s.desktopRunning(address, sessions);
  /// Who can be trying codes depends on the mode: anyone on the Wi-Fi, or (over USB, localhost
  /// only) an app on this phone or someone with adb access to it.
  String desktopFailedLogins(int n, bool wifi) => wifi ? _s.desktopFailedLoginsWifi(n) : _s.desktopFailedLoginsUsb(n);
  String get desktopUsbTitle => _s.desktopUsbTitle;
  String get desktopUsbStep1 => _s.desktopUsbStep1;
  String get desktopUsbStep2 => _s.desktopUsbStep2;
  String get desktopUsbStep3 => _s.desktopUsbStep3;
  String get desktopWifiTitle => _s.desktopWifiTitle;
  String get desktopWifiStep => _s.desktopWifiStep;
  String get desktopWifiNote => _s.desktopWifiNote;
  String get desktopFingerprint => _s.desktopFingerprint;
  String get desktopSecurity => _s.desktopSecurity;
  String desktopBar(String code, int port) => _s.desktopBar(code, port);
  String get desktopBarWaiting => _s.desktopBarWaiting;
  String get minutes15 => _s.minutes15;
  String get hour1 => _s.hour1;
  String get allTime => _s.allTime;
  String get noDataInWindow => _s.noDataInWindow;
  String get requestsOverTime => _s.requestsOverTime;
  String peakAvg(int peak, double avg) => _s.peakAvg(peak, avg > 0 && avg < 1 ? '<1' : '${avg.round()}');
  String get statusDistribution => _s.statusDistribution;
  String get status2xx => _s.status2xx;
  String get status3xx => _s.status3xx;
  String get status4xx => _s.status4xx;
  String get status5xx => _s.status5xx;
  String get statusErrors => _s.statusErrors;
  String get latencyP50 => _s.latencyP50;
  String get latencyP95 => _s.latencyP95;
  String get latencyMax => _s.latencyMax;
  String get topEndpoints => _s.topEndpoints;
  String inListN(int n) => _s.inListN(n);
  String userAppsN(int n) => _s.userAppsN(n);
  String systemAppsN(int n) => _s.systemAppsN(n);
  String get systemBadge => _s.systemBadge;
  String get addedBadge => _s.addedBadge;
  String get chosenBadge => _s.chosenBadge;
  String get searchInBody => _s.searchInBody;
  String get noMatches => _s.noMatches;
  String get prevMatch => _s.prevMatch;
  String get nextMatch => _s.nextMatch;
  String get clearSearch => _s.clearSearch;
  String get wrapLines => _s.wrapLines;
  String get highlightOffLarge => _s.highlightOffLarge;
  String get highlightAll => _s.highlightAll;
  String endpointsN(int n) => _s.endpointsN(n);
  String hostsN(int n) => _s.hostsN(n);
  String get searchHostsHint => _s.searchHostsHint;
  String allHostsN(int n) => _s.allHostsN(n);
  String decryptedHostsN(int n) => _s.decryptedHostsN(n);
  String tunnelledHostsN(int n) => _s.tunnelledHostsN(n);
  String get tunnelledBadge => _s.tunnelledBadge;
  /// Whether an app accepts a user certificate; "no" is [tunnelledBadge].
  String get trustYes => _s.trustYes;
  String get trustYesText => _s.trustYesText;
  String get trustPart => _s.trustPart;
  String trustPartText(String hosts) => _s.trustPartText(hosts);
  String get trustNoText => _s.trustNoText;
  String get trustMaybe => _s.trustMaybe;
  String get trustMaybeText => _s.trustMaybeText;
  /// Why an app refused the certificate, by where the CA is trusted now ([CertNotice]): in the
  /// system store, pinning; in the user store only, almost always because apps do not trust user
  /// certificates; in no store, it is not installed.
  String hostRejectedText(CertNotice ca, {bool logsMissing = false}) => switch (ca) {
        CertNotice.none when logsMissing => _s.hostRejectedLogs,
        CertNotice.none => _s.hostRejectedNone,
        CertNotice.missing => _s.hostRejectedMissing,
        CertNotice.userOnly => _s.hostRejectedUserOnly,
      };
  String get hostTunnelText => _s.hostTunnelText;
  String get certNotInstalled => _s.metadataOnlyNoteMissing;
  String get welcomeTitle => _s.welcomeTitle;
  String get welcomeIntro => _s.welcomeIntro;
  String get welcomeContent => _s.welcomeContent;
  String get welcomeMeta => _s.welcomeMeta;
  String get welcomeAll => _s.welcomeAll;
  String get welcomeAllText => _s.welcomeAllText;
  String get welcomeContentText => _s.welcomeContentText;
  String get welcomeMetaText => _s.welcomeMetaText;
  String get welcomeRootText => _s.welcomeRootText;
  String get welcomeVpn => _s.welcomeVpn;
  String get welcomeVpnText => _s.welcomeVpnText;
  String get agree => _s.agree;
  String get certInstall => _s.certInstall;
  String get certWhy => _s.certWhy;
  String get certWhyText => _s.certWhyText;
  String get certByRoot => _s.certByRoot;
  String get certByHand => _s.certByHand;
  String get certNext => _s.certNext;
  String get certSaveText => _s.certSaveText;
  String get certNotYet => _s.certNotYet;
  String get certDone => _s.certDone;
  String get certDoneUser => _s.certDoneUser;
  String get certDoneSystem => _s.certDoneSystem;
  String certPickFile(String name) => _s.certPickFile(name);
  String get caSave => _s.caSave;
  String get caInstall => _s.caInstall;
  String get caPick => _s.caPick;
  String caOtherPath(String x) => _s.caOtherPath(x);
  String get caNeedsLock => _s.caNeedsLock;
  String get caUserDone => _s.caUserDone;
  String get caInstallTitle => _s.caInstallTitle;
  String get oldCaTitle => _s.oldCaTitle;
  String oldCaText(String x) => _s.oldCaText(x);
  String get openCerts => _s.openCerts;
  String get ownApp => _s.ownApp;
  String get ownAppText => _s.ownAppText;
  String get ownAppHave => _s.ownAppHave;
  String get ownAppPins => _s.ownAppPins;
  String get ownAppFlutter => _s.ownAppFlutter;
  String get trustHow => _s.trustHow;
  String get firefoxSteps => _s.firefoxSteps;
  String get endpointsShort => _s.endpointsShort;
  String get hideShort => _s.hideShort;
  String reqShort(int n) => _s.reqShort(n);
  String get decoded => _s.decoded;
  String get truncated => _s.truncated;
  String get copy => _s.copy;
  // Bodies as files, multipart parts, a binary body in the composer
  String get saveAsFile => _s.saveAsFile;
  String get bodyParts => _s.bodyParts;
  String get savePart => _s.savePart;
  String binaryBody(String size) => _s.binaryBody(size);
  String get binaryBodySent => _s.binaryBodySent;
  String savedTruncated(String p, int n) => _s.savedTruncated(p, bytes(n));
  // The composer's body from a file, and its multipart form
  String get bodyModeRaw => _s.bodyModeRaw;
  String get bodyModeMultipart => _s.bodyModeMultipart;
  String get pickFile => _s.pickFile;
  String get replaceFile => _s.replaceFile;
  String get removeFile => _s.removeFile;
  String fileTooLarge(String size) => _s.fileTooLarge(size);
  String get fileReadFailed => _s.fileReadFailed;
  String get formTextField => _s.formTextField;
  String get formFileField => _s.formFileField;
  String get formNoFile => _s.formNoFile;
  String get formUnnamedFile => _s.formUnnamedFile;
  String get formEmpty => _s.formEmpty;
  String get formRemoveField => _s.formRemoveField;
  String get cannotRenderImage => _s.cannotRenderImage;
  String get noMessages => _s.noMessages;
  String get notDecryptedTitle => _s.notDecryptedTitle;
  /// A protocol name from the core as shown to the user ("TLS tunnel" is the one with words).
  String protocolName(String p) => switch (p) {
        'TLS tunnel' => _s.protocolTlsTunnel,
        'TLS (not HTTP)' => _s.protocolTlsNotHttp,
        _ => p,
      };
  /// The title over a flow without HTTP: decrypted-but-not-HTTP is not "not decrypted".
  String noHttpTitle(String protocol, bool failed) => failed || protocol == 'TLS tunnel' || !protocol.startsWith('TLS')
      ? (protocol.startsWith('TLS') ? notDecryptedTitle : _s.noHttpTitleNotHttp)
      : _s.noHttpTitleDecrypted;
  /// [ca]: where the CA is trusted now; a tunnel is explained by it.
  String notDecryptedReason(String protocol, String? error, {CertNotice ca = CertNotice.userOnly, bool logsMissing = false}) {
    if (error != null) return error;
    if (protocol == 'TLS tunnel') {
      return switch (ca) {
        CertNotice.none when logsMissing => _s.hostRejectedLogs,
        CertNotice.none => _s.notDecryptedTunnelNone,
        CertNotice.missing => _s.notDecryptedTunnelMissing,
        CertNotice.userOnly => _s.notDecryptedTunnelUserOnly,
      };
    }
    if (protocol.startsWith('TLS')) return _s.notDecryptedTlsNotHttp;
    return _s.notDecryptedTcp;
  }
  /// Error texts come from the core in English; translate the known ones. A refused certificate
  /// is explained by where the CA was when it happened: the core says so when it was in the
  /// system store (then pinning is the likely reason) or in no store (it is not installed);
  /// otherwise the user store is.
  String flowError(String e) {
    if (isCertRejection(e)) {
      final r = _reasonIn(e);
      if (e.contains(certRejectionLogsMark)) return _s.flowErrorCertLogs(r);
      if (e.contains(certRejectionMissingMark)) return _s.flowErrorCertMissing(r);
      return e.contains(certRejectionSystemMark) ? _s.flowErrorCertPinned(r) : _s.flowErrorCertUser(r);
    }
    if (e.startsWith(handshakeDroppedPrefix)) return _s.flowErrorHandshake(_reasonIn(e));
    if (e.startsWith(_unreachablePrefix)) return _s.flowErrorUnreachable(e.substring(_unreachablePrefix.length));
    if (e.startsWith(_upstreamPrefix)) return _s.flowErrorUpstream(e.substring(_upstreamPrefix.length));
    if (e == _connectTimeout) return _s.flowErrorTimeout;
    if (e == "The app stopped waiting while the request was held; it was not sent") return _s.icClientGone;
    if (e == "Aborted by HttpSapsan: the same request was aborted moments ago") return _s.icRepeatAborted;
    if (e == "Capture stopped before the request could be held; it was not sent") return _s.icStoppedBefore;
    if (e == "Aborted by HttpSapsan intercept: the request was not sent") return _s.icAborted;
    if (e == "Capture stopped while the request was held; it was not sent") return _s.icStoppedHeld;
    return e;
  }

  /// The reason in brackets in the core's error, as " (reason)", or nothing.
  static String _reasonIn(String e) {
    final reason = RegExp(r'\(([^)]*)\)').firstMatch(e)?.group(1);
    return reason == null ? '' : ' ($reason)';
  }

  // The core's own English errors that have a translation (proxy.rs); not texts to translate.
  static const _upstreamPrefix = 'Upstream:';
  // Certificate
  String storeName(String n) => _s.storeName(n);
  String get userStore => _s.userStore;
  String get systemStore => _s.systemStore;
  String trusted(bool ok) => ok ? _s.trustedYes : _s.trustedNo;
  String get certIntro => _s.certIntro;
  String get withRoot => _s.withRoot;
  String get askingRoot => _s.askingRoot;
  String get rootGranted => _s.rootGranted;
  String get rootPresent => _s.rootPresent;
  String get rootDenied => _s.rootDenied;
  String get rootMissing => _s.rootMissing;
  /// After asking found no su again: no root manager answered at all.
  String get rootStillMissing => _s.rootStillMissing;
  String get checkRootAgain => _s.checkRootAgain;
  /// A kept grant no longer works.
  String get rootLost => _s.rootLost;
  String get askRoot => _s.askRoot;
  String get askRootAgain => _s.askRootAgain;
  String get iHaveRoot => _s.iHaveRoot;
  String get rootNotGranted => _s.rootNotGranted;
  String get rootAccess => _s.rootAccess;
  String rootStateText(String state) => switch (state) {
        'granted' => _s.rootStateGrantedCa,
        'present' => _s.rootStatePresentCa,
        'denied' => _s.rootStateDenied,
        _ => _s.rootStateMissing,
      };
  String get systemInstallTitle => _s.systemInstallTitle;
  String get reinstall => _s.reinstall;
  String get saveModuleShort => _s.saveModuleShort;
  String get installNow => _s.installNow;
  String get installNowHint => _s.installNowHint;
  String get installedUntilReboot => _s.installedUntilReboot;
  String get removeCaQuestion => _s.removeCaQuestion;
  String get removeCaText => _s.removeCaText;
  String get removeShort => _s.removeShort;
  String get removedCa => _s.removedCa;
  String moduleSaved(String p) => _s.moduleSaved(p);
  String get withoutRoot => _s.withoutRoot;
  String get withoutRootText => _s.withoutRootText;
  String get userInstallSteps => _s.userInstallSteps;
  String get stillRefuse => _s.stillRefuse;
  String get stillRefuseText => _s.stillRefuseText;
  String get newCert => _s.newCert;
  String get newCertQuestion => _s.newCertQuestion;
  String get newCertText => _s.newCertText;
  String get newCertRootText => _s.newCertRootText;
  String get cancel => _s.cancel;
  String get leaveEditTitle => _s.leaveEditTitle;
  String get leaveEditText => _s.leaveEditText;
  String get leaveEditStay => _s.leaveEditStay;
  String get leaveEditLeave => _s.leaveEditLeave;
  String get makeNew => _s.makeNew;
  String get newCertDone => _s.newCertDone;
  // Apps
  String get searchApps => _s.searchApps;
  String get debuggable => _s.debuggable;
  // Settings
  String get language => _s.language;
  String get languageSystem => _s.languageSystem;
  String get theme => _s.theme;
  String get blur => _s.blur;
  String get blurText => _s.blurText;

  /// The name of a ThemeChoice; the phone's own is said as for the language.
  String themeName(String choice) => switch (choice) {
        'light' => _s.themeLight,
        'dark' => _s.themeDark,
        'warm' => _s.themeWarm,
        'dracula' => _s.themeDracula,
        _ => _s.languageSystem,
      };
  String get floating => _s.floating;
  String get floatingText => _s.floatingText;
  String get holdNotify => _s.holdNotify;
  String get holdNotifyText => _s.holdNotifyText;
  String get holdNotifyBlocked => _s.holdNotifyBlocked;
  String get holdNotifyBlockedFloating => _s.holdNotifyBlockedFloating;
  String get shrink => _s.shrink;
  String get deleted => _s.deleted;
  String get decryptHttps => _s.decryptHttps;
  String get decryptHttpsText => _s.decryptHttpsText;
  String get autoBypass => _s.autoBypass;
  String get autoBypassText => _s.autoBypassText;
  String get blockQuic => _s.blockQuic;
  String get blockQuicText => _s.blockQuicText;
  String get insecure => _s.insecure;
  String get insecureText => _s.insecureText;
  String bodyLimit(int mb) => _s.bodyLimit(mb);
  String get undecryptedHosts => _s.undecryptedHosts;
  String undecryptedHostsCounts(int n, int auto) => _s.undecryptedHostsCounts(n, auto);
  String get advancedSettings => _s.advancedSettings;
  String get insecureOn => _s.insecureOn;
  String get neverDecrypt => _s.neverDecrypt;
  String get bypassHelper => _s.bypassHelper;
  String autoBypassed(int n) => _s.autoBypassed(n);
  String get autoBypassedText => _s.autoBypassedText;
  String get resetAll => _s.resetAll;
  // Intercept
  String get interceptTitle => _s.interceptTitle;
  String get interceptRulesMenu => _s.interceptRulesMenu;
  String get interceptToggle => _s.interceptToggle;
  String get interceptOffText => _s.interceptOffText;
  String interceptOnText(int n) => _s.interceptOnText(n);
  String get interceptArmedText => _s.interceptArmedText;
  String get interceptShieldTooltip => _s.interceptShieldTooltip;
  String get interceptNoDecider => _s.interceptNoDecider;
  String get interceptOpenDesktop => _s.interceptOpenDesktop;
  String interceptHeldNow(int n) => _s.interceptHeldNow(n);
  String get interceptHeldHint => _s.interceptHeldHint;
  String get interceptReleaseAll => _s.interceptReleaseAll;
  String interceptReleased(int n) => _s.interceptReleased(n);
  String get interceptStageNote => _s.interceptStageNote;
  String get interceptQuicNote => _s.interceptQuicNote;
  String get interceptRules => _s.interceptRules;
  String get interceptNoRules => _s.interceptNoRules;
  String get interceptAddRule => _s.interceptAddRule;
  String get interceptTimer => _s.interceptTimer;
  String interceptSeconds(int n) => _s.interceptSeconds(n);
  String get interceptTimerText => _s.interceptTimerText;
  String get interceptAutoAction => _s.interceptAutoAction;
  String get interceptAutoForward => _s.interceptAutoForward;
  String get interceptAutoSynthetic => _s.interceptAutoSynthetic;
  String get interceptAutoSyntheticText => _s.interceptAutoSyntheticText;
  String get interceptAutoAbort => _s.interceptAutoAbort;
  String get interceptAutoAbortText => _s.interceptAutoAbortText;
  String interceptLimits(int held, int perAppHost, int mb) => _s.interceptLimits(held, perAppHost, mb);
  String get interceptNewRule => _s.interceptNewRule;
  String get interceptEditRule => _s.interceptEditRule;
  String get interceptActionHold => _s.interceptActionHold;
  String get interceptActionSkip => _s.interceptActionSkip;
  String get interceptActionHoldText => _s.interceptActionHoldText;
  String get interceptActionSkipText => _s.interceptActionSkipText;
  String get interceptApp => _s.interceptApp;
  String get interceptAnyApp => _s.interceptAnyApp;
  String get interceptAppPackageHint => _s.interceptAppPackageHint;
  String get interceptAddPackage => _s.interceptAddPackage;
  String get interceptHost => _s.interceptHost;
  String get interceptHostHint => _s.interceptHostHint;
  String get interceptHostHelp => _s.interceptHostHelp;
  String interceptHostInvalid(String hosts) => _s.interceptHostInvalid(hosts);
  String hostInvalid(String hosts) => _s.hostInvalid(hosts);
  String get interceptAnyHost => _s.interceptAnyHost;
  String get interceptPath => _s.interceptPath;
  String get interceptPathPrefix => _s.interceptPathPrefix;
  String get interceptPathGlob => _s.interceptPathGlob;
  String get interceptPathHelp => _s.interceptPathHelp;
  String get interceptPathPrefixStar => _s.interceptPathPrefixStar;
  String get interceptMethods => _s.interceptMethods;
  String get interceptAnyMethod => _s.interceptAnyMethod;
  String get interceptHttpsOnly => _s.interceptHttpsOnly;
  String get interceptHttpsOnlyText => _s.interceptHttpsOnlyText;
  String get interceptSave => _s.interceptSave;
  String get interceptDeleteRule => _s.interceptDeleteRule;
  String get interceptRuleDeleted => _s.interceptRuleDeleted;
  String heldSection(int n) => _s.heldSection(n);
  String get heldBadge => _s.heldBadge;
  String get heldForward => _s.heldForward;
  String get heldDrop => _s.heldDrop;
  String get heldDropHint => _s.heldDropHint;
  String get heldEdit => _s.heldEdit;
  String get heldEditForward => _s.heldEditForward;
  String get heldForwardUnchanged => _s.heldForwardUnchanged;
  String heldExtend(int n) => _s.heldExtend(n);
  String get heldExtendHint => _s.heldExtendHint;
  String get heldSkipHost => _s.heldSkipHost;
  String get heldSkipPath => _s.heldSkipPath;
  String get heldCopyToComposer => _s.heldCopyToComposer;
  String get heldMore => _s.heldMore;
  String heldAutoForwardIn(int n) => _s.heldAutoForwardIn(n);
  String heldAutoDropIn(int n) => _s.heldAutoDropIn(n);
  String heldAutoAbortIn(int n) => _s.heldAutoAbortIn(n);
  String get heldSendAnyway => _s.heldSendAnyway;
  String get heldSendCopy => _s.heldSendCopy;
  String get heldGoneText => _s.heldGoneText;
  String get heldTruncatedTitle => _s.heldTruncatedTitle;
  String get heldTruncatedText => _s.heldTruncatedText;
  String get heldSendTruncated => _s.heldSendTruncated;
  String get heldOutcomeForwarded => _s.heldOutcomeForwarded;
  String get heldOutcomeModified => _s.heldOutcomeModified;
  String heldOutcomeSynthetic(int status) => _s.heldOutcomeSynthetic(status);
  String get heldOutcomeAborted => _s.heldOutcomeAborted;
  String get heldOutcomeAutoForwarded => _s.heldOutcomeAutoForwarded;
  String heldOutcomeAutoSynthetic(int status) => _s.heldOutcomeAutoSynthetic(status);
  String get heldOutcomeAutoAborted => _s.heldOutcomeAutoAborted;
  String get heldOutcomeGone => _s.heldOutcomeGone;
  String get heldOutcomeReleased => _s.heldOutcomeReleased;
  String get heldDecidedWeb => _s.heldDecidedWeb;
  String get heldDecidedPhone => _s.heldDecidedPhone;

  /// Why the core did not take a change of a held request: its known English errors (intercept.rs)
  /// have a translation, the rest are shown as they are.
  String heldInvalid(String e) {
    final header = RegExp(r'^(?:The value of header|Invalid value of header) (\S+)').firstMatch(e)?[1];
    final headerName = RegExp(r'^Invalid header name: "(.*)"$').firstMatch(e)?[1];
    return _s.heldInvalid(switch (e) {
      'The URL has spaces or control characters' => _s.heldErrUrlSpaces,
      'Only the path and query can change: the scheme, host and port stay' => _s.heldErrOnlyPath,
      'Invalid URL' => _s.urlWrong,
      _ when e.startsWith('Invalid method: ') => _s.mockMethodInvalid,
      _ when headerName != null => _s.mockHeaderInvalid(headerName),
      _ when header != null => _s.heldErrHeaderValue(header),
      _ => e,
    });
  }

  String get heldNotHeld => _s.heldNotHeld;
  String notJson(int line) => _s.notJson(line);
  String get rowNoName => _s.rowNoName;
  String get urlWrong => _s.urlWrong;
  String requestNotSent(String error) => _s.requestNotSent(error);
  String get bodyNotSaved => _s.bodyNotSaved;
  String interceptReleaseFailed(String error) => _s.interceptReleaseFailed(error);
  String get heldEditsKept => _s.heldEditsKept;
  String get collVarNameFixed => _s.collVarNameFixed;
  String heldRuleAdded(String what) => _s.heldRuleAdded(what);
  // Mocks and rewrites
  String get mocksMenu => _s.mocksMenu;
  String get mocksTitle => _s.mocksTitle;
  String get mocksToggle => _s.mocksToggle;
  String mocksOnText(int n) => _s.mocksOnText(n);
  String get mocksOnNoRules => _s.mocksOnNoRules;
  String get mocksOffText => _s.mocksOffText;
  String mocksActiveTooltip(int n) => _s.mocksActiveTooltip(n);
  String get mocksLinkText => _s.mocksLinkText;
  String get mocksStayOnNote => _s.mocksStayOnNote;
  String get mocksOrderNote => _s.mocksOrderNote;
  String get mocksBypassNote => _s.mocksBypassNote;
  String get mocksRules => _s.mocksRules;
  String get mocksNoRules => _s.mocksNoRules;
  String get mockAddRule => _s.mockAddRule;
  String get mockExport => _s.mockExport;
  String get mockImport => _s.mockImport;
  String get mockResetHits => _s.mockResetHits;
  String get mockImportTitle => _s.mockImportTitle;
  String mockImportText(String name) => _s.mockImportText(name);
  String get mockImportAppend => _s.mockImportAppend;
  String get mockImportReplace => _s.mockImportReplace;
  String mockImported(int n) => _s.mockImported(n);
  String mockImportMissing(int n) => _s.mockImportMissing(n);
  String get mockImportNotJson => _s.mockImportNotJson;
  String get mockGotIt => _s.mockGotIt;
  String get mockActionMock => _s.mockActionMock;
  String get mockActionMockText => _s.mockActionMockText;
  String get mockActionRewriteResponse => _s.mockActionRewriteResponse;
  String get mockActionRewriteResponseText => _s.mockActionRewriteResponseText;
  String get mockActionRewriteRequest => _s.mockActionRewriteRequest;
  String get mockActionRewriteRequestText => _s.mockActionRewriteRequestText;
  String get mockNewRule => _s.mockNewRule;
  String get mockEditRule => _s.mockEditRule;
  String get mockDeleteRule => _s.mockDeleteRule;
  String get mockRuleDeleted => _s.mockRuleDeleted;
  String get mockDeleteTitle => _s.mockDeleteTitle;
  String mockDeleteFileText(String name) => _s.mockDeleteFileText(name);
  String mockRuleGone(int id) => _s.mockRuleGone(id);
  String get mockName => _s.mockName;
  String get mockNameHint => _s.mockNameHint;
  String get mockMatchHeading => _s.mockMatchHeading;
  String get mockQueryMatch => _s.mockQueryMatch;
  String get mockQueryMatchHelp => _s.mockQueryMatchHelp;
  String get mockQueryNameNeeded => _s.mockQueryNameNeeded;
  String get mockMatchesAll => _s.mockMatchesAll;
  String get mockResponseHeading => _s.mockResponseHeading;
  String get mockRequestHeading => _s.mockRequestHeading;
  String get mockStatus => _s.mockStatus;
  String get mockStatusKeep => _s.mockStatusKeep;
  String get mockStatusHelpMock => _s.mockStatusHelpMock;
  String get mockStatusHelpRewrite => _s.mockStatusHelpRewrite;
  String get mockStatusRange => _s.mockStatusRange;
  String get mockMethod => _s.mockMethod;
  String get mockKeep => _s.mockKeep;
  String get mockMethodInvalid => _s.mockMethodInvalid;
  String get mockNewPath => _s.mockNewPath;
  String get mockNewPathHelp => _s.mockNewPathHelp;
  String get mockNewPathInvalid => _s.mockNewPathInvalid;
  String get mockQueryOps => _s.mockQueryOps;
  String get mockHeaders => _s.mockHeaders;
  String get mockHeaderOps => _s.mockHeaderOps;
  String get mockHeadersHelp => _s.mockHeadersHelp;
  String get mockHttpsOnlyText => _s.mockHttpsOnlyText;
  String get mockResponseBodyHint => _s.mockResponseBodyHint;
  String get mockAddHeader => _s.mockAddHeader;
  String get mockAddParam => _s.mockAddParam;
  String get mockRemoveRow => _s.mockRemoveRow;
  String get mockOpSet => _s.mockOpSet;
  String get mockOpAdd => _s.mockOpAdd;
  String get mockOpRemove => _s.mockOpRemove;
  String mockHeaderInvalid(String name) => _s.mockHeaderInvalid(name);
  String mockHeaderLocked(String name) => _s.mockHeaderLocked(name);
  String get mockValueBreak => _s.mockValueBreak;
  String get mockQueryInvalid => _s.mockQueryInvalid;
  String get mockBodyNone => _s.mockBodyNone;
  String get mockBodyInline => _s.mockBodyInline;
  String get mockBodyFile => _s.mockBodyFile;
  String get mockBodyFindReplace => _s.mockBodyFindReplace;
  String get mockBodyNoneHelp => _s.mockBodyNoneHelp;
  String get mockBodyKeepHelp => _s.mockBodyKeepHelp;
  String mockInlineHelp(String size) => _s.mockInlineHelp(size);
  String get mockInlineTooLarge => _s.mockInlineTooLarge;
  String mockBodyBinary(String size) => _s.mockBodyBinary(size);
  String get mockClear => _s.mockClear;
  String get mockFileNone => _s.mockFileNone;
  String get mockPickFile => _s.mockPickFile;
  String get mockReplaceFile => _s.mockReplaceFile;
  String get mockFileHelp => _s.mockFileHelp;
  String get mockFileTooLarge => _s.mockFileTooLarge;
  String get mockFilesFull => _s.mockFilesFull;
  String mockFileFailed(String error) => _s.mockFileFailed(error);
  String get mockFind => _s.mockFind;
  String get mockReplaceWith => _s.mockReplaceWith;
  String get mockRegex => _s.mockRegex;
  String get mockIgnoreCase => _s.mockIgnoreCase;
  String get mockRegexGroupsHelp => _s.mockRegexGroupsHelp;
  String get mockAddPair => _s.mockAddPair;
  String get mockFindEmpty => _s.mockFindEmpty;
  String mockTooManyPairs(int n) => _s.mockTooManyPairs(n);
  String get mockFindReplaceHelp => _s.mockFindReplaceHelp;
  String get mockDelay => _s.mockDelay;
  String get mockNoDelay => _s.mockNoDelay;
  String get mockDelayHelp => _s.mockDelayHelp;
  String get mockWarnSwitchOff => _s.mockWarnSwitchOff;
  String get mockWarnOwnApp => _s.mockWarnOwnApp;
  String get mockWarnNotCaptured => _s.mockWarnNotCaptured;
  String mockWarnBypass(String hosts) => _s.mockWarnBypass(hosts);
  String mockApplied(int n) => _s.mockApplied(n);
  String get mockNeverApplied => _s.mockNeverApplied;
  String mockShadowed(String name) => _s.mockShadowed(name);
  String mockShadowedByMock(String name) => _s.mockShadowedByMock(name);
  String mockHeadersCount(int n) => _s.mockHeadersCount(n);
  String mockParamsCount(int n) => _s.mockParamsCount(n);
  String mockUseFileType(String type) => _s.mockUseFileType(type);
  String mockReplaceCount(int n) => _s.mockReplaceCount(n);
  String get mockBodyEmpty => _s.mockBodyEmpty;
  String mockBodyInlineSize(String size) => _s.mockBodyInlineSize(size);
  String mockBodyFileNamed(String name, String size) => _s.mockBodyFileNamed(name, size);
  String mockDelayShort(String time) => _s.mockDelayShort(time);
  String get mockTag => _s.mockTag;
  String get rewrittenTag => _s.rewrittenTag;
  String get mockFromResponse => _s.mockFromResponse;
  String get mockFromRequest => _s.mockFromRequest;
  String get mockTraceTitle => _s.mockTraceTitle;
  String mockTraceAnswered(String rule) => _s.mockTraceAnswered(rule);
  String mockTraceResponseRewritten(String rule) => _s.mockTraceResponseRewritten(rule);
  String mockTraceRequestRewritten(String rule) => _s.mockTraceRequestRewritten(rule);
  String mockTraceOriginalStatus(int status) => _s.mockTraceOriginalStatus(status);
  String get mockTraceBodyChanged => _s.mockTraceBodyChanged;
  String mockTraceDelay(String time) => _s.mockTraceDelay(time);
  String mockTraceSkipped(String rule, String reason) => _s.mockTraceSkipped(rule, reason);
  String get mockTraceOriginalRequest => _s.mockTraceOriginalRequest;
  String get mockTraceOriginalHeaders => _s.mockTraceOriginalHeaders;
  String get mockSkipTooLarge => _s.mockSkipTooLarge;
  String get mockSkipSlow => _s.mockSkipSlow;
  String get mockSkipStreaming => _s.mockSkipStreaming;
  String get mockSkipUndecodable => _s.mockSkipUndecodable;
  String get mockSkipFileMissing => _s.mockSkipFileMissing;
  String get mockSkipBadUrl => _s.mockSkipBadUrl;
  String get mockErrReplaceLong => _s.mockErrReplaceLong;
  String mockErrInlineTotal(int max) => _s.mockErrInlineTotal(max);
  String get mockSkipClientBody => _s.mockSkipClientBody;
  String get mockErrFileMissing => _s.mockErrFileMissing;
  String get mockErrNoFlow => _s.mockErrNoFlow;
  String get mockErrNoResponse => _s.mockErrNoResponse;
  String get mockErrNotEnded => _s.mockErrNotEnded;
  String get mockErrTruncated => _s.mockErrTruncated;
  String get mockErrUndecodable => _s.mockErrUndecodable;
  String mockErrRegex(String detail) => _s.mockErrRegex(detail);
  String mockErrTooMany(int n) => _s.mockErrTooMany(n);

  /// The core's English errors about mock rules (mock.rs) that have a translation; the rest
  /// are shown as they are. The rule's number ("Rule 3: ") is left out by the caller.
  String mockError(String e) {
    if (e.startsWith('invalid regular expression: ')) return _s.mockErrRegex(e.substring('invalid regular expression: '.length));
    final tooMany = RegExp(r'^At most (\d+) rules$').firstMatch(e);
    if (tooMany != null) return _s.mockErrTooMany(int.parse(tooMany.group(1)!));
    final inlineTotal = RegExp(r'^Inline bodies of all rules take [\d.]+ MB together, more than (\d+) MB').firstMatch(e);
    if (inlineTotal != null) return _s.mockErrInlineTotal(int.parse(inlineTotal.group(1)!));
    if (e.startsWith('the new path must start with /')) return _s.mockNewPathInvalid;
    return switch (e) {
      'the body file is missing; pick it again' => _s.mockErrFileMissing,
      'No such flow' => _s.mockErrNoFlow,
      'The flow has no response' => _s.mockErrNoResponse,
      'The response has not ended yet' => _s.mockErrNotEnded,
      'The response body was cut at the body limit, so it cannot be copied whole' => _s.mockErrTruncated,
      'The response body cannot be decoded' => _s.mockErrUndecodable,
      'Body files take 1 GB already; delete some rules first' => _s.mockFilesFull,
      'The file is larger than 100 MB' || 'the body file is larger than 100 MB' || 'The body is larger than 100 MB' => _s.mockFileTooLarge,
      'Not a JSON file' || 'Mock rules must be a JSON object' || 'rules must be a list' => _s.mockImportNotJson,
      'an inline body is at most 1 MB; use a file' => _s.mockInlineTooLarge,
      'no body file chosen' => _s.mockFileNone,
      'a find text is empty' => _s.mockFindEmpty,
      'a find or replace text is longer than 64 KB' => _s.mockErrReplaceLong,
      _ => e,
    };
  }

  // Steps: the screen, and the requests of that moment
  String get steps => _s.steps;
  String get stepsEmptyTitle => _s.stepsEmptyTitle;
  String get stepsEmptyText => _s.stepsEmptyText;
  String stepN(int n) => _s.stepN(n);
  String stepRequestsN(int n) => _s.stepRequestsN(n);
  String get stepBefore => _s.stepBefore;
  String get stepAfter => _s.stepAfter;
  String stepBackgroundN(int n) => _s.stepBackgroundN(n);
  String stepMoreN(int n) => _s.stepMoreN(n);
  String get pictureProtected => _s.pictureProtected;
  String get pictureHidden => _s.pictureHidden;
  String get pictureStopped => _s.pictureStopped;
  String get pictureGone => _s.pictureGone;
  String get filmScreen => _s.filmScreen;
  String get filmTitle => _s.filmTitle;
  String get filmText => _s.filmText;
  String get filmOneApp => _s.filmOneApp;
  String get filmWhole => _s.filmWhole;
  String get filmEnded => _s.filmEnded;
  String get filmContinue => _s.filmContinue;
  String get stepOnScreen => _s.stepOnScreen;
  String stepsSelectedN(int n) => _s.stepsSelectedN(n);
  String get stepsSelectAll => _s.stepsSelectAll;
  String stepsDeleteTitle(int n) => _s.stepsDeleteTitle(n);
  String get stepsDeleteText => _s.stepsDeleteText;
  String get report => _s.report;
  String get reportReview => _s.reportReview;
  String get reportHide => _s.reportHide;
  String get reportHideOn => _s.reportHideOn;
  String get reportHideOff => _s.reportHideOff;
  String get reportBodies => _s.reportBodies;
  String get reportPaint => _s.reportPaint;
  String get reportPaintHint => _s.reportPaintHint;
  String get reportTakeOut => _s.reportTakeOut;
  String get reportPutBack => _s.reportPutBack;
  String get reportTakenOut => _s.reportTakenOut;
  String get reportSave => _s.reportSave;
  String get reportShare => _s.reportShare;
  String get reportHidden => _s.reportHidden;
  String reportCut(String size) => _s.reportCut(size);
  String get reportNoteHidden => _s.reportNoteHidden;
  String get reportNoteTime => _s.reportNoteTime;

  // Collections of requests
  String get collections => _s.collections;
  String get collEmptyTitle => _s.collEmptyTitle;
  String get collEmptyText => _s.collEmptyText;
  String get collNew => _s.collNew;
  String get collName => _s.collName;
  String get collImport => _s.collImport;
  String get collExport => _s.collExport;
  String get collRename => _s.collRename;
  String get collCreate => _s.collCreate;
  String collDeleteTitle(String name) => _s.collDeleteTitle(name);
  /// What goes with a collection, a folder: [n] requests.
  String collDeleteText(int n) => _s.collDeleteText(n);
  String collDeleteFolderText(int n) => _s.collDeleteFolderText(n);
  String get collDeleteRequestText => _s.collDeleteRequestText;
  String collImported(String name, int n) => _s.collImported(name, requestsN(n));
  String get collNoRequests => _s.collNoRequests;
  String get collSaveTo => _s.collSaveTo;
  String collSavedTo(String name) => _s.collSavedTo(name);
  String collSavedNoBody(String name) => _s.collSavedNoBody(name);
  String collAlreadyIn(String name) => _s.collAlreadyIn(name);
  String collAllIn(String name) => _s.collAllIn(name);
  String collNoBodyN(int n) => _s.collNoBodyN(n);
  String get collFlowGone => _s.collFlowGone;
  String get collFiles => _s.collFiles;
  String get collSaved => _s.collSaved;
  String get collVars => _s.collVars;
  String collVarsPick(String name) => _s.collVarsPick(name);
  String get collVarsOffer => _s.collVarsOffer;
  String get collVarsMore => _s.collVarsMore;
  String collVarsSave(int n) => _s.collVarsSave(n);
  String get collVarsNone => _s.collVarsNone;
  String collVarInUrl(String name) => _s.collVarInUrl(name);
  String get collVarUpdate => _s.collVarUpdate;
  String get collVarOld => _s.collVarOld;
  String get collVarBefore => _s.collVarBefore;
  String get collVarSkip => _s.collVarSkip;
  String get collVarTaken => _s.collVarTaken;
  String get collVarBadName => _s.collVarBadName;
  String collVarsHint(String example) => _s.collVarsHint(example);
  String get collVarsEmpty => _s.collVarsEmpty;
  String get collVarAdd => _s.collVarAdd;
  String get collVarsFresh => _s.collVarsFresh;
  String collVarDeleteText(int n) => _s.collVarDeleteText(n);
  String get collVarOff => _s.collVarOff;
  String get collVarOn => _s.collVarOn;
  String get collExportTitle => _s.collExportTitle;
  String get collExportText => _s.collExportText;
  String get collExportWith => _s.collExportWith;
  String get collExportEmpty => _s.collExportEmpty;
  String collSavedVarsN(int n) => _s.collSavedVarsN(n);
  String get collErrNotJson => _s.collErrNotJson;
  String collErrTooLarge(int mb) => _s.collErrTooLarge(mb);

  /// The core's English errors about collections (collections.rs) that have a translation; the
  /// rest are shown as they are.
  String collError(String e) {
    const missing = 'No value for: ';
    if (e.startsWith(missing)) return _s.collNoValue(e.substring(missing.length));
    if (e.startsWith('The file is not JSON')) return _s.collErrNotJson;
    int? number(String pattern) => int.tryParse(RegExp(pattern).firstMatch(e)?.group(1) ?? '');
    if (number(r'^There are (\d+) collections already$') case final n?) return _s.collErrTooMany(n);
    if (number(r'^(?:The file is larger than|A collection takes at most) (\d+) MB$') case final n?) return _s.collErrTooLarge(n);
    if (number(r'^A collection has at most (\d+) folders and requests$') case final n?) return _s.collErrTooManyItems(n);
    return switch (e) {
      'The collection is not there' => _s.collErrGone,
      'The item is not there' => _s.collErrItemGone,
      _ when e.startsWith('There is another variable with the name') => _s.collVarTaken,
      _ when e.startsWith('Not a name of a variable') => _s.collVarBadName,
      'The URL must start with http:// or https://' => _s.collErrUrl,
      'The request has no URL' => _s.urlNeeded,
      'The method is not valid' => _s.mockMethodInvalid,
      'This is not a Postman collection of format v2.1 or v2.0' ||
      'This collection has the old format v1: export it from Postman as v2.1' ||
      'This is a Postman environment, not a collection' ||
      'The collection has no list of items' => _s.collErrFormat,
      'The file is nested too deep' || 'The collection has too many parts' => _s.collErrComplex,
      _ when e.startsWith('Folders go at most ') || e.startsWith('The collection is broken') => _s.collErrComplex,
      _ when e.startsWith('The storage of the phone') => _s.collErrStorage,
      _ => e,
    };
  }

  /// The core's English errors for a request it did not take to send (replay.rs).
  String sendError(String e) => switch (e) {
    'URL' || 'URL has no host' => _s.urlWrong,
    'URL must start with http:// or https://' => _s.collErrUrl,
    'method' => _s.mockMethodInvalid,
    _ => _s.requestNotSent(e),
  };

  // Security findings (findings.dart).
  String get findings => _s.findings;
  String get findingsText => _s.findingsText;
  String get findingsNone => _s.findingsNone;
  String get findingsNoneText => _s.findingsNoneText;
  String get findingsHigh => _s.findingsHigh;
  String get findingsMedium => _s.findingsMedium;
  String get findingsLow => _s.findingsLow;
  String get findingsFalse => _s.findingsFalse;
  String get findingsSaveFalse => _s.findingsSaveFalse;
  String get findingsNoFalse => _s.findingsNoFalse;
  String get findingsOpen => _s.findingsOpen;
  String get findingsConfirmed => _s.findingsConfirmed;
  String get findingsNoOpen => _s.findingsNoOpen;
  String get findingsNoOpenText => _s.findingsNoOpenText;
  String get findingsNoConfirmed => _s.findingsNoConfirmed;
  String get findingsNoConfirmedText => _s.findingsNoConfirmedText;
  String get findingsNoFalseText => _s.findingsNoFalseText;
  String get finding => _s.finding;
  String get findingCheck => _s.findingCheck;
  String get findingConfirmed => _s.findingConfirmed;
  String get findingFalse => _s.findingFalse;
  String get findingWhy => _s.findingWhy;
  String get findingFix => _s.findingFix;
  String get findingRequests => _s.findingRequests;
  String get findingSave => _s.findingSave;
  String get findingSaved => _s.findingSaved;
  String get findingSavedText => _s.findingSavedText;
  String get findingsSaved => _s.findingsSaved;
  String get findingsSavedNone => _s.findingsSavedNone;
  String get findingsSavedNoneText => _s.findingsSavedNoneText;
  String get findingUnsaveTitle => _s.findingUnsaveTitle;
  String get findingUnsaveText => _s.findingUnsaveText;
  String get findingRequestHeader => _s.findingRequestHeader;
  String get findingResponseHeader => _s.findingResponseHeader;
  String get riskHigh => _s.riskHigh;
  String get riskMedium => _s.riskMedium;
  String get riskLow => _s.riskLow;
  String riskHighN(int n) => _s.riskHighN(n);
  String riskMediumN(int n) => _s.riskMediumN(n);
  String riskLowN(int n) => _s.riskLowN(n);
  String fdSecretSent(String name) => _s.fdSecretSent(name);
  String fdSecretAnswer(String name) => _s.fdSecretAnswer(name);
  String get fdSecretWhy => _s.fdSecretWhy;
  String get fdSecretFix => _s.fdSecretFix;
  String fdTokenElsewhere(String host) => _s.fdTokenElsewhere(host);
  String get fdTokenElsewhereWhy => _s.fdTokenElsewhereWhy;
  String get fdTokenElsewhereFix => _s.fdTokenElsewhereFix;
  String get fdPasswordUrl => _s.fdPasswordUrl;
  String get fdPasswordUrlWhy => _s.fdPasswordUrlWhy;
  String get fdPasswordUrlFix => _s.fdPasswordUrlFix;
  String get fdTokenUrl => _s.fdTokenUrl;
  String get fdTokenUrlWhy => _s.fdTokenUrlWhy;
  String get fdTokenUrlFix => _s.fdTokenUrlFix;
  String get fdCleartextLogin => _s.fdCleartextLogin;
  String get fdCleartextLoginWhy => _s.fdCleartextLoginWhy;
  String get fdCleartext => _s.fdCleartext;
  String get fdCleartextWhy => _s.fdCleartextWhy;
  String get fdPersonalClear => _s.fdPersonalClear;
  String get fdPersonalClearWhy => _s.fdPersonalClearWhy;
  String get rulesTitle => _s.rulesTitle;
  String get rulesBuiltin => _s.rulesBuiltin;
  String get rulesBuiltinNote => _s.rulesBuiltinNote;
  String get ruleNotReported => _s.ruleNotReported;
  String get rulesSearchHint => _s.rulesSearchHint;
  String get ruleDeleted => _s.ruleDeleted;
  String get ruleMakeOwn => _s.ruleMakeOwn;
  String get rulesNone => _s.rulesNone;
  String get rulesNoneText => _s.rulesNoneText;
  String get ruleAdd => _s.ruleAdd;
  String get ruleEdit => _s.ruleEdit;
  String get ruleTitleLabel => _s.ruleTitleLabel;
  String get ruleLevel => _s.ruleLevel;
  String get rulePatternKind => _s.rulePatternKind;
  String get ruleContains => _s.ruleContains;
  String get ruleRegex => _s.ruleRegex;
  String get ruleIgnoreCase => _s.ruleIgnoreCase;
  String get ruleWhere => _s.ruleWhere;
  String get ruleWhereHint => _s.ruleWhereHint;
  String get ruleWhereUrl => _s.ruleWhereUrl;
  String get ruleWhereReqHeader => _s.ruleWhereReqHeader;
  String get ruleWhereReqBody => _s.ruleWhereReqBody;
  String get ruleWhereRespHeader => _s.ruleWhereRespHeader;
  String get ruleWhereRespBody => _s.ruleWhereRespBody;
  String get ruleHost => _s.ruleHost;
  String get ruleMethod => _s.ruleMethod;
  String get ruleWhyLabel => _s.ruleWhyLabel;
  String get ruleFixLabel => _s.ruleFixLabel;
  String get ruleDelete => _s.ruleDelete;
  String get ruleNeedsPattern => _s.ruleNeedsPattern;
  String get rulesImport => _s.rulesImport;
  String get rulesExport => _s.rulesExport;
  String get rulesBadFile => _s.rulesBadFile;
  String get settingsRules => _s.settingsRules;
  String get settingsRulesText => _s.settingsRulesText;
  String rulesImported(int n) => _s.rulesImported(n);
  String get regexGroupUnclosed => _s.regexGroupUnclosed;
  String get regexGroupUnopened => _s.regexGroupUnopened;
  String get regexClassUnclosed => _s.regexClassUnclosed;
  String get regexNothingToRepeat => _s.regexNothingToRepeat;
  String get regexLookAround => _s.regexLookAround;
  String get regexBackReference => _s.regexBackReference;
  String get regexEscape => _s.regexEscape;
  String get regexTooBig => _s.regexTooBig;
  String regexBad(String reason) => _s.regexBad(reason);
  String regexAt(String what, int n) => _s.regexAt(what, n);
  String get rulesMine => _s.rulesMine;
  String rulesOnN(int n) => _s.rulesOnN(n);
  String rulesOffN(int n) => _s.rulesOffN(n);
  String rulesCount(int on, int n) => _s.rulesCount(on, n);
  String rulesShown(int n, int all) => _s.rulesShown(n, all);
  String rulesMoreN(int n) => _s.rulesMoreN(n);
  String get rulesSort => _s.rulesSort;
  String get rulesSortId => _s.rulesSortId;
  String get rulesSortName => _s.rulesSortName;
  String get rulesSortLevel => _s.rulesSortLevel;
  String ruleBasedOn(String id) => _s.ruleBasedOn(id);
  String get ruleBasedOnText => _s.ruleBasedOnText;
  String get ruleWordsHint => _s.ruleWordsHint;
  String get ruleNeedsTitle => _s.ruleNeedsTitle;
  String ruleBuiltinOn(String id) => _s.ruleBuiltinOn(id);
  String get ruleTurnOff => _s.ruleTurnOff;
  String get fdCleartextFix => _s.fdCleartextFix;
  String get fdJwtUnsigned => _s.fdJwtUnsigned;
  String fdJwtGuessable(String key) => _s.fdJwtGuessable(key);
  String get fdJwtForgeWhy => _s.fdJwtForgeWhy;
  String get fdJwtForgeFix => _s.fdJwtForgeFix;
  String fdJwtLong(int n) => _s.fdJwtLong(n);
  String get fdJwtForever => _s.fdJwtForever;
  String get fdJwtLongWhy => _s.fdJwtLongWhy;
  String get fdJwtLongFix => _s.fdJwtLongFix;
  String get fdPasswordAnswer => _s.fdPasswordAnswer;
  String get fdPasswordAnswerWhy => _s.fdPasswordAnswerWhy;
  String get fdPasswordAnswerFix => _s.fdPasswordAnswerFix;
  String fdClientTrusted(String field) => _s.fdClientTrusted(field);
  String get fdClientTrustedWhy => _s.fdClientTrustedWhy;
  String get fdClientTrustedFix => _s.fdClientTrustedFix;
  String fdObjectId(String name) => _s.fdObjectId(name);
  String get fdObjectIdWhy => _s.fdObjectIdWhy;
  String get fdObjectIdFix => _s.fdObjectIdFix;
  String fdSharedLogin(String login) => _s.fdSharedLogin(login);
  String get fdSharedLoginWhy => _s.fdSharedLoginWhy;
  String get fdSharedLoginFix => _s.fdSharedLoginFix;
  String get fdUrlPhone => _s.fdUrlPhone;
  String get fdUrlEmail => _s.fdUrlEmail;
  String get fdUrlPersonWhy => _s.fdUrlPersonWhy;
  String get fdUrlPersonFix => _s.fdUrlPersonFix;
  String get fdLookupPhone => _s.fdLookupPhone;
  String get fdLookupEmail => _s.fdLookupEmail;
  String get fdLookupWhy => _s.fdLookupWhy;
  String get fdLookupFix => _s.fdLookupFix;
  String fdServerError(String what) => _s.fdServerError(what);
  String get fdServerErrorWhy => _s.fdServerErrorWhy;
  String get fdServerErrorFix => _s.fdServerErrorFix;
  String get fdDatabase => _s.fdDatabase;
  String get fdDatabaseWhy => _s.fdDatabaseWhy;
  String get fdDatabaseFix => _s.fdDatabaseFix;
  String fdServerFile(String what) => _s.fdServerFile(what);
  String get fdServerFileWhy => _s.fdServerFileWhy;
  String get fdServerFileFix => _s.fdServerFileFix;
  String get fdJavaObject => _s.fdJavaObject;
  String get fdJavaObjectWhy => _s.fdJavaObjectWhy;
  String get fdJavaObjectFix => _s.fdJavaObjectFix;
  String get fdInternal => _s.fdInternal;
  String get fdInternalWhy => _s.fdInternalWhy;
  String get fdInternalFix => _s.fdInternalFix;
  String fdVersion(String version) => _s.fdVersion(version);
  String get fdVersionWhy => _s.fdVersionWhy;
  String get fdVersionFix => _s.fdVersionFix;
  String get fdCard => _s.fdCard;
  String get fdCardWhy => _s.fdCardWhy;
  String get fdCardFix => _s.fdCardFix;
  String get fdTrackerEmail => _s.fdTrackerEmail;
  String get fdTrackerPhone => _s.fdTrackerPhone;
  String get fdTrackerLocation => _s.fdTrackerLocation;
  String get fdTrackerIban => _s.fdTrackerIban;
  String get fdTrackerWhy => _s.fdTrackerWhy;
  String get fdTrackerFix => _s.fdTrackerFix;
}
