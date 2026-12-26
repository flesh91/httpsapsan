import 'dart:convert';

import 'package:flutter/material.dart';

import '../curl.dart' show urlVariable;
import '../json_text.dart';
import '../l10n.dart';

/// "Format JSON" over the field of a body; says where the text is no JSON.
class FormatJsonButton extends StatelessWidget {
  const FormatJsonButton({super.key, required this.body, this.onChanged});
  final TextEditingController body;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () {
      if (body.text.trim().isEmpty) return;
      final (:text, :line) = formatJsonBody(body.text);
      if (text != null) {
        if (text != body.text) body.text = text;
        onChanged?.call();
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(t.notJson(line))));
    },
    child: Text(t.formatJson),
  );
}

/// A string without its end goes to the end of the text: every quote in it is not the start of
/// another search then, and a long body takes one pass.
final _stringOrVariable = RegExp('"[^"\\\\]*(?:\\\\[^][^"\\\\]*)*(?:"|\\\\?\$)|${urlVariable.pattern}');

/// [body] formatted, or the line it stops being JSON at. A variable of a collection stands where a
/// value does ({"id": {{userId}}}), so a string stands in for it meanwhile.
({String? text, int line}) formatJsonBody(String body) {
  final names = <String>[];
  var mark = 'variable';
  while (body.contains(mark)) {
    mark += 'x';
  }
  final plain = body.replaceAllMapped(_stringOrVariable, (m) {
    if (m[0]!.startsWith('"')) return m[0]!;
    names.add(m[0]!);
    return '"$mark${names.length - 1}"';
  });
  final text = formatJsonText(plain);
  if (text != null) return (text: text.replaceAllMapped(RegExp('"$mark(\\d+)"'), (m) => names[int.parse(m[1]!)]), line: 0);
  var at = 0;
  try {
    jsonDecode(plain);
  } on FormatException catch (e) {
    at = (e.offset ?? 0).clamp(0, plain.length);
  }
  return (text: null, line: '\n'.allMatches(plain.substring(0, at)).length + 1);
}
