// Unit tests for the experiment decoders, so a decoding bug cannot be
// mistaken for an encoding defect.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:m1_probe/src/codecs.dart';

void main() {
  test('quote literals', () {
    expect(decodeQuoteRecord("1,'a''b',X'00FF',NULL,2.5,-3"),
        [1, "a'b", Uint8List.fromList([0, 255]), null, 2.5, -3]);
    expect(decodeQuoteLiteral('9.0e+999'), double.infinity);
    expect(decodeQuoteLiteral('-9.0e+999'), double.negativeInfinity);
    expect(decodeQuoteLiteral("'a,b'"), 'a,b');
    expect(decodeQuoteLiteral('1.0e+16'), 1e16);
  });

  test('typed json', () {
    expect(decodeTypedJson('["integer",9223372036854775807]'), 9223372036854775807);
    expect(decodeTypedJson('["real",1.0]'), 1.0);
    expect(decodeTypedJson('["blob","00FF"]'), Uint8List.fromList([0, 255]));
    expect(decodeTypedJson('["null",null]'), null);
  });

  test('strict equality', () {
    expect(sameValue(0.0, -0.0), isFalse);
    expect(sameValue(1, 1.0), isFalse);
    expect(sameValue('1', 1), isFalse);
    expect(sameValue(Uint8List.fromList([1]), Uint8List.fromList([1])), isTrue);
  });
}
