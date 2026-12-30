// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class StringsPl extends Strings {
  StringsPl([String locale = 'pl']) : super(locale);

  @override
  String get searchHint => 'Host, ścieżka, status, aplikacja';

  @override
  String get clear => 'Wyczyść';

  @override
  String get certificate => 'Certyfikat';

  @override
  String get appsToCapture => 'Przechwytywane aplikacje';

  @override
  String get settings => 'Ustawienia';

  @override
  String get exportHar => 'Eksportuj wszystko do HAR';

  @override
  String get certMissing =>
      'Certyfikat HttpSapsan nie jest zainstalowany, więc HTTPS pozostaje zaszyfrowany.';

  @override
  String get address => 'Adres';

  @override
  String get copyAddress => 'Kopiuj adres';

  @override
  String get deleteRequest => 'Usuń żądanie';

  @override
  String get analyticsFilters => 'Filtry analityki';

  @override
  String get exitAgain => 'Jeszcze raz „Wstecz”, aby wyjść';

  @override
  String get addAppsShort => 'Dodaj aplikacje';

  @override
  String get waitingTitle => 'Oczekiwanie na ruch';

  @override
  String get waitingText =>
      'Otwórz jedną z wybranych aplikacji albo odśwież w niej stronę.';

  @override
  String get emptyOverviewTitle => 'Przegląd sesji';

  @override
  String get emptyOverviewText =>
      'Tutaj pojawi się stan przechwytywania oraz liczniki żądań, hostów i ruchu.';

  @override
  String get emptyTrafficTitle => 'Żądania';

  @override
  String get emptyTrafficText =>
      'Tutaj pojawi się każde żądanie wybranych aplikacji: metoda, ścieżka, status i czas.';

  @override
  String get emptyHostsTitle => 'Hosty';

  @override
  String get emptyHostsText =>
      'Tutaj pojawią się serwery, z którymi łączą się aplikacje, wraz z endpointami, metodami i statusami.';

  @override
  String get emptyAnalyticsTitle => 'Analityka';

  @override
  String get emptyAnalyticsText =>
      'Tutaj pojawią się żądania w czasie, najczęstsze endpointy, statusy i opóźnienia.';

  @override
  String get close => 'Zamknij';

  @override
  String get certUserOnlyShort => 'Nie każda aplikacja jest odszyfrowana';

  @override
  String get certUserOnly =>
      'Certyfikat w magazynie użytkownika: przeglądarki i aplikacje, które na to pozwalają, są odszyfrowywane, inne aplikacje pokazują tylko metadane.';

  @override
  String get setUp => 'Skonfiguruj';

  @override
  String get retry => 'Ponów';

  @override
  String get waiting => 'Oczekiwanie na ruch…';

  @override
  String get start => 'Start';

  @override
  String get stop => 'Zatrzymaj';

  @override
  String savedTo(String p) {
    return 'Zapisano w $p';
  }

  @override
  String get wholePhone => 'Cały telefon';

  @override
  String get wholePhoneTitle => 'Cały ruch telefonu';

  @override
  String get wholePhoneNote =>
      'Tylko metadane dla aplikacji, które nie ufają certyfikatowi.';

  @override
  String get wholePhoneConfirmTitle => 'Przechwytywać cały telefon?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Wybrane aplikacje ($n) zostaną usunięte z listy.';
  }

  @override
  String get pickScopeHint =>
      'Aby zacząć, wybierz aplikacje do przechwytywania albo cały telefon.';

  @override
  String get noScope => 'Nic nie wybrano';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Wybrano $n aplikacji',
      many: 'Wybrano $n aplikacji',
      few: 'Wybrano $n aplikacje',
      one: 'Wybrano $n aplikację',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Wybierz';

  @override
  String get addApps => 'Dodaj aplikacje';

  @override
  String get addAppsHint =>
      'Wybierz aplikacje, których ruch chcesz widzieć, albo cały telefon.';

  @override
  String get selectedApps => 'Przechwytywane aplikacje';

  @override
  String get addApp => 'Dodaj aplikację';

  @override
  String appRemoved(String app) {
    return 'Usunięto $app z listy';
  }

  @override
  String get lastAppTitle => 'Zatrzymać przechwytywanie?';

  @override
  String get lastAppText =>
      'Gdy nic nie jest wybrane, nie ma czego przechwytywać, więc przechwytywanie się zatrzyma.';

  @override
  String get stopCapture => 'Zatrzymaj przechwytywanie';

  @override
  String get undo => 'Cofnij';

  @override
  String hostRemoved(String host) {
    return 'Usunięto $host wraz z żądaniami';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Usunięto $app z listy wraz z $n żądania',
      many: 'Usunięto $app z listy wraz z $n żądaniami',
      few: 'Usunięto $app z listy wraz z $n żądaniami',
      one: 'Usunięto $app z listy wraz z $n żądaniem',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Filtry hostów';

  @override
  String get hostsFilterApps => 'Aplikacje';

  @override
  String get hostsFilterStatusHint =>
      'Hosty z co najmniej jednym takim żądaniem';

  @override
  String get deleteShownHosts => 'Usuń widoczne hosty';

  @override
  String get deleteShownHostsTitle => 'Usunąć widoczne hosty?';

  @override
  String get deleteShownFlows => 'Usuń widoczne żądania';

  @override
  String get deleteShownFlowsTitle => 'Usunąć widoczne żądania?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Zostanie usunięte $n żądania.',
      many: 'Zostanie usuniętych $n żądań.',
      few: 'Zostaną usunięte $n żądania.',
      one: 'Zostanie usunięte $n żądanie.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Wyczyścić wszystko?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return 'Zostaną usunięte: $hosts i $requests.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'Przypięte żądania pozostaną: $pinned.';
  }

  @override
  String get swipeToRemove => 'Przesuń aplikację w bok, aby ją usunąć';

  @override
  String get vpnDenied => 'Nie przyznano uprawnienia VPN';

  @override
  String get vpnFailed => 'Nie udało się utworzyć interfejsu VPN';

  @override
  String get vpnNoApps =>
      'Żadnej z wybranych aplikacji nie ma już na tym telefonie. Wybierz aplikacje ponownie.';

  @override
  String get navOverview => 'Przegląd';

  @override
  String get navTraffic => 'Ruch';

  @override
  String get notCapturingTitle => 'Bez przechwytywania';

  @override
  String get capturingTitle => 'Przechwytywanie';

  @override
  String get certStateMissing =>
      'Certyfikat niezainstalowany: HTTPS pozostaje zaszyfrowany';

  @override
  String get change => 'Zmień';

  @override
  String get capturedRequests => 'Przechwycone żądania';

  @override
  String perMinute(int n) {
    return '+$n żąd./min';
  }

  @override
  String get uniqueHosts => 'Unikalne hosty';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return 'Odszyfrowane: $decrypted · tylko metadane: $metadata';
  }

  @override
  String get uploaded => 'Wysłano';

  @override
  String get uploadedText => 'Z aplikacji do serwerów';

  @override
  String get downloaded => 'Odebrano';

  @override
  String get downloadedText => 'Z serwerów do aplikacji';

  @override
  String viewAll(String n) {
    return 'Pokaż wszystkie ($n)';
  }

  @override
  String get selectApps => 'Wybierz aplikacje';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Tylko metadane: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff => 'Odszyfrowywanie wyłączone w Ustawieniach.';

  @override
  String get metadataOnlyNoteMissing => 'Certyfikat nie jest zainstalowany.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Ich aplikacje nie ufają certyfikatowi użytkownika albo hosty są na liście wykluczeń.';

  @override
  String get metadataOnlyNoteNone =>
      'Ich aplikacje najpewniej stosują pinning certyfikatów albo hosty są na liście wykluczeń.';

  @override
  String get show => 'Pokaż';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n żądania',
      many: '$n żądań',
      few: '$n żądania',
      one: '$n żądanie',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Filtry';

  @override
  String get apply => 'Zastosuj';

  @override
  String get lawfulUse =>
      'Używaj HttpSapsan tylko z aplikacjami i usługami, które należą do Ciebie lub które możesz testować.';

  @override
  String get supportDev => 'Wesprzyj rozwój';

  @override
  String get supportDevText => 'Datek na nowe funkcje i poprawki';

  @override
  String get updateAsk => 'Sprawdzać nowe wersje?';

  @override
  String get updateAskText =>
      'Raz na godzinę HttpSapsan będzie pytać GitHuba o najnowszą wersję. To, co przechwytujesz, zostaje na telefonie.';

  @override
  String get updateAskYes => 'Sprawdzaj';

  @override
  String get updateAskNo => 'Nie, dziękuję';

  @override
  String updateOut(String version) {
    return 'Jest wersja $version';
  }

  @override
  String get updatesSetting => 'Sprawdzaj automatycznie';

  @override
  String get updatesSettingText => 'Raz na godzinę, na GitHubie.';

  @override
  String versionTitle(String version) {
    return 'Wersja $version';
  }

  @override
  String get versionCheck => 'Sprawdź aktualizacje';

  @override
  String get versionChecking => 'Sprawdzanie aktualizacji…';

  @override
  String get versionLatest => 'Masz najnowszą wersję';

  @override
  String get versionCheckedNow => 'Sprawdzono przed chwilą';

  @override
  String get versionNoAnswer => 'GitHub nie odpowiedział. Spróbuj później';

  @override
  String get updates => 'Aktualizacje';

  @override
  String versionIsLatest(String version) {
    return 'Wersja $version, najnowsza';
  }

  @override
  String versionChecked(String when) {
    return 'Sprawdzono: $when';
  }

  @override
  String versionMine(String version) {
    return 'Masz $version';
  }

  @override
  String get updateNow => 'Zaktualizuj';

  @override
  String get updateDownload => 'Pobierz';

  @override
  String get updateInBrowser =>
      'Plik APK pobierze się w przeglądarce. Otwórz go, aby zainstalować nową wersję. Dane pozostaną.';

  @override
  String get whatsNew => 'Co nowego';

  @override
  String get updateStops => 'Aktualizacja zatrzymuje przechwytywanie';

  @override
  String get noLinkApp => 'Żadna aplikacja nie może otworzyć tego linku';

  @override
  String get licences => 'Licencje zewnętrzne';

  @override
  String get licencesText => 'Komponenty rdzenia, pakiety Flutter i Dart';

  @override
  String get resetFilters => 'Resetuj';

  @override
  String get fStatus => 'Status';

  @override
  String get fMethod => 'Metoda';

  @override
  String get fType => 'Treść';

  @override
  String get fErrors => 'Błędy';

  @override
  String get fOther => 'Inne';

  @override
  String get fImages => 'Obrazy';

  @override
  String get fText => 'Tekst';

  @override
  String get onlyPinned => 'Tylko przypięte';

  @override
  String get hideTunnels => 'Ukryj nieodszyfrowane';

  @override
  String get pinned => 'Przypięte';

  @override
  String get pin => 'Przypnij';

  @override
  String get unpin => 'Odepnij';

  @override
  String get replay => 'Powtórz';

  @override
  String get editAndSend => 'Edytuj i wyślij';

  @override
  String get replayTimes => 'Powtórz kilka razy';

  @override
  String get replayCountTitle => 'Ile razy powtórzyć';

  @override
  String get replayCustom => 'Własna liczba';

  @override
  String get replayCustomTitle => 'Liczba powtórzeń';

  @override
  String replayProgress(int done, int total) {
    return 'Powtarzanie… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Powtórzono $ok/$total';
  }

  @override
  String get onlyThisApp => 'Tylko ta aplikacja';

  @override
  String get onlyThisHost => 'Tylko ten host';

  @override
  String get delete => 'Usuń';

  @override
  String get replayTag => 'powtórka';

  @override
  String get sending => 'Wysyłanie…';

  @override
  String shown(int a, int b) {
    return '$a z $b';
  }

  @override
  String get scope => 'Wybrane hosty';

  @override
  String get scopeOnly => 'Przechwytuj tylko wybrane hosty';

  @override
  String scopeOnlyChip(int n) {
    return 'Tylko wybrane hosty: $n';
  }

  @override
  String get scopeOnlyText =>
      'Inne hosty przechodzą bezpośrednio: bez odszyfrowania i bez wpisu na liście.';

  @override
  String get onlyScopeView => 'Pokaż tylko wybrane hosty';

  @override
  String get addToScope => 'Dodaj do wybranych hostów';

  @override
  String addedToScope(String h) {
    return 'Dodano $h do wybranych hostów';
  }

  @override
  String get hosts => 'Hosty';

  @override
  String get searchHosts => 'Szukaj hostów';

  @override
  String get scopeEmpty =>
      'Nic nie wybrano: wszystkie hosty są widoczne i przechwytywane.';

  @override
  String get hostsHint => 'Zaznacz hosty, z którymi pracujesz.';

  @override
  String get pipOffTitle => 'Pływające okno jest wyłączone';

  @override
  String get pipOffText =>
      'Tryb „Obraz w obrazie” jest wyłączony dla HttpSapsan w ustawieniach Androida, więc aplikacja nie może zmniejszyć się do pływającego okna podczas przechwytywania.';

  @override
  String get notNow => 'Nie teraz';

  @override
  String get openSettings => 'Otwórz ustawienia';

  @override
  String get noHostsYet =>
      'Nie przechwycono jeszcze hostów: włącz przechwytywanie i otwórz aplikację.';

  @override
  String get composer => 'Żądanie';

  @override
  String get send => 'Wyślij';

  @override
  String get params => 'Parametry';

  @override
  String get addRow => 'Dodaj';

  @override
  String get name => 'Nazwa';

  @override
  String get value => 'Wartość';

  @override
  String get formatJson => 'Formatuj JSON';

  @override
  String get http1Only => 'Tylko HTTP/1.1';

  @override
  String get bodyHint => 'Treść żądania';

  @override
  String get queryParams => 'Parametry zapytania';

  @override
  String get cookies => 'Cookies';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Drzewo';

  @override
  String get timing => 'Czasy';

  @override
  String get connection => 'Połączenie';

  @override
  String get overview => 'Przegląd';

  @override
  String get request => 'Żądanie';

  @override
  String get response => 'Odpowiedź';

  @override
  String messages(int n) {
    return 'Wiadomości ($n)';
  }

  @override
  String get copyUrl => 'Kopiuj URL';

  @override
  String get copyCurl => 'Kopiuj jako cURL';

  @override
  String get saveHar => 'Zapisz jako HAR';

  @override
  String get curlBodyFile =>
      'Skopiowano cURL. Treść binarną zapisz osobno w pliku body.bin';

  @override
  String copied(String what) {
    return 'Skopiowano: $what';
  }

  @override
  String get protocol => 'Protokół';

  @override
  String get status => 'Status';

  @override
  String get state => 'Stan';

  @override
  String get error => 'Błąd';

  @override
  String get started => 'Rozpoczęto';

  @override
  String get duration => 'Czas trwania';

  @override
  String get sent => 'Wysłano';

  @override
  String get received => 'Odebrano';

  @override
  String get contentType => 'Typ treści';

  @override
  String get app => 'Aplikacja';

  @override
  String get client => 'Klient';

  @override
  String get server => 'Serwer';

  @override
  String get live => 'trwa';

  @override
  String get noTls => 'bez TLS';

  @override
  String bytes(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size bajta',
      many: '$size bajtów',
      few: '$size bajty',
      one: '$size bajt',
    );
    return '$_temp0';
  }

  @override
  String chars(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size znaku',
      many: '$size znaków',
      few: '$size znaki',
      one: '$size znak',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Pokaż wartość';

  @override
  String get hideValue => 'Ukryj wartość';

  @override
  String get copyValue => 'Kopiuj wartość';

  @override
  String get base64Text => 'Tekst';

  @override
  String get base64Invalid => 'Nieprawidłowy base64';

  @override
  String get base64Binary => 'Dane binarne, pokazane jako hex';

  @override
  String get base64Open => 'Dekoduj base64';

  @override
  String get base64Pad => 'Dopełnienie „=”';

  @override
  String get base64InBody => 'Base64 w treści';

  @override
  String get base64ShowInTree => 'Pokaż w drzewie';

  @override
  String valueCopied(String name) {
    return 'Skopiowano wartość $name';
  }

  @override
  String get showMore => 'Pokaż więcej';

  @override
  String get showLess => 'Pokaż mniej';

  @override
  String headers(int n) {
    return 'Nagłówki ($n)';
  }

  @override
  String get body => 'Treść';

  @override
  String get noBody => 'Brak treści';

  @override
  String get waitingBody => 'Oczekiwanie na treść…';

  @override
  String get pretty => 'Format';

  @override
  String get text => 'Tekst';

  @override
  String get allShort => 'WSZYSTKIE';

  @override
  String get analytics => 'Analityka';

  @override
  String get desktopTitle => 'Tryb desktopowy';

  @override
  String get desktopMode => 'Tryb desktopowy';

  @override
  String get desktopModeText =>
      'Żądania są widoczne także w przeglądarce na komputerze, w dużym interfejsie.';

  @override
  String get desktopWifi => 'Przez Wi-Fi';

  @override
  String get desktopWifiText =>
      'Wyłączone: tylko przez USB (adb). Włączone: tylko przez Wi-Fi, z komputera w tej samej sieci, z kodem.';

  @override
  String get desktopAutoOff => 'Wyłącz, jeśli nikt nie używa przez godzinę';

  @override
  String get desktopAutoOffText =>
      'Strona się liczy, gdy jej karta przeglądarki jest widoczna; ukryta karta lub zminimalizowane okno nie.';

  @override
  String get desktopWaiting => 'Uruchamianie…';

  @override
  String get desktopWaitingWifi =>
      'Oczekiwanie na Wi-Fi: serwer zacznie nasłuchiwać, gdy telefon połączy się z siecią Wi-Fi.';

  @override
  String get desktopOffIdle => 'Wyłączono: nikt nie używał przez godzinę.';

  @override
  String desktopFailed(String e) {
    return 'Serwer się nie uruchomił: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Nie można otworzyć portu na adresie Wi-Fi, ponowna próba nastąpi automatycznie: $e';
  }

  @override
  String get desktopNoNotification =>
      'Powiadomienia HttpSapsan są wyłączone: nic poza aplikacją nie pokazuje, że serwer działa, a powiadomienie nie może go wyłączyć. Włącz je albo wyłącz tryb desktopowy po zakończeniu pracy.';

  @override
  String get desktopCode => 'Kod logowania';

  @override
  String desktopRunning(String address, int sessions) {
    return 'Działa na $address · zalogowane przeglądarki: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Wpisane błędne kody: $n. Jeśli to nie ty, wyłącz tutaj „Przez Wi-Fi”.';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Wpisane błędne kody: $n. Jeśli to nie ty, wyłącz tryb desktopowy: kodów próbuje aplikacja na tym telefonie lub ktoś z dostępem do niego przez adb.';
  }

  @override
  String get desktopUsbTitle => 'Przez USB';

  @override
  String get desktopUsbStep1 =>
      '1. Podłącz telefon z włączonym debugowaniem USB.';

  @override
  String get desktopUsbStep2 => '2. Na komputerze uruchom:';

  @override
  String get desktopUsbStep3 => '3. Otwórz w przeglądarce i wpisz kod:';

  @override
  String get desktopWifiTitle => 'Przez Wi-Fi';

  @override
  String get desktopWifiStep =>
      'Otwórz na komputerze w tej samej sieci i wpisz kod:';

  @override
  String get desktopWifiNote =>
      'Połączenie jest szyfrowane. Przeglądarka raz ostrzeże, że nie zna certyfikatu telefonu: mimo to przejdź na stronę.';

  @override
  String get desktopFingerprint =>
      'Aby upewnić się, że nikt nie przechwytuje połączenia, porównaj odcisk SHA-256 certyfikatu w przeglądarce z tym:';

  @override
  String get desktopSecurity =>
      'Każdy, kto zna kod, widzi przechwycony ruch, w tym hasła i tokeny. Pięć błędnych kodów zmienia kod i na pewien czas blokuje logowanie. Serwer działa, dopóki przełącznik jest włączony, z przechwytywaniem lub bez, a informuje o tym powiadomienie.';

  @override
  String desktopBar(String code, int port) {
    return 'Desktop · kod $code · port $port';
  }

  @override
  String get desktopBarWaiting => 'Desktop · oczekiwanie na Wi-Fi';

  @override
  String get minutes15 => '15 min';

  @override
  String get hour1 => '1 godz.';

  @override
  String get allTime => 'Wszystko';

  @override
  String get noDataInWindow => 'Brak żądań w tym okresie.';

  @override
  String get requestsOverTime => 'Żądania w czasie';

  @override
  String peakAvg(int peak, String avg) {
    return 'Szczyt: $peak żąd./min · Śr.: $avg żąd./min';
  }

  @override
  String get statusDistribution => 'Rozkład statusów HTTP';

  @override
  String get status2xx => '2xx Sukces';

  @override
  String get status3xx => '3xx Przekierowanie / cache';

  @override
  String get status4xx => '4xx Błąd klienta';

  @override
  String get status5xx => '5xx Błąd serwera';

  @override
  String get statusErrors => 'Błędy połączenia';

  @override
  String get latencyP50 => 'Opóźnienie p50';

  @override
  String get latencyP95 => 'Opóźnienie p95';

  @override
  String get latencyMax => 'Maks.';

  @override
  String get topEndpoints => 'Najczęstsze endpointy';

  @override
  String inListN(int n) {
    return 'Na liście: $n';
  }

  @override
  String userAppsN(int n) {
    return 'Użytkownika ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'Systemowe ($n)';
  }

  @override
  String get systemBadge => 'Systemowa';

  @override
  String get addedBadge => 'Dodana';

  @override
  String get chosenBadge => 'Wybrana';

  @override
  String get searchInBody => 'Szukaj w treści…';

  @override
  String get noMatches => 'Brak dopasowań';

  @override
  String get prevMatch => 'Poprzednie dopasowanie';

  @override
  String get nextMatch => 'Następne dopasowanie';

  @override
  String get clearSearch => 'Wyczyść wyszukiwanie';

  @override
  String get wrapLines => 'Zawijaj długie wiersze';

  @override
  String get highlightOffLarge =>
      'Sformatowana treść jest za duża: wyświetlono bez podświetlania';

  @override
  String get highlightAll => 'Podświetl wszystko';

  @override
  String endpointsN(int n) {
    return 'Endpointy ($n)';
  }

  @override
  String hostsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hosta',
      many: '$n hostów',
      few: '$n hosty',
      one: '$n host',
    );
    return '$_temp0';
  }

  @override
  String get searchHostsHint => 'Szukaj domeny lub endpointu…';

  @override
  String allHostsN(int n) {
    return 'Wszystkie ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Odszyfrowane ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Metadane ($n)';
  }

  @override
  String get tunnelledBadge => 'Tylko metadane';

  @override
  String get trustYes => 'Treść widoczna';

  @override
  String get trustYesText =>
      'Ta aplikacja akceptuje certyfikat, który sam zainstalujesz. Gdy certyfikat HttpSapsan jest zainstalowany, jej żądania są odszyfrowywane. Hosty z pinningiem pokazują tylko metadane.';

  @override
  String get trustPart => 'Treść widoczna dla części hostów';

  @override
  String trustPartText(String hosts) {
    return 'Ta aplikacja akceptuje zainstalowany przez ciebie certyfikat tylko dla tych hostów:\n$hosts\n\nPozostałe pokazują tylko metadane.';
  }

  @override
  String get trustNoText =>
      'Ta aplikacja akceptuje tylko certyfikaty systemowe, jak większość aplikacji od Androida 7. Widać jej hosty, rozmiary i czasy, ale nie treść. Jeśli to twoja aplikacja, zezwól na certyfikaty użytkownika w jej wersji debug.';

  @override
  String get trustMaybe => 'Pokaże to tylko próba';

  @override
  String get trustMaybeText =>
      'Ta aplikacja sprawdza certyfikaty po swojemu. HttpSapsan spróbuje ją odszyfrować, a host, który odmówi, przejdzie tylko z metadanymi.';

  @override
  String get hostRejectedNone =>
      'Aplikacja odrzuciła certyfikat: najpewniej przypina własny.';

  @override
  String get hostRejectedLogs =>
      'Aplikacja odrzuciła certyfikat: Android 17 sprawdza go surowiej. Zainstaluj certyfikat ponownie.';

  @override
  String get hostRejectedMissing =>
      'Certyfikat nie jest zainstalowany, więc treść nie jest odszyfrowywana.';

  @override
  String get hostRejectedUserOnly =>
      'Aplikacja nie ufa certyfikatowi użytkownika.';

  @override
  String get hostTunnelText => 'Tylko metadane: treść nie jest odszyfrowywana.';

  @override
  String get endpointsShort => 'Endpointy';

  @override
  String get hideShort => 'Ukryj';

  @override
  String reqShort(int n) {
    return '$n żąd.';
  }

  @override
  String get decoded => 'zdekodowano';

  @override
  String get truncated => 'przycięto';

  @override
  String get copy => 'Kopiuj';

  @override
  String get cannotRenderImage => 'Nie można wyświetlić obrazu';

  @override
  String get noMessages => 'Brak wiadomości';

  @override
  String get notDecryptedTitle => 'Nieodszyfrowane';

  @override
  String get protocolTlsTunnel => 'Tunel TLS';

  @override
  String get protocolTlsNotHttp => 'TLS (nie HTTP)';

  @override
  String get noHttpTitleNotHttp => 'To nie HTTP';

  @override
  String get noHttpTitleDecrypted => 'Odszyfrowano, to nie HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'To połączenie TLS przeszło bez odszyfrowania, więc jego nagłówki i treść nie są widoczne, tylko metadane. Certyfikat jest w magazynie systemowym, więc aplikacja najpewniej stosuje pinning certyfikatów albo host jest na liście wykluczeń.';

  @override
  String get notDecryptedTunnelMissing =>
      'To połączenie TLS przeszło bez odszyfrowania, więc jego nagłówki i treść nie są widoczne, tylko metadane. Certyfikat HttpSapsan nie jest zainstalowany na tym telefonie, więc aplikacje mu nie ufają; host może też być na liście wykluczeń.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'To połączenie TLS przeszło bez odszyfrowania, więc jego nagłówki i treść nie są widoczne, tylko metadane. Zwykle aplikacja nie ufa certyfikatowi użytkownika; może też stosować pinning certyfikatów albo host jest na liście wykluczeń.';

  @override
  String get notDecryptedTlsNotHttp =>
      'Połączenie zostało odszyfrowane, ale nie przenosi HTTP (np. powiadomień push lub MQTT), więc nie ma nagłówków do pokazania. Jeśli nic nie zostało wysłane w żadną stronę, aplikacja zamknęła je zaraz po uzgadnianiu TLS: niektóre aplikacje same sprawdzają certyfikat serwera i się rozłączają.';

  @override
  String get notDecryptedTcp =>
      'To zwykłe połączenie TCP, nie HTTP: zapisywany jest tylko jego rozmiar.';

  @override
  String flowErrorCertMissing(String r) {
    return 'Aplikacja odrzuciła certyfikat HttpSapsan$r: nie jest zainstalowany na tym telefonie, więc żadna aplikacja mu nie ufa. Zainstaluj go na ekranie „Certyfikat”. Host przechodzi teraz bez odszyfrowania, tylko metadane.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'Aplikacja odrzuciła certyfikat HttpSapsan$r, choć jest on w magazynie systemowym: najpewniej stosuje pinning certyfikatów. Host przechodzi teraz bez odszyfrowania, tylko metadane.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'Aplikacja odrzuciła certyfikat HttpSapsan$r: od Androida 17 sam magazyn systemowy nie wystarcza. Zainstaluj certyfikat ponownie, a HttpSapsan doda to, czego brakuje. Na razie host przechodzi bez odszyfrowania, tylko metadane.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'Aplikacja nie ufa certyfikatowi HttpSapsan$r w magazynie użytkownika. Od Androida 7 większość aplikacji ufa tylko certyfikatom systemowym, chyba że zezwalają na certyfikaty użytkownika; niektóre stosują też pinning. Host przechodzi teraz bez odszyfrowania, tylko metadane.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'Aplikacja zamknęła połączenie podczas uzgadniania TLS$r, nie odrzucając certyfikatu. Przeglądarki często tak anulują żądania; jeśli aplikacja nadal będzie to robić na tym hoście, host będzie przechodził bez odszyfrowania.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Serwer nieosiągalny:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Błąd połączenia z serwerem:$rest';
  }

  @override
  String get flowErrorTimeout => 'Limit czasu połączenia';

  @override
  String storeName(String n) {
    return 'Nazwa w magazynie systemowym: $n';
  }

  @override
  String get userStore => 'Magazyn użytkownika';

  @override
  String get systemStore => 'Magazyn systemowy';

  @override
  String get trustedYes => 'zaufany';

  @override
  String get trustedNo => 'nie';

  @override
  String get certIntro =>
      'Certyfikat został wygenerowany na tym telefonie; jego klucz nigdy go nie opuszcza. Aplikacje są odszyfrowywane przez HttpSapsan tylko wtedy, gdy ufają temu certyfikatowi.';

  @override
  String get withRoot => 'Z rootem (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Oczekiwanie na menedżer root…';

  @override
  String get rootGranted =>
      'Przyznano dostęp root. Certyfikat trafia do magazynu systemowego (wszystkie aplikacje) i magazynu użytkownika (Chrome).';

  @override
  String get rootPresent =>
      'su jest na tym telefonie, ale HttpSapsan nie ma jeszcze dostępu root. Naciśnij przycisk i zezwól HttpSapsan w menedżerze root.';

  @override
  String get rootDenied =>
      'Nie przyznano dostępu root: odmowa, brak odpowiedzi na czas lub su nie działa na tym urządzeniu (jak na emulatorach). Zezwól HttpSapsan w menedżerze root i spróbuj ponownie.';

  @override
  String get rootMissing =>
      'Nie znaleziono roota. KernelSU i APatch ukrywają su przed aplikacjami, którym nie zezwolono: najpierw zezwól HttpSapsan w menedżerze root. W Magisku usuń HttpSapsan z DenyList. Potem naciśnij przycisk.';

  @override
  String get rootStillMissing =>
      'Żaden menedżer root nie odpowiedział: su nie jest widoczne dla HttpSapsan. W KernelSU lub APatch zezwól HttpSapsan w menedżerze root, w Magisku usuń go z DenyList, a potem spróbuj ponownie.';

  @override
  String get checkRootAgain => 'Sprawdź ponownie';

  @override
  String get rootLost =>
      'Dostęp root już nie działa: su zniknęło lub odmawia HttpSapsan.';

  @override
  String get askRoot => 'Zezwól na dostęp root';

  @override
  String get askRootAgain => 'Spróbuj ponownie';

  @override
  String get iHaveRoot => 'Mam roota';

  @override
  String get rootNotGranted => 'Nie przyznano dostępu root.';

  @override
  String get rootAccess => 'Dostęp root';

  @override
  String get rootStateGrantedCa =>
      'Przyznano: certyfikat można zainstalować w magazynie systemowym';

  @override
  String get rootStatePresentCa =>
      'Jeszcze nie proszono: potrzebny do instalacji certyfikatu w magazynie systemowym';

  @override
  String get rootStateDenied =>
      'Nie przyznano: zezwól HttpSapsan w menedżerze root';

  @override
  String get rootStateMissing =>
      'Nie znaleziono. KernelSU, APatch: najpierw zezwól HttpSapsan w menedżerze root; Magisk: usuń go z DenyList';

  @override
  String get systemInstallTitle => 'Magazyn systemowy';

  @override
  String get reinstall => 'Zainstaluj ponownie';

  @override
  String get saveModuleShort => 'Moduł Magisk';

  @override
  String get installNow => 'Zainstaluj teraz';

  @override
  String get installNowHint =>
      'Działa od razu, także w już uruchomionych aplikacjach. Kopia systemowa działa do ponownego uruchomienia, kopia użytkownika zostaje.';

  @override
  String get installedUntilReboot => 'Zainstalowano';

  @override
  String get removeCaQuestion => 'Usunąć certyfikat?';

  @override
  String get removeCaText =>
      'Zostanie usunięty z magazynu systemowego i magazynu użytkownika. HTTPS żadnej aplikacji nie będzie odszyfrowywany, dopóki nie zainstalujesz go ponownie.';

  @override
  String get removeShort => 'Usuń';

  @override
  String get removedCa => 'Usunięto certyfikat';

  @override
  String moduleSaved(String p) {
    return 'Moduł zapisano w $p. Zainstaluj go w aplikacji Magisk, KernelSU lub APatch i uruchom telefon ponownie.';
  }

  @override
  String get withoutRoot => 'Bez roota';

  @override
  String get withoutRootText =>
      'Android 7 i nowsze wersje pozwalają aplikacjom ufać certyfikatom użytkownika tylko wtedy, gdy same to włączą (wersje debuggable, aplikacje, które na to pozwalają, Chrome). Inne aplikacje pokazują tylko metadane: hosty, rozmiary i czasy, bez treści.';

  @override
  String get userInstallSteps =>
      'W Ustawieniach: Zabezpieczenia (i prywatność) › Więcej ustawień zabezpieczeń › Szyfrowanie i dane logowania › Zainstaluj certyfikat › Certyfikat CA › Zainstaluj mimo to, a potem wybierz plik z Download/HttpSapsan. Jeśli ścieżka jest inna, wyszukaj w Ustawieniach „Certyfikat CA”.';

  @override
  String get stillRefuse => 'Aplikacje, które nadal odmawiają';

  @override
  String get stillRefuseText =>
      'Aplikacje stosujące pinning certyfikatów odrzucają nawet systemowy CA. HttpSapsan to wykrywa, przepuszcza host tunelem bez odszyfrowania, aby aplikacja nadal działała, i pokazuje go w Ustawienia › Hosty bez odszyfrowania.';

  @override
  String get newCert => 'Utwórz nowy certyfikat';

  @override
  String get newCertQuestion => 'Utworzyć nowy certyfikat?';

  @override
  String get newCertText =>
      'Obecny przestanie działać. Usuń go samodzielnie w ustawieniach Androida, a potem zainstaluj nowy.';

  @override
  String get newCertRootText =>
      'Obecny przestanie działać i zostanie usunięty z magazynów certyfikatów. Potem zainstaluj nowy.';

  @override
  String get cancel => 'Anuluj';

  @override
  String get leaveEditTitle => 'Odrzucić zmiany?';

  @override
  String get leaveEditText => 'To, co tu zmieniono, nie zostało zapisane.';

  @override
  String get leaveEditStay => 'Edytuj dalej';

  @override
  String get leaveEditLeave => 'Odrzuć';

  @override
  String get makeNew => 'Utwórz nowy';

  @override
  String get newCertDone => 'Utworzono nowy certyfikat';

  @override
  String get searchApps => 'Szukaj aplikacji';

  @override
  String get debuggable => 'debuggable';

  @override
  String get language => 'Język';

  @override
  String get languageSystem => 'Jak w telefonie';

  @override
  String get theme => 'Motyw';

  @override
  String get themeLight => 'Jasny';

  @override
  String get themeDark => 'Ciemny';

  @override
  String get themeWarm => 'Ciemny ciepły';

  @override
  String get themeDracula => 'Dracula';

  @override
  String get blur => 'Rozmycie';

  @override
  String get blurText =>
      'To, co przewija się pod paskami, jest rozmyte. Wyłącz, jeśli przewijanie się zacina';

  @override
  String get floating => 'Pływające okno';

  @override
  String get holdNotify => 'Decyzje w powiadomieniach';

  @override
  String get holdNotifyText =>
      'Wstrzymane żądanie pojawia się nad dowolną aplikacją z przyciskami Przepuść, Odrzuć i Edytuj, zamiast w pływającym oknie.';

  @override
  String get holdNotifyBlocked =>
      'Powiadomienia nie mogą się teraz pojawiać: są wyłączone dla HttpSapsan albo włączono tryb Nie przeszkadzać.';

  @override
  String get holdNotifyBlockedFloating =>
      'Do tego czasu używane jest pływające okno.';

  @override
  String get floatingText =>
      'Gdy wyjdziesz podczas przechwytywania, HttpSapsan pozostanie w małym oknie z bieżącą listą żądań.';

  @override
  String get shrink => 'Zmniejsz do pływającego okna';

  @override
  String get deleted => 'Usunięto';

  @override
  String get decryptHttps => 'Odszyfrowuj HTTPS';

  @override
  String get decryptHttpsText =>
      'Wyłączone: każde połączenie TLS jest tylko pokazywane na liście, a nie otwierane';

  @override
  String get autoBypass => 'Wykluczaj hosty, które odrzucają certyfikat';

  @override
  String get autoBypassText =>
      'Aplikacja działa dalej, a host pokazuje tylko metadane';

  @override
  String get blockQuic => 'Blokuj QUIC (HTTP/3)';

  @override
  String get blockQuicText =>
      'Aplikacje przechodzą na HTTP/2 przez TCP, który można odszyfrować';

  @override
  String get privateDnsNote =>
      'Prywatny DNS jest włączony: niektóre hosty mogą pozostać zaszyfrowane';

  @override
  String get timeSend => 'Wysyłanie';

  @override
  String get timeWait => 'Oczekiwanie na serwer';

  @override
  String get timeReceive => 'Odbieranie';

  @override
  String get connReused => 'Połączenie było już otwarte';

  @override
  String get keepHistory => 'Zapisuj żądania';

  @override
  String get keepHistoryText => 'Do 7 dni, tylko na tym telefonie';

  @override
  String get insecure => 'Akceptuj dowolny certyfikat serwera';

  @override
  String get insecureText =>
      'Dla serwerów z certyfikatem samopodpisanym. Ukrywa prawdziwy MITM.';

  @override
  String bodyLimit(int mb) {
    return 'Zapisywana treść na żądanie: $mb MB';
  }

  @override
  String get undecryptedHosts => 'Hosty bez odszyfrowania';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'Na liście: $n · Automatycznie: $auto';
  }

  @override
  String get advancedSettings => 'Zaawansowane';

  @override
  String get insecureOn => 'Akceptowany jest dowolny certyfikat serwera';

  @override
  String get neverDecrypt => 'Nigdy nie odszyfrowuj tych hostów';

  @override
  String get bypassHelper => 'Jeden na wiersz, * pasuje do wszystkiego';

  @override
  String autoBypassed(int n) {
    return 'Hosty wykluczone automatycznie ($n)';
  }

  @override
  String get autoBypassedText =>
      'Aplikacje odrzuciły dla nich certyfikat. Lista zostaje, dopóki certyfikat nie zostanie zainstalowany lub zmieniony; zresetuj, aby spróbować teraz.';

  @override
  String get resetAll => 'Resetuj wszystko';

  @override
  String get done => 'Gotowe';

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
  String get saveAsFile => 'Zapisz jako plik';

  @override
  String get bodyParts => 'Części';

  @override
  String binaryBody(String size) {
    return 'Treść binarna, $size';
  }

  @override
  String get binaryBodySent =>
      'Wysyłana bez zmian, bajt w bajt. Wyczyść ją, aby wpisać treść tekstową.';

  @override
  String savedTruncated(String p, String size) {
    return 'Zapisano w $p. Treść została przycięta na limicie rozmiaru: zapisano tylko pierwsze $size.';
  }

  @override
  String get savePart => 'Zapisz';

  @override
  String get bodyModeRaw => 'Surowa';

  @override
  String get bodyModeMultipart => 'Formularz (multipart)';

  @override
  String get pickFile => 'Wybierz plik';

  @override
  String get replaceFile => 'Zamień plik';

  @override
  String get removeFile => 'Usuń plik';

  @override
  String fileTooLarge(String size) {
    return 'Plik jest większy niż $size: nie może być treścią żądania.';
  }

  @override
  String get fileReadFailed => 'Nie udało się odczytać pliku.';

  @override
  String get formTextField => 'Pole tekstowe';

  @override
  String get formFileField => 'Pole pliku';

  @override
  String get formNoFile => 'Nie wybrano pliku';

  @override
  String get formUnnamedFile => 'Plik bez nazwy';

  @override
  String get formEmpty => 'Brak pól. Dodaj pole tekstowe lub pole pliku.';

  @override
  String get formRemoveField => 'Usuń pole';

  @override
  String get interceptTitle => 'Wstrzymywanie żądań';

  @override
  String get interceptRulesMenu => 'Reguły wstrzymywania';

  @override
  String get interceptToggle => 'Wstrzymywanie żądań';

  @override
  String get interceptOffText =>
      'Wstrzymuj żądania pasujące do reguł, aż zdecydujesz tutaj albo w przeglądarce na komputerze';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Włączone: $n reguły wstrzymuje żądania',
      many: 'Włączone: $n reguł wstrzymuje żądania',
      few: 'Włączone: $n reguły wstrzymują żądania',
      one: 'Włączone: $n reguła wstrzymuje żądania',
      zero: 'Włączone, ale żadna reguła niczego nie wstrzymuje',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Zadziała od pierwszego żądania po „Start”. „Zatrzymaj” je wyłącza.';

  @override
  String get interceptShieldTooltip => 'Wstrzymywanie żądań jest włączone';

  @override
  String get interceptNoDecider =>
      'Wstrzymywanie jest włączone, ale pływające okno i tryb desktopowy są wyłączone. Gdy wyjdziesz z HttpSapsan, nikt nie będzie mógł zdecydować, więc żądania przejdą bez wstrzymania.';

  @override
  String get interceptOpenDesktop => 'Tryb desktopowy';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Wstrzymano $n żądania',
      many: 'Wstrzymano $n żądań',
      few: 'Wstrzymano $n żądania',
      one: 'Wstrzymano $n żądanie',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Dotknij żądania, aby zdecydować, albo przepuść wszystkie bez zmian.';

  @override
  String get interceptReleaseAll => 'Przepuść wszystkie';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Przepuszczono $n żądania',
      many: 'Przepuszczono $n żądań',
      few: 'Przepuszczono $n żądania',
      one: 'Przepuszczono $n żądanie',
      zero: 'Nic nie było wstrzymane',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'Wstrzymane żądania pojawiają się na górze sekcji „Ruch”. Przepuść, edytuj lub odrzuć je tutaj, w pływającym oknie albo na stronie w przeglądarce na komputerze (tryb desktopowy). Żądania są wstrzymywane tylko wtedy, gdy jedno z nich jest otwarte.';

  @override
  String get interceptQuicNote =>
      'Gdy wstrzymywanie jest włączone, QUIC (HTTP/3) jest blokowany, więc aplikacje przechodzą na HTTP/2 lub HTTP/1.1, które można wstrzymać.';

  @override
  String get interceptRules => 'Reguły';

  @override
  String get interceptNoRules =>
      'Nie ma jeszcze reguł. Bez reguły, która wstrzymuje, nic nie jest wstrzymywane.';

  @override
  String get interceptAddRule => 'Dodaj regułę';

  @override
  String get interceptTimer => 'Czas na decyzję';

  @override
  String interceptSeconds(int n) {
    return '$n s';
  }

  @override
  String get interceptTimerText =>
      'Aplikacje zwykle czekają na odpowiedź od 10 do 30 sekund.';

  @override
  String get interceptAutoAction => 'Gdy czas minie';

  @override
  String get interceptAutoForward => 'Przepuść bez zmian';

  @override
  String get interceptAutoSynthetic => 'Odrzuć z 502 Bad Gateway';

  @override
  String get interceptAutoSyntheticText =>
      'Aplikacja dostaje błąd od HttpSapsan, serwer nie dostaje nic';

  @override
  String get interceptAutoAbort => 'Zerwij połączenie';

  @override
  String get interceptAutoAbortText =>
      'Aplikacja widzi zerwane połączenie i może wysłać żądanie ponownie';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'Jednocześnie wstrzymywanych jest najwyżej $held żądań, $perAppHost na aplikację i host, z treścią do $mb MB. Reszta przechodzi bez czekania.';
  }

  @override
  String get interceptNewRule => 'Nowa reguła';

  @override
  String get interceptEditRule => 'Reguła';

  @override
  String get interceptActionHold => 'Wstrzymuj';

  @override
  String get interceptActionSkip => 'Nie wstrzymuj';

  @override
  String get interceptActionHoldText =>
      'Pasujące żądania czekają na Twoją decyzję.';

  @override
  String get interceptActionSkipText =>
      'Pasujące żądania nigdy nie są wstrzymywane, niezależnie od innych reguł.';

  @override
  String get interceptApp => 'Aplikacja';

  @override
  String get interceptAnyApp => 'Dowolna aplikacja';

  @override
  String get interceptAppPackageHint => 'Pakiet, np. com.example.app';

  @override
  String get interceptAddPackage => 'Dodaj pakiet';

  @override
  String get interceptHost => 'Host';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Kilka rozdzielonych przecinkami. Puste: dowolny host. *.example.com obejmuje subdomeny, ale nie samo example.com.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'To nie jest host: $hosts. Wpisz nazwę w rodzaju api.example.com, bez https:// i ścieżki; port po dwukropku.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'To nie jest host: $hosts. Wpisz nazwę w rodzaju api.example.com, bez https:// i ścieżki.';
  }

  @override
  String get interceptAnyHost => 'dowolny host';

  @override
  String get interceptPath => 'Ścieżka';

  @override
  String get interceptPathPrefix => 'Zaczyna się od';

  @override
  String get interceptPathGlob => 'Maska z *';

  @override
  String get interceptPathHelp =>
      'Puste: dowolna ścieżka. Początek jest porównywany razem z parametrami zapytania.';

  @override
  String get interceptPathPrefixStar =>
      '„Zaczyna się od” porównuje tekst dosłownie, razem z *. Do maski wybierz „Maska z *”.';

  @override
  String get interceptMethods => 'Metody';

  @override
  String get interceptAnyMethod => 'Nic nie wybrano: dowolna metoda.';

  @override
  String get interceptHttpsOnly => 'Tylko HTTPS';

  @override
  String get interceptHttpsOnlyText =>
      'Ta reguła nie wstrzymuje żądań przez zwykły HTTP';

  @override
  String get interceptSave => 'Zapisz';

  @override
  String get interceptDeleteRule => 'Usuń regułę';

  @override
  String get interceptRuleDeleted => 'Reguła usunięta';

  @override
  String heldSection(int n) {
    return 'Wstrzymane ($n)';
  }

  @override
  String get heldBadge => 'Wstrzymane';

  @override
  String get heldForward => 'Przepuść';

  @override
  String get heldDrop => 'Odrzuć';

  @override
  String get heldDropHint =>
      'Odrzuć: aplikacja dostaje 502 Bad Gateway, serwer nie dostaje nic';

  @override
  String get heldEdit => 'Edytuj';

  @override
  String get heldEditForward => 'Edytuj i przepuść';

  @override
  String get heldForwardUnchanged => 'Przepuść bez zmian';

  @override
  String heldExtend(int n) {
    return '+$n s';
  }

  @override
  String get heldExtendHint =>
      'Aplikacja może przestać czekać wcześniej: OkHttp zwykle czeka 10 s';

  @override
  String get heldSkipHost => 'Nie wstrzymuj tego hosta';

  @override
  String get heldSkipPath => 'Nie wstrzymuj tej ścieżki';

  @override
  String get heldCopyToComposer => 'Otwórz kopię w edytorze';

  @override
  String get heldMore => 'Więcej działań';

  @override
  String heldAutoForwardIn(int n) {
    return 'Przejdzie samo za $n s';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Zostanie samo odrzucone za $n s';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'Połączenie zostanie zerwane za $n s';
  }

  @override
  String get heldSendAnyway => 'Wyślij mimo to';

  @override
  String get heldSendCopy => 'Wyślij kopię';

  @override
  String get heldGoneText =>
      'Aplikacja przestała czekać, więc żądanie nie dotarło do serwera. HttpSapsan może wysłać je sam; odpowiedź pojawi się na liście.';

  @override
  String get heldTruncatedTitle => 'Treść jest ucięta';

  @override
  String get heldTruncatedText =>
      'Zachowano tylko początek treści (limit treści w Ustawieniach), a pełne żądanie zniknęło razem z aplikacją. Serwer dostanie uciętą treść.';

  @override
  String get heldSendTruncated => 'Wyślij uciętą';

  @override
  String get heldOutcomeForwarded => 'Przepuszczone bez zmian';

  @override
  String get heldOutcomeModified => 'Zmienione i przepuszczone';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Odrzucone: aplikacja dostała $status';
  }

  @override
  String get heldOutcomeAborted => 'Połączenie zerwane';

  @override
  String get heldOutcomeAutoForwarded => 'Czas minął: przepuszczone bez zmian';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'Czas minął: odrzucone, aplikacja dostała $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'Czas minął: połączenie zerwane';

  @override
  String get heldOutcomeGone => 'Aplikacja już nie czeka';

  @override
  String get heldOutcomeReleased => 'Przepuszczone bez decyzji';

  @override
  String get heldDecidedWeb => 'Zdecydowano w przeglądarce';

  @override
  String get heldDecidedPhone => 'Zdecydowano na telefonie';

  @override
  String heldInvalid(String error) {
    return 'Nie przyjęto: $error';
  }

  @override
  String get heldErrUrlSpaces => 'adres zawiera spacje lub znaki sterujące';

  @override
  String get heldErrOnlyPath =>
      'można zmienić tylko ścieżkę i parametry: schemat, host i port pozostają';

  @override
  String heldErrHeaderValue(String name) {
    return 'wartość nagłówka $name zawiera podział wiersza lub niedozwolony znak';
  }

  @override
  String get heldNotHeld => 'To żądanie nie jest już wstrzymane';

  @override
  String notJson(int line) {
    return 'To nie jest JSON: proszę sprawdzić wiersz $line.';
  }

  @override
  String get rowNoName => 'Bez nazwy nie zostanie wysłane ani zapisane.';

  @override
  String get urlWrong =>
      'Adres żądania jest nieprawidłowy. Proszę go sprawdzić.';

  @override
  String requestNotSent(String error) {
    return 'Żądanie nie zostało wysłane: $error';
  }

  @override
  String get bodyNotSaved => 'Nie udało się zapisać pliku.';

  @override
  String interceptReleaseFailed(String error) {
    return 'Nie udało się przepuścić żądań: $error';
  }

  @override
  String get heldEditsKept =>
      'Zmiany nie poszły razem z nim. Nadal tu są: można je wysłać jako kopię.';

  @override
  String get collVarNameFixed =>
      'Żądania używają tej nazwy. Można ją zmienić w zmiennych kolekcji.';

  @override
  String heldRuleAdded(String what) {
    return 'Dodano regułę: $what nie będzie już wstrzymywany';
  }

  @override
  String get icClientGone =>
      'Aplikacja przestała czekać, gdy żądanie było wstrzymane; nie zostało wysłane';

  @override
  String get icRepeatAborted =>
      'Przerwane przez HttpSapsan: to samo żądanie przerwano przed chwilą';

  @override
  String get icStoppedBefore =>
      'Przechwytywanie zatrzymało się, zanim żądanie zostało wstrzymane; nie zostało wysłane';

  @override
  String get icAborted =>
      'Przerwane przez wstrzymanie HttpSapsan: żądanie nie zostało wysłane';

  @override
  String get icStoppedHeld =>
      'Przechwytywanie zatrzymało się, gdy żądanie było wstrzymane; nie zostało wysłane';

  @override
  String get mocksMenu => 'Mocki i przepisywanie';

  @override
  String get mocksTitle => 'Mocki i przepisywanie';

  @override
  String get mocksToggle => 'Mocki włączone';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Włączone $n reguły',
      many: 'Włączonych $n reguł',
      few: 'Włączone $n reguły',
      one: 'Włączona $n reguła',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'Włączone, ale żadna reguła nie jest włączona';

  @override
  String get mocksOffText => 'Wyłączone: żadna reguła niczego nie zmienia';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mocki włączone: $n reguły',
      many: 'Mocki włączone: $n reguł',
      few: 'Mocki włączone: $n reguły',
      one: 'Mocki włączone: $n reguła',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Odpowiadaj zamiast serwera albo zmieniaj żądania i odpowiedzi samoczynnie, bez wstrzymywania';

  @override
  String get mocksStayOnNote =>
      'Reguły działają same i w przeciwieństwie do wstrzymywania pozostają włączone między przechwytywaniami. Wyłącz je tutaj, gdy skończysz.';

  @override
  String get mocksOrderNote =>
      'Reguły działają w kolejności listy: z każdego rodzaju pierwsza włączona reguła, która pasuje. Przeciągnij, aby zmienić kolejność.';

  @override
  String get mocksBypassNote =>
      'Reguły nie dotyczą ruchu samego HttpSapsan ani hostów, które przechodzą bez odszyfrowania (pominięcie).';

  @override
  String get mocksRules => 'Reguły';

  @override
  String get mocksNoRules => 'Nie ma jeszcze reguł.';

  @override
  String get mockAddRule => 'Dodaj regułę';

  @override
  String get mockExport => 'Eksportuj reguły';

  @override
  String get mockImport => 'Importuj reguły';

  @override
  String get mockResetHits => 'Wyzeruj liczniki';

  @override
  String get mockImportTitle => 'Import reguł';

  @override
  String mockImportText(String name) {
    return 'Dodać reguły z $name po obecnych czy zastąpić nimi wszystkie reguły?';
  }

  @override
  String get mockImportAppend => 'Dodaj';

  @override
  String get mockImportReplace => 'Zastąp wszystkie';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Zaimportowano $n reguły',
      many: 'Zaimportowano $n reguł',
      few: 'Zaimportowano $n reguły',
      one: 'Zaimportowano $n regułę',
      zero: 'Nie zaimportowano żadnej reguły',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n reguły odpowiadają plikami, których nie ma na tym telefonie. Są wyłączone: otwórz każdą i wybierz plik ponownie.',
      many:
          '$n reguł odpowiada plikami, których nie ma na tym telefonie. Są wyłączone: otwórz każdą i wybierz plik ponownie.',
      few:
          '$n reguły odpowiadają plikami, których nie ma na tym telefonie. Są wyłączone: otwórz każdą i wybierz plik ponownie.',
      one:
          '$n reguła odpowiada plikiem, którego nie ma na tym telefonie. Jest wyłączona: otwórz ją i wybierz plik ponownie.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson => 'To nie jest plik reguł (oczekiwano JSON).';

  @override
  String get mockGotIt => 'OK';

  @override
  String get mockActionMock => 'Podmień odpowiedź';

  @override
  String get mockActionMockText =>
      'HttpSapsan odpowiada sam; serwer nie jest wywoływany.';

  @override
  String get mockActionRewriteResponse => 'Przepisz odpowiedź';

  @override
  String get mockActionRewriteResponseText =>
      'Żądanie trafia do serwera; status, nagłówki lub treść zmieniają się w drodze powrotnej.';

  @override
  String get mockActionRewriteRequest => 'Przepisz żądanie';

  @override
  String get mockActionRewriteRequestText =>
      'Metoda, ścieżka, parametry, nagłówki lub treść zmieniają się przed wysłaniem.';

  @override
  String get mockNewRule => 'Nowa reguła';

  @override
  String get mockEditRule => 'Edytuj regułę';

  @override
  String get mockDeleteRule => 'Usuń regułę';

  @override
  String get mockRuleDeleted => 'Reguła usunięta';

  @override
  String get mockDeleteTitle => 'Usunąć regułę?';

  @override
  String mockDeleteFileText(String name) {
    return 'Razem z nią zostanie usunięty plik treści $name. Tego nie można cofnąć.';
  }

  @override
  String mockRuleGone(int id) {
    return 'Reguły #$id już nie ma';
  }

  @override
  String get mockName => 'Nazwa';

  @override
  String get mockNameHint => 'Opcjonalnie, dla listy';

  @override
  String get mockMatchHeading => 'Które żądania';

  @override
  String get mockQueryMatch => 'Parametr zapytania';

  @override
  String get mockQueryMatchHelp =>
      'Opcjonalnie. Pusta wartość: dowolna. * oznacza dowolny tekst.';

  @override
  String get mockQueryNameNeeded => 'Wpisz nazwę parametru.';

  @override
  String get mockMatchesAll =>
      'Bez aplikacji, hosta i ścieżki: reguła dotyczy każdego odszyfrowanego żądania.';

  @override
  String get mockResponseHeading => 'Odpowiedź';

  @override
  String get mockRequestHeading => 'Żądanie';

  @override
  String get mockStatus => 'Status';

  @override
  String get mockStatusKeep => 'Jak z serwera';

  @override
  String get mockStatusHelpMock => 'Od 200 do 599. Puste: 200.';

  @override
  String get mockStatusHelpRewrite =>
      'Od 200 do 599. Puste: zostaje status serwera.';

  @override
  String get mockStatusRange => 'Status od 200 do 599.';

  @override
  String get mockMethod => 'Metoda';

  @override
  String get mockKeep => 'Bez zmian';

  @override
  String get mockMethodInvalid => 'Nieprawidłowa metoda.';

  @override
  String get mockNewPath => 'Ścieżka';

  @override
  String get mockNewPathHelp =>
      'Nowa ścieżka od /, bez parametrów. Puste: bez zmian.';

  @override
  String get mockNewPathInvalid =>
      'Zacznij od /, bez ?, #, spacji, cudzysłowów, nawiasów klamrowych, < > [ ] | \\ ^ ` i znaków spoza alfabetu łacińskiego (zakoduj je przez %).';

  @override
  String get mockQueryOps => 'Parametry zapytania';

  @override
  String get mockHeaders => 'Nagłówki';

  @override
  String get mockHeaderOps => 'Zmiany nagłówków';

  @override
  String get mockHeadersHelp =>
      'Content-Length wynika z treści. Bez Content-Type typ jest rozpoznawany z tekstu lub pliku.';

  @override
  String get mockHttpsOnlyText =>
      'Żądania przez zwykły HTTP nie pasują do tej reguły';

  @override
  String get mockResponseBodyHint => 'Treść odpowiedzi';

  @override
  String get mockAddHeader => 'Dodaj nagłówek';

  @override
  String get mockAddParam => 'Dodaj parametr';

  @override
  String get mockRemoveRow => 'Usuń';

  @override
  String get mockOpSet => 'Ustaw';

  @override
  String get mockOpAdd => 'Dodaj';

  @override
  String get mockOpRemove => 'Usuń';

  @override
  String mockHeaderInvalid(String name) {
    return 'To nie jest nazwa nagłówka: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return '$name ustawia HttpSapsan; nie można go zmienić.';
  }

  @override
  String get mockValueBreak => 'Wartość nie może zawierać podziałów wiersza.';

  @override
  String get mockQueryInvalid =>
      'Parametr nie może zawierać znaków sterujących.';

  @override
  String get mockBodyNone => 'Pusta';

  @override
  String get mockBodyInline => 'Tekst';

  @override
  String get mockBodyFile => 'Plik';

  @override
  String get mockBodyFindReplace => 'Znajdź i zamień';

  @override
  String get mockBodyNoneHelp => 'Odpowiedź nie ma treści.';

  @override
  String get mockBodyKeepHelp => 'Treść idzie bez zmian.';

  @override
  String mockInlineHelp(String size) {
    return '$size z 1 MB. Dla większej treści wybierz Plik.';
  }

  @override
  String get mockInlineTooLarge =>
      'Ponad 1 MB: dla tak dużej treści wybierz Plik.';

  @override
  String mockBodyBinary(String size) {
    return 'Treść binarna, $size';
  }

  @override
  String get mockClear => 'Wyczyść';

  @override
  String get mockFileNone => 'Nie wybrano pliku';

  @override
  String get mockPickFile => 'Wybierz plik';

  @override
  String get mockReplaceFile => 'Wybierz inny';

  @override
  String get mockFileHelp =>
      'Do 100 MB. Plik jest kopiowany do HttpSapsan, więc reguła działa nawet po usunięciu oryginału. Jest wysyłany z dysku, nie z pamięci.';

  @override
  String get mockFileTooLarge => 'Plik ma ponad 100 MB.';

  @override
  String get mockFilesFull =>
      'Pliki treści zajmują już 1 GB. Najpierw usuń reguły z plikami.';

  @override
  String mockFileFailed(String error) {
    return 'Nie udało się skopiować pliku: $error';
  }

  @override
  String get mockFind => 'Znajdź';

  @override
  String get mockReplaceWith => 'Zamień na';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Bez rozróżniania wielkości liter';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 wstawiają znalezione grupy.';

  @override
  String get mockAddPair => 'Dodaj parę';

  @override
  String get mockFindEmpty => 'Wpisz tekst do znalezienia.';

  @override
  String mockTooManyPairs(int n) {
    return 'Najwyżej $n par.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Pary działają po kolei na rozpakowanej treści (gzip, br i inne) do 16 MB; wynik idzie bez kompresji. Jeśli nic nie znaleziono, treść idzie bez zmian.';

  @override
  String get mockDelay => 'Opóźnienie';

  @override
  String get mockNoDelay => 'Brak';

  @override
  String get mockDelayHelp => 'Opóźnia odpowiedź do 60 s: wolna sieć.';

  @override
  String get mockWarnSwitchOff =>
      'Mocki są wyłączone: reguła zostanie zapisana, ale nic nie zrobi, dopóki ich nie włączysz.';

  @override
  String get mockWarnOwnApp =>
      'Ruch samego HttpSapsan nigdy nie jest zmieniany: ta reguła nigdy nie zadziała.';

  @override
  String get mockWarnNotCaptured =>
      'Żadna z aplikacji reguły nie jest przechwytywana: zadziała dopiero, gdy któraś będzie.';

  @override
  String mockWarnBypass(String hosts) {
    return 'W niektórych lub wszystkich aplikacjach te hosty przechodzą bez odszyfrowania (wykluczenie), więc reguła tam nie działa: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Zadziałała $n razy',
      many: 'Zadziałała $n razy',
      few: 'Zadziałała $n razy',
      one: 'Zadziałała $n raz',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Jeszcze nie zadziałała';

  @override
  String mockShadowed(String name) {
    return 'Nie działa: dla tych samych żądań wcześniej działa „$name”';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Nie działa: na te żądania odpowiada mock „$name”';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nagłówka',
      many: '$n nagłówków',
      few: '$n nagłówki',
      one: '$n nagłówek',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n parametru',
      many: '$n parametrów',
      few: '$n parametry',
      one: '$n parametr',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Użyj typu pliku: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n zamiany',
      many: '$n zamian',
      few: '$n zamiany',
      one: '$n zamiana',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'bez treści';

  @override
  String mockBodyInlineSize(String size) {
    return 'treść $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'plik $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'opóźnienie $time';
  }

  @override
  String get mockTag => 'Mock';

  @override
  String get rewrittenTag => 'Przepisane';

  @override
  String get mockFromResponse => 'Utwórz mock z tej odpowiedzi';

  @override
  String get mockFromRequest => 'Utwórz mock';

  @override
  String get mockTraceTitle => 'Reguły mocków';

  @override
  String mockTraceAnswered(String rule) {
    return 'Odpowiedziała reguła $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Odpowiedź przepisana przez regułę $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Żądanie przepisane przez regułę $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'Serwer odpowiedział $status';
  }

  @override
  String get mockTraceBodyChanged => 'Treść została zmieniona.';

  @override
  String mockTraceDelay(String time) {
    return 'Opóźniona o $time';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'Reguła $rule pasowała, ale została pominięta: $reason';
  }

  @override
  String get mockTraceOriginalRequest =>
      'Żądanie w postaci wysłanej przez aplikację';

  @override
  String get mockTraceOriginalHeaders =>
      'Nagłówki w postaci wysłanej przez serwer';

  @override
  String get mockSkipTooLarge => 'treść ma ponad 16 MB';

  @override
  String get mockSkipSlow => 'treść przychodziła zbyt wolno';

  @override
  String get mockSkipStreaming => 'strumień (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'treści nie da się rozpakować';

  @override
  String get mockSkipFileMissing => 'brak pliku treści';

  @override
  String get mockSkipClientBody => 'nie udało się odczytać treści żądania';

  @override
  String get mockErrFileMissing => 'Brak pliku treści; wybierz go ponownie.';

  @override
  String get mockErrNoFlow => 'Żądania nie ma już na liście.';

  @override
  String get mockErrNoResponse => 'Żądanie nie ma odpowiedzi do skopiowania.';

  @override
  String get mockErrNotEnded => 'Odpowiedź jeszcze się nie zakończyła.';

  @override
  String get mockErrTruncated =>
      'Treść odpowiedzi została ucięta na limicie przechwytywania, więc nie da się jej skopiować w całości.';

  @override
  String get mockErrUndecodable => 'Treści odpowiedzi nie da się rozpakować.';

  @override
  String mockErrRegex(String detail) {
    return 'Nieprawidłowe wyrażenie regularne: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'Najwyżej $n reguł.';
  }

  @override
  String get mockSkipBadUrl => 'nie udało się złożyć nowego adresu URL';

  @override
  String get mockErrReplaceLong =>
      'Tekst do znalezienia lub zamiany jest dłuższy niż 64 KB.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Treści tekstowe wszystkich reguł zajmują razem ponad $max MB. Zapisz duże jako pliki.';
  }

  @override
  String get welcomeTitle => 'Witaj w HttpSapsan!';

  @override
  String get welcomeAll => 'Dokąd się łączą';

  @override
  String get welcomeAllText =>
      'Wybierz aplikację i zobacz, z jakimi serwerami się łączy, kiedy i ile danych przesyła.';

  @override
  String get welcomeContentText =>
      'Zwykle jest to zaszyfrowane. Aby odczytać treść, potrzebny jest certyfikat. Pokażemy, jak go zainstalować.';

  @override
  String get welcomeMetaText =>
      'Część aplikacji nie ufa takiemu certyfikatowi. Ich treść się nie otworzy, ale połączenia i tak zobaczysz.';

  @override
  String get welcomeRootText => 'Z rootem będzie ich znacznie mniej.';

  @override
  String get welcomeVpn => 'Twoje dane zostają u Ciebie';

  @override
  String get welcomeVpnText =>
      'Aby widzieć ruch, HttpSapsan włącza VPN bezpośrednio na tym telefonie. Przechodzą przez niego tylko wybrane przez Ciebie aplikacje i tylko po naciśnięciu Start. HttpSapsan odczytuje i zapisuje ich ruch, a potem przekazuje go do ich serwerów. To, co przechwytujesz, nie jest wysyłane do twórcy HttpSapsan. Zapis zostaje w telefonie i trafi na komputer tylko wtedy, gdy samodzielnie włączysz tryb desktopowy.';

  @override
  String get agree => 'Zgadzam się';

  @override
  String get caSave => 'Zapisz certyfikat';

  @override
  String get caInstall => 'Zainstaluj go w Ustawieniach';

  @override
  String get caPick =>
      'Na końcu wybierz zapisany plik w Download/HttpSapsan. Po powrocie ten ekran zaktualizuje się sam.';

  @override
  String caOtherPath(String label) {
    return 'Nie ma go tam? Wyszukaj „$label” w Ustawieniach.';
  }

  @override
  String get caNeedsLock =>
      'Ten telefon nie ma blokady ekranu. Android może najpierw poprosić o jej ustawienie.';

  @override
  String get caUserDone =>
      'Odszyfrowywane są przeglądarki, twoje buildy debug i inne aplikacje, które akceptują ten certyfikat. Reszta jest pokazywana jako „tylko metadane”.';

  @override
  String get caInstallTitle => 'Instalacja certyfikatu';

  @override
  String get oldCaTitle => 'Usuń stary certyfikat';

  @override
  String oldCaText(String name) {
    return '„$name” już nie działa, ale zostaje wśród certyfikatów użytkownika. Otwórz je i usuń go.';
  }

  @override
  String get openCerts => 'Otwórz certyfikaty';

  @override
  String get ownApp => 'Twoja własna aplikacja';

  @override
  String get ownAppText =>
      'Zezwól na certyfikaty użytkownika w buildzie debug, a żądania zostaną odszyfrowane bez roota. Build release się nie zmienia.';

  @override
  String get ownAppHave =>
      'Jeśli aplikacja ma już ten plik, dodaj do niego tylko blok debug-overrides.';

  @override
  String get ownAppPins =>
      'Jeśli aplikacja przypina certyfikaty w kodzie (CertificatePinner w OkHttp), wyłącz to w buildzie debug.';

  @override
  String get ownAppFlutter =>
      'Flutter: Dart nie czyta tego pliku. Dołącz zapisany certyfikat do buildu debug i przekaż go do SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'Jak zezwolić';

  @override
  String get firefoxSteps =>
      'W Firefoksie otwórz Ustawienia, O Firefoksie, dotknij logo pięć razy, a potem w tajnych ustawieniach włącz „Use third party CA certificates”.';

  @override
  String get newRequest => 'Nowe żądanie';

  @override
  String get urlNeeded => 'Wpisz adres żądania.';

  @override
  String get importCurl => 'Importuj cURL';

  @override
  String get curlImported => 'Żądanie wypełniono z cURL.';

  @override
  String curlIgnored(String options) {
    return 'Nie uwzględniono: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Wybierz ponownie na telefonie: $files.';
  }

  @override
  String get curlReplaces =>
      'To, co jest teraz wypełnione, zostanie zastąpione.';

  @override
  String get curlNotCurl => 'To nie jest polecenie curl.';

  @override
  String get curlNoUrl => 'W poleceniu nie ma adresu.';

  @override
  String get curlUnclosedQuote =>
      'W poleceniu nie zamknięto cudzysłowu: być może skopiowano tylko jego część.';

  @override
  String get curlFill => 'Wypełnij';

  @override
  String get collections => 'Kolekcje';

  @override
  String get collEmptyTitle => 'Nie ma jeszcze kolekcji';

  @override
  String get collEmptyText =>
      'Zapisuj tu żądania, by wysyłać je ponownie, albo zaimportuj kolekcję Postmana.';

  @override
  String get collNew => 'Nowa kolekcja';

  @override
  String get collName => 'Nazwa kolekcji';

  @override
  String get collImport => 'Importuj';

  @override
  String get collExport => 'Eksportuj do Postmana';

  @override
  String get collRename => 'Zmień nazwę';

  @override
  String get collCreate => 'Utwórz';

  @override
  String collDeleteTitle(String name) {
    return 'Usunąć „$name”?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Kolekcja, w której jest $n żądania, zostanie usunięta z telefonu. Tego nie można cofnąć.',
      many:
          'Kolekcja, w której jest $n żądań, zostanie usunięta z telefonu. Tego nie można cofnąć.',
      few:
          'Kolekcja, w której są $n żądania, zostanie usunięta z telefonu. Tego nie można cofnąć.',
      one:
          'Kolekcja, w której jest $n żądanie, zostanie usunięta z telefonu. Tego nie można cofnąć.',
      zero:
          'Pusta kolekcja zostanie usunięta z telefonu. Tego nie można cofnąć.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Folder, w którym jest $n żądania, zostanie usunięty z kolekcji. Tego nie można cofnąć.',
      many:
          'Folder, w którym jest $n żądań, zostanie usunięty z kolekcji. Tego nie można cofnąć.',
      few:
          'Folder, w którym są $n żądania, zostanie usunięty z kolekcji. Tego nie można cofnąć.',
      one:
          'Folder, w którym jest $n żądanie, zostanie usunięty z kolekcji. Tego nie można cofnąć.',
      zero: 'Pusty folder zostanie usunięty z kolekcji. Tego nie można cofnąć.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'Żądanie zostanie usunięte z kolekcji. Tego nie można cofnąć.';

  @override
  String collImported(String name, String requests) {
    return 'Zaimportowano „$name”: $requests';
  }

  @override
  String get collNoRequests =>
      'Nie ma jeszcze żądań. Naciśnij i przytrzymaj żądanie w ruchu i wybierz „Zapisz w kolekcji”.';

  @override
  String get collSaveTo => 'Zapisz w kolekcji';

  @override
  String collSavedTo(String name) {
    return 'Zapisano w „$name”';
  }

  @override
  String collSavedNoBody(String name) {
    return 'Zapisano w „$name” bez treści: nie została zarejestrowana w całości';
  }

  @override
  String collAlreadyIn(String name) {
    return '„$name” ma już to żądanie';
  }

  @override
  String collAllIn(String name) {
    return '„$name” ma już wszystkie te żądania';
  }

  @override
  String collNoBodyN(int n) {
    return 'bez pełnego body: $n';
  }

  @override
  String get collFlowGone => 'Tego żądania nie ma już wśród przechwyconych.';

  @override
  String get collFiles =>
      'Pliki nie są przechowywane w kolekcji Postmana: wybierz je ponownie przed wysłaniem.';

  @override
  String get collSaved => 'Zapisano';

  @override
  String get collVars => 'Zmienne';

  @override
  String collVarsPick(String name) {
    return 'Zaznaczone staną się zmiennymi kolekcji „$name”. Wartości są już wzięte z żądań.';
  }

  @override
  String get collVarsOffer => 'Proponowane';

  @override
  String get collVarsMore => 'Można dodać';

  @override
  String collVarsSave(int n) {
    return 'Zapisz, zmiennych: $n';
  }

  @override
  String get collVarsNone => 'Bez zmiennych';

  @override
  String collVarInUrl(String name) {
    return '$name w URL';
  }

  @override
  String get collVarUpdate => 'zostanie zmieniona';

  @override
  String get collVarOld => 'Kolekcja ma inną wartość, zostanie zastąpiona tą.';

  @override
  String get collVarBefore => 'Przed i po';

  @override
  String get collVarSkip => 'Bez zmiennej';

  @override
  String get collVarTaken => 'Taka nazwa już istnieje';

  @override
  String get collVarBadName => 'Nazwa nie może zawierać nawiasów klamrowych';

  @override
  String collVarsHint(String example) {
    return 'Wpisz $example w żądaniu, a przy wysyłaniu pojawi się tam wartość.';
  }

  @override
  String get collVarsEmpty => 'Nie ma jeszcze zmiennych';

  @override
  String get collVarAdd => 'Dodaj zmienną';

  @override
  String get collVarsFresh =>
      'Token wygasł? Zapisz host w tej kolekcji jeszcze raz albo wklej tu nową wartość: zmieni się we wszystkich żądaniach.';

  @override
  String collVarDeleteText(int n) {
    return 'Żądania, które bez niej nie zostaną wysłane: $n';
  }

  @override
  String get collVarOff => 'wyłączona';

  @override
  String get collVarOn => 'Włączona';

  @override
  String get collExportTitle => 'Eksportować też wartości?';

  @override
  String get collExportText =>
      'Zmienne mogą zawierać tokeny i klucze. To, co zapisano w samych żądaniach, trafi do pliku bez zmian.';

  @override
  String get collExportWith => 'Z wartościami';

  @override
  String get collExportEmpty => 'Bez wartości';

  @override
  String collSavedVarsN(int n) {
    return 'zmiennych: $n';
  }

  @override
  String get collErrGone => 'Tej kolekcji już nie ma.';

  @override
  String get collErrItemGone => 'Tego elementu nie ma już w kolekcji.';

  @override
  String collErrTooMany(int n) {
    return 'Kolekcji może być najwyżej $n. Najpierw usuń którąś.';
  }

  @override
  String collNoValue(String names) {
    return 'Brak wartości dla: $names';
  }

  @override
  String get collErrUrl =>
      'Adres URL musi zaczynać się od http:// lub https://';

  @override
  String get collErrNotJson => 'To nie jest plik kolekcji (oczekiwano JSON).';

  @override
  String get collErrFormat =>
      'To nie jest kolekcja Postmana w formacie v2.1 lub v2.0.';

  @override
  String get collErrComplex =>
      'Plik kolekcji jest uszkodzony lub zbyt złożony.';

  @override
  String get collErrStorage =>
      'Nie udało się zapisać w pamięci telefonu. Sprawdź, czy jest wolne miejsce.';

  @override
  String collErrTooLarge(int mb) {
    return 'Kolekcja może mieć najwyżej $mb MB.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'W kolekcji może być najwyżej $n folderów i żądań.';
  }

  @override
  String get welcomeIntro =>
      'Zobacz, o czym Twoje aplikacje rozmawiają z internetem.';

  @override
  String get welcomeContent => 'Co wysyłają';

  @override
  String get welcomeMeta => 'Co może pozostać zamknięte';

  @override
  String get certInstall => 'Zainstaluj certyfikat';

  @override
  String get certWhy => 'Po co jest certyfikat';

  @override
  String get certWhyText =>
      'Aplikacje szyfrują prawie wszystko, co wysyłają. Z tym certyfikatem HttpSapsan może pokazać treść, a nie tylko adresy. Powstał na Twoim telefonie, a jego klucz nigdy go nie opuszcza.';

  @override
  String get certByRoot => 'Zainstaluj przez root';

  @override
  String get certByHand => 'Zainstaluj ręcznie';

  @override
  String get certNext => 'Dalej';

  @override
  String get certSaveText =>
      'Plik pojawi się w folderze Download/HttpSapsan. W następnym kroku wybierzesz go w ustawieniach telefonu.';

  @override
  String certPickFile(String name) {
    return 'Wybierz plik $name';
  }

  @override
  String get certNotYet =>
      'Certyfikatu jeszcze nie widać. Otwórz ustawienia ponownie i przejdź wszystkie kroki do końca.';

  @override
  String get certDone => 'Gotowe, certyfikat jest zainstalowany';

  @override
  String get certDoneUser =>
      'Teraz możesz czytać treść przeglądarek i innych aplikacji, które ufają temu certyfikatowi. W pozostałych zobaczysz adres, czas i rozmiar.';

  @override
  String get certDoneSystem =>
      'Teraz możesz czytać treść większości aplikacji. Po ponownym uruchomieniu telefonu certyfikat trzeba będzie zainstalować jeszcze raz. Aby tego uniknąć, zapisz moduł Magisk na ekranie Certyfikat.';

  @override
  String get findings => 'Problemy bezpieczeństwa';

  @override
  String get findingsText =>
      'Szuka wycieków i słabych miejsc w przechwyconych żądaniach. Nic nie opuszcza telefonu.';

  @override
  String get findingsNone => 'Nic nie znaleziono';

  @override
  String get findingsNoneText =>
      'Tu pojawią się wycieki i słabe miejsca z przechwyconych żądań.';

  @override
  String get findingsHigh => 'Wysokie';

  @override
  String get findingsMedium => 'Średnie';

  @override
  String get findingsLow => 'Niskie';

  @override
  String get findingsFalse => 'Fałszywe';

  @override
  String get findingsSaveFalse => 'Zapisz fałszywe do pliku';

  @override
  String get findingsNoFalse =>
      'Żaden problem nie jest jeszcze oznaczony jako fałszywy';

  @override
  String get findingsOpen => 'Otwarte';

  @override
  String get findingsConfirmed => 'Potwierdzone';

  @override
  String get findingsNoOpen => 'Brak otwartych problemów';

  @override
  String get findingsNoOpenText => 'Nowe pojawią się tutaj.';

  @override
  String get findingsNoConfirmed => 'Brak potwierdzonych problemów';

  @override
  String get findingsNoConfirmedText =>
      'Otwórz problem i naciśnij „Potwierdzony”, jeśli jest prawdziwy.';

  @override
  String get findingsNoFalseText =>
      'Otwórz problem i naciśnij „Fałszywy”, jeśli problemu nie ma.';

  @override
  String get finding => 'Problem';

  @override
  String get findingCheck => 'sprawdź';

  @override
  String get findingConfirmed => 'Potwierdzony';

  @override
  String get findingFalse => 'Fałszywy';

  @override
  String get findingWhy => 'Czym to grozi';

  @override
  String get findingFix => 'Jak naprawić';

  @override
  String get findingRequests => 'Żądania z tym problemem';

  @override
  String get findingSave => 'Zapisz';

  @override
  String get findingSaved => 'Zapisano';

  @override
  String get findingSavedText =>
      'Zapisano razem z żądaniem. Problem zostanie w „Zapisanych problemach”, nawet jeśli usuniesz ruch.';

  @override
  String get findingsSaved => 'Zapisane problemy';

  @override
  String get findingsSavedNone => 'Brak zapisanych problemów';

  @override
  String get findingsSavedNoneText =>
      'Otwórz problem i naciśnij „Zapisz”. Zostanie tutaj, nawet gdy zniknie jego żądanie, host lub aplikacja.';

  @override
  String get findingUnsaveTitle => 'Usunąć zapisany problem?';

  @override
  String get findingUnsaveText =>
      'Zapisane z nim żądania też zostaną usunięte.';

  @override
  String get findingRequestHeader => 'Nagłówek żądania';

  @override
  String get findingResponseHeader => 'Nagłówek odpowiedzi';

  @override
  String get riskHigh => 'Wysoki';

  @override
  String get riskMedium => 'Średni';

  @override
  String get riskLow => 'Niski';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n wysokiego',
      many: '$n wysokich',
      few: '$n wysokie',
      one: '$n wysoki',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n średniego',
      many: '$n średnich',
      few: '$n średnie',
      one: '$n średni',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n niskiego',
      many: '$n niskich',
      few: '$n niskie',
      one: '$n niski',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'Aplikacja wysyła tajny klucz $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Tajny klucz $name w odpowiedzi';
  }

  @override
  String get fdSecretWhy =>
      'Kto zobaczy ten ruch, może wziąć klucz i działać w imieniu usługi: czytać jej dane lub wydawać jej pieniądze.';

  @override
  String get fdSecretFix =>
      'Unieważnij klucz, wydaj nowy i trzymaj go tylko na serwerze.';

  @override
  String fdTokenElsewhere(String host) {
    return 'Token $host trafia do innej witryny';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Kto dostanie token, może zalogować się jako użytkownik.';

  @override
  String get fdTokenElsewhereFix =>
      'Wysyłaj token tylko do serwera, który go wydał.';

  @override
  String get fdPasswordUrl => 'Hasło w adresie URL';

  @override
  String get fdPasswordUrlWhy =>
      'Adresy zostają w dziennikach serwera, a z nimi hasło.';

  @override
  String get fdPasswordUrlFix => 'Wysyłaj hasło w treści żądania POST.';

  @override
  String get fdTokenUrl => 'Token dostępu w adresie URL';

  @override
  String get fdTokenUrlWhy =>
      'Adresy zostają w dziennikach i historii. Kto je tam przeczyta, wejdzie na konto.';

  @override
  String get fdTokenUrlFix => 'Wysyłaj token w nagłówku Authorization.';

  @override
  String get fdCleartextLogin => 'Logowanie bez szyfrowania';

  @override
  String get fdCleartextLoginWhy =>
      'Każdy w tej samej sieci Wi-Fi widzi hasło lub sesję i może zalogować się jako użytkownik.';

  @override
  String get fdCleartext => 'Żądania bez szyfrowania';

  @override
  String get fdCleartextWhy =>
      'Każdy w tej samej sieci Wi-Fi może je czytać i zmieniać.';

  @override
  String get fdPersonalClear => 'Dane osobowe bez szyfrowania';

  @override
  String get fdPersonalClearWhy =>
      'Każdy w tej samej sieci Wi-Fi może odczytać telefon, imię lub datę urodzenia użytkownika.';

  @override
  String get rulesTitle => 'Reguły bezpieczeństwa';

  @override
  String get rulesBuiltin => 'Reguły wbudowane';

  @override
  String get rulesBuiltinNote =>
      'Według tych reguł działa analizator. Dotknij reguły, aby zobaczyć ją w całości. Nie można ich edytować, ale każdą można wyłączyć lub zrobić z niej własną.';

  @override
  String get ruleNotReported =>
      'Niski poziom: wyłączona, dopóki jej nie włączysz.';

  @override
  String get rulesSearchHint => 'Nazwa, id, wzorzec lub pole';

  @override
  String get ruleDeleted => 'Reguła usunięta';

  @override
  String get ruleMakeOwn => 'Utwórz własną na jej podstawie';

  @override
  String get rulesNone => 'Brak reguł';

  @override
  String get rulesNoneText =>
      'Dodaj regułę lub zaimportuj udostępniony zestaw, aby sprawdzać ruch własnymi wzorcami.';

  @override
  String get ruleAdd => 'Dodaj regułę';

  @override
  String get ruleEdit => 'Edytuj regułę';

  @override
  String get ruleTitleLabel => 'Tytuł znaleziska';

  @override
  String get ruleLevel => 'Poziom';

  @override
  String get rulePatternKind => 'Dopasowanie';

  @override
  String get ruleContains => 'Zawiera';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Ignoruj wielkość liter';

  @override
  String get ruleWhere => 'Gdzie szukać';

  @override
  String get ruleWhereHint => 'Zostaw puste, aby szukać wszędzie.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'Nagłówki żądania';

  @override
  String get ruleWhereReqBody => 'Treść żądania';

  @override
  String get ruleWhereRespHeader => 'Nagłówki odpowiedzi';

  @override
  String get ruleWhereRespBody => 'Treść odpowiedzi';

  @override
  String get ruleHost => 'Host (opcjonalnie)';

  @override
  String get ruleMethod => 'Metoda (opcjonalnie)';

  @override
  String get ruleWhyLabel => 'Dlaczego to ważne (opcjonalnie)';

  @override
  String get ruleFixLabel => 'Jak naprawić (opcjonalnie)';

  @override
  String get ruleDelete => 'Usuń';

  @override
  String get ruleNeedsPattern => 'Reguła potrzebuje tytułu i wzorca';

  @override
  String get regexGroupUnclosed => 'Nawias ( nie jest zamknięty';

  @override
  String get regexGroupUnopened => 'Zbędny nawias )';

  @override
  String get regexClassUnclosed => 'Nawias [ nie jest zamknięty';

  @override
  String get regexNothingToRepeat => 'Nie ma przed nim nic do powtórzenia';

  @override
  String get regexLookAround => '(?=…), (?!…) i (?<=…) nie są obsługiwane';

  @override
  String get regexBackReference =>
      'Odwołania do grup, jak \\1, nie są obsługiwane';

  @override
  String get regexEscape => 'Nieznana sekwencja po \\';

  @override
  String get regexTooBig => 'Wzorzec jest zbyt duży';

  @override
  String regexBad(String reason) {
    return 'Błąd w regex: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, znak $n';
  }

  @override
  String get rulesMine => 'Moje reguły';

  @override
  String rulesOnN(int n) {
    return 'Włączone ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Wyłączone ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return 'włączone $on z $n';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n z $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Pokaż więcej ($n)';
  }

  @override
  String get rulesSort => 'Sortowanie';

  @override
  String get rulesSortId => 'Według numeru';

  @override
  String get rulesSortName => 'Według nazwy';

  @override
  String get rulesSortLevel => 'Najpierw wysoki poziom';

  @override
  String ruleBasedOn(String id) {
    return 'Na podstawie $id';
  }

  @override
  String get ruleBasedOnText =>
      'Sprawdzenie jest takie samo jak we wbudowanej regule, razem z warunkami. Tytuł, poziom, host, metoda i listy poniżej są Twoje.';

  @override
  String get ruleWordsHint => 'Po przecinku. Puste: jak we wbudowanej regule.';

  @override
  String get ruleNeedsTitle => 'Reguła potrzebuje tytułu';

  @override
  String ruleBuiltinOn(String id) {
    return '$id nadal działa i znajdzie to samo';
  }

  @override
  String get ruleTurnOff => 'Wyłącz';

  @override
  String get rulesImport => 'Importuj';

  @override
  String get rulesExport => 'Eksportuj';

  @override
  String get rulesBadFile => 'Ten plik to nie lista reguł';

  @override
  String get settingsRules => 'Reguły bezpieczeństwa';

  @override
  String get settingsRulesText =>
      'Twoje i społecznościowe reguły do sprawdzania ruchu';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Dodano $n reguły',
      many: 'Dodano $n reguł',
      few: 'Dodano $n reguły',
      one: 'Dodano $n regułę',
      zero: 'Brak nowych reguł',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Przejdź na HTTPS i wyłącz zwykły HTTP w aplikacji.';

  @override
  String get fdJwtUnsigned => 'Token bez podpisu';

  @override
  String fdJwtGuessable(String key) {
    return 'Token z łatwym do odgadnięcia kluczem: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Każdy może zrobić taki token dla dowolnego użytkownika i się nim zalogować.';

  @override
  String get fdJwtForgeFix =>
      'Podpisuj tokeny długim losowym kluczem i odrzucaj te bez podpisu.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Token jest ważny $n dnia',
      many: 'Token jest ważny $n dni',
      few: 'Token jest ważny $n dni',
      one: 'Token jest ważny $n dzień',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'Token nigdy nie wygasa';

  @override
  String get fdJwtLongWhy =>
      'Skradziony token będzie działał przez cały ten czas.';

  @override
  String get fdJwtLongFix =>
      'Wydawaj tokeny na minuty lub godziny i odnawiaj je przez refresh token.';

  @override
  String get fdPasswordAnswer => 'Hasło w odpowiedzi';

  @override
  String get fdPasswordAnswerWhy =>
      'Serwer nie powinien zwracać hasła, nawet jako skrótu: skrót można złamać.';

  @override
  String get fdPasswordAnswerFix => 'Usuń to pole z odpowiedzi.';

  @override
  String fdClientTrusted(String field) {
    return 'Aplikacja sama ustawia „$field”';
  }

  @override
  String get fdClientTrustedWhy =>
      'Jeśli serwer w to wierzy, każdy może wstawić swoją wartość. Zmień ją w żądaniu i zobacz, co zrobi serwer.';

  @override
  String get fdClientTrustedFix =>
      'Obliczaj wartość na serwerze i ignoruj tę, która przyszła.';

  @override
  String fdObjectId(String name) {
    return 'Dostęp po numerze: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Jeśli serwer nie sprawdza właściciela, inny numer otworzy cudze dane. Sprawdź na dwóch własnych kontach.';

  @override
  String get fdObjectIdFix =>
      'Sprawdzaj na serwerze, czy wpis należy do użytkownika.';

  @override
  String fdSharedLogin(String login) {
    return 'Jeden login dla wszystkich: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'Aplikacja loguje się we własnym imieniu. Każdy może wyjąć to hasło z aplikacji i korzystać z serwera zamiast niej.';

  @override
  String get fdSharedLoginFix =>
      'Usuń hasło z aplikacji, zmień je na serwerze i dawaj dostęp każdemu użytkownikowi osobno.';

  @override
  String get fdUrlPhone => 'Numer telefonu w adresie URL';

  @override
  String get fdUrlEmail => 'E-mail w adresie URL';

  @override
  String get fdUrlPersonWhy =>
      'Adresy URL zostają w logach serwerów i proxy, a inny numer lub e-mail łatwo podstawić. Sprawdź na dwóch własnych kontach, co odpowie serwer.';

  @override
  String get fdUrlPersonFix =>
      'Wysyłaj to w treści żądania i sprawdzaj na serwerze, kto pyta.';

  @override
  String get fdLookupPhone => 'Wyszukiwanie osoby po numerze telefonu';

  @override
  String get fdLookupEmail => 'Wyszukiwanie osoby po e-mailu';

  @override
  String get fdLookupWhy =>
      'Jeśli serwer odpowiada na każdy numer lub adres, cudze dane można zebrać, próbując kolejnych. Sprawdź na dwóch własnych kontach.';

  @override
  String get fdLookupFix => 'Zwracaj tylko dane zalogowanego użytkownika.';

  @override
  String fdServerError(String what) {
    return 'Błąd zdradza szczegóły wewnętrzne: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Widać, jak zbudowany jest kod i baza danych, a to ułatwia atak.';

  @override
  String get fdServerErrorFix =>
      'Odpowiadaj ogólnym komunikatem, a szczegóły zostaw w dzienniku serwera.';

  @override
  String get fdDatabase => 'Adres bazy danych razem z hasłem';

  @override
  String get fdDatabaseWhy =>
      'Kto go zobaczy, może zalogować się do bazy i odczytać lub zmienić wszystko, jeśli baza jest otwarta z internetu.';

  @override
  String get fdDatabaseFix =>
      'Zmień hasło, trzymaj adres tylko na serwerze i zamknij bazę na połączenia z zewnątrz.';

  @override
  String fdServerFile(String what) {
    return 'Serwer wydaje własny plik: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Pliki serwera nie są dla użytkowników. Jeden taki plik często oznacza, że można odczytać też inne, także z hasłami.';

  @override
  String get fdServerFileFix =>
      'Nie składaj ścieżek do plików z tego, co wysyła aplikacja, i sprawdź, czy kod jest wykonywany, a nie wysyłany jako tekst.';

  @override
  String get fdJavaObject => 'Aplikacja wysyła obiekt Java';

  @override
  String get fdJavaObjectWhy =>
      'Jeśli serwer rozpakuje go bez sprawdzenia, zmieniony obiekt może sprawić, że wykona cudzy kod.';

  @override
  String get fdJavaObjectFix =>
      'Wysyłaj proste dane, np. JSON. Jeśli obiekty Java są potrzebne, dopuść tylko znane klasy.';

  @override
  String get fdInternal => 'Adres wewnętrzny w odpowiedzi';

  @override
  String get fdInternalWhy => 'Widać, jak zbudowana jest sieć za serwerem.';

  @override
  String get fdInternalFix => 'Podawaj tylko adresy publiczne.';

  @override
  String fdVersion(String version) {
    return 'Serwer podaje swoją wersję: $version';
  }

  @override
  String get fdVersionWhy => 'Znane luki tej wersji łatwo znaleźć.';

  @override
  String get fdVersionFix => 'Ukryj wersję w ustawieniach serwera.';

  @override
  String get fdCard => 'Pełny numer karty w odpowiedzi';

  @override
  String get fdCardWhy => 'Kto dostanie odpowiedź, dostanie numer karty.';

  @override
  String get fdCardFix => 'Wysyłaj tylko cztery ostatnie cyfry.';

  @override
  String get fdTrackerEmail => 'Adres e-mail trafia do analityki';

  @override
  String get fdTrackerPhone => 'Numer telefonu trafia do analityki';

  @override
  String get fdTrackerLocation => 'Lokalizacja trafia do analityki';

  @override
  String get fdTrackerIban => 'Numer konta bankowego trafia do analityki';

  @override
  String get fdTrackerWhy =>
      'Inna firma dostaje dane osobowe użytkownika, często bez jego wiedzy.';

  @override
  String get fdTrackerFix =>
      'Nie wysyłaj ich lub zastąp losowym identyfikatorem.';

  @override
  String get steps => 'Kroki';

  @override
  String get stepsEmptyTitle => 'Nie ma jeszcze kroków';

  @override
  String get stepsEmptyText =>
      'Włącz zrzuty ekranu w Przeglądzie, naciśnij Start i korzystaj z aplikacji. Każdy krok pokaże ekran i żądania z tej chwili.';

  @override
  String stepN(int n) {
    return 'Krok $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n żądania',
      many: '$n żądań',
      few: '$n żądania',
      one: '$n żądanie',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'Przed';

  @override
  String get stepAfter => 'Po';

  @override
  String stepBackgroundN(int n) {
    return 'W tle: $n';
  }

  @override
  String stepMoreN(int n) {
    return 'Jeszcze $n';
  }

  @override
  String get pictureProtected => 'Aplikacja nie pozwala nagrywać tego ekranu';

  @override
  String get pictureHidden => 'Aplikacji nie było na ekranie';

  @override
  String get pictureStopped => 'Nagrywanie ekranu było już zakończone';

  @override
  String get pictureGone => 'Usunięto, aby zwolnić miejsce';

  @override
  String get filmScreen => 'Zrzuty ekranu';

  @override
  String get filmTitle => 'Co było na ekranie?';

  @override
  String get filmText =>
      'Gdy aplikacja wysyła żądania, HttpSapsan robi zrzut ekranu przed nimi i po odpowiedziach. Zrzuty zostają na tym telefonie.';

  @override
  String get filmOneApp =>
      'Android zapyta, co udostępnić. Wybierz jedną aplikację: wtedy na zrzuty nie trafią powiadomienia ani inne aplikacje.';

  @override
  String get filmWhole =>
      'Nagrywany jest cały ekran, razem z powiadomieniami i innymi aplikacjami. Pływające okno w tym czasie się nie pojawia.';

  @override
  String get filmEnded =>
      'Nagrywanie ekranu się zakończyło, przechwytywanie trwa. Aby robić kolejne zrzuty, włącz je ponownie.';

  @override
  String get filmContinue => 'Kontynuuj';

  @override
  String get stepOnScreen => 'Co było na ekranie';

  @override
  String stepsSelectedN(int n) {
    return 'Wybrano: $n';
  }

  @override
  String get stepsSelectAll => 'Wybierz wszystkie';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Usunąć $n kroku?',
      many: 'Usunąć $n kroków?',
      few: 'Usunąć $n kroki?',
      one: 'Usunąć $n krok?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'Zrzuty też zostaną usunięte. Żądania pozostaną na liście.';

  @override
  String get report => 'Raport';

  @override
  String get reportReview =>
      'Do raportu trafi wszystko, co widać na tych zrzutach. Zamaluj to, czego inni nie powinni widzieć, albo usuń zrzut.';

  @override
  String get reportHide => 'Ukryj tokeny i hasła';

  @override
  String get reportHideOn =>
      'Imiona, adresy i inne dane osobowe w żądaniach pozostaną bez zmian.';

  @override
  String get reportHideOff =>
      'Każdy, kto otworzy raport, zobaczy tokeny i hasła i może dostać się na konto.';

  @override
  String get reportBodies => 'Treść żądań i odpowiedzi';

  @override
  String get reportPaint => 'Zamaluj';

  @override
  String get reportPaintHint =>
      'Zaznacz prostokątem to, czego inni nie powinni widzieć. Przesuwaj i powiększaj dwoma palcami.';

  @override
  String get reportTakeOut => 'Usuń zrzut';

  @override
  String get reportPutBack => 'Przywróć';

  @override
  String get reportTakenOut => 'Zrzut usunięto';

  @override
  String get reportSave => 'Zapisz';

  @override
  String get reportShare => 'Udostępnij';

  @override
  String get reportHidden => 'ukryto';

  @override
  String reportCut(String size) {
    return 'Pokazano tylko początek, łącznie $size';
  }

  @override
  String get reportNoteHidden =>
      'Tokeny, hasła i pliki cookie są ukryte. Ten sam numer oznacza tę samą wartość.';

  @override
  String get reportNoteTime =>
      'Zrzuty i żądania dopasowano tylko według czasu: nie ma pewności, że wysłał je właśnie ten ekran.';
}
