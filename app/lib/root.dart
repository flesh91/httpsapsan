/// Root access and the decisions that follow from it. Kept free of Flutter and the host channel,
/// so they can be tested on their own.
library;

/// Which build this is (app/android/app/build.gradle.kts): `free` or `play`; empty in tests run
/// without a flavor, which count as the free one. All below are constants of the compiler, so what
/// stands behind them is left out of the other build altogether.
const String _flavor = String.fromEnvironment('FLUTTER_APP_FLAVOR');

/// Whether this build can use root at all: everything but the one for Google Play, which carries no
/// root code (its Kotlin side has an empty stand-in).
const bool rootBuild = _flavor != 'play';

/// Whose the app is.
const String copyrightHolder = 'flesh91';

/// The licence, for the page of licences.
const String openLicence = 'GNU GPL 3.0 · github.com/flesh91/httpsapsan';

/// The page for donations. Null in the build for Google Play, which allows no donation links.
const String? supportUrl = _flavor == 'play' ? null : 'https://donatello.to/flesh91';

/// Whether the app looks for its new versions itself (updates.dart): not in the build for Google
/// Play, where the store does.
const bool updatesBuild = _flavor != 'play';

/// Whether the APK on GitHub is the one to update this app with.
const bool apkUpdates = updatesBuild;

/// Whether HttpSapsan may use root (see RootAccess.kt).
enum RootState {
  /// No su binary was found.
  absent,

  /// su is there, but HttpSapsan has not asked for it yet.
  present,

  /// `su -c id` answered uid 0 after the user asked.
  granted,

  /// Refused, timed out, or su does not work here (emulators, userdebug builds).
  denied;

  static RootState parse(String? name) =>
      RootState.values.firstWhere((s) => s.name == name, orElse: () => RootState.absent);
}

/// Where the CA is trusted, as a key for the core: hosts that rejected the certificate are tried
/// again only when this changes (a new certificate, it went into or out of a store, or Android 17
/// stopped knowing its transparency logs).
String caTrustKey(String subjectHash, {required bool user, required bool system, bool logsMissing = false}) =>
    '$subjectHash:${[if (user) 'user', if (system) 'system', if (logsMissing) 'no-logs'].join(',')}';

/// What the main screen says about the certificate.
enum CertNotice {
  /// In the system store: every app that does not pin is decrypted.
  none,

  /// In no store: nothing is decrypted.
  missing,

  /// In the user store only: browsers and apps that allow it are decrypted, others are not.
  userOnly,
}

CertNotice certNoticeOf({required bool user, required bool system}) =>
    system ? CertNotice.none : (user ? CertNotice.userOnly : CertNotice.missing);
