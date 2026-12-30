import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'strings_de.dart';
import 'strings_en.dart';
import 'strings_es.dart';
import 'strings_fr.dart';
import 'strings_id.dart';
import 'strings_pl.dart';
import 'strings_pt.dart';
import 'strings_ru.dart';
import 'strings_tr.dart';
import 'strings_uk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings)!;
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('id'),
    Locale('pl'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('ru'),
    Locale('tr'),
    Locale('uk'),
  ];

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Host, path, status, app'**
  String get searchHint;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @certificate.
  ///
  /// In en, this message translates to:
  /// **'Certificate'**
  String get certificate;

  /// No description provided for @appsToCapture.
  ///
  /// In en, this message translates to:
  /// **'Apps to capture'**
  String get appsToCapture;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @exportHar.
  ///
  /// In en, this message translates to:
  /// **'Export all as HAR'**
  String get exportHar;

  /// No description provided for @certMissing.
  ///
  /// In en, this message translates to:
  /// **'The HttpSapsan certificate is not installed, so HTTPS stays encrypted.'**
  String get certMissing;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @copyAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get copyAddress;

  /// No description provided for @deleteRequest.
  ///
  /// In en, this message translates to:
  /// **'Delete request'**
  String get deleteRequest;

  /// No description provided for @analyticsFilters.
  ///
  /// In en, this message translates to:
  /// **'Analytics filters'**
  String get analyticsFilters;

  /// No description provided for @exitAgain.
  ///
  /// In en, this message translates to:
  /// **'Go back again to exit'**
  String get exitAgain;

  /// No description provided for @addAppsShort.
  ///
  /// In en, this message translates to:
  /// **'Add apps'**
  String get addAppsShort;

  /// No description provided for @waitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for traffic'**
  String get waitingTitle;

  /// No description provided for @waitingText.
  ///
  /// In en, this message translates to:
  /// **'Open one of the picked apps, or refresh a page in it.'**
  String get waitingText;

  /// No description provided for @emptyOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Session overview'**
  String get emptyOverviewTitle;

  /// No description provided for @emptyOverviewText.
  ///
  /// In en, this message translates to:
  /// **'The capture\'s state and the counters of requests, hosts and traffic will be here.'**
  String get emptyOverviewText;

  /// No description provided for @emptyTrafficTitle.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get emptyTrafficTitle;

  /// No description provided for @emptyTrafficText.
  ///
  /// In en, this message translates to:
  /// **'Every request of the picked apps will be here: method, path, status and timing.'**
  String get emptyTrafficText;

  /// No description provided for @emptyHostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Hosts'**
  String get emptyHostsTitle;

  /// No description provided for @emptyHostsText.
  ///
  /// In en, this message translates to:
  /// **'The servers the apps talk to will be here, with their endpoints, methods and statuses.'**
  String get emptyHostsText;

  /// No description provided for @emptyAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get emptyAnalyticsTitle;

  /// No description provided for @emptyAnalyticsText.
  ///
  /// In en, this message translates to:
  /// **'Requests over time, top endpoints, statuses and latency will be here.'**
  String get emptyAnalyticsText;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @certUserOnlyShort.
  ///
  /// In en, this message translates to:
  /// **'Not every app is decrypted'**
  String get certUserOnlyShort;

  /// No description provided for @certUserOnly.
  ///
  /// In en, this message translates to:
  /// **'Certificate in the user store: browsers and apps that allow it are decrypted, other apps show metadata only.'**
  String get certUserOnly;

  /// No description provided for @setUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get setUp;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for traffic…'**
  String get waiting;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @savedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {p}'**
  String savedTo(String p);

  /// The scope that covers every app of the phone, chosen on purpose.
  ///
  /// In en, this message translates to:
  /// **'Whole phone'**
  String get wholePhone;

  /// No description provided for @wholePhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'All phone traffic'**
  String get wholePhoneTitle;

  /// No description provided for @wholePhoneNote.
  ///
  /// In en, this message translates to:
  /// **'Metadata only for apps that do not trust the certificate.'**
  String get wholePhoneNote;

  /// No description provided for @wholePhoneConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Capture the whole phone?'**
  String get wholePhoneConfirmTitle;

  /// No description provided for @wholePhoneConfirmText.
  ///
  /// In en, this message translates to:
  /// **'The picked apps ({n}) leave the list.'**
  String wholePhoneConfirmText(int n);

  /// Nothing to capture yet: what Start needs, as an invitation rather than an error.
  ///
  /// In en, this message translates to:
  /// **'To start, pick the apps to capture or the whole phone.'**
  String get pickScopeHint;

  /// No description provided for @noScope.
  ///
  /// In en, this message translates to:
  /// **'Nothing selected'**
  String get noScope;

  /// How many apps are picked for capture.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} app selected} other{{n} apps selected}}'**
  String appsSelected(int n);

  /// No description provided for @choose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get choose;

  /// No description provided for @addApps.
  ///
  /// In en, this message translates to:
  /// **'Add apps'**
  String get addApps;

  /// No description provided for @addAppsHint.
  ///
  /// In en, this message translates to:
  /// **'Pick the apps whose traffic you want to see, or the whole phone.'**
  String get addAppsHint;

  /// No description provided for @selectedApps.
  ///
  /// In en, this message translates to:
  /// **'Apps to capture'**
  String get selectedApps;

  /// No description provided for @addApp.
  ///
  /// In en, this message translates to:
  /// **'Add an app'**
  String get addApp;

  /// No description provided for @appRemoved.
  ///
  /// In en, this message translates to:
  /// **'{app} removed from the list'**
  String appRemoved(String app);

  /// No description provided for @lastAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop capture?'**
  String get lastAppTitle;

  /// No description provided for @lastAppText.
  ///
  /// In en, this message translates to:
  /// **'With nothing picked there is nothing to capture, so capture stops.'**
  String get lastAppText;

  /// No description provided for @stopCapture.
  ///
  /// In en, this message translates to:
  /// **'Stop capture'**
  String get stopCapture;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @hostRemoved.
  ///
  /// In en, this message translates to:
  /// **'{host} removed with its requests'**
  String hostRemoved(String host);

  /// An app taken out of the list together with its [n] captured requests. An app taken out of the list together with its n captured requests (a snackbar).
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{app} removed from the list with {n} request} other{{app} removed from the list with {n} requests}}'**
  String appRemovedWithFlows(String app, int n);

  /// No description provided for @hostsFilters.
  ///
  /// In en, this message translates to:
  /// **'Host filters'**
  String get hostsFilters;

  /// No description provided for @hostsFilterApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get hostsFilterApps;

  /// No description provided for @hostsFilterStatusHint.
  ///
  /// In en, this message translates to:
  /// **'Hosts with at least one such request'**
  String get hostsFilterStatusHint;

  /// No description provided for @deleteShownHosts.
  ///
  /// In en, this message translates to:
  /// **'Delete the hosts shown'**
  String get deleteShownHosts;

  /// No description provided for @deleteShownHostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the hosts shown?'**
  String get deleteShownHostsTitle;

  /// No description provided for @deleteShownFlows.
  ///
  /// In en, this message translates to:
  /// **'Delete the requests shown'**
  String get deleteShownFlows;

  /// No description provided for @deleteShownFlowsTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the requests shown?'**
  String get deleteShownFlowsTitle;

  /// What Clear removes on the traffic while a filter or a search narrows the list. May be followed by deleteHostsPinned.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} request will be deleted.} other{{n} requests will be deleted.}}'**
  String deleteFlowsText(int n);

  /// No description provided for @clearAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear everything?'**
  String get clearAllTitle;

  /// What the Hosts section's delete button removes: [hosts] with [requests]; [pinned] stay. What the Hosts delete button removes. {hosts} is hostsN ("3 hosts"), {requests} is requestsN ("12 requests"), already counted.
  ///
  /// In en, this message translates to:
  /// **'{hosts} and {requests} will be deleted.'**
  String deleteHostsText(String hosts, String requests);

  /// Added after deleteHostsText when some requests are pinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned requests stay: {pinned}.'**
  String deleteHostsPinned(int pinned);

  /// No description provided for @swipeToRemove.
  ///
  /// In en, this message translates to:
  /// **'Swipe an app aside to remove it'**
  String get swipeToRemove;

  /// No description provided for @vpnDenied.
  ///
  /// In en, this message translates to:
  /// **'VPN permission was not granted'**
  String get vpnDenied;

  /// No description provided for @vpnFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the VPN interface'**
  String get vpnFailed;

  /// No description provided for @vpnNoApps.
  ///
  /// In en, this message translates to:
  /// **'None of the chosen apps is on this phone any more. Choose apps again.'**
  String get vpnNoApps;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navTraffic.
  ///
  /// In en, this message translates to:
  /// **'Traffic'**
  String get navTraffic;

  /// The overview's title before Start: nothing runs yet, which is not the same as stopped.
  ///
  /// In en, this message translates to:
  /// **'Not capturing'**
  String get notCapturingTitle;

  /// No description provided for @capturingTitle.
  ///
  /// In en, this message translates to:
  /// **'Capturing'**
  String get capturingTitle;

  /// The certificate line of the overview: the CA is not installed.
  ///
  /// In en, this message translates to:
  /// **'Certificate not installed: HTTPS stays encrypted'**
  String get certStateMissing;

  /// Opens the scope of capture from the overview.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @capturedRequests.
  ///
  /// In en, this message translates to:
  /// **'Captured requests'**
  String get capturedRequests;

  /// No description provided for @perMinute.
  ///
  /// In en, this message translates to:
  /// **'+{n} req/min'**
  String perMinute(int n);

  /// No description provided for @uniqueHosts.
  ///
  /// In en, this message translates to:
  /// **'Unique hosts'**
  String get uniqueHosts;

  /// No description provided for @hostsSplit.
  ///
  /// In en, this message translates to:
  /// **'{decrypted} decrypted · {metadata} metadata only'**
  String hostsSplit(int decrypted, int metadata);

  /// No description provided for @uploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get uploaded;

  /// No description provided for @uploadedText.
  ///
  /// In en, this message translates to:
  /// **'From apps to servers'**
  String get uploadedText;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// No description provided for @downloadedText.
  ///
  /// In en, this message translates to:
  /// **'From servers to apps'**
  String get downloadedText;

  /// [n] comes formatted, with the thousands separated as on the tiles.
  ///
  /// In en, this message translates to:
  /// **'View all ({n})'**
  String viewAll(String n);

  /// No description provided for @selectApps.
  ///
  /// In en, this message translates to:
  /// **'Select apps'**
  String get selectApps;

  /// Why [n] hosts show metadata only, by the decryption setting and where the CA is trusted. Why some hosts show metadata only. {hosts} is hostsN ("3 hosts"); {reason} is one of metadataOnlyNoteOff/Missing/UserOnly/None.
  ///
  /// In en, this message translates to:
  /// **'Metadata only: {hosts}. {reason}'**
  String metadataOnlyNote(String hosts, String reason);

  /// Reason in metadataOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Decryption is off in Settings.'**
  String get metadataOnlyNoteOff;

  /// Reason in metadataOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'The certificate is not installed.'**
  String get metadataOnlyNoteMissing;

  /// Reason in metadataOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Their apps do not trust a user certificate, or the hosts are on the bypass list.'**
  String get metadataOnlyNoteUserOnly;

  /// Reason in metadataOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Their apps most likely pin certificates, or the hosts are on the bypass list.'**
  String get metadataOnlyNoteNone;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get show;

  /// A number of requests, also used inside other strings.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} request} other{{n} requests}}'**
  String requestsN(int n);

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @lawfulUse.
  ///
  /// In en, this message translates to:
  /// **'Use HttpSapsan only with apps and services that are yours or that you are allowed to test.'**
  String get lawfulUse;

  /// No description provided for @supportDev.
  ///
  /// In en, this message translates to:
  /// **'Support the development'**
  String get supportDev;

  /// No description provided for @supportDevText.
  ///
  /// In en, this message translates to:
  /// **'Donate for new features and fixes'**
  String get supportDevText;

  /// No description provided for @updateAsk.
  ///
  /// In en, this message translates to:
  /// **'Check for new versions?'**
  String get updateAsk;

  /// No description provided for @updateAskText.
  ///
  /// In en, this message translates to:
  /// **'Once an hour HttpSapsan will ask GitHub for the latest version. What you capture stays on the phone.'**
  String get updateAskText;

  /// No description provided for @updateAskYes.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get updateAskYes;

  /// No description provided for @updateAskNo.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get updateAskNo;

  /// No description provided for @updateOut.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is out'**
  String updateOut(String version);

  /// No description provided for @updatesSetting.
  ///
  /// In en, this message translates to:
  /// **'Check automatically'**
  String get updatesSetting;

  /// No description provided for @updatesSettingText.
  ///
  /// In en, this message translates to:
  /// **'Once an hour, on GitHub.'**
  String get updatesSettingText;

  /// No description provided for @versionTitle.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String versionTitle(String version);

  /// No description provided for @versionCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get versionCheck;

  /// No description provided for @versionChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get versionChecking;

  /// No description provided for @versionLatest.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version'**
  String get versionLatest;

  /// No description provided for @versionCheckedNow.
  ///
  /// In en, this message translates to:
  /// **'Checked just now'**
  String get versionCheckedNow;

  /// No description provided for @versionNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'GitHub did not answer. Try again later'**
  String get versionNoAnswer;

  /// No description provided for @updates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updates;

  /// No description provided for @versionIsLatest.
  ///
  /// In en, this message translates to:
  /// **'Version {version}, the latest'**
  String versionIsLatest(String version);

  /// No description provided for @versionChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked: {when}'**
  String versionChecked(String when);

  /// No description provided for @versionMine.
  ///
  /// In en, this message translates to:
  /// **'You have {version}'**
  String versionMine(String version);

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get updateDownload;

  /// No description provided for @updateInBrowser.
  ///
  /// In en, this message translates to:
  /// **'The APK downloads in your browser. Open the file to install the new version. Your data stays.'**
  String get updateInBrowser;

  /// No description provided for @whatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNew;

  /// No description provided for @updateStops.
  ///
  /// In en, this message translates to:
  /// **'Updating stops the capture'**
  String get updateStops;

  /// No description provided for @noLinkApp.
  ///
  /// In en, this message translates to:
  /// **'No app can open this link'**
  String get noLinkApp;

  /// No description provided for @licences.
  ///
  /// In en, this message translates to:
  /// **'Third-party licences'**
  String get licences;

  /// No description provided for @licencesText.
  ///
  /// In en, this message translates to:
  /// **'Components of the core, Flutter and Dart packages'**
  String get licencesText;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetFilters;

  /// No description provided for @fStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get fStatus;

  /// No description provided for @fMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get fMethod;

  /// No description provided for @fType.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get fType;

  /// No description provided for @fErrors.
  ///
  /// In en, this message translates to:
  /// **'Errors'**
  String get fErrors;

  /// No description provided for @fOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get fOther;

  /// No description provided for @fImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get fImages;

  /// No description provided for @fText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get fText;

  /// No description provided for @onlyPinned.
  ///
  /// In en, this message translates to:
  /// **'Only pinned'**
  String get onlyPinned;

  /// No description provided for @hideTunnels.
  ///
  /// In en, this message translates to:
  /// **'Hide undecrypted'**
  String get hideTunnels;

  /// No description provided for @pinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinned;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get pin;

  /// No description provided for @unpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpin;

  /// No description provided for @replay.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get replay;

  /// No description provided for @editAndSend.
  ///
  /// In en, this message translates to:
  /// **'Edit and send'**
  String get editAndSend;

  /// No description provided for @replayTimes.
  ///
  /// In en, this message translates to:
  /// **'Repeat several times'**
  String get replayTimes;

  /// No description provided for @replayCountTitle.
  ///
  /// In en, this message translates to:
  /// **'How many times to repeat'**
  String get replayCountTitle;

  /// No description provided for @replayCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get replayCustom;

  /// No description provided for @replayCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Number of repeats'**
  String get replayCustomTitle;

  /// No description provided for @replayProgress.
  ///
  /// In en, this message translates to:
  /// **'Repeating… {done}/{total}'**
  String replayProgress(int done, int total);

  /// No description provided for @replayDoneN.
  ///
  /// In en, this message translates to:
  /// **'Repeated {ok}/{total}'**
  String replayDoneN(int ok, int total);

  /// No description provided for @onlyThisApp.
  ///
  /// In en, this message translates to:
  /// **'Only this app'**
  String get onlyThisApp;

  /// No description provided for @onlyThisHost.
  ///
  /// In en, this message translates to:
  /// **'Only this host'**
  String get onlyThisHost;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @replayTag.
  ///
  /// In en, this message translates to:
  /// **'repeat'**
  String get replayTag;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sending;

  /// No description provided for @shown.
  ///
  /// In en, this message translates to:
  /// **'{a} of {b}'**
  String shown(int a, int b);

  /// No description provided for @scope.
  ///
  /// In en, this message translates to:
  /// **'Selected hosts'**
  String get scope;

  /// No description provided for @scopeOnly.
  ///
  /// In en, this message translates to:
  /// **'Capture only selected hosts'**
  String get scopeOnly;

  /// A chip over the requests while scopeOnly is on: only the {n} selected hosts are captured. Short: it stands in a row.
  ///
  /// In en, this message translates to:
  /// **'Selected hosts only: {n}'**
  String scopeOnlyChip(int n);

  /// No description provided for @scopeOnlyText.
  ///
  /// In en, this message translates to:
  /// **'Other hosts pass straight through: not decrypted and not listed.'**
  String get scopeOnlyText;

  /// No description provided for @onlyScopeView.
  ///
  /// In en, this message translates to:
  /// **'Show only selected hosts'**
  String get onlyScopeView;

  /// No description provided for @addToScope.
  ///
  /// In en, this message translates to:
  /// **'Add to selected hosts'**
  String get addToScope;

  /// No description provided for @addedToScope.
  ///
  /// In en, this message translates to:
  /// **'{h} added to selected hosts'**
  String addedToScope(String h);

  /// No description provided for @hosts.
  ///
  /// In en, this message translates to:
  /// **'Hosts'**
  String get hosts;

  /// No description provided for @searchHosts.
  ///
  /// In en, this message translates to:
  /// **'Search hosts'**
  String get searchHosts;

  /// No description provided for @scopeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing selected: all hosts are shown and captured.'**
  String get scopeEmpty;

  /// No description provided for @hostsHint.
  ///
  /// In en, this message translates to:
  /// **'Tick the hosts you work with.'**
  String get hostsHint;

  /// No description provided for @pipOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Floating window is switched off'**
  String get pipOffTitle;

  /// No description provided for @pipOffText.
  ///
  /// In en, this message translates to:
  /// **'Picture-in-picture is turned off for HttpSapsan in Android settings, so the app cannot shrink into a floating window during capture.'**
  String get pipOffText;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @noHostsYet.
  ///
  /// In en, this message translates to:
  /// **'No hosts captured yet: start capture and open the app.'**
  String get noHostsYet;

  /// No description provided for @composer.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get composer;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @params.
  ///
  /// In en, this message translates to:
  /// **'Params'**
  String get params;

  /// No description provided for @addRow.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addRow;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @value.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get value;

  /// No description provided for @formatJson.
  ///
  /// In en, this message translates to:
  /// **'Format JSON'**
  String get formatJson;

  /// No description provided for @http1Only.
  ///
  /// In en, this message translates to:
  /// **'HTTP/1.1 only'**
  String get http1Only;

  /// No description provided for @bodyHint.
  ///
  /// In en, this message translates to:
  /// **'Request body'**
  String get bodyHint;

  /// No description provided for @queryParams.
  ///
  /// In en, this message translates to:
  /// **'Query parameters'**
  String get queryParams;

  /// No description provided for @cookies.
  ///
  /// In en, this message translates to:
  /// **'Cookies'**
  String get cookies;

  /// No description provided for @setCookies.
  ///
  /// In en, this message translates to:
  /// **'Set-Cookie'**
  String get setCookies;

  /// No description provided for @tree.
  ///
  /// In en, this message translates to:
  /// **'Tree'**
  String get tree;

  /// No description provided for @timing.
  ///
  /// In en, this message translates to:
  /// **'Timing'**
  String get timing;

  /// No description provided for @connection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connection;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @request.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get request;

  /// No description provided for @response.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get response;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages ({n})'**
  String messages(int n);

  /// No description provided for @copyUrl.
  ///
  /// In en, this message translates to:
  /// **'Copy URL'**
  String get copyUrl;

  /// No description provided for @copyCurl.
  ///
  /// In en, this message translates to:
  /// **'Copy as cURL'**
  String get copyCurl;

  /// No description provided for @saveHar.
  ///
  /// In en, this message translates to:
  /// **'Save as HAR'**
  String get saveHar;

  /// No description provided for @curlBodyFile.
  ///
  /// In en, this message translates to:
  /// **'cURL copied. Save the binary body separately as body.bin'**
  String get curlBodyFile;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'{what} copied'**
  String copied(String what);

  /// No description provided for @protocol.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get protocol;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @state.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @started.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get started;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sent;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get received;

  /// No description provided for @contentType.
  ///
  /// In en, this message translates to:
  /// **'Content type'**
  String get contentType;

  /// No description provided for @app.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get app;

  /// No description provided for @client.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get client;

  /// No description provided for @server.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get server;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'live'**
  String get live;

  /// No description provided for @noTls.
  ///
  /// In en, this message translates to:
  /// **'no TLS'**
  String get noTls;

  /// A size in bytes. {n} picks the plural form; {size} is the same number with thousands separated ("1,234").
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{size} byte} other{{size} bytes}}'**
  String bytes(int n, String size);

  /// A length in characters. {n} picks the plural form; {size} is the same number with thousands separated.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{size} character} other{{size} characters}}'**
  String chars(int n, String size);

  /// No description provided for @showValue.
  ///
  /// In en, this message translates to:
  /// **'Show the value'**
  String get showValue;

  /// No description provided for @hideValue.
  ///
  /// In en, this message translates to:
  /// **'Hide the value'**
  String get hideValue;

  /// No description provided for @copyValue.
  ///
  /// In en, this message translates to:
  /// **'Copy the value'**
  String get copyValue;

  /// No description provided for @base64Text.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get base64Text;

  /// No description provided for @base64Invalid.
  ///
  /// In en, this message translates to:
  /// **'Not valid base64'**
  String get base64Invalid;

  /// No description provided for @base64Binary.
  ///
  /// In en, this message translates to:
  /// **'Binary data, shown as hex'**
  String get base64Binary;

  /// No description provided for @base64Open.
  ///
  /// In en, this message translates to:
  /// **'Decode base64'**
  String get base64Open;

  /// No description provided for @base64Pad.
  ///
  /// In en, this message translates to:
  /// **'Padding “=”'**
  String get base64Pad;

  /// No description provided for @base64InBody.
  ///
  /// In en, this message translates to:
  /// **'Base64 in the body'**
  String get base64InBody;

  /// No description provided for @base64ShowInTree.
  ///
  /// In en, this message translates to:
  /// **'Show in tree'**
  String get base64ShowInTree;

  /// No description provided for @valueCopied.
  ///
  /// In en, this message translates to:
  /// **'{name} value copied'**
  String valueCopied(String name);

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @headers.
  ///
  /// In en, this message translates to:
  /// **'Headers ({n})'**
  String headers(int n);

  /// No description provided for @body.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get body;

  /// No description provided for @noBody.
  ///
  /// In en, this message translates to:
  /// **'No body'**
  String get noBody;

  /// No description provided for @waitingBody.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the body…'**
  String get waitingBody;

  /// No description provided for @pretty.
  ///
  /// In en, this message translates to:
  /// **'Pretty'**
  String get pretty;

  /// No description provided for @text.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get text;

  /// No description provided for @allShort.
  ///
  /// In en, this message translates to:
  /// **'ALL'**
  String get allShort;

  /// No description provided for @analytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// No description provided for @desktopTitle.
  ///
  /// In en, this message translates to:
  /// **'Desktop mode'**
  String get desktopTitle;

  /// No description provided for @desktopMode.
  ///
  /// In en, this message translates to:
  /// **'Desktop mode'**
  String get desktopMode;

  /// No description provided for @desktopModeText.
  ///
  /// In en, this message translates to:
  /// **'The requests are also shown in a browser on your computer, in a large interface.'**
  String get desktopModeText;

  /// No description provided for @desktopWifi.
  ///
  /// In en, this message translates to:
  /// **'Over Wi-Fi'**
  String get desktopWifi;

  /// No description provided for @desktopWifiText.
  ///
  /// In en, this message translates to:
  /// **'Off: over USB only (adb). On: over Wi-Fi only, from a computer on the same network, with the code.'**
  String get desktopWifiText;

  /// No description provided for @desktopAutoOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off if nobody uses it for an hour'**
  String get desktopAutoOff;

  /// No description provided for @desktopAutoOffText.
  ///
  /// In en, this message translates to:
  /// **'A page counts while its browser tab is in view; a hidden tab or a minimized window does not.'**
  String get desktopAutoOffText;

  /// No description provided for @desktopWaiting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get desktopWaiting;

  /// No description provided for @desktopWaitingWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi: the server starts listening as soon as the phone joins a Wi-Fi network.'**
  String get desktopWaitingWifi;

  /// No description provided for @desktopOffIdle.
  ///
  /// In en, this message translates to:
  /// **'Turned off: nobody used it for an hour.'**
  String get desktopOffIdle;

  /// No description provided for @desktopFailed.
  ///
  /// In en, this message translates to:
  /// **'The server did not start: {e}'**
  String desktopFailed(String e);

  /// No description provided for @desktopCannotListen.
  ///
  /// In en, this message translates to:
  /// **'Cannot open the port on the Wi-Fi address, trying again by itself: {e}'**
  String desktopCannotListen(String e);

  /// No description provided for @desktopNoNotification.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for HttpSapsan: nothing outside the app shows that the server runs, and the notification cannot turn it off. Turn them on, or turn the desktop mode off when you are done.'**
  String get desktopNoNotification;

  /// No description provided for @desktopCode.
  ///
  /// In en, this message translates to:
  /// **'Login code'**
  String get desktopCode;

  /// No description provided for @desktopRunning.
  ///
  /// In en, this message translates to:
  /// **'Running on {address} · browsers signed in: {sessions}'**
  String desktopRunning(String address, int sessions);

  /// Desktop mode over Wi-Fi: anyone on the network may be trying codes. "Over Wi-Fi" is the switch desktopWifi.
  ///
  /// In en, this message translates to:
  /// **'Wrong codes entered: {n}. If that was not you, turn \"Over Wi-Fi\" off here.'**
  String desktopFailedLoginsWifi(int n);

  /// Desktop mode over USB (localhost only).
  ///
  /// In en, this message translates to:
  /// **'Wrong codes entered: {n}. If that was not you, turn the desktop mode off: an app on this phone or someone with adb access to it is trying codes.'**
  String desktopFailedLoginsUsb(int n);

  /// No description provided for @desktopUsbTitle.
  ///
  /// In en, this message translates to:
  /// **'Over USB'**
  String get desktopUsbTitle;

  /// No description provided for @desktopUsbStep1.
  ///
  /// In en, this message translates to:
  /// **'1. Connect the phone with USB debugging on.'**
  String get desktopUsbStep1;

  /// No description provided for @desktopUsbStep2.
  ///
  /// In en, this message translates to:
  /// **'2. On the computer, run:'**
  String get desktopUsbStep2;

  /// No description provided for @desktopUsbStep3.
  ///
  /// In en, this message translates to:
  /// **'3. Open in the browser and enter the code:'**
  String get desktopUsbStep3;

  /// No description provided for @desktopWifiTitle.
  ///
  /// In en, this message translates to:
  /// **'Over Wi-Fi'**
  String get desktopWifiTitle;

  /// No description provided for @desktopWifiStep.
  ///
  /// In en, this message translates to:
  /// **'Open on a computer in the same network and enter the code:'**
  String get desktopWifiStep;

  /// No description provided for @desktopWifiNote.
  ///
  /// In en, this message translates to:
  /// **'The connection is encrypted. The browser will warn once that it does not know the phone\'s certificate: go on to the page.'**
  String get desktopWifiNote;

  /// No description provided for @desktopFingerprint.
  ///
  /// In en, this message translates to:
  /// **'To make sure nobody is in between, compare the certificate\'s SHA-256 fingerprint in the browser with this one:'**
  String get desktopFingerprint;

  /// No description provided for @desktopSecurity.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the code sees the captured traffic, passwords and tokens included. Five wrong codes change the code and lock logins for a while. The server runs while the switch is on, with or without capture, and a notification shows it.'**
  String get desktopSecurity;

  /// No description provided for @desktopBar.
  ///
  /// In en, this message translates to:
  /// **'Desktop · code {code} · port {port}'**
  String desktopBar(String code, int port);

  /// No description provided for @desktopBarWaiting.
  ///
  /// In en, this message translates to:
  /// **'Desktop · waiting for Wi-Fi'**
  String get desktopBarWaiting;

  /// No description provided for @minutes15.
  ///
  /// In en, this message translates to:
  /// **'15 min'**
  String get minutes15;

  /// No description provided for @hour1.
  ///
  /// In en, this message translates to:
  /// **'1 h'**
  String get hour1;

  /// No description provided for @allTime.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allTime;

  /// No description provided for @noDataInWindow.
  ///
  /// In en, this message translates to:
  /// **'No requests in this period.'**
  String get noDataInWindow;

  /// No description provided for @requestsOverTime.
  ///
  /// In en, this message translates to:
  /// **'Requests over time'**
  String get requestsOverTime;

  /// No description provided for @peakAvg.
  ///
  /// In en, this message translates to:
  /// **'Peak: {peak} req/min · Avg: {avg} req/min'**
  String peakAvg(int peak, String avg);

  /// No description provided for @statusDistribution.
  ///
  /// In en, this message translates to:
  /// **'HTTP status distribution'**
  String get statusDistribution;

  /// No description provided for @status2xx.
  ///
  /// In en, this message translates to:
  /// **'2xx Success'**
  String get status2xx;

  /// No description provided for @status3xx.
  ///
  /// In en, this message translates to:
  /// **'3xx Redirect / cache'**
  String get status3xx;

  /// No description provided for @status4xx.
  ///
  /// In en, this message translates to:
  /// **'4xx Client error'**
  String get status4xx;

  /// No description provided for @status5xx.
  ///
  /// In en, this message translates to:
  /// **'5xx Server error'**
  String get status5xx;

  /// No description provided for @statusErrors.
  ///
  /// In en, this message translates to:
  /// **'Connection errors'**
  String get statusErrors;

  /// No description provided for @latencyP50.
  ///
  /// In en, this message translates to:
  /// **'p50 latency'**
  String get latencyP50;

  /// No description provided for @latencyP95.
  ///
  /// In en, this message translates to:
  /// **'p95 latency'**
  String get latencyP95;

  /// No description provided for @latencyMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get latencyMax;

  /// No description provided for @topEndpoints.
  ///
  /// In en, this message translates to:
  /// **'Top endpoints'**
  String get topEndpoints;

  /// No description provided for @inListN.
  ///
  /// In en, this message translates to:
  /// **'In the list: {n}'**
  String inListN(int n);

  /// No description provided for @userAppsN.
  ///
  /// In en, this message translates to:
  /// **'User ({n})'**
  String userAppsN(int n);

  /// No description provided for @systemAppsN.
  ///
  /// In en, this message translates to:
  /// **'System ({n})'**
  String systemAppsN(int n);

  /// No description provided for @systemBadge.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemBadge;

  /// No description provided for @addedBadge.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get addedBadge;

  /// No description provided for @chosenBadge.
  ///
  /// In en, this message translates to:
  /// **'Chosen'**
  String get chosenBadge;

  /// No description provided for @searchInBody.
  ///
  /// In en, this message translates to:
  /// **'Search in the body…'**
  String get searchInBody;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatches;

  /// No description provided for @prevMatch.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get prevMatch;

  /// No description provided for @nextMatch.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get nextMatch;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get clearSearch;

  /// No description provided for @wrapLines.
  ///
  /// In en, this message translates to:
  /// **'Wrap long lines'**
  String get wrapLines;

  /// No description provided for @highlightOffLarge.
  ///
  /// In en, this message translates to:
  /// **'The formatted body is too large: shown without highlighting'**
  String get highlightOffLarge;

  /// No description provided for @highlightAll.
  ///
  /// In en, this message translates to:
  /// **'Highlight all'**
  String get highlightAll;

  /// No description provided for @endpointsN.
  ///
  /// In en, this message translates to:
  /// **'Endpoints ({n})'**
  String endpointsN(int n);

  /// A number of hosts, also used inside other strings.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} host} other{{n} hosts}}'**
  String hostsN(int n);

  /// No description provided for @searchHostsHint.
  ///
  /// In en, this message translates to:
  /// **'Search a domain or endpoint…'**
  String get searchHostsHint;

  /// No description provided for @allHostsN.
  ///
  /// In en, this message translates to:
  /// **'All ({n})'**
  String allHostsN(int n);

  /// No description provided for @decryptedHostsN.
  ///
  /// In en, this message translates to:
  /// **'Decrypted ({n})'**
  String decryptedHostsN(int n);

  /// No description provided for @tunnelledHostsN.
  ///
  /// In en, this message translates to:
  /// **'Metadata ({n})'**
  String tunnelledHostsN(int n);

  /// No description provided for @tunnelledBadge.
  ///
  /// In en, this message translates to:
  /// **'Metadata only'**
  String get tunnelledBadge;

  /// No description provided for @trustYes.
  ///
  /// In en, this message translates to:
  /// **'Content visible'**
  String get trustYes;

  /// No description provided for @trustYesText.
  ///
  /// In en, this message translates to:
  /// **'This app accepts a certificate you install. With the HttpSapsan certificate installed, its requests are decrypted. Hosts it pins stay metadata only.'**
  String get trustYesText;

  /// No description provided for @trustPart.
  ///
  /// In en, this message translates to:
  /// **'Content visible for some hosts'**
  String get trustPart;

  /// {hosts}: the hosts, one a line.
  ///
  /// In en, this message translates to:
  /// **'This app accepts a certificate you install only for these hosts:\n{hosts}\n\nThe others show metadata only.'**
  String trustPartText(String hosts);

  /// No description provided for @trustNoText.
  ///
  /// In en, this message translates to:
  /// **'This app accepts only the certificates of the system, as most apps do since Android 7. You see its hosts, sizes and timing, but not the content. If it is your own app, allow user certificates in its debug build.'**
  String get trustNoText;

  /// No description provided for @trustMaybe.
  ///
  /// In en, this message translates to:
  /// **'Only trying will tell'**
  String get trustMaybe;

  /// No description provided for @trustMaybeText.
  ///
  /// In en, this message translates to:
  /// **'This app checks certificates in its own way. HttpSapsan tries to decrypt it; a host that refuses goes through as metadata only.'**
  String get trustMaybeText;

  /// Why an app refused the certificate while the CA is in the system store.
  ///
  /// In en, this message translates to:
  /// **'The app rejected the certificate: it most likely pins its own.'**
  String get hostRejectedNone;

  /// Why an app built for Android 17 refused the certificate although the CA is in the system store: the part Android 17 asks for (certificate transparency) is not installed yet.
  ///
  /// In en, this message translates to:
  /// **'The app rejected the certificate: Android 17 checks it more strictly. Install the certificate again.'**
  String get hostRejectedLogs;

  /// Why an app refused the certificate while the CA is not installed. "Certificate" is the screen title (certificate).
  ///
  /// In en, this message translates to:
  /// **'The certificate is not installed, so the content is not decrypted.'**
  String get hostRejectedMissing;

  /// Why an app refused the certificate while the CA is only in the user store.
  ///
  /// In en, this message translates to:
  /// **'The app does not trust a user certificate.'**
  String get hostRejectedUserOnly;

  /// No description provided for @hostTunnelText.
  ///
  /// In en, this message translates to:
  /// **'Metadata only: the content is not decrypted.'**
  String get hostTunnelText;

  /// No description provided for @endpointsShort.
  ///
  /// In en, this message translates to:
  /// **'Endpoints'**
  String get endpointsShort;

  /// No description provided for @hideShort.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hideShort;

  /// No description provided for @reqShort.
  ///
  /// In en, this message translates to:
  /// **'{n} req'**
  String reqShort(int n);

  /// No description provided for @decoded.
  ///
  /// In en, this message translates to:
  /// **'decoded'**
  String get decoded;

  /// No description provided for @truncated.
  ///
  /// In en, this message translates to:
  /// **'truncated'**
  String get truncated;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @cannotRenderImage.
  ///
  /// In en, this message translates to:
  /// **'Cannot render the image'**
  String get cannotRenderImage;

  /// No description provided for @noMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessages;

  /// No description provided for @notDecryptedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not decrypted'**
  String get notDecryptedTitle;

  /// A protocol name: a TLS connection passed through without decryption.
  ///
  /// In en, this message translates to:
  /// **'TLS tunnel'**
  String get protocolTlsTunnel;

  /// A protocol name: a decrypted TLS connection that does not carry HTTP.
  ///
  /// In en, this message translates to:
  /// **'TLS (not HTTP)'**
  String get protocolTlsNotHttp;

  /// Title over a plain TCP connection.
  ///
  /// In en, this message translates to:
  /// **'Not HTTP'**
  String get noHttpTitleNotHttp;

  /// Title over a decrypted TLS connection that does not carry HTTP.
  ///
  /// In en, this message translates to:
  /// **'Decrypted, not HTTP'**
  String get noHttpTitleDecrypted;

  /// A tunnelled TLS connection while the CA is in the system store.
  ///
  /// In en, this message translates to:
  /// **'This TLS connection went through without decryption, so its headers and body are not visible, only metadata. The certificate is in the system store, so the app most likely pins certificates, or the host is on the bypass list.'**
  String get notDecryptedTunnelNone;

  /// A tunnelled TLS connection while the CA is not installed.
  ///
  /// In en, this message translates to:
  /// **'This TLS connection went through without decryption, so its headers and body are not visible, only metadata. The HttpSapsan certificate is not installed on this phone, so apps do not trust it; the host may also be on the bypass list.'**
  String get notDecryptedTunnelMissing;

  /// A tunnelled TLS connection while the CA is only in the user store.
  ///
  /// In en, this message translates to:
  /// **'This TLS connection went through without decryption, so its headers and body are not visible, only metadata. Usually the app does not trust a user certificate; it may also pin certificates, or the host is on the bypass list.'**
  String get notDecryptedTunnelUserOnly;

  /// A decrypted TLS connection that does not carry HTTP.
  ///
  /// In en, this message translates to:
  /// **'The connection was decrypted, but it does not carry HTTP (for example push notifications or MQTT), so there are no headers to show. If nothing was sent either way, the app closed it right after the handshake: some apps check the server\'s certificate themselves and leave.'**
  String get notDecryptedTlsNotHttp;

  /// A plain TCP connection.
  ///
  /// In en, this message translates to:
  /// **'This is a plain TCP connection, not HTTP: only its size is recorded.'**
  String get notDecryptedTcp;

  /// A refused certificate while the CA was in no store. The {r} placeholder is empty or " (reason)" with a leading space, taken from the core's English error; keep it right after the word it follows.
  ///
  /// In en, this message translates to:
  /// **'The app rejected the HttpSapsan certificate{r}: it is not installed on this phone, so no app trusts it. Install it on the Certificate screen. The host now goes through without decryption, metadata only.'**
  String flowErrorCertMissing(String r);

  /// A refused certificate while the CA was in the system store. The {r} placeholder is empty or " (reason)" with a leading space, taken from the core's English error; keep it right after the word it follows.
  ///
  /// In en, this message translates to:
  /// **'The app rejected the HttpSapsan certificate{r} although it is in the system store: it most likely pins certificates. The host now goes through without decryption, metadata only.'**
  String flowErrorCertPinned(String r);

  /// The same as hostRejectedLogs, on the page of one connection. The {r} placeholder is empty or " (reason)" with a leading space, taken from the core's English error; keep it right after the word it follows.
  ///
  /// In en, this message translates to:
  /// **'The app rejected the HttpSapsan certificate{r}: since Android 17 the system store alone is not enough. Install the certificate again, and HttpSapsan adds what is missing. For now the host goes through without decryption, metadata only.'**
  String flowErrorCertLogs(String r);

  /// A refused certificate while the CA was only in the user store. The {r} placeholder is empty or " (reason)" with a leading space, taken from the core's English error; keep it right after the word it follows.
  ///
  /// In en, this message translates to:
  /// **'The app does not trust the HttpSapsan certificate in the user store{r}. Since Android 7 most apps trust only system certificates unless they allow user ones; some also pin. The host now goes through without decryption, metadata only.'**
  String flowErrorCertUser(String r);

  /// A TLS handshake dropped by the app without refusing the certificate. The {r} placeholder is empty or " (reason)" with a leading space, taken from the core's English error; keep it right after the word it follows.
  ///
  /// In en, this message translates to:
  /// **'The app closed the connection during the TLS handshake{r} without refusing the certificate. Browsers often cancel requests like this; if the app keeps doing it on this host, the host will go through without decryption.'**
  String flowErrorHandshake(String r);

  /// The core's error "Cannot reach the server: <details>"; {rest} is the English details with a leading space.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the server:{rest}'**
  String flowErrorUnreachable(String rest);

  /// The core's error "Upstream: <details>" (the connection to the server failed); {rest} is the English details with a leading space.
  ///
  /// In en, this message translates to:
  /// **'Upstream:{rest}'**
  String flowErrorUpstream(String rest);

  /// Connecting to the server timed out.
  ///
  /// In en, this message translates to:
  /// **'Connect timeout'**
  String get flowErrorTimeout;

  /// No description provided for @storeName.
  ///
  /// In en, this message translates to:
  /// **'System store name: {n}'**
  String storeName(String n);

  /// No description provided for @userStore.
  ///
  /// In en, this message translates to:
  /// **'User store'**
  String get userStore;

  /// No description provided for @systemStore.
  ///
  /// In en, this message translates to:
  /// **'System store'**
  String get systemStore;

  /// Whether the system trusts the CA (a value in the certificate details).
  ///
  /// In en, this message translates to:
  /// **'trusted'**
  String get trustedYes;

  /// The CA is not trusted (a value in the certificate details).
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get trustedNo;

  /// No description provided for @certIntro.
  ///
  /// In en, this message translates to:
  /// **'The certificate was generated on this phone; its key never leaves it. Apps decrypt through HttpSapsan only when they trust this certificate.'**
  String get certIntro;

  /// No description provided for @withRoot.
  ///
  /// In en, this message translates to:
  /// **'With root (Magisk, KernelSU, APatch)'**
  String get withRoot;

  /// No description provided for @askingRoot.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your root manager…'**
  String get askingRoot;

  /// No description provided for @rootGranted.
  ///
  /// In en, this message translates to:
  /// **'Root access granted. The certificate goes to the system store (all apps) and the user store (Chrome).'**
  String get rootGranted;

  /// No description provided for @rootPresent.
  ///
  /// In en, this message translates to:
  /// **'su is on this phone, but HttpSapsan has no root access yet. Press the button and allow HttpSapsan in your root manager.'**
  String get rootPresent;

  /// No description provided for @rootDenied.
  ///
  /// In en, this message translates to:
  /// **'Root access was not given: refused, no answer in time, or su does not work on this device (as on emulators). Allow HttpSapsan in your root manager and try again.'**
  String get rootDenied;

  /// No description provided for @rootMissing.
  ///
  /// In en, this message translates to:
  /// **'Root was not found. KernelSU and APatch hide su from apps they do not allow: first allow HttpSapsan in the root manager. With Magisk, take HttpSapsan off the DenyList. Then press the button.'**
  String get rootMissing;

  /// After asking found no su again: no root manager answered at all.
  ///
  /// In en, this message translates to:
  /// **'No root manager answered: su is not visible to HttpSapsan. In KernelSU or APatch allow HttpSapsan in the root manager, in Magisk take it off the DenyList, then try again.'**
  String get rootStillMissing;

  /// No description provided for @checkRootAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkRootAgain;

  /// A kept grant no longer works.
  ///
  /// In en, this message translates to:
  /// **'Root access no longer works: su is gone or refuses HttpSapsan.'**
  String get rootLost;

  /// No description provided for @askRoot.
  ///
  /// In en, this message translates to:
  /// **'Allow root access'**
  String get askRoot;

  /// No description provided for @askRootAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get askRootAgain;

  /// No description provided for @iHaveRoot.
  ///
  /// In en, this message translates to:
  /// **'I have root'**
  String get iHaveRoot;

  /// No description provided for @rootNotGranted.
  ///
  /// In en, this message translates to:
  /// **'Root access was not granted.'**
  String get rootNotGranted;

  /// No description provided for @rootAccess.
  ///
  /// In en, this message translates to:
  /// **'Root access'**
  String get rootAccess;

  /// No description provided for @rootStateGrantedCa.
  ///
  /// In en, this message translates to:
  /// **'Granted: the certificate can go into the system store'**
  String get rootStateGrantedCa;

  /// No description provided for @rootStatePresentCa.
  ///
  /// In en, this message translates to:
  /// **'Not asked yet: needed to install the certificate into the system store'**
  String get rootStatePresentCa;

  /// Root access state.
  ///
  /// In en, this message translates to:
  /// **'Not given: allow HttpSapsan in your root manager'**
  String get rootStateDenied;

  /// Root access state.
  ///
  /// In en, this message translates to:
  /// **'Not found. KernelSU, APatch: allow HttpSapsan in the root manager first; Magisk: take it off the DenyList'**
  String get rootStateMissing;

  /// No description provided for @systemInstallTitle.
  ///
  /// In en, this message translates to:
  /// **'System store'**
  String get systemInstallTitle;

  /// No description provided for @reinstall.
  ///
  /// In en, this message translates to:
  /// **'Install again'**
  String get reinstall;

  /// No description provided for @saveModuleShort.
  ///
  /// In en, this message translates to:
  /// **'Magisk module'**
  String get saveModuleShort;

  /// No description provided for @installNow.
  ///
  /// In en, this message translates to:
  /// **'Install now'**
  String get installNow;

  /// No description provided for @installNowHint.
  ///
  /// In en, this message translates to:
  /// **'Takes effect at once, including apps that are already running. The system copy lasts until reboot, the user copy stays.'**
  String get installNowHint;

  /// No description provided for @installedUntilReboot.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get installedUntilReboot;

  /// No description provided for @removeCaQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove the certificate?'**
  String get removeCaQuestion;

  /// No description provided for @removeCaText.
  ///
  /// In en, this message translates to:
  /// **'It is removed from the system and user stores. HTTPS of every app stops being decrypted until you install it again.'**
  String get removeCaText;

  /// No description provided for @removeShort.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeShort;

  /// No description provided for @removedCa.
  ///
  /// In en, this message translates to:
  /// **'Certificate removed'**
  String get removedCa;

  /// No description provided for @moduleSaved.
  ///
  /// In en, this message translates to:
  /// **'Module saved to {p}. Install it in the Magisk, KernelSU or APatch app and reboot.'**
  String moduleSaved(String p);

  /// No description provided for @withoutRoot.
  ///
  /// In en, this message translates to:
  /// **'Without root'**
  String get withoutRoot;

  /// No description provided for @withoutRootText.
  ///
  /// In en, this message translates to:
  /// **'Android 7 and later only lets apps trust user certificates when they opt in (debuggable builds, apps that allow it, Chrome). Other apps show metadata only: hosts, sizes and timing, without the content.'**
  String get withoutRootText;

  /// No description provided for @userInstallSteps.
  ///
  /// In en, this message translates to:
  /// **'In Settings: Security (and privacy) › More security settings › Encryption & credentials › Install a certificate › CA certificate › Install anyway, then pick the file from Download/HttpSapsan. Search Settings for \"CA certificate\" if the path differs.'**
  String get userInstallSteps;

  /// No description provided for @stillRefuse.
  ///
  /// In en, this message translates to:
  /// **'Apps that still refuse'**
  String get stillRefuse;

  /// No description provided for @stillRefuseText.
  ///
  /// In en, this message translates to:
  /// **'Apps that pin certificates reject even a system CA. HttpSapsan notices this, tunnels the host without decryption so the app keeps working, and lists it in Settings › Hosts without decryption.'**
  String get stillRefuseText;

  /// No description provided for @newCert.
  ///
  /// In en, this message translates to:
  /// **'Make a new certificate'**
  String get newCert;

  /// No description provided for @newCertQuestion.
  ///
  /// In en, this message translates to:
  /// **'Make a new certificate?'**
  String get newCertQuestion;

  /// No description provided for @newCertText.
  ///
  /// In en, this message translates to:
  /// **'The current one stops working. Remove it in the Android settings yourself, then install the new one.'**
  String get newCertText;

  /// No description provided for @newCertRootText.
  ///
  /// In en, this message translates to:
  /// **'The current one stops working and is taken out of the certificate stores. Then install the new one.'**
  String get newCertRootText;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @leaveEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard the changes?'**
  String get leaveEditTitle;

  /// No description provided for @leaveEditText.
  ///
  /// In en, this message translates to:
  /// **'What you changed here is not saved.'**
  String get leaveEditText;

  /// No description provided for @leaveEditStay.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get leaveEditStay;

  /// No description provided for @leaveEditLeave.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get leaveEditLeave;

  /// No description provided for @makeNew.
  ///
  /// In en, this message translates to:
  /// **'Make new'**
  String get makeNew;

  /// No description provided for @newCertDone.
  ///
  /// In en, this message translates to:
  /// **'New certificate created'**
  String get newCertDone;

  /// No description provided for @searchApps.
  ///
  /// In en, this message translates to:
  /// **'Search apps'**
  String get searchApps;

  /// No description provided for @debuggable.
  ///
  /// In en, this message translates to:
  /// **'debuggable'**
  String get debuggable;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'As on the phone'**
  String get languageSystem;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeWarm.
  ///
  /// In en, this message translates to:
  /// **'Dark, warm'**
  String get themeWarm;

  /// No description provided for @themeDracula.
  ///
  /// In en, this message translates to:
  /// **'Dracula'**
  String get themeDracula;

  /// No description provided for @blur.
  ///
  /// In en, this message translates to:
  /// **'Blur'**
  String get blur;

  /// No description provided for @blurText.
  ///
  /// In en, this message translates to:
  /// **'What scrolls under the bars goes out of focus. Turn it off if scrolling stutters'**
  String get blurText;

  /// No description provided for @floating.
  ///
  /// In en, this message translates to:
  /// **'Floating window'**
  String get floating;

  /// No description provided for @holdNotify.
  ///
  /// In en, this message translates to:
  /// **'Decide in notifications'**
  String get holdNotify;

  /// No description provided for @holdNotifyText.
  ///
  /// In en, this message translates to:
  /// **'A held request pops up over any app with Let through, Drop and Edit, instead of in the floating window.'**
  String get holdNotifyText;

  /// No description provided for @holdNotifyBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications cannot pop up now: they are off for HttpSapsan, or Do Not Disturb is on.'**
  String get holdNotifyBlocked;

  /// No description provided for @holdNotifyBlockedFloating.
  ///
  /// In en, this message translates to:
  /// **'Until then the floating window is used.'**
  String get holdNotifyBlockedFloating;

  /// No description provided for @floatingText.
  ///
  /// In en, this message translates to:
  /// **'When you leave during capture, HttpSapsan stays in a small window with the live list of requests.'**
  String get floatingText;

  /// No description provided for @shrink.
  ///
  /// In en, this message translates to:
  /// **'Shrink to a floating window'**
  String get shrink;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @decryptHttps.
  ///
  /// In en, this message translates to:
  /// **'Decrypt HTTPS'**
  String get decryptHttps;

  /// No description provided for @decryptHttpsText.
  ///
  /// In en, this message translates to:
  /// **'Off: every TLS connection is only listed, not opened'**
  String get decryptHttpsText;

  /// No description provided for @autoBypass.
  ///
  /// In en, this message translates to:
  /// **'Bypass hosts that reject the certificate'**
  String get autoBypass;

  /// No description provided for @autoBypassText.
  ///
  /// In en, this message translates to:
  /// **'The app keeps working; the host shows metadata only'**
  String get autoBypassText;

  /// No description provided for @blockQuic.
  ///
  /// In en, this message translates to:
  /// **'Block QUIC (HTTP/3)'**
  String get blockQuic;

  /// No description provided for @blockQuicText.
  ///
  /// In en, this message translates to:
  /// **'Apps fall back to HTTP/2 over TCP, which can be decrypted'**
  String get blockQuicText;

  /// No description provided for @privateDnsNote.
  ///
  /// In en, this message translates to:
  /// **'Private DNS is on: some hosts may stay encrypted'**
  String get privateDnsNote;

  /// No description provided for @timeSend.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get timeSend;

  /// No description provided for @timeWait.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the server'**
  String get timeWait;

  /// No description provided for @timeReceive.
  ///
  /// In en, this message translates to:
  /// **'Receiving'**
  String get timeReceive;

  /// No description provided for @connReused.
  ///
  /// In en, this message translates to:
  /// **'The connection was already open'**
  String get connReused;

  /// No description provided for @keepHistory.
  ///
  /// In en, this message translates to:
  /// **'Keep requests'**
  String get keepHistory;

  /// No description provided for @keepHistoryText.
  ///
  /// In en, this message translates to:
  /// **'For up to 7 days, only on this phone'**
  String get keepHistoryText;

  /// No description provided for @insecure.
  ///
  /// In en, this message translates to:
  /// **'Accept any server certificate'**
  String get insecure;

  /// No description provided for @insecureText.
  ///
  /// In en, this message translates to:
  /// **'For servers with a self-signed certificate. Hides a real MITM.'**
  String get insecureText;

  /// No description provided for @bodyLimit.
  ///
  /// In en, this message translates to:
  /// **'Body kept per request: {mb} MB'**
  String bodyLimit(int mb);

  /// No description provided for @undecryptedHosts.
  ///
  /// In en, this message translates to:
  /// **'Hosts without decryption'**
  String get undecryptedHosts;

  /// No description provided for @undecryptedHostsCounts.
  ///
  /// In en, this message translates to:
  /// **'Listed: {n} · Automatic: {auto}'**
  String undecryptedHostsCounts(int n, int auto);

  /// No description provided for @advancedSettings.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advancedSettings;

  /// No description provided for @insecureOn.
  ///
  /// In en, this message translates to:
  /// **'Any server certificate is accepted'**
  String get insecureOn;

  /// No description provided for @neverDecrypt.
  ///
  /// In en, this message translates to:
  /// **'Never decrypt these hosts'**
  String get neverDecrypt;

  /// No description provided for @bypassHelper.
  ///
  /// In en, this message translates to:
  /// **'One per line, * matches anything'**
  String get bypassHelper;

  /// No description provided for @autoBypassed.
  ///
  /// In en, this message translates to:
  /// **'Auto-bypassed hosts ({n})'**
  String autoBypassed(int n);

  /// No description provided for @autoBypassedText.
  ///
  /// In en, this message translates to:
  /// **'Apps rejected the certificate for these. The list stays until the certificate is installed or changed; reset to try again now.'**
  String get autoBypassedText;

  /// No description provided for @resetAll.
  ///
  /// In en, this message translates to:
  /// **'Reset all'**
  String get resetAll;

  /// Closes the app picker after picking apps.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// Bytes, after a size under 1 KB: "512 B".
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get unitB;

  /// Kilobytes (1024 bytes): "1.5 KB".
  ///
  /// In en, this message translates to:
  /// **'KB'**
  String get unitKB;

  /// Megabytes (1024 KB): "2.0 MB".
  ///
  /// In en, this message translates to:
  /// **'MB'**
  String get unitMB;

  /// Milliseconds, after a duration under a second: "250 ms".
  ///
  /// In en, this message translates to:
  /// **'ms'**
  String get unitMs;

  /// Seconds: "1.5 s".
  ///
  /// In en, this message translates to:
  /// **'s'**
  String get unitS;

  /// No description provided for @saveAsFile.
  ///
  /// In en, this message translates to:
  /// **'Save as file'**
  String get saveAsFile;

  /// A view of a multipart body: the list of its parts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get bodyParts;

  /// The composer's card for a body that is not text. {size} is a formatted size ("1.5 KB").
  ///
  /// In en, this message translates to:
  /// **'Binary body, {size}'**
  String binaryBody(String size);

  /// No description provided for @binaryBodySent.
  ///
  /// In en, this message translates to:
  /// **'Sent as is, byte for byte. Clear it to type a text body instead.'**
  String get binaryBodySent;

  /// After saving a body cut at the capture limit. {p} is the path; {size} is bytes(n), e.g. "1,234 bytes".
  ///
  /// In en, this message translates to:
  /// **'Saved to {p}. The body was cut at the size limit: only the first {size} are saved.'**
  String savedTruncated(String p, String size);

  /// Button that saves one part of a multipart body as a file.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get savePart;

  /// Composer body mode: the body as typed, or a chosen file, sent as it is.
  ///
  /// In en, this message translates to:
  /// **'Raw'**
  String get bodyModeRaw;

  /// Composer body mode: a multipart/form-data form built from fields.
  ///
  /// In en, this message translates to:
  /// **'Form (multipart)'**
  String get bodyModeMultipart;

  /// No description provided for @pickFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get pickFile;

  /// No description provided for @replaceFile.
  ///
  /// In en, this message translates to:
  /// **'Replace file'**
  String get replaceFile;

  /// No description provided for @removeFile.
  ///
  /// In en, this message translates to:
  /// **'Remove file'**
  String get removeFile;

  /// A chosen file is over the size limit. {size} is a formatted size ("50 MB").
  ///
  /// In en, this message translates to:
  /// **'The file is larger than {size}: it cannot be used as a body.'**
  String fileTooLarge(String size);

  /// The system file picker or reading the chosen file failed (not because of its size).
  ///
  /// In en, this message translates to:
  /// **'The file could not be read.'**
  String get fileReadFailed;

  /// No description provided for @formTextField.
  ///
  /// In en, this message translates to:
  /// **'Text field'**
  String get formTextField;

  /// No description provided for @formFileField.
  ///
  /// In en, this message translates to:
  /// **'File field'**
  String get formFileField;

  /// No description provided for @formNoFile.
  ///
  /// In en, this message translates to:
  /// **'No file chosen'**
  String get formNoFile;

  /// No description provided for @formUnnamedFile.
  ///
  /// In en, this message translates to:
  /// **'Unnamed file'**
  String get formUnnamedFile;

  /// No description provided for @formEmpty.
  ///
  /// In en, this message translates to:
  /// **'No fields yet. Add a text field or a file field.'**
  String get formEmpty;

  /// No description provided for @formRemoveField.
  ///
  /// In en, this message translates to:
  /// **'Remove field'**
  String get formRemoveField;

  /// No description provided for @interceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Intercept'**
  String get interceptTitle;

  /// No description provided for @interceptRulesMenu.
  ///
  /// In en, this message translates to:
  /// **'Intercept rules'**
  String get interceptRulesMenu;

  /// No description provided for @interceptToggle.
  ///
  /// In en, this message translates to:
  /// **'Intercept'**
  String get interceptToggle;

  /// No description provided for @interceptOffText.
  ///
  /// In en, this message translates to:
  /// **'Hold requests that match the rules until you decide here or in the desktop web page'**
  String get interceptOffText;

  /// Subtitle of the intercept switch while it is on: how many rules hold requests.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{On, but no rule holds anything} one{On: {n} rule holds requests} other{On: {n} rules hold requests}}'**
  String interceptOnText(int n);

  /// Subtitle of the intercept switch turned on before capture starts.
  ///
  /// In en, this message translates to:
  /// **'Holds from the first request after Start. Stop turns it off.'**
  String get interceptArmedText;

  /// No description provided for @interceptShieldTooltip.
  ///
  /// In en, this message translates to:
  /// **'Intercept is on'**
  String get interceptShieldTooltip;

  /// Banner while intercept is on and both the floating window and the desktop mode are off: nobody decides once the app is left.
  ///
  /// In en, this message translates to:
  /// **'Intercept is on, but the floating window and desktop mode are off. Once you leave HttpSapsan nobody can decide, so requests go through without being held.'**
  String get interceptNoDecider;

  /// No description provided for @interceptOpenDesktop.
  ///
  /// In en, this message translates to:
  /// **'Desktop mode'**
  String get interceptOpenDesktop;

  /// No description provided for @interceptHeldNow.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} request held} other{{n} requests held}}'**
  String interceptHeldNow(int n);

  /// No description provided for @interceptHeldHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a request to decide on it, or let them all through unchanged.'**
  String get interceptHeldHint;

  /// No description provided for @interceptReleaseAll.
  ///
  /// In en, this message translates to:
  /// **'Let all through'**
  String get interceptReleaseAll;

  /// No description provided for @interceptReleased.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Nothing was held} one{{n} request let through} other{{n} requests let through}}'**
  String interceptReleased(int n);

  /// No description provided for @interceptStageNote.
  ///
  /// In en, this message translates to:
  /// **'Held requests appear at the top of Traffic. Let them through, edit or drop them here, in the floating window or in the web page on your computer (desktop mode). Requests are held only while one of these is open.'**
  String get interceptStageNote;

  /// No description provided for @interceptQuicNote.
  ///
  /// In en, this message translates to:
  /// **'While intercept is on, QUIC (HTTP/3) is blocked, so apps switch to HTTP/2 or HTTP/1.1, which can be held.'**
  String get interceptQuicNote;

  /// No description provided for @interceptRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get interceptRules;

  /// No description provided for @interceptNoRules.
  ///
  /// In en, this message translates to:
  /// **'No rules yet. Without a rule that intercepts, nothing is held.'**
  String get interceptNoRules;

  /// No description provided for @interceptAddRule.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get interceptAddRule;

  /// No description provided for @interceptTimer.
  ///
  /// In en, this message translates to:
  /// **'Time to decide'**
  String get interceptTimer;

  /// A number of seconds, short.
  ///
  /// In en, this message translates to:
  /// **'{n} s'**
  String interceptSeconds(int n);

  /// No description provided for @interceptTimerText.
  ///
  /// In en, this message translates to:
  /// **'Apps usually wait 10 to 30 seconds for a response.'**
  String get interceptTimerText;

  /// No description provided for @interceptAutoAction.
  ///
  /// In en, this message translates to:
  /// **'When the time runs out'**
  String get interceptAutoAction;

  /// No description provided for @interceptAutoForward.
  ///
  /// In en, this message translates to:
  /// **'Let it through unchanged'**
  String get interceptAutoForward;

  /// No description provided for @interceptAutoSynthetic.
  ///
  /// In en, this message translates to:
  /// **'Drop with 502 Bad Gateway'**
  String get interceptAutoSynthetic;

  /// No description provided for @interceptAutoSyntheticText.
  ///
  /// In en, this message translates to:
  /// **'The app gets an error from HttpSapsan, the server gets nothing'**
  String get interceptAutoSyntheticText;

  /// No description provided for @interceptAutoAbort.
  ///
  /// In en, this message translates to:
  /// **'Close the connection'**
  String get interceptAutoAbort;

  /// No description provided for @interceptAutoAbortText.
  ///
  /// In en, this message translates to:
  /// **'The app sees a broken connection and may send the request again'**
  String get interceptAutoAbortText;

  /// No description provided for @interceptLimits.
  ///
  /// In en, this message translates to:
  /// **'At most {held} requests are held at once, {perAppHost} per app and host, with bodies up to {mb} MB. The rest goes through without waiting.'**
  String interceptLimits(int held, int perAppHost, int mb);

  /// No description provided for @interceptNewRule.
  ///
  /// In en, this message translates to:
  /// **'New rule'**
  String get interceptNewRule;

  /// No description provided for @interceptEditRule.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get interceptEditRule;

  /// No description provided for @interceptActionHold.
  ///
  /// In en, this message translates to:
  /// **'Intercept'**
  String get interceptActionHold;

  /// No description provided for @interceptActionSkip.
  ///
  /// In en, this message translates to:
  /// **'Don\'t intercept'**
  String get interceptActionSkip;

  /// No description provided for @interceptActionHoldText.
  ///
  /// In en, this message translates to:
  /// **'Matching requests wait for your decision.'**
  String get interceptActionHoldText;

  /// No description provided for @interceptActionSkipText.
  ///
  /// In en, this message translates to:
  /// **'Matching requests are never held, whatever other rules say.'**
  String get interceptActionSkipText;

  /// No description provided for @interceptApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get interceptApp;

  /// No description provided for @interceptAnyApp.
  ///
  /// In en, this message translates to:
  /// **'Any app'**
  String get interceptAnyApp;

  /// No description provided for @interceptAppPackageHint.
  ///
  /// In en, this message translates to:
  /// **'Package, e.g. com.example.app'**
  String get interceptAppPackageHint;

  /// No description provided for @interceptAddPackage.
  ///
  /// In en, this message translates to:
  /// **'Add package'**
  String get interceptAddPackage;

  /// No description provided for @interceptHost.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get interceptHost;

  /// No description provided for @interceptHostHint.
  ///
  /// In en, this message translates to:
  /// **'api.example.com, *.example.com'**
  String get interceptHostHint;

  /// No description provided for @interceptHostHelp.
  ///
  /// In en, this message translates to:
  /// **'Several separated by commas. Empty: any host. *.example.com covers subdomains, but not example.com itself.'**
  String get interceptHostHelp;

  /// No description provided for @interceptHostInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a host: {hosts}. Enter a name like api.example.com, without https:// or a path; a port after a colon.'**
  String interceptHostInvalid(String hosts);

  /// No description provided for @hostInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a host: {hosts}. Enter a name like api.example.com, without https:// or a path.'**
  String hostInvalid(String hosts);

  /// No description provided for @interceptAnyHost.
  ///
  /// In en, this message translates to:
  /// **'any host'**
  String get interceptAnyHost;

  /// No description provided for @interceptPath.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get interceptPath;

  /// No description provided for @interceptPathPrefix.
  ///
  /// In en, this message translates to:
  /// **'Starts with'**
  String get interceptPathPrefix;

  /// No description provided for @interceptPathGlob.
  ///
  /// In en, this message translates to:
  /// **'Mask with *'**
  String get interceptPathGlob;

  /// No description provided for @interceptPathHelp.
  ///
  /// In en, this message translates to:
  /// **'Empty: any path. The start is compared together with the query string.'**
  String get interceptPathHelp;

  /// No description provided for @interceptPathPrefixStar.
  ///
  /// In en, this message translates to:
  /// **'\"Starts with\" compares the text as it is, * included. For a mask choose \"Mask with *\".'**
  String get interceptPathPrefixStar;

  /// No description provided for @interceptMethods.
  ///
  /// In en, this message translates to:
  /// **'Methods'**
  String get interceptMethods;

  /// No description provided for @interceptAnyMethod.
  ///
  /// In en, this message translates to:
  /// **'None picked: any method.'**
  String get interceptAnyMethod;

  /// No description provided for @interceptHttpsOnly.
  ///
  /// In en, this message translates to:
  /// **'HTTPS only'**
  String get interceptHttpsOnly;

  /// No description provided for @interceptHttpsOnlyText.
  ///
  /// In en, this message translates to:
  /// **'Plain HTTP requests are not held by this rule'**
  String get interceptHttpsOnlyText;

  /// No description provided for @interceptSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get interceptSave;

  /// No description provided for @interceptDeleteRule.
  ///
  /// In en, this message translates to:
  /// **'Delete rule'**
  String get interceptDeleteRule;

  /// No description provided for @interceptRuleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Rule deleted'**
  String get interceptRuleDeleted;

  /// The title of the held requests on top of Traffic.
  ///
  /// In en, this message translates to:
  /// **'Held ({n})'**
  String heldSection(int n);

  /// A short mark on a request held now.
  ///
  /// In en, this message translates to:
  /// **'Held'**
  String get heldBadge;

  /// No description provided for @heldForward.
  ///
  /// In en, this message translates to:
  /// **'Let through'**
  String get heldForward;

  /// No description provided for @heldDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get heldDrop;

  /// No description provided for @heldDropHint.
  ///
  /// In en, this message translates to:
  /// **'Drop: the app gets 502 Bad Gateway, the server gets nothing'**
  String get heldDropHint;

  /// Short button: opens the held request in the editor.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get heldEdit;

  /// No description provided for @heldEditForward.
  ///
  /// In en, this message translates to:
  /// **'Edit and let through'**
  String get heldEditForward;

  /// No description provided for @heldForwardUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Let through unchanged'**
  String get heldForwardUnchanged;

  /// Adds seconds to the time to decide.
  ///
  /// In en, this message translates to:
  /// **'+{n} s'**
  String heldExtend(int n);

  /// No description provided for @heldExtendHint.
  ///
  /// In en, this message translates to:
  /// **'The app may stop waiting sooner: OkHttp usually waits 10 s'**
  String get heldExtendHint;

  /// No description provided for @heldSkipHost.
  ///
  /// In en, this message translates to:
  /// **'Don\'t hold this host'**
  String get heldSkipHost;

  /// No description provided for @heldSkipPath.
  ///
  /// In en, this message translates to:
  /// **'Don\'t hold this path'**
  String get heldSkipPath;

  /// No description provided for @heldCopyToComposer.
  ///
  /// In en, this message translates to:
  /// **'Open a copy in the editor'**
  String get heldCopyToComposer;

  /// No description provided for @heldMore.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get heldMore;

  /// No description provided for @heldAutoForwardIn.
  ///
  /// In en, this message translates to:
  /// **'Goes through by itself in {n} s'**
  String heldAutoForwardIn(int n);

  /// No description provided for @heldAutoDropIn.
  ///
  /// In en, this message translates to:
  /// **'Dropped by itself in {n} s'**
  String heldAutoDropIn(int n);

  /// No description provided for @heldAutoAbortIn.
  ///
  /// In en, this message translates to:
  /// **'The connection closes in {n} s'**
  String heldAutoAbortIn(int n);

  /// No description provided for @heldSendAnyway.
  ///
  /// In en, this message translates to:
  /// **'Send anyway'**
  String get heldSendAnyway;

  /// No description provided for @heldSendCopy.
  ///
  /// In en, this message translates to:
  /// **'Send a copy'**
  String get heldSendCopy;

  /// No description provided for @heldGoneText.
  ///
  /// In en, this message translates to:
  /// **'The app stopped waiting, so the request did not reach the server. HttpSapsan can send it itself; the answer appears in the list.'**
  String get heldGoneText;

  /// No description provided for @heldTruncatedTitle.
  ///
  /// In en, this message translates to:
  /// **'The body was cut'**
  String get heldTruncatedTitle;

  /// Before "Send anyway" when the recorded request body was cut at the capture limit and the held copy is gone.
  ///
  /// In en, this message translates to:
  /// **'Only the start of the body was kept (the body size limit in Settings), and the full request left with the app. The server will get the cut body.'**
  String get heldTruncatedText;

  /// No description provided for @heldSendTruncated.
  ///
  /// In en, this message translates to:
  /// **'Send it cut'**
  String get heldSendTruncated;

  /// No description provided for @heldOutcomeForwarded.
  ///
  /// In en, this message translates to:
  /// **'Let through unchanged'**
  String get heldOutcomeForwarded;

  /// No description provided for @heldOutcomeModified.
  ///
  /// In en, this message translates to:
  /// **'Edited and let through'**
  String get heldOutcomeModified;

  /// No description provided for @heldOutcomeSynthetic.
  ///
  /// In en, this message translates to:
  /// **'Dropped: the app got {status}'**
  String heldOutcomeSynthetic(int status);

  /// No description provided for @heldOutcomeAborted.
  ///
  /// In en, this message translates to:
  /// **'Connection closed'**
  String get heldOutcomeAborted;

  /// No description provided for @heldOutcomeAutoForwarded.
  ///
  /// In en, this message translates to:
  /// **'Time ran out: let through unchanged'**
  String get heldOutcomeAutoForwarded;

  /// No description provided for @heldOutcomeAutoSynthetic.
  ///
  /// In en, this message translates to:
  /// **'Time ran out: dropped, the app got {status}'**
  String heldOutcomeAutoSynthetic(int status);

  /// No description provided for @heldOutcomeAutoAborted.
  ///
  /// In en, this message translates to:
  /// **'Time ran out: connection closed'**
  String get heldOutcomeAutoAborted;

  /// No description provided for @heldOutcomeGone.
  ///
  /// In en, this message translates to:
  /// **'The app no longer waits'**
  String get heldOutcomeGone;

  /// No description provided for @heldOutcomeReleased.
  ///
  /// In en, this message translates to:
  /// **'Let through without a decision'**
  String get heldOutcomeReleased;

  /// No description provided for @heldDecidedWeb.
  ///
  /// In en, this message translates to:
  /// **'Decided in the web page'**
  String get heldDecidedWeb;

  /// No description provided for @heldDecidedPhone.
  ///
  /// In en, this message translates to:
  /// **'Decided on the phone'**
  String get heldDecidedPhone;

  /// The core says why an edit was refused (in English).
  ///
  /// In en, this message translates to:
  /// **'Not accepted: {error}'**
  String heldInvalid(String error);

  /// No description provided for @heldErrUrlSpaces.
  ///
  /// In en, this message translates to:
  /// **'the URL has spaces or control characters'**
  String get heldErrUrlSpaces;

  /// No description provided for @heldErrOnlyPath.
  ///
  /// In en, this message translates to:
  /// **'only the path and the query can change: the scheme, the host and the port stay'**
  String get heldErrOnlyPath;

  /// No description provided for @heldErrHeaderValue.
  ///
  /// In en, this message translates to:
  /// **'the value of the header {name} has a line break or a character that is not allowed'**
  String heldErrHeaderValue(String name);

  /// No description provided for @heldNotHeld.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer held'**
  String get heldNotHeld;

  /// The text of a body cannot be formatted.
  ///
  /// In en, this message translates to:
  /// **'This is not JSON: check line {line}.'**
  String notJson(int line);

  /// No description provided for @rowNoName.
  ///
  /// In en, this message translates to:
  /// **'Without a name it is neither sent nor saved.'**
  String get rowNoName;

  /// No description provided for @urlWrong.
  ///
  /// In en, this message translates to:
  /// **'The address of the request is wrong. Check it.'**
  String get urlWrong;

  /// {error}: the core's words, in English.
  ///
  /// In en, this message translates to:
  /// **'The request was not sent: {error}'**
  String requestNotSent(String error);

  /// No description provided for @bodyNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved.'**
  String get bodyNotSaved;

  /// {error}: the core's words, in English.
  ///
  /// In en, this message translates to:
  /// **'The requests were not let through: {error}'**
  String interceptReleaseFailed(String error);

  /// No description provided for @heldEditsKept.
  ///
  /// In en, this message translates to:
  /// **'Your changes did not go with it. They are still here: you can send them as a copy.'**
  String get heldEditsKept;

  /// No description provided for @collVarNameFixed.
  ///
  /// In en, this message translates to:
  /// **'Requests use this name. It can be changed in the variables of the collection.'**
  String get collVarNameFixed;

  /// A host or a path.
  ///
  /// In en, this message translates to:
  /// **'Rule added: {what} is no longer held'**
  String heldRuleAdded(String what);

  /// Translation of a core error shown on a request (intercept).
  ///
  /// In en, this message translates to:
  /// **'The app stopped waiting while the request was held; it was not sent'**
  String get icClientGone;

  /// Translation of a core error shown on a request (intercept).
  ///
  /// In en, this message translates to:
  /// **'Aborted by HttpSapsan: the same request was aborted moments ago'**
  String get icRepeatAborted;

  /// Translation of a core error shown on a request (intercept).
  ///
  /// In en, this message translates to:
  /// **'Capture stopped before the request could be held; it was not sent'**
  String get icStoppedBefore;

  /// Translation of a core error shown on a request (intercept).
  ///
  /// In en, this message translates to:
  /// **'Aborted by HttpSapsan intercept: the request was not sent'**
  String get icAborted;

  /// Translation of a core error shown on a request (intercept).
  ///
  /// In en, this message translates to:
  /// **'Capture stopped while the request was held; it was not sent'**
  String get icStoppedHeld;

  /// No description provided for @mocksMenu.
  ///
  /// In en, this message translates to:
  /// **'Mocks and rewrites'**
  String get mocksMenu;

  /// No description provided for @mocksTitle.
  ///
  /// In en, this message translates to:
  /// **'Mocks and rewrites'**
  String get mocksTitle;

  /// No description provided for @mocksToggle.
  ///
  /// In en, this message translates to:
  /// **'Mocks on'**
  String get mocksToggle;

  /// No description provided for @mocksOnText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} rule is on} other{{n} rules are on}}'**
  String mocksOnText(int n);

  /// No description provided for @mocksOnNoRules.
  ///
  /// In en, this message translates to:
  /// **'On, but no rule is on'**
  String get mocksOnNoRules;

  /// No description provided for @mocksOffText.
  ///
  /// In en, this message translates to:
  /// **'Off: no rule changes anything'**
  String get mocksOffText;

  /// No description provided for @mocksActiveTooltip.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Mocks are on: {n} rule} other{Mocks are on: {n} rules}}'**
  String mocksActiveTooltip(int n);

  /// No description provided for @mocksLinkText.
  ///
  /// In en, this message translates to:
  /// **'Answer instead of the server, or change requests and responses by themselves, without holding them'**
  String get mocksLinkText;

  /// No description provided for @mocksStayOnNote.
  ///
  /// In en, this message translates to:
  /// **'Rules work by themselves and, unlike intercept, stay on across captures. Turn them off here when you are done.'**
  String get mocksStayOnNote;

  /// No description provided for @mocksOrderNote.
  ///
  /// In en, this message translates to:
  /// **'Rules apply in list order: of each kind, the first enabled rule that matches. Drag to reorder.'**
  String get mocksOrderNote;

  /// No description provided for @mocksBypassNote.
  ///
  /// In en, this message translates to:
  /// **'Rules do not touch HttpSapsan\'s own traffic or hosts that pass through undecrypted (bypass).'**
  String get mocksBypassNote;

  /// No description provided for @mocksRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get mocksRules;

  /// No description provided for @mocksNoRules.
  ///
  /// In en, this message translates to:
  /// **'No rules yet.'**
  String get mocksNoRules;

  /// No description provided for @mockAddRule.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get mockAddRule;

  /// No description provided for @mockExport.
  ///
  /// In en, this message translates to:
  /// **'Export rules'**
  String get mockExport;

  /// No description provided for @mockImport.
  ///
  /// In en, this message translates to:
  /// **'Import rules'**
  String get mockImport;

  /// No description provided for @mockResetHits.
  ///
  /// In en, this message translates to:
  /// **'Reset counters'**
  String get mockResetHits;

  /// No description provided for @mockImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import rules'**
  String get mockImportTitle;

  /// No description provided for @mockImportText.
  ///
  /// In en, this message translates to:
  /// **'Add the rules from {name} after the present ones, or put them in place of all rules?'**
  String mockImportText(String name);

  /// No description provided for @mockImportAppend.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get mockImportAppend;

  /// No description provided for @mockImportReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace all'**
  String get mockImportReplace;

  /// No description provided for @mockImported.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No rules imported} one{{n} rule imported} other{{n} rules imported}}'**
  String mockImported(int n);

  /// No description provided for @mockImportMissing.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} rule answers with a file that is not on this phone. It is off: open it and choose the file again.} other{{n} rules answer with files that are not on this phone. They are off: open each one and choose its file again.}}'**
  String mockImportMissing(int n);

  /// No description provided for @mockImportNotJson.
  ///
  /// In en, this message translates to:
  /// **'Not a rules file (JSON expected).'**
  String get mockImportNotJson;

  /// No description provided for @mockGotIt.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get mockGotIt;

  /// No description provided for @mockActionMock.
  ///
  /// In en, this message translates to:
  /// **'Mock response'**
  String get mockActionMock;

  /// No description provided for @mockActionMockText.
  ///
  /// In en, this message translates to:
  /// **'HttpSapsan answers by itself; the server is not called.'**
  String get mockActionMockText;

  /// No description provided for @mockActionRewriteResponse.
  ///
  /// In en, this message translates to:
  /// **'Rewrite response'**
  String get mockActionRewriteResponse;

  /// No description provided for @mockActionRewriteResponseText.
  ///
  /// In en, this message translates to:
  /// **'The request goes to the server; its status, headers or body change on the way back.'**
  String get mockActionRewriteResponseText;

  /// No description provided for @mockActionRewriteRequest.
  ///
  /// In en, this message translates to:
  /// **'Rewrite request'**
  String get mockActionRewriteRequest;

  /// No description provided for @mockActionRewriteRequestText.
  ///
  /// In en, this message translates to:
  /// **'Method, path, query, headers or body change before the request is sent.'**
  String get mockActionRewriteRequestText;

  /// No description provided for @mockNewRule.
  ///
  /// In en, this message translates to:
  /// **'New rule'**
  String get mockNewRule;

  /// No description provided for @mockEditRule.
  ///
  /// In en, this message translates to:
  /// **'Edit rule'**
  String get mockEditRule;

  /// No description provided for @mockDeleteRule.
  ///
  /// In en, this message translates to:
  /// **'Delete rule'**
  String get mockDeleteRule;

  /// No description provided for @mockRuleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Rule deleted'**
  String get mockRuleDeleted;

  /// No description provided for @mockDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the rule?'**
  String get mockDeleteTitle;

  /// No description provided for @mockDeleteFileText.
  ///
  /// In en, this message translates to:
  /// **'Its body file {name} is deleted with it. This cannot be undone.'**
  String mockDeleteFileText(String name);

  /// No description provided for @mockRuleGone.
  ///
  /// In en, this message translates to:
  /// **'Rule #{id} is no longer there'**
  String mockRuleGone(int id);

  /// No description provided for @mockName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get mockName;

  /// No description provided for @mockNameHint.
  ///
  /// In en, this message translates to:
  /// **'Optional, for the list'**
  String get mockNameHint;

  /// No description provided for @mockMatchHeading.
  ///
  /// In en, this message translates to:
  /// **'Which requests'**
  String get mockMatchHeading;

  /// No description provided for @mockQueryMatch.
  ///
  /// In en, this message translates to:
  /// **'Query parameter'**
  String get mockQueryMatch;

  /// No description provided for @mockQueryMatchHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional. Empty value: any value. * matches any text.'**
  String get mockQueryMatchHelp;

  /// No description provided for @mockQueryNameNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter the parameter\'s name.'**
  String get mockQueryNameNeeded;

  /// No description provided for @mockMatchesAll.
  ///
  /// In en, this message translates to:
  /// **'No app, host or path set: the rule applies to every decrypted request.'**
  String get mockMatchesAll;

  /// No description provided for @mockResponseHeading.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get mockResponseHeading;

  /// No description provided for @mockRequestHeading.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get mockRequestHeading;

  /// No description provided for @mockStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get mockStatus;

  /// No description provided for @mockStatusKeep.
  ///
  /// In en, this message translates to:
  /// **'As from the server'**
  String get mockStatusKeep;

  /// No description provided for @mockStatusHelpMock.
  ///
  /// In en, this message translates to:
  /// **'200 to 599. Empty: 200.'**
  String get mockStatusHelpMock;

  /// No description provided for @mockStatusHelpRewrite.
  ///
  /// In en, this message translates to:
  /// **'200 to 599. Empty: the server\'s status stays.'**
  String get mockStatusHelpRewrite;

  /// No description provided for @mockStatusRange.
  ///
  /// In en, this message translates to:
  /// **'A status from 200 to 599.'**
  String get mockStatusRange;

  /// No description provided for @mockMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get mockMethod;

  /// No description provided for @mockKeep.
  ///
  /// In en, this message translates to:
  /// **'Unchanged'**
  String get mockKeep;

  /// No description provided for @mockMethodInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a valid method.'**
  String get mockMethodInvalid;

  /// No description provided for @mockNewPath.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get mockNewPath;

  /// No description provided for @mockNewPathHelp.
  ///
  /// In en, this message translates to:
  /// **'A new path from /, without the query. Empty: unchanged.'**
  String get mockNewPathHelp;

  /// No description provided for @mockNewPathInvalid.
  ///
  /// In en, this message translates to:
  /// **'Start with /, without ?, #, spaces, quotes, braces, < > [ ] | \\ ^ ` or non-Latin characters (percent-encode them).'**
  String get mockNewPathInvalid;

  /// No description provided for @mockQueryOps.
  ///
  /// In en, this message translates to:
  /// **'Query parameters'**
  String get mockQueryOps;

  /// No description provided for @mockHeaders.
  ///
  /// In en, this message translates to:
  /// **'Headers'**
  String get mockHeaders;

  /// No description provided for @mockHeaderOps.
  ///
  /// In en, this message translates to:
  /// **'Header changes'**
  String get mockHeaderOps;

  /// No description provided for @mockHeadersHelp.
  ///
  /// In en, this message translates to:
  /// **'Content-Length is set from the body. Without Content-Type it is detected from the text or the file.'**
  String get mockHeadersHelp;

  /// No description provided for @mockHttpsOnlyText.
  ///
  /// In en, this message translates to:
  /// **'Plain HTTP requests do not match this rule'**
  String get mockHttpsOnlyText;

  /// No description provided for @mockResponseBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Response body'**
  String get mockResponseBodyHint;

  /// No description provided for @mockAddHeader.
  ///
  /// In en, this message translates to:
  /// **'Add header'**
  String get mockAddHeader;

  /// No description provided for @mockAddParam.
  ///
  /// In en, this message translates to:
  /// **'Add parameter'**
  String get mockAddParam;

  /// No description provided for @mockRemoveRow.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get mockRemoveRow;

  /// No description provided for @mockOpSet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get mockOpSet;

  /// No description provided for @mockOpAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get mockOpAdd;

  /// No description provided for @mockOpRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get mockOpRemove;

  /// No description provided for @mockHeaderInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a header name: {name}'**
  String mockHeaderInvalid(String name);

  /// No description provided for @mockHeaderLocked.
  ///
  /// In en, this message translates to:
  /// **'{name} is set by HttpSapsan and cannot be changed.'**
  String mockHeaderLocked(String name);

  /// No description provided for @mockValueBreak.
  ///
  /// In en, this message translates to:
  /// **'The value cannot have line breaks.'**
  String get mockValueBreak;

  /// No description provided for @mockQueryInvalid.
  ///
  /// In en, this message translates to:
  /// **'No control characters in a parameter.'**
  String get mockQueryInvalid;

  /// No description provided for @mockBodyNone.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get mockBodyNone;

  /// No description provided for @mockBodyInline.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get mockBodyInline;

  /// No description provided for @mockBodyFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get mockBodyFile;

  /// No description provided for @mockBodyFindReplace.
  ///
  /// In en, this message translates to:
  /// **'Find and replace'**
  String get mockBodyFindReplace;

  /// No description provided for @mockBodyNoneHelp.
  ///
  /// In en, this message translates to:
  /// **'The response has no body.'**
  String get mockBodyNoneHelp;

  /// No description provided for @mockBodyKeepHelp.
  ///
  /// In en, this message translates to:
  /// **'The body goes as it is.'**
  String get mockBodyKeepHelp;

  /// No description provided for @mockInlineHelp.
  ///
  /// In en, this message translates to:
  /// **'{size} of 1 MB. For a larger body choose File.'**
  String mockInlineHelp(String size);

  /// No description provided for @mockInlineTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Over 1 MB: choose File for a body this large.'**
  String get mockInlineTooLarge;

  /// No description provided for @mockBodyBinary.
  ///
  /// In en, this message translates to:
  /// **'Binary body, {size}'**
  String mockBodyBinary(String size);

  /// No description provided for @mockClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get mockClear;

  /// No description provided for @mockFileNone.
  ///
  /// In en, this message translates to:
  /// **'No file chosen'**
  String get mockFileNone;

  /// No description provided for @mockPickFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get mockPickFile;

  /// No description provided for @mockReplaceFile.
  ///
  /// In en, this message translates to:
  /// **'Choose another'**
  String get mockReplaceFile;

  /// No description provided for @mockFileHelp.
  ///
  /// In en, this message translates to:
  /// **'Up to 100 MB. The file is copied into HttpSapsan, so the rule keeps working if the original is deleted. It is sent from disk, not held in memory.'**
  String get mockFileHelp;

  /// No description provided for @mockFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is over 100 MB.'**
  String get mockFileTooLarge;

  /// No description provided for @mockFilesFull.
  ///
  /// In en, this message translates to:
  /// **'Body files take 1 GB already. Delete rules with files first.'**
  String get mockFilesFull;

  /// No description provided for @mockFileFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be copied: {error}'**
  String mockFileFailed(String error);

  /// No description provided for @mockFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get mockFind;

  /// No description provided for @mockReplaceWith.
  ///
  /// In en, this message translates to:
  /// **'Replace with'**
  String get mockReplaceWith;

  /// No description provided for @mockRegex.
  ///
  /// In en, this message translates to:
  /// **'Regex'**
  String get mockRegex;

  /// No description provided for @mockIgnoreCase.
  ///
  /// In en, this message translates to:
  /// **'Ignore case'**
  String get mockIgnoreCase;

  /// No description provided for @mockRegexGroupsHelp.
  ///
  /// In en, this message translates to:
  /// **'\$1, \$2 insert the groups found.'**
  String get mockRegexGroupsHelp;

  /// No description provided for @mockAddPair.
  ///
  /// In en, this message translates to:
  /// **'Add pair'**
  String get mockAddPair;

  /// No description provided for @mockFindEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter the text to find.'**
  String get mockFindEmpty;

  /// No description provided for @mockTooManyPairs.
  ///
  /// In en, this message translates to:
  /// **'At most {n} pairs.'**
  String mockTooManyPairs(int n);

  /// No description provided for @mockFindReplaceHelp.
  ///
  /// In en, this message translates to:
  /// **'Pairs apply in order to the unpacked body (gzip, br and others), up to 16 MB; the result goes uncompressed. If nothing is found, the body goes as it was.'**
  String get mockFindReplaceHelp;

  /// No description provided for @mockDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get mockDelay;

  /// No description provided for @mockNoDelay.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get mockNoDelay;

  /// No description provided for @mockDelayHelp.
  ///
  /// In en, this message translates to:
  /// **'Holds the response back, up to 60 s: a slow network.'**
  String get mockDelayHelp;

  /// No description provided for @mockWarnSwitchOff.
  ///
  /// In en, this message translates to:
  /// **'Mocks are off: the rule is saved but does nothing until they are turned on.'**
  String get mockWarnSwitchOff;

  /// No description provided for @mockWarnOwnApp.
  ///
  /// In en, this message translates to:
  /// **'HttpSapsan\'s own traffic is never changed: this rule never applies.'**
  String get mockWarnOwnApp;

  /// No description provided for @mockWarnNotCaptured.
  ///
  /// In en, this message translates to:
  /// **'None of the rule\'s apps is being captured: it applies only once one of them is.'**
  String get mockWarnNotCaptured;

  /// No description provided for @mockWarnBypass.
  ///
  /// In en, this message translates to:
  /// **'In some or all apps these hosts pass through undecrypted (bypass), so the rule does not apply there: {hosts}'**
  String mockWarnBypass(String hosts);

  /// No description provided for @mockApplied.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Applied once} other{Applied {n} times}}'**
  String mockApplied(int n);

  /// No description provided for @mockNeverApplied.
  ///
  /// In en, this message translates to:
  /// **'Not applied yet'**
  String get mockNeverApplied;

  /// No description provided for @mockShadowed.
  ///
  /// In en, this message translates to:
  /// **'Has no effect: “{name}” comes first for the same requests'**
  String mockShadowed(String name);

  /// No description provided for @mockShadowedByMock.
  ///
  /// In en, this message translates to:
  /// **'Has no effect: the mock “{name}” answers these requests'**
  String mockShadowedByMock(String name);

  /// No description provided for @mockHeadersCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} header} other{{n} headers}}'**
  String mockHeadersCount(int n);

  /// No description provided for @mockParamsCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} parameter} other{{n} parameters}}'**
  String mockParamsCount(int n);

  /// No description provided for @mockUseFileType.
  ///
  /// In en, this message translates to:
  /// **'Use the file\'s type: {type}'**
  String mockUseFileType(String type);

  /// No description provided for @mockReplaceCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} replacement} other{{n} replacements}}'**
  String mockReplaceCount(int n);

  /// No description provided for @mockBodyEmpty.
  ///
  /// In en, this message translates to:
  /// **'no body'**
  String get mockBodyEmpty;

  /// No description provided for @mockBodyInlineSize.
  ///
  /// In en, this message translates to:
  /// **'body {size}'**
  String mockBodyInlineSize(String size);

  /// No description provided for @mockBodyFileNamed.
  ///
  /// In en, this message translates to:
  /// **'file {name} ({size})'**
  String mockBodyFileNamed(String name, String size);

  /// No description provided for @mockDelayShort.
  ///
  /// In en, this message translates to:
  /// **'delay {time}'**
  String mockDelayShort(String time);

  /// No description provided for @mockTag.
  ///
  /// In en, this message translates to:
  /// **'Mock'**
  String get mockTag;

  /// No description provided for @rewrittenTag.
  ///
  /// In en, this message translates to:
  /// **'Rewritten'**
  String get rewrittenTag;

  /// No description provided for @mockFromResponse.
  ///
  /// In en, this message translates to:
  /// **'Create mock from this response'**
  String get mockFromResponse;

  /// No description provided for @mockFromRequest.
  ///
  /// In en, this message translates to:
  /// **'Create mock'**
  String get mockFromRequest;

  /// No description provided for @mockTraceTitle.
  ///
  /// In en, this message translates to:
  /// **'Mock rules'**
  String get mockTraceTitle;

  /// No description provided for @mockTraceAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered by rule {rule}'**
  String mockTraceAnswered(String rule);

  /// No description provided for @mockTraceResponseRewritten.
  ///
  /// In en, this message translates to:
  /// **'Response rewritten by rule {rule}'**
  String mockTraceResponseRewritten(String rule);

  /// No description provided for @mockTraceRequestRewritten.
  ///
  /// In en, this message translates to:
  /// **'Request rewritten by rule {rule}'**
  String mockTraceRequestRewritten(String rule);

  /// No description provided for @mockTraceOriginalStatus.
  ///
  /// In en, this message translates to:
  /// **'The server answered {status}'**
  String mockTraceOriginalStatus(int status);

  /// No description provided for @mockTraceBodyChanged.
  ///
  /// In en, this message translates to:
  /// **'The body was changed.'**
  String get mockTraceBodyChanged;

  /// No description provided for @mockTraceDelay.
  ///
  /// In en, this message translates to:
  /// **'Held back {time}'**
  String mockTraceDelay(String time);

  /// No description provided for @mockTraceSkipped.
  ///
  /// In en, this message translates to:
  /// **'Rule {rule} matched but was skipped: {reason}'**
  String mockTraceSkipped(String rule, String reason);

  /// No description provided for @mockTraceOriginalRequest.
  ///
  /// In en, this message translates to:
  /// **'Request as the app sent it'**
  String get mockTraceOriginalRequest;

  /// No description provided for @mockTraceOriginalHeaders.
  ///
  /// In en, this message translates to:
  /// **'Headers as the server sent them'**
  String get mockTraceOriginalHeaders;

  /// No description provided for @mockSkipTooLarge.
  ///
  /// In en, this message translates to:
  /// **'the body is over 16 MB'**
  String get mockSkipTooLarge;

  /// No description provided for @mockSkipSlow.
  ///
  /// In en, this message translates to:
  /// **'the body came too slowly'**
  String get mockSkipSlow;

  /// No description provided for @mockSkipStreaming.
  ///
  /// In en, this message translates to:
  /// **'a stream (gRPC, server-sent events)'**
  String get mockSkipStreaming;

  /// No description provided for @mockSkipUndecodable.
  ///
  /// In en, this message translates to:
  /// **'the body cannot be unpacked'**
  String get mockSkipUndecodable;

  /// No description provided for @mockSkipFileMissing.
  ///
  /// In en, this message translates to:
  /// **'the body file is missing'**
  String get mockSkipFileMissing;

  /// No description provided for @mockSkipClientBody.
  ///
  /// In en, this message translates to:
  /// **'the request body could not be read'**
  String get mockSkipClientBody;

  /// No description provided for @mockErrFileMissing.
  ///
  /// In en, this message translates to:
  /// **'The body file is missing; choose it again.'**
  String get mockErrFileMissing;

  /// No description provided for @mockErrNoFlow.
  ///
  /// In en, this message translates to:
  /// **'The request is no longer in the list.'**
  String get mockErrNoFlow;

  /// No description provided for @mockErrNoResponse.
  ///
  /// In en, this message translates to:
  /// **'The request has no response to copy.'**
  String get mockErrNoResponse;

  /// No description provided for @mockErrNotEnded.
  ///
  /// In en, this message translates to:
  /// **'The response has not finished yet.'**
  String get mockErrNotEnded;

  /// No description provided for @mockErrTruncated.
  ///
  /// In en, this message translates to:
  /// **'The response body was cut at the capture limit, so it cannot be copied whole.'**
  String get mockErrTruncated;

  /// No description provided for @mockErrUndecodable.
  ///
  /// In en, this message translates to:
  /// **'The response body cannot be unpacked.'**
  String get mockErrUndecodable;

  /// No description provided for @mockErrRegex.
  ///
  /// In en, this message translates to:
  /// **'Invalid regular expression: {detail}'**
  String mockErrRegex(String detail);

  /// No description provided for @mockErrTooMany.
  ///
  /// In en, this message translates to:
  /// **'At most {n} rules.'**
  String mockErrTooMany(int n);

  /// No description provided for @mockSkipBadUrl.
  ///
  /// In en, this message translates to:
  /// **'the new URL could not be built'**
  String get mockSkipBadUrl;

  /// No description provided for @mockErrReplaceLong.
  ///
  /// In en, this message translates to:
  /// **'A find or replace text is longer than 64 KB.'**
  String get mockErrReplaceLong;

  /// No description provided for @mockErrInlineTotal.
  ///
  /// In en, this message translates to:
  /// **'Text bodies of all rules together take more than {max} MB. Save the big ones as files.'**
  String mockErrInlineTotal(int max);

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to HttpSapsan!'**
  String get welcomeTitle;

  /// No description provided for @welcomeAll.
  ///
  /// In en, this message translates to:
  /// **'Where they connect'**
  String get welcomeAll;

  /// No description provided for @welcomeAllText.
  ///
  /// In en, this message translates to:
  /// **'Pick an app and see which servers it talks to, when, and how much data it moves.'**
  String get welcomeAllText;

  /// No description provided for @welcomeContentText.
  ///
  /// In en, this message translates to:
  /// **'It\'s usually encrypted. To read the content you need a certificate, and we\'ll show you how to install it.'**
  String get welcomeContentText;

  /// No description provided for @welcomeMetaText.
  ///
  /// In en, this message translates to:
  /// **'Some apps don\'t trust a certificate like this. Their content won\'t open, but you\'ll still see their connections.'**
  String get welcomeMetaText;

  /// No description provided for @welcomeRootText.
  ///
  /// In en, this message translates to:
  /// **'With root there will be far fewer of them.'**
  String get welcomeRootText;

  /// No description provided for @welcomeVpn.
  ///
  /// In en, this message translates to:
  /// **'Your data stays with you'**
  String get welcomeVpn;

  /// No description provided for @welcomeVpnText.
  ///
  /// In en, this message translates to:
  /// **'To see the traffic, HttpSapsan turns on a VPN right on this phone. Only the apps you pick go through it, and only after you press Start. HttpSapsan reads and records their traffic and passes it on to their servers. What you capture is not sent to the developer of HttpSapsan. The record stays on the phone and reaches a computer only if you turn on desktop mode yourself.'**
  String get welcomeVpnText;

  /// No description provided for @agree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get agree;

  /// No description provided for @caSave.
  ///
  /// In en, this message translates to:
  /// **'Save the certificate'**
  String get caSave;

  /// No description provided for @caInstall.
  ///
  /// In en, this message translates to:
  /// **'Install it in Settings'**
  String get caInstall;

  /// No description provided for @caPick.
  ///
  /// In en, this message translates to:
  /// **'At the end pick the saved file in Download/HttpSapsan. When you come back, this screen updates by itself.'**
  String get caPick;

  /// No description provided for @caOtherPath.
  ///
  /// In en, this message translates to:
  /// **'Not there? Search Settings for “{label}”.'**
  String caOtherPath(String label);

  /// No description provided for @caNeedsLock.
  ///
  /// In en, this message translates to:
  /// **'This phone has no screen lock. Android may ask you to set one first.'**
  String get caNeedsLock;

  /// No description provided for @caUserDone.
  ///
  /// In en, this message translates to:
  /// **'Browsers, your debug builds and other apps that accept this certificate are decrypted. The rest show as “metadata only”.'**
  String get caUserDone;

  /// No description provided for @caInstallTitle.
  ///
  /// In en, this message translates to:
  /// **'Install the certificate'**
  String get caInstallTitle;

  /// No description provided for @oldCaTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the old certificate'**
  String get oldCaTitle;

  /// No description provided for @oldCaText.
  ///
  /// In en, this message translates to:
  /// **'“{name}” no longer works but stays among the user certificates. Open them and remove it.'**
  String oldCaText(String name);

  /// No description provided for @openCerts.
  ///
  /// In en, this message translates to:
  /// **'Open certificates'**
  String get openCerts;

  /// No description provided for @ownApp.
  ///
  /// In en, this message translates to:
  /// **'Your own app'**
  String get ownApp;

  /// No description provided for @ownAppText.
  ///
  /// In en, this message translates to:
  /// **'Allow user certificates in its debug build, and its requests are decrypted without root. The release build stays as it is.'**
  String get ownAppText;

  /// No description provided for @ownAppHave.
  ///
  /// In en, this message translates to:
  /// **'If the app already has this file, add only the debug-overrides block to it.'**
  String get ownAppHave;

  /// No description provided for @ownAppPins.
  ///
  /// In en, this message translates to:
  /// **'If the app pins certificates in code (CertificatePinner in OkHttp), turn that off in the debug build.'**
  String get ownAppPins;

  /// No description provided for @ownAppFlutter.
  ///
  /// In en, this message translates to:
  /// **'Flutter: Dart does not read this file. Bundle the saved certificate with the debug build and pass it to SecurityContext.defaultContext.setTrustedCertificatesBytes.'**
  String get ownAppFlutter;

  /// No description provided for @trustHow.
  ///
  /// In en, this message translates to:
  /// **'How to allow it'**
  String get trustHow;

  /// No description provided for @firefoxSteps.
  ///
  /// In en, this message translates to:
  /// **'In Firefox, open Settings, About Firefox, tap the logo five times, then turn on “Use third party CA certificates” in Secret Settings.'**
  String get firefoxSteps;

  /// No description provided for @newRequest.
  ///
  /// In en, this message translates to:
  /// **'New request'**
  String get newRequest;

  /// No description provided for @urlNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter the address of the request.'**
  String get urlNeeded;

  /// No description provided for @importCurl.
  ///
  /// In en, this message translates to:
  /// **'Import cURL'**
  String get importCurl;

  /// No description provided for @curlImported.
  ///
  /// In en, this message translates to:
  /// **'The request is filled in from cURL.'**
  String get curlImported;

  /// No description provided for @curlIgnored.
  ///
  /// In en, this message translates to:
  /// **'Not carried over: {options}.'**
  String curlIgnored(String options);

  /// No description provided for @curlFiles.
  ///
  /// In en, this message translates to:
  /// **'Choose again on the phone: {files}.'**
  String curlFiles(String files);

  /// No description provided for @curlReplaces.
  ///
  /// In en, this message translates to:
  /// **'What is filled in now will be replaced.'**
  String get curlReplaces;

  /// No description provided for @curlNotCurl.
  ///
  /// In en, this message translates to:
  /// **'This is not a curl command.'**
  String get curlNotCurl;

  /// No description provided for @curlNoUrl.
  ///
  /// In en, this message translates to:
  /// **'There is no address in the command.'**
  String get curlNoUrl;

  /// No description provided for @curlUnclosedQuote.
  ///
  /// In en, this message translates to:
  /// **'A quote in the command is not closed: it may have been copied only in part.'**
  String get curlUnclosedQuote;

  /// No description provided for @curlFill.
  ///
  /// In en, this message translates to:
  /// **'Fill in'**
  String get curlFill;

  /// No description provided for @collections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get collections;

  /// No description provided for @collEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No collections yet'**
  String get collEmptyTitle;

  /// No description provided for @collEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Keep requests here to send them again later, or import a Postman collection.'**
  String get collEmptyText;

  /// No description provided for @collNew.
  ///
  /// In en, this message translates to:
  /// **'New collection'**
  String get collNew;

  /// No description provided for @collName.
  ///
  /// In en, this message translates to:
  /// **'Collection name'**
  String get collName;

  /// No description provided for @collImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get collImport;

  /// No description provided for @collExport.
  ///
  /// In en, this message translates to:
  /// **'Export for Postman'**
  String get collExport;

  /// No description provided for @collRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get collRename;

  /// No description provided for @collCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get collCreate;

  /// No description provided for @collDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String collDeleteTitle(String name);

  /// No description provided for @collDeleteText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{The empty collection is deleted from the phone. This cannot be undone.} one{The collection with its {n} request is deleted from the phone. This cannot be undone.} other{The collection with its {n} requests is deleted from the phone. This cannot be undone.}}'**
  String collDeleteText(int n);

  /// No description provided for @collDeleteFolderText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{The empty folder is deleted from the collection. This cannot be undone.} one{The folder with its {n} request is deleted from the collection. This cannot be undone.} other{The folder with its {n} requests is deleted from the collection. This cannot be undone.}}'**
  String collDeleteFolderText(int n);

  /// No description provided for @collDeleteRequestText.
  ///
  /// In en, this message translates to:
  /// **'The request is deleted from the collection. This cannot be undone.'**
  String get collDeleteRequestText;

  /// No description provided for @collImported.
  ///
  /// In en, this message translates to:
  /// **'Imported “{name}”: {requests}'**
  String collImported(String name, String requests);

  /// No description provided for @collNoRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests yet. Long-press a request in the traffic and choose “Save to collection”.'**
  String get collNoRequests;

  /// No description provided for @collSaveTo.
  ///
  /// In en, this message translates to:
  /// **'Save to collection'**
  String get collSaveTo;

  /// No description provided for @collSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to “{name}”'**
  String collSavedTo(String name);

  /// No description provided for @collSavedNoBody.
  ///
  /// In en, this message translates to:
  /// **'Saved to “{name}” without the body: it was not recorded whole'**
  String collSavedNoBody(String name);

  /// No description provided for @collAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'“{name}” already has this request'**
  String collAlreadyIn(String name);

  /// No description provided for @collAllIn.
  ///
  /// In en, this message translates to:
  /// **'“{name}” already has all these requests'**
  String collAllIn(String name);

  /// No description provided for @collNoBodyN.
  ///
  /// In en, this message translates to:
  /// **'without a full body: {n}'**
  String collNoBodyN(int n);

  /// No description provided for @collFlowGone.
  ///
  /// In en, this message translates to:
  /// **'The request is no longer among the captured ones.'**
  String get collFlowGone;

  /// No description provided for @collFiles.
  ///
  /// In en, this message translates to:
  /// **'Files are not kept in a Postman collection: choose them again before sending.'**
  String get collFiles;

  /// No description provided for @collSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get collSaved;

  /// No description provided for @collVars.
  ///
  /// In en, this message translates to:
  /// **'Variables'**
  String get collVars;

  /// No description provided for @collVarsPick.
  ///
  /// In en, this message translates to:
  /// **'What is ticked becomes variables of “{name}”. The values are already taken from the requests.'**
  String collVarsPick(String name);

  /// No description provided for @collVarsOffer.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get collVarsOffer;

  /// No description provided for @collVarsMore.
  ///
  /// In en, this message translates to:
  /// **'Can be added'**
  String get collVarsMore;

  /// No description provided for @collVarsSave.
  ///
  /// In en, this message translates to:
  /// **'Save, variables: {n}'**
  String collVarsSave(int n);

  /// No description provided for @collVarsNone.
  ///
  /// In en, this message translates to:
  /// **'Without variables'**
  String get collVarsNone;

  /// No description provided for @collVarInUrl.
  ///
  /// In en, this message translates to:
  /// **'{name} in the URL'**
  String collVarInUrl(String name);

  /// No description provided for @collVarUpdate.
  ///
  /// In en, this message translates to:
  /// **'will be updated'**
  String get collVarUpdate;

  /// No description provided for @collVarOld.
  ///
  /// In en, this message translates to:
  /// **'The collection has another value, it will be replaced with this one.'**
  String get collVarOld;

  /// No description provided for @collVarBefore.
  ///
  /// In en, this message translates to:
  /// **'Before and after'**
  String get collVarBefore;

  /// No description provided for @collVarSkip.
  ///
  /// In en, this message translates to:
  /// **'Not a variable'**
  String get collVarSkip;

  /// No description provided for @collVarTaken.
  ///
  /// In en, this message translates to:
  /// **'This name is already taken'**
  String get collVarTaken;

  /// No description provided for @collVarBadName.
  ///
  /// In en, this message translates to:
  /// **'A name cannot have braces in it'**
  String get collVarBadName;

  /// No description provided for @collVarsHint.
  ///
  /// In en, this message translates to:
  /// **'Write {example} in a request, and the value is put in when it is sent.'**
  String collVarsHint(String example);

  /// No description provided for @collVarsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No variables yet'**
  String get collVarsEmpty;

  /// No description provided for @collVarAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a variable'**
  String get collVarAdd;

  /// No description provided for @collVarsFresh.
  ///
  /// In en, this message translates to:
  /// **'Has a token expired? Save the host to this collection again or paste the new value here: it changes in all the requests.'**
  String get collVarsFresh;

  /// No description provided for @collVarDeleteText.
  ///
  /// In en, this message translates to:
  /// **'Requests that will not be sent without it: {n}'**
  String collVarDeleteText(int n);

  /// No description provided for @collVarOff.
  ///
  /// In en, this message translates to:
  /// **'switched off'**
  String get collVarOff;

  /// No description provided for @collVarOn.
  ///
  /// In en, this message translates to:
  /// **'Switched on'**
  String get collVarOn;

  /// No description provided for @collExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export the values too?'**
  String get collExportTitle;

  /// No description provided for @collExportText.
  ///
  /// In en, this message translates to:
  /// **'Variables may hold tokens and keys. What is written in the requests themselves goes into the file as it is.'**
  String get collExportText;

  /// No description provided for @collExportWith.
  ///
  /// In en, this message translates to:
  /// **'With the values'**
  String get collExportWith;

  /// No description provided for @collExportEmpty.
  ///
  /// In en, this message translates to:
  /// **'Without the values'**
  String get collExportEmpty;

  /// No description provided for @collSavedVarsN.
  ///
  /// In en, this message translates to:
  /// **'variables: {n}'**
  String collSavedVarsN(int n);

  /// No description provided for @collErrGone.
  ///
  /// In en, this message translates to:
  /// **'The collection is no longer there.'**
  String get collErrGone;

  /// No description provided for @collErrItemGone.
  ///
  /// In en, this message translates to:
  /// **'This item is no longer in the collection.'**
  String get collErrItemGone;

  /// No description provided for @collErrTooMany.
  ///
  /// In en, this message translates to:
  /// **'There can be at most {n} collections. Delete one first.'**
  String collErrTooMany(int n);

  /// No description provided for @collNoValue.
  ///
  /// In en, this message translates to:
  /// **'No value for: {names}'**
  String collNoValue(String names);

  /// No description provided for @collErrUrl.
  ///
  /// In en, this message translates to:
  /// **'The URL must start with http:// or https://'**
  String get collErrUrl;

  /// No description provided for @collErrNotJson.
  ///
  /// In en, this message translates to:
  /// **'Not a collection file (JSON expected).'**
  String get collErrNotJson;

  /// No description provided for @collErrFormat.
  ///
  /// In en, this message translates to:
  /// **'Not a Postman collection of format v2.1 or v2.0.'**
  String get collErrFormat;

  /// No description provided for @collErrComplex.
  ///
  /// In en, this message translates to:
  /// **'The collection file is broken or too complex.'**
  String get collErrComplex;

  /// No description provided for @collErrStorage.
  ///
  /// In en, this message translates to:
  /// **'Could not write to the phone’s storage. Check for free space.'**
  String get collErrStorage;

  /// No description provided for @collErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'A collection can be at most {mb} MB.'**
  String collErrTooLarge(int mb);

  /// No description provided for @collErrTooManyItems.
  ///
  /// In en, this message translates to:
  /// **'A collection can have at most {n} folders and requests.'**
  String collErrTooManyItems(int n);

  /// No description provided for @welcomeIntro.
  ///
  /// In en, this message translates to:
  /// **'See what your apps are saying to the internet.'**
  String get welcomeIntro;

  /// No description provided for @welcomeContent.
  ///
  /// In en, this message translates to:
  /// **'What they send'**
  String get welcomeContent;

  /// No description provided for @welcomeMeta.
  ///
  /// In en, this message translates to:
  /// **'What may stay closed'**
  String get welcomeMeta;

  /// No description provided for @certInstall.
  ///
  /// In en, this message translates to:
  /// **'Install the certificate'**
  String get certInstall;

  /// No description provided for @certWhy.
  ///
  /// In en, this message translates to:
  /// **'Why you need a certificate'**
  String get certWhy;

  /// No description provided for @certWhyText.
  ///
  /// In en, this message translates to:
  /// **'Apps encrypt almost everything they send. With this certificate HttpSapsan can show you the content, not just the addresses. It was made on your phone, and its key never leaves it.'**
  String get certWhyText;

  /// No description provided for @certByRoot.
  ///
  /// In en, this message translates to:
  /// **'Install with root'**
  String get certByRoot;

  /// No description provided for @certByHand.
  ///
  /// In en, this message translates to:
  /// **'Install by hand'**
  String get certByHand;

  /// No description provided for @certNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get certNext;

  /// No description provided for @certSaveText.
  ///
  /// In en, this message translates to:
  /// **'The file will appear in the Download/HttpSapsan folder. In the next step you\'ll pick it in the phone\'s settings.'**
  String get certSaveText;

  /// No description provided for @certPickFile.
  ///
  /// In en, this message translates to:
  /// **'Pick the file {name}'**
  String certPickFile(String name);

  /// No description provided for @certNotYet.
  ///
  /// In en, this message translates to:
  /// **'The certificate isn\'t there yet. Open Settings again and go through all the steps to the end.'**
  String get certNotYet;

  /// No description provided for @certDone.
  ///
  /// In en, this message translates to:
  /// **'Done, the certificate is installed'**
  String get certDone;

  /// No description provided for @certDoneUser.
  ///
  /// In en, this message translates to:
  /// **'You can now read the content of browsers and other apps that trust this certificate. The rest will show the address, time and size.'**
  String get certDoneUser;

  /// No description provided for @certDoneSystem.
  ///
  /// In en, this message translates to:
  /// **'You can now read the content of most apps. After the phone restarts, the certificate has to be installed again. To avoid that, save the Magisk module on the Certificate screen.'**
  String get certDoneSystem;

  /// No description provided for @findings.
  ///
  /// In en, this message translates to:
  /// **'Security findings'**
  String get findings;

  /// No description provided for @findingsText.
  ///
  /// In en, this message translates to:
  /// **'Looks for leaks and weak spots in the captured requests. Nothing leaves the phone.'**
  String get findingsText;

  /// No description provided for @findingsNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get findingsNone;

  /// No description provided for @findingsNoneText.
  ///
  /// In en, this message translates to:
  /// **'Leaks and weak spots in the captured requests will show up here.'**
  String get findingsNoneText;

  /// No description provided for @findingsHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get findingsHigh;

  /// No description provided for @findingsMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get findingsMedium;

  /// No description provided for @findingsLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get findingsLow;

  /// No description provided for @findingsFalse.
  ///
  /// In en, this message translates to:
  /// **'False'**
  String get findingsFalse;

  /// No description provided for @findingsSaveFalse.
  ///
  /// In en, this message translates to:
  /// **'Save false ones to a file'**
  String get findingsSaveFalse;

  /// No description provided for @findingsNoFalse.
  ///
  /// In en, this message translates to:
  /// **'No finding is marked as false yet'**
  String get findingsNoFalse;

  /// No description provided for @findingsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get findingsOpen;

  /// No description provided for @findingsConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get findingsConfirmed;

  /// No description provided for @findingsNoOpen.
  ///
  /// In en, this message translates to:
  /// **'No open findings'**
  String get findingsNoOpen;

  /// No description provided for @findingsNoOpenText.
  ///
  /// In en, this message translates to:
  /// **'New ones will show up here.'**
  String get findingsNoOpenText;

  /// No description provided for @findingsNoConfirmed.
  ///
  /// In en, this message translates to:
  /// **'No confirmed findings yet'**
  String get findingsNoConfirmed;

  /// No description provided for @findingsNoConfirmedText.
  ///
  /// In en, this message translates to:
  /// **'Open a finding and tap “Confirmed” if the problem is real.'**
  String get findingsNoConfirmedText;

  /// No description provided for @findingsNoFalseText.
  ///
  /// In en, this message translates to:
  /// **'Open a finding and tap “False” if there is no problem.'**
  String get findingsNoFalseText;

  /// No description provided for @finding.
  ///
  /// In en, this message translates to:
  /// **'Finding'**
  String get finding;

  /// No description provided for @findingCheck.
  ///
  /// In en, this message translates to:
  /// **'to check'**
  String get findingCheck;

  /// No description provided for @findingConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get findingConfirmed;

  /// No description provided for @findingFalse.
  ///
  /// In en, this message translates to:
  /// **'False'**
  String get findingFalse;

  /// No description provided for @findingWhy.
  ///
  /// In en, this message translates to:
  /// **'Why it matters'**
  String get findingWhy;

  /// No description provided for @findingFix.
  ///
  /// In en, this message translates to:
  /// **'How to fix it'**
  String get findingFix;

  /// No description provided for @findingRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests with this finding'**
  String get findingRequests;

  /// No description provided for @findingSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get findingSave;

  /// No description provided for @findingSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get findingSaved;

  /// No description provided for @findingSavedText.
  ///
  /// In en, this message translates to:
  /// **'Saved with its request. It stays in “Saved findings” even if you delete the traffic.'**
  String get findingSavedText;

  /// No description provided for @findingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved findings'**
  String get findingsSaved;

  /// No description provided for @findingsSavedNone.
  ///
  /// In en, this message translates to:
  /// **'No saved findings'**
  String get findingsSavedNone;

  /// No description provided for @findingsSavedNoneText.
  ///
  /// In en, this message translates to:
  /// **'Open a finding and tap “Save”. It stays here even when its request, host or app is gone.'**
  String get findingsSavedNoneText;

  /// No description provided for @findingUnsaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the saved finding?'**
  String get findingUnsaveTitle;

  /// No description provided for @findingUnsaveText.
  ///
  /// In en, this message translates to:
  /// **'The requests saved with it are deleted, too.'**
  String get findingUnsaveText;

  /// No description provided for @findingRequestHeader.
  ///
  /// In en, this message translates to:
  /// **'Request header'**
  String get findingRequestHeader;

  /// No description provided for @findingResponseHeader.
  ///
  /// In en, this message translates to:
  /// **'Response header'**
  String get findingResponseHeader;

  /// No description provided for @riskHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get riskHigh;

  /// No description provided for @riskMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get riskMedium;

  /// No description provided for @riskLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get riskLow;

  /// No description provided for @riskHighN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} high} other{{n} high}}'**
  String riskHighN(int n);

  /// No description provided for @riskMediumN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} medium} other{{n} medium}}'**
  String riskMediumN(int n);

  /// No description provided for @riskLowN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} low} other{{n} low}}'**
  String riskLowN(int n);

  /// No description provided for @fdSecretSent.
  ///
  /// In en, this message translates to:
  /// **'The app sends a secret {name} key'**
  String fdSecretSent(String name);

  /// No description provided for @fdSecretAnswer.
  ///
  /// In en, this message translates to:
  /// **'Secret {name} key in a response'**
  String fdSecretAnswer(String name);

  /// No description provided for @fdSecretWhy.
  ///
  /// In en, this message translates to:
  /// **'Anyone who sees this traffic can take the key and act on behalf of the service: read its data or spend its money.'**
  String get fdSecretWhy;

  /// No description provided for @fdSecretFix.
  ///
  /// In en, this message translates to:
  /// **'Revoke the key, issue a new one and keep it on the server only.'**
  String get fdSecretFix;

  /// No description provided for @fdTokenElsewhere.
  ///
  /// In en, this message translates to:
  /// **'The {host} token goes to another site'**
  String fdTokenElsewhere(String host);

  /// No description provided for @fdTokenElsewhereWhy.
  ///
  /// In en, this message translates to:
  /// **'Whoever receives the token can sign in as the user.'**
  String get fdTokenElsewhereWhy;

  /// No description provided for @fdTokenElsewhereFix.
  ///
  /// In en, this message translates to:
  /// **'Send the token only to the server that issued it.'**
  String get fdTokenElsewhereFix;

  /// No description provided for @fdPasswordUrl.
  ///
  /// In en, this message translates to:
  /// **'Password in the URL'**
  String get fdPasswordUrl;

  /// No description provided for @fdPasswordUrlWhy.
  ///
  /// In en, this message translates to:
  /// **'URLs stay in server logs, and the password stays there with them.'**
  String get fdPasswordUrlWhy;

  /// No description provided for @fdPasswordUrlFix.
  ///
  /// In en, this message translates to:
  /// **'Send the password in the body of a POST request.'**
  String get fdPasswordUrlFix;

  /// No description provided for @fdTokenUrl.
  ///
  /// In en, this message translates to:
  /// **'Access token in the URL'**
  String get fdTokenUrl;

  /// No description provided for @fdTokenUrlWhy.
  ///
  /// In en, this message translates to:
  /// **'URLs stay in logs and history. Whoever reads them there gets into the account.'**
  String get fdTokenUrlWhy;

  /// No description provided for @fdTokenUrlFix.
  ///
  /// In en, this message translates to:
  /// **'Send the token in the Authorization header.'**
  String get fdTokenUrlFix;

  /// No description provided for @fdCleartextLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign-in without encryption'**
  String get fdCleartextLogin;

  /// No description provided for @fdCleartextLoginWhy.
  ///
  /// In en, this message translates to:
  /// **'Anyone on the same Wi-Fi sees the password or the session and can sign in as the user.'**
  String get fdCleartextLoginWhy;

  /// No description provided for @fdCleartext.
  ///
  /// In en, this message translates to:
  /// **'Requests without encryption'**
  String get fdCleartext;

  /// No description provided for @fdCleartextWhy.
  ///
  /// In en, this message translates to:
  /// **'Anyone on the same Wi-Fi can read and change them.'**
  String get fdCleartextWhy;

  /// No description provided for @fdPersonalClear.
  ///
  /// In en, this message translates to:
  /// **'Personal data without encryption'**
  String get fdPersonalClear;

  /// No description provided for @fdPersonalClearWhy.
  ///
  /// In en, this message translates to:
  /// **'Anyone on the same Wi-Fi can read the user\'s phone, name or date of birth.'**
  String get fdPersonalClearWhy;

  /// No description provided for @rulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Security rules'**
  String get rulesTitle;

  /// No description provided for @rulesBuiltin.
  ///
  /// In en, this message translates to:
  /// **'Built-in rules'**
  String get rulesBuiltin;

  /// No description provided for @rulesBuiltinNote.
  ///
  /// In en, this message translates to:
  /// **'What the analyzer runs by. Tap a rule to see it in full. They cannot be edited, but any can be turned off or taken as the start of your own.'**
  String get rulesBuiltinNote;

  /// No description provided for @ruleNotReported.
  ///
  /// In en, this message translates to:
  /// **'Low level: off until you turn it on.'**
  String get ruleNotReported;

  /// No description provided for @rulesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name, id, pattern or field'**
  String get rulesSearchHint;

  /// No description provided for @ruleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Rule deleted'**
  String get ruleDeleted;

  /// No description provided for @ruleMakeOwn.
  ///
  /// In en, this message translates to:
  /// **'Make my own from it'**
  String get ruleMakeOwn;

  /// No description provided for @rulesNone.
  ///
  /// In en, this message translates to:
  /// **'No rules yet'**
  String get rulesNone;

  /// No description provided for @rulesNoneText.
  ///
  /// In en, this message translates to:
  /// **'Add a rule, or import a shared set, to check the traffic for your own patterns.'**
  String get rulesNoneText;

  /// No description provided for @ruleAdd.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get ruleAdd;

  /// No description provided for @ruleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit rule'**
  String get ruleEdit;

  /// No description provided for @ruleTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Finding title'**
  String get ruleTitleLabel;

  /// No description provided for @ruleLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get ruleLevel;

  /// No description provided for @rulePatternKind.
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get rulePatternKind;

  /// No description provided for @ruleContains.
  ///
  /// In en, this message translates to:
  /// **'Contains'**
  String get ruleContains;

  /// No description provided for @ruleRegex.
  ///
  /// In en, this message translates to:
  /// **'Regex'**
  String get ruleRegex;

  /// No description provided for @ruleIgnoreCase.
  ///
  /// In en, this message translates to:
  /// **'Ignore case'**
  String get ruleIgnoreCase;

  /// No description provided for @ruleWhere.
  ///
  /// In en, this message translates to:
  /// **'Where to look'**
  String get ruleWhere;

  /// No description provided for @ruleWhereHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to search everywhere.'**
  String get ruleWhereHint;

  /// No description provided for @ruleWhereUrl.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get ruleWhereUrl;

  /// No description provided for @ruleWhereReqHeader.
  ///
  /// In en, this message translates to:
  /// **'Request headers'**
  String get ruleWhereReqHeader;

  /// No description provided for @ruleWhereReqBody.
  ///
  /// In en, this message translates to:
  /// **'Request body'**
  String get ruleWhereReqBody;

  /// No description provided for @ruleWhereRespHeader.
  ///
  /// In en, this message translates to:
  /// **'Response headers'**
  String get ruleWhereRespHeader;

  /// No description provided for @ruleWhereRespBody.
  ///
  /// In en, this message translates to:
  /// **'Response body'**
  String get ruleWhereRespBody;

  /// No description provided for @ruleHost.
  ///
  /// In en, this message translates to:
  /// **'Host (optional)'**
  String get ruleHost;

  /// No description provided for @ruleMethod.
  ///
  /// In en, this message translates to:
  /// **'Method (optional)'**
  String get ruleMethod;

  /// No description provided for @ruleWhyLabel.
  ///
  /// In en, this message translates to:
  /// **'Why it matters (optional)'**
  String get ruleWhyLabel;

  /// No description provided for @ruleFixLabel.
  ///
  /// In en, this message translates to:
  /// **'How to fix (optional)'**
  String get ruleFixLabel;

  /// No description provided for @ruleDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get ruleDelete;

  /// No description provided for @ruleNeedsPattern.
  ///
  /// In en, this message translates to:
  /// **'A rule needs a title and a pattern'**
  String get ruleNeedsPattern;

  /// No description provided for @regexGroupUnclosed.
  ///
  /// In en, this message translates to:
  /// **'The bracket ( is not closed'**
  String get regexGroupUnclosed;

  /// No description provided for @regexGroupUnopened.
  ///
  /// In en, this message translates to:
  /// **'An extra bracket )'**
  String get regexGroupUnopened;

  /// No description provided for @regexClassUnclosed.
  ///
  /// In en, this message translates to:
  /// **'The bracket [ is not closed'**
  String get regexClassUnclosed;

  /// No description provided for @regexNothingToRepeat.
  ///
  /// In en, this message translates to:
  /// **'Nothing before it to repeat'**
  String get regexNothingToRepeat;

  /// No description provided for @regexLookAround.
  ///
  /// In en, this message translates to:
  /// **'(?=…), (?!…) and (?<=…) are not supported'**
  String get regexLookAround;

  /// No description provided for @regexBackReference.
  ///
  /// In en, this message translates to:
  /// **'References to groups, as \\1, are not supported'**
  String get regexBackReference;

  /// No description provided for @regexEscape.
  ///
  /// In en, this message translates to:
  /// **'Unknown sequence after \\'**
  String get regexEscape;

  /// No description provided for @regexTooBig.
  ///
  /// In en, this message translates to:
  /// **'The pattern is too big'**
  String get regexTooBig;

  /// No description provided for @regexBad.
  ///
  /// In en, this message translates to:
  /// **'A mistake in the regex: {reason}'**
  String regexBad(String reason);

  /// No description provided for @regexAt.
  ///
  /// In en, this message translates to:
  /// **'{what}, character {n}'**
  String regexAt(String what, int n);

  /// No description provided for @rulesMine.
  ///
  /// In en, this message translates to:
  /// **'My rules'**
  String get rulesMine;

  /// No description provided for @rulesOnN.
  ///
  /// In en, this message translates to:
  /// **'On ({n})'**
  String rulesOnN(int n);

  /// No description provided for @rulesOffN.
  ///
  /// In en, this message translates to:
  /// **'Off ({n})'**
  String rulesOffN(int n);

  /// No description provided for @rulesCount.
  ///
  /// In en, this message translates to:
  /// **'{on} of {n} on'**
  String rulesCount(int on, int n);

  /// No description provided for @rulesShown.
  ///
  /// In en, this message translates to:
  /// **'{n} of {all}'**
  String rulesShown(int n, int all);

  /// No description provided for @rulesMoreN.
  ///
  /// In en, this message translates to:
  /// **'Show more ({n})'**
  String rulesMoreN(int n);

  /// No description provided for @rulesSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get rulesSort;

  /// No description provided for @rulesSortId.
  ///
  /// In en, this message translates to:
  /// **'By number'**
  String get rulesSortId;

  /// No description provided for @rulesSortName.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get rulesSortName;

  /// No description provided for @rulesSortLevel.
  ///
  /// In en, this message translates to:
  /// **'High level first'**
  String get rulesSortLevel;

  /// No description provided for @ruleBasedOn.
  ///
  /// In en, this message translates to:
  /// **'Based on {id}'**
  String ruleBasedOn(String id);

  /// No description provided for @ruleBasedOnText.
  ///
  /// In en, this message translates to:
  /// **'The check is the same as in the built-in rule, conditions included. The title, level, host, method and the lists below are yours.'**
  String get ruleBasedOnText;

  /// No description provided for @ruleWordsHint.
  ///
  /// In en, this message translates to:
  /// **'Separated by commas. Empty: as in the built-in rule.'**
  String get ruleWordsHint;

  /// No description provided for @ruleNeedsTitle.
  ///
  /// In en, this message translates to:
  /// **'A rule needs a title'**
  String get ruleNeedsTitle;

  /// No description provided for @ruleBuiltinOn.
  ///
  /// In en, this message translates to:
  /// **'{id} is still on and will find the same'**
  String ruleBuiltinOn(String id);

  /// No description provided for @ruleTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get ruleTurnOff;

  /// No description provided for @rulesImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get rulesImport;

  /// No description provided for @rulesExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get rulesExport;

  /// No description provided for @rulesBadFile.
  ///
  /// In en, this message translates to:
  /// **'That file is not a rules list'**
  String get rulesBadFile;

  /// No description provided for @settingsRules.
  ///
  /// In en, this message translates to:
  /// **'Security rules'**
  String get settingsRules;

  /// No description provided for @settingsRulesText.
  ///
  /// In en, this message translates to:
  /// **'Your own and community rules for the traffic check'**
  String get settingsRulesText;

  /// No description provided for @rulesImported.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No new rules} one{{n} rule added} other{{n} rules added}}'**
  String rulesImported(int n);

  /// No description provided for @fdCleartextFix.
  ///
  /// In en, this message translates to:
  /// **'Move to HTTPS and turn off plain HTTP in the app.'**
  String get fdCleartextFix;

  /// No description provided for @fdJwtUnsigned.
  ///
  /// In en, this message translates to:
  /// **'Token without a signature'**
  String get fdJwtUnsigned;

  /// No description provided for @fdJwtGuessable.
  ///
  /// In en, this message translates to:
  /// **'Token with a guessable key: {key}'**
  String fdJwtGuessable(String key);

  /// No description provided for @fdJwtForgeWhy.
  ///
  /// In en, this message translates to:
  /// **'Anyone can make such a token for any user and sign in with it.'**
  String get fdJwtForgeWhy;

  /// No description provided for @fdJwtForgeFix.
  ///
  /// In en, this message translates to:
  /// **'Sign tokens with a long random key and refuse those without a signature.'**
  String get fdJwtForgeFix;

  /// No description provided for @fdJwtLong.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{The token is valid for {n} day} other{The token is valid for {n} days}}'**
  String fdJwtLong(int n);

  /// No description provided for @fdJwtForever.
  ///
  /// In en, this message translates to:
  /// **'The token never expires'**
  String get fdJwtForever;

  /// No description provided for @fdJwtLongWhy.
  ///
  /// In en, this message translates to:
  /// **'A stolen token goes on working all that time.'**
  String get fdJwtLongWhy;

  /// No description provided for @fdJwtLongFix.
  ///
  /// In en, this message translates to:
  /// **'Issue tokens for minutes or hours and renew them with a refresh token.'**
  String get fdJwtLongFix;

  /// No description provided for @fdPasswordAnswer.
  ///
  /// In en, this message translates to:
  /// **'Password in a response'**
  String get fdPasswordAnswer;

  /// No description provided for @fdPasswordAnswerWhy.
  ///
  /// In en, this message translates to:
  /// **'A password should never come back from the server, not even as a hash: a hash can be cracked.'**
  String get fdPasswordAnswerWhy;

  /// No description provided for @fdPasswordAnswerFix.
  ///
  /// In en, this message translates to:
  /// **'Remove this field from the response.'**
  String get fdPasswordAnswerFix;

  /// No description provided for @fdClientTrusted.
  ///
  /// In en, this message translates to:
  /// **'The app sets “{field}” itself'**
  String fdClientTrusted(String field);

  /// No description provided for @fdClientTrustedWhy.
  ///
  /// In en, this message translates to:
  /// **'If the server believes it, anyone can put in their own value. Change it in the request and see what the server does.'**
  String get fdClientTrustedWhy;

  /// No description provided for @fdClientTrustedFix.
  ///
  /// In en, this message translates to:
  /// **'Work the value out on the server and ignore the one that came.'**
  String get fdClientTrustedFix;

  /// No description provided for @fdObjectId.
  ///
  /// In en, this message translates to:
  /// **'Access by number: {name}'**
  String fdObjectId(String name);

  /// No description provided for @fdObjectIdWhy.
  ///
  /// In en, this message translates to:
  /// **'If the server does not check the owner, another number opens someone else\'s data. Try it with two accounts of your own.'**
  String get fdObjectIdWhy;

  /// No description provided for @fdObjectIdFix.
  ///
  /// In en, this message translates to:
  /// **'Check on the server that the record belongs to the user.'**
  String get fdObjectIdFix;

  /// No description provided for @fdSharedLogin.
  ///
  /// In en, this message translates to:
  /// **'One login for every user: {login}'**
  String fdSharedLogin(String login);

  /// No description provided for @fdSharedLoginWhy.
  ///
  /// In en, this message translates to:
  /// **'The app signs in as itself. Anyone can take this password out of the app and use the server in its name.'**
  String get fdSharedLoginWhy;

  /// No description provided for @fdSharedLoginFix.
  ///
  /// In en, this message translates to:
  /// **'Remove the password from the app, change it on the server and give access to each user separately.'**
  String get fdSharedLoginFix;

  /// No description provided for @fdUrlPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number in the URL'**
  String get fdUrlPhone;

  /// No description provided for @fdUrlEmail.
  ///
  /// In en, this message translates to:
  /// **'Email address in the URL'**
  String get fdUrlEmail;

  /// No description provided for @fdUrlPersonWhy.
  ///
  /// In en, this message translates to:
  /// **'URLs stay in the logs of servers and proxies, and another number or address is easy to put in. Check what the server answers to it, with two accounts of your own.'**
  String get fdUrlPersonWhy;

  /// No description provided for @fdUrlPersonFix.
  ///
  /// In en, this message translates to:
  /// **'Send it in the request body and check on the server who is asking.'**
  String get fdUrlPersonFix;

  /// No description provided for @fdLookupPhone.
  ///
  /// In en, this message translates to:
  /// **'A person is looked up by phone number'**
  String get fdLookupPhone;

  /// No description provided for @fdLookupEmail.
  ///
  /// In en, this message translates to:
  /// **'A person is looked up by email'**
  String get fdLookupEmail;

  /// No description provided for @fdLookupWhy.
  ///
  /// In en, this message translates to:
  /// **'If the server answers for any number or address, other people\'s data can be collected by trying them. Try it with two accounts of your own.'**
  String get fdLookupWhy;

  /// No description provided for @fdLookupFix.
  ///
  /// In en, this message translates to:
  /// **'Return only the data of the user who is signed in.'**
  String get fdLookupFix;

  /// No description provided for @fdServerError.
  ///
  /// In en, this message translates to:
  /// **'The error gives away inner details: {what}'**
  String fdServerError(String what);

  /// No description provided for @fdServerErrorWhy.
  ///
  /// In en, this message translates to:
  /// **'It shows how the code and the database are built, which makes an attack easier.'**
  String get fdServerErrorWhy;

  /// No description provided for @fdServerErrorFix.
  ///
  /// In en, this message translates to:
  /// **'Answer with a general message and keep the details in the server log.'**
  String get fdServerErrorFix;

  /// No description provided for @fdDatabase.
  ///
  /// In en, this message translates to:
  /// **'Database address with its password'**
  String get fdDatabase;

  /// No description provided for @fdDatabaseWhy.
  ///
  /// In en, this message translates to:
  /// **'Anyone who sees it can sign in to the database and read or change everything in it, if the database is open to the internet.'**
  String get fdDatabaseWhy;

  /// No description provided for @fdDatabaseFix.
  ///
  /// In en, this message translates to:
  /// **'Change the password, keep the address on the server only and close the database to outside connections.'**
  String get fdDatabaseFix;

  /// No description provided for @fdServerFile.
  ///
  /// In en, this message translates to:
  /// **'The server gives out its own file: {what}'**
  String fdServerFile(String what);

  /// No description provided for @fdServerFileWhy.
  ///
  /// In en, this message translates to:
  /// **'Files of the server are not meant for users. One such file often means that others can be read too, passwords included.'**
  String get fdServerFileWhy;

  /// No description provided for @fdServerFileFix.
  ///
  /// In en, this message translates to:
  /// **'Do not build file paths from what the app sends, and check that code is run, not sent as text.'**
  String get fdServerFileFix;

  /// No description provided for @fdJavaObject.
  ///
  /// In en, this message translates to:
  /// **'The app sends a Java object'**
  String get fdJavaObject;

  /// No description provided for @fdJavaObjectWhy.
  ///
  /// In en, this message translates to:
  /// **'If the server unpacks it without a check, a changed object can make it run someone else\'s code.'**
  String get fdJavaObjectWhy;

  /// No description provided for @fdJavaObjectFix.
  ///
  /// In en, this message translates to:
  /// **'Send plain data, such as JSON. If Java objects are needed, allow only known classes.'**
  String get fdJavaObjectFix;

  /// No description provided for @fdInternal.
  ///
  /// In en, this message translates to:
  /// **'Internal address in a response'**
  String get fdInternal;

  /// No description provided for @fdInternalWhy.
  ///
  /// In en, this message translates to:
  /// **'It shows how the network behind the server is built.'**
  String get fdInternalWhy;

  /// No description provided for @fdInternalFix.
  ///
  /// In en, this message translates to:
  /// **'Give out public addresses only.'**
  String get fdInternalFix;

  /// No description provided for @fdVersion.
  ///
  /// In en, this message translates to:
  /// **'The server tells its version: {version}'**
  String fdVersion(String version);

  /// No description provided for @fdVersionWhy.
  ///
  /// In en, this message translates to:
  /// **'Known holes of that version are easy to look up.'**
  String get fdVersionWhy;

  /// No description provided for @fdVersionFix.
  ///
  /// In en, this message translates to:
  /// **'Hide the version in the server settings.'**
  String get fdVersionFix;

  /// No description provided for @fdCard.
  ///
  /// In en, this message translates to:
  /// **'Full card number in a response'**
  String get fdCard;

  /// No description provided for @fdCardWhy.
  ///
  /// In en, this message translates to:
  /// **'Whoever gets the response gets the card number.'**
  String get fdCardWhy;

  /// No description provided for @fdCardFix.
  ///
  /// In en, this message translates to:
  /// **'Send only the last four digits.'**
  String get fdCardFix;

  /// No description provided for @fdTrackerEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail address goes to analytics'**
  String get fdTrackerEmail;

  /// No description provided for @fdTrackerPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number goes to analytics'**
  String get fdTrackerPhone;

  /// No description provided for @fdTrackerLocation.
  ///
  /// In en, this message translates to:
  /// **'Location goes to analytics'**
  String get fdTrackerLocation;

  /// No description provided for @fdTrackerIban.
  ///
  /// In en, this message translates to:
  /// **'Bank account number goes to analytics'**
  String get fdTrackerIban;

  /// No description provided for @fdTrackerWhy.
  ///
  /// In en, this message translates to:
  /// **'Another company gets the user\'s personal data, often without them knowing.'**
  String get fdTrackerWhy;

  /// No description provided for @fdTrackerFix.
  ///
  /// In en, this message translates to:
  /// **'Leave it out or send a random identifier instead.'**
  String get fdTrackerFix;

  /// No description provided for @steps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get steps;

  /// No description provided for @stepsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No steps yet'**
  String get stepsEmptyTitle;

  /// No description provided for @stepsEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Turn on the pictures of the screen on the overview, press Start and use the app. Each step shows the screen and the requests of that moment.'**
  String get stepsEmptyText;

  /// No description provided for @stepN.
  ///
  /// In en, this message translates to:
  /// **'Step {n}'**
  String stepN(int n);

  /// No description provided for @stepRequestsN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} request} other{{n} requests}}'**
  String stepRequestsN(int n);

  /// No description provided for @stepBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get stepBefore;

  /// No description provided for @stepAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get stepAfter;

  /// No description provided for @stepBackgroundN.
  ///
  /// In en, this message translates to:
  /// **'In the background: {n}'**
  String stepBackgroundN(int n);

  /// No description provided for @stepMoreN.
  ///
  /// In en, this message translates to:
  /// **'{n} more'**
  String stepMoreN(int n);

  /// No description provided for @pictureProtected.
  ///
  /// In en, this message translates to:
  /// **'The app does not let this screen be filmed'**
  String get pictureProtected;

  /// No description provided for @pictureHidden.
  ///
  /// In en, this message translates to:
  /// **'The app was not on the screen'**
  String get pictureHidden;

  /// No description provided for @pictureStopped.
  ///
  /// In en, this message translates to:
  /// **'The filming had ended'**
  String get pictureStopped;

  /// No description provided for @pictureGone.
  ///
  /// In en, this message translates to:
  /// **'Deleted to free up space'**
  String get pictureGone;

  /// No description provided for @filmScreen.
  ///
  /// In en, this message translates to:
  /// **'Pictures of the screen'**
  String get filmScreen;

  /// No description provided for @filmTitle.
  ///
  /// In en, this message translates to:
  /// **'What was on the screen?'**
  String get filmTitle;

  /// No description provided for @filmText.
  ///
  /// In en, this message translates to:
  /// **'When the app sends requests, HttpSapsan takes a picture of the screen before them and after the answers. The pictures stay on this phone.'**
  String get filmText;

  /// No description provided for @filmOneApp.
  ///
  /// In en, this message translates to:
  /// **'Android will ask what to share. Choose one app: then no notifications or other apps get into the pictures.'**
  String get filmOneApp;

  /// No description provided for @filmWhole.
  ///
  /// In en, this message translates to:
  /// **'The whole screen is filmed, with notifications and other apps. The floating window does not appear meanwhile.'**
  String get filmWhole;

  /// No description provided for @filmEnded.
  ///
  /// In en, this message translates to:
  /// **'The filming has ended, the capture goes on. Turn it on again for more pictures.'**
  String get filmEnded;

  /// No description provided for @filmContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get filmContinue;

  /// No description provided for @stepOnScreen.
  ///
  /// In en, this message translates to:
  /// **'What was on the screen'**
  String get stepOnScreen;

  /// No description provided for @stepsSelectedN.
  ///
  /// In en, this message translates to:
  /// **'Selected: {n}'**
  String stepsSelectedN(int n);

  /// No description provided for @stepsSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get stepsSelectAll;

  /// No description provided for @stepsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Delete {n} step?} other{Delete {n} steps?}}'**
  String stepsDeleteTitle(int n);

  /// No description provided for @stepsDeleteText.
  ///
  /// In en, this message translates to:
  /// **'The pictures are deleted too. The requests stay in the list.'**
  String get stepsDeleteText;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get report;

  /// No description provided for @reportReview.
  ///
  /// In en, this message translates to:
  /// **'Everything on these pictures gets into the report. Paint over what others should not see, or take the picture out.'**
  String get reportReview;

  /// No description provided for @reportHide.
  ///
  /// In en, this message translates to:
  /// **'Hide tokens and passwords'**
  String get reportHide;

  /// No description provided for @reportHideOn.
  ///
  /// In en, this message translates to:
  /// **'Names, addresses and other personal data in the requests stay as they are.'**
  String get reportHideOn;

  /// No description provided for @reportHideOff.
  ///
  /// In en, this message translates to:
  /// **'Whoever opens the report will see the tokens and passwords and may get into the account.'**
  String get reportHideOff;

  /// No description provided for @reportBodies.
  ///
  /// In en, this message translates to:
  /// **'Bodies of requests and responses'**
  String get reportBodies;

  /// No description provided for @reportPaint.
  ///
  /// In en, this message translates to:
  /// **'Paint over'**
  String get reportPaint;

  /// No description provided for @reportPaintHint.
  ///
  /// In en, this message translates to:
  /// **'Draw a rectangle over what others should not see. Move and zoom with two fingers.'**
  String get reportPaintHint;

  /// No description provided for @reportTakeOut.
  ///
  /// In en, this message translates to:
  /// **'Take the picture out'**
  String get reportTakeOut;

  /// No description provided for @reportPutBack.
  ///
  /// In en, this message translates to:
  /// **'Put back'**
  String get reportPutBack;

  /// No description provided for @reportTakenOut.
  ///
  /// In en, this message translates to:
  /// **'The picture was taken out'**
  String get reportTakenOut;

  /// No description provided for @reportSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get reportSave;

  /// No description provided for @reportShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get reportShare;

  /// No description provided for @reportHidden.
  ///
  /// In en, this message translates to:
  /// **'hidden'**
  String get reportHidden;

  /// No description provided for @reportCut.
  ///
  /// In en, this message translates to:
  /// **'Only the beginning is shown, {size} in all'**
  String reportCut(String size);

  /// No description provided for @reportNoteHidden.
  ///
  /// In en, this message translates to:
  /// **'Tokens, passwords and cookies are hidden. The same number stands for the same value.'**
  String get reportNoteHidden;

  /// No description provided for @reportNoteTime.
  ///
  /// In en, this message translates to:
  /// **'The pictures and the requests are matched by time only: it is not certain that this very screen sent them.'**
  String get reportNoteTime;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'id',
    'pl',
    'pt',
    'ru',
    'tr',
    'uk',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return StringsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return StringsDe();
    case 'en':
      return StringsEn();
    case 'es':
      return StringsEs();
    case 'fr':
      return StringsFr();
    case 'id':
      return StringsId();
    case 'pl':
      return StringsPl();
    case 'pt':
      return StringsPt();
    case 'ru':
      return StringsRu();
    case 'tr':
      return StringsTr();
    case 'uk':
      return StringsUk();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
