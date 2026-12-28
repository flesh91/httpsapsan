import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// HttpSapsan design tokens, from the "Falcon Telemetry" design system
/// (docs/design/stitch-v2/.../httpsapsan_design_system.md). Dark is the main theme.
abstract final class Brand {
  static const deepNavy = Color(0xFF071426);

  /// A shade darker than the logo's blue (087BDF): white text on it has the contrast of WCAG AA.
  static const cyberBlue = Color(0xFF0877D7);

  /// The blue of words and small icons on the dark surfaces, where [cyberBlue] is too dark to read.
  static const skyBlue = Color(0xFF4FA8FF);
  static const electricCyan = Color(0xFF00C8F0);
  static const iceWhite = Color(0xFFE8F0FA);
}

/// How the app looks: the theme's sets of colours.
enum Look {
  light,

  /// Navy and blue, the main one.
  dark,

  /// Dark in neutral greys with olive and cream.
  warm,

  /// The Dracula palette: violet, pink and green on a dark blue grey.
  dracula;

  bool get isDark => this != light;

  /// The falcon and the name are blue and white in the first two, and in the theme's own colours in the others.
  bool get ownBrand => this == warm || this == dracula;
}

/// What is picked in Settings, kept there by its name. With [system] the phone says light or dark.
enum ThemeChoice {
  system,
  light,
  dark,
  warm,
  dracula;

  static ThemeChoice of(String name) => values.asNameMap()[name] ?? system;

  ThemeMode get mode => switch (this) {
    system => ThemeMode.system,
    light => ThemeMode.light,
    dark || warm || dracula => ThemeMode.dark,
  };

  /// The look for when it is dark.
  Look get whenDark => switch (this) {
    warm => Look.warm,
    dracula => Look.dracula,
    _ => Look.dark,
  };

  /// The look now, on a phone that is [phone].
  Look now(Brightness phone) => switch (this) {
    system => phone == Brightness.dark ? Look.dark : Look.light,
    light => Look.light,
    dark => Look.dark,
    warm => Look.warm,
    dracula => Look.dracula,
  };
}

/// Changes when another theme is picked, so the app can rebuild.
final themeChoice = ValueNotifier<ThemeChoice>(ThemeChoice.system);

/// The page is out of focus where it runs under a bar. The dearest thing the app paints: a phone too
/// slow for it can do without (Settings).
final blurOn = ValueNotifier<bool>(true);

extension ThemeLook on ThemeData {
  Look get look => extension<AppTones>()?.look ?? (brightness == Brightness.dark ? Look.dark : Look.light);
}

/// Corner radii: badges 4, small controls 6, inputs and chips 8, cards and code 12,
/// sheets and the action dock 16.
abstract final class Radii {
  static const xs = 4.0;
  static const sm = 6.0;
  static const base = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
}

/// The spacing steps used across the app: gaps and padding keep to this small scale so screens line
/// up the same way. Off-scale values are only for fine typographic nudges.
abstract final class Insets {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
}

