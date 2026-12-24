import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

/// Protocol Buffers without a schema, the way `protoc --decode_raw` reads them: field numbers
/// and wire types only. A length-delimited field is shown as text when it is printable UTF-8,
/// as a nested message when it parses as one to the last byte, and as bytes otherwise.
///
/// gRPC bodies are a run of messages, each behind a 5-byte prefix (a compression flag and a
/// big-endian length); a compressed one is gzip (the usual grpc-encoding). gRPC-Web adds a
/// trailer frame (flag 0x80) of HTTP-style lines, and its "-text" form is base64.

/// One decoded value: a [PbMessage], a [String], an [int] or [BigInt] (varint), a [PbFixed], or
/// [PbBytes].
class PbField {
  const PbField(this.number, this.value);
  final int number;
  final Object value;
}

class PbMessage {
  const PbMessage(this.fields);
  final List<PbField> fields;
}

class PbFixed {
  const PbFixed(this.bits, this.raw, this.asFloat);
  final int bits; // 32 or 64
  final int raw; // unsigned, as Dart int (64-bit values above 2^63 come out negative)
  final double asFloat;
}

class PbBytes {
  const PbBytes(this.bytes);
  final Uint8List bytes;
}

/// A body read as protobuf: one or more messages, gRPC trailers if any.
class PbBody {
  const PbBody(this.messages, {this.trailers});
  final List<PbMessage> messages;
  final String? trailers;
}

/// Whether [contentType] says protobuf or gRPC.
bool isProtobufType(String contentType) {
  final ct = contentType.toLowerCase();
  return ct.contains('grpc') || ct.contains('protobuf') || ct.contains('x-proto');
}

/// Decodes [bytes] of [contentType] (gRPC, gRPC-Web or plain protobuf); null when they do not
/// parse as protobuf.
PbBody? decodeProtobufBody(Uint8List bytes, String contentType) {
  final ct = contentType.toLowerCase();
  var data = bytes;
  if (ct.contains('grpc-web-text')) {
    try {
      data = base64.decode(utf8.decode(bytes).replaceAll(RegExp(r'\s'), ''));
    } catch (_) {
      return null;
    }
  }
  if (ct.contains('grpc')) return _decodeGrpc(data);
  final m = decodeMessage(data);
  return m == null ? null : PbBody([m]);
}

PbBody? _decodeGrpc(Uint8List data) {
  final messages = <PbMessage>[];
  String? trailers;
  var pos = 0;
  while (pos + 5 <= data.length) {
    final flag = data[pos];
    final len = ByteData.sublistView(data, pos + 1, pos + 5).getUint32(0);
    if (pos + 5 + len > data.length) return null;
    var frame = Uint8List.sublistView(data, pos + 5, pos + 5 + len);
    pos += 5 + len;
    if (flag & 0x80 != 0) {
      trailers = utf8.decode(frame, allowMalformed: true).trim();
      continue;
    }
    if (flag & 0x01 != 0) {
      try {
        frame = Uint8List.fromList(gzip.decode(frame));
      } catch (_) {
        messages.add(PbMessage([PbField(0, PbBytes(frame))]));
        continue;
      }
    }
    final m = decodeMessage(frame);
    if (m == null) return null;
    messages.add(m);
  }
  if (pos != data.length) return null;
  return PbBody(messages, trailers: trailers);
}

/// Parses [bytes] as one message, or null when they are not a well-formed one.
PbMessage? decodeMessage(Uint8List bytes, [int depth = 0]) {
  if (depth > 32) return null;
  final fields = <PbField>[];
  var pos = 0;
  while (pos < bytes.length) {
    final key = _varint(bytes, pos);
    if (key == null) return null;
    pos = key.$2;
    final tag = key.$1;
    final number = (tag >> 3).toInt();
    final wire = (tag & BigInt.from(7)).toInt();
    if (number < 1 || number > 536870911) return null;
    switch (wire) {
      case 0:
        final v = _varint(bytes, pos);
        if (v == null) return null;
        pos = v.$2;
        fields.add(PbField(number, v.$1.isValidInt ? v.$1.toInt() : v.$1));
      case 1:
        if (pos + 8 > bytes.length) return null;
        final d = ByteData.sublistView(bytes, pos, pos + 8);
        fields.add(PbField(number, PbFixed(64, d.getUint64(0, Endian.little), d.getFloat64(0, Endian.little))));
        pos += 8;
      case 5:
        if (pos + 4 > bytes.length) return null;
        final d = ByteData.sublistView(bytes, pos, pos + 4);
        fields.add(PbField(number, PbFixed(32, d.getUint32(0, Endian.little), d.getFloat32(0, Endian.little))));
        pos += 4;
      case 2:
        final l = _varint(bytes, pos);
        if (l == null || !l.$1.isValidInt) return null;
        final len = l.$1.toInt();
        pos = l.$2;
        if (len < 0 || pos + len > bytes.length) return null;
        final chunk = Uint8List.sublistView(bytes, pos, pos + len);
        pos += len;
        fields.add(PbField(number, _lengthDelimited(chunk, depth)));
      default:
        // Groups (3, 4) are long deprecated; anything else is not protobuf.
        return null;
    }
  }
  return PbMessage(fields);
}

