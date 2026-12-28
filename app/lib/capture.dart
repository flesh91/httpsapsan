import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show min;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding, WidgetsBindingObserver;
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' as frb;

import 'app_trust.dart';
import 'findings.dart';
import 'host.dart';
import 'intercept.dart';
import 'l10n.dart';
import 'mock.dart';
import 'root.dart';
import 'src/rust/api.dart' as core;
import 'src/rust/api/model.dart';
import 'theme.dart';
import 'update_download.dart';
import 'updates.dart';

/// User settings kept in the app's files.
/// [j]'s value for [key] when it has the default's type, else the default.
T _v<T>(Map<String, dynamic> j, String key, T def) {
  final v = j[key];
  return v is T ? v : def;
}

List<String> _list(Map<String, dynamic> j, String key) {
  final v = j[key];
  return v is List ? [for (final e in v) if (e is String) e] : <String>[];
}

/// Services that check the certificate they are shown and refuse a decrypted connection, after which
/// the app sends none of its own requests; there is nothing of the app's to read in them anyway.
/// They start on the list of hosts never to decrypt, where they can be seen and taken off.
const attestationHosts = ['*.approov.io', '*.approovr.io', '*.approoval.com'];

class AppSettings {
  AppSettings({
    this.onlyApps = const [],
    this.captureWholePhone = false,
    this.bypassHosts = attestationHosts,
    this.decryptTls = true,
    this.autoBypass = true,
    this.blockQuic = true,
    this.upstreamInsecure = false,
    this.bodyLimitMb = 16,
    this.language = 'system',
    this.theme = 'system',
    this.blur = true,
    this.floating = true,
    this.scopeHosts = const [],
    this.scopeOnly = false,
    this.keepHistory = true,
    this.findProblems = true,
    this.firstRunDone = false,
    this.vpnAgreed,
    this.groupByHost = false,
    this.desktopMode = false,
    this.desktopWifi = false,
    this.desktopPort = 8899,
    this.desktopAutoOff = true,
    this.bodyWrap = true,
    this.caNoteDismissed,
    this.updateCheck,
    this.interceptRules = const [],
    this.holdNotify = false,
    this.interceptTimeoutS = interceptDefaultTimeoutS,
    this.interceptAutoAction = AutoAction.forward,
  });

  /// Capture only these packages. Empty means nothing is picked: capture does not start unless
  /// [captureWholePhone] was chosen.
  List<String> onlyApps;

  /// The user chose to capture every app of the phone. Exclusive with [onlyApps]: turning it on
  /// clears the list, adding an app turns it off. Off by default, also for settings saved before
  /// it existed, so an empty list from then no longer means every app by itself.
  bool captureWholePhone;

  /// Whether Start has something to capture: picked apps, or the whole phone chosen on purpose.
  bool get hasScope => captureWholePhone || onlyApps.isNotEmpty;

  /// Adds [package] to the apps to capture; that ends the whole-phone choice.
  void addApp(String package) {
    if (!onlyApps.contains(package)) onlyApps = [...onlyApps, package];
    captureWholePhone = false;
  }

  /// Puts [package] back at [index] (an Undo of its removal); like [addApp], that ends a
  /// whole-phone choice made meanwhile, so the two never hold at once.
  void restoreApp(String package, int index) {
    final list = [...onlyApps]..remove(package);
    list.insert(index.clamp(0, list.length), package);
    onlyApps = list;
    captureWholePhone = false;
  }

  /// Whether an Undo of removing the whole phone may bring it back: only while nothing was
  /// picked meanwhile. Apps picked since are a newer choice, and dropping them silently would
  /// skip the question that turning the whole phone on asks over a non-empty list.
  bool get canRestoreWholePhone => !captureWholePhone && onlyApps.isEmpty;

  /// Captures every app of the phone: the picked list goes.
  void chooseWholePhone() {
    captureWholePhone = true;
    onlyApps = [];
  }

  List<String> bypassHosts;
  bool decryptTls;
  bool autoBypass;
  bool blockQuic;
  bool upstreamInsecure;
  int bodyLimitMb;
  /// "system", "en" or "uk".
  String language;

  /// The name of a ThemeChoice.
  String theme;

  /// [blurOn].
  bool blur;
  bool floating;
  /// Hosts of interest; with [scopeOnly] the rest is neither decrypted nor recorded. A filter, so
  /// it lasts as long as the others: written down only for a UI made anew while capture runs
  /// ([CaptureController.forgetSelectedHosts]).
  List<String> scopeHosts;
  bool scopeOnly;
  /// The core keeps the requests on disk: the list is there again after the app was closed.
  bool keepHistory;
  /// The core looks for security problems in what is captured.
  bool findProblems;
  /// Permissions were offered on the first start.
  bool firstRunDone;
  /// The answer to what the capture does with the traffic (WelcomeScreen); null: not asked, by a
  /// version that did not ask yet.
  bool? vpnAgreed;
  /// Capture may start without asking first.
  bool get mayCapture => vpnAgreed ?? firstRunDone;
  /// The list shows hosts first; a host opens its requests.
  bool groupByHost;
  /// A web server shows the flows in a desktop browser, with or without capture.
  bool desktopMode;
  /// The desktop mode listens on the phone's Wi-Fi address instead of localhost (USB, adb forward).
  bool desktopWifi;
  int desktopPort;
  /// The desktop mode turns itself off after an hour nobody used it.
  bool desktopAutoOff;
  /// The certificate state (caTrustKey) the user-store note was closed for: it stays closed
  /// until the state changes.
  String? caNoteDismissed;
  /// Ask GitHub for new versions (updates.dart); null until the user said yes or no.
  bool? updateCheck;
  /// Long lines of a body wrap to their indent; off, the body scrolls sideways.
  bool bodyWrap;
  /// Intercept rules, the decision time and what happens when it runs out. The switch is not
  /// kept: Stop turns it off.
  List<InterceptRule> interceptRules;
  /// Held requests pop up in a notification with their buttons, not in the floating window.
  bool holdNotify;
  int interceptTimeoutS;
  AutoAction interceptAutoAction;

  Map<String, dynamic> toJson() => {
        'onlyApps': onlyApps,
        'captureWholePhone': captureWholePhone,
        'bypassHosts': bypassHosts,
        // The list above has had [attestationHosts] put on it: taken off since, they stay off.
        'attestationHostsAdded': true,
        'decryptTls': decryptTls,
        'autoBypass': autoBypass,
        'blockQuic': blockQuic,
        'upstreamInsecure': upstreamInsecure,
        'bodyLimitMb': bodyLimitMb,
        'language': language,
        'theme': theme,
        'blur': blur,
        'floating': floating,
        'scopeHosts': scopeHosts,
        'scopeOnly': scopeOnly,
        'keepHistory': keepHistory,
        'findProblems': findProblems,
        'firstRunDone': firstRunDone,
        'vpnAgreed': vpnAgreed,
        'groupByHost': groupByHost,
        'desktopMode': desktopMode,
        'desktopWifi': desktopWifi,
        'desktopPort': desktopPort,
        'desktopAutoOff': desktopAutoOff,
        'caNoteDismissed': caNoteDismissed,
        'updateCheck': updateCheck,
        'bodyWrap': bodyWrap,
        'interceptRules': [for (final r in interceptRules) ruleToJson(r)],
        'holdNotify': holdNotify,
        'interceptTimeoutS': interceptTimeoutS,
        'interceptAutoAction': interceptAutoAction.name,
      };

  /// Each field on its own: one value of an unexpected type keeps its default instead of losing
  /// every other setting.
  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        onlyApps: _list(j, 'onlyApps'),
        // The two are exclusive; should a file hold both, the picked apps win, as Start uses them.
        captureWholePhone: _v(j, 'captureWholePhone', false) && _list(j, 'onlyApps').isEmpty,
        bypassHosts: [
          ..._list(j, 'bypassHosts'),
          if (!_v(j, 'attestationHostsAdded', false))
            for (final h in attestationHosts)
              if (!_list(j, 'bypassHosts').contains(h)) h,
        ],
        decryptTls: _v(j, 'decryptTls', true),
        autoBypass: _v(j, 'autoBypass', true),
        blockQuic: _v(j, 'blockQuic', true),
        upstreamInsecure: _v(j, 'upstreamInsecure', false),
        bodyLimitMb: _v(j, 'bodyLimitMb', 16),
        language: _v(j, 'language', 'system'),
        theme: _v(j, 'theme', 'system'),
        blur: _v(j, 'blur', true),
        floating: _v(j, 'floating', true),
        scopeHosts: _list(j, 'scopeHosts'),
        scopeOnly: _v(j, 'scopeOnly', false),
        keepHistory: _v(j, 'keepHistory', true),
        findProblems: _v(j, 'findProblems', true),
        firstRunDone: _v(j, 'firstRunDone', false),
        vpnAgreed: _v<bool?>(j, 'vpnAgreed', null),
        groupByHost: _v(j, 'groupByHost', false),
        desktopMode: _v(j, 'desktopMode', false),
        desktopWifi: _v(j, 'desktopWifi', false),
        desktopPort: _v(j, 'desktopPort', 8899),
        desktopAutoOff: _v(j, 'desktopAutoOff', true),
        caNoteDismissed: j['caNoteDismissed'] is String ? j['caNoteDismissed'] as String : null,
        updateCheck: _v<bool?>(j, 'updateCheck', null),
        bodyWrap: _v(j, 'bodyWrap', true),
        interceptRules: rulesFromJson(j['interceptRules']),
        holdNotify: _v(j, 'holdNotify', false),
        interceptTimeoutS: _v(j, 'interceptTimeoutS', interceptDefaultTimeoutS).clamp(interceptMinTimeoutS, interceptMaxTimeoutS),
        interceptAutoAction: autoActionFromName(j['interceptAutoAction']),
      );

  CoreSettings toCore() => CoreSettings(
        bodyLimit: bodyLimitMb * 1024 * 1024,
        bypassHosts: bypassHosts,
        upstreamInsecure: upstreamInsecure,
        decryptTls: decryptTls,
        autoBypass: autoBypass,
        blockQuic: blockQuic,
        scopeHosts: scopeHosts,
        scopeOnly: scopeOnly,
        keepHistory: keepHistory,
        findProblems: findProblems,
      );
}