/// A badge colour pair: background and text.
class Tone {
  const Tone(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

/// Colours of HTTP methods and status classes, per theme. Badges use [Tone]s; bars, icons
/// and dots use the strong colours.
class AppTones extends ThemeExtension<AppTones> {
  const AppTones({
    required this.look,
    required this.get,
    required this.post,
    required this.put,
    required this.patch,
    required this.delete,
    required this.otherMethod,
    required this.success,
    required this.info,
    required this.warning,
    required this.danger,
    required this.neutral,
    required this.fail,
    required this.suspicious,
    required this.successStrong,
    required this.infoStrong,
    required this.warningStrong,
    required this.dangerStrong,
    required this.neutralStrong,
    required this.failStrong,
    required this.suspiciousStrong,
    required this.act,
  });

  final Look look;
  final Tone get, post, put, patch, delete, otherMethod;
  final Tone success, warning, danger, neutral;

  /// The redirect blue (3xx): informational, kept apart from the amber of [warning].
  final Tone info;

  /// A failed request with no response (the "error" class): a red redder than [danger]'s 5xx, so
  /// it reads as the worst of the classes.
  final Tone fail;

  /// Worth a look but not an error: a violet (mauve in the warm theme) kept apart from the amber of
  /// [warning], for the flagged routes and findings.
  final Tone suspicious;
  final Color successStrong, infoStrong, warningStrong, dangerStrong, neutralStrong, failStrong;
  final Color suspiciousStrong;

  /// What stops or deletes: a red with some blue in it, which suits the navy and the pale blue
  /// around it better than the orange red of the errors.
  final Tone act;

  /// The design system's own values.
  static const dark = AppTones(
    look: Look.dark,
    get: Tone(Color(0xFF0A2A4A), Color(0xFF60B2FF)),
    post: Tone(Color(0xFF0C3328), Color(0xFF4ADE80)),
    put: Tone(Color(0xFF382508), Color(0xFFFBBF24)),
    patch: Tone(Color(0xFF2D1E45), Color(0xFFC084FC)),
    delete: Tone(Color(0xFF421319), Color(0xFFF87171)),
    otherMethod: Tone(Color(0xFF1E2A3D), Color(0xFFA8B8CE)),
    success: Tone(Color(0xFF0F3823), Color(0xFF86EFAC)),
    info: Tone(Color(0xFF0A2A4A), Color(0xFF60B2FF)),
    warning: Tone(Color(0xFF3B2305), Color(0xFFFCD34D)),
    danger: Tone(Color(0xFF451217), Color(0xFFFCA5A5)),
    neutral: Tone(Color(0xFF1E2A3D), Color(0xFFA8B8CE)),
    fail: Tone(Color(0xFF4A1113), Color(0xFFFF6B6B)),
    suspicious: Tone(Color(0xFF26274D), Color(0xFFA6AAFF)),
    successStrong: Color(0xFF22C55E),
    infoStrong: Color(0xFF3B82F6),
    warningStrong: Color(0xFFF59E0B),
    dangerStrong: Color(0xFFEF4444),
    neutralStrong: Color(0xFF64748B),
    failStrong: Color(0xFFFF4D4D),
    suspiciousStrong: Color(0xFF8188F5),
    act: Tone(Color(0xFFB4304A), Colors.white),
  );

  /// The design system gives the light theme no method colours, so these keep the dark
  /// theme's hues as light backgrounds with dark text.
  static const light = AppTones(
    look: Look.light,
    get: Tone(Color(0xFFDCEBFF), Color(0xFF0B5CAD)),
    post: Tone(Color(0xFFDCF5E6), Color(0xFF147739)),
    put: Tone(Color(0xFFFDF0D5), Color(0xFF945A06)),
    patch: Tone(Color(0xFFF1E6FD), Color(0xFF7E22CE)),
    delete: Tone(Color(0xFFFFDAD6), Color(0xFFB91C1C)),
    otherMethod: Tone(Color(0xFFE7EEFF), Color(0xFF414753)),
    success: Tone(Color(0xFFDCF5E6), Color(0xFF166534)),
    info: Tone(Color(0xFFDCEBFF), Color(0xFF0B5CAD)),
    warning: Tone(Color(0xFFFDF0D5), Color(0xFF92400E)),
    danger: Tone(Color(0xFFFFDAD6), Color(0xFF93000A)),
    neutral: Tone(Color(0xFFE7EEFF), Color(0xFF414753)),
    fail: Tone(Color(0xFFFFD3CD), Color(0xFF8A0008)),
    suspicious: Tone(Color(0xFFE4E6FF), Color(0xFF4A4BC0)),
    successStrong: Color(0xFF159845),
    infoStrong: Color(0xFF2563EB),
    warningStrong: Color(0xFFC76D06),
    dangerStrong: Color(0xFFDC2626),
    neutralStrong: Color(0xFF717784),
    failStrong: Color(0xFFC81E1E),
    suspiciousStrong: Color(0xFF5A5BD6),
    act: Tone(Color(0xFFC2334D), Colors.white),
  );

  /// The same roles for the warm theme, in the earthy colours of its olive: sage, gold and terracotta.
  /// Its warning is terracotta, so intercept's shield is not taken for a link.
  static const warm = AppTones(
    look: Look.warm,
    get: Tone(Color(0xFF363A28), Color(0xFFB4BF85)),
    post: Tone(Color(0xFF25392F), Color(0xFF86C09B)),
    put: Tone(Color(0xFF3F351C), Color(0xFFD9B766)),
    patch: Tone(Color(0xFF3B2F38), Color(0xFFCDA5BE)),
    delete: Tone(Color(0xFF47271F), Color(0xFFE59A80)),
    otherMethod: Tone(Color(0xFF383836), Color(0xFFBDBDAE)),
    success: Tone(Color(0xFF263A2A), Color(0xFF9CC79C)),
    info: Tone(Color(0xFF2A3640), Color(0xFF93B4C4)),
    warning: Tone(Color(0xFF442C1B), Color(0xFFE0A070)),
    danger: Tone(Color(0xFF4A251E), Color(0xFFEDA892)),
    neutral: Tone(Color(0xFF383836), Color(0xFFBDBDAE)),
    fail: Tone(Color(0xFF4A1E16), Color(0xFFEF8A70)),
    suspicious: Tone(Color(0xFF3E2E3A), Color(0xFFC79AB4)),
    successStrong: Color(0xFF74A574),
    infoStrong: Color(0xFF6E9BB0),
    warningStrong: Color(0xFFD4834B),
    dangerStrong: Color(0xFFD96C52),
    neutralStrong: Color(0xFF85857A),
    failStrong: Color(0xFFD9623E),
    suspiciousStrong: Color(0xFFB77E9E),
    act: Tone(Color(0xFFA5443A), Colors.white),
  );

  /// The same roles in the colours of Dracula (draculatheme.com). Its red and its comments are lighter in
  /// words: the originals are too dark to read there.
  static const dracula = AppTones(
    look: Look.dracula,
    get: Tone(Color(0xFF26414D), Color(0xFF8BE9FD)),
    post: Tone(Color(0xFF234534), Color(0xFF50FA7B)),
    put: Tone(Color(0xFF45472F), Color(0xFFF1FA8C)),
    patch: Tone(Color(0xFF3F3659), Color(0xFFC9A6FA)),
    delete: Tone(Color(0xFF4E2B37), Color(0xFFFF9494)),
    otherMethod: Tone(Color(0xFF3C3F51), Color(0xFFC3C7DC)),
    success: Tone(Color(0xFF234534), Color(0xFF50FA7B)),
    info: Tone(Color(0xFF26414D), Color(0xFF8BE9FD)),
    warning: Tone(Color(0xFF4B3A2C), Color(0xFFFFB86C)),
    danger: Tone(Color(0xFF4E2B37), Color(0xFFFF9494)),
    neutral: Tone(Color(0xFF3C3F51), Color(0xFFC3C7DC)),
    fail: Tone(Color(0xFF4E2330), Color(0xFFFF8484)),
    suspicious: Tone(Color(0xFF2E3357), Color(0xFF8AA0FF)),
    successStrong: Color(0xFF3FD467),
    infoStrong: Color(0xFF66D9EF),
    warningStrong: Color(0xFFFFB86C),
    dangerStrong: Color(0xFFFF5555),
    neutralStrong: Color(0xFF8A94BE),
    failStrong: Color(0xFFFF4D4D),
    suspiciousStrong: Color(0xFF7B8CF0),
    act: Tone(Color(0xFFBF3A50), Colors.white),
  );

  static AppTones of(Look look) => switch (look) {
    Look.light => light,
    Look.dark => dark,
    Look.warm => warm,
    Look.dracula => dracula,
  };

  @override
  AppTones copyWith() => this;

  @override
  AppTones lerp(ThemeExtension<AppTones>? other, double t) => other is AppTones && t >= 0.5 ? other : this;
}

AppTones tonesOf(BuildContext context) => AppTones.of(Theme.of(context).look);

Tone methodTone(BuildContext context, String method) {
  final t = tonesOf(context);
  return switch (method.toUpperCase()) {
    'GET' => t.get,
    'POST' => t.post,
    'PUT' => t.put,
    'PATCH' => t.patch,
    'DELETE' => t.delete,
    _ => t.otherMethod,
  };
}

/// The method's text colour, for method names outside a badge.
Color methodColor(BuildContext context, String method) => methodTone(context, method).fg;

/// One colour per status class: 2xx success (green), 3xx info (blue), 4xx warning (amber),
/// 5xx danger (red), a failed request fail (a deeper red). For amber or red that is not a status,
/// use [warnTone]/[dangerTone] instead, so these stay tied to the status.
Tone statusClassTone(BuildContext context, String cls) {
  final t = tonesOf(context);
  return switch (cls) {
    '2xx' => t.success,
    '3xx' => t.info,
    '4xx' => t.warning,
    '5xx' => t.danger,
    'error' => t.fail,
    _ => t.neutral,
  };
}

/// The strong colour of a status class, for bars, icons and dots.
Color statusClassColor(BuildContext context, String cls) {
  final t = tonesOf(context);
  return switch (cls) {
    '2xx' => t.successStrong,
    '3xx' => t.infoStrong,
    '4xx' => t.warningStrong,
    '5xx' => t.dangerStrong,
    'error' => t.failStrong,
    _ => t.neutralStrong,
  };
}

/// Amber for a caution that is not a status (a warning note, a flag). [warnColor] is its strong
/// colour, for icons and dots.
Tone warnTone(BuildContext context) => tonesOf(context).warning;
Color warnColor(BuildContext context) => tonesOf(context).warningStrong;

/// Red for a problem that is not a status (a refusal, a failure). [dangerColor] is its strong colour.
Tone dangerTone(BuildContext context) => tonesOf(context).danger;
Color dangerColor(BuildContext context) => tonesOf(context).dangerStrong;

String statusClassOf(int? status, String state) {
  if (state == 'error') return 'error';
  if (status == null) return '';
  if (status >= 500) return '5xx';
  if (status >= 400) return '4xx';
  if (status >= 300) return '3xx';
  if (status >= 200) return '2xx';
  return '';
}

Tone statusTone(BuildContext context, int? status, String state) => statusClassTone(context, statusClassOf(status, state));

/// The status's text colour, for status codes outside a badge.
Color statusColorOf(BuildContext context, int? status, String state) => statusTone(context, status, state).fg;

/// Colours for text and controls on the header: the colour of the page in the dark themes, white in
/// the light one (as in the design's light screens).
class HeaderColors {
  const HeaderColors(this.fg, this.muted, this.accent);
  final Color fg, muted, accent;

  static const _light = HeaderColors(Color(0xFF0F1C2E), Color(0xFF414753), Color(0xFF005CAB));
  static const _dark = HeaderColors(Brand.iceWhite, Color(0xFF94A3B8), Brand.electricCyan);
  static const _warm = HeaderColors(_warmText, Color(0xFFA6A699), _olive);

  static const _dracula = HeaderColors(_draculaText, Color(0xFFB4B9D2), Color(0xFFFF79C6));

  static HeaderColors of(BuildContext context) => _of(Theme.of(context).look);

  static HeaderColors _of(Look look) => switch (look) {
    Look.light => _light,
    Look.dark => _dark,
    Look.warm => _warm,
    Look.dracula => _dracula,
  };
}

/// The colour of words, links and small icons: the primary colour, lighter in the dark theme, where
/// the one that fills buttons is too dark to read.
Color accentOf(BuildContext context) => _accent(Theme.of(context).look);

Color _accent(Look look) => switch (look) {
  Look.light => _lightScheme.primary,
  Look.dark => Brand.skyBlue,
  Look.warm => _olive,
  Look.dracula => _violet,
};

/// The ground of cards with rows in them, raised over the page.
Color panelColor(BuildContext context) {
  final theme = Theme.of(context);
  return theme.look.isDark ? theme.colorScheme.surfaceContainer : theme.colorScheme.surfaceContainerLowest;
}

/// The system's bars over the app: both clear, so the navigation bar (its three buttons on a
/// Samsung) has the colour of what the app draws under it. Flutter's own styles make it black in
/// both themes, and Android puts a half-clear plate under the buttons unless told not to.
SystemUiOverlayStyle systemBars(Brightness b) => b == Brightness.dark ? _barsOnDark : _barsOnLight;

const _barsOnDark = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);

const _barsOnLight = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarContrastEnforced: false,
);

