// ABOUTME: Unit tests for LNURL-pay, NIP-57 receipts, and D14 Lightning client.
// ABOUTME: Verifies BOLT11 amount guard, NIP-98 full-URL signing, and paging.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/cashu_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';
import 'package:wallet_repository/wallet_repository.dart';

const _bech32Charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';
const _bech32Generators = <int>[
  0x3b6a57b2,
  0x26508e6d,
  0x1ea119fa,
  0x3d4233dd,
  0x2a1462b3,
];

String _encodeBech32(String hrp, List<int> words) {
  final values = <int>[
    for (var i = 0; i < hrp.length; i++) hrp.codeUnitAt(i) >> 5,
    0,
    for (var i = 0; i < hrp.length; i++) hrp.codeUnitAt(i) & 31,
    ...words,
    0,
    0,
    0,
    0,
    0,
    0,
  ];
  var chk = 1;
  for (final value in values) {
    final top = chk >> 25;
    chk = ((chk & 0x1ffffff) << 5) ^ value;
    for (var i = 0; i < 5; i++) {
      if (((top >> i) & 1) != 0) chk ^= _bech32Generators[i];
    }
  }
  final poly = chk ^ 1;
  final checksum = List<int>.generate(6, (i) => (poly >> (5 * (5 - i))) & 31);
  final encoded = [...words, ...checksum].map((w) => _bech32Charset[w]).join();
  return '${hrp}1$encoded';
}

List<int> _bytesTo5Bits(Uint8List bytes) {
  final out = <int>[];
  var acc = 0;
  var bits = 0;
  for (final b in bytes) {
    acc = (acc << 8) | b;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      out.add((acc >> bits) & 31);
    }
  }
  if (bits > 0) out.add((acc << (5 - bits)) & 31);
  return out;
}

String _syntheticBolt11(String hrp, {Uint8List? descriptionHash32}) {
  final words = <int>[0, 0, 0, 0, 1, 2, 3];
  if (descriptionHash32 != null) {
    words
      ..add(23)
      ..add(52 >> 5)
      ..add(52 & 31)
      ..addAll(_bytesTo5Bits(descriptionHash32));
  }
  words.addAll(List<int>.filled(104, 0));
  return _encodeBech32(hrp, words);
}

