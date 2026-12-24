// Protocol Buffers without a schema, as `protoc --decode_raw` reads them, for the desktop page.
// A port of app/lib/protobuf.dart: field numbers and wire types only. A length-delimited field is
// text when it is printable UTF-8, a nested message when it parses as one to the last byte, and
// bytes otherwise. gRPC bodies are 5-byte-framed messages (gzip when compressed); gRPC-Web adds a
// trailer frame (flag 0x80) and its "-text" form is base64.
//
// Exposes one global, HSProtobuf. Values in a decoded message:
//   {number, value} where value is a string, a number or BigInt (varint), {msg: [...fields]},
//   {fixed: 32|64, raw, float}, or {bytes: Uint8Array}.
(function (root) {
  "use strict";

  var utf8 = new TextDecoder("utf-8", { fatal: true });

  function isProtobufType(contentType) {
    var ct = String(contentType || "").toLowerCase();
    return ct.indexOf("grpc") >= 0 || ct.indexOf("protobuf") >= 0 || ct.indexOf("x-proto") >= 0;
  }

  // Not text: invalid UTF-8, or control characters other than whitespace in more than 1% of it.
  function looksBinary(bytes) {
    if (!bytes || bytes.length === 0) return false;
    var s;
    try {
      s = utf8.decode(bytes);
    } catch (e) {
      return true;
    }
    var bad = 0;
    for (var i = 0; i < s.length; i++) {
      var c = s.charCodeAt(i);
      if ((c < 0x20 && c !== 9 && c !== 10 && c !== 13) || c === 0x7f) bad++;
    }
    return bad > 0 && bad >= Math.max(1, s.length / 100);
  }

  function varint(b, pos) {
    var result = 0n;
    var shift = 0n;
    while (pos < b.length) {
      var byte = b[pos++];
      result |= BigInt(byte & 0x7f) << shift;
      if ((byte & 0x80) === 0) return [result, pos];
      shift += 7n;
      if (shift > 63n) return null;
    }
    return null;
  }

  function printable(bytes) {
    if (bytes.length === 0) return "";
    var s;
    try {
      s = utf8.decode(bytes);
    } catch (e) {
      return null;
    }
    for (var i = 0; i < s.length; i++) {
      var c = s.charCodeAt(i);
      if (c < 0x20 && c !== 9 && c !== 10 && c !== 13) return null;
      if (c === 0x7f || c === 0xfffd) return null;
    }
    return s;
  }

  // One message, or null when the bytes are not a well-formed one.
  function decodeMessage(bytes, depth) {
    depth = depth || 0;
    if (depth > 32) return null;
    var fields = [];
    var pos = 0;
    while (pos < bytes.length) {
      var key = varint(bytes, pos);
      if (!key) return null;
      pos = key[1];
      var tag = key[0];
      var number = Number(tag >> 3n);
      var wire = Number(tag & 7n);
      if (number < 1 || number > 536870911) return null;
      var view;
      if (wire === 0) {
        var v = varint(bytes, pos);
        if (!v) return null;
        pos = v[1];
        fields.push({ number: number, value: v[0] <= BigInt(Number.MAX_SAFE_INTEGER) ? Number(v[0]) : v[0] });
      } else if (wire === 1) {
        if (pos + 8 > bytes.length) return null;
        view = new DataView(bytes.buffer, bytes.byteOffset + pos, 8);
        fields.push({ number: number, value: { fixed: 64, raw: view.getBigUint64(0, true), float: view.getFloat64(0, true) } });
        pos += 8;
      } else if (wire === 5) {
        if (pos + 4 > bytes.length) return null;
        view = new DataView(bytes.buffer, bytes.byteOffset + pos, 4);
        fields.push({ number: number, value: { fixed: 32, raw: view.getUint32(0, true), float: view.getFloat32(0, true) } });
        pos += 4;
      } else if (wire === 2) {
        var l = varint(bytes, pos);
        if (!l || l[0] > BigInt(bytes.length)) return null;
        var len = Number(l[0]);
        pos = l[1];
        if (pos + len > bytes.length) return null;
        var chunk = bytes.subarray(pos, pos + len);
        pos += len;
        fields.push({ number: number, value: lengthDelimited(chunk, depth) });
      } else {
        // Groups (3, 4) are long deprecated; anything else is not protobuf.
        return null;
      }
    }
    return fields;
  }

  function lengthDelimited(chunk, depth) {
    var text = printable(chunk);
    if (text !== null) return text;
    var nested = chunk.length === 0 ? null : decodeMessage(chunk, depth + 1);
    if (nested && nested.length > 0) return { msg: nested };
    return { bytes: chunk };
  }

  async function gunzip(bytes) {
    if (typeof DecompressionStream === "undefined") return null;
    try {
      var stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"));
      return new Uint8Array(await new Response(stream).arrayBuffer());
    } catch (e) {
      return null;
    }
  }

  async function decodeGrpc(data) {
    var messages = [];
    var trailers = null;
    var pos = 0;
    while (pos + 5 <= data.length) {
      var flag = data[pos];
      var len = new DataView(data.buffer, data.byteOffset + pos + 1, 4).getUint32(0, false);
      if (pos + 5 + len > data.length) return null;
      var frame = data.subarray(pos + 5, pos + 5 + len);
      pos += 5 + len;
      if (flag & 0x80) {
        trailers = new TextDecoder().decode(frame).trim();
        continue;
      }
      if (flag & 0x01) {
        var plain = await gunzip(frame);
        if (!plain) {
          messages.push([{ number: 0, value: { bytes: frame } }]);
          continue;
        }
        frame = plain;
      }
      var m = decodeMessage(frame);
      if (!m) return null;
      messages.push(m);
    }
    if (pos !== data.length) return null;
    return { messages: messages, trailers: trailers };
  }

  // A body of `contentType` as protobuf: {messages, trailers, guessed} or null. Without a protobuf
  // or gRPC type, a binary body that parses to the last byte and holds text or nested messages is
  // taken as protobuf too ("guessed"): apps such as Firebase Analytics send it under other types.
  async function decodeBody(bytes, contentType) {
    var ct = String(contentType || "").toLowerCase();
    var data = bytes;
    if (ct.indexOf("grpc-web-text") >= 0) {
      try {
        var b64 = new TextDecoder().decode(bytes).replace(/\s/g, "");
        var bin = atob(b64);
        data = new Uint8Array(bin.length);
        for (var i = 0; i < bin.length; i++) data[i] = bin.charCodeAt(i);
      } catch (e) {
        return null;
      }
    }
    if (ct.indexOf("grpc") >= 0) return decodeGrpc(data);
    var typed = isProtobufType(ct);
    if (!typed && !looksBinary(data)) return null;
    var m = decodeMessage(data);
    if (!m || m.length === 0) return null;
    if (!typed && !m.some(meaningful)) return null;
    return { messages: [m], trailers: null, guessed: !typed };
  }

  function meaningful(f) {
    var v = f.value;
    return (typeof v === "string" && v.length >= 2) || (v && typeof v === "object" && v.msg);
  }

  function hexShort(b) {
    var n = Math.min(b.length, 32);
    var out = "";
    for (var i = 0; i < n; i++) out += (b[i] < 16 ? "0" : "") + b[i].toString(16);
    return b.length > n ? out + "\u2026" : out;
  }

  function floatText(d) {
    if (!isFinite(d)) return String(d);
    return d === Math.round(d) && Math.abs(d) < 1e15 ? d.toFixed(0) : String(d);
  }

  function treeValue(v) {
    if (typeof v === "string" || typeof v === "number") return v;
    if (typeof v === "bigint") return v.toString();
    if (v.msg) return treeMessage(v.msg);
    if (v.fixed) return (v.fixed === 32 ? "fixed32 " : "fixed64 ") + String(v.raw) + " \u00b7 " + floatText(v.float);
    return "bytes(" + v.bytes.length + ") " + hexShort(v.bytes);
  }

  function treeMessage(fields) {
    var counts = {};
    fields.forEach(function (f) { counts[f.number] = (counts[f.number] || 0) + 1; });
    var out = {};
    fields.forEach(function (f) {
      var key = String(f.number);
      var v = treeValue(f.value);
      if (counts[f.number] > 1) (out[key] = out[key] || []).push(v);
      else out[key] = v;
    });
    return out;
  }

  // A JSON-like tree: field numbers as keys, a repeated field as a list.
  function toTree(body) {
    var out = {};
    body.messages.forEach(function (m, i) {
      out[body.messages.length === 1 ? "message" : "message " + (i + 1)] = treeMessage(m);
    });
    if (body.trailers != null) out.trailers = body.trailers;
    return out;
  }

  // `protoc --decode_raw` style text.
  function toText(body) {
    var out = [];
    function write(fields, depth) {
      var pad = "  ".repeat(depth);
      fields.forEach(function (f) {
        var v = f.value;
        if (v && typeof v === "object" && v.msg) {
          out.push(pad + f.number + " {");
          write(v.msg, depth + 1);
          out.push(pad + "}");
          return;
        }
        var text;
        if (typeof v === "string") text = JSON.stringify(v);
        else if (typeof v === "number" || typeof v === "bigint") text = String(v);
        else if (v.fixed) text = String(v.raw) + "  # " + (v.fixed === 32 ? "fixed32" : "fixed64") + ", as float " + floatText(v.float);
        else text = hexShort(v.bytes) + "  # bytes(" + v.bytes.length + ")";
        out.push(pad + f.number + ": " + text);
      });
    }
    body.messages.forEach(function (m, i) {
      if (body.messages.length > 1) out.push("# message " + (i + 1));
      write(m, 0);
      if (i < body.messages.length - 1) out.push("");
    });
    if (body.trailers != null) {
      out.push("# trailers");
      out.push(body.trailers);
    }
    return out.join("\n");
  }

  root.HSProtobuf = {
    isProtobufType: isProtobufType,
    looksBinary: looksBinary,
    decodeMessage: decodeMessage,
    decodeBody: decodeBody,
    toTree: toTree,
    toText: toText,
  };
})(typeof window !== "undefined" ? window : globalThis);