/// The warm theme's text and its olive, of words and of what is live or open: Miasma of Omarchy, with
/// the olive lighter where the original is too dark to read.
const _warmText = Color(0xFFD2D2C2);
const _olive = Color(0xFFA0AC6B);

/// The text of Dracula and its violet, for words and for what is on.
const _draculaText = Color(0xFFF8F8F2);
const _violet = Color(0xFFBD93F9);

const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Brand.cyberBlue,
  onPrimary: Colors.white,
  primaryContainer: Color(0xFF0B3A6B),
  onPrimaryContainer: Brand.iceWhite,
  secondary: Brand.electricCyan,
  onSecondary: Color(0xFF003642),
  secondaryContainer: Color(0xFF004E5F),
  onSecondaryContainer: Color(0xFFB3EBFF),
  tertiary: Brand.electricCyan,
  onTertiary: Color(0xFF003642),
  error: Color(0xFFFFB4AB),
  onError: Color(0xFF690005),
  errorContainer: Color(0xFF93000A),
  onErrorContainer: Color(0xFFFFDAD6),
  surface: Brand.deepNavy,
  onSurface: Brand.iceWhite,
  surfaceDim: Color(0xFF050E1C),
  surfaceBright: Color(0xFF293549),
  surfaceContainerLowest: Color(0xFF040B16),
  surfaceContainerLow: Color(0xFF0F1C2E),
  surfaceContainer: Color(0xFF142032),
  surfaceContainerHigh: Color(0xFF1E2A3D),
  surfaceContainerHighest: Color(0xFF293549),
  onSurfaceVariant: Color(0xFFA8B8CE),
  outline: Color(0xFF8392A6),
  outlineVariant: Color(0xFF24344D),
  inverseSurface: Brand.iceWhite,
  onInverseSurface: Color(0xFF0F1C2E),
  inversePrimary: Color(0xFF005CAB),
);

