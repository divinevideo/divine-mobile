// ABOUTME: Unit tests for NUT-20 mint-quote signing and Vector 10 parity.
// ABOUTME: Verifies message layout, SHA-256 digest, and BIP-340 signatures.

import 'dart:convert';

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';

import '../../fixtures/interop_vectors.dart';

void main() {
  const vector10Outputs = <BlindedMessage>[
    BlindedMessage(
      amount: 1,
      id: InteropVectors.vector10KeysetId,
      b_: InteropVectors.vector10Output1BPrime,
    ),
    BlindedMessage(
      amount: 256,
      id: InteropVectors.vector10KeysetId,
      b_: InteropVectors.vector10Output2BPrime,
    ),
  ];

  group('Vector 10 — NUT-20 mint-quote signature', () {
    test('reproduces exact 168-byte message and SHA-256 digest', () {
      final message = buildNut20MintQuoteMessage(
        quoteId: InteropVectors.vector10QuoteId,
        outputs: vector10Outputs,
      );
      expect(message.length, equals(168));
      expect(
        utf8.decode(message),
        equals(InteropVectors.vector10ExpectedMessage),
      );

      final digest = computeNut20MintQuoteDigest(
        quoteId: InteropVectors.vector10QuoteId,
        outputs: vector10Outputs,
      );
      expect(digest, equals(InteropVectors.vector10ExpectedDigest));
    });

    test('produces exact deterministic aux_rand=0 signature and verifies '
        'against 02, 03, and x-only keys', () {
      final sig = signNut20MintQuote(
        quoteId: InteropVectors.vector10QuoteId,
        outputs: vector10Outputs,
        privateKeyHex: InteropVectors.walletPrivkeyOdd,
        expectedLockPubkey: InteropVectors.walletPubkeyOddEvenYCompressed,
        auxRandHex: InteropVectors.zeroAuxRand,
      );
      expect(sig, equals(InteropVectors.vector10ZeroAuxSignature));

      // Also identical with D9-negated even-Y private key.
      final sigNegated = signNut20MintQuote(
        quoteId: InteropVectors.vector10QuoteId,
        outputs: vector10Outputs,
        privateKeyHex: InteropVectors.walletPrivkeyOddNegated,
        expectedLockPubkey: InteropVectors.walletPubkeyOddEvenYCompressed,
        auxRandHex: InteropVectors.zeroAuxRand,
      );
      expect(sigNegated, equals(InteropVectors.vector10ZeroAuxSignature));

      for (final pubkey in <String>[
        InteropVectors.walletPubkeyOddXOnly,
        InteropVectors.walletPubkeyOddEvenYCompressed,
        InteropVectors.walletPubkeyOddCompressed,
      ]) {
        expect(
          verifyNut20MintQuoteSignature(
            quoteId: InteropVectors.vector10QuoteId,
            outputs: vector10Outputs,
            signatureHex: sig,
            pubkeyHex: pubkey,
          ),
          isTrue,
        );
      }
    });

    test('produces verifiable fresh signature with random aux', () {
      final sig = signNut20MintQuote(
        quoteId: InteropVectors.vector10QuoteId,
        outputs: vector10Outputs,
        privateKeyHex: InteropVectors.walletPrivkeyOdd,
      );
      expect(sig.length, equals(128));
      expect(
        verifyNut20MintQuoteSignature(
          quoteId: InteropVectors.vector10QuoteId,
          outputs: vector10Outputs,
          signatureHex: sig,
          pubkeyHex: InteropVectors.walletPubkeyOddXOnly,
        ),
        isTrue,
      );
    });

    test('rejects mismatched expectedLockPubkey and malformed inputs', () {
      expect(
        () => signNut20MintQuote(
          quoteId: InteropVectors.vector10QuoteId,
          outputs: vector10Outputs,
          privateKeyHex: InteropVectors.walletPrivkeyEven,
          expectedLockPubkey: InteropVectors.walletPubkeyOddEvenYCompressed,
        ),
        throwsA(isA<CashuP2pkException>()),
      );
      expect(
        () => buildNut20MintQuoteMessage(quoteId: '', outputs: vector10Outputs),
        throwsA(isA<CashuP2pkException>()),
      );
      expect(
        () => buildNut20MintQuoteMessage(
          quoteId: InteropVectors.vector10QuoteId,
          outputs: const <BlindedMessage>[],
        ),
        throwsA(isA<CashuP2pkException>()),
      );
      expect(
        verifyNut20MintQuoteSignature(
          quoteId: InteropVectors.vector10QuoteId,
          outputs: vector10Outputs,
          signatureHex: InteropVectors.vector10ZeroAuxSignature,
          pubkeyHex: InteropVectors.walletPubkeyEvenXOnly,
        ),
        isFalse,
      );
      expect(
        verifyNut20MintQuoteSignature(
          quoteId: InteropVectors.vector10QuoteId,
          outputs: vector10Outputs,
          signatureHex: 'deadbeef',
          pubkeyHex: InteropVectors.walletPubkeyOddXOnly,
        ),
        isFalse,
      );
    });
  });
}