/// What the traffic list shows, and only it: the Hosts section and Analytics have a [HostFilter]
/// each. Empty sets mean "any".
class FlowFilter {
  final Set<String> status = {}; // 2xx 3xx 4xx 5xx error
  final Set<String> hosts = {};
  final Set<String> apps = {};
  final Set<String> protocols = {};
  Set<String> methods = {};
  Set<String> types = {}; // json html image text other
  bool onlyPinned = false;
  bool hideTunnels = false;
  /// Only requests with a security finding.
  bool onlyFindings = false;
  bool onlyScope = false;
  List<String> scope = const [];

  int get active =>
      status.length +
      methods.length +
      types.length +
      hosts.length +
      apps.length +
      protocols.length +
      (onlyPinned ? 1 : 0) +
      (hideTunnels ? 1 : 0) +
      (onlyFindings ? 1 : 0) +
      (onlyScope ? 1 : 0);

  /// Same rules as the core: `*` globs; a plain name also covers its subdomains.
  static bool inScope(String host, List<String> scope) {
    final h = host.toLowerCase();
    for (final raw in scope) {
      final p = raw.trim().toLowerCase();
      if (p.isEmpty) continue;
      if (!p.contains('*')) {
        if (h == p || h.endsWith('.$p')) return true;
        continue;
      }
      final re = RegExp('^${p.split('*').map(RegExp.escape).join('.*')}\$');
      if (re.hasMatch(h)) return true;
    }
    return false;
  }

  FlowFilter copy() => FlowFilter()..assign(this);

  void assign(FlowFilter o) {
    status..clear()..addAll(o.status);
    hosts..clear()..addAll(o.hosts);
    apps..clear()..addAll(o.apps);
    protocols..clear()..addAll(o.protocols);
    methods = {...o.methods};
    types = {...o.types};
    onlyPinned = o.onlyPinned;
    hideTunnels = o.hideTunnels;
    onlyFindings = o.onlyFindings;
    onlyScope = o.onlyScope;
    scope = o.scope;
  }

  void reset() {
    status.clear();
    methods.clear();
    types.clear();
    onlyPinned = false;
    hideTunnels = false;
    onlyFindings = false;
    hosts.clear();
    apps.clear();
    protocols.clear();
    onlyScope = false;
  }

  static String typeOf(FlowSummary f) {
    final ct = (f.contentType ?? '').toLowerCase();
    if (ct.contains('json')) return 'json';
    if (ct.contains('html')) return 'html';
    if (ct.startsWith('image/')) return 'image';
    if (ct.startsWith('text/') || ct.contains('xml') || ct.contains('javascript')) return 'text';
    return 'other';
  }

  static String statusOf(FlowSummary f) {
    if (f.state == 'error') return 'error';
    final s = f.status ?? 0;
    if (s >= 500) return '5xx';
    if (s >= 400) return '4xx';
    if (s >= 300) return '3xx';
    if (s >= 200) return '2xx';
    return 'other';
  }

  bool matches(FlowSummary f) {
    final http = f.method.isNotEmpty;
    if (hideTunnels && !http) return false;
    if (onlyPinned && !f.pinned) return false;
    if (onlyFindings && f.risk == null) return false;
    if (hosts.isNotEmpty && !hosts.contains(f.host)) return false;
    if (apps.isNotEmpty && !apps.contains(f.app?.package)) return false;
    if (protocols.isNotEmpty && !protocols.contains(f.protocol)) return false;
    if (onlyScope && !inScope(f.host, scope)) return false;
    if (status.isNotEmpty && !status.contains(statusOf(f))) return false;
    if (methods.isNotEmpty && !methods.contains(f.method.toUpperCase())) return false;
    if (types.isNotEmpty && (!http || !types.contains(typeOf(f)))) return false;
    return true;
  }
}

/// One host in the grouped list.
class HostGroup {
  HostGroup(this.host);
  final String host;
  int count = 0;
  int ok = 0, redirect = 0, client = 0, server = 0, errors = 0, other = 0;
  int bytes = 0;
  int lastMs = 0;
  bool pinned = false;
  bool decrypted = false;
  final Set<String> apps = {};
  /// Connections the app refused because of the HttpSapsan certificate (then tunnelled).
  int rejected = 0;
  /// Flows per protocol ("HTTP/2", "HTTP/1.1", "TLS tunnel"...).
  final Map<String, int> protocols = {};

  /// Connections whose server could not be reached, and the others. One still being made counts as
  /// neither: it may fail yet.
  int unreachable = 0, reached = 0;

  /// The server failed every time, so there was nothing to decrypt: no certificate would change that.
  bool get failed => !decrypted && unreachable > 0 && reached == 0;

  /// Nothing but where the connections went and how much went through.
  bool get metadataOnly => !decrypted && !failed;

  /// Not decrypted, and TLS: what the certificate (or a pinning app) decides. A host spoken to
  /// over plain TCP is not decrypted either, but no certificate would change that.
  bool get encryptedOnly => metadataOnly && (rejected > 0 || protocols.keys.any((p) => p.startsWith('TLS')));

  /// Requests per endpoint: method and path without the query.
  final Map<(String, String), int> endpoints = {};

  /// Endpoints, the busiest first.
  List<(String method, String path, int count)> get endpointList => [
        for (final e in endpoints.entries) (e.key.$1, e.key.$2, e.value),
      ]..sort((a, b) => b.$3 != a.$3 ? b.$3.compareTo(a.$3) : a.$2.compareTo(b.$2));

  /// The host has a request of this status class ("2xx"... "5xx", "error").
  bool hasStatus(String cls) => switch (cls) {
        '2xx' => ok > 0,
        '3xx' => redirect > 0,
        '4xx' => client > 0,
        '5xx' => server > 0,
        'error' => errors > 0,
        _ => other > 0,
      };
}

/// The filter of the Hosts section, apart from its search and chips, and that of Analytics: by
/// app, by host, by status class, by protocol. Each section has its own instance, so a choice
/// in one changes nothing in the others. Empty sets mean "any"; a host passes a set when any of
/// its requests does.
class HostFilter {
  final Set<String> apps = {};
  final Set<String> hosts = {};
  final Set<String> status = {}; // 2xx 3xx 4xx 5xx error
  final Set<String> protocols = {};

  int get active => apps.length + hosts.length + status.length + protocols.length;

  HostFilter copy() => HostFilter()..assign(this);

  void assign(HostFilter o) {
    apps..clear()..addAll(o.apps);
    hosts..clear()..addAll(o.hosts);
    status..clear()..addAll(o.status);
    protocols..clear()..addAll(o.protocols);
  }

  void reset() {
    apps.clear();
    hosts.clear();
    status.clear();
    protocols.clear();
  }

  bool matches(HostGroup g) {
    if (apps.isNotEmpty && !g.apps.any(apps.contains)) return false;
    if (hosts.isNotEmpty && !hosts.contains(g.host)) return false;
    if (status.isNotEmpty && !status.any(g.hasStatus)) return false;
    if (protocols.isNotEmpty && !g.protocols.keys.any(protocols.contains)) return false;
    return true;
  }

  /// The same filter over single requests (Analytics).
  bool matchesFlow(FlowSummary f) {
    if (apps.isNotEmpty && !apps.contains(f.app?.package)) return false;
    if (hosts.isNotEmpty && !hosts.contains(f.host)) return false;
    if (status.isNotEmpty && !status.contains(FlowFilter.statusOf(f))) return false;
    if (protocols.isNotEmpty && !protocols.contains(f.protocol)) return false;
    return true;
  }
}

/// The latest HTTP request of every endpoint of [host] (method and path without the query), in the
/// order the endpoints were first seen. WebSockets and tunnels are not requests to keep.
List<FlowSummary> latestPerEndpoint(Iterable<FlowSummary> flows, String host) => {
      for (final f in flows)
        if (f.host == host && f.method.isNotEmpty && f.method != 'CONNECT' && f.protocol != 'WebSocket')
          (f.method, f.scheme, f.port, endpointPath(f.path)): f,
    }.values.toList();

/// A request's path without its query, as endpoints are grouped.
String endpointPath(String path) {
  final q = path.indexOf('?');
  final p = q < 0 ? path : path.substring(0, q);
  return p.isEmpty ? '/' : p;
}

/// What a search over addresses looks for: a pasted one goes without its scheme and fragment, which
/// no row has.
String searchedFor(String query) {
  final q = query.trim().toLowerCase();
  final scheme = RegExp(r'^[a-z][a-z0-9+.\-]*://').firstMatch(q);
  return scheme == null ? q : q.substring(scheme.end).split('#').first;
}

/// [searchedFor] for the hosts: they are listed without ports, their endpoints without queries.
String hostSearchedFor(String query) {
  var q = searchedFor(query);
  final cut = q.indexOf('?');
  if (cut > 0) q = q.substring(0, cut);
  q = q.replaceFirstMapped(RegExp(r'^([^/:\s]+):\d+(?=/|$)'), (m) => m[1]!);
  return q.length > 1 && q.indexOf('/') == q.length - 1 ? q.substring(0, q.length - 1) : q;
}

/// [s] with its percent encoding read, as the details show it; bytes that are not text stay.
String _readable(String s) => s.replaceAll('+', ' ').replaceAllMapped(RegExp('(?:%[0-9a-fA-F]{2})+'), (m) {
      try {
        return Uri.decodeComponent(m[0]!);
      } catch (_) {
        return m[0]!;
      }
    });

/// Whether [text] has [q] (from [searchedFor]), either of them encoded or as people read it.
bool searchFinds(String text, String q) {
  if (text.toLowerCase().contains(q)) return true;
  final readable = _readable(text).toLowerCase();
  return readable.contains(q) || readable.contains(_readable(q).toLowerCase());
}

/// How long the core tries to reach a server (proxy.rs CONNECT_TIMEOUT): a connection open for
/// longer has reached it.
const _connectTimeoutMs = 15 * 1000;