const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF005CAB),
  onPrimary: Colors.white,
  primaryContainer: Color(0xFFD6E6FF),
  onPrimaryContainer: Color(0xFF0F1C2E),
  secondary: Color(0xFF00677D),
  onSecondary: Colors.white,
  secondaryContainer: Color(0xFFB3EBFF),
  onSecondaryContainer: Color(0xFF004E5F),
  tertiary: Color(0xFF00677D),
  onTertiary: Colors.white,
  error: Color(0xFFBA1A1A),
  onError: Colors.white,
  errorContainer: Color(0xFFFFDAD6),
  onErrorContainer: Color(0xFF93000A),
  surface: Color(0xFFF9F9FF),
  onSurface: Color(0xFF0F1C2E),
  surfaceContainerLowest: Colors.white,
  surfaceContainerLow: Color(0xFFF0F3FF),
  surfaceContainer: Color(0xFFE7EEFF),
  surfaceContainerHigh: Color(0xFFDEE8FF),
  surfaceContainerHighest: Color(0xFFD7E3FC),
  onSurfaceVariant: Color(0xFF414753),
  outline: Color(0xFF636874),
  outlineVariant: Color(0xFFC0C7D5),
  inverseSurface: Color(0xFF0F1C2E),
  onInverseSurface: Brand.iceWhite,
  inversePrimary: Color(0xFFA6C8FF),
);

