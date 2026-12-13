// ABOUTME: Unit tests for NUT-00 BDHKE and NUT-12 DLEQ verification (Vector 6).

import 'dart:convert';

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';

import '../../fixtures/interop_vectors.dart';

void main() {
  group('Vector 6 — NUT-00 BDHKE & NUT-12 DLEQ', () {
    test('reproduces exact Y, B_, C, and verifies DLEQ from Vector 6', () {
      expect(
        computeProofYHex(InteropVectors.vector4CaseBSecret),
        equals(InteropVectors.vector6Y),
      );

      final blinded = blindMessage(
        secret: InteropVectors.vector4CaseBSecret,
        amount: 8,
        keysetId: InteropVectors.vector6KeysetId,
        blindingFactorHex: InteropVectors.vector6BlindingFactorR,
      );
      expect(blinded.message.b_, equals(InteropVectors.vector6BPrime));

      const signature = BlindSignature(
        amount: 8,
        id: InteropVectors.vector6KeysetId,
        c_: InteropVectors.vector6CPrime,
        dleq: DleqProof(
          e: InteropVectors.vector6DleqE,
          s: InteropVectors.vector6DleqS,
        ),
      );
      expect(
        verifyDleqOnBlindSignature(
          signature: signature,
          blindedPointHex: blinded.message.b_,
          mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
        ),
        isTrue,
      );

      final unblinded = unblindSignature(
        signature: signature,
        output: blinded,
        mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
        requireDleq: true,
      );
      expect(unblinded.c, equals(InteropVectors.vector6C));
      expect(
        jsonEncode(unblinded.toEventJson()),
        equals(InteropVectors.vector6ProofJsonString),
      );
    });

    test(
      'assertion 1-3: verifies valid DLEQ, rejects tampered s and missing dleq',
      () {
        final parsed = CashuProof.fromJson(
          jsonDecode(InteropVectors.vector6ProofJsonString)
              as Map<String, dynamic>,
        );

        expect(
          verifyDleqOnProof(
            proof: parsed,
            mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
          ),
          isTrue,
        );

        // Assertion 2: flip last hex digit of s from d to e.
        final tamperedS = '${InteropVectors.vector6DleqS.substring(0, 63)}e';
        final tampered = parsed.copyWith(
          dleq: DleqProof(
            e: InteropVectors.vector6DleqE,
            s: tamperedS,
            r: InteropVectors.vector6BlindingFactorR,
          ),
        );
        expect(
          verifyDleqOnProof(
            proof: tampered,
            mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
          ),
          isFalse,
        );

        // Assertion 3: remove dleq -> rejected when require: true.
        final withoutDleq = parsed.copyWith(clearDleq: true);
        expect(
          verifyDleqOnProof(
            proof: withoutDleq,
            mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
          ),
          isFalse,
        );
        expect(
          verifyDleqOnProof(
            proof: withoutDleq,
            mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
            require: false,
          ),
          isTrue,
        );

        // Missing blinding factor r on unblinded proof also fails.
        final withoutR = parsed.copyWith(
          dleq: const DleqProof(
            e: InteropVectors.vector6DleqE,
            s: InteropVectors.vector6DleqS,
          ),
        );
        expect(
          verifyDleqOnProof(
            proof: withoutR,
            mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
          ),
          isFalse,
        );
      },
    );

    test(
      'assertion 4-5: odd-Y ownership, witness sign, and swap body strips dleq',
      () {
        final parsed = CashuProof.fromJson(
          jsonDecode(InteropVectors.vector6ProofJsonString)
              as Map<String, dynamic>,
        );
        expect(
          isProofLockedToPrivateKey(parsed, InteropVectors.walletPrivkeyOdd),
          isTrue,
        );
        final signed = signP2pkProof(
          parsed,
          InteropVectors.walletPrivkeyOdd,
          auxRandHex: InteropVectors.zeroAuxRand,
        );
        expect(verifyP2pkWitness(signed), isTrue);

        final swapBody = signed.toMintJson();
        expect(
          swapBody.keys,
          unorderedEquals(<String>[
            'id',
            'amount',
            'secret',
            'C',
            'witness',
          ]),
        );
        expect(swapBody.containsKey('dleq'), isFalse);
        expect(swapBody['witness'], isA<String>());
      },
    );

    test('unblindSignature rejects missing/invalid DLEQ when required and '
        'mismatched outputs', () {
      final blinded = blindMessage(
        secret: InteropVectors.vector4CaseBSecret,
        amount: 8,
        keysetId: InteropVectors.vector6KeysetId,
        blindingFactorHex: InteropVectors.vector6BlindingFactorR,
      );

      const noDleqSig = BlindSignature(
        amount: 8,
        id: InteropVectors.vector6KeysetId,
        c_: InteropVectors.vector6CPrime,
      );
      expect(
        () => unblindSignature(
          signature: noDleqSig,
          output: blinded,
          mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
          requireDleq: true,
        ),
        throwsA(isA<CashuDleqException>()),
      );
      expect(
        verifyDleqOnBlindSignature(
          signature: noDleqSig,
          blindedPointHex: blinded.message.b_,
          mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
        ),
        isFalse,
      );
      expect(
        verifyDleqOnBlindSignature(
          signature: noDleqSig,
          blindedPointHex: blinded.message.b_,
          mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
          require: false,
        ),
        isTrue,
      );

      const wrongAmountSig = BlindSignature(
        amount: 16,
        id: InteropVectors.vector6KeysetId,
        c_: InteropVectors.vector6CPrime,
      );
      expect(
        () => unblindSignature(
          signature: wrongAmountSig,
          output: blinded,
          mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
        ),
        throwsA(isA<CashuException>()),
      );
    });
  });
}
