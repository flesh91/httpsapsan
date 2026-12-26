import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/json_text.dart';
import 'package:netsieve/widgets/format_json.dart';

/// "Format JSON" moves the line breaks and nothing else.
void main() {
  test('numbers, repeated keys and escapes stay as they are written', () {
    expect(
      formatJsonText(r'{"id":12345678901234567890,"a":1.0,"a":1e2,"s":"\u0041 {,}: \" x","e":{},"l":[ ],"n":[1,[true,null]]}'),
      r'''
{
  "id": 12345678901234567890,
  "a": 1.0,
  "a": 1e2,
  "s": "\u0041 {,}: \" x",
  "e": {},
  "l": [],
  "n": [
    1,
    [
      true,
      null
    ]
  ]
}'''
          .trim(),
    );
    const formatted = '{\n  "a": 1\n}';
    expect(formatJsonText(formatted), formatted);
    expect(formatJsonText(' 7 '), '7');
  });

  test('what is no JSON gives null', () {
    for (final s in ['', 'a=1&b=2', '{"a":1', '{"a":1}}', "{'a':1}"]) {
      expect(formatJsonText(s), isNull, reason: s);
    }
  });

  test('a long string does not run the pattern out of its stack', () {
    final long = 'x' * 300000;
    expect(formatJsonText('["$long"]'), '[\n  "$long"\n]');
  });

  test('a variable of a collection stands for a value; otherwise the line of the error is given', () {
    expect(formatJsonBody('{"id":{{user id}},"s":"{{a}}"}').text, '{\n  "id": {{user id}},\n  "s": "{{a}}"\n}');
    expect(formatJsonBody('{\n"a": 1,\n"b": oops\n}'), (text: null, line: 3));
  });
}