const _warmScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF8A965A),
  onPrimary: Color(0xFF12130A),
  primaryContainer: Color(0xFF434A2C),
  onPrimaryContainer: Color(0xFFE4E8CC),
  secondary: _olive,
  onSecondary: Color(0xFF171A0B),
  secondaryContainer: Color(0xFF434A2C),
  onSecondaryContainer: Color(0xFFE4E8CC),
  tertiary: Color(0xFFD0AE60),
  onTertiary: Color(0xFF2B2006),
  error: Color(0xFFEDA08A),
  onError: Color(0xFF4F170A),
  errorContainer: Color(0xFF6E2A1D),
  onErrorContainer: Color(0xFFFFDAD0),
  surface: Color(0xFF1A1A1A),
  onSurface: _warmText,
  surfaceDim: Color(0xFF121212),
  surfaceBright: Color(0xFF444442),
  surfaceContainerLowest: Color(0xFF131313),
  surfaceContainerLow: Color(0xFF222222),
  surfaceContainer: Color(0xFF292929),
  surfaceContainerHigh: Color(0xFF323231),
  surfaceContainerHighest: Color(0xFF3D3D3B),
  onSurfaceVariant: Color(0xFFB2B2A4),
  outline: Color(0xFF9E9E92),
  outlineVariant: Color(0xFF4A4A46),
  inverseSurface: _warmText,
  onInverseSurface: Color(0xFF222222),
  inversePrimary: Color(0xFF5A6433),
);

