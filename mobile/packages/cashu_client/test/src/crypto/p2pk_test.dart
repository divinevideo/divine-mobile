// ABOUTME: Unit tests for NUT-10/11 P2PK locking, signing, verification (Vectors 3 & 4), and D9.

import 'dart:convert';

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';

import '../../fixtures/interop_vectors.dart';

void main() {
  group('Vector 3 — 10019 pubkey to NUT-11 lock pubkey', () {
    test('Case A: prefixes 64-char even-Y x-only pubkey with 02', () {
      expect(
        normalizeP2pkLockPubkey(InteropVectors.walletPubkeyEvenXOnly),
        equals(InteropVectors.walletPubkeyEvenCompressed),
      );
    });

    test('Case B: prefixes 64-char odd-Y x-only pubkey with 02', () {
      expect(
        normalizeP2pkLockPubkey(InteropVectors.walletPubkeyOddXOnly),
        equals(InteropVectors.walletPubkeyOddEvenYCompressed),
      );
    });

    test('Case C: accepts third-party 66-char 03-prefixed compressed key '
        'and matches ownership by x-only', () {
      expect(
        normalizeP2pkLockPubkey(InteropVectors.walletPubkeyOddCompressed),
        equals(InteropVectors.walletPubkeyOddCompressed),
      );
      expect(
        normalizeXOnlyPubkey(InteropVectors.walletPubkeyOddCompressed),
        equals(InteropVectors.walletPubkeyOddXOnly),
      );
    });

    test('Case D: lowercases uppercase 64-char x-only hex', () {
      expect(
        normalizeP2pkLockPubkey(
          InteropVectors.walletPubkeyOddXOnly.toUpperCase(),
        ),
        equals(InteropVectors.walletPubkeyOddEvenYCompressed),
      );
    });

    test('Case E: rejects 04-prefixed, wrong length, and non-hex keys', () {
      expect(
        () => normalizeP2pkLockPubkey(
          '04${InteropVectors.walletPubkeyOddXOnly}',
        ),
        throwsA(isA<CashuP2pkException>()),
      );
      expect(
        () => normalizeP2pkLockPubkey('abcd'),
        throwsA(isA<CashuP2pkException>()),
      );
      expect(
        () => normalizeP2pkLockPubkey('z' * 64),
        throwsA(isA<CashuP2pkException>()),
      );
    });
  });

  group('Decision D9 — even-Y wallet key normalization', () {
    test('negates odd-Y private key to even-Y form preserving x-only key', () {
      final normalized = normalizeEvenYPrivateKey(
        InteropVectors.walletPrivkeyOdd,
      );
      expect(normalized, equals(InteropVectors.walletPrivkeyOddNegated));
      expect(
        compressedPubkeyFromPrivateKey(normalized),
        equals(InteropVectors.walletPubkeyOddEvenYCompressed),
      );
      expect(
        xOnlyPubkeyFromPrivateKey(normalized),
        equals(InteropVectors.walletPubkeyOddXOnly),
      );
    });

    test('leaves even-Y private key unchanged', () {
      expect(
        normalizeEvenYPrivateKey(InteropVectors.walletPrivkeyEven),
        equals(InteropVectors.walletPrivkeyEven),
      );
    });

    test('generateEvenYPrivateKey always yields an 02-prefixed pubkey', () {
      for (var i = 0; i < 8; i++) {
        final key = generateEvenYPrivateKey();
        expect(key, hasLength(64));
        expect(compressedPubkeyFromPrivateKey(key), startsWith('02'));
      }
    });
  });

  group('Vector 4 — NUT-11 P2PK witness signing and verification', () {
    const proofA = CashuProof(
      id: InteropVectors.vector6KeysetId,
      amount: 8,
      secret: InteropVectors.vector4CaseASecret,
      c: InteropVectors.vector6C,
    );
    const proofB = CashuProof(
      id: InteropVectors.vector6KeysetId,
      amount: 8,
      secret: InteropVectors.vector4CaseBSecret,
      c: InteropVectors.vector6C,
    );

    test('computes exact sha256(utf8(secret)) digests', () {
      expect(
        hashP2pkSecret(InteropVectors.vector4CaseASecret),
        equals(InteropVectors.vector4CaseADigest),
      );
      expect(
        hashP2pkSecret(InteropVectors.vector4CaseBSecret),
        equals(InteropVectors.vector4CaseBDigest),
      );
    });

    test('verifies reference cashu-ts signatures for Case A and Case B', () {
      final signedA = proofA.copyWith(
        witness: const <String, dynamic>{
          'signatures': <String>[InteropVectors.vector4CaseAReferenceSig],
        },
      );
      final signedB = proofB.copyWith(
        witness: const <String, dynamic>{
          'signatures': <String>[InteropVectors.vector4CaseBReferenceSig],
        },
      );
      expect(verifyP2pkWitness(signedA), isTrue);
      expect(verifyP2pkWitness(signedB), isTrue);
    });

    test('produces exact deterministic BIP-340 signatures with aux_rand=0 '
        'for even, odd, and D9-negated keys', () {
      final signedA = signP2pkProof(
        proofA,
        InteropVectors.walletPrivkeyEven,
        auxRandHex: InteropVectors.zeroAuxRand,
      );
      expect(
        (signedA.witness!['signatures'] as List<dynamic>).single,
        equals(InteropVectors.vector4CaseAZeroAuxSig),
      );
      expect(verifyP2pkWitness(signedA), isTrue);

      final signedBOdd = signP2pkProof(
        proofB,
        InteropVectors.walletPrivkeyOdd,
        auxRandHex: InteropVectors.zeroAuxRand,
      );
      expect(
        (signedBOdd.witness!['signatures'] as List<dynamic>).single,
        equals(InteropVectors.vector4CaseBZeroAuxSig),
      );
      expect(verifyP2pkWitness(signedBOdd), isTrue);

      final signedBNegated = signP2pkProof(
        proofB,
        InteropVectors.walletPrivkeyOddNegated,
        auxRandHex: InteropVectors.zeroAuxRand,
      );
      expect(
        (signedBNegated.witness!['signatures'] as List<dynamic>).single,
        equals(InteropVectors.vector4CaseBZeroAuxSig),
      );
    });

    test('matches Case B ownership for odd-Y key and signs with fresh aux', () {
      expect(
        isProofLockedToPrivateKey(proofB, InteropVectors.walletPrivkeyOdd),
        isTrue,
      );
      expect(
        isProofLockedToPrivateKey(proofB, InteropVectors.walletPrivkeyEven),
        isFalse,
      );
      final freshSigned = signP2pkProof(
        proofB,
        InteropVectors.walletPrivkeyOdd,
      );
      expect(verifyP2pkWitness(freshSigned), isTrue);
    });

    test('assertion 5: throws when signing with a key not named by lock', () {
      expect(
        () => signP2pkProof(proofB, InteropVectors.walletPrivkeyEven),
        throwsA(isA<CashuP2pkException>()),
      );
    });

    test('assertion 6: serializes witness as JSON string for mint and '
        'as JSON object for events, and parses both forms', () {
      final signed = signP2pkProof(
        proofB,
        InteropVectors.walletPrivkeyOdd,
        auxRandHex: InteropVectors.zeroAuxRand,
      );
      final mintJson = signed.toMintJson();
      expect(mintJson['witness'], isA<String>());
      expect(
        jsonDecode(mintJson['witness'] as String),
        equals(<String, dynamic>{
          'signatures': <String>[InteropVectors.vector4CaseBZeroAuxSig],
        }),
      );

      final eventJson = signed.toEventJson();
      expect(eventJson['witness'], isA<Map<String, dynamic>>());

      // Round-trip both representations via CashuProof.fromJson.
      expect(CashuProof.fromJson(mintJson), equals(signed));
      expect(CashuProof.fromJson(eventJson), equals(signed));
    });

    test('createP2pkSecret normalizes pubkey and matches Vector 4 format', () {
      final secret = createP2pkSecret(
        InteropVectors.walletPubkeyOddXOnly,
        nonceHex:
            'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210',
      );
      expect(secret, equals(InteropVectors.vector4CaseBSecret));

      final randomSecret = createP2pkSecret(
        InteropVectors.walletPubkeyEvenXOnly,
      );
      final parsed = parseP2pkSecret(randomSecret);
      expect(parsed, isNotNull);
      expect(
        parsed!.lockPubkey,
        equals(InteropVectors.walletPubkeyEvenCompressed),
      );
    });

    test('skips p2pk_e blinded locks in v1', () {
      final blindedProof = proofB.copyWith(
        extraFields: const <String, dynamic>{'p2pk_e': '02abc'},
      );
      expect(blindedProof.hasBlindedP2pkKey, isTrue);
      expect(
        isProofLockedToPrivateKey(
          blindedProof,
          InteropVectors.walletPrivkeyOdd,
        ),
        isFalse,
      );
      expect(
        () => signP2pkProof(blindedProof, InteropVectors.walletPrivkeyOdd),
        throwsA(isA<CashuP2pkException>()),
      );
      expect(verifyP2pkWitness(blindedProof), isFalse);
    });

    test(
      'handles non-P2PK secrets, extra pubkeys tag, and malformed secrets',
      () {
        const plainProof = CashuProof(
          id: InteropVectors.vector5KeysetId,
          amount: 8,
          secret: InteropVectors.vector5Proof1Secret,
          c: InteropVectors.vector5Proof1C,
        );
        expect(parseP2pkSecret(plainProof.secret), isNull);
        expect(
          isProofLockedToPrivateKey(
            plainProof,
            InteropVectors.walletPrivkeyEven,
          ),
          isFalse,
        );
        expect(verifyP2pkWitness(plainProof), isFalse);
        expect(
          () => signP2pkProof(plainProof, InteropVectors.walletPrivkeyEven),
          throwsA(isA<CashuP2pkException>()),
        );

        final multiKeySecret = jsonEncode(<dynamic>[
          'P2PK',
          <String, dynamic>{
            'nonce': '00' * 32,
            'data': InteropVectors.walletPubkeyEvenCompressed,
            'tags': <dynamic>[
              <String>['pubkeys', InteropVectors.walletPubkeyOddXOnly],
              <String>['sigflag', 'SIG_ALL'],
            ],
          },
        ]);
        final parsed = parseP2pkSecret(multiKeySecret)!;
        expect(parsed.sigAll, isTrue);
        expect(
          parsed.xOnlyLockPubkeys,
          containsAll(<String>[
            InteropVectors.walletPubkeyEvenXOnly,
            InteropVectors.walletPubkeyOddXOnly,
          ]),
        );

        expect(
          () => parseP2pkSecret('["P2PK", "not-a-map"]'),
          throwsA(isA<CashuP2pkException>()),
        );
        expect(
          () => parseP2pkSecret('["P2PK", {"nonce": 123}]'),
          throwsA(isA<CashuP2pkException>()),
        );
        expect(
          () => createP2pkSecret(
            InteropVectors.walletPubkeyEvenXOnly,
            nonceHex: 'not-hex',
          ),
          throwsA(isA<CashuP2pkException>()),
        );
        expect(
          () => signP2pkProof(
            proofA,
            InteropVectors.walletPrivkeyEven,
            auxRandHex: 'short',
          ),
          throwsA(isA<CashuP2pkException>()),
        );
      },
    );
  });
}
