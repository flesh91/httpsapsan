// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class StringsUk extends Strings {
  StringsUk([String locale = 'uk']) : super(locale);

  @override
  String get searchHint => 'Хост, шлях, статус, застосунок';

  @override
  String get clear => 'Очистити';

  @override
  String get certificate => 'Сертифікат';

  @override
  String get appsToCapture => 'Застосунки для перехоплення';

  @override
  String get settings => 'Налаштування';

  @override
  String get exportHar => 'Експорт усього в HAR';

  @override
  String get certMissing =>
      'Сертифікат HttpSapsan не встановлено, тому HTTPS лишається зашифрованим.';

  @override
  String get address => 'Адреса';

  @override
  String get copyAddress => 'Копіювати адресу';

  @override
  String get deleteRequest => 'Видалити запит';

  @override
  String get analyticsFilters => 'Фільтри аналітики';

  @override
  String get exitAgain => 'Ще раз «Назад», щоб вийти';

  @override
  String get addAppsShort => 'Додати застосунки';

  @override
  String get waitingTitle => 'Чекаю на трафік';

  @override
  String get waitingText =>
      'Відкрийте один із вибраних застосунків або оновіть у ньому сторінку.';

  @override
  String get emptyOverviewTitle => 'Огляд сеансу';

  @override
  String get emptyOverviewText =>
      'Тут буде стан перехоплення та лічильники запитів, хостів і трафіку.';

  @override
  String get emptyTrafficTitle => 'Запити';

  @override
  String get emptyTrafficText =>
      'Тут буде кожен запит вибраних застосунків: метод, шлях, статус і тривалість.';

  @override
  String get emptyHostsTitle => 'Хости';

  @override
  String get emptyHostsText =>
      'Тут будуть сервери, до яких звертаються застосунки, з їхніми ендпоінтами, методами й статусами.';

  @override
  String get emptyAnalyticsTitle => 'Аналітика';

  @override
  String get emptyAnalyticsText =>
      'Тут будуть запити в часі, найчастіші ендпоінти, статуси й затримки.';

  @override
  String get close => 'Закрити';

  @override
  String get certUserOnlyShort => 'Розшифровуються не всі застосунки';

  @override
  String get certUserOnly =>
      'Сертифікат у користувацькому сховищі: розшифровуються браузери й застосунки, що це дозволяють, інші показуються як «лише метадані».';

  @override
  String get setUp => 'Налаштувати';

  @override
  String get retry => 'Повторити';

  @override
  String get waiting => 'Чекаю на трафік…';

  @override
  String get start => 'Старт';

  @override
  String get stop => 'Стоп';

  @override
  String savedTo(String p) {
    return 'Збережено в $p';
  }

  @override
  String get wholePhone => 'Увесь телефон';

  @override
  String get wholePhoneTitle => 'Увесь трафік телефона';

  @override
  String get wholePhoneNote =>
      'Лише метадані для застосунків, що не довіряють сертифікату.';

  @override
  String get wholePhoneConfirmTitle => 'Перехоплювати весь телефон?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Вибрані застосунки ($n) буде прибрано зі списку.';
  }

  @override
  String get pickScopeHint =>
      'Щоб почати, виберіть застосунки або весь телефон.';

  @override
  String get noScope => 'Нічого не вибрано';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Вибрано $n застосунку',
      many: 'Вибрано $n застосунків',
      few: 'Вибрано $n застосунки',
      one: 'Вибрано $n застосунок',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Вибрати';

  @override
  String get addApps => 'Додати застосунки';

  @override
  String get addAppsHint =>
      'Виберіть застосунки, трафік яких хочете бачити, або весь телефон.';

  @override
  String get selectedApps => 'Застосунки для перехоплення';

  @override
  String get addApp => 'Додати застосунок';

  @override
  String appRemoved(String app) {
    return '$app прибрано з переліку';
  }

  @override
  String get lastAppTitle => 'Зупинити перехоплення?';

  @override
  String get lastAppText =>
      'Без вибору перехоплювати нічого, тож перехоплення зупиниться.';

  @override
  String get stopCapture => 'Зупинити перехоплення';

  @override
  String get undo => 'Повернути';

  @override
  String hostRemoved(String host) {
    return '$host прибрано разом із запитами';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$app прибрано з переліку разом із $n запитами',
      many: '$app прибрано з переліку разом із $n запитами',
      few: '$app прибрано з переліку разом із $n запитами',
      one: '$app прибрано з переліку разом із $n запитом',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Фільтри хостів';

  @override
  String get hostsFilterApps => 'Застосунки';

  @override
  String get hostsFilterStatusHint => 'Хости, де є хоч один такий запит';

  @override
  String get deleteShownHosts => 'Видалити показані хости';

  @override
  String get deleteShownHostsTitle => 'Видалити показані хости?';

  @override
  String get deleteShownFlows => 'Видалити показані запити';

  @override
  String get deleteShownFlowsTitle => 'Видалити показані запити?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Буде видалено $n запиту.',
      many: 'Буде видалено $n запитів.',
      few: 'Буде видалено $n запити.',
      one: 'Буде видалено $n запит.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Очистити все?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return 'Буде видалено $hosts і $requests.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'Закріплені запити лишаться: $pinned.';
  }

  @override
  String get swipeToRemove => 'Свайп убік прибирає застосунок';

  @override
  String get vpnDenied => 'Дозвіл на VPN не надано';

  @override
  String get vpnFailed => 'Не вдалося створити VPN-інтерфейс';

  @override
  String get vpnNoApps =>
      'Жодного з вибраних застосунків уже немає на телефоні. Виберіть застосунки ще раз.';

  @override
  String get navOverview => 'Огляд';

  @override
  String get navTraffic => 'Трафік';

  @override
  String get notCapturingTitle => 'Перехоплення не запущено';

  @override
  String get capturingTitle => 'Перехоплення іде';

  @override
  String get certStateMissing =>
      'Сертифікат не встановлено: HTTPS не розшифровується';

  @override
  String get change => 'Змінити';

  @override
  String get capturedRequests => 'Перехоплено запитів';

  @override
  String perMinute(int n) {
    return '+$n за хв';
  }

  @override
  String get uniqueHosts => 'Унікальні хости';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted розшифровано · $metadata лише метадані';
  }

  @override
  String get uploaded => 'Вивантажено';

  @override
  String get uploadedText => 'Від застосунків до серверів';

  @override
  String get downloaded => 'Завантажено';

  @override
  String get downloadedText => 'Від серверів до застосунків';

  @override
  String viewAll(String n) {
    return 'Переглянути всі ($n)';
  }

  @override
  String get selectApps => 'Вибрати застосунки';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Лише метадані: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff => 'Розшифрування вимкнено в налаштуваннях.';

  @override
  String get metadataOnlyNoteMissing => 'Сертифікат не встановлено.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Їхні застосунки не довіряють сертифікату користувача, або хости в списку пропуску.';

  @override
  String get metadataOnlyNoteNone =>
      'Їхні застосунки, ймовірно, пінять сертифікати, або хости в списку пропуску.';

  @override
  String get show => 'Показати';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n запиту',
      many: '$n запитів',
      few: '$n запити',
      one: '$n запит',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Фільтри';

  @override
  String get apply => 'Застосувати';

  @override
  String get lawfulUse =>
      'Користуйтеся HttpSapsan лише із застосунками й сервісами, які належать вам або які вам дозволено перевіряти.';

  @override
  String get supportDev => 'Підтримати розробку';

  @override
  String get supportDevText => 'Донат на нові функції та виправлення';

  @override
  String get updateAsk => 'Перевіряти оновлення?';

  @override
  String get updateAskText =>
      'Раз на годину HttpSapsan питатиме в GitHub номер останньої версії. Перехоплене залишається на телефоні.';

  @override
  String get updateAskYes => 'Перевіряти';

  @override
  String get updateAskNo => 'Ні, дякую';

  @override
  String updateOut(String version) {
    return 'Вийшла версія $version';
  }

  @override
  String get updatesSetting => 'Перевіряти автоматично';

  @override
  String get updatesSettingText => 'Раз на годину, на GitHub.';

  @override
  String versionTitle(String version) {
    return 'Версія $version';
  }

  @override
  String get versionCheck => 'Перевірити оновлення';

  @override
  String get versionChecking => 'Шукаю оновлення…';

  @override
  String get versionLatest => 'У вас остання версія';

  @override
  String get versionCheckedNow => 'Щойно перевірено';

  @override
  String get versionNoAnswer => 'GitHub не відповів. Спробуйте пізніше';

  @override
  String get updates => 'Оновлення';

  @override
  String versionIsLatest(String version) {
    return 'Версія $version, остання';
  }

  @override
  String versionChecked(String when) {
    return 'Перевірено: $when';
  }

  @override
  String versionMine(String version) {
    return 'У вас $version';
  }

  @override
  String get updateNow => 'Оновити';

  @override
  String get updateDownload => 'Завантажити';

  @override
  String get updateInBrowser =>
      'APK завантажиться в браузері. Відкрийте файл, щоб установити нову версію. Дані залишаться.';

  @override
  String get whatsNew => 'Що нового';

  @override
  String get updateStops => 'Оновлення зупиняє перехоплення';

  @override
  String get noLinkApp => 'Немає застосунку, щоб відкрити посилання';

  @override
  String get licences => 'Ліцензії сторонніх компонентів';

  @override
  String get licencesText => 'Компоненти ядра, пакети Flutter і Dart';

  @override
  String get resetFilters => 'Скинути';

  @override
  String get fStatus => 'Статус';

  @override
  String get fMethod => 'Метод';

  @override
  String get fType => 'Вміст';

  @override
  String get fErrors => 'Помилки';

  @override
  String get fOther => 'Інше';

  @override
  String get fImages => 'Зображення';

  @override
  String get fText => 'Текст';

  @override
  String get onlyPinned => 'Лише закріплені';

  @override
  String get hideTunnels => 'Сховати нерозшифровані';

  @override
  String get pinned => 'Закріплені';

  @override
  String get pin => 'Закріпити';

  @override
  String get unpin => 'Відкріпити';

  @override
  String get replay => 'Повторити';

  @override
  String get editAndSend => 'Змінити й надіслати';

  @override
  String get replayTimes => 'Повторити кілька разів';

  @override
  String get replayCountTitle => 'Скільки разів повторити';

  @override
  String get replayCustom => 'Своя кількість';

  @override
  String get replayCustomTitle => 'Кількість повторів';

  @override
  String replayProgress(int done, int total) {
    return 'Повторюю… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Повторено $ok/$total';
  }

  @override
  String get onlyThisApp => 'Лише цей застосунок';

  @override
  String get onlyThisHost => 'Лише цей хост';

  @override
  String get delete => 'Видалити';

  @override
  String get replayTag => 'повтор';

  @override
  String get sending => 'Надсилаю…';

  @override
  String shown(int a, int b) {
    return '$a з $b';
  }

  @override
  String get scope => 'Вибрані хости';

  @override
  String get scopeOnly => 'Перехоплювати лише вибрані хости';

  @override
  String scopeOnlyChip(int n) {
    return 'Лише вибрані хости: $n';
  }

  @override
  String get scopeOnlyText =>
      'Інші хости йдуть напряму: без розшифрування і без записів у списку.';

  @override
  String get onlyScopeView => 'Показувати лише вибрані хости';

  @override
  String get addToScope => 'Додати до вибраних хостів';

  @override
  String addedToScope(String h) {
    return '$h додано до вибраних хостів';
  }

  @override
  String get hosts => 'Хости';

  @override
  String get searchHosts => 'Пошук хостів';

  @override
  String get scopeEmpty =>
      'Нічого не вибрано: показуються й перехоплюються всі хости.';

  @override
  String get hostsHint => 'Відмітьте хости, з якими працюєте.';

  @override
  String get pipOffTitle => 'Плаваюче вікно вимкнено';

  @override
  String get pipOffText =>
      'Для HttpSapsan у налаштуваннях Android вимкнено «картинку в картинці», тож під час перехоплення застосунок не зможе зменшуватися до плаваючого вікна.';

  @override
  String get notNow => 'Не зараз';

  @override
  String get openSettings => 'Відкрити налаштування';

  @override
  String get noHostsYet =>
      'Ще немає перехоплених хостів: запустіть перехоплення і відкрийте застосунок.';

  @override
  String get composer => 'Запит';

  @override
  String get send => 'Надіслати';

  @override
  String get params => 'Параметри';

  @override
  String get addRow => 'Додати';

  @override
  String get name => 'Назва';

  @override
  String get value => 'Значення';

  @override
  String get formatJson => 'Форматувати JSON';

  @override
  String get http1Only => 'Лише HTTP/1.1';

  @override
  String get bodyHint => 'Тіло запиту';

  @override
  String get queryParams => 'Параметри запиту';

  @override
  String get cookies => 'Cookies';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Дерево';

  @override
  String get timing => 'Час';

  @override
  String get connection => 'З\'єднання';

  @override
  String get overview => 'Огляд';

  @override
  String get request => 'Запит';

  @override
  String get response => 'Відповідь';

  @override
  String messages(int n) {
    return 'Повідомлення ($n)';
  }

  @override
  String get copyUrl => 'Копіювати URL';

  @override
  String get copyCurl => 'Копіювати як cURL';

  @override
  String get saveHar => 'Зберегти як HAR';

  @override
  String get curlBodyFile =>
      'cURL скопійовано. Двійкове тіло збережіть окремо у файл body.bin';

  @override
  String copied(String what) {
    return '$what скопійовано';
  }

  @override
  String get protocol => 'Протокол';

  @override
  String get status => 'Статус';

  @override
  String get state => 'Стан';

  @override
  String get error => 'Помилка';

  @override
  String get started => 'Початок';

  @override
  String get duration => 'Тривалість';

  @override
  String get sent => 'Надіслано';

  @override
  String get received => 'Отримано';

  @override
  String get contentType => 'Тип вмісту';

  @override
  String get app => 'Застосунок';

  @override
  String get client => 'Клієнт';

  @override
  String get server => 'Сервер';

  @override
  String get live => 'триває';

  @override
  String get noTls => 'без TLS';

  @override
  String bytes(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size байта',
      many: '$size байтів',
      few: '$size байти',
      one: '$size байт',
    );
    return '$_temp0';
  }

  @override
  String chars(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size символу',
      many: '$size символів',
      few: '$size символи',
      one: '$size символ',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Показати значення';

  @override
  String get hideValue => 'Сховати значення';

  @override
  String get copyValue => 'Копіювати значення';

  @override
  String get base64Text => 'Текст';

  @override
  String get base64Invalid => 'Не схоже на base64';

  @override
  String get base64Binary => 'Двійкові дані, показано як hex';

  @override
  String get base64Open => 'Декодувати base64';

  @override
  String get base64Pad => 'Доповнення «=»';

  @override
  String get base64InBody => 'Base64 у тілі';

  @override
  String get base64ShowInTree => 'Показати у дереві';

  @override
  String valueCopied(String name) {
    return 'Значення $name скопійовано';
  }

  @override
  String get showMore => 'Показати більше';

  @override
  String get showLess => 'Згорнути';

  @override
  String headers(int n) {
    return 'Заголовки ($n)';
  }

  @override
  String get body => 'Тіло';

  @override
  String get noBody => 'Без тіла';

  @override
  String get waitingBody => 'Чекаю на тіло…';

  @override
  String get pretty => 'Формат';

  @override
  String get text => 'Текст';

  @override
  String get allShort => 'УСІ';

  @override
  String get analytics => 'Аналітика';

  @override
  String get desktopTitle => 'Десктоп-режим';

  @override
  String get desktopMode => 'Десктоп-режим';

  @override
  String get desktopModeText =>
      'Запити видно ще й у браузері на комп\'ютері, у великому інтерфейсі.';

  @override
  String get desktopWifi => 'Через Wi-Fi';

  @override
  String get desktopWifiText =>
      'Вимкнено: лише через USB (adb). Увімкнено: лише через Wi-Fi, з комп\'ютера в тій самій мережі, з кодом.';

  @override
  String get desktopAutoOff => 'Вимикати, якщо годину ніхто не користується';

  @override
  String get desktopAutoOffText =>
      'Сторінка рахується, поки її вкладку в браузері видно; прихована вкладка чи згорнуте вікно не рахуються.';

  @override
  String get desktopWaiting => 'Запускається…';

  @override
  String get desktopWaitingWifi =>
      'Очікує Wi-Fi: сервер почне слухати, щойно телефон підключиться до Wi-Fi.';

  @override
  String get desktopOffIdle => 'Вимкнено: годину ніхто не користувався.';

  @override
  String desktopFailed(String e) {
    return 'Сервер не запустився: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Не вдалося відкрити порт на адресі Wi-Fi, застосунок пробуватиме ще: $e';
  }

  @override
  String get desktopNoNotification =>
      'Сповіщення HttpSapsan вимкнено: поза застосунком не видно, що сервер працює, і вимкнути його зі сповіщення не вийде. Увімкніть їх або вимкніть десктоп-режим, коли закінчите.';

  @override
  String get desktopCode => 'Код для входу';

  @override
  String desktopRunning(String address, int sessions) {
    return 'Працює на $address · браузерів увійшло: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Невдалих спроб входу: $n. Якщо це були не ви, вимкніть тут «Через Wi-Fi».';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Невдалих спроб входу: $n. Якщо це були не ви, вимкніть десктоп-режим: коди пробує застосунок на цьому телефоні або хтось із доступом до нього через adb.';
  }

  @override
  String get desktopUsbTitle => 'Через USB';

  @override
  String get desktopUsbStep1 =>
      '1. Підключіть телефон кабелем з увімкненим налагодженням через USB.';

  @override
  String get desktopUsbStep2 => '2. На комп\'ютері виконайте:';

  @override
  String get desktopUsbStep3 => '3. Відкрийте в браузері й введіть код:';

  @override
  String get desktopWifiTitle => 'Через Wi-Fi';

  @override
  String get desktopWifiStep =>
      'Відкрийте на комп\'ютері в тій самій мережі й введіть код:';

  @override
  String get desktopWifiNote =>
      'З\'єднання зашифроване. Браузер один раз попередить, що не знає сертифіката телефона: перейдіть на сторінку попри це.';

  @override
  String get desktopFingerprint =>
      'Щоб упевнитися, що з\'єднання ніхто не перехоплює, порівняйте відбиток SHA-256 сертифіката в браузері з цим:';

  @override
  String get desktopSecurity =>
      'Хто знає код, бачить увесь перехоплений трафік, разом із паролями й токенами. Після п\'яти невдалих спроб код змінюється, а вхід на якийсь час блокується. Сервер працює, доки увімкнено перемикач, незалежно від перехоплення, і про це нагадує сповіщення.';

  @override
  String desktopBar(String code, int port) {
    return 'Десктоп · код $code · порт $port';
  }

  @override
  String get desktopBarWaiting => 'Десктоп · очікує Wi-Fi';

  @override
  String get minutes15 => '15 хв';

  @override
  String get hour1 => '1 год';

  @override
  String get allTime => 'Усе';

  @override
  String get noDataInWindow => 'За цей період запитів немає.';

  @override
  String get requestsOverTime => 'Запити в часі';

  @override
  String peakAvg(int peak, String avg) {
    return 'Пік: $peak зап./хв · Середнє: $avg зап./хв';
  }

  @override
  String get statusDistribution => 'Розподіл HTTP-статусів';

  @override
  String get status2xx => '2xx Успіх';

  @override
  String get status3xx => '3xx Переспрямування / кеш';

  @override
  String get status4xx => '4xx Помилка клієнта';

  @override
  String get status5xx => '5xx Помилка сервера';

  @override
  String get statusErrors => 'Помилки з\'єднання';

  @override
  String get latencyP50 => 'Затримка p50';

  @override
  String get latencyP95 => 'Затримка p95';

  @override
  String get latencyMax => 'Максимум';

  @override
  String get topEndpoints => 'Найчастіші ендпоінти';

  @override
  String inListN(int n) {
    return 'У переліку: $n';
  }

  @override
  String userAppsN(int n) {
    return 'Користувацькі ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'Системні ($n)';
  }

  @override
  String get systemBadge => 'Системний';

  @override
  String get addedBadge => 'Додано';

  @override
  String get chosenBadge => 'Вибрано';

  @override
  String get searchInBody => 'Пошук у тілі…';

  @override
  String get noMatches => 'Збігів немає';

  @override
  String get prevMatch => 'Попередній збіг';

  @override
  String get nextMatch => 'Наступний збіг';

  @override
  String get clearSearch => 'Очистити пошук';

  @override
  String get wrapLines => 'Переносити довгі рядки';

  @override
  String get highlightOffLarge =>
      'Відформатоване тіло завелике: показано без підсвічування';

  @override
  String get highlightAll => 'Підсвітити все';

  @override
  String endpointsN(int n) {
    return 'Ендпоінти ($n)';
  }

  @override
  String hostsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n хоста',
      many: '$n хостів',
      few: '$n хости',
      one: '$n хост',
    );
    return '$_temp0';
  }

  @override
  String get searchHostsHint => 'Пошук домену або ендпоінту…';

  @override
  String allHostsN(int n) {
    return 'Усі ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Розшифровані ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Метадані ($n)';
  }

  @override
  String get tunnelledBadge => 'Лише метадані';

  @override
  String get trustYes => 'Вміст видно';

  @override
  String get trustYesText =>
      'Цей застосунок приймає сертифікат, який встановлюєте ви. Коли сертифікат HttpSapsan встановлено, його запити розшифровуються. Хости з пінінгом лишаються з самими метаданими.';

  @override
  String get trustPart => 'Вміст видно для частини хостів';

  @override
  String trustPartText(String hosts) {
    return 'Цей застосунок приймає встановлений вами сертифікат лише для цих хостів:\n$hosts\n\nДля решти видно лише метадані.';
  }

  @override
  String get trustNoText =>
      'Цей застосунок приймає лише системні сертифікати, як більшість застосунків починаючи з Android 7. Видно його хости, обсяг і час, але не вміст. Якщо це ваш власний застосунок, дозвольте користувацькі сертифікати в його debug-збірці.';

  @override
  String get trustMaybe => 'Покаже лише спроба';

  @override
  String get trustMaybeText =>
      'Цей застосунок перевіряє сертифікати по-своєму. HttpSapsan спробує його розшифрувати, а хост, що відмовить, піде лише з метаданими.';

  @override
  String get hostRejectedNone =>
      'Застосунок відхилив сертифікат: найімовірніше, він пінить свій.';

  @override
  String get hostRejectedLogs =>
      'Застосунок відхилив сертифікат: Android 17 перевіряє його суворіше. Встановіть сертифікат ще раз.';

  @override
  String get hostRejectedMissing =>
      'Сертифікат не встановлено, тому вміст не розшифровується.';

  @override
  String get hostRejectedUserOnly =>
      'Застосунок не довіряє користувацькому сертифікату.';

  @override
  String get hostTunnelText => 'Лише метадані: вміст не розшифровується.';

  @override
  String get endpointsShort => 'Ендпоінти';

  @override
  String get hideShort => 'Сховати';

  @override
  String reqShort(int n) {
    return '$n зап.';
  }

  @override
  String get decoded => 'розпаковано';

  @override
  String get truncated => 'обрізано';

  @override
  String get copy => 'Копіювати';

  @override
  String get cannotRenderImage => 'Не вдалося показати зображення';

  @override
  String get noMessages => 'Повідомлень ще немає';

  @override
  String get notDecryptedTitle => 'Не розшифровано';

  @override
  String get protocolTlsTunnel => 'TLS-тунель';

  @override
  String get protocolTlsNotHttp => 'TLS (не HTTP)';

  @override
  String get noHttpTitleNotHttp => 'Не HTTP';

  @override
  String get noHttpTitleDecrypted => 'Розшифровано, не HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'Це TLS-з\'єднання пройшло без розшифрування, тому заголовків і тіла не видно, лише метадані. Сертифікат у системному сховищі, тож, найімовірніше, застосунок пінить сертифікати, або хост у списку пропуску.';

  @override
  String get notDecryptedTunnelMissing =>
      'Це TLS-з\'єднання пройшло без розшифрування, тому заголовків і тіла не видно, лише метадані. Сертифікат HttpSapsan не встановлено на цьому телефоні, тому застосунки йому не довіряють; також хост може бути у списку пропуску.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'Це TLS-з\'єднання пройшло без розшифрування, тому заголовків і тіла не видно, лише метадані. Зазвичай застосунок не довіряє користувацькому сертифікату; також він може пінити сертифікати, або хост у списку пропуску.';

  @override
  String get notDecryptedTlsNotHttp =>
      'З\'єднання розшифровано, але це не HTTP (наприклад, push-сповіщення чи MQTT), тому заголовків немає. Якщо обидва боки нічого не надіслали, застосунок закрив його одразу після рукостискання: деякі застосунки самі перевіряють сертифікат сервера й відключаються.';

  @override
  String get notDecryptedTcp =>
      'Це звичайне TCP-з\'єднання, не HTTP: записано лише обсяг даних.';

  @override
  String flowErrorCertMissing(String r) {
    return 'Застосунок відхилив сертифікат HttpSapsan$r: його не встановлено на цьому телефоні, тому йому не довіряє жоден застосунок. Встановіть його на екрані «Сертифікат». Тепер хост іде без розшифрування, лише метадані.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'Застосунок відхилив сертифікат HttpSapsan$r, хоча він у системному сховищі: найімовірніше, застосунок пінить сертифікати. Тепер хост іде без розшифрування, лише метадані.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'Застосунок відхилив сертифікат HttpSapsan$r: з Android 17 самого системного сховища замало. Встановіть сертифікат ще раз, і HttpSapsan додасть те, чого бракує. Поки що хост іде без розшифрування, лише метадані.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'Застосунок не довіряє користувацькому сертифікату HttpSapsan$r. З Android 7 більшість застосунків довіряють лише системним сертифікатам, якщо не дозволили користувацькі; деякі ще й пінять. Тепер хост іде без розшифрування, лише метадані.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'Застосунок закрив з\'єднання під час TLS-рукостискання$r, не відмовившись від сертифіката. Браузери часто так скасовують запити; якщо застосунок робитиме так і далі на цьому хості, хост піде без розшифрування.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Сервер недоступний:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Помилка з\'єднання із сервером:$rest';
  }

  @override
  String get flowErrorTimeout => 'Час з\'єднання вичерпано';

  @override
  String storeName(String n) {
    return 'Назва в системному сховищі: $n';
  }

  @override
  String get userStore => 'Користувацьке';

  @override
  String get systemStore => 'Системне';

  @override
  String get trustedYes => 'довіряє';

  @override
  String get trustedNo => 'ні';

  @override
  String get certIntro =>
      'Сертифікат створено на цьому телефоні, його ключ не залишає пристрій. Застосунки розшифровуються через HttpSapsan, лише якщо довіряють цьому сертифікату.';

  @override
  String get withRoot => 'З root (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Чекаю на відповідь менеджера root…';

  @override
  String get rootGranted =>
      'Доступ root надано. Сертифікат потрапить у системне сховище (усі застосунки) і в користувацьке (Chrome).';

  @override
  String get rootPresent =>
      'На телефоні є su, але доступу root у HttpSapsan ще немає. Натисніть кнопку й дозвольте HttpSapsan у менеджері root.';

  @override
  String get rootDenied =>
      'Доступ root не надано: відмова, немає відповіді вчасно або su на цьому пристрої не працює (як на емуляторах). Дозвольте HttpSapsan у менеджері root і спробуйте ще раз.';

  @override
  String get rootMissing =>
      'Root не знайдено. KernelSU і APatch приховують su від застосунків, яким не дозволили: спершу дозвольте HttpSapsan у менеджері root. У Magisk приберіть HttpSapsan з DenyList. Потім натисніть кнопку.';

  @override
  String get rootStillMissing =>
      'Жоден менеджер root не відповів: su для HttpSapsan не видно. У KernelSU чи APatch дозвольте HttpSapsan у менеджері root, у Magisk приберіть його з DenyList, потім спробуйте ще раз.';

  @override
  String get checkRootAgain => 'Перевірити ще раз';

  @override
  String get rootLost =>
      'Доступ root більше не працює: su зник або відмовляє HttpSapsan.';

  @override
  String get askRoot => 'Надати доступ root';

  @override
  String get askRootAgain => 'Спробувати знову';

  @override
  String get iHaveRoot => 'У мене є root';

  @override
  String get rootNotGranted => 'Доступ root не надано.';

  @override
  String get rootAccess => 'Доступ root';

  @override
  String get rootStateGrantedCa =>
      'Надано: сертифікат можна встановити в системне сховище';

  @override
  String get rootStatePresentCa =>
      'Ще не надано: потрібен, щоб встановити сертифікат у системне сховище';

  @override
  String get rootStateDenied =>
      'Не надано: дозвольте HttpSapsan у менеджері root';

  @override
  String get rootStateMissing =>
      'Не знайдено. KernelSU, APatch: спершу дозвольте HttpSapsan у менеджері root; Magisk: приберіть його з DenyList';

  @override
  String get systemInstallTitle => 'Системне сховище';

  @override
  String get reinstall => 'Встановити знову';

  @override
  String get saveModuleShort => 'Модуль Magisk';

  @override
  String get installNow => 'Встановити зараз';

  @override
  String get installNowHint =>
      'Діє одразу, зокрема для вже запущених застосунків. Системна копія діє до перезавантаження, користувацька лишається.';

  @override
  String get installedUntilReboot => 'Встановлено';

  @override
  String get removeCaQuestion => 'Прибрати сертифікат?';

  @override
  String get removeCaText =>
      'Його буде прибрано із системного й користувацького сховищ. HTTPS усіх застосунків перестане розшифровуватися, доки ви не встановите його знову.';

  @override
  String get removeShort => 'Прибрати';

  @override
  String get removedCa => 'Сертифікат прибрано';

  @override
  String moduleSaved(String p) {
    return 'Модуль збережено в $p. Встановіть його в Magisk, KernelSU або APatch і перезавантажте телефон.';
  }

  @override
  String get withoutRoot => 'Без root';

  @override
  String get withoutRootText =>
      'Android 7 і новіші дозволяють застосункам довіряти користувацьким сертифікатам, лише якщо ті це дозволяють (debug-збірки, окремі застосунки, Chrome). Інші застосунки показуються як «лише метадані»: хости, обсяги й час, без вмісту.';

  @override
  String get userInstallSteps =>
      'У Налаштуваннях: Безпека (і конфіденційність) › Інші налаштування безпеки › Шифрування й облікові дані › Установити сертифікат › Сертифікат ЦС › Усе одно встановити, далі виберіть файл у Download/HttpSapsan. Якщо шлях інший, знайдіть у пошуку Налаштувань «сертифікат ЦС».';

  @override
  String get stillRefuse => 'Застосунки, які все одно відмовляють';

  @override
  String get stillRefuseText =>
      'Застосунки з pinning відхиляють навіть системний CA. HttpSapsan це помічає, пропускає хост без розшифрування, щоб застосунок працював, і показує його в Налаштуваннях › Хости без розшифрування.';

  @override
  String get newCert => 'Створити новий сертифікат';

  @override
  String get newCertQuestion => 'Створити новий сертифікат?';

  @override
  String get newCertText =>
      'Поточний перестане працювати. Видаліть його самостійно в налаштуваннях Android, далі встановіть новий.';

  @override
  String get newCertRootText =>
      'Поточний перестане працювати, і його буде прибрано зі сховищ сертифікатів. Далі встановіть новий.';

  @override
  String get cancel => 'Скасувати';

  @override
  String get leaveEditTitle => 'Відкинути зміни?';

  @override
  String get leaveEditText => 'Те, що ви тут змінили, не збережено.';

  @override
  String get leaveEditStay => 'Редагувати далі';

  @override
  String get leaveEditLeave => 'Відкинути';

  @override
  String get makeNew => 'Створити';

  @override
  String get newCertDone => 'Новий сертифікат створено';

  @override
  String get searchApps => 'Пошук застосунків';

  @override
  String get debuggable => 'debug-збірка';

  @override
  String get language => 'Мова';

  @override
  String get languageSystem => 'Як у телефоні';

  @override
  String get theme => 'Тема';

  @override
  String get themeLight => 'Світла';

  @override
  String get themeDark => 'Темна';

  @override
  String get themeWarm => 'Темна тепла';

  @override
  String get themeDracula => 'Дракула';

  @override
  String get blur => 'Розмиття';

  @override
  String get blurText =>
      'Вміст під панелями м\'яко розмивається. Вимкніть, якщо прокрутка гальмує';

  @override
  String get floating => 'Плаваюче вікно';

  @override
  String get holdNotify => 'Рішення у сповіщеннях';

  @override
  String get holdNotifyText =>
      'Утриманий запит спливає поверх будь-якого застосунку з кнопками «Пропустити», «Відкинути» і «Змінити», а не в плаваючому вікні.';

  @override
  String get holdNotifyBlocked =>
      'Сповіщення зараз не можуть спливати: їх вимкнено для HttpSapsan або ввімкнено «Не турбувати».';

  @override
  String get holdNotifyBlockedFloating => 'Поки так, працює плаваюче вікно.';

  @override
  String get floatingText =>
      'Якщо вийти під час перехоплення, HttpSapsan лишиться в маленькому вікні з живим переліком запитів.';

  @override
  String get shrink => 'Зменшити до плаваючого вікна';

  @override
  String get deleted => 'Видалено';

  @override
  String get decryptHttps => 'Розшифровувати HTTPS';

  @override
  String get decryptHttpsText =>
      'Вимкнено: TLS-з\'єднання лише показуються, без розшифрування';

  @override
  String get autoBypass => 'Пропускати хости, що відхиляють сертифікат';

  @override
  String get autoBypassText =>
      'Застосунок працює далі, а хост показує лише метадані';

  @override
  String get blockQuic => 'Блокувати QUIC (HTTP/3)';

  @override
  String get blockQuicText =>
      'Застосунки переходять на HTTP/2 через TCP, який можна розшифрувати';

  @override
  String get privateDnsNote =>
      'Приватний DNS увімкнено: деякі хости можуть не розшифруватися';

  @override
  String get timeSend => 'Надсилання';

  @override
  String get timeWait => 'Очікування сервера';

  @override
  String get timeReceive => 'Отримання';

  @override
  String get connReused => 'З\'єднання вже було відкрите';

  @override
  String get keepHistory => 'Зберігати запити';

  @override
  String get keepHistoryText => 'До 7 днів, лише на цьому телефоні';

  @override
  String get insecure => 'Приймати будь-який сертифікат сервера';

  @override
  String get insecureText =>
      'Для серверів із самопідписаним сертифікатом. Приховує справжній MITM.';

  @override
  String bodyLimit(int mb) {
    return 'Тіло на запит: до $mb МБ';
  }

  @override
  String get undecryptedHosts => 'Хости без розшифрування';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'У списку: $n · Автоматично: $auto';
  }

  @override
  String get advancedSettings => 'Додатково';

  @override
  String get insecureOn => 'Приймається будь-який сертифікат сервера';

  @override
  String get neverDecrypt => 'Ніколи не розшифровувати ці хости';

  @override
  String get bypassHelper => 'По одному в рядку, * означає будь-що';

  @override
  String autoBypassed(int n) {
    return 'Автоматично пропущені хости ($n)';
  }

  @override
  String get autoBypassedText =>
      'Застосунки відхилили сертифікат для цих хостів. Список діє, доки сертифікат не встановлять чи не змінять; скиньте, щоб спробувати знову зараз.';

  @override
  String get resetAll => 'Скинути все';

  @override
  String get done => 'Готово';

  @override
  String get unitB => 'Б';

  @override
  String get unitKB => 'КБ';

  @override
  String get unitMB => 'МБ';

  @override
  String get unitMs => 'мс';

  @override
  String get unitS => 'с';

  @override
  String get saveAsFile => 'Зберегти як файл';

  @override
  String get bodyParts => 'Частини';

  @override
  String binaryBody(String size) {
    return 'Бінарне тіло, $size';
  }

  @override
  String get binaryBodySent =>
      'Надсилається як є, байт у байт. Очистьте його, щоб ввести текстове тіло.';

  @override
  String savedTruncated(String p, String size) {
    return 'Збережено в $p. Тіло обрізане за лімітом розміру: збережено лише перші $size.';
  }

  @override
  String get savePart => 'Зберегти';

  @override
  String get bodyModeRaw => 'Як є';

  @override
  String get bodyModeMultipart => 'Форма (multipart)';

  @override
  String get pickFile => 'Вибрати файл';

  @override
  String get replaceFile => 'Замінити файл';

  @override
  String get removeFile => 'Прибрати файл';

  @override
  String fileTooLarge(String size) {
    return 'Файл більший за $size, його не можна взяти тілом запиту.';
  }

  @override
  String get fileReadFailed => 'Не вдалося прочитати файл.';

  @override
  String get formTextField => 'Текстове поле';

  @override
  String get formFileField => 'Файлове поле';

  @override
  String get formNoFile => 'Файл не вибрано';

  @override
  String get formUnnamedFile => 'Файл без імені';

  @override
  String get formEmpty => 'Полів ще немає. Додайте текстове або файлове поле.';

  @override
  String get formRemoveField => 'Прибрати поле';

  @override
  String get interceptTitle => 'Утримання запитів';

  @override
  String get interceptRulesMenu => 'Правила утримання';

  @override
  String get interceptToggle => 'Утримання запитів';

  @override
  String get interceptOffText =>
      'Утримувати запити за правилами, доки ви не вирішите тут або у вебі на комп\'ютері';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Увімкнено: $n правила утримують запити',
      many: 'Увімкнено: $n правил утримують запити',
      few: 'Увімкнено: $n правила утримують запити',
      one: 'Увімкнено: $n правило утримує запити',
      zero: 'Увімкнено, але жодне правило нічого не утримує',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Запрацює з першого запиту після «Старт». «Стоп» вимкне його.';

  @override
  String get interceptShieldTooltip => 'Утримання запитів увімкнено';

  @override
  String get interceptNoDecider =>
      'Утримання ввімкнено, але плаваюче вікно й десктоп-режим вимкнено. Щойно ви вийдете з HttpSapsan, вирішувати буде нікому, тож запити йтимуть без утримання.';

  @override
  String get interceptOpenDesktop => 'Десктоп-режим';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Утримано $n запиту',
      many: 'Утримано $n запитів',
      few: 'Утримано $n запити',
      one: 'Утримано $n запит',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Торкніться запиту, щоб вирішити, або пропустіть усі без змін.';

  @override
  String get interceptReleaseAll => 'Пропустити все';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Пропущено $n запиту',
      many: 'Пропущено $n запитів',
      few: 'Пропущено $n запити',
      one: 'Пропущено $n запит',
      zero: 'Нічого не утримувалось',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'Утримані запити з\'являються нагорі розділу «Трафік». Пропустіть, змініть або відкиньте їх тут, у плаваючому вікні чи у вебі на комп\'ютері (десктоп-режим). Запити утримуються, лише поки щось із цього відкрито.';

  @override
  String get interceptQuicNote =>
      'Поки утримання ввімкнено, QUIC (HTTP/3) блокується, і застосунки переходять на HTTP/2 або HTTP/1.1, які можна утримати.';

  @override
  String get interceptRules => 'Правила';

  @override
  String get interceptNoRules =>
      'Правил ще немає. Без правила, що утримує, нічого не утримується.';

  @override
  String get interceptAddRule => 'Додати правило';

  @override
  String get interceptTimer => 'Час на рішення';

  @override
  String interceptSeconds(int n) {
    return '$n с';
  }

  @override
  String get interceptTimerText =>
      'Застосунки зазвичай чекають на відповідь від 10 до 30 секунд.';

  @override
  String get interceptAutoAction => 'Коли час вийшов';

  @override
  String get interceptAutoForward => 'Пропустити без змін';

  @override
  String get interceptAutoSynthetic => 'Відкинути з 502 Bad Gateway';

  @override
  String get interceptAutoSyntheticText =>
      'Застосунок отримує помилку від HttpSapsan, сервер не отримує нічого';

  @override
  String get interceptAutoAbort => 'Обірвати з\'єднання';

  @override
  String get interceptAutoAbortText =>
      'Застосунок бачить обрив і може надіслати запит повторно';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'Одночасно утримується до $held запитів, до $perAppHost на застосунок і хост, з тілом до $mb МБ. Решта йде без очікування.';
  }

  @override
  String get interceptNewRule => 'Нове правило';

  @override
  String get interceptEditRule => 'Правило';

  @override
  String get interceptActionHold => 'Утримувати';

  @override
  String get interceptActionSkip => 'Не утримувати';

  @override
  String get interceptActionHoldText =>
      'Запити, що збіглися, чекають на ваше рішення.';

  @override
  String get interceptActionSkipText =>
      'Запити, що збіглися, ніколи не утримуються, хоч би що казали інші правила.';

  @override
  String get interceptApp => 'Застосунок';

  @override
  String get interceptAnyApp => 'Будь-який застосунок';

  @override
  String get interceptAppPackageHint => 'Пакет, наприклад com.example.app';

  @override
  String get interceptAddPackage => 'Додати пакет';

  @override
  String get interceptHost => 'Хост';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Кілька через кому. Порожньо: будь-який хост. *.example.com охоплює піддомени, але не сам example.com.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'Це не хост: $hosts. Введіть ім\'я на зразок api.example.com, без https:// і шляху; порт після двокрапки.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'Це не хост: $hosts. Введіть ім\'я на зразок api.example.com, без https:// і шляху.';
  }

  @override
  String get interceptAnyHost => 'будь-який хост';

  @override
  String get interceptPath => 'Шлях';

  @override
  String get interceptPathPrefix => 'Починається з';

  @override
  String get interceptPathGlob => 'Маска з *';

  @override
  String get interceptPathHelp =>
      'Порожньо: будь-який шлях. Початок порівнюється разом із параметрами запиту.';

  @override
  String get interceptPathPrefixStar =>
      '«Починається з» порівнює текст як є, разом із *. Для маски виберіть «Маска з *».';

  @override
  String get interceptMethods => 'Методи';

  @override
  String get interceptAnyMethod => 'Нічого не вибрано: будь-який метод.';

  @override
  String get interceptHttpsOnly => 'Лише HTTPS';

  @override
  String get interceptHttpsOnlyText =>
      'Запити відкритим HTTP це правило не утримує';

  @override
  String get interceptSave => 'Зберегти';

  @override
  String get interceptDeleteRule => 'Видалити правило';

  @override
  String get interceptRuleDeleted => 'Правило видалено';

  @override
  String heldSection(int n) {
    return 'Утримано ($n)';
  }

  @override
  String get heldBadge => 'Утримано';

  @override
  String get heldForward => 'Пропустити';

  @override
  String get heldDrop => 'Відкинути';

  @override
  String get heldDropHint =>
      'Відкинути: застосунок отримає 502 Bad Gateway, сервер нічого не отримає';

  @override
  String get heldEdit => 'Змінити';

  @override
  String get heldEditForward => 'Змінити й пропустити';

  @override
  String get heldForwardUnchanged => 'Пропустити без змін';

  @override
  String heldExtend(int n) {
    return '+$n с';
  }

  @override
  String get heldExtendHint =>
      'Застосунок може перестати чекати раніше: OkHttp зазвичай чекає 10 с';

  @override
  String get heldSkipHost => 'Не утримувати цей хост';

  @override
  String get heldSkipPath => 'Не утримувати цей шлях';

  @override
  String get heldCopyToComposer => 'Надіслати копію в редактор';

  @override
  String get heldMore => 'Інші дії';

  @override
  String heldAutoForwardIn(int n) {
    return 'Пропуститься сам через $n с';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Відкинеться сам через $n с';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'З\'єднання обірветься через $n с';
  }

  @override
  String get heldSendAnyway => 'Надіслати все одно';

  @override
  String get heldSendCopy => 'Надіслати копію';

  @override
  String get heldGoneText =>
      'Застосунок перестав чекати, тож запит не дійшов до сервера. HttpSapsan може надіслати його сам, відповідь з\'явиться в списку.';

  @override
  String get heldTruncatedTitle => 'Тіло обрізане';

  @override
  String get heldTruncatedText =>
      'Збережено лише початок тіла (ліміт тіла в налаштуваннях), а повний запит пішов разом із застосунком. Сервер отримає обрізане тіло.';

  @override
  String get heldSendTruncated => 'Надіслати обрізаним';

  @override
  String get heldOutcomeForwarded => 'Пропущено без змін';

  @override
  String get heldOutcomeModified => 'Змінено й пропущено';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Відкинуто: застосунок отримав $status';
  }

  @override
  String get heldOutcomeAborted => 'З\'єднання обірвано';

  @override
  String get heldOutcomeAutoForwarded => 'Час вийшов: пропущено без змін';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'Час вийшов: відкинуто, застосунок отримав $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'Час вийшов: з\'єднання обірвано';

  @override
  String get heldOutcomeGone => 'Застосунок уже не чекає';

  @override
  String get heldOutcomeReleased => 'Пропущено без рішення';

  @override
  String get heldDecidedWeb => 'Вирішено у вебі';

  @override
  String get heldDecidedPhone => 'Вирішено на телефоні';

  @override
  String heldInvalid(String error) {
    return 'Зміну не прийнято: $error';
  }

  @override
  String get heldErrUrlSpaces => 'в адресі є пробіли або керівні символи';

  @override
  String get heldErrOnlyPath =>
      'змінити можна лише шлях і параметри: схема, хост і порт лишаються';

  @override
  String heldErrHeaderValue(String name) {
    return 'значення заголовка $name має перенос рядка або недозволений символ';
  }

  @override
  String get heldNotHeld => 'Цей запит уже не утримується';

  @override
  String notJson(int line) {
    return 'Це не JSON: перевірте рядок $line.';
  }

  @override
  String get rowNoName => 'Без назви не надсилається й не зберігається.';

  @override
  String get urlWrong => 'Адреса запиту неправильна. Перевірте її.';

  @override
  String requestNotSent(String error) {
    return 'Запит не надіслано: $error';
  }

  @override
  String get bodyNotSaved => 'Не вдалося зберегти файл.';

  @override
  String interceptReleaseFailed(String error) {
    return 'Не вдалося пропустити запити: $error';
  }

  @override
  String get heldEditsKept =>
      'Ваші зміни з ним не пішли. Вони лишилися тут: їх можна надіслати копією.';

  @override
  String get collVarNameFixed =>
      'Цю назву використовують запити. Змінити її можна у змінних колекції.';

  @override
  String heldRuleAdded(String what) {
    return 'Правило додано: $what більше не утримується';
  }

  @override
  String get icClientGone =>
      'Застосунок перестав чекати, поки запит був утриманий; його не надіслано';

  @override
  String get icRepeatAborted =>
      'Обірвано HttpSapsan: такий самий запит щойно обірвали';

  @override
  String get icStoppedBefore =>
      'Захоплення зупинилося до утримання запиту; його не надіслано';

  @override
  String get icAborted => 'Обірвано утриманням HttpSapsan: запит не надіслано';

  @override
  String get icStoppedHeld =>
      'Захоплення зупинилося, поки запит був утриманий; його не надіслано';

  @override
  String get mocksMenu => 'Моки й переписування';

  @override
  String get mocksTitle => 'Моки й переписування';

  @override
  String get mocksToggle => 'Моки ввімкнено';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Увімкнено $n правила',
      many: 'Увімкнено $n правил',
      few: 'Увімкнено $n правила',
      one: 'Увімкнено $n правило',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'Увімкнено, але жодне правило не ввімкнене';

  @override
  String get mocksOffText => 'Вимкнено: жодне правило нічого не змінює';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Моки ввімкнено: $n правила',
      many: 'Моки ввімкнено: $n правил',
      few: 'Моки ввімкнено: $n правила',
      one: 'Моки ввімкнено: $n правило',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Відповідати замість сервера або змінювати запити й відповіді самостійно, без утримання';

  @override
  String get mocksStayOnNote =>
      'Правила працюють самі й, на відміну від утримання, не вимикаються між захопленнями. Вимкніть їх тут, коли закінчите.';

  @override
  String get mocksOrderNote =>
      'Правила застосовуються в порядку списку: з кожного типу перше ввімкнене правило, що збіглося. Перетягніть, щоб змінити порядок.';

  @override
  String get mocksBypassNote =>
      'Правила не діють на трафік самого HttpSapsan і на хости, що йдуть без розшифрування (обхід).';

  @override
  String get mocksRules => 'Правила';

  @override
  String get mocksNoRules => 'Правил ще немає.';

  @override
  String get mockAddRule => 'Додати правило';

  @override
  String get mockExport => 'Експортувати правила';

  @override
  String get mockImport => 'Імпортувати правила';

  @override
  String get mockResetHits => 'Скинути лічильники';

  @override
  String get mockImportTitle => 'Імпорт правил';

  @override
  String mockImportText(String name) {
    return 'Додати правила з $name після наявних чи замінити ними всі правила?';
  }

  @override
  String get mockImportAppend => 'Додати';

  @override
  String get mockImportReplace => 'Замінити всі';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Імпортовано $n правила',
      many: 'Імпортовано $n правил',
      few: 'Імпортовано $n правила',
      one: 'Імпортовано $n правило',
      zero: 'Жодного правила не імпортовано',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n правила відповідають файлами, яких немає на цьому телефоні. Їх вимкнено: відкрийте кожне й виберіть файл заново.',
      many:
          '$n правил відповідають файлами, яких немає на цьому телефоні. Їх вимкнено: відкрийте кожне й виберіть файл заново.',
      few:
          '$n правила відповідають файлами, яких немає на цьому телефоні. Їх вимкнено: відкрийте кожне й виберіть файл заново.',
      one:
          '$n правило відповідає файлом, якого немає на цьому телефоні. Його вимкнено: відкрийте його й виберіть файл заново.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson => 'Це не файл правил (очікується JSON).';

  @override
  String get mockGotIt => 'Гаразд';

  @override
  String get mockActionMock => 'Підмінити відповідь';

  @override
  String get mockActionMockText =>
      'HttpSapsan відповідає сам, сервер не викликається.';

  @override
  String get mockActionRewriteResponse => 'Переписати відповідь';

  @override
  String get mockActionRewriteResponseText =>
      'Запит іде на сервер, а у відповіді змінюються статус, заголовки чи тіло.';

  @override
  String get mockActionRewriteRequest => 'Переписати запит';

  @override
  String get mockActionRewriteRequestText =>
      'Метод, шлях, параметри, заголовки чи тіло змінюються перед відправкою.';

  @override
  String get mockNewRule => 'Нове правило';

  @override
  String get mockEditRule => 'Змінити правило';

  @override
  String get mockDeleteRule => 'Видалити правило';

  @override
  String get mockRuleDeleted => 'Правило видалено';

  @override
  String get mockDeleteTitle => 'Видалити правило?';

  @override
  String mockDeleteFileText(String name) {
    return 'Разом із ним видаляється файл тіла $name. Це не можна скасувати.';
  }

  @override
  String mockRuleGone(int id) {
    return 'Правила #$id вже немає';
  }

  @override
  String get mockName => 'Назва';

  @override
  String get mockNameHint => 'Необов\'язково, для списку';

  @override
  String get mockMatchHeading => 'Які запити';

  @override
  String get mockQueryMatch => 'Параметр запиту';

  @override
  String get mockQueryMatchHelp =>
      'Необов\'язково. Порожнє значення: будь-яке. * означає будь-який текст.';

  @override
  String get mockQueryNameNeeded => 'Введіть назву параметра.';

  @override
  String get mockMatchesAll =>
      'Не задано ні застосунку, ні хоста, ні шляху: правило діє на кожен розшифрований запит.';

  @override
  String get mockResponseHeading => 'Відповідь';

  @override
  String get mockRequestHeading => 'Запит';

  @override
  String get mockStatus => 'Статус';

  @override
  String get mockStatusKeep => 'Як від сервера';

  @override
  String get mockStatusHelpMock => 'Від 200 до 599. Порожньо: 200.';

  @override
  String get mockStatusHelpRewrite =>
      'Від 200 до 599. Порожньо: статус сервера лишається.';

  @override
  String get mockStatusRange => 'Статус від 200 до 599.';

  @override
  String get mockMethod => 'Метод';

  @override
  String get mockKeep => 'Без змін';

  @override
  String get mockMethodInvalid => 'Некоректний метод.';

  @override
  String get mockNewPath => 'Шлях';

  @override
  String get mockNewPathHelp =>
      'Новий шлях від /, без параметрів. Порожньо: без змін.';

  @override
  String get mockNewPathInvalid =>
      'Почніть із /, без ?, #, пробілів, лапок, фігурних дужок, < > [ ] | \\ ^ ` і нелатинських символів (закодуйте їх через %).';

  @override
  String get mockQueryOps => 'Параметри запиту';

  @override
  String get mockHeaders => 'Заголовки';

  @override
  String get mockHeaderOps => 'Зміни заголовків';

  @override
  String get mockHeadersHelp =>
      'Content-Length ставиться за тілом. Без Content-Type тип визначається за текстом або файлом.';

  @override
  String get mockHttpsOnlyText =>
      'Запити відкритим HTTP під це правило не підпадають';

  @override
  String get mockResponseBodyHint => 'Тіло відповіді';

  @override
  String get mockAddHeader => 'Додати заголовок';

  @override
  String get mockAddParam => 'Додати параметр';

  @override
  String get mockRemoveRow => 'Прибрати';

  @override
  String get mockOpSet => 'Замінити';

  @override
  String get mockOpAdd => 'Додати';

  @override
  String get mockOpRemove => 'Прибрати';

  @override
  String mockHeaderInvalid(String name) {
    return 'Це не назва заголовка: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return '$name ставить HttpSapsan, його не можна змінити.';
  }

  @override
  String get mockValueBreak => 'Значення не може мати переносів рядка.';

  @override
  String get mockQueryInvalid =>
      'У параметрі не може бути керувальних символів.';

  @override
  String get mockBodyNone => 'Порожнє';

  @override
  String get mockBodyInline => 'Текст';

  @override
  String get mockBodyFile => 'Файл';

  @override
  String get mockBodyFindReplace => 'Знайти й замінити';

  @override
  String get mockBodyNoneHelp => 'Відповідь без тіла.';

  @override
  String get mockBodyKeepHelp => 'Тіло йде як є.';

  @override
  String mockInlineHelp(String size) {
    return '$size з 1 МБ. Для більшого тіла виберіть «Файл».';
  }

  @override
  String get mockInlineTooLarge =>
      'Понад 1 МБ: для такого тіла виберіть «Файл».';

  @override
  String mockBodyBinary(String size) {
    return 'Двійкове тіло, $size';
  }

  @override
  String get mockClear => 'Очистити';

  @override
  String get mockFileNone => 'Файл не вибрано';

  @override
  String get mockPickFile => 'Вибрати файл';

  @override
  String get mockReplaceFile => 'Вибрати інший';

  @override
  String get mockFileHelp =>
      'До 100 МБ. Файл копіюється в HttpSapsan, тож правило працює й після видалення оригіналу. Він віддається з диска, а не з пам\'яті.';

  @override
  String get mockFileTooLarge => 'Файл більший за 100 МБ.';

  @override
  String get mockFilesFull =>
      'Файли тіл уже займають 1 ГБ. Спершу видаліть правила з файлами.';

  @override
  String mockFileFailed(String error) {
    return 'Не вдалося скопіювати файл: $error';
  }

  @override
  String get mockFind => 'Знайти';

  @override
  String get mockReplaceWith => 'Замінити на';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Без урахування регістру';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 вставляють знайдені групи.';

  @override
  String get mockAddPair => 'Додати пару';

  @override
  String get mockFindEmpty => 'Введіть текст для пошуку.';

  @override
  String mockTooManyPairs(int n) {
    return 'Не більше $n пар.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Пари застосовуються по черзі до розпакованого тіла (gzip, br та інші) до 16 МБ; результат іде нестиснутим. Якщо нічого не знайдено, тіло йде як було.';

  @override
  String get mockDelay => 'Затримка';

  @override
  String get mockNoDelay => 'Немає';

  @override
  String get mockDelayHelp => 'Затримує відповідь до 60 с: повільна мережа.';

  @override
  String get mockWarnSwitchOff =>
      'Моки вимкнено: правило збережеться, але нічого не робитиме, доки їх не ввімкнути.';

  @override
  String get mockWarnOwnApp =>
      'Трафік самого HttpSapsan ніколи не змінюється: це правило ніколи не спрацює.';

  @override
  String get mockWarnNotCaptured =>
      'Жоден із застосунків правила зараз не захоплюється: воно спрацює, лише коли хоч один із них буде.';

  @override
  String mockWarnBypass(String hosts) {
    return 'У деяких або всіх застосунках ці хости йдуть без розшифрування (обхід), тож правило там не діє: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Спрацювало $n рази',
      many: 'Спрацювало $n разів',
      few: 'Спрацювало $n рази',
      one: 'Спрацювало $n раз',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Ще не спрацьовувало';

  @override
  String mockShadowed(String name) {
    return 'Не діє: на ці самі запити раніше спрацьовує «$name»';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Не діє: на ці запити відповідає мок «$name»';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n заголовка',
      many: '$n заголовків',
      few: '$n заголовки',
      one: '$n заголовок',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n параметра',
      many: '$n параметрів',
      few: '$n параметри',
      one: '$n параметр',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Взяти тип із файлу: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n заміни',
      many: '$n замін',
      few: '$n заміни',
      one: '$n заміна',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'без тіла';

  @override
  String mockBodyInlineSize(String size) {
    return 'тіло $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'файл $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'затримка $time';
  }

  @override
  String get mockTag => 'Мок';

  @override
  String get rewrittenTag => 'Переписано';

  @override
  String get mockFromResponse => 'Створити мок із цієї відповіді';

  @override
  String get mockFromRequest => 'Створити мок';

  @override
  String get mockTraceTitle => 'Правила моків';

  @override
  String mockTraceAnswered(String rule) {
    return 'Відповіло правило $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Відповідь переписало правило $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Запит переписало правило $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'Сервер відповів $status';
  }

  @override
  String get mockTraceBodyChanged => 'Тіло змінено.';

  @override
  String mockTraceDelay(String time) {
    return 'Затримано на $time';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'Правило $rule збіглося, але пропущене: $reason';
  }

  @override
  String get mockTraceOriginalRequest => 'Запит, як його надіслав застосунок';

  @override
  String get mockTraceOriginalHeaders => 'Заголовки, як їх надіслав сервер';

  @override
  String get mockSkipTooLarge => 'тіло більше за 16 МБ';

  @override
  String get mockSkipSlow => 'тіло надходило надто повільно';

  @override
  String get mockSkipStreaming => 'потік (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'тіло не розпаковується';

  @override
  String get mockSkipFileMissing => 'файлу тіла немає';

  @override
  String get mockSkipClientBody => 'не вдалося прочитати тіло запиту';

  @override
  String get mockErrFileMissing => 'Файлу тіла немає; виберіть його заново.';

  @override
  String get mockErrNoFlow => 'Запиту вже немає в списку.';

  @override
  String get mockErrNoResponse =>
      'Запит не має відповіді, яку можна скопіювати.';

  @override
  String get mockErrNotEnded => 'Відповідь ще не завершилась.';

  @override
  String get mockErrTruncated =>
      'Тіло відповіді обрізане лімітом захоплення, тож його не можна скопіювати цілком.';

  @override
  String get mockErrUndecodable => 'Тіло відповіді не розпаковується.';

  @override
  String mockErrRegex(String detail) {
    return 'Некоректний регулярний вираз: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'Не більше $n правил.';
  }

  @override
  String get mockSkipBadUrl => 'не вдалося скласти нову адресу';

  @override
  String get mockErrReplaceLong =>
      'Текст для пошуку чи заміни довший за 64 КБ.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Текстові тіла всіх правил разом займають понад $max МБ. Збережіть великі як файли.';
  }

  @override
  String get welcomeTitle => 'Вітаємо в HttpSapsan!';

  @override
  String get welcomeAll => 'Куди вони звертаються';

  @override
  String get welcomeAllText =>
      'Виберіть застосунок і побачите, до яких серверів він ходить, коли і скільки даних передає.';

  @override
  String get welcomeContentText =>
      'Зазвичай це зашифровано. Щоб прочитати вміст, потрібен сертифікат, і ми покажемо, як його встановити.';

  @override
  String get welcomeMetaText =>
      'Частина застосунків такому сертифікату не довіряє. Їхній вміст не відкриється, але з\'єднання ви все одно побачите.';

  @override
  String get welcomeRootText => 'З root таких застосунків буде значно менше.';

  @override
  String get welcomeVpn => 'Ваші дані лишаються у вас';

  @override
  String get welcomeVpnText =>
      'Щоб бачити трафік, HttpSapsan вмикає VPN прямо на цьому телефоні. Через нього йдуть лише вибрані вами застосунки і лише після натискання «Старт». HttpSapsan читає й записує їхній трафік і передає його далі на їхні сервери. Перехоплене розробнику HttpSapsan не надсилається. Запис лишається на телефоні, а на комп\'ютер потрапить, тільки якщо ви самі ввімкнете десктоп-режим.';

  @override
  String get agree => 'Погоджуюсь';

  @override
  String get caSave => 'Збережіть сертифікат';

  @override
  String get caInstall => 'Встановіть його в Налаштуваннях';

  @override
  String get caPick =>
      'Наприкінці виберіть збережений файл у Download/HttpSapsan. Коли повернетесь, цей екран оновиться сам.';

  @override
  String caOtherPath(String label) {
    return 'Немає такого пункту? Знайдіть «$label» у пошуку Налаштувань.';
  }

  @override
  String get caNeedsLock =>
      'На цьому телефоні немає блокування екрана. Android може попросити спершу його ввімкнути.';

  @override
  String get caUserDone =>
      'Розшифровуються браузери, ваші debug-збірки й інші застосунки, що приймають цей сертифікат. Решта показується як «лише метадані».';

  @override
  String get caInstallTitle => 'Встановлення сертифіката';

  @override
  String get oldCaTitle => 'Приберіть старий сертифікат';

  @override
  String oldCaText(String name) {
    return '«$name» більше не діє, але лишається серед користувацьких сертифікатів. Відкрийте їх і видаліть його.';
  }

  @override
  String get openCerts => 'Відкрити сертифікати';

  @override
  String get ownApp => 'Ваш власний застосунок';

  @override
  String get ownAppText =>
      'Дозвольте користувацькі сертифікати в його debug-збірці, і запити розшифруються без root. Release-збірка не зміниться.';

  @override
  String get ownAppHave =>
      'Якщо такий файл у застосунку вже є, додайте до нього лише блок debug-overrides.';

  @override
  String get ownAppPins =>
      'Якщо застосунок пінить сертифікати в коді (CertificatePinner в OkHttp), вимкніть це в debug-збірці.';

  @override
  String get ownAppFlutter =>
      'Flutter: Dart не читає цей файл. Додайте збережений сертифікат у debug-збірку й передайте його в SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'Як дозволити';

  @override
  String get firefoxSteps =>
      'У Firefox відкрийте Налаштування, «Про Firefox», торкніться логотипа п\'ять разів, а тоді в секретних налаштуваннях увімкніть «Use third party CA certificates».';

  @override
  String get newRequest => 'Новий запит';

  @override
  String get urlNeeded => 'Введіть адресу запиту.';

  @override
  String get importCurl => 'Імпорт cURL';

  @override
  String get curlImported => 'Запит заповнено з cURL.';

  @override
  String curlIgnored(String options) {
    return 'Не враховано: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Виберіть на телефоні заново: $files.';
  }

  @override
  String get curlReplaces => 'Те, що заповнено зараз, буде замінено.';

  @override
  String get curlNotCurl => 'Це не команда curl.';

  @override
  String get curlNoUrl => 'У команді немає адреси.';

  @override
  String get curlUnclosedQuote =>
      'У команді не закрито лапки: можливо, її скопійовано не повністю.';

  @override
  String get curlFill => 'Заповнити';

  @override
  String get collections => 'Колекції';

  @override
  String get collEmptyTitle => 'Колекцій ще немає';

  @override
  String get collEmptyText =>
      'Зберігайте тут запити, щоб надсилати їх знову, або імпортуйте колекцію Postman.';

  @override
  String get collNew => 'Нова колекція';

  @override
  String get collName => 'Назва колекції';

  @override
  String get collImport => 'Імпортувати';

  @override
  String get collExport => 'Експортувати для Postman';

  @override
  String get collRename => 'Перейменувати';

  @override
  String get collCreate => 'Створити';

  @override
  String collDeleteTitle(String name) {
    return 'Видалити «$name»?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Колекцію, у якій $n запиту, буде видалено з телефона. Скасувати це не можна.',
      many:
          'Колекцію, у якій $n запитів, буде видалено з телефона. Скасувати це не можна.',
      few:
          'Колекцію, у якій $n запити, буде видалено з телефона. Скасувати це не можна.',
      one:
          'Колекцію, у якій $n запит, буде видалено з телефона. Скасувати це не можна.',
      zero: 'Порожню колекцію буде видалено з телефона. Скасувати це не можна.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Папку, у якій $n запиту, буде видалено з колекції. Скасувати це не можна.',
      many:
          'Папку, у якій $n запитів, буде видалено з колекції. Скасувати це не можна.',
      few:
          'Папку, у якій $n запити, буде видалено з колекції. Скасувати це не можна.',
      one:
          'Папку, у якій $n запит, буде видалено з колекції. Скасувати це не можна.',
      zero: 'Порожню папку буде видалено з колекції. Скасувати це не можна.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'Запит буде видалено з колекції. Скасувати це не можна.';

  @override
  String collImported(String name, String requests) {
    return 'Імпортовано «$name»: $requests';
  }

  @override
  String get collNoRequests =>
      'Запитів ще немає. Натисніть і потримайте запит у трафіку, а тоді виберіть «Зберегти в колекцію».';

  @override
  String get collSaveTo => 'Зберегти в колекцію';

  @override
  String collSavedTo(String name) {
    return 'Збережено в «$name»';
  }

  @override
  String collSavedNoBody(String name) {
    return 'Збережено в «$name» без тіла: його записано не повністю';
  }

  @override
  String collAlreadyIn(String name) {
    return 'У «$name» такий запит уже є';
  }

  @override
  String collAllIn(String name) {
    return 'У «$name» усі ці запити вже є';
  }

  @override
  String collNoBodyN(int n) {
    return 'без повного тіла: $n';
  }

  @override
  String get collFlowGone => 'Цього запиту вже немає серед перехоплених.';

  @override
  String get collFiles =>
      'Файли в колекції Postman не зберігаються: виберіть їх знову перед надсиланням.';

  @override
  String get collSaved => 'Збережено';

  @override
  String get collVars => 'Змінні';

  @override
  String collVarsPick(String name) {
    return 'Позначене стане змінними колекції «$name». Значення вже взято із запитів.';
  }

  @override
  String get collVarsOffer => 'Пропонуємо';

  @override
  String get collVarsMore => 'Можна додати';

  @override
  String collVarsSave(int n) {
    return 'Зберегти, змінних: $n';
  }

  @override
  String get collVarsNone => 'Без змінних';

  @override
  String collVarInUrl(String name) {
    return '$name у URL';
  }

  @override
  String get collVarUpdate => 'оновиться';

  @override
  String get collVarOld =>
      'У колекції інше значення, його буде замінено на це.';

  @override
  String get collVarBefore => 'Було і стане';

  @override
  String get collVarSkip => 'Не робити змінною';

  @override
  String get collVarTaken => 'Така назва вже є';

  @override
  String get collVarBadName => 'У назві не може бути фігурних дужок';

  @override
  String collVarsHint(String example) {
    return 'Напишіть у запиті $example, і під час надсилання там буде значення.';
  }

  @override
  String get collVarsEmpty => 'Змінних ще немає';

  @override
  String get collVarAdd => 'Додати змінну';

  @override
  String get collVarsFresh =>
      'Токен застарів? Збережіть хост у цю колекцію ще раз або вставте нове значення тут: воно зміниться в усіх запитах.';

  @override
  String collVarDeleteText(int n) {
    return 'Запити, які без неї не надішлються: $n';
  }

  @override
  String get collVarOff => 'вимкнена';

  @override
  String get collVarOn => 'Увімкнена';

  @override
  String get collExportTitle => 'Експортувати й значення?';

  @override
  String get collExportText =>
      'У змінних можуть бути токени й ключі. Те, що записано в самих запитах, піде у файл як є.';

  @override
  String get collExportWith => 'Зі значеннями';

  @override
  String get collExportEmpty => 'Без значень';

  @override
  String collSavedVarsN(int n) {
    return 'змінних: $n';
  }

  @override
  String get collErrGone => 'Цієї колекції вже немає.';

  @override
  String get collErrItemGone => 'Цього елемента в колекції вже немає.';

  @override
  String collErrTooMany(int n) {
    return 'Колекцій може бути не більше $n. Спершу видаліть якусь.';
  }

  @override
  String collNoValue(String names) {
    return 'Немає значення для: $names';
  }

  @override
  String get collErrUrl => 'URL має починатися з http:// або https://';

  @override
  String get collErrNotJson => 'Це не файл колекції (потрібен JSON).';

  @override
  String get collErrFormat => 'Це не колекція Postman формату v2.1 або v2.0.';

  @override
  String get collErrComplex =>
      'Файл колекції пошкоджено або він надто складний.';

  @override
  String get collErrStorage =>
      'Не вдалося записати в пам\'ять телефона. Перевірте, чи є вільне місце.';

  @override
  String collErrTooLarge(int mb) {
    return 'Колекція може займати не більше $mb МБ.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'У колекції може бути не більше $n папок і запитів.';
  }

  @override
  String get welcomeIntro =>
      'Тут видно, про що ваші застосунки говорять з інтернетом.';

  @override
  String get welcomeContent => 'Що саме передають';

  @override
  String get welcomeMeta => 'Що може лишитися закритим';

  @override
  String get certInstall => 'Встановити сертифікат';

  @override
  String get certWhy => 'Навіщо потрібен сертифікат';

  @override
  String get certWhyText =>
      'Застосунки шифрують майже все, що надсилають. Із цим сертифікатом HttpSapsan зможе показати вміст, а не лише адреси. Сертифікат створено на вашому телефоні, і його ключ нікуди звідси не передається.';

  @override
  String get certByRoot => 'Встановити через root';

  @override
  String get certByHand => 'Встановити вручну';

  @override
  String get certNext => 'Далі';

  @override
  String get certSaveText =>
      'Файл з\'явиться в теці Download/HttpSapsan. На наступному кроці ви виберете його в налаштуваннях телефона.';

  @override
  String certPickFile(String name) {
    return 'Виберіть файл $name';
  }

  @override
  String get certNotYet =>
      'Сертифіката поки не видно. Відкрийте налаштування ще раз і пройдіть усі кроки до кінця.';

  @override
  String get certDone => 'Готово, сертифікат встановлено';

  @override
  String get certDoneUser =>
      'Тепер можна читати вміст браузерів та інших застосунків, які довіряють цьому сертифікату. В інших буде видно адресу, час і розмір.';

  @override
  String get certDoneSystem =>
      'Тепер можна читати вміст більшості застосунків. Після перезавантаження телефона сертифікат доведеться встановити знову. Щоб цього не робити, збережіть модуль Magisk на екрані «Сертифікат».';

  @override
  String get findings => 'Знахідки безпеки';

  @override
  String get findingsText =>
      'Шукає витоки й слабкі місця в перехоплених запитах. Нічого не йде за межі телефона.';

  @override
  String get findingsNone => 'Нічого не знайдено';

  @override
  String get findingsNoneText =>
      'Тут з\'являться витоки й слабкі місця з перехоплених запитів.';

  @override
  String get findingsHigh => 'Високі';

  @override
  String get findingsMedium => 'Середні';

  @override
  String get findingsLow => 'Низькі';

  @override
  String get findingsFalse => 'Хибні';

  @override
  String get findingsSaveFalse => 'Зберегти хибні у файл';

  @override
  String get findingsNoFalse => 'Хибних знахідок ще немає';

  @override
  String get findingsOpen => 'Відкриті';

  @override
  String get findingsConfirmed => 'Підтверджені';

  @override
  String get findingsNoOpen => 'Відкритих знахідок немає';

  @override
  String get findingsNoOpenText => 'Нові з\'являться тут.';

  @override
  String get findingsNoConfirmed => 'Підтверджених знахідок ще немає';

  @override
  String get findingsNoConfirmedText =>
      'Відкрийте знахідку й натисніть «Підтверджено», якщо вада справжня.';

  @override
  String get findingsNoFalseText =>
      'Відкрийте знахідку й натисніть «Хибна», якщо вади немає.';

  @override
  String get finding => 'Знахідка';

  @override
  String get findingCheck => 'перевірити';

  @override
  String get findingConfirmed => 'Підтверджено';

  @override
  String get findingFalse => 'Хибна';

  @override
  String get findingWhy => 'Чим це загрожує';

  @override
  String get findingFix => 'Як виправити';

  @override
  String get findingRequests => 'Запити з цією знахідкою';

  @override
  String get findingSave => 'Зберегти';

  @override
  String get findingSaved => 'Збережено';

  @override
  String get findingSavedText =>
      'Збережено разом із запитом. Знахідка залишиться у «Збережених знахідках», навіть якщо видалити трафік.';

  @override
  String get findingsSaved => 'Збережені знахідки';

  @override
  String get findingsSavedNone => 'Збережених знахідок немає';

  @override
  String get findingsSavedNoneText =>
      'Відкрийте знахідку й натисніть «Зберегти». Вона залишиться тут, навіть якщо зникне її запит, хост чи застосунок.';

  @override
  String get findingUnsaveTitle => 'Видалити збережену знахідку?';

  @override
  String get findingUnsaveText => 'Разом із нею видаляться збережені запити.';

  @override
  String get findingRequestHeader => 'Заголовок запиту';

  @override
  String get findingResponseHeader => 'Заголовок відповіді';

  @override
  String get riskHigh => 'Високий';

  @override
  String get riskMedium => 'Середній';

  @override
  String get riskLow => 'Низький';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n високої',
      many: '$n високих',
      few: '$n високі',
      one: '$n висока',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n середньої',
      many: '$n середніх',
      few: '$n середні',
      one: '$n середня',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n низької',
      many: '$n низьких',
      few: '$n низькі',
      one: '$n низька',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'Застосунок надсилає секретний ключ $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Секретний ключ $name у відповіді';
  }

  @override
  String get fdSecretWhy =>
      'Хто побачить цей трафік, зможе взяти ключ і діяти від імені сервісу: читати його дані чи витрачати його гроші.';

  @override
  String get fdSecretFix =>
      'Відкличте ключ, випустіть новий і тримайте його лише на сервері.';

  @override
  String fdTokenElsewhere(String host) {
    return 'Токен $host іде на інший сайт';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Хто отримає токен, зможе увійти як користувач.';

  @override
  String get fdTokenElsewhereFix =>
      'Надсилайте токен лише серверу, який його видав.';

  @override
  String get fdPasswordUrl => 'Пароль в адресі';

  @override
  String get fdPasswordUrlWhy =>
      'Адреси лишаються в журналах сервера, а разом з ними й пароль.';

  @override
  String get fdPasswordUrlFix => 'Надсилайте пароль у тілі запиту POST.';

  @override
  String get fdTokenUrl => 'Токен доступу в адресі';

  @override
  String get fdTokenUrlWhy =>
      'Адреси лишаються в журналах та історії. Хто прочитає їх там, потрапить в акаунт.';

  @override
  String get fdTokenUrlFix => 'Надсилайте токен у заголовку Authorization.';

  @override
  String get fdCleartextLogin => 'Вхід без шифрування';

  @override
  String get fdCleartextLoginWhy =>
      'Будь-хто в тій самій мережі Wi-Fi бачить пароль чи сесію і може увійти як користувач.';

  @override
  String get fdCleartext => 'Запити без шифрування';

  @override
  String get fdCleartextWhy =>
      'Будь-хто в тій самій мережі Wi-Fi може їх читати й змінювати.';

  @override
  String get fdPersonalClear => 'Особисті дані без шифрування';

  @override
  String get fdPersonalClearWhy =>
      'Будь-хто в тій самій мережі Wi-Fi може прочитати телефон, ім\'я чи дату народження користувача.';

  @override
  String get rulesTitle => 'Правила безпеки';

  @override
  String get rulesBuiltin => 'Вбудовані правила';

  @override
  String get rulesBuiltinNote =>
      'За цими правилами працює аналізатор. Торкніться правила, щоб побачити його повністю. Змінити їх не можна, але будь-яке можна вимкнути або зробити на його основі своє.';

  @override
  String get ruleNotReported =>
      'Низький рівень: вимкнено, доки ви не ввімкнете.';

  @override
  String get rulesSearchHint => 'Назва, id, шаблон або поле';

  @override
  String get ruleDeleted => 'Правило видалено';

  @override
  String get ruleMakeOwn => 'Зробити своє на його основі';

  @override
  String get rulesNone => 'Правил ще немає';

  @override
  String get rulesNoneText =>
      'Додайте правило або імпортуйте чужий набір, щоб перевіряти трафік за власними шаблонами.';

  @override
  String get ruleAdd => 'Додати правило';

  @override
  String get ruleEdit => 'Редагувати правило';

  @override
  String get ruleTitleLabel => 'Назва знахідки';

  @override
  String get ruleLevel => 'Рівень';

  @override
  String get rulePatternKind => 'Збіг';

  @override
  String get ruleContains => 'Містить';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Ігнорувати регістр';

  @override
  String get ruleWhere => 'Де шукати';

  @override
  String get ruleWhereHint => 'Залиште порожнім, щоб шукати скрізь.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'Заголовки запиту';

  @override
  String get ruleWhereReqBody => 'Тіло запиту';

  @override
  String get ruleWhereRespHeader => 'Заголовки відповіді';

  @override
  String get ruleWhereRespBody => 'Тіло відповіді';

  @override
  String get ruleHost => 'Хост (необов\'язково)';

  @override
  String get ruleMethod => 'Метод (необов\'язково)';

  @override
  String get ruleWhyLabel => 'Чому це важливо (необов\'язково)';

  @override
  String get ruleFixLabel => 'Як виправити (необов\'язково)';

  @override
  String get ruleDelete => 'Видалити';

  @override
  String get ruleNeedsPattern => 'Правилу потрібні назва й шаблон';

  @override
  String get regexGroupUnclosed => 'Дужка ( не закрита';

  @override
  String get regexGroupUnopened => 'Зайва дужка )';

  @override
  String get regexClassUnclosed => 'Дужка [ не закрита';

  @override
  String get regexNothingToRepeat => 'Перед знаком повтору нічого немає';

  @override
  String get regexLookAround => '(?=…), (?!…) і (?<=…) не підтримуються';

  @override
  String get regexBackReference =>
      'Посилання на групи, як-от \\1, не підтримуються';

  @override
  String get regexEscape => 'Невідома послідовність після \\';

  @override
  String get regexTooBig => 'Шаблон завеликий';

  @override
  String regexBad(String reason) {
    return 'Помилка в regex: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, символ $n';
  }

  @override
  String get rulesMine => 'Мої правила';

  @override
  String rulesOnN(int n) {
    return 'Увімкнені ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Вимкнені ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return 'увімкнено $on з $n';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n з $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Показати ще ($n)';
  }

  @override
  String get rulesSort => 'Сортування';

  @override
  String get rulesSortId => 'За номером';

  @override
  String get rulesSortName => 'За назвою';

  @override
  String get rulesSortLevel => 'Спершу високий рівень';

  @override
  String ruleBasedOn(String id) {
    return 'На основі $id';
  }

  @override
  String get ruleBasedOnText =>
      'Перевірка та сама, що й у вбудованому правилі, разом з умовами. Назва, рівень, хост, метод і списки нижче ваші.';

  @override
  String get ruleWordsHint => 'Через кому. Порожньо: як у вбудованому правилі.';

  @override
  String get ruleNeedsTitle => 'Правилу потрібна назва';

  @override
  String ruleBuiltinOn(String id) {
    return '$id теж увімкнене й знайде те саме';
  }

  @override
  String get ruleTurnOff => 'Вимкнути';

  @override
  String get rulesImport => 'Імпорт';

  @override
  String get rulesExport => 'Експорт';

  @override
  String get rulesBadFile => 'Це не список правил';

  @override
  String get settingsRules => 'Правила безпеки';

  @override
  String get settingsRulesText =>
      'Власні правила й правила спільноти для перевірки трафіку';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Додано $n правила',
      many: 'Додано $n правил',
      few: 'Додано $n правила',
      one: 'Додано $n правило',
      zero: 'Нових правил немає',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Перейдіть на HTTPS і вимкніть звичайний HTTP у застосунку.';

  @override
  String get fdJwtUnsigned => 'Токен без підпису';

  @override
  String fdJwtGuessable(String key) {
    return 'Токен із ключем, який легко вгадати: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Будь-хто може зробити такий токен для будь-якого користувача й увійти з ним.';

  @override
  String get fdJwtForgeFix =>
      'Підписуйте токени довгим випадковим ключем і не приймайте токени без підпису.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Токен діє $n дня',
      many: 'Токен діє $n днів',
      few: 'Токен діє $n дні',
      one: 'Токен діє $n день',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'Токен діє безстроково';

  @override
  String get fdJwtLongWhy => 'Вкрадений токен працюватиме весь цей час.';

  @override
  String get fdJwtLongFix =>
      'Видавайте токени на хвилини чи години й оновлюйте їх через refresh token.';

  @override
  String get fdPasswordAnswer => 'Пароль у відповіді';

  @override
  String get fdPasswordAnswerWhy =>
      'Сервер не має повертати пароль, навіть як хеш: хеш можна підібрати.';

  @override
  String get fdPasswordAnswerFix => 'Приберіть це поле з відповіді.';

  @override
  String fdClientTrusted(String field) {
    return 'Застосунок сам задає «$field»';
  }

  @override
  String get fdClientTrustedWhy =>
      'Якщо сервер цьому вірить, будь-хто підставить своє значення. Змініть його в запиті й подивіться, що зробить сервер.';

  @override
  String get fdClientTrustedFix =>
      'Рахуйте значення на сервері й не зважайте на те, що прийшло.';

  @override
  String fdObjectId(String name) {
    return 'Доступ за номером: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Якщо сервер не перевіряє власника, інший номер відкриє чужі дані. Перевірте на двох власних акаунтах.';

  @override
  String get fdObjectIdFix =>
      'Перевіряйте на сервері, що запис належить користувачу.';

  @override
  String fdSharedLogin(String login) {
    return 'Один логін на всіх: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'Застосунок входить від свого імені. Будь-хто може дістати цей пароль із застосунку й працювати із сервером замість нього.';

  @override
  String get fdSharedLoginFix =>
      'Приберіть пароль із застосунку, змініть його на сервері й давайте доступ кожному користувачу окремо.';

  @override
  String get fdUrlPhone => 'Номер телефону в адресі запиту';

  @override
  String get fdUrlEmail => 'Пошта в адресі запиту';

  @override
  String get fdUrlPersonWhy =>
      'Адреси запитів лишаються в логах серверів і проксі, а номер чи пошту легко підмінити. Перевірте на двох власних акаунтах, що відповість сервер.';

  @override
  String get fdUrlPersonFix =>
      'Передавайте це в тілі запиту, а на сервері перевіряйте, хто питає.';

  @override
  String get fdLookupPhone => 'Пошук людини за номером телефону';

  @override
  String get fdLookupEmail => 'Пошук людини за поштою';

  @override
  String get fdLookupWhy =>
      'Якщо сервер відповідає на будь-який номер чи адресу, чужі дані можна зібрати перебором. Перевірте на двох власних акаунтах.';

  @override
  String get fdLookupFix => 'Віддавайте лише дані користувача, який увійшов.';

  @override
  String fdServerError(String what) {
    return 'Помилка видає внутрішні деталі: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Видно, як побудовано код і базу даних, а це полегшує атаку.';

  @override
  String get fdServerErrorFix =>
      'Відповідайте загальним повідомленням, а деталі лишайте в журналі сервера.';

  @override
  String get fdDatabase => 'Адреса бази даних разом із паролем';

  @override
  String get fdDatabaseWhy =>
      'Хто її побачить, зможе увійти в базу й прочитати чи змінити все, якщо база відкрита з інтернету.';

  @override
  String get fdDatabaseFix =>
      'Змініть пароль, тримайте адресу лише на сервері й закрийте базу від зовнішніх підключень.';

  @override
  String fdServerFile(String what) {
    return 'Сервер віддає власний файл: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Файли сервера не призначені для користувачів. Один такий файл часто означає, що можна прочитати й інші, зокрема з паролями.';

  @override
  String get fdServerFileFix =>
      'Не складайте шлях до файлу з того, що надіслав застосунок, і перевірте, що код виконується, а не віддається як текст.';

  @override
  String get fdJavaObject => 'Застосунок надсилає об\'єкт Java';

  @override
  String get fdJavaObjectWhy =>
      'Якщо сервер розпаковує його без перевірки, змінений об\'єкт може змусити його виконати чужий код.';

  @override
  String get fdJavaObjectFix =>
      'Надсилайте прості дані, наприклад JSON. Якщо об\'єкти Java потрібні, дозвольте лише відомі класи.';

  @override
  String get fdInternal => 'Внутрішня адреса у відповіді';

  @override
  String get fdInternalWhy => 'Видно, як побудовано мережу за сервером.';

  @override
  String get fdInternalFix => 'Віддавайте лише публічні адреси.';

  @override
  String fdVersion(String version) {
    return 'Сервер називає свою версію: $version';
  }

  @override
  String get fdVersionWhy => 'Відомі вразливості цієї версії легко знайти.';

  @override
  String get fdVersionFix => 'Сховайте версію в налаштуваннях сервера.';

  @override
  String get fdCard => 'Повний номер картки у відповіді';

  @override
  String get fdCardWhy => 'Хто отримає відповідь, отримає й номер картки.';

  @override
  String get fdCardFix => 'Надсилайте лише останні чотири цифри.';

  @override
  String get fdTrackerEmail => 'Email іде в аналітику';

  @override
  String get fdTrackerPhone => 'Номер телефону йде в аналітику';

  @override
  String get fdTrackerLocation => 'Геолокація йде в аналітику';

  @override
  String get fdTrackerIban => 'Номер банківського рахунку йде в аналітику';

  @override
  String get fdTrackerWhy =>
      'Інша компанія отримує особисті дані користувача, часто без його відома.';

  @override
  String get fdTrackerFix =>
      'Не надсилайте їх або замініть випадковим ідентифікатором.';

  @override
  String get steps => 'Кроки';

  @override
  String get stepsEmptyTitle => 'Кроків ще немає';

  @override
  String get stepsEmptyText =>
      'Увімкніть знімки екрана на «Огляді», натисніть «Старт» і користуйтеся застосунком. Кожен крок покаже екран і запити того моменту.';

  @override
  String stepN(int n) {
    return 'Крок $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n запиту',
      many: '$n запитів',
      few: '$n запити',
      one: '$n запит',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'До';

  @override
  String get stepAfter => 'Після';

  @override
  String stepBackgroundN(int n) {
    return 'У фоні: $n';
  }

  @override
  String stepMoreN(int n) {
    return 'Ще $n';
  }

  @override
  String get pictureProtected => 'Застосунок не дозволяє знімати цей екран';

  @override
  String get pictureHidden => 'Застосунку не було на екрані';

  @override
  String get pictureStopped => 'Знімання вже зупинилося';

  @override
  String get pictureGone => 'Видалено, щоб звільнити місце';

  @override
  String get filmScreen => 'Знімки екрана';

  @override
  String get filmTitle => 'Що було на екрані?';

  @override
  String get filmText =>
      'Коли застосунок надсилає запити, HttpSapsan робить знімок екрана до них і після відповідей. Знімки лишаються на цьому телефоні.';

  @override
  String get filmOneApp =>
      'Android запитає, що показувати. Виберіть один застосунок: тоді сповіщення та інші застосунки на знімки не потраплять.';

  @override
  String get filmWhole =>
      'Знімається весь екран, разом зі сповіщеннями та іншими застосунками. Плаваюче вікно на цей час не з\'являється.';

  @override
  String get filmEnded =>
      'Знімання зупинилося, перехоплення триває. Щоб знімати далі, увімкніть ще раз.';

  @override
  String get filmContinue => 'Продовжити';

  @override
  String get stepOnScreen => 'Що було на екрані';

  @override
  String stepsSelectedN(int n) {
    return 'Вибрано: $n';
  }

  @override
  String get stepsSelectAll => 'Вибрати всі';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Видалити $n кроку?',
      many: 'Видалити $n кроків?',
      few: 'Видалити $n кроки?',
      one: 'Видалити $n крок?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'Знімки теж видаляться. Запити лишаться у списку.';

  @override
  String get report => 'Звіт';

  @override
  String get reportReview =>
      'У звіт потрапить усе, що видно на знімках. Замалюйте те, чого не мають бачити інші, або приберіть знімок.';

  @override
  String get reportHide => 'Сховати токени й паролі';

  @override
  String get reportHideOn =>
      'Імена, адреси та інші особисті дані в запитах лишаться як є.';

  @override
  String get reportHideOff =>
      'Хто відкриє звіт, побачить токени й паролі та зможе потрапити в акаунт.';

  @override
  String get reportBodies => 'Тіла запитів і відповідей';

  @override
  String get reportPaint => 'Замалювати';

  @override
  String get reportPaintHint =>
      'Обведіть прямокутником те, чого не мають бачити інші. Рухайте й збільшуйте двома пальцями.';

  @override
  String get reportTakeOut => 'Прибрати знімок';

  @override
  String get reportPutBack => 'Повернути';

  @override
  String get reportTakenOut => 'Знімок прибрано';

  @override
  String get reportSave => 'Зберегти';

  @override
  String get reportShare => 'Поділитися';

  @override
  String get reportHidden => 'сховано';

  @override
  String reportCut(String size) {
    return 'Показано лише початок, усього $size';
  }

  @override
  String get reportNoteHidden =>
      'Токени, паролі та cookie сховано. Однаковий номер означає те саме значення.';

  @override
  String get reportNoteTime =>
      'Знімки й запити зіставлено лише за часом: немає певності, що їх надіслав саме цей екран.';
}
