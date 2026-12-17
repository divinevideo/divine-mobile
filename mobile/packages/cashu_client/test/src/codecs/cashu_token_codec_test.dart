// ABOUTME: Unit tests for cashuB (v4) and cashuA (v3) codecs (Vectors 5 & 7).

import 'dart:convert';

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';

import '../../fixtures/interop_vectors.dart';

void main() {
  group('Vector 5 — cashuB (CBOR v4) and cashuA (v3) roundtrip', () {
    const expectedToken = CashuToken(
      mint: InteropVectors.vector5Mint,
      unit: InteropVectors.vector5Unit,
      memo: InteropVectors.vector5Memo,
      proofs: <CashuProof>[
        CashuProof(
          id: InteropVectors.vector5KeysetId,
          amount: 8,
          secret: InteropVectors.vector5Proof1Secret,
          c: InteropVectors.vector5Proof1C,
        ),
        CashuProof(
          id: InteropVectors.vector5KeysetId,
          amount: 16,
          secret: InteropVectors.vector5Proof2Secret,
          c: InteropVectors.vector5Proof2C,
        ),
      ],
    );

    test('decodes reference cashuB and cashuA into identical token', () {
      final fromV4 = decodeCashuToken(InteropVectors.vector5CashuB);
      final fromV3 = decodeCashuToken(InteropVectors.vector5CashuA);

      expect(fromV4, equals(expectedToken));
      expect(fromV3, equals(expectedToken));
      expect(fromV4.totalAmount, equals(24));
    });

    test('rejects totals outside the exact integer range in both codecs', () {
      final proofs = [
        expectedToken.proofs.first.copyWith(amount: 0x1fffffffffffff),
        expectedToken.proofs.last,
      ];
      final token = CashuToken(
        mint: expectedToken.mint,
        unit: 'sat',
        proofs: proofs,
      );
      for (final encode in [encodeCashuTokenV3, encodeCashuTokenV4]) {
        expect(() => encode(token), throwsA(isA<CashuTokenCodecException>()));
      }
      final payload = jsonEncode({
        'token': [
          {
            'mint': token.mint,
            'proofs': [for (final proof in proofs) proof.toEventJson()],
          },
        ],
      });
      expect(
        () =>
            decodeCashuToken('cashuA${base64Url.encode(utf8.encode(payload))}'),
        throwsA(isA<CashuTokenCodecException>()),
      );
    });

    test(
      'encodes canonical cashuB matching @cashu/cashu-ts@4.14.1 byte-for-byte',
      () {
        expect(
          encodeCashuTokenV4(expectedToken),
          equals(InteropVectors.vector5CashuB),
        );
      },
    );

    test('roundtrips cashuA encoding and metadata inspection', () {
      final v3 = encodeCashuTokenV3(expectedToken);
      expect(decodeCashuToken(v3), equals(expectedToken));

      final metaV4 = inspectCashuToken(InteropVectors.vector5CashuB);
      expect(metaV4.mint, equals(InteropVectors.vector5Mint));
      expect(metaV4.unit, equals(InteropVectors.vector5Unit));
      expect(metaV4.memo, equals(InteropVectors.vector5Memo));
      expect(metaV4.totalAmount, equals(24));
      expect(
        metaV4.keysetIds,
        equals(<String>[InteropVectors.vector5KeysetId]),
      );

      final metaV3 = inspectCashuToken(InteropVectors.vector5CashuA);
      expect(metaV3.totalAmount, equals(24));
      expect(metaV3, equals(metaV4));
    });

    test('roundtrips cashuB proof carrying DLEQ and witness', () {
      final proofWithDleqAndWitness =
          CashuProof.fromJson(
            jsonDecode(InteropVectors.vector6ProofJsonString)
                as Map<String, dynamic>,
          ).copyWith(
            witness: const <String, dynamic>{
              'signatures': <String>[InteropVectors.vector4CaseBZeroAuxSig],
            },
          );
      final token = CashuToken(
        mint: InteropVectors.vector5Mint,
        unit: 'sat',
        proofs: <CashuProof>[proofWithDleqAndWitness],
      );
      final encoded = encodeCashuTokenV4(token);
      final decoded = decodeCashuToken(encoded);
      expect(decoded, equals(token));
    });
  });

  group('JSON token validation', () {
    test('bounds JSON nesting in v3 extensions and quoted witnesses', () {
      Object nested = 'value';
      for (var level = 0; level < 33; level++) {
        nested = <Object>[nested];
      }
      for (final extension in [
        {'extension': nested},
        {
          'witness': jsonEncode({'extension': nested}),
        },
      ]) {
        final payload = jsonEncode({
          'token': [
            {
              'mint': InteropVectors.vector5Mint,
              'proofs': [
                {
                  'id': InteropVectors.vector5KeysetId,
                  'amount': 8,
                  'secret': InteropVectors.vector5Proof1Secret,
                  'C': InteropVectors.vector5Proof1C,
                  ...extension,
                },
              ],
            },
          ],
        });
        expect(
          () => decodeCashuToken(
            'cashuA${base64Url.encode(utf8.encode(payload))}',
          ),
          throwsA(isA<CashuTokenCodecException>()),
        );
      }
    });
  });

  group('Vector 7 — cashuB short keyset ID v2 expansion', () {
    test('decodes v2 token with keyset list and re-encodes identically', () {
      final meta = inspectCashuToken(InteropVectors.vector7CashuBV2);
      expect(meta.mint, equals(InteropVectors.vector5Mint));
      expect(meta.unit, equals('sat'));
      expect(meta.memo, isNull);
      expect(meta.totalAmount, equals(8));
      expect(
        meta.keysetIds,
        equals(<String>[InteropVectors.vector7IdV2Short]),
      );

      final decoded = decodeCashuToken(
        InteropVectors.vector7CashuBV2,
        knownKeysetIds: const <String>[InteropVectors.vector7IdV2],
      );
      expect(decoded.proofs, hasLength(1));
      expect(decoded.proofs.single.id, equals(InteropVectors.vector7IdV2));
      expect(decoded.proofs.single.amount, equals(8));
      expect(
        decoded.proofs.single.secret,
        equals(InteropVectors.vector5Proof1Secret),
      );
      expect(
        decoded.proofs.single.c,
        equals(InteropVectors.vector6MintPubkey8),
      );

      expect(
        encodeCashuTokenV4(decoded),
        equals(InteropVectors.vector7CashuBV2),
      );
    });

    test('fails clearly when v2 token decoded without keyset list', () {
      expect(
        () => decodeCashuToken(InteropVectors.vector7CashuBV2),
        throwsA(isA<CashuTokenCodecException>()),
      );
    });

    test('rejects invalid prefixes and empty proof lists', () {
      expect(
        () => inspectCashuToken('cashuC1234'),
        throwsA(isA<CashuTokenCodecException>()),
      );
      expect(
        () => decodeCashuToken('not-a-token'),
        throwsA(isA<CashuTokenCodecException>()),
      );
      expect(
        () => encodeCashuTokenV4(
          const CashuToken(
            mint: InteropVectors.vector5Mint,
            unit: 'sat',
            proofs: <CashuProof>[],
          ),
        ),
        throwsA(isA<CashuTokenCodecException>()),
      );
      expect(
        () => encodeCashuTokenV3(
          const CashuToken(
            mint: InteropVectors.vector5Mint,
            unit: 'sat',
            proofs: <CashuProof>[],
          ),
        ),
        throwsA(isA<CashuTokenCodecException>()),
      );

      final zeroAmountPayload = jsonEncode({
        'token': [
          {
            'mint': InteropVectors.vector5Mint,
            'proofs': [
              {
                'id': InteropVectors.vector5KeysetId,
                'amount': 0,
                'secret': InteropVectors.vector5Proof1Secret,
                'C': InteropVectors.vector5Proof1C,
              },
            ],
          },
        ],
      });
      expect(
        () => inspectCashuToken(
          'cashuA${base64Url.encode(utf8.encode(zeroAmountPayload))}',
        ),
        throwsA(isA<CashuTokenCodecException>()),
      );
    });
  });
}
