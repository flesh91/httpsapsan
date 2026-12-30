// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class StringsRu extends Strings {
  StringsRu([String locale = 'ru']) : super(locale);

  @override
  String get searchHint => 'Хост, путь, статус, приложение';

  @override
  String get clear => 'Очистить';

  @override
  String get certificate => 'Сертификат';

  @override
  String get appsToCapture => 'Приложения для перехвата';

  @override
  String get settings => 'Настройки';

  @override
  String get exportHar => 'Экспорт всего в HAR';

  @override
  String get certMissing =>
      'Сертификат HttpSapsan не установлен, поэтому HTTPS остаётся зашифрованным.';

  @override
  String get address => 'Адрес';

  @override
  String get copyAddress => 'Копировать адрес';

  @override
  String get deleteRequest => 'Удалить запрос';

  @override
  String get analyticsFilters => 'Фильтры аналитики';

  @override
  String get exitAgain => 'Ещё раз «Назад», чтобы выйти';

  @override
  String get addAppsShort => 'Добавить приложения';

  @override
  String get waitingTitle => 'Ожидание трафика';

  @override
  String get waitingText =>
      'Откройте одно из выбранных приложений или обновите в нём страницу.';

  @override
  String get emptyOverviewTitle => 'Обзор сеанса';

  @override
  String get emptyOverviewText =>
      'Здесь будут состояние перехвата и счётчики запросов, хостов и трафика.';

  @override
  String get emptyTrafficTitle => 'Запросы';

  @override
  String get emptyTrafficText =>
      'Здесь будет каждый запрос выбранных приложений: метод, путь, статус и время.';

  @override
  String get emptyHostsTitle => 'Хосты';

  @override
  String get emptyHostsText =>
      'Здесь будут серверы, с которыми общаются приложения, с их эндпоинтами, методами и статусами.';

  @override
  String get emptyAnalyticsTitle => 'Аналитика';

  @override
  String get emptyAnalyticsText =>
      'Здесь будут запросы во времени, топ эндпоинтов, статусы и задержки.';

  @override
  String get close => 'Закрыть';

  @override
  String get certUserOnlyShort => 'Расшифровываются не все приложения';

  @override
  String get certUserOnly =>
      'Сертификат в пользовательском хранилище: браузеры и приложения, которые это разрешают, расшифровываются, остальные показывают только метаданные.';

  @override
  String get setUp => 'Настроить';

  @override
  String get retry => 'Повторить';

  @override
  String get waiting => 'Ожидание трафика…';

  @override
  String get start => 'Старт';

  @override
  String get stop => 'Стоп';

  @override
  String savedTo(String p) {
    return 'Сохранено в $p';
  }

  @override
  String get wholePhone => 'Весь телефон';

  @override
  String get wholePhoneTitle => 'Весь трафик телефона';

  @override
  String get wholePhoneNote =>
      'Для приложений, которые не доверяют сертификату, только метаданные.';

  @override
  String get wholePhoneConfirmTitle => 'Перехватывать весь телефон?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Выбранные приложения ($n) будут убраны из списка.';
  }

  @override
  String get pickScopeHint =>
      'Чтобы начать, выберите приложения для перехвата или весь телефон.';

  @override
  String get noScope => 'Ничего не выбрано';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Выбрано $n приложения',
      many: 'Выбрано $n приложений',
      few: 'Выбрано $n приложения',
      one: 'Выбрано $n приложение',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Выбрать';

  @override
  String get addApps => 'Добавить приложения';

  @override
  String get addAppsHint =>
      'Выберите приложения, трафик которых хотите видеть, или весь телефон.';

  @override
  String get selectedApps => 'Приложения для перехвата';

  @override
  String get addApp => 'Добавить приложение';

  @override
  String appRemoved(String app) {
    return 'Удалено из списка: $app';
  }

  @override
  String get lastAppTitle => 'Остановить перехват?';

  @override
  String get lastAppText =>
      'Если ничего не выбрано, перехватывать нечего, поэтому перехват остановится.';

  @override
  String get stopCapture => 'Остановить перехват';

  @override
  String get undo => 'Отменить';

  @override
  String hostRemoved(String host) {
    return '$host удалён вместе с его запросами';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Удалено из списка: $app, вместе с $n запроса',
      many: 'Удалено из списка: $app, вместе с $n запросами',
      few: 'Удалено из списка: $app, вместе с $n запросами',
      one: 'Удалено из списка: $app, вместе с $n запросом',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Фильтры хостов';

  @override
  String get hostsFilterApps => 'Приложения';

  @override
  String get hostsFilterStatusHint =>
      'Хосты, где есть хотя бы один такой запрос';

  @override
  String get deleteShownHosts => 'Удалить показанные хосты';

  @override
  String get deleteShownHostsTitle => 'Удалить показанные хосты?';

  @override
  String get deleteShownFlows => 'Удалить показанные запросы';

  @override
  String get deleteShownFlowsTitle => 'Удалить показанные запросы?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Будет удалено $n запроса.',
      many: 'Будет удалено $n запросов.',
      few: 'Будет удалено $n запроса.',
      one: 'Будет удалён $n запрос.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Очистить всё?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return 'Будет удалено: $hosts и $requests.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'Закреплённые запросы останутся: $pinned.';
  }

  @override
  String get swipeToRemove => 'Чтобы убрать приложение, смахните его в сторону';

  @override
  String get vpnDenied => 'Разрешение на VPN не получено';

  @override
  String get vpnFailed => 'Не удалось создать интерфейс VPN';

  @override
  String get vpnNoApps =>
      'Ни одного из выбранных приложений больше нет на телефоне. Выберите приложения заново.';

  @override
  String get navOverview => 'Обзор';

  @override
  String get navTraffic => 'Трафик';

  @override
  String get notCapturingTitle => 'Перехват выключен';

  @override
  String get capturingTitle => 'Идёт перехват';

  @override
  String get certStateMissing =>
      'Сертификат не установлен: HTTPS остаётся зашифрованным';

  @override
  String get change => 'Изменить';

  @override
  String get capturedRequests => 'Перехвачено запросов';

  @override
  String perMinute(int n) {
    return '+$n за мин';
  }

  @override
  String get uniqueHosts => 'Уникальные хосты';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted расшифровано · $metadata только метаданные';
  }

  @override
  String get uploaded => 'Отправлено';

  @override
  String get uploadedText => 'Из приложений на серверы';

  @override
  String get downloaded => 'Получено';

  @override
  String get downloadedText => 'С серверов в приложения';

  @override
  String viewAll(String n) {
    return 'Показать все ($n)';
  }

  @override
  String get selectApps => 'Выбрать приложения';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Только метаданные: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff => 'Расшифровка отключена в настройках.';

  @override
  String get metadataOnlyNoteMissing => 'Сертификат не установлен.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Их приложения не доверяют пользовательскому сертификату, или хосты в списке исключений.';

  @override
  String get metadataOnlyNoteNone =>
      'Их приложения, скорее всего, используют пиннинг сертификатов, или хосты в списке исключений.';

  @override
  String get show => 'Показать';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n запроса',
      many: '$n запросов',
      few: '$n запроса',
      one: '$n запрос',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Фильтры';

  @override
  String get apply => 'Применить';

  @override
  String get lawfulUse =>
      'Используйте HttpSapsan только с приложениями и сервисами, которые принадлежат вам или которые вам разрешено проверять.';

  @override
  String get supportDev => 'Поддержать разработку';

  @override
  String get supportDevText => 'Донат на новые функции и исправления';

  @override
  String get updateAsk => 'Проверять обновления?';

  @override
  String get updateAskText =>
      'Раз в час HttpSapsan будет спрашивать у GitHub номер последней версии. Перехваченное остаётся на телефоне.';

  @override
  String get updateAskYes => 'Проверять';

  @override
  String get updateAskNo => 'Нет, спасибо';

  @override
  String updateOut(String version) {
    return 'Вышла версия $version';
  }

  @override
  String get updatesSetting => 'Проверять автоматически';

  @override
  String get updatesSettingText => 'Раз в час, на GitHub.';

  @override
  String versionTitle(String version) {
    return 'Версия $version';
  }

  @override
  String get versionCheck => 'Проверить обновления';

  @override
  String get versionChecking => 'Проверка обновлений…';

  @override
  String get versionLatest => 'У вас последняя версия';

  @override
  String get versionCheckedNow => 'Только что проверено';

  @override
  String get versionNoAnswer => 'GitHub не ответил. Попробуйте позже';

  @override
  String get updates => 'Обновления';

  @override
  String versionIsLatest(String version) {
    return 'Версия $version, последняя';
  }

  @override
  String versionChecked(String when) {
    return 'Проверено: $when';
  }

  @override
  String versionMine(String version) {
    return 'У вас $version';
  }

  @override
  String get updateNow => 'Обновить';

  @override
  String get updateDownload => 'Скачать';

  @override
  String get updateInBrowser =>
      'APK скачается в браузере. Откройте файл, чтобы установить новую версию. Данные останутся.';

  @override
  String get whatsNew => 'Что нового';

  @override
  String get updateStops => 'Обновление останавливает перехват';

  @override
  String get noLinkApp => 'Нет приложения, чтобы открыть ссылку';

  @override
  String get licences => 'Сторонние лицензии';

  @override
  String get licencesText => 'Компоненты ядра, пакеты Flutter и Dart';

  @override
  String get resetFilters => 'Сбросить';

  @override
  String get fStatus => 'Статус';

  @override
  String get fMethod => 'Метод';

  @override
  String get fType => 'Тип';

  @override
  String get fErrors => 'Ошибки';

  @override
  String get fOther => 'Другое';

  @override
  String get fImages => 'Изображения';

  @override
  String get fText => 'Текст';

  @override
  String get onlyPinned => 'Только закреплённые';

  @override
  String get hideTunnels => 'Скрыть нерасшифрованные';

  @override
  String get pinned => 'Закреплённые';

  @override
  String get pin => 'Закрепить';

  @override
  String get unpin => 'Открепить';

  @override
  String get replay => 'Повторить';

  @override
  String get editAndSend => 'Изменить и отправить';

  @override
  String get replayTimes => 'Повторить несколько раз';

  @override
  String get replayCountTitle => 'Сколько раз повторить';

  @override
  String get replayCustom => 'Своё количество';

  @override
  String get replayCustomTitle => 'Количество повторов';

  @override
  String replayProgress(int done, int total) {
    return 'Повторяю… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Повторено $ok/$total';
  }

  @override
  String get onlyThisApp => 'Только это приложение';

  @override
  String get onlyThisHost => 'Только этот хост';

  @override
  String get delete => 'Удалить';

  @override
  String get replayTag => 'повтор';

  @override
  String get sending => 'Отправка…';

  @override
  String shown(int a, int b) {
    return '$a из $b';
  }

  @override
  String get scope => 'Выбранные хосты';

  @override
  String get scopeOnly => 'Перехватывать только выбранные хосты';

  @override
  String scopeOnlyChip(int n) {
    return 'Только выбранные хосты: $n';
  }

  @override
  String get scopeOnlyText =>
      'Остальные хосты проходят напрямую: без расшифровки и без записи в список.';

  @override
  String get onlyScopeView => 'Показывать только выбранные хосты';

  @override
  String get addToScope => 'Добавить в выбранные хосты';

  @override
  String addedToScope(String h) {
    return '$h добавлен в выбранные хосты';
  }

  @override
  String get hosts => 'Хосты';

  @override
  String get searchHosts => 'Поиск хостов';

  @override
  String get scopeEmpty =>
      'Ничего не выбрано: показываются и перехватываются все хосты.';

  @override
  String get hostsHint => 'Отметьте хосты, с которыми работаете.';

  @override
  String get pipOffTitle => 'Плавающее окно отключено';

  @override
  String get pipOffText =>
      'Режим «Картинка в картинке» для HttpSapsan отключён в настройках Android, поэтому во время перехвата приложение не может свернуться в плавающее окно.';

  @override
  String get notNow => 'Не сейчас';

  @override
  String get openSettings => 'Открыть настройки';

  @override
  String get noHostsYet =>
      'Хосты ещё не перехвачены: запустите перехват и откройте приложение.';

  @override
  String get composer => 'Запрос';

  @override
  String get send => 'Отправить';

  @override
  String get params => 'Параметры';

  @override
  String get addRow => 'Добавить';

  @override
  String get name => 'Имя';

  @override
  String get value => 'Значение';

  @override
  String get formatJson => 'Форматировать JSON';

  @override
  String get http1Only => 'Только HTTP/1.1';

  @override
  String get bodyHint => 'Тело запроса';

  @override
  String get queryParams => 'Параметры запроса';

  @override
  String get cookies => 'Cookie';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Дерево';

  @override
  String get timing => 'Время';

  @override
  String get connection => 'Соединение';

  @override
  String get overview => 'Обзор';

  @override
  String get request => 'Запрос';

  @override
  String get response => 'Ответ';

  @override
  String messages(int n) {
    return 'Сообщения ($n)';
  }

  @override
  String get copyUrl => 'Копировать URL';

  @override
  String get copyCurl => 'Копировать как cURL';

  @override
  String get saveHar => 'Сохранить как HAR';

  @override
  String get curlBodyFile =>
      'cURL скопирован. Двоичное тело сохраните отдельно в файл body.bin';

  @override
  String copied(String what) {
    return 'Скопировано: $what';
  }

  @override
  String get protocol => 'Протокол';

  @override
  String get status => 'Статус';

  @override
  String get state => 'Состояние';

  @override
  String get error => 'Ошибка';

  @override
  String get started => 'Начало';

  @override
  String get duration => 'Длительность';

  @override
  String get sent => 'Отправлено';

  @override
  String get received => 'Получено';

  @override
  String get contentType => 'Тип содержимого';

  @override
  String get app => 'Приложение';

  @override
  String get client => 'Клиент';

  @override
  String get server => 'Сервер';

  @override
  String get live => 'идёт';

  @override
  String get noTls => 'без TLS';

  @override
  String bytes(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size байта',
      many: '$size байт',
      few: '$size байта',
      one: '$size байт',
    );
    return '$_temp0';
  }

  @override
  String chars(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size символа',
      many: '$size символов',
      few: '$size символа',
      one: '$size символ',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Показать значение';

  @override
  String get hideValue => 'Скрыть значение';

  @override
  String get copyValue => 'Копировать значение';

  @override
  String get base64Text => 'Текст';

  @override
  String get base64Invalid => 'Не похоже на base64';

  @override
  String get base64Binary => 'Двоичные данные, показаны как hex';

  @override
  String get base64Open => 'Декодировать base64';

  @override
  String get base64Pad => 'Дополнение «=»';

  @override
  String get base64InBody => 'Base64 в теле';

  @override
  String get base64ShowInTree => 'Показать в дереве';

  @override
  String valueCopied(String name) {
    return 'Значение $name скопировано';
  }

  @override
  String get showMore => 'Показать больше';

  @override
  String get showLess => 'Показать меньше';

  @override
  String headers(int n) {
    return 'Заголовки ($n)';
  }

  @override
  String get body => 'Тело';

  @override
  String get noBody => 'Без тела';

  @override
  String get waitingBody => 'Ожидание тела…';

  @override
  String get pretty => 'Формат';

  @override
  String get text => 'Текст';

  @override
  String get allShort => 'ВСЕ';

  @override
  String get analytics => 'Аналитика';

  @override
  String get desktopTitle => 'Десктоп-режим';

  @override
  String get desktopMode => 'Десктоп-режим';

  @override
  String get desktopModeText =>
      'Запросы также показываются в браузере на компьютере, в большом интерфейсе.';

  @override
  String get desktopWifi => 'Через Wi-Fi';

  @override
  String get desktopWifiText =>
      'Выкл.: только через USB (adb). Вкл.: только через Wi-Fi, с компьютера в той же сети, по коду.';

  @override
  String get desktopAutoOff => 'Выключать, если не используется час';

  @override
  String get desktopAutoOffText =>
      'Страница учитывается, пока её вкладка в браузере видна; скрытая вкладка или свёрнутое окно не учитываются.';

  @override
  String get desktopWaiting => 'Запуск…';

  @override
  String get desktopWaitingWifi =>
      'Ожидание Wi-Fi: сервер начнёт принимать подключения, как только телефон подключится к сети Wi-Fi.';

  @override
  String get desktopOffIdle => 'Выключено: не использовалось в течение часа.';

  @override
  String desktopFailed(String e) {
    return 'Сервер не запустился: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Не удаётся открыть порт на адресе Wi-Fi, новая попытка будет сделана автоматически: $e';
  }

  @override
  String get desktopNoNotification =>
      'Уведомления для HttpSapsan отключены: вне приложения ничто не показывает, что сервер работает, и выключить его из уведомления нельзя. Включите их или выключите десктоп-режим, когда закончите.';

  @override
  String get desktopCode => 'Код входа';

  @override
  String desktopRunning(String address, int sessions) {
    return 'Работает на $address · браузеров с входом: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Введено неверных кодов: $n. Если это были не вы, отключите здесь «Через Wi-Fi».';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Введено неверных кодов: $n. Если это были не вы, выключите десктоп-режим: коды подбирает приложение на этом телефоне или кто-то с доступом к нему через adb.';
  }

  @override
  String get desktopUsbTitle => 'Через USB';

  @override
  String get desktopUsbStep1 =>
      '1. Подключите телефон с включённой отладкой по USB.';

  @override
  String get desktopUsbStep2 => '2. На компьютере выполните:';

  @override
  String get desktopUsbStep3 => '3. Откройте в браузере и введите код:';

  @override
  String get desktopWifiTitle => 'Через Wi-Fi';

  @override
  String get desktopWifiStep =>
      'Откройте на компьютере в той же сети и введите код:';

  @override
  String get desktopWifiNote =>
      'Соединение зашифровано. Браузер один раз предупредит, что не знает сертификат телефона: всё равно перейдите на страницу.';

  @override
  String get desktopFingerprint =>
      'Чтобы убедиться, что соединение никто не перехватывает, сравните отпечаток SHA-256 сертификата в браузере с этим:';

  @override
  String get desktopSecurity =>
      'Любой, у кого есть код, видит перехваченный трафик, включая пароли и токены. После пяти неверных кодов код меняется, а вход на время блокируется. Сервер работает, пока включён переключатель, независимо от перехвата, и это показывает уведомление.';

  @override
  String desktopBar(String code, int port) {
    return 'Десктоп · код $code · порт $port';
  }

  @override
  String get desktopBarWaiting => 'Десктоп · ожидание Wi-Fi';

  @override
  String get minutes15 => '15 мин';

  @override
  String get hour1 => '1 ч';

  @override
  String get allTime => 'Всё';

  @override
  String get noDataInWindow => 'За этот период запросов нет.';

  @override
  String get requestsOverTime => 'Запросы во времени';

  @override
  String peakAvg(int peak, String avg) {
    return 'Пик: $peak запр./мин · Сред.: $avg запр./мин';
  }

  @override
  String get statusDistribution => 'Распределение HTTP-статусов';

  @override
  String get status2xx => '2xx Успех';

  @override
  String get status3xx => '3xx Перенаправление / кеш';

  @override
  String get status4xx => '4xx Ошибка клиента';

  @override
  String get status5xx => '5xx Ошибка сервера';

  @override
  String get statusErrors => 'Ошибки соединения';

  @override
  String get latencyP50 => 'Задержка p50';

  @override
  String get latencyP95 => 'Задержка p95';

  @override
  String get latencyMax => 'Макс.';

  @override
  String get topEndpoints => 'Топ эндпоинтов';

  @override
  String inListN(int n) {
    return 'В списке: $n';
  }

  @override
  String userAppsN(int n) {
    return 'Сторонние ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'Системные ($n)';
  }

  @override
  String get systemBadge => 'Системное';

  @override
  String get addedBadge => 'Добавлено';

  @override
  String get chosenBadge => 'Выбрано';

  @override
  String get searchInBody => 'Поиск в теле…';

  @override
  String get noMatches => 'Нет совпадений';

  @override
  String get prevMatch => 'Предыдущее совпадение';

  @override
  String get nextMatch => 'Следующее совпадение';

  @override
  String get clearSearch => 'Очистить поиск';

  @override
  String get wrapLines => 'Переносить длинные строки';

  @override
  String get highlightOffLarge =>
      'Отформатированное тело слишком большое: показано без подсветки';

  @override
  String get highlightAll => 'Подсветить все';

  @override
  String endpointsN(int n) {
    return 'Эндпоинты ($n)';
  }

  @override
  String hostsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n хоста',
      many: '$n хостов',
      few: '$n хоста',
      one: '$n хост',
    );
    return '$_temp0';
  }

  @override
  String get searchHostsHint => 'Поиск домена или эндпоинта…';

  @override
  String allHostsN(int n) {
    return 'Все ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Расшифрованные ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Метаданные ($n)';
  }

  @override
  String get tunnelledBadge => 'Только метаданные';

  @override
  String get trustYes => 'Содержимое видно';

  @override
  String get trustYesText =>
      'Это приложение принимает сертификат, который устанавливаете вы. Когда сертификат HttpSapsan установлен, его запросы расшифровываются. Для хостов с пиннингом остаются только метаданные.';

  @override
  String get trustPart => 'Содержимое видно для части хостов';

  @override
  String trustPartText(String hosts) {
    return 'Это приложение принимает установленный вами сертификат только для этих хостов:\n$hosts\n\nДля остальных видны только метаданные.';
  }

  @override
  String get trustNoText =>
      'Это приложение принимает только системные сертификаты, как большинство приложений начиная с Android 7. Видны его хосты, объём и время, но не содержимое. Если это ваше приложение, разрешите пользовательские сертификаты в его debug-сборке.';

  @override
  String get trustMaybe => 'Покажет только попытка';

  @override
  String get trustMaybeText =>
      'Это приложение проверяет сертификаты по-своему. HttpSapsan попробует его расшифровать, а хост, который откажет, пойдёт только с метаданными.';

  @override
  String get hostRejectedNone =>
      'Приложение отклонило сертификат: скорее всего, оно пинит свой.';

  @override
  String get hostRejectedLogs =>
      'Приложение отклонило сертификат: Android 17 проверяет его строже. Установите сертификат ещё раз.';

  @override
  String get hostRejectedMissing =>
      'Сертификат не установлен, поэтому содержимое не расшифровывается.';

  @override
  String get hostRejectedUserOnly =>
      'Приложение не доверяет пользовательскому сертификату.';

  @override
  String get hostTunnelText =>
      'Только метаданные: содержимое не расшифровывается.';

  @override
  String get endpointsShort => 'Эндпоинты';

  @override
  String get hideShort => 'Скрыть';

  @override
  String reqShort(int n) {
    return '$n запр.';
  }

  @override
  String get decoded => 'распаковано';

  @override
  String get truncated => 'обрезано';

  @override
  String get copy => 'Копировать';

  @override
  String get cannotRenderImage => 'Не удаётся показать изображение';

  @override
  String get noMessages => 'Сообщений пока нет';

  @override
  String get notDecryptedTitle => 'Не расшифровано';

  @override
  String get protocolTlsTunnel => 'TLS-туннель';

  @override
  String get protocolTlsNotHttp => 'TLS (не HTTP)';

  @override
  String get noHttpTitleNotHttp => 'Не HTTP';

  @override
  String get noHttpTitleDecrypted => 'Расшифровано, не HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'Это TLS-соединение прошло без расшифровки, поэтому его заголовки и тело не видны, только метаданные. Сертификат в системном хранилище, поэтому приложение, скорее всего, использует пиннинг сертификатов, или хост в списке исключений.';

  @override
  String get notDecryptedTunnelMissing =>
      'Это TLS-соединение прошло без расшифровки, поэтому его заголовки и тело не видны, только метаданные. Сертификат HttpSapsan не установлен на этом телефоне, поэтому приложения ему не доверяют; хост также может быть в списке исключений.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'Это TLS-соединение прошло без расшифровки, поэтому его заголовки и тело не видны, только метаданные. Обычно приложение не доверяет пользовательскому сертификату; оно также может использовать пиннинг сертификатов, или хост в списке исключений.';

  @override
  String get notDecryptedTlsNotHttp =>
      'Соединение расшифровано, но в нём не HTTP (например, push-уведомления или MQTT), поэтому заголовков нет. Если в обе стороны ничего не передано, приложение закрыло его сразу после рукопожатия: некоторые приложения сами проверяют сертификат сервера и отключаются.';

  @override
  String get notDecryptedTcp =>
      'Это обычное TCP-соединение, не HTTP: записывается только его размер.';

  @override
  String flowErrorCertMissing(String r) {
    return 'Приложение отклонило сертификат HttpSapsan$r: он не установлен на этом телефоне, поэтому ему не доверяет ни одно приложение. Установите его на экране «Сертификат». Теперь хост идёт без расшифровки, только метаданные.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'Приложение отклонило сертификат HttpSapsan$r, хотя он в системном хранилище: скорее всего, оно использует пиннинг сертификатов. Теперь хост идёт без расшифровки, только метаданные.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'Приложение отклонило сертификат HttpSapsan$r: с Android 17 одного системного хранилища мало. Установите сертификат ещё раз, и HttpSapsan добавит то, чего не хватает. Пока хост идёт без расшифровки, только метаданные.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'Приложение не доверяет сертификату HttpSapsan$r в пользовательском хранилище. Начиная с Android 7 большинство приложений доверяют только системным сертификатам, если не разрешают пользовательские; некоторые ещё и используют пиннинг. Теперь хост идёт без расшифровки, только метаданные.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'Приложение закрыло соединение во время рукопожатия TLS$r, не отклонив сертификат. Браузеры часто так отменяют запросы; если приложение продолжит так делать на этом хосте, хост пойдёт без расшифровки.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Сервер недоступен:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Сбой связи с сервером:$rest';
  }

  @override
  String get flowErrorTimeout => 'Тайм-аут подключения';

  @override
  String storeName(String n) {
    return 'Имя в системном хранилище: $n';
  }

  @override
  String get userStore => 'Пользовательское хранилище';

  @override
  String get systemStore => 'Системное хранилище';

  @override
  String get trustedYes => 'доверяет';

  @override
  String get trustedNo => 'нет';

  @override
  String get certIntro =>
      'Сертификат создан на этом телефоне; его ключ никогда не покидает устройство. Приложения расшифровываются через HttpSapsan, только если доверяют этому сертификату.';

  @override
  String get withRoot => 'С root (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Ожидание ответа менеджера root…';

  @override
  String get rootGranted =>
      'Root-доступ предоставлен. Сертификат попадёт в системное хранилище (все приложения) и в пользовательское (Chrome).';

  @override
  String get rootPresent =>
      'На этом телефоне есть su, но у HttpSapsan ещё нет root-доступа. Нажмите кнопку и разрешите HttpSapsan в менеджере root.';

  @override
  String get rootDenied =>
      'Root-доступ не предоставлен: отказ, нет ответа вовремя или su не работает на этом устройстве (как на эмуляторах). Разрешите HttpSapsan в менеджере root и повторите попытку.';

  @override
  String get rootMissing =>
      'Root не найден. KernelSU и APatch скрывают su от приложений, которым это не разрешено: сначала разрешите HttpSapsan в менеджере root. В Magisk уберите HttpSapsan из DenyList. Затем нажмите кнопку.';

  @override
  String get rootStillMissing =>
      'Ни один менеджер root не ответил: HttpSapsan не видит su. В KernelSU или APatch разрешите HttpSapsan в менеджере root, в Magisk уберите его из DenyList, затем повторите попытку.';

  @override
  String get checkRootAgain => 'Проверить снова';

  @override
  String get rootLost =>
      'Root-доступ больше не работает: su пропал или отказывает HttpSapsan.';

  @override
  String get askRoot => 'Разрешить root-доступ';

  @override
  String get askRootAgain => 'Повторить';

  @override
  String get iHaveRoot => 'У меня есть root';

  @override
  String get rootNotGranted => 'Root-доступ не предоставлен.';

  @override
  String get rootAccess => 'Root-доступ';

  @override
  String get rootStateGrantedCa =>
      'Предоставлен: сертификат можно установить в системное хранилище';

  @override
  String get rootStatePresentCa =>
      'Ещё не запрошен: нужен, чтобы установить сертификат в системное хранилище';

  @override
  String get rootStateDenied =>
      'Не предоставлен: разрешите HttpSapsan в менеджере root';

  @override
  String get rootStateMissing =>
      'Не найден. KernelSU, APatch: сначала разрешите HttpSapsan в менеджере root; Magisk: уберите его из DenyList';

  @override
  String get systemInstallTitle => 'Системное хранилище';

  @override
  String get reinstall => 'Установить снова';

  @override
  String get saveModuleShort => 'Модуль Magisk';

  @override
  String get installNow => 'Установить сейчас';

  @override
  String get installNowHint =>
      'Действует сразу, в том числе для уже запущенных приложений. Системная копия действует до перезагрузки, пользовательская остаётся.';

  @override
  String get installedUntilReboot => 'Установлено';

  @override
  String get removeCaQuestion => 'Удалить сертификат?';

  @override
  String get removeCaText =>
      'Он будет удалён из системного и пользовательского хранилищ. HTTPS всех приложений перестанет расшифровываться, пока вы не установите его снова.';

  @override
  String get removeShort => 'Удалить';

  @override
  String get removedCa => 'Сертификат удалён';

  @override
  String moduleSaved(String p) {
    return 'Модуль сохранён в $p. Установите его в приложении Magisk, KernelSU или APatch и перезагрузите устройство.';
  }

  @override
  String get withoutRoot => 'Без root';

  @override
  String get withoutRootText =>
      'Начиная с Android 7 приложения доверяют пользовательским сертификатам, только если сами это разрешают (debug-сборки, приложения с таким разрешением, Chrome). Остальные приложения показывают только метаданные: хосты, размеры и время, без содержимого.';

  @override
  String get userInstallSteps =>
      'В настройках: Безопасность (и конфиденциальность) › Другие настройки безопасности › Шифрование и учетные данные › Установка сертификата › Сертификат ЦС › Все равно установить, затем выберите файл из Download/HttpSapsan. Если путь отличается, найдите в настройках «Сертификат ЦС».';

  @override
  String get stillRefuse => 'Приложения, которые всё равно отказывают';

  @override
  String get stillRefuseText =>
      'Приложения с пиннингом сертификатов отклоняют даже системный CA. HttpSapsan замечает это, пропускает хост через туннель без расшифровки, чтобы приложение продолжало работать, и добавляет его в Настройки › Хосты без расшифровки.';

  @override
  String get newCert => 'Создать новый сертификат';

  @override
  String get newCertQuestion => 'Создать новый сертификат?';

  @override
  String get newCertText =>
      'Текущий перестанет работать. Удалите его в настройках Android самостоятельно, затем установите новый.';

  @override
  String get newCertRootText =>
      'Текущий перестанет работать и будет удалён из хранилищ сертификатов. Затем установите новый.';

  @override
  String get cancel => 'Отмена';

  @override
  String get leaveEditTitle => 'Отменить изменения?';

  @override
  String get leaveEditText => 'То, что вы здесь изменили, не сохранено.';

  @override
  String get leaveEditStay => 'Продолжить';

  @override
  String get leaveEditLeave => 'Отменить';

  @override
  String get makeNew => 'Создать';

  @override
  String get newCertDone => 'Новый сертификат создан';

  @override
  String get searchApps => 'Поиск приложений';

  @override
  String get debuggable => 'debug-сборка';

  @override
  String get language => 'Язык';

  @override
  String get languageSystem => 'Как на телефоне';

  @override
  String get theme => 'Тема';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeWarm => 'Тёмная тёплая';

  @override
  String get themeDracula => 'Дракула';

  @override
  String get blur => 'Размытие';

  @override
  String get blurText =>
      'Содержимое под панелями мягко размывается. Выключите, если прокрутка тормозит';

  @override
  String get floating => 'Плавающее окно';

  @override
  String get holdNotify => 'Решения в уведомлениях';

  @override
  String get holdNotifyText =>
      'Задержанный запрос всплывает поверх любого приложения с кнопками «Пропустить», «Отклонить» и «Изменить», а не в плавающем окне.';

  @override
  String get holdNotifyBlocked =>
      'Уведомления сейчас не могут всплывать: они выключены для HttpSapsan или включён режим «Не беспокоить».';

  @override
  String get holdNotifyBlockedFloating =>
      'Пока это так, работает плавающее окно.';

  @override
  String get floatingText =>
      'Если выйти во время перехвата, HttpSapsan останется в маленьком окне с живым списком запросов.';

  @override
  String get shrink => 'Свернуть в плавающее окно';

  @override
  String get deleted => 'Удалено';

  @override
  String get decryptHttps => 'Расшифровывать HTTPS';

  @override
  String get decryptHttpsText =>
      'Выкл.: TLS-соединения только показываются, без расшифровки';

  @override
  String get autoBypass => 'Исключать хосты, отклоняющие сертификат';

  @override
  String get autoBypassText =>
      'Приложение продолжает работать, а хост показывает только метаданные';

  @override
  String get blockQuic => 'Блокировать QUIC (HTTP/3)';

  @override
  String get blockQuicText =>
      'Приложения переходят на HTTP/2 через TCP, который можно расшифровать';

  @override
  String get privateDnsNote =>
      'Частный DNS включён: некоторые хосты могут не расшифроваться';

  @override
  String get timeSend => 'Отправка';

  @override
  String get timeWait => 'Ожидание сервера';

  @override
  String get timeReceive => 'Получение';

  @override
  String get connReused => 'Соединение уже было открыто';

  @override
  String get keepHistory => 'Хранить запросы';

  @override
  String get keepHistoryText => 'До 7 дней, только на этом телефоне';

  @override
  String get insecure => 'Принимать любой сертификат сервера';

  @override
  String get insecureText =>
      'Для серверов с самоподписанным сертификатом. Скрывает настоящий MITM.';

  @override
  String bodyLimit(int mb) {
    return 'Тело на запрос: до $mb МБ';
  }

  @override
  String get undecryptedHosts => 'Хосты без расшифровки';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'В списке: $n · Автоматически: $auto';
  }

  @override
  String get advancedSettings => 'Дополнительно';

  @override
  String get insecureOn => 'Принимается любой сертификат сервера';

  @override
  String get neverDecrypt => 'Никогда не расшифровывать эти хосты';

  @override
  String get bypassHelper => 'По одному в строке, * соответствует чему угодно';

  @override
  String autoBypassed(int n) {
    return 'Автоматически исключённые хосты ($n)';
  }

  @override
  String get autoBypassedText =>
      'Для этих хостов приложения отклонили сертификат. Список хранится, пока сертификат не будет установлен или изменён; сбросьте его, чтобы попробовать снова сейчас.';

  @override
  String get resetAll => 'Сбросить все';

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
  String get saveAsFile => 'Сохранить как файл';

  @override
  String get bodyParts => 'Части';

  @override
  String binaryBody(String size) {
    return 'Бинарное тело, $size';
  }

  @override
  String get binaryBodySent =>
      'Отправляется как есть, байт в байт. Очистите его, чтобы ввести текстовое тело.';

  @override
  String savedTruncated(String p, String size) {
    return 'Сохранено в $p. Тело обрезано по лимиту размера: сохранены только первые $size.';
  }

  @override
  String get savePart => 'Сохранить';

  @override
  String get bodyModeRaw => 'Как есть';

  @override
  String get bodyModeMultipart => 'Форма (multipart)';

  @override
  String get pickFile => 'Выбрать файл';

  @override
  String get replaceFile => 'Заменить файл';

  @override
  String get removeFile => 'Убрать файл';

  @override
  String fileTooLarge(String size) {
    return 'Файл больше $size, его нельзя взять телом запроса.';
  }

  @override
  String get fileReadFailed => 'Не удалось прочитать файл.';

  @override
  String get formTextField => 'Текстовое поле';

  @override
  String get formFileField => 'Файловое поле';

  @override
  String get formNoFile => 'Файл не выбран';

  @override
  String get formUnnamedFile => 'Файл без имени';

  @override
  String get formEmpty =>
      'Полей пока нет. Добавьте текстовое или файловое поле.';

  @override
  String get formRemoveField => 'Убрать поле';

  @override
  String get interceptTitle => 'Удержание запросов';

  @override
  String get interceptRulesMenu => 'Правила удержания';

  @override
  String get interceptToggle => 'Удержание запросов';

  @override
  String get interceptOffText =>
      'Задерживать запросы по правилам, пока вы не решите здесь или в браузере на компьютере';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Включено: $n правила задерживают запросы',
      many: 'Включено: $n правил задерживают запросы',
      few: 'Включено: $n правила задерживают запросы',
      one: 'Включено: $n правило задерживает запросы',
      zero: 'Включено, но ни одно правило ничего не задерживает',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Сработает с первого запроса после «Старт». «Стоп» выключит его.';

  @override
  String get interceptShieldTooltip => 'Удержание запросов включено';

  @override
  String get interceptNoDecider =>
      'Удержание включено, но плавающее окно и десктоп-режим выключены. Как только вы выйдете из HttpSapsan, решать будет некому, поэтому запросы пойдут без задержки.';

  @override
  String get interceptOpenDesktop => 'Десктоп-режим';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Задержано $n запроса',
      many: 'Задержано $n запросов',
      few: 'Задержано $n запроса',
      one: 'Задержан $n запрос',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Нажмите на запрос, чтобы решить, или пропустите все без изменений.';

  @override
  String get interceptReleaseAll => 'Пропустить все';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Пропущено $n запроса',
      many: 'Пропущено $n запросов',
      few: 'Пропущено $n запроса',
      one: 'Пропущен $n запрос',
      zero: 'Ничего не задерживалось',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'Задержанные запросы появляются вверху раздела «Трафик». Пропустите, измените или отклоните их здесь, в плавающем окне или в браузере на компьютере (десктоп-режим). Запросы задерживаются, только пока что-то из этого открыто.';

  @override
  String get interceptQuicNote =>
      'Пока удержание включено, QUIC (HTTP/3) блокируется, и приложения переходят на HTTP/2 или HTTP/1.1, которые можно задержать.';

  @override
  String get interceptRules => 'Правила';

  @override
  String get interceptNoRules =>
      'Правил пока нет. Без правила, которое удерживает, ничего не задерживается.';

  @override
  String get interceptAddRule => 'Добавить правило';

  @override
  String get interceptTimer => 'Время на решение';

  @override
  String interceptSeconds(int n) {
    return '$n с';
  }

  @override
  String get interceptTimerText =>
      'Приложения обычно ждут ответа от 10 до 30 секунд.';

  @override
  String get interceptAutoAction => 'Когда время вышло';

  @override
  String get interceptAutoForward => 'Пропустить без изменений';

  @override
  String get interceptAutoSynthetic => 'Отклонить с 502 Bad Gateway';

  @override
  String get interceptAutoSyntheticText =>
      'Приложение получает ошибку от HttpSapsan, сервер не получает ничего';

  @override
  String get interceptAutoAbort => 'Оборвать соединение';

  @override
  String get interceptAutoAbortText =>
      'Приложение видит обрыв и может отправить запрос повторно';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'Одновременно задерживается до $held запросов, до $perAppHost на приложение и хост, с телом до $mb МБ. Остальные идут без ожидания.';
  }

  @override
  String get interceptNewRule => 'Новое правило';

  @override
  String get interceptEditRule => 'Правило';

  @override
  String get interceptActionHold => 'Удерживать';

  @override
  String get interceptActionSkip => 'Не удерживать';

  @override
  String get interceptActionHoldText =>
      'Совпавшие запросы ждут вашего решения.';

  @override
  String get interceptActionSkipText =>
      'Совпавшие запросы никогда не задерживаются, что бы ни говорили другие правила.';

  @override
  String get interceptApp => 'Приложение';

  @override
  String get interceptAnyApp => 'Любое приложение';

  @override
  String get interceptAppPackageHint => 'Пакет, например com.example.app';

  @override
  String get interceptAddPackage => 'Добавить пакет';

  @override
  String get interceptHost => 'Хост';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Несколько через запятую. Пусто: любой хост. *.example.com охватывает поддомены, но не сам example.com.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'Это не хост: $hosts. Введите имя вроде api.example.com, без https:// и пути; порт после двоеточия.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'Это не хост: $hosts. Введите имя вроде api.example.com, без https:// и пути.';
  }

  @override
  String get interceptAnyHost => 'любой хост';

  @override
  String get interceptPath => 'Путь';

  @override
  String get interceptPathPrefix => 'Начинается с';

  @override
  String get interceptPathGlob => 'Маска с *';

  @override
  String get interceptPathHelp =>
      'Пусто: любой путь. Начало сравнивается вместе с параметрами запроса.';

  @override
  String get interceptPathPrefixStar =>
      '«Начинается с» сравнивает текст как есть, вместе с *. Для маски выберите «Маска с *».';

  @override
  String get interceptMethods => 'Методы';

  @override
  String get interceptAnyMethod => 'Ничего не выбрано: любой метод.';

  @override
  String get interceptHttpsOnly => 'Только HTTPS';

  @override
  String get interceptHttpsOnlyText =>
      'Запросы по открытому HTTP это правило не задерживает';

  @override
  String get interceptSave => 'Сохранить';

  @override
  String get interceptDeleteRule => 'Удалить правило';

  @override
  String get interceptRuleDeleted => 'Правило удалено';

  @override
  String heldSection(int n) {
    return 'Задержано ($n)';
  }

  @override
  String get heldBadge => 'Задержан';

  @override
  String get heldForward => 'Пропустить';

  @override
  String get heldDrop => 'Отклонить';

  @override
  String get heldDropHint =>
      'Отклонить: приложение получит 502 Bad Gateway, сервер ничего не получит';

  @override
  String get heldEdit => 'Изменить';

  @override
  String get heldEditForward => 'Изменить и пропустить';

  @override
  String get heldForwardUnchanged => 'Пропустить без изменений';

  @override
  String heldExtend(int n) {
    return '+$n с';
  }

  @override
  String get heldExtendHint =>
      'Приложение может перестать ждать раньше: OkHttp обычно ждёт 10 с';

  @override
  String get heldSkipHost => 'Не задерживать этот хост';

  @override
  String get heldSkipPath => 'Не задерживать этот путь';

  @override
  String get heldCopyToComposer => 'Открыть копию в редакторе';

  @override
  String get heldMore => 'Другие действия';

  @override
  String heldAutoForwardIn(int n) {
    return 'Пропустится сам через $n с';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Отклонится сам через $n с';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'Соединение оборвётся через $n с';
  }

  @override
  String get heldSendAnyway => 'Всё равно отправить';

  @override
  String get heldSendCopy => 'Отправить копию';

  @override
  String get heldGoneText =>
      'Приложение перестало ждать, поэтому запрос не дошёл до сервера. HttpSapsan может отправить его сам, ответ появится в списке.';

  @override
  String get heldTruncatedTitle => 'Тело обрезано';

  @override
  String get heldTruncatedText =>
      'Сохранено только начало тела (лимит тела в настройках), а полный запрос ушёл вместе с приложением. Сервер получит обрезанное тело.';

  @override
  String get heldSendTruncated => 'Отправить обрезанным';

  @override
  String get heldOutcomeForwarded => 'Пропущен без изменений';

  @override
  String get heldOutcomeModified => 'Изменён и пропущен';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Отклонён: приложение получило $status';
  }

  @override
  String get heldOutcomeAborted => 'Соединение оборвано';

  @override
  String get heldOutcomeAutoForwarded => 'Время вышло: пропущен без изменений';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'Время вышло: отклонён, приложение получило $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'Время вышло: соединение оборвано';

  @override
  String get heldOutcomeGone => 'Приложение уже не ждёт';

  @override
  String get heldOutcomeReleased => 'Пропущен без решения';

  @override
  String get heldDecidedWeb => 'Решено в браузере';

  @override
  String get heldDecidedPhone => 'Решено на телефоне';

  @override
  String heldInvalid(String error) {
    return 'Изменение не принято: $error';
  }

  @override
  String get heldErrUrlSpaces =>
      'в адресе есть пробелы или управляющие символы';

  @override
  String get heldErrOnlyPath =>
      'изменить можно только путь и параметры: схема, хост и порт остаются';

  @override
  String heldErrHeaderValue(String name) {
    return 'значение заголовка $name содержит перенос строки или недопустимый символ';
  }

  @override
  String get heldNotHeld => 'Этот запрос уже не задержан';

  @override
  String notJson(int line) {
    return 'Это не JSON: проверьте строку $line.';
  }

  @override
  String get rowNoName => 'Без имени не отправляется и не сохраняется.';

  @override
  String get urlWrong => 'Адрес запроса неправильный. Проверьте его.';

  @override
  String requestNotSent(String error) {
    return 'Запрос не отправлен: $error';
  }

  @override
  String get bodyNotSaved => 'Не удалось сохранить файл.';

  @override
  String interceptReleaseFailed(String error) {
    return 'Не удалось пропустить запросы: $error';
  }

  @override
  String get heldEditsKept =>
      'Ваши изменения с ним не ушли. Они остались здесь: их можно отправить копией.';

  @override
  String get collVarNameFixed =>
      'Это имя используют запросы. Изменить его можно в переменных коллекции.';

  @override
  String heldRuleAdded(String what) {
    return 'Правило добавлено: $what больше не задерживается';
  }

  @override
  String get icClientGone =>
      'Приложение перестало ждать, пока запрос был удержан; он не отправлен';

  @override
  String get icRepeatAborted =>
      'Оборвано HttpSapsan: такой же запрос только что оборвали';

  @override
  String get icStoppedBefore =>
      'Захват остановился до удержания запроса; он не отправлен';

  @override
  String get icAborted => 'Оборвано удержанием HttpSapsan: запрос не отправлен';

  @override
  String get icStoppedHeld =>
      'Захват остановился, пока запрос был удержан; он не отправлен';

  @override
  String get mocksMenu => 'Моки и перезапись';

  @override
  String get mocksTitle => 'Моки и перезапись';

  @override
  String get mocksToggle => 'Моки включены';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Включено $n правила',
      many: 'Включено $n правил',
      few: 'Включено $n правила',
      one: 'Включено $n правило',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'Включены, но ни одно правило не включено';

  @override
  String get mocksOffText => 'Выключены: ни одно правило ничего не меняет';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Моки включены: $n правила',
      many: 'Моки включены: $n правил',
      few: 'Моки включены: $n правила',
      one: 'Моки включены: $n правило',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Отвечать вместо сервера или менять запросы и ответы автоматически, без удержания';

  @override
  String get mocksStayOnNote =>
      'Правила работают сами и, в отличие от удержания, не выключаются между захватами. Выключите их здесь, когда закончите.';

  @override
  String get mocksOrderNote =>
      'Правила применяются в порядке списка: из каждого типа первое включённое правило, которое совпало. Перетащите, чтобы изменить порядок.';

  @override
  String get mocksBypassNote =>
      'Правила не трогают трафик самого HttpSapsan и хосты, которые идут без расшифровки (обход).';

  @override
  String get mocksRules => 'Правила';

  @override
  String get mocksNoRules => 'Правил пока нет.';

  @override
  String get mockAddRule => 'Добавить правило';

  @override
  String get mockExport => 'Экспортировать правила';

  @override
  String get mockImport => 'Импортировать правила';

  @override
  String get mockResetHits => 'Сбросить счётчики';

  @override
  String get mockImportTitle => 'Импорт правил';

  @override
  String mockImportText(String name) {
    return 'Добавить правила из $name после имеющихся или заменить ими все правила?';
  }

  @override
  String get mockImportAppend => 'Добавить';

  @override
  String get mockImportReplace => 'Заменить все';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Импортировано $n правила',
      many: 'Импортировано $n правил',
      few: 'Импортировано $n правила',
      one: 'Импортировано $n правило',
      zero: 'Ни одного правила не импортировано',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n правила отвечают файлами, которых нет на этом телефоне. Они выключены: откройте каждое и выберите файл заново.',
      many:
          '$n правил отвечают файлами, которых нет на этом телефоне. Они выключены: откройте каждое и выберите файл заново.',
      few:
          '$n правила отвечают файлами, которых нет на этом телефоне. Они выключены: откройте каждое и выберите файл заново.',
      one:
          '$n правило отвечает файлом, которого нет на этом телефоне. Оно выключено: откройте его и выберите файл заново.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson => 'Это не файл правил (ожидается JSON).';

  @override
  String get mockGotIt => 'ОК';

  @override
  String get mockActionMock => 'Подменить ответ';

  @override
  String get mockActionMockText =>
      'HttpSapsan отвечает сам, сервер не вызывается.';

  @override
  String get mockActionRewriteResponse => 'Переписать ответ';

  @override
  String get mockActionRewriteResponseText =>
      'Запрос идёт на сервер, а в ответе меняются статус, заголовки или тело.';

  @override
  String get mockActionRewriteRequest => 'Переписать запрос';

  @override
  String get mockActionRewriteRequestText =>
      'Метод, путь, параметры, заголовки или тело меняются перед отправкой.';

  @override
  String get mockNewRule => 'Новое правило';

  @override
  String get mockEditRule => 'Изменить правило';

  @override
  String get mockDeleteRule => 'Удалить правило';

  @override
  String get mockRuleDeleted => 'Правило удалено';

  @override
  String get mockDeleteTitle => 'Удалить правило?';

  @override
  String mockDeleteFileText(String name) {
    return 'Вместе с ним удаляется файл тела $name. Это нельзя отменить.';
  }

  @override
  String mockRuleGone(int id) {
    return 'Правила #$id больше нет';
  }

  @override
  String get mockName => 'Название';

  @override
  String get mockNameHint => 'Необязательно, для списка';

  @override
  String get mockMatchHeading => 'Какие запросы';

  @override
  String get mockQueryMatch => 'Параметр запроса';

  @override
  String get mockQueryMatchHelp =>
      'Необязательно. Пустое значение: любое. * означает любой текст.';

  @override
  String get mockQueryNameNeeded => 'Введите название параметра.';

  @override
  String get mockMatchesAll =>
      'Не задано ни приложение, ни хост, ни путь: правило действует на каждый расшифрованный запрос.';

  @override
  String get mockResponseHeading => 'Ответ';

  @override
  String get mockRequestHeading => 'Запрос';

  @override
  String get mockStatus => 'Статус';

  @override
  String get mockStatusKeep => 'Как от сервера';

  @override
  String get mockStatusHelpMock => 'От 200 до 599. Пусто: 200.';

  @override
  String get mockStatusHelpRewrite =>
      'От 200 до 599. Пусто: статус сервера остаётся.';

  @override
  String get mockStatusRange => 'Статус от 200 до 599.';

  @override
  String get mockMethod => 'Метод';

  @override
  String get mockKeep => 'Без изменений';

  @override
  String get mockMethodInvalid => 'Некорректный метод.';

  @override
  String get mockNewPath => 'Путь';

  @override
  String get mockNewPathHelp =>
      'Новый путь от /, без параметров. Пусто: без изменений.';

  @override
  String get mockNewPathInvalid =>
      'Начните с /, без ?, #, пробелов, кавычек, фигурных скобок, < > [ ] | \\ ^ ` и нелатинских символов (закодируйте их через %).';

  @override
  String get mockQueryOps => 'Параметры запроса';

  @override
  String get mockHeaders => 'Заголовки';

  @override
  String get mockHeaderOps => 'Изменения заголовков';

  @override
  String get mockHeadersHelp =>
      'Content-Length ставится по телу. Без Content-Type тип определяется по тексту или файлу.';

  @override
  String get mockHttpsOnlyText =>
      'Запросы по открытому HTTP под это правило не подпадают';

  @override
  String get mockResponseBodyHint => 'Тело ответа';

  @override
  String get mockAddHeader => 'Добавить заголовок';

  @override
  String get mockAddParam => 'Добавить параметр';

  @override
  String get mockRemoveRow => 'Убрать';

  @override
  String get mockOpSet => 'Заменить';

  @override
  String get mockOpAdd => 'Добавить';

  @override
  String get mockOpRemove => 'Убрать';

  @override
  String mockHeaderInvalid(String name) {
    return 'Это не название заголовка: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return '$name ставит HttpSapsan, его нельзя изменить.';
  }

  @override
  String get mockValueBreak => 'Значение не может содержать переносов строки.';

  @override
  String get mockQueryInvalid =>
      'В параметре не может быть управляющих символов.';

  @override
  String get mockBodyNone => 'Пустое';

  @override
  String get mockBodyInline => 'Текст';

  @override
  String get mockBodyFile => 'Файл';

  @override
  String get mockBodyFindReplace => 'Найти и заменить';

  @override
  String get mockBodyNoneHelp => 'Ответ без тела.';

  @override
  String get mockBodyKeepHelp => 'Тело идёт как есть.';

  @override
  String mockInlineHelp(String size) {
    return '$size из 1 МБ. Для большего тела выберите «Файл».';
  }

  @override
  String get mockInlineTooLarge =>
      'Больше 1 МБ: для такого тела выберите «Файл».';

  @override
  String mockBodyBinary(String size) {
    return 'Двоичное тело, $size';
  }

  @override
  String get mockClear => 'Очистить';

  @override
  String get mockFileNone => 'Файл не выбран';

  @override
  String get mockPickFile => 'Выбрать файл';

  @override
  String get mockReplaceFile => 'Выбрать другой';

  @override
  String get mockFileHelp =>
      'До 100 МБ. Файл копируется в HttpSapsan, так что правило работает и после удаления оригинала. Он отдаётся с диска, а не из памяти.';

  @override
  String get mockFileTooLarge => 'Файл больше 100 МБ.';

  @override
  String get mockFilesFull =>
      'Файлы тел уже занимают 1 ГБ. Сначала удалите правила с файлами.';

  @override
  String mockFileFailed(String error) {
    return 'Не удалось скопировать файл: $error';
  }

  @override
  String get mockFind => 'Найти';

  @override
  String get mockReplaceWith => 'Заменить на';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Без учёта регистра';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 вставляют найденные группы.';

  @override
  String get mockAddPair => 'Добавить пару';

  @override
  String get mockFindEmpty => 'Введите текст для поиска.';

  @override
  String mockTooManyPairs(int n) {
    return 'Не больше $n пар.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Пары применяются по очереди к распакованному телу (gzip, br и другие) до 16 МБ; результат идёт несжатым. Если ничего не найдено, тело идёт как было.';

  @override
  String get mockDelay => 'Задержка';

  @override
  String get mockNoDelay => 'Нет';

  @override
  String get mockDelayHelp => 'Задерживает ответ до 60 с: медленная сеть.';

  @override
  String get mockWarnSwitchOff =>
      'Моки выключены: правило сохранится, но ничего не будет делать, пока их не включить.';

  @override
  String get mockWarnOwnApp =>
      'Трафик самого HttpSapsan никогда не меняется: это правило никогда не сработает.';

  @override
  String get mockWarnNotCaptured =>
      'Ни одно из приложений правила сейчас не захватывается: оно сработает, только когда хотя бы одно будет.';

  @override
  String mockWarnBypass(String hosts) {
    return 'В некоторых или всех приложениях эти хосты идут без расшифровки (обход), поэтому правило там не действует: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Сработало $n раза',
      many: 'Сработало $n раз',
      few: 'Сработало $n раза',
      one: 'Сработало $n раз',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Ещё не срабатывало';

  @override
  String mockShadowed(String name) {
    return 'Не действует: на те же запросы раньше срабатывает «$name»';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Не действует: на эти запросы отвечает мок «$name»';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n заголовка',
      many: '$n заголовков',
      few: '$n заголовка',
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
      many: '$n параметров',
      few: '$n параметра',
      one: '$n параметр',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Взять тип из файла: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n замены',
      many: '$n замен',
      few: '$n замены',
      one: '$n замена',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'без тела';

  @override
  String mockBodyInlineSize(String size) {
    return 'тело $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'файл $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'задержка $time';
  }

  @override
  String get mockTag => 'Мок';

  @override
  String get rewrittenTag => 'Переписан';

  @override
  String get mockFromResponse => 'Создать мок из этого ответа';

  @override
  String get mockFromRequest => 'Создать мок';

  @override
  String get mockTraceTitle => 'Правила моков';

  @override
  String mockTraceAnswered(String rule) {
    return 'Ответило правило $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Ответ переписало правило $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Запрос переписало правило $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'Сервер ответил $status';
  }

  @override
  String get mockTraceBodyChanged => 'Тело изменено.';

  @override
  String mockTraceDelay(String time) {
    return 'Задержан на $time';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'Правило $rule совпало, но пропущено: $reason';
  }

  @override
  String get mockTraceOriginalRequest => 'Запрос, как его отправило приложение';

  @override
  String get mockTraceOriginalHeaders => 'Заголовки, как их отправил сервер';

  @override
  String get mockSkipTooLarge => 'тело больше 16 МБ';

  @override
  String get mockSkipSlow => 'тело приходило слишком медленно';

  @override
  String get mockSkipStreaming => 'поток (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'тело не распаковывается';

  @override
  String get mockSkipFileMissing => 'файла тела нет';

  @override
  String get mockSkipClientBody => 'не удалось прочитать тело запроса';

  @override
  String get mockErrFileMissing => 'Файла тела нет; выберите его заново.';

  @override
  String get mockErrNoFlow => 'Запроса больше нет в списке.';

  @override
  String get mockErrNoResponse =>
      'У запроса нет ответа, который можно скопировать.';

  @override
  String get mockErrNotEnded => 'Ответ ещё не завершился.';

  @override
  String get mockErrTruncated =>
      'Тело ответа обрезано лимитом захвата, поэтому его нельзя скопировать целиком.';

  @override
  String get mockErrUndecodable => 'Тело ответа не распаковывается.';

  @override
  String mockErrRegex(String detail) {
    return 'Некорректное регулярное выражение: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'Не больше $n правил.';
  }

  @override
  String get mockSkipBadUrl => 'не удалось собрать новый адрес';

  @override
  String get mockErrReplaceLong => 'Текст для поиска или замены длиннее 64 КБ.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Текстовые тела всех правил вместе занимают больше $max МБ. Сохраните большие как файлы.';
  }

  @override
  String get welcomeTitle => 'Добро пожаловать в HttpSapsan!';

  @override
  String get welcomeAll => 'Куда они обращаются';

  @override
  String get welcomeAllText =>
      'Выберите приложение и увидите, к каким серверам оно ходит, когда и сколько данных передаёт.';

  @override
  String get welcomeContentText =>
      'Обычно это зашифровано. Чтобы прочитать содержимое, нужен сертификат, и мы покажем, как его установить.';

  @override
  String get welcomeMetaText =>
      'Часть приложений такому сертификату не доверяет. Их содержимое не откроется, но соединения вы всё равно увидите.';

  @override
  String get welcomeRootText => 'С root таких приложений будет гораздо меньше.';

  @override
  String get welcomeVpn => 'Ваши данные остаются у вас';

  @override
  String get welcomeVpnText =>
      'Чтобы видеть трафик, HttpSapsan включает VPN прямо на этом телефоне. Через него идут только выбранные вами приложения и только после нажатия «Старт». HttpSapsan читает и записывает их трафик и передаёт его дальше на их серверы. Перехваченное разработчику HttpSapsan не отправляется. Запись остаётся на телефоне, а на компьютер попадёт, только если вы сами включите десктоп-режим.';

  @override
  String get agree => 'Согласен';

  @override
  String get caSave => 'Сохраните сертификат';

  @override
  String get caInstall => 'Установите его в Настройках';

  @override
  String get caPick =>
      'В конце выберите сохранённый файл в Download/HttpSapsan. Когда вернётесь, этот экран обновится сам.';

  @override
  String caOtherPath(String label) {
    return 'Нет такого пункта? Найдите «$label» в поиске Настроек.';
  }

  @override
  String get caNeedsLock =>
      'На этом телефоне нет блокировки экрана. Android может попросить сначала её включить.';

  @override
  String get caUserDone =>
      'Расшифровываются браузеры, ваши debug-сборки и другие приложения, которые принимают этот сертификат. Остальные показываются как «только метаданные».';

  @override
  String get caInstallTitle => 'Установка сертификата';

  @override
  String get oldCaTitle => 'Уберите старый сертификат';

  @override
  String oldCaText(String name) {
    return '«$name» больше не действует, но остаётся среди пользовательских сертификатов. Откройте их и удалите его.';
  }

  @override
  String get openCerts => 'Открыть сертификаты';

  @override
  String get ownApp => 'Ваше собственное приложение';

  @override
  String get ownAppText =>
      'Разрешите пользовательские сертификаты в его debug-сборке, и запросы расшифруются без root. Release-сборка не изменится.';

  @override
  String get ownAppHave =>
      'Если такой файл в приложении уже есть, добавьте в него только блок debug-overrides.';

  @override
  String get ownAppPins =>
      'Если приложение пинит сертификаты в коде (CertificatePinner в OkHttp), отключите это в debug-сборке.';

  @override
  String get ownAppFlutter =>
      'Flutter: Dart не читает этот файл. Добавьте сохранённый сертификат в debug-сборку и передайте его в SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'Как разрешить';

  @override
  String get firefoxSteps =>
      'В Firefox откройте Настройки, «О Firefox», нажмите на логотип пять раз, затем в секретных настройках включите «Use third party CA certificates».';

  @override
  String get newRequest => 'Новый запрос';

  @override
  String get urlNeeded => 'Введите адрес запроса.';

  @override
  String get importCurl => 'Импорт cURL';

  @override
  String get curlImported => 'Запрос заполнен из cURL.';

  @override
  String curlIgnored(String options) {
    return 'Не учтено: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Выберите на телефоне заново: $files.';
  }

  @override
  String get curlReplaces => 'То, что заполнено сейчас, будет заменено.';

  @override
  String get curlNotCurl => 'Это не команда curl.';

  @override
  String get curlNoUrl => 'В команде нет адреса.';

  @override
  String get curlUnclosedQuote =>
      'В команде не закрыты кавычки: возможно, она скопирована не полностью.';

  @override
  String get curlFill => 'Заполнить';

  @override
  String get collections => 'Коллекции';

  @override
  String get collEmptyTitle => 'Коллекций пока нет';

  @override
  String get collEmptyText =>
      'Сохраняйте здесь запросы, чтобы отправлять их снова, или импортируйте коллекцию Postman.';

  @override
  String get collNew => 'Новая коллекция';

  @override
  String get collName => 'Название коллекции';

  @override
  String get collImport => 'Импортировать';

  @override
  String get collExport => 'Экспортировать для Postman';

  @override
  String get collRename => 'Переименовать';

  @override
  String get collCreate => 'Создать';

  @override
  String collDeleteTitle(String name) {
    return 'Удалить «$name»?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Коллекция, в которой $n запроса, будет удалена с телефона. Отменить это нельзя.',
      many:
          'Коллекция, в которой $n запросов, будет удалена с телефона. Отменить это нельзя.',
      few:
          'Коллекция, в которой $n запроса, будет удалена с телефона. Отменить это нельзя.',
      one:
          'Коллекция, в которой $n запрос, будет удалена с телефона. Отменить это нельзя.',
      zero: 'Пустая коллекция будет удалена с телефона. Отменить это нельзя.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Папка, в которой $n запроса, будет удалена из коллекции. Отменить это нельзя.',
      many:
          'Папка, в которой $n запросов, будет удалена из коллекции. Отменить это нельзя.',
      few:
          'Папка, в которой $n запроса, будет удалена из коллекции. Отменить это нельзя.',
      one:
          'Папка, в которой $n запрос, будет удалена из коллекции. Отменить это нельзя.',
      zero: 'Пустая папка будет удалена из коллекции. Отменить это нельзя.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'Запрос будет удалён из коллекции. Отменить это нельзя.';

  @override
  String collImported(String name, String requests) {
    return 'Импортировано «$name»: $requests';
  }

  @override
  String get collNoRequests =>
      'Запросов пока нет. Нажмите и подержите запрос в трафике, а затем выберите «Сохранить в коллекцию».';

  @override
  String get collSaveTo => 'Сохранить в коллекцию';

  @override
  String collSavedTo(String name) {
    return 'Сохранено в «$name»';
  }

  @override
  String collSavedNoBody(String name) {
    return 'Сохранено в «$name» без тела: оно записано не полностью';
  }

  @override
  String collAlreadyIn(String name) {
    return 'В «$name» такой запрос уже есть';
  }

  @override
  String collAllIn(String name) {
    return 'В «$name» все эти запросы уже есть';
  }

  @override
  String collNoBodyN(int n) {
    return 'без полного тела: $n';
  }

  @override
  String get collFlowGone => 'Этого запроса больше нет среди перехваченных.';

  @override
  String get collFiles =>
      'Файлы в коллекции Postman не хранятся: выберите их снова перед отправкой.';

  @override
  String get collSaved => 'Сохранено';

  @override
  String get collVars => 'Переменные';

  @override
  String collVarsPick(String name) {
    return 'Отмеченное станет переменными коллекции «$name». Значения уже взяты из запросов.';
  }

  @override
  String get collVarsOffer => 'Предлагаем';

  @override
  String get collVarsMore => 'Можно добавить';

  @override
  String collVarsSave(int n) {
    return 'Сохранить, переменных: $n';
  }

  @override
  String get collVarsNone => 'Без переменных';

  @override
  String collVarInUrl(String name) {
    return '$name в URL';
  }

  @override
  String get collVarUpdate => 'обновится';

  @override
  String get collVarOld =>
      'В коллекции другое значение, оно будет заменено на это.';

  @override
  String get collVarBefore => 'Было и станет';

  @override
  String get collVarSkip => 'Не делать переменной';

  @override
  String get collVarTaken => 'Такое имя уже есть';

  @override
  String get collVarBadName => 'В имени не может быть фигурных скобок';

  @override
  String collVarsHint(String example) {
    return 'Напишите в запросе $example, и при отправке там будет значение.';
  }

  @override
  String get collVarsEmpty => 'Переменных пока нет';

  @override
  String get collVarAdd => 'Добавить переменную';

  @override
  String get collVarsFresh =>
      'Токен устарел? Сохраните хост в эту коллекцию ещё раз или вставьте новое значение здесь: оно изменится во всех запросах.';

  @override
  String collVarDeleteText(int n) {
    return 'Запросы, которые без неё не отправятся: $n';
  }

  @override
  String get collVarOff => 'выключена';

  @override
  String get collVarOn => 'Включена';

  @override
  String get collExportTitle => 'Экспортировать и значения?';

  @override
  String get collExportText =>
      'В переменных могут быть токены и ключи. То, что записано в самих запросах, попадёт в файл как есть.';

  @override
  String get collExportWith => 'Со значениями';

  @override
  String get collExportEmpty => 'Без значений';

  @override
  String collSavedVarsN(int n) {
    return 'переменных: $n';
  }

  @override
  String get collErrGone => 'Этой коллекции больше нет.';

  @override
  String get collErrItemGone => 'Этого элемента в коллекции больше нет.';

  @override
  String collErrTooMany(int n) {
    return 'Коллекций может быть не больше $n. Сначала удалите какую-нибудь.';
  }

  @override
  String collNoValue(String names) {
    return 'Нет значения для: $names';
  }

  @override
  String get collErrUrl => 'URL должен начинаться с http:// или https://';

  @override
  String get collErrNotJson => 'Это не файл коллекции (нужен JSON).';

  @override
  String get collErrFormat => 'Это не коллекция Postman формата v2.1 или v2.0.';

  @override
  String get collErrComplex => 'Файл коллекции повреждён или слишком сложный.';

  @override
  String get collErrStorage =>
      'Не удалось записать в память телефона. Проверьте, есть ли свободное место.';

  @override
  String collErrTooLarge(int mb) {
    return 'Коллекция может занимать не больше $mb МБ.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'В коллекции может быть не больше $n папок и запросов.';
  }

  @override
  String get welcomeIntro =>
      'Здесь видно, о чём ваши приложения говорят с интернетом.';

  @override
  String get welcomeContent => 'Что именно передают';

  @override
  String get welcomeMeta => 'Что может остаться закрытым';

  @override
  String get certInstall => 'Установить сертификат';

  @override
  String get certWhy => 'Зачем нужен сертификат';

  @override
  String get certWhyText =>
      'Приложения шифруют почти всё, что отправляют. С этим сертификатом HttpSapsan сможет показать содержимое, а не только адреса. Сертификат создан на вашем телефоне, и его ключ никуда отсюда не передаётся.';

  @override
  String get certByRoot => 'Установить через root';

  @override
  String get certByHand => 'Установить вручную';

  @override
  String get certNext => 'Далее';

  @override
  String get certSaveText =>
      'Файл появится в папке Download/HttpSapsan. На следующем шаге вы выберете его в настройках телефона.';

  @override
  String certPickFile(String name) {
    return 'Выберите файл $name';
  }

  @override
  String get certNotYet =>
      'Сертификата пока не видно. Откройте настройки ещё раз и пройдите все шаги до конца.';

  @override
  String get certDone => 'Готово, сертификат установлен';

  @override
  String get certDoneUser =>
      'Теперь можно читать содержимое браузеров и других приложений, которые доверяют этому сертификату. У остальных будут видны адрес, время и размер.';

  @override
  String get certDoneSystem =>
      'Теперь можно читать содержимое большинства приложений. После перезагрузки телефона сертификат придётся установить снова. Чтобы этого не делать, сохраните модуль Magisk на экране «Сертификат».';

  @override
  String get findings => 'Находки безопасности';

  @override
  String get findingsText =>
      'Ищет утечки и слабые места в перехваченных запросах. Ничего не уходит с телефона.';

  @override
  String get findingsNone => 'Ничего не найдено';

  @override
  String get findingsNoneText =>
      'Здесь появятся утечки и слабые места из перехваченных запросов.';

  @override
  String get findingsHigh => 'Высокие';

  @override
  String get findingsMedium => 'Средние';

  @override
  String get findingsLow => 'Низкие';

  @override
  String get findingsFalse => 'Ложные';

  @override
  String get findingsSaveFalse => 'Сохранить ложные в файл';

  @override
  String get findingsNoFalse => 'Ложных находок пока нет';

  @override
  String get findingsOpen => 'Открытые';

  @override
  String get findingsConfirmed => 'Подтверждённые';

  @override
  String get findingsNoOpen => 'Открытых находок нет';

  @override
  String get findingsNoOpenText => 'Новые появятся здесь.';

  @override
  String get findingsNoConfirmed => 'Подтверждённых находок пока нет';

  @override
  String get findingsNoConfirmedText =>
      'Откройте находку и нажмите «Подтверждено», если уязвимость настоящая.';

  @override
  String get findingsNoFalseText =>
      'Откройте находку и нажмите «Ложная», если уязвимости нет.';

  @override
  String get finding => 'Находка';

  @override
  String get findingCheck => 'проверить';

  @override
  String get findingConfirmed => 'Подтверждено';

  @override
  String get findingFalse => 'Ложная';

  @override
  String get findingWhy => 'Чем это опасно';

  @override
  String get findingFix => 'Как исправить';

  @override
  String get findingRequests => 'Запросы с этой находкой';

  @override
  String get findingSave => 'Сохранить';

  @override
  String get findingSaved => 'Сохранено';

  @override
  String get findingSavedText =>
      'Сохранено вместе с запросом. Находка останется в «Сохранённых находках», даже если удалить трафик.';

  @override
  String get findingsSaved => 'Сохранённые находки';

  @override
  String get findingsSavedNone => 'Сохранённых находок нет';

  @override
  String get findingsSavedNoneText =>
      'Откройте находку и нажмите «Сохранить». Она останется здесь, даже если исчезнет её запрос, хост или приложение.';

  @override
  String get findingUnsaveTitle => 'Удалить сохранённую находку?';

  @override
  String get findingUnsaveText => 'Вместе с ней удалятся сохранённые запросы.';

  @override
  String get findingRequestHeader => 'Заголовок запроса';

  @override
  String get findingResponseHeader => 'Заголовок ответа';

  @override
  String get riskHigh => 'Высокий';

  @override
  String get riskMedium => 'Средний';

  @override
  String get riskLow => 'Низкий';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n высокой',
      many: '$n высоких',
      few: '$n высокие',
      one: '$n высокая',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n средней',
      many: '$n средних',
      few: '$n средние',
      one: '$n средняя',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n низкой',
      many: '$n низких',
      few: '$n низкие',
      one: '$n низкая',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'Приложение отправляет секретный ключ $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Секретный ключ $name в ответе';
  }

  @override
  String get fdSecretWhy =>
      'Кто увидит этот трафик, сможет взять ключ и действовать от имени сервиса: читать его данные или тратить его деньги.';

  @override
  String get fdSecretFix =>
      'Отзовите ключ, выпустите новый и держите его только на сервере.';

  @override
  String fdTokenElsewhere(String host) {
    return 'Токен $host уходит на другой сайт';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Кто получит токен, сможет войти как пользователь.';

  @override
  String get fdTokenElsewhereFix =>
      'Отправляйте токен только серверу, который его выдал.';

  @override
  String get fdPasswordUrl => 'Пароль в адресе';

  @override
  String get fdPasswordUrlWhy =>
      'Адреса остаются в журналах сервера, а вместе с ними и пароль.';

  @override
  String get fdPasswordUrlFix => 'Отправляйте пароль в теле запроса POST.';

  @override
  String get fdTokenUrl => 'Токен доступа в адресе';

  @override
  String get fdTokenUrlWhy =>
      'Адреса остаются в журналах и истории. Кто прочитает их там, попадёт в аккаунт.';

  @override
  String get fdTokenUrlFix => 'Отправляйте токен в заголовке Authorization.';

  @override
  String get fdCleartextLogin => 'Вход без шифрования';

  @override
  String get fdCleartextLoginWhy =>
      'Любой в той же сети Wi-Fi видит пароль или сессию и может войти как пользователь.';

  @override
  String get fdCleartext => 'Запросы без шифрования';

  @override
  String get fdCleartextWhy =>
      'Любой в той же сети Wi-Fi может их читать и менять.';

  @override
  String get fdPersonalClear => 'Личные данные без шифрования';

  @override
  String get fdPersonalClearWhy =>
      'Любой в той же сети Wi-Fi может прочитать телефон, имя или дату рождения пользователя.';

  @override
  String get rulesTitle => 'Правила безопасности';

  @override
  String get rulesBuiltin => 'Встроенные правила';

  @override
  String get rulesBuiltinNote =>
      'По этим правилам работает анализатор. Нажмите на правило, чтобы увидеть его целиком. Изменить их нельзя, но любое можно выключить или сделать на его основе своё.';

  @override
  String get ruleNotReported =>
      'Низкий уровень: выключено, пока вы не включите.';

  @override
  String get rulesSearchHint => 'Название, id, шаблон или поле';

  @override
  String get ruleDeleted => 'Правило удалено';

  @override
  String get ruleMakeOwn => 'Сделать своё на его основе';

  @override
  String get rulesNone => 'Правил пока нет';

  @override
  String get rulesNoneText =>
      'Добавь правило или импортируй чужой набор, чтобы проверять трафик по своим шаблонам.';

  @override
  String get ruleAdd => 'Добавить правило';

  @override
  String get ruleEdit => 'Изменить правило';

  @override
  String get ruleTitleLabel => 'Название находки';

  @override
  String get ruleLevel => 'Уровень';

  @override
  String get rulePatternKind => 'Совпадение';

  @override
  String get ruleContains => 'Содержит';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Игнорировать регистр';

  @override
  String get ruleWhere => 'Где искать';

  @override
  String get ruleWhereHint => 'Оставь пустым, чтобы искать везде.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'Заголовки запроса';

  @override
  String get ruleWhereReqBody => 'Тело запроса';

  @override
  String get ruleWhereRespHeader => 'Заголовки ответа';

  @override
  String get ruleWhereRespBody => 'Тело ответа';

  @override
  String get ruleHost => 'Хост (необязательно)';

  @override
  String get ruleMethod => 'Метод (необязательно)';

  @override
  String get ruleWhyLabel => 'Почему это важно (необязательно)';

  @override
  String get ruleFixLabel => 'Как исправить (необязательно)';

  @override
  String get ruleDelete => 'Удалить';

  @override
  String get ruleNeedsPattern => 'Правилу нужны название и шаблон';

  @override
  String get regexGroupUnclosed => 'Скобка ( не закрыта';

  @override
  String get regexGroupUnopened => 'Лишняя скобка )';

  @override
  String get regexClassUnclosed => 'Скобка [ не закрыта';

  @override
  String get regexNothingToRepeat => 'Перед знаком повтора ничего нет';

  @override
  String get regexLookAround => '(?=…), (?!…) и (?<=…) не поддерживаются';

  @override
  String get regexBackReference =>
      'Ссылки на группы, например \\1, не поддерживаются';

  @override
  String get regexEscape => 'Неизвестная последовательность после \\';

  @override
  String get regexTooBig => 'Шаблон слишком большой';

  @override
  String regexBad(String reason) {
    return 'Ошибка в regex: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, символ $n';
  }

  @override
  String get rulesMine => 'Мои правила';

  @override
  String rulesOnN(int n) {
    return 'Включённые ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Выключенные ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return 'включено $on из $n';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n из $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Показать ещё ($n)';
  }

  @override
  String get rulesSort => 'Сортировка';

  @override
  String get rulesSortId => 'По номеру';

  @override
  String get rulesSortName => 'По названию';

  @override
  String get rulesSortLevel => 'Сначала высокий уровень';

  @override
  String ruleBasedOn(String id) {
    return 'На основе $id';
  }

  @override
  String get ruleBasedOnText =>
      'Проверка та же, что и у встроенного правила, вместе с условиями. Название, уровень, хост, метод и списки ниже ваши.';

  @override
  String get ruleWordsHint =>
      'Через запятую. Пусто: как во встроенном правиле.';

  @override
  String get ruleNeedsTitle => 'Правилу нужно название';

  @override
  String ruleBuiltinOn(String id) {
    return '$id тоже включено и найдёт то же самое';
  }

  @override
  String get ruleTurnOff => 'Выключить';

  @override
  String get rulesImport => 'Импорт';

  @override
  String get rulesExport => 'Экспорт';

  @override
  String get rulesBadFile => 'Это не список правил';

  @override
  String get settingsRules => 'Правила безопасности';

  @override
  String get settingsRulesText =>
      'Свои правила и правила сообщества для проверки трафика';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Добавлено $n правила',
      many: 'Добавлено $n правил',
      few: 'Добавлено $n правила',
      one: 'Добавлено $n правило',
      zero: 'Новых правил нет',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Перейдите на HTTPS и отключите обычный HTTP в приложении.';

  @override
  String get fdJwtUnsigned => 'Токен без подписи';

  @override
  String fdJwtGuessable(String key) {
    return 'Токен с ключом, который легко угадать: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Любой может сделать такой токен для любого пользователя и войти с ним.';

  @override
  String get fdJwtForgeFix =>
      'Подписывайте токены длинным случайным ключом и не принимайте токены без подписи.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Токен действует $n дня',
      many: 'Токен действует $n дней',
      few: 'Токен действует $n дня',
      one: 'Токен действует $n день',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'Токен действует бессрочно';

  @override
  String get fdJwtLongWhy => 'Украденный токен будет работать всё это время.';

  @override
  String get fdJwtLongFix =>
      'Выдавайте токены на минуты или часы и обновляйте их через refresh token.';

  @override
  String get fdPasswordAnswer => 'Пароль в ответе';

  @override
  String get fdPasswordAnswerWhy =>
      'Сервер не должен возвращать пароль, даже в виде хеша: хеш можно подобрать.';

  @override
  String get fdPasswordAnswerFix => 'Уберите это поле из ответа.';

  @override
  String fdClientTrusted(String field) {
    return 'Приложение само задаёт «$field»';
  }

  @override
  String get fdClientTrustedWhy =>
      'Если сервер этому верит, любой подставит своё значение. Измените его в запросе и посмотрите, что сделает сервер.';

  @override
  String get fdClientTrustedFix =>
      'Считайте значение на сервере и не учитывайте то, что пришло.';

  @override
  String fdObjectId(String name) {
    return 'Доступ по номеру: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Если сервер не проверяет владельца, другой номер откроет чужие данные. Проверьте на двух своих аккаунтах.';

  @override
  String get fdObjectIdFix =>
      'Проверяйте на сервере, что запись принадлежит пользователю.';

  @override
  String fdSharedLogin(String login) {
    return 'Один логин на всех: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'Приложение входит от своего имени. Любой может достать этот пароль из приложения и работать с сервером вместо него.';

  @override
  String get fdSharedLoginFix =>
      'Уберите пароль из приложения, смените его на сервере и давайте доступ каждому пользователю отдельно.';

  @override
  String get fdUrlPhone => 'Номер телефона в адресе запроса';

  @override
  String get fdUrlEmail => 'Почта в адресе запроса';

  @override
  String get fdUrlPersonWhy =>
      'Адреса запросов остаются в логах серверов и прокси, а номер или почту легко подменить. Проверьте на двух своих аккаунтах, что ответит сервер.';

  @override
  String get fdUrlPersonFix =>
      'Передавайте это в теле запроса, а на сервере проверяйте, кто спрашивает.';

  @override
  String get fdLookupPhone => 'Поиск человека по номеру телефона';

  @override
  String get fdLookupEmail => 'Поиск человека по почте';

  @override
  String get fdLookupWhy =>
      'Если сервер отвечает на любой номер или адрес, чужие данные можно собрать перебором. Проверьте на двух своих аккаунтах.';

  @override
  String get fdLookupFix => 'Отдавайте только данные вошедшего пользователя.';

  @override
  String fdServerError(String what) {
    return 'Ошибка выдаёт внутренние детали: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Видно, как устроены код и база данных, а это облегчает атаку.';

  @override
  String get fdServerErrorFix =>
      'Отвечайте общим сообщением, а детали оставляйте в журнале сервера.';

  @override
  String get fdDatabase => 'Адрес базы данных вместе с паролем';

  @override
  String get fdDatabaseWhy =>
      'Кто его увидит, сможет войти в базу и прочитать или изменить всё, если база открыта из интернета.';

  @override
  String get fdDatabaseFix =>
      'Смените пароль, держите адрес только на сервере и закройте базу от внешних подключений.';

  @override
  String fdServerFile(String what) {
    return 'Сервер отдаёт собственный файл: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Файлы сервера не предназначены для пользователей. Один такой файл часто означает, что можно прочитать и другие, в том числе с паролями.';

  @override
  String get fdServerFileFix =>
      'Не составляйте путь к файлу из того, что прислало приложение, и проверьте, что код выполняется, а не отдаётся как текст.';

  @override
  String get fdJavaObject => 'Приложение отправляет объект Java';

  @override
  String get fdJavaObjectWhy =>
      'Если сервер распаковывает его без проверки, изменённый объект может заставить его выполнить чужой код.';

  @override
  String get fdJavaObjectFix =>
      'Отправляйте простые данные, например JSON. Если объекты Java нужны, разрешите только известные классы.';

  @override
  String get fdInternal => 'Внутренний адрес в ответе';

  @override
  String get fdInternalWhy => 'Видно, как устроена сеть за сервером.';

  @override
  String get fdInternalFix => 'Отдавайте только публичные адреса.';

  @override
  String fdVersion(String version) {
    return 'Сервер называет свою версию: $version';
  }

  @override
  String get fdVersionWhy => 'Известные уязвимости этой версии легко найти.';

  @override
  String get fdVersionFix => 'Скройте версию в настройках сервера.';

  @override
  String get fdCard => 'Полный номер карты в ответе';

  @override
  String get fdCardWhy => 'Кто получит ответ, получит и номер карты.';

  @override
  String get fdCardFix => 'Отправляйте только последние четыре цифры.';

  @override
  String get fdTrackerEmail => 'Email уходит в аналитику';

  @override
  String get fdTrackerPhone => 'Номер телефона уходит в аналитику';

  @override
  String get fdTrackerLocation => 'Геолокация уходит в аналитику';

  @override
  String get fdTrackerIban => 'Номер банковского счёта уходит в аналитику';

  @override
  String get fdTrackerWhy =>
      'Другая компания получает личные данные пользователя, часто без его ведома.';

  @override
  String get fdTrackerFix =>
      'Не отправляйте их или замените случайным идентификатором.';

  @override
  String get steps => 'Шаги';

  @override
  String get stepsEmptyTitle => 'Шагов пока нет';

  @override
  String get stepsEmptyText =>
      'Включите снимки экрана на «Обзоре», нажмите «Старт» и пользуйтесь приложением. Каждый шаг покажет экран и запросы того момента.';

  @override
  String stepN(int n) {
    return 'Шаг $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n запроса',
      many: '$n запросов',
      few: '$n запроса',
      one: '$n запрос',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'До';

  @override
  String get stepAfter => 'После';

  @override
  String stepBackgroundN(int n) {
    return 'В фоне: $n';
  }

  @override
  String stepMoreN(int n) {
    return 'Ещё $n';
  }

  @override
  String get pictureProtected => 'Приложение не разрешает снимать этот экран';

  @override
  String get pictureHidden => 'Приложения не было на экране';

  @override
  String get pictureStopped => 'Съёмка уже остановилась';

  @override
  String get pictureGone => 'Удалено, чтобы освободить место';

  @override
  String get filmScreen => 'Снимки экрана';

  @override
  String get filmTitle => 'Что было на экране?';

  @override
  String get filmText =>
      'Когда приложение отправляет запросы, HttpSapsan делает снимок экрана до них и после ответов. Снимки остаются на этом телефоне.';

  @override
  String get filmOneApp =>
      'Android спросит, что показывать. Выберите одно приложение: тогда уведомления и другие приложения на снимки не попадут.';

  @override
  String get filmWhole =>
      'Снимается весь экран, вместе с уведомлениями и другими приложениями. Плавающее окно в это время не появляется.';

  @override
  String get filmEnded =>
      'Съёмка остановилась, перехват продолжается. Чтобы снимать дальше, включите ещё раз.';

  @override
  String get filmContinue => 'Продолжить';

  @override
  String get stepOnScreen => 'Что было на экране';

  @override
  String stepsSelectedN(int n) {
    return 'Выбрано: $n';
  }

  @override
  String get stepsSelectAll => 'Выбрать все';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Удалить $n шага?',
      many: 'Удалить $n шагов?',
      few: 'Удалить $n шага?',
      one: 'Удалить $n шаг?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'Снимки тоже удалятся. Запросы останутся в списке.';

  @override
  String get report => 'Отчёт';

  @override
  String get reportReview =>
      'В отчёт попадёт всё, что видно на снимках. Закрасьте то, чего не должны видеть другие, или уберите снимок.';

  @override
  String get reportHide => 'Скрыть токены и пароли';

  @override
  String get reportHideOn =>
      'Имена, адреса и другие личные данные в запросах останутся как есть.';

  @override
  String get reportHideOff =>
      'Кто откроет отчёт, увидит токены и пароли и сможет попасть в аккаунт.';

  @override
  String get reportBodies => 'Тела запросов и ответов';

  @override
  String get reportPaint => 'Закрасить';

  @override
  String get reportPaintHint =>
      'Обведите прямоугольником то, чего не должны видеть другие. Двигайте и увеличивайте двумя пальцами.';

  @override
  String get reportTakeOut => 'Убрать снимок';

  @override
  String get reportPutBack => 'Вернуть';

  @override
  String get reportTakenOut => 'Снимок убран';

  @override
  String get reportSave => 'Сохранить';

  @override
  String get reportShare => 'Поделиться';

  @override
  String get reportHidden => 'скрыто';

  @override
  String reportCut(String size) {
    return 'Показано только начало, всего $size';
  }

  @override
  String get reportNoteHidden =>
      'Токены, пароли и cookie скрыты. Одинаковый номер означает одно и то же значение.';

  @override
  String get reportNoteTime =>
      'Снимки и запросы сопоставлены только по времени: нет уверенности, что их отправил именно этот экран.';
}
