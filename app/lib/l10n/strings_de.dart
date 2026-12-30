// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class StringsDe extends Strings {
  StringsDe([String locale = 'de']) : super(locale);

  @override
  String get searchHint => 'Host, Pfad, Status, App';

  @override
  String get clear => 'Leeren';

  @override
  String get certificate => 'Zertifikat';

  @override
  String get appsToCapture => 'Apps für Mitschnitt';

  @override
  String get settings => 'Einstellungen';

  @override
  String get exportHar => 'Alles als HAR exportieren';

  @override
  String get certMissing =>
      'Das HttpSapsan-Zertifikat ist nicht installiert, daher bleibt HTTPS verschlüsselt.';

  @override
  String get address => 'Adresse';

  @override
  String get copyAddress => 'Adresse kopieren';

  @override
  String get deleteRequest => 'Anfrage löschen';

  @override
  String get analyticsFilters => 'Analysefilter';

  @override
  String get exitAgain => 'Zum Beenden noch einmal zurück';

  @override
  String get addAppsShort => 'Apps hinzufügen';

  @override
  String get waitingTitle => 'Warten auf Traffic';

  @override
  String get waitingText =>
      'Öffnen Sie eine der gewählten Apps oder laden Sie darin eine Seite neu.';

  @override
  String get emptyOverviewTitle => 'Sitzungsübersicht';

  @override
  String get emptyOverviewText =>
      'Hier erscheinen der Status des Mitschnitts und die Zähler für Anfragen, Hosts und Datenvolumen.';

  @override
  String get emptyTrafficTitle => 'Anfragen';

  @override
  String get emptyTrafficText =>
      'Hier erscheint jede Anfrage der gewählten Apps: Methode, Pfad, Status und Zeit.';

  @override
  String get emptyHostsTitle => 'Hosts';

  @override
  String get emptyHostsText =>
      'Hier erscheinen die Server, mit denen die Apps kommunizieren, mit Endpunkten, Methoden und Status.';

  @override
  String get emptyAnalyticsTitle => 'Analyse';

  @override
  String get emptyAnalyticsText =>
      'Hier erscheinen Anfragen im Zeitverlauf, Top-Endpunkte, Status und Latenz.';

  @override
  String get close => 'Schließen';

  @override
  String get certUserOnlyShort => 'Nicht jede App wird entschlüsselt';

  @override
  String get certUserOnly =>
      'Zertifikat im Nutzerspeicher: Browser und Apps, die das zulassen, werden entschlüsselt, andere Apps zeigen nur Metadaten.';

  @override
  String get setUp => 'Einrichten';

  @override
  String get retry => 'Wiederholen';

  @override
  String get waiting => 'Warten auf Traffic…';

  @override
  String get start => 'Starten';

  @override
  String get stop => 'Stoppen';

  @override
  String savedTo(String p) {
    return 'Gespeichert in $p';
  }

  @override
  String get wholePhone => 'Ganzes Telefon';

  @override
  String get wholePhoneTitle => 'Gesamter Telefon-Traffic';

  @override
  String get wholePhoneNote =>
      'Nur Metadaten für Apps, die dem Zertifikat nicht vertrauen.';

  @override
  String get wholePhoneConfirmTitle => 'Ganzes Telefon mitschneiden?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Die gewählten Apps ($n) werden aus der Liste entfernt.';
  }

  @override
  String get pickScopeHint =>
      'Wählen Sie zum Start die mitzuschneidenden Apps oder das ganze Telefon.';

  @override
  String get noScope => 'Nichts ausgewählt';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Apps ausgewählt',
      one: '$n App ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Auswählen';

  @override
  String get addApps => 'Apps hinzufügen';

  @override
  String get addAppsHint =>
      'Wählen Sie die Apps, deren Traffic Sie sehen möchten, oder das ganze Telefon.';

  @override
  String get selectedApps => 'Apps für Mitschnitt';

  @override
  String get addApp => 'App hinzufügen';

  @override
  String appRemoved(String app) {
    return '$app aus der Liste entfernt';
  }

  @override
  String get lastAppTitle => 'Mitschnitt stoppen?';

  @override
  String get lastAppText =>
      'Ohne gewählte Apps gibt es nichts mitzuschneiden, daher wird der Mitschnitt gestoppt.';

  @override
  String get stopCapture => 'Mitschnitt stoppen';

  @override
  String get undo => 'Rückgängig';

  @override
  String hostRemoved(String host) {
    return '$host mit seinen Anfragen entfernt';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$app mit $n Anfragen aus der Liste entfernt',
      one: '$app mit $n Anfrage aus der Liste entfernt',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Host-Filter';

  @override
  String get hostsFilterApps => 'Apps';

  @override
  String get hostsFilterStatusHint =>
      'Hosts mit mindestens einer solchen Anfrage';

  @override
  String get deleteShownHosts => 'Angezeigte Hosts löschen';

  @override
  String get deleteShownHostsTitle => 'Angezeigte Hosts löschen?';

  @override
  String get deleteShownFlows => 'Angezeigte Anfragen löschen';

  @override
  String get deleteShownFlowsTitle => 'Angezeigte Anfragen löschen?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Anfragen werden gelöscht.',
      one: '$n Anfrage wird gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Alles leeren?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return '$hosts und $requests werden gelöscht.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'Angeheftete Anfragen bleiben: $pinned.';
  }

  @override
  String get swipeToRemove =>
      'Wischen Sie eine App zur Seite, um sie zu entfernen';

  @override
  String get vpnDenied => 'VPN-Berechtigung wurde nicht erteilt';

  @override
  String get vpnFailed => 'VPN-Schnittstelle konnte nicht erstellt werden';

  @override
  String get vpnNoApps =>
      'Keine der gewählten Apps ist noch auf diesem Telefon. Wählen Sie erneut Apps aus.';

  @override
  String get navOverview => 'Übersicht';

  @override
  String get navTraffic => 'Traffic';

  @override
  String get notCapturingTitle => 'Kein Mitschnitt';

  @override
  String get capturingTitle => 'Mitschnitt läuft';

  @override
  String get certStateMissing =>
      'Zertifikat nicht installiert: HTTPS bleibt verschlüsselt';

  @override
  String get change => 'Ändern';

  @override
  String get capturedRequests => 'Mitgeschnittene Anfragen';

  @override
  String perMinute(int n) {
    return '+$n Anfr./Min.';
  }

  @override
  String get uniqueHosts => 'Eindeutige Hosts';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted entschlüsselt · $metadata nur Metadaten';
  }

  @override
  String get uploaded => 'Hochgeladen';

  @override
  String get uploadedText => 'Von Apps zu Servern';

  @override
  String get downloaded => 'Heruntergeladen';

  @override
  String get downloadedText => 'Von Servern zu Apps';

  @override
  String viewAll(String n) {
    return 'Alle anzeigen ($n)';
  }

  @override
  String get selectApps => 'Apps auswählen';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Nur Metadaten: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff =>
      'Die Entschlüsselung ist in den Einstellungen deaktiviert.';

  @override
  String get metadataOnlyNoteMissing => 'Das Zertifikat ist nicht installiert.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Ihre Apps vertrauen keinem Nutzerzertifikat, oder die Hosts stehen auf der Ausnahmeliste.';

  @override
  String get metadataOnlyNoteNone =>
      'Ihre Apps nutzen wahrscheinlich Zertifikat-Pinning, oder die Hosts stehen auf der Ausnahmeliste.';

  @override
  String get show => 'Anzeigen';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Anfragen',
      one: '$n Anfrage',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Filter';

  @override
  String get apply => 'Anwenden';

  @override
  String get lawfulUse =>
      'Verwenden Sie HttpSapsan nur mit Apps und Diensten, die Ihnen gehören oder die Sie testen dürfen.';

  @override
  String get supportDev => 'Entwicklung unterstützen';

  @override
  String get supportDevText => 'Spende für neue Funktionen und Korrekturen';

  @override
  String get updateAsk => 'Nach neuen Versionen suchen?';

  @override
  String get updateAskText =>
      'Einmal pro Stunde fragt HttpSapsan bei GitHub nach der neuesten Version. Was Sie mitschneiden, bleibt auf dem Telefon.';

  @override
  String get updateAskYes => 'Suchen';

  @override
  String get updateAskNo => 'Nein, danke';

  @override
  String updateOut(String version) {
    return 'Version $version ist da';
  }

  @override
  String get updatesSetting => 'Automatisch prüfen';

  @override
  String get updatesSettingText => 'Einmal pro Stunde, bei GitHub.';

  @override
  String versionTitle(String version) {
    return 'Version $version';
  }

  @override
  String get versionCheck => 'Nach Updates suchen';

  @override
  String get versionChecking => 'Suche nach Updates…';

  @override
  String get versionLatest => 'Sie haben die neueste Version';

  @override
  String get versionCheckedNow => 'Gerade geprüft';

  @override
  String get versionNoAnswer =>
      'GitHub hat nicht geantwortet. Versuchen Sie es später noch einmal';

  @override
  String get updates => 'Updates';

  @override
  String versionIsLatest(String version) {
    return 'Version $version, die neueste';
  }

  @override
  String versionChecked(String when) {
    return 'Geprüft: $when';
  }

  @override
  String versionMine(String version) {
    return 'Sie haben $version';
  }

  @override
  String get updateNow => 'Aktualisieren';

  @override
  String get updateDownload => 'Herunterladen';

  @override
  String get updateInBrowser =>
      'Die APK wird im Browser heruntergeladen. Öffnen Sie die Datei, um die neue Version zu installieren. Ihre Daten bleiben erhalten.';

  @override
  String get whatsNew => 'Was ist neu';

  @override
  String get updateStops => 'Das Update beendet die Aufzeichnung';

  @override
  String get noLinkApp => 'Keine App kann diesen Link öffnen';

  @override
  String get licences => 'Drittanbieter-Lizenzen';

  @override
  String get licencesText => 'Komponenten des Kerns, Flutter- und Dart-Pakete';

  @override
  String get resetFilters => 'Zurücksetzen';

  @override
  String get fStatus => 'Status';

  @override
  String get fMethod => 'Methode';

  @override
  String get fType => 'Inhalt';

  @override
  String get fErrors => 'Fehler';

  @override
  String get fOther => 'Sonstige';

  @override
  String get fImages => 'Bilder';

  @override
  String get fText => 'Text';

  @override
  String get onlyPinned => 'Nur angeheftete';

  @override
  String get hideTunnels => 'Unentschlüsselte ausblenden';

  @override
  String get pinned => 'Angeheftet';

  @override
  String get pin => 'Anheften';

  @override
  String get unpin => 'Lösen';

  @override
  String get replay => 'Wiederholen';

  @override
  String get editAndSend => 'Bearbeiten und senden';

  @override
  String get replayTimes => 'Mehrmals wiederholen';

  @override
  String get replayCountTitle => 'Wie oft wiederholen';

  @override
  String get replayCustom => 'Eigene Anzahl';

  @override
  String get replayCustomTitle => 'Anzahl der Wiederholungen';

  @override
  String replayProgress(int done, int total) {
    return 'Wiederhole… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Wiederholt $ok/$total';
  }

  @override
  String get onlyThisApp => 'Nur diese App';

  @override
  String get onlyThisHost => 'Nur dieser Host';

  @override
  String get delete => 'Löschen';

  @override
  String get replayTag => 'Wdh.';

  @override
  String get sending => 'Wird gesendet…';

  @override
  String shown(int a, int b) {
    return '$a von $b';
  }

  @override
  String get scope => 'Ausgewählte Hosts';

  @override
  String get scopeOnly => 'Nur ausgewählte Hosts mitschneiden';

  @override
  String scopeOnlyChip(int n) {
    return 'Nur ausgewählte Hosts: $n';
  }

  @override
  String get scopeOnlyText =>
      'Andere Hosts gehen direkt durch: nicht entschlüsselt und nicht aufgeführt.';

  @override
  String get onlyScopeView => 'Nur ausgewählte Hosts anzeigen';

  @override
  String get addToScope => 'Zu ausgewählten Hosts hinzufügen';

  @override
  String addedToScope(String h) {
    return '$h zu ausgewählten Hosts hinzugefügt';
  }

  @override
  String get hosts => 'Hosts';

  @override
  String get searchHosts => 'Hosts suchen';

  @override
  String get scopeEmpty =>
      'Nichts ausgewählt: Alle Hosts werden angezeigt und mitgeschnitten.';

  @override
  String get hostsHint => 'Markieren Sie die Hosts, mit denen Sie arbeiten.';

  @override
  String get pipOffTitle => 'Schwebendes Fenster ist deaktiviert';

  @override
  String get pipOffText =>
      'Bild-im-Bild ist in den Android-Einstellungen für HttpSapsan deaktiviert, daher kann die App beim Mitschnitt nicht zu einem schwebenden Fenster verkleinert werden.';

  @override
  String get notNow => 'Nicht jetzt';

  @override
  String get openSettings => 'Einstellungen öffnen';

  @override
  String get noHostsYet =>
      'Noch keine Hosts mitgeschnitten: Starten Sie den Mitschnitt und öffnen Sie die App.';

  @override
  String get composer => 'Anfrage';

  @override
  String get send => 'Senden';

  @override
  String get params => 'Parameter';

  @override
  String get addRow => 'Hinzufügen';

  @override
  String get name => 'Name';

  @override
  String get value => 'Wert';

  @override
  String get formatJson => 'JSON formatieren';

  @override
  String get http1Only => 'Nur HTTP/1.1';

  @override
  String get bodyHint => 'Anfrage-Body';

  @override
  String get queryParams => 'Query-Parameter';

  @override
  String get cookies => 'Cookies';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Baum';

  @override
  String get timing => 'Zeiten';

  @override
  String get connection => 'Verbindung';

  @override
  String get overview => 'Übersicht';

  @override
  String get request => 'Anfrage';

  @override
  String get response => 'Antwort';

  @override
  String messages(int n) {
    return 'Nachrichten ($n)';
  }

  @override
  String get copyUrl => 'URL kopieren';

  @override
  String get copyCurl => 'Als cURL kopieren';

  @override
  String get saveHar => 'Als HAR speichern';

  @override
  String get curlBodyFile =>
      'cURL kopiert. Speichern Sie den binären Body separat als body.bin';

  @override
  String copied(String what) {
    return '$what kopiert';
  }

  @override
  String get protocol => 'Protokoll';

  @override
  String get status => 'Status';

  @override
  String get state => 'Zustand';

  @override
  String get error => 'Fehler';

  @override
  String get started => 'Gestartet';

  @override
  String get duration => 'Dauer';

  @override
  String get sent => 'Gesendet';

  @override
  String get received => 'Empfangen';

  @override
  String get contentType => 'Inhaltstyp';

  @override
  String get app => 'App';

  @override
  String get client => 'Client';

  @override
  String get server => 'Server';

  @override
  String get live => 'läuft';

  @override
  String get noTls => 'ohne TLS';

  @override
  String bytes(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size Byte',
      one: '$size Byte',
    );
    return '$_temp0';
  }

  @override
  String chars(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size Zeichen',
      one: '$size Zeichen',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Wert anzeigen';

  @override
  String get hideValue => 'Wert ausblenden';

  @override
  String get copyValue => 'Wert kopieren';

  @override
  String get base64Text => 'Text';

  @override
  String get base64Invalid => 'Kein gültiges Base64';

  @override
  String get base64Binary => 'Binärdaten, als Hex angezeigt';

  @override
  String get base64Open => 'Base64 dekodieren';

  @override
  String get base64Pad => 'Auffüllung „=“';

  @override
  String get base64InBody => 'Base64 im Body';

  @override
  String get base64ShowInTree => 'Im Baum zeigen';

  @override
  String valueCopied(String name) {
    return 'Wert von $name kopiert';
  }

  @override
  String get showMore => 'Mehr anzeigen';

  @override
  String get showLess => 'Weniger anzeigen';

  @override
  String headers(int n) {
    return 'Header ($n)';
  }

  @override
  String get body => 'Body';

  @override
  String get noBody => 'Kein Body';

  @override
  String get waitingBody => 'Warten auf den Body…';

  @override
  String get pretty => 'Format';

  @override
  String get text => 'Text';

  @override
  String get allShort => 'ALLE';

  @override
  String get analytics => 'Analyse';

  @override
  String get desktopTitle => 'Desktop-Modus';

  @override
  String get desktopMode => 'Desktop-Modus';

  @override
  String get desktopModeText =>
      'Die Anfragen werden zusätzlich in einem Browser auf Ihrem Computer angezeigt, in einer großen Oberfläche.';

  @override
  String get desktopWifi => 'Über WLAN';

  @override
  String get desktopWifiText =>
      'Aus: nur über USB (adb). An: nur über WLAN, von einem Computer im selben Netzwerk, mit dem Code.';

  @override
  String get desktopAutoOff => 'Nach einer Stunde ohne Nutzung ausschalten';

  @override
  String get desktopAutoOffText =>
      'Eine Seite zählt, solange ihr Browser-Tab sichtbar ist; ein verborgener Tab oder ein minimiertes Fenster nicht.';

  @override
  String get desktopWaiting => 'Wird gestartet…';

  @override
  String get desktopWaitingWifi =>
      'Warten auf WLAN: Der Server lauscht, sobald das Telefon mit einem WLAN verbunden ist.';

  @override
  String get desktopOffIdle => 'Ausgeschaltet: eine Stunde lang nicht genutzt.';

  @override
  String desktopFailed(String e) {
    return 'Der Server ist nicht gestartet: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Port auf der WLAN-Adresse kann nicht geöffnet werden, neuer Versuch erfolgt automatisch: $e';
  }

  @override
  String get desktopNoNotification =>
      'Benachrichtigungen für HttpSapsan sind aus: Außerhalb der App zeigt nichts an, dass der Server läuft, und die Benachrichtigung kann ihn nicht ausschalten. Aktivieren Sie sie oder schalten Sie den Desktop-Modus aus, wenn Sie fertig sind.';

  @override
  String get desktopCode => 'Anmeldecode';

  @override
  String desktopRunning(String address, int sessions) {
    return 'Läuft auf $address · angemeldete Browser: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Falsche Codes eingegeben: $n. Wenn Sie das nicht waren, schalten Sie „Über WLAN“ hier aus.';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Falsche Codes eingegeben: $n. Wenn Sie das nicht waren, schalten Sie den Desktop-Modus aus: Eine App auf diesem Telefon oder jemand mit adb-Zugriff darauf probiert Codes aus.';
  }

  @override
  String get desktopUsbTitle => 'Über USB';

  @override
  String get desktopUsbStep1 =>
      '1. Verbinden Sie das Telefon mit aktiviertem USB-Debugging.';

  @override
  String get desktopUsbStep2 => '2. Führen Sie auf dem Computer aus:';

  @override
  String get desktopUsbStep3 => '3. Im Browser öffnen und den Code eingeben:';

  @override
  String get desktopWifiTitle => 'Über WLAN';

  @override
  String get desktopWifiStep =>
      'Auf einem Computer im selben Netzwerk öffnen und den Code eingeben:';

  @override
  String get desktopWifiNote =>
      'Die Verbindung ist verschlüsselt. Der Browser warnt einmal, dass er das Zertifikat des Telefons nicht kennt: Öffnen Sie die Seite trotzdem.';

  @override
  String get desktopFingerprint =>
      'Um sicherzugehen, dass niemand dazwischen ist, vergleichen Sie den SHA-256-Fingerabdruck des Zertifikats im Browser mit diesem:';

  @override
  String get desktopSecurity =>
      'Wer den Code kennt, sieht den mitgeschnittenen Traffic, einschließlich Passwörtern und Tokens. Nach fünf falschen Codes ändert sich der Code, und Anmeldungen werden eine Zeit lang gesperrt. Der Server läuft, solange der Schalter an ist, mit oder ohne Mitschnitt, und eine Benachrichtigung zeigt das an.';

  @override
  String desktopBar(String code, int port) {
    return 'Desktop · Code $code · Port $port';
  }

  @override
  String get desktopBarWaiting => 'Desktop · warten auf WLAN';

  @override
  String get minutes15 => '15 Min.';

  @override
  String get hour1 => '1 Std.';

  @override
  String get allTime => 'Alle';

  @override
  String get noDataInWindow => 'Keine Anfragen in diesem Zeitraum.';

  @override
  String get requestsOverTime => 'Anfragen im Zeitverlauf';

  @override
  String peakAvg(int peak, String avg) {
    return 'Spitze: $peak Anfr./Min. · Ø: $avg Anfr./Min.';
  }

  @override
  String get statusDistribution => 'Verteilung der HTTP-Status';

  @override
  String get status2xx => '2xx Erfolg';

  @override
  String get status3xx => '3xx Umleitung / Cache';

  @override
  String get status4xx => '4xx Client-Fehler';

  @override
  String get status5xx => '5xx Server-Fehler';

  @override
  String get statusErrors => 'Verbindungsfehler';

  @override
  String get latencyP50 => 'p50-Latenz';

  @override
  String get latencyP95 => 'p95-Latenz';

  @override
  String get latencyMax => 'Max.';

  @override
  String get topEndpoints => 'Top-Endpunkte';

  @override
  String inListN(int n) {
    return 'In der Liste: $n';
  }

  @override
  String userAppsN(int n) {
    return 'Nutzer ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'System ($n)';
  }

  @override
  String get systemBadge => 'System';

  @override
  String get addedBadge => 'Hinzugefügt';

  @override
  String get chosenBadge => 'Gewählt';

  @override
  String get searchInBody => 'Im Body suchen…';

  @override
  String get noMatches => 'Keine Treffer';

  @override
  String get prevMatch => 'Vorheriger Treffer';

  @override
  String get nextMatch => 'Nächster Treffer';

  @override
  String get clearSearch => 'Suche löschen';

  @override
  String get wrapLines => 'Lange Zeilen umbrechen';

  @override
  String get highlightOffLarge =>
      'Der formatierte Body ist zu groß: ohne Hervorhebung angezeigt';

  @override
  String get highlightAll => 'Alle hervorheben';

  @override
  String endpointsN(int n) {
    return 'Endpunkte ($n)';
  }

  @override
  String hostsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Hosts',
      one: '$n Host',
    );
    return '$_temp0';
  }

  @override
  String get searchHostsHint => 'Domain oder Endpunkt suchen…';

  @override
  String allHostsN(int n) {
    return 'Alle ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Entschlüsselt ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Metadaten ($n)';
  }

  @override
  String get tunnelledBadge => 'Nur Metadaten';

  @override
  String get trustYes => 'Inhalt sichtbar';

  @override
  String get trustYesText =>
      'Diese App akzeptiert ein von Ihnen installiertes Zertifikat. Ist das HttpSapsan-Zertifikat installiert, werden ihre Anfragen entschlüsselt. Hosts mit Pinning zeigen nur Metadaten.';

  @override
  String get trustPart => 'Inhalt bei einigen Hosts sichtbar';

  @override
  String trustPartText(String hosts) {
    return 'Diese App akzeptiert ein von Ihnen installiertes Zertifikat nur für diese Hosts:\n$hosts\n\nDie übrigen zeigen nur Metadaten.';
  }

  @override
  String get trustNoText =>
      'Diese App akzeptiert nur Zertifikate des Systems, wie die meisten Apps seit Android 7. Sie sehen Hosts, Größen und Zeiten, aber nicht den Inhalt. Ist es Ihre eigene App, erlauben Sie Nutzerzertifikate in ihrem Debug-Build.';

  @override
  String get trustMaybe => 'Das zeigt nur ein Versuch';

  @override
  String get trustMaybeText =>
      'Diese App prüft Zertifikate auf ihre eigene Weise. HttpSapsan versucht, sie zu entschlüsseln; ein Host, der ablehnt, läuft nur mit Metadaten durch.';

  @override
  String get hostRejectedNone =>
      'Die App hat das Zertifikat abgelehnt: Wahrscheinlich pinnt sie ihr eigenes.';

  @override
  String get hostRejectedLogs =>
      'Die App hat das Zertifikat abgelehnt: Android 17 prüft es strenger. Installieren Sie das Zertifikat erneut.';

  @override
  String get hostRejectedMissing =>
      'Das Zertifikat ist nicht installiert, daher wird der Inhalt nicht entschlüsselt.';

  @override
  String get hostRejectedUserOnly =>
      'Die App vertraut keinem Benutzerzertifikat.';

  @override
  String get hostTunnelText =>
      'Nur Metadaten: Der Inhalt wird nicht entschlüsselt.';

  @override
  String get endpointsShort => 'Endpunkte';

  @override
  String get hideShort => 'Ausblenden';

  @override
  String reqShort(int n) {
    return '$n Anfr.';
  }

  @override
  String get decoded => 'entpackt';

  @override
  String get truncated => 'gekürzt';

  @override
  String get copy => 'Kopieren';

  @override
  String get cannotRenderImage => 'Bild kann nicht angezeigt werden';

  @override
  String get noMessages => 'Noch keine Nachrichten';

  @override
  String get notDecryptedTitle => 'Nicht entschlüsselt';

  @override
  String get protocolTlsTunnel => 'TLS-Tunnel';

  @override
  String get protocolTlsNotHttp => 'TLS (kein HTTP)';

  @override
  String get noHttpTitleNotHttp => 'Kein HTTP';

  @override
  String get noHttpTitleDecrypted => 'Entschlüsselt, kein HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'Diese TLS-Verbindung lief ohne Entschlüsselung durch, daher sind Header und Body nicht sichtbar, nur Metadaten. Das Zertifikat liegt im Systemspeicher, also nutzt die App wahrscheinlich Zertifikat-Pinning, oder der Host steht auf der Ausnahmeliste.';

  @override
  String get notDecryptedTunnelMissing =>
      'Diese TLS-Verbindung lief ohne Entschlüsselung durch, daher sind Header und Body nicht sichtbar, nur Metadaten. Das HttpSapsan-Zertifikat ist auf diesem Telefon nicht installiert, daher vertrauen Apps ihm nicht; der Host kann auch auf der Ausnahmeliste stehen.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'Diese TLS-Verbindung lief ohne Entschlüsselung durch, daher sind Header und Body nicht sichtbar, nur Metadaten. Meist vertraut die App keinem Nutzerzertifikat; sie kann auch Zertifikat-Pinning nutzen, oder der Host steht auf der Ausnahmeliste.';

  @override
  String get notDecryptedTlsNotHttp =>
      'Die Verbindung wurde entschlüsselt, überträgt aber kein HTTP (zum Beispiel Push-Benachrichtigungen oder MQTT), daher gibt es keine Header. Wurde in keine Richtung etwas gesendet, hat die App sie direkt nach dem Handshake geschlossen: Manche Apps prüfen das Serverzertifikat selbst und brechen ab.';

  @override
  String get notDecryptedTcp =>
      'Das ist eine einfache TCP-Verbindung, kein HTTP: Nur ihre Größe wird erfasst.';

  @override
  String flowErrorCertMissing(String r) {
    return 'Die App hat das HttpSapsan-Zertifikat$r abgelehnt: Es ist auf diesem Telefon nicht installiert, daher vertraut ihm keine App. Installieren Sie es auf dem Bildschirm „Zertifikat“. Der Host läuft jetzt ohne Entschlüsselung durch, nur Metadaten.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'Die App hat das HttpSapsan-Zertifikat$r abgelehnt, obwohl es im Systemspeicher liegt: Sie nutzt wahrscheinlich Zertifikat-Pinning. Der Host läuft jetzt ohne Entschlüsselung durch, nur Metadaten.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'Die App hat das HttpSapsan-Zertifikat$r abgelehnt: Seit Android 17 reicht der Systemspeicher allein nicht aus. Installieren Sie das Zertifikat erneut, dann ergänzt HttpSapsan, was fehlt. Bis dahin läuft der Host ohne Entschlüsselung durch, nur Metadaten.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'Die App vertraut dem HttpSapsan-Zertifikat$r im Nutzerspeicher nicht. Seit Android 7 vertrauen die meisten Apps nur Systemzertifikaten, sofern sie Nutzerzertifikate nicht zulassen; manche nutzen zusätzlich Pinning. Der Host läuft jetzt ohne Entschlüsselung durch, nur Metadaten.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'Die App hat die Verbindung während des TLS-Handshakes$r geschlossen, ohne das Zertifikat abzulehnen. Browser brechen solche Anfragen oft ab; tut die App das bei diesem Host weiterhin, läuft der Host ohne Entschlüsselung durch.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Server nicht erreichbar:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Upstream:$rest';
  }

  @override
  String get flowErrorTimeout => 'Zeitüberschreitung beim Verbinden';

  @override
  String storeName(String n) {
    return 'Name im Systemspeicher: $n';
  }

  @override
  String get userStore => 'Nutzerspeicher';

  @override
  String get systemStore => 'Systemspeicher';

  @override
  String get trustedYes => 'vertraut';

  @override
  String get trustedNo => 'nein';

  @override
  String get certIntro =>
      'Das Zertifikat wurde auf diesem Telefon erzeugt; sein Schlüssel verlässt es nie. Apps werden über HttpSapsan nur entschlüsselt, wenn sie diesem Zertifikat vertrauen.';

  @override
  String get withRoot => 'Mit Root (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Warten auf den Root-Manager…';

  @override
  String get rootGranted =>
      'Root-Zugriff erteilt. Das Zertifikat kommt in den Systemspeicher (alle Apps) und den Nutzerspeicher (Chrome).';

  @override
  String get rootPresent =>
      'su ist auf diesem Telefon vorhanden, aber HttpSapsan hat noch keinen Root-Zugriff. Tippen Sie auf die Schaltfläche und erlauben Sie HttpSapsan im Root-Manager.';

  @override
  String get rootDenied =>
      'Root-Zugriff wurde nicht gewährt: abgelehnt, keine rechtzeitige Antwort, oder su funktioniert auf diesem Gerät nicht (wie bei Emulatoren). Erlauben Sie HttpSapsan im Root-Manager und versuchen Sie es erneut.';

  @override
  String get rootMissing =>
      'Root wurde nicht gefunden. KernelSU und APatch verbergen su vor Apps, die sie nicht erlauben: Erlauben Sie HttpSapsan zuerst im Root-Manager. Bei Magisk entfernen Sie HttpSapsan aus der DenyList. Tippen Sie dann auf die Schaltfläche.';

  @override
  String get rootStillMissing =>
      'Kein Root-Manager hat geantwortet: su ist für HttpSapsan nicht sichtbar. Erlauben Sie HttpSapsan in KernelSU oder APatch im Root-Manager, entfernen Sie es in Magisk aus der DenyList und versuchen Sie es dann erneut.';

  @override
  String get checkRootAgain => 'Erneut prüfen';

  @override
  String get rootLost =>
      'Root-Zugriff funktioniert nicht mehr: su fehlt oder lehnt HttpSapsan ab.';

  @override
  String get askRoot => 'Root-Zugriff erlauben';

  @override
  String get askRootAgain => 'Erneut versuchen';

  @override
  String get iHaveRoot => 'Ich habe Root';

  @override
  String get rootNotGranted => 'Root-Zugriff wurde nicht gewährt.';

  @override
  String get rootAccess => 'Root-Zugriff';

  @override
  String get rootStateGrantedCa =>
      'Gewährt: Das Zertifikat kann in den Systemspeicher installiert werden';

  @override
  String get rootStatePresentCa =>
      'Noch nicht angefragt: nötig, um das Zertifikat in den Systemspeicher zu installieren';

  @override
  String get rootStateDenied =>
      'Nicht gewährt: Erlauben Sie HttpSapsan im Root-Manager';

  @override
  String get rootStateMissing =>
      'Nicht gefunden. KernelSU, APatch: HttpSapsan zuerst im Root-Manager erlauben; Magisk: aus der DenyList entfernen';

  @override
  String get systemInstallTitle => 'Systemspeicher';

  @override
  String get reinstall => 'Neu installieren';

  @override
  String get saveModuleShort => 'Magisk-Modul';

  @override
  String get installNow => 'Jetzt installieren';

  @override
  String get installNowHint =>
      'Wirkt sofort, auch für bereits laufende Apps. Die Systemkopie hält bis zum Neustart, die Nutzerkopie bleibt.';

  @override
  String get installedUntilReboot => 'Installiert';

  @override
  String get removeCaQuestion => 'Zertifikat entfernen?';

  @override
  String get removeCaText =>
      'Es wird aus dem System- und Nutzerspeicher entfernt. HTTPS wird bei keiner App mehr entschlüsselt, bis Sie es erneut installieren.';

  @override
  String get removeShort => 'Entfernen';

  @override
  String get removedCa => 'Zertifikat entfernt';

  @override
  String moduleSaved(String p) {
    return 'Modul gespeichert in $p. Installieren Sie es in der App Magisk, KernelSU oder APatch und starten Sie neu.';
  }

  @override
  String get withoutRoot => 'Ohne Root';

  @override
  String get withoutRootText =>
      'Ab Android 7 dürfen Apps Nutzerzertifikaten nur vertrauen, wenn sie das zulassen (Debug-Builds, Apps mit dieser Option, Chrome). Andere Apps zeigen nur Metadaten: Hosts, Größen und Zeiten, ohne Inhalt.';

  @override
  String get userInstallSteps =>
      'In den Einstellungen: Sicherheit (und Datenschutz) › Weitere Sicherheitseinstellungen › Verschlüsselung und Anmeldedaten › Zertifikat installieren › CA-Zertifikat › Trotzdem installieren, dann die Datei aus Download/HttpSapsan wählen. Suchen Sie in den Einstellungen nach „CA-Zertifikat“, falls der Pfad abweicht.';

  @override
  String get stillRefuse => 'Apps, die weiter ablehnen';

  @override
  String get stillRefuseText =>
      'Apps mit Zertifikat-Pinning lehnen sogar eine System-CA ab. HttpSapsan erkennt das, tunnelt den Host ohne Entschlüsselung, damit die App weiter funktioniert, und führt ihn unter Einstellungen › Hosts ohne Entschlüsselung auf.';

  @override
  String get newCert => 'Neues Zertifikat erstellen';

  @override
  String get newCertQuestion => 'Neues Zertifikat erstellen?';

  @override
  String get newCertText =>
      'Das aktuelle funktioniert dann nicht mehr. Entfernen Sie es selbst in den Android-Einstellungen und installieren Sie dann das neue.';

  @override
  String get newCertRootText =>
      'Das aktuelle funktioniert dann nicht mehr und wird aus den Zertifikatspeichern entfernt. Installieren Sie danach das neue.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get leaveEditTitle => 'Änderungen verwerfen?';

  @override
  String get leaveEditText =>
      'Was Sie hier geändert haben, ist nicht gespeichert.';

  @override
  String get leaveEditStay => 'Weiter bearbeiten';

  @override
  String get leaveEditLeave => 'Verwerfen';

  @override
  String get makeNew => 'Neu erstellen';

  @override
  String get newCertDone => 'Neues Zertifikat erstellt';

  @override
  String get searchApps => 'Apps suchen';

  @override
  String get debuggable => 'Debug-Build';

  @override
  String get language => 'Sprache';

  @override
  String get languageSystem => 'Wie auf dem Telefon';

  @override
  String get theme => 'Design';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get themeWarm => 'Dunkel, warm';

  @override
  String get themeDracula => 'Dracula';

  @override
  String get blur => 'Unschärfe';

  @override
  String get blurText =>
      'Was unter den Leisten durchläuft, wird unscharf. Ausschalten, wenn das Scrollen ruckelt';

  @override
  String get floating => 'Schwebendes Fenster';

  @override
  String get holdNotify => 'In Benachrichtigungen entscheiden';

  @override
  String get holdNotifyText =>
      'Eine angehaltene Anfrage erscheint über jeder App mit Durchlassen, Verwerfen und Bearbeiten statt im schwebenden Fenster.';

  @override
  String get holdNotifyBlocked =>
      'Benachrichtigungen können gerade nicht erscheinen: Sie sind für HttpSapsan aus oder „Bitte nicht stören“ ist an.';

  @override
  String get holdNotifyBlockedFloating =>
      'Solange wird das schwebende Fenster genutzt.';

  @override
  String get floatingText =>
      'Wenn Sie die App während des Mitschnitts verlassen, bleibt HttpSapsan in einem kleinen Fenster mit der Live-Liste der Anfragen.';

  @override
  String get shrink => 'Zu schwebendem Fenster verkleinern';

  @override
  String get deleted => 'Gelöscht';

  @override
  String get decryptHttps => 'HTTPS entschlüsseln';

  @override
  String get decryptHttpsText =>
      'Aus: Jede TLS-Verbindung wird nur aufgeführt, nicht geöffnet';

  @override
  String get autoBypass => 'Hosts ausnehmen, die das Zertifikat ablehnen';

  @override
  String get autoBypassText =>
      'Die App funktioniert weiter; der Host zeigt nur Metadaten';

  @override
  String get blockQuic => 'QUIC (HTTP/3) blockieren';

  @override
  String get blockQuicText =>
      'Apps weichen auf HTTP/2 über TCP aus, das entschlüsselt werden kann';

  @override
  String get privateDnsNote =>
      'Privates DNS ist aktiv: Manche Hosts bleiben eventuell verschlüsselt';

  @override
  String get timeSend => 'Senden';

  @override
  String get timeWait => 'Warten auf den Server';

  @override
  String get timeReceive => 'Empfangen';

  @override
  String get connReused => 'Die Verbindung bestand bereits';

  @override
  String get keepHistory => 'Anfragen speichern';

  @override
  String get keepHistoryText => 'Bis zu 7 Tage, nur auf diesem Telefon';

  @override
  String get insecure => 'Jedes Serverzertifikat akzeptieren';

  @override
  String get insecureText =>
      'Für Server mit selbstsigniertem Zertifikat. Verbirgt einen echten MITM.';

  @override
  String bodyLimit(int mb) {
    return 'Body pro Anfrage: bis $mb MB';
  }

  @override
  String get undecryptedHosts => 'Hosts ohne Entschlüsselung';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'In der Liste: $n · Automatisch: $auto';
  }

  @override
  String get advancedSettings => 'Erweitert';

  @override
  String get insecureOn => 'Jedes Serverzertifikat wird akzeptiert';

  @override
  String get neverDecrypt => 'Diese Hosts nie entschlüsseln';

  @override
  String get bypassHelper => 'Einer pro Zeile, * steht für beliebige Zeichen';

  @override
  String autoBypassed(int n) {
    return 'Automatisch ausgenommene Hosts ($n)';
  }

  @override
  String get autoBypassedText =>
      'Für diese Hosts haben Apps das Zertifikat abgelehnt. Die Liste bleibt, bis das Zertifikat installiert oder geändert wird; setzen Sie sie zurück, um es jetzt erneut zu versuchen.';

  @override
  String get resetAll => 'Alle zurücksetzen';

  @override
  String get done => 'Fertig';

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
  String get saveAsFile => 'Als Datei speichern';

  @override
  String get bodyParts => 'Teile';

  @override
  String binaryBody(String size) {
    return 'Binärer Body, $size';
  }

  @override
  String get binaryBodySent =>
      'Wird unverändert gesendet, Byte für Byte. Leeren, um stattdessen einen Text-Body einzugeben.';

  @override
  String savedTruncated(String p, String size) {
    return 'Gespeichert in $p. Der Body wurde an der Größengrenze gekürzt: Nur die ersten $size wurden gespeichert.';
  }

  @override
  String get savePart => 'Speichern';

  @override
  String get bodyModeRaw => 'Roh';

  @override
  String get bodyModeMultipart => 'Formular (multipart)';

  @override
  String get pickFile => 'Datei wählen';

  @override
  String get replaceFile => 'Datei ersetzen';

  @override
  String get removeFile => 'Datei entfernen';

  @override
  String fileTooLarge(String size) {
    return 'Die Datei ist größer als $size: Sie kann nicht als Body verwendet werden.';
  }

  @override
  String get fileReadFailed => 'Die Datei konnte nicht gelesen werden.';

  @override
  String get formTextField => 'Textfeld';

  @override
  String get formFileField => 'Dateifeld';

  @override
  String get formNoFile => 'Keine Datei gewählt';

  @override
  String get formUnnamedFile => 'Datei ohne Namen';

  @override
  String get formEmpty =>
      'Noch keine Felder. Fügen Sie ein Text- oder Dateifeld hinzu.';

  @override
  String get formRemoveField => 'Feld entfernen';

  @override
  String get interceptTitle => 'Abfangen';

  @override
  String get interceptRulesMenu => 'Abfangregeln';

  @override
  String get interceptToggle => 'Abfangen';

  @override
  String get interceptOffText =>
      'Anfragen, die zu den Regeln passen, anhalten, bis Sie hier oder im Browser am Computer entscheiden';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'An: $n Regeln halten Anfragen an',
      one: 'An: $n Regel hält Anfragen an',
      zero: 'An, aber keine Regel hält etwas an',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Hält ab der ersten Anfrage nach „Starten“ an. „Stoppen“ schaltet es aus.';

  @override
  String get interceptShieldTooltip => 'Abfangen ist an';

  @override
  String get interceptNoDecider =>
      'Abfangen ist an, aber das schwebende Fenster und der Desktop-Modus sind aus. Sobald Sie HttpSapsan verlassen, kann niemand entscheiden, daher gehen Anfragen ohne Anhalten durch.';

  @override
  String get interceptOpenDesktop => 'Desktop-Modus';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Anfragen angehalten',
      one: '$n Anfrage angehalten',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Tippen Sie auf eine Anfrage, um zu entscheiden, oder lassen Sie alle unverändert durch.';

  @override
  String get interceptReleaseAll => 'Alle durchlassen';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Anfragen durchgelassen',
      one: '$n Anfrage durchgelassen',
      zero: 'Nichts war angehalten',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'Angehaltene Anfragen erscheinen oben unter „Traffic“. Lassen Sie sie hier, im schwebenden Fenster oder im Browser am Computer (Desktop-Modus) durch, bearbeiten oder verwerfen Sie sie. Angehalten wird nur, solange eines davon offen ist.';

  @override
  String get interceptQuicNote =>
      'Solange Abfangen an ist, wird QUIC (HTTP/3) blockiert. Apps wechseln dann zu HTTP/2 oder HTTP/1.1, die sich anhalten lassen.';

  @override
  String get interceptRules => 'Regeln';

  @override
  String get interceptNoRules =>
      'Noch keine Regeln. Ohne eine Regel, die abfängt, wird nichts angehalten.';

  @override
  String get interceptAddRule => 'Regel hinzufügen';

  @override
  String get interceptTimer => 'Zeit zum Entscheiden';

  @override
  String interceptSeconds(int n) {
    return '$n s';
  }

  @override
  String get interceptTimerText =>
      'Apps warten meist 10 bis 30 Sekunden auf eine Antwort.';

  @override
  String get interceptAutoAction => 'Wenn die Zeit abläuft';

  @override
  String get interceptAutoForward => 'Unverändert durchlassen';

  @override
  String get interceptAutoSynthetic => 'Mit 502 Bad Gateway verwerfen';

  @override
  String get interceptAutoSyntheticText =>
      'Die App bekommt einen Fehler von HttpSapsan, der Server bekommt nichts';

  @override
  String get interceptAutoAbort => 'Verbindung trennen';

  @override
  String get interceptAutoAbortText =>
      'Die App sieht eine abgebrochene Verbindung und sendet die Anfrage eventuell erneut';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'Gleichzeitig werden höchstens $held Anfragen angehalten, $perAppHost je App und Host, mit Bodys bis $mb MB. Der Rest geht ohne Warten durch.';
  }

  @override
  String get interceptNewRule => 'Neue Regel';

  @override
  String get interceptEditRule => 'Regel';

  @override
  String get interceptActionHold => 'Abfangen';

  @override
  String get interceptActionSkip => 'Nicht abfangen';

  @override
  String get interceptActionHoldText =>
      'Passende Anfragen warten auf Ihre Entscheidung.';

  @override
  String get interceptActionSkipText =>
      'Passende Anfragen werden nie angehalten, egal was andere Regeln sagen.';

  @override
  String get interceptApp => 'App';

  @override
  String get interceptAnyApp => 'Jede App';

  @override
  String get interceptAppPackageHint => 'Paket, z. B. com.example.app';

  @override
  String get interceptAddPackage => 'Paket hinzufügen';

  @override
  String get interceptHost => 'Host';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Mehrere durch Kommas getrennt. Leer: jeder Host. *.example.com umfasst Subdomains, aber nicht example.com selbst.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'Kein Host: $hosts. Geben Sie einen Namen wie api.example.com ein, ohne https:// und Pfad; einen Port nach einem Doppelpunkt.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'Kein Host: $hosts. Geben Sie einen Namen wie api.example.com ein, ohne https:// und Pfad.';
  }

  @override
  String get interceptAnyHost => 'jeder Host';

  @override
  String get interceptPath => 'Pfad';

  @override
  String get interceptPathPrefix => 'Beginnt mit';

  @override
  String get interceptPathGlob => 'Maske mit *';

  @override
  String get interceptPathHelp =>
      'Leer: jeder Pfad. Der Anfang wird samt Query-String verglichen.';

  @override
  String get interceptPathPrefixStar =>
      '„Beginnt mit“ vergleicht den Text wörtlich, samt *. Für eine Maske wählen Sie „Maske mit *“.';

  @override
  String get interceptMethods => 'Methoden';

  @override
  String get interceptAnyMethod => 'Keine gewählt: jede Methode.';

  @override
  String get interceptHttpsOnly => 'Nur HTTPS';

  @override
  String get interceptHttpsOnlyText =>
      'Anfragen über einfaches HTTP hält diese Regel nicht an';

  @override
  String get interceptSave => 'Speichern';

  @override
  String get interceptDeleteRule => 'Regel löschen';

  @override
  String get interceptRuleDeleted => 'Regel gelöscht';

  @override
  String heldSection(int n) {
    return 'Angehalten ($n)';
  }

  @override
  String get heldBadge => 'Angehalten';

  @override
  String get heldForward => 'Durchlassen';

  @override
  String get heldDrop => 'Verwerfen';

  @override
  String get heldDropHint =>
      'Verwerfen: Die App bekommt 502 Bad Gateway, der Server bekommt nichts';

  @override
  String get heldEdit => 'Bearbeiten';

  @override
  String get heldEditForward => 'Bearbeiten und durchlassen';

  @override
  String get heldForwardUnchanged => 'Unverändert durchlassen';

  @override
  String heldExtend(int n) {
    return '+$n s';
  }

  @override
  String get heldExtendHint =>
      'Die App wartet vielleicht nicht so lange: OkHttp wartet meist 10 s';

  @override
  String get heldSkipHost => 'Diesen Host nicht anhalten';

  @override
  String get heldSkipPath => 'Diesen Pfad nicht anhalten';

  @override
  String get heldCopyToComposer => 'Kopie im Editor öffnen';

  @override
  String get heldMore => 'Weitere Aktionen';

  @override
  String heldAutoForwardIn(int n) {
    return 'Wird in $n s von selbst durchgelassen';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Wird in $n s von selbst verworfen';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'Die Verbindung wird in $n s getrennt';
  }

  @override
  String get heldSendAnyway => 'Trotzdem senden';

  @override
  String get heldSendCopy => 'Kopie senden';

  @override
  String get heldGoneText =>
      'Die App wartet nicht mehr, die Anfrage hat den Server nicht erreicht. HttpSapsan kann sie selbst senden, die Antwort erscheint in der Liste.';

  @override
  String get heldTruncatedTitle => 'Der Body ist gekürzt';

  @override
  String get heldTruncatedText =>
      'Nur der Anfang des Bodys wurde behalten (Body-Limit in den Einstellungen), die vollständige Anfrage ist mit der App weg. Der Server bekommt den gekürzten Body.';

  @override
  String get heldSendTruncated => 'Gekürzt senden';

  @override
  String get heldOutcomeForwarded => 'Unverändert durchgelassen';

  @override
  String get heldOutcomeModified => 'Bearbeitet und durchgelassen';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Verworfen: Die App bekam $status';
  }

  @override
  String get heldOutcomeAborted => 'Verbindung getrennt';

  @override
  String get heldOutcomeAutoForwarded =>
      'Zeit abgelaufen: unverändert durchgelassen';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'Zeit abgelaufen: verworfen, die App bekam $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'Zeit abgelaufen: Verbindung getrennt';

  @override
  String get heldOutcomeGone => 'Die App wartet nicht mehr';

  @override
  String get heldOutcomeReleased => 'Ohne Entscheidung durchgelassen';

  @override
  String get heldDecidedWeb => 'Im Browser entschieden';

  @override
  String get heldDecidedPhone => 'Am Telefon entschieden';

  @override
  String heldInvalid(String error) {
    return 'Nicht übernommen: $error';
  }

  @override
  String get heldErrUrlSpaces =>
      'Die Adresse enthält Leerzeichen oder Steuerzeichen';

  @override
  String get heldErrOnlyPath =>
      'Nur Pfad und Parameter lassen sich ändern: Schema, Host und Port bleiben';

  @override
  String heldErrHeaderValue(String name) {
    return 'Der Wert des Headers $name enthält einen Zeilenumbruch oder ein unzulässiges Zeichen';
  }

  @override
  String get heldNotHeld => 'Diese Anfrage wird nicht mehr angehalten';

  @override
  String notJson(int line) {
    return 'Das ist kein JSON: Prüfen Sie Zeile $line.';
  }

  @override
  String get rowNoName => 'Ohne Namen wird es weder gesendet noch gespeichert.';

  @override
  String get urlWrong => 'Die Adresse der Anfrage ist falsch. Prüfen Sie sie.';

  @override
  String requestNotSent(String error) {
    return 'Die Anfrage wurde nicht gesendet: $error';
  }

  @override
  String get bodyNotSaved => 'Die Datei konnte nicht gespeichert werden.';

  @override
  String interceptReleaseFailed(String error) {
    return 'Die Anfragen wurden nicht durchgelassen: $error';
  }

  @override
  String get heldEditsKept =>
      'Ihre Änderungen gingen nicht mit. Sie sind noch hier: Sie können sie als Kopie senden.';

  @override
  String get collVarNameFixed =>
      'Anfragen verwenden diesen Namen. Ändern können Sie ihn in den Variablen der Sammlung.';

  @override
  String heldRuleAdded(String what) {
    return 'Regel hinzugefügt: $what wird nicht mehr angehalten';
  }

  @override
  String get icClientGone =>
      'Die App hat aufgehört zu warten, während die Anfrage angehalten war; sie wurde nicht gesendet';

  @override
  String get icRepeatAborted =>
      'Von HttpSapsan abgebrochen: dieselbe Anfrage wurde gerade abgebrochen';

  @override
  String get icStoppedBefore =>
      'Die Aufzeichnung wurde beendet, bevor die Anfrage angehalten werden konnte; sie wurde nicht gesendet';

  @override
  String get icAborted =>
      'Vom Anhalten in HttpSapsan abgebrochen: die Anfrage wurde nicht gesendet';

  @override
  String get icStoppedHeld =>
      'Die Aufzeichnung wurde beendet, während die Anfrage angehalten war; sie wurde nicht gesendet';

  @override
  String get mocksMenu => 'Mocks und Umschreiben';

  @override
  String get mocksTitle => 'Mocks und Umschreiben';

  @override
  String get mocksToggle => 'Mocks an';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Regeln aktiv',
      one: '$n Regel aktiv',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'An, aber keine Regel ist aktiv';

  @override
  String get mocksOffText => 'Aus: keine Regel ändert etwas';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mocks an: $n Regeln',
      one: 'Mocks an: $n Regel',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Statt des Servers antworten oder Anfragen und Antworten selbsttätig ändern, ohne sie anzuhalten';

  @override
  String get mocksStayOnNote =>
      'Regeln arbeiten selbsttätig und bleiben anders als das Abfangen über Aufzeichnungen hinweg an. Schalten Sie sie hier aus, wenn Sie fertig sind.';

  @override
  String get mocksOrderNote =>
      'Regeln gelten in der Reihenfolge der Liste: je Art die erste aktive Regel, die passt. Zum Umsortieren ziehen.';

  @override
  String get mocksBypassNote =>
      'Regeln greifen nicht beim eigenen Verkehr von HttpSapsan und bei Hosts, die unentschlüsselt durchgehen (Ausnahme).';

  @override
  String get mocksRules => 'Regeln';

  @override
  String get mocksNoRules => 'Noch keine Regeln.';

  @override
  String get mockAddRule => 'Regel hinzufügen';

  @override
  String get mockExport => 'Regeln exportieren';

  @override
  String get mockImport => 'Regeln importieren';

  @override
  String get mockResetHits => 'Zähler zurücksetzen';

  @override
  String get mockImportTitle => 'Regeln importieren';

  @override
  String mockImportText(String name) {
    return 'Die Regeln aus $name hinter den vorhandenen anfügen oder alle Regeln durch sie ersetzen?';
  }

  @override
  String get mockImportAppend => 'Anfügen';

  @override
  String get mockImportReplace => 'Alle ersetzen';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Regeln importiert',
      one: '$n Regel importiert',
      zero: 'Keine Regeln importiert',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n Regeln antworten mit Dateien, die nicht auf diesem Telefon sind. Sie sind aus: Öffnen Sie jede und wählen Sie ihre Datei neu.',
      one:
          '$n Regel antwortet mit einer Datei, die nicht auf diesem Telefon ist. Sie ist aus: Öffnen Sie sie und wählen Sie die Datei neu.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson => 'Keine Regeldatei (JSON erwartet).';

  @override
  String get mockGotIt => 'OK';

  @override
  String get mockActionMock => 'Antwort ersetzen';

  @override
  String get mockActionMockText =>
      'HttpSapsan antwortet selbst; der Server wird nicht aufgerufen.';

  @override
  String get mockActionRewriteResponse => 'Antwort umschreiben';

  @override
  String get mockActionRewriteResponseText =>
      'Die Anfrage geht an den Server; Status, Header oder Body ändern sich auf dem Rückweg.';

  @override
  String get mockActionRewriteRequest => 'Anfrage umschreiben';

  @override
  String get mockActionRewriteRequestText =>
      'Methode, Pfad, Parameter, Header oder Body ändern sich vor dem Senden.';

  @override
  String get mockNewRule => 'Neue Regel';

  @override
  String get mockEditRule => 'Regel bearbeiten';

  @override
  String get mockDeleteRule => 'Regel löschen';

  @override
  String get mockRuleDeleted => 'Regel gelöscht';

  @override
  String get mockDeleteTitle => 'Regel löschen?';

  @override
  String mockDeleteFileText(String name) {
    return 'Die Body-Datei $name wird mit gelöscht. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String mockRuleGone(int id) {
    return 'Regel #$id gibt es nicht mehr';
  }

  @override
  String get mockName => 'Name';

  @override
  String get mockNameHint => 'Optional, für die Liste';

  @override
  String get mockMatchHeading => 'Welche Anfragen';

  @override
  String get mockQueryMatch => 'Query-Parameter';

  @override
  String get mockQueryMatchHelp =>
      'Optional. Leerer Wert: jeder Wert. * steht für beliebigen Text.';

  @override
  String get mockQueryNameNeeded => 'Geben Sie den Namen des Parameters ein.';

  @override
  String get mockMatchesAll =>
      'Keine App, kein Host, kein Pfad: Die Regel gilt für jede entschlüsselte Anfrage.';

  @override
  String get mockResponseHeading => 'Antwort';

  @override
  String get mockRequestHeading => 'Anfrage';

  @override
  String get mockStatus => 'Status';

  @override
  String get mockStatusKeep => 'Wie vom Server';

  @override
  String get mockStatusHelpMock => '200 bis 599. Leer: 200.';

  @override
  String get mockStatusHelpRewrite =>
      '200 bis 599. Leer: Der Status des Servers bleibt.';

  @override
  String get mockStatusRange => 'Ein Status von 200 bis 599.';

  @override
  String get mockMethod => 'Methode';

  @override
  String get mockKeep => 'Unverändert';

  @override
  String get mockMethodInvalid => 'Keine gültige Methode.';

  @override
  String get mockNewPath => 'Pfad';

  @override
  String get mockNewPathHelp =>
      'Ein neuer Pfad ab /, ohne Query. Leer: unverändert.';

  @override
  String get mockNewPathInvalid =>
      'Mit / beginnen, ohne ?, #, Leerzeichen, Anführungszeichen, geschweifte Klammern, < > [ ] | \\ ^ ` oder nicht-lateinische Zeichen (mit % kodieren).';

  @override
  String get mockQueryOps => 'Query-Parameter';

  @override
  String get mockHeaders => 'Header';

  @override
  String get mockHeaderOps => 'Header-Änderungen';

  @override
  String get mockHeadersHelp =>
      'Content-Length ergibt sich aus dem Body. Ohne Content-Type wird der Typ aus dem Text oder der Datei erkannt.';

  @override
  String get mockHttpsOnlyText =>
      'Anfragen über einfaches HTTP fallen nicht unter diese Regel';

  @override
  String get mockResponseBodyHint => 'Antwort-Body';

  @override
  String get mockAddHeader => 'Header hinzufügen';

  @override
  String get mockAddParam => 'Parameter hinzufügen';

  @override
  String get mockRemoveRow => 'Entfernen';

  @override
  String get mockOpSet => 'Setzen';

  @override
  String get mockOpAdd => 'Anfügen';

  @override
  String get mockOpRemove => 'Entfernen';

  @override
  String mockHeaderInvalid(String name) {
    return 'Kein Header-Name: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return '$name setzt HttpSapsan selbst; es lässt sich nicht ändern.';
  }

  @override
  String get mockValueBreak => 'Der Wert darf keine Zeilenumbrüche enthalten.';

  @override
  String get mockQueryInvalid => 'Keine Steuerzeichen in einem Parameter.';

  @override
  String get mockBodyNone => 'Leer';

  @override
  String get mockBodyInline => 'Text';

  @override
  String get mockBodyFile => 'Datei';

  @override
  String get mockBodyFindReplace => 'Suchen und ersetzen';

  @override
  String get mockBodyNoneHelp => 'Die Antwort hat keinen Body.';

  @override
  String get mockBodyKeepHelp => 'Der Body bleibt, wie er ist.';

  @override
  String mockInlineHelp(String size) {
    return '$size von 1 MB. Für einen größeren Body „Datei“ wählen.';
  }

  @override
  String get mockInlineTooLarge =>
      'Über 1 MB: Für einen so großen Body „Datei“ wählen.';

  @override
  String mockBodyBinary(String size) {
    return 'Binärer Body, $size';
  }

  @override
  String get mockClear => 'Leeren';

  @override
  String get mockFileNone => 'Keine Datei gewählt';

  @override
  String get mockPickFile => 'Datei wählen';

  @override
  String get mockReplaceFile => 'Andere wählen';

  @override
  String get mockFileHelp =>
      'Bis 100 MB. Die Datei wird in HttpSapsan kopiert, die Regel funktioniert also weiter, wenn das Original gelöscht wird. Sie wird von der Festplatte gesendet, nicht aus dem Speicher.';

  @override
  String get mockFileTooLarge => 'Die Datei ist größer als 100 MB.';

  @override
  String get mockFilesFull =>
      'Body-Dateien belegen schon 1 GB. Löschen Sie zuerst Regeln mit Dateien.';

  @override
  String mockFileFailed(String error) {
    return 'Die Datei konnte nicht kopiert werden: $error';
  }

  @override
  String get mockFind => 'Suchen';

  @override
  String get mockReplaceWith => 'Ersetzen durch';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Groß/klein egal';

  @override
  String get mockRegexGroupsHelp =>
      '\$1, \$2 setzen die gefundenen Gruppen ein.';

  @override
  String get mockAddPair => 'Paar hinzufügen';

  @override
  String get mockFindEmpty => 'Geben Sie den zu suchenden Text ein.';

  @override
  String mockTooManyPairs(int n) {
    return 'Höchstens $n Paare.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Die Paare gelten der Reihe nach für den entpackten Body (gzip, br und andere) bis 16 MB; das Ergebnis geht unkomprimiert. Wird nichts gefunden, bleibt der Body, wie er war.';

  @override
  String get mockDelay => 'Verzögerung';

  @override
  String get mockNoDelay => 'Keine';

  @override
  String get mockDelayHelp =>
      'Hält die Antwort bis zu 60 s zurück: ein langsames Netz.';

  @override
  String get mockWarnSwitchOff =>
      'Mocks sind aus: Die Regel wird gespeichert, tut aber nichts, bis sie eingeschaltet werden.';

  @override
  String get mockWarnOwnApp =>
      'Der eigene Verkehr von HttpSapsan wird nie geändert: Diese Regel greift nie.';

  @override
  String get mockWarnNotCaptured =>
      'Keine der Apps der Regel wird aufgezeichnet: Sie greift erst, wenn eine davon dabei ist.';

  @override
  String mockWarnBypass(String hosts) {
    return 'In einigen oder allen Apps laufen diese Hosts ohne Entschlüsselung durch (Ausnahme), dort wirkt die Regel nicht: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n-mal angewendet',
      one: 'Einmal angewendet',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Noch nicht angewendet';

  @override
  String mockShadowed(String name) {
    return 'Ohne Wirkung: „$name“ greift bei denselben Anfragen zuerst';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Ohne Wirkung: Der Mock „$name“ beantwortet diese Anfragen';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Header',
      one: '$n Header',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Parameter',
      one: '$n Parameter',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Typ der Datei verwenden: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Ersetzungen',
      one: '$n Ersetzung',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'ohne Body';

  @override
  String mockBodyInlineSize(String size) {
    return 'Body $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'Datei $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'Verzögerung $time';
  }

  @override
  String get mockTag => 'Mock';

  @override
  String get rewrittenTag => 'Umgeschrieben';

  @override
  String get mockFromResponse => 'Mock aus dieser Antwort erstellen';

  @override
  String get mockFromRequest => 'Mock erstellen';

  @override
  String get mockTraceTitle => 'Mock-Regeln';

  @override
  String mockTraceAnswered(String rule) {
    return 'Beantwortet von Regel $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Antwort umgeschrieben von Regel $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Anfrage umgeschrieben von Regel $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'Der Server antwortete $status';
  }

  @override
  String get mockTraceBodyChanged => 'Der Body wurde geändert.';

  @override
  String mockTraceDelay(String time) {
    return 'Um $time verzögert';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'Regel $rule passte, wurde aber übersprungen: $reason';
  }

  @override
  String get mockTraceOriginalRequest =>
      'Anfrage, wie die App sie gesendet hat';

  @override
  String get mockTraceOriginalHeaders =>
      'Header, wie der Server sie gesendet hat';

  @override
  String get mockSkipTooLarge => 'der Body ist größer als 16 MB';

  @override
  String get mockSkipSlow => 'der Body kam zu langsam';

  @override
  String get mockSkipStreaming => 'ein Stream (gRPC, Server-Sent Events)';

  @override
  String get mockSkipUndecodable => 'der Body lässt sich nicht entpacken';

  @override
  String get mockSkipFileMissing => 'die Body-Datei fehlt';

  @override
  String get mockSkipClientBody => 'der Body der Anfrage ließ sich nicht lesen';

  @override
  String get mockErrFileMissing => 'Die Body-Datei fehlt; wählen Sie sie neu.';

  @override
  String get mockErrNoFlow => 'Die Anfrage ist nicht mehr in der Liste.';

  @override
  String get mockErrNoResponse => 'Die Anfrage hat keine Antwort zum Kopieren.';

  @override
  String get mockErrNotEnded => 'Die Antwort ist noch nicht fertig.';

  @override
  String get mockErrTruncated =>
      'Der Body der Antwort wurde am Aufzeichnungslimit abgeschnitten und lässt sich nicht ganz kopieren.';

  @override
  String get mockErrUndecodable =>
      'Der Body der Antwort lässt sich nicht entpacken.';

  @override
  String mockErrRegex(String detail) {
    return 'Ungültiger regulärer Ausdruck: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'Höchstens $n Regeln.';
  }

  @override
  String get mockSkipBadUrl => 'die neue URL ließ sich nicht bilden';

  @override
  String get mockErrReplaceLong =>
      'Ein Such- oder Ersetzungstext ist länger als 64 KB.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Die Text-Bodys aller Regeln belegen zusammen mehr als $max MB. Speichern Sie große als Dateien.';
  }

  @override
  String get welcomeTitle => 'Willkommen bei HttpSapsan!';

  @override
  String get welcomeAll => 'Wohin sie sich verbinden';

  @override
  String get welcomeAllText =>
      'Wählen Sie eine App und sehen Sie, mit welchen Servern sie spricht, wann und wie viele Daten sie überträgt.';

  @override
  String get welcomeContentText =>
      'Meist ist das verschlüsselt. Um den Inhalt zu lesen, brauchen Sie ein Zertifikat. Wir zeigen Ihnen, wie Sie es installieren.';

  @override
  String get welcomeMetaText =>
      'Manche Apps vertrauen so einem Zertifikat nicht. Ihr Inhalt öffnet sich nicht, ihre Verbindungen sehen Sie trotzdem.';

  @override
  String get welcomeRootText => 'Mit Root sind es deutlich weniger.';

  @override
  String get welcomeVpn => 'Ihre Daten bleiben bei Ihnen';

  @override
  String get welcomeVpnText =>
      'Um den Verkehr zu sehen, schaltet HttpSapsan direkt auf diesem Telefon ein VPN ein. Nur die Apps, die Sie auswählen, laufen darüber, und erst nachdem Sie auf „Starten“ getippt haben. HttpSapsan liest und zeichnet ihren Verkehr auf und leitet ihn an ihre Server weiter. An den Entwickler von HttpSapsan wird davon nichts gesendet. Die Aufzeichnung bleibt auf dem Telefon und gelangt nur auf einen Computer, wenn Sie selbst den Desktop-Modus einschalten.';

  @override
  String get agree => 'Zustimmen';

  @override
  String get caSave => 'Zertifikat speichern';

  @override
  String get caInstall => 'In den Einstellungen installieren';

  @override
  String get caPick =>
      'Wählen Sie am Ende die gespeicherte Datei in Download/HttpSapsan. Wenn Sie zurückkommen, aktualisiert sich dieser Bildschirm von selbst.';

  @override
  String caOtherPath(String label) {
    return 'Nicht zu finden? Suchen Sie in den Einstellungen nach „$label“.';
  }

  @override
  String get caNeedsLock =>
      'Dieses Telefon hat keine Displaysperre. Android verlangt eventuell, zuerst eine einzurichten.';

  @override
  String get caUserDone =>
      'Browser, Ihre Debug-Builds und andere Apps, die dieses Zertifikat akzeptieren, werden entschlüsselt. Der Rest erscheint als „Nur Metadaten“.';

  @override
  String get caInstallTitle => 'Zertifikat installieren';

  @override
  String get oldCaTitle => 'Altes Zertifikat entfernen';

  @override
  String oldCaText(String name) {
    return '„$name“ funktioniert nicht mehr, bleibt aber unter den Nutzerzertifikaten. Öffnen Sie sie und entfernen Sie es.';
  }

  @override
  String get openCerts => 'Zertifikate öffnen';

  @override
  String get ownApp => 'Ihre eigene App';

  @override
  String get ownAppText =>
      'Erlauben Sie Nutzerzertifikate im Debug-Build, dann werden die Anfragen ohne Root entschlüsselt. Der Release-Build bleibt unverändert.';

  @override
  String get ownAppHave =>
      'Hat die App diese Datei schon, ergänzen Sie nur den Block debug-overrides.';

  @override
  String get ownAppPins =>
      'Pinnt die App Zertifikate im Code (CertificatePinner in OkHttp), schalten Sie das im Debug-Build ab.';

  @override
  String get ownAppFlutter =>
      'Flutter: Dart liest diese Datei nicht. Legen Sie das gespeicherte Zertifikat dem Debug-Build bei und übergeben Sie es an SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'So erlauben Sie es';

  @override
  String get firefoxSteps =>
      'Öffnen Sie in Firefox Einstellungen, Über Firefox, tippen Sie fünfmal auf das Logo und schalten Sie in den geheimen Einstellungen „Use third party CA certificates“ ein.';

  @override
  String get newRequest => 'Neue Anfrage';

  @override
  String get urlNeeded => 'Geben Sie die Adresse der Anfrage ein.';

  @override
  String get importCurl => 'cURL importieren';

  @override
  String get curlImported => 'Die Anfrage wurde aus cURL ausgefüllt.';

  @override
  String curlIgnored(String options) {
    return 'Nicht übernommen: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Auf dem Telefon neu wählen: $files.';
  }

  @override
  String get curlReplaces => 'Die jetzigen Angaben werden ersetzt.';

  @override
  String get curlNotCurl => 'Das ist kein curl-Befehl.';

  @override
  String get curlNoUrl => 'Der Befehl enthält keine Adresse.';

  @override
  String get curlUnclosedQuote =>
      'Im Befehl fehlt ein schließendes Anführungszeichen: Vielleicht wurde er nur teilweise kopiert.';

  @override
  String get curlFill => 'Ausfüllen';

  @override
  String get collections => 'Sammlungen';

  @override
  String get collEmptyTitle => 'Noch keine Sammlungen';

  @override
  String get collEmptyText =>
      'Speichern Sie hier Anfragen, um sie später erneut zu senden, oder importieren Sie eine Postman-Sammlung.';

  @override
  String get collNew => 'Neue Sammlung';

  @override
  String get collName => 'Name der Sammlung';

  @override
  String get collImport => 'Importieren';

  @override
  String get collExport => 'Für Postman exportieren';

  @override
  String get collRename => 'Umbenennen';

  @override
  String get collCreate => 'Erstellen';

  @override
  String collDeleteTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Die Sammlung mit $n Anfragen wird vom Telefon gelöscht. Das lässt sich nicht rückgängig machen.',
      one:
          'Die Sammlung mit $n Anfrage wird vom Telefon gelöscht. Das lässt sich nicht rückgängig machen.',
      zero: 'Die leere Sammlung wird vom Telefon gelöscht. Das lässt sich nicht rückgängig machen.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Der Ordner mit $n Anfragen wird aus der Sammlung gelöscht. Das lässt sich nicht rückgängig machen.',
      one:
          'Der Ordner mit $n Anfrage wird aus der Sammlung gelöscht. Das lässt sich nicht rückgängig machen.',
      zero: 'Der leere Ordner wird aus der Sammlung gelöscht. Das lässt sich nicht rückgängig machen.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'Die Anfrage wird aus der Sammlung gelöscht. Das lässt sich nicht rückgängig machen.';

  @override
  String collImported(String name, String requests) {
    return '„$name“ importiert: $requests';
  }

  @override
  String get collNoRequests =>
      'Noch keine Anfragen. Halten Sie eine Anfrage im Traffic gedrückt und wählen Sie „In Sammlung speichern“.';

  @override
  String get collSaveTo => 'In Sammlung speichern';

  @override
  String collSavedTo(String name) {
    return 'In „$name“ gespeichert';
  }

  @override
  String collSavedNoBody(String name) {
    return 'In „$name“ ohne Body gespeichert: Er wurde nicht vollständig aufgezeichnet';
  }

  @override
  String collAlreadyIn(String name) {
    return '„$name“ enthält diese Anfrage bereits';
  }

  @override
  String collAllIn(String name) {
    return '„$name“ enthält alle diese Anfragen bereits';
  }

  @override
  String collNoBodyN(int n) {
    return 'ohne vollständigen Body: $n';
  }

  @override
  String get collFlowGone =>
      'Die Anfrage ist nicht mehr unter den mitgeschnittenen.';

  @override
  String get collFiles =>
      'Dateien werden in einer Postman-Sammlung nicht gespeichert: Wählen Sie sie vor dem Senden neu aus.';

  @override
  String get collSaved => 'Gespeichert';

  @override
  String get collVars => 'Variablen';

  @override
  String collVarsPick(String name) {
    return 'Das Markierte wird zu Variablen von „$name“. Die Werte stammen bereits aus den Anfragen.';
  }

  @override
  String get collVarsOffer => 'Vorgeschlagen';

  @override
  String get collVarsMore => 'Kann hinzugefügt werden';

  @override
  String collVarsSave(int n) {
    return 'Speichern, Variablen: $n';
  }

  @override
  String get collVarsNone => 'Ohne Variablen';

  @override
  String collVarInUrl(String name) {
    return '$name in der URL';
  }

  @override
  String get collVarUpdate => 'wird aktualisiert';

  @override
  String get collVarOld =>
      'Die Sammlung hat einen anderen Wert, er wird durch diesen ersetzt.';

  @override
  String get collVarBefore => 'Vorher und nachher';

  @override
  String get collVarSkip => 'Keine Variable';

  @override
  String get collVarTaken => 'Diesen Namen gibt es schon';

  @override
  String get collVarBadName =>
      'Der Name darf keine geschweiften Klammern haben';

  @override
  String collVarsHint(String example) {
    return 'Schreiben Sie $example in eine Anfrage, beim Senden steht dort der Wert.';
  }

  @override
  String get collVarsEmpty => 'Noch keine Variablen';

  @override
  String get collVarAdd => 'Variable hinzufügen';

  @override
  String get collVarsFresh =>
      'Ist ein Token abgelaufen? Speichern Sie den Host erneut in dieser Sammlung oder fügen Sie hier den neuen Wert ein: Er ändert sich in allen Anfragen.';

  @override
  String collVarDeleteText(int n) {
    return 'Anfragen, die ohne sie nicht gesendet werden: $n';
  }

  @override
  String get collVarOff => 'ausgeschaltet';

  @override
  String get collVarOn => 'Eingeschaltet';

  @override
  String get collExportTitle => 'Auch die Werte exportieren?';

  @override
  String get collExportText =>
      'Variablen können Token und Schlüssel enthalten. Was in den Anfragen selbst steht, kommt unverändert in die Datei.';

  @override
  String get collExportWith => 'Mit Werten';

  @override
  String get collExportEmpty => 'Ohne Werte';

  @override
  String collSavedVarsN(int n) {
    return 'Variablen: $n';
  }

  @override
  String get collErrGone => 'Die Sammlung ist nicht mehr da.';

  @override
  String get collErrItemGone =>
      'Dieser Eintrag ist nicht mehr in der Sammlung.';

  @override
  String collErrTooMany(int n) {
    return 'Es sind höchstens $n Sammlungen möglich. Löschen Sie zuerst eine.';
  }

  @override
  String collNoValue(String names) {
    return 'Kein Wert für: $names';
  }

  @override
  String get collErrUrl => 'Die URL muss mit http:// oder https:// beginnen';

  @override
  String get collErrNotJson => 'Keine Sammlungsdatei (JSON erwartet).';

  @override
  String get collErrFormat =>
      'Keine Postman-Sammlung im Format v2.1 oder v2.0.';

  @override
  String get collErrComplex =>
      'Die Sammlungsdatei ist beschädigt oder zu komplex.';

  @override
  String get collErrStorage =>
      'Der Speicher des Telefons ließ sich nicht beschreiben. Prüfen Sie, ob genug Platz frei ist.';

  @override
  String collErrTooLarge(int mb) {
    return 'Eine Sammlung darf höchstens $mb MB groß sein.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'Eine Sammlung kann höchstens $n Ordner und Anfragen enthalten.';
  }

  @override
  String get welcomeIntro =>
      'Hier sehen Sie, was Ihre Apps mit dem Internet austauschen.';

  @override
  String get welcomeContent => 'Was sie senden';

  @override
  String get welcomeMeta => 'Was verschlossen bleiben kann';

  @override
  String get certInstall => 'Zertifikat installieren';

  @override
  String get certWhy => 'Wozu das Zertifikat dient';

  @override
  String get certWhyText =>
      'Apps verschlüsseln fast alles, was sie senden. Mit diesem Zertifikat kann HttpSapsan Ihnen den Inhalt zeigen, nicht nur die Adressen. Es wurde auf Ihrem Telefon erstellt, und sein Schlüssel verlässt es nie.';

  @override
  String get certByRoot => 'Mit Root installieren';

  @override
  String get certByHand => 'Von Hand installieren';

  @override
  String get certNext => 'Weiter';

  @override
  String get certSaveText =>
      'Die Datei erscheint im Ordner Download/HttpSapsan. Im nächsten Schritt wählen Sie sie in den Einstellungen des Telefons aus.';

  @override
  String certPickFile(String name) {
    return 'Wählen Sie die Datei $name';
  }

  @override
  String get certNotYet =>
      'Das Zertifikat ist noch nicht da. Öffnen Sie die Einstellungen noch einmal und gehen Sie alle Schritte bis zum Ende durch.';

  @override
  String get certDone => 'Fertig, das Zertifikat ist installiert';

  @override
  String get certDoneUser =>
      'Jetzt können Sie den Inhalt von Browsern und anderen Apps lesen, die diesem Zertifikat vertrauen. Bei den übrigen sehen Sie Adresse, Zeit und Größe.';

  @override
  String get certDoneSystem =>
      'Jetzt können Sie den Inhalt der meisten Apps lesen. Nach einem Neustart des Telefons muss das Zertifikat erneut installiert werden. Damit das nicht nötig ist, speichern Sie das Magisk-Modul auf dem Bildschirm „Zertifikat“.';

  @override
  String get findings => 'Sicherheitsbefunde';

  @override
  String get findingsText =>
      'Sucht Lecks und Schwachstellen in den aufgezeichneten Anfragen. Nichts verlässt das Telefon.';

  @override
  String get findingsNone => 'Nichts gefunden';

  @override
  String get findingsNoneText =>
      'Hier erscheinen Lecks und Schwachstellen aus den aufgezeichneten Anfragen.';

  @override
  String get findingsHigh => 'Hoch';

  @override
  String get findingsMedium => 'Mittel';

  @override
  String get findingsLow => 'Niedrig';

  @override
  String get findingsFalse => 'Falsch';

  @override
  String get findingsSaveFalse => 'Falsche in Datei speichern';

  @override
  String get findingsNoFalse => 'Noch kein Befund ist als falsch markiert';

  @override
  String get findingsOpen => 'Offen';

  @override
  String get findingsConfirmed => 'Bestätigt';

  @override
  String get findingsNoOpen => 'Keine offenen Befunde';

  @override
  String get findingsNoOpenText => 'Neue erscheinen hier.';

  @override
  String get findingsNoConfirmed => 'Noch keine bestätigten Befunde';

  @override
  String get findingsNoConfirmedText =>
      'Öffnen Sie einen Befund und tippen Sie auf „Bestätigt“, wenn das Problem echt ist.';

  @override
  String get findingsNoFalseText =>
      'Öffnen Sie einen Befund und tippen Sie auf „Falsch“, wenn es kein Problem gibt.';

  @override
  String get finding => 'Befund';

  @override
  String get findingCheck => 'prüfen';

  @override
  String get findingConfirmed => 'Bestätigt';

  @override
  String get findingFalse => 'Falsch';

  @override
  String get findingWhy => 'Warum das wichtig ist';

  @override
  String get findingFix => 'So beheben';

  @override
  String get findingRequests => 'Anfragen mit diesem Befund';

  @override
  String get findingSave => 'Speichern';

  @override
  String get findingSaved => 'Gespeichert';

  @override
  String get findingSavedText =>
      'Mit der Anfrage gespeichert. Der Befund bleibt unter „Gespeicherte Befunde“, auch wenn Sie den Datenverkehr löschen.';

  @override
  String get findingsSaved => 'Gespeicherte Befunde';

  @override
  String get findingsSavedNone => 'Keine gespeicherten Befunde';

  @override
  String get findingsSavedNoneText =>
      'Öffnen Sie einen Befund und tippen Sie auf „Speichern“. Er bleibt hier, auch wenn Anfrage, Host oder App nicht mehr da sind.';

  @override
  String get findingUnsaveTitle => 'Gespeicherten Befund löschen?';

  @override
  String get findingUnsaveText =>
      'Die damit gespeicherten Anfragen werden auch gelöscht.';

  @override
  String get findingRequestHeader => 'Anfrage-Header';

  @override
  String get findingResponseHeader => 'Antwort-Header';

  @override
  String get riskHigh => 'Hoch';

  @override
  String get riskMedium => 'Mittel';

  @override
  String get riskLow => 'Niedrig';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hoch',
      one: '$n hoch',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n mittel',
      one: '$n mittel',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n niedrig',
      one: '$n niedrig',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'Die App sendet einen geheimen Schlüssel: $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Geheimer Schlüssel in einer Antwort: $name';
  }

  @override
  String get fdSecretWhy =>
      'Wer diesen Datenverkehr sieht, kann den Schlüssel nehmen und im Namen des Dienstes handeln: Daten lesen oder Geld ausgeben.';

  @override
  String get fdSecretFix =>
      'Schlüssel widerrufen, einen neuen ausstellen und nur auf dem Server aufbewahren.';

  @override
  String fdTokenElsewhere(String host) {
    return 'Das Token von $host geht an eine andere Seite';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Wer das Token erhält, kann sich als der Nutzer anmelden.';

  @override
  String get fdTokenElsewhereFix =>
      'Das Token nur an den Server senden, der es ausgestellt hat.';

  @override
  String get fdPasswordUrl => 'Passwort in der URL';

  @override
  String get fdPasswordUrlWhy =>
      'URLs bleiben in Serverprotokollen, und mit ihnen das Passwort.';

  @override
  String get fdPasswordUrlFix =>
      'Das Passwort im Body einer POST-Anfrage senden.';

  @override
  String get fdTokenUrl => 'Zugriffstoken in der URL';

  @override
  String get fdTokenUrlWhy =>
      'URLs bleiben in Protokollen und im Verlauf. Wer sie dort liest, kommt ins Konto.';

  @override
  String get fdTokenUrlFix => 'Das Token im Header Authorization senden.';

  @override
  String get fdCleartextLogin => 'Anmeldung ohne Verschlüsselung';

  @override
  String get fdCleartextLoginWhy =>
      'Jeder im selben WLAN sieht das Passwort oder die Sitzung und kann sich als der Nutzer anmelden.';

  @override
  String get fdCleartext => 'Anfragen ohne Verschlüsselung';

  @override
  String get fdCleartextWhy =>
      'Jeder im selben WLAN kann sie lesen und ändern.';

  @override
  String get fdPersonalClear => 'Persönliche Daten ohne Verschlüsselung';

  @override
  String get fdPersonalClearWhy =>
      'Jeder im selben WLAN kann Telefonnummer, Namen oder Geburtsdatum des Nutzers lesen.';

  @override
  String get rulesTitle => 'Sicherheitsregeln';

  @override
  String get rulesBuiltin => 'Eingebaute Regeln';

  @override
  String get rulesBuiltinNote =>
      'Nach diesen Regeln arbeitet die Analyse. Tippen Sie auf eine Regel, um sie ganz zu sehen. Ändern geht nicht, aber jede lässt sich ausschalten oder als Grundlage für eine eigene nehmen.';

  @override
  String get ruleNotReported => 'Niedrige Stufe: aus, bis Sie sie einschalten.';

  @override
  String get rulesSearchHint => 'Name, Id, Muster oder Feld';

  @override
  String get ruleDeleted => 'Regel gelöscht';

  @override
  String get ruleMakeOwn => 'Eigene Regel daraus machen';

  @override
  String get rulesNone => 'Noch keine Regeln';

  @override
  String get rulesNoneText =>
      'Fügen Sie eine Regel hinzu oder importieren Sie einen geteilten Satz, um den Verkehr nach eigenen Mustern zu prüfen.';

  @override
  String get ruleAdd => 'Regel hinzufügen';

  @override
  String get ruleEdit => 'Regel bearbeiten';

  @override
  String get ruleTitleLabel => 'Titel des Fundes';

  @override
  String get ruleLevel => 'Stufe';

  @override
  String get rulePatternKind => 'Treffer';

  @override
  String get ruleContains => 'Enthält';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Groß-/Kleinschreibung ignorieren';

  @override
  String get ruleWhere => 'Wo suchen';

  @override
  String get ruleWhereHint => 'Leer lassen, um überall zu suchen.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'Anfrage-Header';

  @override
  String get ruleWhereReqBody => 'Anfrage-Body';

  @override
  String get ruleWhereRespHeader => 'Antwort-Header';

  @override
  String get ruleWhereRespBody => 'Antwort-Body';

  @override
  String get ruleHost => 'Host (optional)';

  @override
  String get ruleMethod => 'Methode (optional)';

  @override
  String get ruleWhyLabel => 'Warum wichtig (optional)';

  @override
  String get ruleFixLabel => 'Behebung (optional)';

  @override
  String get ruleDelete => 'Löschen';

  @override
  String get ruleNeedsPattern => 'Eine Regel braucht Titel und Muster';

  @override
  String get regexGroupUnclosed => 'Die Klammer ( ist nicht geschlossen';

  @override
  String get regexGroupUnopened => 'Eine Klammer ) zu viel';

  @override
  String get regexClassUnclosed => 'Die Klammer [ ist nicht geschlossen';

  @override
  String get regexNothingToRepeat => 'Davor steht nichts zum Wiederholen';

  @override
  String get regexLookAround =>
      '(?=…), (?!…) und (?<=…) werden nicht unterstützt';

  @override
  String get regexBackReference =>
      'Verweise auf Gruppen wie \\1 werden nicht unterstützt';

  @override
  String get regexEscape => 'Unbekannte Folge nach \\';

  @override
  String get regexTooBig => 'Das Muster ist zu groß';

  @override
  String regexBad(String reason) {
    return 'Fehler im Regex: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, Zeichen $n';
  }

  @override
  String get rulesMine => 'Meine Regeln';

  @override
  String rulesOnN(int n) {
    return 'An ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Aus ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return '$on von $n an';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n von $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Mehr anzeigen ($n)';
  }

  @override
  String get rulesSort => 'Sortieren';

  @override
  String get rulesSortId => 'Nach Nummer';

  @override
  String get rulesSortName => 'Nach Name';

  @override
  String get rulesSortLevel => 'Hohe Stufe zuerst';

  @override
  String ruleBasedOn(String id) {
    return 'Auf Basis von $id';
  }

  @override
  String get ruleBasedOnText =>
      'Die Prüfung ist dieselbe wie in der eingebauten Regel, samt Bedingungen. Titel, Stufe, Host, Methode und die Listen unten sind Ihre.';

  @override
  String get ruleWordsHint =>
      'Durch Kommas getrennt. Leer: wie in der eingebauten Regel.';

  @override
  String get ruleNeedsTitle => 'Eine Regel braucht einen Titel';

  @override
  String ruleBuiltinOn(String id) {
    return '$id ist weiter an und findet dasselbe';
  }

  @override
  String get ruleTurnOff => 'Ausschalten';

  @override
  String get rulesImport => 'Importieren';

  @override
  String get rulesExport => 'Exportieren';

  @override
  String get rulesBadFile => 'Diese Datei ist keine Regelliste';

  @override
  String get settingsRules => 'Sicherheitsregeln';

  @override
  String get settingsRulesText =>
      'Eigene und Community-Regeln für die Verkehrsprüfung';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Regeln hinzugefügt',
      one: '$n Regel hinzugefügt',
      zero: 'Keine neuen Regeln',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Auf HTTPS umstellen und einfaches HTTP in der App abschalten.';

  @override
  String get fdJwtUnsigned => 'Token ohne Signatur';

  @override
  String fdJwtGuessable(String key) {
    return 'Token mit erratbarem Schlüssel: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Jeder kann so ein Token für jeden Nutzer erstellen und sich damit anmelden.';

  @override
  String get fdJwtForgeFix =>
      'Tokens mit einem langen Zufallsschlüssel signieren und unsignierte ablehnen.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Das Token gilt $n Tage',
      one: 'Das Token gilt $n Tag',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'Das Token läuft nie ab';

  @override
  String get fdJwtLongWhy =>
      'Ein gestohlenes Token funktioniert die ganze Zeit weiter.';

  @override
  String get fdJwtLongFix =>
      'Tokens für Minuten oder Stunden ausstellen und mit einem Refresh-Token erneuern.';

  @override
  String get fdPasswordAnswer => 'Passwort in einer Antwort';

  @override
  String get fdPasswordAnswerWhy =>
      'Der Server sollte ein Passwort nie zurückgeben, auch nicht als Hash: Ein Hash lässt sich knacken.';

  @override
  String get fdPasswordAnswerFix => 'Dieses Feld aus der Antwort entfernen.';

  @override
  String fdClientTrusted(String field) {
    return 'Die App setzt „$field“ selbst';
  }

  @override
  String get fdClientTrustedWhy =>
      'Wenn der Server das glaubt, kann jeder einen eigenen Wert einsetzen. Ändern Sie ihn in der Anfrage und sehen Sie, was der Server tut.';

  @override
  String get fdClientTrustedFix =>
      'Den Wert auf dem Server berechnen und den gesendeten ignorieren.';

  @override
  String fdObjectId(String name) {
    return 'Zugriff über Nummer: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Prüft der Server den Besitzer nicht, öffnet eine andere Nummer fremde Daten. Testen Sie es mit zwei eigenen Konten.';

  @override
  String get fdObjectIdFix =>
      'Auf dem Server prüfen, dass der Eintrag dem Nutzer gehört.';

  @override
  String fdSharedLogin(String login) {
    return 'Ein Login für alle: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'Die App meldet sich mit eigenem Konto an. Jeder kann dieses Passwort aus der App holen und den Server in ihrem Namen nutzen.';

  @override
  String get fdSharedLoginFix =>
      'Passwort aus der App entfernen, auf dem Server ändern und jedem Nutzer eigenen Zugang geben.';

  @override
  String get fdUrlPhone => 'Telefonnummer in der URL';

  @override
  String get fdUrlEmail => 'E-Mail-Adresse in der URL';

  @override
  String get fdUrlPersonWhy =>
      'URLs bleiben in den Logs von Servern und Proxys, und eine andere Nummer oder Adresse ist schnell eingesetzt. Prüfen Sie mit zwei eigenen Konten, was der Server antwortet.';

  @override
  String get fdUrlPersonFix =>
      'Im Body der Anfrage senden und auf dem Server prüfen, wer fragt.';

  @override
  String get fdLookupPhone => 'Personensuche per Telefonnummer';

  @override
  String get fdLookupEmail => 'Personensuche per E-Mail';

  @override
  String get fdLookupWhy =>
      'Antwortet der Server auf jede Nummer oder Adresse, lassen sich fremde Daten durch Ausprobieren sammeln. Testen Sie es mit zwei eigenen Konten.';

  @override
  String get fdLookupFix => 'Nur Daten des angemeldeten Nutzers zurückgeben.';

  @override
  String fdServerError(String what) {
    return 'Der Fehler verrät interne Details: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Er zeigt, wie Code und Datenbank aufgebaut sind. Das erleichtert Angriffe.';

  @override
  String get fdServerErrorFix =>
      'Allgemein antworten und die Details im Serverprotokoll lassen.';

  @override
  String get fdDatabase => 'Datenbankadresse mit Passwort';

  @override
  String get fdDatabaseWhy =>
      'Wer sie sieht, kann sich bei der Datenbank anmelden und alles lesen oder ändern, falls sie aus dem Internet erreichbar ist.';

  @override
  String get fdDatabaseFix =>
      'Passwort ändern, die Adresse nur auf dem Server aufbewahren und die Datenbank für Verbindungen von außen sperren.';

  @override
  String fdServerFile(String what) {
    return 'Der Server gibt eine eigene Datei heraus: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Dateien des Servers sind nicht für Nutzer gedacht. Oft lassen sich dann auch andere lesen, auch solche mit Passwörtern.';

  @override
  String get fdServerFileFix =>
      'Dateipfade nicht aus Angaben der App bilden und prüfen, dass Code ausgeführt und nicht als Text gesendet wird.';

  @override
  String get fdJavaObject => 'Die App sendet ein Java-Objekt';

  @override
  String get fdJavaObjectWhy =>
      'Entpackt der Server es ungeprüft, kann ein verändertes Objekt ihn fremden Code ausführen lassen.';

  @override
  String get fdJavaObjectFix =>
      'Einfache Daten wie JSON senden. Sind Java-Objekte nötig, nur bekannte Klassen erlauben.';

  @override
  String get fdInternal => 'Interne Adresse in einer Antwort';

  @override
  String get fdInternalWhy =>
      'Sie zeigt, wie das Netz hinter dem Server aufgebaut ist.';

  @override
  String get fdInternalFix => 'Nur öffentliche Adressen herausgeben.';

  @override
  String fdVersion(String version) {
    return 'Der Server nennt seine Version: $version';
  }

  @override
  String get fdVersionWhy =>
      'Bekannte Lücken dieser Version sind leicht zu finden.';

  @override
  String get fdVersionFix =>
      'Die Version in den Servereinstellungen verbergen.';

  @override
  String get fdCard => 'Volle Kartennummer in einer Antwort';

  @override
  String get fdCardWhy => 'Wer die Antwort bekommt, bekommt die Kartennummer.';

  @override
  String get fdCardFix => 'Nur die letzten vier Ziffern senden.';

  @override
  String get fdTrackerEmail => 'E-Mail-Adresse geht an Analysedienst';

  @override
  String get fdTrackerPhone => 'Telefonnummer geht an Analysedienst';

  @override
  String get fdTrackerLocation => 'Standort geht an Analysedienst';

  @override
  String get fdTrackerIban => 'Bankkontonummer geht an Analysedienst';

  @override
  String get fdTrackerWhy =>
      'Eine andere Firma erhält persönliche Daten des Nutzers, oft ohne sein Wissen.';

  @override
  String get fdTrackerFix =>
      'Weglassen oder stattdessen eine zufällige Kennung senden.';

  @override
  String get steps => 'Schritte';

  @override
  String get stepsEmptyTitle => 'Noch keine Schritte';

  @override
  String get stepsEmptyText =>
      'Schalten Sie in der Übersicht die Bildschirmfotos ein, tippen Sie auf „Starten“ und benutzen Sie die App. Jeder Schritt zeigt den Bildschirm und die Anfragen dieses Moments.';

  @override
  String stepN(int n) {
    return 'Schritt $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Anfragen',
      one: '$n Anfrage',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'Vorher';

  @override
  String get stepAfter => 'Nachher';

  @override
  String stepBackgroundN(int n) {
    return 'Im Hintergrund: $n';
  }

  @override
  String stepMoreN(int n) {
    return '$n weitere';
  }

  @override
  String get pictureProtected =>
      'Die App lässt nicht zu, dass dieser Bildschirm aufgenommen wird';

  @override
  String get pictureHidden => 'Die App war nicht auf dem Bildschirm';

  @override
  String get pictureStopped => 'Die Aufnahme war bereits beendet';

  @override
  String get pictureGone => 'Gelöscht, um Speicherplatz freizugeben';

  @override
  String get filmScreen => 'Bildschirmfotos';

  @override
  String get filmTitle => 'Was war auf dem Bildschirm?';

  @override
  String get filmText =>
      'Wenn die App Anfragen sendet, macht HttpSapsan davor und nach den Antworten je ein Bildschirmfoto. Die Bilder bleiben auf diesem Telefon.';

  @override
  String get filmOneApp =>
      'Android fragt, was geteilt werden soll. Wählen Sie eine einzelne App: Dann kommen weder Benachrichtigungen noch andere Apps auf die Bilder.';

  @override
  String get filmWhole =>
      'Der ganze Bildschirm wird aufgenommen, mit Benachrichtigungen und anderen Apps. Das schwebende Fenster erscheint währenddessen nicht.';

  @override
  String get filmEnded =>
      'Die Aufnahme ist beendet, der Mitschnitt läuft weiter. Schalten Sie sie für weitere Bilder wieder ein.';

  @override
  String get filmContinue => 'Weiter';

  @override
  String get stepOnScreen => 'Was auf dem Bildschirm war';

  @override
  String stepsSelectedN(int n) {
    return 'Ausgewählt: $n';
  }

  @override
  String get stepsSelectAll => 'Alle auswählen';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Schritte löschen?',
      one: '$n Schritt löschen?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'Die Bilder werden mitgelöscht. Die Anfragen bleiben in der Liste.';

  @override
  String get report => 'Bericht';

  @override
  String get reportReview =>
      'Alles auf diesen Bildern kommt in den Bericht. Übermalen Sie, was andere nicht sehen sollen, oder entfernen Sie das Bild.';

  @override
  String get reportHide => 'Tokens und Passwörter verbergen';

  @override
  String get reportHideOn =>
      'Namen, Adressen und andere persönliche Daten in den Anfragen bleiben, wie sie sind.';

  @override
  String get reportHideOff =>
      'Wer den Bericht öffnet, sieht die Tokens und Passwörter und kann damit womöglich in das Konto gelangen.';

  @override
  String get reportBodies => 'Bodys der Anfragen und Antworten';

  @override
  String get reportPaint => 'Übermalen';

  @override
  String get reportPaintHint =>
      'Ziehen Sie ein Rechteck über das, was andere nicht sehen sollen. Mit zwei Fingern verschieben und zoomen.';

  @override
  String get reportTakeOut => 'Bild entfernen';

  @override
  String get reportPutBack => 'Zurückholen';

  @override
  String get reportTakenOut => 'Das Bild wurde entfernt';

  @override
  String get reportSave => 'Speichern';

  @override
  String get reportShare => 'Teilen';

  @override
  String get reportHidden => 'verborgen';

  @override
  String reportCut(String size) {
    return 'Nur der Anfang wird gezeigt, insgesamt $size';
  }

  @override
  String get reportNoteHidden =>
      'Tokens, Passwörter und Cookies sind verborgen. Dieselbe Nummer steht für denselben Wert.';

  @override
  String get reportNoteTime =>
      'Bilder und Anfragen sind nur über die Zeit zugeordnet: Es ist nicht sicher, dass genau dieser Bildschirm sie gesendet hat.';
}