/// [flows] grouped by host, the most recently active host first.
List<HostGroup> groupByHost(Iterable<FlowSummary> flows) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final m = <String, HostGroup>{};
  for (final f in flows) {
    final g = m.putIfAbsent(f.host, () => HostGroup(f.host));
    g.count++;
    switch (FlowFilter.statusOf(f)) {
      case '2xx':
        g.ok++;
      case '3xx':
        g.redirect++;
      case '4xx':
        g.client++;
      case '5xx':
        g.server++;
      case 'error':
        g.errors++;
      default:
        g.other++;
    }
    g.bytes += (f.responseSize + f.requestSize).toInt();
    if (f.startedMs.toInt() > g.lastMs) g.lastMs = f.startedMs.toInt();
    if (f.pinned) g.pinned = true;
    if (f.method.isNotEmpty) {
      g.decrypted = true;
      g.endpoints.update((f.method, endpointPath(f.path)), (v) => v + 1, ifAbsent: () => 1);
    }
    if (f.app != null) g.apps.add(f.app!.package);
    if (f.protocol.isNotEmpty) g.protocols.update(f.protocol, (v) => v + 1, ifAbsent: () => 1);
    if (isUnreachable(f.error)) {
      g.unreachable++;
    } else if (f.state != 'active' || now - f.startedMs.toInt() > _connectTimeoutMs) {
      g.reached++;
    }
    if (isCertRejection(f.error)) g.rejected++;
  }
  return m.values.toList()..sort((a, b) => b.lastMs.compareTo(a.lastMs));
}

class CaptureController extends ChangeNotifier with WidgetsBindingObserver {
  final List<FlowSummary> _flows = [];
  final Map<int, int> _index = {};
  StreamSubscription<core.FlowBatch>? _sub;
  late String _filesDir;

  bool running = false;
  bool busy = false;
  String? lastError;

  /// When the running capture started (for the session timer on the overview); null while
  /// stopped, or when the UI came back to a capture whose start was not written down.
  DateTime? runningSince;

  /// True while [restartIfRunning] stops capture and starts it again with a new app list: the
  /// session goes on, so the UI keeps its running form instead of flashing the stopped one.
  bool restarting = false;
  DateTime? _restartSince;

  /// A session is on: capture runs, or is being restarted with a new app list.
  bool get sessionOn => running || restarting;

  /// The session's start, kept through a restart (when [runningSince] is briefly null).
  DateTime? get sessionSince => runningSince ?? (restarting ? _restartSince : null);

  /// Whether HttpSapsan may use root. Having su is not enough: it becomes granted only after
  /// the user asked for root ([requestRoot]).
  RootState root = RootState.absent;
  /// The root manager is being asked.
  bool rootAsking = false;

  /// Asks the root manager for root (`su -c id`). Only on a user action: it may show a prompt.
  Future<RootState> requestRoot() async {
    if (!rootBuild || rootAsking) return root;
    rootAsking = true;
    notifyListeners();
    try {
      root = await Host.requestRoot();
    } catch (e) {
      debugPrint('root: $e');
    } finally {
      rootAsking = false;
      notifyListeners();
    }
    return root;
  }

  /// A kept grant stopped working (su is gone or refuses).
  void _rootChanged(RootState state) {
    if (!rootBuild || state == root) return;
    root = state;
    notifyListeners();
  }

  /// Per app: whether it accepts a certificate the user installed, as last told; null when the app
  /// could not be read.
  final Map<String, AppForecast?> forecasts = {};

  /// The forecast says what will be decrypted: not with the certificate in the system store or with
  /// root, where it depends on other things, nor with decryption off or every connection tried (the
  /// core's rule is would_refuse in proxy.rs).
  bool get forecastApplies =>
      !trust.system && root != RootState.granted && settings.decryptTls && settings.autoBypass;

  /// Finds out what [packages] accept, a few at a time, so a long list fills in as it goes. Asks
  /// again about known apps, since they get updated: the host answers for unchanged ones at once.
  Future<void> checkForecasts(Iterable<String> packages) async {
    final ask = packages.toSet().toList();
    for (var i = 0; i < ask.length; i += 24) {
      final part = ask.sublist(i, min(i + 24, ask.length));
      try {
        final found = await Host.userCaTrust(part);
        for (final p in part) {
          forecasts[p] = parseForecast(found[p] ?? '');
        }
      } catch (e) {
        debugPrint('forecast: $e');
        return;
      }
      notifyListeners();
    }
  }

  CaInfo? ca;
  ({bool user, bool system}) trust = (user: false, system: false);

  /// Android 17 does not know the transparency logs of this phone: apps built for it refuse the CA
  /// even from the system store, until it is installed again.
  bool logsMissing = false;
  AppSettings settings = AppSettings();

  String query = '';
  final FlowFilter filter = FlowFilter();

  void filterChanged() => notifyListeners();

  /// The Hosts section's search and filter, and the filter of Analytics, apart from the traffic
  /// list's: kept here, as the home screen may be built anew while the session goes on.
  String hostQuery = '';
  final HostFilter hostFilter = HostFilter();
  final HostFilter analyticsFilter = HostFilter();

  /// Drops the Hosts section's search and filter: the overview opens it on every host of a kind.
  void showAllHosts() {
    hostQuery = '';
    hostFilter.reset();
    notifyListeners();
  }

  void setHostQuery(String q) {
    if (q == hostQuery) return;
    hostQuery = q;
    notifyListeners();
  }

  /// The traffic list's filters or search narrow it down.
  bool get trafficFiltered => filter.active > 0 || query.trim().isNotEmpty;

  /// Drops the traffic list's filters and search: "View all" from the overview.
  void showAllTraffic() {
    filter.reset();
    query = '';
    notifyListeners();
  }

  /// "Reset" of the traffic's filters: with them go the selected hosts and the capture kept to
  /// them, which are chosen in the same window.
  void resetTrafficFilters() {
    filter.reset();
    if (settings.scopeHosts.isNotEmpty || settings.scopeOnly) unawaited(_dropSelectedHosts());
    notifyListeners();
  }

  /// Distinct hosts seen, most requests first.
  List<(String, int)> hostCounts() {
    final m = <String, int>{};
    for (final f in _flows) {
      m[f.host] = (m[f.host] ?? 0) + 1;
    }
    final list = m.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
    return list;
  }

  /// The apps each host was seen from, for as long as the app is open: requests may be deleted
  /// before the app they came from is taken off.
  final Map<String, Set<String>> _hostApps = {};

  void _noteHostApp(FlowSummary f) {
    final app = f.app?.package;
    if (app != null) (_hostApps[f.host] ??= {}).add(app);
  }

  /// What [_dropFilters] took, to put back on Undo: by app, while its Undo is offered.
  final Map<String, void Function(AppSettings s)> _droppedFilters = {};

  /// Takes the hosts [gone] picks, and [package], off the filters of every section and off the
  /// selected hosts in [s]. Returns what puts them back, beside whatever was chosen meanwhile.
  void Function(AppSettings s) _dropFilters(AppSettings s, bool Function(String host) gone, {String? package}) {
    final undo = <void Function()>[];
    void drop(Set<String> set, bool Function(String) test) {
      final taken = set.where(test).toSet();
      set.removeAll(taken);
      undo.add(() => set.addAll(taken));
    }

    for (final hosts in [filter.hosts, hostFilter.hosts, analyticsFilter.hosts]) {
      drop(hosts, gone);
    }
    for (final apps in [filter.apps, hostFilter.apps, analyticsFilter.apps]) {
      drop(apps, (a) => a == package);
    }
    final taken = s.scopeHosts.where(gone).toList();
    final scopeOnly = s.scopeOnly, onlyScope = filter.onlyScope;
    s.scopeHosts = s.scopeHosts.where((h) => !gone(h)).toList();
    // With no host left there is nothing to keep to.
    if (s.scopeHosts.isEmpty) s.scopeOnly = filter.onlyScope = false;
    filter.scope = s.scopeHosts;
    return (s) {
      for (final u in undo) {
        u();
      }
      if (taken.isEmpty) return;
      // Hosts selected since are a newer choice, with its own switches.
      if (s.scopeHosts.isEmpty) {
        s.scopeOnly = scopeOnly;
        filter.onlyScope = onlyScope;
      }
      s.scopeHosts = {...s.scopeHosts, ...taken}.toList();
      filter.scope = s.scopeHosts;
    };
  }

  /// Takes [package] off the apps to capture, and with it what the filters had of it: itself and
  /// the hosts only it was seen on. A host left selected would keep the other apps' requests out
  /// of the list. An Undo ([restoreScopeApp], or the app picked again) puts them back.
  Future<void> removeScopeApp(String package) => updateSettings((s) {
        s.onlyApps = [...s.onlyApps]..remove(package);
        _droppedFilters[package] = _dropFilters(
          s,
          (h) => s.onlyApps.isEmpty || ((_hostApps[h]?.contains(package) ?? false) && !_hostApps[h]!.any(s.onlyApps.contains)),
          package: package,
        );
      });

  /// Undo of [removeScopeApp]: the app at [index] again, its requests and its filters.
  Future<void> restoreScopeApp(String package, int index) {
    restoreAppFlows(package);
    return updateSettings((s) {
      s.restoreApp(package, index);
      _droppedFilters.remove(package)?.call(s);
    });
  }

  /// Ends the whole-phone choice, and with it every host chosen in the filters. Returns the Undo
  /// of the filters.
  Future<Future<void> Function()> removeWholePhone() async {
    late void Function(AppSettings s) back;
    await updateSettings((s) {
      s.captureWholePhone = false;
      back = _dropFilters(s, (_) => true);
    });
    return () => updateSettings(back);
  }

  /// HttpSapsan opened anew: no selected hosts from the last time, like every other filter. While
  /// capture runs only the UI was gone, and the choice stays.
  Future<void> forgetSelectedHosts() async {
    if (running || (settings.scopeHosts.isEmpty && !settings.scopeOnly)) return;
    await _dropSelectedHosts();
  }

  Future<void> _dropSelectedHosts() => updateSettings((s) {
        s.scopeHosts = [];
        s.scopeOnly = filter.onlyScope = false;
        filter.scope = s.scopeHosts;
      });

  Future<void> addToScope(String host) => updateSettings((s) {
        if (!s.scopeHosts.contains(host)) s.scopeHosts = [...s.scopeHosts, host];
      });