Object _lengthDelimited(Uint8List chunk, int depth) {
  final text = _printable(chunk);
  if (text != null) return text;
  final nested = chunk.isEmpty ? null : decodeMessage(chunk, depth + 1);
  if (nested != null && nested.fields.isNotEmpty) return nested;
  return PbBytes(chunk);
}

/// [bytes] as text when they are valid UTF-8 with no control characters other than whitespace.
String? _printable(Uint8List bytes) {
  if (bytes.isEmpty) return '';
  String s;
  try {
    s = utf8.decode(bytes);
  } catch (_) {
    return null;
  }
  for (final r in s.runes) {
    if (r < 0x20 && r != 0x09 && r != 0x0a && r != 0x0d) return null;
    if (r == 0x7f || r == 0xfffd) return null;
  }
  return s;
}

(BigInt, int)? _varint(Uint8List b, int pos) {
  var result = BigInt.zero;
  var shift = 0;
  while (pos < b.length) {
    final byte = b[pos++];
    result |= BigInt.from(byte & 0x7f) << shift;
    if (byte & 0x80 == 0) return (result, pos);
    shift += 7;
    if (shift > 63) return null;
  }
  return null;
}

/// The body for a JSON-like tree: field numbers as keys, a repeated field as a list.
Object? protobufToTree(PbBody body) {
  final out = <String, Object?>{};
  for (var i = 0; i < body.messages.length; i++) {
    out[body.messages.length == 1 ? 'message' : 'message ${i + 1}'] = _treeMessage(body.messages[i]);
  }
  if (body.trailers != null) out['trailers'] = body.trailers;
  return out;
}

Object? _treeValue(Object v) => switch (v) {
      PbMessage m => _treeMessage(m),
      PbFixed f => '${f.bits == 32 ? 'fixed32' : 'fixed64'} ${f.raw} · ${_float(f.asFloat)}',
      PbBytes b => 'bytes(${b.bytes.length}) ${_hexShort(b.bytes)}',
      BigInt n => n.toString(),
      _ => v,
    };

Map<String, Object?> _treeMessage(PbMessage m) {
  final counts = <int, int>{};
  for (final f in m.fields) {
    counts[f.number] = (counts[f.number] ?? 0) + 1;
  }
  final out = <String, Object?>{};
  for (final f in m.fields) {
    final key = '${f.number}';
    final v = _treeValue(f.value);
    if ((counts[f.number] ?? 0) > 1) {
      (out.putIfAbsent(key, () => <Object?>[]) as List).add(v);
    } else {
      out[key] = v;
    }
  }
  return out;
}

/// `protoc --decode_raw` style text.
String protobufToText(PbBody body) {
  final out = StringBuffer();
  void write(PbMessage m, int depth) {
    final pad = '  ' * depth;
    for (final f in m.fields) {
      final v = f.value;
      if (v is PbMessage) {
        out.writeln('$pad${f.number} {');
        write(v, depth + 1);
        out.writeln('$pad}');
      } else {
        final text = switch (v) {
          String s => jsonEncode(s),
          PbFixed x => '${x.raw}  # ${x.bits == 32 ? 'fixed32' : 'fixed64'}, as float ${_float(x.asFloat)}',
          PbBytes b => '${_hexShort(b.bytes)}  # bytes(${b.bytes.length})',
          _ => '$v',
        };
        out.writeln('$pad${f.number}: $text');
      }
    }
  }

  for (var i = 0; i < body.messages.length; i++) {
    if (body.messages.length > 1) out.writeln('# message ${i + 1}');
    write(body.messages[i], 0);
    if (i < body.messages.length - 1) out.writeln();
  }
  if (body.trailers != null) {
    out.writeln('# trailers');
    out.writeln(body.trailers);
  }
  return out.toString().trimRight();
}

String _float(double d) => d.isFinite ? (d == d.roundToDouble() && d.abs() < 1e15 ? d.toStringAsFixed(0) : d.toString()) : '$d';

String _hexShort(Uint8List b) {
  final n = b.length > 32 ? 32 : b.length;
  final hex = b.sublist(0, n).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return b.length > n ? '$hex…' : hex;
}
