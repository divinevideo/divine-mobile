// ABOUTME: Unit tests for CashuMintClient NUT-00..07 endpoints and D12 guards.

import 'dart:convert';

import 'package:cashu_client/cashu_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import '../../fixtures/bolt11_test_helper.dart';
import '../../fixtures/interop_vectors.dart';

void main() {
  group('CashuMintClient', () {
    test('normalizes mintUrl on construction and rejects invalid URLs', () {
      final client = CashuMintClient(
        'https://Mint-1.Example.com///',
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      expect(client.mintUrl, equals('https://mint-1.example.com'));
      client.close();

      expect(
        () => CashuMintClient('http://mint-1.example.com'),
        throwsA(isA<InvalidMintUrlException>()),
      );
    });

    test('getInfo rejects over-nested capability metadata', () async {
      Object nested = 'capability';
      for (var level = 0; level < 33; level++) {
        nested = <Object>[nested];
      }
      final client = CashuMintClient(
        'https://mint-1.example.com',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'nuts': {'4': nested},
            }),
            200,
          ),
        ),
      );
      await expectLater(
        client.getInfo(),
        throwsA(isA<CashuMintHttpException>()),
      );
    });

    test('getInfo parses NUT-06 capabilities', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, equals('GET'));
        expect(
          request.url.toString(),
          equals('https://mint-1.example.com/v1/info'),
        );
        return http.Response(
          jsonEncode(<String, dynamic>{
            'name': 'Test Mint',
            'version': 'Nutshell/0.16.0',
            'nuts': <String, dynamic>{
              '4': <String, dynamic>{'disabled': false},
              '5': <String, dynamic>{'disabled': true},
              '7': <String, dynamic>{'supported': true},
              '11': <String, dynamic>{'supported': true},
              '12': <String, dynamic>{'supported': true},
            },
          }),
          200,
        );
      });

      final client = CashuMintClient(
        'https://mint-1.example.com',
        httpClient: mockClient,
      );
      final info = await client.getInfo();
      expect(info.name, equals('Test Mint'));
      expect(info.supportsNut(4), isTrue);
      expect(info.supportsNut(5), isFalse);
      expect(info.supportsNut(7), isTrue);
      expect(info.supportsNut(11), isTrue);
      expect(info.supportsNut(12), isTrue);
      expect(info.supportsNut(99), isFalse);
    });

    test(
      'getSupportedActiveKeysets filters inactive, non-sat, and D12 02 keysets',
      () async {
        final v3Id = '02${'f' * 64}';
        final mockClient = MockClient((request) async {
          expect(request.url.path, equals('/v1/keysets'));
          return http.Response(
            jsonEncode(<String, dynamic>{
              'keysets': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': InteropVectors.vector7IdV1,
                  'unit': 'sat',
                  'active': true,
                  'input_fee_ppk': 100,
                },
                <String, dynamic>{
                  'id': InteropVectors.vector7IdV2,
                  'unit': 'sat',
                  'active': false,
                },
                <String, dynamic>{'id': v3Id, 'unit': 'sat', 'active': true},
                <String, dynamic>{
                  'id': InteropVectors.vector5KeysetId,
                  'unit': 'usd',
                  'active': true,
                },
              ],
            }),
            200,
          );
        });

        final client = CashuMintClient(
          'https://mint-1.example.com',
          httpClient: mockClient,
        );
        final activeSat = await client.getSupportedActiveKeysets();
        expect(activeSat, hasLength(1));
        expect(activeSat.single.id, equals(InteropVectors.vector7IdV1));
        expect(activeSat.single.feeForProofCount(1), equals(1));
        expect(activeSat.single.feeForProofCount(11), equals(2));
        expect(activeSat.single.feeForProofCount(0), equals(0));
      },
    );

    test('getKeys validates keysetId against D12 and parses keys', () async {
      final mockClient = MockClient((request) async {
        expect(
          request.url.path,
          equals('/v1/keys/${InteropVectors.vector7IdV1}'),
        );
        return http.Response(
          jsonEncode(<String, dynamic>{
            'keysets': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': InteropVectors.vector7IdV1,
                'unit': 'sat',
                'keys': <String, String>{
                  for (final entry in InteropVectors.vector7Keys.entries)
                    '${entry.key}': entry.value,
                },
              },
            ],
          }),
          200,
        );
      });

      final client = CashuMintClient(
        'https://mint-1.example.com',
        httpClient: mockClient,
      );
      final keys = await client.getKeys(keysetId: InteropVectors.vector7IdV1);
      expect(
        keys.single.publicKeyForAmount(8),
        equals(InteropVectors.vector6MintPubkey8),
      );

      expect(
        () => client.getKeys(keysetId: '02${'a' * 64}'),
        throwsA(isA<UnsupportedKeysetVersionException>()),
      );
    });

    test('getKeys verifies v2 keyset IDs including fee metadata', () async {
      final client = CashuMintClient(
        'https://mint-1.example.com',
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'keysets': [
                {
                  'id': InteropVectors.vector7IdV2WithFee100,
                  'unit': 'sat',
                  'input_fee_ppk': 100,
                  'keys': {
                    for (final entry in InteropVectors.vector7Keys.entries)
                      '${entry.key}': entry.value,
                  },
                },
              ],
            }),
            200,
          );
        }),
      );
      final keys = await client.getKeys(
        keysetId: InteropVectors.vector7IdV2WithFee100,
      );
      expect(keys.single.keys, equals(InteropVectors.vector7Keys));
    });

    test('getKeys verifies keysets with unsigned wire denominations', () async {
      const largeAmount = '9223372036854775808';
      for (final id in [
        '00f79b1f58098df8',
        '0171d28fe9cf71351505a7811517578fc9c93f7c837486c3fceb0d7d358daa2dd9',
      ]) {
        final client = CashuMintClient(
          'https://mint-1.example.com',
          httpClient: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'keysets': [
                  {
                    'id': id,
                    'unit': 'sat',
                    'keys': {
                      largeAmount: InteropVectors.vector7Keys[2],
                      '1': InteropVectors.vector7Keys[1],
                    },
                  },
                ],
              }),
              200,
            );
          }),
        );
        final keyset = (await client.getKeys(keysetId: id)).single;
        expect(keyset.keys, {1: InteropVectors.vector7Keys[1]});
        expect(keyset.largeDenominationKeys, {
          BigInt.parse(largeAmount): InteropVectors.vector7Keys[2],
        });
      }
    });

    test('getKeys rejects keys that do not derive the returned ID', () async {
      for (final id in [
        InteropVectors.vector7IdV2,
        InteropVectors.vector7IdV1,
      ]) {
        final client = CashuMintClient(
          'https://mint-1.example.com',
          httpClient: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'keysets': [
                  {
                    'id': id,
                    'unit': 'sat',
                    'keys': {'8': InteropVectors.vector7Keys[8]},
                  },
                ],
              }),
              200,
            );
          }),
        );
        await expectLater(
          client.getKeys(keysetId: id),
          throwsA(
            isA<CashuMintHttpException>().having(
              (error) => error.message,
              'message',
              'Mint keys do not match their keyset ID',
            ),
          ),
        );
      }
    });

    test('mint quote, check quote, and mintTokens roundtrip', () async {
      final invoice10 = buildSyntheticBolt11();
      final mockClient = MockClient((request) async {
        if (request.url.path == '/v1/mint/quote/bolt11' &&
            request.method == 'POST') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'quote': 'q-mint-1',
              'request': invoice10,
              'state': 'UNPAID',
              'amount': 10,
              'unit': 'sat',
              'expiry': 1765500999,
            }),
            200,
          );
        }
        if (request.url.path == '/v1/mint/quote/bolt11/q-mint-1') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'quote': 'q-mint-1',
              'request': invoice10,
              'state': 'PAID',
              'amount': 10,
              'unit': 'sat',
            }),
            200,
          );
        }
        if (request.url.path == '/v1/mint/bolt11') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'signatures': <Map<String, dynamic>>[
                <String, dynamic>{
                  'amount': 8,
                  'id': InteropVectors.vector6KeysetId,
                  'C_': InteropVectors.vector6CPrime,
                  'dleq': <String, String>{
                    'e': InteropVectors.vector6DleqE,
                    's': InteropVectors.vector6DleqS,
                  },
                },
              ],
            }),
            200,
          );
        }
        return http.Response('not found', 404);
      });

      final client = CashuMintClient(
        'https://mint-1.example.com',
        httpClient: mockClient,
      );
      final quote = await client.requestMintQuote(amount: 10);
      expect(quote.state, equals(MintQuoteState.unpaid));

      final paid = await client.checkMintQuote('q-mint-1');
      expect(paid.state, equals(MintQuoteState.paid));

      final blinded = blindMessage(
        secret: InteropVectors.vector4CaseBSecret,
        amount: 8,
        keysetId: InteropVectors.vector6KeysetId,
        blindingFactorHex: InteropVectors.vector6BlindingFactorR,
      );
      final sigs = await client.mintTokens(
        quoteId: 'q-mint-1',
        outputs: <BlindedMessage>[blinded.message],
      );
      expect(sigs, hasLength(1));
      expect(sigs.single.c_, equals(InteropVectors.vector6CPrime));
      expect(sigs.single.dleq?.e, equals(InteropVectors.vector6DleqE));
    });

    test('NUT-20 locked mint quote, signed mintTokens, and invoice amount '
        'verification', () async {
      final invoice21 = buildSyntheticBolt11(hrp: 'lnbc210n');
      final invoiceWrong = buildSyntheticBolt11(hrp: 'lnbc500n');
      final invoice23 = buildSyntheticBolt11(hrp: 'lnbc230n');
      Map<String, dynamic>? quoteReqBody;
      Map<String, dynamic>? mintReqBody;

      final client = CashuMintClient(
        'https://mint-1.example.com',
        httpClient: MockClient((request) async {
          if (request.url.path == '/v1/mint/quote/bolt11') {
            quoteReqBody = jsonDecode(request.body) as Map<String, dynamic>;
            final requested = quoteReqBody!['amount'] as int;
            return http.Response(
              jsonEncode(<String, dynamic>{
                'quote': InteropVectors.vector10QuoteId,
                'request': switch (requested) {
                  21 => invoice21,
                  23 => invoice23,
                  _ => invoiceWrong,
                },
                'state': 'PAID',
                'amount': requested == 23 ? 50 : requested,
                'unit': requested == 24 ? 'usd' : 'sat',
                'pubkey': InteropVectors.walletPubkeyOddEvenYCompressed,
              }),
              200,
            );
          }
          if (request.url.path == '/v1/mint/bolt11') {
            mintReqBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode(<String, dynamic>{
                'signatures': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'amount': 8,
                    'id': InteropVectors.vector6KeysetId,
                    'C_': InteropVectors.vector6CPrime,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('not found', 404);
        }),
      );

      final quote = await client.requestMintQuote(
        amount: 21,
        pubkey: InteropVectors.walletPubkeyOddXOnly,
      );
      expect(
        quoteReqBody?['pubkey'],
        equals(InteropVectors.walletPubkeyOddEvenYCompressed),
      );
      expect(
        quote.pubkey,
        equals(InteropVectors.walletPubkeyOddEvenYCompressed),
      );

      const outputs = <BlindedMessage>[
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
      final sig = signNut20MintQuote(
        quoteId: InteropVectors.vector10QuoteId,
        outputs: outputs,
        privateKeyHex: InteropVectors.walletPrivkeyOdd,
        expectedLockPubkey: quote.pubkey,
        auxRandHex: InteropVectors.zeroAuxRand,
      );
      await client.mintTokens(
        quoteId: InteropVectors.vector10QuoteId,
        outputs: outputs,
        signature: sig,
      );
      expect(mintReqBody?['quote'], equals(InteropVectors.vector10QuoteId));
      expect(
        mintReqBody?['signature'],
        equals(InteropVectors.vector10ZeroAuxSignature),
      );

      // Reject a mismatched invoice, a matching invoice for a changed
      // quote amount, and a quote that uses a different unit.
      for (final amount in [22, 23, 24]) {
        await expectLater(
          client.requestMintQuote(amount: amount),
          throwsA(
            isA<CashuMintHttpException>().having(
              (e) => e.message,
              'message',
              contains('does not match'),
            ),
          ),
        );
      }
    });

    test('NUT-09 restore returns paired outputs and signatures and rejects '
        'mismatched lengths', () async {
      const output = BlindedMessage(
        amount: 8,
        id: InteropVectors.vector6KeysetId,
        b_: InteropVectors.vector6BPrime,
      );
      final client = CashuMintClient(
        'https://mint-1.example.com',
        httpClient: MockClient((request) async {
          expect(request.url.path, equals('/v1/restore'));
          return http.Response(
            jsonEncode(<String, dynamic>{
              'outputs': <Map<String, dynamic>>[output.toJson()],
              'signatures': <Map<String, dynamic>>[
                <String, dynamic>{
                  'amount': 8,
                  'id': InteropVectors.vector6KeysetId,
                  'C_': InteropVectors.vector6CPrime,
                  'dleq': <String, String>{
                    'e': InteropVectors.vector6DleqE,
                    's': InteropVectors.vector6DleqS,
                  },
                },
              ],
            }),
            200,
          );
        }),
      );

      final restored = await client.restore(const <BlindedMessage>[output]);
      expect(restored.isEmpty, isFalse);
      expect(restored.outputs, equals(const <BlindedMessage>[output]));
      expect(
        restored.signatures.single.c_,
        equals(InteropVectors.vector6CPrime),
      );

      expect(
        () => client.restore(const <BlindedMessage>[]),
        throwsA(isA<ArgumentError>()),
      );

      final badClient = CashuMintClient(
        'https://mint-1.example.com',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode(<String, dynamic>{
              'outputs': <Map<String, dynamic>>[output.toJson()],
              'signatures': const <Map<String, dynamic>>[],
            }),
            200,
          ),
        ),
      );
      await expectLater(
        badClient.restore(const <BlindedMessage>[output]),
        throwsA(isA<CashuMintHttpException>()),
      );
    });

    test(
      'CashuMintHttpException classifies refusal, pending, and unreachable',
      () {
        const spent = CashuMintHttpException(
          'already spent',
          statusCode: 400,
          mintErrorCode: CashuMintErrorCode.proofsAlreadySpent,
        );
        expect(spent.isMintRefusal, isTrue);
        expect(spent.isPendingMintError, isFalse);
        expect(spent.isUnreachable, isFalse);

        const pending = CashuMintHttpException(
          'pending',
          statusCode: 400,
          mintErrorCode: CashuMintErrorCode.proofsPending,
        );
        expect(pending.isMintRefusal, isTrue);
        expect(pending.isPendingMintError, isTrue);
        expect(pending.isUnreachable, isFalse);

        const network = CashuMintHttpException('socket error');
        expect(network.isMintRefusal, isFalse);
        expect(network.isUnreachable, isTrue);

        const gateway = CashuMintHttpException('bad gateway', statusCode: 503);
        expect(gateway.isMintRefusal, isFalse);
        expect(gateway.isUnreachable, isTrue);

        const perRequest500 = CashuMintHttpException(
          'internal',
          statusCode: 500,
        );
        expect(perRequest500.isMintRefusal, isFalse);
        expect(perRequest500.isUnreachable, isFalse);
      },
    );

    test(
      'swap and melt strip dleq, stringify witness, and enforce D12',
      () async {
        final parsed = CashuProof.fromJson(
          jsonDecode(InteropVectors.vector6ProofJsonString)
              as Map<String, dynamic>,
        );
        final signed = signP2pkProof(
          parsed,
          InteropVectors.walletPrivkeyOdd,
          auxRandHex: InteropVectors.zeroAuxRand,
        );
        final output = blindMessage(
          secret: InteropVectors.vector5Proof1Secret,
          amount: 8,
          keysetId: InteropVectors.vector6KeysetId,
        );

        final mockClient = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (request.url.path == '/v1/swap') {
            final inputs = body['inputs'] as List<dynamic>;
            final input0 = inputs.single as Map<String, dynamic>;
            expect(input0.containsKey('dleq'), isFalse);
            expect(input0['witness'], isA<String>());
            return http.Response(
              jsonEncode(<String, dynamic>{
                'signatures': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'amount': 8,
                    'id': InteropVectors.vector6KeysetId,
                    'C_': InteropVectors.vector6CPrime,
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path == '/v1/melt/quote/bolt11') {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'quote': 'q-melt-1',
                'amount': 8,
                'fee_reserve': 1,
                'state': 'UNPAID',
              }),
              200,
            );
          }
          if (request.url.path == '/v1/melt/bolt11') {
            final inputs = body['inputs'] as List<dynamic>;
            final input0 = inputs.single as Map<String, dynamic>;
            expect(input0.containsKey('dleq'), isFalse);
            expect(input0['witness'], isA<String>());
            return http.Response(
              jsonEncode(<String, dynamic>{
                'quote': 'q-melt-1',
                'amount': 8,
                'fee_reserve': 1,
                'state': 'PAID',
                'payment_preimage': 'deadbeef',
                'change': <Map<String, dynamic>>[],
              }),
              200,
            );
          }
          return http.Response('not found', 404);
        });

        final client = CashuMintClient(
          'https://mint-1.example.com',
          httpClient: mockClient,
        );
        final swapped = await client.swap(
          inputs: <CashuProof>[signed],
          outputs: <BlindedMessage>[output.message],
        );
        expect(swapped, hasLength(1));

        final meltQuote = await client.requestMeltQuote(request: 'lnbc80n1...');
        expect(meltQuote.feeReserve, equals(1));
        expect(meltQuote.state, equals(MeltQuoteState.unpaid));

        final melted = await client.meltTokens(
          quoteId: 'q-melt-1',
          inputs: <CashuProof>[signed],
        );
        expect(melted.state, equals(MeltQuoteState.paid));
        expect(melted.paymentPreimage, equals('deadbeef'));

        // D12: refuses 02 keyset input before making network request.
        final badInput = signed.copyWith(id: '02${'b' * 64}');
        expect(
          () => client.swap(
            inputs: <CashuProof>[badInput],
            outputs: <BlindedMessage>[output.message],
          ),
          throwsA(isA<UnsupportedKeysetVersionException>()),
        );
      },
    );

    test('melts with blank outputs and unblinds returned change', () async {
      final blank = blindMessage(
        secret: InteropVectors.vector4CaseBSecret,
        amount: 0,
        keysetId: InteropVectors.vector6KeysetId,
        blindingFactorHex: InteropVectors.vector6BlindingFactorR,
      );
      final client = CashuMintClient(
        InteropVectors.vector5Mint,
        httpClient: MockClient((request) async {
          expect(request.url.path, '/v1/melt/bolt11');
          expect(
            jsonDecode(request.body),
            containsPair('outputs', [
              {
                'amount': 0,
                'id': InteropVectors.vector6KeysetId,
                'B_': InteropVectors.vector6BPrime,
              },
            ]),
          );
          return http.Response(
            jsonEncode(const {
              'quote': 'q-melt-change',
              'amount': 8,
              'fee_reserve': 8,
              'state': 'PAID',
              'change': [
                {
                  'amount': 8,
                  'id': InteropVectors.vector6KeysetId,
                  'C_': InteropVectors.vector6CPrime,
                  'dleq': {
                    'e': InteropVectors.vector6DleqE,
                    's': InteropVectors.vector6DleqS,
                  },
                },
              ],
            }),
            200,
          );
        }),
      );
      final melted = await client.meltTokens(
        quoteId: 'q-melt-change',
        inputs: const [
          CashuProof(
            id: InteropVectors.vector5KeysetId,
            amount: 16,
            secret: InteropVectors.vector5Proof2Secret,
            c: InteropVectors.vector5Proof2C,
          ),
        ],
        outputs: [blank.message],
      );

      final change = unblindSignature(
        signature: melted.change.single,
        output: blank,
        mintPublicKeyHex: InteropVectors.vector6MintPubkey8,
        requireDleq: true,
      );
      expect(change.amount, 8);
      expect(change.c, InteropVectors.vector6C);
    });

    test(
      'rejects blank mint and swap outputs and nonblank melt outputs',
      () async {
        const blank = BlindedMessage(
          amount: 0,
          id: InteropVectors.vector6KeysetId,
          b_: InteropVectors.vector6BPrime,
        );
        const nonblank = BlindedMessage(
          amount: 8,
          id: InteropVectors.vector6KeysetId,
          b_: InteropVectors.vector6BPrime,
        );
        final client = CashuMintClient(
          InteropVectors.vector5Mint,
          httpClient: MockClient(
            (_) async => throw StateError('Unexpected request'),
          ),
        );

        await expectLater(
          client.mintTokens(quoteId: 'q1', outputs: const [blank]),
          throwsArgumentError,
        );
        await expectLater(
          client.swap(inputs: const [], outputs: const [blank]),
          throwsArgumentError,
        );
        await expectLater(
          client.meltTokens(
            quoteId: 'q1',
            inputs: const [],
            outputs: const [nonblank],
          ),
          throwsArgumentError,
        );
      },
    );

    test('checkProofStates and mint error parsing work cleanly', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/v1/checkstate') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'states': <Map<String, dynamic>>[
                <String, dynamic>{
                  'Y': InteropVectors.vector6Y,
                  'state': 'UNSPENT',
                },
                <String, dynamic>{
                  'Y': InteropVectors.vector6BPrime,
                  'state': 'SPENT',
                  'witness': '{"signatures":["abc"]}',
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/v1/melt/quote/bolt11/q-err') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'detail': 'Token already spent.',
              'code': 11001,
            }),
            400,
          );
        }
        return http.Response('not json', 500);
      });

      final client = CashuMintClient(
        'https://mint-1.example.com',
        httpClient: mockClient,
      );
      final states = await client.checkProofStates(<String>[
        InteropVectors.vector6Y,
        InteropVectors.vector6BPrime,
      ]);
      expect(states[0].state, equals(ProofSpendState.unspent));
      expect(states[1].state, equals(ProofSpendState.spent));

      await expectLater(
        () => client.checkMeltQuote('q-err'),
        throwsA(
          isA<CashuMintHttpException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.mintErrorCode, 'mintErrorCode', 11001)
              .having((e) => e.detail, 'detail', 'Token already spent.'),
        ),
      );
    });

    test(
      'handles transport errors, malformed bodies, and validation guards',
      () async {
        CashuMintClient('https://mint-1.example.com').close();

        final badClient = CashuMintClient(
          'https://mint-1.example.com',
          httpClient: MockClient((request) async {
            if (request.url.path == '/v1/info') {
              throw Exception('socket closed');
            }
            if (request.url.path == '/v1/keysets') {
              return http.Response('[]', 200);
            }
            if (request.url.path == '/v1/keys') {
              return http.Response('{}', 200);
            }
            if (request.url.path == '/v1/checkstate') {
              return http.Response('{}', 200);
            }
            if (request.url.path == '/v1/mint/bolt11') {
              return http.Response('{}', 200);
            }
            if (request.url.path == '/v1/swap') {
              throw Exception('reset');
            }
            return http.Response('error', 502);
          }),
        );

        await expectLater(
          badClient.getInfo,
          throwsA(isA<CashuMintHttpException>()),
        );
        await expectLater(
          badClient.getKeysets,
          throwsA(isA<CashuMintHttpException>()),
        );
        await expectLater(
          badClient.getKeys,
          throwsA(isA<CashuMintHttpException>()),
        );
        await expectLater(
          () => badClient.checkProofStates(<String>[InteropVectors.vector6Y]),
          throwsA(isA<CashuMintHttpException>()),
        );
        await expectLater(
          () => badClient.mintTokens(
            quoteId: 'q1',
            outputs: const <BlindedMessage>[],
          ),
          throwsA(isA<CashuMintHttpException>()),
        );
        await expectLater(
          () => badClient.swap(
            inputs: const <CashuProof>[],
            outputs: const <BlindedMessage>[],
          ),
          throwsA(isA<CashuMintHttpException>()),
        );
        await expectLater(
          () => badClient.requestMintQuote(amount: 0),
          throwsArgumentError,
        );
        await expectLater(
          () => badClient.checkMintQuote('missing'),
          throwsA(
            isA<CashuMintHttpException>().having(
              (e) => e.statusCode,
              'statusCode',
              502,
            ),
          ),
        );
      },
    );
  });
}
