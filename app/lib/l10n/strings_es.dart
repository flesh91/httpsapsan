// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class StringsEs extends Strings {
  StringsEs([String locale = 'es']) : super(locale);

  @override
  String get searchHint => 'Host, ruta, estado, app';

  @override
  String get clear => 'Borrar';

  @override
  String get certificate => 'Certificado';

  @override
  String get appsToCapture => 'Apps que capturar';

  @override
  String get settings => 'Ajustes';

  @override
  String get exportHar => 'Exportar todo a HAR';

  @override
  String get certMissing =>
      'El certificado de HttpSapsan no está instalado, así que HTTPS sigue cifrado.';

  @override
  String get address => 'Dirección';

  @override
  String get copyAddress => 'Copiar dirección';

  @override
  String get deleteRequest => 'Eliminar solicitud';

  @override
  String get analyticsFilters => 'Filtros de analítica';

  @override
  String get exitAgain => 'Vuelva atrás otra vez para salir';

  @override
  String get addAppsShort => 'Añadir apps';

  @override
  String get waitingTitle => 'Esperando tráfico';

  @override
  String get waitingText =>
      'Abra una de las apps elegidas o actualice una página en ella.';

  @override
  String get emptyOverviewTitle => 'Resumen de la sesión';

  @override
  String get emptyOverviewText =>
      'Aquí verá el estado de la captura y los contadores de solicitudes, hosts y tráfico.';

  @override
  String get emptyTrafficTitle => 'Solicitudes';

  @override
  String get emptyTrafficText =>
      'Aquí aparecerá cada solicitud de las apps elegidas: método, ruta, estado y tiempos.';

  @override
  String get emptyHostsTitle => 'Hosts';

  @override
  String get emptyHostsText =>
      'Aquí aparecerán los servidores con los que se comunican las apps, con sus endpoints, métodos y estados.';

  @override
  String get emptyAnalyticsTitle => 'Analítica';

  @override
  String get emptyAnalyticsText =>
      'Aquí verá las solicitudes en el tiempo, los endpoints principales, los estados y la latencia.';

  @override
  String get close => 'Cerrar';

  @override
  String get certUserOnlyShort => 'No todas las apps se descifran';

  @override
  String get certUserOnly =>
      'Certificado en el almacén del usuario: se descifran los navegadores y las apps que lo permiten; las demás apps muestran solo metadatos.';

  @override
  String get setUp => 'Configurar';

  @override
  String get retry => 'Reintentar';

  @override
  String get waiting => 'Esperando tráfico…';

  @override
  String get start => 'Iniciar';

  @override
  String get stop => 'Detener';

  @override
  String savedTo(String p) {
    return 'Guardado en $p';
  }

  @override
  String get wholePhone => 'Todo el teléfono';

  @override
  String get wholePhoneTitle => 'Todo el tráfico del teléfono';

  @override
  String get wholePhoneNote =>
      'Solo metadatos para las apps que no confían en el certificado.';

  @override
  String get wholePhoneConfirmTitle => '¿Capturar todo el teléfono?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Las apps elegidas ($n) saldrán de la lista.';
  }

  @override
  String get pickScopeHint =>
      'Para empezar, elija las apps que capturar o todo el teléfono.';

  @override
  String get noScope => 'Nada seleccionado';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n apps seleccionadas',
      one: '$n app seleccionada',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Elegir';

  @override
  String get addApps => 'Añadir apps';

  @override
  String get addAppsHint =>
      'Elija las apps cuyo tráfico quiere ver, o todo el teléfono.';

  @override
  String get selectedApps => 'Apps que capturar';

  @override
  String get addApp => 'Añadir una app';

  @override
  String appRemoved(String app) {
    return 'Se quitó $app de la lista';
  }

  @override
  String get lastAppTitle => '¿Detener la captura?';

  @override
  String get lastAppText =>
      'Sin nada elegido no hay nada que capturar, así que la captura se detiene.';

  @override
  String get stopCapture => 'Detener captura';

  @override
  String get undo => 'Deshacer';

  @override
  String hostRemoved(String host) {
    return 'Se eliminó $host con sus solicitudes';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Se quitó $app de la lista con $n solicitudes',
      one: 'Se quitó $app de la lista con $n solicitud',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Filtros de hosts';

  @override
  String get hostsFilterApps => 'Apps';

  @override
  String get hostsFilterStatusHint => 'Hosts con al menos una solicitud así';

  @override
  String get deleteShownHosts => 'Eliminar hosts mostrados';

  @override
  String get deleteShownHostsTitle => '¿Eliminar los hosts mostrados?';

  @override
  String get deleteShownFlows => 'Eliminar solicitudes mostradas';

  @override
  String get deleteShownFlowsTitle => '¿Eliminar las solicitudes mostradas?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Se eliminarán $n solicitudes.',
      one: 'Se eliminará $n solicitud.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => '¿Borrar todo?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return 'Se eliminarán $hosts y $requests.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'Las solicitudes fijadas se conservan: $pinned.';
  }

  @override
  String get swipeToRemove => 'Deslice una app hacia un lado para quitarla';

  @override
  String get vpnDenied => 'No se concedió el permiso de VPN';

  @override
  String get vpnFailed => 'No se pudo crear la interfaz VPN';

  @override
  String get vpnNoApps =>
      'Ninguna de las apps elegidas sigue en este teléfono. Vuelva a elegir apps.';

  @override
  String get navOverview => 'Resumen';

  @override
  String get navTraffic => 'Tráfico';

  @override
  String get notCapturingTitle => 'Sin capturar';

  @override
  String get capturingTitle => 'Capturando';

  @override
  String get certStateMissing =>
      'Certificado no instalado: HTTPS sigue cifrado';

  @override
  String get change => 'Cambiar';

  @override
  String get capturedRequests => 'Solicitudes capturadas';

  @override
  String perMinute(int n) {
    return '+$n sol./min';
  }

  @override
  String get uniqueHosts => 'Hosts únicos';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted descifrados · $metadata solo metadatos';
  }

  @override
  String get uploaded => 'Subido';

  @override
  String get uploadedText => 'De las apps a los servidores';

  @override
  String get downloaded => 'Descargado';

  @override
  String get downloadedText => 'De los servidores a las apps';

  @override
  String viewAll(String n) {
    return 'Ver todo ($n)';
  }

  @override
  String get selectApps => 'Elegir apps';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Solo metadatos: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff =>
      'El descifrado está desactivado en Ajustes.';

  @override
  String get metadataOnlyNoteMissing => 'El certificado no está instalado.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Sus apps no confían en un certificado de usuario, o los hosts están en la lista de exclusión.';

  @override
  String get metadataOnlyNoteNone =>
      'Lo más probable es que sus apps fijen certificados (pinning), o los hosts están en la lista de exclusión.';

  @override
  String get show => 'Mostrar';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n solicitudes',
      one: '$n solicitud',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Filtros';

  @override
  String get apply => 'Aplicar';

  @override
  String get lawfulUse =>
      'Use HttpSapsan solo con aplicaciones y servicios que le pertenezcan o que tenga permiso para analizar.';

  @override
  String get supportDev => 'Apoyar el desarrollo';

  @override
  String get supportDevText => 'Donar para nuevas funciones y mejoras';

  @override
  String get updateAsk => '¿Buscar versiones nuevas?';

  @override
  String get updateAskText =>
      'Una vez por hora, HttpSapsan preguntará a GitHub cuál es la última versión. Lo que captura se queda en el teléfono.';

  @override
  String get updateAskYes => 'Buscar';

  @override
  String get updateAskNo => 'No, gracias';

  @override
  String updateOut(String version) {
    return 'Ya está la versión $version';
  }

  @override
  String get updatesSetting => 'Comprobar automáticamente';

  @override
  String get updatesSettingText => 'Una vez por hora, en GitHub.';

  @override
  String versionTitle(String version) {
    return 'Versión $version';
  }

  @override
  String get versionCheck => 'Buscar actualizaciones';

  @override
  String get versionChecking => 'Buscando actualizaciones…';

  @override
  String get versionLatest => 'Tiene la última versión';

  @override
  String get versionCheckedNow => 'Comprobado ahora mismo';

  @override
  String get versionNoAnswer => 'GitHub no respondió. Inténtelo más tarde';

  @override
  String get updates => 'Actualizaciones';

  @override
  String versionIsLatest(String version) {
    return 'Versión $version, la última';
  }

  @override
  String versionChecked(String when) {
    return 'Comprobado: $when';
  }

  @override
  String versionMine(String version) {
    return 'Tiene la $version';
  }

  @override
  String get updateNow => 'Actualizar';

  @override
  String get updateDownload => 'Descargar';

  @override
  String get updateInBrowser =>
      'El APK se descarga en el navegador. Abra el archivo para instalar la nueva versión. Sus datos se conservan.';

  @override
  String get whatsNew => 'Novedades';

  @override
  String get updateStops => 'La actualización detiene la captura';

  @override
  String get noLinkApp => 'Ninguna aplicación puede abrir este enlace';

  @override
  String get licences => 'Licencias de terceros';

  @override
  String get licencesText =>
      'Componentes del núcleo y paquetes de Flutter y Dart';

  @override
  String get resetFilters => 'Restablecer';

  @override
  String get fStatus => 'Estado';

  @override
  String get fMethod => 'Método';

  @override
  String get fType => 'Contenido';

  @override
  String get fErrors => 'Errores';

  @override
  String get fOther => 'Otros';

  @override
  String get fImages => 'Imágenes';

  @override
  String get fText => 'Texto';

  @override
  String get onlyPinned => 'Solo fijadas';

  @override
  String get hideTunnels => 'Ocultar no descifradas';

  @override
  String get pinned => 'Fijadas';

  @override
  String get pin => 'Fijar';

  @override
  String get unpin => 'Desfijar';

  @override
  String get replay => 'Repetir';

  @override
  String get editAndSend => 'Editar y enviar';

  @override
  String get replayTimes => 'Repetir varias veces';

  @override
  String get replayCountTitle => 'Cuántas veces repetir';

  @override
  String get replayCustom => 'Personalizado';

  @override
  String get replayCustomTitle => 'Número de repeticiones';

  @override
  String replayProgress(int done, int total) {
    return 'Repitiendo… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Repetido $ok/$total';
  }

  @override
  String get onlyThisApp => 'Solo esta app';

  @override
  String get onlyThisHost => 'Solo este host';

  @override
  String get delete => 'Eliminar';

  @override
  String get replayTag => 'repetida';

  @override
  String get sending => 'Enviando…';

  @override
  String shown(int a, int b) {
    return '$a de $b';
  }

  @override
  String get scope => 'Hosts seleccionados';

  @override
  String get scopeOnly => 'Capturar solo hosts seleccionados';

  @override
  String scopeOnlyChip(int n) {
    return 'Solo hosts seleccionados: $n';
  }

  @override
  String get scopeOnlyText =>
      'Los demás hosts pasan directamente: sin descifrar y sin aparecer en la lista.';

  @override
  String get onlyScopeView => 'Mostrar solo hosts seleccionados';

  @override
  String get addToScope => 'Añadir a hosts seleccionados';

  @override
  String addedToScope(String h) {
    return '$h añadido a hosts seleccionados';
  }

  @override
  String get hosts => 'Hosts';

  @override
  String get searchHosts => 'Buscar hosts';

  @override
  String get scopeEmpty =>
      'Nada seleccionado: se muestran y capturan todos los hosts.';

  @override
  String get hostsHint => 'Marque los hosts con los que trabaja.';

  @override
  String get pipOffTitle => 'La ventana flotante está desactivada';

  @override
  String get pipOffText =>
      'El modo imagen en imagen está desactivado para HttpSapsan en los ajustes de Android, así que la app no puede reducirse a una ventana flotante durante la captura.';

  @override
  String get notNow => 'Ahora no';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get noHostsYet =>
      'Aún no se ha capturado ningún host: inicie la captura y abra la app.';

  @override
  String get composer => 'Solicitud';

  @override
  String get send => 'Enviar';

  @override
  String get params => 'Parámetros';

  @override
  String get addRow => 'Añadir';

  @override
  String get name => 'Nombre';

  @override
  String get value => 'Valor';

  @override
  String get formatJson => 'Formatear JSON';

  @override
  String get http1Only => 'Solo HTTP/1.1';

  @override
  String get bodyHint => 'Cuerpo de la solicitud';

  @override
  String get queryParams => 'Parámetros de consulta';

  @override
  String get cookies => 'Cookies';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Árbol';

  @override
  String get timing => 'Tiempos';

  @override
  String get connection => 'Conexión';

  @override
  String get overview => 'Resumen';

  @override
  String get request => 'Solicitud';

  @override
  String get response => 'Respuesta';

  @override
  String messages(int n) {
    return 'Mensajes ($n)';
  }

  @override
  String get copyUrl => 'Copiar URL';

  @override
  String get copyCurl => 'Copiar como cURL';

  @override
  String get saveHar => 'Guardar como HAR';

  @override
  String get curlBodyFile =>
      'cURL copiado. Guarde el cuerpo binario por separado como body.bin';

  @override
  String copied(String what) {
    return 'Copiado: $what';
  }

  @override
  String get protocol => 'Protocolo';

  @override
  String get status => 'Estado';

  @override
  String get state => 'Situación';

  @override
  String get error => 'Error';

  @override
  String get started => 'Inicio';

  @override
  String get duration => 'Duración';

  @override
  String get sent => 'Enviado';

  @override
  String get received => 'Recibido';

  @override
  String get contentType => 'Tipo de contenido';

  @override
  String get app => 'App';

  @override
  String get client => 'Cliente';

  @override
  String get server => 'Servidor';

  @override
  String get live => 'en curso';

  @override
  String get noTls => 'sin TLS';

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
      other: '$size caracteres',
      one: '$size carácter',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Mostrar el valor';

  @override
  String get hideValue => 'Ocultar el valor';

  @override
  String get copyValue => 'Copiar el valor';

  @override
  String get base64Text => 'Texto';

  @override
  String get base64Invalid => 'No es base64 válido';

  @override
  String get base64Binary => 'Datos binarios, en hex';

  @override
  String get base64Open => 'Decodificar base64';

  @override
  String get base64Pad => 'Relleno «=»';

  @override
  String get base64InBody => 'Base64 en el cuerpo';

  @override
  String get base64ShowInTree => 'Mostrar en árbol';

  @override
  String valueCopied(String name) {
    return 'Valor de $name copiado';
  }

  @override
  String get showMore => 'Mostrar más';

  @override
  String get showLess => 'Mostrar menos';

  @override
  String headers(int n) {
    return 'Encabezados ($n)';
  }

  @override
  String get body => 'Cuerpo';

  @override
  String get noBody => 'Sin cuerpo';

  @override
  String get waitingBody => 'Esperando el cuerpo…';

  @override
  String get pretty => 'Formato';

  @override
  String get text => 'Texto';

  @override
  String get allShort => 'TODO';

  @override
  String get analytics => 'Analítica';

  @override
  String get desktopTitle => 'Modo escritorio';

  @override
  String get desktopMode => 'Modo escritorio';

  @override
  String get desktopModeText =>
      'Las solicitudes también se muestran en un navegador de su ordenador, en una interfaz grande.';

  @override
  String get desktopWifi => 'Por Wi-Fi';

  @override
  String get desktopWifiText =>
      'Desactivado: solo por USB (adb). Activado: solo por Wi-Fi, desde un ordenador de la misma red, con el código.';

  @override
  String get desktopAutoOff => 'Desactivar si nadie lo usa en una hora';

  @override
  String get desktopAutoOffText =>
      'Una página cuenta mientras su pestaña del navegador está a la vista; una pestaña oculta o una ventana minimizada no.';

  @override
  String get desktopWaiting => 'Iniciando…';

  @override
  String get desktopWaitingWifi =>
      'Esperando Wi-Fi: el servidor empezará a escuchar en cuanto el teléfono se conecte a una red Wi-Fi.';

  @override
  String get desktopOffIdle => 'Desactivado: nadie lo usó durante una hora.';

  @override
  String desktopFailed(String e) {
    return 'El servidor no se inició: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'No se puede abrir el puerto en la dirección Wi-Fi; se reintentará automáticamente: $e';
  }

  @override
  String get desktopNoNotification =>
      'Las notificaciones de HttpSapsan están desactivadas: nada fuera de la app indica que el servidor está en marcha, y no se puede desactivar desde la notificación. Actívelas o desactive el modo escritorio cuando termine.';

  @override
  String get desktopCode => 'Código de acceso';

  @override
  String desktopRunning(String address, int sessions) {
    return 'En marcha en $address · navegadores con sesión: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Códigos incorrectos introducidos: $n. Si no fue usted, desactive «Por Wi-Fi» aquí.';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Códigos incorrectos introducidos: $n. Si no fue usted, desactive el modo escritorio: una app de este teléfono o alguien con acceso adb a él está probando códigos.';
  }

  @override
  String get desktopUsbTitle => 'Por USB';

  @override
  String get desktopUsbStep1 =>
      '1. Conecte el teléfono con la depuración USB activada.';

  @override
  String get desktopUsbStep2 => '2. En el ordenador, ejecute:';

  @override
  String get desktopUsbStep3 =>
      '3. Abra en el navegador e introduzca el código:';

  @override
  String get desktopWifiTitle => 'Por Wi-Fi';

  @override
  String get desktopWifiStep =>
      'Abra en un ordenador de la misma red e introduzca el código:';

  @override
  String get desktopWifiNote =>
      'La conexión está cifrada. El navegador avisará una vez de que no conoce el certificado del teléfono: continúe a la página.';

  @override
  String get desktopFingerprint =>
      'Para asegurarse de que nadie está en medio, compare la huella SHA-256 del certificado en el navegador con esta:';

  @override
  String get desktopSecurity =>
      'Cualquiera con el código ve el tráfico capturado, incluidas contraseñas y tokens. Cinco códigos incorrectos cambian el código y bloquean el acceso durante un tiempo. El servidor funciona mientras el interruptor esté activado, con o sin captura, y una notificación lo indica.';

  @override
  String desktopBar(String code, int port) {
    return 'Escritorio · código $code · puerto $port';
  }

  @override
  String get desktopBarWaiting => 'Escritorio · esperando Wi-Fi';

  @override
  String get minutes15 => '15 min';

  @override
  String get hour1 => '1 h';

  @override
  String get allTime => 'Todo';

  @override
  String get noDataInWindow => 'No hay solicitudes en este periodo.';

  @override
  String get requestsOverTime => 'Solicitudes en el tiempo';

  @override
  String peakAvg(int peak, String avg) {
    return 'Pico: $peak sol./min · Media: $avg sol./min';
  }

  @override
  String get statusDistribution => 'Distribución de estados HTTP';

  @override
  String get status2xx => '2xx Correcto';

  @override
  String get status3xx => '3xx Redirección / caché';

  @override
  String get status4xx => '4xx Error del cliente';

  @override
  String get status5xx => '5xx Error del servidor';

  @override
  String get statusErrors => 'Errores de conexión';

  @override
  String get latencyP50 => 'Latencia p50';

  @override
  String get latencyP95 => 'Latencia p95';

  @override
  String get latencyMax => 'Máximo';

  @override
  String get topEndpoints => 'Endpoints principales';

  @override
  String inListN(int n) {
    return 'En la lista: $n';
  }

  @override
  String userAppsN(int n) {
    return 'Usuario ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'Sistema ($n)';
  }

  @override
  String get systemBadge => 'Sistema';

  @override
  String get addedBadge => 'Añadida';

  @override
  String get chosenBadge => 'Elegida';

  @override
  String get searchInBody => 'Buscar en el cuerpo…';

  @override
  String get noMatches => 'Sin coincidencias';

  @override
  String get prevMatch => 'Coincidencia anterior';

  @override
  String get nextMatch => 'Coincidencia siguiente';

  @override
  String get clearSearch => 'Borrar la búsqueda';

  @override
  String get wrapLines => 'Ajustar líneas largas';

  @override
  String get highlightOffLarge =>
      'El cuerpo formateado es demasiado grande: se muestra sin resaltado';

  @override
  String get highlightAll => 'Resaltar todo';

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
  String get searchHostsHint => 'Buscar un dominio o endpoint…';

  @override
  String allHostsN(int n) {
    return 'Todos ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Descifrados ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Metadatos ($n)';
  }

  @override
  String get tunnelledBadge => 'Solo metadatos';

  @override
  String get trustYes => 'Contenido visible';

  @override
  String get trustYesText =>
      'Esta app acepta un certificado que usted instale. Con el certificado de HttpSapsan instalado, sus solicitudes se descifran. Los hosts con certificado fijado muestran solo metadatos.';

  @override
  String get trustPart => 'Contenido visible en algunos hosts';

  @override
  String trustPartText(String hosts) {
    return 'Esta app acepta un certificado instalado por usted solo para estos hosts:\n$hosts\n\nLos demás muestran solo metadatos.';
  }

  @override
  String get trustNoText =>
      'Esta app solo acepta los certificados del sistema, como la mayoría desde Android 7. Ve sus hosts, tamaños y tiempos, pero no el contenido. Si es su propia app, permita los certificados de usuario en su compilación de depuración.';

  @override
  String get trustMaybe => 'Solo se sabrá al probar';

  @override
  String get trustMaybeText =>
      'Esta app comprueba los certificados a su manera. HttpSapsan intenta descifrarla; un host que lo rechace pasa solo con metadatos.';

  @override
  String get hostRejectedNone =>
      'La app rechazó el certificado: lo más probable es que fije el suyo.';

  @override
  String get hostRejectedLogs =>
      'La app rechazó el certificado: Android 17 lo comprueba con más rigor. Instale el certificado otra vez.';

  @override
  String get hostRejectedMissing =>
      'El certificado no está instalado, así que el contenido no se descifra.';

  @override
  String get hostRejectedUserOnly =>
      'La app no confía en un certificado de usuario.';

  @override
  String get hostTunnelText => 'Solo metadatos: el contenido no se descifra.';

  @override
  String get endpointsShort => 'Endpoints';

  @override
  String get hideShort => 'Ocultar';

  @override
  String reqShort(int n) {
    return '$n sol.';
  }

  @override
  String get decoded => 'decodificado';

  @override
  String get truncated => 'truncado';

  @override
  String get copy => 'Copiar';

  @override
  String get cannotRenderImage => 'No se puede mostrar la imagen';

  @override
  String get noMessages => 'Aún no hay mensajes';

  @override
  String get notDecryptedTitle => 'Sin descifrar';

  @override
  String get protocolTlsTunnel => 'Túnel TLS';

  @override
  String get protocolTlsNotHttp => 'TLS (no HTTP)';

  @override
  String get noHttpTitleNotHttp => 'No es HTTP';

  @override
  String get noHttpTitleDecrypted => 'Descifrado, no es HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'Esta conexión TLS pasó sin descifrar, así que sus encabezados y su cuerpo no son visibles, solo los metadatos. El certificado está en el almacén del sistema, así que lo más probable es que la app fije certificados, o el host está en la lista de exclusión.';

  @override
  String get notDecryptedTunnelMissing =>
      'Esta conexión TLS pasó sin descifrar, así que sus encabezados y su cuerpo no son visibles, solo los metadatos. El certificado de HttpSapsan no está instalado en este teléfono, así que las apps no confían en él; el host también puede estar en la lista de exclusión.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'Esta conexión TLS pasó sin descifrar, así que sus encabezados y su cuerpo no son visibles, solo los metadatos. Normalmente la app no confía en un certificado de usuario; también puede fijar certificados, o el host está en la lista de exclusión.';

  @override
  String get notDecryptedTlsNotHttp =>
      'La conexión se descifró, pero no transporta HTTP (por ejemplo, notificaciones push o MQTT), así que no hay encabezados que mostrar. Si no se envió nada en ninguna dirección, la app la cerró justo después del handshake: algunas apps comprueban por sí mismas el certificado del servidor y se desconectan.';

  @override
  String get notDecryptedTcp =>
      'Es una conexión TCP simple, no HTTP: solo se registra su tamaño.';

  @override
  String flowErrorCertMissing(String r) {
    return 'La app rechazó el certificado de HttpSapsan$r: no está instalado en este teléfono, así que ninguna app confía en él. Instálelo en la pantalla Certificado. Ahora el host pasa sin descifrar, solo con metadatos.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'La app rechazó el certificado de HttpSapsan$r aunque está en el almacén del sistema: lo más probable es que fije certificados. Ahora el host pasa sin descifrar, solo con metadatos.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'La app rechazó el certificado de HttpSapsan$r: desde Android 17 no basta con el almacén del sistema. Instale el certificado otra vez y HttpSapsan añadirá lo que falta. De momento el host pasa sin descifrar, solo con metadatos.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'La app no confía en el certificado de HttpSapsan del almacén del usuario$r. Desde Android 7 la mayoría de las apps solo confían en certificados del sistema, salvo que permitan los de usuario; algunas además fijan certificados. Ahora el host pasa sin descifrar, solo con metadatos.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'La app cerró la conexión durante el handshake TLS$r sin rechazar el certificado. Los navegadores suelen cancelar así las solicitudes; si la app lo sigue haciendo con este host, el host pasará sin descifrar.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'No se puede conectar con el servidor:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Servidor de origen:$rest';
  }

  @override
  String get flowErrorTimeout => 'Tiempo de conexión agotado';

  @override
  String storeName(String n) {
    return 'Nombre en el almacén del sistema: $n';
  }

  @override
  String get userStore => 'Almacén del usuario';

  @override
  String get systemStore => 'Almacén del sistema';

  @override
  String get trustedYes => 'de confianza';

  @override
  String get trustedNo => 'no';

  @override
  String get certIntro =>
      'El certificado se generó en este teléfono; su clave nunca sale de él. Las apps solo se descifran a través de HttpSapsan cuando confían en este certificado.';

  @override
  String get withRoot => 'Con root (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Esperando a su gestor de root…';

  @override
  String get rootGranted =>
      'Acceso root concedido. El certificado va al almacén del sistema (todas las apps) y al del usuario (Chrome).';

  @override
  String get rootPresent =>
      'su está en este teléfono, pero HttpSapsan aún no tiene acceso root. Pulse el botón y permita HttpSapsan en su gestor de root.';

  @override
  String get rootDenied =>
      'No se concedió el acceso root: se rechazó, no hubo respuesta a tiempo o su no funciona en este dispositivo (como en los emuladores). Permita HttpSapsan en su gestor de root y vuelva a intentarlo.';

  @override
  String get rootMissing =>
      'No se encontró root. KernelSU y APatch ocultan su a las apps que no han permitido: primero permita HttpSapsan en el gestor de root. Con Magisk, quite HttpSapsan de la DenyList. Después pulse el botón.';

  @override
  String get rootStillMissing =>
      'Ningún gestor de root respondió: HttpSapsan no ve su. En KernelSU o APatch permita HttpSapsan en el gestor de root; en Magisk quítela de la DenyList. Después vuelva a intentarlo.';

  @override
  String get checkRootAgain => 'Comprobar de nuevo';

  @override
  String get rootLost =>
      'El acceso root ya no funciona: su ha desaparecido o rechaza HttpSapsan.';

  @override
  String get askRoot => 'Permitir acceso root';

  @override
  String get askRootAgain => 'Reintentar';

  @override
  String get iHaveRoot => 'Tengo root';

  @override
  String get rootNotGranted => 'No se concedió el acceso root.';

  @override
  String get rootAccess => 'Acceso root';

  @override
  String get rootStateGrantedCa =>
      'Concedido: el certificado se puede instalar en el almacén del sistema';

  @override
  String get rootStatePresentCa =>
      'Aún no solicitado: hace falta para instalar el certificado en el almacén del sistema';

  @override
  String get rootStateDenied =>
      'No concedido: permita HttpSapsan en su gestor de root';

  @override
  String get rootStateMissing =>
      'No encontrado. KernelSU, APatch: primero permita HttpSapsan en el gestor de root; Magisk: quítela de la DenyList';

  @override
  String get systemInstallTitle => 'Almacén del sistema';

  @override
  String get reinstall => 'Reinstalar';

  @override
  String get saveModuleShort => 'Módulo de Magisk';

  @override
  String get installNow => 'Instalar ahora';

  @override
  String get installNowHint =>
      'Se aplica de inmediato, incluso a las apps que ya están en ejecución. La copia del sistema dura hasta el reinicio; la del usuario se conserva.';

  @override
  String get installedUntilReboot => 'Instalado';

  @override
  String get removeCaQuestion => '¿Quitar el certificado?';

  @override
  String get removeCaText =>
      'Se quita de los almacenes del sistema y del usuario. El HTTPS de todas las apps deja de descifrarse hasta que lo vuelva a instalar.';

  @override
  String get removeShort => 'Quitar';

  @override
  String get removedCa => 'Certificado quitado';

  @override
  String moduleSaved(String p) {
    return 'Módulo guardado en $p. Instálelo en la app Magisk, KernelSU o APatch y reinicie.';
  }

  @override
  String get withoutRoot => 'Sin root';

  @override
  String get withoutRootText =>
      'Desde Android 7, las apps solo confían en certificados de usuario si lo habilitan (compilaciones depurables, apps que lo permiten, Chrome). Las demás apps muestran solo metadatos: hosts, tamaños y tiempos, sin el contenido.';

  @override
  String get userInstallSteps =>
      'En Ajustes: Seguridad (y privacidad) › Más ajustes de seguridad › Cifrado y credenciales › Instalar un certificado › Certificado de CA › Instalar de todos modos, y después elija el archivo de Download/HttpSapsan. Si la ruta es distinta, busque «Certificado de CA» en Ajustes.';

  @override
  String get stillRefuse => 'Apps que siguen rechazándolo';

  @override
  String get stillRefuseText =>
      'Las apps que fijan certificados rechazan incluso una CA del sistema. HttpSapsan lo detecta, pasa el host por un túnel sin descifrar para que la app siga funcionando y lo incluye en Ajustes › Hosts sin descifrar.';

  @override
  String get newCert => 'Crear un certificado nuevo';

  @override
  String get newCertQuestion => '¿Crear un certificado nuevo?';

  @override
  String get newCertText =>
      'El actual dejará de funcionar. Quítelo usted mismo en los ajustes de Android y después instale el nuevo.';

  @override
  String get newCertRootText =>
      'El actual dejará de funcionar y se retirará de los almacenes de certificados. Después instale el nuevo.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get leaveEditTitle => '¿Descartar los cambios?';

  @override
  String get leaveEditText => 'Lo que ha cambiado aquí no se ha guardado.';

  @override
  String get leaveEditStay => 'Seguir editando';

  @override
  String get leaveEditLeave => 'Descartar';

  @override
  String get makeNew => 'Crear nuevo';

  @override
  String get newCertDone => 'Certificado nuevo creado';

  @override
  String get searchApps => 'Buscar apps';

  @override
  String get debuggable => 'depurable';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Como en el teléfono';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeWarm => 'Oscuro cálido';

  @override
  String get themeDracula => 'Dracula';

  @override
  String get blur => 'Desenfoque';

  @override
  String get blurText =>
      'Lo que pasa bajo las barras se desenfoca. Desactívalo si el desplazamiento va a tirones';

  @override
  String get floating => 'Ventana flotante';

  @override
  String get holdNotify => 'Decidir en las notificaciones';

  @override
  String get holdNotifyText =>
      'Una solicitud retenida aparece sobre cualquier app con Dejar pasar, Descartar y Editar, en lugar de en la ventana flotante.';

  @override
  String get holdNotifyBlocked =>
      'Las notificaciones no pueden aparecer ahora: están desactivadas para HttpSapsan o está activado No molestar.';

  @override
  String get holdNotifyBlockedFloating =>
      'Mientras tanto se usa la ventana flotante.';

  @override
  String get floatingText =>
      'Si sale durante la captura, HttpSapsan sigue en una ventana pequeña con la lista de solicitudes en directo.';

  @override
  String get shrink => 'Reducir a ventana flotante';

  @override
  String get deleted => 'Eliminado';

  @override
  String get decryptHttps => 'Descifrar HTTPS';

  @override
  String get decryptHttpsText =>
      'Desactivado: cada conexión TLS solo se lista, no se abre';

  @override
  String get autoBypass => 'Excluir hosts que rechazan el certificado';

  @override
  String get autoBypassText =>
      'La app sigue funcionando; el host solo muestra metadatos';

  @override
  String get blockQuic => 'Bloquear QUIC (HTTP/3)';

  @override
  String get blockQuicText =>
      'Las apps vuelven a HTTP/2 sobre TCP, que se puede descifrar';

  @override
  String get privateDnsNote =>
      'DNS privado activado: algunos hosts pueden seguir cifrados';

  @override
  String get timeSend => 'Envío';

  @override
  String get timeWait => 'Espera del servidor';

  @override
  String get timeReceive => 'Recepción';

  @override
  String get connReused => 'La conexión ya estaba abierta';

  @override
  String get keepHistory => 'Guardar las solicitudes';

  @override
  String get keepHistoryText => 'Hasta 7 días, solo en este teléfono';

  @override
  String get insecure => 'Aceptar cualquier certificado de servidor';

  @override
  String get insecureText =>
      'Para servidores con certificado autofirmado. Oculta un MITM real.';

  @override
  String bodyLimit(int mb) {
    return 'Cuerpo guardado por solicitud: $mb MB';
  }

  @override
  String get undecryptedHosts => 'Hosts sin descifrar';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'En la lista: $n · Automáticos: $auto';
  }

  @override
  String get advancedSettings => 'Avanzado';

  @override
  String get insecureOn => 'Se acepta cualquier certificado de servidor';

  @override
  String get neverDecrypt => 'No descifrar nunca estos hosts';

  @override
  String get bypassHelper => 'Uno por línea; * coincide con cualquier cosa';

  @override
  String autoBypassed(int n) {
    return 'Hosts excluidos automáticamente ($n)';
  }

  @override
  String get autoBypassedText =>
      'Las apps rechazaron el certificado para estos hosts. La lista se mantiene hasta que se instale o cambie el certificado; restablézcala para volver a intentarlo ahora.';

  @override
  String get resetAll => 'Restablecer todo';

  @override
  String get done => 'Listo';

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
  String get saveAsFile => 'Guardar como archivo';

  @override
  String get bodyParts => 'Partes';

  @override
  String binaryBody(String size) {
    return 'Cuerpo binario, $size';
  }

  @override
  String get binaryBodySent =>
      'Se envía tal cual, byte a byte. Bórrelo para escribir un cuerpo de texto.';

  @override
  String savedTruncated(String p, String size) {
    return 'Guardado en $p. El cuerpo se truncó por el límite de tamaño: solo se guardaron los primeros $size.';
  }

  @override
  String get savePart => 'Guardar';

  @override
  String get bodyModeRaw => 'Sin procesar';

  @override
  String get bodyModeMultipart => 'Formulario (multipart)';

  @override
  String get pickFile => 'Elegir archivo';

  @override
  String get replaceFile => 'Reemplazar archivo';

  @override
  String get removeFile => 'Quitar archivo';

  @override
  String fileTooLarge(String size) {
    return 'El archivo supera $size: no se puede usar como cuerpo.';
  }

  @override
  String get fileReadFailed => 'No se pudo leer el archivo.';

  @override
  String get formTextField => 'Campo de texto';

  @override
  String get formFileField => 'Campo de archivo';

  @override
  String get formNoFile => 'Ningún archivo elegido';

  @override
  String get formUnnamedFile => 'Archivo sin nombre';

  @override
  String get formEmpty =>
      'Aún no hay campos. Añada un campo de texto o de archivo.';

  @override
  String get formRemoveField => 'Quitar campo';

  @override
  String get interceptTitle => 'Interceptación';

  @override
  String get interceptRulesMenu => 'Reglas de interceptación';

  @override
  String get interceptToggle => 'Interceptar';

  @override
  String get interceptOffText =>
      'Retener las solicitudes que cumplan las reglas hasta que decida aquí o en el navegador del ordenador';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Activada: $n reglas retienen solicitudes',
      one: 'Activada: $n regla retiene solicitudes',
      zero: 'Activada, pero ninguna regla retiene nada',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Retendrá desde la primera solicitud tras «Iniciar». «Detener» la desactiva.';

  @override
  String get interceptShieldTooltip => 'Interceptación activada';

  @override
  String get interceptNoDecider =>
      'La interceptación está activada, pero la ventana flotante y el modo escritorio no. En cuanto salga de HttpSapsan nadie podrá decidir, así que las solicitudes pasarán sin retenerse.';

  @override
  String get interceptOpenDesktop => 'Modo escritorio';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n solicitudes retenidas',
      one: '$n solicitud retenida',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Toque una solicitud para decidir o déjelas pasar todas sin cambios.';

  @override
  String get interceptReleaseAll => 'Dejar pasar todas';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n solicitudes enviadas',
      one: '$n solicitud enviada',
      zero: 'No había nada retenido',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'Las solicitudes retenidas aparecen arriba en «Tráfico». Déjelas pasar, edítelas o descártelas aquí, en la ventana flotante o en la página web del ordenador (modo escritorio). Solo se retienen mientras alguno de ellos está abierto.';

  @override
  String get interceptQuicNote =>
      'Mientras la interceptación está activada, QUIC (HTTP/3) se bloquea y las apps pasan a HTTP/2 o HTTP/1.1, que sí se pueden retener.';

  @override
  String get interceptRules => 'Reglas';

  @override
  String get interceptNoRules =>
      'Aún no hay reglas. Sin una regla que intercepte, no se retiene nada.';

  @override
  String get interceptAddRule => 'Añadir regla';

  @override
  String get interceptTimer => 'Tiempo para decidir';

  @override
  String interceptSeconds(int n) {
    return '$n s';
  }

  @override
  String get interceptTimerText =>
      'Las apps suelen esperar una respuesta de 10 a 30 segundos.';

  @override
  String get interceptAutoAction => 'Cuando se acaba el tiempo';

  @override
  String get interceptAutoForward => 'Dejar pasar sin cambios';

  @override
  String get interceptAutoSynthetic => 'Descartar con 502 Bad Gateway';

  @override
  String get interceptAutoSyntheticText =>
      'La app recibe un error de HttpSapsan y el servidor no recibe nada';

  @override
  String get interceptAutoAbort => 'Cerrar la conexión';

  @override
  String get interceptAutoAbortText =>
      'La app ve una conexión cortada y puede volver a enviar la solicitud';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'Se retienen como máximo $held solicitudes a la vez, $perAppHost por app y host, con cuerpos de hasta $mb MB. El resto pasa sin esperar.';
  }

  @override
  String get interceptNewRule => 'Nueva regla';

  @override
  String get interceptEditRule => 'Regla';

  @override
  String get interceptActionHold => 'Interceptar';

  @override
  String get interceptActionSkip => 'No interceptar';

  @override
  String get interceptActionHoldText =>
      'Las solicitudes que coinciden esperan su decisión.';

  @override
  String get interceptActionSkipText =>
      'Las solicitudes que coinciden nunca se retienen, digan lo que digan otras reglas.';

  @override
  String get interceptApp => 'App';

  @override
  String get interceptAnyApp => 'Cualquier app';

  @override
  String get interceptAppPackageHint => 'Paquete, p. ej. com.example.app';

  @override
  String get interceptAddPackage => 'Añadir paquete';

  @override
  String get interceptHost => 'Host';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Varios separados por comas. Vacío: cualquier host. *.example.com incluye los subdominios, pero no example.com.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'No es un host: $hosts. Escriba un nombre como api.example.com, sin https:// ni ruta; el puerto, tras dos puntos.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'No es un host: $hosts. Escriba un nombre como api.example.com, sin https:// ni ruta.';
  }

  @override
  String get interceptAnyHost => 'cualquier host';

  @override
  String get interceptPath => 'Ruta';

  @override
  String get interceptPathPrefix => 'Empieza por';

  @override
  String get interceptPathGlob => 'Máscara con *';

  @override
  String get interceptPathHelp =>
      'Vacío: cualquier ruta. El inicio se compara junto con los parámetros de la consulta.';

  @override
  String get interceptPathPrefixStar =>
      '«Empieza por» compara el texto tal cual, * incluido. Para una máscara elija «Máscara con *».';

  @override
  String get interceptMethods => 'Métodos';

  @override
  String get interceptAnyMethod => 'Ninguno elegido: cualquier método.';

  @override
  String get interceptHttpsOnly => 'Solo HTTPS';

  @override
  String get interceptHttpsOnlyText =>
      'Esta regla no retiene solicitudes por HTTP sin cifrar';

  @override
  String get interceptSave => 'Guardar';

  @override
  String get interceptDeleteRule => 'Eliminar regla';

  @override
  String get interceptRuleDeleted => 'Regla eliminada';

  @override
  String heldSection(int n) {
    return 'Retenidas ($n)';
  }

  @override
  String get heldBadge => 'Retenida';

  @override
  String get heldForward => 'Dejar pasar';

  @override
  String get heldDrop => 'Descartar';

  @override
  String get heldDropHint =>
      'Descartar: la app recibe 502 Bad Gateway y el servidor no recibe nada';

  @override
  String get heldEdit => 'Editar';

  @override
  String get heldEditForward => 'Editar y dejar pasar';

  @override
  String get heldForwardUnchanged => 'Dejar pasar sin cambios';

  @override
  String heldExtend(int n) {
    return '+$n s';
  }

  @override
  String get heldExtendHint =>
      'La app puede dejar de esperar antes: OkHttp suele esperar 10 s';

  @override
  String get heldSkipHost => 'No retener este host';

  @override
  String get heldSkipPath => 'No retener esta ruta';

  @override
  String get heldCopyToComposer => 'Abrir una copia en el editor';

  @override
  String get heldMore => 'Más acciones';

  @override
  String heldAutoForwardIn(int n) {
    return 'Pasará sola en $n s';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Se descartará sola en $n s';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'La conexión se cerrará en $n s';
  }

  @override
  String get heldSendAnyway => 'Enviar de todos modos';

  @override
  String get heldSendCopy => 'Enviar una copia';

  @override
  String get heldGoneText =>
      'La app dejó de esperar, así que la solicitud no llegó al servidor. HttpSapsan puede enviarla por su cuenta; la respuesta aparecerá en la lista.';

  @override
  String get heldTruncatedTitle => 'El cuerpo está recortado';

  @override
  String get heldTruncatedText =>
      'Solo se guardó el inicio del cuerpo (el límite de cuerpo en Ajustes) y la solicitud completa se fue con la app. El servidor recibirá el cuerpo recortado.';

  @override
  String get heldSendTruncated => 'Enviar recortado';

  @override
  String get heldOutcomeForwarded => 'Pasó sin cambios';

  @override
  String get heldOutcomeModified => 'Editada y enviada';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Descartada: la app recibió $status';
  }

  @override
  String get heldOutcomeAborted => 'Conexión cerrada';

  @override
  String get heldOutcomeAutoForwarded => 'Se acabó el tiempo: pasó sin cambios';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'Se acabó el tiempo: descartada, la app recibió $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'Se acabó el tiempo: conexión cerrada';

  @override
  String get heldOutcomeGone => 'La app ya no espera';

  @override
  String get heldOutcomeReleased => 'Pasó sin decisión';

  @override
  String get heldDecidedWeb => 'Decidido en la página web';

  @override
  String get heldDecidedPhone => 'Decidido en el teléfono';

  @override
  String heldInvalid(String error) {
    return 'No se aceptó: $error';
  }

  @override
  String get heldErrUrlSpaces =>
      'la dirección tiene espacios o caracteres de control';

  @override
  String get heldErrOnlyPath =>
      'solo se pueden cambiar la ruta y los parámetros: el esquema, el host y el puerto no cambian';

  @override
  String heldErrHeaderValue(String name) {
    return 'el valor del encabezado $name tiene un salto de línea o un carácter no permitido';
  }

  @override
  String get heldNotHeld => 'Esta solicitud ya no está retenida';

  @override
  String notJson(int line) {
    return 'Esto no es JSON: revise la línea $line.';
  }

  @override
  String get rowNoName => 'Sin nombre no se envía ni se guarda.';

  @override
  String get urlWrong =>
      'La dirección de la solicitud es incorrecta. Revísela.';

  @override
  String requestNotSent(String error) {
    return 'La solicitud no se envió: $error';
  }

  @override
  String get bodyNotSaved => 'No se pudo guardar el archivo.';

  @override
  String interceptReleaseFailed(String error) {
    return 'No se pudieron dejar pasar las solicitudes: $error';
  }

  @override
  String get heldEditsKept =>
      'Sus cambios no fueron con ella. Siguen aquí: puede enviarlos como copia.';

  @override
  String get collVarNameFixed =>
      'Las solicitudes usan este nombre. Se puede cambiar en las variables de la colección.';

  @override
  String heldRuleAdded(String what) {
    return 'Regla añadida: $what ya no se retiene';
  }

  @override
  String get icClientGone =>
      'La app dejó de esperar mientras la solicitud estaba retenida; no se envió';

  @override
  String get icRepeatAborted =>
      'Cancelada por HttpSapsan: la misma solicitud se canceló hace un momento';

  @override
  String get icStoppedBefore =>
      'La captura se detuvo antes de retener la solicitud; no se envió';

  @override
  String get icAborted =>
      'Cancelada por la retención de HttpSapsan: la solicitud no se envió';

  @override
  String get icStoppedHeld =>
      'La captura se detuvo mientras la solicitud estaba retenida; no se envió';

  @override
  String get mocksMenu => 'Mocks y reescrituras';

  @override
  String get mocksTitle => 'Mocks y reescrituras';

  @override
  String get mocksToggle => 'Mocks activados';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n reglas activas',
      one: '$n regla activa',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'Activados, pero ninguna regla está activa';

  @override
  String get mocksOffText => 'Desactivados: ninguna regla cambia nada';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mocks activados: $n reglas',
      one: 'Mocks activados: $n regla',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Responder en lugar del servidor o cambiar solicitudes y respuestas por sí solas, sin retenerlas';

  @override
  String get mocksStayOnNote =>
      'Las reglas funcionan solas y, a diferencia de la interceptación, siguen activas entre capturas. Desactívelas aquí al terminar.';

  @override
  String get mocksOrderNote =>
      'Las reglas se aplican en el orden de la lista: de cada tipo, la primera regla activa que coincide. Arrastre para reordenar.';

  @override
  String get mocksBypassNote =>
      'Las reglas no afectan al tráfico del propio HttpSapsan ni a los hosts que pasan sin descifrar (exclusión).';

  @override
  String get mocksRules => 'Reglas';

  @override
  String get mocksNoRules => 'Aún no hay reglas.';

  @override
  String get mockAddRule => 'Añadir regla';

  @override
  String get mockExport => 'Exportar reglas';

  @override
  String get mockImport => 'Importar reglas';

  @override
  String get mockResetHits => 'Reiniciar contadores';

  @override
  String get mockImportTitle => 'Importar reglas';

  @override
  String mockImportText(String name) {
    return '¿Añadir las reglas de $name tras las actuales o reemplazar con ellas todas las reglas?';
  }

  @override
  String get mockImportAppend => 'Añadir';

  @override
  String get mockImportReplace => 'Reemplazar todas';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n reglas importadas',
      one: '$n regla importada',
      zero: 'No se importó ninguna regla',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n reglas responden con archivos que no están en este teléfono. Están desactivadas: abra cada una y vuelva a elegir su archivo.',
      one:
          '$n regla responde con un archivo que no está en este teléfono. Está desactivada: ábrala y vuelva a elegir el archivo.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson =>
      'No es un archivo de reglas (se espera JSON).';

  @override
  String get mockGotIt => 'Aceptar';

  @override
  String get mockActionMock => 'Simular respuesta';

  @override
  String get mockActionMockText =>
      'HttpSapsan responde por sí mismo; no se llama al servidor.';

  @override
  String get mockActionRewriteResponse => 'Reescribir respuesta';

  @override
  String get mockActionRewriteResponseText =>
      'La solicitud va al servidor; su estado, encabezados o cuerpo cambian a la vuelta.';

  @override
  String get mockActionRewriteRequest => 'Reescribir solicitud';

  @override
  String get mockActionRewriteRequestText =>
      'El método, la ruta, los parámetros, los encabezados o el cuerpo cambian antes del envío.';

  @override
  String get mockNewRule => 'Nueva regla';

  @override
  String get mockEditRule => 'Editar regla';

  @override
  String get mockDeleteRule => 'Eliminar regla';

  @override
  String get mockRuleDeleted => 'Regla eliminada';

  @override
  String get mockDeleteTitle => '¿Eliminar la regla?';

  @override
  String mockDeleteFileText(String name) {
    return 'Su archivo de cuerpo $name se elimina con ella. No se puede deshacer.';
  }

  @override
  String mockRuleGone(int id) {
    return 'La regla #$id ya no existe';
  }

  @override
  String get mockName => 'Nombre';

  @override
  String get mockNameHint => 'Opcional, para la lista';

  @override
  String get mockMatchHeading => 'Qué solicitudes';

  @override
  String get mockQueryMatch => 'Parámetro de consulta';

  @override
  String get mockQueryMatchHelp =>
      'Opcional. Valor vacío: cualquier valor. * coincide con cualquier texto.';

  @override
  String get mockQueryNameNeeded => 'Escriba el nombre del parámetro.';

  @override
  String get mockMatchesAll =>
      'Sin app, host ni ruta: la regla se aplica a todas las solicitudes descifradas.';

  @override
  String get mockResponseHeading => 'Respuesta';

  @override
  String get mockRequestHeading => 'Solicitud';

  @override
  String get mockStatus => 'Estado';

  @override
  String get mockStatusKeep => 'Como llega del servidor';

  @override
  String get mockStatusHelpMock => 'De 200 a 599. Vacío: 200.';

  @override
  String get mockStatusHelpRewrite =>
      'De 200 a 599. Vacío: se mantiene el estado del servidor.';

  @override
  String get mockStatusRange => 'Un estado de 200 a 599.';

  @override
  String get mockMethod => 'Método';

  @override
  String get mockKeep => 'Sin cambios';

  @override
  String get mockMethodInvalid => 'Método no válido.';

  @override
  String get mockNewPath => 'Ruta';

  @override
  String get mockNewPathHelp =>
      'Una ruta nueva desde /, sin parámetros. Vacío: sin cambios.';

  @override
  String get mockNewPathInvalid =>
      'Empiece por /, sin ?, #, espacios, comillas, llaves, < > [ ] | \\ ^ ` ni caracteres no latinos (codifíquelos con %).';

  @override
  String get mockQueryOps => 'Parámetros de consulta';

  @override
  String get mockHeaders => 'Encabezados';

  @override
  String get mockHeaderOps => 'Cambios de encabezados';

  @override
  String get mockHeadersHelp =>
      'Content-Length se calcula a partir del cuerpo. Sin Content-Type, el tipo se detecta por el texto o el archivo.';

  @override
  String get mockHttpsOnlyText =>
      'Las solicitudes por HTTP sin cifrar no coinciden con esta regla';

  @override
  String get mockResponseBodyHint => 'Cuerpo de la respuesta';

  @override
  String get mockAddHeader => 'Añadir encabezado';

  @override
  String get mockAddParam => 'Añadir parámetro';

  @override
  String get mockRemoveRow => 'Quitar';

  @override
  String get mockOpSet => 'Fijar';

  @override
  String get mockOpAdd => 'Añadir';

  @override
  String get mockOpRemove => 'Quitar';

  @override
  String mockHeaderInvalid(String name) {
    return 'No es un nombre de encabezado: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return 'HttpSapsan fija $name; no se puede cambiar.';
  }

  @override
  String get mockValueBreak => 'El valor no puede tener saltos de línea.';

  @override
  String get mockQueryInvalid =>
      'Un parámetro no puede tener caracteres de control.';

  @override
  String get mockBodyNone => 'Vacío';

  @override
  String get mockBodyInline => 'Texto';

  @override
  String get mockBodyFile => 'Archivo';

  @override
  String get mockBodyFindReplace => 'Buscar y reemplazar';

  @override
  String get mockBodyNoneHelp => 'La respuesta no tiene cuerpo.';

  @override
  String get mockBodyKeepHelp => 'El cuerpo va tal cual.';

  @override
  String mockInlineHelp(String size) {
    return '$size de 1 MB. Para un cuerpo mayor, elija Archivo.';
  }

  @override
  String get mockInlineTooLarge =>
      'Más de 1 MB: elija Archivo para un cuerpo tan grande.';

  @override
  String mockBodyBinary(String size) {
    return 'Cuerpo binario, $size';
  }

  @override
  String get mockClear => 'Borrar';

  @override
  String get mockFileNone => 'Ningún archivo elegido';

  @override
  String get mockPickFile => 'Elegir archivo';

  @override
  String get mockReplaceFile => 'Elegir otro';

  @override
  String get mockFileHelp =>
      'Hasta 100 MB. El archivo se copia en HttpSapsan, así que la regla sigue funcionando aunque se borre el original. Se envía desde el disco, no desde la memoria.';

  @override
  String get mockFileTooLarge => 'El archivo supera los 100 MB.';

  @override
  String get mockFilesFull =>
      'Los archivos de cuerpo ya ocupan 1 GB. Primero elimine reglas con archivos.';

  @override
  String mockFileFailed(String error) {
    return 'No se pudo copiar el archivo: $error';
  }

  @override
  String get mockFind => 'Buscar';

  @override
  String get mockReplaceWith => 'Reemplazar por';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Ignorar mayúsculas';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 insertan los grupos encontrados.';

  @override
  String get mockAddPair => 'Añadir par';

  @override
  String get mockFindEmpty => 'Escriba el texto que desea buscar.';

  @override
  String mockTooManyPairs(int n) {
    return 'Como máximo $n pares.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Los pares se aplican en orden al cuerpo descomprimido (gzip, br y otros) de hasta 16 MB; el resultado va sin comprimir. Si no se encuentra nada, el cuerpo va como estaba.';

  @override
  String get mockDelay => 'Retraso';

  @override
  String get mockNoDelay => 'Ninguno';

  @override
  String get mockDelayHelp => 'Retiene la respuesta hasta 60 s: una red lenta.';

  @override
  String get mockWarnSwitchOff =>
      'Los mocks están desactivados: la regla se guarda, pero no hace nada hasta activarlos.';

  @override
  String get mockWarnOwnApp =>
      'El tráfico del propio HttpSapsan nunca se modifica: esta regla nunca se aplica.';

  @override
  String get mockWarnNotCaptured =>
      'Ninguna de las apps de la regla se está capturando: solo se aplicará cuando se capture alguna.';

  @override
  String mockWarnBypass(String hosts) {
    return 'En algunas apps o en todas, estos hosts pasan sin descifrar (exclusión), así que la regla no se aplica ahí: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Aplicada $n veces',
      one: 'Aplicada una vez',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Aún no se ha aplicado';

  @override
  String mockShadowed(String name) {
    return 'Sin efecto: «$name» se aplica antes a las mismas solicitudes';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Sin efecto: el mock «$name» responde a estas solicitudes';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n encabezados',
      one: '$n encabezado',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n parámetros',
      one: '$n parámetro',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Usar el tipo del archivo: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n reemplazos',
      one: '$n reemplazo',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'sin cuerpo';

  @override
  String mockBodyInlineSize(String size) {
    return 'cuerpo $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'archivo $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'retraso $time';
  }

  @override
  String get mockTag => 'Mock';

  @override
  String get rewrittenTag => 'Reescrita';

  @override
  String get mockFromResponse => 'Crear mock con esta respuesta';

  @override
  String get mockFromRequest => 'Crear mock';

  @override
  String get mockTraceTitle => 'Reglas de mocks';

  @override
  String mockTraceAnswered(String rule) {
    return 'Respondió la regla $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Respuesta reescrita por la regla $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Solicitud reescrita por la regla $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'El servidor respondió $status';
  }

  @override
  String get mockTraceBodyChanged => 'El cuerpo se modificó.';

  @override
  String mockTraceDelay(String time) {
    return 'Retenida $time';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'La regla $rule coincidió, pero se omitió: $reason';
  }

  @override
  String get mockTraceOriginalRequest => 'Solicitud tal como la envió la app';

  @override
  String get mockTraceOriginalHeaders =>
      'Encabezados tal como los envió el servidor';

  @override
  String get mockSkipTooLarge => 'el cuerpo supera los 16 MB';

  @override
  String get mockSkipSlow => 'el cuerpo llegó demasiado lento';

  @override
  String get mockSkipStreaming => 'un flujo (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'el cuerpo no se puede descomprimir';

  @override
  String get mockSkipFileMissing => 'falta el archivo de cuerpo';

  @override
  String get mockSkipClientBody => 'no se pudo leer el cuerpo de la solicitud';

  @override
  String get mockErrFileMissing =>
      'Falta el archivo de cuerpo; vuelva a elegirlo.';

  @override
  String get mockErrNoFlow => 'La solicitud ya no está en la lista.';

  @override
  String get mockErrNoResponse => 'La solicitud no tiene respuesta que copiar.';

  @override
  String get mockErrNotEnded => 'La respuesta aún no ha terminado.';

  @override
  String get mockErrTruncated =>
      'El cuerpo de la respuesta se cortó en el límite de captura, así que no se puede copiar entero.';

  @override
  String get mockErrUndecodable =>
      'El cuerpo de la respuesta no se puede descomprimir.';

  @override
  String mockErrRegex(String detail) {
    return 'Expresión regular no válida: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'Como máximo $n reglas.';
  }

  @override
  String get mockSkipBadUrl => 'no se pudo formar la nueva URL';

  @override
  String get mockErrReplaceLong =>
      'Un texto de búsqueda o de reemplazo supera los 64 KB.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Los cuerpos de texto de todas las reglas ocupan juntos más de $max MB. Guarde los grandes como archivos.';
  }

  @override
  String get welcomeTitle => '¡Le damos la bienvenida a HttpSapsan!';

  @override
  String get welcomeAll => 'Adónde se conectan';

  @override
  String get welcomeAllText =>
      'Elija una app y verá con qué servidores habla, cuándo y cuántos datos mueve.';

  @override
  String get welcomeContentText =>
      'Normalmente va cifrado. Para leer el contenido hace falta un certificado, y le enseñamos a instalarlo.';

  @override
  String get welcomeMetaText =>
      'Algunas apps no confían en un certificado así. Su contenido no se abrirá, pero verá sus conexiones igualmente.';

  @override
  String get welcomeRootText => 'Con root serán muchas menos.';

  @override
  String get welcomeVpn => 'Sus datos se quedan con usted';

  @override
  String get welcomeVpnText =>
      'Para ver el tráfico, HttpSapsan activa una VPN en este mismo teléfono. Solo pasan por ella las apps que elija, y solo después de pulsar Iniciar. HttpSapsan lee y registra su tráfico y lo reenvía a sus servidores. Lo capturado no se envía al desarrollador de HttpSapsan. El registro se queda en el teléfono y solo llega a un ordenador si usted activa el modo escritorio.';

  @override
  String get agree => 'Acepto';

  @override
  String get caSave => 'Guarde el certificado';

  @override
  String get caInstall => 'Instálelo en Ajustes';

  @override
  String get caPick =>
      'Al final elija el archivo guardado en Download/HttpSapsan. Cuando vuelva, esta pantalla se actualizará sola.';

  @override
  String caOtherPath(String label) {
    return '¿No aparece? Busque «$label» en Ajustes.';
  }

  @override
  String get caNeedsLock =>
      'Este teléfono no tiene bloqueo de pantalla. Android puede pedirle que lo configure antes.';

  @override
  String get caUserDone =>
      'Se descifran los navegadores, sus compilaciones debug y otras apps que aceptan este certificado. El resto aparece como «solo metadatos».';

  @override
  String get caInstallTitle => 'Instalar el certificado';

  @override
  String get oldCaTitle => 'Elimine el certificado antiguo';

  @override
  String oldCaText(String name) {
    return '«$name» ya no sirve, pero sigue entre los certificados de usuario. Ábralos y elimínelo.';
  }

  @override
  String get openCerts => 'Abrir certificados';

  @override
  String get ownApp => 'Su propia app';

  @override
  String get ownAppText =>
      'Permita certificados de usuario en su compilación debug y sus peticiones se descifrarán sin root. La compilación release no cambia.';

  @override
  String get ownAppHave =>
      'Si la app ya tiene este archivo, añada solo el bloque debug-overrides.';

  @override
  String get ownAppPins =>
      'Si la app fija certificados en el código (CertificatePinner de OkHttp), desactívelo en la compilación debug.';

  @override
  String get ownAppFlutter =>
      'Flutter: Dart no lee este archivo. Incluya el certificado guardado en la compilación debug y páselo a SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'Cómo permitirlo';

  @override
  String get firefoxSteps =>
      'En Firefox, abra Ajustes, Acerca de Firefox, toque el logotipo cinco veces y active «Use third party CA certificates» en los ajustes secretos.';

  @override
  String get newRequest => 'Nueva solicitud';

  @override
  String get urlNeeded => 'Escriba la dirección de la solicitud.';

  @override
  String get importCurl => 'Importar cURL';

  @override
  String get curlImported => 'La solicitud se rellenó desde cURL.';

  @override
  String curlIgnored(String options) {
    return 'No se ha tenido en cuenta: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Vuelva a elegir en el teléfono: $files.';
  }

  @override
  String get curlReplaces => 'Se reemplazará lo que hay ahora.';

  @override
  String get curlNotCurl => 'Esto no es un comando curl.';

  @override
  String get curlNoUrl => 'El comando no tiene dirección.';

  @override
  String get curlUnclosedQuote =>
      'Falta cerrar unas comillas en el comando: quizá se copió solo una parte.';

  @override
  String get curlFill => 'Rellenar';

  @override
  String get collections => 'Colecciones';

  @override
  String get collEmptyTitle => 'Aún no hay colecciones';

  @override
  String get collEmptyText =>
      'Guarde aquí solicitudes para volver a enviarlas o importe una colección de Postman.';

  @override
  String get collNew => 'Nueva colección';

  @override
  String get collName => 'Nombre de la colección';

  @override
  String get collImport => 'Importar';

  @override
  String get collExport => 'Exportar para Postman';

  @override
  String get collRename => 'Cambiar nombre';

  @override
  String get collCreate => 'Crear';

  @override
  String collDeleteTitle(String name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'La colección con $n solicitudes se eliminará del teléfono. No se puede deshacer.',
      one:
          'La colección con $n solicitud se eliminará del teléfono. No se puede deshacer.',
      zero:
          'La colección vacía se eliminará del teléfono. No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'La carpeta con $n solicitudes se eliminará de la colección. No se puede deshacer.',
      one:
          'La carpeta con $n solicitud se eliminará de la colección. No se puede deshacer.',
      zero: 'La carpeta vacía se eliminará de la colección. No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'La solicitud se eliminará de la colección. No se puede deshacer.';

  @override
  String collImported(String name, String requests) {
    return 'Importada «$name»: $requests';
  }

  @override
  String get collNoRequests =>
      'Aún no hay solicitudes. Mantenga pulsada una solicitud en el tráfico y elija «Guardar en una colección».';

  @override
  String get collSaveTo => 'Guardar en una colección';

  @override
  String collSavedTo(String name) {
    return 'Guardado en «$name»';
  }

  @override
  String collSavedNoBody(String name) {
    return 'Guardado en «$name» sin el cuerpo: no se registró completo';
  }

  @override
  String collAlreadyIn(String name) {
    return '«$name» ya tiene esta solicitud';
  }

  @override
  String collAllIn(String name) {
    return '«$name» ya tiene todas estas solicitudes';
  }

  @override
  String collNoBodyN(int n) {
    return 'sin cuerpo completo: $n';
  }

  @override
  String get collFlowGone => 'La solicitud ya no está entre las capturadas.';

  @override
  String get collFiles =>
      'Los archivos no se guardan en una colección de Postman: elíjalos de nuevo antes de enviar.';

  @override
  String get collSaved => 'Guardado';

  @override
  String get collVars => 'Variables';

  @override
  String collVarsPick(String name) {
    return 'Lo marcado se convierte en variables de «$name». Los valores ya se han tomado de las solicitudes.';
  }

  @override
  String get collVarsOffer => 'Sugeridas';

  @override
  String get collVarsMore => 'Se pueden añadir';

  @override
  String collVarsSave(int n) {
    return 'Guardar, variables: $n';
  }

  @override
  String get collVarsNone => 'Sin variables';

  @override
  String collVarInUrl(String name) {
    return '$name en la URL';
  }

  @override
  String get collVarUpdate => 'se actualizará';

  @override
  String get collVarOld =>
      'La colección tiene otro valor, se sustituirá por este.';

  @override
  String get collVarBefore => 'Antes y después';

  @override
  String get collVarSkip => 'No convertir';

  @override
  String get collVarTaken => 'Ese nombre ya existe';

  @override
  String get collVarBadName => 'El nombre no puede llevar llaves';

  @override
  String collVarsHint(String example) {
    return 'Escriba $example en una solicitud y el valor se pondrá al enviarla.';
  }

  @override
  String get collVarsEmpty => 'Aún no hay variables';

  @override
  String get collVarAdd => 'Añadir variable';

  @override
  String get collVarsFresh =>
      '¿Ha caducado un token? Guarde el host en esta colección otra vez o pegue aquí el nuevo valor: cambiará en todas las solicitudes.';

  @override
  String collVarDeleteText(int n) {
    return 'Solicitudes que no se enviarán sin ella: $n';
  }

  @override
  String get collVarOff => 'desactivada';

  @override
  String get collVarOn => 'Activada';

  @override
  String get collExportTitle => '¿Exportar también los valores?';

  @override
  String get collExportText =>
      'Las variables pueden contener tokens y claves. Lo escrito en las propias solicitudes va al archivo tal cual.';

  @override
  String get collExportWith => 'Con los valores';

  @override
  String get collExportEmpty => 'Sin los valores';

  @override
  String collSavedVarsN(int n) {
    return 'variables: $n';
  }

  @override
  String get collErrGone => 'La colección ya no existe.';

  @override
  String get collErrItemGone => 'Este elemento ya no está en la colección.';

  @override
  String collErrTooMany(int n) {
    return 'Puede haber como máximo $n colecciones. Elimine una primero.';
  }

  @override
  String collNoValue(String names) {
    return 'Sin valor para: $names';
  }

  @override
  String get collErrUrl => 'La URL debe empezar por http:// o https://';

  @override
  String get collErrNotJson =>
      'No es un archivo de colección (se espera JSON).';

  @override
  String get collErrFormat =>
      'No es una colección de Postman en formato v2.1 o v2.0.';

  @override
  String get collErrComplex =>
      'El archivo de la colección está dañado o es demasiado complejo.';

  @override
  String get collErrStorage =>
      'No se pudo escribir en el almacenamiento del teléfono. Compruebe si hay espacio libre.';

  @override
  String collErrTooLarge(int mb) {
    return 'Una colección puede ocupar como máximo $mb MB.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'Una colección puede tener como máximo $n carpetas y solicitudes.';
  }

  @override
  String get welcomeIntro => 'Aquí ve qué hablan sus apps con internet.';

  @override
  String get welcomeContent => 'Qué envían';

  @override
  String get welcomeMeta => 'Qué puede quedar cerrado';

  @override
  String get certInstall => 'Instalar el certificado';

  @override
  String get certWhy => 'Para qué sirve el certificado';

  @override
  String get certWhyText =>
      'Las apps cifran casi todo lo que envían. Con este certificado HttpSapsan puede mostrarle el contenido, no solo las direcciones. Se ha creado en su teléfono y su clave nunca sale de él.';

  @override
  String get certByRoot => 'Instalar con root';

  @override
  String get certByHand => 'Instalar a mano';

  @override
  String get certNext => 'Siguiente';

  @override
  String get certSaveText =>
      'El archivo aparecerá en la carpeta Download/HttpSapsan. En el siguiente paso lo elegirá en los ajustes del teléfono.';

  @override
  String certPickFile(String name) {
    return 'Elija el archivo $name';
  }

  @override
  String get certNotYet =>
      'El certificado aún no está. Abra los ajustes otra vez y siga todos los pasos hasta el final.';

  @override
  String get certDone => 'Listo, el certificado está instalado';

  @override
  String get certDoneUser =>
      'Ya puede leer el contenido de los navegadores y de otras apps que confían en este certificado. De las demás verá la dirección, la hora y el tamaño.';

  @override
  String get certDoneSystem =>
      'Ya puede leer el contenido de la mayoría de las apps. Al reiniciar el teléfono habrá que instalar el certificado otra vez. Para evitarlo, guarde el módulo de Magisk en la pantalla Certificado.';

  @override
  String get findings => 'Hallazgos de seguridad';

  @override
  String get findingsText =>
      'Busca fugas y puntos débiles en las solicitudes capturadas. Nada sale del teléfono.';

  @override
  String get findingsNone => 'No se encontró nada';

  @override
  String get findingsNoneText =>
      'Aquí aparecerán las fugas y los puntos débiles de las solicitudes capturadas.';

  @override
  String get findingsHigh => 'Altos';

  @override
  String get findingsMedium => 'Medios';

  @override
  String get findingsLow => 'Bajos';

  @override
  String get findingsFalse => 'Falsos';

  @override
  String get findingsSaveFalse => 'Guardar los falsos en un archivo';

  @override
  String get findingsNoFalse => 'Aún no hay hallazgos marcados como falsos';

  @override
  String get findingsOpen => 'Abiertos';

  @override
  String get findingsConfirmed => 'Confirmados';

  @override
  String get findingsNoOpen => 'No hay hallazgos abiertos';

  @override
  String get findingsNoOpenText => 'Los nuevos aparecerán aquí.';

  @override
  String get findingsNoConfirmed => 'Aún no hay hallazgos confirmados';

  @override
  String get findingsNoConfirmedText =>
      'Abra un hallazgo y toque «Confirmado» si el problema es real.';

  @override
  String get findingsNoFalseText =>
      'Abra un hallazgo y toque «Falso» si no hay ningún problema.';

  @override
  String get finding => 'Hallazgo';

  @override
  String get findingCheck => 'comprobar';

  @override
  String get findingConfirmed => 'Confirmado';

  @override
  String get findingFalse => 'Falso';

  @override
  String get findingWhy => 'Por qué importa';

  @override
  String get findingFix => 'Cómo corregirlo';

  @override
  String get findingRequests => 'Solicitudes con este hallazgo';

  @override
  String get findingSave => 'Guardar';

  @override
  String get findingSaved => 'Guardado';

  @override
  String get findingSavedText =>
      'Guardado con su solicitud. Seguirá en «Hallazgos guardados» aunque elimine el tráfico.';

  @override
  String get findingsSaved => 'Hallazgos guardados';

  @override
  String get findingsSavedNone => 'No hay hallazgos guardados';

  @override
  String get findingsSavedNoneText =>
      'Abra un hallazgo y toque «Guardar». Seguirá aquí aunque ya no estén su solicitud, su host o su aplicación.';

  @override
  String get findingUnsaveTitle => '¿Eliminar el hallazgo guardado?';

  @override
  String get findingUnsaveText =>
      'También se eliminarán las solicitudes guardadas con él.';

  @override
  String get findingRequestHeader => 'Encabezado de la solicitud';

  @override
  String get findingResponseHeader => 'Encabezado de la respuesta';

  @override
  String get riskHigh => 'Alto';

  @override
  String get riskMedium => 'Medio';

  @override
  String get riskLow => 'Bajo';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n altos',
      one: '$n alto',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n medios',
      one: '$n medio',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n bajos',
      one: '$n bajo',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'La app envía una clave secreta de $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Clave secreta de $name en una respuesta';
  }

  @override
  String get fdSecretWhy =>
      'Quien vea este tráfico puede tomar la clave y actuar en nombre del servicio: leer sus datos o gastar su dinero.';

  @override
  String get fdSecretFix =>
      'Revoque la clave, emita una nueva y guárdela solo en el servidor.';

  @override
  String fdTokenElsewhere(String host) {
    return 'El token de $host va a otro sitio';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Quien reciba el token puede entrar como el usuario.';

  @override
  String get fdTokenElsewhereFix =>
      'Envíe el token solo al servidor que lo emitió.';

  @override
  String get fdPasswordUrl => 'Contraseña en la URL';

  @override
  String get fdPasswordUrlWhy =>
      'Las URL quedan en los registros del servidor, y la contraseña con ellas.';

  @override
  String get fdPasswordUrlFix =>
      'Envíe la contraseña en el cuerpo de una solicitud POST.';

  @override
  String get fdTokenUrl => 'Token de acceso en la URL';

  @override
  String get fdTokenUrlWhy =>
      'Las URL quedan en registros e historiales. Quien las lea allí entra en la cuenta.';

  @override
  String get fdTokenUrlFix => 'Envíe el token en el encabezado Authorization.';

  @override
  String get fdCleartextLogin => 'Inicio de sesión sin cifrar';

  @override
  String get fdCleartextLoginWhy =>
      'Cualquiera en la misma red Wi-Fi ve la contraseña o la sesión y puede entrar como el usuario.';

  @override
  String get fdCleartext => 'Solicitudes sin cifrar';

  @override
  String get fdCleartextWhy =>
      'Cualquiera en la misma red Wi-Fi puede leerlas y cambiarlas.';

  @override
  String get fdPersonalClear => 'Datos personales sin cifrar';

  @override
  String get fdPersonalClearWhy =>
      'Cualquiera en la misma red Wi-Fi puede leer el teléfono, el nombre o la fecha de nacimiento del usuario.';

  @override
  String get rulesTitle => 'Reglas de seguridad';

  @override
  String get rulesBuiltin => 'Reglas integradas';

  @override
  String get rulesBuiltinNote =>
      'Con estas reglas trabaja el analizador. Toque una para verla completa. No se pueden editar, pero puede desactivarlas o crear la suya a partir de cualquiera.';

  @override
  String get ruleNotReported => 'Nivel bajo: desactivada hasta que la actives.';

  @override
  String get rulesSearchHint => 'Nombre, id, patrón o campo';

  @override
  String get ruleDeleted => 'Regla eliminada';

  @override
  String get ruleMakeOwn => 'Crear la mía a partir de ella';

  @override
  String get rulesNone => 'Aún no hay reglas';

  @override
  String get rulesNoneText =>
      'Añada una regla o importe un conjunto compartido para revisar el tráfico con sus patrones.';

  @override
  String get ruleAdd => 'Añadir regla';

  @override
  String get ruleEdit => 'Editar regla';

  @override
  String get ruleTitleLabel => 'Título del hallazgo';

  @override
  String get ruleLevel => 'Nivel';

  @override
  String get rulePatternKind => 'Coincidencia';

  @override
  String get ruleContains => 'Contiene';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Ignorar mayúsculas';

  @override
  String get ruleWhere => 'Dónde buscar';

  @override
  String get ruleWhereHint => 'Déjelo vacío para buscar en todo.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'Cabeceras de petición';

  @override
  String get ruleWhereReqBody => 'Cuerpo de petición';

  @override
  String get ruleWhereRespHeader => 'Cabeceras de respuesta';

  @override
  String get ruleWhereRespBody => 'Cuerpo de respuesta';

  @override
  String get ruleHost => 'Host (opcional)';

  @override
  String get ruleMethod => 'Método (opcional)';

  @override
  String get ruleWhyLabel => 'Por qué importa (opcional)';

  @override
  String get ruleFixLabel => 'Cómo solucionarlo (opcional)';

  @override
  String get ruleDelete => 'Eliminar';

  @override
  String get ruleNeedsPattern => 'Una regla necesita título y patrón';

  @override
  String get regexGroupUnclosed => 'El paréntesis ( no está cerrado';

  @override
  String get regexGroupUnopened => 'Sobra un paréntesis )';

  @override
  String get regexClassUnclosed => 'El corchete [ no está cerrado';

  @override
  String get regexNothingToRepeat => 'No hay nada antes que repetir';

  @override
  String get regexLookAround => '(?=…), (?!…) y (?<=…) no se admiten';

  @override
  String get regexBackReference =>
      'Las referencias a grupos, como \\1, no se admiten';

  @override
  String get regexEscape => 'Secuencia desconocida después de \\';

  @override
  String get regexTooBig => 'El patrón es demasiado grande';

  @override
  String regexBad(String reason) {
    return 'Error en la regex: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, carácter $n';
  }

  @override
  String get rulesMine => 'Mis reglas';

  @override
  String rulesOnN(int n) {
    return 'Activas ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Inactivas ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return '$on de $n activas';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n de $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Mostrar más ($n)';
  }

  @override
  String get rulesSort => 'Ordenar';

  @override
  String get rulesSortId => 'Por número';

  @override
  String get rulesSortName => 'Por nombre';

  @override
  String get rulesSortLevel => 'Primero nivel alto';

  @override
  String ruleBasedOn(String id) {
    return 'Basada en $id';
  }

  @override
  String get ruleBasedOnText =>
      'La comprobación es la misma que en la regla integrada, con sus condiciones. El título, el nivel, el host, el método y las listas de abajo son suyos.';

  @override
  String get ruleWordsHint =>
      'Separadas por comas. Vacío: como en la regla integrada.';

  @override
  String get ruleNeedsTitle => 'Una regla necesita título';

  @override
  String ruleBuiltinOn(String id) {
    return '$id sigue activa y encontrará lo mismo';
  }

  @override
  String get ruleTurnOff => 'Desactivar';

  @override
  String get rulesImport => 'Importar';

  @override
  String get rulesExport => 'Exportar';

  @override
  String get rulesBadFile => 'Ese archivo no es una lista de reglas';

  @override
  String get settingsRules => 'Reglas de seguridad';

  @override
  String get settingsRulesText =>
      'Sus reglas y las de la comunidad para revisar el tráfico';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n reglas añadidas',
      one: '$n regla añadida',
      zero: 'Sin reglas nuevas',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Pase a HTTPS y desactive HTTP sin cifrar en la app.';

  @override
  String get fdJwtUnsigned => 'Token sin firma';

  @override
  String fdJwtGuessable(String key) {
    return 'Token con una clave fácil de adivinar: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Cualquiera puede crear un token así para cualquier usuario y entrar con él.';

  @override
  String get fdJwtForgeFix =>
      'Firme los tokens con una clave larga y aleatoria y rechace los que no tengan firma.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'El token es válido $n días',
      one: 'El token es válido $n día',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'El token nunca caduca';

  @override
  String get fdJwtLongWhy =>
      'Un token robado seguirá funcionando todo ese tiempo.';

  @override
  String get fdJwtLongFix =>
      'Emita tokens de minutos u horas y renuévelos con un refresh token.';

  @override
  String get fdPasswordAnswer => 'Contraseña en una respuesta';

  @override
  String get fdPasswordAnswerWhy =>
      'El servidor nunca debería devolver una contraseña, ni siquiera como hash: un hash se puede descifrar.';

  @override
  String get fdPasswordAnswerFix => 'Quite este campo de la respuesta.';

  @override
  String fdClientTrusted(String field) {
    return 'La app decide «$field» por sí misma';
  }

  @override
  String get fdClientTrustedWhy =>
      'Si el servidor se lo cree, cualquiera puede poner su propio valor. Cámbielo en la solicitud y mire qué hace el servidor.';

  @override
  String get fdClientTrustedFix =>
      'Calcule el valor en el servidor e ignore el que llega.';

  @override
  String fdObjectId(String name) {
    return 'Acceso por número: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Si el servidor no comprueba el dueño, otro número abre datos ajenos. Pruébelo con dos cuentas suyas.';

  @override
  String get fdObjectIdFix =>
      'Compruebe en el servidor que el registro es del usuario.';

  @override
  String fdSharedLogin(String login) {
    return 'Un mismo usuario para todos: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'La app inicia sesión con su propia cuenta. Cualquiera puede sacar esta contraseña de la app y usar el servidor en su nombre.';

  @override
  String get fdSharedLoginFix =>
      'Quite la contraseña de la app, cámbiela en el servidor y dé acceso a cada usuario por separado.';

  @override
  String get fdUrlPhone => 'Número de teléfono en la URL';

  @override
  String get fdUrlEmail => 'Correo en la URL';

  @override
  String get fdUrlPersonWhy =>
      'Las URL quedan en los registros de servidores y proxies, y es fácil poner otro número o correo. Compruebe con dos cuentas suyas qué responde el servidor.';

  @override
  String get fdUrlPersonFix =>
      'Envíelo en el cuerpo de la petición y compruebe en el servidor quién pregunta.';

  @override
  String get fdLookupPhone => 'Se busca a una persona por teléfono';

  @override
  String get fdLookupEmail => 'Se busca a una persona por correo';

  @override
  String get fdLookupWhy =>
      'Si el servidor responde a cualquier número o correo, se pueden reunir datos ajenos probando. Pruébelo con dos cuentas suyas.';

  @override
  String get fdLookupFix =>
      'Devuelva solo los datos del usuario que inició sesión.';

  @override
  String fdServerError(String what) {
    return 'El error revela detalles internos: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Muestra cómo están hechos el código y la base de datos, y eso facilita un ataque.';

  @override
  String get fdServerErrorFix =>
      'Responda con un mensaje general y deje los detalles en el registro del servidor.';

  @override
  String get fdDatabase => 'Dirección de la base de datos con su contraseña';

  @override
  String get fdDatabaseWhy =>
      'Quien la vea puede entrar en la base de datos y leer o cambiar todo, si está abierta a internet.';

  @override
  String get fdDatabaseFix =>
      'Cambie la contraseña, guarde la dirección solo en el servidor y cierre la base de datos a conexiones externas.';

  @override
  String fdServerFile(String what) {
    return 'El servidor entrega un archivo propio: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Los archivos del servidor no son para los usuarios. Uno así suele significar que se pueden leer otros, también con contraseñas.';

  @override
  String get fdServerFileFix =>
      'No forme rutas de archivos con lo que envía la app y compruebe que el código se ejecute y no se envíe como texto.';

  @override
  String get fdJavaObject => 'La app envía un objeto Java';

  @override
  String get fdJavaObjectWhy =>
      'Si el servidor lo desempaqueta sin comprobarlo, un objeto modificado puede hacer que ejecute código ajeno.';

  @override
  String get fdJavaObjectFix =>
      'Envíe datos simples, como JSON. Si necesita objetos Java, permita solo clases conocidas.';

  @override
  String get fdInternal => 'Dirección interna en una respuesta';

  @override
  String get fdInternalWhy =>
      'Muestra cómo está hecha la red detrás del servidor.';

  @override
  String get fdInternalFix => 'Entregue solo direcciones públicas.';

  @override
  String fdVersion(String version) {
    return 'El servidor dice su versión: $version';
  }

  @override
  String get fdVersionWhy =>
      'Los fallos conocidos de esa versión son fáciles de encontrar.';

  @override
  String get fdVersionFix =>
      'Oculte la versión en la configuración del servidor.';

  @override
  String get fdCard => 'Número de tarjeta completo en una respuesta';

  @override
  String get fdCardWhy =>
      'Quien reciba la respuesta recibe el número de la tarjeta.';

  @override
  String get fdCardFix => 'Envíe solo los últimos cuatro dígitos.';

  @override
  String get fdTrackerEmail => 'El correo electrónico va a analítica';

  @override
  String get fdTrackerPhone => 'El número de teléfono va a analítica';

  @override
  String get fdTrackerLocation => 'La ubicación va a analítica';

  @override
  String get fdTrackerIban => 'El número de cuenta bancaria va a analítica';

  @override
  String get fdTrackerWhy =>
      'Otra empresa recibe datos personales del usuario, a menudo sin que lo sepa.';

  @override
  String get fdTrackerFix =>
      'No los envíe o use un identificador aleatorio en su lugar.';

  @override
  String get steps => 'Pasos';

  @override
  String get stepsEmptyTitle => 'Aún no hay pasos';

  @override
  String get stepsEmptyText =>
      'Active las imágenes de la pantalla en el Resumen, pulse Iniciar y use la app. Cada paso muestra la pantalla y las solicitudes de ese momento.';

  @override
  String stepN(int n) {
    return 'Paso $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n solicitudes',
      one: '$n solicitud',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'Antes';

  @override
  String get stepAfter => 'Después';

  @override
  String stepBackgroundN(int n) {
    return 'En segundo plano: $n';
  }

  @override
  String stepMoreN(int n) {
    return '$n más';
  }

  @override
  String get pictureProtected => 'La app no permite grabar esta pantalla';

  @override
  String get pictureHidden => 'La app no estaba en la pantalla';

  @override
  String get pictureStopped => 'La grabación ya había terminado';

  @override
  String get pictureGone => 'Eliminada para liberar espacio';

  @override
  String get filmScreen => 'Imágenes de la pantalla';

  @override
  String get filmTitle => '¿Qué había en la pantalla?';

  @override
  String get filmText =>
      'Cuando la app envía solicitudes, HttpSapsan toma una imagen de la pantalla antes de ellas y otra después de las respuestas. Las imágenes se quedan en este teléfono.';

  @override
  String get filmOneApp =>
      'Android preguntará qué compartir. Elija una sola app: así no saldrán en las imágenes ni notificaciones ni otras apps.';

  @override
  String get filmWhole =>
      'Se graba toda la pantalla, con las notificaciones y otras apps. Mientras tanto, la ventana flotante no aparece.';

  @override
  String get filmEnded =>
      'La grabación de la pantalla terminó, la captura continúa. Actívela de nuevo para obtener más imágenes.';

  @override
  String get filmContinue => 'Continuar';

  @override
  String get stepOnScreen => 'Qué había en la pantalla';

  @override
  String stepsSelectedN(int n) {
    return 'Seleccionados: $n';
  }

  @override
  String get stepsSelectAll => 'Seleccionar todo';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '¿Eliminar $n pasos?',
      one: '¿Eliminar $n paso?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'Las imágenes también se eliminan. Las solicitudes siguen en la lista.';

  @override
  String get report => 'Informe';

  @override
  String get reportReview =>
      'Todo lo que se ve en estas imágenes irá al informe. Tape lo que otros no deban ver o quite la imagen.';

  @override
  String get reportHide => 'Ocultar tokens y contraseñas';

  @override
  String get reportHideOn =>
      'Los nombres, las direcciones y otros datos personales de las solicitudes se quedan como están.';

  @override
  String get reportHideOff =>
      'Quien abra el informe verá los tokens y las contraseñas, y podría entrar en la cuenta.';

  @override
  String get reportBodies => 'Cuerpos de solicitudes y respuestas';

  @override
  String get reportPaint => 'Tapar';

  @override
  String get reportPaintHint =>
      'Dibuje un rectángulo sobre lo que otros no deban ver. Mueva y amplíe con dos dedos.';

  @override
  String get reportTakeOut => 'Quitar la imagen';

  @override
  String get reportPutBack => 'Restaurar';

  @override
  String get reportTakenOut => 'Imagen quitada';

  @override
  String get reportSave => 'Guardar';

  @override
  String get reportShare => 'Compartir';

  @override
  String get reportHidden => 'oculto';

  @override
  String reportCut(String size) {
    return 'Solo se muestra el principio, $size en total';
  }

  @override
  String get reportNoteHidden =>
      'Los tokens, las contraseñas y las cookies están ocultos. El mismo número indica el mismo valor.';

  @override
  String get reportNoteTime =>
      'Las imágenes y las solicitudes se relacionan solo por el tiempo: no es seguro que las enviara justo esta pantalla.';
}
