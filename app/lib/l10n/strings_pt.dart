// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class StringsPt extends Strings {
  StringsPt([String locale = 'pt']) : super(locale);

  @override
  String get searchHint => 'Host, caminho, status, app';

  @override
  String get clear => 'Limpar';

  @override
  String get certificate => 'Certificado';

  @override
  String get appsToCapture => 'Apps para capturar';

  @override
  String get settings => 'Configurações';

  @override
  String get exportHar => 'Exportar tudo como HAR';

  @override
  String get certMissing =>
      'O certificado do HttpSapsan não está instalado, então o HTTPS continua criptografado.';

  @override
  String get address => 'Endereço';

  @override
  String get copyAddress => 'Copiar endereço';

  @override
  String get deleteRequest => 'Excluir requisição';

  @override
  String get analyticsFilters => 'Filtros da análise';

  @override
  String get exitAgain => 'Volte atrás mais uma vez para sair';

  @override
  String get addAppsShort => 'Adicionar apps';

  @override
  String get waitingTitle => 'Aguardando tráfego';

  @override
  String get waitingText =>
      'Abra um dos apps escolhidos ou atualize uma página nele.';

  @override
  String get emptyOverviewTitle => 'Visão geral da sessão';

  @override
  String get emptyOverviewText =>
      'O estado da captura e os contadores de requisições, hosts e tráfego aparecerão aqui.';

  @override
  String get emptyTrafficTitle => 'Requisições';

  @override
  String get emptyTrafficText =>
      'Todas as requisições dos apps escolhidos aparecerão aqui: método, caminho, status e tempo.';

  @override
  String get emptyHostsTitle => 'Hosts';

  @override
  String get emptyHostsText =>
      'Os servidores com que os apps se comunicam aparecerão aqui, com seus endpoints, métodos e status.';

  @override
  String get emptyAnalyticsTitle => 'Análise';

  @override
  String get emptyAnalyticsText =>
      'Requisições ao longo do tempo, principais endpoints, status e latência aparecerão aqui.';

  @override
  String get close => 'Fechar';

  @override
  String get certUserOnlyShort => 'Nem todo app é descriptografado';

  @override
  String get certUserOnly =>
      'Certificado no repositório do usuário: navegadores e apps que permitem isso são descriptografados, os outros apps mostram só metadados.';

  @override
  String get setUp => 'Configurar';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get waiting => 'Aguardando tráfego…';

  @override
  String get start => 'Iniciar';

  @override
  String get stop => 'Parar';

  @override
  String savedTo(String p) {
    return 'Salvo em $p';
  }

  @override
  String get wholePhone => 'Celular inteiro';

  @override
  String get wholePhoneTitle => 'Todo o tráfego do celular';

  @override
  String get wholePhoneNote =>
      'Só metadados para apps que não confiam no certificado.';

  @override
  String get wholePhoneConfirmTitle => 'Capturar o celular inteiro?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Os apps escolhidos ($n) saem da lista.';
  }

  @override
  String get pickScopeHint =>
      'Para iniciar, escolha os apps para capturar ou o celular inteiro.';

  @override
  String get noScope => 'Nada selecionado';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n apps selecionados',
      one: '$n app selecionado',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Escolher';

  @override
  String get addApps => 'Adicionar apps';

  @override
  String get addAppsHint =>
      'Escolha os apps cujo tráfego você quer ver, ou o celular inteiro.';

  @override
  String get selectedApps => 'Apps para capturar';

  @override
  String get addApp => 'Adicionar um app';

  @override
  String appRemoved(String app) {
    return '$app removido da lista';
  }

  @override
  String get lastAppTitle => 'Parar a captura?';

  @override
  String get lastAppText =>
      'Sem nada escolhido, não há o que capturar, então a captura para.';

  @override
  String get stopCapture => 'Parar captura';

  @override
  String get undo => 'Desfazer';

  @override
  String hostRemoved(String host) {
    return '$host removido com as requisições';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$app removido da lista com $n requisições',
      one: '$app removido da lista com $n requisição',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Filtros de hosts';

  @override
  String get hostsFilterApps => 'Apps';

  @override
  String get hostsFilterStatusHint =>
      'Hosts com pelo menos uma requisição assim';

  @override
  String get deleteShownHosts => 'Excluir os hosts exibidos';

  @override
  String get deleteShownHostsTitle => 'Excluir os hosts exibidos?';

  @override
  String get deleteShownFlows => 'Excluir as requisições exibidas';

  @override
  String get deleteShownFlowsTitle => 'Excluir as requisições exibidas?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições serão excluídas.',
      one: '$n requisição será excluída.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Limpar tudo?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return '$hosts e $requests serão excluídos.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'As requisições fixadas ficam: $pinned.';
  }

  @override
  String get swipeToRemove => 'Deslize um app para o lado para removê-lo';

  @override
  String get vpnDenied => 'A permissão de VPN não foi concedida';

  @override
  String get vpnFailed => 'Não foi possível criar a interface VPN';

  @override
  String get vpnNoApps =>
      'Nenhum dos apps escolhidos está mais neste telefone. Escolha os apps de novo.';

  @override
  String get navOverview => 'Visão geral';

  @override
  String get navTraffic => 'Tráfego';

  @override
  String get notCapturingTitle => 'Sem captura';

  @override
  String get capturingTitle => 'Capturando';

  @override
  String get certStateMissing =>
      'Certificado não instalado: o HTTPS continua criptografado';

  @override
  String get change => 'Alterar';

  @override
  String get capturedRequests => 'Requisições capturadas';

  @override
  String perMinute(int n) {
    return '+$n req/min';
  }

  @override
  String get uniqueHosts => 'Hosts únicos';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted descriptografados · $metadata só metadados';
  }

  @override
  String get uploaded => 'Enviado';

  @override
  String get uploadedText => 'Dos apps para os servidores';

  @override
  String get downloaded => 'Recebido';

  @override
  String get downloadedText => 'Dos servidores para os apps';

  @override
  String viewAll(String n) {
    return 'Ver tudo ($n)';
  }

  @override
  String get selectApps => 'Selecionar apps';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Só metadados: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff =>
      'A descriptografia está desativada nas Configurações.';

  @override
  String get metadataOnlyNoteMissing => 'O certificado não está instalado.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Os apps desses hosts não confiam em um certificado do usuário, ou os hosts estão na lista de exclusão.';

  @override
  String get metadataOnlyNoteNone =>
      'Os apps desses hosts provavelmente fazem pinning de certificados, ou os hosts estão na lista de exclusão.';

  @override
  String get show => 'Mostrar';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições',
      one: '$n requisição',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Filtros';

  @override
  String get apply => 'Aplicar';

  @override
  String get lawfulUse =>
      'Use o HttpSapsan apenas com aplicações e serviços que lhe pertençam ou que tenha permissão para testar.';

  @override
  String get supportDev => 'Apoiar o desenvolvimento';

  @override
  String get supportDevText => 'Doar para novas funções e correções';

  @override
  String get updateAsk => 'Verificar novas versões?';

  @override
  String get updateAskText =>
      'Uma vez por hora, o HttpSapsan vai perguntar ao GitHub qual é a versão mais recente. O que você captura fica no celular.';

  @override
  String get updateAskYes => 'Verificar';

  @override
  String get updateAskNo => 'Não, obrigado';

  @override
  String updateOut(String version) {
    return 'Saiu a versão $version';
  }

  @override
  String get updatesSetting => 'Verificar automaticamente';

  @override
  String get updatesSettingText => 'Uma vez por hora, no GitHub.';

  @override
  String versionTitle(String version) {
    return 'Versão $version';
  }

  @override
  String get versionCheck => 'Verificar atualizações';

  @override
  String get versionChecking => 'Verificando atualizações…';

  @override
  String get versionLatest => 'Você tem a versão mais recente';

  @override
  String get versionCheckedNow => 'Verificado agora mesmo';

  @override
  String get versionNoAnswer => 'O GitHub não respondeu. Tente mais tarde';

  @override
  String get updates => 'Atualizações';

  @override
  String versionIsLatest(String version) {
    return 'Versão $version, a mais recente';
  }

  @override
  String versionChecked(String when) {
    return 'Verificado: $when';
  }

  @override
  String versionMine(String version) {
    return 'Você tem a $version';
  }

  @override
  String get updateNow => 'Atualizar';

  @override
  String get updateDownload => 'Baixar';

  @override
  String get updateInBrowser =>
      'O APK é baixado no navegador. Abra o arquivo para instalar a nova versão. Seus dados são mantidos.';

  @override
  String get whatsNew => 'Novidades';

  @override
  String get updateStops => 'A atualização interrompe a captura';

  @override
  String get noLinkApp => 'Nenhum app pode abrir este link';

  @override
  String get licences => 'Licenças de terceiros';

  @override
  String get licencesText => 'Componentes do núcleo e pacotes Flutter e Dart';

  @override
  String get resetFilters => 'Redefinir';

  @override
  String get fStatus => 'Status';

  @override
  String get fMethod => 'Método';

  @override
  String get fType => 'Conteúdo';

  @override
  String get fErrors => 'Erros';

  @override
  String get fOther => 'Outros';

  @override
  String get fImages => 'Imagens';

  @override
  String get fText => 'Texto';

  @override
  String get onlyPinned => 'Só fixadas';

  @override
  String get hideTunnels => 'Ocultar não descriptografadas';

  @override
  String get pinned => 'Fixada';

  @override
  String get pin => 'Fixar';

  @override
  String get unpin => 'Desafixar';

  @override
  String get replay => 'Repetir';

  @override
  String get editAndSend => 'Editar e enviar';

  @override
  String get replayTimes => 'Repetir várias vezes';

  @override
  String get replayCountTitle => 'Quantas vezes repetir';

  @override
  String get replayCustom => 'Personalizado';

  @override
  String get replayCustomTitle => 'Número de repetições';

  @override
  String replayProgress(int done, int total) {
    return 'A repetir… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Repetido $ok/$total';
  }

  @override
  String get onlyThisApp => 'Só este app';

  @override
  String get onlyThisHost => 'Só este host';

  @override
  String get delete => 'Excluir';

  @override
  String get replayTag => 'repetição';

  @override
  String get sending => 'Enviando…';

  @override
  String shown(int a, int b) {
    return '$a de $b';
  }

  @override
  String get scope => 'Hosts selecionados';

  @override
  String get scopeOnly => 'Capturar só hosts selecionados';

  @override
  String scopeOnlyChip(int n) {
    return 'Só hosts selecionados: $n';
  }

  @override
  String get scopeOnlyText =>
      'Os outros hosts passam direto: não são descriptografados nem listados.';

  @override
  String get onlyScopeView => 'Mostrar só hosts selecionados';

  @override
  String get addToScope => 'Adicionar aos hosts selecionados';

  @override
  String addedToScope(String h) {
    return '$h adicionado aos hosts selecionados';
  }

  @override
  String get hosts => 'Hosts';

  @override
  String get searchHosts => 'Pesquisar hosts';

  @override
  String get scopeEmpty =>
      'Nada selecionado: todos os hosts são exibidos e capturados.';

  @override
  String get hostsHint => 'Marque os hosts com que você trabalha.';

  @override
  String get pipOffTitle => 'A janela flutuante está desativada';

  @override
  String get pipOffText =>
      'O picture-in-picture está desativado para o HttpSapsan nas configurações do Android, então o app não pode virar uma janela flutuante durante a captura.';

  @override
  String get notNow => 'Agora não';

  @override
  String get openSettings => 'Abrir configurações';

  @override
  String get noHostsYet =>
      'Nenhum host capturado ainda: inicie a captura e abra o app.';

  @override
  String get composer => 'Requisição';

  @override
  String get send => 'Enviar';

  @override
  String get params => 'Parâmetros';

  @override
  String get addRow => 'Adicionar';

  @override
  String get name => 'Nome';

  @override
  String get value => 'Valor';

  @override
  String get formatJson => 'Formatar JSON';

  @override
  String get http1Only => 'Só HTTP/1.1';

  @override
  String get bodyHint => 'Corpo da requisição';

  @override
  String get queryParams => 'Parâmetros de consulta';

  @override
  String get cookies => 'Cookies';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Árvore';

  @override
  String get timing => 'Tempos';

  @override
  String get connection => 'Conexão';

  @override
  String get overview => 'Visão geral';

  @override
  String get request => 'Requisição';

  @override
  String get response => 'Resposta';

  @override
  String messages(int n) {
    return 'Mensagens ($n)';
  }

  @override
  String get copyUrl => 'Copiar URL';

  @override
  String get copyCurl => 'Copiar como cURL';

  @override
  String get saveHar => 'Salvar como HAR';

  @override
  String get curlBodyFile =>
      'cURL copiado. Salve o corpo binário à parte como body.bin';

  @override
  String copied(String what) {
    return 'Copiado: $what';
  }

  @override
  String get protocol => 'Protocolo';

  @override
  String get status => 'Status';

  @override
  String get state => 'Estado';

  @override
  String get error => 'Erro';

  @override
  String get started => 'Início';

  @override
  String get duration => 'Duração';

  @override
  String get sent => 'Enviado';

  @override
  String get received => 'Recebido';

  @override
  String get contentType => 'Tipo de conteúdo';

  @override
  String get app => 'App';

  @override
  String get client => 'Cliente';

  @override
  String get server => 'Servidor';

  @override
  String get live => 'ao vivo';

  @override
  String get noTls => 'sem TLS';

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
      one: '$size caractere',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Mostrar o valor';

  @override
  String get hideValue => 'Ocultar o valor';

  @override
  String get copyValue => 'Copiar o valor';

  @override
  String get base64Text => 'Texto';

  @override
  String get base64Invalid => 'Base64 inválido';

  @override
  String get base64Binary => 'Dados binários, em hex';

  @override
  String get base64Open => 'Descodificar base64';

  @override
  String get base64Pad => 'Preenchimento «=»';

  @override
  String get base64InBody => 'Base64 no corpo';

  @override
  String get base64ShowInTree => 'Mostrar na árvore';

  @override
  String valueCopied(String name) {
    return 'Valor de $name copiado';
  }

  @override
  String get showMore => 'Mostrar mais';

  @override
  String get showLess => 'Mostrar menos';

  @override
  String headers(int n) {
    return 'Cabeçalhos ($n)';
  }

  @override
  String get body => 'Corpo';

  @override
  String get noBody => 'Sem corpo';

  @override
  String get waitingBody => 'Aguardando o corpo…';

  @override
  String get pretty => 'Formatado';

  @override
  String get text => 'Texto';

  @override
  String get allShort => 'TUDO';

  @override
  String get analytics => 'Análise';

  @override
  String get desktopTitle => 'Modo desktop';

  @override
  String get desktopMode => 'Modo desktop';

  @override
  String get desktopModeText =>
      'As requisições também aparecem em um navegador no seu computador, em uma interface maior.';

  @override
  String get desktopWifi => 'Por Wi-Fi';

  @override
  String get desktopWifiText =>
      'Desativado: só por USB (adb). Ativado: só por Wi-Fi, de um computador na mesma rede, com o código.';

  @override
  String get desktopAutoOff => 'Desativar se ninguém usar por uma hora';

  @override
  String get desktopAutoOffText =>
      'Uma página conta enquanto a guia do navegador está visível; uma guia oculta ou uma janela minimizada não conta.';

  @override
  String get desktopWaiting => 'Iniciando…';

  @override
  String get desktopWaitingWifi =>
      'Aguardando Wi-Fi: o servidor começa a escutar assim que o celular se conectar a uma rede Wi-Fi.';

  @override
  String get desktopOffIdle => 'Desativado: ninguém usou por uma hora.';

  @override
  String desktopFailed(String e) {
    return 'O servidor não iniciou: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Não foi possível abrir a porta no endereço Wi-Fi, tentando de novo automaticamente: $e';
  }

  @override
  String get desktopNoNotification =>
      'As notificações do HttpSapsan estão desativadas: nada fora do app mostra que o servidor está rodando, e não dá para desligá-lo pela notificação. Ative as notificações ou desative o modo desktop quando terminar.';

  @override
  String get desktopCode => 'Código de login';

  @override
  String desktopRunning(String address, int sessions) {
    return 'Rodando em $address · navegadores conectados: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Códigos errados digitados: $n. Se não foi você, desative \"Por Wi-Fi\" aqui.';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Códigos errados digitados: $n. Se não foi você, desative o modo desktop: um app neste celular ou alguém com acesso adb a ele está testando códigos.';
  }

  @override
  String get desktopUsbTitle => 'Por USB';

  @override
  String get desktopUsbStep1 =>
      '1. Conecte o celular com a depuração USB ativada.';

  @override
  String get desktopUsbStep2 => '2. No computador, execute:';

  @override
  String get desktopUsbStep3 => '3. Abra no navegador e digite o código:';

  @override
  String get desktopWifiTitle => 'Por Wi-Fi';

  @override
  String get desktopWifiStep =>
      'Abra em um computador na mesma rede e digite o código:';

  @override
  String get desktopWifiNote =>
      'A conexão é criptografada. O navegador avisará uma vez que não conhece o certificado do celular: continue para a página.';

  @override
  String get desktopFingerprint =>
      'Para ter certeza de que ninguém está no meio, compare a impressão digital SHA-256 do certificado no navegador com esta:';

  @override
  String get desktopSecurity =>
      'Quem tiver o código vê o tráfego capturado, incluindo senhas e tokens. Cinco códigos errados trocam o código e bloqueiam o login por um tempo. O servidor roda enquanto a chave estiver ativada, com ou sem captura, e uma notificação mostra isso.';

  @override
  String desktopBar(String code, int port) {
    return 'Desktop · código $code · porta $port';
  }

  @override
  String get desktopBarWaiting => 'Desktop · aguardando Wi-Fi';

  @override
  String get minutes15 => '15 min';

  @override
  String get hour1 => '1 h';

  @override
  String get allTime => 'Tudo';

  @override
  String get noDataInWindow => 'Nenhuma requisição neste período.';

  @override
  String get requestsOverTime => 'Requisições ao longo do tempo';

  @override
  String peakAvg(int peak, String avg) {
    return 'Pico: $peak req/min · Média: $avg req/min';
  }

  @override
  String get statusDistribution => 'Distribuição de status HTTP';

  @override
  String get status2xx => '2xx Sucesso';

  @override
  String get status3xx => '3xx Redirecionamento / cache';

  @override
  String get status4xx => '4xx Erro do cliente';

  @override
  String get status5xx => '5xx Erro do servidor';

  @override
  String get statusErrors => 'Erros de conexão';

  @override
  String get latencyP50 => 'Latência p50';

  @override
  String get latencyP95 => 'Latência p95';

  @override
  String get latencyMax => 'Máx.';

  @override
  String get topEndpoints => 'Principais endpoints';

  @override
  String inListN(int n) {
    return 'Na lista: $n';
  }

  @override
  String userAppsN(int n) {
    return 'Usuário ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'Sistema ($n)';
  }

  @override
  String get systemBadge => 'Sistema';

  @override
  String get addedBadge => 'Adicionado';

  @override
  String get chosenBadge => 'Escolhido';

  @override
  String get searchInBody => 'Pesquisar no corpo…';

  @override
  String get noMatches => 'Nenhum resultado';

  @override
  String get prevMatch => 'Resultado anterior';

  @override
  String get nextMatch => 'Próximo resultado';

  @override
  String get clearSearch => 'Limpar a pesquisa';

  @override
  String get wrapLines => 'Quebrar linhas longas';

  @override
  String get highlightOffLarge =>
      'O corpo formatado é grande demais: exibido sem destaque';

  @override
  String get highlightAll => 'Destacar tudo';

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
  String get searchHostsHint => 'Pesquisar domínio ou endpoint…';

  @override
  String allHostsN(int n) {
    return 'Todos ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Descriptografados ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Metadados ($n)';
  }

  @override
  String get tunnelledBadge => 'Só metadados';

  @override
  String get trustYes => 'Conteúdo visível';

  @override
  String get trustYesText =>
      'Este app aceita um certificado que você instala. Com o certificado do HttpSapsan instalado, as requisições dele são descriptografadas. Hosts com pinning mostram só metadados.';

  @override
  String get trustPart => 'Conteúdo visível em alguns hosts';

  @override
  String trustPartText(String hosts) {
    return 'Este app aceita um certificado instalado por você só para estes hosts:\n$hosts\n\nOs outros mostram só metadados.';
  }

  @override
  String get trustNoText =>
      'Este app aceita só os certificados do sistema, como a maioria desde o Android 7. Você vê os hosts, tamanhos e tempos, mas não o conteúdo. Se o app for seu, permita certificados do usuário no build de depuração.';

  @override
  String get trustMaybe => 'Só tentando para saber';

  @override
  String get trustMaybeText =>
      'Este app verifica certificados do jeito dele. O HttpSapsan tenta descriptografar; um host que recusar passa só com metadados.';

  @override
  String get hostRejectedNone =>
      'O app rejeitou o certificado: provavelmente ele fixa o próprio.';

  @override
  String get hostRejectedLogs =>
      'O app rejeitou o certificado: o Android 17 o verifica com mais rigor. Instale o certificado de novo.';

  @override
  String get hostRejectedMissing =>
      'O certificado não está instalado, por isso o conteúdo não é descriptografado.';

  @override
  String get hostRejectedUserOnly =>
      'O app não confia em um certificado de usuário.';

  @override
  String get hostTunnelText =>
      'Só metadados: o conteúdo não é descriptografado.';

  @override
  String get endpointsShort => 'Endpoints';

  @override
  String get hideShort => 'Ocultar';

  @override
  String reqShort(int n) {
    return '$n req.';
  }

  @override
  String get decoded => 'decodificado';

  @override
  String get truncated => 'truncado';

  @override
  String get copy => 'Copiar';

  @override
  String get cannotRenderImage => 'Não foi possível exibir a imagem';

  @override
  String get noMessages => 'Nenhuma mensagem ainda';

  @override
  String get notDecryptedTitle => 'Não descriptografado';

  @override
  String get protocolTlsTunnel => 'Túnel TLS';

  @override
  String get protocolTlsNotHttp => 'TLS (não HTTP)';

  @override
  String get noHttpTitleNotHttp => 'Não é HTTP';

  @override
  String get noHttpTitleDecrypted => 'Descriptografado, não é HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'Esta conexão TLS passou sem descriptografia, então os cabeçalhos e o corpo não ficam visíveis, só os metadados. O certificado está no repositório do sistema, então provavelmente o app faz pinning de certificados, ou o host está na lista de exclusão.';

  @override
  String get notDecryptedTunnelMissing =>
      'Esta conexão TLS passou sem descriptografia, então os cabeçalhos e o corpo não ficam visíveis, só os metadados. O certificado do HttpSapsan não está instalado neste celular, então os apps não confiam nele; o host também pode estar na lista de exclusão.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'Esta conexão TLS passou sem descriptografia, então os cabeçalhos e o corpo não ficam visíveis, só os metadados. Normalmente o app não confia em um certificado do usuário; ele também pode fazer pinning de certificados, ou o host está na lista de exclusão.';

  @override
  String get notDecryptedTlsNotHttp =>
      'A conexão foi descriptografada, mas não transporta HTTP (por exemplo, notificações push ou MQTT), então não há cabeçalhos para mostrar. Se nada foi enviado em nenhuma direção, o app a fechou logo após o handshake: alguns apps verificam o certificado do servidor por conta própria e desistem.';

  @override
  String get notDecryptedTcp =>
      'Esta é uma conexão TCP simples, não HTTP: só o tamanho é registrado.';

  @override
  String flowErrorCertMissing(String r) {
    return 'O app rejeitou o certificado do HttpSapsan$r: ele não está instalado neste celular, então nenhum app confia nele. Instale-o na tela Certificado. O host agora passa sem descriptografia, só metadados.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'O app rejeitou o certificado do HttpSapsan$r, embora ele esteja no repositório do sistema: provavelmente o app faz pinning de certificados. O host agora passa sem descriptografia, só metadados.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'O app rejeitou o certificado do HttpSapsan$r: desde o Android 17, o repositório do sistema sozinho não basta. Instale o certificado de novo, e o HttpSapsan acrescenta o que falta. Por enquanto o host passa sem descriptografia, só metadados.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'O app não confia no certificado do HttpSapsan no repositório do usuário$r. Desde o Android 7 a maioria dos apps confia só em certificados do sistema, a menos que permitam os do usuário; alguns também fazem pinning. O host agora passa sem descriptografia, só metadados.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'O app fechou a conexão durante o handshake TLS$r sem recusar o certificado. Navegadores costumam cancelar requisições assim; se o app continuar fazendo isso neste host, o host passará sem descriptografia.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Não foi possível acessar o servidor:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Upstream:$rest';
  }

  @override
  String get flowErrorTimeout => 'Tempo de conexão esgotado';

  @override
  String storeName(String n) {
    return 'Nome no repositório do sistema: $n';
  }

  @override
  String get userStore => 'Repositório do usuário';

  @override
  String get systemStore => 'Repositório do sistema';

  @override
  String get trustedYes => 'confiável';

  @override
  String get trustedNo => 'não';

  @override
  String get certIntro =>
      'O certificado foi gerado neste celular; a chave dele nunca sai daqui. Os apps só são descriptografados pelo HttpSapsan quando confiam neste certificado.';

  @override
  String get withRoot => 'Com root (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Aguardando o gerenciador de root…';

  @override
  String get rootGranted =>
      'Acesso root concedido. O certificado vai para o repositório do sistema (todos os apps) e para o do usuário (Chrome).';

  @override
  String get rootPresent =>
      'O su está neste celular, mas o HttpSapsan ainda não tem acesso root. Toque no botão e permita o HttpSapsan no gerenciador de root.';

  @override
  String get rootDenied =>
      'O acesso root não foi concedido: recusado, sem resposta a tempo, ou o su não funciona neste dispositivo (como em emuladores). Permita o HttpSapsan no gerenciador de root e tente de novo.';

  @override
  String get rootMissing =>
      'Root não encontrado. O KernelSU e o APatch ocultam o su dos apps que não foram permitidos: primeiro permita o HttpSapsan no gerenciador de root. Com o Magisk, tire o HttpSapsan da DenyList. Depois toque no botão.';

  @override
  String get rootStillMissing =>
      'Nenhum gerenciador de root respondeu: o su não está visível para o HttpSapsan. No KernelSU ou APatch, permita o HttpSapsan no gerenciador de root; no Magisk, tire-o da DenyList; depois tente de novo.';

  @override
  String get checkRootAgain => 'Verificar de novo';

  @override
  String get rootLost =>
      'O acesso root não funciona mais: o su sumiu ou recusa o HttpSapsan.';

  @override
  String get askRoot => 'Permitir acesso root';

  @override
  String get askRootAgain => 'Tentar novamente';

  @override
  String get iHaveRoot => 'Tenho root';

  @override
  String get rootNotGranted => 'O acesso root não foi concedido.';

  @override
  String get rootAccess => 'Acesso root';

  @override
  String get rootStateGrantedCa =>
      'Concedido: o certificado pode ser instalado no repositório do sistema';

  @override
  String get rootStatePresentCa =>
      'Ainda não solicitado: necessário para instalar o certificado no repositório do sistema';

  @override
  String get rootStateDenied =>
      'Não concedido: permita o HttpSapsan no gerenciador de root';

  @override
  String get rootStateMissing =>
      'Não encontrado. KernelSU, APatch: primeiro permita o HttpSapsan no gerenciador de root; Magisk: tire-o da DenyList';

  @override
  String get systemInstallTitle => 'Repositório do sistema';

  @override
  String get reinstall => 'Instalar de novo';

  @override
  String get saveModuleShort => 'Módulo Magisk';

  @override
  String get installNow => 'Instalar agora';

  @override
  String get installNowHint =>
      'Vale na hora, inclusive para apps já abertos. A cópia do sistema dura até a reinicialização, a do usuário permanece.';

  @override
  String get installedUntilReboot => 'Instalado';

  @override
  String get removeCaQuestion => 'Remover o certificado?';

  @override
  String get removeCaText =>
      'Ele é removido dos repositórios do sistema e do usuário. O HTTPS de todos os apps deixa de ser descriptografado até você instalá-lo de novo.';

  @override
  String get removeShort => 'Remover';

  @override
  String get removedCa => 'Certificado removido';

  @override
  String moduleSaved(String p) {
    return 'Módulo salvo em $p. Instale-o no app Magisk, KernelSU ou APatch e reinicie.';
  }

  @override
  String get withoutRoot => 'Sem root';

  @override
  String get withoutRootText =>
      'A partir do Android 7, os apps só confiam em certificados do usuário quando optam por isso (builds depuráveis, apps que permitem, Chrome). Os outros apps mostram só metadados: hosts, tamanhos e tempos, sem o conteúdo.';

  @override
  String get userInstallSteps =>
      'Em Configurações: Segurança (e privacidade) › Mais configurações de segurança › Criptografia e credenciais › Instalar um certificado › Certificado CA › Instalar assim mesmo e escolha o arquivo em Download/HttpSapsan. Se o caminho for diferente, pesquise \"Certificado CA\" nas Configurações.';

  @override
  String get stillRefuse => 'Apps que ainda recusam';

  @override
  String get stillRefuseText =>
      'Apps que fazem pinning de certificados rejeitam até uma CA do sistema. O HttpSapsan percebe isso, encaminha o host por um túnel sem descriptografia para o app continuar funcionando e o lista em Configurações › Hosts sem descriptografia.';

  @override
  String get newCert => 'Gerar um novo certificado';

  @override
  String get newCertQuestion => 'Gerar um novo certificado?';

  @override
  String get newCertText =>
      'O atual deixa de funcionar. Remova-o você mesmo nas configurações do Android e depois instale o novo.';

  @override
  String get newCertRootText =>
      'O atual deixa de funcionar e é retirado dos repositórios de certificados. Depois instale o novo.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get leaveEditTitle => 'Descartar as alterações?';

  @override
  String get leaveEditText => 'O que você alterou aqui não foi salvo.';

  @override
  String get leaveEditStay => 'Continuar editando';

  @override
  String get leaveEditLeave => 'Descartar';

  @override
  String get makeNew => 'Gerar novo';

  @override
  String get newCertDone => 'Novo certificado criado';

  @override
  String get searchApps => 'Pesquisar apps';

  @override
  String get debuggable => 'depurável';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Igual ao do celular';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get themeWarm => 'Escuro quente';

  @override
  String get themeDracula => 'Dracula';

  @override
  String get blur => 'Desfoque';

  @override
  String get blurText =>
      'O que passa sob as barras fica desfocado. Desative se a rolagem travar';

  @override
  String get floating => 'Janela flutuante';

  @override
  String get holdNotify => 'Decidir nas notificações';

  @override
  String get holdNotifyText =>
      'Uma requisição retida aparece sobre qualquer app com Deixar passar, Descartar e Editar, em vez de na janela flutuante.';

  @override
  String get holdNotifyBlocked =>
      'As notificações não podem aparecer agora: estão desativadas para o HttpSapsan ou o Não perturbe está ativado.';

  @override
  String get holdNotifyBlockedFloating =>
      'Enquanto isso, a janela flutuante é usada.';

  @override
  String get floatingText =>
      'Se você sair durante a captura, o HttpSapsan continua em uma janela pequena com a lista de requisições em tempo real.';

  @override
  String get shrink => 'Reduzir a uma janela flutuante';

  @override
  String get deleted => 'Excluído';

  @override
  String get decryptHttps => 'Descriptografar HTTPS';

  @override
  String get decryptHttpsText =>
      'Desativado: toda conexão TLS só é listada, não aberta';

  @override
  String get autoBypass => 'Excluir hosts que rejeitam o certificado';

  @override
  String get autoBypassText =>
      'O app continua funcionando; o host mostra só metadados';

  @override
  String get blockQuic => 'Bloquear QUIC (HTTP/3)';

  @override
  String get blockQuicText =>
      'Os apps voltam para HTTP/2 sobre TCP, que pode ser descriptografado';

  @override
  String get privateDnsNote =>
      'DNS particular ativado: alguns hosts podem continuar criptografados';

  @override
  String get timeSend => 'Envio';

  @override
  String get timeWait => 'Espera do servidor';

  @override
  String get timeReceive => 'Recebimento';

  @override
  String get connReused => 'A conexão já estava aberta';

  @override
  String get keepHistory => 'Guardar as requisições';

  @override
  String get keepHistoryText => 'Por até 7 dias, só neste celular';

  @override
  String get insecure => 'Aceitar qualquer certificado de servidor';

  @override
  String get insecureText =>
      'Para servidores com certificado autoassinado. Oculta um MITM real.';

  @override
  String bodyLimit(int mb) {
    return 'Corpo mantido por requisição: $mb MB';
  }

  @override
  String get undecryptedHosts => 'Hosts sem descriptografia';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'Na lista: $n · Automáticos: $auto';
  }

  @override
  String get advancedSettings => 'Avançado';

  @override
  String get insecureOn => 'Qualquer certificado de servidor é aceito';

  @override
  String get neverDecrypt => 'Nunca descriptografar estes hosts';

  @override
  String get bypassHelper => 'Um por linha, * corresponde a qualquer coisa';

  @override
  String autoBypassed(int n) {
    return 'Hosts excluídos automaticamente ($n)';
  }

  @override
  String get autoBypassedText =>
      'Os apps rejeitaram o certificado para estes. A lista fica até o certificado ser instalado ou trocado; redefina para tentar de novo agora.';

  @override
  String get resetAll => 'Redefinir tudo';

  @override
  String get done => 'Concluído';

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
  String get saveAsFile => 'Salvar como arquivo';

  @override
  String get bodyParts => 'Partes';

  @override
  String binaryBody(String size) {
    return 'Corpo binário, $size';
  }

  @override
  String get binaryBodySent =>
      'É enviado como está, byte a byte. Limpe-o para digitar um corpo de texto.';

  @override
  String savedTruncated(String p, String size) {
    return 'Salvo em $p. O corpo foi cortado no limite de tamanho: só os primeiros $size foram salvos.';
  }

  @override
  String get savePart => 'Salvar';

  @override
  String get bodyModeRaw => 'Bruto';

  @override
  String get bodyModeMultipart => 'Formulário (multipart)';

  @override
  String get pickFile => 'Escolher arquivo';

  @override
  String get replaceFile => 'Substituir arquivo';

  @override
  String get removeFile => 'Remover arquivo';

  @override
  String fileTooLarge(String size) {
    return 'O arquivo é maior que $size: não pode ser usado como corpo.';
  }

  @override
  String get fileReadFailed => 'Não foi possível ler o arquivo.';

  @override
  String get formTextField => 'Campo de texto';

  @override
  String get formFileField => 'Campo de arquivo';

  @override
  String get formNoFile => 'Nenhum arquivo escolhido';

  @override
  String get formUnnamedFile => 'Arquivo sem nome';

  @override
  String get formEmpty =>
      'Ainda não há campos. Adicione um campo de texto ou de arquivo.';

  @override
  String get formRemoveField => 'Remover campo';

  @override
  String get interceptTitle => 'Interceptação';

  @override
  String get interceptRulesMenu => 'Regras de interceptação';

  @override
  String get interceptToggle => 'Interceptar';

  @override
  String get interceptOffText =>
      'Reter as requisições que batem com as regras até você decidir aqui ou no navegador do computador';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ativada: $n regras retêm requisições',
      one: 'Ativada: $n regra retém requisições',
      zero: 'Ativada, mas nenhuma regra retém nada',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Vai reter desde a primeira requisição após “Iniciar”. “Parar” a desativa.';

  @override
  String get interceptShieldTooltip => 'Interceptação ativada';

  @override
  String get interceptNoDecider =>
      'A interceptação está ativada, mas a janela flutuante e o modo desktop estão desativados. Assim que você sair do HttpSapsan ninguém poderá decidir, então as requisições passam sem ser retidas.';

  @override
  String get interceptOpenDesktop => 'Modo desktop';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições retidas',
      one: '$n requisição retida',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Toque numa requisição para decidir ou deixe todas passarem sem mudanças.';

  @override
  String get interceptReleaseAll => 'Deixar todas passarem';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições liberadas',
      one: '$n requisição liberada',
      zero: 'Nada estava retido',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'As requisições retidas aparecem no topo de Tráfego. Deixe passar, edite ou descarte aqui, na janela flutuante ou na página web do computador (modo desktop). Elas só ficam retidas enquanto um desses estiver aberto.';

  @override
  String get interceptQuicNote =>
      'Enquanto a interceptação está ativada, o QUIC (HTTP/3) é bloqueado, e os apps passam para HTTP/2 ou HTTP/1.1, que podem ser retidos.';

  @override
  String get interceptRules => 'Regras';

  @override
  String get interceptNoRules =>
      'Ainda não há regras. Sem uma regra que intercepte, nada é retido.';

  @override
  String get interceptAddRule => 'Adicionar regra';

  @override
  String get interceptTimer => 'Tempo para decidir';

  @override
  String interceptSeconds(int n) {
    return '$n s';
  }

  @override
  String get interceptTimerText =>
      'Os apps costumam esperar de 10 a 30 segundos por uma resposta.';

  @override
  String get interceptAutoAction => 'Quando o tempo acabar';

  @override
  String get interceptAutoForward => 'Deixar passar sem mudanças';

  @override
  String get interceptAutoSynthetic => 'Descartar com 502 Bad Gateway';

  @override
  String get interceptAutoSyntheticText =>
      'O app recebe um erro do HttpSapsan, o servidor não recebe nada';

  @override
  String get interceptAutoAbort => 'Fechar a conexão';

  @override
  String get interceptAutoAbortText =>
      'O app vê a conexão cair e pode enviar a requisição de novo';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'No máximo $held requisições ficam retidas ao mesmo tempo, $perAppHost por app e host, com corpo de até $mb MB. O resto passa sem esperar.';
  }

  @override
  String get interceptNewRule => 'Nova regra';

  @override
  String get interceptEditRule => 'Regra';

  @override
  String get interceptActionHold => 'Interceptar';

  @override
  String get interceptActionSkip => 'Não interceptar';

  @override
  String get interceptActionHoldText =>
      'As requisições que batem esperam sua decisão.';

  @override
  String get interceptActionSkipText =>
      'As requisições que batem nunca são retidas, digam o que disserem as outras regras.';

  @override
  String get interceptApp => 'App';

  @override
  String get interceptAnyApp => 'Qualquer app';

  @override
  String get interceptAppPackageHint => 'Pacote, ex. com.example.app';

  @override
  String get interceptAddPackage => 'Adicionar pacote';

  @override
  String get interceptHost => 'Host';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Vários separados por vírgula. Vazio: qualquer host. *.example.com cobre os subdomínios, mas não o próprio example.com.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'Não é um host: $hosts. Digite um nome como api.example.com, sem https:// nem caminho; a porta depois de dois-pontos.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'Não é um host: $hosts. Digite um nome como api.example.com, sem https:// nem caminho.';
  }

  @override
  String get interceptAnyHost => 'qualquer host';

  @override
  String get interceptPath => 'Caminho';

  @override
  String get interceptPathPrefix => 'Começa com';

  @override
  String get interceptPathGlob => 'Máscara com *';

  @override
  String get interceptPathHelp =>
      'Vazio: qualquer caminho. O início é comparado junto com a query string.';

  @override
  String get interceptPathPrefixStar =>
      '«Começa com» compara o texto tal como está, incluindo *. Para uma máscara, escolha «Máscara com *».';

  @override
  String get interceptMethods => 'Métodos';

  @override
  String get interceptAnyMethod => 'Nenhum escolhido: qualquer método.';

  @override
  String get interceptHttpsOnly => 'Só HTTPS';

  @override
  String get interceptHttpsOnlyText =>
      'Esta regra não retém requisições por HTTP simples';

  @override
  String get interceptSave => 'Salvar';

  @override
  String get interceptDeleteRule => 'Excluir regra';

  @override
  String get interceptRuleDeleted => 'Regra excluída';

  @override
  String heldSection(int n) {
    return 'Retidas ($n)';
  }

  @override
  String get heldBadge => 'Retida';

  @override
  String get heldForward => 'Deixar passar';

  @override
  String get heldDrop => 'Descartar';

  @override
  String get heldDropHint =>
      'Descartar: o app recebe 502 Bad Gateway e o servidor não recebe nada';

  @override
  String get heldEdit => 'Editar';

  @override
  String get heldEditForward => 'Editar e deixar passar';

  @override
  String get heldForwardUnchanged => 'Deixar passar sem mudanças';

  @override
  String heldExtend(int n) {
    return '+$n s';
  }

  @override
  String get heldExtendHint =>
      'O app pode parar de esperar antes: o OkHttp costuma esperar 10 s';

  @override
  String get heldSkipHost => 'Não reter este host';

  @override
  String get heldSkipPath => 'Não reter este caminho';

  @override
  String get heldCopyToComposer => 'Abrir uma cópia no editor';

  @override
  String get heldMore => 'Mais ações';

  @override
  String heldAutoForwardIn(int n) {
    return 'Passa sozinha em $n s';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Será descartada sozinha em $n s';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'A conexão será fechada em $n s';
  }

  @override
  String get heldSendAnyway => 'Enviar mesmo assim';

  @override
  String get heldSendCopy => 'Enviar uma cópia';

  @override
  String get heldGoneText =>
      'O app parou de esperar, então a requisição não chegou ao servidor. O HttpSapsan pode enviá-la por conta própria; a resposta aparece na lista.';

  @override
  String get heldTruncatedTitle => 'O corpo foi cortado';

  @override
  String get heldTruncatedText =>
      'Só o início do corpo foi salvo (o limite de corpo nas Configurações) e a requisição completa saiu com o app. O servidor vai receber o corpo cortado.';

  @override
  String get heldSendTruncated => 'Enviar cortado';

  @override
  String get heldOutcomeForwarded => 'Passou sem mudanças';

  @override
  String get heldOutcomeModified => 'Editada e enviada';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Descartada: o app recebeu $status';
  }

  @override
  String get heldOutcomeAborted => 'Conexão fechada';

  @override
  String get heldOutcomeAutoForwarded => 'O tempo acabou: passou sem mudanças';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'O tempo acabou: descartada, o app recebeu $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'O tempo acabou: conexão fechada';

  @override
  String get heldOutcomeGone => 'O app não espera mais';

  @override
  String get heldOutcomeReleased => 'Passou sem decisão';

  @override
  String get heldDecidedWeb => 'Decidido na página web';

  @override
  String get heldDecidedPhone => 'Decidido no celular';

  @override
  String heldInvalid(String error) {
    return 'Não aceito: $error';
  }

  @override
  String get heldErrUrlSpaces =>
      'o endereço tem espaços ou caracteres de controle';

  @override
  String get heldErrOnlyPath =>
      'só o caminho e os parâmetros podem mudar: o esquema, o host e a porta ficam';

  @override
  String heldErrHeaderValue(String name) {
    return 'o valor do cabeçalho $name tem uma quebra de linha ou um caractere não permitido';
  }

  @override
  String get heldNotHeld => 'Esta requisição não está mais retida';

  @override
  String notJson(int line) {
    return 'Isto não é JSON: verifique a linha $line.';
  }

  @override
  String get rowNoName => 'Sem nome, não é enviado nem salvo.';

  @override
  String get urlWrong => 'O endereço da requisição está errado. Verifique-o.';

  @override
  String requestNotSent(String error) {
    return 'A requisição não foi enviada: $error';
  }

  @override
  String get bodyNotSaved => 'Não foi possível salvar o arquivo.';

  @override
  String interceptReleaseFailed(String error) {
    return 'Não foi possível deixar as requisições passarem: $error';
  }

  @override
  String get heldEditsKept =>
      'Suas mudanças não foram com ela. Elas continuam aqui: você pode enviá-las como cópia.';

  @override
  String get collVarNameFixed =>
      'As requisições usam este nome. Ele pode ser mudado nas variáveis da coleção.';

  @override
  String heldRuleAdded(String what) {
    return 'Regra adicionada: $what não é mais retido';
  }

  @override
  String get icClientGone =>
      'O app parou de esperar enquanto a requisição estava retida; ela não foi enviada';

  @override
  String get icRepeatAborted =>
      'Interrompida pelo HttpSapsan: a mesma requisição foi interrompida há pouco';

  @override
  String get icStoppedBefore =>
      'A captura parou antes de a requisição ser retida; ela não foi enviada';

  @override
  String get icAborted =>
      'Interrompida pela retenção do HttpSapsan: a requisição não foi enviada';

  @override
  String get icStoppedHeld =>
      'A captura parou enquanto a requisição estava retida; ela não foi enviada';

  @override
  String get mocksMenu => 'Mocks e reescritas';

  @override
  String get mocksTitle => 'Mocks e reescritas';

  @override
  String get mocksToggle => 'Mocks ativados';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n regras ativas',
      one: '$n regra ativa',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'Ativados, mas nenhuma regra está ativa';

  @override
  String get mocksOffText => 'Desativados: nenhuma regra altera nada';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mocks ativados: $n regras',
      one: 'Mocks ativados: $n regra',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Responder no lugar do servidor ou alterar requisições e respostas sozinhas, sem retê-las';

  @override
  String get mocksStayOnNote =>
      'As regras funcionam sozinhas e, ao contrário da interceptação, continuam ativas entre capturas. Desative-as aqui ao terminar.';

  @override
  String get mocksOrderNote =>
      'As regras se aplicam na ordem da lista: de cada tipo, a primeira regra ativa que corresponde. Arraste para reordenar.';

  @override
  String get mocksBypassNote =>
      'As regras não afetam o tráfego do próprio HttpSapsan nem os hosts que passam sem descriptografia (exceção).';

  @override
  String get mocksRules => 'Regras';

  @override
  String get mocksNoRules => 'Ainda não há regras.';

  @override
  String get mockAddRule => 'Adicionar regra';

  @override
  String get mockExport => 'Exportar regras';

  @override
  String get mockImport => 'Importar regras';

  @override
  String get mockResetHits => 'Zerar contadores';

  @override
  String get mockImportTitle => 'Importar regras';

  @override
  String mockImportText(String name) {
    return 'Adicionar as regras de $name depois das atuais ou substituir todas as regras por elas?';
  }

  @override
  String get mockImportAppend => 'Adicionar';

  @override
  String get mockImportReplace => 'Substituir todas';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n regras importadas',
      one: '$n regra importada',
      zero: 'Nenhuma regra importada',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n regras respondem com arquivos que não estão neste telefone. Elas estão desativadas: abra cada uma e escolha o arquivo de novo.',
      one:
          '$n regra responde com um arquivo que não está neste telefone. Ela está desativada: abra-a e escolha o arquivo de novo.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson => 'Não é um arquivo de regras (esperado JSON).';

  @override
  String get mockGotIt => 'OK';

  @override
  String get mockActionMock => 'Simular resposta';

  @override
  String get mockActionMockText =>
      'O HttpSapsan responde sozinho; o servidor não é chamado.';

  @override
  String get mockActionRewriteResponse => 'Reescrever resposta';

  @override
  String get mockActionRewriteResponseText =>
      'A requisição vai ao servidor; status, cabeçalhos ou corpo mudam na volta.';

  @override
  String get mockActionRewriteRequest => 'Reescrever requisição';

  @override
  String get mockActionRewriteRequestText =>
      'Método, caminho, parâmetros, cabeçalhos ou corpo mudam antes do envio.';

  @override
  String get mockNewRule => 'Nova regra';

  @override
  String get mockEditRule => 'Editar regra';

  @override
  String get mockDeleteRule => 'Excluir regra';

  @override
  String get mockRuleDeleted => 'Regra excluída';

  @override
  String get mockDeleteTitle => 'Excluir a regra?';

  @override
  String mockDeleteFileText(String name) {
    return 'O arquivo de corpo $name é excluído junto. Não é possível desfazer.';
  }

  @override
  String mockRuleGone(int id) {
    return 'A regra #$id não existe mais';
  }

  @override
  String get mockName => 'Nome';

  @override
  String get mockNameHint => 'Opcional, para a lista';

  @override
  String get mockMatchHeading => 'Quais requisições';

  @override
  String get mockQueryMatch => 'Parâmetro de consulta';

  @override
  String get mockQueryMatchHelp =>
      'Opcional. Valor vazio: qualquer valor. * corresponde a qualquer texto.';

  @override
  String get mockQueryNameNeeded => 'Digite o nome do parâmetro.';

  @override
  String get mockMatchesAll =>
      'Sem app, host ou caminho: a regra vale para todas as requisições descriptografadas.';

  @override
  String get mockResponseHeading => 'Resposta';

  @override
  String get mockRequestHeading => 'Requisição';

  @override
  String get mockStatus => 'Status';

  @override
  String get mockStatusKeep => 'Como vem do servidor';

  @override
  String get mockStatusHelpMock => 'De 200 a 599. Vazio: 200.';

  @override
  String get mockStatusHelpRewrite =>
      'De 200 a 599. Vazio: o status do servidor fica.';

  @override
  String get mockStatusRange => 'Um status de 200 a 599.';

  @override
  String get mockMethod => 'Método';

  @override
  String get mockKeep => 'Sem alteração';

  @override
  String get mockMethodInvalid => 'Método inválido.';

  @override
  String get mockNewPath => 'Caminho';

  @override
  String get mockNewPathHelp =>
      'Um caminho novo a partir de /, sem parâmetros. Vazio: sem alteração.';

  @override
  String get mockNewPathInvalid =>
      'Comece com /, sem ?, #, espaços, aspas, chaves, < > [ ] | \\ ^ ` ou caracteres não latinos (codifique-os com %).';

  @override
  String get mockQueryOps => 'Parâmetros de consulta';

  @override
  String get mockHeaders => 'Cabeçalhos';

  @override
  String get mockHeaderOps => 'Alterações de cabeçalhos';

  @override
  String get mockHeadersHelp =>
      'Content-Length vem do corpo. Sem Content-Type, o tipo é detectado pelo texto ou pelo arquivo.';

  @override
  String get mockHttpsOnlyText =>
      'Requisições por HTTP simples não correspondem a esta regra';

  @override
  String get mockResponseBodyHint => 'Corpo da resposta';

  @override
  String get mockAddHeader => 'Adicionar cabeçalho';

  @override
  String get mockAddParam => 'Adicionar parâmetro';

  @override
  String get mockRemoveRow => 'Remover';

  @override
  String get mockOpSet => 'Definir';

  @override
  String get mockOpAdd => 'Adicionar';

  @override
  String get mockOpRemove => 'Remover';

  @override
  String mockHeaderInvalid(String name) {
    return 'Não é um nome de cabeçalho: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return 'O HttpSapsan define $name; não pode ser alterado.';
  }

  @override
  String get mockValueBreak => 'O valor não pode ter quebras de linha.';

  @override
  String get mockQueryInvalid =>
      'Um parâmetro não pode ter caracteres de controle.';

  @override
  String get mockBodyNone => 'Vazio';

  @override
  String get mockBodyInline => 'Texto';

  @override
  String get mockBodyFile => 'Arquivo';

  @override
  String get mockBodyFindReplace => 'Localizar e substituir';

  @override
  String get mockBodyNoneHelp => 'A resposta não tem corpo.';

  @override
  String get mockBodyKeepHelp => 'O corpo segue como está.';

  @override
  String mockInlineHelp(String size) {
    return '$size de 1 MB. Para um corpo maior, escolha Arquivo.';
  }

  @override
  String get mockInlineTooLarge =>
      'Mais de 1 MB: escolha Arquivo para um corpo tão grande.';

  @override
  String mockBodyBinary(String size) {
    return 'Corpo binário, $size';
  }

  @override
  String get mockClear => 'Limpar';

  @override
  String get mockFileNone => 'Nenhum arquivo escolhido';

  @override
  String get mockPickFile => 'Escolher arquivo';

  @override
  String get mockReplaceFile => 'Escolher outro';

  @override
  String get mockFileHelp =>
      'Até 100 MB. O arquivo é copiado para o HttpSapsan, então a regra continua funcionando se o original for apagado. Ele é enviado do disco, não da memória.';

  @override
  String get mockFileTooLarge => 'O arquivo passa de 100 MB.';

  @override
  String get mockFilesFull =>
      'Os arquivos de corpo já ocupam 1 GB. Primeiro exclua regras com arquivos.';

  @override
  String mockFileFailed(String error) {
    return 'Não foi possível copiar o arquivo: $error';
  }

  @override
  String get mockFind => 'Localizar';

  @override
  String get mockReplaceWith => 'Substituir por';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Ignorar maiúsculas';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 inserem os grupos encontrados.';

  @override
  String get mockAddPair => 'Adicionar par';

  @override
  String get mockFindEmpty => 'Digite o texto a localizar.';

  @override
  String mockTooManyPairs(int n) {
    return 'No máximo $n pares.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Os pares se aplicam em ordem ao corpo descompactado (gzip, br e outros), até 16 MB; o resultado vai sem compressão. Se nada for encontrado, o corpo segue como estava.';

  @override
  String get mockDelay => 'Atraso';

  @override
  String get mockNoDelay => 'Nenhum';

  @override
  String get mockDelayHelp => 'Segura a resposta por até 60 s: uma rede lenta.';

  @override
  String get mockWarnSwitchOff =>
      'Os mocks estão desativados: a regra é salva, mas não faz nada até serem ativados.';

  @override
  String get mockWarnOwnApp =>
      'O tráfego do próprio HttpSapsan nunca é alterado: esta regra nunca se aplica.';

  @override
  String get mockWarnNotCaptured =>
      'Nenhum dos apps da regra está sendo capturado: ela só se aplica quando algum for.';

  @override
  String mockWarnBypass(String hosts) {
    return 'Em alguns ou em todos os apps, estes hosts passam sem descriptografia (exclusão), então a regra não se aplica ali: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Aplicada $n vezes',
      one: 'Aplicada uma vez',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Ainda não aplicada';

  @override
  String mockShadowed(String name) {
    return 'Sem efeito: “$name” vem antes para as mesmas requisições';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Sem efeito: o mock “$name” responde a essas requisições';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cabeçalhos',
      one: '$n cabeçalho',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n parâmetros',
      one: '$n parâmetro',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Usar o tipo do arquivo: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n substituições',
      one: '$n substituição',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'sem corpo';

  @override
  String mockBodyInlineSize(String size) {
    return 'corpo $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'arquivo $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'atraso $time';
  }

  @override
  String get mockTag => 'Mock';

  @override
  String get rewrittenTag => 'Reescrita';

  @override
  String get mockFromResponse => 'Criar mock com esta resposta';

  @override
  String get mockFromRequest => 'Criar mock';

  @override
  String get mockTraceTitle => 'Regras de mocks';

  @override
  String mockTraceAnswered(String rule) {
    return 'Respondida pela regra $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Resposta reescrita pela regra $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Requisição reescrita pela regra $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'O servidor respondeu $status';
  }

  @override
  String get mockTraceBodyChanged => 'O corpo foi alterado.';

  @override
  String mockTraceDelay(String time) {
    return 'Atrasada $time';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'A regra $rule correspondeu, mas foi ignorada: $reason';
  }

  @override
  String get mockTraceOriginalRequest => 'Requisição como o app enviou';

  @override
  String get mockTraceOriginalHeaders => 'Cabeçalhos como o servidor enviou';

  @override
  String get mockSkipTooLarge => 'o corpo passa de 16 MB';

  @override
  String get mockSkipSlow => 'o corpo chegou devagar demais';

  @override
  String get mockSkipStreaming => 'um fluxo (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'o corpo não pode ser descompactado';

  @override
  String get mockSkipFileMissing => 'o arquivo de corpo sumiu';

  @override
  String get mockSkipClientBody => 'não foi possível ler o corpo da requisição';

  @override
  String get mockErrFileMissing =>
      'O arquivo de corpo sumiu; escolha-o de novo.';

  @override
  String get mockErrNoFlow => 'A requisição não está mais na lista.';

  @override
  String get mockErrNoResponse => 'A requisição não tem resposta para copiar.';

  @override
  String get mockErrNotEnded => 'A resposta ainda não terminou.';

  @override
  String get mockErrTruncated =>
      'O corpo da resposta foi cortado no limite de captura, então não pode ser copiado inteiro.';

  @override
  String get mockErrUndecodable =>
      'O corpo da resposta não pode ser descompactado.';

  @override
  String mockErrRegex(String detail) {
    return 'Expressão regular inválida: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'No máximo $n regras.';
  }

  @override
  String get mockSkipBadUrl => 'não foi possível montar a nova URL';

  @override
  String get mockErrReplaceLong =>
      'Um texto de busca ou de substituição passa de 64 KB.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Os corpos de texto de todas as regras ocupam juntos mais de $max MB. Salve os grandes como arquivos.';
  }

  @override
  String get welcomeTitle => 'Boas-vindas ao HttpSapsan!';

  @override
  String get welcomeAll => 'Aonde eles se conectam';

  @override
  String get welcomeAllText =>
      'Escolha um app e veja com quais servidores ele fala, quando e quantos dados transfere.';

  @override
  String get welcomeContentText =>
      'Normalmente isso é criptografado. Para ler o conteúdo é preciso um certificado, e vamos mostrar como instalar.';

  @override
  String get welcomeMetaText =>
      'Alguns apps não confiam em um certificado assim. O conteúdo deles não abre, mas você ainda vê as conexões.';

  @override
  String get welcomeRootText => 'Com root serão bem menos.';

  @override
  String get welcomeVpn => 'Seus dados ficam com você';

  @override
  String get welcomeVpnText =>
      'Para ver o tráfego, o HttpSapsan liga uma VPN neste próprio telefone. Só passam por ela os apps que você escolher, e só depois de tocar em Iniciar. O HttpSapsan lê e registra o tráfego deles e o repassa aos servidores deles. O que é capturado não é enviado ao desenvolvedor do HttpSapsan. O registro fica no telefone e só chega a um computador se você mesmo ativar o modo desktop.';

  @override
  String get agree => 'Concordo';

  @override
  String get caSave => 'Salve o certificado';

  @override
  String get caInstall => 'Instale-o nas Configurações';

  @override
  String get caPick =>
      'No fim, escolha o arquivo salvo em Download/HttpSapsan. Quando você voltar, esta tela se atualiza sozinha.';

  @override
  String caOtherPath(String label) {
    return 'Não aparece? Pesquise “$label” nas Configurações.';
  }

  @override
  String get caNeedsLock =>
      'Este telefone não tem bloqueio de tela. O Android pode pedir que você configure um antes.';

  @override
  String get caUserDone =>
      'Navegadores, suas builds de debug e outros apps que aceitam este certificado são descriptografados. O restante aparece como “só metadados”.';

  @override
  String get caInstallTitle => 'Instalar o certificado';

  @override
  String get oldCaTitle => 'Remova o certificado antigo';

  @override
  String oldCaText(String name) {
    return '“$name” não funciona mais, mas continua entre os certificados do usuário. Abra-os e remova-o.';
  }

  @override
  String get openCerts => 'Abrir certificados';

  @override
  String get ownApp => 'Seu próprio app';

  @override
  String get ownAppText =>
      'Permita certificados do usuário na build de debug e as requisições serão descriptografadas sem root. A build de release não muda.';

  @override
  String get ownAppHave =>
      'Se o app já tem este arquivo, adicione só o bloco debug-overrides.';

  @override
  String get ownAppPins =>
      'Se o app fixa certificados no código (CertificatePinner do OkHttp), desative isso na build de debug.';

  @override
  String get ownAppFlutter =>
      'Flutter: o Dart não lê este arquivo. Inclua o certificado salvo na build de debug e passe-o para SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'Como permitir';

  @override
  String get firefoxSteps =>
      'No Firefox, abra Configurações, Sobre o Firefox, toque no logotipo cinco vezes e ative “Use third party CA certificates” nas configurações secretas.';

  @override
  String get newRequest => 'Nova requisição';

  @override
  String get urlNeeded => 'Digite o endereço da requisição.';

  @override
  String get importCurl => 'Importar cURL';

  @override
  String get curlImported => 'A requisição foi preenchida a partir do cURL.';

  @override
  String curlIgnored(String options) {
    return 'Não considerado: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Escolha de novo no telefone: $files.';
  }

  @override
  String get curlReplaces => 'O que está preenchido agora será substituído.';

  @override
  String get curlNotCurl => 'Isto não é um comando curl.';

  @override
  String get curlNoUrl => 'O comando não tem endereço.';

  @override
  String get curlUnclosedQuote =>
      'Há aspas não fechadas no comando: talvez só uma parte tenha sido copiada.';

  @override
  String get curlFill => 'Preencher';

  @override
  String get collections => 'Coleções';

  @override
  String get collEmptyTitle => 'Ainda não há coleções';

  @override
  String get collEmptyText =>
      'Guarde aqui requisições para enviá-las de novo ou importe uma coleção do Postman.';

  @override
  String get collNew => 'Nova coleção';

  @override
  String get collName => 'Nome da coleção';

  @override
  String get collImport => 'Importar';

  @override
  String get collExport => 'Exportar para o Postman';

  @override
  String get collRename => 'Renomear';

  @override
  String get collCreate => 'Criar';

  @override
  String collDeleteTitle(String name) {
    return 'Excluir “$name”?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'A coleção com $n requisições será excluída do telefone. Não é possível desfazer.',
      one:
          'A coleção com $n requisição será excluída do telefone. Não é possível desfazer.',
      zero:
          'A coleção vazia será excluída do telefone. Não é possível desfazer.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'A pasta com $n requisições será excluída da coleção. Não é possível desfazer.',
      one:
          'A pasta com $n requisição será excluída da coleção. Não é possível desfazer.',
      zero: 'A pasta vazia será excluída da coleção. Não é possível desfazer.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'A requisição será excluída da coleção. Não é possível desfazer.';

  @override
  String collImported(String name, String requests) {
    return '“$name” importada: $requests';
  }

  @override
  String get collNoRequests =>
      'Ainda não há requisições. Toque e segure uma requisição no tráfego e escolha “Salvar na coleção”.';

  @override
  String get collSaveTo => 'Salvar na coleção';

  @override
  String collSavedTo(String name) {
    return 'Salvo em “$name”';
  }

  @override
  String collSavedNoBody(String name) {
    return 'Salvo em “$name” sem o corpo: ele não foi gravado por inteiro';
  }

  @override
  String collAlreadyIn(String name) {
    return '“$name” já tem esta requisição';
  }

  @override
  String collAllIn(String name) {
    return '“$name” já tem todas estas requisições';
  }

  @override
  String collNoBodyN(int n) {
    return 'sem corpo completo: $n';
  }

  @override
  String get collFlowGone => 'A requisição não está mais entre as capturadas.';

  @override
  String get collFiles =>
      'Arquivos não ficam em uma coleção do Postman: escolha-os de novo antes de enviar.';

  @override
  String get collSaved => 'Salvo';

  @override
  String get collVars => 'Variáveis';

  @override
  String collVarsPick(String name) {
    return 'O que estiver marcado vira variáveis de “$name”. Os valores já foram tirados das requisições.';
  }

  @override
  String get collVarsOffer => 'Sugeridas';

  @override
  String get collVarsMore => 'Podem ser adicionadas';

  @override
  String collVarsSave(int n) {
    return 'Salvar, variáveis: $n';
  }

  @override
  String get collVarsNone => 'Sem variáveis';

  @override
  String collVarInUrl(String name) {
    return '$name na URL';
  }

  @override
  String get collVarUpdate => 'será atualizada';

  @override
  String get collVarOld =>
      'A coleção tem outro valor, ele será trocado por este.';

  @override
  String get collVarBefore => 'Antes e depois';

  @override
  String get collVarSkip => 'Não transformar';

  @override
  String get collVarTaken => 'Esse nome já existe';

  @override
  String get collVarBadName => 'O nome não pode ter chaves';

  @override
  String collVarsHint(String example) {
    return 'Escreva $example em uma requisição e o valor entra no envio.';
  }

  @override
  String get collVarsEmpty => 'Ainda não há variáveis';

  @override
  String get collVarAdd => 'Adicionar variável';

  @override
  String get collVarsFresh =>
      'O token expirou? Salve o host nesta coleção de novo ou cole aqui o novo valor: ele muda em todas as requisições.';

  @override
  String collVarDeleteText(int n) {
    return 'Requisições que não serão enviadas sem ela: $n';
  }

  @override
  String get collVarOff => 'desativada';

  @override
  String get collVarOn => 'Ativada';

  @override
  String get collExportTitle => 'Exportar também os valores?';

  @override
  String get collExportText =>
      'As variáveis podem ter tokens e chaves. O que está escrito nas próprias requisições vai para o arquivo como está.';

  @override
  String get collExportWith => 'Com os valores';

  @override
  String get collExportEmpty => 'Sem os valores';

  @override
  String collSavedVarsN(int n) {
    return 'variáveis: $n';
  }

  @override
  String get collErrGone => 'A coleção não existe mais.';

  @override
  String get collErrItemGone => 'Este item não está mais na coleção.';

  @override
  String collErrTooMany(int n) {
    return 'Pode haver no máximo $n coleções. Exclua uma primeiro.';
  }

  @override
  String collNoValue(String names) {
    return 'Sem valor para: $names';
  }

  @override
  String get collErrUrl => 'A URL deve começar com http:// ou https://';

  @override
  String get collErrNotJson => 'Não é um arquivo de coleção (JSON esperado).';

  @override
  String get collErrFormat =>
      'Não é uma coleção do Postman no formato v2.1 ou v2.0.';

  @override
  String get collErrComplex =>
      'O arquivo da coleção está corrompido ou é complexo demais.';

  @override
  String get collErrStorage =>
      'Não foi possível gravar no armazenamento do telefone. Verifique se há espaço livre.';

  @override
  String collErrTooLarge(int mb) {
    return 'Uma coleção pode ter no máximo $mb MB.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'Uma coleção pode ter no máximo $n pastas e requisições.';
  }

  @override
  String get welcomeIntro => 'Veja o que seus apps conversam com a internet.';

  @override
  String get welcomeContent => 'O que eles enviam';

  @override
  String get welcomeMeta => 'O que pode continuar fechado';

  @override
  String get certInstall => 'Instalar o certificado';

  @override
  String get certWhy => 'Para que serve o certificado';

  @override
  String get certWhyText =>
      'Os apps criptografam quase tudo o que enviam. Com este certificado, o HttpSapsan pode mostrar o conteúdo, e não só os endereços. Ele foi criado no seu telefone, e a chave nunca sai daqui.';

  @override
  String get certByRoot => 'Instalar com root';

  @override
  String get certByHand => 'Instalar manualmente';

  @override
  String get certNext => 'Avançar';

  @override
  String get certSaveText =>
      'O arquivo vai aparecer na pasta Download/HttpSapsan. No próximo passo você o escolhe nas configurações do telefone.';

  @override
  String certPickFile(String name) {
    return 'Escolha o arquivo $name';
  }

  @override
  String get certNotYet =>
      'O certificado ainda não apareceu. Abra as configurações de novo e siga todos os passos até o fim.';

  @override
  String get certDone => 'Pronto, o certificado está instalado';

  @override
  String get certDoneUser =>
      'Agora você pode ler o conteúdo dos navegadores e de outros apps que confiam neste certificado. Nos demais, verá o endereço, a hora e o tamanho.';

  @override
  String get certDoneSystem =>
      'Agora você pode ler o conteúdo da maioria dos apps. Depois de reiniciar o telefone, será preciso instalar o certificado de novo. Para evitar isso, salve o módulo Magisk na tela Certificado.';

  @override
  String get findings => 'Falhas de segurança';

  @override
  String get findingsText =>
      'Procura vazamentos e pontos fracos nas requisições capturadas. Nada sai do telefone.';

  @override
  String get findingsNone => 'Nada encontrado';

  @override
  String get findingsNoneText =>
      'Os vazamentos e pontos fracos das requisições capturadas aparecerão aqui.';

  @override
  String get findingsHigh => 'Altas';

  @override
  String get findingsMedium => 'Médias';

  @override
  String get findingsLow => 'Baixas';

  @override
  String get findingsFalse => 'Falsas';

  @override
  String get findingsSaveFalse => 'Salvar as falsas em um arquivo';

  @override
  String get findingsNoFalse => 'Nenhuma falha marcada como falsa ainda';

  @override
  String get findingsOpen => 'Abertas';

  @override
  String get findingsConfirmed => 'Confirmadas';

  @override
  String get findingsNoOpen => 'Nenhuma falha aberta';

  @override
  String get findingsNoOpenText => 'As novas aparecerão aqui.';

  @override
  String get findingsNoConfirmed => 'Nenhuma falha confirmada ainda';

  @override
  String get findingsNoConfirmedText =>
      'Abra uma falha e toque em “Confirmada” se o problema for real.';

  @override
  String get findingsNoFalseText =>
      'Abra uma falha e toque em “Falsa” se não houver problema.';

  @override
  String get finding => 'Falha';

  @override
  String get findingCheck => 'verificar';

  @override
  String get findingConfirmed => 'Confirmada';

  @override
  String get findingFalse => 'Falsa';

  @override
  String get findingWhy => 'Por que isso importa';

  @override
  String get findingFix => 'Como corrigir';

  @override
  String get findingRequests => 'Requisições com esta falha';

  @override
  String get findingSave => 'Salvar';

  @override
  String get findingSaved => 'Salva';

  @override
  String get findingSavedText =>
      'Salva com a requisição. Ela continua em “Falhas salvas” mesmo que você exclua o tráfego.';

  @override
  String get findingsSaved => 'Falhas salvas';

  @override
  String get findingsSavedNone => 'Nenhuma falha salva';

  @override
  String get findingsSavedNoneText =>
      'Abra uma falha e toque em “Salvar”. Ela continua aqui mesmo sem a requisição, o host ou o app.';

  @override
  String get findingUnsaveTitle => 'Excluir a falha salva?';

  @override
  String get findingUnsaveText =>
      'As requisições salvas com ela também serão excluídas.';

  @override
  String get findingRequestHeader => 'Cabeçalho da requisição';

  @override
  String get findingResponseHeader => 'Cabeçalho da resposta';

  @override
  String get riskHigh => 'Alto';

  @override
  String get riskMedium => 'Médio';

  @override
  String get riskLow => 'Baixo';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n altas',
      one: '$n alta',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n médias',
      one: '$n média',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n baixas',
      one: '$n baixa',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'O app envia uma chave secreta: $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Chave secreta em uma resposta: $name';
  }

  @override
  String get fdSecretWhy =>
      'Quem vê este tráfego pode pegar a chave e agir em nome do serviço: ler os dados ou gastar o dinheiro dele.';

  @override
  String get fdSecretFix =>
      'Revogue a chave, emita uma nova e guarde-a só no servidor.';

  @override
  String fdTokenElsewhere(String host) {
    return 'O token de $host vai para outro site';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Quem recebe o token pode entrar como o usuário.';

  @override
  String get fdTokenElsewhereFix =>
      'Envie o token só ao servidor que o emitiu.';

  @override
  String get fdPasswordUrl => 'Senha na URL';

  @override
  String get fdPasswordUrlWhy =>
      'As URLs ficam nos registros do servidor, e a senha fica com elas.';

  @override
  String get fdPasswordUrlFix =>
      'Envie a senha no corpo de uma requisição POST.';

  @override
  String get fdTokenUrl => 'Token de acesso na URL';

  @override
  String get fdTokenUrlWhy =>
      'As URLs ficam em registros e históricos. Quem as lê ali entra na conta.';

  @override
  String get fdTokenUrlFix => 'Envie o token no cabeçalho Authorization.';

  @override
  String get fdCleartextLogin => 'Login sem criptografia';

  @override
  String get fdCleartextLoginWhy =>
      'Qualquer pessoa no mesmo Wi-Fi vê a senha ou a sessão e pode entrar como o usuário.';

  @override
  String get fdCleartext => 'Requisições sem criptografia';

  @override
  String get fdCleartextWhy =>
      'Qualquer pessoa no mesmo Wi-Fi pode lê-las e alterá-las.';

  @override
  String get fdPersonalClear => 'Dados pessoais sem criptografia';

  @override
  String get fdPersonalClearWhy =>
      'Qualquer pessoa no mesmo Wi-Fi pode ler o telefone, o nome ou a data de nascimento do usuário.';

  @override
  String get rulesTitle => 'Regras de segurança';

  @override
  String get rulesBuiltin => 'Regras integradas';

  @override
  String get rulesBuiltinNote =>
      'O analisador funciona com estas regras. Toque numa para a ver por inteiro. Não podem ser editadas, mas qualquer uma pode ser desativada ou servir de base à sua.';

  @override
  String get ruleNotReported => 'Nível baixo: desativada até você ativar.';

  @override
  String get rulesSearchHint => 'Nome, id, padrão ou campo';

  @override
  String get ruleDeleted => 'Regra excluída';

  @override
  String get ruleMakeOwn => 'Criar a minha a partir dela';

  @override
  String get rulesNone => 'Ainda sem regras';

  @override
  String get rulesNoneText =>
      'Adicione uma regra ou importe um conjunto compartilhado para verificar o tráfego com seus padrões.';

  @override
  String get ruleAdd => 'Adicionar regra';

  @override
  String get ruleEdit => 'Editar regra';

  @override
  String get ruleTitleLabel => 'Título do achado';

  @override
  String get ruleLevel => 'Nível';

  @override
  String get rulePatternKind => 'Correspondência';

  @override
  String get ruleContains => 'Contém';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Ignorar maiúsculas';

  @override
  String get ruleWhere => 'Onde procurar';

  @override
  String get ruleWhereHint => 'Deixe vazio para procurar em tudo.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'Cabeçalhos da requisição';

  @override
  String get ruleWhereReqBody => 'Corpo da requisição';

  @override
  String get ruleWhereRespHeader => 'Cabeçalhos da resposta';

  @override
  String get ruleWhereRespBody => 'Corpo da resposta';

  @override
  String get ruleHost => 'Host (opcional)';

  @override
  String get ruleMethod => 'Método (opcional)';

  @override
  String get ruleWhyLabel => 'Por que importa (opcional)';

  @override
  String get ruleFixLabel => 'Como corrigir (opcional)';

  @override
  String get ruleDelete => 'Excluir';

  @override
  String get ruleNeedsPattern => 'Uma regra precisa de título e padrão';

  @override
  String get regexGroupUnclosed => 'O parêntese ( não está fechado';

  @override
  String get regexGroupUnopened => 'Um parêntese ) a mais';

  @override
  String get regexClassUnclosed => 'O colchete [ não está fechado';

  @override
  String get regexNothingToRepeat => 'Não há nada antes para repetir';

  @override
  String get regexLookAround => '(?=…), (?!…) e (?<=…) não são suportados';

  @override
  String get regexBackReference =>
      'Referências a grupos, como \\1, não são suportadas';

  @override
  String get regexEscape => 'Sequência desconhecida depois de \\';

  @override
  String get regexTooBig => 'O padrão é grande demais';

  @override
  String regexBad(String reason) {
    return 'Erro na regex: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, caráter $n';
  }

  @override
  String get rulesMine => 'As minhas regras';

  @override
  String rulesOnN(int n) {
    return 'Ativas ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Inativas ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return '$on de $n ativas';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n de $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Mostrar mais ($n)';
  }

  @override
  String get rulesSort => 'Ordenar';

  @override
  String get rulesSortId => 'Por número';

  @override
  String get rulesSortName => 'Por nome';

  @override
  String get rulesSortLevel => 'Nível alto primeiro';

  @override
  String ruleBasedOn(String id) {
    return 'Baseada em $id';
  }

  @override
  String get ruleBasedOnText =>
      'A verificação é a mesma da regra integrada, com as condições. O título, o nível, o host, o método e as listas abaixo são seus.';

  @override
  String get ruleWordsHint =>
      'Separadas por vírgulas. Vazio: como na regra integrada.';

  @override
  String get ruleNeedsTitle => 'Uma regra precisa de título';

  @override
  String ruleBuiltinOn(String id) {
    return '$id continua ativa e vai encontrar o mesmo';
  }

  @override
  String get ruleTurnOff => 'Desativar';

  @override
  String get rulesImport => 'Importar';

  @override
  String get rulesExport => 'Exportar';

  @override
  String get rulesBadFile => 'Esse arquivo não é uma lista de regras';

  @override
  String get settingsRules => 'Regras de segurança';

  @override
  String get settingsRulesText =>
      'Suas regras e as da comunidade para a verificação do tráfego';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n regras adicionadas',
      one: '$n regra adicionada',
      zero: 'Sem novas regras',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Mude para HTTPS e desative o HTTP simples no app.';

  @override
  String get fdJwtUnsigned => 'Token sem assinatura';

  @override
  String fdJwtGuessable(String key) {
    return 'Token com chave fácil de adivinhar: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Qualquer pessoa pode criar um token assim para qualquer usuário e entrar com ele.';

  @override
  String get fdJwtForgeFix =>
      'Assine os tokens com uma chave longa e aleatória e recuse os que não têm assinatura.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'O token vale por $n dias',
      one: 'O token vale por $n dia',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'O token nunca expira';

  @override
  String get fdJwtLongWhy =>
      'Um token roubado continua funcionando durante todo esse tempo.';

  @override
  String get fdJwtLongFix =>
      'Emita tokens de minutos ou horas e renove-os com um refresh token.';

  @override
  String get fdPasswordAnswer => 'Senha em uma resposta';

  @override
  String get fdPasswordAnswerWhy =>
      'O servidor nunca deve devolver uma senha, nem como hash: um hash pode ser quebrado.';

  @override
  String get fdPasswordAnswerFix => 'Remova este campo da resposta.';

  @override
  String fdClientTrusted(String field) {
    return 'O app define “$field” sozinho';
  }

  @override
  String get fdClientTrustedWhy =>
      'Se o servidor acreditar, qualquer pessoa pode colocar o próprio valor. Mude-o na requisição e veja o que o servidor faz.';

  @override
  String get fdClientTrustedFix =>
      'Calcule o valor no servidor e ignore o que chegou.';

  @override
  String fdObjectId(String name) {
    return 'Acesso por número: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Se o servidor não verificar o dono, outro número abre os dados de outra pessoa. Teste com duas contas suas.';

  @override
  String get fdObjectIdFix =>
      'Verifique no servidor se o registro pertence ao usuário.';

  @override
  String fdSharedLogin(String login) {
    return 'Um só login para todos: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'O app entra com a própria conta. Qualquer pessoa pode tirar essa senha do app e usar o servidor em nome dele.';

  @override
  String get fdSharedLoginFix =>
      'Remova a senha do app, troque-a no servidor e dê acesso separado a cada usuário.';

  @override
  String get fdUrlPhone => 'Número de telefone na URL';

  @override
  String get fdUrlEmail => 'E-mail na URL';

  @override
  String get fdUrlPersonWhy =>
      'As URLs ficam nos logs de servidores e proxies, e é fácil colocar outro número ou endereço. Verifique com duas contas suas o que o servidor responde.';

  @override
  String get fdUrlPersonFix =>
      'Envie no corpo da requisição e verifique no servidor quem está pedindo.';

  @override
  String get fdLookupPhone => 'Busca de pessoa por telefone';

  @override
  String get fdLookupEmail => 'Busca de pessoa por e-mail';

  @override
  String get fdLookupWhy =>
      'Se o servidor responde a qualquer número ou endereço, dá para coletar dados de outras pessoas por tentativa. Teste com duas contas suas.';

  @override
  String get fdLookupFix => 'Devolva só os dados do usuário que entrou.';

  @override
  String fdServerError(String what) {
    return 'O erro revela detalhes internos: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Mostra como o código e o banco de dados são feitos, o que facilita um ataque.';

  @override
  String get fdServerErrorFix =>
      'Responda com uma mensagem geral e deixe os detalhes no registro do servidor.';

  @override
  String get fdDatabase => 'Endereço do banco de dados com a senha';

  @override
  String get fdDatabaseWhy =>
      'Quem o vê pode entrar no banco de dados e ler ou mudar tudo, se ele estiver aberto à internet.';

  @override
  String get fdDatabaseFix =>
      'Troque a senha, guarde o endereço só no servidor e feche o banco de dados para conexões externas.';

  @override
  String fdServerFile(String what) {
    return 'O servidor entrega um arquivo próprio: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Os arquivos do servidor não são para os usuários. Um deles costuma indicar que outros também podem ser lidos, inclusive com senhas.';

  @override
  String get fdServerFileFix =>
      'Não monte caminhos de arquivos com o que o app envia e verifique se o código é executado, e não enviado como texto.';

  @override
  String get fdJavaObject => 'O app envia um objeto Java';

  @override
  String get fdJavaObjectWhy =>
      'Se o servidor o abre sem verificar, um objeto alterado pode fazê-lo executar código de outra pessoa.';

  @override
  String get fdJavaObjectFix =>
      'Envie dados simples, como JSON. Se precisar de objetos Java, permita só classes conhecidas.';

  @override
  String get fdInternal => 'Endereço interno em uma resposta';

  @override
  String get fdInternalWhy =>
      'Mostra como é feita a rede por trás do servidor.';

  @override
  String get fdInternalFix => 'Forneça só endereços públicos.';

  @override
  String fdVersion(String version) {
    return 'O servidor informa a versão: $version';
  }

  @override
  String get fdVersionWhy =>
      'As falhas conhecidas dessa versão são fáceis de achar.';

  @override
  String get fdVersionFix => 'Oculte a versão nas configurações do servidor.';

  @override
  String get fdCard => 'Número completo do cartão em uma resposta';

  @override
  String get fdCardWhy => 'Quem recebe a resposta recebe o número do cartão.';

  @override
  String get fdCardFix => 'Envie só os quatro últimos dígitos.';

  @override
  String get fdTrackerEmail => 'O e-mail vai para a análise de dados';

  @override
  String get fdTrackerPhone =>
      'O número de telefone vai para a análise de dados';

  @override
  String get fdTrackerLocation => 'A localização vai para a análise de dados';

  @override
  String get fdTrackerIban =>
      'O número da conta bancária vai para a análise de dados';

  @override
  String get fdTrackerWhy =>
      'Outra empresa recebe dados pessoais do usuário, muitas vezes sem ele saber.';

  @override
  String get fdTrackerFix =>
      'Não envie ou use um identificador aleatório no lugar.';

  @override
  String get steps => 'Passos';

  @override
  String get stepsEmptyTitle => 'Nenhum passo ainda';

  @override
  String get stepsEmptyText =>
      'Ative as imagens da tela na Visão geral, toque em Iniciar e use o app. Cada passo mostra a tela e as requisições daquele momento.';

  @override
  String stepN(int n) {
    return 'Passo $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições',
      one: '$n requisição',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'Antes';

  @override
  String get stepAfter => 'Depois';

  @override
  String stepBackgroundN(int n) {
    return 'Em segundo plano: $n';
  }

  @override
  String stepMoreN(int n) {
    return 'Mais $n';
  }

  @override
  String get pictureProtected => 'O app não permite gravar esta tela';

  @override
  String get pictureHidden => 'O app não estava na tela';

  @override
  String get pictureStopped => 'A gravação da tela já tinha terminado';

  @override
  String get pictureGone => 'Excluída para liberar espaço';

  @override
  String get filmScreen => 'Imagens da tela';

  @override
  String get filmTitle => 'O que havia na tela?';

  @override
  String get filmText =>
      'Quando o app envia requisições, o HttpSapsan tira uma imagem da tela antes delas e outra depois das respostas. As imagens ficam neste telefone.';

  @override
  String get filmOneApp =>
      'O Android vai perguntar o que compartilhar. Escolha um único app: assim, notificações e outros apps não aparecem nas imagens.';

  @override
  String get filmWhole =>
      'A tela inteira é gravada, com notificações e outros apps. Enquanto isso, a janela flutuante não aparece.';

  @override
  String get filmEnded =>
      'A gravação da tela terminou, a captura continua. Ative de novo para ter mais imagens.';

  @override
  String get filmContinue => 'Continuar';

  @override
  String get stepOnScreen => 'O que havia na tela';

  @override
  String stepsSelectedN(int n) {
    return 'Selecionados: $n';
  }

  @override
  String get stepsSelectAll => 'Selecionar tudo';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Excluir $n passos?',
      one: 'Excluir $n passo?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'As imagens também são excluídas. As requisições continuam na lista.';

  @override
  String get report => 'Relatório';

  @override
  String get reportReview =>
      'Tudo o que aparece nestas imagens vai para o relatório. Cubra o que outras pessoas não devem ver ou retire a imagem.';

  @override
  String get reportHide => 'Ocultar tokens e senhas';

  @override
  String get reportHideOn =>
      'Nomes, endereços e outros dados pessoais das requisições ficam como estão.';

  @override
  String get reportHideOff =>
      'Quem abrir o relatório verá os tokens e as senhas e poderá entrar na conta.';

  @override
  String get reportBodies => 'Corpos das requisições e respostas';

  @override
  String get reportPaint => 'Cobrir';

  @override
  String get reportPaintHint =>
      'Desenhe um retângulo sobre o que outras pessoas não devem ver. Mova e amplie com dois dedos.';

  @override
  String get reportTakeOut => 'Retirar a imagem';

  @override
  String get reportPutBack => 'Colocar de volta';

  @override
  String get reportTakenOut => 'A imagem foi retirada';

  @override
  String get reportSave => 'Salvar';

  @override
  String get reportShare => 'Compartilhar';

  @override
  String get reportHidden => 'oculto';

  @override
  String reportCut(String size) {
    return 'Só o início é mostrado, $size no total';
  }

  @override
  String get reportNoteHidden =>
      'Tokens, senhas e cookies estão ocultos. O mesmo número indica o mesmo valor.';

  @override
  String get reportNoteTime =>
      'As imagens e as requisições são associadas só pelo horário: não é certo que tenha sido esta tela que as enviou.';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class StringsPtBr extends StringsPt {
  StringsPtBr() : super('pt_BR');

  @override
  String get searchHint => 'Host, caminho, status, app';

  @override
  String get clear => 'Limpar';

  @override
  String get certificate => 'Certificado';

  @override
  String get appsToCapture => 'Apps para capturar';

  @override
  String get settings => 'Configurações';

  @override
  String get exportHar => 'Exportar tudo como HAR';

  @override
  String get certMissing =>
      'O certificado do HttpSapsan não está instalado, então o HTTPS continua criptografado.';

  @override
  String get address => 'Endereço';

  @override
  String get copyAddress => 'Copiar endereço';

  @override
  String get deleteRequest => 'Excluir requisição';

  @override
  String get analyticsFilters => 'Filtros da análise';

  @override
  String get exitAgain => 'Volte mais uma vez para sair';

  @override
  String get addAppsShort => 'Adicionar apps';

  @override
  String get waitingTitle => 'Aguardando tráfego';

  @override
  String get waitingText =>
      'Abra um dos apps escolhidos ou atualize uma página nele.';

  @override
  String get emptyOverviewTitle => 'Visão geral da sessão';

  @override
  String get emptyOverviewText =>
      'O estado da captura e os contadores de requisições, hosts e tráfego aparecerão aqui.';

  @override
  String get emptyTrafficTitle => 'Requisições';

  @override
  String get emptyTrafficText =>
      'Todas as requisições dos apps escolhidos aparecerão aqui: método, caminho, status e tempo.';

  @override
  String get emptyHostsTitle => 'Hosts';

  @override
  String get emptyHostsText =>
      'Os servidores com que os apps se comunicam aparecerão aqui, com seus endpoints, métodos e status.';

  @override
  String get emptyAnalyticsTitle => 'Análise';

  @override
  String get emptyAnalyticsText =>
      'Requisições ao longo do tempo, principais endpoints, status e latência aparecerão aqui.';

  @override
  String get close => 'Fechar';

  @override
  String get certUserOnlyShort => 'Nem todo app é descriptografado';

  @override
  String get certUserOnly =>
      'Certificado no repositório do usuário: navegadores e apps que permitem isso são descriptografados, os outros apps mostram só metadados.';

  @override
  String get setUp => 'Configurar';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get waiting => 'Aguardando tráfego…';

  @override
  String get start => 'Iniciar';

  @override
  String get stop => 'Parar';

  @override
  String savedTo(String p) {
    return 'Salvo em $p';
  }

  @override
  String get wholePhone => 'Celular inteiro';

  @override
  String get wholePhoneTitle => 'Todo o tráfego do celular';

  @override
  String get wholePhoneNote =>
      'Só metadados para apps que não confiam no certificado.';

  @override
  String get wholePhoneConfirmTitle => 'Capturar o celular inteiro?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Os apps escolhidos ($n) saem da lista.';
  }

  @override
  String get pickScopeHint =>
      'Para iniciar, escolha os apps para capturar ou o celular inteiro.';

  @override
  String get noScope => 'Nada selecionado';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n apps selecionados',
      one: '$n app selecionado',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Escolher';

  @override
  String get addApps => 'Adicionar apps';

  @override
  String get addAppsHint =>
      'Escolha os apps cujo tráfego você quer ver, ou o celular inteiro.';

  @override
  String get selectedApps => 'Apps para capturar';

  @override
  String get addApp => 'Adicionar um app';

  @override
  String appRemoved(String app) {
    return '$app removido da lista';
  }

  @override
  String get lastAppTitle => 'Parar a captura?';

  @override
  String get lastAppText =>
      'Sem nada escolhido, não há o que capturar, então a captura para.';

  @override
  String get stopCapture => 'Parar captura';

  @override
  String get undo => 'Desfazer';

  @override
  String hostRemoved(String host) {
    return '$host removido com as requisições';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$app removido da lista com $n requisições',
      one: '$app removido da lista com $n requisição',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Filtros de hosts';

  @override
  String get hostsFilterApps => 'Apps';

  @override
  String get hostsFilterStatusHint =>
      'Hosts com pelo menos uma requisição assim';

  @override
  String get deleteShownHosts => 'Excluir os hosts exibidos';

  @override
  String get deleteShownHostsTitle => 'Excluir os hosts exibidos?';

  @override
  String get deleteShownFlows => 'Excluir as requisições exibidas';

  @override
  String get deleteShownFlowsTitle => 'Excluir as requisições exibidas?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições serão excluídas.',
      one: '$n requisição será excluída.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Limpar tudo?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return '$hosts e $requests serão excluídos.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'As requisições fixadas ficam: $pinned.';
  }

  @override
  String get swipeToRemove => 'Deslize um app para o lado para removê-lo';

  @override
  String get vpnDenied => 'A permissão de VPN não foi concedida';

  @override
  String get vpnFailed => 'Não foi possível criar a interface VPN';

  @override
  String get vpnNoApps =>
      'Nenhum dos apps escolhidos está mais neste telefone. Escolha os apps de novo.';

  @override
  String get navOverview => 'Visão geral';

  @override
  String get navTraffic => 'Tráfego';

  @override
  String get notCapturingTitle => 'Sem captura';

  @override
  String get capturingTitle => 'Capturando';

  @override
  String get certStateMissing =>
      'Certificado não instalado: o HTTPS continua criptografado';

  @override
  String get change => 'Alterar';

  @override
  String get capturedRequests => 'Requisições capturadas';

  @override
  String perMinute(int n) {
    return '+$n req/min';
  }

  @override
  String get uniqueHosts => 'Hosts únicos';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted descriptografados · $metadata só metadados';
  }

  @override
  String get uploaded => 'Enviado';

  @override
  String get uploadedText => 'Dos apps para os servidores';

  @override
  String get downloaded => 'Recebido';

  @override
  String get downloadedText => 'Dos servidores para os apps';

  @override
  String viewAll(String n) {
    return 'Ver tudo ($n)';
  }

  @override
  String get selectApps => 'Selecionar apps';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Só metadados: $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff =>
      'A descriptografia está desativada nas Configurações.';

  @override
  String get metadataOnlyNoteMissing => 'O certificado não está instalado.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Os apps desses hosts não confiam em um certificado do usuário, ou os hosts estão na lista de exclusão.';

  @override
  String get metadataOnlyNoteNone =>
      'Os apps desses hosts provavelmente fazem pinning de certificados, ou os hosts estão na lista de exclusão.';

  @override
  String get show => 'Mostrar';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições',
      one: '$n requisição',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Filtros';

  @override
  String get apply => 'Aplicar';

  @override
  String get lawfulUse =>
      'Use o HttpSapsan apenas com aplicativos e serviços que sejam seus ou que você tenha permissão para testar.';

  @override
  String get supportDev => 'Apoiar o desenvolvimento';

  @override
  String get supportDevText => 'Doar para novas funções e correções';

  @override
  String get updateAsk => 'Verificar novas versões?';

  @override
  String get updateAskText =>
      'Uma vez por hora, o HttpSapsan vai perguntar ao GitHub qual é a versão mais recente. O que você captura fica no celular.';

  @override
  String get updateAskYes => 'Verificar';

  @override
  String get updateAskNo => 'Não, obrigado';

  @override
  String updateOut(String version) {
    return 'Saiu a versão $version';
  }

  @override
  String get updatesSetting => 'Verificar automaticamente';

  @override
  String get updatesSettingText => 'Uma vez por hora, no GitHub.';

  @override
  String versionTitle(String version) {
    return 'Versão $version';
  }

  @override
  String get versionCheck => 'Verificar atualizações';

  @override
  String get versionChecking => 'Verificando atualizações…';

  @override
  String get versionLatest => 'Você tem a versão mais recente';

  @override
  String get versionCheckedNow => 'Verificado agora mesmo';

  @override
  String get versionNoAnswer => 'O GitHub não respondeu. Tente mais tarde';

  @override
  String get updates => 'Atualizações';

  @override
  String versionIsLatest(String version) {
    return 'Versão $version, a mais recente';
  }

  @override
  String versionChecked(String when) {
    return 'Verificado: $when';
  }

  @override
  String versionMine(String version) {
    return 'Você tem a $version';
  }

  @override
  String get updateNow => 'Atualizar';

  @override
  String get updateDownload => 'Baixar';

  @override
  String get updateInBrowser =>
      'O APK é baixado no navegador. Abra o arquivo para instalar a nova versão. Seus dados são mantidos.';

  @override
  String get whatsNew => 'Novidades';

  @override
  String get updateStops => 'A atualização interrompe a captura';

  @override
  String get noLinkApp => 'Nenhum app pode abrir este link';

  @override
  String get licences => 'Licenças de terceiros';

  @override
  String get licencesText => 'Componentes do núcleo e pacotes Flutter e Dart';

  @override
  String get resetFilters => 'Redefinir';

  @override
  String get fStatus => 'Status';

  @override
  String get fMethod => 'Método';

  @override
  String get fType => 'Conteúdo';

  @override
  String get fErrors => 'Erros';

  @override
  String get fOther => 'Outros';

  @override
  String get fImages => 'Imagens';

  @override
  String get fText => 'Texto';

  @override
  String get onlyPinned => 'Só fixadas';

  @override
  String get hideTunnels => 'Ocultar não descriptografadas';

  @override
  String get pinned => 'Fixada';

  @override
  String get pin => 'Fixar';

  @override
  String get unpin => 'Desafixar';

  @override
  String get replay => 'Repetir';

  @override
  String get editAndSend => 'Editar e enviar';

  @override
  String get replayTimes => 'Repetir várias vezes';

  @override
  String get replayCountTitle => 'Quantas vezes repetir';

  @override
  String get replayCustom => 'Personalizado';

  @override
  String get replayCustomTitle => 'Número de repetições';

  @override
  String replayProgress(int done, int total) {
    return 'Repetindo… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Repetido $ok/$total';
  }

  @override
  String get onlyThisApp => 'Só este app';

  @override
  String get onlyThisHost => 'Só este host';

  @override
  String get delete => 'Excluir';

  @override
  String get replayTag => 'repetição';

  @override
  String get sending => 'Enviando…';

  @override
  String shown(int a, int b) {
    return '$a de $b';
  }

  @override
  String get scope => 'Hosts selecionados';

  @override
  String get scopeOnly => 'Capturar só hosts selecionados';

  @override
  String scopeOnlyChip(int n) {
    return 'Só hosts selecionados: $n';
  }

  @override
  String get scopeOnlyText =>
      'Os outros hosts passam direto: não são descriptografados nem listados.';

  @override
  String get onlyScopeView => 'Mostrar só hosts selecionados';

  @override
  String get addToScope => 'Adicionar aos hosts selecionados';

  @override
  String addedToScope(String h) {
    return '$h adicionado aos hosts selecionados';
  }

  @override
  String get hosts => 'Hosts';

  @override
  String get searchHosts => 'Pesquisar hosts';

  @override
  String get scopeEmpty =>
      'Nada selecionado: todos os hosts são exibidos e capturados.';

  @override
  String get hostsHint => 'Marque os hosts com que você trabalha.';

  @override
  String get pipOffTitle => 'A janela flutuante está desativada';

  @override
  String get pipOffText =>
      'O picture-in-picture está desativado para o HttpSapsan nas configurações do Android, então o app não pode virar uma janela flutuante durante a captura.';

  @override
  String get notNow => 'Agora não';

  @override
  String get openSettings => 'Abrir configurações';

  @override
  String get noHostsYet =>
      'Nenhum host capturado ainda: inicie a captura e abra o app.';

  @override
  String get composer => 'Requisição';

  @override
  String get send => 'Enviar';

  @override
  String get params => 'Parâmetros';

  @override
  String get addRow => 'Adicionar';

  @override
  String get name => 'Nome';

  @override
  String get value => 'Valor';

  @override
  String get formatJson => 'Formatar JSON';

  @override
  String get http1Only => 'Só HTTP/1.1';

  @override
  String get bodyHint => 'Corpo da requisição';

  @override
  String get queryParams => 'Parâmetros de consulta';

  @override
  String get cookies => 'Cookies';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Árvore';

  @override
  String get timing => 'Tempos';

  @override
  String get connection => 'Conexão';

  @override
  String get overview => 'Visão geral';

  @override
  String get request => 'Requisição';

  @override
  String get response => 'Resposta';

  @override
  String messages(int n) {
    return 'Mensagens ($n)';
  }

  @override
  String get copyUrl => 'Copiar URL';

  @override
  String get copyCurl => 'Copiar como cURL';

  @override
  String get saveHar => 'Salvar como HAR';

  @override
  String get curlBodyFile =>
      'cURL copiado. Salve o corpo binário à parte como body.bin';

  @override
  String copied(String what) {
    return 'Copiado: $what';
  }

  @override
  String get protocol => 'Protocolo';

  @override
  String get status => 'Status';

  @override
  String get state => 'Estado';

  @override
  String get error => 'Erro';

  @override
  String get started => 'Início';

  @override
  String get duration => 'Duração';

  @override
  String get sent => 'Enviado';

  @override
  String get received => 'Recebido';

  @override
  String get contentType => 'Tipo de conteúdo';

  @override
  String get app => 'App';

  @override
  String get client => 'Cliente';

  @override
  String get server => 'Servidor';

  @override
  String get live => 'ao vivo';

  @override
  String get noTls => 'sem TLS';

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
      one: '$size caractere',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Mostrar o valor';

  @override
  String get hideValue => 'Ocultar o valor';

  @override
  String get copyValue => 'Copiar o valor';

  @override
  String get base64Text => 'Texto';

  @override
  String get base64Invalid => 'Base64 inválido';

  @override
  String get base64Binary => 'Dados binários, em hex';

  @override
  String get base64Open => 'Decodificar base64';

  @override
  String get base64Pad => 'Preenchimento “=”';

  @override
  String get base64InBody => 'Base64 no corpo';

  @override
  String get base64ShowInTree => 'Mostrar na árvore';

  @override
  String valueCopied(String name) {
    return 'Valor de $name copiado';
  }

  @override
  String get showMore => 'Mostrar mais';

  @override
  String get showLess => 'Mostrar menos';

  @override
  String headers(int n) {
    return 'Cabeçalhos ($n)';
  }

  @override
  String get body => 'Corpo';

  @override
  String get noBody => 'Sem corpo';

  @override
  String get waitingBody => 'Aguardando o corpo…';

  @override
  String get pretty => 'Formatado';

  @override
  String get text => 'Texto';

  @override
  String get allShort => 'TUDO';

  @override
  String get analytics => 'Análise';

  @override
  String get desktopTitle => 'Modo desktop';

  @override
  String get desktopMode => 'Modo desktop';

  @override
  String get desktopModeText =>
      'As requisições também aparecem em um navegador no seu computador, em uma interface maior.';

  @override
  String get desktopWifi => 'Por Wi-Fi';

  @override
  String get desktopWifiText =>
      'Desativado: só por USB (adb). Ativado: só por Wi-Fi, de um computador na mesma rede, com o código.';

  @override
  String get desktopAutoOff => 'Desativar se ninguém usar por uma hora';

  @override
  String get desktopAutoOffText =>
      'Uma página conta enquanto a guia do navegador está visível; uma guia oculta ou uma janela minimizada não conta.';

  @override
  String get desktopWaiting => 'Iniciando…';

  @override
  String get desktopWaitingWifi =>
      'Aguardando Wi-Fi: o servidor começa a escutar assim que o celular se conectar a uma rede Wi-Fi.';

  @override
  String get desktopOffIdle => 'Desativado: ninguém usou por uma hora.';

  @override
  String desktopFailed(String e) {
    return 'O servidor não iniciou: $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Não foi possível abrir a porta no endereço Wi-Fi, tentando de novo automaticamente: $e';
  }

  @override
  String get desktopNoNotification =>
      'As notificações do HttpSapsan estão desativadas: nada fora do app mostra que o servidor está rodando, e não dá para desligá-lo pela notificação. Ative as notificações ou desative o modo desktop quando terminar.';

  @override
  String get desktopCode => 'Código de login';

  @override
  String desktopRunning(String address, int sessions) {
    return 'Rodando em $address · navegadores conectados: $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Códigos errados digitados: $n. Se não foi você, desative \"Por Wi-Fi\" aqui.';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Códigos errados digitados: $n. Se não foi você, desative o modo desktop: um app neste celular ou alguém com acesso adb a ele está testando códigos.';
  }

  @override
  String get desktopUsbTitle => 'Por USB';

  @override
  String get desktopUsbStep1 =>
      '1. Conecte o celular com a depuração USB ativada.';

  @override
  String get desktopUsbStep2 => '2. No computador, execute:';

  @override
  String get desktopUsbStep3 => '3. Abra no navegador e digite o código:';

  @override
  String get desktopWifiTitle => 'Por Wi-Fi';

  @override
  String get desktopWifiStep =>
      'Abra em um computador na mesma rede e digite o código:';

  @override
  String get desktopWifiNote =>
      'A conexão é criptografada. O navegador avisará uma vez que não conhece o certificado do celular: continue para a página.';

  @override
  String get desktopFingerprint =>
      'Para ter certeza de que ninguém está no meio, compare a impressão digital SHA-256 do certificado no navegador com esta:';

  @override
  String get desktopSecurity =>
      'Quem tiver o código vê o tráfego capturado, incluindo senhas e tokens. Cinco códigos errados trocam o código e bloqueiam o login por um tempo. O servidor roda enquanto a chave estiver ativada, com ou sem captura, e uma notificação mostra isso.';

  @override
  String desktopBar(String code, int port) {
    return 'Desktop · código $code · porta $port';
  }

  @override
  String get desktopBarWaiting => 'Desktop · aguardando Wi-Fi';

  @override
  String get minutes15 => '15 min';

  @override
  String get hour1 => '1 h';

  @override
  String get allTime => 'Tudo';

  @override
  String get noDataInWindow => 'Nenhuma requisição neste período.';

  @override
  String get requestsOverTime => 'Requisições ao longo do tempo';

  @override
  String peakAvg(int peak, String avg) {
    return 'Pico: $peak req/min · Média: $avg req/min';
  }

  @override
  String get statusDistribution => 'Distribuição de status HTTP';

  @override
  String get status2xx => '2xx Sucesso';

  @override
  String get status3xx => '3xx Redirecionamento / cache';

  @override
  String get status4xx => '4xx Erro do cliente';

  @override
  String get status5xx => '5xx Erro do servidor';

  @override
  String get statusErrors => 'Erros de conexão';

  @override
  String get latencyP50 => 'Latência p50';

  @override
  String get latencyP95 => 'Latência p95';

  @override
  String get latencyMax => 'Máx.';

  @override
  String get topEndpoints => 'Principais endpoints';

  @override
  String inListN(int n) {
    return 'Na lista: $n';
  }

  @override
  String userAppsN(int n) {
    return 'Usuário ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'Sistema ($n)';
  }

  @override
  String get systemBadge => 'Sistema';

  @override
  String get addedBadge => 'Adicionado';

  @override
  String get chosenBadge => 'Escolhido';

  @override
  String get searchInBody => 'Pesquisar no corpo…';

  @override
  String get noMatches => 'Nenhum resultado';

  @override
  String get prevMatch => 'Resultado anterior';

  @override
  String get nextMatch => 'Próximo resultado';

  @override
  String get clearSearch => 'Limpar a pesquisa';

  @override
  String get wrapLines => 'Quebrar linhas longas';

  @override
  String get highlightOffLarge =>
      'O corpo formatado é grande demais: exibido sem destaque';

  @override
  String get highlightAll => 'Destacar tudo';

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
  String get searchHostsHint => 'Pesquisar domínio ou endpoint…';

  @override
  String allHostsN(int n) {
    return 'Todos ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Descriptografados ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Metadados ($n)';
  }

  @override
  String get tunnelledBadge => 'Só metadados';

  @override
  String get trustYes => 'Conteúdo visível';

  @override
  String get trustYesText =>
      'Este app aceita um certificado que você instala. Com o certificado do HttpSapsan instalado, as requisições dele são descriptografadas. Hosts com pinning mostram só metadados.';

  @override
  String get trustPart => 'Conteúdo visível em alguns hosts';

  @override
  String trustPartText(String hosts) {
    return 'Este app aceita um certificado instalado por você só para estes hosts:\n$hosts\n\nOs outros mostram só metadados.';
  }

  @override
  String get trustNoText =>
      'Este app aceita só os certificados do sistema, como a maioria desde o Android 7. Você vê os hosts, tamanhos e tempos, mas não o conteúdo. Se o app for seu, permita certificados do usuário no build de depuração.';

  @override
  String get trustMaybe => 'Só tentando para saber';

  @override
  String get trustMaybeText =>
      'Este app verifica certificados do jeito dele. O HttpSapsan tenta descriptografar; um host que recusar passa só com metadados.';

  @override
  String get hostRejectedNone =>
      'O app rejeitou o certificado: provavelmente ele fixa o próprio.';

  @override
  String get hostRejectedLogs =>
      'O app rejeitou o certificado: o Android 17 o verifica com mais rigor. Instale o certificado de novo.';

  @override
  String get hostRejectedMissing =>
      'O certificado não está instalado, por isso o conteúdo não é descriptografado.';

  @override
  String get hostRejectedUserOnly =>
      'O app não confia em um certificado de usuário.';

  @override
  String get hostTunnelText =>
      'Só metadados: o conteúdo não é descriptografado.';

  @override
  String get endpointsShort => 'Endpoints';

  @override
  String get hideShort => 'Ocultar';

  @override
  String reqShort(int n) {
    return '$n req.';
  }

  @override
  String get decoded => 'decodificado';

  @override
  String get truncated => 'truncado';

  @override
  String get copy => 'Copiar';

  @override
  String get cannotRenderImage => 'Não foi possível exibir a imagem';

  @override
  String get noMessages => 'Nenhuma mensagem ainda';

  @override
  String get notDecryptedTitle => 'Não descriptografado';

  @override
  String get protocolTlsTunnel => 'Túnel TLS';

  @override
  String get protocolTlsNotHttp => 'TLS (não HTTP)';

  @override
  String get noHttpTitleNotHttp => 'Não é HTTP';

  @override
  String get noHttpTitleDecrypted => 'Descriptografado, não é HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'Esta conexão TLS passou sem descriptografia, então os cabeçalhos e o corpo não ficam visíveis, só os metadados. O certificado está no repositório do sistema, então provavelmente o app faz pinning de certificados, ou o host está na lista de exclusão.';

  @override
  String get notDecryptedTunnelMissing =>
      'Esta conexão TLS passou sem descriptografia, então os cabeçalhos e o corpo não ficam visíveis, só os metadados. O certificado do HttpSapsan não está instalado neste celular, então os apps não confiam nele; o host também pode estar na lista de exclusão.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'Esta conexão TLS passou sem descriptografia, então os cabeçalhos e o corpo não ficam visíveis, só os metadados. Normalmente o app não confia em um certificado do usuário; ele também pode fazer pinning de certificados, ou o host está na lista de exclusão.';

  @override
  String get notDecryptedTlsNotHttp =>
      'A conexão foi descriptografada, mas não transporta HTTP (por exemplo, notificações push ou MQTT), então não há cabeçalhos para mostrar. Se nada foi enviado em nenhuma direção, o app a fechou logo após o handshake: alguns apps verificam o certificado do servidor por conta própria e desistem.';

  @override
  String get notDecryptedTcp =>
      'Esta é uma conexão TCP simples, não HTTP: só o tamanho é registrado.';

  @override
  String flowErrorCertMissing(String r) {
    return 'O app rejeitou o certificado do HttpSapsan$r: ele não está instalado neste celular, então nenhum app confia nele. Instale-o na tela Certificado. O host agora passa sem descriptografia, só metadados.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'O app rejeitou o certificado do HttpSapsan$r, embora ele esteja no repositório do sistema: provavelmente o app faz pinning de certificados. O host agora passa sem descriptografia, só metadados.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'O app rejeitou o certificado do HttpSapsan$r: desde o Android 17, o repositório do sistema sozinho não basta. Instale o certificado de novo, e o HttpSapsan acrescenta o que falta. Por enquanto o host passa sem descriptografia, só metadados.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'O app não confia no certificado do HttpSapsan no repositório do usuário$r. Desde o Android 7 a maioria dos apps confia só em certificados do sistema, a menos que permitam os do usuário; alguns também fazem pinning. O host agora passa sem descriptografia, só metadados.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'O app fechou a conexão durante o handshake TLS$r sem recusar o certificado. Navegadores costumam cancelar requisições assim; se o app continuar fazendo isso neste host, o host passará sem descriptografia.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Não foi possível acessar o servidor:$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Upstream:$rest';
  }

  @override
  String get flowErrorTimeout => 'Tempo de conexão esgotado';

  @override
  String storeName(String n) {
    return 'Nome no repositório do sistema: $n';
  }

  @override
  String get userStore => 'Repositório do usuário';

  @override
  String get systemStore => 'Repositório do sistema';

  @override
  String get trustedYes => 'confiável';

  @override
  String get trustedNo => 'não';

  @override
  String get certIntro =>
      'O certificado foi gerado neste celular; a chave dele nunca sai daqui. Os apps só são descriptografados pelo HttpSapsan quando confiam neste certificado.';

  @override
  String get withRoot => 'Com root (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'Aguardando o gerenciador de root…';

  @override
  String get rootGranted =>
      'Acesso root concedido. O certificado vai para o repositório do sistema (todos os apps) e para o do usuário (Chrome).';

  @override
  String get rootPresent =>
      'O su está neste celular, mas o HttpSapsan ainda não tem acesso root. Toque no botão e permita o HttpSapsan no gerenciador de root.';

  @override
  String get rootDenied =>
      'O acesso root não foi concedido: recusado, sem resposta a tempo, ou o su não funciona neste dispositivo (como em emuladores). Permita o HttpSapsan no gerenciador de root e tente de novo.';

  @override
  String get rootMissing =>
      'Root não encontrado. O KernelSU e o APatch ocultam o su dos apps que não foram permitidos: primeiro permita o HttpSapsan no gerenciador de root. Com o Magisk, tire o HttpSapsan da DenyList. Depois toque no botão.';

  @override
  String get rootStillMissing =>
      'Nenhum gerenciador de root respondeu: o su não está visível para o HttpSapsan. No KernelSU ou APatch, permita o HttpSapsan no gerenciador de root; no Magisk, tire-o da DenyList; depois tente de novo.';

  @override
  String get checkRootAgain => 'Verificar de novo';

  @override
  String get rootLost =>
      'O acesso root não funciona mais: o su sumiu ou recusa o HttpSapsan.';

  @override
  String get askRoot => 'Permitir acesso root';

  @override
  String get askRootAgain => 'Tentar novamente';

  @override
  String get iHaveRoot => 'Tenho root';

  @override
  String get rootNotGranted => 'O acesso root não foi concedido.';

  @override
  String get rootAccess => 'Acesso root';

  @override
  String get rootStateGrantedCa =>
      'Concedido: o certificado pode ser instalado no repositório do sistema';

  @override
  String get rootStatePresentCa =>
      'Ainda não solicitado: necessário para instalar o certificado no repositório do sistema';

  @override
  String get rootStateDenied =>
      'Não concedido: permita o HttpSapsan no gerenciador de root';

  @override
  String get rootStateMissing =>
      'Não encontrado. KernelSU, APatch: primeiro permita o HttpSapsan no gerenciador de root; Magisk: tire-o da DenyList';

  @override
  String get systemInstallTitle => 'Repositório do sistema';

  @override
  String get reinstall => 'Instalar de novo';

  @override
  String get saveModuleShort => 'Módulo Magisk';

  @override
  String get installNow => 'Instalar agora';

  @override
  String get installNowHint =>
      'Vale na hora, inclusive para apps já abertos. A cópia do sistema dura até a reinicialização, a do usuário permanece.';

  @override
  String get installedUntilReboot => 'Instalado';

  @override
  String get removeCaQuestion => 'Remover o certificado?';

  @override
  String get removeCaText =>
      'Ele é removido dos repositórios do sistema e do usuário. O HTTPS de todos os apps deixa de ser descriptografado até você instalá-lo de novo.';

  @override
  String get removeShort => 'Remover';

  @override
  String get removedCa => 'Certificado removido';

  @override
  String moduleSaved(String p) {
    return 'Módulo salvo em $p. Instale-o no app Magisk, KernelSU ou APatch e reinicie.';
  }

  @override
  String get withoutRoot => 'Sem root';

  @override
  String get withoutRootText =>
      'A partir do Android 7, os apps só confiam em certificados do usuário quando optam por isso (builds depuráveis, apps que permitem, Chrome). Os outros apps mostram só metadados: hosts, tamanhos e tempos, sem o conteúdo.';

  @override
  String get userInstallSteps =>
      'Em Configurações: Segurança (e privacidade) › Mais configurações de segurança › Criptografia e credenciais › Instalar um certificado › Certificado CA › Instalar assim mesmo e escolha o arquivo em Download/HttpSapsan. Se o caminho for diferente, pesquise \"Certificado CA\" nas Configurações.';

  @override
  String get stillRefuse => 'Apps que ainda recusam';

  @override
  String get stillRefuseText =>
      'Apps que fazem pinning de certificados rejeitam até uma CA do sistema. O HttpSapsan percebe isso, encaminha o host por um túnel sem descriptografia para o app continuar funcionando e o lista em Configurações › Hosts sem descriptografia.';

  @override
  String get newCert => 'Gerar um novo certificado';

  @override
  String get newCertQuestion => 'Gerar um novo certificado?';

  @override
  String get newCertText =>
      'O atual deixa de funcionar. Remova-o você mesmo nas configurações do Android e depois instale o novo.';

  @override
  String get newCertRootText =>
      'O atual deixa de funcionar e é retirado dos repositórios de certificados. Depois instale o novo.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get leaveEditTitle => 'Descartar as alterações?';

  @override
  String get leaveEditText => 'O que você alterou aqui não foi salvo.';

  @override
  String get leaveEditStay => 'Continuar editando';

  @override
  String get leaveEditLeave => 'Descartar';

  @override
  String get makeNew => 'Gerar novo';

  @override
  String get newCertDone => 'Novo certificado criado';

  @override
  String get searchApps => 'Pesquisar apps';

  @override
  String get debuggable => 'depurável';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Igual ao do celular';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get themeWarm => 'Escuro quente';

  @override
  String get themeDracula => 'Dracula';

  @override
  String get blur => 'Desfoque';

  @override
  String get blurText =>
      'O que passa sob as barras fica desfocado. Desative se a rolagem travar';

  @override
  String get floating => 'Janela flutuante';

  @override
  String get holdNotify => 'Decidir nas notificações';

  @override
  String get holdNotifyText =>
      'Uma requisição retida aparece sobre qualquer app com Deixar passar, Descartar e Editar, em vez de na janela flutuante.';

  @override
  String get holdNotifyBlocked =>
      'As notificações não podem aparecer agora: estão desativadas para o HttpSapsan ou o Não perturbe está ativado.';

  @override
  String get holdNotifyBlockedFloating =>
      'Enquanto isso, a janela flutuante é usada.';

  @override
  String get floatingText =>
      'Se você sair durante a captura, o HttpSapsan continua em uma janela pequena com a lista de requisições em tempo real.';

  @override
  String get shrink => 'Reduzir a uma janela flutuante';

  @override
  String get deleted => 'Excluído';

  @override
  String get decryptHttps => 'Descriptografar HTTPS';

  @override
  String get decryptHttpsText =>
      'Desativado: toda conexão TLS só é listada, não aberta';

  @override
  String get autoBypass => 'Excluir hosts que rejeitam o certificado';

  @override
  String get autoBypassText =>
      'O app continua funcionando; o host mostra só metadados';

  @override
  String get blockQuic => 'Bloquear QUIC (HTTP/3)';

  @override
  String get blockQuicText =>
      'Os apps voltam para HTTP/2 sobre TCP, que pode ser descriptografado';

  @override
  String get privateDnsNote =>
      'DNS particular ativado: alguns hosts podem continuar criptografados';

  @override
  String get timeSend => 'Envio';

  @override
  String get timeWait => 'Espera do servidor';

  @override
  String get timeReceive => 'Recebimento';

  @override
  String get connReused => 'A conexão já estava aberta';

  @override
  String get keepHistory => 'Guardar as requisições';

  @override
  String get keepHistoryText => 'Por até 7 dias, só neste celular';

  @override
  String get insecure => 'Aceitar qualquer certificado de servidor';

  @override
  String get insecureText =>
      'Para servidores com certificado autoassinado. Oculta um MITM real.';

  @override
  String bodyLimit(int mb) {
    return 'Corpo mantido por requisição: $mb MB';
  }

  @override
  String get undecryptedHosts => 'Hosts sem descriptografia';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'Na lista: $n · Automáticos: $auto';
  }

  @override
  String get advancedSettings => 'Avançado';

  @override
  String get insecureOn => 'Qualquer certificado de servidor é aceito';

  @override
  String get neverDecrypt => 'Nunca descriptografar estes hosts';

  @override
  String get bypassHelper => 'Um por linha, * corresponde a qualquer coisa';

  @override
  String autoBypassed(int n) {
    return 'Hosts excluídos automaticamente ($n)';
  }

  @override
  String get autoBypassedText =>
      'Os apps rejeitaram o certificado para estes. A lista fica até o certificado ser instalado ou trocado; redefina para tentar de novo agora.';

  @override
  String get resetAll => 'Redefinir tudo';

  @override
  String get done => 'Concluído';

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
  String get saveAsFile => 'Salvar como arquivo';

  @override
  String get bodyParts => 'Partes';

  @override
  String binaryBody(String size) {
    return 'Corpo binário, $size';
  }

  @override
  String get binaryBodySent =>
      'É enviado como está, byte a byte. Limpe-o para digitar um corpo de texto.';

  @override
  String savedTruncated(String p, String size) {
    return 'Salvo em $p. O corpo foi cortado no limite de tamanho: só os primeiros $size foram salvos.';
  }

  @override
  String get savePart => 'Salvar';

  @override
  String get bodyModeRaw => 'Bruto';

  @override
  String get bodyModeMultipart => 'Formulário (multipart)';

  @override
  String get pickFile => 'Escolher arquivo';

  @override
  String get replaceFile => 'Substituir arquivo';

  @override
  String get removeFile => 'Remover arquivo';

  @override
  String fileTooLarge(String size) {
    return 'O arquivo é maior que $size: não pode ser usado como corpo.';
  }

  @override
  String get fileReadFailed => 'Não foi possível ler o arquivo.';

  @override
  String get formTextField => 'Campo de texto';

  @override
  String get formFileField => 'Campo de arquivo';

  @override
  String get formNoFile => 'Nenhum arquivo escolhido';

  @override
  String get formUnnamedFile => 'Arquivo sem nome';

  @override
  String get formEmpty =>
      'Ainda não há campos. Adicione um campo de texto ou de arquivo.';

  @override
  String get formRemoveField => 'Remover campo';

  @override
  String get interceptTitle => 'Interceptação';

  @override
  String get interceptRulesMenu => 'Regras de interceptação';

  @override
  String get interceptToggle => 'Interceptar';

  @override
  String get interceptOffText =>
      'Reter as requisições que batem com as regras até você decidir aqui ou no navegador do computador';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ativada: $n regras retêm requisições',
      one: 'Ativada: $n regra retém requisições',
      zero: 'Ativada, mas nenhuma regra retém nada',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Vai reter desde a primeira requisição após “Iniciar”. “Parar” a desativa.';

  @override
  String get interceptShieldTooltip => 'Interceptação ativada';

  @override
  String get interceptNoDecider =>
      'A interceptação está ativada, mas a janela flutuante e o modo desktop estão desativados. Assim que você sair do HttpSapsan ninguém poderá decidir, então as requisições passam sem ser retidas.';

  @override
  String get interceptOpenDesktop => 'Modo desktop';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições retidas',
      one: '$n requisição retida',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Toque numa requisição para decidir ou deixe todas passarem sem mudanças.';

  @override
  String get interceptReleaseAll => 'Deixar todas passarem';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições liberadas',
      one: '$n requisição liberada',
      zero: 'Nada estava retido',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'As requisições retidas aparecem no topo de Tráfego. Deixe passar, edite ou descarte aqui, na janela flutuante ou na página web do computador (modo desktop). Elas só ficam retidas enquanto um desses estiver aberto.';

  @override
  String get interceptQuicNote =>
      'Enquanto a interceptação está ativada, o QUIC (HTTP/3) é bloqueado, e os apps passam para HTTP/2 ou HTTP/1.1, que podem ser retidos.';

  @override
  String get interceptRules => 'Regras';

  @override
  String get interceptNoRules =>
      'Ainda não há regras. Sem uma regra que intercepte, nada é retido.';

  @override
  String get interceptAddRule => 'Adicionar regra';

  @override
  String get interceptTimer => 'Tempo para decidir';

  @override
  String interceptSeconds(int n) {
    return '$n s';
  }

  @override
  String get interceptTimerText =>
      'Os apps costumam esperar de 10 a 30 segundos por uma resposta.';

  @override
  String get interceptAutoAction => 'Quando o tempo acabar';

  @override
  String get interceptAutoForward => 'Deixar passar sem mudanças';

  @override
  String get interceptAutoSynthetic => 'Descartar com 502 Bad Gateway';

  @override
  String get interceptAutoSyntheticText =>
      'O app recebe um erro do HttpSapsan, o servidor não recebe nada';

  @override
  String get interceptAutoAbort => 'Fechar a conexão';

  @override
  String get interceptAutoAbortText =>
      'O app vê a conexão cair e pode enviar a requisição de novo';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'No máximo $held requisições ficam retidas ao mesmo tempo, $perAppHost por app e host, com corpo de até $mb MB. O resto passa sem esperar.';
  }

  @override
  String get interceptNewRule => 'Nova regra';

  @override
  String get interceptEditRule => 'Regra';

  @override
  String get interceptActionHold => 'Interceptar';

  @override
  String get interceptActionSkip => 'Não interceptar';

  @override
  String get interceptActionHoldText =>
      'As requisições que batem esperam sua decisão.';

  @override
  String get interceptActionSkipText =>
      'As requisições que batem nunca são retidas, digam o que disserem as outras regras.';

  @override
  String get interceptApp => 'App';

  @override
  String get interceptAnyApp => 'Qualquer app';

  @override
  String get interceptAppPackageHint => 'Pacote, ex. com.example.app';

  @override
  String get interceptAddPackage => 'Adicionar pacote';

  @override
  String get interceptHost => 'Host';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Vários separados por vírgula. Vazio: qualquer host. *.example.com cobre os subdomínios, mas não o próprio example.com.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'Não é um host: $hosts. Digite um nome como api.example.com, sem https:// nem caminho; a porta depois de dois-pontos.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'Não é um host: $hosts. Digite um nome como api.example.com, sem https:// nem caminho.';
  }

  @override
  String get interceptAnyHost => 'qualquer host';

  @override
  String get interceptPath => 'Caminho';

  @override
  String get interceptPathPrefix => 'Começa com';

  @override
  String get interceptPathGlob => 'Máscara com *';

  @override
  String get interceptPathHelp =>
      'Vazio: qualquer caminho. O início é comparado junto com a query string.';

  @override
  String get interceptPathPrefixStar =>
      '\"Começa com\" compara o texto como está, incluindo *. Para uma máscara, escolha \"Máscara com *\".';

  @override
  String get interceptMethods => 'Métodos';

  @override
  String get interceptAnyMethod => 'Nenhum escolhido: qualquer método.';

  @override
  String get interceptHttpsOnly => 'Só HTTPS';

  @override
  String get interceptHttpsOnlyText =>
      'Esta regra não retém requisições por HTTP simples';

  @override
  String get interceptSave => 'Salvar';

  @override
  String get interceptDeleteRule => 'Excluir regra';

  @override
  String get interceptRuleDeleted => 'Regra excluída';

  @override
  String heldSection(int n) {
    return 'Retidas ($n)';
  }

  @override
  String get heldBadge => 'Retida';

  @override
  String get heldForward => 'Deixar passar';

  @override
  String get heldDrop => 'Descartar';

  @override
  String get heldDropHint =>
      'Descartar: o app recebe 502 Bad Gateway e o servidor não recebe nada';

  @override
  String get heldEdit => 'Editar';

  @override
  String get heldEditForward => 'Editar e deixar passar';

  @override
  String get heldForwardUnchanged => 'Deixar passar sem mudanças';

  @override
  String heldExtend(int n) {
    return '+$n s';
  }

  @override
  String get heldExtendHint =>
      'O app pode parar de esperar antes: o OkHttp costuma esperar 10 s';

  @override
  String get heldSkipHost => 'Não reter este host';

  @override
  String get heldSkipPath => 'Não reter este caminho';

  @override
  String get heldCopyToComposer => 'Abrir uma cópia no editor';

  @override
  String get heldMore => 'Mais ações';

  @override
  String heldAutoForwardIn(int n) {
    return 'Passa sozinha em $n s';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Será descartada sozinha em $n s';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'A conexão será fechada em $n s';
  }

  @override
  String get heldSendAnyway => 'Enviar mesmo assim';

  @override
  String get heldSendCopy => 'Enviar uma cópia';

  @override
  String get heldGoneText =>
      'O app parou de esperar, então a requisição não chegou ao servidor. O HttpSapsan pode enviá-la por conta própria; a resposta aparece na lista.';

  @override
  String get heldTruncatedTitle => 'O corpo foi cortado';

  @override
  String get heldTruncatedText =>
      'Só o início do corpo foi salvo (o limite de corpo nas Configurações) e a requisição completa saiu com o app. O servidor vai receber o corpo cortado.';

  @override
  String get heldSendTruncated => 'Enviar cortado';

  @override
  String get heldOutcomeForwarded => 'Passou sem mudanças';

  @override
  String get heldOutcomeModified => 'Editada e enviada';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Descartada: o app recebeu $status';
  }

  @override
  String get heldOutcomeAborted => 'Conexão fechada';

  @override
  String get heldOutcomeAutoForwarded => 'O tempo acabou: passou sem mudanças';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'O tempo acabou: descartada, o app recebeu $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'O tempo acabou: conexão fechada';

  @override
  String get heldOutcomeGone => 'O app não espera mais';

  @override
  String get heldOutcomeReleased => 'Passou sem decisão';

  @override
  String get heldDecidedWeb => 'Decidido na página web';

  @override
  String get heldDecidedPhone => 'Decidido no celular';

  @override
  String heldInvalid(String error) {
    return 'Não aceito: $error';
  }

  @override
  String get heldErrUrlSpaces =>
      'o endereço tem espaços ou caracteres de controle';

  @override
  String get heldErrOnlyPath =>
      'só o caminho e os parâmetros podem mudar: o esquema, o host e a porta ficam';

  @override
  String heldErrHeaderValue(String name) {
    return 'o valor do cabeçalho $name tem uma quebra de linha ou um caractere não permitido';
  }

  @override
  String get heldNotHeld => 'Esta requisição não está mais retida';

  @override
  String notJson(int line) {
    return 'Isto não é JSON: verifique a linha $line.';
  }

  @override
  String get rowNoName => 'Sem nome, não é enviado nem salvo.';

  @override
  String get urlWrong => 'O endereço da requisição está errado. Verifique-o.';

  @override
  String requestNotSent(String error) {
    return 'A requisição não foi enviada: $error';
  }

  @override
  String get bodyNotSaved => 'Não foi possível salvar o arquivo.';

  @override
  String interceptReleaseFailed(String error) {
    return 'Não foi possível deixar as requisições passarem: $error';
  }

  @override
  String get heldEditsKept =>
      'Suas mudanças não foram com ela. Elas continuam aqui: você pode enviá-las como cópia.';

  @override
  String get collVarNameFixed =>
      'As requisições usam este nome. Ele pode ser mudado nas variáveis da coleção.';

  @override
  String heldRuleAdded(String what) {
    return 'Regra adicionada: $what não é mais retido';
  }

  @override
  String get icClientGone =>
      'O app parou de esperar enquanto a requisição estava retida; ela não foi enviada';

  @override
  String get icRepeatAborted =>
      'Interrompida pelo HttpSapsan: a mesma requisição foi interrompida há pouco';

  @override
  String get icStoppedBefore =>
      'A captura parou antes de a requisição ser retida; ela não foi enviada';

  @override
  String get icAborted =>
      'Interrompida pela retenção do HttpSapsan: a requisição não foi enviada';

  @override
  String get icStoppedHeld =>
      'A captura parou enquanto a requisição estava retida; ela não foi enviada';

  @override
  String get mocksMenu => 'Mocks e reescritas';

  @override
  String get mocksTitle => 'Mocks e reescritas';

  @override
  String get mocksToggle => 'Mocks ativados';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n regras ativas',
      one: '$n regra ativa',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'Ativados, mas nenhuma regra está ativa';

  @override
  String get mocksOffText => 'Desativados: nenhuma regra altera nada';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mocks ativados: $n regras',
      one: 'Mocks ativados: $n regra',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Responder no lugar do servidor ou alterar requisições e respostas sozinhas, sem retê-las';

  @override
  String get mocksStayOnNote =>
      'As regras funcionam sozinhas e, ao contrário da interceptação, continuam ativas entre capturas. Desative-as aqui ao terminar.';

  @override
  String get mocksOrderNote =>
      'As regras se aplicam na ordem da lista: de cada tipo, a primeira regra ativa que corresponde. Arraste para reordenar.';

  @override
  String get mocksBypassNote =>
      'As regras não afetam o tráfego do próprio HttpSapsan nem os hosts que passam sem descriptografia (exceção).';

  @override
  String get mocksRules => 'Regras';

  @override
  String get mocksNoRules => 'Ainda não há regras.';

  @override
  String get mockAddRule => 'Adicionar regra';

  @override
  String get mockExport => 'Exportar regras';

  @override
  String get mockImport => 'Importar regras';

  @override
  String get mockResetHits => 'Zerar contadores';

  @override
  String get mockImportTitle => 'Importar regras';

  @override
  String mockImportText(String name) {
    return 'Adicionar as regras de $name depois das atuais ou substituir todas as regras por elas?';
  }

  @override
  String get mockImportAppend => 'Adicionar';

  @override
  String get mockImportReplace => 'Substituir todas';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n regras importadas',
      one: '$n regra importada',
      zero: 'Nenhuma regra importada',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n regras respondem com arquivos que não estão neste telefone. Elas estão desativadas: abra cada uma e escolha o arquivo de novo.',
      one:
          '$n regra responde com um arquivo que não está neste telefone. Ela está desativada: abra-a e escolha o arquivo de novo.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson => 'Não é um arquivo de regras (esperado JSON).';

  @override
  String get mockGotIt => 'OK';

  @override
  String get mockActionMock => 'Simular resposta';

  @override
  String get mockActionMockText =>
      'O HttpSapsan responde sozinho; o servidor não é chamado.';

  @override
  String get mockActionRewriteResponse => 'Reescrever resposta';

  @override
  String get mockActionRewriteResponseText =>
      'A requisição vai ao servidor; status, cabeçalhos ou corpo mudam na volta.';

  @override
  String get mockActionRewriteRequest => 'Reescrever requisição';

  @override
  String get mockActionRewriteRequestText =>
      'Método, caminho, parâmetros, cabeçalhos ou corpo mudam antes do envio.';

  @override
  String get mockNewRule => 'Nova regra';

  @override
  String get mockEditRule => 'Editar regra';

  @override
  String get mockDeleteRule => 'Excluir regra';

  @override
  String get mockRuleDeleted => 'Regra excluída';

  @override
  String get mockDeleteTitle => 'Excluir a regra?';

  @override
  String mockDeleteFileText(String name) {
    return 'O arquivo de corpo $name é excluído junto. Não é possível desfazer.';
  }

  @override
  String mockRuleGone(int id) {
    return 'A regra #$id não existe mais';
  }

  @override
  String get mockName => 'Nome';

  @override
  String get mockNameHint => 'Opcional, para a lista';

  @override
  String get mockMatchHeading => 'Quais requisições';

  @override
  String get mockQueryMatch => 'Parâmetro de consulta';

  @override
  String get mockQueryMatchHelp =>
      'Opcional. Valor vazio: qualquer valor. * corresponde a qualquer texto.';

  @override
  String get mockQueryNameNeeded => 'Digite o nome do parâmetro.';

  @override
  String get mockMatchesAll =>
      'Sem app, host ou caminho: a regra vale para todas as requisições descriptografadas.';

  @override
  String get mockResponseHeading => 'Resposta';

  @override
  String get mockRequestHeading => 'Requisição';

  @override
  String get mockStatus => 'Status';

  @override
  String get mockStatusKeep => 'Como vem do servidor';

  @override
  String get mockStatusHelpMock => 'De 200 a 599. Vazio: 200.';

  @override
  String get mockStatusHelpRewrite =>
      'De 200 a 599. Vazio: o status do servidor fica.';

  @override
  String get mockStatusRange => 'Um status de 200 a 599.';

  @override
  String get mockMethod => 'Método';

  @override
  String get mockKeep => 'Sem alteração';

  @override
  String get mockMethodInvalid => 'Método inválido.';

  @override
  String get mockNewPath => 'Caminho';

  @override
  String get mockNewPathHelp =>
      'Um caminho novo a partir de /, sem parâmetros. Vazio: sem alteração.';

  @override
  String get mockNewPathInvalid =>
      'Comece com /, sem ?, #, espaços, aspas, chaves, < > [ ] | \\ ^ ` ou caracteres não latinos (codifique-os com %).';

  @override
  String get mockQueryOps => 'Parâmetros de consulta';

  @override
  String get mockHeaders => 'Cabeçalhos';

  @override
  String get mockHeaderOps => 'Alterações de cabeçalhos';

  @override
  String get mockHeadersHelp =>
      'Content-Length vem do corpo. Sem Content-Type, o tipo é detectado pelo texto ou pelo arquivo.';

  @override
  String get mockHttpsOnlyText =>
      'Requisições por HTTP simples não correspondem a esta regra';

  @override
  String get mockResponseBodyHint => 'Corpo da resposta';

  @override
  String get mockAddHeader => 'Adicionar cabeçalho';

  @override
  String get mockAddParam => 'Adicionar parâmetro';

  @override
  String get mockRemoveRow => 'Remover';

  @override
  String get mockOpSet => 'Definir';

  @override
  String get mockOpAdd => 'Adicionar';

  @override
  String get mockOpRemove => 'Remover';

  @override
  String mockHeaderInvalid(String name) {
    return 'Não é um nome de cabeçalho: $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return 'O HttpSapsan define $name; não pode ser alterado.';
  }

  @override
  String get mockValueBreak => 'O valor não pode ter quebras de linha.';

  @override
  String get mockQueryInvalid =>
      'Um parâmetro não pode ter caracteres de controle.';

  @override
  String get mockBodyNone => 'Vazio';

  @override
  String get mockBodyInline => 'Texto';

  @override
  String get mockBodyFile => 'Arquivo';

  @override
  String get mockBodyFindReplace => 'Localizar e substituir';

  @override
  String get mockBodyNoneHelp => 'A resposta não tem corpo.';

  @override
  String get mockBodyKeepHelp => 'O corpo segue como está.';

  @override
  String mockInlineHelp(String size) {
    return '$size de 1 MB. Para um corpo maior, escolha Arquivo.';
  }

  @override
  String get mockInlineTooLarge =>
      'Mais de 1 MB: escolha Arquivo para um corpo tão grande.';

  @override
  String mockBodyBinary(String size) {
    return 'Corpo binário, $size';
  }

  @override
  String get mockClear => 'Limpar';

  @override
  String get mockFileNone => 'Nenhum arquivo escolhido';

  @override
  String get mockPickFile => 'Escolher arquivo';

  @override
  String get mockReplaceFile => 'Escolher outro';

  @override
  String get mockFileHelp =>
      'Até 100 MB. O arquivo é copiado para o HttpSapsan, então a regra continua funcionando se o original for apagado. Ele é enviado do disco, não da memória.';

  @override
  String get mockFileTooLarge => 'O arquivo passa de 100 MB.';

  @override
  String get mockFilesFull =>
      'Os arquivos de corpo já ocupam 1 GB. Primeiro exclua regras com arquivos.';

  @override
  String mockFileFailed(String error) {
    return 'Não foi possível copiar o arquivo: $error';
  }

  @override
  String get mockFind => 'Localizar';

  @override
  String get mockReplaceWith => 'Substituir por';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Ignorar maiúsculas';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 inserem os grupos encontrados.';

  @override
  String get mockAddPair => 'Adicionar par';

  @override
  String get mockFindEmpty => 'Digite o texto a localizar.';

  @override
  String mockTooManyPairs(int n) {
    return 'No máximo $n pares.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Os pares se aplicam em ordem ao corpo descompactado (gzip, br e outros), até 16 MB; o resultado vai sem compressão. Se nada for encontrado, o corpo segue como estava.';

  @override
  String get mockDelay => 'Atraso';

  @override
  String get mockNoDelay => 'Nenhum';

  @override
  String get mockDelayHelp => 'Segura a resposta por até 60 s: uma rede lenta.';

  @override
  String get mockWarnSwitchOff =>
      'Os mocks estão desativados: a regra é salva, mas não faz nada até serem ativados.';

  @override
  String get mockWarnOwnApp =>
      'O tráfego do próprio HttpSapsan nunca é alterado: esta regra nunca se aplica.';

  @override
  String get mockWarnNotCaptured =>
      'Nenhum dos apps da regra está sendo capturado: ela só se aplica quando algum for.';

  @override
  String mockWarnBypass(String hosts) {
    return 'Em alguns ou em todos os apps, estes hosts passam sem descriptografia (exclusão), então a regra não se aplica ali: $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Aplicada $n vezes',
      one: 'Aplicada uma vez',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Ainda não aplicada';

  @override
  String mockShadowed(String name) {
    return 'Sem efeito: “$name” vem antes para as mesmas requisições';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Sem efeito: o mock “$name” responde a essas requisições';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cabeçalhos',
      one: '$n cabeçalho',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n parâmetros',
      one: '$n parâmetro',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Usar o tipo do arquivo: $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n substituições',
      one: '$n substituição',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'sem corpo';

  @override
  String mockBodyInlineSize(String size) {
    return 'corpo $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'arquivo $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'atraso $time';
  }

  @override
  String get mockTag => 'Mock';

  @override
  String get rewrittenTag => 'Reescrita';

  @override
  String get mockFromResponse => 'Criar mock com esta resposta';

  @override
  String get mockFromRequest => 'Criar mock';

  @override
  String get mockTraceTitle => 'Regras de mocks';

  @override
  String mockTraceAnswered(String rule) {
    return 'Respondida pela regra $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Resposta reescrita pela regra $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Requisição reescrita pela regra $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'O servidor respondeu $status';
  }

  @override
  String get mockTraceBodyChanged => 'O corpo foi alterado.';

  @override
  String mockTraceDelay(String time) {
    return 'Atrasada $time';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'A regra $rule correspondeu, mas foi ignorada: $reason';
  }

  @override
  String get mockTraceOriginalRequest => 'Requisição como o app enviou';

  @override
  String get mockTraceOriginalHeaders => 'Cabeçalhos como o servidor enviou';

  @override
  String get mockSkipTooLarge => 'o corpo passa de 16 MB';

  @override
  String get mockSkipSlow => 'o corpo chegou devagar demais';

  @override
  String get mockSkipStreaming => 'um fluxo (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'o corpo não pode ser descompactado';

  @override
  String get mockSkipFileMissing => 'o arquivo de corpo sumiu';

  @override
  String get mockSkipClientBody => 'não foi possível ler o corpo da requisição';

  @override
  String get mockErrFileMissing =>
      'O arquivo de corpo sumiu; escolha-o de novo.';

  @override
  String get mockErrNoFlow => 'A requisição não está mais na lista.';

  @override
  String get mockErrNoResponse => 'A requisição não tem resposta para copiar.';

  @override
  String get mockErrNotEnded => 'A resposta ainda não terminou.';

  @override
  String get mockErrTruncated =>
      'O corpo da resposta foi cortado no limite de captura, então não pode ser copiado inteiro.';

  @override
  String get mockErrUndecodable =>
      'O corpo da resposta não pode ser descompactado.';

  @override
  String mockErrRegex(String detail) {
    return 'Expressão regular inválida: $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return 'No máximo $n regras.';
  }

  @override
  String get mockSkipBadUrl => 'não foi possível montar a nova URL';

  @override
  String get mockErrReplaceLong =>
      'Um texto de busca ou de substituição passa de 64 KB.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Os corpos de texto de todas as regras ocupam juntos mais de $max MB. Salve os grandes como arquivos.';
  }

  @override
  String get welcomeTitle => 'Boas-vindas ao HttpSapsan!';

  @override
  String get welcomeAll => 'Aonde eles se conectam';

  @override
  String get welcomeAllText =>
      'Escolha um app e veja com quais servidores ele fala, quando e quantos dados transfere.';

  @override
  String get welcomeContentText =>
      'Normalmente isso é criptografado. Para ler o conteúdo é preciso um certificado, e vamos mostrar como instalar.';

  @override
  String get welcomeMetaText =>
      'Alguns apps não confiam em um certificado assim. O conteúdo deles não abre, mas você ainda vê as conexões.';

  @override
  String get welcomeRootText => 'Com root serão bem menos.';

  @override
  String get welcomeVpn => 'Seus dados ficam com você';

  @override
  String get welcomeVpnText =>
      'Para ver o tráfego, o HttpSapsan liga uma VPN neste próprio telefone. Só passam por ela os apps que você escolher, e só depois de tocar em Iniciar. O HttpSapsan lê e registra o tráfego deles e o repassa aos servidores deles. O que é capturado não é enviado ao desenvolvedor do HttpSapsan. O registro fica no telefone e só chega a um computador se você mesmo ativar o modo desktop.';

  @override
  String get agree => 'Concordo';

  @override
  String get caSave => 'Salve o certificado';

  @override
  String get caInstall => 'Instale-o nas Configurações';

  @override
  String get caPick =>
      'No fim, escolha o arquivo salvo em Download/HttpSapsan. Quando você voltar, esta tela se atualiza sozinha.';

  @override
  String caOtherPath(String label) {
    return 'Não aparece? Pesquise “$label” nas Configurações.';
  }

  @override
  String get caNeedsLock =>
      'Este telefone não tem bloqueio de tela. O Android pode pedir que você configure um antes.';

  @override
  String get caUserDone =>
      'Navegadores, suas builds de debug e outros apps que aceitam este certificado são descriptografados. O restante aparece como “só metadados”.';

  @override
  String get caInstallTitle => 'Instalar o certificado';

  @override
  String get oldCaTitle => 'Remova o certificado antigo';

  @override
  String oldCaText(String name) {
    return '“$name” não funciona mais, mas continua entre os certificados do usuário. Abra-os e remova-o.';
  }

  @override
  String get openCerts => 'Abrir certificados';

  @override
  String get ownApp => 'Seu próprio app';

  @override
  String get ownAppText =>
      'Permita certificados do usuário na build de debug e as requisições serão descriptografadas sem root. A build de release não muda.';

  @override
  String get ownAppHave =>
      'Se o app já tem este arquivo, adicione só o bloco debug-overrides.';

  @override
  String get ownAppPins =>
      'Se o app fixa certificados no código (CertificatePinner do OkHttp), desative isso na build de debug.';

  @override
  String get ownAppFlutter =>
      'Flutter: o Dart não lê este arquivo. Inclua o certificado salvo na build de debug e passe-o para SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'Como permitir';

  @override
  String get firefoxSteps =>
      'No Firefox, abra Configurações, Sobre o Firefox, toque no logotipo cinco vezes e ative “Use third party CA certificates” nas configurações secretas.';

  @override
  String get newRequest => 'Nova requisição';

  @override
  String get urlNeeded => 'Digite o endereço da requisição.';

  @override
  String get importCurl => 'Importar cURL';

  @override
  String get curlImported => 'A requisição foi preenchida a partir do cURL.';

  @override
  String curlIgnored(String options) {
    return 'Não considerado: $options.';
  }

  @override
  String curlFiles(String files) {
    return 'Escolha de novo no telefone: $files.';
  }

  @override
  String get curlReplaces => 'O que está preenchido agora será substituído.';

  @override
  String get curlNotCurl => 'Isto não é um comando curl.';

  @override
  String get curlNoUrl => 'O comando não tem endereço.';

  @override
  String get curlUnclosedQuote =>
      'Há aspas não fechadas no comando: talvez só uma parte tenha sido copiada.';

  @override
  String get curlFill => 'Preencher';

  @override
  String get collections => 'Coleções';

  @override
  String get collEmptyTitle => 'Ainda não há coleções';

  @override
  String get collEmptyText =>
      'Guarde aqui requisições para enviá-las de novo ou importe uma coleção do Postman.';

  @override
  String get collNew => 'Nova coleção';

  @override
  String get collName => 'Nome da coleção';

  @override
  String get collImport => 'Importar';

  @override
  String get collExport => 'Exportar para o Postman';

  @override
  String get collRename => 'Renomear';

  @override
  String get collCreate => 'Criar';

  @override
  String collDeleteTitle(String name) {
    return 'Excluir “$name”?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'A coleção com $n requisições será excluída do telefone. Não é possível desfazer.',
      one:
          'A coleção com $n requisição será excluída do telefone. Não é possível desfazer.',
      zero:
          'A coleção vazia será excluída do telefone. Não é possível desfazer.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'A pasta com $n requisições será excluída da coleção. Não é possível desfazer.',
      one:
          'A pasta com $n requisição será excluída da coleção. Não é possível desfazer.',
      zero: 'A pasta vazia será excluída da coleção. Não é possível desfazer.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'A requisição será excluída da coleção. Não é possível desfazer.';

  @override
  String collImported(String name, String requests) {
    return '“$name” importada: $requests';
  }

  @override
  String get collNoRequests =>
      'Ainda não há requisições. Toque e segure uma requisição no tráfego e escolha “Salvar na coleção”.';

  @override
  String get collSaveTo => 'Salvar na coleção';

  @override
  String collSavedTo(String name) {
    return 'Salvo em “$name”';
  }

  @override
  String collSavedNoBody(String name) {
    return 'Salvo em “$name” sem o corpo: ele não foi gravado por inteiro';
  }

  @override
  String collAlreadyIn(String name) {
    return '“$name” já tem esta requisição';
  }

  @override
  String collAllIn(String name) {
    return '“$name” já tem todas estas requisições';
  }

  @override
  String collNoBodyN(int n) {
    return 'sem corpo completo: $n';
  }

  @override
  String get collFlowGone => 'A requisição não está mais entre as capturadas.';

  @override
  String get collFiles =>
      'Arquivos não ficam em uma coleção do Postman: escolha-os de novo antes de enviar.';

  @override
  String get collSaved => 'Salvo';

  @override
  String get collVars => 'Variáveis';

  @override
  String collVarsPick(String name) {
    return 'O que estiver marcado vira variáveis de “$name”. Os valores já foram tirados das requisições.';
  }

  @override
  String get collVarsOffer => 'Sugeridas';

  @override
  String get collVarsMore => 'Podem ser adicionadas';

  @override
  String collVarsSave(int n) {
    return 'Salvar, variáveis: $n';
  }

  @override
  String get collVarsNone => 'Sem variáveis';

  @override
  String collVarInUrl(String name) {
    return '$name na URL';
  }

  @override
  String get collVarUpdate => 'será atualizada';

  @override
  String get collVarOld =>
      'A coleção tem outro valor, ele será trocado por este.';

  @override
  String get collVarBefore => 'Antes e depois';

  @override
  String get collVarSkip => 'Não transformar';

  @override
  String get collVarTaken => 'Esse nome já existe';

  @override
  String get collVarBadName => 'O nome não pode ter chaves';

  @override
  String collVarsHint(String example) {
    return 'Escreva $example em uma requisição e o valor entra no envio.';
  }

  @override
  String get collVarsEmpty => 'Ainda não há variáveis';

  @override
  String get collVarAdd => 'Adicionar variável';

  @override
  String get collVarsFresh =>
      'O token expirou? Salve o host nesta coleção de novo ou cole aqui o novo valor: ele muda em todas as requisições.';

  @override
  String collVarDeleteText(int n) {
    return 'Requisições que não serão enviadas sem ela: $n';
  }

  @override
  String get collVarOff => 'desativada';

  @override
  String get collVarOn => 'Ativada';

  @override
  String get collExportTitle => 'Exportar também os valores?';

  @override
  String get collExportText =>
      'As variáveis podem ter tokens e chaves. O que está escrito nas próprias requisições vai para o arquivo como está.';

  @override
  String get collExportWith => 'Com os valores';

  @override
  String get collExportEmpty => 'Sem os valores';

  @override
  String collSavedVarsN(int n) {
    return 'variáveis: $n';
  }

  @override
  String get collErrGone => 'A coleção não existe mais.';

  @override
  String get collErrItemGone => 'Este item não está mais na coleção.';

  @override
  String collErrTooMany(int n) {
    return 'Pode haver no máximo $n coleções. Exclua uma primeiro.';
  }

  @override
  String collNoValue(String names) {
    return 'Sem valor para: $names';
  }

  @override
  String get collErrUrl => 'A URL deve começar com http:// ou https://';

  @override
  String get collErrNotJson => 'Não é um arquivo de coleção (JSON esperado).';

  @override
  String get collErrFormat =>
      'Não é uma coleção do Postman no formato v2.1 ou v2.0.';

  @override
  String get collErrComplex =>
      'O arquivo da coleção está corrompido ou é complexo demais.';

  @override
  String get collErrStorage =>
      'Não foi possível gravar no armazenamento do telefone. Verifique se há espaço livre.';

  @override
  String collErrTooLarge(int mb) {
    return 'Uma coleção pode ter no máximo $mb MB.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'Uma coleção pode ter no máximo $n pastas e requisições.';
  }

  @override
  String get welcomeIntro => 'Veja o que seus apps conversam com a internet.';

  @override
  String get welcomeContent => 'O que eles enviam';

  @override
  String get welcomeMeta => 'O que pode continuar fechado';

  @override
  String get certInstall => 'Instalar o certificado';

  @override
  String get certWhy => 'Para que serve o certificado';

  @override
  String get certWhyText =>
      'Os apps criptografam quase tudo o que enviam. Com este certificado, o HttpSapsan pode mostrar o conteúdo, e não só os endereços. Ele foi criado no seu telefone, e a chave nunca sai daqui.';

  @override
  String get certByRoot => 'Instalar com root';

  @override
  String get certByHand => 'Instalar manualmente';

  @override
  String get certNext => 'Avançar';

  @override
  String get certSaveText =>
      'O arquivo vai aparecer na pasta Download/HttpSapsan. No próximo passo você o escolhe nas configurações do telefone.';

  @override
  String certPickFile(String name) {
    return 'Escolha o arquivo $name';
  }

  @override
  String get certNotYet =>
      'O certificado ainda não apareceu. Abra as configurações de novo e siga todos os passos até o fim.';

  @override
  String get certDone => 'Pronto, o certificado está instalado';

  @override
  String get certDoneUser =>
      'Agora você pode ler o conteúdo dos navegadores e de outros apps que confiam neste certificado. Nos demais, verá o endereço, a hora e o tamanho.';

  @override
  String get certDoneSystem =>
      'Agora você pode ler o conteúdo da maioria dos apps. Depois de reiniciar o telefone, será preciso instalar o certificado de novo. Para evitar isso, salve o módulo Magisk na tela Certificado.';

  @override
  String get findings => 'Falhas de segurança';

  @override
  String get findingsText =>
      'Procura vazamentos e pontos fracos nas requisições capturadas. Nada sai do telefone.';

  @override
  String get findingsNone => 'Nada encontrado';

  @override
  String get findingsNoneText =>
      'Os vazamentos e pontos fracos das requisições capturadas aparecerão aqui.';

  @override
  String get findingsHigh => 'Altas';

  @override
  String get findingsMedium => 'Médias';

  @override
  String get findingsLow => 'Baixas';

  @override
  String get findingsFalse => 'Falsas';

  @override
  String get findingsSaveFalse => 'Salvar as falsas em um arquivo';

  @override
  String get findingsNoFalse => 'Nenhuma falha marcada como falsa ainda';

  @override
  String get findingsOpen => 'Abertas';

  @override
  String get findingsConfirmed => 'Confirmadas';

  @override
  String get findingsNoOpen => 'Nenhuma falha aberta';

  @override
  String get findingsNoOpenText => 'As novas aparecerão aqui.';

  @override
  String get findingsNoConfirmed => 'Nenhuma falha confirmada ainda';

  @override
  String get findingsNoConfirmedText =>
      'Abra uma falha e toque em “Confirmada” se o problema for real.';

  @override
  String get findingsNoFalseText =>
      'Abra uma falha e toque em “Falsa” se não houver problema.';

  @override
  String get finding => 'Falha';

  @override
  String get findingCheck => 'verificar';

  @override
  String get findingConfirmed => 'Confirmada';

  @override
  String get findingFalse => 'Falsa';

  @override
  String get findingWhy => 'Por que isso importa';

  @override
  String get findingFix => 'Como corrigir';

  @override
  String get findingRequests => 'Requisições com esta falha';

  @override
  String get findingSave => 'Salvar';

  @override
  String get findingSaved => 'Salva';

  @override
  String get findingSavedText =>
      'Salva com a requisição. Ela continua em “Falhas salvas” mesmo que você exclua o tráfego.';

  @override
  String get findingsSaved => 'Falhas salvas';

  @override
  String get findingsSavedNone => 'Nenhuma falha salva';

  @override
  String get findingsSavedNoneText =>
      'Abra uma falha e toque em “Salvar”. Ela continua aqui mesmo sem a requisição, o host ou o app.';

  @override
  String get findingUnsaveTitle => 'Excluir a falha salva?';

  @override
  String get findingUnsaveText =>
      'As requisições salvas com ela também serão excluídas.';

  @override
  String get findingRequestHeader => 'Cabeçalho da requisição';

  @override
  String get findingResponseHeader => 'Cabeçalho da resposta';

  @override
  String get riskHigh => 'Alto';

  @override
  String get riskMedium => 'Médio';

  @override
  String get riskLow => 'Baixo';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n altas',
      one: '$n alta',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n médias',
      one: '$n média',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n baixas',
      one: '$n baixa',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'O app envia uma chave secreta: $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Chave secreta em uma resposta: $name';
  }

  @override
  String get fdSecretWhy =>
      'Quem vê este tráfego pode pegar a chave e agir em nome do serviço: ler os dados ou gastar o dinheiro dele.';

  @override
  String get fdSecretFix =>
      'Revogue a chave, emita uma nova e guarde-a só no servidor.';

  @override
  String fdTokenElsewhere(String host) {
    return 'O token de $host vai para outro site';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Quem recebe o token pode entrar como o usuário.';

  @override
  String get fdTokenElsewhereFix =>
      'Envie o token só ao servidor que o emitiu.';

  @override
  String get fdPasswordUrl => 'Senha na URL';

  @override
  String get fdPasswordUrlWhy =>
      'As URLs ficam nos registros do servidor, e a senha fica com elas.';

  @override
  String get fdPasswordUrlFix =>
      'Envie a senha no corpo de uma requisição POST.';

  @override
  String get fdTokenUrl => 'Token de acesso na URL';

  @override
  String get fdTokenUrlWhy =>
      'As URLs ficam em registros e históricos. Quem as lê ali entra na conta.';

  @override
  String get fdTokenUrlFix => 'Envie o token no cabeçalho Authorization.';

  @override
  String get fdCleartextLogin => 'Login sem criptografia';

  @override
  String get fdCleartextLoginWhy =>
      'Qualquer pessoa no mesmo Wi-Fi vê a senha ou a sessão e pode entrar como o usuário.';

  @override
  String get fdCleartext => 'Requisições sem criptografia';

  @override
  String get fdCleartextWhy =>
      'Qualquer pessoa no mesmo Wi-Fi pode lê-las e alterá-las.';

  @override
  String get fdPersonalClear => 'Dados pessoais sem criptografia';

  @override
  String get fdPersonalClearWhy =>
      'Qualquer pessoa no mesmo Wi-Fi pode ler o telefone, o nome ou a data de nascimento do usuário.';

  @override
  String get rulesTitle => 'Regras de segurança';

  @override
  String get rulesBuiltin => 'Regras integradas';

  @override
  String get rulesBuiltinNote =>
      'O analisador funciona com estas regras. Toque em uma para vê-la por inteiro. Não podem ser editadas, mas qualquer uma pode ser desativada ou servir de base para a sua.';

  @override
  String get ruleNotReported => 'Nível baixo: desativada até você ativar.';

  @override
  String get rulesSearchHint => 'Nome, id, padrão ou campo';

  @override
  String get ruleDeleted => 'Regra excluída';

  @override
  String get ruleMakeOwn => 'Criar a minha a partir dela';

  @override
  String get rulesNone => 'Ainda sem regras';

  @override
  String get rulesNoneText =>
      'Adicione uma regra ou importe um conjunto compartilhado para verificar o tráfego com seus padrões.';

  @override
  String get ruleAdd => 'Adicionar regra';

  @override
  String get ruleEdit => 'Editar regra';

  @override
  String get ruleTitleLabel => 'Título do achado';

  @override
  String get ruleLevel => 'Nível';

  @override
  String get rulePatternKind => 'Correspondência';

  @override
  String get ruleContains => 'Contém';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Ignorar maiúsculas';

  @override
  String get ruleWhere => 'Onde procurar';

  @override
  String get ruleWhereHint => 'Deixe vazio para procurar em tudo.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'Cabeçalhos da requisição';

  @override
  String get ruleWhereReqBody => 'Corpo da requisição';

  @override
  String get ruleWhereRespHeader => 'Cabeçalhos da resposta';

  @override
  String get ruleWhereRespBody => 'Corpo da resposta';

  @override
  String get ruleHost => 'Host (opcional)';

  @override
  String get ruleMethod => 'Método (opcional)';

  @override
  String get ruleWhyLabel => 'Por que importa (opcional)';

  @override
  String get ruleFixLabel => 'Como corrigir (opcional)';

  @override
  String get ruleDelete => 'Excluir';

  @override
  String get ruleNeedsPattern => 'Uma regra precisa de título e padrão';

  @override
  String get regexGroupUnclosed => 'O parêntese ( não está fechado';

  @override
  String get regexGroupUnopened => 'Um parêntese ) a mais';

  @override
  String get regexClassUnclosed => 'O colchete [ não está fechado';

  @override
  String get regexNothingToRepeat => 'Não há nada antes para repetir';

  @override
  String get regexLookAround => '(?=…), (?!…) e (?<=…) não são suportados';

  @override
  String get regexBackReference =>
      'Referências a grupos, como \\1, não são suportadas';

  @override
  String get regexEscape => 'Sequência desconhecida depois de \\';

  @override
  String get regexTooBig => 'O padrão é grande demais';

  @override
  String regexBad(String reason) {
    return 'Erro na regex: $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, caractere $n';
  }

  @override
  String get rulesMine => 'Minhas regras';

  @override
  String rulesOnN(int n) {
    return 'Ativas ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Inativas ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return '$on de $n ativas';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n de $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Mostrar mais ($n)';
  }

  @override
  String get rulesSort => 'Ordenar';

  @override
  String get rulesSortId => 'Por número';

  @override
  String get rulesSortName => 'Por nome';

  @override
  String get rulesSortLevel => 'Nível alto primeiro';

  @override
  String ruleBasedOn(String id) {
    return 'Baseada em $id';
  }

  @override
  String get ruleBasedOnText =>
      'A verificação é a mesma da regra integrada, com as condições. O título, o nível, o host, o método e as listas abaixo são seus.';

  @override
  String get ruleWordsHint =>
      'Separadas por vírgulas. Vazio: como na regra integrada.';

  @override
  String get ruleNeedsTitle => 'Uma regra precisa de título';

  @override
  String ruleBuiltinOn(String id) {
    return '$id continua ativa e vai encontrar o mesmo';
  }

  @override
  String get ruleTurnOff => 'Desativar';

  @override
  String get rulesImport => 'Importar';

  @override
  String get rulesExport => 'Exportar';

  @override
  String get rulesBadFile => 'Esse arquivo não é uma lista de regras';

  @override
  String get settingsRules => 'Regras de segurança';

  @override
  String get settingsRulesText =>
      'Suas regras e as da comunidade para a verificação do tráfego';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n regras adicionadas',
      one: '$n regra adicionada',
      zero: 'Sem novas regras',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Mude para HTTPS e desative o HTTP simples no app.';

  @override
  String get fdJwtUnsigned => 'Token sem assinatura';

  @override
  String fdJwtGuessable(String key) {
    return 'Token com chave fácil de adivinhar: $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'Qualquer pessoa pode criar um token assim para qualquer usuário e entrar com ele.';

  @override
  String get fdJwtForgeFix =>
      'Assine os tokens com uma chave longa e aleatória e recuse os que não têm assinatura.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'O token vale por $n dias',
      one: 'O token vale por $n dia',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'O token nunca expira';

  @override
  String get fdJwtLongWhy =>
      'Um token roubado continua funcionando durante todo esse tempo.';

  @override
  String get fdJwtLongFix =>
      'Emita tokens de minutos ou horas e renove-os com um refresh token.';

  @override
  String get fdPasswordAnswer => 'Senha em uma resposta';

  @override
  String get fdPasswordAnswerWhy =>
      'O servidor nunca deve devolver uma senha, nem como hash: um hash pode ser quebrado.';

  @override
  String get fdPasswordAnswerFix => 'Remova este campo da resposta.';

  @override
  String fdClientTrusted(String field) {
    return 'O app define “$field” sozinho';
  }

  @override
  String get fdClientTrustedWhy =>
      'Se o servidor acreditar, qualquer pessoa pode colocar o próprio valor. Mude-o na requisição e veja o que o servidor faz.';

  @override
  String get fdClientTrustedFix =>
      'Calcule o valor no servidor e ignore o que chegou.';

  @override
  String fdObjectId(String name) {
    return 'Acesso por número: $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Se o servidor não verificar o dono, outro número abre os dados de outra pessoa. Teste com duas contas suas.';

  @override
  String get fdObjectIdFix =>
      'Verifique no servidor se o registro pertence ao usuário.';

  @override
  String fdSharedLogin(String login) {
    return 'Um só login para todos: $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'O app entra com a própria conta. Qualquer pessoa pode tirar essa senha do app e usar o servidor em nome dele.';

  @override
  String get fdSharedLoginFix =>
      'Remova a senha do app, troque-a no servidor e dê acesso separado a cada usuário.';

  @override
  String get fdUrlPhone => 'Número de telefone na URL';

  @override
  String get fdUrlEmail => 'E-mail na URL';

  @override
  String get fdUrlPersonWhy =>
      'As URLs ficam nos logs de servidores e proxies, e é fácil colocar outro número ou endereço. Verifique com duas contas suas o que o servidor responde.';

  @override
  String get fdUrlPersonFix =>
      'Envie no corpo da requisição e verifique no servidor quem está pedindo.';

  @override
  String get fdLookupPhone => 'Busca de pessoa por telefone';

  @override
  String get fdLookupEmail => 'Busca de pessoa por e-mail';

  @override
  String get fdLookupWhy =>
      'Se o servidor responde a qualquer número ou endereço, dá para coletar dados de outras pessoas por tentativa. Teste com duas contas suas.';

  @override
  String get fdLookupFix => 'Devolva só os dados do usuário que entrou.';

  @override
  String fdServerError(String what) {
    return 'O erro revela detalhes internos: $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Mostra como o código e o banco de dados são feitos, o que facilita um ataque.';

  @override
  String get fdServerErrorFix =>
      'Responda com uma mensagem geral e deixe os detalhes no registro do servidor.';

  @override
  String get fdDatabase => 'Endereço do banco de dados com a senha';

  @override
  String get fdDatabaseWhy =>
      'Quem o vê pode entrar no banco de dados e ler ou mudar tudo, se ele estiver aberto à internet.';

  @override
  String get fdDatabaseFix =>
      'Troque a senha, guarde o endereço só no servidor e feche o banco de dados para conexões externas.';

  @override
  String fdServerFile(String what) {
    return 'O servidor entrega um arquivo próprio: $what';
  }

  @override
  String get fdServerFileWhy =>
      'Os arquivos do servidor não são para os usuários. Um deles costuma indicar que outros também podem ser lidos, inclusive com senhas.';

  @override
  String get fdServerFileFix =>
      'Não monte caminhos de arquivos com o que o app envia e verifique se o código é executado, e não enviado como texto.';

  @override
  String get fdJavaObject => 'O app envia um objeto Java';

  @override
  String get fdJavaObjectWhy =>
      'Se o servidor o abre sem verificar, um objeto alterado pode fazê-lo executar código de outra pessoa.';

  @override
  String get fdJavaObjectFix =>
      'Envie dados simples, como JSON. Se precisar de objetos Java, permita só classes conhecidas.';

  @override
  String get fdInternal => 'Endereço interno em uma resposta';

  @override
  String get fdInternalWhy =>
      'Mostra como é feita a rede por trás do servidor.';

  @override
  String get fdInternalFix => 'Forneça só endereços públicos.';

  @override
  String fdVersion(String version) {
    return 'O servidor informa a versão: $version';
  }

  @override
  String get fdVersionWhy =>
      'As falhas conhecidas dessa versão são fáceis de achar.';

  @override
  String get fdVersionFix => 'Oculte a versão nas configurações do servidor.';

  @override
  String get fdCard => 'Número completo do cartão em uma resposta';

  @override
  String get fdCardWhy => 'Quem recebe a resposta recebe o número do cartão.';

  @override
  String get fdCardFix => 'Envie só os quatro últimos dígitos.';

  @override
  String get fdTrackerEmail => 'O e-mail vai para a análise de dados';

  @override
  String get fdTrackerPhone =>
      'O número de telefone vai para a análise de dados';

  @override
  String get fdTrackerLocation => 'A localização vai para a análise de dados';

  @override
  String get fdTrackerIban =>
      'O número da conta bancária vai para a análise de dados';

  @override
  String get fdTrackerWhy =>
      'Outra empresa recebe dados pessoais do usuário, muitas vezes sem ele saber.';

  @override
  String get fdTrackerFix =>
      'Não envie ou use um identificador aleatório no lugar.';

  @override
  String get steps => 'Passos';

  @override
  String get stepsEmptyTitle => 'Nenhum passo ainda';

  @override
  String get stepsEmptyText =>
      'Ative as imagens da tela na Visão geral, toque em Iniciar e use o app. Cada passo mostra a tela e as requisições daquele momento.';

  @override
  String stepN(int n) {
    return 'Passo $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requisições',
      one: '$n requisição',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'Antes';

  @override
  String get stepAfter => 'Depois';

  @override
  String stepBackgroundN(int n) {
    return 'Em segundo plano: $n';
  }

  @override
  String stepMoreN(int n) {
    return 'Mais $n';
  }

  @override
  String get pictureProtected => 'O app não permite gravar esta tela';

  @override
  String get pictureHidden => 'O app não estava na tela';

  @override
  String get pictureStopped => 'A gravação da tela já tinha terminado';

  @override
  String get pictureGone => 'Excluída para liberar espaço';

  @override
  String get filmScreen => 'Imagens da tela';

  @override
  String get filmTitle => 'O que havia na tela?';

  @override
  String get filmText =>
      'Quando o app envia requisições, o HttpSapsan tira uma imagem da tela antes delas e outra depois das respostas. As imagens ficam neste telefone.';

  @override
  String get filmOneApp =>
      'O Android vai perguntar o que compartilhar. Escolha um único app: assim, notificações e outros apps não aparecem nas imagens.';

  @override
  String get filmWhole =>
      'A tela inteira é gravada, com notificações e outros apps. Enquanto isso, a janela flutuante não aparece.';

  @override
  String get filmEnded =>
      'A gravação da tela terminou, a captura continua. Ative de novo para ter mais imagens.';

  @override
  String get filmContinue => 'Continuar';

  @override
  String get stepOnScreen => 'O que havia na tela';

  @override
  String stepsSelectedN(int n) {
    return 'Selecionados: $n';
  }

  @override
  String get stepsSelectAll => 'Selecionar tudo';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Excluir $n passos?',
      one: 'Excluir $n passo?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'As imagens também são excluídas. As requisições continuam na lista.';

  @override
  String get report => 'Relatório';

  @override
  String get reportReview =>
      'Tudo o que aparece nestas imagens vai para o relatório. Cubra o que outras pessoas não devem ver ou retire a imagem.';

  @override
  String get reportHide => 'Ocultar tokens e senhas';

  @override
  String get reportHideOn =>
      'Nomes, endereços e outros dados pessoais das requisições ficam como estão.';

  @override
  String get reportHideOff =>
      'Quem abrir o relatório verá os tokens e as senhas e poderá entrar na conta.';

  @override
  String get reportBodies => 'Corpos das requisições e respostas';

  @override
  String get reportPaint => 'Cobrir';

  @override
  String get reportPaintHint =>
      'Desenhe um retângulo sobre o que outras pessoas não devem ver. Mova e amplie com dois dedos.';

  @override
  String get reportTakeOut => 'Retirar a imagem';

  @override
  String get reportPutBack => 'Colocar de volta';

  @override
  String get reportTakenOut => 'A imagem foi retirada';

  @override
  String get reportSave => 'Salvar';

  @override
  String get reportShare => 'Compartilhar';

  @override
  String get reportHidden => 'oculto';

  @override
  String reportCut(String size) {
    return 'Só o início é mostrado, $size no total';
  }

  @override
  String get reportNoteHidden =>
      'Tokens, senhas e cookies estão ocultos. O mesmo número indica o mesmo valor.';

  @override
  String get reportNoteTime =>
      'As imagens e as requisições são associadas só pelo horário: não é certo que tenha sido esta tela que as enviou.';
}
