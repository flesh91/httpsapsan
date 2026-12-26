import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show AnyhowException;

import 'l10n.dart';

/// A size for the interface, in the language of [t]: "1.5 KB" in English, "1,5 ko" in French.
String formatSize(int bytes) {
  if (bytes < 1024) return '${t.count(bytes)} ${t.unitB}';
  if (bytes < 1024 * 1024) return '${t.decimal(bytes / 1024, 1)} ${t.unitKB}';
  return '${t.decimal(bytes / 1024 / 1024, 1)} ${t.unitMB}';
}

/// A duration for the interface, in the language of [t]: "250 ms", "1.5 s"; "1,5 с" in Ukrainian.
String formatDuration(int? ms) {
  if (ms == null) return '';
  if (ms < 1000) return '${t.count(ms)} ${t.unitMs}';
  return '${t.decimal(ms / 1000, 1)} ${t.unitS}';
}

String formatTime(int ms) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}.${t.millisecond.toString().padLeft(3, '0')}';
}

/// [path] with places to break a long part of it: after a dot or a dash and between the words of
/// "GetUserHistory", and anywhere in a part that has none. A line breaks after a slash only, so
/// without them a part that does not fit goes to the next line whole and leaves "/" alone.
String breakable(String path) => path.replaceAllMapped(RegExp(r'[^/?&=]{13,}'), (m) {
      final part = m[0]!.replaceAllMapped(_wordEnd, (_) => '\u200B');
      return part.replaceAllMapped(RegExp('[^\u200B]{17,}'), (w) => w[0]!.characters.join('\u200B'));
    });

final _wordEnd = RegExp(r'(?<=[._\-])(?=[^._\-])|(?<=[a-z0-9])(?<!%[0-9A-Fa-f])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])');

/// The message of an error the core answered with, in its English words.
String coreErrorText(Object e) {
  final s = switch (e) {
    AnyhowException() => e.message,
    PlatformException() => e.message ?? e.code,
    _ => '$e',
  };
  // A backtrace may follow the message.
  final cut = s.indexOf('\n\n');
  return (cut > 0 ? s.substring(0, cut) : s).trim();
}