  /// Pins at once in the list; the core catches up in the background.
  Future<void> pin(int id, bool pinned) {
    final at = _index[id];
    if (at != null) {
      final f = _flows[at];
      _flows[at] = FlowSummary(
        id: f.id,
        startedMs: f.startedMs,
        protocol: f.protocol,
        scheme: f.scheme,
        method: f.method,
        host: f.host,
        port: f.port,
        path: f.path,
        status: f.status,
        contentType: f.contentType,
        requestSize: f.requestSize,
        responseSize: f.responseSize,
        durationMs: f.durationMs,
        state: f.state,
        error: f.error,
        app: f.app,
        pinned: pinned,
        tag: f.tag,
        hold: f.hold,
        mock: f.mock,
        risk: f.risk,
      );
      notifyListeners();
    }
    return core.pinFlow(id: id, pinned: pinned);
  }

  List<FlowSummary> get all => _flows;

  List<FlowSummary>? _visible;

  List<HostGroup>? _sessionGroups;

  /// Every flow of the session grouped by host, whatever the traffic list's filters and search:
  /// the Hosts section and the overview count these.
  List<HostGroup> get sessionHostGroups => _sessionGroups ??= groupByHost(sessionFlows);

  /// Every flow except those swiped away, alone or with their host or app, whose Undo is still
  /// offered.
  List<FlowSummary> get sessionFlows => hasHiddenFlows ? [for (final f in _flows) if (!_hidden(f)) f] : _flows;

  /// Hidden while a snack bar offers Undo: a swiped request, and the unpinned requests of a swiped
  /// host or of an app taken out of the list (pinned ones stay after the deletion too).
  bool _hidden(FlowSummary f) =>
      _hiddenFlows.contains(f.id.toInt()) ||
      (!f.pinned && (_hiddenHosts.contains(f.host) || (f.app != null && _hiddenApps.containsKey(f.app!.package))));

  /// Shows [flows] as if the core had sent them, for widget tests that run without the core.
  @visibleForTesting
  void debugSetFlows(List<FlowSummary> flows) {
    // A fresh list: nothing of an earlier test's swipes stays hidden.
    _hiddenFlows.clear();
    _hiddenHosts.clear();
    _hiddenApps.clear();
    _droppedFilters.clear();
    _hostApps.clear();
    flows.forEach(_noteHostApp);
    _flows
      ..clear()
      ..addAll(flows);
    _index
      ..clear()
      ..addAll({for (var i = 0; i < _flows.length; i++) _flows[i].id.toInt(): i});
    notifyListeners();
  }

  /// Any change (new flows, filters, search) drops the cached filtered list.
  @override
  void notifyListeners() {
    _visible = null;
    _sessionGroups = null;
    super.notifyListeners();
  }

  /// Filtered list, computed once per change rather than on every rebuild.
  List<FlowSummary> get visible => _visible ??= _computeVisible();

  List<FlowSummary> _computeVisible() {
    final q = searchedFor(query);
    return _flows.where((f) {
      if (_hidden(f)) return false;
      if (!filter.matches(f)) return false;
      if (q.isEmpty) return true;
      return searchFinds('${f.method} ${f.host}${f.path} ${f.status ?? ''} ${f.app?.label ?? ''} ${f.protocol}', q) ||
          // An address copied with its port.
          (q.contains(':') && searchFinds('${f.host}:${f.port}${f.path}', q));
    }).toList();
  }

  Future<void> init() async {
    _filesDir = await Host.filesDir();
    // First of all: whatever sees the core ready (the first run check waits for [ca]) must see the
    // saved settings too, not the defaults, which it would then write over them.
    await loadSettings(_filesDir);
    ca = await core.coreInit(dataDir: _filesDir);
    // Neither runs su: the root state is the one last asked for, or whether su exists at all.
    if (rootBuild) {
      root = await Host.rootState();
    }
    unawaited(checkForecasts(settings.onlyApps));
    await _pushSettings();
    _sub = core.flowUpdates().listen(_onBatch);
    running = core.isCapturing() && await Host.vpnRunning();
    if (running) {
      runningSince = await _readSince();
      // Most likely the list the running VPN was started with.
      _startedApps = [...settings.onlyApps];
    }
    await forgetSelectedHosts();
    await _initIntercept();
    await refreshMocks();
    Host.onEvents(
      captureStopped: () {
        running = false;
        runningSince = null;
        unawaited(_interceptOff());
        notifyListeners();
      },
      pipChanged: (v) {
        pip = v;
        // A window that opens again starts on the screen.
        pipStashed = false;
        _syncHeartbeat();
        notifyListeners();
      },
      pipStashed: setPipStashed,
      pipAction: onPipAction,
      desktopStopped: () => _desktop(_refreshDesktop),
      openDesktop: _openDesktopIfAsked,
      openHold: openHoldIfAsked,
      rootChanged: rootBuild ? _rootChanged : (_) {},
    );
    await _desktop(() async {
      // A server still running from before (the service kept the process alive while the UI was
      // gone) is kept, with its code and sessions; a stop made meanwhile turns the setting off.
      desktop = await core.desktopInfo();
      await _applyDesktopOff();
      await _syncDesktop();
    });
    await _openDesktopIfAsked();
    await openHoldIfAsked();
    await refreshTrust();
    await refreshPrivateDns();
    await refreshFindings();
    notifyListeners();
    await _startUpdates().catchError((Object e) => debugPrint('updates: $e'));
  }

  /// New versions of the app.
  // Tests put their own in place of these.
  UpdateChecker updates = UpdateChecker();
  UpdateDownload updateDownload = UpdateDownload();
  Timer? _updatesTimer;

  /// Looks for a new version now and then for as long as the app is open or captures. It asks far
  /// more often than there is something to do: [UpdateChecker.check] knows when the hour is over.
  Future<void> _startUpdates() async {
    // Settings show it in every build.
    final version = updates.version = await Host.version();
    notifyListeners();
    if (!updatesBuild || version == null) return;
    updates.addListener(notifyListeners);
    updates.allowed = settings.updateCheck ?? false;
    await updates.load(_filesDir, version);
    _updatesTimer = Timer.periodic(const Duration(minutes: 5), (_) => checkForUpdate());
    checkForUpdate();
    if (apkUpdates) await updateDownload.load(_filesDir, version);
  }

  void checkForUpdate() {
    if (running || pip || (_lifecycle ?? AppLifecycleState.resumed) == AppLifecycleState.resumed) unawaited(updates.check());
  }

  /// The user's answer, on the overview or in Settings.
  Future<void> setUpdateCheck(bool on) async {
    updates.allowed = on;
    await updateSettings((s) => s.updateCheck = on);
    if (on) unawaited(updates.check());
  }

  bool _updating = false;

  /// The way to the new version: downloads it, unless that is done, and hands it to Android's
  /// installer if the app is still in front. Asks for the latest version first when the last answer
  /// is old: there may be a later one by now, or this one may be gone.
  Future<void> update() async {
    if (_updating) return;
    _updating = true;
    try {
      if (updates.stale && !await updates.checkNow() && updateDownload.ready == null) return;
      final version = updates.available;
      if (version == null) return;
      updates.silent = false;
      if (updateDownload.ready != version) {
        if (!await updateDownload.start(version)) return;
        if (pip || (_lifecycle ?? AppLifecycleState.resumed) != AppLifecycleState.resumed) return;
      }
      await _installUpdate();
    } finally {
      _updating = false;
    }
  }

  /// Android asks the user, and closes the app to put the new version over it.
  Future<void> _installUpdate() async {
    String? wrong;
    try {
      wrong = await Host.installUpdate(updateDownload.path);
    } catch (e) {
      // It did not open. That says nothing of the file.
      debugPrint('update: $e');
      updateDownload.failed(UpdateProblem.install);
    }
    if (wrong != null) await updateDownload.refused(wrong);
  }

  @visibleForTesting
  void debugOnBatch(core.FlowBatch batch) => _onBatch(batch);

