// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class StringsId extends Strings {
  StringsId([String locale = 'id']) : super(locale);

  @override
  String get searchHint => 'Host, jalur, status, aplikasi';

  @override
  String get clear => 'Hapus';

  @override
  String get certificate => 'Sertifikat';

  @override
  String get appsToCapture => 'Aplikasi yang ditangkap';

  @override
  String get settings => 'Setelan';

  @override
  String get exportHar => 'Ekspor semua ke HAR';

  @override
  String get certMissing =>
      'Sertifikat HttpSapsan belum diinstal, jadi HTTPS tetap terenkripsi.';

  @override
  String get address => 'Alamat';

  @override
  String get copyAddress => 'Salin alamat';

  @override
  String get deleteRequest => 'Hapus permintaan';

  @override
  String get analyticsFilters => 'Filter analitik';

  @override
  String get exitAgain => 'Kembali sekali lagi untuk keluar';

  @override
  String get addAppsShort => 'Tambah aplikasi';

  @override
  String get waitingTitle => 'Menunggu lalu lintas';

  @override
  String get waitingText =>
      'Buka salah satu aplikasi yang dipilih, atau muat ulang halaman di dalamnya.';

  @override
  String get emptyOverviewTitle => 'Ringkasan sesi';

  @override
  String get emptyOverviewText =>
      'Status penangkapan serta jumlah permintaan, host, dan lalu lintas akan muncul di sini.';

  @override
  String get emptyTrafficTitle => 'Permintaan';

  @override
  String get emptyTrafficText =>
      'Setiap permintaan dari aplikasi yang dipilih akan muncul di sini: metode, jalur, status, dan waktu.';

  @override
  String get emptyHostsTitle => 'Host';

  @override
  String get emptyHostsText =>
      'Server yang dihubungi aplikasi akan muncul di sini, beserta endpoint, metode, dan statusnya.';

  @override
  String get emptyAnalyticsTitle => 'Analitik';

  @override
  String get emptyAnalyticsText =>
      'Permintaan dari waktu ke waktu, endpoint teratas, status, dan latensi akan muncul di sini.';

  @override
  String get close => 'Tutup';

  @override
  String get certUserOnlyShort => 'Tidak semua aplikasi didekripsi';

  @override
  String get certUserOnly =>
      'Sertifikat ada di penyimpanan pengguna: browser dan aplikasi yang mengizinkannya didekripsi, aplikasi lain hanya menampilkan metadata.';

  @override
  String get setUp => 'Siapkan';

  @override
  String get retry => 'Coba lagi';

  @override
  String get waiting => 'Menunggu lalu lintas…';

  @override
  String get start => 'Mulai';

  @override
  String get stop => 'Berhenti';

  @override
  String savedTo(String p) {
    return 'Disimpan ke $p';
  }

  @override
  String get wholePhone => 'Seluruh ponsel';

  @override
  String get wholePhoneTitle => 'Semua lalu lintas ponsel';

  @override
  String get wholePhoneNote =>
      'Hanya metadata untuk aplikasi yang tidak memercayai sertifikat.';

  @override
  String get wholePhoneConfirmTitle => 'Tangkap seluruh ponsel?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Aplikasi yang dipilih ($n) akan dihapus dari daftar.';
  }

  @override
  String get pickScopeHint =>
      'Untuk memulai, pilih aplikasi yang ditangkap atau seluruh ponsel.';

  @override
  String get noScope => 'Tidak ada yang dipilih';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n aplikasi dipilih',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Pilih';

  @override
  String get addApps => 'Tambah aplikasi';

  @override
  String get addAppsHint =>
      'Pilih aplikasi yang lalu lintasnya ingin dilihat, atau seluruh ponsel.';

  @override
  String get selectedApps => 'Aplikasi yang ditangkap';

  @override
  String get addApp => 'Tambah aplikasi';

  @override
  String appRemoved(String app) {
    return '$app dihapus dari daftar';
  }

  @override
  String get lastAppTitle => 'Hentikan penangkapan?';

  @override
  String get lastAppText =>
      'Jika tidak ada yang dipilih, tidak ada yang ditangkap, jadi penangkapan berhenti.';

  @override
  String get stopCapture => 'Hentikan penangkapan';

  @override
  String get undo => 'Urungkan';

  @override
  String hostRemoved(String host) {
    return '$host dihapus beserta permintaannya';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$app dihapus dari daftar beserta $n permintaan',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Filter host';

  @override
  String get hostsFilterApps => 'Aplikasi';

  @override
  String get hostsFilterStatusHint =>
      'Host dengan setidaknya satu permintaan seperti ini';

  @override
  String get deleteShownHosts => 'Hapus host yang ditampilkan';

  @override
  String get deleteShownHostsTitle => 'Hapus host yang ditampilkan?';

  @override
  String get deleteShownFlows => 'Hapus permintaan yang ditampilkan';

  @override
  String get deleteShownFlowsTitle => 'Hapus permintaan yang ditampilkan?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n permintaan akan dihapus.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Hapus semuanya?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return '$hosts dan $requests akan dihapus.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'Permintaan yang disematkan tetap ada: $pinned.';
  }

  @override
  String get swipeToRemove => 'Geser aplikasi ke samping untuk menghapusnya';

  @override
  String get vpnDenied => 'Izin VPN tidak diberikan';

  @override
  String get vpnFailed => 'Tidak dapat membuat antarmuka VPN';

  @override
  String get vpnNoApps =>
      'Aplikasi yang dipilih sudah tidak ada di ponsel ini. Pilih aplikasi lagi.';

  @override
  String get navOverview => 'Ringkasan';

  @override
  String get navTraffic => 'Lalu lintas';

  @override
  String get notCapturingTitle => 'Tidak menangkap';

  @override
  String get capturingTitle => 'Sedang menangkap';

  @override
  String get certStateMissing =>
      'Sertifikat belum diinstal: HTTPS tetap terenkripsi';

  @override
  String get change => 'Ubah';

  @override
  String get capturedRequests => 'Permintaan tertangkap';

  @override
  String perMinute(int n) {
    return '+$n perm./mnt';
  }

  @override
  String get uniqueHosts => 'Host unik';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted didekripsi · $metadata hanya metadata';
  }

  @override
  String get uploaded => 'Diunggah';

  @override
  String get uploadedText => 'Dari aplikasi ke server';

  @override
  String get downloaded => 'Diunduh';

  @override
  String get downloadedText => 'Dari server ke aplikasi';

  @override
  String viewAll(String n) {
    return 'Lihat semua ($n)';
  }

  @override
  String get selectApps => 'Pilih aplikasi';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Hanya metadata: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff => 'Dekripsi dinonaktifkan di Setelan.';

  @override
  String get metadataOnlyNoteMissing => 'Sertifikat belum diinstal.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Aplikasinya tidak memercayai sertifikat pengguna, atau host ada di daftar pengecualian.';

  @override
  String get metadataOnlyNoteNone =>
      'Aplikasinya kemungkinan besar menerapkan pinning sertifikat, atau host ada di daftar pengecualian.';

  @override
  String get show => 'Tampilkan';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n permintaan',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Filter';

  @override
  String get apply => 'Terapkan';

  @override
  String get lawfulUse =>
      'Gunakan HttpSapsan hanya dengan aplikasi dan layanan milik Anda atau yang boleh Anda uji.';

  @override
  String get supportDev => 'Dukung pengembangan';

  @override
  String get supportDevText => 'Donasi untuk fitur baru dan perbaikan';

  @override
  String get updateAsk => 'Periksa versi baru?';

  @override
  String get updateAskText =>
      'Sekali per jam HttpSapsan akan menanyakan versi terbaru ke GitHub. Yang Anda tangkap tetap di ponsel.';

  @override
  String get updateAskYes => 'Periksa';

  @override
  String get updateAskNo => 'Tidak, terima kasih';

  @override
  String updateOut(String version) {
    return 'Versi $version sudah keluar';
  }

  @override
  String get updatesSetting => 'Periksa otomatis';

  @override
  String get updatesSettingText => 'Sekali per jam, di GitHub.';

  @override
  String versionTitle(String version) {
    return 'Versi $version';
  }

  @override
  String get versionCheck => 'Periksa pembaruan';

  @override
  String get versionChecking => 'Memeriksa pembaruan…';

  @override
  String get versionLatest => 'Versi Anda sudah yang terbaru';

  @override
  String get versionCheckedNow => 'Baru saja diperiksa';

  @override
  String get versionNoAnswer => 'GitHub tidak menjawab. Coba lagi nanti';

  @override
  String get updates => 'Pembaruan';

  @override
  String versionIsLatest(String version) {
    return 'Versi $version, terbaru';
  }

  @override
  String versionChecked(String when) {
    return 'Diperiksa: $when';
  }

  @override
  String versionMine(String version) {
    return 'Versi Anda $version';
  }

  @override
  String get updateNow => 'Perbarui';

  @override
  String get updateDownload => 'Unduh';

  @override
  String get updateInBrowser =>
      'APK diunduh di browser. Buka filenya untuk memasang versi baru. Data Anda tetap ada.';

  @override
  String get whatsNew => 'Yang baru';

  @override
  String get updateStops => 'Pembaruan menghentikan penangkapan';

  @override
  String get noLinkApp => 'Tidak ada aplikasi yang bisa membuka tautan ini';

  @override
  String get licences => 'Lisensi pihak ketiga';

  @override
  String get licencesText => 'Komponen inti, paket Flutter dan Dart';

  @override
  String get resetFilters => 'Reset';

  @override
  String get fStatus => 'Status';

  @override
  String get fMethod => 'Metode';

  @override
  String get fType => 'Konten';

  @override
  String get fErrors => 'Error';

  @override
  String get fOther => 'Lainnya';

  @override
  String get fImages => 'Gambar';

  @override
  String get fText => 'Teks';

  @override
  String get onlyPinned => 'Hanya disematkan';

  @override
  String get hideTunnels => 'Sembunyikan yang tak didekripsi';

  @override
  String get pinned => 'Disematkan';

  @override
  String get pin => 'Sematkan';

  @override
  String get unpin => 'Lepas sematan';

  @override
  String get replay => 'Ulangi';

  @override
  String get editAndSend => 'Edit dan kirim';

  @override
  String get replayTimes => 'Ulangi beberapa kali';

  @override
  String get replayCountTitle => 'Berapa kali diulang';

  @override
  String get replayCustom => 'Khusus';

  @override
  String get replayCustomTitle => 'Jumlah pengulangan';

  @override
  String replayProgress(int done, int total) {
    return 'Mengulang… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Diulang $ok/$total';
  }

  @override
  String get onlyThisApp => 'Hanya aplikasi ini';

  @override
  String get onlyThisHost => 'Hanya host ini';

  @override
  String get delete => 'Hapus';

  @override
  String get replayTag => 'ulangan';

  @override
  String get sending => 'Mengirim…';

  @override
  String shown(int a, int b) {
    return '$a dari $b';
  }

  @override
  String get scope => 'Host terpilih';

  @override
  String get scopeOnly => 'Tangkap hanya host terpilih';

  @override
  String scopeOnlyChip(int n) {
    return 'Hanya host terpilih: $n';
  }

  @override
  String get scopeOnlyText =>
      'Host lain langsung diteruskan: tidak didekripsi dan tidak dicantumkan.';

  @override
  String get onlyScopeView => 'Tampilkan hanya host terpilih';

  @override
  String get addToScope => 'Tambahkan ke host terpilih';

  @override
  String addedToScope(String h) {
    return '$h ditambahkan ke host terpilih';
  }

  @override
  String get hosts => 'Host';

  @override
  String get searchHosts => 'Cari host';

  @override
  String get scopeEmpty =>
      'Tidak ada yang dipilih: semua host ditampilkan dan ditangkap.';

  @override
  String get hostsHint => 'Centang host yang sedang dikerjakan.';

  @override
  String get pipOffTitle => 'Jendela mengambang dinonaktifkan';

  @override
  String get pipOffText =>
      'Picture-in-picture dinonaktifkan untuk HttpSapsan di setelan Android, jadi aplikasi tidak dapat mengecil menjadi jendela mengambang selama penangkapan.';

  @override
  String get notNow => 'Lain kali';

  @override
  String get openSettings => 'Buka setelan';

  @override
  String get noHostsYet =>
      'Belum ada host yang ditangkap: mulai penangkapan dan buka aplikasinya.';

  @override
  String get composer => 'Permintaan';

  @override
  String get send => 'Kirim';

  @override
  String get params => 'Parameter';

  @override
  String get addRow => 'Tambah';

  @override
  String get name => 'Nama';

  @override
  String get value => 'Nilai';

  @override
  String get formatJson => 'Format JSON';

  @override
  String get http1Only => 'Hanya HTTP/1.1';

  @override
  String get bodyHint => 'Body permintaan';

  @override
  String get queryParams => 'Parameter kueri';

  @override
  String get cookies => 'Cookies';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Pohon';

  @override
  String get timing => 'Waktu';

  @override
  String get connection => 'Koneksi';

  @override
  String get overview => 'Ringkasan';

  @override
  String get request => 'Permintaan';

  @override
  String get response => 'Respons';

  @override
  String messages(int n) {
    return 'Pesan ($n)';
  }

  @override
  String get copyUrl => 'Salin URL';

  @override
  String get copyCurl => 'Salin sebagai cURL';

  @override
  String get saveHar => 'Simpan sebagai HAR';

  @override
  String get curlBodyFile =>
      'cURL disalin. Simpan body biner secara terpisah sebagai body.bin';

  @override
  String copied(String what) {
    return '$what disalin';
  }

  @override
  String get protocol => 'Protokol';

  @override
  String get status => 'Status';

  @override
  String get state => 'Keadaan';

  @override
  String get error => 'Error';

  @override
  String get started => 'Dimulai';

  @override
  String get duration => 'Durasi';

  @override
  String get sent => 'Dikirim';

  @override
  String get received => 'Diterima';

  @override
  String get contentType => 'Jenis konten';

  @override
  String get app => 'Aplikasi';

  @override
  String get client => 'Klien';

  @override
  String get server => 'Server';

  @override
  String get live => 'berjalan';

  @override
  String get noTls => 'tanpa TLS';

  @override
  String bytes(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size byte',
    );
    return '$_temp0';
  }

  @override
  String chars(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size karakter',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Tampilkan nilai';

  @override
  String get hideValue => 'Sembunyikan nilai';

  @override
  String get copyValue => 'Salin nilai';

  @override
  String get base64Text => 'Teks';

  @override
  String get base64Invalid => 'Bukan base64 yang valid';

  @override
  String get base64Binary => 'Data biner, ditampilkan sebagai hex';

  @override
  String get base64Open => 'Dekode base64';

  @override
  String get base64Pad => 'Padding “=”';

  @override
  String get base64InBody => 'Base64 di body';

  @override
  String get base64ShowInTree => 'Tampilkan di pohon';

  @override
  String valueCopied(String name) {
    return 'Nilai $name disalin';
  }

  @override
  String get showMore => 'Tampilkan lebih banyak';

  @override
  String get showLess => 'Tampilkan lebih sedikit';

  @override
  String headers(int n) {
    return 'Header ($n)';
  }

  @override
  String get body => 'Body';

  @override
  String get noBody => 'Tanpa body';

  @override
  String get waitingBody => 'Menunggu body…';

  @override
  String get pretty => 'Rapi';

  @override
  String get text => 'Teks';

  @override
  String get allShort => 'SEMUA';

  @override
  String get analytics => 'Analitik';

  @override
  String get desktopTitle => 'Mode desktop';

  @override
  String get desktopMode => 'Mode desktop';

  @override
  String get desktopModeText =>
      'Permintaan juga ditampilkan di browser komputer, dalam antarmuka yang besar.';

  @override
  String get desktopWifi => 'Lewat Wi-Fi';

  @override
  String get desktopWifiText =>
      'Nonaktif: hanya lewat USB (adb). Aktif: hanya lewat Wi-Fi, dari komputer di jaringan yang sama, dengan kode.';

  @override
  String get desktopAutoOff => 'Nonaktifkan jika tidak dipakai selama satu jam';

  @override
  String get desktopAutoOffText =>
      'Halaman dihitung selama tab browsernya terlihat; tab tersembunyi atau jendela yang diminimalkan tidak dihitung.';

  @override
  String get desktopWaiting => 'Memulai…';

  @override
  String get desktopWaitingWifi =>
      'Menunggu Wi-Fi: server mulai mendengarkan segera setelah ponsel terhubung ke jaringan Wi-Fi.';

  @override
  String get desktopOffIdle => 'Dinonaktifkan: tidak dipakai selama satu jam.';

  @override
  String desktopFailed(String e) {
    return 'Server tidak dapat dimulai: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Tidak dapat membuka port di alamat Wi-Fi, mencoba lagi secara otomatis: $e';
  }

  @override
  String get desktopNoNotification =>
      'Notifikasi HttpSapsan dinonaktifkan: tidak ada tanda di luar aplikasi bahwa server berjalan, dan server tidak dapat dinonaktifkan dari notifikasi. Aktifkan notifikasi, atau nonaktifkan mode desktop setelah selesai.';

  @override
  String get desktopCode => 'Kode login';

  @override
  String desktopRunning(String address, int sessions) {
    return 'Berjalan di $address · browser yang login: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Kode salah dimasukkan: $n. Jika itu bukan Anda, nonaktifkan \"Lewat Wi-Fi\" di sini.';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Kode salah dimasukkan: $n. Jika itu bukan Anda, nonaktifkan mode desktop: ada aplikasi di ponsel ini atau seseorang dengan akses adb yang mencoba kode.';
  }

  @override
  String get desktopUsbTitle => 'Lewat USB';

  @override
  String get desktopUsbStep1 =>
      '1. Hubungkan ponsel dengan proses debug USB aktif.';

  @override
  String get desktopUsbStep2 => '2. Di komputer, jalankan:';

  @override
  String get desktopUsbStep3 => '3. Buka di browser dan masukkan kode:';

  @override
  String get desktopWifiTitle => 'Lewat Wi-Fi';

  @override
  String get desktopWifiStep =>
      'Buka di komputer dalam jaringan yang sama dan masukkan kode:';

  @override
  String get desktopWifiNote =>
      'Koneksi dienkripsi. Browser akan memperingatkan sekali bahwa sertifikat ponsel tidak dikenal: lanjutkan ke halaman.';

  @override
  String get desktopFingerprint =>
      'Untuk memastikan tidak ada yang menyadap, bandingkan sidik jari SHA-256 sertifikat di browser dengan ini:';

  @override
  String get desktopSecurity =>
      'Siapa pun yang tahu kode dapat melihat lalu lintas yang ditangkap, termasuk sandi dan token. Lima kode salah akan mengganti kode dan memblokir login untuk sementara. Server berjalan selama tombol aktif, dengan atau tanpa penangkapan, dan notifikasi menunjukkannya.';

  @override
  String desktopBar(String code, int port) {
    return 'Desktop · kode $code · port $port';
  }

  @override
  String get desktopBarWaiting => 'Desktop · menunggu Wi-Fi';

  @override
  String get minutes15 => '15 mnt';

  @override
  String get hour1 => '1 jam';

  @override
  String get allTime => 'Semua';

  @override
  String get noDataInWindow => 'Tidak ada permintaan dalam periode ini.';

  @override
  String get requestsOverTime => 'Permintaan dari waktu ke waktu';

  @override
  String peakAvg(int peak, String avg) {
    return 'Puncak: $peak perm./mnt · Rata-rata: $avg perm./mnt';
  }

  @override
  String get statusDistribution => 'Distribusi status HTTP';

  @override
  String get status2xx => '2xx Berhasil';

  @override
  String get status3xx => '3xx Pengalihan / cache';

  @override
  String get status4xx => '4xx Error klien';

  @override
  String get status5xx => '5xx Error server';

  @override
  String get statusErrors => 'Error koneksi';

  @override
  String get latencyP50 => 'Latensi p50';

  @override
  String get latencyP95 => 'Latensi p95';

  @override
  String get latencyMax => 'Maks';

  @override
  String get topEndpoints => 'Endpoint teratas';

  @override
  String inListN(int n) {
    return 'Di daftar: $n';
  }

  @override
  String userAppsN(int n) {
    return 'Pengguna ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'Sistem ($n)';
  }

  @override
  String get systemBadge => 'Sistem';

  @override
  String get addedBadge => 'Ditambahkan';

  @override
  String get chosenBadge => 'Dipilih';

  @override
  String get searchInBody => 'Cari di body…';

  @override
  String get noMatches => 'Tidak ada hasil';

  @override
  String get prevMatch => 'Hasil sebelumnya';

  @override
  String get nextMatch => 'Hasil berikutnya';

  @override
  String get clearSearch => 'Hapus pencarian';

  @override
  String get wrapLines => 'Bungkus baris panjang';

  @override
  String get highlightOffLarge =>
      'Body yang diformat terlalu besar: ditampilkan tanpa penyorotan';

  @override
  String get highlightAll => 'Sorot semua';

  @override
  String endpointsN(int n) {
    return 'Endpoint ($n)';
  }

  @override
  String hostsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n host',
    );
    return '$_temp0';
  }

  @override
  String get searchHostsHint => 'Cari domain atau endpoint…';

  @override
  String allHostsN(int n) {
    return 'Semua ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Didekripsi ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Metadata ($n)';
  }

  @override
  String get tunnelledBadge => 'Hanya metadata';

  @override
  String get trustYes => 'Isi terlihat';

  @override
  String get trustYesText =>
      'Aplikasi ini menerima sertifikat yang Anda instal. Jika sertifikat HttpSapsan sudah diinstal, permintaannya didekripsi. Host dengan pinning hanya menampilkan metadata.';

  @override
  String get trustPart => 'Isi terlihat untuk sebagian host';

  @override
  String trustPartText(String hosts) {
    return 'Aplikasi ini menerima sertifikat yang Anda instal hanya untuk host berikut:\n$hosts\n\nYang lain hanya menampilkan metadata.';
  }

  @override
  String get trustNoText =>
      'Aplikasi ini hanya menerima sertifikat sistem, seperti kebanyakan aplikasi sejak Android 7. Anda melihat host, ukuran, dan waktunya, tetapi bukan isinya. Jika ini aplikasi Anda sendiri, izinkan sertifikat pengguna di build debug-nya.';

  @override
  String get trustMaybe => 'Hanya bisa diketahui dengan mencoba';

  @override
  String get trustMaybeText =>
      'Aplikasi ini memeriksa sertifikat dengan caranya sendiri. HttpSapsan mencoba mendekripsinya; host yang menolak diteruskan hanya dengan metadata.';

  @override
  String get hostRejectedNone =>
      'Aplikasi menolak sertifikat: kemungkinan besar ia menyematkan miliknya sendiri.';

  @override
  String get hostRejectedLogs =>
      'Aplikasi menolak sertifikat: Android 17 memeriksanya lebih ketat. Pasang sertifikat sekali lagi.';

  @override
  String get hostRejectedMissing =>
      'Sertifikat belum dipasang, jadi isinya tidak didekripsi.';

  @override
  String get hostRejectedUserOnly =>
      'Aplikasi tidak memercayai sertifikat pengguna.';

  @override
  String get hostTunnelText => 'Hanya metadata: isinya tidak didekripsi.';

  @override
  String get endpointsShort => 'Endpoint';

  @override
  String get hideShort => 'Sembunyikan';

  @override
  String reqShort(int n) {
    return '$n perm.';
  }

  @override
  String get decoded => 'didekode';

  @override
  String get truncated => 'terpotong';

  @override
  String get copy => 'Salin';

  @override
  String get cannotRenderImage => 'Tidak dapat menampilkan gambar';

  @override
  String get noMessages => 'Belum ada pesan';

  @override
  String get notDecryptedTitle => 'Tidak didekripsi';

  @override
  String get protocolTlsTunnel => 'Tunnel TLS';

  @override
  String get protocolTlsNotHttp => 'TLS (bukan HTTP)';

  @override
  String get noHttpTitleNotHttp => 'Bukan HTTP';

  @override
  String get noHttpTitleDecrypted => 'Didekripsi, bukan HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'Koneksi TLS ini diteruskan tanpa dekripsi, jadi header dan body-nya tidak terlihat, hanya metadata. Sertifikat ada di penyimpanan sistem, jadi kemungkinan besar aplikasi menerapkan pinning sertifikat, atau host ada di daftar pengecualian.';

  @override
  String get notDecryptedTunnelMissing =>
      'Koneksi TLS ini diteruskan tanpa dekripsi, jadi header dan body-nya tidak terlihat, hanya metadata. Sertifikat HttpSapsan belum diinstal di ponsel ini, jadi aplikasi tidak memercayainya; host juga mungkin ada di daftar pengecualian.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'Koneksi TLS ini diteruskan tanpa dekripsi, jadi header dan body-nya tidak terlihat, hanya metadata. Biasanya aplikasi tidak memercayai sertifikat pengguna; aplikasi juga mungkin menerapkan pinning sertifikat, atau host ada di daftar pengecualian.';

  @override
  String get notDecryptedTlsNotHttp =>
      'Koneksi berhasil didekripsi, tetapi tidak membawa HTTP (misalnya notifikasi push atau MQTT), jadi tidak ada header yang dapat ditampilkan. Jika tidak ada data yang dikirim dari kedua arah, aplikasi menutupnya tepat setelah handshake: beberapa aplikasi memeriksa sertifikat server sendiri lalu memutus koneksi.';

  @override
  String get notDecryptedTcp =>
      'Ini koneksi TCP biasa, bukan HTTP: hanya ukurannya yang dicatat.';

  @override
  String flowErrorCertMissing(String r) {
    return 'Aplikasi menolak sertifikat HttpSapsan$r: sertifikat belum diinstal di ponsel ini, jadi tidak ada aplikasi yang memercayainya. Instal di layar \"Sertifikat\". Kini host diteruskan tanpa dekripsi, hanya metadata.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'Aplikasi menolak sertifikat HttpSapsan$r meskipun sertifikat ada di penyimpanan sistem: kemungkinan besar aplikasi menerapkan pinning sertifikat. Kini host diteruskan tanpa dekripsi, hanya metadata.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'Aplikasi menolak sertifikat HttpSapsan$r: sejak Android 17, penyimpanan sistem saja tidak cukup. Pasang sertifikat sekali lagi, dan HttpSapsan menambahkan yang kurang. Untuk saat ini host diteruskan tanpa dekripsi, hanya metadata.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'Aplikasi tidak memercayai sertifikat HttpSapsan$r di penyimpanan pengguna. Sejak Android 7 sebagian besar aplikasi hanya memercayai sertifikat sistem kecuali mengizinkan sertifikat pengguna; sebagian juga menerapkan pinning. Kini host diteruskan tanpa dekripsi, hanya metadata.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'Aplikasi menutup koneksi saat handshake TLS$r tanpa menolak sertifikat. Browser sering membatalkan permintaan dengan cara ini; jika aplikasi terus melakukannya di host ini, host akan diteruskan tanpa dekripsi.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Tidak dapat menjangkau server:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Error koneksi ke server:$rest';
  }

  @override
  String get flowErrorTimeout => 'Waktu koneksi habis';

  @override
  String storeName(String n) {
    return 'Nama di penyimpanan sistem: $n';
  }

  @override
  String get userStore => 'Pengguna';

  @override
  String get systemStore => 'Sistem';

  @override
  String get trustedYes => 'dipercaya';

  @override
  String get trustedNo => 'tidak';

  @override
  String get certIntro =>
      'Sertifikat dibuat di ponsel ini; kuncinya tidak pernah keluar dari ponsel. Aplikasi didekripsi melalui HttpSapsan hanya jika memercayai sertifikat ini.';

  @override
  String get withRoot => 'Dengan root (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Menunggu pengelola root…';

  @override
  String get rootGranted =>
      'Akses root diberikan. Sertifikat masuk ke penyimpanan sistem (semua aplikasi) dan penyimpanan pengguna (Chrome).';

  @override
  String get rootPresent =>
      'Ada su di ponsel ini, tetapi HttpSapsan belum memiliki akses root. Ketuk tombol dan izinkan HttpSapsan di pengelola root.';

  @override
  String get rootDenied =>
      'Akses root tidak diberikan: ditolak, tidak dijawab tepat waktu, atau su tidak berfungsi di perangkat ini (seperti di emulator). Izinkan HttpSapsan di pengelola root lalu coba lagi.';

  @override
  String get rootMissing =>
      'Root tidak ditemukan. KernelSU dan APatch menyembunyikan su dari aplikasi yang tidak diizinkan: izinkan HttpSapsan di pengelola root terlebih dahulu. Dengan Magisk, keluarkan HttpSapsan dari DenyList. Lalu ketuk tombol.';

  @override
  String get rootStillMissing =>
      'Tidak ada pengelola root yang menjawab: su tidak terlihat oleh HttpSapsan. Di KernelSU atau APatch, izinkan HttpSapsan di pengelola root; di Magisk, keluarkan dari DenyList; lalu coba lagi.';

  @override
  String get checkRootAgain => 'Periksa lagi';

  @override
  String get rootLost =>
      'Akses root tidak lagi berfungsi: su hilang atau menolak HttpSapsan.';

  @override
  String get askRoot => 'Izinkan akses root';

  @override
  String get askRootAgain => 'Coba lagi';

  @override
  String get iHaveRoot => 'Saya punya root';

  @override
  String get rootNotGranted => 'Akses root tidak diberikan.';

  @override
  String get rootAccess => 'Akses root';

  @override
  String get rootStateGrantedCa =>
      'Diberikan: sertifikat dapat dipasang di penyimpanan sistem';

  @override
  String get rootStatePresentCa =>
      'Belum diminta: diperlukan untuk memasang sertifikat di penyimpanan sistem';

  @override
  String get rootStateDenied =>
      'Tidak diberikan: izinkan HttpSapsan di pengelola root';

  @override
  String get rootStateMissing =>
      'Tidak ditemukan. KernelSU, APatch: izinkan HttpSapsan di pengelola root terlebih dahulu; Magisk: keluarkan dari DenyList';

  @override
  String get systemInstallTitle => 'Penyimpanan sistem';

  @override
  String get reinstall => 'Instal lagi';

  @override
  String get saveModuleShort => 'Modul Magisk';

  @override
  String get installNow => 'Instal sekarang';

  @override
  String get installNowHint =>
      'Langsung berlaku, termasuk untuk aplikasi yang sudah berjalan. Salinan sistem bertahan sampai reboot, salinan pengguna tetap ada.';

  @override
  String get installedUntilReboot => 'Terinstal';

  @override
  String get removeCaQuestion => 'Hapus sertifikat?';

  @override
  String get removeCaText =>
      'Sertifikat dihapus dari penyimpanan sistem dan pengguna. HTTPS semua aplikasi tidak lagi didekripsi sampai Anda menginstalnya lagi.';

  @override
  String get removeShort => 'Hapus';

  @override
  String get removedCa => 'Sertifikat dihapus';

  @override
  String moduleSaved(String p) {
    return 'Modul disimpan ke $p. Instal di aplikasi Magisk, KernelSU, atau APatch, lalu reboot.';
  }

  @override
  String get withoutRoot => 'Tanpa root';

  @override
  String get withoutRootText =>
      'Android 7 dan yang lebih baru hanya mengizinkan aplikasi memercayai sertifikat pengguna jika aplikasi mengizinkannya (build debuggable, aplikasi yang mengizinkan, Chrome). Aplikasi lain hanya menampilkan metadata: host, ukuran, dan waktu, tanpa konten.';

  @override
  String get userInstallSteps =>
      'Di Setelan: Keamanan (& privasi) › Setelan keamanan lainnya › Enkripsi & kredensial › Instal sertifikat › Sertifikat CA › Tetap instal, lalu pilih file dari Download/HttpSapsan. Jika jalurnya berbeda, cari \"Sertifikat CA\" di Setelan.';

  @override
  String get stillRefuse => 'Aplikasi yang tetap menolak';

  @override
  String get stillRefuseText =>
      'Aplikasi yang menerapkan pinning sertifikat menolak bahkan CA sistem. HttpSapsan mendeteksinya, meneruskan host lewat tunnel tanpa dekripsi agar aplikasi tetap berfungsi, dan mencantumkannya di Setelan › Host tanpa dekripsi.';

  @override
  String get newCert => 'Buat sertifikat baru';

  @override
  String get newCertQuestion => 'Buat sertifikat baru?';

  @override
  String get newCertText =>
      'Sertifikat saat ini tidak akan berfungsi lagi. Hapus sendiri di setelan Android, lalu instal yang baru.';

  @override
  String get newCertRootText =>
      'Sertifikat saat ini tidak akan berfungsi lagi dan dikeluarkan dari penyimpanan sertifikat. Setelah itu instal yang baru.';

  @override
  String get cancel => 'Batal';

  @override
  String get leaveEditTitle => 'Buang perubahan?';

  @override
  String get leaveEditText => 'Yang Anda ubah di sini belum disimpan.';

  @override
  String get leaveEditStay => 'Lanjut mengedit';

  @override
  String get leaveEditLeave => 'Buang';

  @override
  String get makeNew => 'Buat baru';

  @override
  String get newCertDone => 'Sertifikat baru dibuat';

  @override
  String get searchApps => 'Cari aplikasi';

  @override
  String get debuggable => 'debuggable';

  @override
  String get language => 'Bahasa';

  @override
  String get languageSystem => 'Sesuai ponsel';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get themeWarm => 'Gelap hangat';

  @override
  String get themeDracula => 'Dracula';

  @override
  String get blur => 'Buram';

  @override
  String get blurText =>
      'Isi yang lewat di bawah bilah menjadi buram. Matikan jika guliran tersendat';

  @override
  String get floating => 'Jendela mengambang';

  @override
  String get holdNotify => 'Putuskan di notifikasi';

  @override
  String get holdNotifyText =>
      'Permintaan yang ditahan muncul di atas aplikasi apa pun dengan Loloskan, Tolak, dan Edit, bukan di jendela mengambang.';

  @override
  String get holdNotifyBlocked =>
      'Notifikasi tidak bisa muncul sekarang: dimatikan untuk HttpSapsan, atau mode Jangan Ganggu aktif.';

  @override
  String get holdNotifyBlockedFloating =>
      'Sementara itu, jendela mengambang yang dipakai.';

  @override
  String get floatingText =>
      'Jika Anda keluar selama penangkapan, HttpSapsan tetap ada di jendela kecil dengan daftar permintaan secara langsung.';

  @override
  String get shrink => 'Kecilkan ke jendela mengambang';

  @override
  String get deleted => 'Dihapus';

  @override
  String get decryptHttps => 'Dekripsi HTTPS';

  @override
  String get decryptHttpsText =>
      'Nonaktif: setiap koneksi TLS hanya dicantumkan, tidak dibuka';

  @override
  String get autoBypass => 'Kecualikan host yang menolak sertifikat';

  @override
  String get autoBypassText =>
      'Aplikasi tetap berfungsi; host hanya menampilkan metadata';

  @override
  String get blockQuic => 'Blokir QUIC (HTTP/3)';

  @override
  String get blockQuicText =>
      'Aplikasi beralih ke HTTP/2 lewat TCP, yang dapat didekripsi';

  @override
  String get privateDnsNote =>
      'DNS Pribadi aktif: beberapa host mungkin tetap terenkripsi';

  @override
  String get timeSend => 'Mengirim';

  @override
  String get timeWait => 'Menunggu server';

  @override
  String get timeReceive => 'Menerima';

  @override
  String get connReused => 'Koneksi sudah terbuka';

  @override
  String get keepHistory => 'Simpan permintaan';

  @override
  String get keepHistoryText => 'Hingga 7 hari, hanya di ponsel ini';

  @override
  String get insecure => 'Terima sertifikat server apa pun';

  @override
  String get insecureText =>
      'Untuk server dengan sertifikat yang ditandatangani sendiri. Menyembunyikan MITM sungguhan.';

  @override
  String bodyLimit(int mb) {
    return 'Body disimpan per permintaan: $mb MB';
  }

  @override
  String get undecryptedHosts => 'Host tanpa dekripsi';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'Dalam daftar: $n · Otomatis: $auto';
  }

  @override
  String get advancedSettings => 'Lanjutan';

  @override
  String get insecureOn => 'Sertifikat server apa pun diterima';

  @override
  String get neverDecrypt => 'Jangan pernah dekripsi host ini';

  @override
  String get bypassHelper => 'Satu per baris, * cocok dengan apa saja';

  @override
  String autoBypassed(int n) {
    return 'Host yang dikecualikan otomatis ($n)';
  }

  @override
  String get autoBypassedText =>
      'Aplikasi menolak sertifikat untuk host ini. Daftar ini berlaku sampai sertifikat diinstal atau diganti; reset untuk mencoba lagi sekarang.';

  @override
  String get resetAll => 'Reset semua';

  @override
  String get done => 'Selesai';

  @override
  String get unitB => 'B';

  @override
  String get unitKB => 'KB';

  @override
  String get unitMB => 'MB';

  @override
  String get unitMs => 'md';

  @override
  String get unitS => 'dtk';

  @override
  String get saveAsFile => 'Simpan sebagai file';

  @override
  String get bodyParts => 'Bagian';

  @override
  String binaryBody(String size) {
    return 'Body biner, $size';
  }

  @override
  String get binaryBodySent =>
      'Dikirim apa adanya, byte demi byte. Hapus untuk mengetik body teks.';

  @override
  String savedTruncated(String p, String size) {
    return 'Disimpan ke $p. Body terpotong pada batas ukuran: hanya $size pertama yang disimpan.';
  }

  @override
  String get savePart => 'Simpan';

  @override
  String get bodyModeRaw => 'Mentah';

  @override
  String get bodyModeMultipart => 'Formulir (multipart)';

  @override
  String get pickFile => 'Pilih file';

  @override
  String get replaceFile => 'Ganti file';

  @override
  String get removeFile => 'Hapus file';

  @override
  String fileTooLarge(String size) {
    return 'File lebih besar dari $size: tidak bisa dipakai sebagai body.';
  }

  @override
  String get fileReadFailed => 'File tidak bisa dibaca.';

  @override
  String get formTextField => 'Kolom teks';

  @override
  String get formFileField => 'Kolom file';

  @override
  String get formNoFile => 'Belum ada file dipilih';

  @override
  String get formUnnamedFile => 'File tanpa nama';

  @override
  String get formEmpty =>
      'Belum ada kolom. Tambahkan kolom teks atau kolom file.';

  @override
  String get formRemoveField => 'Hapus kolom';

  @override
  String get interceptTitle => 'Intersepsi';

  @override
  String get interceptRulesMenu => 'Aturan intersepsi';

  @override
  String get interceptToggle => 'Intersepsi';

  @override
  String get interceptOffText =>
      'Tahan permintaan yang cocok dengan aturan sampai Anda memutuskan di sini atau di browser komputer';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Aktif: $n aturan menahan permintaan',
      zero: 'Aktif, tetapi tidak ada aturan yang menahan apa pun',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Menahan sejak permintaan pertama setelah “Mulai”. “Berhenti” mematikannya.';

  @override
  String get interceptShieldTooltip => 'Intersepsi aktif';

  @override
  String get interceptNoDecider =>
      'Intersepsi aktif, tetapi jendela mengambang dan mode desktop mati. Begitu Anda keluar dari HttpSapsan, tidak ada yang bisa memutuskan, jadi permintaan lewat tanpa ditahan.';

  @override
  String get interceptOpenDesktop => 'Mode desktop';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n permintaan ditahan',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Ketuk permintaan untuk memutuskan, atau loloskan semuanya tanpa perubahan.';

  @override
  String get interceptReleaseAll => 'Loloskan semua';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n permintaan diloloskan',
      zero: 'Tidak ada yang ditahan',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'Permintaan yang ditahan muncul di atas bagian Lalu lintas. Loloskan, edit, atau tolak di sini, di jendela mengambang, atau di halaman web komputer (mode desktop). Permintaan hanya ditahan selama salah satunya terbuka.';

  @override
  String get interceptQuicNote =>
      'Selama intersepsi aktif, QUIC (HTTP/3) diblokir sehingga aplikasi beralih ke HTTP/2 atau HTTP/1.1 yang bisa ditahan.';

  @override
  String get interceptRules => 'Aturan';

  @override
  String get interceptNoRules =>
      'Belum ada aturan. Tanpa aturan yang mengintersepsi, tidak ada yang ditahan.';

  @override
  String get interceptAddRule => 'Tambah aturan';

  @override
  String get interceptTimer => 'Waktu untuk memutuskan';

  @override
  String interceptSeconds(int n) {
    return '$n dtk';
  }

  @override
  String get interceptTimerText =>
      'Aplikasi biasanya menunggu respons selama 10 hingga 30 detik.';

  @override
  String get interceptAutoAction => 'Saat waktu habis';

  @override
  String get interceptAutoForward => 'Loloskan tanpa perubahan';

  @override
  String get interceptAutoSynthetic => 'Tolak dengan 502 Bad Gateway';

  @override
  String get interceptAutoSyntheticText =>
      'Aplikasi menerima galat dari HttpSapsan, server tidak menerima apa pun';

  @override
  String get interceptAutoAbort => 'Putuskan koneksi';

  @override
  String get interceptAutoAbortText =>
      'Aplikasi melihat koneksi terputus dan mungkin mengirim ulang permintaan';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'Paling banyak $held permintaan ditahan sekaligus, $perAppHost per aplikasi dan host, dengan isi hingga $mb MB. Sisanya lewat tanpa menunggu.';
  }

  @override
  String get interceptNewRule => 'Aturan baru';

  @override
  String get interceptEditRule => 'Aturan';

  @override
  String get interceptActionHold => 'Intersepsi';

  @override
  String get interceptActionSkip => 'Jangan intersepsi';

  @override
  String get interceptActionHoldText =>
      'Permintaan yang cocok menunggu keputusan Anda.';

  @override
  String get interceptActionSkipText =>
      'Permintaan yang cocok tidak pernah ditahan, apa pun kata aturan lain.';

  @override
  String get interceptApp => 'Aplikasi';

  @override
  String get interceptAnyApp => 'Aplikasi apa pun';

  @override
  String get interceptAppPackageHint => 'Paket, mis. com.example.app';

  @override
  String get interceptAddPackage => 'Tambah paket';

  @override
  String get interceptHost => 'Host';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Beberapa dipisahkan koma. Kosong: host apa pun. *.example.com mencakup subdomain, tetapi tidak example.com itu sendiri.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'Bukan host: $hosts. Masukkan nama seperti api.example.com, tanpa https:// dan jalur; port setelah titik dua.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'Bukan host: $hosts. Masukkan nama seperti api.example.com, tanpa https:// dan jalur.';
  }

  @override
  String get interceptAnyHost => 'host apa pun';

  @override
  String get interceptPath => 'Jalur';

  @override
  String get interceptPathPrefix => 'Diawali dengan';

  @override
  String get interceptPathGlob => 'Mask dengan *';

  @override
  String get interceptPathHelp =>
      'Kosong: jalur apa pun. Awalan dibandingkan bersama string kueri.';

  @override
  String get interceptPathPrefixStar =>
      '\"Diawali dengan\" membandingkan teks apa adanya, termasuk *. Untuk mask, pilih \"Mask dengan *\".';

  @override
  String get interceptMethods => 'Metode';

  @override
  String get interceptAnyMethod => 'Tidak ada yang dipilih: metode apa pun.';

  @override
  String get interceptHttpsOnly => 'Hanya HTTPS';

  @override
  String get interceptHttpsOnlyText =>
      'Aturan ini tidak menahan permintaan HTTP biasa';

  @override
  String get interceptSave => 'Simpan';

  @override
  String get interceptDeleteRule => 'Hapus aturan';

  @override
  String get interceptRuleDeleted => 'Aturan dihapus';

  @override
  String heldSection(int n) {
    return 'Ditahan ($n)';
  }

  @override
  String get heldBadge => 'Ditahan';

  @override
  String get heldForward => 'Loloskan';

  @override
  String get heldDrop => 'Tolak';

  @override
  String get heldDropHint =>
      'Tolak: aplikasi menerima 502 Bad Gateway, server tidak menerima apa pun';

  @override
  String get heldEdit => 'Edit';

  @override
  String get heldEditForward => 'Edit dan loloskan';

  @override
  String get heldForwardUnchanged => 'Loloskan tanpa perubahan';

  @override
  String heldExtend(int n) {
    return '+$n dtk';
  }

  @override
  String get heldExtendHint =>
      'Aplikasi bisa berhenti menunggu lebih cepat: OkHttp biasanya menunggu 10 dtk';

  @override
  String get heldSkipHost => 'Jangan tahan host ini';

  @override
  String get heldSkipPath => 'Jangan tahan jalur ini';

  @override
  String get heldCopyToComposer => 'Buka salinan di editor';

  @override
  String get heldMore => 'Tindakan lain';

  @override
  String heldAutoForwardIn(int n) {
    return 'Lolos sendiri dalam $n dtk';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Ditolak sendiri dalam $n dtk';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'Koneksi diputus dalam $n dtk';
  }

  @override
  String get heldSendAnyway => 'Tetap kirim';

  @override
  String get heldSendCopy => 'Kirim salinan';

  @override
  String get heldGoneText =>
      'Aplikasi berhenti menunggu, jadi permintaan tidak sampai ke server. HttpSapsan bisa mengirimnya sendiri; jawabannya muncul di daftar.';

  @override
  String get heldTruncatedTitle => 'Body terpotong';

  @override
  String get heldTruncatedText =>
      'Hanya awal body yang disimpan (batas body di Setelan), dan permintaan lengkapnya hilang bersama aplikasi. Server akan menerima body yang terpotong.';

  @override
  String get heldSendTruncated => 'Kirim terpotong';

  @override
  String get heldOutcomeForwarded => 'Diloloskan tanpa perubahan';

  @override
  String get heldOutcomeModified => 'Diedit dan diloloskan';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Ditolak: aplikasi menerima $status';
  }

  @override
  String get heldOutcomeAborted => 'Koneksi diputus';

  @override
  String get heldOutcomeAutoForwarded =>
      'Waktu habis: diloloskan tanpa perubahan';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'Waktu habis: ditolak, aplikasi menerima $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'Waktu habis: koneksi diputus';

  @override
  String get heldOutcomeGone => 'Aplikasi sudah tidak menunggu';

  @override
  String get heldOutcomeReleased => 'Diloloskan tanpa keputusan';

  @override
  String get heldDecidedWeb => 'Diputuskan di halaman web';

  @override
  String get heldDecidedPhone => 'Diputuskan di ponsel';

  @override
  String heldInvalid(String error) {
    return 'Tidak diterima: $error';
  }

  @override
  String get heldErrUrlSpaces => 'alamat berisi spasi atau karakter kontrol';

  @override
  String get heldErrOnlyPath =>
      'hanya path dan parameter yang dapat diubah: skema, host, dan port tetap';

  @override
  String heldErrHeaderValue(String name) {
    return 'nilai header $name berisi baris baru atau karakter yang tidak diizinkan';
  }

  @override
  String get heldNotHeld => 'Permintaan ini sudah tidak ditahan';

  @override
  String notJson(int line) {
    return 'Ini bukan JSON: periksa baris $line.';
  }

  @override
  String get rowNoName => 'Tanpa nama, ini tidak dikirim dan tidak disimpan.';

  @override
  String get urlWrong => 'Alamat permintaan salah. Periksa kembali.';

  @override
  String requestNotSent(String error) {
    return 'Permintaan tidak terkirim: $error';
  }

  @override
  String get bodyNotSaved => 'File tidak bisa disimpan.';

  @override
  String interceptReleaseFailed(String error) {
    return 'Permintaan tidak bisa diloloskan: $error';
  }

  @override
  String get heldEditsKept =>
      'Perubahan Anda tidak ikut terkirim. Perubahan itu masih ada di sini: Anda bisa mengirimnya sebagai salinan.';

  @override
  String get collVarNameFixed =>
      'Permintaan memakai nama ini. Nama bisa diubah di variabel koleksi.';

  @override
  String heldRuleAdded(String what) {
    return 'Aturan ditambahkan: $what tidak ditahan lagi';
  }

  @override
  String get icClientGone =>
      'Aplikasi berhenti menunggu saat permintaan ditahan; permintaan tidak dikirim';

  @override
  String get icRepeatAborted =>
      'Dibatalkan oleh HttpSapsan: permintaan yang sama baru saja dibatalkan';

  @override
  String get icStoppedBefore =>
      'Penangkapan berhenti sebelum permintaan sempat ditahan; permintaan tidak dikirim';

  @override
  String get icAborted =>
      'Dibatalkan oleh penahanan HttpSapsan: permintaan tidak dikirim';

  @override
  String get icStoppedHeld =>
      'Penangkapan berhenti saat permintaan ditahan; permintaan tidak dikirim';

  @override
  String get mocksMenu => 'Mock dan penulisan ulang';

  @override
  String get mocksTitle => 'Mock dan penulisan ulang';

  @override
  String get mocksToggle => 'Mock aktif';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n aturan aktif',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'Aktif, tetapi tidak ada aturan yang aktif';

  @override
  String get mocksOffText => 'Nonaktif: tidak ada aturan yang mengubah apa pun';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mock aktif: $n aturan',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Menjawab menggantikan server, atau mengubah permintaan dan respons secara otomatis tanpa menahannya';

  @override
  String get mocksStayOnNote =>
      'Aturan bekerja sendiri dan, tidak seperti intersepsi, tetap aktif antar perekaman. Matikan di sini setelah selesai.';

  @override
  String get mocksOrderNote =>
      'Aturan diterapkan sesuai urutan daftar: dari tiap jenis, aturan aktif pertama yang cocok. Seret untuk mengubah urutan.';

  @override
  String get mocksBypassNote =>
      'Aturan tidak menyentuh lalu lintas HttpSapsan sendiri maupun host yang lewat tanpa didekripsi (bypass).';

  @override
  String get mocksRules => 'Aturan';

  @override
  String get mocksNoRules => 'Belum ada aturan.';

  @override
  String get mockAddRule => 'Tambah aturan';

  @override
  String get mockExport => 'Ekspor aturan';

  @override
  String get mockImport => 'Impor aturan';

  @override
  String get mockResetHits => 'Atur ulang penghitung';

  @override
  String get mockImportTitle => 'Impor aturan';

  @override
  String mockImportText(String name) {
    return 'Tambahkan aturan dari $name setelah aturan yang ada, atau ganti semua aturan dengannya?';
  }

  @override
  String get mockImportAppend => 'Tambahkan';

  @override
  String get mockImportReplace => 'Ganti semua';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n aturan diimpor',
      zero: 'Tidak ada aturan yang diimpor',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n aturan menjawab dengan file yang tidak ada di ponsel ini. Aturan itu dinonaktifkan: buka masing-masing dan pilih file-nya lagi.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson => 'Bukan file aturan (diharapkan JSON).';

  @override
  String get mockGotIt => 'OK';

  @override
  String get mockActionMock => 'Tiru respons';

  @override
  String get mockActionMockText =>
      'HttpSapsan menjawab sendiri; server tidak dipanggil.';

  @override
  String get mockActionRewriteResponse => 'Tulis ulang respons';

  @override
  String get mockActionRewriteResponseText =>
      'Permintaan dikirim ke server; status, header, atau body diubah saat kembali.';

  @override
  String get mockActionRewriteRequest => 'Tulis ulang permintaan';

  @override
  String get mockActionRewriteRequestText =>
      'Metode, path, parameter, header, atau body diubah sebelum dikirim.';

  @override
  String get mockNewRule => 'Aturan baru';

  @override
  String get mockEditRule => 'Ubah aturan';

  @override
  String get mockDeleteRule => 'Hapus aturan';

  @override
  String get mockRuleDeleted => 'Aturan dihapus';

  @override
  String get mockDeleteTitle => 'Hapus aturan?';

  @override
  String mockDeleteFileText(String name) {
    return 'File body $name ikut dihapus. Tindakan ini tidak bisa dibatalkan.';
  }

  @override
  String mockRuleGone(int id) {
    return 'Aturan #$id sudah tidak ada';
  }

  @override
  String get mockName => 'Nama';

  @override
  String get mockNameHint => 'Opsional, untuk daftar';

  @override
  String get mockMatchHeading => 'Permintaan mana';

  @override
  String get mockQueryMatch => 'Parameter kueri';

  @override
  String get mockQueryMatchHelp =>
      'Opsional. Nilai kosong: nilai apa pun. * cocok dengan teks apa pun.';

  @override
  String get mockQueryNameNeeded => 'Masukkan nama parameter.';

  @override
  String get mockMatchesAll =>
      'Tidak ada aplikasi, host, atau path: aturan berlaku untuk semua permintaan yang didekripsi.';

  @override
  String get mockResponseHeading => 'Respons';

  @override
  String get mockRequestHeading => 'Permintaan';

  @override
  String get mockStatus => 'Status';

  @override
  String get mockStatusKeep => 'Seperti dari server';

  @override
  String get mockStatusHelpMock => '200 sampai 599. Kosong: 200.';

  @override
  String get mockStatusHelpRewrite =>
      '200 sampai 599. Kosong: status dari server tetap.';

  @override
  String get mockStatusRange => 'Status dari 200 sampai 599.';

  @override
  String get mockMethod => 'Metode';

  @override
  String get mockKeep => 'Tidak diubah';

  @override
  String get mockMethodInvalid => 'Metode tidak valid.';

  @override
  String get mockNewPath => 'Path';

  @override
  String get mockNewPathHelp =>
      'Path baru dari /, tanpa kueri. Kosong: tidak diubah.';

  @override
  String get mockNewPathInvalid =>
      'Mulai dengan /, tanpa ?, #, spasi, tanda kutip, kurung kurawal, < > [ ] | \\ ^ `, atau karakter non-Latin (kodekan dengan %).';

  @override
  String get mockQueryOps => 'Parameter kueri';

  @override
  String get mockHeaders => 'Header';

  @override
  String get mockHeaderOps => 'Perubahan header';

  @override
  String get mockHeadersHelp =>
      'Content-Length diatur dari body. Tanpa Content-Type, jenisnya dikenali dari teks atau file.';

  @override
  String get mockHttpsOnlyText =>
      'Permintaan HTTP biasa tidak cocok dengan aturan ini';

  @override
  String get mockResponseBodyHint => 'Body respons';

  @override
  String get mockAddHeader => 'Tambah header';

  @override
  String get mockAddParam => 'Tambah parameter';

  @override
  String get mockRemoveRow => 'Hapus';

  @override
  String get mockOpSet => 'Atur';

  @override
  String get mockOpAdd => 'Tambah';

  @override
  String get mockOpRemove => 'Hapus';

  @override
  String mockHeaderInvalid(String name) {
    return 'Bukan nama header: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return '$name diatur oleh HttpSapsan dan tidak bisa diubah.';
  }

  @override
  String get mockValueBreak => 'Nilai tidak boleh berisi baris baru.';

  @override
  String get mockQueryInvalid =>
      'Parameter tidak boleh berisi karakter kontrol.';

  @override
  String get mockBodyNone => 'Kosong';

  @override
  String get mockBodyInline => 'Teks';

  @override
  String get mockBodyFile => 'File';

  @override
  String get mockBodyFindReplace => 'Cari dan ganti';

  @override
  String get mockBodyNoneHelp => 'Respons tanpa body.';

  @override
  String get mockBodyKeepHelp => 'Body dikirim apa adanya.';

  @override
  String mockInlineHelp(String size) {
    return '$size dari 1 MB. Untuk body lebih besar, pilih File.';
  }

  @override
  String get mockInlineTooLarge =>
      'Lebih dari 1 MB: pilih File untuk body sebesar ini.';

  @override
  String mockBodyBinary(String size) {
    return 'Body biner, $size';
  }

  @override
  String get mockClear => 'Hapus';

  @override
  String get mockFileNone => 'Belum ada file yang dipilih';

  @override
  String get mockPickFile => 'Pilih file';

  @override
  String get mockReplaceFile => 'Pilih yang lain';

  @override
  String get mockFileHelp =>
      'Hingga 100 MB. File disalin ke HttpSapsan, jadi aturan tetap berfungsi meski file asli dihapus. File dikirim dari disk, bukan dari memori.';

  @override
  String get mockFileTooLarge => 'File lebih dari 100 MB.';

  @override
  String get mockFilesFull =>
      'File body sudah memakai 1 GB. Hapus dulu aturan yang memakai file.';

  @override
  String mockFileFailed(String error) {
    return 'File tidak dapat disalin: $error';
  }

  @override
  String get mockFind => 'Cari';

  @override
  String get mockReplaceWith => 'Ganti dengan';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Abaikan huruf besar/kecil';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 menyisipkan grup yang ditemukan.';

  @override
  String get mockAddPair => 'Tambah pasangan';

  @override
  String get mockFindEmpty => 'Masukkan teks yang dicari.';

  @override
  String mockTooManyPairs(int n) {
    return 'Paling banyak $n pasangan.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Pasangan diterapkan berurutan pada body yang sudah didekompresi (gzip, br, dan lainnya) hingga 16 MB; hasilnya dikirim tanpa kompresi. Jika tidak ada yang ditemukan, body dikirim seperti semula.';

  @override
  String get mockDelay => 'Penundaan';

  @override
  String get mockNoDelay => 'Tidak ada';

  @override
  String get mockDelayHelp => 'Menahan respons hingga 60 dtk: jaringan lambat.';

  @override
  String get mockWarnSwitchOff =>
      'Mock nonaktif: aturan disimpan, tetapi tidak berbuat apa-apa sampai mock diaktifkan.';

  @override
  String get mockWarnOwnApp =>
      'Lalu lintas HttpSapsan sendiri tidak pernah diubah: aturan ini tidak akan pernah berlaku.';

  @override
  String get mockWarnNotCaptured =>
      'Tidak satu pun aplikasi pada aturan ini sedang direkam: aturan berlaku setelah salah satunya direkam.';

  @override
  String mockWarnBypass(String hosts) {
    return 'Di sebagian atau semua aplikasi, host ini diteruskan tanpa dekripsi (pengecualian), jadi aturan tidak berlaku di sana: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Diterapkan $n kali',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Belum pernah diterapkan';

  @override
  String mockShadowed(String name) {
    return 'Tidak berpengaruh: “$name” diterapkan lebih dulu pada permintaan yang sama';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Tidak berpengaruh: mock “$name” menjawab permintaan ini';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n header',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n parameter',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Pakai jenis dari file: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n penggantian',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'tanpa body';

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
    return 'tunda $time';
  }

  @override
  String get mockTag => 'Mock';

  @override
  String get rewrittenTag => 'Ditulis ulang';

  @override
  String get mockFromResponse => 'Buat mock dari respons ini';

  @override
  String get mockFromRequest => 'Buat mock';

  @override
  String get mockTraceTitle => 'Aturan mock';

  @override
  String mockTraceAnswered(String rule) {
    return 'Dijawab oleh aturan $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Respons ditulis ulang oleh aturan $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Permintaan ditulis ulang oleh aturan $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'Server menjawab $status';
  }

  @override
  String get mockTraceBodyChanged => 'Body diubah.';

  @override
  String mockTraceDelay(String time) {
    return 'Ditunda $time';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'Aturan $rule cocok tetapi dilewati: $reason';
  }

  @override
  String get mockTraceOriginalRequest => 'Permintaan seperti dikirim aplikasi';

  @override
  String get mockTraceOriginalHeaders => 'Header seperti dikirim server';

  @override
  String get mockSkipTooLarge => 'body lebih dari 16 MB';

  @override
  String get mockSkipSlow => 'body datang terlalu lambat';

  @override
  String get mockSkipStreaming => 'sebuah stream (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'body tidak dapat didekompresi';

  @override
  String get mockSkipFileMissing => 'file body tidak ada';

  @override
  String get mockSkipClientBody => 'body permintaan tidak dapat dibaca';

  @override
  String get mockErrFileMissing => 'File body tidak ada; pilih lagi.';

  @override
  String get mockErrNoFlow => 'Permintaan sudah tidak ada di daftar.';

  @override
  String get mockErrNoResponse =>
      'Permintaan tidak punya respons untuk disalin.';

  @override
  String get mockErrNotEnded => 'Respons belum selesai.';

  @override
  String get mockErrTruncated =>
      'Body respons terpotong pada batas perekaman, jadi tidak bisa disalin utuh.';

  @override
  String get mockErrUndecodable => 'Body respons tidak dapat didekompresi.';

  @override
  String mockErrRegex(String detail) {
    return 'Ekspresi reguler tidak valid: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'Paling banyak $n aturan.';
  }

  @override
  String get mockSkipBadUrl => 'URL baru tidak dapat disusun';

  @override
  String get mockErrReplaceLong => 'Teks cari atau ganti lebih dari 64 KB.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Body teks semua aturan bersama-sama memakai lebih dari $max MB. Simpan yang besar sebagai file.';
  }

  @override
  String get welcomeTitle => 'Selamat datang di HttpSapsan!';

  @override
  String get welcomeAll => 'Ke mana mereka terhubung';

  @override
  String get welcomeAllText =>
      'Pilih aplikasi, lalu lihat server mana yang dihubunginya, kapan, dan berapa banyak datanya.';

  @override
  String get welcomeContentText =>
      'Biasanya terenkripsi. Untuk membaca isinya diperlukan sertifikat, dan kami akan menunjukkan cara memasangnya.';

  @override
  String get welcomeMetaText =>
      'Sebagian aplikasi tidak memercayai sertifikat seperti ini. Isinya tidak akan terbuka, tetapi koneksinya tetap terlihat.';

  @override
  String get welcomeRootText => 'Dengan root jumlahnya jauh lebih sedikit.';

  @override
  String get welcomeVpn => 'Data Anda tetap milik Anda';

  @override
  String get welcomeVpnText =>
      'Untuk melihat lalu lintas, HttpSapsan menyalakan VPN langsung di ponsel ini. Hanya aplikasi pilihan Anda yang melewatinya, dan hanya setelah Anda menekan Mulai. HttpSapsan membaca dan merekam lalu lintasnya, lalu meneruskannya ke server aplikasi itu. Hasil tangkapan tidak dikirim ke pengembang HttpSapsan. Rekaman tetap di ponsel dan sampai ke komputer hanya jika Anda sendiri mengaktifkan mode desktop.';

  @override
  String get agree => 'Setuju';

  @override
  String get caSave => 'Simpan sertifikat';

  @override
  String get caInstall => 'Pasang di Setelan';

  @override
  String get caPick =>
      'Terakhir, pilih file yang disimpan di Download/HttpSapsan. Saat Anda kembali, layar ini diperbarui sendiri.';

  @override
  String caOtherPath(String label) {
    return 'Tidak ada? Cari “$label” di Setelan.';
  }

  @override
  String get caNeedsLock =>
      'Ponsel ini tidak memiliki kunci layar. Android mungkin meminta Anda mengaturnya terlebih dahulu.';

  @override
  String get caUserDone =>
      'Browser, build debug Anda, dan aplikasi lain yang menerima sertifikat ini didekripsi. Sisanya tampil sebagai “hanya metadata”.';

  @override
  String get caInstallTitle => 'Pasang sertifikat';

  @override
  String get oldCaTitle => 'Hapus sertifikat lama';

  @override
  String oldCaText(String name) {
    return '“$name” tidak berlaku lagi, tetapi masih ada di antara sertifikat pengguna. Buka dan hapus.';
  }

  @override
  String get openCerts => 'Buka sertifikat';

  @override
  String get ownApp => 'Aplikasi Anda sendiri';

  @override
  String get ownAppText =>
      'Izinkan sertifikat pengguna di build debug-nya, dan permintaannya didekripsi tanpa root. Build release tidak berubah.';

  @override
  String get ownAppHave =>
      'Jika aplikasi sudah punya file ini, tambahkan hanya blok debug-overrides.';

  @override
  String get ownAppPins =>
      'Jika aplikasi mem-pin sertifikat di kode (CertificatePinner di OkHttp), matikan di build debug.';

  @override
  String get ownAppFlutter =>
      'Flutter: Dart tidak membaca file ini. Sertakan sertifikat yang disimpan di build debug dan berikan ke SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'Cara mengizinkan';

  @override
  String get firefoxSteps =>
      'Di Firefox, buka Setelan, Tentang Firefox, ketuk logo lima kali, lalu aktifkan “Use third party CA certificates” di setelan rahasia.';

  @override
  String get newRequest => 'Permintaan baru';

  @override
  String get urlNeeded => 'Masukkan alamat permintaan.';

  @override
  String get importCurl => 'Impor cURL';

  @override
  String get curlImported => 'Permintaan diisi dari cURL.';

  @override
  String curlIgnored(String options) {
    return 'Tidak disertakan: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Pilih lagi di ponsel: $files.';
  }

  @override
  String get curlReplaces => 'Isian saat ini akan diganti.';

  @override
  String get curlNotCurl => 'Ini bukan perintah curl.';

  @override
  String get curlNoUrl => 'Perintah tidak berisi alamat.';

  @override
  String get curlUnclosedQuote =>
      'Ada tanda kutip yang belum ditutup: mungkin perintah hanya tersalin sebagian.';

  @override
  String get curlFill => 'Isi';

  @override
  String get collections => 'Koleksi';

  @override
  String get collEmptyTitle => 'Belum ada koleksi';

  @override
  String get collEmptyText =>
      'Simpan permintaan di sini untuk dikirim lagi nanti, atau impor koleksi Postman.';

  @override
  String get collNew => 'Koleksi baru';

  @override
  String get collName => 'Nama koleksi';

  @override
  String get collImport => 'Impor';

  @override
  String get collExport => 'Ekspor untuk Postman';

  @override
  String get collRename => 'Ganti nama';

  @override
  String get collCreate => 'Buat';

  @override
  String collDeleteTitle(String name) {
    return 'Hapus “$name”?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Koleksi beserta $n permintaan di dalamnya dihapus dari ponsel. Tindakan ini tidak dapat dibatalkan.',
      zero: 'Koleksi kosong ini dihapus dari ponsel. Tindakan ini tidak dapat dibatalkan.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Folder beserta $n permintaan di dalamnya dihapus dari koleksi. Tindakan ini tidak dapat dibatalkan.',
      zero: 'Folder kosong ini dihapus dari koleksi. Tindakan ini tidak dapat dibatalkan.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'Permintaan ini dihapus dari koleksi. Tindakan ini tidak dapat dibatalkan.';

  @override
  String collImported(String name, String requests) {
    return '“$name” diimpor: $requests';
  }

  @override
  String get collNoRequests =>
      'Belum ada permintaan. Tekan lama permintaan di lalu lintas, lalu pilih “Simpan ke koleksi”.';

  @override
  String get collSaveTo => 'Simpan ke koleksi';

  @override
  String collSavedTo(String name) {
    return 'Disimpan ke “$name”';
  }

  @override
  String collSavedNoBody(String name) {
    return 'Disimpan ke “$name” tanpa body: body tidak terekam utuh';
  }

  @override
  String collAlreadyIn(String name) {
    return '“$name” sudah memiliki permintaan ini';
  }

  @override
  String collAllIn(String name) {
    return '“$name” sudah memiliki semua permintaan ini';
  }

  @override
  String collNoBodyN(int n) {
    return 'tanpa body lengkap: $n';
  }

  @override
  String get collFlowGone =>
      'Permintaan ini tidak ada lagi di antara yang ditangkap.';

  @override
  String get collFiles =>
      'File tidak disimpan dalam koleksi Postman: pilih lagi sebelum mengirim.';

  @override
  String get collSaved => 'Tersimpan';

  @override
  String get collVars => 'Variabel';

  @override
  String collVarsPick(String name) {
    return 'Yang dicentang menjadi variabel “$name”. Nilainya sudah diambil dari permintaan.';
  }

  @override
  String get collVarsOffer => 'Disarankan';

  @override
  String get collVarsMore => 'Bisa ditambahkan';

  @override
  String collVarsSave(int n) {
    return 'Simpan, variabel: $n';
  }

  @override
  String get collVarsNone => 'Tanpa variabel';

  @override
  String collVarInUrl(String name) {
    return '$name di URL';
  }

  @override
  String get collVarUpdate => 'akan diperbarui';

  @override
  String get collVarOld =>
      'Koleksi punya nilai lain, nilai itu akan diganti dengan ini.';

  @override
  String get collVarBefore => 'Sebelum dan sesudah';

  @override
  String get collVarSkip => 'Jangan jadikan variabel';

  @override
  String get collVarTaken => 'Nama ini sudah ada';

  @override
  String get collVarBadName => 'Nama tidak boleh berisi kurung kurawal';

  @override
  String collVarsHint(String example) {
    return 'Tulis $example dalam permintaan, nilainya dimasukkan saat dikirim.';
  }

  @override
  String get collVarsEmpty => 'Belum ada variabel';

  @override
  String get collVarAdd => 'Tambah variabel';

  @override
  String get collVarsFresh =>
      'Token kedaluwarsa? Simpan lagi host ke koleksi ini atau tempel nilai baru di sini: nilainya berubah di semua permintaan.';

  @override
  String collVarDeleteText(int n) {
    return 'Permintaan yang tidak terkirim tanpanya: $n';
  }

  @override
  String get collVarOff => 'nonaktif';

  @override
  String get collVarOn => 'Aktif';

  @override
  String get collExportTitle => 'Ekspor nilainya juga?';

  @override
  String get collExportText =>
      'Variabel bisa berisi token dan kunci. Yang tertulis di permintaan itu sendiri masuk ke berkas apa adanya.';

  @override
  String get collExportWith => 'Dengan nilai';

  @override
  String get collExportEmpty => 'Tanpa nilai';

  @override
  String collSavedVarsN(int n) {
    return 'variabel: $n';
  }

  @override
  String get collErrGone => 'Koleksi sudah tidak ada.';

  @override
  String get collErrItemGone => 'Item ini sudah tidak ada di koleksi.';

  @override
  String collErrTooMany(int n) {
    return 'Paling banyak $n koleksi. Hapus salah satu dulu.';
  }

  @override
  String collNoValue(String names) {
    return 'Tidak ada nilai untuk: $names';
  }

  @override
  String get collErrUrl => 'URL harus diawali http:// atau https://';

  @override
  String get collErrNotJson => 'Bukan file koleksi (seharusnya JSON).';

  @override
  String get collErrFormat => 'Bukan koleksi Postman berformat v2.1 atau v2.0.';

  @override
  String get collErrComplex => 'File koleksi rusak atau terlalu rumit.';

  @override
  String get collErrStorage =>
      'Tidak dapat menulis ke penyimpanan ponsel. Periksa apakah masih ada ruang kosong.';

  @override
  String collErrTooLarge(int mb) {
    return 'Ukuran koleksi paling besar $mb MB.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'Koleksi paling banyak berisi $n folder dan permintaan.';
  }

  @override
  String get welcomeIntro =>
      'Lihat apa yang dibicarakan aplikasi Anda dengan internet.';

  @override
  String get welcomeContent => 'Apa yang mereka kirim';

  @override
  String get welcomeMeta => 'Apa yang mungkin tetap tertutup';

  @override
  String get certInstall => 'Pasang sertifikat';

  @override
  String get certWhy => 'Untuk apa sertifikat ini';

  @override
  String get certWhyText =>
      'Aplikasi mengenkripsi hampir semua yang dikirimnya. Dengan sertifikat ini HttpSapsan dapat menampilkan isinya, bukan hanya alamatnya. Sertifikat dibuat di ponsel Anda, dan kuncinya tidak pernah keluar dari sini.';

  @override
  String get certByRoot => 'Pasang dengan root';

  @override
  String get certByHand => 'Pasang secara manual';

  @override
  String get certNext => 'Lanjut';

  @override
  String get certSaveText =>
      'File akan muncul di folder Download/HttpSapsan. Pada langkah berikutnya Anda memilihnya di pengaturan ponsel.';

  @override
  String certPickFile(String name) {
    return 'Pilih file $name';
  }

  @override
  String get certNotYet =>
      'Sertifikat belum terlihat. Buka pengaturan lagi dan ikuti semua langkah sampai selesai.';

  @override
  String get certDone => 'Selesai, sertifikat sudah terpasang';

  @override
  String get certDoneUser =>
      'Sekarang Anda dapat membaca isi browser dan aplikasi lain yang memercayai sertifikat ini. Aplikasi lainnya menampilkan alamat, waktu, dan ukuran.';

  @override
  String get certDoneSystem =>
      'Sekarang Anda dapat membaca isi sebagian besar aplikasi. Setelah ponsel dimulai ulang, sertifikat harus dipasang lagi. Agar tidak perlu, simpan modul Magisk di layar Sertifikat.';

  @override
  String get findings => 'Temuan keamanan';

  @override
  String get findingsText =>
      'Mencari kebocoran dan titik lemah di permintaan yang ditangkap. Tidak ada yang keluar dari ponsel.';

  @override
  String get findingsNone => 'Tidak ada temuan';

  @override
  String get findingsNoneText =>
      'Kebocoran dan titik lemah dari permintaan yang ditangkap akan muncul di sini.';

  @override
  String get findingsHigh => 'Tinggi';

  @override
  String get findingsMedium => 'Sedang';

  @override
  String get findingsLow => 'Rendah';

  @override
  String get findingsFalse => 'Salah';

  @override
  String get findingsSaveFalse => 'Simpan yang salah ke berkas';

  @override
  String get findingsNoFalse => 'Belum ada temuan yang ditandai salah';

  @override
  String get findingsOpen => 'Terbuka';

  @override
  String get findingsConfirmed => 'Terbukti';

  @override
  String get findingsNoOpen => 'Tidak ada temuan terbuka';

  @override
  String get findingsNoOpenText => 'Temuan baru akan muncul di sini.';

  @override
  String get findingsNoConfirmed => 'Belum ada temuan yang terbukti';

  @override
  String get findingsNoConfirmedText =>
      'Buka temuan dan ketuk “Terbukti” jika masalahnya nyata.';

  @override
  String get findingsNoFalseText =>
      'Buka temuan dan ketuk “Salah” jika tidak ada masalah.';

  @override
  String get finding => 'Temuan';

  @override
  String get findingCheck => 'periksa';

  @override
  String get findingConfirmed => 'Terbukti';

  @override
  String get findingFalse => 'Salah';

  @override
  String get findingWhy => 'Mengapa penting';

  @override
  String get findingFix => 'Cara memperbaiki';

  @override
  String get findingRequests => 'Permintaan dengan temuan ini';

  @override
  String get findingSave => 'Simpan';

  @override
  String get findingSaved => 'Disimpan';

  @override
  String get findingSavedText =>
      'Disimpan bersama permintaannya. Temuan tetap ada di “Temuan tersimpan” meskipun Anda menghapus lalu lintas.';

  @override
  String get findingsSaved => 'Temuan tersimpan';

  @override
  String get findingsSavedNone => 'Tidak ada temuan tersimpan';

  @override
  String get findingsSavedNoneText =>
      'Buka temuan dan ketuk “Simpan”. Temuan tetap di sini meskipun permintaan, host, atau aplikasinya sudah tidak ada.';

  @override
  String get findingUnsaveTitle => 'Hapus temuan tersimpan?';

  @override
  String get findingUnsaveText =>
      'Permintaan yang disimpan bersamanya juga dihapus.';

  @override
  String get findingRequestHeader => 'Header permintaan';

  @override
  String get findingResponseHeader => 'Header respons';

  @override
  String get riskHigh => 'Tinggi';

  @override
  String get riskMedium => 'Sedang';

  @override
  String get riskLow => 'Rendah';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n tinggi',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sedang',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n rendah',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'Aplikasi mengirim kunci rahasia $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Kunci rahasia $name di respons';
  }

  @override
  String get fdSecretWhy =>
      'Siapa pun yang melihat lalu lintas ini bisa mengambil kunci dan bertindak atas nama layanan: membaca datanya atau memakai uangnya.';

  @override
  String get fdSecretFix =>
      'Cabut kuncinya, terbitkan yang baru, dan simpan hanya di server.';

  @override
  String fdTokenElsewhere(String host) {
    return 'Token $host dikirim ke situs lain';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Siapa pun yang menerima token bisa masuk sebagai pengguna.';

  @override
  String get fdTokenElsewhereFix =>
      'Kirim token hanya ke server yang menerbitkannya.';

  @override
  String get fdPasswordUrl => 'Kata sandi di URL';

  @override
  String get fdPasswordUrlWhy =>
      'URL tersimpan di log server, beserta kata sandinya.';

  @override
  String get fdPasswordUrlFix => 'Kirim kata sandi di isi permintaan POST.';

  @override
  String get fdTokenUrl => 'Token akses di URL';

  @override
  String get fdTokenUrlWhy =>
      'URL tersimpan di log dan riwayat. Siapa pun yang membacanya di sana bisa masuk ke akun.';

  @override
  String get fdTokenUrlFix => 'Kirim token di header Authorization.';

  @override
  String get fdCleartextLogin => 'Masuk tanpa enkripsi';

  @override
  String get fdCleartextLoginWhy =>
      'Siapa pun di Wi-Fi yang sama melihat kata sandi atau sesi dan bisa masuk sebagai pengguna.';

  @override
  String get fdCleartext => 'Permintaan tanpa enkripsi';

  @override
  String get fdCleartextWhy =>
      'Siapa pun di Wi-Fi yang sama bisa membaca dan mengubahnya.';

  @override
  String get fdPersonalClear => 'Data pribadi tanpa enkripsi';

  @override
  String get fdPersonalClearWhy =>
      'Siapa pun di Wi-Fi yang sama bisa membaca nomor telepon, nama, atau tanggal lahir pengguna.';

  @override
  String get rulesTitle => 'Aturan keamanan';

  @override
  String get rulesBuiltin => 'Aturan bawaan';

  @override
  String get rulesBuiltinNote =>
      'Penganalisis bekerja dengan aturan ini. Ketuk aturan untuk melihatnya lengkap. Tidak bisa diedit, tetapi bisa dimatikan atau dijadikan dasar aturan Anda.';

  @override
  String get ruleNotReported =>
      'Tingkat rendah: mati sampai Anda menyalakannya.';

  @override
  String get rulesSearchHint => 'Nama, id, pola, atau kolom';

  @override
  String get ruleDeleted => 'Aturan dihapus';

  @override
  String get ruleMakeOwn => 'Buat milik saya dari ini';

  @override
  String get rulesNone => 'Belum ada aturan';

  @override
  String get rulesNoneText =>
      'Tambah aturan atau impor set bersama untuk memeriksa lalu lintas dengan polamu sendiri.';

  @override
  String get ruleAdd => 'Tambah aturan';

  @override
  String get ruleEdit => 'Edit aturan';

  @override
  String get ruleTitleLabel => 'Judul temuan';

  @override
  String get ruleLevel => 'Tingkat';

  @override
  String get rulePatternKind => 'Kecocokan';

  @override
  String get ruleContains => 'Mengandung';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Abaikan huruf besar/kecil';

  @override
  String get ruleWhere => 'Di mana dicari';

  @override
  String get ruleWhereHint => 'Kosongkan untuk mencari di mana saja.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'Header permintaan';

  @override
  String get ruleWhereReqBody => 'Isi permintaan';

  @override
  String get ruleWhereRespHeader => 'Header respons';

  @override
  String get ruleWhereRespBody => 'Isi respons';

  @override
  String get ruleHost => 'Host (opsional)';

  @override
  String get ruleMethod => 'Metode (opsional)';

  @override
  String get ruleWhyLabel => 'Kenapa penting (opsional)';

  @override
  String get ruleFixLabel => 'Cara memperbaiki (opsional)';

  @override
  String get ruleDelete => 'Hapus';

  @override
  String get ruleNeedsPattern => 'Aturan perlu judul dan pola';

  @override
  String get regexGroupUnclosed => 'Kurung ( belum ditutup';

  @override
  String get regexGroupUnopened => 'Kurung ) berlebih';

  @override
  String get regexClassUnclosed => 'Kurung [ belum ditutup';

  @override
  String get regexNothingToRepeat => 'Tidak ada yang bisa diulang sebelumnya';

  @override
  String get regexLookAround => '(?=…), (?!…) dan (?<=…) tidak didukung';

  @override
  String get regexBackReference =>
      'Rujukan ke grup, seperti \\1, tidak didukung';

  @override
  String get regexEscape => 'Urutan tidak dikenal setelah \\';

  @override
  String get regexTooBig => 'Pola terlalu besar';

  @override
  String regexBad(String reason) {
    return 'Kesalahan regex: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, karakter $n';
  }

  @override
  String get rulesMine => 'Aturan saya';

  @override
  String rulesOnN(int n) {
    return 'Aktif ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Nonaktif ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return '$on dari $n aktif';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n dari $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Tampilkan lagi ($n)';
  }

  @override
  String get rulesSort => 'Urutkan';

  @override
  String get rulesSortId => 'Menurut nomor';

  @override
  String get rulesSortName => 'Menurut nama';

  @override
  String get rulesSortLevel => 'Tingkat tinggi dulu';

  @override
  String ruleBasedOn(String id) {
    return 'Berdasarkan $id';
  }

  @override
  String get ruleBasedOnText =>
      'Pemeriksaannya sama dengan aturan bawaan, termasuk syaratnya. Judul, tingkat, host, metode, dan daftar di bawah milik Anda.';

  @override
  String get ruleWordsHint =>
      'Pisahkan dengan koma. Kosong: seperti aturan bawaan.';

  @override
  String get ruleNeedsTitle => 'Aturan perlu judul';

  @override
  String ruleBuiltinOn(String id) {
    return '$id masih aktif dan akan menemukan hal yang sama';
  }

  @override
  String get ruleTurnOff => 'Matikan';

  @override
  String get rulesImport => 'Impor';

  @override
  String get rulesExport => 'Ekspor';

  @override
  String get rulesBadFile => 'Berkas itu bukan daftar aturan';

  @override
  String get settingsRules => 'Aturan keamanan';

  @override
  String get settingsRulesText =>
      'Aturan milikmu dan komunitas untuk pemeriksaan lalu lintas';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n aturan ditambahkan',
      zero: 'Tidak ada aturan baru',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Beralih ke HTTPS dan matikan HTTP biasa di aplikasi.';

  @override
  String get fdJwtUnsigned => 'Token tanpa tanda tangan';

  @override
  String fdJwtGuessable(String key) {
    return 'Token dengan kunci yang mudah ditebak: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Siapa pun bisa membuat token seperti itu untuk pengguna mana pun dan masuk dengannya.';

  @override
  String get fdJwtForgeFix =>
      'Tanda tangani token dengan kunci acak yang panjang dan tolak yang tanpa tanda tangan.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Token berlaku $n hari',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'Token tidak pernah kedaluwarsa';

  @override
  String get fdJwtLongWhy => 'Token yang dicuri tetap berfungsi selama itu.';

  @override
  String get fdJwtLongFix =>
      'Terbitkan token untuk hitungan menit atau jam dan perbarui dengan refresh token.';

  @override
  String get fdPasswordAnswer => 'Kata sandi di respons';

  @override
  String get fdPasswordAnswerWhy =>
      'Server tidak boleh mengembalikan kata sandi, bahkan sebagai hash: hash bisa dipecahkan.';

  @override
  String get fdPasswordAnswerFix => 'Hapus kolom ini dari respons.';

  @override
  String fdClientTrusted(String field) {
    return 'Aplikasi menentukan “$field” sendiri';
  }

  @override
  String get fdClientTrustedWhy =>
      'Jika server memercayainya, siapa pun bisa memasukkan nilainya sendiri. Ubah di permintaan dan lihat apa yang dilakukan server.';

  @override
  String get fdClientTrustedFix =>
      'Hitung nilainya di server dan abaikan yang dikirim.';

  @override
  String fdObjectId(String name) {
    return 'Akses lewat nomor: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Jika server tidak memeriksa pemiliknya, nomor lain membuka data orang lain. Coba dengan dua akun Anda sendiri.';

  @override
  String get fdObjectIdFix =>
      'Periksa di server bahwa data itu milik pengguna.';

  @override
  String fdSharedLogin(String login) {
    return 'Satu login untuk semua: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'Aplikasi masuk atas namanya sendiri. Siapa pun bisa mengambil sandi ini dari aplikasi dan memakai server atas namanya.';

  @override
  String get fdSharedLoginFix =>
      'Hapus sandi dari aplikasi, ganti di server, dan beri akses terpisah untuk tiap pengguna.';

  @override
  String get fdUrlPhone => 'Nomor telepon di URL';

  @override
  String get fdUrlEmail => 'Alamat email di URL';

  @override
  String get fdUrlPersonWhy =>
      'URL tersimpan di log server dan proksi, dan nomor atau alamat lain mudah dimasukkan. Periksa jawaban server dengan dua akun Anda sendiri.';

  @override
  String get fdUrlPersonFix =>
      'Kirim di isi permintaan dan periksa di server siapa yang meminta.';

  @override
  String get fdLookupPhone => 'Orang dicari lewat nomor telepon';

  @override
  String get fdLookupEmail => 'Orang dicari lewat email';

  @override
  String get fdLookupWhy =>
      'Jika server menjawab nomor atau alamat apa pun, data orang lain bisa dikumpulkan dengan mencobanya. Coba dengan dua akun Anda sendiri.';

  @override
  String get fdLookupFix => 'Kembalikan hanya data pengguna yang sudah masuk.';

  @override
  String fdServerError(String what) {
    return 'Kesalahan membocorkan detail internal: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Terlihat cara kode dan basis data dibuat, dan itu memudahkan serangan.';

  @override
  String get fdServerErrorFix =>
      'Jawab dengan pesan umum dan simpan detailnya di log server.';

  @override
  String get fdDatabase => 'Alamat basis data beserta kata sandinya';

  @override
  String get fdDatabaseWhy =>
      'Siapa pun yang melihatnya bisa masuk ke basis data dan membaca atau mengubah semuanya, jika basis data terbuka ke internet.';

  @override
  String get fdDatabaseFix =>
      'Ganti kata sandinya, simpan alamat hanya di server, dan tutup basis data dari koneksi luar.';

  @override
  String fdServerFile(String what) {
    return 'Server memberikan berkasnya sendiri: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Berkas server bukan untuk pengguna. Satu berkas seperti ini sering berarti berkas lain juga bisa dibaca, termasuk yang berisi kata sandi.';

  @override
  String get fdServerFileFix =>
      'Jangan menyusun jalur berkas dari kiriman aplikasi, dan pastikan kode dijalankan, bukan dikirim sebagai teks.';

  @override
  String get fdJavaObject => 'Aplikasi mengirim objek Java';

  @override
  String get fdJavaObjectWhy =>
      'Jika server membukanya tanpa pemeriksaan, objek yang diubah bisa membuatnya menjalankan kode orang lain.';

  @override
  String get fdJavaObjectFix =>
      'Kirim data biasa, misalnya JSON. Jika objek Java diperlukan, izinkan hanya kelas yang dikenal.';

  @override
  String get fdInternal => 'Alamat internal di respons';

  @override
  String get fdInternalWhy => 'Terlihat cara jaringan di balik server dibuat.';

  @override
  String get fdInternalFix => 'Berikan hanya alamat publik.';

  @override
  String fdVersion(String version) {
    return 'Server memberi tahu versinya: $version';
  }

  @override
  String get fdVersionWhy =>
      'Celah yang diketahui dari versi itu mudah dicari.';

  @override
  String get fdVersionFix => 'Sembunyikan versi di pengaturan server.';

  @override
  String get fdCard => 'Nomor kartu lengkap di respons';

  @override
  String get fdCardWhy =>
      'Siapa pun yang menerima respons mendapat nomor kartunya.';

  @override
  String get fdCardFix => 'Kirim hanya empat digit terakhir.';

  @override
  String get fdTrackerEmail => 'Alamat email dikirim ke analitik';

  @override
  String get fdTrackerPhone => 'Nomor telepon dikirim ke analitik';

  @override
  String get fdTrackerLocation => 'Lokasi dikirim ke analitik';

  @override
  String get fdTrackerIban => 'Nomor rekening bank dikirim ke analitik';

  @override
  String get fdTrackerWhy =>
      'Perusahaan lain menerima data pribadi pengguna, sering kali tanpa sepengetahuannya.';

  @override
  String get fdTrackerFix => 'Jangan kirim, atau ganti dengan pengenal acak.';

  @override
  String get steps => 'Langkah';

  @override
  String get stepsEmptyTitle => 'Belum ada langkah';

  @override
  String get stepsEmptyText =>
      'Aktifkan gambar layar di Ringkasan, tekan Mulai, lalu gunakan aplikasinya. Setiap langkah menampilkan layar dan permintaan pada saat itu.';

  @override
  String stepN(int n) {
    return 'Langkah $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n permintaan',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'Sebelum';

  @override
  String get stepAfter => 'Sesudah';

  @override
  String stepBackgroundN(int n) {
    return 'Di latar belakang: $n';
  }

  @override
  String stepMoreN(int n) {
    return '$n lagi';
  }

  @override
  String get pictureProtected => 'Aplikasi tidak mengizinkan layar ini direkam';

  @override
  String get pictureHidden => 'Aplikasi tidak sedang tampil di layar';

  @override
  String get pictureStopped => 'Perekaman layar sudah berhenti';

  @override
  String get pictureGone => 'Dihapus untuk mengosongkan ruang';

  @override
  String get filmScreen => 'Gambar layar';

  @override
  String get filmTitle => 'Apa yang ada di layar?';

  @override
  String get filmText =>
      'Saat aplikasi mengirim permintaan, HttpSapsan mengambil gambar layar sebelum permintaan dan sesudah respons. Gambar tetap tersimpan di ponsel ini.';

  @override
  String get filmOneApp =>
      'Android akan menanyakan apa yang dibagikan. Pilih satu aplikasi saja: dengan begitu notifikasi dan aplikasi lain tidak masuk ke gambar.';

  @override
  String get filmWhole =>
      'Seluruh layar direkam, termasuk notifikasi dan aplikasi lain. Selama itu, jendela mengambang tidak muncul.';

  @override
  String get filmEnded =>
      'Perekaman layar berhenti, penangkapan tetap berjalan. Aktifkan lagi untuk mengambil gambar berikutnya.';

  @override
  String get filmContinue => 'Lanjutkan';

  @override
  String get stepOnScreen => 'Apa yang ada di layar';

  @override
  String stepsSelectedN(int n) {
    return 'Dipilih: $n';
  }

  @override
  String get stepsSelectAll => 'Pilih semua';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Hapus $n langkah?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'Gambarnya ikut dihapus. Permintaan tetap ada di daftar.';

  @override
  String get report => 'Laporan';

  @override
  String get reportReview =>
      'Semua yang terlihat di gambar ini akan masuk ke laporan. Tutupi bagian yang tidak boleh dilihat orang lain, atau keluarkan gambarnya.';

  @override
  String get reportHide => 'Sembunyikan token dan sandi';

  @override
  String get reportHideOn =>
      'Nama, alamat, dan data pribadi lain dalam permintaan tetap apa adanya.';

  @override
  String get reportHideOff =>
      'Siapa pun yang membuka laporan akan melihat token dan sandi, dan mungkin bisa masuk ke akun.';

  @override
  String get reportBodies => 'Isi permintaan dan respons';

  @override
  String get reportPaint => 'Tutupi';

  @override
  String get reportPaintHint =>
      'Gambar persegi panjang di atas bagian yang tidak boleh dilihat orang lain. Geser dan perbesar dengan dua jari.';

  @override
  String get reportTakeOut => 'Keluarkan gambar';

  @override
  String get reportPutBack => 'Kembalikan';

  @override
  String get reportTakenOut => 'Gambar dikeluarkan';

  @override
  String get reportSave => 'Simpan';

  @override
  String get reportShare => 'Bagikan';

  @override
  String get reportHidden => 'disembunyikan';

  @override
  String reportCut(String size) {
    return 'Hanya bagian awal yang ditampilkan, total $size';
  }

  @override
  String get reportNoteHidden =>
      'Token, sandi, dan cookie disembunyikan. Nomor yang sama berarti nilai yang sama.';

  @override
  String get reportNoteTime =>
      'Gambar dan permintaan dicocokkan hanya berdasarkan waktu: belum tentu layar inilah yang mengirimnya.';
}
