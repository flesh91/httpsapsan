// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class StringsTr extends Strings {
  StringsTr([String locale = 'tr']) : super(locale);

  @override
  String get searchHint => 'Host, yol, durum, uygulama';

  @override
  String get clear => 'Temizle';

  @override
  String get certificate => 'Sertifika';

  @override
  String get appsToCapture => 'Yakalanacak uygulamalar';

  @override
  String get settings => 'Ayarlar';

  @override
  String get exportHar => 'Tümünü HAR olarak dışa aktar';

  @override
  String get certMissing =>
      'HttpSapsan sertifikası yüklü değil, bu yüzden HTTPS şifreli kalır.';

  @override
  String get address => 'Adres';

  @override
  String get copyAddress => 'Adresi kopyala';

  @override
  String get deleteRequest => 'İsteği sil';

  @override
  String get analyticsFilters => 'Analiz filtreleri';

  @override
  String get exitAgain => 'Çıkmak için bir kez daha geri gidin';

  @override
  String get addAppsShort => 'Uygulama ekle';

  @override
  String get waitingTitle => 'Trafik bekleniyor';

  @override
  String get waitingText =>
      'Seçili uygulamalardan birini açın veya içinde bir sayfayı yenileyin.';

  @override
  String get emptyOverviewTitle => 'Oturuma genel bakış';

  @override
  String get emptyOverviewText =>
      'Yakalamanın durumu ile istek, host ve trafik sayaçları burada görünecek.';

  @override
  String get emptyTrafficTitle => 'İstekler';

  @override
  String get emptyTrafficText =>
      'Seçili uygulamaların her isteği burada görünecek: yöntem, yol, durum ve süre.';

  @override
  String get emptyHostsTitle => 'Hostlar';

  @override
  String get emptyHostsText =>
      'Uygulamaların iletişim kurduğu sunucular uç noktaları, yöntemleri ve durumlarıyla burada görünecek.';

  @override
  String get emptyAnalyticsTitle => 'Analiz';

  @override
  String get emptyAnalyticsText =>
      'Zamana göre istekler, en çok kullanılan uç noktalar, durumlar ve gecikme burada görünecek.';

  @override
  String get close => 'Kapat';

  @override
  String get certUserOnlyShort => 'Her uygulamanın şifresi çözülmez';

  @override
  String get certUserOnly =>
      'Sertifika kullanıcı deposunda: tarayıcıların ve buna izin veren uygulamaların şifresi çözülür, diğer uygulamalarda yalnızca meta veri görünür.';

  @override
  String get setUp => 'Kur';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get waiting => 'Trafik bekleniyor…';

  @override
  String get start => 'Başlat';

  @override
  String get stop => 'Durdur';

  @override
  String savedTo(String p) {
    return 'Kaydedildi: $p';
  }

  @override
  String get wholePhone => 'Tüm telefon';

  @override
  String get wholePhoneTitle => 'Telefonun tüm trafiği';

  @override
  String get wholePhoneNote =>
      'Sertifikaya güvenmeyen uygulamalarda yalnızca meta veri görünür.';

  @override
  String get wholePhoneConfirmTitle => 'Tüm telefon yakalansın mı?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Seçili uygulamalar ($n) listeden çıkarılır.';
  }

  @override
  String get pickScopeHint =>
      'Başlamak için yakalanacak uygulamaları veya tüm telefonu seçin.';

  @override
  String get noScope => 'Hiçbir şey seçilmedi';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n uygulama seçildi',
      one: '$n uygulama seçildi',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Seç';

  @override
  String get addApps => 'Uygulama ekle';

  @override
  String get addAppsHint =>
      'Trafiğini görmek istediğiniz uygulamaları veya tüm telefonu seçin.';

  @override
  String get selectedApps => 'Yakalanacak uygulamalar';

  @override
  String get addApp => 'Uygulama ekle';

  @override
  String appRemoved(String app) {
    return '$app listeden kaldırıldı';
  }

  @override
  String get lastAppTitle => 'Yakalama durdurulsun mu?';

  @override
  String get lastAppText =>
      'Hiçbir şey seçili değilken yakalanacak bir şey olmaz, bu yüzden yakalama durur.';

  @override
  String get stopCapture => 'Yakalamayı durdur';

  @override
  String get undo => 'Geri al';

  @override
  String hostRemoved(String host) {
    return '$host istekleriyle birlikte kaldırıldı';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$app, $n istekle birlikte listeden kaldırıldı',
      one: '$app, $n istekle birlikte listeden kaldırıldı',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Host filtreleri';

  @override
  String get hostsFilterApps => 'Uygulamalar';

  @override
  String get hostsFilterStatusHint => 'Bu türde en az bir isteği olan hostlar';

  @override
  String get deleteShownHosts => 'Gösterilen hostları sil';

  @override
  String get deleteShownHostsTitle => 'Gösterilen hostlar silinsin mi?';

  @override
  String get deleteShownFlows => 'Gösterilen istekleri sil';

  @override
  String get deleteShownFlowsTitle => 'Gösterilen istekler silinsin mi?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n istek silinecek.',
      one: '$n istek silinecek.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Her şey temizlensin mi?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return '$hosts ve $requests silinecek.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'Sabitlenmiş istekler kalır: $pinned.';
  }

  @override
  String get swipeToRemove => 'Kaldırmak için uygulamayı yana kaydırın';

  @override
  String get vpnDenied => 'VPN izni verilmedi';

  @override
  String get vpnFailed => 'VPN arayüzü oluşturulamadı';

  @override
  String get vpnNoApps =>
      'Seçilen uygulamaların hiçbiri artık bu telefonda değil. Uygulamaları yeniden seçin.';

  @override
  String get navOverview => 'Genel bakış';

  @override
  String get navTraffic => 'Trafik';

  @override
  String get notCapturingTitle => 'Yakalama kapalı';

  @override
  String get capturingTitle => 'Yakalanıyor';

  @override
  String get certStateMissing => 'Sertifika yüklü değil: HTTPS şifreli kalır';

  @override
  String get change => 'Değiştir';

  @override
  String get capturedRequests => 'Yakalanan istekler';

  @override
  String perMinute(int n) {
    return '+$n istek/dk';
  }

  @override
  String get uniqueHosts => 'Farklı hostlar';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted şifresi çözüldü · $metadata yalnızca meta veri';
  }

  @override
  String get uploaded => 'Gönderilen';

  @override
  String get uploadedText => 'Uygulamalardan sunuculara';

  @override
  String get downloaded => 'Alınan';

  @override
  String get downloadedText => 'Sunuculardan uygulamalara';

  @override
  String viewAll(String n) {
    return 'Tümünü gör ($n)';
  }

  @override
  String get selectApps => 'Uygulama seç';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Yalnızca meta veri: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff => 'Şifre çözme Ayarlar\'da kapalı.';

  @override
  String get metadataOnlyNoteMissing => 'Sertifika yüklü değil.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Uygulamaları kullanıcı sertifikasına güvenmiyor veya hostlar hariç tutma listesinde.';

  @override
  String get metadataOnlyNoteNone =>
      'Uygulamaları büyük olasılıkla sertifika sabitleme kullanıyor veya hostlar hariç tutma listesinde.';

  @override
  String get show => 'Göster';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n istek',
      one: '$n istek',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Filtreler';

  @override
  String get apply => 'Uygula';

  @override
  String get lawfulUse =>
      'HttpSapsan’ı yalnızca size ait olan veya test etmenize izin verilen uygulama ve hizmetlerle kullanın.';

  @override
  String get supportDev => 'Geliştirmeyi destekle';

  @override
  String get supportDevText => 'Yeni özellikler ve düzeltmeler için bağış';

  @override
  String get updateAsk => 'Yeni sürümler denetlensin mi?';

  @override
  String get updateAskText =>
      'HttpSapsan saatte bir GitHub\'a son sürümü sorar. Yakaladıklarınız telefonda kalır.';

  @override
  String get updateAskYes => 'Denetle';

  @override
  String get updateAskNo => 'Hayır, teşekkürler';

  @override
  String updateOut(String version) {
    return '$version sürümü çıktı';
  }

  @override
  String get updatesSetting => 'Otomatik denetle';

  @override
  String get updatesSettingText => 'Saatte bir, GitHub\'da.';

  @override
  String versionTitle(String version) {
    return 'Sürüm $version';
  }

  @override
  String get versionCheck => 'Güncellemeleri denetle';

  @override
  String get versionChecking => 'Güncellemeler denetleniyor…';

  @override
  String get versionLatest => 'En son sürüm sizde';

  @override
  String get versionCheckedNow => 'Az önce denetlendi';

  @override
  String get versionNoAnswer =>
      'GitHub yanıt vermedi. Daha sonra yeniden deneyin';

  @override
  String get updates => 'Güncellemeler';

  @override
  String versionIsLatest(String version) {
    return 'Sürüm $version, en son sürüm';
  }

  @override
  String versionChecked(String when) {
    return 'Denetlendi: $when';
  }

  @override
  String versionMine(String version) {
    return 'Sizdeki sürüm: $version';
  }

  @override
  String get updateNow => 'Güncelle';

  @override
  String get updateDownload => 'İndir';

  @override
  String get updateInBrowser =>
      'APK tarayıcıda indirilir. Yeni sürümü kurmak için dosyayı açın. Verileriniz korunur.';

  @override
  String get whatsNew => 'Yenilikler';

  @override
  String get updateStops => 'Güncelleme yakalamayı durdurur';

  @override
  String get noLinkApp => 'Bu bağlantıyı açabilecek uygulama yok';

  @override
  String get licences => 'Üçüncü taraf lisansları';

  @override
  String get licencesText =>
      'Çekirdeğin bileşenleri, Flutter ve Dart paketleri';

  @override
  String get resetFilters => 'Sıfırla';

  @override
  String get fStatus => 'Durum';

  @override
  String get fMethod => 'Yöntem';

  @override
  String get fType => 'İçerik';

  @override
  String get fErrors => 'Hatalar';

  @override
  String get fOther => 'Diğer';

  @override
  String get fImages => 'Görseller';

  @override
  String get fText => 'Metin';

  @override
  String get onlyPinned => 'Yalnızca sabitlenenler';

  @override
  String get hideTunnels => 'Şifresi çözülmeyenleri gizle';

  @override
  String get pinned => 'Sabitlendi';

  @override
  String get pin => 'Sabitle';

  @override
  String get unpin => 'Sabitlemeyi kaldır';

  @override
  String get replay => 'Yinele';

  @override
  String get editAndSend => 'Düzenle ve gönder';

  @override
  String get replayTimes => 'Birkaç kez tekrarla';

  @override
  String get replayCountTitle => 'Kaç kez tekrarlanacak';

  @override
  String get replayCustom => 'Özel';

  @override
  String get replayCustomTitle => 'Tekrar sayısı';

  @override
  String replayProgress(int done, int total) {
    return 'Tekrarlanıyor… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Tekrarlandı $ok/$total';
  }

  @override
  String get onlyThisApp => 'Yalnızca bu uygulama';

  @override
  String get onlyThisHost => 'Yalnızca bu host';

  @override
  String get delete => 'Sil';

  @override
  String get replayTag => 'yineleme';

  @override
  String get sending => 'Gönderiliyor…';

  @override
  String shown(int a, int b) {
    return '$a / $b';
  }

  @override
  String get scope => 'Seçili hostlar';

  @override
  String get scopeOnly => 'Yalnızca seçili hostları yakala';

  @override
  String scopeOnlyChip(int n) {
    return 'Yalnızca seçili hostlar: $n';
  }

  @override
  String get scopeOnlyText =>
      'Diğer hostlar doğrudan geçer: şifreleri çözülmez ve listelenmez.';

  @override
  String get onlyScopeView => 'Yalnızca seçili hostları göster';

  @override
  String get addToScope => 'Seçili hostlara ekle';

  @override
  String addedToScope(String h) {
    return '$h seçili hostlara eklendi';
  }

  @override
  String get hosts => 'Hostlar';

  @override
  String get searchHosts => 'Host ara';

  @override
  String get scopeEmpty =>
      'Hiçbir şey seçilmedi: tüm hostlar gösterilir ve yakalanır.';

  @override
  String get hostsHint => 'Üzerinde çalıştığınız hostları işaretleyin.';

  @override
  String get pipOffTitle => 'Kayan pencere kapalı';

  @override
  String get pipOffText =>
      'Android ayarlarında HttpSapsan için pencere içinde pencere kapalı, bu yüzden uygulama yakalama sırasında kayan pencereye küçülemez.';

  @override
  String get notNow => 'Şimdi değil';

  @override
  String get openSettings => 'Ayarları aç';

  @override
  String get noHostsYet =>
      'Henüz yakalanan host yok: yakalamayı başlatın ve uygulamayı açın.';

  @override
  String get composer => 'İstek';

  @override
  String get send => 'Gönder';

  @override
  String get params => 'Parametreler';

  @override
  String get addRow => 'Ekle';

  @override
  String get name => 'Ad';

  @override
  String get value => 'Değer';

  @override
  String get formatJson => 'JSON\'u biçimlendir';

  @override
  String get http1Only => 'Yalnızca HTTP/1.1';

  @override
  String get bodyHint => 'İstek gövdesi';

  @override
  String get queryParams => 'Sorgu parametreleri';

  @override
  String get cookies => 'Çerezler';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Ağaç';

  @override
  String get timing => 'Zamanlama';

  @override
  String get connection => 'Bağlantı';

  @override
  String get overview => 'Genel bakış';

  @override
  String get request => 'İstek';

  @override
  String get response => 'Yanıt';

  @override
  String messages(int n) {
    return 'Mesajlar ($n)';
  }

  @override
  String get copyUrl => 'URL\'yi kopyala';

  @override
  String get copyCurl => 'cURL olarak kopyala';

  @override
  String get saveHar => 'HAR olarak kaydet';

  @override
  String get curlBodyFile =>
      'cURL kopyalandı. İkili gövdeyi ayrıca body.bin olarak kaydedin';

  @override
  String copied(String what) {
    return '$what kopyalandı';
  }

  @override
  String get protocol => 'Protokol';

  @override
  String get status => 'Durum';

  @override
  String get state => 'Durum';

  @override
  String get error => 'Hata';

  @override
  String get started => 'Başlangıç';

  @override
  String get duration => 'Süre';

  @override
  String get sent => 'Gönderilen';

  @override
  String get received => 'Alınan';

  @override
  String get contentType => 'İçerik türü';

  @override
  String get app => 'Uygulama';

  @override
  String get client => 'İstemci';

  @override
  String get server => 'Sunucu';

  @override
  String get live => 'sürüyor';

  @override
  String get noTls => 'TLS yok';

  @override
  String bytes(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size bayt',
      one: '$size bayt',
    );
    return '$_temp0';
  }

  @override
  String chars(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size karakter',
      one: '$size karakter',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Değeri göster';

  @override
  String get hideValue => 'Değeri gizle';

  @override
  String get copyValue => 'Değeri kopyala';

  @override
  String get base64Text => 'Metin';

  @override
  String get base64Invalid => 'Geçerli base64 değil';

  @override
  String get base64Binary => 'İkili veri, hex olarak gösteriliyor';

  @override
  String get base64Open => 'Base64 çöz';

  @override
  String get base64Pad => 'Dolgu “=”';

  @override
  String get base64InBody => 'Gövdede base64';

  @override
  String get base64ShowInTree => 'Ağaçta göster';

  @override
  String valueCopied(String name) {
    return '$name değeri kopyalandı';
  }

  @override
  String get showMore => 'Daha fazla göster';

  @override
  String get showLess => 'Daha az göster';

  @override
  String headers(int n) {
    return 'Başlıklar ($n)';
  }

  @override
  String get body => 'Gövde';

  @override
  String get noBody => 'Gövde yok';

  @override
  String get waitingBody => 'Gövde bekleniyor…';

  @override
  String get pretty => 'Biçimli';

  @override
  String get text => 'Metin';

  @override
  String get allShort => 'TÜMÜ';

  @override
  String get analytics => 'Analiz';

  @override
  String get desktopTitle => 'Masaüstü modu';

  @override
  String get desktopMode => 'Masaüstü modu';

  @override
  String get desktopModeText =>
      'İstekler, bilgisayarınızdaki bir tarayıcıda büyük bir arayüzde de gösterilir.';

  @override
  String get desktopWifi => 'Wi-Fi üzerinden';

  @override
  String get desktopWifiText =>
      'Kapalı: yalnızca USB üzerinden (adb). Açık: yalnızca Wi-Fi üzerinden, aynı ağdaki bir bilgisayardan, kodla.';

  @override
  String get desktopAutoOff => 'Bir saat kullanılmazsa kapat';

  @override
  String get desktopAutoOffText =>
      'Bir sayfa, tarayıcı sekmesi görünür olduğu sürece sayılır; gizli bir sekme veya simge durumuna küçültülmüş bir pencere sayılmaz.';

  @override
  String get desktopWaiting => 'Başlatılıyor…';

  @override
  String get desktopWaitingWifi =>
      'Wi-Fi bekleniyor: telefon bir Wi-Fi ağına bağlanır bağlanmaz sunucu dinlemeye başlar.';

  @override
  String get desktopOffIdle => 'Kapatıldı: bir saat boyunca kullanılmadı.';

  @override
  String desktopFailed(String e) {
    return 'Sunucu başlamadı: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Wi-Fi adresinde bağlantı noktası açılamıyor, kendiliğinden yeniden deneniyor: $e';
  }

  @override
  String get desktopNoNotification =>
      'HttpSapsan için bildirimler kapalı: uygulama dışında sunucunun çalıştığını gösteren hiçbir şey yok ve bildirim onu kapatamaz. Bildirimleri açın veya işiniz bitince masaüstü modunu kapatın.';

  @override
  String get desktopCode => 'Giriş kodu';

  @override
  String desktopRunning(String address, int sessions) {
    return '$address üzerinde çalışıyor · oturum açan tarayıcılar: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Girilen yanlış kodlar: $n. Siz değilseniz buradan \"Wi-Fi üzerinden\" seçeneğini kapatın.';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Girilen yanlış kodlar: $n. Siz değilseniz masaüstü modunu kapatın: bu telefondaki bir uygulama veya telefona adb erişimi olan biri kod deniyor.';
  }

  @override
  String get desktopUsbTitle => 'USB üzerinden';

  @override
  String get desktopUsbStep1 =>
      '1. Telefonu USB hata ayıklama açıkken bağlayın.';

  @override
  String get desktopUsbStep2 => '2. Bilgisayarda şunu çalıştırın:';

  @override
  String get desktopUsbStep3 => '3. Tarayıcıda açın ve kodu girin:';

  @override
  String get desktopWifiTitle => 'Wi-Fi üzerinden';

  @override
  String get desktopWifiStep =>
      'Aynı ağdaki bir bilgisayarda açın ve kodu girin:';

  @override
  String get desktopWifiNote =>
      'Bağlantı şifrelidir. Tarayıcı, telefonun sertifikasını tanımadığı konusunda bir kez uyarır: yine de sayfaya devam edin.';

  @override
  String get desktopFingerprint =>
      'Araya kimsenin girmediğinden emin olmak için tarayıcıdaki sertifikanın SHA-256 parmak izini bununla karşılaştırın:';

  @override
  String get desktopSecurity =>
      'Kodu bilen herkes yakalanan trafiği, parolalar ve token\'lar dahil, görür. Beş yanlış kod, kodu değiştirir ve girişleri bir süre kilitler. Sunucu, anahtar açık olduğu sürece yakalama olsun olmasın çalışır ve bunu bir bildirim gösterir.';

  @override
  String desktopBar(String code, int port) {
    return 'Masaüstü · kod $code · bağlantı noktası $port';
  }

  @override
  String get desktopBarWaiting => 'Masaüstü · Wi-Fi bekleniyor';

  @override
  String get minutes15 => '15 dk';

  @override
  String get hour1 => '1 sa';

  @override
  String get allTime => 'Tümü';

  @override
  String get noDataInWindow => 'Bu dönemde istek yok.';

  @override
  String get requestsOverTime => 'Zamana göre istekler';

  @override
  String peakAvg(int peak, String avg) {
    return 'En yüksek: $peak istek/dk · Ort.: $avg istek/dk';
  }

  @override
  String get statusDistribution => 'HTTP durum dağılımı';

  @override
  String get status2xx => '2xx Başarılı';

  @override
  String get status3xx => '3xx Yönlendirme / önbellek';

  @override
  String get status4xx => '4xx İstemci hatası';

  @override
  String get status5xx => '5xx Sunucu hatası';

  @override
  String get statusErrors => 'Bağlantı hataları';

  @override
  String get latencyP50 => 'p50 gecikme';

  @override
  String get latencyP95 => 'p95 gecikme';

  @override
  String get latencyMax => 'En fazla';

  @override
  String get topEndpoints => 'En çok kullanılan uç noktalar';

  @override
  String inListN(int n) {
    return 'Listede: $n';
  }

  @override
  String userAppsN(int n) {
    return 'Kullanıcı ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'Sistem ($n)';
  }

  @override
  String get systemBadge => 'Sistem';

  @override
  String get addedBadge => 'Eklendi';

  @override
  String get chosenBadge => 'Seçildi';

  @override
  String get searchInBody => 'Gövdede ara…';

  @override
  String get noMatches => 'Eşleşme yok';

  @override
  String get prevMatch => 'Önceki eşleşme';

  @override
  String get nextMatch => 'Sonraki eşleşme';

  @override
  String get clearSearch => 'Aramayı temizle';

  @override
  String get wrapLines => 'Uzun satırları kaydır';

  @override
  String get highlightOffLarge =>
      'Biçimlendirilmiş gövde çok büyük: vurgulama olmadan gösteriliyor';

  @override
  String get highlightAll => 'Tümünü vurgula';

  @override
  String endpointsN(int n) {
    return 'Uç noktalar ($n)';
  }

  @override
  String hostsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n host',
      one: '$n host',
    );
    return '$_temp0';
  }

  @override
  String get searchHostsHint => 'Alan adı veya uç nokta ara…';

  @override
  String allHostsN(int n) {
    return 'Tümü ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Şifresi çözülen ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Meta veri ($n)';
  }

  @override
  String get tunnelledBadge => 'Yalnızca meta veri';

  @override
  String get trustYes => 'İçerik görünür';

  @override
  String get trustYesText =>
      'Bu uygulama sizin yüklediğiniz sertifikayı kabul eder. HttpSapsan sertifikası yüklüyse isteklerinin şifresi çözülür. Sertifika sabitlediği hostlarda yalnızca meta veri görünür.';

  @override
  String get trustPart => 'İçerik bazı hostlarda görünür';

  @override
  String trustPartText(String hosts) {
    return 'Bu uygulama yüklediğiniz sertifikayı yalnızca şu hostlar için kabul eder:\n$hosts\n\nDiğerlerinde yalnızca meta veri görünür.';
  }

  @override
  String get trustNoText =>
      'Bu uygulama, Android 7\'den beri çoğu uygulama gibi yalnızca sistem sertifikalarını kabul eder. Hostlarını, boyutları ve süreleri görürsünüz, içeriği görmezsiniz. Kendi uygulamanızsa debug derlemesinde kullanıcı sertifikalarına izin verin.';

  @override
  String get trustMaybe => 'Yalnızca denemek gösterir';

  @override
  String get trustMaybeText =>
      'Bu uygulama sertifikaları kendi yöntemiyle denetler. HttpSapsan şifresini çözmeyi dener; reddeden host yalnızca meta veriyle geçer.';

  @override
  String get hostRejectedNone =>
      'Uygulama sertifikayı reddetti: büyük olasılıkla kendi sertifikasını sabitliyor.';

  @override
  String get hostRejectedLogs =>
      'Uygulama sertifikayı reddetti: Android 17 onu daha sıkı denetliyor. Sertifikayı yeniden yükleyin.';

  @override
  String get hostRejectedMissing =>
      'Sertifika yüklü değil, bu yüzden içeriğin şifresi çözülmüyor.';

  @override
  String get hostRejectedUserOnly =>
      'Uygulama kullanıcı sertifikasına güvenmiyor.';

  @override
  String get hostTunnelText =>
      'Yalnızca meta veri: içeriğin şifresi çözülmüyor.';

  @override
  String get endpointsShort => 'Uç noktalar';

  @override
  String get hideShort => 'Gizle';

  @override
  String reqShort(int n) {
    return '$n istek';
  }

  @override
  String get decoded => 'açıldı';

  @override
  String get truncated => 'kesildi';

  @override
  String get copy => 'Kopyala';

  @override
  String get cannotRenderImage => 'Görsel oluşturulamıyor';

  @override
  String get noMessages => 'Henüz mesaj yok';

  @override
  String get notDecryptedTitle => 'Şifresi çözülmedi';

  @override
  String get protocolTlsTunnel => 'TLS tüneli';

  @override
  String get protocolTlsNotHttp => 'TLS (HTTP değil)';

  @override
  String get noHttpTitleNotHttp => 'HTTP değil';

  @override
  String get noHttpTitleDecrypted => 'Şifresi çözüldü, HTTP değil';

  @override
  String get notDecryptedTunnelNone =>
      'Bu TLS bağlantısı şifre çözme olmadan geçti, bu yüzden başlıkları ve gövdesi görünmüyor, yalnızca meta veri. Sertifika sistem deposunda, bu yüzden uygulama büyük olasılıkla sertifika sabitleme kullanıyor veya host hariç tutma listesinde.';

  @override
  String get notDecryptedTunnelMissing =>
      'Bu TLS bağlantısı şifre çözme olmadan geçti, bu yüzden başlıkları ve gövdesi görünmüyor, yalnızca meta veri. HttpSapsan sertifikası bu telefonda yüklü değil, bu yüzden uygulamalar ona güvenmiyor; host ayrıca hariç tutma listesinde olabilir.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'Bu TLS bağlantısı şifre çözme olmadan geçti, bu yüzden başlıkları ve gövdesi görünmüyor, yalnızca meta veri. Genellikle uygulama kullanıcı sertifikasına güvenmez; ayrıca sertifika sabitleme kullanıyor olabilir veya host hariç tutma listesindedir.';

  @override
  String get notDecryptedTlsNotHttp =>
      'Bağlantının şifresi çözüldü, ancak HTTP taşımıyor (örneğin anlık bildirimler veya MQTT), bu yüzden gösterilecek başlık yok. Hiçbir yönde veri gönderilmediyse uygulama bağlantıyı el sıkışmasından hemen sonra kapattı: bazı uygulamalar sunucunun sertifikasını kendisi denetler ve bağlantıdan çıkar.';

  @override
  String get notDecryptedTcp =>
      'Bu, HTTP değil, düz bir TCP bağlantısı: yalnızca boyutu kaydedilir.';

  @override
  String flowErrorCertMissing(String r) {
    return 'Uygulama HttpSapsan sertifikasını$r reddetti: bu telefonda yüklü değil, bu yüzden hiçbir uygulama ona güvenmiyor. Sertifika ekranından yükleyin. Host artık şifre çözme olmadan geçiyor, yalnızca meta veri.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'Uygulama, sistem deposunda olmasına rağmen HttpSapsan sertifikasını$r reddetti: büyük olasılıkla sertifika sabitleme kullanıyor. Host artık şifre çözme olmadan geçiyor, yalnızca meta veri.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'Uygulama HttpSapsan sertifikasını$r reddetti: Android 17’den beri sistem deposu tek başına yetmiyor. Sertifikayı yeniden yükleyin, HttpSapsan eksik olanı ekler. Şimdilik host şifre çözme olmadan geçiyor, yalnızca meta veri.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'Uygulama, kullanıcı deposundaki HttpSapsan sertifikasına$r güvenmiyor. Android 7\'den bu yana çoğu uygulama, kullanıcı sertifikalarına izin vermedikçe yalnızca sistem sertifikalarına güvenir; bazıları ayrıca sertifika sabitleme kullanır. Host artık şifre çözme olmadan geçiyor, yalnızca meta veri.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'Uygulama, sertifikayı reddetmeden TLS el sıkışması$r sırasında bağlantıyı kapattı. Tarayıcılar bu tür istekleri sık sık iptal eder; uygulama bu hostta bunu yapmaya devam ederse host şifre çözme olmadan geçer.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Sunucuya ulaşılamıyor:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Sunucu tarafı:$rest';
  }

  @override
  String get flowErrorTimeout => 'Bağlantı zaman aşımı';

  @override
  String storeName(String n) {
    return 'Sistem deposundaki ad: $n';
  }

  @override
  String get userStore => 'Kullanıcı deposu';

  @override
  String get systemStore => 'Sistem deposu';

  @override
  String get trustedYes => 'güvenilir';

  @override
  String get trustedNo => 'hayır';

  @override
  String get certIntro =>
      'Sertifika bu telefonda oluşturuldu; anahtarı telefondan hiç çıkmaz. Uygulamaların şifresi yalnızca bu sertifikaya güvendiklerinde HttpSapsan üzerinden çözülür.';

  @override
  String get withRoot => 'Root ile (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Root yöneticiniz bekleniyor…';

  @override
  String get rootGranted =>
      'Root erişimi verildi. Sertifika sistem deposuna (tüm uygulamalar) ve kullanıcı deposuna (Chrome) gider.';

  @override
  String get rootPresent =>
      'Bu telefonda su var, ancak HttpSapsan\'ın henüz root erişimi yok. Düğmeye dokunun ve root yöneticinizde HttpSapsan\'a izin verin.';

  @override
  String get rootDenied =>
      'Root erişimi verilmedi: reddedildi, zamanında yanıt gelmedi veya su bu cihazda çalışmıyor (emülatörlerde olduğu gibi). Root yöneticinizde HttpSapsan\'a izin verin ve tekrar deneyin.';

  @override
  String get rootMissing =>
      'Root bulunamadı. KernelSU ve APatch, izin vermedikleri uygulamalardan su\'yu gizler: önce root yöneticisinde HttpSapsan\'a izin verin. Magisk\'te HttpSapsan\'ı DenyList\'ten çıkarın. Sonra düğmeye dokunun.';

  @override
  String get rootStillMissing =>
      'Hiçbir root yöneticisi yanıt vermedi: HttpSapsan su\'yu göremiyor. KernelSU veya APatch\'te root yöneticisinde HttpSapsan\'a izin verin, Magisk\'te DenyList\'ten çıkarın, sonra tekrar deneyin.';

  @override
  String get checkRootAgain => 'Tekrar denetle';

  @override
  String get rootLost =>
      'Root erişimi artık çalışmıyor: su kaldırıldı veya HttpSapsan\'ı reddediyor.';

  @override
  String get askRoot => 'Root erişimine izin ver';

  @override
  String get askRootAgain => 'Tekrar dene';

  @override
  String get iHaveRoot => 'Root\'um var';

  @override
  String get rootNotGranted => 'Root erişimi verilmedi.';

  @override
  String get rootAccess => 'Root erişimi';

  @override
  String get rootStateGrantedCa =>
      'Verildi: sertifika sistem deposuna yüklenebilir';

  @override
  String get rootStatePresentCa =>
      'Henüz istenmedi: sertifikayı sistem deposuna yüklemek için gerekli';

  @override
  String get rootStateDenied =>
      'Verilmedi: root yöneticinizde HttpSapsan\'a izin verin';

  @override
  String get rootStateMissing =>
      'Bulunamadı. KernelSU, APatch: önce root yöneticisinde HttpSapsan\'a izin verin; Magisk: DenyList\'ten çıkarın';

  @override
  String get systemInstallTitle => 'Sistem deposu';

  @override
  String get reinstall => 'Yeniden yükle';

  @override
  String get saveModuleShort => 'Magisk modülü';

  @override
  String get installNow => 'Şimdi yükle';

  @override
  String get installNowHint =>
      'Hemen etkili olur, zaten çalışan uygulamalar dahil. Sistem kopyası yeniden başlatmaya kadar kalır, kullanıcı kopyası kalıcıdır.';

  @override
  String get installedUntilReboot => 'Yüklendi';

  @override
  String get removeCaQuestion => 'Sertifika kaldırılsın mı?';

  @override
  String get removeCaText =>
      'Sistem ve kullanıcı depolarından kaldırılır. Siz yeniden yükleyene kadar hiçbir uygulamanın HTTPS şifresi çözülmez.';

  @override
  String get removeShort => 'Kaldır';

  @override
  String get removedCa => 'Sertifika kaldırıldı';

  @override
  String moduleSaved(String p) {
    return 'Modül kaydedildi: $p. Magisk, KernelSU veya APatch uygulamasında yükleyip cihazı yeniden başlatın.';
  }

  @override
  String get withoutRoot => 'Root olmadan';

  @override
  String get withoutRootText =>
      'Android 7 ve sonrası, uygulamaların kullanıcı sertifikalarına yalnızca kendileri izin verdiğinde güvenmesine olanak tanır (hata ayıklanabilir derlemeler, buna izin veren uygulamalar, Chrome). Diğer uygulamalarda yalnızca meta veri görünür: hostlar, boyutlar ve süreler, içerik olmadan.';

  @override
  String get userInstallSteps =>
      'Ayarlar\'da: Güvenlik (ve gizlilik) › Diğer güvenlik ayarları › Şifreleme ve kimlik bilgileri › Sertifika yükle › CA sertifikası › Yine de yükle, sonra dosyayı Download/HttpSapsan klasöründen seçin. Yol farklıysa Ayarlar\'da \"CA sertifikası\" diye arayın.';

  @override
  String get stillRefuse => 'Hâlâ reddeden uygulamalar';

  @override
  String get stillRefuseText =>
      'Sertifika sabitleme kullanan uygulamalar sistem CA\'sını bile reddeder. HttpSapsan bunu fark eder, uygulama çalışmaya devam etsin diye hostu şifre çözme olmadan tünelden geçirir ve onu Ayarlar › Şifresi çözülmeyen hostlar listesine ekler.';

  @override
  String get newCert => 'Yeni sertifika oluştur';

  @override
  String get newCertQuestion => 'Yeni sertifika oluşturulsun mu?';

  @override
  String get newCertText =>
      'Geçerli sertifika çalışmayı durdurur. Onu Android ayarlarından kendiniz kaldırın, ardından yenisini yükleyin.';

  @override
  String get newCertRootText =>
      'Geçerli sertifika çalışmayı durdurur ve sertifika depolarından çıkarılır. Ardından yenisini yükleyin.';

  @override
  String get cancel => 'İptal';

  @override
  String get leaveEditTitle => 'Değişiklikler atılsın mı?';

  @override
  String get leaveEditText => 'Burada değiştirdikleriniz kaydedilmedi.';

  @override
  String get leaveEditStay => 'Düzenlemeye devam et';

  @override
  String get leaveEditLeave => 'At';

  @override
  String get makeNew => 'Yeni oluştur';

  @override
  String get newCertDone => 'Yeni sertifika oluşturuldu';

  @override
  String get searchApps => 'Uygulama ara';

  @override
  String get debuggable => 'hata ayıklanabilir';

  @override
  String get language => 'Dil';

  @override
  String get languageSystem => 'Telefondaki gibi';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get themeWarm => 'Koyu, sıcak';

  @override
  String get themeDracula => 'Dracula';

  @override
  String get blur => 'Bulanıklık';

  @override
  String get blurText =>
      'Çubukların altından geçen içerik bulanıklaşır. Kaydırma takılıyorsa kapatın';

  @override
  String get floating => 'Kayan pencere';

  @override
  String get holdNotify => 'Bildirimlerde karar ver';

  @override
  String get holdNotifyText =>
      'Bekletilen istek, kayan pencere yerine herhangi bir uygulamanın üzerinde Geçir, Reddet ve Düzenle düğmeleriyle açılır.';

  @override
  String get holdNotifyBlocked =>
      'Bildirimler şu anda açılamıyor: HttpSapsan için kapalı veya Rahatsız Etmeyin açık.';

  @override
  String get holdNotifyBlockedFloating =>
      'O zamana kadar kayan pencere kullanılır.';

  @override
  String get floatingText =>
      'Yakalama sırasında çıkarsanız HttpSapsan, canlı istek listesiyle küçük bir pencerede kalır.';

  @override
  String get shrink => 'Kayan pencereye küçült';

  @override
  String get deleted => 'Silindi';

  @override
  String get decryptHttps => 'HTTPS şifresini çöz';

  @override
  String get decryptHttpsText =>
      'Kapalı: her TLS bağlantısı yalnızca listelenir, açılmaz';

  @override
  String get autoBypass => 'Sertifikayı reddeden hostları hariç tut';

  @override
  String get autoBypassText =>
      'Uygulama çalışmaya devam eder; host yalnızca meta veri gösterir';

  @override
  String get blockQuic => 'QUIC\'i engelle (HTTP/3)';

  @override
  String get blockQuicText =>
      'Uygulamalar, şifresi çözülebilen TCP üzerinden HTTP/2\'ye geri döner';

  @override
  String get privateDnsNote =>
      'Özel DNS açık: bazı sunucular şifreli kalabilir';

  @override
  String get timeSend => 'Gönderme';

  @override
  String get timeWait => 'Sunucu bekleniyor';

  @override
  String get timeReceive => 'Alma';

  @override
  String get connReused => 'Bağlantı zaten açıktı';

  @override
  String get keepHistory => 'İstekleri sakla';

  @override
  String get keepHistoryText => 'En fazla 7 gün, yalnızca bu telefonda';

  @override
  String get insecure => 'Her sunucu sertifikasını kabul et';

  @override
  String get insecureText =>
      'Kendinden imzalı sertifikalı sunucular için. Gerçek bir MITM\'i gizler.';

  @override
  String bodyLimit(int mb) {
    return 'İstek başına saklanan gövde: $mb MB';
  }

  @override
  String get undecryptedHosts => 'Şifresi çözülmeyen hostlar';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'Listede: $n · Otomatik: $auto';
  }

  @override
  String get advancedSettings => 'Gelişmiş';

  @override
  String get insecureOn => 'Her sunucu sertifikası kabul ediliyor';

  @override
  String get neverDecrypt => 'Bu hostların şifresini asla çözme';

  @override
  String get bypassHelper => 'Her satıra bir tane, * her şeyle eşleşir';

  @override
  String autoBypassed(int n) {
    return 'Otomatik hariç tutulan hostlar ($n)';
  }

  @override
  String get autoBypassedText =>
      'Uygulamalar bu hostlar için sertifikayı reddetti. Liste, sertifika yüklenene veya değiştirilene kadar kalır; hemen tekrar denemek için sıfırlayın.';

  @override
  String get resetAll => 'Tümünü sıfırla';

  @override
  String get done => 'Bitti';

  @override
  String get unitB => 'B';

  @override
  String get unitKB => 'KB';

  @override
  String get unitMB => 'MB';

  @override
  String get unitMs => 'msn';

  @override
  String get unitS => 'sn';

  @override
  String get saveAsFile => 'Dosya olarak kaydet';

  @override
  String get bodyParts => 'Parçalar';

  @override
  String binaryBody(String size) {
    return 'İkili gövde, $size';
  }

  @override
  String get binaryBodySent =>
      'Olduğu gibi, bayt bayt gönderilir. Metin gövdesi yazmak için temizleyin.';

  @override
  String savedTruncated(String p, String size) {
    return 'Kaydedildi: $p. Gövde boyut sınırında kesildi: yalnızca ilk $size kaydedildi.';
  }

  @override
  String get savePart => 'Kaydet';

  @override
  String get bodyModeRaw => 'Ham';

  @override
  String get bodyModeMultipart => 'Form (multipart)';

  @override
  String get pickFile => 'Dosya seç';

  @override
  String get replaceFile => 'Dosyayı değiştir';

  @override
  String get removeFile => 'Dosyayı kaldır';

  @override
  String fileTooLarge(String size) {
    return 'Dosya $size boyutundan büyük: gövde olarak kullanılamaz.';
  }

  @override
  String get fileReadFailed => 'Dosya okunamadı.';

  @override
  String get formTextField => 'Metin alanı';

  @override
  String get formFileField => 'Dosya alanı';

  @override
  String get formNoFile => 'Dosya seçilmedi';

  @override
  String get formUnnamedFile => 'Adsız dosya';

  @override
  String get formEmpty =>
      'Henüz alan yok. Bir metin ya da dosya alanı ekleyin.';

  @override
  String get formRemoveField => 'Alanı kaldır';

  @override
  String get interceptTitle => 'İstekleri bekletme';

  @override
  String get interceptRulesMenu => 'Bekletme kuralları';

  @override
  String get interceptToggle => 'İstekleri bekletme';

  @override
  String get interceptOffText =>
      'Kurallara uyan istekleri, burada ya da bilgisayardaki tarayıcıda karar verene kadar beklet';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Açık: $n kural istekleri bekletiyor',
      one: 'Açık: $n kural istekleri bekletiyor',
      zero: 'Açık, ama hiçbir kural bir şey bekletmiyor',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      '“Başlat”tan sonraki ilk istekten itibaren bekletir. “Durdur” onu kapatır.';

  @override
  String get interceptShieldTooltip => 'İstekleri bekletme açık';

  @override
  String get interceptNoDecider =>
      'Bekletme açık, ama kayan pencere ve masaüstü modu kapalı. HttpSapsan\'dan çıktığınızda karar verecek kimse olmaz, bu yüzden istekler bekletilmeden geçer.';

  @override
  String get interceptOpenDesktop => 'Masaüstü modu';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n istek bekletiliyor',
      one: '$n istek bekletiliyor',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Karar vermek için bir isteğe dokunun ya da hepsini değiştirmeden geçirin.';

  @override
  String get interceptReleaseAll => 'Hepsini geçir';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n istek geçirildi',
      one: '$n istek geçirildi',
      zero: 'Bekletilen bir şey yoktu',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'Bekletilen istekler Trafik bölümünün en üstünde görünür. Onları burada, kayan pencerede ya da bilgisayardaki web sayfasında (masaüstü modu) geçirin, düzenleyin veya reddedin. İstekler yalnızca bunlardan biri açıkken bekletilir.';

  @override
  String get interceptQuicNote =>
      'Bekletme açıkken QUIC (HTTP/3) engellenir; uygulamalar bekletilebilen HTTP/2 veya HTTP/1.1\'e geçer.';

  @override
  String get interceptRules => 'Kurallar';

  @override
  String get interceptNoRules =>
      'Henüz kural yok. Bekleten bir kural olmadan hiçbir şey bekletilmez.';

  @override
  String get interceptAddRule => 'Kural ekle';

  @override
  String get interceptTimer => 'Karar süresi';

  @override
  String interceptSeconds(int n) {
    return '$n sn';
  }

  @override
  String get interceptTimerText =>
      'Uygulamalar genelde bir yanıt için 10 ila 30 saniye bekler.';

  @override
  String get interceptAutoAction => 'Süre dolunca';

  @override
  String get interceptAutoForward => 'Değiştirmeden geçir';

  @override
  String get interceptAutoSynthetic => '502 Bad Gateway ile reddet';

  @override
  String get interceptAutoSyntheticText =>
      'Uygulama HttpSapsan\'dan bir hata alır, sunucuya hiçbir şey gitmez';

  @override
  String get interceptAutoAbort => 'Bağlantıyı kes';

  @override
  String get interceptAutoAbortText =>
      'Uygulama kopan bir bağlantı görür ve isteği yeniden gönderebilir';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'Aynı anda en fazla $held istek bekletilir, uygulama ve sunucu başına $perAppHost, gövdesi en çok $mb MB olanlar. Gerisi beklemeden geçer.';
  }

  @override
  String get interceptNewRule => 'Yeni kural';

  @override
  String get interceptEditRule => 'Kural';

  @override
  String get interceptActionHold => 'Beklet';

  @override
  String get interceptActionSkip => 'Bekletme';

  @override
  String get interceptActionHoldText => 'Uyan istekler kararınızı bekler.';

  @override
  String get interceptActionSkipText =>
      'Uyan istekler, diğer kurallar ne derse desin hiç bekletilmez.';

  @override
  String get interceptApp => 'Uygulama';

  @override
  String get interceptAnyApp => 'Herhangi bir uygulama';

  @override
  String get interceptAppPackageHint => 'Paket, örn. com.example.app';

  @override
  String get interceptAddPackage => 'Paket ekle';

  @override
  String get interceptHost => 'Sunucu';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Birden fazlası virgülle ayrılır. Boş: herhangi bir sunucu. *.example.com alt alan adlarını kapsar, example.com\'un kendisini kapsamaz.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'Sunucu değil: $hosts. api.example.com gibi bir ad girin, https:// ve yol olmadan; bağlantı noktası iki nokta üst üsteden sonra.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'Sunucu değil: $hosts. api.example.com gibi bir ad girin, https:// ve yol olmadan.';
  }

  @override
  String get interceptAnyHost => 'herhangi bir sunucu';

  @override
  String get interceptPath => 'Yol';

  @override
  String get interceptPathPrefix => 'Şununla başlar';

  @override
  String get interceptPathGlob => '* ile maske';

  @override
  String get interceptPathHelp =>
      'Boş: herhangi bir yol. Başlangıç, sorgu dizesiyle birlikte karşılaştırılır.';

  @override
  String get interceptPathPrefixStar =>
      '\"Şununla başlar\" metni * dahil olduğu gibi karşılaştırır. Maske için \"* ile maske\" seçin.';

  @override
  String get interceptMethods => 'Yöntemler';

  @override
  String get interceptAnyMethod => 'Hiçbiri seçilmedi: herhangi bir yöntem.';

  @override
  String get interceptHttpsOnly => 'Yalnızca HTTPS';

  @override
  String get interceptHttpsOnlyText =>
      'Bu kural düz HTTP isteklerini bekletmez';

  @override
  String get interceptSave => 'Kaydet';

  @override
  String get interceptDeleteRule => 'Kuralı sil';

  @override
  String get interceptRuleDeleted => 'Kural silindi';

  @override
  String heldSection(int n) {
    return 'Bekletilen ($n)';
  }

  @override
  String get heldBadge => 'Bekletiliyor';

  @override
  String get heldForward => 'Geçir';

  @override
  String get heldDrop => 'Reddet';

  @override
  String get heldDropHint =>
      'Reddet: uygulama 502 Bad Gateway alır, sunucuya hiçbir şey gitmez';

  @override
  String get heldEdit => 'Düzenle';

  @override
  String get heldEditForward => 'Düzenle ve geçir';

  @override
  String get heldForwardUnchanged => 'Değiştirmeden geçir';

  @override
  String heldExtend(int n) {
    return '+$n sn';
  }

  @override
  String get heldExtendHint =>
      'Uygulama daha erken beklemeyi bırakabilir: OkHttp genelde 10 sn bekler';

  @override
  String get heldSkipHost => 'Bu sunucuyu bekletme';

  @override
  String get heldSkipPath => 'Bu yolu bekletme';

  @override
  String get heldCopyToComposer => 'Kopyayı düzenleyicide aç';

  @override
  String get heldMore => 'Diğer işlemler';

  @override
  String heldAutoForwardIn(int n) {
    return '$n sn sonra kendiliğinden geçer';
  }

  @override
  String heldAutoDropIn(int n) {
    return '$n sn sonra kendiliğinden reddedilir';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'Bağlantı $n sn sonra kesilir';
  }

  @override
  String get heldSendAnyway => 'Yine de gönder';

  @override
  String get heldSendCopy => 'Kopya gönder';

  @override
  String get heldGoneText =>
      'Uygulama beklemeyi bıraktı, bu yüzden istek sunucuya ulaşmadı. HttpSapsan isteği kendisi gönderebilir; yanıt listede görünür.';

  @override
  String get heldTruncatedTitle => 'Gövde kesildi';

  @override
  String get heldTruncatedText =>
      'Gövdenin yalnızca başı saklandı (Ayarlar\'daki gövde sınırı) ve isteğin tamamı uygulamayla birlikte gitti. Sunucu kesilmiş gövdeyi alacak.';

  @override
  String get heldSendTruncated => 'Kesik haliyle gönder';

  @override
  String get heldOutcomeForwarded => 'Değiştirmeden geçirildi';

  @override
  String get heldOutcomeModified => 'Düzenlenip geçirildi';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Reddedildi: uygulama $status aldı';
  }

  @override
  String get heldOutcomeAborted => 'Bağlantı kesildi';

  @override
  String get heldOutcomeAutoForwarded => 'Süre doldu: değiştirmeden geçirildi';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'Süre doldu: reddedildi, uygulama $status aldı';
  }

  @override
  String get heldOutcomeAutoAborted => 'Süre doldu: bağlantı kesildi';

  @override
  String get heldOutcomeGone => 'Uygulama artık beklemiyor';

  @override
  String get heldOutcomeReleased => 'Karar verilmeden geçirildi';

  @override
  String get heldDecidedWeb => 'Web sayfasında karar verildi';

  @override
  String get heldDecidedPhone => 'Telefonda karar verildi';

  @override
  String heldInvalid(String error) {
    return 'Kabul edilmedi: $error';
  }

  @override
  String get heldErrUrlSpaces => 'adreste boşluk veya denetim karakteri var';

  @override
  String get heldErrOnlyPath =>
      'yalnızca yol ve parametreler değiştirilebilir: şema, sunucu ve port aynı kalır';

  @override
  String heldErrHeaderValue(String name) {
    return '$name başlığının değerinde satır sonu veya izin verilmeyen bir karakter var';
  }

  @override
  String get heldNotHeld => 'Bu istek artık bekletilmiyor';

  @override
  String notJson(int line) {
    return 'Bu JSON değil: $line. satıra bakın.';
  }

  @override
  String get rowNoName => 'Adı olmadan gönderilmez ve kaydedilmez.';

  @override
  String get urlWrong => 'İsteğin adresi yanlış. Kontrol edin.';

  @override
  String requestNotSent(String error) {
    return 'İstek gönderilmedi: $error';
  }

  @override
  String get bodyNotSaved => 'Dosya kaydedilemedi.';

  @override
  String interceptReleaseFailed(String error) {
    return 'İstekler geçirilemedi: $error';
  }

  @override
  String get heldEditsKept =>
      'Değişiklikleriniz onunla gitmedi. Hâlâ burada: kopya olarak gönderebilirsiniz.';

  @override
  String get collVarNameFixed =>
      'İstekler bu adı kullanıyor. Koleksiyonun değişkenlerinde değiştirilebilir.';

  @override
  String heldRuleAdded(String what) {
    return 'Kural eklendi: $what artık bekletilmiyor';
  }

  @override
  String get icClientGone =>
      'İstek bekletilirken uygulama beklemeyi bıraktı; istek gönderilmedi';

  @override
  String get icRepeatAborted =>
      'HttpSapsan tarafından kesildi: aynı istek az önce kesilmişti';

  @override
  String get icStoppedBefore =>
      'Yakalama, istek bekletilemeden durdu; istek gönderilmedi';

  @override
  String get icAborted =>
      'HttpSapsan bekletmesi tarafından kesildi: istek gönderilmedi';

  @override
  String get icStoppedHeld =>
      'İstek bekletilirken yakalama durdu; istek gönderilmedi';

  @override
  String get mocksMenu => 'Mock ve yeniden yazma';

  @override
  String get mocksTitle => 'Mock ve yeniden yazma';

  @override
  String get mocksToggle => 'Mock açık';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n kural açık',
      one: '$n kural açık',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'Açık, ama hiçbir kural açık değil';

  @override
  String get mocksOffText => 'Kapalı: hiçbir kural bir şey değiştirmiyor';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mock açık: $n kural',
      one: 'Mock açık: $n kural',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Sunucunun yerine yanıt verin ya da istekleri ve yanıtları bekletmeden kendiliğinden değiştirin';

  @override
  String get mocksStayOnNote =>
      'Kurallar kendiliğinden çalışır ve bekletmenin aksine yakalamalar arasında açık kalır. İşiniz bitince buradan kapatın.';

  @override
  String get mocksOrderNote =>
      'Kurallar liste sırasıyla uygulanır: her türden eşleşen ilk açık kural. Sırayı değiştirmek için sürükleyin.';

  @override
  String get mocksBypassNote =>
      'Kurallar HttpSapsan\'ın kendi trafiğine ve şifresi çözülmeden geçen ana makinelere (atlama) dokunmaz.';

  @override
  String get mocksRules => 'Kurallar';

  @override
  String get mocksNoRules => 'Henüz kural yok.';

  @override
  String get mockAddRule => 'Kural ekle';

  @override
  String get mockExport => 'Kuralları dışa aktar';

  @override
  String get mockImport => 'Kuralları içe aktar';

  @override
  String get mockResetHits => 'Sayaçları sıfırla';

  @override
  String get mockImportTitle => 'Kuralları içe aktar';

  @override
  String mockImportText(String name) {
    return '$name içindeki kurallar mevcutların sonuna eklensin mi, yoksa tüm kuralların yerine mi geçsin?';
  }

  @override
  String get mockImportAppend => 'Ekle';

  @override
  String get mockImportReplace => 'Tümünü değiştir';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n kural içe aktarıldı',
      one: '$n kural içe aktarıldı',
      zero: 'Hiç kural içe aktarılmadı',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n kural bu telefonda olmayan dosyalarla yanıt veriyor. Kapatıldılar: her birini açın ve dosyasını yeniden seçin.',
      one:
          '$n kural bu telefonda olmayan bir dosyayla yanıt veriyor. Kapatıldı: açın ve dosyayı yeniden seçin.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson => 'Kural dosyası değil (JSON bekleniyor).';

  @override
  String get mockGotIt => 'Tamam';

  @override
  String get mockActionMock => 'Yanıtı taklit et';

  @override
  String get mockActionMockText =>
      'HttpSapsan kendisi yanıt verir; sunucu çağrılmaz.';

  @override
  String get mockActionRewriteResponse => 'Yanıtı yeniden yaz';

  @override
  String get mockActionRewriteResponseText =>
      'İstek sunucuya gider; durum, başlıklar veya gövde dönüşte değişir.';

  @override
  String get mockActionRewriteRequest => 'İsteği yeniden yaz';

  @override
  String get mockActionRewriteRequestText =>
      'Yöntem, yol, parametreler, başlıklar veya gövde gönderilmeden önce değişir.';

  @override
  String get mockNewRule => 'Yeni kural';

  @override
  String get mockEditRule => 'Kuralı düzenle';

  @override
  String get mockDeleteRule => 'Kuralı sil';

  @override
  String get mockRuleDeleted => 'Kural silindi';

  @override
  String get mockDeleteTitle => 'Kural silinsin mi?';

  @override
  String mockDeleteFileText(String name) {
    return 'Gövde dosyası $name de onunla birlikte silinir. Bu geri alınamaz.';
  }

  @override
  String mockRuleGone(int id) {
    return '#$id numaralı kural artık yok';
  }

  @override
  String get mockName => 'Ad';

  @override
  String get mockNameHint => 'İsteğe bağlı, liste için';

  @override
  String get mockMatchHeading => 'Hangi istekler';

  @override
  String get mockQueryMatch => 'Sorgu parametresi';

  @override
  String get mockQueryMatchHelp =>
      'İsteğe bağlı. Boş değer: herhangi bir değer. * herhangi bir metinle eşleşir.';

  @override
  String get mockQueryNameNeeded => 'Parametrenin adını girin.';

  @override
  String get mockMatchesAll =>
      'Uygulama, ana makine veya yol yok: kural şifresi çözülen her isteğe uygulanır.';

  @override
  String get mockResponseHeading => 'Yanıt';

  @override
  String get mockRequestHeading => 'İstek';

  @override
  String get mockStatus => 'Durum';

  @override
  String get mockStatusKeep => 'Sunucudan geldiği gibi';

  @override
  String get mockStatusHelpMock => '200 ile 599 arası. Boş: 200.';

  @override
  String get mockStatusHelpRewrite =>
      '200 ile 599 arası. Boş: sunucunun durumu kalır.';

  @override
  String get mockStatusRange => '200 ile 599 arası bir durum.';

  @override
  String get mockMethod => 'Yöntem';

  @override
  String get mockKeep => 'Değişmeden';

  @override
  String get mockMethodInvalid => 'Geçerli bir yöntem değil.';

  @override
  String get mockNewPath => 'Yol';

  @override
  String get mockNewPathHelp =>
      '/ ile başlayan yeni yol, sorgusuz. Boş: değişmez.';

  @override
  String get mockNewPathInvalid =>
      '/ ile başlayın; ?, #, boşluk, tırnak, süslü parantez, < > [ ] | \\ ^ ` veya Latin dışı karakter olmasın (% ile kodlayın).';

  @override
  String get mockQueryOps => 'Sorgu parametreleri';

  @override
  String get mockHeaders => 'Başlıklar';

  @override
  String get mockHeaderOps => 'Başlık değişiklikleri';

  @override
  String get mockHeadersHelp =>
      'Content-Length gövdeden belirlenir. Content-Type yoksa tür metinden veya dosyadan algılanır.';

  @override
  String get mockHttpsOnlyText => 'Düz HTTP istekleri bu kurala uymaz';

  @override
  String get mockResponseBodyHint => 'Yanıt gövdesi';

  @override
  String get mockAddHeader => 'Başlık ekle';

  @override
  String get mockAddParam => 'Parametre ekle';

  @override
  String get mockRemoveRow => 'Kaldır';

  @override
  String get mockOpSet => 'Ayarla';

  @override
  String get mockOpAdd => 'Ekle';

  @override
  String get mockOpRemove => 'Kaldır';

  @override
  String mockHeaderInvalid(String name) {
    return 'Başlık adı değil: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return '$name HttpSapsan tarafından ayarlanır, değiştirilemez.';
  }

  @override
  String get mockValueBreak => 'Değer satır sonu içeremez.';

  @override
  String get mockQueryInvalid => 'Parametrede kontrol karakteri olamaz.';

  @override
  String get mockBodyNone => 'Boş';

  @override
  String get mockBodyInline => 'Metin';

  @override
  String get mockBodyFile => 'Dosya';

  @override
  String get mockBodyFindReplace => 'Bul ve değiştir';

  @override
  String get mockBodyNoneHelp => 'Yanıtın gövdesi yok.';

  @override
  String get mockBodyKeepHelp => 'Gövde olduğu gibi gider.';

  @override
  String mockInlineHelp(String size) {
    return '$size / 1 MB. Daha büyük gövde için Dosya\'yı seçin.';
  }

  @override
  String get mockInlineTooLarge =>
      '1 MB\'tan büyük: bu kadar büyük gövde için Dosya\'yı seçin.';

  @override
  String mockBodyBinary(String size) {
    return 'İkili gövde, $size';
  }

  @override
  String get mockClear => 'Temizle';

  @override
  String get mockFileNone => 'Dosya seçilmedi';

  @override
  String get mockPickFile => 'Dosya seç';

  @override
  String get mockReplaceFile => 'Başkasını seç';

  @override
  String get mockFileHelp =>
      '100 MB\'a kadar. Dosya HttpSapsan\'a kopyalanır, böylece orijinal silinse de kural çalışmaya devam eder. Bellekten değil, diskten gönderilir.';

  @override
  String get mockFileTooLarge => 'Dosya 100 MB\'tan büyük.';

  @override
  String get mockFilesFull =>
      'Gövde dosyaları zaten 1 GB yer kaplıyor. Önce dosyalı kuralları silin.';

  @override
  String mockFileFailed(String error) {
    return 'Dosya kopyalanamadı: $error';
  }

  @override
  String get mockFind => 'Bul';

  @override
  String get mockReplaceWith => 'Şununla değiştir';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Büyük/küçük harf fark etmez';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 bulunan grupları ekler.';

  @override
  String get mockAddPair => 'Çift ekle';

  @override
  String get mockFindEmpty => 'Aranacak metni girin.';

  @override
  String mockTooManyPairs(int n) {
    return 'En fazla $n çift.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Çiftler sırayla açılmış gövdeye (gzip, br ve diğerleri) 16 MB\'a kadar uygulanır; sonuç sıkıştırılmadan gider. Hiçbir şey bulunmazsa gövde olduğu gibi gider.';

  @override
  String get mockDelay => 'Gecikme';

  @override
  String get mockNoDelay => 'Yok';

  @override
  String get mockDelayHelp =>
      'Yanıtı 60 sn\'ye kadar geciktirir: yavaş bir ağ.';

  @override
  String get mockWarnSwitchOff =>
      'Mock kapalı: kural kaydedilir ama açılana kadar hiçbir şey yapmaz.';

  @override
  String get mockWarnOwnApp =>
      'HttpSapsan\'ın kendi trafiği asla değiştirilmez: bu kural hiç uygulanmaz.';

  @override
  String get mockWarnNotCaptured =>
      'Kuralın uygulamalarından hiçbiri yakalanmıyor: biri yakalandığında uygulanır.';

  @override
  String mockWarnBypass(String hosts) {
    return 'Bazı uygulamalarda veya tümünde bu hostlar şifre çözmeden geçer (hariç tutma), bu yüzden kural orada uygulanmaz: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n kez uygulandı',
      one: 'Bir kez uygulandı',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Henüz uygulanmadı';

  @override
  String mockShadowed(String name) {
    return 'Etkisiz: aynı isteklerde önce “$name” uygulanıyor';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Etkisiz: bu istekleri “$name” mock kuralı yanıtlıyor';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n başlık',
      one: '$n başlık',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n parametre',
      one: '$n parametre',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Dosyanın türünü kullan: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n değiştirme',
      one: '$n değiştirme',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'gövdesiz';

  @override
  String mockBodyInlineSize(String size) {
    return 'gövde $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'dosya $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'gecikme $time';
  }

  @override
  String get mockTag => 'Mock';

  @override
  String get rewrittenTag => 'Yeniden yazıldı';

  @override
  String get mockFromResponse => 'Bu yanıttan mock oluştur';

  @override
  String get mockFromRequest => 'Mock oluştur';

  @override
  String get mockTraceTitle => 'Mock kuralları';

  @override
  String mockTraceAnswered(String rule) {
    return '$rule kuralı yanıt verdi';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Yanıtı $rule kuralı yeniden yazdı';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'İsteği $rule kuralı yeniden yazdı';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'Sunucu $status ile yanıt verdi';
  }

  @override
  String get mockTraceBodyChanged => 'Gövde değiştirildi.';

  @override
  String mockTraceDelay(String time) {
    return '$time geciktirildi';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return '$rule kuralı eşleşti ama atlandı: $reason';
  }

  @override
  String get mockTraceOriginalRequest => 'Uygulamanın gönderdiği haliyle istek';

  @override
  String get mockTraceOriginalHeaders =>
      'Sunucunun gönderdiği haliyle başlıklar';

  @override
  String get mockSkipTooLarge => 'gövde 16 MB\'tan büyük';

  @override
  String get mockSkipSlow => 'gövde çok yavaş geldi';

  @override
  String get mockSkipStreaming => 'bir akış (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'gövde açılamıyor';

  @override
  String get mockSkipFileMissing => 'gövde dosyası yok';

  @override
  String get mockSkipClientBody => 'istek gövdesi okunamadı';

  @override
  String get mockErrFileMissing => 'Gövde dosyası yok; yeniden seçin.';

  @override
  String get mockErrNoFlow => 'İstek artık listede değil.';

  @override
  String get mockErrNoResponse => 'İsteğin kopyalanacak yanıtı yok.';

  @override
  String get mockErrNotEnded => 'Yanıt henüz bitmedi.';

  @override
  String get mockErrTruncated =>
      'Yanıt gövdesi yakalama sınırında kesildi, bu yüzden bütün olarak kopyalanamaz.';

  @override
  String get mockErrUndecodable => 'Yanıt gövdesi açılamıyor.';

  @override
  String mockErrRegex(String detail) {
    return 'Geçersiz düzenli ifade: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'En fazla $n kural.';
  }

  @override
  String get mockSkipBadUrl => 'yeni URL oluşturulamadı';

  @override
  String get mockErrReplaceLong =>
      'Bir arama veya değiştirme metni 64 KB\'tan uzun.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Tüm kuralların metin gövdeleri birlikte $max MB\'tan fazla yer kaplıyor. Büyük olanları dosya olarak kaydedin.';
  }

  @override
  String get welcomeTitle => 'HttpSapsan’a hoş geldiniz!';

  @override
  String get welcomeAll => 'Nereye bağlanıyorlar';

  @override
  String get welcomeAllText =>
      'Bir uygulama seçin; hangi sunucularla, ne zaman konuştuğunu ve ne kadar veri aktardığını görün.';

  @override
  String get welcomeContentText =>
      'Bu genellikle şifrelidir. İçeriği okumak için bir sertifika gerekir; nasıl yükleneceğini göstereceğiz.';

  @override
  String get welcomeMetaText =>
      'Bazı uygulamalar böyle bir sertifikaya güvenmez. İçerikleri açılmaz, ama bağlantılarını yine de görürsünüz.';

  @override
  String get welcomeRootText => 'Root ile bunların sayısı çok azalır.';

  @override
  String get welcomeVpn => 'Verileriniz sizde kalır';

  @override
  String get welcomeVpnText =>
      'Trafiği görmek için HttpSapsan doğrudan bu telefonda bir VPN açar. Buradan yalnızca seçtiğiniz uygulamalar geçer ve yalnızca Başlat’a bastıktan sonra. HttpSapsan bu trafiği okur, kaydeder ve uygulamaların sunucularına iletir. Yakalananlar HttpSapsan geliştiricisine gönderilmez. Kayıt telefonda kalır ve yalnızca masaüstü modunu kendiniz açarsanız bir bilgisayara ulaşır.';

  @override
  String get agree => 'Kabul ediyorum';

  @override
  String get caSave => 'Sertifikayı kaydedin';

  @override
  String get caInstall => 'Ayarlar’da yükleyin';

  @override
  String get caPick =>
      'Sonunda Download/HttpSapsan içindeki kayıtlı dosyayı seçin. Geri döndüğünüzde bu ekran kendiliğinden güncellenir.';

  @override
  String caOtherPath(String label) {
    return 'Bulamadınız mı? Ayarlar’da “$label” araması yapın.';
  }

  @override
  String get caNeedsLock =>
      'Bu telefonda ekran kilidi yok. Android önce bir tane ayarlamanızı isteyebilir.';

  @override
  String get caUserDone =>
      'Tarayıcılar, debug derlemeleriniz ve bu sertifikayı kabul eden diğer uygulamaların şifresi çözülür. Geri kalanı “yalnızca meta veri” olarak görünür.';

  @override
  String get caInstallTitle => 'Sertifikayı yükleme';

  @override
  String get oldCaTitle => 'Eski sertifikayı kaldırın';

  @override
  String oldCaText(String name) {
    return '“$name” artık çalışmıyor ama kullanıcı sertifikaları arasında duruyor. Onları açıp bunu kaldırın.';
  }

  @override
  String get openCerts => 'Sertifikaları aç';

  @override
  String get ownApp => 'Kendi uygulamanız';

  @override
  String get ownAppText =>
      'Debug derlemesinde kullanıcı sertifikalarına izin verin; istekleri root olmadan çözülür. Release derlemesi değişmez.';

  @override
  String get ownAppHave =>
      'Uygulamada bu dosya zaten varsa yalnızca debug-overrides bloğunu ekleyin.';

  @override
  String get ownAppPins =>
      'Uygulama sertifikaları kodda sabitliyorsa (OkHttp CertificatePinner), bunu debug derlemesinde kapatın.';

  @override
  String get ownAppFlutter =>
      'Flutter: Dart bu dosyayı okumaz. Kaydedilen sertifikayı debug derlemesine ekleyin ve SecurityContext.defaultContext.setTrustedCertificatesBytes’a verin.';

  @override
  String get trustHow => 'Nasıl izin verilir';

  @override
  String get firefoxSteps =>
      'Firefox\'ta Ayarlar, Firefox Hakkında bölümünü açın, logoya beş kez dokunun, ardından gizli ayarlarda “Use third party CA certificates” seçeneğini açın.';

  @override
  String get newRequest => 'Yeni istek';

  @override
  String get urlNeeded => 'İsteğin adresini girin.';

  @override
  String get importCurl => 'cURL içe aktar';

  @override
  String get curlImported => 'İstek cURL ile dolduruldu.';

  @override
  String curlIgnored(String options) {
    return 'Dikkate alınmadı: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Telefonda yeniden seçin: $files.';
  }

  @override
  String get curlReplaces => 'Şu an doldurulmuş olanların yerine geçecek.';

  @override
  String get curlNotCurl => 'Bu bir curl komutu değil.';

  @override
  String get curlNoUrl => 'Komutta adres yok.';

  @override
  String get curlUnclosedQuote =>
      'Komutta kapatılmamış bir tırnak var: yalnızca bir kısmı kopyalanmış olabilir.';

  @override
  String get curlFill => 'Doldur';

  @override
  String get collections => 'Koleksiyonlar';

  @override
  String get collEmptyTitle => 'Henüz koleksiyon yok';

  @override
  String get collEmptyText =>
      'Yeniden göndermek istediğiniz istekleri burada saklayın veya bir Postman koleksiyonunu içe aktarın.';

  @override
  String get collNew => 'Yeni koleksiyon';

  @override
  String get collName => 'Koleksiyon adı';

  @override
  String get collImport => 'İçe aktar';

  @override
  String get collExport => 'Postman için dışa aktar';

  @override
  String get collRename => 'Yeniden adlandır';

  @override
  String get collCreate => 'Oluştur';

  @override
  String collDeleteTitle(String name) {
    return '“$name” silinsin mi?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Koleksiyon, içindeki $n istekle birlikte telefondan silinir. Bu geri alınamaz.',
      one:
          'Koleksiyon, içindeki $n istekle birlikte telefondan silinir. Bu geri alınamaz.',
      zero: 'Boş koleksiyon telefondan silinir. Bu geri alınamaz.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Klasör, içindeki $n istekle birlikte koleksiyondan silinir. Bu geri alınamaz.',
      one:
          'Klasör, içindeki $n istekle birlikte koleksiyondan silinir. Bu geri alınamaz.',
      zero: 'Boş klasör koleksiyondan silinir. Bu geri alınamaz.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'İstek koleksiyondan silinir. Bu geri alınamaz.';

  @override
  String collImported(String name, String requests) {
    return '“$name” içe aktarıldı: $requests';
  }

  @override
  String get collNoRequests =>
      'Henüz istek yok. Trafikte bir isteğe uzun basın ve “Koleksiyona kaydet” seçeneğini seçin.';

  @override
  String get collSaveTo => 'Koleksiyona kaydet';

  @override
  String collSavedTo(String name) {
    return '“$name” koleksiyonuna kaydedildi';
  }

  @override
  String collSavedNoBody(String name) {
    return '“$name” koleksiyonuna gövdesiz kaydedildi: gövde tam kaydedilmemişti';
  }

  @override
  String collAlreadyIn(String name) {
    return 'Bu istek “$name” koleksiyonunda zaten var';
  }

  @override
  String collAllIn(String name) {
    return 'Bu isteklerin hepsi “$name” koleksiyonunda zaten var';
  }

  @override
  String collNoBodyN(int n) {
    return 'gövdesi eksik: $n';
  }

  @override
  String get collFlowGone => 'İstek artık yakalananlar arasında değil.';

  @override
  String get collFiles =>
      'Dosyalar Postman koleksiyonunda saklanmaz: göndermeden önce yeniden seçin.';

  @override
  String get collSaved => 'Kaydedildi';

  @override
  String get collVars => 'Değişkenler';

  @override
  String collVarsPick(String name) {
    return 'İşaretlenenler “$name” koleksiyonunun değişkenleri olur. Değerler isteklerden alındı bile.';
  }

  @override
  String get collVarsOffer => 'Önerilenler';

  @override
  String get collVarsMore => 'Eklenebilir';

  @override
  String collVarsSave(int n) {
    return 'Kaydet, değişken: $n';
  }

  @override
  String get collVarsNone => 'Değişkensiz';

  @override
  String collVarInUrl(String name) {
    return 'URL’de $name';
  }

  @override
  String get collVarUpdate => 'güncellenecek';

  @override
  String get collVarOld =>
      'Koleksiyonda başka bir değer var, bununla değiştirilecek.';

  @override
  String get collVarBefore => 'Önce ve sonra';

  @override
  String get collVarSkip => 'Değişken yapma';

  @override
  String get collVarTaken => 'Bu ad zaten var';

  @override
  String get collVarBadName => 'Adda süslü ayraç olamaz';

  @override
  String collVarsHint(String example) {
    return 'Bir isteğe $example yazın, gönderilirken yerine değer konur.';
  }

  @override
  String get collVarsEmpty => 'Henüz değişken yok';

  @override
  String get collVarAdd => 'Değişken ekle';

  @override
  String get collVarsFresh =>
      'Token’ın süresi mi doldu? Sunucuyu bu koleksiyona yeniden kaydedin ya da yeni değeri buraya yapıştırın: tüm isteklerde değişir.';

  @override
  String collVarDeleteText(int n) {
    return 'Onsuz gönderilmeyecek istekler: $n';
  }

  @override
  String get collVarOff => 'kapalı';

  @override
  String get collVarOn => 'Açık';

  @override
  String get collExportTitle => 'Değerler de dışa aktarılsın mı?';

  @override
  String get collExportText =>
      'Değişkenlerde token ve anahtar olabilir. İsteklerin içinde yazılı olanlar dosyaya olduğu gibi girer.';

  @override
  String get collExportWith => 'Değerlerle';

  @override
  String get collExportEmpty => 'Değersiz';

  @override
  String collSavedVarsN(int n) {
    return 'değişken: $n';
  }

  @override
  String get collErrGone => 'Koleksiyon artık yok.';

  @override
  String get collErrItemGone => 'Bu öğe artık koleksiyonda yok.';

  @override
  String collErrTooMany(int n) {
    return 'En fazla $n koleksiyon olabilir. Önce birini silin.';
  }

  @override
  String collNoValue(String names) {
    return 'Değeri yok: $names';
  }

  @override
  String get collErrUrl => 'URL http:// veya https:// ile başlamalı';

  @override
  String get collErrNotJson => 'Koleksiyon dosyası değil (JSON bekleniyor).';

  @override
  String get collErrFormat =>
      'v2.1 veya v2.0 biçiminde bir Postman koleksiyonu değil.';

  @override
  String get collErrComplex => 'Koleksiyon dosyası bozuk veya fazla karmaşık.';

  @override
  String get collErrStorage =>
      'Telefonun depolama alanına yazılamadı. Boş yer olup olmadığını kontrol edin.';

  @override
  String collErrTooLarge(int mb) {
    return 'Bir koleksiyon en fazla $mb MB olabilir.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'Bir koleksiyonda en fazla $n klasör ve istek olabilir.';
  }

  @override
  String get welcomeIntro =>
      'Uygulamalarınızın internetle ne konuştuğunu görün.';

  @override
  String get welcomeContent => 'Ne gönderiyorlar';

  @override
  String get welcomeMeta => 'Ne kapalı kalabilir';

  @override
  String get certInstall => 'Sertifikayı yükle';

  @override
  String get certWhy => 'Sertifika ne işe yarar';

  @override
  String get certWhyText =>
      'Uygulamalar gönderdikleri neredeyse her şeyi şifreler. Bu sertifikayla HttpSapsan yalnızca adresleri değil, içeriği de gösterebilir. Sertifika telefonunuzda oluşturuldu ve anahtarı buradan hiç çıkmaz.';

  @override
  String get certByRoot => 'Root ile yükle';

  @override
  String get certByHand => 'Elle yükle';

  @override
  String get certNext => 'İleri';

  @override
  String get certSaveText =>
      'Dosya Download/HttpSapsan klasöründe görünecek. Sonraki adımda onu telefonun ayarlarında seçeceksiniz.';

  @override
  String certPickFile(String name) {
    return '$name dosyasını seçin';
  }

  @override
  String get certNotYet =>
      'Sertifika henüz görünmüyor. Ayarları yeniden açın ve tüm adımları sonuna kadar uygulayın.';

  @override
  String get certDone => 'Tamam, sertifika yüklendi';

  @override
  String get certDoneUser =>
      'Artık tarayıcıların ve bu sertifikaya güvenen diğer uygulamaların içeriğini okuyabilirsiniz. Diğerlerinde adres, zaman ve boyut görünür.';

  @override
  String get certDoneSystem =>
      'Artık çoğu uygulamanın içeriğini okuyabilirsiniz. Telefon yeniden başlatılınca sertifikanın tekrar yüklenmesi gerekir. Bunu önlemek için Sertifika ekranında Magisk modülünü kaydedin.';

  @override
  String get findings => 'Güvenlik bulguları';

  @override
  String get findingsText =>
      'Yakalanan isteklerde sızıntı ve zayıf noktaları arar. Hiçbir şey telefondan çıkmaz.';

  @override
  String get findingsNone => 'Hiçbir şey bulunamadı';

  @override
  String get findingsNoneText =>
      'Yakalanan isteklerdeki sızıntılar ve zayıf noktalar burada görünecek.';

  @override
  String get findingsHigh => 'Yüksek';

  @override
  String get findingsMedium => 'Orta';

  @override
  String get findingsLow => 'Düşük';

  @override
  String get findingsFalse => 'Yanlış';

  @override
  String get findingsSaveFalse => 'Yanlışları dosyaya kaydet';

  @override
  String get findingsNoFalse => 'Henüz yanlış olarak işaretlenen bulgu yok';

  @override
  String get findingsOpen => 'Açık';

  @override
  String get findingsConfirmed => 'Doğrulanan';

  @override
  String get findingsNoOpen => 'Açık bulgu yok';

  @override
  String get findingsNoOpenText => 'Yeniler burada görünür.';

  @override
  String get findingsNoConfirmed => 'Henüz doğrulanmış bulgu yok';

  @override
  String get findingsNoConfirmedText =>
      'Sorun gerçekse bulguyu açın ve “Doğrulandı”ya dokunun.';

  @override
  String get findingsNoFalseText =>
      'Sorun yoksa bulguyu açın ve “Yanlış”a dokunun.';

  @override
  String get finding => 'Bulgu';

  @override
  String get findingCheck => 'kontrol et';

  @override
  String get findingConfirmed => 'Doğrulandı';

  @override
  String get findingFalse => 'Yanlış';

  @override
  String get findingWhy => 'Neden önemli';

  @override
  String get findingFix => 'Nasıl düzeltilir';

  @override
  String get findingRequests => 'Bu bulgunun olduğu istekler';

  @override
  String get findingSave => 'Kaydet';

  @override
  String get findingSaved => 'Kaydedildi';

  @override
  String get findingSavedText =>
      'İsteğiyle birlikte kaydedildi. Trafiği silseniz bile “Kaydedilen bulgular” içinde kalır.';

  @override
  String get findingsSaved => 'Kaydedilen bulgular';

  @override
  String get findingsSavedNone => 'Kaydedilen bulgu yok';

  @override
  String get findingsSavedNoneText =>
      'Bir bulguyu açın ve “Kaydet”e dokunun. İsteği, ana makinesi veya uygulaması silinse bile burada kalır.';

  @override
  String get findingUnsaveTitle => 'Kaydedilen bulgu silinsin mi?';

  @override
  String get findingUnsaveText => 'Onunla kaydedilen istekler de silinir.';

  @override
  String get findingRequestHeader => 'İstek başlığı';

  @override
  String get findingResponseHeader => 'Yanıt başlığı';

  @override
  String get riskHigh => 'Yüksek';

  @override
  String get riskMedium => 'Orta';

  @override
  String get riskLow => 'Düşük';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n yüksek',
      one: '$n yüksek',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n orta',
      one: '$n orta',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n düşük',
      one: '$n düşük',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'Uygulama gizli anahtar gönderiyor: $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Yanıtta gizli anahtar: $name';
  }

  @override
  String get fdSecretWhy =>
      'Bu trafiği gören herkes anahtarı alıp hizmet adına işlem yapabilir: verilerini okuyabilir veya parasını harcayabilir.';

  @override
  String get fdSecretFix =>
      'Anahtarı iptal edin, yenisini oluşturun ve yalnızca sunucuda tutun.';

  @override
  String fdTokenElsewhere(String host) {
    return '$host jetonu başka bir siteye gidiyor';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Jetonu alan kişi kullanıcı olarak giriş yapabilir.';

  @override
  String get fdTokenElsewhereFix =>
      'Jetonu yalnızca onu veren sunucuya gönderin.';

  @override
  String get fdPasswordUrl => 'URL\'de parola';

  @override
  String get fdPasswordUrlWhy =>
      'URL\'ler sunucu günlüklerinde kalır, parola da onlarla birlikte.';

  @override
  String get fdPasswordUrlFix => 'Parolayı POST isteğinin gövdesinde gönderin.';

  @override
  String get fdTokenUrl => 'URL\'de erişim jetonu';

  @override
  String get fdTokenUrlWhy =>
      'URL\'ler günlüklerde ve geçmişte kalır. Orada okuyan kişi hesaba girer.';

  @override
  String get fdTokenUrlFix => 'Jetonu Authorization başlığında gönderin.';

  @override
  String get fdCleartextLogin => 'Şifrelenmemiş giriş';

  @override
  String get fdCleartextLoginWhy =>
      'Aynı Wi-Fi ağındaki herkes parolayı veya oturumu görür ve kullanıcı olarak giriş yapabilir.';

  @override
  String get fdCleartext => 'Şifrelenmemiş istekler';

  @override
  String get fdCleartextWhy =>
      'Aynı Wi-Fi ağındaki herkes bunları okuyup değiştirebilir.';

  @override
  String get fdPersonalClear => 'Şifrelenmemiş kişisel veriler';

  @override
  String get fdPersonalClearWhy =>
      'Aynı Wi-Fi ağındaki herkes kullanıcının telefonunu, adını veya doğum tarihini okuyabilir.';

  @override
  String get rulesTitle => 'Güvenlik kuralları';

  @override
  String get rulesBuiltin => 'Yerleşik kurallar';

  @override
  String get rulesBuiltinNote =>
      'Analiz bu kurallara göre çalışır. Tamamını görmek için bir kurala dokunun. Düzenlenemez, ama her biri kapatılabilir ya da kendi kuralınıza temel olabilir.';

  @override
  String get ruleNotReported => 'Düşük düzey: siz açana kadar kapalı.';

  @override
  String get rulesSearchHint => 'Ad, id, kalıp veya alan';

  @override
  String get ruleDeleted => 'Kural silindi';

  @override
  String get ruleMakeOwn => 'Bundan kendi kuralımı oluştur';

  @override
  String get rulesNone => 'Henüz kural yok';

  @override
  String get rulesNoneText =>
      'Trafiği kendi kalıplarınla denetlemek için bir kural ekle ya da paylaşılan bir seti içe aktar.';

  @override
  String get ruleAdd => 'Kural ekle';

  @override
  String get ruleEdit => 'Kuralı düzenle';

  @override
  String get ruleTitleLabel => 'Bulgu başlığı';

  @override
  String get ruleLevel => 'Düzey';

  @override
  String get rulePatternKind => 'Eşleşme';

  @override
  String get ruleContains => 'İçerir';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Büyük/küçük harf yok say';

  @override
  String get ruleWhere => 'Nerede aranacak';

  @override
  String get ruleWhereHint => 'Her yerde aramak için boş bırakın.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'İstek başlıkları';

  @override
  String get ruleWhereReqBody => 'İstek gövdesi';

  @override
  String get ruleWhereRespHeader => 'Yanıt başlıkları';

  @override
  String get ruleWhereRespBody => 'Yanıt gövdesi';

  @override
  String get ruleHost => 'Host (isteğe bağlı)';

  @override
  String get ruleMethod => 'Metot (isteğe bağlı)';

  @override
  String get ruleWhyLabel => 'Neden önemli (isteğe bağlı)';

  @override
  String get ruleFixLabel => 'Nasıl düzeltilir (isteğe bağlı)';

  @override
  String get ruleDelete => 'Sil';

  @override
  String get ruleNeedsPattern => 'Kural için başlık ve kalıp gerekir';

  @override
  String get regexGroupUnclosed => '( parantezi kapatılmamış';

  @override
  String get regexGroupUnopened => 'Fazladan ) parantezi';

  @override
  String get regexClassUnclosed => '[ parantezi kapatılmamış';

  @override
  String get regexNothingToRepeat => 'Öncesinde yinelenecek bir şey yok';

  @override
  String get regexLookAround => '(?=…), (?!…) ve (?<=…) desteklenmez';

  @override
  String get regexBackReference => '\\1 gibi grup başvuruları desteklenmez';

  @override
  String get regexEscape => '\\ işaretinden sonra bilinmeyen dizi';

  @override
  String get regexTooBig => 'Kalıp çok büyük';

  @override
  String regexBad(String reason) {
    return 'Regex hatası: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, $n. karakter';
  }

  @override
  String get rulesMine => 'Kurallarım';

  @override
  String rulesOnN(int n) {
    return 'Açık ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Kapalı ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return '$n kuraldan $on açık';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n / $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Daha fazla göster ($n)';
  }

  @override
  String get rulesSort => 'Sırala';

  @override
  String get rulesSortId => 'Numaraya göre';

  @override
  String get rulesSortName => 'Ada göre';

  @override
  String get rulesSortLevel => 'Önce yüksek düzey';

  @override
  String ruleBasedOn(String id) {
    return '$id temelinde';
  }

  @override
  String get ruleBasedOnText =>
      'Denetim, koşullarıyla birlikte yerleşik kuraldakiyle aynıdır. Başlık, düzey, ana makine, yöntem ve aşağıdaki listeler sizindir.';

  @override
  String get ruleWordsHint =>
      'Virgülle ayrılır. Boşsa yerleşik kuraldaki gibi.';

  @override
  String get ruleNeedsTitle => 'Kural için başlık gerekir';

  @override
  String ruleBuiltinOn(String id) {
    return '$id hâlâ açık ve aynısını bulacak';
  }

  @override
  String get ruleTurnOff => 'Kapat';

  @override
  String get rulesImport => 'İçe aktar';

  @override
  String get rulesExport => 'Dışa aktar';

  @override
  String get rulesBadFile => 'Bu dosya bir kural listesi değil';

  @override
  String get settingsRules => 'Güvenlik kuralları';

  @override
  String get settingsRulesText =>
      'Trafik denetimi için kendi ve topluluk kuralların';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n kural eklendi',
      one: '$n kural eklendi',
      zero: 'Yeni kural yok',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'HTTPS\'ye geçin ve uygulamada düz HTTP\'yi kapatın.';

  @override
  String get fdJwtUnsigned => 'İmzasız jeton';

  @override
  String fdJwtGuessable(String key) {
    return 'Kolay tahmin edilen anahtarlı jeton: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Herkes herhangi bir kullanıcı için böyle bir jeton oluşturup giriş yapabilir.';

  @override
  String get fdJwtForgeFix =>
      'Jetonları uzun ve rastgele bir anahtarla imzalayın, imzasız olanları reddedin.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Jeton $n gün geçerli',
      one: 'Jeton $n gün geçerli',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'Jetonun süresi hiç dolmuyor';

  @override
  String get fdJwtLongWhy =>
      'Çalınan bir jeton bu süre boyunca çalışmaya devam eder.';

  @override
  String get fdJwtLongFix =>
      'Jetonları dakikalar veya saatler için verin ve refresh token ile yenileyin.';

  @override
  String get fdPasswordAnswer => 'Yanıtta parola';

  @override
  String get fdPasswordAnswerWhy =>
      'Sunucu parolayı asla geri göndermemeli, özet olarak bile: özet kırılabilir.';

  @override
  String get fdPasswordAnswerFix => 'Bu alanı yanıttan kaldırın.';

  @override
  String fdClientTrusted(String field) {
    return '“$field” değerini uygulama belirliyor';
  }

  @override
  String get fdClientTrustedWhy =>
      'Sunucu buna inanırsa herkes kendi değerini koyabilir. İstekte değiştirin ve sunucunun ne yaptığına bakın.';

  @override
  String get fdClientTrustedFix =>
      'Değeri sunucuda hesaplayın ve geleni yok sayın.';

  @override
  String fdObjectId(String name) {
    return 'Numarayla erişim: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Sunucu sahibini kontrol etmezse başka bir numara başkasının verilerini açar. Kendi iki hesabınızla deneyin.';

  @override
  String get fdObjectIdFix =>
      'Kaydın kullanıcıya ait olduğunu sunucuda kontrol edin.';

  @override
  String fdSharedLogin(String login) {
    return 'Herkes için tek giriş: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'Uygulama kendi adına giriş yapıyor. Herkes bu parolayı uygulamadan çıkarıp sunucuyu onun adına kullanabilir.';

  @override
  String get fdSharedLoginFix =>
      'Parolayı uygulamadan kaldırın, sunucuda değiştirin ve her kullanıcıya ayrı erişim verin.';

  @override
  String get fdUrlPhone => 'URL\'de telefon numarası';

  @override
  String get fdUrlEmail => 'URL\'de e-posta adresi';

  @override
  String get fdUrlPersonWhy =>
      'URL\'ler sunucu ve proxy günlüklerinde kalır, başka bir numara veya adres yazmak kolaydır. Sunucunun ne yanıt verdiğini kendi iki hesabınızla kontrol edin.';

  @override
  String get fdUrlPersonFix =>
      'Bunu istek gövdesinde gönderin ve kimin sorduğunu sunucuda kontrol edin.';

  @override
  String get fdLookupPhone => 'Telefon numarasıyla kişi arama';

  @override
  String get fdLookupEmail => 'E-postayla kişi arama';

  @override
  String get fdLookupWhy =>
      'Sunucu her numaraya veya adrese yanıt veriyorsa başkalarının verileri denenerek toplanabilir. Kendi iki hesabınızla deneyin.';

  @override
  String get fdLookupFix =>
      'Yalnızca giriş yapan kullanıcının verilerini döndürün.';

  @override
  String fdServerError(String what) {
    return 'Hata iç ayrıntıları gösteriyor: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Kodun ve veritabanının nasıl kurulduğu görünür, bu da saldırıyı kolaylaştırır.';

  @override
  String get fdServerErrorFix =>
      'Genel bir iletiyle yanıt verin, ayrıntıları sunucu günlüğünde tutun.';

  @override
  String get fdDatabase => 'Parolasıyla birlikte veritabanı adresi';

  @override
  String get fdDatabaseWhy =>
      'Veritabanı internete açıksa bunu gören herkes giriş yapıp her şeyi okuyabilir veya değiştirebilir.';

  @override
  String get fdDatabaseFix =>
      'Parolayı değiştirin, adresi yalnızca sunucuda tutun ve veritabanını dış bağlantılara kapatın.';

  @override
  String fdServerFile(String what) {
    return 'Sunucu kendi dosyasını veriyor: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Sunucunun dosyaları kullanıcılar için değildir. Böyle bir dosya çoğu zaman, parolalar dahil başka dosyaların da okunabildiğini gösterir.';

  @override
  String get fdServerFileFix =>
      'Dosya yollarını uygulamanın gönderdiklerinden oluşturmayın ve kodun metin olarak gönderilmeyip çalıştırıldığını kontrol edin.';

  @override
  String get fdJavaObject => 'Uygulama bir Java nesnesi gönderiyor';

  @override
  String get fdJavaObjectWhy =>
      'Sunucu onu denetlemeden açarsa, değiştirilmiş bir nesne başkasının kodunu çalıştırmasına yol açabilir.';

  @override
  String get fdJavaObjectFix =>
      'JSON gibi düz veri gönderin. Java nesneleri gerekiyorsa yalnızca bilinen sınıflara izin verin.';

  @override
  String get fdInternal => 'Yanıtta iç adres';

  @override
  String get fdInternalWhy =>
      'Sunucunun arkasındaki ağın nasıl kurulduğu görünür.';

  @override
  String get fdInternalFix => 'Yalnızca genel adresleri verin.';

  @override
  String fdVersion(String version) {
    return 'Sunucu sürümünü söylüyor: $version';
  }

  @override
  String get fdVersionWhy => 'Bu sürümün bilinen açıklarını bulmak kolaydır.';

  @override
  String get fdVersionFix => 'Sürümü sunucu ayarlarında gizleyin.';

  @override
  String get fdCard => 'Yanıtta tam kart numarası';

  @override
  String get fdCardWhy => 'Yanıtı alan kişi kart numarasını da alır.';

  @override
  String get fdCardFix => 'Yalnızca son dört haneyi gönderin.';

  @override
  String get fdTrackerEmail => 'E-posta adresi analize gidiyor';

  @override
  String get fdTrackerPhone => 'Telefon numarası analize gidiyor';

  @override
  String get fdTrackerLocation => 'Konum analize gidiyor';

  @override
  String get fdTrackerIban => 'Banka hesap numarası analize gidiyor';

  @override
  String get fdTrackerWhy =>
      'Başka bir şirket, çoğu zaman kullanıcının haberi olmadan kişisel verilerini alır.';

  @override
  String get fdTrackerFix =>
      'Göndermeyin veya yerine rastgele bir kimlik kullanın.';

  @override
  String get steps => 'Adımlar';

  @override
  String get stepsEmptyTitle => 'Henüz adım yok';

  @override
  String get stepsEmptyText =>
      'Genel bakış’ta ekran görüntülerini açın, Başlat’a basın ve uygulamayı kullanın. Her adım, o andaki ekranı ve istekleri gösterir.';

  @override
  String stepN(int n) {
    return 'Adım $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n istek',
      one: '$n istek',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'Önce';

  @override
  String get stepAfter => 'Sonra';

  @override
  String stepBackgroundN(int n) {
    return 'Arka planda: $n';
  }

  @override
  String stepMoreN(int n) {
    return '$n tane daha';
  }

  @override
  String get pictureProtected =>
      'Uygulama bu ekranın kaydedilmesine izin vermiyor';

  @override
  String get pictureHidden => 'Uygulama ekranda değildi';

  @override
  String get pictureStopped => 'Ekran kaydı zaten bitmişti';

  @override
  String get pictureGone => 'Yer açmak için silindi';

  @override
  String get filmScreen => 'Ekran görüntüleri';

  @override
  String get filmTitle => 'Ekranda ne vardı?';

  @override
  String get filmText =>
      'Uygulama istek gönderdiğinde HttpSapsan, isteklerden önce ve yanıtlardan sonra ekran görüntüsü alır. Görüntüler bu telefonda kalır.';

  @override
  String get filmOneApp =>
      'Android neyin paylaşılacağını soracak. Tek bir uygulama seçin: böylece bildirimler ve diğer uygulamalar görüntülere girmez.';

  @override
  String get filmWhole =>
      'Bildirimler ve diğer uygulamalarla birlikte tüm ekran kaydedilir. Bu sırada kayan pencere görünmez.';

  @override
  String get filmEnded =>
      'Ekran kaydı bitti, yakalama sürüyor. Yeni görüntüler için yeniden açın.';

  @override
  String get filmContinue => 'Devam';

  @override
  String get stepOnScreen => 'Ekranda ne vardı';

  @override
  String stepsSelectedN(int n) {
    return 'Seçilen: $n';
  }

  @override
  String get stepsSelectAll => 'Tümünü seç';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n adım silinsin mi?',
      one: '$n adım silinsin mi?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'Görüntüler de silinir. İstekler listede kalır.';

  @override
  String get report => 'Rapor';

  @override
  String get reportReview =>
      'Bu görüntülerdeki her şey rapora girer. Başkalarının görmemesi gerekenlerin üzerini kapatın ya da görüntüyü çıkarın.';

  @override
  String get reportHide => 'Token ve parolaları gizle';

  @override
  String get reportHideOn =>
      'İsteklerdeki adlar, adresler ve diğer kişisel veriler olduğu gibi kalır.';

  @override
  String get reportHideOff =>
      'Raporu açan herkes token ve parolaları görür ve hesaba girebilir.';

  @override
  String get reportBodies => 'İstek ve yanıt gövdeleri';

  @override
  String get reportPaint => 'Üzerini kapat';

  @override
  String get reportPaintHint =>
      'Başkalarının görmemesi gereken yerin üzerine bir dikdörtgen çizin. İki parmakla kaydırın ve yakınlaştırın.';

  @override
  String get reportTakeOut => 'Görüntüyü çıkar';

  @override
  String get reportPutBack => 'Geri koy';

  @override
  String get reportTakenOut => 'Görüntü çıkarıldı';

  @override
  String get reportSave => 'Kaydet';

  @override
  String get reportShare => 'Paylaş';

  @override
  String get reportHidden => 'gizlendi';

  @override
  String reportCut(String size) {
    return 'Yalnızca başı gösteriliyor, toplam $size';
  }

  @override
  String get reportNoteHidden =>
      'Token’lar, parolalar ve çerezler gizlendi. Aynı numara aynı değeri gösterir.';

  @override
  String get reportNoteTime =>
      'Görüntüler ve istekler yalnızca zamana göre eşleştirildi: onları tam olarak bu ekranın gönderdiği kesin değildir.';
}