  void _onBatch(core.FlowBatch batch) {
    if (batch.cleared) {
      _flows.clear();
      _index.clear();
    }
    // Removed elsewhere (the desktop web client) or evicted; our own swipes are gone already.
    if (batch.removed.isNotEmpty) {
      final gone = {for (final id in batch.removed) id.toInt()};
      if (gone.any(_index.containsKey)) {
        _flows.removeWhere((f) => gone.contains(f.id.toInt()));
        _index
          ..clear()
          ..addAll({for (var i = 0; i < _flows.length; i++) _flows[i].id.toInt(): i});
      }
    }
    heldCount = batch.heldCount;
    if (batch.heldGeneration.toInt() != _heldGeneration) {
      _heldGeneration = batch.heldGeneration.toInt();
      // Always: the last held request may have gone, or the web page turned intercept on or off.
      unawaited(_refreshIntercept(force: true));
    }
    for (final f in batch.flows) {
      _noteHostApp(f);
      final at = _index[f.id.toInt()];
      if (at != null) {
        _flows[at] = f;
      } else {
        _index[f.id.toInt()] = _flows.length;
        _flows.add(f);
      }
    }
    _syncPipHasFlows();
    _checkMocksActive();
    // A request may bring one, or lose the one it had to newer rules.
    if ((settings.findProblems && batch.flows.isNotEmpty) || (findings.isNotEmpty && (batch.cleared || batch.removed.isNotEmpty))) {
      _findingsSoon();
    }
    if (batch.savedRevision.toInt() != _savedRevision) {
      _savedRevision = batch.savedRevision.toInt();
      _findingsSoon();
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- findings

  /// The security findings of what was captured, the worst first; those marked false are last.
  List<Finding> findings = const [];

  /// Those to look at.
  Iterable<Finding> get openFindings => findings.where((f) => f.verdict != FindingVerdict.falsePositive);

  /// The same as the lists count them: a problem of a host is one, however many endpoints have it.
  List<FindingGroup> get openGroups => groupFindings(openFindings);

  /// Those the user saved, each with a copy of its request: they stay whatever leaves the traffic.
  List<Finding> savedFindings = const [];
  int _savedRevision = 0;

  bool isSaved(Iterable<Finding> all) {
    final keys = {for (final f in savedFindings) f.key};
    return all.every((f) => keys.contains(f.key));
  }

  /// Saves findings, or deletes them from the saved ones.
  Future<void> saveFindings(List<Finding> all, bool on) async {
    await core.findingsSave(keys: [for (final f in all) f.key], on_: on);
    await refreshFindings();
  }

  Timer? _findingsTimer;

  /// Read again at most twice a second, however busy the traffic is.
  void _findingsSoon() => _findingsTimer ??= Timer(const Duration(milliseconds: 500), () {
        _findingsTimer = null;
        unawaited(refreshFindings());
      });

  Future<void> refreshFindings() async {
    try {
      savedFindings = await core.findingsSaved();
      findings = await core.findingsList();
    } catch (e) {
      debugPrint('findings: $e');
      return;
    }
    // Its chip goes with the last finding: the list must not stay empty for no visible reason.
    if (!sessionFlows.any((f) => f.risk != null)) filter.onlyFindings = false;
    notifyListeners();
  }

  /// Marks findings, or takes their marks off (null). A false one leaves the list and the requests.
  Future<void> markFindings(List<Finding> all, FindingVerdict? verdict) async {
    await core.findingsMark(keys: [for (final f in all) f.key], verdict: verdict);
    await refreshFindings();
  }

  /// The buttons of the picture-in-picture window: clear, stop, start, and for the held request
  /// it shows `forward:<hid>` and `drop:<hid>`. Returns the decision's result for a held one.
  Future<DecideResult?> onPipAction(String action) async {
    final held = RegExp(r'^(forward|drop):(\d+)$').firstMatch(action);
    if (held != null) {
      final hid = int.parse(held.group(2)!);
      try {
        return await decideHeld(hid, held.group(1) == 'forward' ? forwardDecision() : dropDecision);
      } catch (e) {
        debugPrint('pip decide: $e');
        return const DecideResult(status: DecideStatus.notFound);
      }
    }
    if (action == 'clear') clear();
    if (action == 'stop' && running) unawaited(stop());
    // Without picked apps or the whole phone there is nothing to start: start() refuses.
    if (action == 'start' && !running) unawaited(start());
    return null;
  }

  bool? _pipHasFlows;
  void _syncPipHasFlows() {
    final has = _flows.isNotEmpty;
    if (has == _pipHasFlows) return;
    _pipHasFlows = has;
    Host.setPipHasFlows(has).catchError((_) {});
  }

  /// Lookups go encrypted to a DNS provider named in the system settings, past the capture: they
  /// are not timed, and some apps then hide the host's name (ECH).
  bool privateDns = false;

  Future<void> refreshPrivateDns() async {
    final on = (await Host.privateDns()) != null;
    if (on == privateDns) return;
    privateDns = on;
    notifyListeners();
  }

  /// Reads where the CA is trusted. A change there (installed, removed, a new certificate) makes
  /// the core try again the hosts that rejected the certificate before.
  Future<void> refreshTrust() async {
    final ca = this.ca;
    if (ca == null) return;
    final state = await Host.trustState(ca.der);
    trust = (user: state.user, system: state.system);
    logsMissing = state.logsMissing;
    await core.noteCaTrust(
        state: caTrustKey(ca.subjectHash, user: trust.user, system: trust.system, logsMissing: logsMissing));
    notifyListeners();
  }

  /// The apps the running VPN was started with: a restart is needed only when the list differs.
  List<String>? _startedApps;

  /// Starts capture. [since] keeps the session timer of a capture restarted with a new app list.
  /// Does nothing while no app is picked and the whole phone was not chosen: every way to start
  /// (the buttons, picture-in-picture, a restart) ends here.
  Future<void> start({DateTime? since}) async {
    if (busy || running || !settings.hasScope) return;
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      if (!await Host.prepareVpn()) {
        lastError = t.vpnDenied;
        return;
      }
      // Hosts that rejected the certificate stay tunnelled from one capture to the next; they
      // are tried again only if the CA was installed or changed meanwhile (in Settings, say).
      try {
        await refreshTrust();
      } catch (e) {
        debugPrint('trust: $e');
      }
      final dns = await Host.dnsServer();
      final fd = await Host.startVpn(allowed: settings.onlyApps);
      if (fd < 0) {
        lastError = fd == Host.vpnNoApps ? t.vpnNoApps : t.vpnFailed;
        return;
      }
      await core.startCapture(tunFd: fd, mtu: 1500, dnsServer: dns);
      _syncHeartbeat();
      running = true;
      _startedApps = [...settings.onlyApps];
      _setSince(since ?? DateTime.now());
    } catch (e) {
      lastError = '$e';
      await Host.stopVpn();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Stops capture. Busy while it runs, so a second press, or Start, cannot overlap it.
  Future<void> stop() async {
    if (busy || !running) return;
    busy = true;
    notifyListeners();
    try {
      await (debugStopCore ?? core.stopCapture)();
      await Host.stopVpn();
      running = false;
      runningSince = null;
      await _interceptOff();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- intercept

  /// Intercept is on in the core. Before Start it may be turned on ahead, to hold from the first
  /// request; Stop turns it off, so one left on never slows the apps down in a later session.
  bool interceptOn = false;

  /// Requests held now (from the core's batches).
  int heldCount = 0;
  int _heldGeneration = -1;

  /// The held requests and who watches, read again when the core's generation moves and, while
  /// the app is in front, every two seconds.
  InterceptState? interceptState;

  /// The core's limits; the phone does not change them on this stage.
  InterceptSettings interceptLimits = defaultInterceptSettings();

  InterceptSettings _interceptCore() => copyIntercept(
        interceptLimits,
        enabled: interceptOn,
        timeoutS: settings.interceptTimeoutS,
        autoAction: settings.interceptAutoAction,
        rules: settings.interceptRules,
      );

  /// Reads the core's limits and whether intercept is on (a UI started again over a running
  /// capture), and gives the core the kept rules.
  Future<void> _initIntercept() async {
    try {
      final c = await core.interceptGetSettings();
      interceptLimits = c;
      interceptOn = c.enabled && running;
    } catch (e) {
      debugPrint('intercept: $e');
    }
    await _pushIntercept();
    WidgetsBinding.instance.addObserver(this);
    _lifecycle = WidgetsBinding.instance.lifecycleState;
    _syncHeartbeat();
    await syncHoldNotifications();
  }

  Future<void> _pushIntercept() async {
    try {
      await core.interceptSetSettings(settings: _interceptCore());
    } catch (e) {
      debugPrint('intercept: $e');
    }
  }

  /// Turns intercept on or off, also ahead of Start. Off lets every held request go unchanged.
  Future<void> setInterceptEnabled(bool on) async {
    if (on == interceptOn) return;
    interceptOn = on;
    _interceptSwitch++;
    _interceptSwitching++;
    notifyListeners();
    try {
      await core.interceptSetSettings(settings: _interceptCore());
    } catch (e) {
      debugPrint('intercept: $e');
      interceptOn = !on;
    }
    _interceptSwitching--;
    _syncHeartbeat();
    unawaited(syncHoldNotifications());
    // Off lets the held requests go: the list is read again either way.
    unawaited(_refreshIntercept(force: true));
    notifyListeners();
  }

  /// Capture ended: intercept goes off with it (the core already let the held requests go or
  /// dropped them, as the client is gone).
  Future<void> _interceptOff() async {
    heldCount = 0;
    interceptState = null;
    _syncPipHeld();
    _interceptSwitch++;
    if (interceptOn) {
      interceptOn = false;
      _interceptSwitching++;
      await _pushIntercept();
      _interceptSwitching--;
    }
    _syncHeartbeat();
    unawaited(syncHoldNotifications());
  }

  /// The setting is on and notifications can pop up: they show the held requests, and the
  /// floating window goes on showing the traffic.
  bool get holdsInNotifications => settings.holdNotify && _holdNotifyShown;
  bool _holdNotifyShown = false;

  /// The setting is on, but nothing can pop up (notifications off, Do Not Disturb).
  bool get holdNotifyBlocked => settings.holdNotify && !_holdNotifyShown;

  Future<void> setHoldNotify(bool on) async {
    await updateSettings((s) => s.holdNotify = on);
    // The answer comes with the return from the system's prompt (resumed), which asks again.
    if (on && !await Host.notificationsAllowed()) await Host.requestNotifications();
    await syncHoldNotifications();
  }

  /// Tells the host whether to show held requests in notifications, and reads if it can.
  Future<void> syncHoldNotifications() async {
    try {
      await Host.setHoldNotifications(settings.holdNotify && interceptOn);
      await _readHoldNotifyShown();
    } catch (e) {
      debugPrint('hold notifications: $e');
    }
  }

  Future<void> _readHoldNotifyShown() async {
    final shown = settings.holdNotify && await Host.holdNotificationsShown();
    if (shown == _holdNotifyShown) return;
    _holdNotifyShown = shown;
    _syncPipHeld();
    notifyListeners();
  }

  /// Grows when the notification of a held request opened the app: [takeOpenHold] says which.
  final openHoldRequests = ValueNotifier<int>(0);
  ({int hid, bool edit})? _openHold;

  Future<void> openHoldIfAsked() async {
    try {
      final asked = await Host.takeOpenHold();
      if (asked == null) return;
      _openHold = asked;
      openHoldRequests.value++;
    } catch (e) {
      debugPrint('open hold: $e');
    }
  }

  ({int hid, bool edit})? takeOpenHold() {
    final asked = _openHold;
    _openHold = null;
    return asked;
  }

  Future<void> _changeIntercept(void Function(AppSettings s) change) async {
    await updateSettings(change);
    await _pushIntercept();
  }

  /// Adds [rule], or puts it in place of the rule with its id.
  Future<void> saveInterceptRule(InterceptRule rule) => _changeIntercept((s) {
        final list = [...s.interceptRules];
        final at = list.indexWhere((r) => r.id == rule.id);
        if (at >= 0) {
          list[at] = rule;
        } else {
          list.add(rule);
        }
        s.interceptRules = list;
      });

  /// Removes the rule; returns where it was, for an Undo.
  Future<int> deleteInterceptRule(int id) async {
    final at = settings.interceptRules.indexWhere((r) => r.id == id);
    if (at < 0) return -1;
    await _changeIntercept((s) => s.interceptRules = [...s.interceptRules]..removeAt(at));
    return at;
  }

  /// Puts a removed rule back at [index] (an Undo).
  Future<void> restoreInterceptRule(InterceptRule rule, int index) => _changeIntercept((s) {
        final list = [...s.interceptRules]..removeWhere((r) => r.id == rule.id);
        list.insert(index.clamp(0, list.length), rule);
        s.interceptRules = list;
      });

  Future<void> setInterceptRuleEnabled(int id, bool on) => _changeIntercept((s) {
        s.interceptRules = [for (final r in s.interceptRules) r.id == id ? copyRule(r, enabled: on) : r];
      });

  Future<void> setInterceptTimeout(int seconds) =>
      _changeIntercept((s) => s.interceptTimeoutS = seconds.clamp(interceptMinTimeoutS, interceptMaxTimeoutS));

  Future<void> setInterceptAutoAction(AutoAction action) => _changeIntercept((s) => s.interceptAutoAction = action);

  // ---------------------------------------------------------------- mocks and rewrites

  /// The mock rules as the core last gave them (with their hit counters). The core keeps them;
  /// the web page may change them too, so every change starts from the core's copy.
  MockSettings mocks = MockSettings(enabled: true, rules: const []);

  /// The switch is on and a rule is: the indicator in the section headers.
  bool mocksActive = false;

  /// Reads the rules again (the counters move, the web page may have changed them). Listeners
  /// hear of it only when something they show changed: the rules screen reads every 2 s.
  Future<void> refreshMocks() async {
    try {
      // The revision first: a change made after it is read shows as a newer one next time.
      final rev = _mockRevision();
      final m = await core.mockGetSettings();
      if (rev == null || rev != _mocksRevision || _hitsKey(m) != _hitsKey(mocks)) {
        _mocksRevision = rev;
        _setMocks(m);
      }
    } catch (e) {
      debugPrint('mocks: $e');
    }
  }

  /// The core's revision of the rules as last read: it changes with any change of any field
  /// (on the phone, the web page or by an import), so nothing is compared field by field.
  BigInt? _mocksRevision;

  BigInt? _mockRevision() {
    try {
      return core.mockRevision();
    } catch (_) {
      return null;
    }
  }

  /// The counters, which move without a new revision.
  static String _hitsKey(MockSettings m) => [
        m.enabled,
        for (final r in m.rules) '${r.id}|${r.hits}|${r.lastHitMs}',
      ].join('\n');

  /// A fresh copy of rule [id] from the core (the web page may have changed it), or null when
  /// it is gone.
  Future<MockRule?> freshMockRule(int id) async {
    await refreshMocks();
    for (final r in mocks.rules) {
      if (r.id == id) return r;
    }
    return null;
  }

  void _setMocks(MockSettings m) {
    mocks = m;
    mocksActive = mocksActiveIn(m);
    notifyListeners();
  }

  /// Whether mocks are active as the core says (the web page may have turned them on or off),
  /// and whether the rules changed there. Runs with every batch of requests, when the app comes
  /// to the front and, without traffic, with every poll of the desktop mode (only then can the
  /// web page change them), so the indicator never lags.
  void _checkMocksActive() {
    try {
      final active = core.mockActive();
      final rev = _mockRevision();
      if (active != mocksActive || (rev != null && rev != _mocksRevision)) {
        mocksActive = active;
        unawaited(refreshMocks());
      }
    } catch (_) {
      // No core (a test without it): the last known state stays.
    }
  }

  /// Applies [change] to the core's present rules and sends them back as a whole. Throws the
  /// core's error (nothing changes then).
  Future<MockSettings> _changeMocks(List<MockRule> Function(List<MockRule> rules) change, {bool? enabled}) async {
    final fresh = await core.mockGetSettings();
    final kept = await core.mockSetSettings(
      settings: MockSettings(enabled: enabled ?? fresh.enabled, rules: change([...fresh.rules])),
    );
    _mocksRevision = _mockRevision();
    _setMocks(kept);
    return kept;
  }

  Future<void> setMocksEnabled(bool on) => _changeMocks((r) => r, enabled: on);

  /// Adds [rule] at the end (id 0: the core gives it one) or puts it in place of the rule with
  /// its id. Returns the rule as kept.
  Future<MockRule> saveMockRule(MockRule rule) async {
    final known = rule.id != 0 && mocks.rules.any((r) => r.id == rule.id);
    final kept = await _changeMocks((rules) {
      final at = known ? rules.indexWhere((r) => r.id == rule.id) : -1;
      if (at >= 0) {
        // The switch saves at once (here or on the web page): the editor keeps what the core has.
        rules[at] = copyMockRule(rule, enabled: rules[at].enabled);
      } else {
        // A rule deleted on the web page meanwhile, or a new one: added at the end.
        rules.add(known ? rule : copyMockRuleId(rule, 0));
      }
      return rules;
    });
    return known ? kept.rules.firstWhere((r) => r.id == rule.id, orElse: () => kept.rules.last) : kept.rules.last;
  }

  /// Removes the rule (and its body file); returns where it was, for an Undo, or -1.
  Future<int> deleteMockRule(int id) async {
    final at = mocks.rules.indexWhere((r) => r.id == id);
    if (at < 0) return -1;
    await _changeMocks((rules) => rules..removeWhere((r) => r.id == id));
    return at;
  }

  /// Puts a removed rule back at [index] (an Undo; not for a rule with a body file, which is gone).
  Future<void> restoreMockRule(MockRule rule, int index) => _changeMocks((rules) {
        rules.removeWhere((r) => r.id == rule.id);
        rules.insert(index.clamp(0, rules.length), rule);
        return rules;
      });

  Future<void> setMockRuleEnabled(int id, bool on) =>
      _changeMocks((rules) => [for (final r in rules) r.id == id ? copyMockRule(r, enabled: on) : r]);

  /// Moves the rule at [from] so that it ends up at [to]: the first matching rule of each
  /// action applies, so the order matters.
  Future<void> moveMockRule(int from, int to) async {
    if (from < 0 || from >= mocks.rules.length || from == to) return;
    final id = mocks.rules[from].id;
    final target = to;
    final order = [for (final r in mocks.rules) r.id]..removeAt(from);
    order.insert(target.clamp(0, order.length), id);
    // Shown at once, then as the core keeps it.
    final byId = {for (final r in mocks.rules) r.id: r};
    final before = mocks;
    mocks = MockSettings(enabled: mocks.enabled, rules: [for (final i in order) byId[i]!]);
    notifyListeners();
    try {
      await _changeMocks((rules) {
        final pos = {for (var i = 0; i < order.length; i++) order[i]: i};
        // Rules the web page added meanwhile keep their place at the end.
        rules.sort((a, b) => (pos[a.id] ?? order.length).compareTo(pos[b.id] ?? order.length));
        return rules;
      });
    } catch (_) {
      _setMocks(before);
      rethrow;
    }
  }

  Future<void> resetMockHits([int? id]) async {
    await core.mockResetHits(id: id);
    await refreshMocks();
  }

  /// Adds the rules of an export (or puts them in place of all, [replace]).
  Future<MockImportResult> importMocks(String json, {required bool replace}) async {
    final r = await core.mockImport(json: json, replace: replace);
    await refreshMocks();
    return r;
  }

  /// Lets every held request go unchanged; returns how many.
  Future<int> releaseAllHeld() async {
    final n = await core.interceptReleaseAll();
    unawaited(_refreshIntercept());
    return n;
  }

  /// The held request of flow [flowId], if it is held now (as of the last read of the list).
  HeldItem? heldForFlow(int flowId) {
    for (final h in interceptState?.held ?? const <HeldItem>[]) {
      if (h.flowId.toInt() == flowId) return h;
    }
    return null;
  }

  /// The core's clock minus this one's, from the last read of the list: the countdown follows
  /// the core's deadline even if the two clocks differ.
  int _clockSkewMs = 0;

  /// Milliseconds left until [deadlineMs] (the core's clock); negative once it passed.
  int heldRemainingMs(int deadlineMs) => deadlineMs - (DateTime.now().millisecondsSinceEpoch + _clockSkewMs);

  /// Notes the core's clock from a held request read on its own (its detail).
  void noteServerNow(int serverNowMs) => _clockSkewMs = serverNowMs - DateTime.now().millisecondsSinceEpoch;

  /// Decisions of the phone on their way, by held request.
  final Map<int, Future<DecideResult>> _deciding = {};

  /// A decision on [hid] is on its way from the phone (its row's buttons wait).
  bool isDecidingHeld(int hid) => _deciding.containsKey(hid);

  /// Decides on a held request from the phone; the list is read again at once. The first
  /// decision wins: the result says if the web page, the timer or the app's leaving came first.
  /// A second decision on the same request while the first is on its way (a double tap, the
  /// floating window and a row) is not sent: it gets the first one's result.
  Future<DecideResult> decideHeld(int hid, InterceptDecision decision) {
    final pending = _deciding[hid];
    if (pending != null) return pending;
    final done = Completer<DecideResult>();
    _deciding[hid] = done.future;
    notifyListeners();
    () async {
      try {
        done.complete(await core.interceptDecide(hid: hid, decision: decision));
        unawaited(_refreshIntercept(force: true));
      } catch (e, st) {
        done.completeError(e, st);
      } finally {
        _deciding.remove(hid);
        notifyListeners();
      }
    }();
    return done.future;
  }

  /// "Don't hold this host" (or with [path], this path of it): adds a Don't-intercept rule (one
  /// that is there already is not added again) and lets the held request through unchanged.
  /// Returns the decision's result.
  Future<DecideResult> skipHeld({required int hid, required String host, String? path}) async {
    final rule = skipRuleFor(id: nextRuleId(settings.interceptRules), host: host, path: path);
    if (!settings.interceptRules.any((r) => r.enabled && sameSkipTarget(r, rule))) {
      await saveInterceptRule(rule);
    }
    return decideHeld(hid, forwardDecision());
  }

  /// Moves when the phone itself switches intercept, and how many such changes are on their way
  /// to the core: a state read across one of them is old.
  int _interceptSwitch = 0, _interceptSwitching = 0;

  bool _interceptReading = false;
  bool _interceptReadAgain = false;

  Future<void> _refreshIntercept({bool force = false}) async {
    if (_interceptReading) {
      // A decision made while a read is on its way: read once more after it, so the list does
      // not keep a request that is no longer held.
      if (force) _interceptReadAgain = true;
      return;
    }
    _interceptReading = true;
    final mine = _interceptSwitch;
    try {
      final st = await core.interceptList();
      // Switched from the web page: the phone follows, as if it was tapped here.
      final switched = st.enabled != interceptOn && mine == _interceptSwitch && _interceptSwitching == 0;
      if (switched) {
        interceptOn = st.enabled;
        _syncHeartbeat();
        unawaited(syncHoldNotifications());
      }
      _clockSkewMs = st.serverNowMs.toInt() - DateTime.now().millisecondsSinceEpoch;
      // Off meanwhile (Stop): nothing of the old list stays.
      final next = interceptOn || st.held.isNotEmpty ? st : null;
      final old = interceptState;
      interceptState = next;
      _syncPipHeld();
      // The two-second reads mostly find nothing new: no rebuild then.
      if (switched ||
          old == null ||
          next == null ||
          old.generation != next.generation ||
          old.enabled != next.enabled ||
          old.observed != next.observed ||
          old.phoneObserving != next.phoneObserving ||
          old.webObserving != next.webObserving) {
        notifyListeners();
      }
    } catch (e) {
      debugPrint('intercept list: $e');
    } finally {
      _interceptReading = false;
      if (_interceptReadAgain) {
        _interceptReadAgain = false;
        unawaited(_refreshIntercept());
      }
    }
  }

  /// The held request the floating window shows (the oldest), and its two buttons.
  int? _pipHeld = -1;
  void _syncPipHeld() {
    final held = interceptState?.held ?? const <HeldItem>[];
    final hid = held.isEmpty || holdsInNotifications ? null : held.first.hid.toInt();
    if (hid == _pipHeld) return;
    _pipHeld = hid;
    Host.setPipHeld(hid).catchError((_) {});
  }

  /// The app's lifecycle as Flutter last told it; null before it did (taken as in front).
  AppLifecycleState? _lifecycle;
  Timer? _heartbeat;
  int _beats = 0;

  /// Someone can decide on the phone: the app is in front (resumed), or shrunk into the
  /// floating window that is still on the screen (it shows the held request with Let through
  /// and Drop). A window swiped away stops the activity: paused, nobody watches. One swiped to
  /// the edge of the screen (stashed, Android 12+) stays paused like a visible one, but its
  /// countdown and buttons are hidden: nobody watches then either.
  bool get _inFront {
    final state = _lifecycle ?? AppLifecycleState.resumed;
    if (pip) return !pipStashed && (state == AppLifecycleState.resumed || state == AppLifecycleState.inactive);
    return state == AppLifecycleState.resumed;
  }

  /// The heartbeat is running (for tests).
  @visibleForTesting
  bool get heartbeatRunning => _heartbeat != null;

  /// While intercept is on and the app is in front (or floating), the core hears from the phone
  /// once a second: requests are held only while someone watches (the core forgets a watcher
  /// after 3 s). In the floating window the activity is paused but Dart runs, so the beat goes
  /// on from here.
  void _syncHeartbeat() {
    final want = interceptOn && _inFront;
    if (want && _heartbeat == null) {
      _beats = 0;
      _beat();
      _heartbeat = Timer.periodic(const Duration(seconds: 1), (_) => _beat());
    } else if (!want && _heartbeat != null) {
      _heartbeat!.cancel();
      _heartbeat = null;
    }
  }

  void _beat() {
    try {
      core.interceptHeartbeat();
    } catch (e) {
      debugPrint('intercept heartbeat: $e');
    }
    // Whether the web page watches changes without a new generation.
    if (_beats++ % 2 == 0) {
      unawaited(_refreshIntercept());
      // Do Not Disturb or the app's notifications may have been switched meanwhile.
      if (settings.holdNotify) unawaited(_readHoldNotifyShown().catchError((_) {}));
    }
  }

  /// The floating window is swiped to the edge of the screen (Android 12+).
  bool pipStashed = false;

  /// From the host: the floating window was stashed at the screen's edge or brought back.
  @visibleForTesting
  void setPipStashed(bool stashed) {
    if (stashed == pipStashed) return;
    pipStashed = stashed;
    _syncHeartbeat();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    _syncHeartbeat();
    if (state == AppLifecycleState.resumed) {
      _checkMocksActive();
      unawaited(refreshPrivateDns().catchError((Object e) => debugPrint('private DNS: $e')));
      // The certificate may have been installed or removed in Android's settings, and an app updated.
      if (ca != null) {
        unawaited(refreshTrust().catchError((Object e) => debugPrint('trust: $e')));
        unawaited(checkForecasts(settings.onlyApps));
      }
      if (settings.holdNotify) unawaited(syncHoldNotifications());
      checkForUpdate();
    }
  }

  /// The desktop mode's server while it runs (port, Wi-Fi or not, the address, the login code).
  DesktopInfo? desktop;
  /// Why it did not start (the port is taken).
  String? desktopError;
  /// Why the desktop mode went off outside the app UI: "idle" (nobody used it for an hour),
  /// "user" (from its notification), "stopped" (its service went away).
  String? desktopOffReason;
  /// The desktop mode's notification cannot show (notifications are off for the app or for its
  /// channel): nothing outside the app tells that the server runs.
  bool desktopNotificationHidden = false;
  Timer? _desktopPoll;
  Future<void> _desktopOps = Future.value();
  /// Grows when the desktop mode's notification asks for its screen.
  final openDesktopRequests = ValueNotifier<int>(0);

  /// Desktop mode changes run one at a time, so a poll never sees a restart half done.
  Future<void> _desktop(Future<void> Function() op) =>
      _desktopOps = _desktopOps.then((_) => op()).catchError((Object e) => debugPrint('desktop mode: $e'));

  Future<void> setDesktopMode(bool on) => _desktop(() async {
        await updateSettings((s) => s.desktopMode = on);
        // The notification is what shows, outside the app, that the server runs, and turns it
        // off. If the prompt does not come (refused for good) the screen offers the settings.
        if (on && !await Host.notificationsAllowed()) await Host.requestNotifications();
        await _syncDesktop();
      });

  Future<void> setDesktopWifi(bool on) => _desktop(() async {
        await updateSettings((s) => s.desktopWifi = on);
        await _syncDesktop();
      });

  Future<void> setDesktopAutoOff(bool on) => _desktop(() async {
        await updateSettings((s) => s.desktopAutoOff = on);
        await _syncDesktop();
      });

  /// Starts, restarts or stops the desktop server to match the settings, capturing or not.
  Future<void> _syncDesktop() async {
    final s = settings;
    if (!s.desktopMode) {
      _desktopPoll?.cancel();
      _desktopPoll = null;
      desktop = null;
      desktopError = null;
      desktopNotificationHidden = false;
      await core.desktopStop();
      await Host.stopDesktopService();
      notifyListeners();
      return;
    }
    desktopOffReason = null;
    var d = desktop;
    if (d == null || d.lan != s.desktopWifi || d.port != s.desktopPort) {
      try {
        d = await core.desktopStart(port: s.desktopPort, lan: s.desktopWifi, autoOff: s.desktopAutoOff);
        desktopError = null;
      } catch (e) {
        _desktopPoll?.cancel();
        _desktopPoll = null;
        desktop = null;
        desktopError = '$e';
        await Host.stopDesktopService();
        notifyListeners();
        return;
      }
    } else if (d.autoOff != s.desktopAutoOff) {
      d = await core.desktopSetAutoOff(enabled: s.desktopAutoOff) ?? d;
    }
    desktop = d;
    try {
      // The notification that keeps the process (and the server) alive without the UI; it also
      // gives the core the Wi-Fi address, so read the state again after it.
      await Host.desktopService(d.generation.toInt());
    } catch (e) {
      debugPrint('desktop service: $e');
    }
    desktop = await core.desktopInfo() ?? d;
    desktopNotificationHidden = !await Host.desktopNotificationShown();
    // The code changes after wrong tries, the address with the Wi-Fi, and the phone should show
    // sessions and failures; the server may also stop by itself (auto-off, its notification).
    // Notifications may be turned on or off meanwhile too.
    _desktopPoll ??= Timer.periodic(const Duration(seconds: 2), (_) {
      // The web page may have changed the mock rules: the indicator follows without traffic.
      _checkMocksActive();
      _desktop(_refreshDesktop);
    });
    notifyListeners();
  }

  Future<void> _refreshDesktop() async {
    final now = await core.desktopInfo();
    if (now == null) {
      if (desktop != null) {
        await _desktopEnded();
      } else if (await _applyDesktopOff()) {
        notifyListeners();
      }
      return;
    }
    var changed = now != desktop;
    desktop = now;
    final hidden = !await Host.desktopNotificationShown();
    if (hidden != desktopNotificationHidden) {
      desktopNotificationHidden = hidden;
      changed = true;
      // Allowed just now: the notification posted while it could not show has to come again.
      if (!hidden) await Host.repostDesktopNotification();
    }
    if (changed) notifyListeners();
  }

  /// The server stopped outside the app UI: the setting follows, so nothing starts it again.
  Future<void> _desktopEnded() async {
    if (!await _applyDesktopOff()) {
      desktop = null;
      if (settings.desktopMode) await updateSettings((s) => s.desktopMode = false);
    }
    _desktopPoll?.cancel();
    _desktopPoll = null;
    notifyListeners();
  }

  /// Takes a stop written down outside the app UI and turns the setting off, unless a newer
  /// server runs by now (then the stop was about an older one). True when it applied.
  Future<bool> _applyDesktopOff() async {
    final off = await Host.takeDesktopOff();
    if (off == null) return false;
    final d = desktop;
    if (d != null && d.generation.toInt() > off.generation) return false;
    desktop = null;
    desktopError = null;
    desktopOffReason = off.reason;
    if (settings.desktopMode) await updateSettings((s) => s.desktopMode = false);
    return true;
  }

  Future<void> _openDesktopIfAsked() async {
    if (await Host.takeOpenDesktop()) openDesktopRequests.value++;
  }

  /// Deletes every request except pinned ones, here (as the core reports it) and in the core.
  Future<void> clear() => (debugClearFlows ?? core.clearFlows)();

  /// The start time is kept in a file: the capture outlives the UI, and the timer should not
  /// restart when the UI comes back.
  void _setSince(DateTime at) {
    runningSince = at;
    // One write after another, so the last start time is the one left in the file.
    _sinceWrites = _sinceWrites
        .then((_) => File('$_filesDir/capture_since').writeAsString('${at.millisecondsSinceEpoch}'))
        .then((_) {}, onError: (Object e) => debugPrint('capture since: $e'));
  }

  Future<void> _sinceWrites = Future.value();

  Future<DateTime?> _readSince() async {
    try {
      final ms = int.tryParse((await File('$_filesDir/capture_since').readAsString()).trim());
      return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (_) {
      return null;
    }
  }

  /// Requests swiped away one by one that are not deleted yet: hidden while the snack bar offers
  /// Undo. By id, so new requests and filters around them change nothing.
  final Set<int> _hiddenFlows = {};

  void hideFlow(int id) {
    _hiddenFlows.add(id);
    notifyListeners();
  }

  void restoreFlow(int id) {
    if (_hiddenFlows.remove(id)) notifyListeners();
  }

  /// Deletes request [id] once its Undo is gone; nothing if it was restored.
  Future<void> deleteHiddenFlow(int id) async {
    if (_hiddenFlows.remove(id)) await delete(id);
  }

  /// Hosts swiped away in the grouped list whose requests are not deleted yet: they are hidden
  /// while the snack bar offers Undo.
  final Set<String> _hiddenHosts = {};

  void hideHost(String host) {
    _hiddenHosts.add(host);
    notifyListeners();
  }

  void restoreHost(String host) {
    if (_hiddenHosts.remove(host)) notifyListeners();
  }

  /// Deletes every request of [host] but the pinned ones, also what the filters hide, here and in
  /// the core.
  Future<void> deleteHost(String host) async {
    if (!_hiddenHosts.remove(host)) return;
    await _deleteWhere((f) => !f.pinned && f.host == host);
  }

  /// Whether some requests are hidden while a snack bar offers Undo (swiped, or their host or app).
  bool get hasHiddenFlows => _hiddenFlows.isNotEmpty || _hiddenHosts.isNotEmpty || _hiddenApps.isNotEmpty;

  /// Deletes exactly the requests [ids], here and in the core: the delete buttons of the traffic
  /// and the hosts, with the ids counted when they asked, so what goes matches the question.
  Future<void> deleteFlowIds(Iterable<int> ids) {
    final set = ids.toSet();
    return _deleteWhere((f) => set.contains(f.id.toInt()));
  }

  /// Apps taken out of the capture list whose requests are not deleted yet: their unpinned
  /// requests are hidden while the snack bar offers Undo. The value is the hiding's token, so a
  /// snack bar of an earlier removal deletes nothing once the app was removed again.
  final Map<String, int> _hiddenApps = {};
  int _hideToken = 0;

  /// The requests [package] would lose with [deleteAppFlows]: its unpinned ones.
  int appFlowCount(String package) => _flows.where((f) => !f.pinned && f.app?.package == package).length;

  /// Hides the unpinned requests of [package]; returns the token [deleteAppFlows] takes.
  int hideAppFlows(String package) {
    final token = ++_hideToken;
    _hiddenApps[package] = token;
    notifyListeners();
    return token;
  }

  void restoreAppFlows(String package) {
    if (_hiddenApps.remove(package) != null) notifyListeners();
  }

  /// Deletes the unpinned requests of [package] hidden by the [hideAppFlows] that returned
  /// [token], here and in the core; nothing once they were restored (Undo, or the app picked
  /// again meanwhile) or hidden again by a later removal, whose own snack bar decides.
  Future<void> deleteAppFlows(String package, int token) async {
    if (_hiddenApps[package] != token) return;
    _hiddenApps.remove(package);
    _droppedFilters.remove(package);
    await _deleteWhere((f) => !f.pinned && f.app?.package == package);
  }

  /// Drops the flows [test] picks from the list at once, then from the core.
  Future<void> _deleteWhere(bool Function(FlowSummary f) test) async {
    final ids = [for (final f in _flows) if (test(f)) f.id.toInt()];
    if (ids.isEmpty) {
      notifyListeners();
      return;
    }
    _flows.removeWhere(test);
    _index
      ..clear()
      ..addAll({for (var i = 0; i < _flows.length; i++) _flows[i].id.toInt(): i});
    _syncPipHasFlows();
    notifyListeners();
    await _coreDelete(ids);
  }

  Future<void> _coreDelete(List<int> ids) =>
      debugDeleteFlows != null ? debugDeleteFlows!(ids) : core.deleteFlows(ids: frb.Int64List.fromList(ids));

  /// Stand in for the core's deletions, for widget tests that run without the core.
  @visibleForTesting
  Future<void> Function(List<int> ids)? debugDeleteFlows;
  @visibleForTesting
  Future<void> Function()? debugClearFlows;

  /// Drops a request from the list at once and from the core.
  Future<void> delete(int id) async {
    final at = _index.remove(id);
    if (at == null) return;
    _flows.removeAt(at);
    _syncPipHasFlows();
    for (var i = at; i < _flows.length; i++) {
      _index[_flows[i].id.toInt()] = i;
    }
    notifyListeners();
    await _coreDelete([id]);
  }

  /// The app is shrunk into Android's picture-in-picture window.
  bool pip = false;

  void setQuery(String q) {
    query = q;
    notifyListeners();
  }

  /// Tells the web page how the app looks now.
  Future<void> tellLook() =>
      core.desktopSetLook(look: themeChoice.value.now(WidgetsBinding.instance.platformDispatcher.platformBrightness).name);

  Future<void> _pushSettings() async {
    setLanguage(settings.language);
    themeChoice.value = ThemeChoice.of(settings.theme);
    blurOn.value = settings.blur;
    filter.scope = settings.scopeHosts;
    await core.applySettings(settings: settings.toCore());
    await Host.setLanguage(settings.language);
    await Host.setTheme(settings.theme);
    await tellLook();
    await Host.setFloating(settings.floating);
  }

  Future<void> _restarts = Future.value();

  /// Restarts a running capture so a new app list takes effect, unless the VPN already runs with
  /// that list (an Undo put it back). Restarts run one after another: a second change while one
  /// is under way restarts again with the newest list. With nothing left to capture (the last
  /// app removed, the whole phone not chosen) capture stops instead of covering every app.
  Future<void> restartIfRunning() => _restarts = _restarts.then((_) async {
        if (!running) return;
        if (!settings.hasScope) {
          await stop();
          return;
        }
        if (listEquals(_startedApps, settings.onlyApps)) return;
        // The session goes on with the new list: its timer keeps counting from the first start.
        final since = runningSince;
        final intercept = interceptOn;
        restarting = true;
        _restartSince = since;
        try {
          await stop();
          // The same session: what Stop turned off goes on.
          if (intercept) await setInterceptEnabled(true);
          await start(since: since);
        } finally {
          restarting = false;
          _restartSince = null;
          notifyListeners();
        }
      }).catchError((Object e) => debugPrint('restart: $e'));

  Timer? _restartTimer;

  /// [restartIfRunning] after [delay], once: changes made meanwhile (an Undo, a second swipe)
  /// share one restart, and a change undone in time restarts nothing.
  void scheduleRestart([Duration delay = const Duration(seconds: 4)]) {
    _restartTimer?.cancel();
    _restartTimer = Timer(delay, restartIfRunning);
  }

  /// Adds [package] to capture (the whole-phone choice ends); a running capture picks it up.
  Future<void> addScopeApp(String package) async {
    unawaited(checkForecasts([package]));
    // Picked again while its removal still offers Undo: its requests stay.
    _hiddenApps.remove(package);
    await updateSettings((s) {
      s.addApp(package);
      _droppedFilters.remove(package)?.call(s);
    });
    restartIfRunning();
  }

  /// Captures the whole phone instead of the picked apps; a running capture picks it up.
  Future<void> chooseWholePhone() async {
    await updateSettings((s) => s.chooseWholePhone());
    restartIfRunning();
  }

  Future<void> updateSettings(void Function(AppSettings s) change) async {
    if (debugSaveSettings != null) {
      change(settings);
      await debugSaveSettings!();
    } else {
      // A change made before the saved settings are read would write the defaults over them.
      await _settingsLoaded.future;
      change(settings);
      await _pushSettings();
      await writeSettings();
    }
    notifyListeners();
  }

  final _settingsLoaded = Completer<void>();
  Future<void> _settingsWrite = Future.value();

  /// Writes the settings, one write after another, to a new file that then takes the old one's
  /// place: an app killed in the middle (an update does that) leaves the old settings whole.
  @visibleForTesting
  Future<void> writeSettings() => _settingsWrite = _settingsWrite.catchError((_) {}).then((_) async {
        final tmp = File('$_filesDir/settings.json.tmp');
        await tmp.writeAsString(jsonEncode(settings.toJson()), flush: true);
        await tmp.rename('$_filesDir/settings.json');
      });

  /// Stands in for applying and writing the settings, for widget tests that run without the
  /// core and the files directory.
  @visibleForTesting
  Future<void> Function()? debugSaveSettings;

  /// Stands in for stopping the core's capture, for widget tests that run without the core.
  @visibleForTesting
  Future<void> Function()? debugStopCore;

  /// Reads the settings saved in [dir]; until then no change is written.
  Future<void> loadSettings(String dir) async {
    _filesDir = dir;
    final f = File('$_filesDir/settings.json');
    if (await f.exists()) {
      try {
        settings = AppSettings.fromJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>);
      } catch (_) {
        // Unreadable: kept aside, so the next save of the defaults does not lose it for good.
        try {
          await f.copy('$_filesDir/settings.unreadable.json');
        } catch (_) {}
      }
    }
    if (!_settingsLoaded.isCompleted) _settingsLoaded.complete();
  }

  Future<void> regenerateCa() async {
    final old = ca;
    final oldTrusted = trust.user || trust.system;
    ca = await core.regenerateCa();
    // The old CA's key is gone, so it can no longer sign anything. With root, take it out of the
    // stores anyway, so the phone does not keep trusting a certificate nobody uses.
    if (rootBuild && old != null && oldTrusted && root == RootState.granted) {
      try {
        await Host.removeSystemCa(old.subjectHash);
      } catch (_) {}
    }
    await refreshTrust();
  }

  @override
  void dispose() {
    _restartTimer?.cancel();
    _updatesTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
