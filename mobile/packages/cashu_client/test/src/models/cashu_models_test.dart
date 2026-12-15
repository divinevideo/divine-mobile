// ABOUTME: Unit tests for Cashu models, Equatable props, and error parsing.

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';

import '../../fixtures/interop_vectors.dart';

void main() {
  group('CashuException', () {
    test('formats toString with and without cause', () {
      const noCause = CashuException('boom');
      expect(noCause.toString(), equals('CashuException: boom'));

      const withCause = CashuMintHttpException(
        'failed',
        statusCode: 500,
        cause: 'timeout',
      );
      expect(withCause.toString(), contains('failed'));
      expect(withCause.toString(), contains('timeout'));
    });
  });

  group('Cashu models', () {
    test('BlindedMessage and BlindedOutput serialize and compare', () {
      final msg = BlindedMessage.fromJson(const <String, dynamic>{
        'amount': 8,
        'id': InteropVectors.vector6KeysetId,
        'B_': InteropVectors.vector6BPrime,
      });
      expect(msg.toJson()['B_'], equals(InteropVectors.vector6BPrime));
      expect(
        msg,
        equals(
          const BlindedMessage(
            amount: 8,
            id: InteropVectors.vector6KeysetId,
            b_: InteropVectors.vector6BPrime,
          ),
        ),
      );
      expect(
        () => BlindedMessage.fromJson(const <String, dynamic>{'amount': 'bad'}),
        throwsFormatException,
      );

      final out = BlindedOutput(
        secret: InteropVectors.vector4CaseBSecret,
        blindingFactorHex: InteropVectors.vector6BlindingFactorR,
        message: msg,
      );
      expect(out.props, hasLength(3));
    });

    test('BlindedMessage roundtrips a blank melt output', () {
      const output = BlindedMessage(
        amount: 0,
        id: InteropVectors.vector6KeysetId,
        b_: InteropVectors.vector6BPrime,
      );
      expect(BlindedMessage.fromJson(output.toJson()), output);
      expect(
        () => BlindedMessage.fromJson({...output.toJson(), 'amount': -1}),
        throwsFormatException,
      );
    });

    test('BlindSignature serializes and rejects malformed input', () {
      const sig = BlindSignature(
        amount: 8,
        id: InteropVectors.vector6KeysetId,
        c_: InteropVectors.vector6CPrime,
        dleq: DleqProof(
          e: InteropVectors.vector6DleqE,
          s: InteropVectors.vector6DleqS,
        ),
      );
      expect(BlindSignature.fromJson(sig.toJson()), equals(sig));
      expect(
        () => BlindSignature.fromJson(const <String, dynamic>{'amount': 'bad'}),
        throwsFormatException,
      );
      expect(
        () => BlindSignature.fromJson(const <String, dynamic>{
          'amount': 8,
          'id': InteropVectors.vector6KeysetId,
          'C_': InteropVectors.vector6CPrime,
          'dleq': 'not-a-map',
        }),
        throwsFormatException,
      );
    });

    test('DleqProof rejects invalid types', () {
      expect(
        () => DleqProof.fromJson(const <String, dynamic>{'e': 1, 's': 'a'}),
        throwsFormatException,
      );
      expect(
        () => DleqProof.fromJson(const <String, dynamic>{
          'e': 'aa',
          's': 'bb',
          'r': 123,
        }),
        throwsFormatException,
      );
    });

    test('CashuProof preserves unknown fields and rejects invalid JSON', () {
      final proof = CashuProof.fromJson(const <String, dynamic>{
        'id': InteropVectors.vector5KeysetId,
        'amount': 8,
        'secret': InteropVectors.vector5Proof1Secret,
        'C': InteropVectors.vector5Proof1C,
        'custom_ext': 'keep-me',
      });
      expect(proof.extraFields['custom_ext'], equals('keep-me'));
      expect(proof.toEventJson()['custom_ext'], equals('keep-me'));
      expect(proof.toMintJson()['custom_ext'], equals('keep-me'));
      expect(proof.copyWith(clearWitness: true).witness, isNull);

      expect(
        () => CashuProof.fromJson(const <String, dynamic>{'id': 1}),
        throwsFormatException,
      );
      expect(
        () => CashuProof.fromJson(const <String, dynamic>{
          'id': InteropVectors.vector5KeysetId,
          'amount': 8,
          'secret': 's',
          'C': InteropVectors.vector5Proof1C,
          'dleq': 'bad',
        }),
        throwsFormatException,
      );
      expect(
        () => CashuProof.fromJson(const <String, dynamic>{
          'id': InteropVectors.vector5KeysetId,
          'amount': 8,
          'secret': 's',
          'C': InteropVectors.vector5Proof1C,
          'witness': 42,
        }),
        throwsFormatException,
      );
      expect(
        () => CashuProof.fromJson(const <String, dynamic>{
          'id': InteropVectors.vector5KeysetId,
          'amount': 8,
          'secret': 's',
          'C': InteropVectors.vector5Proof1C,
          'witness': '[1,2,3]',
        }),
        throwsFormatException,
      );
    });

    test('MintQuote, MeltQuote, and ProofStateCheck parse all states', () {
      expect(MintQuoteState.parse('ISSUED'), equals(MintQuoteState.issued));
      expect(MintQuoteState.parse('OTHER'), equals(MintQuoteState.unknown));
      expect(MeltQuoteState.parse('PENDING'), equals(MeltQuoteState.pending));
      expect(MeltQuoteState.parse('OTHER'), equals(MeltQuoteState.unknown));
      expect(ProofSpendState.parse('PENDING'), equals(ProofSpendState.pending));
      expect(ProofSpendState.parse('OTHER'), equals(ProofSpendState.unknown));

      final legacyMintPaid = MintQuote.fromJson(const <String, dynamic>{
        'quote': 'q1',
        'request': 'lnbc1...',
        'paid': true,
      });
      expect(legacyMintPaid.state, equals(MintQuoteState.paid));
      expect(legacyMintPaid.claimableAmount, isNull);

      final legacyMintUnpaid = MintQuote.fromJson(const <String, dynamic>{
        'quote': 'q2',
        'request': 'lnbc1...',
      });
      expect(legacyMintUnpaid.state, equals(MintQuoteState.unpaid));
      expect(
        () => MintQuote.fromJson(const <String, dynamic>{'quote': 1}),
        throwsFormatException,
      );

      final legacyMeltPaid = MeltQuote.fromJson(const <String, dynamic>{
        'quote': 'm1',
        'amount': 10,
        'fee_reserve': 1,
        'paid': true,
        'change': <Map<String, dynamic>>[
          <String, dynamic>{
            'amount': 1,
            'id': InteropVectors.vector6KeysetId,
            'C_': InteropVectors.vector6CPrime,
          },
        ],
      });
      expect(legacyMeltPaid.state, equals(MeltQuoteState.paid));
      expect(legacyMeltPaid.change, hasLength(1));
      expect(legacyMeltPaid.props, hasLength(8));

      final legacyMeltUnpaid = MeltQuote.fromJson(const <String, dynamic>{
        'quote': 'm2',
        'amount': 10,
        'fee_reserve': 1,
      });
      expect(legacyMeltUnpaid.state, equals(MeltQuoteState.unpaid));
      expect(
        () => MeltQuote.fromJson(const <String, dynamic>{'quote': 'm'}),
        throwsFormatException,
      );

      final stateCheck = ProofStateCheck.fromJson(const <String, dynamic>{
        'Y': InteropVectors.vector6Y,
        'state': 'PENDING',
      });
      expect(stateCheck.props, hasLength(3));
      expect(
        () => ProofStateCheck.fromJson(const <String, dynamic>{'Y': 1}),
        throwsFormatException,
      );
    });

    test(
      'MeltQuote rejects invalid change to preserve signature positions',
      () {
        for (final change in [
          'invalid',
          [null],
        ]) {
          expect(
            () => MeltQuote.fromJson({
              'quote': 'm1',
              'amount': 8,
              'fee_reserve': 1,
              'state': 'PAID',
              'change': change,
            }),
            throwsFormatException,
          );
        }
      },
    );

    test('MintQuote prefers NUT-23 amounts over the legacy state', () {
      final response = <String, dynamic>{
        'quote': 'quote-1',
        'request': 'synthetic-invoice',
        'amount': 8,
        'amount_paid': 8,
        'amount_issued': 3,
        'state': 'UNPAID',
      };
      final partial = MintQuote.fromJson(response);
      expect(partial.state, MintQuoteState.paid);
      expect(partial.claimableAmount, 5);

      response
        ..remove('state')
        ..['amount_issued'] = 8;
      final issued = MintQuote.fromJson(response);
      expect(issued.state, MintQuoteState.issued);
      expect(issued.claimableAmount, 0);

      response['amount_issued'] = 9;
      expect(() => MintQuote.fromJson(response), throwsFormatException);
    });

    test('MintInfo, CashuKeysetInfo, and CashuKeysetKeys edge cases', () {
      final info = MintInfo.fromJson(const <String, dynamic>{
        'name': 'M',
        'nuts': <String, dynamic>{
          '7': true,
          '8': <String, dynamic>{},
          '9': 'yes',
        },
      });
      expect(info.supportsNut(7), isTrue);
      expect(info.supportsNut(8), isTrue);
      expect(info.supportsNut(9), isTrue);
      expect(info.props, hasLength(5));

      final ks = CashuKeysetInfo.fromJson(const <String, dynamic>{
        'id': InteropVectors.vector7IdV1,
        'unit': 'sat',
        'active': true,
      });
      expect(ks.props, hasLength(5));
      expect(
        () => CashuKeysetInfo.fromJson(const <String, dynamic>{'id': 1}),
        throwsFormatException,
      );

      final keys = CashuKeysetKeys.fromJson(const <String, dynamic>{
        'id': InteropVectors.vector7IdV1,
        'unit': 'sat',
        'keys': <String, String>{
          '1': InteropVectors.walletPubkeyEvenCompressed,
        },
      });
      expect(keys.keys, {1: InteropVectors.walletPubkeyEvenCompressed});
      expect(
        () => CashuKeysetKeys.fromJson(const <String, dynamic>{'id': 1}),
        throwsFormatException,
      );
      expect(
        () => CashuKeysetKeys.fromJson(const <String, dynamic>{
          'id': InteropVectors.vector7IdV1,
          'unit': 'sat',
          'keys': <String, String>{
            '0': InteropVectors.walletPubkeyEvenCompressed,
          },
        }),
        throwsFormatException,
      );
    });
  });

  group('Low-level crypto and URL edge cases', () {
    test('hex and secp256k1 helpers reject invalid inputs', () {
      expect(hexToBytes(''), isEmpty);
      expect(() => hexToBytes('abc'), throwsFormatException);
      expect(() => bigIntToBytes32(BigInt.from(-1)), throwsArgumentError);
      expect(() => bigIntToBytes32(BigInt.one << 260), throwsArgumentError);
      expect(bytesToBigInt(const <int>[]), equals(BigInt.zero));
      expect(() => parseSecp256k1Scalar('0' * 64), throwsFormatException);
      expect(() => parseSecp256k1Scalar('short'), throwsFormatException);
      expect(() => decodeSecp256k1PointHex('aa'), throwsFormatException);
      expect(
        () => decodeSecp256k1PointHex('04${'0' * 128}'),
        throwsFormatException,
      );
      expect(
        () => blindMessage(
          secret: 's',
          amount: -1,
          keysetId: InteropVectors.vector6KeysetId,
        ),
        throwsArgumentError,
      );
      expect(
        () => deriveKeysetIdV1(const <int, String>{}),
        throwsArgumentError,
      );
      expect(
        () => deriveKeysetIdV1(const <int, String>{1: 'abcd'}),
        throwsFormatException,
      );
      expect(
        () => deriveKeysetIdV2(keys: const <int, String>{}, unit: 'sat'),
        throwsArgumentError,
      );
    });

    test('mint URL handles IPv6 and rejects malformed authority/ports', () {
      expect(
        normalizeMintUrl('https://[::1]:8443/'),
        equals('https://[::1]:8443'),
      );
      expect(normalizeMintUrl('https://[::1]/'), equals('https://[::1]'));
      expect(
        () => normalizeMintUrl('https://[::1'),
        throwsA(isA<InvalidMintUrlException>()),
      );
      expect(
        () => normalizeMintUrl('https://[::1]bad'),
        throwsA(isA<InvalidMintUrlException>()),
      );
      expect(
        () => normalizeMintUrl('https://mint-1.example.com:'),
        throwsA(isA<InvalidMintUrlException>()),
      );
      expect(
        () => normalizeMintUrl('https://:443'),
        throwsA(isA<InvalidMintUrlException>()),
      );
    });
  });
}
