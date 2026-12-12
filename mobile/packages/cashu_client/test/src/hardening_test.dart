import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/cashu_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  const validKeysetId = '009a1f293253e41e';
  const validCompressedC =
      '0279be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798';
  const validPrivKey =
      '0000000000000000000000000000000000000000000000000000000000000001';

  group('CBOR codec hardening', () {
    test('roundtrips 64-bit safe integers above 32 bits', () {
      const value = 0x0000000200000001; // > 2^32, < 2^53
      final encoded = encodeCbor(value);
      expect(decodeCbor(encoded), equals(value));
    });

    test('rejects uint64 values with bit 63 set instead of wrapping', () {
      final highBitUint64 = Uint8List.fromList([
        0x1b,
        0x80,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
      ]);
      expect(
        () => decodeCbor(highBitUint64),
        throwsA(isA<CashuTokenCodecException>()),
      );
      final negativeWrap = Uint8List.fromList([
        0x3b,
        0x80,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
      ]);
      expect(
        () => decodeCbor(negativeWrap),
        throwsA(isA<CashuTokenCodecException>()),
      );
    });

    test('rejects deeply nested arrays and semantic tags cleanly', () {
      final nestedArrays = Uint8List.fromList([
        ...List<int>.filled(64, 0x81),
        0x00,
      ]);
      expect(
        () => decodeCbor(nestedArrays),
        throwsA(isA<CashuTokenCodecException>()),
      );
      final nestedTags = Uint8List.fromList([
        ...List<int>.filled(64, 0xc0),
        0x00,
      ]);
      expect(
        () => decodeCbor(nestedTags),
        throwsA(isA<CashuTokenCodecException>()),
      );
    });
  });

  group('Amount, proof-list, and fee invariants', () {
    test('rejects zero and negative amounts in models and tokens', () {
      for (final badAmount in [0, -1, -100]) {
        expect(
          () => CashuProof.fromJson(<String, dynamic>{
            'id': validKeysetId,
            'amount': badAmount,
            'secret': 's',
            'C': validCompressedC,
          }),
          throwsA(isA<FormatException>()),
        );
        expect(
          () => BlindSignature.fromJson(<String, dynamic>{
            'id': validKeysetId,
            'amount': badAmount,
            'C_': validCompressedC,
          }),
          throwsA(isA<FormatException>()),
        );
        expect(
          () => BlindedMessage.fromJson(<String, dynamic>{
            'id': validKeysetId,
            'amount': badAmount,
            'B_': validCompressedC,
          }),
          throwsA(isA<FormatException>()),
        );
        expect(
          () => MeltQuote.fromJson(<String, dynamic>{
            'quote': 'q1',
            'amount': badAmount,
            'fee_reserve': 1,
          }),
          throwsA(isA<FormatException>()),
        );

        final badV4 = encodeCbor(<String, Object?>{
          'm': 'https://mint.example.com',
          'u': 'sat',
          't': <Object?>[
            <String, Object?>{
              'i': hexToBytes(validKeysetId),
              'p': <Object?>[
                <String, Object?>{
                  'a': badAmount,
                  's': 'sec',
                  'c': hexToBytes(validCompressedC),
                },
              ],
            },
          ],
        });
        final b64 = base64Url.encode(badV4).replaceAll('=', '');
        expect(
          () => decodeCashuToken('cashuB$b64'),
          throwsA(isA<CashuTokenCodecException>()),
        );
      }

      expect(
        () => MeltQuote.fromJson(const <String, dynamic>{
          'quote': 'q1',
          'amount': 10,
          'fee_reserve': -1,
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects decoded cashuB and cashuA tokens with zero proofs', () {
      final emptyV4 = encodeCbor(<String, Object?>{
        'm': 'https://mint.example.com',
        'u': 'sat',
        't': <Object?>[
          <String, Object?>{
            'i': hexToBytes(validKeysetId),
            'p': <Object?>[],
          },
        ],
      });
      final b64V4 = base64Url.encode(emptyV4).replaceAll('=', '');
      expect(
        () => decodeCashuToken('cashuB$b64V4'),
        throwsA(isA<CashuTokenCodecException>()),
      );

      final emptyV3 = utf8.encode(
        jsonEncode(<String, dynamic>{
          'token': const <Map<String, dynamic>>[
            <String, dynamic>{
              'mint': 'https://mint.example.com',
              'proofs': <dynamic>[],
            },
          ],
        }),
      );
      final b64V3 = base64Url.encode(emptyV3).replaceAll('=', '');
      expect(
        () => decodeCashuToken('cashuA$b64V3'),
        throwsA(isA<CashuTokenCodecException>()),
      );
    });

    test('rejects negative input_fee_ppk and avoids 64-bit fee overflow', () {
      expect(
        () => CashuKeysetInfo.fromJson(const <String, dynamic>{
          'id': validKeysetId,
          'unit': 'sat',
          'active': true,
          'input_fee_ppk': -10,
        }),
        throwsA(isA<FormatException>()),
      );

      const hugeFeeKeyset = CashuKeysetInfo(
        id: validKeysetId,
        unit: 'sat',
        active: true,
        inputFeePpk: 0x7fffffffffffffff,
      );
      expect(hugeFeeKeyset.feeForProofCount(1), greaterThan(0));
    });
  });

  group('Untrusted mint JSON type safety', () {
    test(
      'non-string error detail and non-int code throw CashuMintHttpException',
      () async {
        final client = CashuMintClient(
          'https://mint.example.com',
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode(<String, dynamic>{'detail': 404, 'code': 'E_BAD'}),
              400,
            ),
          ),
        );
        await expectLater(
          client.getInfo(),
          throwsA(
            isA<CashuMintHttpException>().having(
              (e) => e.statusCode,
              'statusCode',
              400,
            ),
          ),
        );
      },
    );

    test(
      'malformed array elements throw CashuMintHttpException not TypeError',
      () async {
        final client = CashuMintClient(
          'https://mint.example.com',
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode(<String, dynamic>{
                'keysets': <dynamic>['not-an-object'],
              }),
              200,
            ),
          ),
        );
        await expectLater(
          client.getKeysets(),
          throwsA(isA<CashuMintHttpException>()),
        );
      },
    );

    test('ProofStateCheck accepts witness as JSON object or string', () {
      final fromObj = ProofStateCheck.fromJson(const <String, dynamic>{
        'Y': validCompressedC,
        'state': 'SPENT',
        'witness': <String, dynamic>{'signatures': <String>[]},
      });
      expect(fromObj.witness, equals('{"signatures":[]}'));
    });
  });

  group('NUT-11 unsupported constraints fail closed', () {
    CashuProof proofWithTags(List<List<dynamic>> tags) {
      final secret = jsonEncode(<dynamic>[
        'P2PK',
        <String, dynamic>{
          'nonce': '00' * 32,
          'data': validCompressedC,
          'tags': tags,
        },
      ]);
      return CashuProof(
        id: validKeysetId,
        amount: 1,
        secret: secret,
        c: validCompressedC,
      );
    }

    test('SIG_ALL, multisig n_sigs > 1, locktime, and refund fail closed', () {
      final cases = <CashuProof>[
        proofWithTags(const <List<dynamic>>[
          <String>['sigflag', 'SIG_ALL'],
        ]),
        proofWithTags(const <List<dynamic>>[
          <String>['n_sigs', '2'],
        ]),
        proofWithTags(const <List<dynamic>>[
          <String>['locktime', '1700000000'],
        ]),
        proofWithTags(const <List<dynamic>>[
          <String>['refund', validCompressedC],
        ]),
      ];

      for (final proof in cases) {
        expect(
          () => signP2pkProof(proof, validPrivKey),
          throwsA(isA<CashuP2pkException>()),
        );
        expect(verifyP2pkWitness(proof), isFalse);
      }
    });
  });

  group('normalizeMintUrl authority hardening', () {
    test(
      'rejects double-port smuggling, bad ports, invalid IPv6, and whitespace',
      () {
        for (final bad in <String>[
          'https://mint.example.com:80:443',
          'https://mint.example.com:+8443',
          'https://mint.example.com: 443',
          'https://[]/',
          'https://[foo bar]/',
          'https://mint example.com',
          'https://mint.example.com/a b',
          r'https://mint.example.com\evil',
        ]) {
          expect(
            () => normalizeMintUrl(bad),
            throwsA(isA<InvalidMintUrlException>()),
            reason: bad,
          );
        }
        expect(
          normalizeMintUrl('https://[::1]:8443/v1/'),
          equals('https://[::1]:8443/v1'),
        );
      },
    );
  });
}
