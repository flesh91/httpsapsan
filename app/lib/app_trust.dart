/// Whether an app accepts a certificate the user installed, as Android reads it from the app's APK
/// (UserCaTrust.kt). Kept free of Flutter and the host channel, so it can be tested on its own.
library;

enum AppTrust {
  /// Its settings allow user certificates: its requests can be decrypted.
  yes,

  /// Only for some hosts.
  part,

  /// Only the system's certificates: hosts, sizes and timing are all there is to see.
  no,

  /// It checks certificates in its own way (Firefox, Flutter apps): only trying tells.
  maybe,
}

/// What is told ahead of an app: [hosts] are those it accepts the certificate for, with [trust]
/// [AppTrust.part].
typedef AppForecast = ({AppTrust trust, List<String> hosts});

/// Reads the host's answer: "yes", "no", "maybe" or "own", then "+host" or "-host" for hosts with a rule
/// of their own. Null when the app could not be read.
AppForecast? parseForecast(String text) {
  final words = text.split(' ').where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return null;
  final hosts = [for (final w in words.skip(1)) if (w.startsWith('+')) w.substring(1)];
  return switch (words.first) {
    'yes' => (trust: AppTrust.yes, hosts: const []),
    'maybe' => (trust: AppTrust.maybe, hosts: const []),
    // The build carries the HttpSapsan certificate itself.
    'own' => (trust: AppTrust.yes, hosts: const []),
    'no' => (trust: hosts.isEmpty ? AppTrust.no : AppTrust.part, hosts: hosts),
    _ => null,
  };
}