const _draculaScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: _violet,
  onPrimary: Color(0xFF21222C),
  primaryContainer: Color(0xFF4D4173),
  onPrimaryContainer: _draculaText,
  secondary: Color(0xFFFF79C6),
  onSecondary: Color(0xFF3B1029),
  secondaryContainer: Color(0xFF4D4173),
  onSecondaryContainer: _draculaText,
  tertiary: Color(0xFF8BE9FD),
  onTertiary: Color(0xFF0C333C),
  error: Color(0xFFFF9494),
  onError: Color(0xFF4F0A14),
  errorContainer: Color(0xFF7A2436),
  onErrorContainer: Color(0xFFFFDADC),
  surface: Color(0xFF282A36),
  onSurface: _draculaText,
  surfaceDim: Color(0xFF1C1D26),
  surfaceBright: Color(0xFF4C5066),
  surfaceContainerLowest: Color(0xFF21222C),
  surfaceContainerLow: Color(0xFF2D2F3D),
  surfaceContainer: Color(0xFF323442),
  surfaceContainerHigh: Color(0xFF383B4B),
  surfaceContainerHighest: Color(0xFF44475A),
  onSurfaceVariant: Color(0xFFC3C7DC),
  outline: Color(0xFFB4B9D2),
  outlineVariant: Color(0xFF4A4D62),
  inverseSurface: _draculaText,
  onInverseSurface: Color(0xFF282A36),
  inversePrimary: Color(0xFF6B45B0),
);

/// The light or the main dark theme.
ThemeData appTheme(Brightness b) => lookTheme(b == Brightness.dark ? Look.dark : Look.light);

ThemeData lookTheme(Look look) {
  final dark = look.isDark;
  final scheme = switch (look) {
    Look.light => _lightScheme,
    Look.dark => _darkScheme,
    Look.warm => _warmScheme,
    Look.dracula => _draculaScheme,
  };
  final header = HeaderColors._of(look);
  final outlineVariant = scheme.outlineVariant;
  RoundedRectangleBorder rounded(double r, {bool border = false}) => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(r),
    side: border ? BorderSide(color: outlineVariant) : BorderSide.none,
  );
  final accent = _accent(look);
  return ThemeData(
    colorScheme: scheme,
    // The phone's own font.
    fontFamily: 'Roboto',
    useMaterial3: true,
    visualDensity: VisualDensity.compact,
    scaffoldBackgroundColor: scheme.surface,
    canvasColor: scheme.surface,
    dividerColor: outlineVariant,
    extensions: [AppTones.of(look)],
    // In the dark themes the header is the page's colour, in the light one white; a thin line under it
    // in all of them, as over the bottom bar.
    appBarTheme: dark
        ? AppBarTheme(
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            surfaceTintColor: Colors.transparent,
            systemOverlayStyle: _barsOnDark,
            shape: Border(bottom: BorderSide(color: outlineVariant)),
          )
        : AppBarTheme(
            backgroundColor: scheme.surfaceContainerLowest,
            foregroundColor: scheme.onSurface,
            surfaceTintColor: Colors.transparent,
            systemOverlayStyle: _barsOnLight,
            shape: Border(bottom: BorderSide(color: outlineVariant)),
          ),
    tabBarTheme: TabBarThemeData(
      labelColor: dark ? scheme.onSurface : scheme.primary,
      unselectedLabelColor: dark ? header.muted : scheme.onSurfaceVariant,
      indicatorColor: dark ? header.accent : scheme.primary,
      dividerColor: Colors.transparent,
    ),
    // Tonal surfaces with a thin outline instead of shadows.
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: rounded(Radii.md, border: true),
    ),
    dividerTheme: DividerThemeData(color: outlineVariant, thickness: 1, space: 1),
    chipTheme: ChipThemeData(
      shape: rounded(Radii.base),
      side: BorderSide(color: outlineVariant),
      backgroundColor: scheme.surfaceContainer,
      selectedColor: scheme.primaryContainer,
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: rounded(Radii.base))),
    // The chosen one in the colour of the other controls that are on; Material takes the second colour.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        selectedBackgroundColor: scheme.primaryContainer,
        selectedForegroundColor: scheme.onPrimaryContainer,
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: accent)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        shape: rounded(Radii.base),
        side: BorderSide(color: outlineVariant),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: rounded(Radii.lg, border: true),
    ),
    // In the theme's own colours: Material's default is the inverse (a light bar on the dark theme).
    snackBarTheme: SnackBarThemeData(
      backgroundColor: scheme.surfaceContainerHighest,
      contentTextStyle: TextStyle(color: scheme.onSurface),
      actionTextColor: accent,
      closeIconColor: scheme.onSurfaceVariant,
      behavior: SnackBarBehavior.floating,
      shape: rounded(Radii.md, border: true),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      shape: rounded(Radii.md, border: true),
      // Under the button that opens it, not over it.
      position: PopupMenuPosition.under,
    ),
  );
}
