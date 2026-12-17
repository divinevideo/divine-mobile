// ABOUTME: Unit tests for the pure-Dart RFC 8949 CBOR encoder and decoder.

import 'dart:typed_data';

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';

void main() {
  group('CBOR codec', () {
    test(
      'roundtrips ints, neg ints, bools, null, bytes, strings, lists, maps',
      () {
        final value = <Object?, Object?>{
          'zero': 0,
          'small': 23,
          'u8': 200,
          'u16': 50000,
          'u32': 1000000,
          'u64': 5000000000,
          'neg': -42,
          'flagTrue': true,
          'flagFalse': false,
          'nothing': null,
          'bytes': Uint8List.fromList(<int>[1, 2, 3, 255]),
          'list': <Object?>[
            1,
            'two',
            Uint8List.fromList(<int>[0xaa]),
          ],
        };
        final encoded = encodeCbor(value);
        final decoded = decodeCbor(encoded)! as Map<Object?, Object?>;
        expect(decoded['zero'], equals(0));
        expect(decoded['small'], equals(23));
        expect(decoded['u8'], equals(200));
        expect(decoded['u16'], equals(50000));
        expect(decoded['u32'], equals(1000000));
        expect(decoded['u64'], equals(5000000000));
        expect(decoded['neg'], equals(-42));
        expect(decoded['flagTrue'], isTrue);
        expect(decoded['flagFalse'], isFalse);
        expect(decoded['nothing'], isNull);
        expect(
          decoded['bytes'],
          equals(Uint8List.fromList(<int>[1, 2, 3, 255])),
        );
        expect(decoded['list'], hasLength(3));
      },
    );

    test(
      'decodes indefinite-length byte/text strings, arrays, maps, and tags',
      () {
        // Indefinite byte string: 0x5f, 0x42 0x01 0x02, 0x41 0x03, 0xff
        expect(
          decodeCbor(
            Uint8List.fromList(<int>[0x5f, 0x42, 1, 2, 0x41, 3, 0xff]),
          ),
          equals(Uint8List.fromList(<int>[1, 2, 3])),
        );
        // Indefinite text string: 0x7f, "hi", "!", 0xff
        expect(
          decodeCbor(
            Uint8List.fromList(<int>[0x7f, 0x62, 0x68, 0x69, 0x61, 0x21, 0xff]),
          ),
          equals('hi!'),
        );
        // Indefinite array: [1, 2]
        expect(
          decodeCbor(Uint8List.fromList(<int>[0x9f, 0x01, 0x02, 0xff])),
          equals(<Object?>[1, 2]),
        );
        // Indefinite map: {"a": 1}
        expect(
          decodeCbor(Uint8List.fromList(<int>[0xbf, 0x61, 0x61, 0x01, 0xff])),
          equals(<Object?, Object?>{'a': 1}),
        );
        // Semantic tag 1 wrapping uint 42
        expect(
          decodeCbor(Uint8List.fromList(<int>[0xc1, 0x18, 42])),
          equals(42),
        );
      },
    );

    test('rejects empty, truncated, trailing, and unsupported inputs', () {
      expect(
        () => decodeCbor(Uint8List(0)),
        throwsA(isA<CashuTokenCodecException>()),
      );
      expect(
        () => decodeCbor(Uint8List.fromList(<int>[0x01, 0x02])),
        throwsA(isA<CashuTokenCodecException>()),
      );
      expect(
        () => decodeCbor(Uint8List.fromList(<int>[0x45, 0x01, 0x02])),
        throwsA(isA<CashuTokenCodecException>()),
      );
      expect(
        () => encodeCbor(Object()),
        throwsA(isA<CashuTokenCodecException>()),
      );
    });
  });
}
