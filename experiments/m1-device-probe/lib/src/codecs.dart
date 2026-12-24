// Decoders for the two candidate trigger encodings in ADR-0012.
//
// NON-PRODUCTION EXPERIMENT CODE. These decoders exist to measure round-trip
// exactness; they are not the product's decoder.

import 'dart:convert';
import 'dart:typed_data';

/// Parses one or more SQL literals as produced by SQLite's `quote()`,
/// separated by commas: NULL, integers, reals, 'text' (with '' escapes) and
/// X'hex' blobs.
List<Object?> decodeQuoteRecord(String s) {
  final out = <Object?>[];
  var i = 0;
  while (true) {
    final (value, next) = _literal(s, i);
    out.add(value);
    i = next;
    if (i >= s.length) break;
    if (s[i] != ',') throw FormatException('expected comma', s, i);
    i++;
  }
  return out;
}

/// Decodes a single `quote()` literal.
Object? decodeQuoteLiteral(String s) {
  final (value, next) = _literal(s, 0);
  if (next != s.length) throw FormatException('trailing input', s, next);
  return value;
}

(Object?, int) _literal(String s, int i) {
  if (s.startsWith('NULL', i)) return (null, i + 4);
  final c = s[i];
  if (c == "'") {
    final buf = StringBuffer();
    var j = i + 1;
    while (true) {
      if (j >= s.length) throw FormatException('unterminated text', s, i);
      if (s[j] == "'") {
        if (j + 1 < s.length && s[j + 1] == "'") {
          buf.write("'");
          j += 2;
          continue;
        }
        return (buf.toString(), j + 1);
      }
      buf.write(s[j]);
      j++;
    }
  }
  if ((c == 'X' || c == 'x') && i + 1 < s.length && s[i + 1] == "'") {
    final end = s.indexOf("'", i + 2);
    if (end < 0) throw FormatException('unterminated blob', s, i);
    return (hexToBytes(s.substring(i + 2, end)), end + 1);
  }
  // Number: read up to the next comma.
  var j = i;
  while (j < s.length && s[j] != ',') {
    j++;
  }
  final tok = s.substring(i, j);
  return (parseSqlNumber(tok), j);
}

/// Parses a numeric literal as SQLite prints it. Text with a decimal point,
/// an exponent or an infinity marker is a REAL; anything else an INTEGER.
Object parseSqlNumber(String tok) {
  final t = tok.trim();
  final isReal = t.contains('.') ||
      t.contains('e') ||
      t.contains('E') ||
      t.toLowerCase().contains('inf');
  if (!isReal) return int.parse(t);
  final lower = t.toLowerCase();
  if (lower == 'inf' || lower == '+inf') return double.infinity;
  if (lower == '-inf') return double.negativeInfinity;
  return double.parse(t);
}

Uint8List hexToBytes(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var k = 0; k < out.length; k++) {
    out[k] = int.parse(hex.substring(2 * k, 2 * k + 2), radix: 16);
  }
  return out;
}

String bytesToHex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join().toUpperCase();

/// Decodes the typed JSON form `[typeof(v), v-or-hex(v)]`.
Object? decodeTypedJson(String s) {
  final list = jsonDecode(s) as List<Object?>;
  final type = list[0] as String;
  final v = list[1];
  switch (type) {
    case 'null':
      return null;
    case 'integer':
      return v is int ? v : throw FormatException('integer expected: $v');
    case 'real':
      return v is num ? v.toDouble() : _realFromJsonText(v);
    case 'text':
      return v as String;
    case 'blob':
      return hexToBytes(v as String);
  }
  throw FormatException('unknown type $type');
}

/// Decodes the untyped JSON form `[v]` the way a consumer without type tags
/// would: JSON numbers without a fraction become int, others double.
Object? decodeUntypedJson(String s) {
  final list = jsonDecode(s) as List<Object?>;
  final v = list[0];
  return v is num ? v : v;
}

Object? _realFromJsonText(Object? v) =>
    v is String ? parseSqlNumber(v) : throw FormatException('real expected: $v');

/// Raw IEEE 754 bits of a double, as hex, so -0.0 and 0.0 differ.
String doubleBits(double d) {
  final b = ByteData(8)..setFloat64(0, d);
  return bytesToHex(b.buffer.asUint8List());
}

/// Strict equality: same Dart type and same value; doubles compare by bits.
bool sameValue(Object? a, Object? b) {
  if (a == null || b == null) return a == null && b == null;
  if (a is double || b is double) {
    return a is double && b is double && doubleBits(a) == doubleBits(b);
  }
  if (a is int || b is int) return a is int && b is int && a == b;
  if (a is String || b is String) return a is String && b is String && a == b;
  if (a is List<int> && b is List<int>) {
    if (a.length != b.length) return false;
    for (var k = 0; k < a.length; k++) {
      if (a[k] != b[k]) return false;
    }
    return true;
  }
  return false;
}

/// Short, JSON-safe description of a value for result files.
Object? describeValue(Object? v) {
  if (v == null) return null;
  if (v is double) {
    return {'real': v.isFinite ? v.toString() : v.toString(), 'bits': doubleBits(v)};
  }
  if (v is int) return {'integer': v.toString()};
  if (v is String) {
    return {
      'text': v.length > 40 ? '${v.substring(0, 40)}... (${v.length} chars)' : v,
      'utf8_bytes': utf8.encode(v).length,
    };
  }
  if (v is List<int>) {
    return {
      'blob': v.length > 16 ? '${bytesToHex(v.sublist(0, 16))}... (${v.length} bytes)' : bytesToHex(v),
    };
  }
  return v.toString();
}