void main() {
  const senderPriv =
      '1111111111111111111111111111111111111111111111111111111111111111';
  const senderPub =
      '4f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa';
  const recipientPub =
      '466d7fcae563e5cb09a0d1870bb580344804617879a14949cf22285f1bae3f27';
  const walletPub =
      'fff97bd5755eeea420453a14355235d382f6472f8568a18b2f057a1460297556';

  group('LNURL-pay and NIP-57 verification', () {
    test('resolves lud16 and decodes lud06 safely', () {
      expect(
        resolveLud16Url('alice@divine.video'),
        equals('https://divine.video/.well-known/lnurlp/alice'),
      );
      expect(
        () => resolveLud16Url('bad/name@divine.video'),
        throwsA(isA<LnurlZapException>()),
      );

      final lud06 = _encodeBech32(
        'lnurl',
        _bytesTo5Bits(
          Uint8List.fromList(
            utf8.encode('https://example.com/.well-known/lnurlp/bob'),
          ),
        ),
      );
      expect(
        decodeLud06Url(lud06),
        equals('https://example.com/.well-known/lnurlp/bob'),
      );

      final httpLud06 = _encodeBech32(
        'lnurl',
        _bytesTo5Bits(Uint8List.fromList(utf8.encode('http://evil.example'))),
      );
      expect(
        () => decodeLud06Url(httpLud06),
        throwsA(isA<LnurlZapException>()),
      );
    });

    test('fetches metadata, encodes query safely, and refuses mismatched '
        'BOLT11 invoice amounts', () async {
      final badInvoice = _syntheticBolt11('lnbc500n'); // 50 sats
      Uri? capturedCallbackUri;
      var bindDescription = true;

      final client = LnurlZapClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/.well-known/lnurlp/alice') {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'callback': 'https://pay.example.com/cb',
                'minSendable': 1000,
                'maxSendable': 1000000,
                'allowsNostr': true,
                'nostrPubkey': recipientPub,
                'commentAllowed': 100,
              }),
              200,
            );
          }
          capturedCallbackUri = request.url;
          final returnBad = request.url.queryParameters['amount'] == '22000';
          final description = request.url.queryParameters['nostr'];
          final goodInvoice = _syntheticBolt11(
            'lnbc210n',
            descriptionHash32: bindDescription && description != null
                ? sha256Bytes(utf8.encode(description))
                : null,
          );
          return http.Response(
            jsonEncode(<String, dynamic>{
              'pr': returnBad ? badInvoice : goodInvoice,
            }),
            200,
          );
        }),
      );

      final resolved = await client.fetchPayMetadata(
        lud16: 'alice@example.com',
      );
      expect(resolved.metadata.allowsNostr, isTrue);

      final signer = LocalNostrSigner(senderPriv);
      final lnurl = Zap.encodeLnurlLink(resolved.endpointUrl);
      const vidId =
          'cccccccccccccccccccccccccccccccc'
          'cccccccccccccccccccccccccccccccc';
      final zapReq = buildUnsignedZapRequest9734(
        senderPubkey: senderPub,
        target: const ZapTarget(
          recipientPubkey: recipientPub,
          videoEventId: vidId,
          videoAddressableCoord: '34236:$recipientPub:vid-1',
          videoKind: 34236,
        ),
        amountSats: 21,
        relays: const <String>['wss://relay.divine.video'],
        comment: 'a&b=c#d+e',
        lnurl: lnurl,
      );
      final signedReq = await signer.signEvent(zapReq);

      final result = await client.requestVerifiedInvoice(
        metadata: resolved.metadata,
        amountSats: 21,
        signedZapRequest9734: signedReq,
        comment: 'a&b=c#d+e',
      );
      expect(result.decoded.matchesExactSats(21), isTrue);
      expect(capturedCallbackUri?.queryParameters['amount'], equals('21000'));
      expect(capturedCallbackUri?.queryParameters['nostr'], isNotNull);
      expect(capturedCallbackUri?.queryParameters['lnurl'], lnurl);
      expect(decodeLud06Url(lnurl), resolved.endpointUrl);

      bindDescription = false;
      await expectLater(
        client.requestVerifiedInvoice(
          metadata: resolved.metadata,
          amountSats: 21,
          signedZapRequest9734: signedReq,
        ),
        throwsA(isA<LnurlZapException>()),
      );

      // Mismatched invoice (50 sats when 22 sats requested) must throw.
      await expectLater(
        client.requestVerifiedInvoice(
          metadata: resolved.metadata,
          amountSats: 22,
        ),
        throwsA(isA<LnurlZapException>()),
      );
    });

    test('verifyZapReceipt9735 verifies embedded 9734 signature, description '
        'hash, and BOLT11 amount', () async {
      final senderSigner = LocalNostrSigner(senderPriv);
      final serverSigner = LocalNostrSigner(
        '2222222222222222222222222222222222222222222222222222222222222222',
      );
      final unsigned9734 = buildUnsignedZapRequest9734(
        senderPubkey: senderPub,
        target: const ZapTarget(recipientPubkey: recipientPub),
        amountSats: 21,
        relays: const <String>['wss://relay.divine.video'],
        comment: 'great loop',
      );
      final signed9734 = (await senderSigner.signEvent(unsigned9734))!;
      final descJson = jsonEncode(signed9734.toJson());
      final descHash = sha256Bytes(Uint8List.fromList(utf8.encode(descJson)));
      final bolt11 = _syntheticBolt11('lnbc210n', descriptionHash32: descHash);

      final unsigned9735 = Event(
        recipientPub,
        WalletKind.zapReceipt,
        <List<String>>[
          <String>['p', recipientPub],
          <String>['bolt11', bolt11],
          <String>['description', descJson],
        ],
        '',
      );
      final signed9735 = (await serverSigner.signEvent(unsigned9735))!;

      final verified = verifyZapReceipt9735(
        signed9735,
        expectedLnurlPubkey: recipientPub,
      );
      expect(verified, isNotNull);
      expect(verified!.amountSats, equals(21));
      expect(verified.senderPubkey, equals(senderPub));
      expect(verified.comment, equals('great loop'));

      // Tampered invoice amount (50 sats vs 21 in 9734) must fail.
      final badBolt11 = _syntheticBolt11(
        'lnbc500n',
        descriptionHash32: descHash,
      );
      final tampered9735 = (await serverSigner.signEvent(
        Event(
          recipientPub,
          WalletKind.zapReceipt,
          <List<String>>[
            <String>['p', recipientPub],
            <String>['bolt11', badBolt11],
            <String>['description', descJson],
          ],
          '',
        ),
      ))!;
      expect(verifyZapReceipt9735(tampered9735), isNull);
    });
  });

  group('D14 LightningAddressClient', () {
    test(
      'handles GET/PUT/DELETE, 409 no_active_username, 400 mint_not_allowed,'
      ' paged full-URL NIP-98 quotes, unsafe quote IDs, and collected',
      () async {
        final seenAuthEvents = <Event>[];
        final signer = LocalNostrSigner(senderPriv);

        final client = LightningAddressClient(
          baseUrl: 'https://names.divine.video',
          signer: signer,
          expectedAccountPubkey: senderPub,
          httpClient: MockClient((request) async {
            final auth = request.headers['Authorization']!;
            expect(auth.startsWith('Nostr '), isTrue);
            final eventJson = utf8.decode(base64Decode(auth.substring(6)));
            final authEvent = Event.fromJson(
              jsonDecode(eventJson) as Map<String, dynamic>,
            );
            expect(authEvent.isValid, isTrue);
            expect(authEvent.isSigned, isTrue);
            seenAuthEvents.add(authEvent);

            if (request.method == 'GET' &&
                request.url.path == '/api/lightning/wallet') {
              return http.Response('', 404);
            }
            if (request.method == 'PUT' &&
                request.url.path == '/api/lightning/wallet') {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              if (body['mint_url'] == 'https://bad-mint.example.com') {
                return http.Response(
                  jsonEncode(<String, String>{'code': 'mint_not_allowed'}),
                  400,
                );
              }
              if (body['mint_url'] == 'https://no-user.example.com') {
                return http.Response(
                  jsonEncode(<String, String>{'code': 'no_active_username'}),
                  409,
                );
              }
              return http.Response(
                jsonEncode(<String, dynamic>{
                  'ok': true,
                  'wallet': <String, dynamic>{
                    'mint_url': body['mint_url'],
                    'wallet_pubkey': body['wallet_pubkey'],
                    'updated_at': 1765500000,
                  },
                  'lightning_address': 'alice@divine.video',
                }),
                200,
              );
            }
            if (request.method == 'GET' &&
                request.url.path == '/api/lightning/quotes') {
              final cursor = request.url.queryParameters['cursor'];
              if (cursor == null) {
                return http.Response(
                  jsonEncode(<String, dynamic>{
                    'ok': true,
                    'quotes': <Map<String, dynamic>>[
                      <String, dynamic>{
                        'mint_url': 'https://mint-1.example.com',
                        'quote_id': 'safe-quote-1',
                        'wallet_pubkey': walletPub,
                        'expires_at': 1765503600,
                      },
                      <String, dynamic>{
                        'mint_url': 'https://mint-1.example.com',
                        'quote_id': '../escape',
                        'wallet_pubkey': walletPub,
                        'expires_at': 1765503600,
                      },
                    ],
                    'next_cursor': 'page-2',
                  }),
                  200,
                );
              }
              return http.Response(
                jsonEncode(<String, dynamic>{
                  'ok': true,
                  'quotes': const <Map<String, dynamic>>[],
                  'next_cursor': null,
                }),
                200,
              );
            }
            if (request.method == 'POST' &&
                request.url.path == '/api/lightning/quotes/collected') {
              return http.Response(
                jsonEncode(<String, dynamic>{'ok': true, 'updated': 1}),
                200,
              );
            }
            if (request.method == 'DELETE' &&
                request.url.path == '/api/lightning/wallet') {
              return http.Response(
                jsonEncode(<String, dynamic>{'ok': true}),
                200,
              );
            }
            return http.Response('not found', 404);
          }),
        );

        expect(await client.getWallet(), isNull);

        final notAllowed = await client.putWallet(
          mintUrl: 'https://bad-mint.example.com',
          walletPubkeyXOnly: walletPub,
        );
        expect(
          notAllowed.status,
          equals(LightningWalletPutStatus.mintNotAllowed),
        );

        final noUser = await client.putWallet(
          mintUrl: 'https://no-user.example.com',
          walletPubkeyXOnly: walletPub,
        );
        expect(
          noUser.status,
          equals(LightningWalletPutStatus.noActiveUsername),
        );

        final ok = await client.putWallet(
          mintUrl: 'https://mint-1.example.com',
          walletPubkeyXOnly: walletPub,
        );
        expect(ok.status, equals(LightningWalletPutStatus.ok));
        expect(ok.registration?.lightningAddress, equals('alice@divine.video'));

        final page1 = await client.getQuotesPage();
        expect(page1?.quotes, hasLength(1));
        expect(page1!.quotes.single.quoteId, equals('safe-quote-1'));
        expect(page1.nextCursor, equals('page-2'));

        final page2 = await client.getQuotesPage(cursor: page1.nextCursor);
        expect(page2?.quotes, isEmpty);

        // Verify NIP-98 `u` tag signed the FULL URL including `?cursor=page-2`.
        final cursorAuth = seenAuthEvents.last;
        final uTag = cursorAuth.tags.firstWhere((t) => t[0] == 'u')[1];
        expect(
          uTag,
          equals(
            'https://names.divine.video/api/lightning/quotes?cursor=page-2',
          ),
        );

        expect(
          await client.markQuotesCollected(
            const <({String mintUrl, String quoteId})>[
              (mintUrl: 'https://mint-1.example.com', quoteId: 'safe-quote-1'),
            ],
          ),
          isTrue,
        );
        // Verify POST carried a `payload` sha256 tag.
        expect(
          seenAuthEvents.last.tags.any((t) => t[0] == 'payload'),
          isTrue,
        );
        expect(await client.deleteWallet(), isTrue);

        // Unsafe quote IDs must be rejected.
        for (final bad in const <String>[
          '',
          '.',
          '..',
          'a/b',
          'a?b',
          'a#b',
          'a%20b',
          r'a\b',
        ]) {
          expect(isSafeMintQuoteId(bad), isFalse, reason: bad);
        }
        expect(
          isSafeMintQuoteId('9d745270-1405-46de-b5c5-e2762b4f5e00'),
          isTrue,
        );
      },
    );
  });
}
