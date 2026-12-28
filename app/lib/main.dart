import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'capture.dart';
import 'host.dart';
import 'l10n.dart';
import 'theme.dart';
import 'screens/home.dart';
import 'widgets/pip_view.dart';
import 'widgets/screens_watch.dart';
import 'src/rust/frb_generated.dart';

final capture = CaptureController();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();
  // Before the first frame: it is in the language and the theme picked. Never a reason not to start.
  try {
    await capture.loadSettings(await Host.filesDir());
  } catch (_) {}
  setLanguage(capture.settings.language);
  themeChoice.value = ThemeChoice.of(capture.settings.theme);
  blurOn.value = capture.settings.blur;
  // The app draws under the system's bars on every Android, not only from 15 on.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  WidgetsBinding.instance.addObserver(_PhoneLanguage());
  LicenseRegistry.addLicense(_thirdPartyLicences);
  runApp(const HttpSapsanApp());
  await capture.init();
}

/// With the language "as on the phone", follows a change of the phone's languages (or of this
/// app's language in Android 13+ settings) while the app runs, and of its light and dark.
class _PhoneLanguage with WidgetsBindingObserver {
  @override
  void didChangeLocales(List<Locale>? locales) {
    if (capture.settings.language != 'system') return;
    setLanguage('system');
    Host.setLanguage('system');
  }

  /// The web page follows the phone's light and dark too.
  @override
  void didChangePlatformBrightness() => unawaited(capture.tellLook());
}

class HttpSapsanApp extends StatelessWidget {
  const HttpSapsanApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        // Rebuilds everything when the language or the theme changes in Settings.
        listenable: Listenable.merge([languageChanged, themeChoice]),
        builder: (context, _) => MaterialApp(
          title: 'HttpSapsan',
          theme: appTheme(Brightness.light),
          darkTheme: lookTheme(themeChoice.value.whenDark),
          themeMode: themeChoice.value.mode,
          locale: t.locale,
          supportedLocales: [for (final l in appLanguages) T.of(l).locale],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const HomeScreen(),
          navigatorObservers: [screensWatch],
          // In picture-in-picture the window shows the compact view, whichever
          // screen was open when the app was left.
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            // For the screens without an app bar.
            value: systemBars(Theme.of(context).brightness),
            child: ListenableBuilder(
              listenable: capture,
              builder: (context, _) => UnderPip(
                window: capture.pip
                    ? PipView(flows: capture.visible, live: capture.running, held: capture.holdsInNotifications ? const [] : capture.interceptState?.held ?? const [])
                    : null,
                child: ButtonsPlate(child: child!),
              ),
            ),
          ),
          debugShowCheckedModeBanner: false,
        ),
      );
}

/// The licences of the native code HttpSapsan ships (the Rust core's crates) and of its fonts, from
/// assets/licenses (scripts/gen-notices.py writes them). Flutter adds the Dart packages' licences by itself.
Stream<LicenseEntry> _thirdPartyLicences() async* {
  final text = await rootBundle.loadString('assets/licenses/third_party.txt');
  for (final block in text.split('\n=====\n')) {
    final cut = block.indexOf('\n---\n');
    if (!block.startsWith('PACKAGES: ') || cut < 0) continue;
    final packages = block.substring('PACKAGES: '.length, cut).split(', ');
    yield LicenseEntryWithLineBreaks(packages, block.substring(cut + 5));
  }
}
