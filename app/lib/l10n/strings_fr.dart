// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class StringsFr extends Strings {
  StringsFr([String locale = 'fr']) : super(locale);

  @override
  String get searchHint => 'Hôte, chemin, statut, appli';

  @override
  String get clear => 'Effacer';

  @override
  String get certificate => 'Certificat';

  @override
  String get appsToCapture => 'Applis à capturer';

  @override
  String get settings => 'Paramètres';

  @override
  String get exportHar => 'Tout exporter en HAR';

  @override
  String get certMissing =>
      'Le certificat HttpSapsan n’est pas installé : le HTTPS reste chiffré.';

  @override
  String get address => 'Adresse';

  @override
  String get copyAddress => 'Copier l’adresse';

  @override
  String get deleteRequest => 'Supprimer la requête';

  @override
  String get analyticsFilters => 'Filtres d’analyse';

  @override
  String get exitAgain => 'Revenez encore une fois en arrière pour quitter';

  @override
  String get addAppsShort => 'Ajouter des applis';

  @override
  String get waitingTitle => 'En attente de trafic';

  @override
  String get waitingText =>
      'Ouvrez l’une des applis choisies ou actualisez-y une page.';

  @override
  String get emptyOverviewTitle => 'Aperçu de la session';

  @override
  String get emptyOverviewText =>
      'L’état de la capture et les compteurs de requêtes, d’hôtes et de trafic s’afficheront ici.';

  @override
  String get emptyTrafficTitle => 'Requêtes';

  @override
  String get emptyTrafficText =>
      'Chaque requête des applis choisies s’affichera ici : méthode, chemin, statut et durée.';

  @override
  String get emptyHostsTitle => 'Hôtes';

  @override
  String get emptyHostsText =>
      'Les serveurs avec lesquels les applis communiquent s’afficheront ici, avec leurs endpoints, méthodes et statuts.';

  @override
  String get emptyAnalyticsTitle => 'Analyse';

  @override
  String get emptyAnalyticsText =>
      'Requêtes dans le temps, endpoints principaux, statuts et latence s’afficheront ici.';

  @override
  String get close => 'Fermer';

  @override
  String get certUserOnlyShort => 'Déchiffrement partiel';

  @override
  String get certUserOnly =>
      'Certificat dans le magasin utilisateur : les navigateurs et les applis qui l’autorisent sont déchiffrés, les autres applis n’affichent que les métadonnées.';

  @override
  String get setUp => 'Configurer';

  @override
  String get retry => 'Réessayer';

  @override
  String get waiting => 'En attente de trafic…';

  @override
  String get start => 'Démarrer';

  @override
  String get stop => 'Arrêter';

  @override
  String savedTo(String p) {
    return 'Enregistré dans $p';
  }

  @override
  String get wholePhone => 'Tout le téléphone';

  @override
  String get wholePhoneTitle => 'Tout le trafic du téléphone';

  @override
  String get wholePhoneNote =>
      'Métadonnées uniquement pour les applis qui ne font pas confiance au certificat.';

  @override
  String get wholePhoneConfirmTitle => 'Capturer tout le téléphone ?';

  @override
  String wholePhoneConfirmText(int n) {
    return 'Les applis choisies ($n) sont retirées de la liste.';
  }

  @override
  String get pickScopeHint =>
      'Pour commencer, choisissez les applis à capturer ou tout le téléphone.';

  @override
  String get noScope => 'Aucune sélection';

  @override
  String appsSelected(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n applis sélectionnées',
      one: '$n appli sélectionnée',
    );
    return '$_temp0';
  }

  @override
  String get choose => 'Choisir';

  @override
  String get addApps => 'Ajouter des applis';

  @override
  String get addAppsHint =>
      'Choisissez les applis dont vous voulez voir le trafic, ou tout le téléphone.';

  @override
  String get selectedApps => 'Applis à capturer';

  @override
  String get addApp => 'Ajouter une appli';

  @override
  String appRemoved(String app) {
    return '$app retiré de la liste';
  }

  @override
  String get lastAppTitle => 'Arrêter la capture ?';

  @override
  String get lastAppText =>
      'Sans sélection, il n’y a rien à capturer : la capture s’arrête.';

  @override
  String get stopCapture => 'Arrêter la capture';

  @override
  String get undo => 'Annuler';

  @override
  String hostRemoved(String host) {
    return '$host supprimé avec ses requêtes';
  }

  @override
  String appRemovedWithFlows(String app, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$app retiré de la liste avec $n requêtes',
      one: '$app retiré de la liste avec $n requête',
    );
    return '$_temp0';
  }

  @override
  String get hostsFilters => 'Filtres des hôtes';

  @override
  String get hostsFilterApps => 'Applis';

  @override
  String get hostsFilterStatusHint => 'Hôtes ayant au moins une telle requête';

  @override
  String get deleteShownHosts => 'Supprimer les hôtes affichés';

  @override
  String get deleteShownHostsTitle => 'Supprimer les hôtes affichés ?';

  @override
  String get deleteShownFlows => 'Supprimer les requêtes affichées';

  @override
  String get deleteShownFlowsTitle => 'Supprimer les requêtes affichées ?';

  @override
  String deleteFlowsText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requêtes seront supprimées.',
      one: '$n requête sera supprimée.',
    );
    return '$_temp0';
  }

  @override
  String get clearAllTitle => 'Tout effacer ?';

  @override
  String deleteHostsText(String hosts, String requests) {
    return '$hosts et $requests seront supprimés.';
  }

  @override
  String deleteHostsPinned(int pinned) {
    return 'Les requêtes épinglées restent : $pinned.';
  }

  @override
  String get swipeToRemove => 'Balayez une appli sur le côté pour la retirer';

  @override
  String get vpnDenied => 'L’autorisation VPN n’a pas été accordée';

  @override
  String get vpnFailed => 'Impossible de créer l’interface VPN';

  @override
  String get vpnNoApps =>
      'Aucune des applis choisies n\'est encore sur ce téléphone. Choisissez à nouveau des applis.';

  @override
  String get navOverview => 'Aperçu';

  @override
  String get navTraffic => 'Trafic';

  @override
  String get notCapturingTitle => 'Pas de capture';

  @override
  String get capturingTitle => 'Capture en cours';

  @override
  String get certStateMissing =>
      'Certificat non installé : le HTTPS reste chiffré';

  @override
  String get change => 'Modifier';

  @override
  String get capturedRequests => 'Requêtes capturées';

  @override
  String perMinute(int n) {
    return '+$n req/min';
  }

  @override
  String get uniqueHosts => 'Hôtes uniques';

  @override
  String hostsSplit(int decrypted, int metadata) {
    return '$decrypted déchiffrés · $metadata métadonnées uniquement';
  }

  @override
  String get uploaded => 'Envoyé';

  @override
  String get uploadedText => 'Des applis vers les serveurs';

  @override
  String get downloaded => 'Reçu';

  @override
  String get downloadedText => 'Des serveurs vers les applis';

  @override
  String viewAll(String n) {
    return 'Tout afficher ($n)';
  }

  @override
  String get selectApps => 'Choisir des applis';

  @override
  String metadataOnlyNote(String hosts, String reason) {
    return 'Métadonnées uniquement : $hosts. $reason';
  }

  @override
  String get metadataOnlyNoteOff =>
      'Déchiffrement désactivé dans les paramètres.';

  @override
  String get metadataOnlyNoteMissing => 'Le certificat n’est pas installé.';

  @override
  String get metadataOnlyNoteUserOnly =>
      'Leurs applis ne font pas confiance à un certificat utilisateur, ou les hôtes sont dans la liste d’exclusion.';

  @override
  String get metadataOnlyNoteNone =>
      'Leurs applis font très probablement du pinning de certificats, ou les hôtes sont dans la liste d’exclusion.';

  @override
  String get show => 'Afficher';

  @override
  String requestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requêtes',
      one: '$n requête',
    );
    return '$_temp0';
  }

  @override
  String get filters => 'Filtres';

  @override
  String get apply => 'Appliquer';

  @override
  String get lawfulUse =>
      'N’utilisez HttpSapsan qu’avec des applications et des services qui vous appartiennent ou que vous êtes autorisé à tester.';

  @override
  String get supportDev => 'Soutenir le développement';

  @override
  String get supportDevText =>
      'Un don pour de nouvelles fonctions et corrections';

  @override
  String get updateAsk => 'Rechercher les nouvelles versions ?';

  @override
  String get updateAskText =>
      'Une fois par heure, HttpSapsan demandera à GitHub quelle est la dernière version. Ce que vous capturez reste sur le téléphone.';

  @override
  String get updateAskYes => 'Rechercher';

  @override
  String get updateAskNo => 'Non, merci';

  @override
  String updateOut(String version) {
    return 'La version $version est sortie';
  }

  @override
  String get updatesSetting => 'Vérifier automatiquement';

  @override
  String get updatesSettingText => 'Une fois par heure, sur GitHub.';

  @override
  String versionTitle(String version) {
    return 'Version $version';
  }

  @override
  String get versionCheck => 'Rechercher des mises à jour';

  @override
  String get versionChecking => 'Recherche de mises à jour…';

  @override
  String get versionLatest => 'Vous avez la dernière version';

  @override
  String get versionCheckedNow => 'Vérifié à l’instant';

  @override
  String get versionNoAnswer => 'GitHub n’a pas répondu. Réessayez plus tard';

  @override
  String get updates => 'Mises à jour';

  @override
  String versionIsLatest(String version) {
    return 'Version $version, la dernière';
  }

  @override
  String versionChecked(String when) {
    return 'Vérifié : $when';
  }

  @override
  String versionMine(String version) {
    return 'Vous avez la $version';
  }

  @override
  String get updateNow => 'Mettre à jour';

  @override
  String get updateDownload => 'Télécharger';

  @override
  String get updateInBrowser =>
      'L’APK se télécharge dans le navigateur. Ouvrez le fichier pour installer la nouvelle version. Vos données sont conservées.';

  @override
  String get whatsNew => 'Nouveautés';

  @override
  String get updateStops => 'La mise à jour arrête la capture';

  @override
  String get noLinkApp => 'Aucune application ne peut ouvrir ce lien';

  @override
  String get licences => 'Licences tierces';

  @override
  String get licencesText => 'Composants du cœur, paquets Flutter et Dart';

  @override
  String get resetFilters => 'Réinitialiser';

  @override
  String get fStatus => 'Statut';

  @override
  String get fMethod => 'Méthode';

  @override
  String get fType => 'Contenu';

  @override
  String get fErrors => 'Erreurs';

  @override
  String get fOther => 'Autre';

  @override
  String get fImages => 'Images';

  @override
  String get fText => 'Texte';

  @override
  String get onlyPinned => 'Épinglées';

  @override
  String get hideTunnels => 'Masquer non déchiffrées';

  @override
  String get pinned => 'Épinglée';

  @override
  String get pin => 'Épingler';

  @override
  String get unpin => 'Désépingler';

  @override
  String get replay => 'Rejouer';

  @override
  String get editAndSend => 'Modifier et envoyer';

  @override
  String get replayTimes => 'Répéter plusieurs fois';

  @override
  String get replayCountTitle => 'Combien de fois répéter';

  @override
  String get replayCustom => 'Personnalisé';

  @override
  String get replayCustomTitle => 'Nombre de répétitions';

  @override
  String replayProgress(int done, int total) {
    return 'Répétition… $done/$total';
  }

  @override
  String replayDoneN(int ok, int total) {
    return 'Répété $ok/$total';
  }

  @override
  String get onlyThisApp => 'Cette appli seulement';

  @override
  String get onlyThisHost => 'Cet hôte seulement';

  @override
  String get delete => 'Supprimer';

  @override
  String get replayTag => 'rejouée';

  @override
  String get sending => 'Envoi…';

  @override
  String shown(int a, int b) {
    return '$a sur $b';
  }

  @override
  String get scope => 'Hôtes sélectionnés';

  @override
  String get scopeOnly => 'Capturer seulement les hôtes sélectionnés';

  @override
  String scopeOnlyChip(int n) {
    return 'Hôtes sélectionnés seulement : $n';
  }

  @override
  String get scopeOnlyText =>
      'Les autres hôtes passent directement : ni déchiffrés ni listés.';

  @override
  String get onlyScopeView => 'Seulement les hôtes sélectionnés';

  @override
  String get addToScope => 'Ajouter aux hôtes sélectionnés';

  @override
  String addedToScope(String h) {
    return '$h ajouté aux hôtes sélectionnés';
  }

  @override
  String get hosts => 'Hôtes';

  @override
  String get searchHosts => 'Rechercher des hôtes';

  @override
  String get scopeEmpty =>
      'Aucune sélection : tous les hôtes sont affichés et capturés.';

  @override
  String get hostsHint => 'Cochez les hôtes qui vous intéressent.';

  @override
  String get pipOffTitle => 'La fenêtre flottante est désactivée';

  @override
  String get pipOffText =>
      'Le mode Picture-in-picture est désactivé pour HttpSapsan dans les paramètres Android : l’appli ne peut pas se réduire en fenêtre flottante pendant la capture.';

  @override
  String get notNow => 'Plus tard';

  @override
  String get openSettings => 'Ouvrir les paramètres';

  @override
  String get noHostsYet =>
      'Aucun hôte capturé : lancez la capture et ouvrez l’appli.';

  @override
  String get composer => 'Requête';

  @override
  String get send => 'Envoyer';

  @override
  String get params => 'Paramètres';

  @override
  String get addRow => 'Ajouter';

  @override
  String get name => 'Nom';

  @override
  String get value => 'Valeur';

  @override
  String get formatJson => 'Formater le JSON';

  @override
  String get http1Only => 'HTTP/1.1 seulement';

  @override
  String get bodyHint => 'Corps de la requête';

  @override
  String get queryParams => 'Paramètres de requête';

  @override
  String get cookies => 'Cookies';

  @override
  String get setCookies => 'Set-Cookie';

  @override
  String get tree => 'Arbre';

  @override
  String get timing => 'Minutage';

  @override
  String get connection => 'Connexion';

  @override
  String get overview => 'Aperçu';

  @override
  String get request => 'Requête';

  @override
  String get response => 'Réponse';

  @override
  String messages(int n) {
    return 'Messages ($n)';
  }

  @override
  String get copyUrl => 'Copier l’URL';

  @override
  String get copyCurl => 'Copier en cURL';

  @override
  String get saveHar => 'Enregistrer en HAR';

  @override
  String get curlBodyFile =>
      'cURL copié. Enregistrez le corps binaire à part dans body.bin';

  @override
  String copied(String what) {
    return 'Copié : $what';
  }

  @override
  String get protocol => 'Protocole';

  @override
  String get status => 'Statut';

  @override
  String get state => 'État';

  @override
  String get error => 'Erreur';

  @override
  String get started => 'Début';

  @override
  String get duration => 'Durée';

  @override
  String get sent => 'Envoyé';

  @override
  String get received => 'Reçu';

  @override
  String get contentType => 'Type de contenu';

  @override
  String get app => 'Appli';

  @override
  String get client => 'Client';

  @override
  String get server => 'Serveur';

  @override
  String get live => 'en direct';

  @override
  String get noTls => 'sans TLS';

  @override
  String bytes(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size octets',
      one: '$size octet',
    );
    return '$_temp0';
  }

  @override
  String chars(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$size caractères',
      one: '$size caractère',
    );
    return '$_temp0';
  }

  @override
  String get showValue => 'Afficher la valeur';

  @override
  String get hideValue => 'Masquer la valeur';

  @override
  String get copyValue => 'Copier la valeur';

  @override
  String get base64Text => 'Texte';

  @override
  String get base64Invalid => 'Base64 non valide';

  @override
  String get base64Binary => 'Données binaires, affichées en hex';

  @override
  String get base64Open => 'Décoder le base64';

  @override
  String get base64Pad => 'Remplissage « = »';

  @override
  String get base64InBody => 'Base64 dans le corps';

  @override
  String get base64ShowInTree => 'Afficher dans l’arbre';

  @override
  String valueCopied(String name) {
    return 'Valeur de $name copiée';
  }

  @override
  String get showMore => 'Afficher plus';

  @override
  String get showLess => 'Afficher moins';

  @override
  String headers(int n) {
    return 'En-têtes ($n)';
  }

  @override
  String get body => 'Corps';

  @override
  String get noBody => 'Aucun corps';

  @override
  String get waitingBody => 'En attente du corps…';

  @override
  String get pretty => 'Formaté';

  @override
  String get text => 'Texte';

  @override
  String get allShort => 'TOUT';

  @override
  String get analytics => 'Analyse';

  @override
  String get desktopTitle => 'Mode bureau';

  @override
  String get desktopMode => 'Mode bureau';

  @override
  String get desktopModeText =>
      'Les requêtes s’affichent aussi dans un navigateur sur votre ordinateur, dans une grande interface.';

  @override
  String get desktopWifi => 'Via le Wi-Fi';

  @override
  String get desktopWifiText =>
      'Désactivé : via USB seulement (adb). Activé : via le Wi-Fi seulement, depuis un ordinateur du même réseau, avec le code.';

  @override
  String get desktopAutoOff => 'Désactiver après une heure sans utilisation';

  @override
  String get desktopAutoOffText =>
      'Une page compte tant que son onglet est visible ; un onglet masqué ou une fenêtre réduite ne compte pas.';

  @override
  String get desktopWaiting => 'Démarrage…';

  @override
  String get desktopWaitingWifi =>
      'En attente du Wi-Fi : le serveur commence à écouter dès que le téléphone rejoint un réseau Wi-Fi.';

  @override
  String get desktopOffIdle =>
      'Désactivé : personne ne l’a utilisé depuis une heure.';

  @override
  String desktopFailed(String e) {
    return 'Le serveur n’a pas démarré : $e';
  }

  @override
  String desktopCannotListen(String e) {
    return 'Impossible d’ouvrir le port sur l’adresse Wi-Fi, nouvelle tentative automatique : $e';
  }

  @override
  String get desktopNoNotification =>
      'Les notifications sont désactivées pour HttpSapsan : rien hors de l’appli n’indique que le serveur tourne, et la notification ne peut pas l’arrêter. Activez-les, ou désactivez le mode bureau quand vous avez terminé.';

  @override
  String get desktopCode => 'Code de connexion';

  @override
  String desktopRunning(String address, int sessions) {
    return 'Actif sur $address · navigateurs connectés : $sessions';
  }

  @override
  String desktopFailedLoginsWifi(int n) {
    return 'Codes erronés saisis : $n. Si ce n’était pas vous, désactivez « Via le Wi-Fi » ici.';
  }

  @override
  String desktopFailedLoginsUsb(int n) {
    return 'Codes erronés saisis : $n. Si ce n’était pas vous, désactivez le mode bureau : une appli de ce téléphone ou une personne ayant un accès adb essaie des codes.';
  }

  @override
  String get desktopUsbTitle => 'Via USB';

  @override
  String get desktopUsbStep1 =>
      '1. Connectez le téléphone avec le débogage USB activé.';

  @override
  String get desktopUsbStep2 => '2. Sur l’ordinateur, exécutez :';

  @override
  String get desktopUsbStep3 =>
      '3. Ouvrez dans le navigateur et saisissez le code :';

  @override
  String get desktopWifiTitle => 'Via le Wi-Fi';

  @override
  String get desktopWifiStep =>
      'Ouvrez sur un ordinateur du même réseau et saisissez le code :';

  @override
  String get desktopWifiNote =>
      'La connexion est chiffrée. Le navigateur avertira une fois qu’il ne connaît pas le certificat du téléphone : ouvrez la page malgré tout.';

  @override
  String get desktopFingerprint =>
      'Pour vous assurer que personne n’intercepte la connexion, comparez l’empreinte SHA-256 du certificat dans le navigateur avec celle-ci :';

  @override
  String get desktopSecurity =>
      'Toute personne ayant le code voit le trafic capturé, y compris les mots de passe et les jetons. Cinq codes erronés changent le code et bloquent les connexions pendant un moment. Le serveur tourne tant que le bouton est activé, avec ou sans capture, et une notification l’indique.';

  @override
  String desktopBar(String code, int port) {
    return 'Bureau · code $code · port $port';
  }

  @override
  String get desktopBarWaiting => 'Bureau · en attente du Wi-Fi';

  @override
  String get minutes15 => '15 min';

  @override
  String get hour1 => '1 h';

  @override
  String get allTime => 'Tout';

  @override
  String get noDataInWindow => 'Aucune requête sur cette période.';

  @override
  String get requestsOverTime => 'Requêtes dans le temps';

  @override
  String peakAvg(int peak, String avg) {
    return 'Pic : $peak req/min · Moy. : $avg req/min';
  }

  @override
  String get statusDistribution => 'Répartition des statuts HTTP';

  @override
  String get status2xx => '2xx Succès';

  @override
  String get status3xx => '3xx Redirection / cache';

  @override
  String get status4xx => '4xx Erreur client';

  @override
  String get status5xx => '5xx Erreur serveur';

  @override
  String get statusErrors => 'Erreurs de connexion';

  @override
  String get latencyP50 => 'Latence p50';

  @override
  String get latencyP95 => 'Latence p95';

  @override
  String get latencyMax => 'Max';

  @override
  String get topEndpoints => 'Endpoints principaux';

  @override
  String inListN(int n) {
    return 'Dans la liste : $n';
  }

  @override
  String userAppsN(int n) {
    return 'Utilisateur ($n)';
  }

  @override
  String systemAppsN(int n) {
    return 'Système ($n)';
  }

  @override
  String get systemBadge => 'Système';

  @override
  String get addedBadge => 'Ajoutée';

  @override
  String get chosenBadge => 'Choisie';

  @override
  String get searchInBody => 'Rechercher dans le corps…';

  @override
  String get noMatches => 'Aucun résultat';

  @override
  String get prevMatch => 'Résultat précédent';

  @override
  String get nextMatch => 'Résultat suivant';

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get wrapLines => 'Retour à la ligne';

  @override
  String get highlightOffLarge =>
      'Le corps formaté est trop volumineux : affiché sans coloration';

  @override
  String get highlightAll => 'Tout surligner';

  @override
  String endpointsN(int n) {
    return 'Endpoints ($n)';
  }

  @override
  String hostsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hôtes',
      one: '$n hôte',
    );
    return '$_temp0';
  }

  @override
  String get searchHostsHint => 'Rechercher un domaine ou un endpoint…';

  @override
  String allHostsN(int n) {
    return 'Tous ($n)';
  }

  @override
  String decryptedHostsN(int n) {
    return 'Déchiffrés ($n)';
  }

  @override
  String tunnelledHostsN(int n) {
    return 'Métadonnées ($n)';
  }

  @override
  String get tunnelledBadge => 'Métadonnées seules';

  @override
  String get trustYes => 'Contenu visible';

  @override
  String get trustYesText =>
      'Cette appli accepte un certificat que vous installez. Une fois le certificat HttpSapsan installé, ses requêtes sont déchiffrées. Les hôtes à certificat épinglé ne montrent que les métadonnées.';

  @override
  String get trustPart => 'Contenu visible pour certains hôtes';

  @override
  String trustPartText(String hosts) {
    return 'Cette appli n’accepte un certificat installé par vous que pour ces hôtes :\n$hosts\n\nLes autres ne montrent que les métadonnées.';
  }

  @override
  String get trustNoText =>
      'Cette appli n’accepte que les certificats du système, comme la plupart depuis Android 7. Vous voyez ses hôtes, tailles et durées, mais pas le contenu. Si c’est votre propre appli, autorisez les certificats utilisateur dans sa version de débogage.';

  @override
  String get trustMaybe => 'Seul un essai le dira';

  @override
  String get trustMaybeText =>
      'Cette appli vérifie les certificats à sa façon. HttpSapsan essaie de la déchiffrer ; un hôte qui refuse passe avec ses seules métadonnées.';

  @override
  String get hostRejectedNone =>
      'L’appli a refusé le certificat : elle épingle sans doute le sien.';

  @override
  String get hostRejectedLogs =>
      'L’appli a refusé le certificat : Android 17 le vérifie plus strictement. Installez à nouveau le certificat.';

  @override
  String get hostRejectedMissing =>
      'Le certificat n’est pas installé, le contenu n’est donc pas déchiffré.';

  @override
  String get hostRejectedUserOnly =>
      'L’appli ne fait pas confiance à un certificat utilisateur.';

  @override
  String get hostTunnelText =>
      'Métadonnées seules : le contenu n’est pas déchiffré.';

  @override
  String get endpointsShort => 'Endpoints';

  @override
  String get hideShort => 'Masquer';

  @override
  String reqShort(int n) {
    return '$n req.';
  }

  @override
  String get decoded => 'décodé';

  @override
  String get truncated => 'tronqué';

  @override
  String get copy => 'Copier';

  @override
  String get cannotRenderImage => 'Impossible d’afficher l’image';

  @override
  String get noMessages => 'Aucun message';

  @override
  String get notDecryptedTitle => 'Non déchiffré';

  @override
  String get protocolTlsTunnel => 'Tunnel TLS';

  @override
  String get protocolTlsNotHttp => 'TLS (pas HTTP)';

  @override
  String get noHttpTitleNotHttp => 'Pas HTTP';

  @override
  String get noHttpTitleDecrypted => 'Déchiffré, pas HTTP';

  @override
  String get notDecryptedTunnelNone =>
      'Cette connexion TLS est passée sans déchiffrement : ses en-têtes et son corps ne sont pas visibles, seulement les métadonnées. Le certificat est dans le magasin système, donc l’appli fait très probablement du pinning, ou l’hôte est dans la liste d’exclusion.';

  @override
  String get notDecryptedTunnelMissing =>
      'Cette connexion TLS est passée sans déchiffrement : ses en-têtes et son corps ne sont pas visibles, seulement les métadonnées. Le certificat HttpSapsan n’est pas installé sur ce téléphone, donc les applis ne lui font pas confiance ; l’hôte peut aussi être dans la liste d’exclusion.';

  @override
  String get notDecryptedTunnelUserOnly =>
      'Cette connexion TLS est passée sans déchiffrement : ses en-têtes et son corps ne sont pas visibles, seulement les métadonnées. En général, l’appli ne fait pas confiance à un certificat utilisateur ; elle peut aussi faire du pinning, ou l’hôte est dans la liste d’exclusion.';

  @override
  String get notDecryptedTlsNotHttp =>
      'La connexion a été déchiffrée, mais elle ne transporte pas de HTTP (par exemple des notifications push ou du MQTT) : il n’y a donc pas d’en-têtes à afficher. Si rien n’a été envoyé dans aucun sens, l’appli l’a fermée juste après la négociation : certaines applis vérifient elles-mêmes le certificat du serveur et abandonnent.';

  @override
  String get notDecryptedTcp =>
      'Il s’agit d’une simple connexion TCP, pas HTTP : seule sa taille est enregistrée.';

  @override
  String flowErrorCertMissing(String r) {
    return 'L’appli a rejeté le certificat HttpSapsan$r : il n’est pas installé sur ce téléphone, donc aucune appli ne lui fait confiance. Installez-le sur l’écran Certificat. L’hôte passe désormais sans déchiffrement, métadonnées uniquement.';
  }

  @override
  String flowErrorCertPinned(String r) {
    return 'L’appli a rejeté le certificat HttpSapsan$r bien qu’il soit dans le magasin système : elle fait très probablement du pinning. L’hôte passe désormais sans déchiffrement, métadonnées uniquement.';
  }

  @override
  String flowErrorCertLogs(String r) {
    return 'L’appli a rejeté le certificat HttpSapsan$r : depuis Android 17, le magasin système ne suffit plus. Installez à nouveau le certificat et HttpSapsan ajoutera ce qui manque. Pour l’instant, l’hôte passe sans déchiffrement, métadonnées uniquement.';
  }

  @override
  String flowErrorCertUser(String r) {
    return 'L’appli ne fait pas confiance au certificat HttpSapsan du magasin utilisateur$r. Depuis Android 7, la plupart des applis ne font confiance qu’aux certificats système, sauf si elles autorisent ceux de l’utilisateur ; certaines font aussi du pinning. L’hôte passe désormais sans déchiffrement, métadonnées uniquement.';
  }

  @override
  String flowErrorHandshake(String r) {
    return 'L’appli a fermé la connexion pendant la négociation TLS$r sans refuser le certificat. Les navigateurs annulent souvent ce type de requêtes ; si l’appli continue ainsi sur cet hôte, il passera sans déchiffrement.';
  }

  @override
  String flowErrorUnreachable(String rest) {
    return 'Serveur injoignable :$rest';
  }

  @override
  String flowErrorUpstream(String rest) {
    return 'Serveur amont :$rest';
  }

  @override
  String get flowErrorTimeout => 'Délai de connexion dépassé';

  @override
  String storeName(String n) {
    return 'Nom dans le magasin système : $n';
  }

  @override
  String get userStore => 'Magasin utilisateur';

  @override
  String get systemStore => 'Magasin système';

  @override
  String get trustedYes => 'approuvé';

  @override
  String get trustedNo => 'non';

  @override
  String get certIntro =>
      'Le certificat a été généré sur ce téléphone ; sa clé ne le quitte jamais. HttpSapsan ne déchiffre le trafic d’une appli que si elle fait confiance à ce certificat.';

  @override
  String get withRoot => 'Avec root (Magisk, KernelSU, APatch)';

  @override
  String get askingRoot => 'En attente de votre gestionnaire root…';

  @override
  String get rootGranted =>
      'Accès root accordé. Le certificat va dans le magasin système (toutes les applis) et dans le magasin utilisateur (Chrome).';

  @override
  String get rootPresent =>
      'su est présent sur ce téléphone, mais HttpSapsan n’a pas encore l’accès root. Appuyez sur le bouton et autorisez HttpSapsan dans votre gestionnaire root.';

  @override
  String get rootDenied =>
      'L’accès root n’a pas été accordé : refus, pas de réponse à temps, ou su ne fonctionne pas sur cet appareil (comme sur les émulateurs). Autorisez HttpSapsan dans votre gestionnaire root et réessayez.';

  @override
  String get rootMissing =>
      'Root introuvable. KernelSU et APatch masquent su aux applis non autorisées : autorisez d’abord HttpSapsan dans le gestionnaire root. Avec Magisk, retirez HttpSapsan de la DenyList. Puis appuyez sur le bouton.';

  @override
  String get rootStillMissing =>
      'Aucun gestionnaire root n’a répondu : su n’est pas visible pour HttpSapsan. Dans KernelSU ou APatch, autorisez HttpSapsan dans le gestionnaire root ; dans Magisk, retirez-le de la DenyList, puis réessayez.';

  @override
  String get checkRootAgain => 'Revérifier';

  @override
  String get rootLost =>
      'L’accès root ne fonctionne plus : su a disparu ou refuse HttpSapsan.';

  @override
  String get askRoot => 'Autoriser l’accès root';

  @override
  String get askRootAgain => 'Réessayer';

  @override
  String get iHaveRoot => 'J’ai le root';

  @override
  String get rootNotGranted => 'L’accès root n’a pas été accordé.';

  @override
  String get rootAccess => 'Accès root';

  @override
  String get rootStateGrantedCa =>
      'Accordé : le certificat peut être installé dans le magasin système';

  @override
  String get rootStatePresentCa =>
      'Pas encore demandé : requis pour installer le certificat dans le magasin système';

  @override
  String get rootStateDenied =>
      'Refusé : autorisez HttpSapsan dans votre gestionnaire root';

  @override
  String get rootStateMissing =>
      'Introuvable. KernelSU, APatch : autorisez d’abord HttpSapsan dans le gestionnaire root ; Magisk : retirez-le de la DenyList';

  @override
  String get systemInstallTitle => 'Magasin système';

  @override
  String get reinstall => 'Réinstaller';

  @override
  String get saveModuleShort => 'Module Magisk';

  @override
  String get installNow => 'Installer maintenant';

  @override
  String get installNowHint =>
      'Prend effet immédiatement, y compris pour les applis déjà lancées. La copie système dure jusqu’au redémarrage, la copie utilisateur reste.';

  @override
  String get installedUntilReboot => 'Installé';

  @override
  String get removeCaQuestion => 'Supprimer le certificat ?';

  @override
  String get removeCaText =>
      'Il est supprimé des magasins système et utilisateur. Le HTTPS des applis n’est plus déchiffré tant que vous ne le réinstallez pas.';

  @override
  String get removeShort => 'Supprimer';

  @override
  String get removedCa => 'Certificat supprimé';

  @override
  String moduleSaved(String p) {
    return 'Module enregistré dans $p. Installez-le dans l’appli Magisk, KernelSU ou APatch, puis redémarrez.';
  }

  @override
  String get withoutRoot => 'Sans root';

  @override
  String get withoutRootText =>
      'Depuis Android 7, les applis ne font confiance aux certificats utilisateur que si elles l’acceptent (versions debuggable, applis qui l’autorisent, Chrome). Les autres applis n’affichent que les métadonnées : hôtes, tailles et durées, sans le contenu.';

  @override
  String get userInstallSteps =>
      'Dans Paramètres : Sécurité (et confidentialité) › Autres paramètres de sécurité › Chiffrement et identifiants › Installer un certificat › Certificat CA › Installer quand même, puis choisissez le fichier dans Download/HttpSapsan. Si le chemin diffère, recherchez « Certificat CA » dans les Paramètres.';

  @override
  String get stillRefuse => 'Applis qui refusent encore';

  @override
  String get stillRefuseText =>
      'Les applis qui font du pinning rejettent même un CA système. HttpSapsan le détecte, fait passer l’hôte en tunnel sans déchiffrement pour que l’appli continue de fonctionner, et l’ajoute dans Paramètres › Hôtes sans déchiffrement.';

  @override
  String get newCert => 'Créer un nouveau certificat';

  @override
  String get newCertQuestion => 'Créer un nouveau certificat ?';

  @override
  String get newCertText =>
      'L’actuel cesse de fonctionner. Supprimez-le vous-même dans les paramètres Android, puis installez le nouveau.';

  @override
  String get newCertRootText =>
      'L’actuel cesse de fonctionner et est retiré des magasins de certificats. Installez ensuite le nouveau.';

  @override
  String get cancel => 'Annuler';

  @override
  String get leaveEditTitle => 'Abandonner les modifications ?';

  @override
  String get leaveEditText =>
      'Ce que vous avez modifié ici n’est pas enregistré.';

  @override
  String get leaveEditStay => 'Continuer';

  @override
  String get leaveEditLeave => 'Abandonner';

  @override
  String get makeNew => 'Créer';

  @override
  String get newCertDone => 'Nouveau certificat créé';

  @override
  String get searchApps => 'Rechercher des applis';

  @override
  String get debuggable => 'debuggable';

  @override
  String get language => 'Langue';

  @override
  String get languageSystem => 'Comme sur le téléphone';

  @override
  String get theme => 'Thème';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeWarm => 'Sombre chaud';

  @override
  String get themeDracula => 'Dracula';

  @override
  String get blur => 'Flou';

  @override
  String get blurText =>
      'Ce qui défile sous les barres devient flou. À désactiver si le défilement saccade';

  @override
  String get floating => 'Fenêtre flottante';

  @override
  String get holdNotify => 'Décider dans les notifications';

  @override
  String get holdNotifyText =>
      'Une requête retenue s’affiche par-dessus toute application avec Laisser passer, Rejeter et Modifier, au lieu de la fenêtre flottante.';

  @override
  String get holdNotifyBlocked =>
      'Les notifications ne peuvent pas s’afficher : elles sont désactivées pour HttpSapsan ou Ne pas déranger est activé.';

  @override
  String get holdNotifyBlockedFloating =>
      'En attendant, la fenêtre flottante est utilisée.';

  @override
  String get floatingText =>
      'Si vous quittez l’appli pendant la capture, HttpSapsan reste dans une petite fenêtre avec la liste des requêtes en direct.';

  @override
  String get shrink => 'Réduire en fenêtre flottante';

  @override
  String get deleted => 'Supprimé';

  @override
  String get decryptHttps => 'Déchiffrer le HTTPS';

  @override
  String get decryptHttpsText =>
      'Désactivé : chaque connexion TLS est seulement listée, pas ouverte';

  @override
  String get autoBypass => 'Exclure les hôtes qui rejettent le certificat';

  @override
  String get autoBypassText =>
      'L’appli continue de fonctionner ; l’hôte n’affiche que les métadonnées';

  @override
  String get blockQuic => 'Bloquer QUIC (HTTP/3)';

  @override
  String get blockQuicText =>
      'Les applis repassent en HTTP/2 sur TCP, qui peut être déchiffré';

  @override
  String get privateDnsNote =>
      'DNS privé activé : certains hôtes peuvent rester chiffrés';

  @override
  String get timeSend => 'Envoi';

  @override
  String get timeWait => 'Attente du serveur';

  @override
  String get timeReceive => 'Réception';

  @override
  String get connReused => 'La connexion était déjà ouverte';

  @override
  String get keepHistory => 'Conserver les requêtes';

  @override
  String get keepHistoryText => '7 jours au plus, uniquement sur ce téléphone';

  @override
  String get insecure => 'Accepter tout certificat serveur';

  @override
  String get insecureText =>
      'Pour les serveurs à certificat autosigné. Masque un vrai MITM.';

  @override
  String bodyLimit(int mb) {
    return 'Corps conservé par requête : $mb Mo';
  }

  @override
  String get undecryptedHosts => 'Hôtes sans déchiffrement';

  @override
  String undecryptedHostsCounts(int n, int auto) {
    return 'Dans la liste : $n · Automatiques : $auto';
  }

  @override
  String get advancedSettings => 'Avancé';

  @override
  String get insecureOn => 'Tout certificat serveur est accepté';

  @override
  String get neverDecrypt => 'Ne jamais déchiffrer ces hôtes';

  @override
  String get bypassHelper => 'Un par ligne, * correspond à n’importe quoi';

  @override
  String autoBypassed(int n) {
    return 'Hôtes exclus automatiquement ($n)';
  }

  @override
  String get autoBypassedText =>
      'Des applis ont rejeté le certificat pour ces hôtes. La liste reste jusqu’à l’installation ou au changement du certificat ; réinitialisez pour réessayer maintenant.';

  @override
  String get resetAll => 'Tout réinitialiser';

  @override
  String get done => 'Terminé';

  @override
  String get unitB => 'o';

  @override
  String get unitKB => 'ko';

  @override
  String get unitMB => 'Mo';

  @override
  String get unitMs => 'ms';

  @override
  String get unitS => 's';

  @override
  String get saveAsFile => 'Enregistrer comme fichier';

  @override
  String get bodyParts => 'Parties';

  @override
  String binaryBody(String size) {
    return 'Corps binaire, $size';
  }

  @override
  String get binaryBodySent =>
      'Envoyé tel quel, octet par octet. Effacez-le pour saisir un corps texte.';

  @override
  String savedTruncated(String p, String size) {
    return 'Enregistré dans $p. Le corps a été tronqué à la limite de taille : seuls les premiers $size sont enregistrés.';
  }

  @override
  String get savePart => 'Enregistrer';

  @override
  String get bodyModeRaw => 'Brut';

  @override
  String get bodyModeMultipart => 'Formulaire (multipart)';

  @override
  String get pickFile => 'Choisir un fichier';

  @override
  String get replaceFile => 'Remplacer le fichier';

  @override
  String get removeFile => 'Retirer le fichier';

  @override
  String fileTooLarge(String size) {
    return 'Le fichier dépasse $size : il ne peut pas servir de corps.';
  }

  @override
  String get fileReadFailed => 'Impossible de lire le fichier.';

  @override
  String get formTextField => 'Champ texte';

  @override
  String get formFileField => 'Champ fichier';

  @override
  String get formNoFile => 'Aucun fichier choisi';

  @override
  String get formUnnamedFile => 'Fichier sans nom';

  @override
  String get formEmpty =>
      'Aucun champ pour l\'instant. Ajoutez un champ texte ou fichier.';

  @override
  String get formRemoveField => 'Retirer le champ';

  @override
  String get interceptTitle => 'Interception';

  @override
  String get interceptRulesMenu => 'Règles d’interception';

  @override
  String get interceptToggle => 'Interception';

  @override
  String get interceptOffText =>
      'Retenir les requêtes qui correspondent aux règles jusqu’à votre décision ici ou dans le navigateur de l’ordinateur';

  @override
  String interceptOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Activée : $n règles retiennent des requêtes',
      one: 'Activée : $n règle retient des requêtes',
      zero: 'Activée, mais aucune règle ne retient rien',
    );
    return '$_temp0';
  }

  @override
  String get interceptArmedText =>
      'Retiendra dès la première requête après « Démarrer ». « Arrêter » la désactive.';

  @override
  String get interceptShieldTooltip => 'Interception activée';

  @override
  String get interceptNoDecider =>
      'L’interception est activée, mais la fenêtre flottante et le mode bureau sont désactivés. Dès que vous quittez HttpSapsan, personne ne peut décider : les requêtes passent sans être retenues.';

  @override
  String get interceptOpenDesktop => 'Mode bureau';

  @override
  String interceptHeldNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requêtes retenues',
      one: '$n requête retenue',
    );
    return '$_temp0';
  }

  @override
  String get interceptHeldHint =>
      'Touchez une requête pour décider, ou laissez-les toutes passer sans changement.';

  @override
  String get interceptReleaseAll => 'Tout laisser passer';

  @override
  String interceptReleased(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requêtes envoyées',
      one: '$n requête envoyée',
      zero: 'Rien n’était retenu',
    );
    return '$_temp0';
  }

  @override
  String get interceptStageNote =>
      'Les requêtes retenues apparaissent en haut de « Trafic ». Laissez-les passer, modifiez-les ou rejetez-les ici, dans la fenêtre flottante ou dans la page web de l’ordinateur (mode bureau). Elles ne sont retenues que si l’un d’eux est ouvert.';

  @override
  String get interceptQuicNote =>
      'Tant que l’interception est activée, QUIC (HTTP/3) est bloqué : les applis passent à HTTP/2 ou HTTP/1.1, qui peuvent être retenus.';

  @override
  String get interceptRules => 'Règles';

  @override
  String get interceptNoRules =>
      'Aucune règle pour l’instant. Sans règle qui intercepte, rien n’est retenu.';

  @override
  String get interceptAddRule => 'Ajouter une règle';

  @override
  String get interceptTimer => 'Temps pour décider';

  @override
  String interceptSeconds(int n) {
    return '$n s';
  }

  @override
  String get interceptTimerText =>
      'Les applis attendent en général une réponse de 10 à 30 secondes.';

  @override
  String get interceptAutoAction => 'Quand le temps est écoulé';

  @override
  String get interceptAutoForward => 'Laisser passer sans changement';

  @override
  String get interceptAutoSynthetic => 'Rejeter avec 502 Bad Gateway';

  @override
  String get interceptAutoSyntheticText =>
      'L’appli reçoit une erreur de HttpSapsan, le serveur ne reçoit rien';

  @override
  String get interceptAutoAbort => 'Couper la connexion';

  @override
  String get interceptAutoAbortText =>
      'L’appli voit une connexion coupée et peut renvoyer la requête';

  @override
  String interceptLimits(int held, int perAppHost, int mb) {
    return 'Au plus $held requêtes sont retenues à la fois, $perAppHost par appli et hôte, avec un corps jusqu’à $mb Mo. Le reste passe sans attendre.';
  }

  @override
  String get interceptNewRule => 'Nouvelle règle';

  @override
  String get interceptEditRule => 'Règle';

  @override
  String get interceptActionHold => 'Intercepter';

  @override
  String get interceptActionSkip => 'Ne pas intercepter';

  @override
  String get interceptActionHoldText =>
      'Les requêtes correspondantes attendent votre décision.';

  @override
  String get interceptActionSkipText =>
      'Les requêtes correspondantes ne sont jamais retenues, quoi que disent les autres règles.';

  @override
  String get interceptApp => 'Appli';

  @override
  String get interceptAnyApp => 'Toute appli';

  @override
  String get interceptAppPackageHint => 'Paquet, par ex. com.example.app';

  @override
  String get interceptAddPackage => 'Ajouter un paquet';

  @override
  String get interceptHost => 'Hôte';

  @override
  String get interceptHostHint => 'api.example.com, *.example.com';

  @override
  String get interceptHostHelp =>
      'Plusieurs, séparés par des virgules. Vide : tout hôte. *.example.com couvre les sous-domaines, mais pas example.com lui-même.';

  @override
  String interceptHostInvalid(String hosts) {
    return 'Pas un hôte : $hosts. Saisissez un nom comme api.example.com, sans https:// ni chemin ; un port après deux-points.';
  }

  @override
  String hostInvalid(String hosts) {
    return 'Pas un hôte : $hosts. Saisissez un nom comme api.example.com, sans https:// ni chemin.';
  }

  @override
  String get interceptAnyHost => 'tout hôte';

  @override
  String get interceptPath => 'Chemin';

  @override
  String get interceptPathPrefix => 'Commence par';

  @override
  String get interceptPathGlob => 'Masque avec *';

  @override
  String get interceptPathHelp =>
      'Vide : tout chemin. Le début est comparé avec la chaîne de requête.';

  @override
  String get interceptPathPrefixStar =>
      '« Commence par » compare le texte tel quel, * compris. Pour un masque, choisissez « Masque avec * ».';

  @override
  String get interceptMethods => 'Méthodes';

  @override
  String get interceptAnyMethod => 'Aucune choisie : toute méthode.';

  @override
  String get interceptHttpsOnly => 'HTTPS uniquement';

  @override
  String get interceptHttpsOnlyText =>
      'Cette règle ne retient pas les requêtes en HTTP simple';

  @override
  String get interceptSave => 'Enregistrer';

  @override
  String get interceptDeleteRule => 'Supprimer la règle';

  @override
  String get interceptRuleDeleted => 'Règle supprimée';

  @override
  String heldSection(int n) {
    return 'Retenues ($n)';
  }

  @override
  String get heldBadge => 'Retenue';

  @override
  String get heldForward => 'Laisser passer';

  @override
  String get heldDrop => 'Rejeter';

  @override
  String get heldDropHint =>
      'Rejeter : l’appli reçoit 502 Bad Gateway, le serveur ne reçoit rien';

  @override
  String get heldEdit => 'Modifier';

  @override
  String get heldEditForward => 'Modifier et laisser passer';

  @override
  String get heldForwardUnchanged => 'Laisser passer sans changement';

  @override
  String heldExtend(int n) {
    return '+$n s';
  }

  @override
  String get heldExtendHint =>
      'L’appli peut cesser d’attendre plus tôt : OkHttp attend en général 10 s';

  @override
  String get heldSkipHost => 'Ne pas retenir cet hôte';

  @override
  String get heldSkipPath => 'Ne pas retenir ce chemin';

  @override
  String get heldCopyToComposer => 'Ouvrir une copie dans l’éditeur';

  @override
  String get heldMore => 'Autres actions';

  @override
  String heldAutoForwardIn(int n) {
    return 'Passera d’elle-même dans $n s';
  }

  @override
  String heldAutoDropIn(int n) {
    return 'Sera rejetée d’elle-même dans $n s';
  }

  @override
  String heldAutoAbortIn(int n) {
    return 'La connexion sera coupée dans $n s';
  }

  @override
  String get heldSendAnyway => 'Envoyer quand même';

  @override
  String get heldSendCopy => 'Envoyer une copie';

  @override
  String get heldGoneText =>
      'L’appli a cessé d’attendre, la requête n’a donc pas atteint le serveur. HttpSapsan peut l’envoyer lui-même ; la réponse apparaîtra dans la liste.';

  @override
  String get heldTruncatedTitle => 'Le corps est tronqué';

  @override
  String get heldTruncatedText =>
      'Seul le début du corps a été gardé (la limite de corps dans les Paramètres), et la requête complète est partie avec l’appli. Le serveur recevra le corps tronqué.';

  @override
  String get heldSendTruncated => 'Envoyer tronqué';

  @override
  String get heldOutcomeForwarded => 'Passée sans changement';

  @override
  String get heldOutcomeModified => 'Modifiée et transmise';

  @override
  String heldOutcomeSynthetic(int status) {
    return 'Rejetée : l’appli a reçu $status';
  }

  @override
  String get heldOutcomeAborted => 'Connexion coupée';

  @override
  String get heldOutcomeAutoForwarded =>
      'Temps écoulé : passée sans changement';

  @override
  String heldOutcomeAutoSynthetic(int status) {
    return 'Temps écoulé : rejetée, l’appli a reçu $status';
  }

  @override
  String get heldOutcomeAutoAborted => 'Temps écoulé : connexion coupée';

  @override
  String get heldOutcomeGone => 'L’appli n’attend plus';

  @override
  String get heldOutcomeReleased => 'Passée sans décision';

  @override
  String get heldDecidedWeb => 'Décidé dans la page web';

  @override
  String get heldDecidedPhone => 'Décidé sur le téléphone';

  @override
  String heldInvalid(String error) {
    return 'Refusé : $error';
  }

  @override
  String get heldErrUrlSpaces =>
      'l’adresse contient des espaces ou des caractères de contrôle';

  @override
  String get heldErrOnlyPath =>
      'seuls le chemin et les paramètres peuvent changer : le schéma, l’hôte et le port restent';

  @override
  String heldErrHeaderValue(String name) {
    return 'la valeur de l’en-tête $name contient un saut de ligne ou un caractère non autorisé';
  }

  @override
  String get heldNotHeld => 'Cette requête n’est plus retenue';

  @override
  String notJson(int line) {
    return 'Ce n’est pas du JSON : vérifiez la ligne $line.';
  }

  @override
  String get rowNoName => 'Sans nom, ce n’est ni envoyé ni enregistré.';

  @override
  String get urlWrong => 'L’adresse de la requête est incorrecte. Vérifiez-la.';

  @override
  String requestNotSent(String error) {
    return 'La requête n’a pas été envoyée : $error';
  }

  @override
  String get bodyNotSaved => 'Impossible d’enregistrer le fichier.';

  @override
  String interceptReleaseFailed(String error) {
    return 'Les requêtes n’ont pas pu passer : $error';
  }

  @override
  String get heldEditsKept =>
      'Vos modifications ne sont pas parties avec elle. Elles sont encore ici : vous pouvez les envoyer dans une copie.';

  @override
  String get collVarNameFixed =>
      'Des requêtes utilisent ce nom. Vous pouvez le changer dans les variables de la collection.';

  @override
  String heldRuleAdded(String what) {
    return 'Règle ajoutée : $what n’est plus retenu';
  }

  @override
  String get icClientGone =>
      'L\'app a cessé d\'attendre pendant que la requête était retenue ; elle n\'a pas été envoyée';

  @override
  String get icRepeatAborted =>
      'Interrompue par HttpSapsan : la même requête vient d\'être interrompue';

  @override
  String get icStoppedBefore =>
      'La capture s\'est arrêtée avant que la requête soit retenue ; elle n\'a pas été envoyée';

  @override
  String get icAborted =>
      'Interrompue par la rétention HttpSapsan : la requête n\'a pas été envoyée';

  @override
  String get icStoppedHeld =>
      'La capture s\'est arrêtée pendant que la requête était retenue ; elle n\'a pas été envoyée';

  @override
  String get mocksMenu => 'Mocks et réécritures';

  @override
  String get mocksTitle => 'Mocks et réécritures';

  @override
  String get mocksToggle => 'Mocks activés';

  @override
  String mocksOnText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n règles actives',
      one: '$n règle active',
    );
    return '$_temp0';
  }

  @override
  String get mocksOnNoRules => 'Activés, mais aucune règle n’est active';

  @override
  String get mocksOffText => 'Désactivés : aucune règle ne change rien';

  @override
  String mocksActiveTooltip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Mocks activés : $n règles',
      one: 'Mocks activés : $n règle',
    );
    return '$_temp0';
  }

  @override
  String get mocksLinkText =>
      'Répondre à la place du serveur, ou modifier requêtes et réponses toutes seules, sans les retenir';

  @override
  String get mocksStayOnNote =>
      'Les règles agissent seules et, contrairement à l’interception, restent actives d’une capture à l’autre. Désactivez-les ici une fois terminé.';

  @override
  String get mocksOrderNote =>
      'Les règles s’appliquent dans l’ordre de la liste : pour chaque type, la première règle active qui correspond. Faites glisser pour réordonner.';

  @override
  String get mocksBypassNote =>
      'Les règles ne touchent ni le trafic de HttpSapsan lui-même, ni les hôtes qui passent sans déchiffrement (exclusion).';

  @override
  String get mocksRules => 'Règles';

  @override
  String get mocksNoRules => 'Aucune règle pour l’instant.';

  @override
  String get mockAddRule => 'Ajouter une règle';

  @override
  String get mockExport => 'Exporter les règles';

  @override
  String get mockImport => 'Importer des règles';

  @override
  String get mockResetHits => 'Remettre les compteurs à zéro';

  @override
  String get mockImportTitle => 'Importer des règles';

  @override
  String mockImportText(String name) {
    return 'Ajouter les règles de $name après les règles actuelles, ou remplacer toutes les règles par elles ?';
  }

  @override
  String get mockImportAppend => 'Ajouter';

  @override
  String get mockImportReplace => 'Tout remplacer';

  @override
  String mockImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n règles importées',
      one: '$n règle importée',
      zero: 'Aucune règle importée',
    );
    return '$_temp0';
  }

  @override
  String mockImportMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n règles répondent avec des fichiers absents de ce téléphone. Elles sont désactivées : ouvrez chacune et choisissez à nouveau son fichier.',
      one:
          '$n règle répond avec un fichier absent de ce téléphone. Elle est désactivée : ouvrez-la et choisissez à nouveau le fichier.',
    );
    return '$_temp0';
  }

  @override
  String get mockImportNotJson =>
      'Ce n’est pas un fichier de règles (JSON attendu).';

  @override
  String get mockGotIt => 'OK';

  @override
  String get mockActionMock => 'Simuler la réponse';

  @override
  String get mockActionMockText =>
      'HttpSapsan répond lui-même ; le serveur n’est pas appelé.';

  @override
  String get mockActionRewriteResponse => 'Réécrire la réponse';

  @override
  String get mockActionRewriteResponseText =>
      'La requête part au serveur ; son statut, ses en-têtes ou son corps changent au retour.';

  @override
  String get mockActionRewriteRequest => 'Réécrire la requête';

  @override
  String get mockActionRewriteRequestText =>
      'La méthode, le chemin, les paramètres, les en-têtes ou le corps changent avant l’envoi.';

  @override
  String get mockNewRule => 'Nouvelle règle';

  @override
  String get mockEditRule => 'Modifier la règle';

  @override
  String get mockDeleteRule => 'Supprimer la règle';

  @override
  String get mockRuleDeleted => 'Règle supprimée';

  @override
  String get mockDeleteTitle => 'Supprimer la règle ?';

  @override
  String mockDeleteFileText(String name) {
    return 'Son fichier de corps $name est supprimé avec elle. C’est irréversible.';
  }

  @override
  String mockRuleGone(int id) {
    return 'La règle #$id n’existe plus';
  }

  @override
  String get mockName => 'Nom';

  @override
  String get mockNameHint => 'Facultatif, pour la liste';

  @override
  String get mockMatchHeading => 'Quelles requêtes';

  @override
  String get mockQueryMatch => 'Paramètre de requête';

  @override
  String get mockQueryMatchHelp =>
      'Facultatif. Valeur vide : n’importe quelle valeur. * correspond à n’importe quel texte.';

  @override
  String get mockQueryNameNeeded => 'Saisissez le nom du paramètre.';

  @override
  String get mockMatchesAll =>
      'Ni app, ni hôte, ni chemin : la règle s’applique à toutes les requêtes déchiffrées.';

  @override
  String get mockResponseHeading => 'Réponse';

  @override
  String get mockRequestHeading => 'Requête';

  @override
  String get mockStatus => 'Statut';

  @override
  String get mockStatusKeep => 'Comme le serveur';

  @override
  String get mockStatusHelpMock => 'De 200 à 599. Vide : 200.';

  @override
  String get mockStatusHelpRewrite =>
      'De 200 à 599. Vide : le statut du serveur reste.';

  @override
  String get mockStatusRange => 'Un statut de 200 à 599.';

  @override
  String get mockMethod => 'Méthode';

  @override
  String get mockKeep => 'Inchangé';

  @override
  String get mockMethodInvalid => 'Méthode non valide.';

  @override
  String get mockNewPath => 'Chemin';

  @override
  String get mockNewPathHelp =>
      'Un nouveau chemin depuis /, sans paramètres. Vide : inchangé.';

  @override
  String get mockNewPathInvalid =>
      'Commencez par /, sans ?, #, espaces, guillemets, accolades, < > [ ] | \\ ^ ` ni caractères non latins (encodez-les avec %).';

  @override
  String get mockQueryOps => 'Paramètres de requête';

  @override
  String get mockHeaders => 'En-têtes';

  @override
  String get mockHeaderOps => 'Modifications d’en-têtes';

  @override
  String get mockHeadersHelp =>
      'Content-Length est déduit du corps. Sans Content-Type, le type est détecté d’après le texte ou le fichier.';

  @override
  String get mockHttpsOnlyText =>
      'Les requêtes en HTTP simple ne correspondent pas à cette règle';

  @override
  String get mockResponseBodyHint => 'Corps de la réponse';

  @override
  String get mockAddHeader => 'Ajouter un en-tête';

  @override
  String get mockAddParam => 'Ajouter un paramètre';

  @override
  String get mockRemoveRow => 'Retirer';

  @override
  String get mockOpSet => 'Définir';

  @override
  String get mockOpAdd => 'Ajouter';

  @override
  String get mockOpRemove => 'Retirer';

  @override
  String mockHeaderInvalid(String name) {
    return 'Ce n’est pas un nom d’en-tête : $name';
  }

  @override
  String mockHeaderLocked(String name) {
    return '$name est défini par HttpSapsan et ne peut pas être modifié.';
  }

  @override
  String get mockValueBreak =>
      'La valeur ne peut pas contenir de saut de ligne.';

  @override
  String get mockQueryInvalid =>
      'Pas de caractères de contrôle dans un paramètre.';

  @override
  String get mockBodyNone => 'Vide';

  @override
  String get mockBodyInline => 'Texte';

  @override
  String get mockBodyFile => 'Fichier';

  @override
  String get mockBodyFindReplace => 'Rechercher et remplacer';

  @override
  String get mockBodyNoneHelp => 'La réponse n’a pas de corps.';

  @override
  String get mockBodyKeepHelp => 'Le corps passe tel quel.';

  @override
  String mockInlineHelp(String size) {
    return '$size sur 1 Mo. Pour un corps plus grand, choisissez Fichier.';
  }

  @override
  String get mockInlineTooLarge =>
      'Plus de 1 Mo : choisissez Fichier pour un corps aussi grand.';

  @override
  String mockBodyBinary(String size) {
    return 'Corps binaire, $size';
  }

  @override
  String get mockClear => 'Effacer';

  @override
  String get mockFileNone => 'Aucun fichier choisi';

  @override
  String get mockPickFile => 'Choisir un fichier';

  @override
  String get mockReplaceFile => 'En choisir un autre';

  @override
  String get mockFileHelp =>
      'Jusqu’à 100 Mo. Le fichier est copié dans HttpSapsan : la règle fonctionne même si l’original est supprimé. Il est envoyé depuis le disque, pas depuis la mémoire.';

  @override
  String get mockFileTooLarge => 'Le fichier dépasse 100 Mo.';

  @override
  String get mockFilesFull =>
      'Les fichiers de corps occupent déjà 1 Go. Supprimez d’abord des règles avec fichier.';

  @override
  String mockFileFailed(String error) {
    return 'Impossible de copier le fichier : $error';
  }

  @override
  String get mockFind => 'Rechercher';

  @override
  String get mockReplaceWith => 'Remplacer par';

  @override
  String get mockRegex => 'Regex';

  @override
  String get mockIgnoreCase => 'Ignorer la casse';

  @override
  String get mockRegexGroupsHelp => '\$1, \$2 insèrent les groupes trouvés.';

  @override
  String get mockAddPair => 'Ajouter une paire';

  @override
  String get mockFindEmpty => 'Saisissez le texte à rechercher.';

  @override
  String mockTooManyPairs(int n) {
    return '$n paires au maximum.';
  }

  @override
  String get mockFindReplaceHelp =>
      'Les paires s’appliquent dans l’ordre au corps décompressé (gzip, br et autres), jusqu’à 16 Mo ; le résultat part non compressé. Si rien n’est trouvé, le corps reste tel quel.';

  @override
  String get mockDelay => 'Délai';

  @override
  String get mockNoDelay => 'Aucun';

  @override
  String get mockDelayHelp =>
      'Retarde la réponse jusqu’à 60 s : un réseau lent.';

  @override
  String get mockWarnSwitchOff =>
      'Les mocks sont désactivés : la règle est enregistrée mais ne fait rien tant qu’ils ne sont pas activés.';

  @override
  String get mockWarnOwnApp =>
      'Le trafic de HttpSapsan lui-même n’est jamais modifié : cette règle ne s’applique jamais.';

  @override
  String get mockWarnNotCaptured =>
      'Aucune des apps de la règle n’est capturée : elle ne s’appliquera qu’une fois l’une d’elles capturée.';

  @override
  String mockWarnBypass(String hosts) {
    return 'Dans certaines applis ou toutes, ces hôtes passent sans déchiffrement (exclusion), la règle ne s’y applique donc pas : $hosts';
  }

  @override
  String mockApplied(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Appliquée $n fois',
      one: 'Appliquée une fois',
    );
    return '$_temp0';
  }

  @override
  String get mockNeverApplied => 'Pas encore appliquée';

  @override
  String mockShadowed(String name) {
    return 'Sans effet : « $name » s’applique avant aux mêmes requêtes';
  }

  @override
  String mockShadowedByMock(String name) {
    return 'Sans effet : le mock « $name » répond à ces requêtes';
  }

  @override
  String mockHeadersCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n en-têtes',
      one: '$n en-tête',
    );
    return '$_temp0';
  }

  @override
  String mockParamsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n paramètres',
      one: '$n paramètre',
    );
    return '$_temp0';
  }

  @override
  String mockUseFileType(String type) {
    return 'Utiliser le type du fichier : $type';
  }

  @override
  String mockReplaceCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n remplacements',
      one: '$n remplacement',
    );
    return '$_temp0';
  }

  @override
  String get mockBodyEmpty => 'sans corps';

  @override
  String mockBodyInlineSize(String size) {
    return 'corps $size';
  }

  @override
  String mockBodyFileNamed(String name, String size) {
    return 'fichier $name ($size)';
  }

  @override
  String mockDelayShort(String time) {
    return 'délai $time';
  }

  @override
  String get mockTag => 'Mock';

  @override
  String get rewrittenTag => 'Réécrite';

  @override
  String get mockFromResponse => 'Créer un mock à partir de cette réponse';

  @override
  String get mockFromRequest => 'Créer un mock';

  @override
  String get mockTraceTitle => 'Règles de mocks';

  @override
  String mockTraceAnswered(String rule) {
    return 'Réponse de la règle $rule';
  }

  @override
  String mockTraceResponseRewritten(String rule) {
    return 'Réponse réécrite par la règle $rule';
  }

  @override
  String mockTraceRequestRewritten(String rule) {
    return 'Requête réécrite par la règle $rule';
  }

  @override
  String mockTraceOriginalStatus(int status) {
    return 'Le serveur a répondu $status';
  }

  @override
  String get mockTraceBodyChanged => 'Le corps a été modifié.';

  @override
  String mockTraceDelay(String time) {
    return 'Retardée de $time';
  }

  @override
  String mockTraceSkipped(String rule, String reason) {
    return 'La règle $rule correspondait mais a été ignorée : $reason';
  }

  @override
  String get mockTraceOriginalRequest => 'Requête telle que l’app l’a envoyée';

  @override
  String get mockTraceOriginalHeaders =>
      'En-têtes tels que le serveur les a envoyés';

  @override
  String get mockSkipTooLarge => 'le corps dépasse 16 Mo';

  @override
  String get mockSkipSlow => 'le corps est arrivé trop lentement';

  @override
  String get mockSkipStreaming => 'un flux (gRPC, server-sent events)';

  @override
  String get mockSkipUndecodable => 'le corps ne peut pas être décompressé';

  @override
  String get mockSkipFileMissing => 'le fichier de corps est absent';

  @override
  String get mockSkipClientBody => 'le corps de la requête n’a pas pu être lu';

  @override
  String get mockErrFileMissing =>
      'Le fichier de corps est absent ; choisissez-le à nouveau.';

  @override
  String get mockErrNoFlow => 'La requête n’est plus dans la liste.';

  @override
  String get mockErrNoResponse => 'La requête n’a pas de réponse à copier.';

  @override
  String get mockErrNotEnded => 'La réponse n’est pas encore terminée.';

  @override
  String get mockErrTruncated =>
      'Le corps de la réponse a été coupé à la limite de capture : il ne peut pas être copié en entier.';

  @override
  String get mockErrUndecodable =>
      'Le corps de la réponse ne peut pas être décompressé.';

  @override
  String mockErrRegex(String detail) {
    return 'Expression régulière non valide : $detail';
  }

  @override
  String mockErrTooMany(int n) {
    return '$n règles au maximum.';
  }

  @override
  String get mockSkipBadUrl => 'la nouvelle URL n’a pas pu être construite';

  @override
  String get mockErrReplaceLong =>
      'Un texte à rechercher ou de remplacement dépasse 64 Ko.';

  @override
  String mockErrInlineTotal(int max) {
    return 'Les corps texte de toutes les règles occupent ensemble plus de $max Mo. Enregistrez les gros comme fichiers.';
  }

  @override
  String get welcomeTitle => 'Bienvenue dans HttpSapsan !';

  @override
  String get welcomeAll => 'Où elles se connectent';

  @override
  String get welcomeAllText =>
      'Choisissez une appli et voyez à quels serveurs elle parle, quand, et combien de données elle échange.';

  @override
  String get welcomeContentText =>
      'C’est en général chiffré. Pour lire le contenu, il faut un certificat, et nous vous montrerons comment l’installer.';

  @override
  String get welcomeMetaText =>
      'Certaines applis ne font pas confiance à un tel certificat. Leur contenu ne s’ouvrira pas, mais vous verrez quand même leurs connexions.';

  @override
  String get welcomeRootText =>
      'Avec le root, elles seront bien moins nombreuses.';

  @override
  String get welcomeVpn => 'Vos données restent chez vous';

  @override
  String get welcomeVpnText =>
      'Pour voir le trafic, HttpSapsan active un VPN directement sur ce téléphone. Seules les applis que vous choisissez y passent, et seulement après avoir appuyé sur Démarrer. HttpSapsan lit et enregistre leur trafic, puis le transmet à leurs serveurs. Rien de ce trafic n’est envoyé au développeur de HttpSapsan. L’enregistrement reste sur le téléphone et n’atteint un ordinateur que si vous activez vous-même le mode bureau.';

  @override
  String get agree => 'J’accepte';

  @override
  String get caSave => 'Enregistrez le certificat';

  @override
  String get caInstall => 'Installez-le dans les Paramètres';

  @override
  String get caPick =>
      'À la fin, choisissez le fichier enregistré dans Download/HttpSapsan. À votre retour, cet écran se met à jour tout seul.';

  @override
  String caOtherPath(String label) {
    return 'Introuvable ? Cherchez « $label » dans les Paramètres.';
  }

  @override
  String get caNeedsLock =>
      'Ce téléphone n’a pas de verrouillage d’écran. Android peut vous demander d’en définir un d’abord.';

  @override
  String get caUserDone =>
      'Les navigateurs, vos builds debug et les autres applis qui acceptent ce certificat sont déchiffrés. Le reste s’affiche en « métadonnées seules ».';

  @override
  String get caInstallTitle => 'Installer le certificat';

  @override
  String get oldCaTitle => 'Supprimez l’ancien certificat';

  @override
  String oldCaText(String name) {
    return '« $name » ne sert plus mais reste parmi les certificats utilisateur. Ouvrez-les et supprimez-le.';
  }

  @override
  String get openCerts => 'Ouvrir les certificats';

  @override
  String get ownApp => 'Votre propre appli';

  @override
  String get ownAppText =>
      'Autorisez les certificats utilisateur dans son build debug et ses requêtes seront déchiffrées sans root. Le build release ne change pas.';

  @override
  String get ownAppHave =>
      'Si l’appli a déjà ce fichier, ajoutez-y seulement le bloc debug-overrides.';

  @override
  String get ownAppPins =>
      'Si l’appli épingle des certificats dans le code (CertificatePinner d’OkHttp), désactivez-le dans le build debug.';

  @override
  String get ownAppFlutter =>
      'Flutter : Dart ne lit pas ce fichier. Joignez le certificat enregistré au build debug et passez-le à SecurityContext.defaultContext.setTrustedCertificatesBytes.';

  @override
  String get trustHow => 'Comment l’autoriser';

  @override
  String get firefoxSteps =>
      'Dans Firefox, ouvrez Paramètres, À propos de Firefox, touchez le logo cinq fois, puis activez « Use third party CA certificates » dans les paramètres secrets.';

  @override
  String get newRequest => 'Nouvelle requête';

  @override
  String get urlNeeded => 'Saisissez l’adresse de la requête.';

  @override
  String get importCurl => 'Importer cURL';

  @override
  String get curlImported => 'La requête a été remplie à partir de cURL.';

  @override
  String curlIgnored(String options) {
    return 'Non pris en compte : $options.';
  }

  @override
  String curlFiles(String files) {
    return 'À choisir de nouveau sur le téléphone : $files.';
  }

  @override
  String get curlReplaces => 'Ce qui est rempli maintenant sera remplacé.';

  @override
  String get curlNotCurl => 'Ce n’est pas une commande curl.';

  @override
  String get curlNoUrl => 'La commande ne contient pas d’adresse.';

  @override
  String get curlUnclosedQuote =>
      'Un guillemet n’est pas fermé dans la commande : elle n’a peut-être été copiée qu’en partie.';

  @override
  String get curlFill => 'Remplir';

  @override
  String get collections => 'Collections';

  @override
  String get collEmptyTitle => 'Aucune collection pour l’instant';

  @override
  String get collEmptyText =>
      'Gardez ici des requêtes pour les renvoyer plus tard, ou importez une collection Postman.';

  @override
  String get collNew => 'Nouvelle collection';

  @override
  String get collName => 'Nom de la collection';

  @override
  String get collImport => 'Importer';

  @override
  String get collExport => 'Exporter pour Postman';

  @override
  String get collRename => 'Renommer';

  @override
  String get collCreate => 'Créer';

  @override
  String collDeleteTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String collDeleteText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'La collection et ses $n requêtes seront supprimées du téléphone. Cette action est irréversible.',
      one: 'La collection et sa requête seront supprimées du téléphone. Cette action est irréversible.',
      zero: 'La collection vide sera supprimée du téléphone. Cette action est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String collDeleteFolderText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Le dossier et ses $n requêtes seront supprimés de la collection. Cette action est irréversible.',
      one: 'Le dossier et sa requête seront supprimés de la collection. Cette action est irréversible.',
      zero: 'Le dossier vide sera supprimé de la collection. Cette action est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String get collDeleteRequestText =>
      'La requête sera supprimée de la collection. Cette action est irréversible.';

  @override
  String collImported(String name, String requests) {
    return '« $name » importée : $requests';
  }

  @override
  String get collNoRequests =>
      'Aucune requête pour l’instant. Appuyez longuement sur une requête du trafic et choisissez « Enregistrer dans une collection ».';

  @override
  String get collSaveTo => 'Enregistrer dans une collection';

  @override
  String collSavedTo(String name) {
    return 'Enregistré dans « $name »';
  }

  @override
  String collSavedNoBody(String name) {
    return 'Enregistré dans « $name » sans le corps : il n’a pas été capturé en entier';
  }

  @override
  String collAlreadyIn(String name) {
    return '« $name » contient déjà cette requête';
  }

  @override
  String collAllIn(String name) {
    return '« $name » contient déjà toutes ces requêtes';
  }

  @override
  String collNoBodyN(int n) {
    return 'sans corps complet : $n';
  }

  @override
  String get collFlowGone => 'La requête n’est plus parmi celles capturées.';

  @override
  String get collFiles =>
      'Les fichiers ne sont pas conservés dans une collection Postman : choisissez-les à nouveau avant l’envoi.';

  @override
  String get collSaved => 'Enregistré';

  @override
  String get collVars => 'Variables';

  @override
  String collVarsPick(String name) {
    return 'Ce qui est coché devient des variables de « $name ». Les valeurs viennent déjà des requêtes.';
  }

  @override
  String get collVarsOffer => 'Suggérées';

  @override
  String get collVarsMore => 'Peuvent être ajoutées';

  @override
  String collVarsSave(int n) {
    return 'Enregistrer, variables : $n';
  }

  @override
  String get collVarsNone => 'Sans variables';

  @override
  String collVarInUrl(String name) {
    return '$name dans l’URL';
  }

  @override
  String get collVarUpdate => 'sera mise à jour';

  @override
  String get collVarOld =>
      'La collection a une autre valeur, elle sera remplacée par celle-ci.';

  @override
  String get collVarBefore => 'Avant et après';

  @override
  String get collVarSkip => 'Pas de variable';

  @override
  String get collVarTaken => 'Ce nom existe déjà';

  @override
  String get collVarBadName => 'Le nom ne peut pas contenir d’accolades';

  @override
  String collVarsHint(String example) {
    return 'Écrivez $example dans une requête, la valeur y sera mise à l’envoi.';
  }

  @override
  String get collVarsEmpty => 'Pas encore de variables';

  @override
  String get collVarAdd => 'Ajouter une variable';

  @override
  String get collVarsFresh =>
      'Un jeton a expiré ? Enregistrez de nouveau l’hôte dans cette collection ou collez ici la nouvelle valeur : elle change dans toutes les requêtes.';

  @override
  String collVarDeleteText(int n) {
    return 'Requêtes qui ne partiront pas sans elle : $n';
  }

  @override
  String get collVarOff => 'désactivée';

  @override
  String get collVarOn => 'Activée';

  @override
  String get collExportTitle => 'Exporter aussi les valeurs ?';

  @override
  String get collExportText =>
      'Les variables peuvent contenir des jetons et des clés. Ce qui est écrit dans les requêtes elles-mêmes va tel quel dans le fichier.';

  @override
  String get collExportWith => 'Avec les valeurs';

  @override
  String get collExportEmpty => 'Sans les valeurs';

  @override
  String collSavedVarsN(int n) {
    return 'variables : $n';
  }

  @override
  String get collErrGone => 'La collection n’existe plus.';

  @override
  String get collErrItemGone => 'Cet élément n’est plus dans la collection.';

  @override
  String collErrTooMany(int n) {
    return 'Il peut y avoir au plus $n collections. Supprimez-en une d’abord.';
  }

  @override
  String collNoValue(String names) {
    return 'Pas de valeur pour : $names';
  }

  @override
  String get collErrUrl => 'L’URL doit commencer par http:// ou https://';

  @override
  String get collErrNotJson =>
      'Ce n’est pas un fichier de collection (JSON attendu).';

  @override
  String get collErrFormat =>
      'Ce n’est pas une collection Postman au format v2.1 ou v2.0.';

  @override
  String get collErrComplex =>
      'Le fichier de la collection est endommagé ou trop complexe.';

  @override
  String get collErrStorage =>
      'Impossible d’écrire dans le stockage du téléphone. Vérifiez l’espace libre.';

  @override
  String collErrTooLarge(int mb) {
    return 'Une collection peut faire au plus $mb Mo.';
  }

  @override
  String collErrTooManyItems(int n) {
    return 'Une collection peut contenir au plus $n dossiers et requêtes.';
  }

  @override
  String get welcomeIntro => 'Voyez ce que vos applis échangent avec Internet.';

  @override
  String get welcomeContent => 'Ce qu’elles envoient';

  @override
  String get welcomeMeta => 'Ce qui peut rester fermé';

  @override
  String get certInstall => 'Installer le certificat';

  @override
  String get certWhy => 'À quoi sert le certificat';

  @override
  String get certWhyText =>
      'Les applis chiffrent presque tout ce qu’elles envoient. Avec ce certificat, HttpSapsan peut vous montrer le contenu, pas seulement les adresses. Il a été créé sur votre téléphone, et sa clé n’en sort jamais.';

  @override
  String get certByRoot => 'Installer avec le root';

  @override
  String get certByHand => 'Installer à la main';

  @override
  String get certNext => 'Suivant';

  @override
  String get certSaveText =>
      'Le fichier apparaîtra dans le dossier Download/HttpSapsan. À l’étape suivante, vous le choisirez dans les paramètres du téléphone.';

  @override
  String certPickFile(String name) {
    return 'Choisissez le fichier $name';
  }

  @override
  String get certNotYet =>
      'Le certificat n’est pas encore là. Rouvrez les paramètres et suivez toutes les étapes jusqu’au bout.';

  @override
  String get certDone => 'C’est fait, le certificat est installé';

  @override
  String get certDoneUser =>
      'Vous pouvez maintenant lire le contenu des navigateurs et des autres applis qui font confiance à ce certificat. Pour le reste, vous verrez l’adresse, l’heure et la taille.';

  @override
  String get certDoneSystem =>
      'Vous pouvez maintenant lire le contenu de la plupart des applis. Après un redémarrage du téléphone, il faudra réinstaller le certificat. Pour l’éviter, enregistrez le module Magisk sur l’écran Certificat.';

  @override
  String get findings => 'Failles de sécurité';

  @override
  String get findingsText =>
      'Cherche les fuites et les points faibles dans les requêtes capturées. Rien ne quitte le téléphone.';

  @override
  String get findingsNone => 'Rien trouvé';

  @override
  String get findingsNoneText =>
      'Les fuites et les points faibles des requêtes capturées apparaîtront ici.';

  @override
  String get findingsHigh => 'Élevées';

  @override
  String get findingsMedium => 'Moyennes';

  @override
  String get findingsLow => 'Faibles';

  @override
  String get findingsFalse => 'Fausses';

  @override
  String get findingsSaveFalse => 'Enregistrer les fausses dans un fichier';

  @override
  String get findingsNoFalse =>
      'Aucune faille n\'est encore marquée comme fausse';

  @override
  String get findingsOpen => 'Ouvertes';

  @override
  String get findingsConfirmed => 'Confirmées';

  @override
  String get findingsNoOpen => 'Aucune faille ouverte';

  @override
  String get findingsNoOpenText => 'Les nouvelles apparaîtront ici.';

  @override
  String get findingsNoConfirmed => 'Aucune faille confirmée pour l\'instant';

  @override
  String get findingsNoConfirmedText =>
      'Ouvrez une faille et touchez « Confirmée » si le problème est réel.';

  @override
  String get findingsNoFalseText =>
      'Ouvrez une faille et touchez « Fausse » s\'il n\'y a pas de problème.';

  @override
  String get finding => 'Faille';

  @override
  String get findingCheck => 'à vérifier';

  @override
  String get findingConfirmed => 'Confirmée';

  @override
  String get findingFalse => 'Fausse';

  @override
  String get findingWhy => 'Pourquoi c\'est important';

  @override
  String get findingFix => 'Comment corriger';

  @override
  String get findingRequests => 'Requêtes avec cette faille';

  @override
  String get findingSave => 'Enregistrer';

  @override
  String get findingSaved => 'Enregistrée';

  @override
  String get findingSavedText =>
      'Enregistrée avec sa requête. Elle reste dans « Failles enregistrées » même si vous supprimez le trafic.';

  @override
  String get findingsSaved => 'Failles enregistrées';

  @override
  String get findingsSavedNone => 'Aucune faille enregistrée';

  @override
  String get findingsSavedNoneText =>
      'Ouvrez une faille et touchez « Enregistrer ». Elle reste ici même sans sa requête, son hôte ou son application.';

  @override
  String get findingUnsaveTitle => 'Supprimer la faille enregistrée ?';

  @override
  String get findingUnsaveText =>
      'Les requêtes enregistrées avec elle seront aussi supprimées.';

  @override
  String get findingRequestHeader => 'En-tête de la requête';

  @override
  String get findingResponseHeader => 'En-tête de la réponse';

  @override
  String get riskHigh => 'Élevé';

  @override
  String get riskMedium => 'Moyen';

  @override
  String get riskLow => 'Faible';

  @override
  String riskHighN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n élevées',
      one: '$n élevée',
    );
    return '$_temp0';
  }

  @override
  String riskMediumN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n moyennes',
      one: '$n moyenne',
    );
    return '$_temp0';
  }

  @override
  String riskLowN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n faibles',
      one: '$n faible',
    );
    return '$_temp0';
  }

  @override
  String fdSecretSent(String name) {
    return 'L\'application envoie une clé secrète $name';
  }

  @override
  String fdSecretAnswer(String name) {
    return 'Clé secrète $name dans une réponse';
  }

  @override
  String get fdSecretWhy =>
      'Quiconque voit ce trafic peut prendre la clé et agir au nom du service : lire ses données ou dépenser son argent.';

  @override
  String get fdSecretFix =>
      'Révoquez la clé, créez-en une nouvelle et gardez-la uniquement sur le serveur.';

  @override
  String fdTokenElsewhere(String host) {
    return 'Le jeton de $host part vers un autre site';
  }

  @override
  String get fdTokenElsewhereWhy =>
      'Celui qui reçoit le jeton peut se connecter à la place de l\'utilisateur.';

  @override
  String get fdTokenElsewhereFix =>
      'N\'envoyez le jeton qu\'au serveur qui l\'a émis.';

  @override
  String get fdPasswordUrl => 'Mot de passe dans l\'URL';

  @override
  String get fdPasswordUrlWhy =>
      'Les URL restent dans les journaux du serveur, et le mot de passe avec elles.';

  @override
  String get fdPasswordUrlFix =>
      'Envoyez le mot de passe dans le corps d\'une requête POST.';

  @override
  String get fdTokenUrl => 'Jeton d\'accès dans l\'URL';

  @override
  String get fdTokenUrlWhy =>
      'Les URL restent dans les journaux et l\'historique. Celui qui les y lit entre dans le compte.';

  @override
  String get fdTokenUrlFix => 'Envoyez le jeton dans l\'en-tête Authorization.';

  @override
  String get fdCleartextLogin => 'Connexion sans chiffrement';

  @override
  String get fdCleartextLoginWhy =>
      'Toute personne sur le même Wi-Fi voit le mot de passe ou la session et peut se connecter à la place de l\'utilisateur.';

  @override
  String get fdCleartext => 'Requêtes sans chiffrement';

  @override
  String get fdCleartextWhy =>
      'Toute personne sur le même Wi-Fi peut les lire et les modifier.';

  @override
  String get fdPersonalClear => 'Données personnelles sans chiffrement';

  @override
  String get fdPersonalClearWhy =>
      'Toute personne sur le même Wi-Fi peut lire le téléphone, le nom ou la date de naissance de l\'utilisateur.';

  @override
  String get rulesTitle => 'Règles de sécurité';

  @override
  String get rulesBuiltin => 'Règles intégrées';

  @override
  String get rulesBuiltinNote =>
      'L\'analyse suit ces règles. Touchez-en une pour la voir en entier. Elles ne se modifient pas, mais chacune peut être désactivée ou servir de base à la vôtre.';

  @override
  String get ruleNotReported =>
      'Niveau faible : désactivée tant que vous ne l\'activez pas.';

  @override
  String get rulesSearchHint => 'Nom, id, motif ou champ';

  @override
  String get ruleDeleted => 'Règle supprimée';

  @override
  String get ruleMakeOwn => 'Créer la mienne à partir d\'elle';

  @override
  String get rulesNone => 'Pas encore de règles';

  @override
  String get rulesNoneText =>
      'Ajoutez une règle ou importez un jeu partagé pour vérifier le trafic selon vos motifs.';

  @override
  String get ruleAdd => 'Ajouter une règle';

  @override
  String get ruleEdit => 'Modifier la règle';

  @override
  String get ruleTitleLabel => 'Titre du constat';

  @override
  String get ruleLevel => 'Niveau';

  @override
  String get rulePatternKind => 'Correspondance';

  @override
  String get ruleContains => 'Contient';

  @override
  String get ruleRegex => 'Regex';

  @override
  String get ruleIgnoreCase => 'Ignorer la casse';

  @override
  String get ruleWhere => 'Où chercher';

  @override
  String get ruleWhereHint => 'Laissez vide pour chercher partout.';

  @override
  String get ruleWhereUrl => 'URL';

  @override
  String get ruleWhereReqHeader => 'En-têtes de requête';

  @override
  String get ruleWhereReqBody => 'Corps de requête';

  @override
  String get ruleWhereRespHeader => 'En-têtes de réponse';

  @override
  String get ruleWhereRespBody => 'Corps de réponse';

  @override
  String get ruleHost => 'Hôte (facultatif)';

  @override
  String get ruleMethod => 'Méthode (facultatif)';

  @override
  String get ruleWhyLabel => 'Pourquoi c\'est important (facultatif)';

  @override
  String get ruleFixLabel => 'Comment corriger (facultatif)';

  @override
  String get ruleDelete => 'Supprimer';

  @override
  String get ruleNeedsPattern =>
      'Une règle a besoin d\'un titre et d\'un motif';

  @override
  String get regexGroupUnclosed => 'La parenthèse ( n\'est pas fermée';

  @override
  String get regexGroupUnopened => 'Une parenthèse ) en trop';

  @override
  String get regexClassUnclosed => 'Le crochet [ n\'est pas fermé';

  @override
  String get regexNothingToRepeat => 'Rien avant à répéter';

  @override
  String get regexLookAround =>
      '(?=…), (?!…) et (?<=…) ne sont pas pris en charge';

  @override
  String get regexBackReference =>
      'Les références aux groupes, comme \\1, ne sont pas prises en charge';

  @override
  String get regexEscape => 'Séquence inconnue après \\';

  @override
  String get regexTooBig => 'Le motif est trop grand';

  @override
  String regexBad(String reason) {
    return 'Erreur dans la regex : $reason';
  }

  @override
  String regexAt(String what, int n) {
    return '$what, caractère $n';
  }

  @override
  String get rulesMine => 'Mes règles';

  @override
  String rulesOnN(int n) {
    return 'Activées ($n)';
  }

  @override
  String rulesOffN(int n) {
    return 'Désactivées ($n)';
  }

  @override
  String rulesCount(int on, int n) {
    return '$on sur $n activées';
  }

  @override
  String rulesShown(int n, int all) {
    return '$n sur $all';
  }

  @override
  String rulesMoreN(int n) {
    return 'Afficher plus ($n)';
  }

  @override
  String get rulesSort => 'Trier';

  @override
  String get rulesSortId => 'Par numéro';

  @override
  String get rulesSortName => 'Par nom';

  @override
  String get rulesSortLevel => 'Niveau élevé d\'abord';

  @override
  String ruleBasedOn(String id) {
    return 'Basée sur $id';
  }

  @override
  String get ruleBasedOnText =>
      'La vérification est celle de la règle intégrée, conditions comprises. Le titre, le niveau, l\'hôte, la méthode et les listes ci-dessous sont à vous.';

  @override
  String get ruleWordsHint =>
      'Séparés par des virgules. Vide : comme dans la règle intégrée.';

  @override
  String get ruleNeedsTitle => 'Une règle a besoin d\'un titre';

  @override
  String ruleBuiltinOn(String id) {
    return '$id reste activée et trouvera la même chose';
  }

  @override
  String get ruleTurnOff => 'Désactiver';

  @override
  String get rulesImport => 'Importer';

  @override
  String get rulesExport => 'Exporter';

  @override
  String get rulesBadFile => 'Ce fichier n\'est pas une liste de règles';

  @override
  String get settingsRules => 'Règles de sécurité';

  @override
  String get settingsRulesText =>
      'Vos règles et celles de la communauté pour la vérification du trafic';

  @override
  String rulesImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n règles ajoutées',
      one: '$n règle ajoutée',
      zero: 'Aucune nouvelle règle',
    );
    return '$_temp0';
  }

  @override
  String get fdCleartextFix =>
      'Passez à HTTPS et désactivez le HTTP simple dans l\'application.';

  @override
  String get fdJwtUnsigned => 'Jeton sans signature';

  @override
  String fdJwtGuessable(String key) {
    return 'Jeton avec une clé facile à deviner : $key';
  }

  @override
  String get fdJwtForgeWhy =>
      'N\'importe qui peut créer un tel jeton pour n\'importe quel utilisateur et se connecter avec.';

  @override
  String get fdJwtForgeFix =>
      'Signez les jetons avec une longue clé aléatoire et refusez ceux sans signature.';

  @override
  String fdJwtLong(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Le jeton est valable $n jours',
      one: 'Le jeton est valable $n jour',
    );
    return '$_temp0';
  }

  @override
  String get fdJwtForever => 'Le jeton n\'expire jamais';

  @override
  String get fdJwtLongWhy => 'Un jeton volé fonctionne pendant tout ce temps.';

  @override
  String get fdJwtLongFix =>
      'Émettez des jetons de quelques minutes ou heures et renouvelez-les avec un refresh token.';

  @override
  String get fdPasswordAnswer => 'Mot de passe dans une réponse';

  @override
  String get fdPasswordAnswerWhy =>
      'Le serveur ne devrait jamais renvoyer un mot de passe, même haché : un hachage peut être cassé.';

  @override
  String get fdPasswordAnswerFix => 'Retirez ce champ de la réponse.';

  @override
  String fdClientTrusted(String field) {
    return 'L\'application fixe « $field » elle-même';
  }

  @override
  String get fdClientTrustedWhy =>
      'Si le serveur y croit, chacun peut mettre sa propre valeur. Modifiez-la dans la requête et voyez ce que fait le serveur.';

  @override
  String get fdClientTrustedFix =>
      'Calculez la valeur sur le serveur et ignorez celle reçue.';

  @override
  String fdObjectId(String name) {
    return 'Accès par numéro : $name';
  }

  @override
  String get fdObjectIdWhy =>
      'Si le serveur ne vérifie pas le propriétaire, un autre numéro ouvre les données d\'autrui. Essayez avec deux comptes à vous.';

  @override
  String get fdObjectIdFix =>
      'Vérifiez sur le serveur que l\'élément appartient à l\'utilisateur.';

  @override
  String fdSharedLogin(String login) {
    return 'Un seul identifiant pour tous : $login';
  }

  @override
  String get fdSharedLoginWhy =>
      'L\'application se connecte avec son propre compte. N\'importe qui peut en extraire ce mot de passe et utiliser le serveur en son nom.';

  @override
  String get fdSharedLoginFix =>
      'Retirez le mot de passe de l\'application, changez-le sur le serveur et donnez un accès propre à chaque utilisateur.';

  @override
  String get fdUrlPhone => 'Numéro de téléphone dans l\'URL';

  @override
  String get fdUrlEmail => 'Adresse e-mail dans l\'URL';

  @override
  String get fdUrlPersonWhy =>
      'Les URL restent dans les journaux des serveurs et des proxys, et il est facile d\'y mettre un autre numéro ou une autre adresse. Vérifiez la réponse du serveur avec deux comptes à vous.';

  @override
  String get fdUrlPersonFix =>
      'Envoyez-le dans le corps de la requête et vérifiez sur le serveur qui demande.';

  @override
  String get fdLookupPhone => 'Recherche d\'une personne par téléphone';

  @override
  String get fdLookupEmail => 'Recherche d\'une personne par e-mail';

  @override
  String get fdLookupWhy =>
      'Si le serveur répond à tout numéro ou adresse, on peut collecter les données d\'autrui en les essayant. Essayez avec deux comptes à vous.';

  @override
  String get fdLookupFix =>
      'Ne renvoyez que les données de l\'utilisateur connecté.';

  @override
  String fdServerError(String what) {
    return 'L\'erreur révèle des détails internes : $what';
  }

  @override
  String get fdServerErrorWhy =>
      'Elle montre comment sont faits le code et la base de données, ce qui facilite une attaque.';

  @override
  String get fdServerErrorFix =>
      'Répondez par un message général et gardez les détails dans le journal du serveur.';

  @override
  String get fdDatabase => 'Adresse de base de données avec son mot de passe';

  @override
  String get fdDatabaseWhy =>
      'Quiconque la voit peut se connecter à la base et tout lire ou modifier, si elle est ouverte sur Internet.';

  @override
  String get fdDatabaseFix =>
      'Changez le mot de passe, gardez l\'adresse uniquement sur le serveur et fermez la base aux connexions extérieures.';

  @override
  String fdServerFile(String what) {
    return 'Le serveur livre un de ses fichiers : $what';
  }

  @override
  String get fdServerFileWhy =>
      'Les fichiers du serveur ne sont pas destinés aux utilisateurs. Un seul suffit souvent à montrer que d\'autres sont lisibles, mots de passe compris.';

  @override
  String get fdServerFileFix =>
      'Ne construisez pas de chemins de fichiers à partir de ce qu\'envoie l\'application et vérifiez que le code est exécuté, pas envoyé comme texte.';

  @override
  String get fdJavaObject => 'L\'application envoie un objet Java';

  @override
  String get fdJavaObjectWhy =>
      'Si le serveur le décode sans contrôle, un objet modifié peut lui faire exécuter le code d\'un autre.';

  @override
  String get fdJavaObjectFix =>
      'Envoyez des données simples, comme du JSON. Si les objets Java sont nécessaires, n\'autorisez que des classes connues.';

  @override
  String get fdInternal => 'Adresse interne dans une réponse';

  @override
  String get fdInternalWhy =>
      'Elle montre comment est fait le réseau derrière le serveur.';

  @override
  String get fdInternalFix => 'Ne donnez que des adresses publiques.';

  @override
  String fdVersion(String version) {
    return 'Le serveur annonce sa version : $version';
  }

  @override
  String get fdVersionWhy =>
      'Les failles connues de cette version sont faciles à trouver.';

  @override
  String get fdVersionFix => 'Masquez la version dans les réglages du serveur.';

  @override
  String get fdCard => 'Numéro de carte complet dans une réponse';

  @override
  String get fdCardWhy =>
      'Celui qui reçoit la réponse reçoit le numéro de carte.';

  @override
  String get fdCardFix => 'N\'envoyez que les quatre derniers chiffres.';

  @override
  String get fdTrackerEmail => 'L\'adresse e-mail part vers l\'analytique';

  @override
  String get fdTrackerPhone => 'Le numéro de téléphone part vers l\'analytique';

  @override
  String get fdTrackerLocation => 'La position part vers l\'analytique';

  @override
  String get fdTrackerIban =>
      'Le numéro de compte bancaire part vers l\'analytique';

  @override
  String get fdTrackerWhy =>
      'Une autre entreprise reçoit les données personnelles de l\'utilisateur, souvent à son insu.';

  @override
  String get fdTrackerFix =>
      'Ne les envoyez pas ou remplacez-les par un identifiant aléatoire.';

  @override
  String get steps => 'Étapes';

  @override
  String get stepsEmptyTitle => 'Aucune étape pour l’instant';

  @override
  String get stepsEmptyText =>
      'Activez les images de l’écran dans l’Aperçu, appuyez sur Démarrer et utilisez l’appli. Chaque étape montre l’écran et les requêtes de ce moment.';

  @override
  String stepN(int n) {
    return 'Étape $n';
  }

  @override
  String stepRequestsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n requêtes',
      one: '$n requête',
    );
    return '$_temp0';
  }

  @override
  String get stepBefore => 'Avant';

  @override
  String get stepAfter => 'Après';

  @override
  String stepBackgroundN(int n) {
    return 'En arrière-plan : $n';
  }

  @override
  String stepMoreN(int n) {
    return '$n de plus';
  }

  @override
  String get pictureProtected => 'L’appli ne permet pas de filmer cet écran';

  @override
  String get pictureHidden => 'L’appli n’était pas à l’écran';

  @override
  String get pictureStopped => 'L’enregistrement de l’écran était déjà terminé';

  @override
  String get pictureGone => 'Supprimée pour libérer de l’espace';

  @override
  String get filmScreen => 'Images de l’écran';

  @override
  String get filmTitle => 'Qu’y avait-il à l’écran ?';

  @override
  String get filmText =>
      'Quand l’appli envoie des requêtes, HttpSapsan prend une image de l’écran avant celles-ci et une autre après les réponses. Les images restent sur ce téléphone.';

  @override
  String get filmOneApp =>
      'Android demandera ce qu’il faut partager. Choisissez une seule appli : ni les notifications ni les autres applis n’apparaîtront alors sur les images.';

  @override
  String get filmWhole =>
      'Tout l’écran est filmé, avec les notifications et les autres applis. Pendant ce temps, la fenêtre flottante n’apparaît pas.';

  @override
  String get filmEnded =>
      'L’enregistrement de l’écran est terminé, la capture continue. Réactivez-le pour obtenir d’autres images.';

  @override
  String get filmContinue => 'Continuer';

  @override
  String get stepOnScreen => 'Ce qu’il y avait à l’écran';

  @override
  String stepsSelectedN(int n) {
    return 'Sélectionnées : $n';
  }

  @override
  String get stepsSelectAll => 'Tout sélectionner';

  @override
  String stepsDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Supprimer $n étapes ?',
      one: 'Supprimer $n étape ?',
    );
    return '$_temp0';
  }

  @override
  String get stepsDeleteText =>
      'Les images sont supprimées aussi. Les requêtes restent dans la liste.';

  @override
  String get report => 'Rapport';

  @override
  String get reportReview =>
      'Tout ce qui figure sur ces images ira dans le rapport. Noircissez ce que les autres ne doivent pas voir, ou retirez l’image.';

  @override
  String get reportHide => 'Masquer les jetons et les mots de passe';

  @override
  String get reportHideOn =>
      'Les noms, adresses et autres données personnelles des requêtes restent tels quels.';

  @override
  String get reportHideOff =>
      'Quiconque ouvre le rapport verra les jetons et les mots de passe, et pourrait entrer dans le compte.';

  @override
  String get reportBodies => 'Corps des requêtes et des réponses';

  @override
  String get reportPaint => 'Noircir';

  @override
  String get reportPaintHint =>
      'Tracez un rectangle sur ce que les autres ne doivent pas voir. Déplacez et zoomez avec deux doigts.';

  @override
  String get reportTakeOut => 'Retirer l’image';

  @override
  String get reportPutBack => 'Remettre';

  @override
  String get reportTakenOut => 'L’image a été retirée';

  @override
  String get reportSave => 'Enregistrer';

  @override
  String get reportShare => 'Partager';

  @override
  String get reportHidden => 'masqué';

  @override
  String reportCut(String size) {
    return 'Seul le début est affiché, $size au total';
  }

  @override
  String get reportNoteHidden =>
      'Les jetons, les mots de passe et les cookies sont masqués. Un même numéro désigne une même valeur.';

  @override
  String get reportNoteTime =>
      'Les images et les requêtes sont associées uniquement par le temps : rien ne garantit que cet écran les ait envoyées.';
}
