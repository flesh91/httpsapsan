import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/protobuf.dart';

// Hand-built wire bytes: tag = number << 3 | wire type.
List<int> varint(int v) {
  final out = <int>[];
  while (v >= 0x80) {
    out.add((v & 0x7f) | 0x80);
    v >>= 7;
  }
  out.add(v);
  return out;
}

List<int> str(int number, String s) {
  final b = utf8.encode(s);
  return [...varint(number << 3 | 2), ...varint(b.length), ...b];
}

List<int> msg(int number, List<int> body) => [...varint(number << 3 | 2), ...varint(body.length), ...body];
List<int> num(int number, int v) => [...varint(number << 3), ...varint(v)];

Uint8List grpc(List<int> m, {bool compressed = false}) {
  final body = compressed ? gzip.encode(m) : m;
  final len = ByteData(4)..setUint32(0, body.length);
  return Uint8List.fromList([compressed ? 1 : 0, ...len.buffer.asUint8List(), ...body]);
}

void main() {
  final inner = [...str(1, 'AIchatOutgoingMessageMlc'), ...str(2, 'Чи можна користуватись мапою офлайн?'), ...num(3, 150)];
  final outer = [...str(1, '01a29494cbc57fb8'), ...msg(2, inner), ...msg(2, inner), ...num(4, 1)];

  test('nested messages, strings, repeated fields', () {
    final m = decodeMessage(Uint8List.fromList(outer))!;
    expect(m.fields.map((f) => f.number), [1, 2, 2, 4]);
    expect(m.fields[0].value, '01a29494cbc57fb8');
    final n = m.fields[1].value as PbMessage;
    expect(n.fields[1].value, 'Чи можна користуватись мапою офлайн?');
    expect(n.fields[2].value, 150);
    final tree = protobufToTree(PbBody([m])) as Map;
    expect((tree['message'] as Map)['2'], isA<List>());
    expect(((tree['message'] as Map)['2'] as List).length, 2);
  });

  test('gRPC framing, plain and gzip', () {
    final plain = decodeProtobufBody(grpc(outer), 'application/grpc')!;
    expect(plain.messages.single.fields.length, 4);
    final zipped = decodeProtobufBody(grpc(outer, compressed: true), 'application/grpc+proto')!;
    expect(zipped.messages.single.fields.length, 4);
    final two = Uint8List.fromList([...grpc(outer), ...grpc(num(1, 7))]);
    expect(decodeProtobufBody(two, 'application/grpc')!.messages.length, 2);
  });

  test('gRPC-Web text with trailers', () {
    final trailer = utf8.encode('grpc-status:0\r\ngrpc-message:\r\n');
    final len = ByteData(4)..setUint32(0, trailer.length);
    final raw = [...grpc(outer), 0x80, ...len.buffer.asUint8List(), ...trailer];
    final body = decodeProtobufBody(Uint8List.fromList(utf8.encode(base64.encode(raw))), 'application/grpc-web-text')!;
    expect(body.trailers, contains('grpc-status:0'));
    expect(protobufToText(body), contains('2 {'));
  });

  test('not protobuf', () {
    expect(decodeMessage(Uint8List.fromList(utf8.encode('{"a": 1}'))), isNull);
    expect(decodeProtobufBody(Uint8List.fromList([0, 0, 0, 0, 9, 1]), 'application/grpc'), isNull);
  });
}
