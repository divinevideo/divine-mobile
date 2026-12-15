// ABOUTME: End-to-end unit tests for CashuWalletRepository and WAL recovery.
// ABOUTME: Uses synthetic keys, mocked mint HTTP, and mocked NostrClient.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/cashu_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';
import 'package:wallet_repository/wallet_repository.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockWalletLocalStore extends Mock implements WalletLocalStore {}

class _RefusingSigner implements NostrSigner {
  @override
  Future<String?> getPublicKey() async =>
      '4f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa';

  @override
  Future<Event?> signEvent(Event event) async =>
      throw const SignerRequestRefusedException('sign_event');

  @override
  Future<Map<dynamic, dynamic>?> getRelays() async => <dynamic, dynamic>{};

  @override
  Future<String?> encrypt(String pubkey, String plaintext) async => null;

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) async => null;

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) async =>
      throw const SignerRequestRefusedException('nip44_encrypt');

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) async =>
      throw const SignerRequestRefusedException('nip44_decrypt');

  @override
  void close() {}
}

/// Signer that answers as a different account: it encrypts for the wallet
/// but returns events re-authored and validly signed by another key.
class _OtherAccountSigner implements NostrSigner {
  _OtherAccountSigner(
    String walletPriv,
    String otherPriv, {
    this.preserveAuthor = false,
  }) : _wallet = LocalNostrSigner(walletPriv),
       _other = LocalNostrSigner(otherPriv);

  final LocalNostrSigner _wallet;
  final LocalNostrSigner _other;
  final bool preserveAuthor;

  @override
  Future<String?> getPublicKey() => _wallet.getPublicKey();

  @override
  Future<Event?> signEvent(Event event) async {
    final otherPub = await _other.getPublicKey();
    return _other.signEvent(
      Event(
        preserveAuthor ? event.pubkey : otherPub!,
        event.kind,
        event.tags,
        event.content,
        createdAt: event.createdAt,
      ),
    );
  }

  @override
  Future<Map<dynamic, dynamic>?> getRelays() async => <dynamic, dynamic>{};

  @override
  Future<String?> encrypt(String pubkey, String plaintext) =>
      _wallet.encrypt(pubkey, plaintext);

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) =>
      _wallet.decrypt(pubkey, ciphertext);

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) =>
      _wallet.nip44Encrypt(pubkey, plaintext);

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) =>
      _wallet.nip44Decrypt(pubkey, ciphertext);

  @override
  void close() {}
}

/// Synthetic local mint simulator that produces real secp256k1 blind
/// signatures (NUT-00 + NUT-12 DLEQ) and supports NUT-09 restore, NUT-07
/// checkstate, NUT-04/20 mint quotes, and NUT-05 melt quotes!
class _SyntheticMint {
  _SyntheticMint() {
    // Deterministic private scalars for denominations 1..128.
    for (var bit = 0; bit < 8; bit++) {
      final denom = 1 << bit;
      final scalar = BigInt.from(bit + 2);
      _privScalars[denom] = scalar;
      final pub = encodePointCompressedHex((secp256k1G * scalar)!);
      _pubKeys[denom] = pub;
    }
    keysetId = deriveKeysetIdV1(_pubKeys);
  }

  bool supportsNut09 = true;
  bool supportsNut08 = true;
  bool withholdMeltChange = false;
  bool restoreDropFirst = false;
  int? meltStatusAmountOverride;
  bool failMintHttpOnce = false;
  MeltQuoteState meltOutcome = MeltQuoteState.paid;
  bool failMeltTransport = false;
  bool meltVerifyUnpaid = false;
  bool losePaidMeltResponse = false;
  bool refuseMelt = false;
  int? meltQuoteAmountOverride;
  bool paidMeltResponseLost = false;
  int meltCalls = 0;
  int _meltAmount = 0;

  final Map<int, BigInt> _privScalars = <int, BigInt>{};
  final Map<int, String> _pubKeys = <int, String>{};
  late final String keysetId;

  final Map<
    String,
    ({int amount, MintQuoteState state, String? pubkey, int? expiry})
  >
  mintQuotes =
      <
        String,
        ({int amount, MintQuoteState state, String? pubkey, int? expiry})
      >{};
  final Map<String, ({BlindedMessage output, BlindSignature sig})> issued =
      <String, ({BlindedMessage output, BlindSignature sig})>{};
  final Set<String> spentYs = <String>{};
  int restoreCalls = 0;
  int swapCalls = 0;
  bool loseSwapResponseOnce = false;

  MockClient createHttpClient() => MockClient(_handle);

  Future<http.Response> _handle(http.Request request) async {
    final path = request.url.path;
    if (request.method == 'GET' && path == '/v1/info') {
      return http.Response(
        jsonEncode(<String, dynamic>{
          'name': 'Synthetic Test Mint',
          'nuts': <String, dynamic>{
            '4': <String, dynamic>{'disabled': false},
            '5': <String, dynamic>{'disabled': false},
            '7': <String, dynamic>{'supported': true},
            '8': <String, dynamic>{'supported': supportsNut08},
            '9': <String, dynamic>{'supported': supportsNut09},
            '11': <String, dynamic>{'supported': true},
            '12': <String, dynamic>{'supported': true},
            '20': <String, dynamic>{'supported': true},
          },
        }),
        200,
      );
    }
    if (request.method == 'GET' && path == '/v1/keysets') {
      return http.Response(
        jsonEncode(<String, dynamic>{
          'keysets': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': keysetId,
              'unit': 'sat',
              'active': true,
              'input_fee_ppk': 0,
            },
          ],
        }),
        200,
      );
    }
    if (request.method == 'GET' && path.startsWith('/v1/keys')) {
      return http.Response(
        jsonEncode(<String, dynamic>{
          'keysets': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': keysetId,
              'unit': 'sat',
              'keys': <String, String>{
                for (final e in _pubKeys.entries) e.key.toString(): e.value,
              },
            },
          ],
        }),
        200,
      );
    }
    if (request.method == 'POST' && path == '/v1/mint/quote/bolt11') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final amount = body['amount'] as int;
      final quoteId = 'q-${mintQuotes.length + 1}';
      mintQuotes[quoteId] = (
        amount: amount,
        state: MintQuoteState.unpaid,
        pubkey: body['pubkey'] as String?,
        expiry: 1765503600,
      );
      return http.Response(
        jsonEncode(<String, dynamic>{
          'quote': quoteId,
          'request': _bolt11ForSats(amount),
          'state': 'UNPAID',
          'amount': amount,
          'unit': 'sat',
          'expiry': 1765503600,
          if (body['pubkey'] != null) 'pubkey': body['pubkey'],
        }),
        200,
      );
    }
    if (request.method == 'GET' && path.startsWith('/v1/mint/quote/bolt11/')) {
      final quoteId = Uri.decodeComponent(
        path.substring('/v1/mint/quote/bolt11/'.length),
      );
      final q = mintQuotes[quoteId];
      if (q == null) return http.Response('not found', 404);
      return http.Response(
        jsonEncode(<String, dynamic>{
          'quote': quoteId,
          'request': _bolt11ForSats(q.amount),
          'state': q.state.name.toUpperCase(),
          'amount': q.amount,
          'unit': 'sat',
          'expiry': q.expiry,
          if (q.pubkey != null) 'pubkey': q.pubkey,
        }),
        200,
      );
    }
    if (request.method == 'POST' && path == '/v1/mint/bolt11') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final quoteId = body['quote'] as String;
      final q = mintQuotes[quoteId];
      if (q == null) return http.Response('not found', 404);
      final outputs = (body['outputs'] as List<dynamic>)
          .map((o) => BlindedMessage.fromJson(o as Map<String, dynamic>))
          .toList();
      if (q.pubkey != null) {
        final sig = body['signature'] as String?;
        if (sig == null ||
            !verifyNut20MintQuoteSignature(
              quoteId: quoteId,
              outputs: outputs,
              signatureHex: sig,
              pubkeyHex: q.pubkey!,
            )) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'detail': 'Signature missing or invalid',
              'code': 20008,
            }),
            400,
          );
        }
      }
      final sigs = outputs.map(_signOutput).toList();
      mintQuotes[quoteId] = (
        amount: q.amount,
        state: MintQuoteState.issued,
        pubkey: q.pubkey,
        expiry: q.expiry,
      );
      if (failMintHttpOnce) {
        failMintHttpOnce = false;
        // Simulate network drop AFTER mint signed outputs!
        throw http.ClientException('connection reset after mint');
      }
      return http.Response(
        jsonEncode(<String, dynamic>{
          'signatures': sigs.map((s) => s.toJson()).toList(),
        }),
        200,
      );
    }
    if (request.method == 'POST' && path == '/v1/swap') {
      swapCalls++;
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final inputs = (body['inputs'] as List<dynamic>)
          .map((p) => CashuProof.fromJson(p as Map<String, dynamic>))
          .toList();
      final outputs = (body['outputs'] as List<dynamic>)
          .map((o) => BlindedMessage.fromJson(o as Map<String, dynamic>))
          .toList();
      for (final input in inputs) {
        final y = computeProofYHex(input.secret);
        if (spentYs.contains(y)) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'detail': 'Token already spent',
              'code': CashuMintErrorCode.proofsAlreadySpent,
            }),
            400,
          );
        }
      }
      for (final input in inputs) {
        spentYs.add(computeProofYHex(input.secret));
      }
      final sigs = outputs.map(_signOutput).toList();
      if (loseSwapResponseOnce) {
        loseSwapResponseOnce = false;
        return http.Response('bad gateway', 502);
      }
      return http.Response(
        jsonEncode(<String, dynamic>{
          'signatures': sigs.map((s) => s.toJson()).toList(),
        }),
        200,
      );
    }
    if (request.method == 'POST' && path == '/v1/restore') {
      restoreCalls++;
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final outputs = (body['outputs'] as List<dynamic>)
          .map((o) => BlindedMessage.fromJson(o as Map<String, dynamic>))
          .toList();
      final matchedOut = <Map<String, dynamic>>[];
      final matchedSig = <Map<String, dynamic>>[];
      for (final o in outputs) {
        final found = issued[o.b_.toLowerCase()];
        if (found != null) {
          matchedOut.add(found.output.toJson());
          matchedSig.add(found.sig.toJson());
        }
      }
      if (restoreDropFirst && matchedOut.isNotEmpty) {
        matchedOut.removeAt(0);
        matchedSig.removeAt(0);
      }
      return http.Response(
        jsonEncode(<String, dynamic>{
          'outputs': matchedOut,
          'signatures': matchedSig,
        }),
        200,
      );
    }
    if (request.method == 'POST' && path == '/v1/checkstate') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final ys = (body['Ys'] as List<dynamic>).cast<String>();
      return http.Response(
        jsonEncode(<String, dynamic>{
          'states': ys
              .map(
                (y) => <String, dynamic>{
                  'Y': y,
                  'state': spentYs.contains(y.toLowerCase())
                      ? 'SPENT'
                      : 'UNSPENT',
                },
              )
              .toList(),
        }),
        200,
      );
    }
    if (request.method == 'POST' && path == '/v1/melt/quote/bolt11') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final decoded = decodeBolt11Invoice(body['request'] as String);
      _meltAmount = meltQuoteAmountOverride ?? decoded.amountSats!;
      return http.Response(
        jsonEncode(<String, dynamic>{
          'quote': 'melt-q-1',
          'amount': _meltAmount,
          'fee_reserve': 1,
          'state': 'UNPAID',
          'unit': 'sat',
        }),
        200,
      );
    }
    if (request.method == 'GET' && path.startsWith('/v1/melt/quote/bolt11/')) {
      return http.Response(
        jsonEncode(<String, dynamic>{
          'quote': 'melt-q-1',
          'amount': meltStatusAmountOverride ?? _meltAmount,
          'fee_reserve': 1,
          'state': paidMeltResponseLost
              ? 'PAID'
              : (meltVerifyUnpaid ? 'UNPAID' : 'PENDING'),
          'unit': 'sat',
        }),
        200,
      );
    }
    if (request.method == 'POST' && path == '/v1/melt/bolt11') {
      meltCalls++;
      if (failMeltTransport) {
        throw http.ClientException('melt network timeout');
      }
      if (refuseMelt) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'detail': 'Lightning payment refused',
            'code': 20000,
          }),
          400,
        );
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final inputs = (body['inputs'] as List<dynamic>)
          .map((p) => CashuProof.fromJson(p as Map<String, dynamic>))
          .toList();
      final change = <BlindSignature>[];
      if (meltOutcome == MeltQuoteState.paid) {
        for (final input in inputs) {
          spentYs.add(computeProofYHex(input.secret));
        }
        final outputs = (body['outputs'] as List<dynamic>? ?? const [])
            .map((o) => BlindedMessage.fromJson(o as Map<String, dynamic>))
            .toList();
        final maxChange =
            inputs.fold<int>(0, (sum, p) => sum + p.amount) - _meltAmount;
        final amounts = [
          for (final amount in _pubKeys.keys)
            if (maxChange & amount != 0) amount,
        ];
        for (
          var i = 0;
          !withholdMeltChange && i < outputs.length && i < amounts.length;
          i++
        ) {
          change.add(
            _signOutput(
              BlindedMessage(
                amount: amounts[i],
                id: outputs[i].id,
                b_: outputs[i].b_,
              ),
            ),
          );
        }
        if (losePaidMeltResponse) {
          paidMeltResponseLost = true;
          throw http.ClientException('connection reset after melt');
        }
      }
      return http.Response(
        jsonEncode(<String, dynamic>{
          'quote': body['quote'],
          'amount': _meltAmount,
          'fee_reserve': 1,
          'state': meltOutcome.name.toUpperCase(),
          'payment_preimage': meltOutcome == MeltQuoteState.paid
              ? 'aa' * 32
              : null,
          'change': change.map((sig) => sig.toJson()).toList(),
        }),
        200,
      );
    }
    return http.Response('not found', 404);
  }

  BlindSignature _signOutput(BlindedMessage output) {
    final a = _privScalars[output.amount]!;
    final bPoint = decodeSecp256k1PointHex(output.b_);
    final cPoint = (bPoint * a)!;
    final cHex = encodePointCompressedHex(cPoint);

    // Generate valid NUT-12 DLEQ proof:
    // r_nonce = 7, R1 = 7*G, R2 = 7*B_, e = sha256(R1||R2||A||C_), s = 7 + e*a
    final k = BigInt.from(7);
    final r1 = (secp256k1G * k)!;
    final r2 = (bPoint * k)!;
    final aPoint = (secp256k1G * a)!;
    final eInput =
        encodePointUncompressedHex(r1) +
        encodePointUncompressedHex(r2) +
        encodePointUncompressedHex(aPoint) +
        encodePointUncompressedHex(cPoint);
    final eBytes = sha256Bytes(Uint8List.fromList(utf8.encode(eInput)));
    final eScalar = bytesToBigInt(eBytes);
    final sScalar = (k + (eScalar * a)) % secp256k1N;

    final sig = BlindSignature(
      amount: output.amount,
      id: keysetId,
      c_: cHex,
      dleq: DleqProof(
        e: bytesToHex(eBytes),
        s: bytesToHex(bigIntToBytes32(sScalar)),
      ),
    );
    issued[output.b_.toLowerCase()] = (output: output, sig: sig);
    return sig;
  }
}

const _bech32Charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';
const _bech32Generators = <int>[
  0x3b6a57b2,
  0x26508e6d,
  0x1ea119fa,
  0x3d4233dd,
  0x2a1462b3,
];

String _bolt11ForSats(int sats, {String? description}) {
  final hrp = 'lnbc${sats * 10}n';
  final words = <int>[
    0,
    0,
    0,
    0,
    1,
    2,
    3,
    if (description != null) ...[
      23,
      1,
      20,
      ...Nip19.convertBits(sha256Bytes(utf8.encode(description)), 8, 5, true),
    ],
    ...List<int>.filled(104, 0),
  ];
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

void main() {
  const accountPriv =
      '1111111111111111111111111111111111111111111111111111111111111111';
  const accountPub =
      '4f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa';
  const recipientPriv =
      '2222222222222222222222222222222222222222222222222222222222222222';
  const recipientPub =
      '466d7fcae563e5cb09a0d1870bb580344804617879a14949cf22285f1bae3f27';

  setUpAll(() {
    registerFallbackValue(
      Event(accountPub, 1, const <List<String>>[], ''),
    );
  });

  PublishOutcome okPublish(Event ev) => PublishOutcome(
    eventId: ev.id,
    eventKind: ev.kind,
    acceptedBy: const <String>['wss://relay.divine.video'],
    rejectedBy: const <String, String>{},
    noResponseFrom: const <String>[],
  );

  group('DisabledWalletRepository', () {
    test('returns safe disabled responses for every method', () async {
      const repo = DisabledWalletRepository();
      expect(repo.isEnabled, isFalse);
      expect(repo.currentSnapshot, equals(WalletSnapshot.disabled));
      expect(
        (await repo.ensureInitialized()).status,
        WalletInitStatus.disabled,
      );
      expect(await repo.refresh(), equals(WalletSnapshot.disabled));
      expect(await repo.addMint('https://m.example'), WalletSnapshot.disabled);
      expect(
        await repo.claimDeposit(mintUrl: 'https://m.example', quoteId: 'q1'),
        equals(0),
      );
      expect(
        (await repo.sendZap(
          target: const ZapTarget(recipientPubkey: recipientPub),
          amountSats: 21,
        )).outcome,
        equals(PaymentOutcome.failed),
      );
      expect(
        (await repo.meltToInvoice(bolt11: _bolt11ForSats(21))).outcome,
        equals(PaymentOutcome.failed),
      );
      expect(await repo.fetchHistory(), isEmpty);
      await expectLater(
        repo.createDepositQuote(amountSats: 21),
        throwsStateError,
      );
      await expectLater(repo.redeemCashuToken('cashuB...'), throwsStateError);
      await expectLater(
        repo.exportCashuToken(amountSats: 21),
        throwsStateError,
      );
      await expectLater(
        repo.previewWithdrawInvoice(bolt11: _bolt11ForSats(21)),
        throwsStateError,
      );
      expect(() => repo.inspectTokenForRedeem('cashuB...'), throwsStateError);
      expect(
        await repo.claimNutzapEvent(
          Event(accountPub, WalletKind.nutzap, const [], ''),
        ),
        equals(0),
      );
      await repo.retractReceiveEndpoints();
      await repo.clearLocalState();
      await repo.dispose();

      expect(
        mintHostForDisplay('https://mint.example.com/cashu'),
        equals('mint.example.com'),
      );
      expect(
        mintHostForDisplay('https://mint.example.com:8443/v1'),
        equals('mint.example.com:8443'),
      );
    });
  });

  group('CashuWalletRepository — auto-init and safety invariants', () {
    test('creates D9 even-Y wallet on CurrentVersionAbsent, saves locally '
        'before publishing, and survives relay lag without creating a second '
        'key', () async {
      final nostr = _MockNostrClient();
      final store = InMemoryWalletLocalStore();
      final mint = _SyntheticMint();
      final published = <Event>[];

      when(
        () => nostr.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      when(
        () => nostr.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((inv) async {
        final ev = inv.positionalArguments.first as Event;
        published.add(ev);
        return okPublish(ev);
      });

      final repo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: LocalNostrSigner(accountPriv),
        nostrClient: nostr,
        localStore: store,
        config: const CashuWalletConfig(
          defaultMintUrl: 'https://mint-1.example.com',
          nutzapsEnabled: true,
        ),
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
      );

      final init1 = await repo.ensureInitialized();
      expect(init1.status, equals(WalletInitStatus.created));
      expect(init1.snapshot.isInitialized, isTrue);
      expect(
        init1.snapshot.mints,
        equals(const <String>['https://mint-1.example.com']),
      );

      final saved = await store.read(accountPub);
      expect(saved?.walletPrivkeyHex, isNotNull);
      expect(saved?.localWalletEventJson, isNotNull);
      expect(saved?.localNutzapInfoEventJson, isNotNull);
      // Verify D9 even-Y key.
      final compressedPub = compressedPubkeyFromPrivateKey(
        saved!.walletPrivkeyHex!,
      );
      expect(compressedPub.startsWith('02'), isTrue);

      // Simulate reload while relay returns CurrentVersionAbsent (~150s lag):
      // repo MUST adopt its saved local 17375 and keep the exact same key!
      final repo2 = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: LocalNostrSigner(accountPriv),
        nostrClient: nostr,
        localStore: store,
        config: const CashuWalletConfig(
          defaultMintUrl: 'https://mint-1.example.com',
          nutzapsEnabled: true,
        ),
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
      );
      final init2 = await repo2.ensureInitialized();
      expect(init2.status, equals(WalletInitStatus.adopted));
      expect(
        init2.snapshot.walletPubkeyXOnly,
        equals(init1.snapshot.walletPubkeyXOnly),
      );

      await repo.dispose();
      await repo2.dispose();
    });

    test('aborts on CurrentVersionFailed, undecryptable 17375, and signer '
        'refusal without overwriting', () async {
      final nostr = _MockNostrClient();
      final store = InMemoryWalletLocalStore();

      when(
        () => nostr.readCurrentVersion(
          kind: WalletKind.relayList,
          pubkey: any(named: 'pubkey'),
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      when(
        () => nostr.readCurrentVersion(
          kind: WalletKind.walletMetadata,
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));

      final repo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: LocalNostrSigner(accountPriv),
        nostrClient: nostr,
        localStore: store,
        config: const CashuWalletConfig(
          defaultMintUrl: 'https://mint-1.example.com',
        ),
      );

      final failed = await repo.ensureInitialized();
      expect(failed.status, equals(WalletInitStatus.relayReadFailed));
      verifyNever(
        () => nostr.publishEventAwaitOk(
          any(),
          canPublish: any(named: 'canPublish'),
        ),
      );

      // Existing undecryptable 17375 must NOT be overwritten.
      final signer = LocalNostrSigner(accountPriv);
      final undecryptable = (await signer.signEvent(
        Event(
          accountPub,
          WalletKind.walletMetadata,
          const <List<String>>[],
          'not-valid-nip44-ciphertext',
        ),
      ))!;
      when(
        () => nostr.readCurrentVersion(
          kind: WalletKind.walletMetadata,
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => CurrentVersionFound(undecryptable));

      final undec = await repo.ensureInitialized();
      expect(
        undec.status,
        equals(WalletInitStatus.undecryptableExistingWallet),
      );
      verifyNever(
        () => nostr.publishEventAwaitOk(
          any(),
          canPublish: any(named: 'canPublish'),
        ),
      );

      // Prompting signer refusal is remembered for future auto-inits.
      when(
        () => nostr.readCurrentVersion(
          kind: WalletKind.walletMetadata,
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());

      final refusingRepo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: _RefusingSigner(),
        nostrClient: nostr,
        localStore: store,
        config: const CashuWalletConfig(
          defaultMintUrl: 'https://mint-1.example.com',
        ),
      );
      final refused = await refusingRepo.ensureInitialized();
      expect(refused.status, equals(WalletInitStatus.signerRefused));
      expect((await store.read(accountPub))?.signerDeclinedAutoInit, isTrue);

      await repo.dispose();
      await refusingRepo.dispose();
    });

    test('adopts winning remote 17375 on race and retains displaced key as '
        'retired claim key', () async {
      final nostr = _MockNostrClient();
      final store = InMemoryWalletLocalStore();
      final signer = LocalNostrSigner(accountPriv);

      const localKey =
          '0000000000000000000000000000000000000000000000000000000000000001';
      const remoteKey =
          '0000000000000000000000000000000000000000000000000000000000000006';

      final localEnc = (await signer.nip44Encrypt(
        accountPub,
        encodeWalletMetadataPlaintext(
          const WalletMetadataPayload(
            privkeyHex: localKey,
            mints: <String>['https://mint-1.example.com'],
          ),
        ),
      ))!;
      final localEv = (await signer.signEvent(
        Event(
          accountPub,
          WalletKind.walletMetadata,
          const <List<String>>[],
          localEnc,
          createdAt: 1765500000,
        ),
      ))!;
      await store.write(
        WalletLocalState(
          accountPubkey: accountPub,
          walletPrivkeyHex: localKey,
          mints: const <String>['https://mint-1.example.com'],
          localWalletEventJson: jsonEncode(localEv.toJson()),
        ),
      );

      final remoteEnc = (await signer.nip44Encrypt(
        accountPub,
        encodeWalletMetadataPlaintext(
          const WalletMetadataPayload(
            privkeyHex: remoteKey,
            mints: <String>['https://mint-1.example.com'],
          ),
        ),
      ))!;
      final remoteEv = (await signer.signEvent(
        Event(
          accountPub,
          WalletKind.walletMetadata,
          const <List<String>>[],
          remoteEnc,
          createdAt: 1765500010,
        ),
      ))!;
      final staleLocalState = (await store.read(accountPub))!;

      when(
        () => nostr.readCurrentVersion(
          kind: WalletKind.relayList,
          pubkey: any(named: 'pubkey'),
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      when(
        () => nostr.readCurrentVersion(
          kind: WalletKind.walletMetadata,
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => CurrentVersionFound(remoteEv));

      final repo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: signer,
        nostrClient: nostr,
        localStore: store,
      );
      final res = await repo.ensureInitialized();
      expect(res.status, equals(WalletInitStatus.adopted));

      final updated = await store.read(accountPub);
      expect(updated?.walletPrivkeyHex, equals(remoteKey));
      expect(updated?.retiredPrivkeysHex, contains(localKey));
      await repo.dispose();

      // Reopen an older local copy and try to add a mint before initialization
      // can adopt the other device's replacement.
      await store.write(staleLocalState);
      when(
        () => nostr.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer(
        (call) async => okPublish(call.positionalArguments.first as Event),
      );
      final mint = _SyntheticMint();
      final editingRepo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: signer,
        nostrClient: nostr,
        localStore: store,
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
        clock: () =>
            DateTime.fromMillisecondsSinceEpoch(remoteEv.createdAt * 1000),
      );
      addTearDown(editingRepo.dispose);
      await editingRepo.addMint('https://mint-2.example.com');
      final edited = (await store.read(accountPub))!;
      expect(edited.walletPrivkeyHex, remoteKey);
      expect(edited.mints, [
        'https://mint-1.example.com',
        'https://mint-2.example.com',
      ]);
      expect(
        Event.fromJson(
          jsonDecode(edited.localWalletEventJson!) as Map<String, dynamic>,
        ).createdAt,
        greaterThan(remoteEv.createdAt),
      );
    });
  });

  group('CashuWalletRepository — deposit, NUT-09, token, zap, D14', () {
    test(
      'keeps the prior relay backup until all replacement chunks land',
      () async {
        const mintUrl = 'https://mint-1.example.com';
        final key = WalletLocalState.bucketKey(mintUrl, 'sat');
        final previousEventId = 'e' * 64;
        final nostr = _MockNostrClient();
        final store = InMemoryWalletLocalStore();
        final mint = _SyntheticMint();
        final signer = LocalNostrSigner(accountPriv);
        final published = <Event>[];
        var acceptReplacement = false;
        when(
          () => nostr.readEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer(
          (_) async =>
              const QueryResult(events: [], endedBy: QueryEnd.complete),
        );
        when(
          () => nostr.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((call) async {
          final event = call.positionalArguments.first as Event;
          if (event.kind == WalletKind.walletToken) {
            final plaintext = (await signer.nip44Decrypt(
              accountPub,
              event.content,
            ))!;
            final payload = decodeWalletTokenPlaintext(plaintext);
            if (payload.deletedEventIds.isNotEmpty && !acceptReplacement) {
              return PublishOutcome(
                eventId: event.id,
                eventKind: event.kind,
                acceptedBy: const [],
                rejectedBy: const {},
                noResponseFrom: const ['wss://relay.divine.video'],
              );
            }
          }
          published.add(event);
          return okPublish(event);
        });
        await store.write(
          WalletLocalState(
            accountPubkey: accountPub,
            walletPrivkeyHex: accountPriv,
            mints: const [mintUrl],
            liveTokenEventIds: {
              key: [previousEventId],
            },
            proofsByBucket: {
              key: [
                for (var i = 0; i < 64; i++)
                  CashuProof(
                    id: mint.keysetId,
                    amount: 1,
                    secret: 'local-note-$i',
                    c: mint._pubKeys[1]!,
                  ),
              ],
            },
          ),
        );

        CashuWalletRepository createRepository() => CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: store,
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );
        final repo = createRepository();
        final deposit = await repo.createDepositQuote(amountSats: 2);
        mint.mintQuotes[deposit.quoteId] = (
          amount: 2,
          state: MintQuoteState.paid,
          pubkey: null,
          expiry: 1765503600,
        );
        expect(
          await repo.claimDeposit(mintUrl: mintUrl, quoteId: deposit.quoteId),
          2,
        );
        expect(
          published.where((event) => event.kind == WalletKind.deletion),
          isEmpty,
        );
        expect((await store.read(accountPub))?.liveTokenEventIds[key], [
          previousEventId,
        ]);
        await repo.dispose();

        acceptReplacement = true;
        published.clear();
        final reopened = createRepository();
        addTearDown(reopened.dispose);
        await reopened.refresh();
        final backups = published
            .where((event) => event.kind == WalletKind.walletToken)
            .toList();
        expect(backups, hasLength(2));
        final deletionIndex = published.indexWhere(
          (event) => event.kind == WalletKind.deletion,
        );
        expect(deletionIndex, greaterThanOrEqualTo(backups.length));
        expect(
          published[deletionIndex].tags,
          contains(equals(['e', previousEventId])),
        );
        // Queued NIP-60 history entry settles right after rollover with exact
        // created and destroyed kind-7375 references.
        final historyIndex = published.indexWhere(
          (event) => event.kind == WalletKind.walletHistory,
        );
        expect(historyIndex, greaterThan(deletionIndex));
        final historyPlain = (await signer.nip44Decrypt(
          accountPub,
          published[historyIndex].content,
        ))!;
        final historyTags = (jsonDecode(historyPlain) as List<dynamic>)
            .map((e) => (e as List<dynamic>).cast<String>())
            .toList();
        for (final backup in backups) {
          expect(
            historyTags,
            contains(equals(['e', backup.id, '', 'created'])),
          );
        }
        expect(
          historyTags,
          contains(equals(['e', previousEventId, '', 'destroyed'])),
        );
        expect((await store.read(accountPub))?.pendingProofBackups, isEmpty);
        expect((await store.read(accountPub))?.pendingHistoryEntries, isEmpty);
      },
    );

    test(
      'recovers Lightning change after a paid melt response is lost',
      () async {
        const mintUrl = 'https://mint-1.example.com';
        final nostr = _MockNostrClient();
        final store = InMemoryWalletLocalStore();
        final mint = _SyntheticMint()..losePaidMeltResponse = true;
        final signer = LocalNostrSigner(accountPriv);
        when(
          () => nostr.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer(
          (call) async => okPublish(call.positionalArguments.first as Event),
        );

        final output = blindMessage(
          secret: randomHex(32),
          amount: 32,
          keysetId: mint.keysetId,
        );
        final proof = unblindSignature(
          signature: mint._signOutput(output.message),
          output: output,
          mintPublicKeyHex: mint._pubKeys[32]!,
        );
        await store.write(
          WalletLocalState(
            accountPubkey: accountPub,
            mints: const [mintUrl],
            proofsByBucket: {
              WalletLocalState.bucketKey(mintUrl, 'sat'): [proof],
            },
          ),
        );

        CashuWalletRepository createRepository() => CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: store,
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );

        final repo = createRepository();
        final first = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));
        expect(first.outcome, PaymentOutcome.unknown);
        expect(repo.currentSnapshot.unsettledOperationCount, 1);
        await repo.dispose();

        final reopened = createRepository();
        addTearDown(reopened.dispose);
        await reopened.refresh();
        expect(reopened.currentSnapshot.totalSats, 11);
        expect(reopened.currentSnapshot.unsettledOperationCount, 0);
        expect(mint.meltCalls, 1);
      },
    );

    test('deposit + NUT-09 lost-response recovery + export/redeem + nutzap '
        'send/collect + NIP-57 melt outcomes', () async {
      final nostr = _MockNostrClient();
      final store = InMemoryWalletLocalStore();
      final mint = _SyntheticMint();
      final signer = LocalNostrSigner(accountPriv);
      final recipientSigner = LocalNostrSigner(recipientPriv);
      final recipientWalletKey = generateEvenYPrivateKey();
      final recipientWalletXOnly = xOnlyPubkeyFromPrivateKey(
        recipientWalletKey,
      );

      final publishedEvents = <Event>[];

      final recipient10019 = (await recipientSigner.signEvent(
        Event(
          recipientPub,
          WalletKind.nutzapInfo,
          buildNutzapInfoTags(
            walletPubkeyXOnly: recipientWalletXOnly,
            mintUrls: const <String>['https://mint-1.example.com'],
            relayUrls: const <String>['wss://relay.divine.video'],
          ),
          '',
        ),
      ))!;

      when(
        () => nostr.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((inv) async {
        final kind = inv.namedArguments[#kind] as int;
        final pub = inv.namedArguments[#pubkey] as String;
        if (kind == WalletKind.nutzapInfo && pub == recipientPub) {
          return CurrentVersionFound(recipient10019);
        }
        return const CurrentVersionAbsent();
      });
      when(
        () => nostr.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((inv) async {
        final ev = inv.positionalArguments.first as Event;
        publishedEvents.add(ev);
        return okPublish(ev);
      });
      when(
        () => nostr.readEvents(
          any(),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((inv) async {
        final filters = inv.positionalArguments.first as List<Filter>;
        final kind = filters.first.kinds?.first;
        final matching = publishedEvents.where((e) => e.kind == kind).toList();
        return QueryResult(events: matching, endedBy: QueryEnd.complete);
      });

      var now = DateTime.utc(2026, 12, 13);
      final lnurlMock = LnurlZapClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/.well-known/lnurlp/bob') {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'callback': 'https://pay.example.com/cb',
                'minSendable': 1000,
                'maxSendable': 1000000,
                'allowsNostr': true,
                'nostrPubkey': recipientPub,
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'pr': _bolt11ForSats(
                21,
                description: request.url.queryParameters['nostr'],
              ),
            }),
            200,
          );
        }),
      );

      CashuWalletRepository openWallet() => CashuWalletRepository(
        accountPubkey: accountPub,
        signer: signer,
        nostrClient: nostr,
        localStore: store,
        config: const CashuWalletConfig(
          defaultMintUrl: 'https://mint-1.example.com',
          nutzapsEnabled: true,
        ),
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
        lnurlClient: lnurlMock,
        clock: () => now,
      );

      final repo = openWallet();
      addTearDown(repo.dispose);
      await repo.ensureInitialized();

      // 1. Deposit with simulated network drop AFTER mint signs.
      final deposit = await repo.createDepositQuote(amountSats: 64);
      mint.mintQuotes[deposit.quoteId] = (
        amount: 64,
        state: MintQuoteState.paid,
        pubkey: null,
        expiry: 1765503600,
      );
      mint.failMintHttpOnce = true;

      await expectLater(
        repo.claimDeposit(mintUrl: deposit.mintUrl, quoteId: deposit.quoteId),
        throwsA(isA<CashuMintHttpException>()),
      );
      expect(repo.currentSnapshot.totalSats, equals(0));
      expect(repo.currentSnapshot.unsettledOperationCount, equals(1));

      // Calling claimDeposit again asks quote FIRST (ISSUED), then restores!
      final recovered = await repo.claimDeposit(
        mintUrl: deposit.mintUrl,
        quoteId: deposit.quoteId,
      );
      expect(recovered, equals(64));
      expect(mint.restoreCalls, equals(1));
      expect(repo.currentSnapshot.totalSats, equals(64));
      expect(repo.currentSnapshot.unsettledOperationCount, equals(0));

      // 2. Export cashuB token and redeem it back.
      final exported = await repo.exportCashuToken(
        amountSats: 10,
        memo: 'test export',
      );
      expect(exported.startsWith('cashuB'), isTrue);
      expect(repo.currentSnapshot.totalSats, equals(54));
      expect((await store.read(accountPub))?.pendingExportedToken, exported);

      expect(await repo.checkExportedToken(), isFalse);
      expect((await store.read(accountPub))?.pendingExportedToken, exported);

      final redeemed = await repo.redeemCashuToken(exported);
      expect(redeemed, equals(10));
      expect((await store.read(accountPub))?.pendingExportedToken, isNull);
      expect(repo.currentSnapshot.totalSats, equals(64));

      // 3. Send NIP-61 Nutzap to recipient (same mint).
      const videoId =
          'cccccccccccccccccccccccccccccccc'
          'cccccccccccccccccccccccccccccccc';
      const bobPub =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      final nutzapRes = await repo.sendZap(
        target: const ZapTarget(
          recipientPubkey: recipientPub,
          videoEventId: videoId,
          videoAddressableCoord: '34236:$recipientPub:vid-1',
          videoKind: 34236,
        ),
        amountSats: 8,
        comment: 'Great loop!',
      );
      expect(nutzapRes.outcome, equals(PaymentOutcome.paid));
      expect(nutzapRes.rail, equals(ZapRail.nutzap));
      expect(repo.currentSnapshot.totalSats, equals(56));

      // Verify the published 9321 passes D11 verification!
      final sent9321 = publishedEvents.lastWhere(
        (e) => e.kind == WalletKind.nutzap,
      );
      final parsed9321 = parseNutzapEvent(sent9321)!;
      expect(parsed9321.totalAmount, equals(8));
      expect(parsed9321.proofs.every((p) => p.dleq != null), isTrue);

      const lightningTarget = ZapTarget(
        recipientPubkey: bobPub,
        recipientLud16: 'bob@example.com',
      );

      // 4. Send NIP-57 Lightning Zap melt fallback (network drop -> unknown,
      //    never classified as failed unless proven UNPAID + UNSPENT!).
      mint
        ..failMeltTransport = true
        ..meltVerifyUnpaid = false;
      final unknownZap = await repo.sendZap(
        target: lightningTarget,
        amountSats: 21,
      );
      expect(unknownZap.outcome, equals(PaymentOutcome.unknown));
      expect(unknownZap.rail, equals(ZapRail.lightningMelt));

      // A lost request can arrive late. Keep the quote until UNPAID and
      // UNSPENT have both been observed past the grace period.
      mint.meltVerifyUnpaid = true;
      await repo.refresh();
      now = now.add(const Duration(minutes: 4));
      final failedZap = await repo.sendZap(
        target: lightningTarget,
        amountSats: 21,
      );
      expect(failedZap.outcome, equals(PaymentOutcome.failed));

      // Normal melt succeeds.
      mint
        ..failMeltTransport = false
        ..meltOutcome = MeltQuoteState.paid;
      final paidMelt = await repo.sendZap(
        target: lightningTarget,
        amountSats: 21,
      );
      expect(paidMelt.outcome, equals(PaymentOutcome.paid));
      expect(paidMelt.paymentPreimage, equals('aa' * 32));

      final meltCalls = mint.meltCalls;
      final previousPayment = await repo.sendZap(
        target: lightningTarget,
        amountSats: 21,
      );
      expect(previousPayment.outcome, PaymentOutcome.paid);
      expect(previousPayment.confirmationId, isNotNull);
      expect(previousPayment.confirmationId, paidMelt.confirmationId);
      expect(mint.meltCalls, meltCalls);

      // 5. History fetch decrypts published 7376 records.
      final history = await repo.fetchHistory();
      expect(history, isNotEmpty);

      // A paid invoice still needs to be claimed after its sheet is closed.
      final laterDeposit = await repo.createDepositQuote(amountSats: 10);
      mint.mintQuotes[laterDeposit.quoteId] = (
        amount: 10,
        state: MintQuoteState.paid,
        pubkey: null,
        expiry: 1765503600,
      );
      final balanceBeforeRefresh = repo.currentSnapshot.totalSats;
      await repo.refresh();
      expect(repo.currentSnapshot.totalSats, balanceBeforeRefresh + 10);
      expect((await store.read(accountPub))!.activeDepositQuotes, isEmpty);

      // Restart from serialized state, so the confirmation cannot come from
      // the original repository or a result retained by the in-memory store.
      await repo.dispose();
      final savedJson = (await store.read(accountPub))!.toJsonString();
      await store.write(WalletLocalState.fromJsonString(savedJson));
      final reopened = openWallet();
      addTearDown(reopened.dispose);

      final resumed = await reopened.resumeZap(lightningTarget);
      expect(resumed?.confirmationId, paidMelt.confirmationId);
      expect(resumed?.amountSats, 21);
      expect(mint.meltCalls, meltCalls);

      await reopened.acknowledgeZap(lightningTarget, 'stale-confirmation');
      expect(await reopened.resumeZap(lightningTarget), resumed);
      await reopened.acknowledgeZap(lightningTarget, resumed!.confirmationId!);
      expect(await reopened.resumeZap(lightningTarget), isNull);

      // A later, explicitly started gift can pay again.
      final next = await reopened.sendZap(
        target: lightningTarget,
        amountSats: 21,
      );
      expect(next.outcome, PaymentOutcome.paid);
      expect(mint.meltCalls, meltCalls + 1);

      // clearLocalState wipes all local balances and keys.
      await reopened.clearLocalState();
      expect(reopened.currentSnapshot.isInitialized, isFalse);
      expect(reopened.currentSnapshot.totalSats, equals(0));
    });

    test('D14 Lightning-address sync registers, collects paid NUT-20 quote, '
        'reports dead expired quotes, and recovers stranded quotes without '
        'server list', () async {
      final nostr = _MockNostrClient();
      final store = InMemoryWalletLocalStore();
      final mint = _SyntheticMint();
      final signer = LocalNostrSigner(accountPriv);
      var now = DateTime.fromMillisecondsSinceEpoch(1765510000 * 1000);
      final reportedQuotes = <String>[];

      when(
        () => nostr.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      when(
        () => nostr.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer(
        (inv) async => okPublish(inv.positionalArguments.first as Event),
      );
      when(
        () => nostr.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      when(
        () => nostr.readEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer(
        (_) async =>
            const QueryResult(events: <Event>[], endedBy: QueryEnd.complete),
      );

      late String walletPubXOnly;
      var serverListsQuotes = true;

      final lnAddrClient = LightningAddressClient(
        baseUrl: 'https://names.divine.video',
        signer: signer,
        expectedAccountPubkey: accountPub,
        httpClient: MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/lightning/wallet') {
            return http.Response('', 404);
          }
          if (request.method == 'PUT' &&
              request.url.path == '/api/lightning/wallet') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode(<String, dynamic>{
                'ok': true,
                'wallet': <String, dynamic>{
                  'mint_url': body['mint_url'],
                  'wallet_pubkey': body['wallet_pubkey'],
                },
                'lightning_address': 'alice@divine.video',
              }),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/lightning/quotes') {
            if (!serverListsQuotes) {
              return http.Response(
                jsonEncode(<String, dynamic>{
                  'ok': true,
                  'quotes': const <Map<String, dynamic>>[],
                  'next_cursor': null,
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode(<String, dynamic>{
                'ok': true,
                'quotes': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'mint_url': 'https://mint-1.example.com',
                    'quote_id': 'ln-paid-1',
                    'wallet_pubkey': walletPubXOnly,
                    'expires_at': 1765503600,
                  },
                  <String, dynamic>{
                    'mint_url': 'https://mint-1.example.com',
                    'quote_id': 'ln-paid-2',
                    'wallet_pubkey': walletPubXOnly,
                    'expires_at': 1765503600,
                  },
                  <String, dynamic>{
                    'mint_url': 'https://mint-1.example.com',
                    'quote_id': 'ln-expired-1',
                    'wallet_pubkey': walletPubXOnly,
                    'expires_at': 1765500000, // >1h past now (1765510000)
                  },
                ],
                'next_cursor': null,
              }),
              200,
            );
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/lightning/quotes/collected') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            for (final q in body['quotes'] as List<dynamic>) {
              reportedQuotes.add(
                (q as Map<String, dynamic>)['quote_id'] as String,
              );
            }
            return http.Response(
              jsonEncode(<String, dynamic>{'ok': true, 'updated': 2}),
              200,
            );
          }
          return http.Response('not found', 404);
        }),
      );

      final repo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: signer,
        nostrClient: nostr,
        localStore: store,
        config: const CashuWalletConfig(
          defaultMintUrl: 'https://mint-1.example.com',
        ),
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
        lightningAddressClient: lnAddrClient,
        clock: () => now,
      );

      final init = await repo.ensureInitialized();
      walletPubXOnly = init.snapshot.walletPubkeyXOnly!;

      // Seed both quotes at the synthetic mint, locked to 02 + walletPubXOnly.
      mint.mintQuotes['ln-paid-1'] = (
        amount: 32,
        state: MintQuoteState.paid,
        pubkey: '02$walletPubXOnly',
        expiry: 1765503600,
      );
      mint.mintQuotes['ln-paid-2'] = (
        amount: 8,
        state: MintQuoteState.paid,
        pubkey: '02$walletPubXOnly',
        expiry: 1765503600,
      );
      mint.mintQuotes['ln-expired-1'] = (
        amount: 16,
        state: MintQuoteState.unpaid,
        pubkey: '02$walletPubXOnly',
        expiry: 1765500000,
      );

      // Simulate network drop on first mint attempt so ln-paid-1 becomes a
      // stranded WAL record, then server stops listing it!
      mint.failMintHttpOnce = true;
      await repo.refresh();
      expect(
        repo.currentSnapshot.lightningAddress,
        equals('alice@divine.video'),
      );
      expect(reportedQuotes, contains('ln-expired-1'));
      expect(reportedQuotes, isNot(contains('ln-paid-1')));
      expect(repo.currentSnapshot.totalSats, equals(8));
      expect(repo.currentSnapshot.unsettledOperationCount, equals(1));

      // Server stops listing ln-paid-1 (as if another device reported it),
      // yet refresh() MUST recover the 32 sats from the stranded WAL record!
      serverListsQuotes = false;
      now = now.add(const Duration(minutes: 5));
      await repo.refresh();
      expect(repo.currentSnapshot.totalSats, equals(40));
      expect(repo.currentSnapshot.unsettledOperationCount, equals(0));

      await repo.dispose();
    });

    test(
      'addMint, incoming 9321, remote 7375, NUT-07, target lock, and melt',
      () async {
        final nostr = _MockNostrClient();
        final store = InMemoryWalletLocalStore();
        final mint1 = _SyntheticMint();
        final mint2 = _SyntheticMint();
        final noNut09Mint = _SyntheticMint()..supportsNut09 = false;
        final signer = LocalNostrSigner(accountPriv);
        final senderSigner = LocalNostrSigner(recipientPriv);

        final remoteTokenEvents = <Event>[];
        final incomingNutzapEvents = <Event>[];
        var relayAcceptsNutzap = false;

        when(
          () => nostr.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer((_) async => const CurrentVersionAbsent());
        when(
          () => nostr.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((inv) async {
          final ev = inv.positionalArguments.first as Event;
          if (ev.kind == WalletKind.nutzap && !relayAcceptsNutzap) {
            return PublishOutcome(
              eventId: ev.id,
              eventKind: ev.kind,
              acceptedBy: const <String>[],
              rejectedBy: const <String, String>{
                'wss://relay.divine.video': 'temporary error',
              },
              noResponseFrom: const <String>[],
            );
          }
          return okPublish(ev);
        });
        when(
          () => nostr.readEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((inv) async {
          final filters = inv.positionalArguments.first as List<Filter>;
          final kind = filters.first.kinds?.first;
          if (kind == WalletKind.walletToken) {
            return QueryResult(
              events: remoteTokenEvents,
              endedBy: QueryEnd.complete,
            );
          }
          if (kind == WalletKind.nutzap) {
            return QueryResult(
              events: incomingNutzapEvents,
              endedBy: QueryEnd.complete,
            );
          }
          return const QueryResult(
            events: <Event>[],
            endedBy: QueryEnd.complete,
          );
        });

        final repo = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: store,
          config: const CashuWalletConfig(
            defaultMintUrl: 'https://mint-1.example.com',
            nutzapsEnabled: true,
          ),
          mintClientFactory: (url) {
            if (url == 'https://mint-2.example.com') {
              return CashuMintClient(url, httpClient: mint2.createHttpClient());
            }
            if (url == 'https://nonut09.example.com') {
              return CashuMintClient(
                url,
                httpClient: noNut09Mint.createHttpClient(),
              );
            }
            return CashuMintClient(url, httpClient: mint1.createHttpClient());
          },
        );

        final init = await repo.ensureInitialized();
        final originalPubkey = init.snapshot.walletPubkeyXOnly!;

        // Refuse mint without NUT-09.
        await expectLater(
          repo.addMint('https://nonut09.example.com'),
          throwsA(isA<CashuException>()),
        );

        // Adding a valid second mint preserves original privkey.
        final afterAdd = await repo.addMint('https://mint-2.example.com');
        expect(afterAdd.walletPubkeyXOnly, equals(originalPubkey));
        expect(
          afterAdd.mints,
          containsAll(const <String>[
            'https://mint-1.example.com',
            'https://mint-2.example.com',
          ]),
        );

        // Build a real locked proof on mint1 addressed to our wallet key.
        final lockedOut = blindMessage(
          secret: createP2pkSecret('02$originalPubkey'),
          amount: 16,
          keysetId: mint1.keysetId,
        );
        final lockedSig = mint1._signOutput(lockedOut.message);
        final lockedProof = unblindSignature(
          signature: lockedSig,
          output: lockedOut,
          mintPublicKeyHex: mint1._pubKeys[16]!,
        );
        final nutzapEvent = (await senderSigner.signEvent(
          Event(
            recipientPub,
            WalletKind.nutzap,
            buildNutzapTags(
              lockedProofs: <CashuProof>[lockedProof],
              recipientMintRawUrl: 'https://mint-1.example.com/',
              recipientPubkey: accountPub,
              relayHint: 'wss://relay.divine.video',
            ),
            'incoming zap',
          ),
        ))!;
        final unverifiedProof = CashuProof(
          id: lockedProof.id,
          amount: lockedProof.amount,
          secret: lockedProof.secret,
          c: lockedProof.c,
        );
        final missingDleq = (await senderSigner.signEvent(
          Event(
            recipientPub,
            WalletKind.nutzap,
            buildNutzapTags(
              lockedProofs: [unverifiedProof],
              recipientMintRawUrl: 'https://mint-1.example.com/',
              recipientPubkey: accountPub,
              relayHint: 'wss://relay.divine.video',
            ),
            '',
          ),
        ))!;
        incomingNutzapEvents.addAll([missingDleq, nutzapEvent]);

        // Seed a remote 7375 token event (8 sats) + superseded old event.
        final remoteOut = blindMessage(
          secret: randomHex(32),
          amount: 8,
          keysetId: mint1.keysetId,
        );
        final remoteSig = mint1._signOutput(remoteOut.message);
        final remoteProof = unblindSignature(
          signature: remoteSig,
          output: remoteOut,
          mintPublicKeyHex: mint1._pubKeys[8]!,
        );
        final remoteEnc = (await signer.nip44Encrypt(
          accountPub,
          encodeWalletTokenPlaintexts(
            WalletTokenPayload(
              mintUrl: 'https://mint-1.example.com',
              unit: 'sat',
              proofs: <CashuProof>[remoteProof],
            ),
          ).single,
        ))!;
        remoteTokenEvents.add(
          (await signer.signEvent(
            Event(
              accountPub,
              WalletKind.walletToken,
              const <List<String>>[],
              remoteEnc,
            ),
          ))!,
        );

        // refresh() syncs remote 7375 (8 sats) + collects 9321 (16 sats).
        await repo.refresh();
        expect(repo.currentSnapshot.totalSats, equals(24));
        expect(mint1.swapCalls, 1);
        expect((await store.read(accountPub))?.processedNutzapIds, {
          nutzapEvent.id,
        });

        // Mark 8-sat proof spent at mint -> NUT-07 drops it on refresh().
        mint1.spentYs.add(computeProofYHex(remoteProof.secret));
        remoteTokenEvents.clear();
        await repo.refresh();
        expect(repo.currentSnapshot.totalSats, equals(16));

        // Seed an unsettled nutzap in state 3 (signed, relay rejects first),
        // then verify sendZap returns pending until relay accepts on retry.
        const pendingTarget = ZapTarget(recipientPubkey: recipientPub);
        final signedPending9321 = (await signer.signEvent(
          Event(
            accountPub,
            WalletKind.nutzap,
            buildNutzapTags(
              lockedProofs: <CashuProof>[lockedProof],
              recipientMintRawUrl: 'https://mint-1.example.com',
              recipientPubkey: recipientPub,
              relayHint: 'wss://relay.divine.video',
            ),
            'retry me',
          ),
        ))!;
        final savedState = (await store.read(accountPub))!;
        await store.write(
          savedState.copyWith(
            mints: ['https://mint-2.example.com', 'https://mint-1.example.com'],
            pendingOperations: <PendingMintOperation>[
              PendingMintOperation(
                id: 'pending-nz-3',
                kind: PendingOperationKind.nutzapLock,
                mintUrl: 'https://mint-1.example.com',
                unit: 'sat',
                outputs: const <PendingBlindedOutput>[],
                createdAtMs: DateTime.now().millisecondsSinceEpoch,
                targetLockKey: pendingTarget.targetLockKey,
                recipientPubkey: recipientPub,
                amountSats: 8,
                signedNutzapEventJson: jsonEncode(signedPending9321.toJson()),
              ),
            ],
          ),
        );
        // Reload repo from store to pick up pending state 3.
        final repo2 = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: store,
          config: const CashuWalletConfig(
            defaultMintUrl: 'https://mint-1.example.com',
            nutzapsEnabled: true,
          ),
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint1.createHttpClient()),
        );
        final blocked = await repo2.sendZap(
          target: pendingTarget,
          amountSats: 8,
        );
        expect(blocked.outcome, equals(PaymentOutcome.pending));

        relayAcceptsNutzap = true;
        final settled = await repo2.sendZap(
          target: pendingTarget,
          amountSats: 8,
        );
        expect(settled.outcome, equals(PaymentOutcome.paid));
        expect(settled.eventId, equals(signedPending9321.id));

        // Direct meltToInvoice: malformed invoice fails cleanly; valid melts.
        final badMelt = await repo2.meltToInvoice(bolt11: 'not-a-bolt11');
        expect(badMelt.outcome, equals(PaymentOutcome.failed));

        final goodMelt = await repo2.meltToInvoice(bolt11: _bolt11ForSats(10));
        expect(goodMelt.outcome, equals(PaymentOutcome.paid));

        // An empty NUT-09 restore can lag mint settlement.
        var clockNow = DateTime.fromMillisecondsSinceEpoch(1765520000 * 1000);
        final graceState = (await store.read(accountPub))!;
        final dummyOut = blindMessage(
          secret: randomHex(32),
          amount: 2,
          keysetId: mint1.keysetId,
        );
        const pendingInput = 'pending-test-swap';
        final pendingY = computeProofYHex(pendingInput);
        await store.write(
          graceState.copyWith(
            pendingOperations: <PendingMintOperation>[
              PendingMintOperation(
                id: 'empty-swap-op',
                kind: PendingOperationKind.swap,
                mintUrl: 'https://mint-1.example.com',
                unit: 'sat',
                inputSecrets: const [pendingInput],
                outputs: <PendingBlindedOutput>[
                  PendingBlindedOutput(
                    amount: 2,
                    keysetId: mint1.keysetId,
                    b_: dummyOut.message.b_,
                    secret: dummyOut.secret,
                    blindingFactorHex: dummyOut.blindingFactorHex,
                  ),
                ],
                createdAtMs: clockNow.millisecondsSinceEpoch,
              ),
            ],
          ),
        );
        final repo3 = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: store,
          config: const CashuWalletConfig(
            defaultMintUrl: 'https://mint-1.example.com',
            nutzapsEnabled: true,
          ),
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint1.createHttpClient()),
          clock: () => clockNow,
        );
        // First refresh stamps firstEmptyRestoreAtMs and keeps record.
        await repo3.refresh();
        expect(repo3.currentSnapshot.unsettledOperationCount, equals(1));
        // The elapsed grace window cannot retire a swap with spent inputs.
        clockNow = clockNow.add(const Duration(minutes: 4));
        mint1.spentYs.add(pendingY);
        await repo3.refresh();
        expect(repo3.currentSnapshot.unsettledOperationCount, equals(1));
        mint1._signOutput(dummyOut.message);
        await repo3.refresh();
        expect(repo3.currentSnapshot.unsettledOperationCount, equals(0));

        // Incoming nutzap whose proofs are already spent gets marked
        // unredeemable and not retried.
        mint1.spentYs.add(computeProofYHex(lockedProof.secret));
        final alreadySpentNutzap = (await senderSigner.signEvent(
          Event(
            recipientPub,
            WalletKind.nutzap,
            buildNutzapTags(
              lockedProofs: <CashuProof>[lockedProof],
              recipientMintRawUrl: 'https://mint-1.example.com',
              recipientPubkey: accountPub,
              relayHint: 'wss://relay.divine.video',
            ),
            'already spent',
          ),
        ))!;
        incomingNutzapEvents
          ..clear()
          ..add(alreadySpentNutzap);
        await repo3.refresh();
        final afterSpent = await store.read(accountPub);
        expect(
          afterSpent?.unredeemableNutzapIds,
          contains(alreadySpentNutzap.id),
        );

        await repo.dispose();
        await repo2.dispose();
        await repo3.dispose();
      },
    );
  });

  group('CashuWalletRepository — payment settlement guards', () {
    const mintUrl = 'https://mint-1.example.com';
    late _MockNostrClient nostr;
    late InMemoryWalletLocalStore store;
    late _SyntheticMint mint;
    late DateTime now;
    late CashuWalletRepository repo;

    setUp(() async {
      nostr = _MockNostrClient();
      when(() => nostr.writableRelays).thenReturn(
        const ['wss://relay.divine.video'],
      );
      store = InMemoryWalletLocalStore();
      mint = _SyntheticMint();
      now = DateTime.utc(2027);
      when(
        () => nostr.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      when(
        () => nostr.readEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer(
        (_) async => const QueryResult(events: [], endedBy: QueryEnd.complete),
      );
      when(
        () => nostr.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer(
        (call) async => okPublish(call.positionalArguments.first as Event),
      );
      await store.write(
        const WalletLocalState(
          accountPubkey: accountPub,
          walletPrivkeyHex: accountPriv,
          mints: [mintUrl],
        ),
      );
      repo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: LocalNostrSigner(accountPriv),
        nostrClient: nostr,
        localStore: store,
        clock: () => now,
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
      );
      addTearDown(repo.dispose);
    });

    Future<void> fund(int sats) async {
      final deposit = await repo.createDepositQuote(amountSats: sats);
      mint.mintQuotes[deposit.quoteId] = (
        amount: sats,
        state: MintQuoteState.paid,
        pubkey: null,
        expiry: 1765503600,
      );
      expect(
        await repo.claimDeposit(mintUrl: mintUrl, quoteId: deposit.quoteId),
        sats,
      );
    }

    Future<void> refreshPastGrace() async {
      for (var i = 0; i < 3; i++) {
        now = now.add(const Duration(minutes: 4));
        await repo.refresh();
      }
    }

    test(
      'drops an unpaid deposit invoice once the mint has expired it',
      () async {
        final expired = await repo.createDepositQuote(amountSats: 5);
        final live = await repo.createDepositQuote(amountSats: 6);
        final nowSec = now.millisecondsSinceEpoch ~/ 1000;
        mint.mintQuotes[live.quoteId] = (
          amount: 6,
          state: MintQuoteState.unpaid,
          pubkey: null,
          expiry: nowSec + 600,
        );
        mint.mintQuotes[expired.quoteId] = (
          amount: 5,
          state: MintQuoteState.unpaid,
          pubkey: null,
          expiry: nowSec - 2 * 3600,
        );

        await repo.refresh();

        final saved = await store.read(accountPub);
        expect(saved?.activeDepositQuotes.map((q) => q.quoteId), [
          live.quoteId,
        ]);
      },
    );

    test(
      'refuses a melt quote for a different amount than the invoice',
      () async {
        await fund(32);
        mint.meltQuoteAmountOverride = 30;

        final result = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));

        expect(result.outcome, PaymentOutcome.failed);
        expect(mint.meltCalls, 0);
        expect(repo.currentSnapshot.totalSats, 32);
      },
    );

    test(
      'does not pay an invoice again while its first melt is unsettled',
      () async {
        // Enough balance for a second melt, so only the in-flight check stops
        // it.
        await fund(32);
        await fund(32);
        mint.failMeltTransport = true;
        final first = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));
        expect(first.outcome, PaymentOutcome.unknown);

        mint.failMeltTransport = false;
        final second = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));

        expect(second.outcome, isNot(PaymentOutcome.paid));
        expect(mint.meltCalls, 1);
      },
    );

    test(
      'keeps proofs held by an unsettled melt out of new spends',
      () async {
        await fund(32);
        mint.failMeltTransport = true;
        final melt = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));
        expect(melt.outcome, PaymentOutcome.unknown);
        final swapsBefore = mint.swapCalls;

        await expectLater(
          repo.exportCashuToken(amountSats: 8),
          throwsA(isA<CashuException>()),
        );
        expect(mint.swapCalls, swapsBefore);
      },
    );

    test(
      'reports a refused melt as failed when its inputs are unspent',
      () async {
        await fund(32);
        mint
          ..refuseMelt = true
          ..meltVerifyUnpaid = true;

        final result = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));

        expect(result.outcome, PaymentOutcome.failed);
        expect(repo.currentSnapshot.unsettledOperationCount, 0);
        expect(repo.currentSnapshot.totalSats, 32);
      },
    );

    test(
      'never reports a refused melt as failed once its inputs are spent',
      () async {
        await fund(32);
        final held = (await store.read(
          accountPub,
        ))!.proofsByBucket[WalletLocalState.bucketKey(mintUrl, 'sat')]!;
        mint
          ..refuseMelt = true
          ..meltVerifyUnpaid = true
          ..spentYs.addAll(held.map((p) => computeProofYHex(p.secret)));

        final result = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));

        expect(result.outcome, PaymentOutcome.unknown);
        expect(repo.currentSnapshot.unsettledOperationCount, 1);
      },
    );

    test(
      'does not spend proofs again while a swap using them is unsettled',
      () async {
        await fund(16);
        await fund(16);
        mint.loseSwapResponseOnce = true;
        await expectLater(
          repo.exportCashuToken(amountSats: 4),
          throwsA(isA<CashuException>()),
        );
        expect(repo.currentSnapshot.unsettledOperationCount, 1);

        await repo.exportCashuToken(amountSats: 4);
        await refreshPastGrace();

        expect(repo.currentSnapshot.unsettledOperationCount, 0);
        // The lost export never reached the user, so its restore returns all
        // of its sats; only the second export leaves the wallet.
        expect(repo.currentSnapshot.totalSats, 28);
      },
    );

    test(
      'refuses a melt needing change at a mint without change recovery',
      () async {
        mint.supportsNut08 = false;
        await fund(32);

        final result = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));

        expect(result.outcome, PaymentOutcome.failed);
        expect(mint.meltCalls, 0);
        expect(repo.currentSnapshot.totalSats, 32);
      },
    );

    test(
      'keeps a paid melt unsettled when its change does not come back',
      () async {
        await fund(32);
        mint.withholdMeltChange = true;

        final result = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));

        expect(result.outcome, PaymentOutcome.unknown);
        expect(repo.currentSnapshot.unsettledOperationCount, 1);
      },
    );

    test(
      'does not settle a melt from a status for a different amount',
      () async {
        await fund(32);
        mint.failMeltTransport = true;
        final first = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));
        expect(first.outcome, PaymentOutcome.unknown);

        mint
          ..failMeltTransport = false
          ..meltVerifyUnpaid = true
          ..meltStatusAmountOverride = 99;
        await refreshPastGrace();

        expect(repo.currentSnapshot.unsettledOperationCount, 1);
      },
    );

    test(
      'keeps a swap unsettled when the mint restores only part of it',
      () async {
        await fund(16);
        mint
          ..loseSwapResponseOnce = true
          ..restoreDropFirst = true;
        await expectLater(
          repo.exportCashuToken(amountSats: 4),
          throwsA(isA<CashuException>()),
        );

        await refreshPastGrace();

        expect(repo.currentSnapshot.unsettledOperationCount, 1);
      },
    );

    test('publishes nothing signed as a different account', () async {
      final published = <Event>[];
      when(
        () => nostr.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((call) async {
        final event = call.positionalArguments.first as Event;
        published.add(event);
        return okPublish(event);
      });
      final wrongSigner = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: _OtherAccountSigner(accountPriv, recipientPriv),
        nostrClient: nostr,
        localStore: store,
        clock: () => now,
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
      );
      addTearDown(wrongSigner.dispose);

      final deposit = await wrongSigner.createDepositQuote(amountSats: 16);
      mint.mintQuotes[deposit.quoteId] = (
        amount: 16,
        state: MintQuoteState.paid,
        pubkey: null,
        expiry: 1765503600,
      );
      await wrongSigner.claimDeposit(
        mintUrl: mintUrl,
        quoteId: deposit.quoteId,
      );
      await wrongSigner.refresh();

      expect(published.where((event) => event.pubkey != accountPub), isEmpty);
    });

    test(
      'rejects a signature from the wrong key on an unchanged event',
      () async {
        final published = <Event>[];
        when(
          () => nostr.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((call) async {
          final event = call.positionalArguments.first as Event;
          published.add(event);
          return okPublish(event);
        });
        final wrongSigner = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: _OtherAccountSigner(
            accountPriv,
            recipientPriv,
            preserveAuthor: true,
          ),
          nostrClient: nostr,
          localStore: store,
          clock: () => now,
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );
        addTearDown(wrongSigner.dispose);

        final deposit = await wrongSigner.createDepositQuote(amountSats: 16);
        mint.mintQuotes[deposit.quoteId] = (
          amount: 16,
          state: MintQuoteState.paid,
          pubkey: null,
          expiry: 1765503600,
        );
        await wrongSigner.claimDeposit(
          mintUrl: mintUrl,
          quoteId: deposit.quoteId,
        );
        await wrongSigner.refresh();

        expect(published, isEmpty);
      },
    );

    test(
      'rechecks the active wallet session before transport writes',
      () async {
        var active = true;
        var checked = false;
        when(
          () => nostr.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((call) async {
          final canPublish =
              call.namedArguments[#canPublish] as bool Function();
          expect(canPublish(), isTrue);
          active = false;
          expect(canPublish(), isFalse);
          checked = true;
          return PublishOutcome(
            eventId: (call.positionalArguments.first as Event).id,
            acceptedBy: const [],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });
        final sessionRepo = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: LocalNostrSigner(accountPriv),
          nostrClient: nostr,
          localStore: store,
          isSessionActive: () => active,
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );
        addTearDown(sessionRepo.dispose);

        final deposit = await sessionRepo.createDepositQuote(amountSats: 16);
        mint.mintQuotes[deposit.quoteId] = (
          amount: 16,
          state: MintQuoteState.paid,
          pubkey: null,
          expiry: 1765503600,
        );
        expect(
          await sessionRepo.claimDeposit(
            mintUrl: mintUrl,
            quoteId: deposit.quoteId,
          ),
          16,
        );
        expect(checked, isTrue);
        expect((await store.read(accountPub))?.pendingProofBackups, isNotEmpty);
      },
    );

    test(
      'leaves an incoming Nutzap locked to someone else unclaimed',
      () async {
        final lockedOut = blindMessage(
          secret: createP2pkSecret('02$recipientPub'),
          amount: 16,
          keysetId: mint.keysetId,
        );
        final lockedProof = unblindSignature(
          signature: mint._signOutput(lockedOut.message),
          output: lockedOut,
          mintPublicKeyHex: mint._pubKeys[16]!,
        );
        final nutzap = (await LocalNostrSigner(recipientPriv).signEvent(
          Event(
            recipientPub,
            WalletKind.nutzap,
            buildNutzapTags(
              lockedProofs: <CashuProof>[lockedProof],
              recipientMintRawUrl: mintUrl,
              recipientPubkey: accountPub,
              relayHint: 'wss://relay.divine.video',
            ),
            'not yours',
          ),
        ))!;
        when(
          () => nostr.readEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((call) async {
          final filters = call.positionalArguments.first as List<Filter>;
          final wantsNutzaps = filters.any(
            (filter) => filter.kinds?.contains(WalletKind.nutzap) ?? false,
          );
          return QueryResult(
            events: wantsNutzaps ? <Event>[nutzap] : const <Event>[],
            endedBy: QueryEnd.complete,
          );
        });

        await repo.refresh();

        expect(mint.swapCalls, 0);
        expect(repo.currentSnapshot.totalSats, 0);
      },
    );

    test('keeps a saved export until all proofs are spent', () async {
      await fund(16);
      final exported = await repo.exportCashuToken(amountSats: 10);
      final proofs = decodeCashuToken(exported).proofs;

      mint.spentYs.add(computeProofYHex(proofs.first.secret));
      expect(await repo.checkExportedToken(), isFalse);
      expect(repo.pendingExportedToken, exported);

      mint.spentYs.addAll(
        proofs.map((proof) => computeProofYHex(proof.secret)),
      );
      expect(await repo.checkExportedToken(), isTrue);
      expect((await store.read(accountPub))?.pendingExportedToken, isNull);
    });

    test('reports a fee shortfall as insufficient balance', () async {
      // 21 sats cannot cover a 21-sat invoice plus the mint's fee reserve.
      await fund(21);

      final result = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));

      expect(result.outcome, PaymentOutcome.failed);
      expect(result.failure, WalletPaymentFailure.insufficientBalance);
      expect(mint.meltCalls, 0);
    });

    test('reports a recipient without a wallet as unavailable', () async {
      await fund(16);

      final result = await repo.sendZap(
        target: const ZapTarget(recipientPubkey: recipientPub),
        amountSats: 5,
      );

      expect(result.outcome, PaymentOutcome.failed);
      expect(result.failure, WalletPaymentFailure.recipientUnavailable);
    });

    test('does not hold a paid withdrawal as an unacknowledged Zap', () async {
      await fund(32);

      final result = await repo.meltToInvoice(bolt11: _bolt11ForSats(21));

      expect(result.outcome, PaymentOutcome.paid);
      expect((await store.read(accountPub))?.unacknowledgedZaps, isEmpty);
    });

    test(
      'redeeming an already-spent token leaves no unsettled operation',
      () async {
        await fund(16);
        final token = await repo.exportCashuToken(amountSats: 8);
        expect(await repo.redeemCashuToken(token), 8);

        await expectLater(
          repo.redeemCashuToken(token),
          throwsA(isA<CashuMintHttpException>()),
        );
        await refreshPastGrace();

        expect(repo.currentSnapshot.unsettledOperationCount, 0);
        expect(repo.currentSnapshot.totalSats, 16);
      },
    );

    test('exporting proofs another device already spent leaves no unsettled '
        'operation', () async {
      await fund(16);
      final held = (await store.read(
        accountPub,
      ))!.proofsByBucket[WalletLocalState.bucketKey(mintUrl, 'sat')]!;
      mint.spentYs.addAll(held.map((p) => computeProofYHex(p.secret)));

      await expectLater(
        repo.exportCashuToken(amountSats: 8),
        throwsA(isA<CashuMintHttpException>()),
      );
      await refreshPastGrace();

      expect(repo.currentSnapshot.unsettledOperationCount, 0);
      expect(repo.currentSnapshot.totalSats, 0);
      expect((await store.read(accountPub))?.pendingExportedToken, isNull);
    });

    test('previewWithdrawInvoice returns exact amount and fee reserve and '
        'rejects malformed or mismatched invoices', () async {
      await fund(32);

      final preview = await repo.previewWithdrawInvoice(
        bolt11: _bolt11ForSats(21),
      );
      expect(preview.mintUrl, mintUrl);
      expect(preview.quoteId, 'melt-q-1');
      expect(preview.amountSats, 21);
      expect(preview.feeReserveSats, 1);
      expect(preview.totalRequiredSats, 22);
      expect(preview.bolt11, _bolt11ForSats(21));

      await expectLater(
        repo.previewWithdrawInvoice(bolt11: 'not-an-invoice'),
        throwsA(isA<CashuException>()),
      );

      mint.meltQuoteAmountOverride = 99;
      await expectLater(
        repo.previewWithdrawInvoice(bolt11: _bolt11ForSats(21)),
        throwsA(isA<CashuException>()),
      );
    });

    test('inspectTokenForRedeem previews amount and mint offline and flags '
        'unconfigured mints', () async {
      await fund(16);
      final token = await repo.exportCashuToken(amountSats: 8, memo: 'coffee');
      final swapsBefore = mint.swapCalls;

      final knownPreview = repo.inspectTokenForRedeem(token);
      expect(knownPreview.mintUrl, mintUrl);
      expect(knownPreview.mintHost, 'mint-1.example.com');
      expect(knownPreview.amountSats, 8);
      expect(knownPreview.isConfiguredMint, isTrue);
      expect(mint.swapCalls, swapsBefore);

      final decoded = decodeCashuToken(token);
      final foreignToken = encodeCashuTokenV4(
        CashuToken(
          mint: 'https://unfamiliar.mint.example/cashu',
          unit: decoded.unit,
          memo: decoded.memo,
          proofs: decoded.proofs,
        ),
      );
      final foreignPreview = repo.inspectTokenForRedeem(foreignToken);
      expect(foreignPreview.mintUrl, 'https://unfamiliar.mint.example/cashu');
      expect(foreignPreview.mintHost, 'unfamiliar.mint.example');
      expect(foreignPreview.amountSats, 8);
      expect(foreignPreview.isConfiguredMint, isFalse);
      expect(mint.swapCalls, swapsBefore);
    });

    test('canSendZaps false blocks sendZap while keeping withdraw and export '
        'working', () async {
      await fund(32);
      final restricted = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: LocalNostrSigner(accountPriv),
        nostrClient: nostr,
        localStore: store,
        canSendZaps: () => false,
        clock: () => now,
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
      );
      addTearDown(restricted.dispose);

      final blocked = await restricted.sendZap(
        target: const ZapTarget(
          recipientPubkey: recipientPub,
          recipientLud16: 'bob@example.com',
        ),
        amountSats: 8,
      );
      expect(blocked.outcome, PaymentOutcome.failed);
      expect(blocked.failure, WalletPaymentFailure.sendingDisabled);

      // Withdraw and export remain available for fund recovery.
      final exported = await restricted.exportCashuToken(amountSats: 4);
      expect(exported.startsWith('cashuB'), isTrue);
      final melted = await restricted.meltToInvoice(bolt11: _bolt11ForSats(10));
      expect(melted.outcome, PaymentOutcome.paid);
    });

    test('retractReceiveEndpoints retries failed deletions '
        'while preserving local proofs', () async {
      await fund(16);
      final signer = LocalNostrSigner(accountPriv);
      final nutzapInfo = (await signer.signEvent(
        Event(
          accountPub,
          WalletKind.nutzapInfo,
          buildNutzapInfoTags(
            walletPubkeyXOnly: xOnlyPubkeyFromPrivateKey(accountPriv),
            mintUrls: const [mintUrl],
            relayUrls: const ['wss://relay.divine.video'],
          ),
          '',
        ),
      ))!;
      final saved = (await store.read(accountPub))!;
      await store.write(
        saved.copyWith(
          lightningAddress: 'alice@divine.video',
          localNutzapInfoEventJson: jsonEncode(nutzapInfo.toJson()),
        ),
      );

      var deleteWalletCalls = 0;
      var servicesReady = false;
      final lnAddrClient = LightningAddressClient(
        baseUrl: 'https://names.divine.video',
        signer: signer,
        expectedAccountPubkey: accountPub,
        httpClient: MockClient((request) async {
          if (request.method == 'DELETE' &&
              request.url.path == '/api/lightning/wallet') {
            deleteWalletCalls++;
            return http.Response('{}', servicesReady ? 200 : 503);
          }
          return http.Response('not found', 404);
        }),
      );
      const connectedRelay = 'wss://relay.divine.video';
      const offlineRelay = 'wss://relay.example.com';
      when(() => nostr.writableRelays).thenReturn(
        const [connectedRelay, offlineRelay],
      );
      final published = <Event>[];
      when(
        () => nostr.readCurrentVersion(
          kind: WalletKind.nutzapInfo,
          pubkey: accountPub,
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => CurrentVersionFound(nutzapInfo));
      when(
        () => nostr.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((call) async {
        final ev = call.positionalArguments.first as Event;
        published.add(ev);
        final targets = call.namedArguments[#targetRelays] as List<String>?;
        final offlineTargeted = targets?.contains(offlineRelay) ?? false;
        return PublishOutcome(
          eventId: ev.id,
          acceptedBy: [connectedRelay, if (servicesReady) offlineRelay],
          rejectedBy: const {},
          noResponseFrom: const [],
          unreachableTargets: [
            if (offlineTargeted && !servicesReady) offlineRelay,
          ],
        );
      });

      final retractingRepo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: signer,
        nostrClient: nostr,
        localStore: store,
        lightningAddressClient: lnAddrClient,
        clock: () => now,
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
      );
      addTearDown(retractingRepo.dispose);

      await expectLater(
        retractingRepo.retractReceiveEndpoints(),
        throwsA(isA<CashuException>()),
      );
      expect(
        (await store.read(accountPub))?.localNutzapInfoEventJson,
        isNotNull,
      );
      expect((await store.read(accountPub))?.lightningAddress, isNotNull);

      published.clear();
      servicesReady = true;
      await retractingRepo.retractReceiveEndpoints();

      expect(deleteWalletCalls, 2);
      final deletion = published.singleWhere(
        (ev) => ev.kind == WalletKind.deletion,
      );
      expect(deletion.tags, contains(equals(['e', nutzapInfo.id])));
      expect(
        deletion.tags,
        contains(equals(['a', '${WalletKind.nutzapInfo}:$accountPub:'])),
      );
      expect(
        deletion.tags,
        contains(equals(['k', WalletKind.nutzapInfo.toString()])),
      );
      final after = (await store.read(accountPub))!;
      expect(after.lightningAddress, isNull);
      expect(after.localNutzapInfoEventJson, isNull);
      // Local proofs remain intact for withdrawal.
      expect(retractingRepo.currentSnapshot.totalSats, 16);

      // When relays fail to answer and no local 10019 exists, retraction still
      // publishes coordinate deletion (`a` + `k`) so unseen copies are deleted.
      published.clear();
      when(
        () => nostr.readCurrentVersion(
          kind: WalletKind.nutzapInfo,
          pubkey: accountPub,
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
      await retractingRepo.retractReceiveEndpoints();
      expect(deleteWalletCalls, 3);
      final fallbackDeletion = published.singleWhere(
        (ev) => ev.kind == WalletKind.deletion,
      );
      expect(
        fallbackDeletion.tags,
        contains(equals(['a', '${WalletKind.nutzapInfo}:$accountPub:'])),
      );
      expect(
        fallbackDeletion.tags,
        contains(equals(['k', WalletKind.nutzapInfo.toString()])),
      );

      // When relays confirm CurrentVersionAbsent and no local 10019 exists,
      // skip publishing an unnecessary kind-5 deletion (still deletes LN addr).
      published.clear();
      when(
        () => nostr.readCurrentVersion(
          kind: WalletKind.nutzapInfo,
          pubkey: accountPub,
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      await retractingRepo.retractReceiveEndpoints();
      expect(deleteWalletCalls, 4);
      expect(published.where((ev) => ev.kind == WalletKind.deletion), isEmpty);
    });

    test(
      'retracts public receiving endpoints without creating a wallet',
      () async {
        await store.delete(accountPub);
        final signer = LocalNostrSigner(accountPriv);
        when(
          () => nostr.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: accountPub,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final freshInstall = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: store,
        );
        addTearDown(freshInstall.dispose);

        await freshInstall.retractReceiveEndpoints();

        final published =
            verify(
                  () => nostr.publishEventAwaitOk(
                    captureAny(),
                    targetRelays: any(named: 'targetRelays'),
                    canPublish: any(named: 'canPublish'),
                  ),
                ).captured.single
                as Event;
        expect(published.kind, WalletKind.deletion);
        expect(published.tags, contains(equals(['a', '10019:$accountPub:'])));
        expect(await store.read(accountPub), isNull);
      },
    );

    test(
      'retracts a cached advertisement even when relays report none',
      () async {
        // A relay read can miss an advertisement this device published, so
        // the cached copy still gets its own deletion.
        final signer = LocalNostrSigner(accountPriv);
        final cached = (await signer.signEvent(
          Event(
            accountPub,
            WalletKind.nutzapInfo,
            buildNutzapInfoTags(
              walletPubkeyXOnly: xOnlyPubkeyFromPrivateKey(accountPriv),
              mintUrls: const [mintUrl],
              relayUrls: const ['wss://relay.divine.video'],
            ),
            '',
          ),
        ))!;
        await store.write(
          WalletLocalState(
            accountPubkey: accountPub,
            localNutzapInfoEventJson: jsonEncode(cached.toJson()),
          ),
        );
        when(
          () => nostr.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: accountPub,
          ),
        ).thenAnswer((_) async => const CurrentVersionAbsent());
        final repository = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: store,
        );
        addTearDown(repository.dispose);

        await repository.retractReceiveEndpoints();

        final deletion =
            verify(
                  () => nostr.publishEventAwaitOk(
                    captureAny(),
                    targetRelays: any(named: 'targetRelays'),
                    canPublish: any(named: 'canPublish'),
                  ),
                ).captured.single
                as Event;
        expect(deletion.kind, WalletKind.deletion);
        expect(deletion.tags, contains(equals(['e', cached.id])));
      },
    );

    test(
      'signs the Lightning address removal with the background signer',
      () async {
        await store.delete(accountPub);
        final signer = LocalNostrSigner(accountPriv);
        when(
          () => nostr.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: accountPub,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final lightningAddressClient = LightningAddressClient(
          baseUrl: 'https://names.example.com',
          signer: signer,
          expectedAccountPubkey: accountPub,
          httpClient: MockClient((_) async => http.Response('{}', 200)),
        );
        final backgroundSigned = <int>[];
        final repository = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: store,
          lightningAddressClient: lightningAddressClient,
          signRetractionEvent: (event) {
            backgroundSigned.add(event.kind);
            return signer.signEvent(event);
          },
        );
        addTearDown(repository.dispose);

        await repository.retractReceiveEndpoints();

        // Background retraction must not open the signer's approval UI, so
        // both the NIP-98 request and the NIP-09 deletion use the callback.
        expect(
          backgroundSigned,
          unorderedEquals([WalletKind.httpAuth, WalletKind.deletion]),
        );
      },
    );

    test(
      'retracts public receiving endpoints when local wallet is unreadable',
      () async {
        final unreadableStore = _MockWalletLocalStore();
        when(
          () => unreadableStore.read(accountPub),
        ).thenThrow(StateError('Wallet encryption key unavailable'));
        final signer = LocalNostrSigner(accountPriv);
        var lightningAddressDeletes = 0;
        final lightningAddressClient = LightningAddressClient(
          baseUrl: 'https://names.example.com',
          signer: signer,
          expectedAccountPubkey: accountPub,
          httpClient: MockClient((request) async {
            expect(request.method, 'DELETE');
            lightningAddressDeletes++;
            return http.Response('{}', 200);
          }),
        );
        final repository = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: unreadableStore,
          lightningAddressClient: lightningAddressClient,
        );
        addTearDown(repository.dispose);

        await repository.retractReceiveEndpoints();

        expect(lightningAddressDeletes, 1);
        final deletion =
            verify(
                  () => nostr.publishEventAwaitOk(
                    captureAny(),
                    targetRelays: any(named: 'targetRelays'),
                    canPublish: any(named: 'canPublish'),
                  ),
                ).captured.single
                as Event;
        expect(deletion.kind, WalletKind.deletion);
        expect(deletion.tags, contains(equals(['a', '10019:$accountPub:'])));
      },
    );

    test(
      'still publishes retraction if the local cutoff cannot be saved',
      () async {
        registerFallbackValue(WalletLocalState.empty(accountPub));
        final unwritableStore = _MockWalletLocalStore();
        when(() => unwritableStore.read(accountPub)).thenAnswer(
          (_) => store.read(accountPub),
        );
        when(() => unwritableStore.write(any())).thenThrow(
          StateError('Could not save wallet'),
        );
        when(
          () => nostr.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: accountPub,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final repository = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: LocalNostrSigner(accountPriv),
          nostrClient: nostr,
          localStore: unwritableStore,
        );
        addTearDown(repository.dispose);

        await expectLater(
          repository.retractReceiveEndpoints(),
          throwsStateError,
        );

        final deletion =
            verify(
                  () => nostr.publishEventAwaitOk(
                    captureAny(),
                    targetRelays: any(named: 'targetRelays'),
                    canPublish: any(named: 'canPublish'),
                  ),
                ).captured.single
                as Event;
        expect(deletion.kind, WalletKind.deletion);
      },
    );

    test(
      'publishes a newer advertisement after a partial retraction',
      () async {
        final signer = LocalNostrSigner(accountPriv);
        final oldAdvertisement = (await signer.signEvent(
          Event(
            accountPub,
            WalletKind.nutzapInfo,
            buildNutzapInfoTags(
              walletPubkeyXOnly: xOnlyPubkeyFromPrivateKey(accountPriv),
              mintUrls: const [mintUrl],
              relayUrls: const ['wss://relay.divine.video'],
            ),
            '',
          ),
        ))!;
        final saved = (await store.read(accountPub))!;
        await store.write(
          saved.copyWith(
            localNutzapInfoEventJson: jsonEncode(oldAdvertisement.toJson()),
          ),
        );
        const connected = 'wss://relay.divine.video';
        const other = 'wss://relay.example.com';
        when(() => nostr.writableRelays).thenReturn(const [connected, other]);
        when(
          () => nostr.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: accountPub,
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer((_) async => CurrentVersionFound(oldAdvertisement));
        final sent = <Event>[];
        when(
          () => nostr.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((call) async {
          final event = call.positionalArguments.single as Event;
          sent.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: [
              connected,
              if (event.kind != WalletKind.deletion) other,
            ],
            rejectedBy: const {},
            noResponseFrom: const [],
            unreachableTargets: [
              if (event.kind == WalletKind.deletion) other,
            ],
          );
        });
        var canSend = false;
        final repository = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: store,
          canSendZaps: () => canSend,
          config: const CashuWalletConfig(
            defaultMintUrl: mintUrl,
            nutzapsEnabled: true,
          ),
          clock: () => DateTime.fromMillisecondsSinceEpoch(
            oldAdvertisement.createdAt * 1000,
          ),
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );
        addTearDown(repository.dispose);

        await expectLater(
          repository.retractReceiveEndpoints(),
          throwsA(isA<CashuException>()),
        );
        final deletion = sent.single;
        final restricted = (await store.read(accountPub))!;
        expect(
          WalletLocalState.fromJsonString(
            restricted.toJsonString(),
          ).nutzapRetractionAt,
          deletion.createdAt,
        );
        expect(restricted.localNutzapInfoEventJson, isNotNull);

        canSend = true;
        await repository.refresh();

        final newAdvertisement = sent.singleWhere(
          (event) => event.kind == WalletKind.nutzapInfo,
        );
        expect(newAdvertisement.createdAt, greaterThan(deletion.createdAt));
        expect(newAdvertisement.id, isNot(oldAdvertisement.id));
        expect((await store.read(accountPub))?.nutzapRetractionAt, isNull);
      },
    );

    test(
      'publishes a fresh newer advertisement after retraction ran during a '
      'local-storage read failure',
      () async {
        registerFallbackValue(WalletLocalState.empty(accountPub));
        final signer = LocalNostrSigner(accountPriv);
        final oldAdvertisement = (await signer.signEvent(
          Event(
            accountPub,
            WalletKind.nutzapInfo,
            buildNutzapInfoTags(
              walletPubkeyXOnly: xOnlyPubkeyFromPrivateKey(accountPriv),
              mintUrls: const [mintUrl],
              relayUrls: const ['wss://relay.divine.video'],
            ),
            '',
            createdAt: 1765500000,
          ),
        ))!;
        final saved = (await store.read(accountPub))!;
        await store.write(
          saved.copyWith(
            localNutzapInfoEventJson: jsonEncode(oldAdvertisement.toJson()),
          ),
        );

        var storageReadable = false;
        final flakyStore = _MockWalletLocalStore();
        when(() => flakyStore.read(accountPub)).thenAnswer((_) async {
          if (!storageReadable) {
            throw StateError('Temporary local keystore read failure');
          }
          return store.read(accountPub);
        });
        when(() => flakyStore.write(any())).thenAnswer((call) {
          return store.write(
            call.positionalArguments.single as WalletLocalState,
          );
        });

        var relaysHaveAdvertisement = true;
        when(
          () => nostr.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: accountPub,
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer(
          (_) async => relaysHaveAdvertisement
              ? CurrentVersionFound(oldAdvertisement)
              : const CurrentVersionAbsent(),
        );
        final sent = <Event>[];
        when(
          () => nostr.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((call) async {
          final event = call.positionalArguments.single as Event;
          sent.add(event);
          if (event.kind == WalletKind.deletion) {
            relaysHaveAdvertisement = false;
          }
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.divine.video'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        final retractionTime = DateTime.fromMillisecondsSinceEpoch(
          1765500010 * 1000,
          isUtc: true,
        );
        final retractingRepo = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: flakyStore,
          canSendZaps: () => false,
          config: const CashuWalletConfig(
            defaultMintUrl: mintUrl,
            nutzapsEnabled: true,
          ),
          clock: () => retractionTime,
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );
        addTearDown(retractingRepo.dispose);

        await retractingRepo.retractReceiveEndpoints();
        final deletion = sent.single;
        expect(deletion.kind, WalletKind.deletion);

        // Storage was unreadable during retraction, so local cache still holds
        // the old 10019 and no nutzapRetractionAt cutoff.
        storageReadable = true;
        final cachedAfterRetraction = (await store.read(accountPub))!;
        expect(cachedAfterRetraction.nutzapRetractionAt, isNull);
        expect(cachedAfterRetraction.localNutzapInfoEventJson, isNotNull);

        // Enforcement lifts on a fresh repository instance even in the same
        // clock second; relays report CurrentVersionAbsent() after honoring
        // the NIP-09 deletion.
        final recoveredRepo = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: flakyStore,
          canSendZaps: () => true,
          config: const CashuWalletConfig(
            defaultMintUrl: mintUrl,
            nutzapsEnabled: true,
          ),
          clock: () => retractionTime,
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );
        addTearDown(recoveredRepo.dispose);

        await recoveredRepo.ensureInitialized();

        final newAdvertisement = sent.singleWhere(
          (event) => event.kind == WalletKind.nutzapInfo,
        );
        expect(newAdvertisement.id, isNot(oldAdvertisement.id));
        expect(newAdvertisement.createdAt, greaterThan(deletion.createdAt));
        final persisted = Event.fromJson(
          jsonDecode((await store.read(accountPub))!.localNutzapInfoEventJson!)
              as Map<String, dynamic>,
        );
        expect(persisted.id, newAdvertisement.id);
      },
    );

    test(
      'publishes a fresh newer advertisement after fresh-install retraction '
      'without local wallet state',
      () async {
        final signer = LocalNostrSigner(accountPriv);
        final freshStore = InMemoryWalletLocalStore();
        const remoteWalletKey = accountPriv;
        final remoteWalletEnc = (await signer.nip44Encrypt(
          accountPub,
          encodeWalletMetadataPlaintext(
            const WalletMetadataPayload(
              privkeyHex: remoteWalletKey,
              mints: <String>[mintUrl],
            ),
          ),
        ))!;
        final remoteWalletEvent = (await signer.signEvent(
          Event(
            accountPub,
            WalletKind.walletMetadata,
            const <List<String>>[],
            remoteWalletEnc,
            createdAt: 1765500000,
          ),
        ))!;
        final oldAdvertisement = (await signer.signEvent(
          Event(
            accountPub,
            WalletKind.nutzapInfo,
            buildNutzapInfoTags(
              walletPubkeyXOnly: xOnlyPubkeyFromPrivateKey(remoteWalletKey),
              mintUrls: const [mintUrl],
              relayUrls: const ['wss://relay.divine.video'],
            ),
            '',
            createdAt: 1765500000,
          ),
        ))!;

        var relaysHaveAdvertisement = true;
        when(
          () => nostr.readCurrentVersion(
            kind: WalletKind.walletMetadata,
            pubkey: accountPub,
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer((_) async => CurrentVersionFound(remoteWalletEvent));
        when(
          () => nostr.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: accountPub,
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer(
          (_) async => relaysHaveAdvertisement
              ? CurrentVersionFound(oldAdvertisement)
              : const CurrentVersionAbsent(),
        );
        final sent = <Event>[];
        when(
          () => nostr.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((call) async {
          final event = call.positionalArguments.single as Event;
          sent.add(event);
          if (event.kind == WalletKind.deletion) {
            relaysHaveAdvertisement = false;
          }
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.divine.video'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        final retractionTime = DateTime.fromMillisecondsSinceEpoch(
          1765500010 * 1000,
          isUtc: true,
        );
        final retractingRepo = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: freshStore,
          canSendZaps: () => false,
          config: const CashuWalletConfig(
            defaultMintUrl: mintUrl,
            nutzapsEnabled: true,
          ),
          clock: () => retractionTime,
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );

        await retractingRepo.retractReceiveEndpoints();
        await retractingRepo.dispose();

        final deletion = sent.single;
        expect(deletion.kind, WalletKind.deletion);
        // Fresh-install retraction must not create an empty local wallet blob.
        expect(await freshStore.read(accountPub), isNull);

        // Clearance returns in the same clock second on a fresh repository that
        // adopts the relay 17375 wallet metadata while relays report 10019
        // absent.
        final recoveredRepo = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: signer,
          nostrClient: nostr,
          localStore: freshStore,
          canSendZaps: () => true,
          config: const CashuWalletConfig(
            defaultMintUrl: mintUrl,
            nutzapsEnabled: true,
          ),
          clock: () => retractionTime,
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );
        addTearDown(recoveredRepo.dispose);

        await recoveredRepo.ensureInitialized();

        final newAdvertisement = sent.singleWhere(
          (event) => event.kind == WalletKind.nutzapInfo,
        );
        expect(newAdvertisement.id, isNot(oldAdvertisement.id));
        expect(newAdvertisement.createdAt, greaterThan(deletion.createdAt));
      },
    );

    group('advertising again after a retraction', () {
      late List<Event> sent;
      late List<List<String>?> sentTargetRelays;
      late Event? relayAdvertisement;
      late bool relaysHonorDeletion;
      final deletionTime = DateTime.fromMillisecondsSinceEpoch(
        1765500010 * 1000,
        isUtc: true,
      );

      CashuWalletRepository walletOn(
        WalletLocalStore localStore, {
        bool Function()? canSendZaps,
        DateTime? at,
        int? Function()? readPendingNutzapRetractionAt,
        void Function(int? createdAt)? writePendingNutzapRetractionAt,
      }) {
        final wallet = CashuWalletRepository(
          accountPubkey: accountPub,
          signer: LocalNostrSigner(accountPriv),
          nostrClient: nostr,
          localStore: localStore,
          canSendZaps: canSendZaps,
          readPendingNutzapRetractionAt: readPendingNutzapRetractionAt,
          writePendingNutzapRetractionAt: writePendingNutzapRetractionAt,
          config: const CashuWalletConfig(
            defaultMintUrl: mintUrl,
            nutzapsEnabled: true,
          ),
          // Unless told otherwise, a step runs in the deletion's clock
          // second, the case where a NIP-09 coordinate deletion still covers
          // an advertisement.
          clock: () => at ?? deletionTime,
          mintClientFactory: (url) =>
              CashuMintClient(url, httpClient: mint.createHttpClient()),
        );
        addTearDown(wallet.dispose);
        return wallet;
      }

      setUp(() {
        sent = [];
        sentTargetRelays = [];
        relayAdvertisement = null;
        relaysHonorDeletion = true;
        when(
          () => nostr.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: accountPub,
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer(
          (_) async => relayAdvertisement == null
              ? const CurrentVersionAbsent()
              : CurrentVersionFound(relayAdvertisement!),
        );
        when(
          () => nostr.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((call) async {
          final event = call.positionalArguments.first as Event;
          sent.add(event);
          sentTargetRelays.add(
            call.namedArguments[#targetRelays] as List<String>?,
          );
          if (event.kind == WalletKind.deletion && relaysHonorDeletion) {
            relayAdvertisement = null;
          }
          return okPublish(event);
        });
      });

      Iterable<Event> advertisements() =>
          sent.where((event) => event.kind == WalletKind.nutzapInfo);

      test(
        'signs a fresh advertisement when relays report none, even if the '
        'cached one still matches',
        () async {
          final localStore = InMemoryWalletLocalStore();
          await walletOn(localStore).ensureInitialized();
          final cached = advertisements().single;
          sent.clear();

          // Relays dropped it (for example, a deletion this device could not
          // record), while the cached copy is still exactly what the wallet
          // would advertise.
          await walletOn(localStore).ensureInitialized();

          final fresh = advertisements().single;
          expect(fresh.id, isNot(cached.id));
          expect(fresh.createdAt, greaterThan(cached.createdAt));
        },
      );

      for (final honored in [true, false]) {
        test(
          'the same wallet advertises past the deletion second after a '
          'retraction it could not record locally '
          '(relays ${honored ? 'honor' : 'ignore'} the deletion)',
          () async {
            relaysHonorDeletion = honored;
            registerFallbackValue(WalletLocalState.empty(accountPub));
            final backing = InMemoryWalletLocalStore();
            var readable = true;
            final flakyStore = _MockWalletLocalStore();
            when(() => flakyStore.read(accountPub)).thenAnswer((_) async {
              if (!readable) throw StateError('keystore unavailable');
              return backing.read(accountPub);
            });
            when(() => flakyStore.write(any())).thenAnswer(
              (call) => backing.write(
                call.positionalArguments.single as WalletLocalState,
              ),
            );
            await walletOn(
              backing,
              at: deletionTime.subtract(const Duration(minutes: 1)),
            ).ensureInitialized();
            relayAdvertisement = advertisements().single;
            sent.clear();

            // A wallet caches its state after the first read, so the failure
            // has to hit the instance's first load: the retraction itself.
            var receiving = false;
            final wallet = walletOn(flakyStore, canSendZaps: () => receiving);
            readable = false;
            await wallet.retractReceiveEndpoints();
            final deletion = sent.single;
            expect(deletion.kind, WalletKind.deletion);
            sent.clear();

            // Storage recovers without the cutoff, and receiving is allowed
            // again on the same instance.
            readable = true;
            receiving = true;
            expect(
              (await backing.read(accountPub))?.nutzapRetractionAt,
              isNull,
            );
            await wallet.refresh();

            expect(
              advertisements().single.createdAt,
              greaterThan(deletion.createdAt),
            );
          },
        );
      }

      test(
        'republishes to all writable relays after disposing the retracting '
        'repository when local storage failed and another relay kept the '
        'old 10019',
        () async {
          relaysHonorDeletion = false;
          registerFallbackValue(WalletLocalState.empty(accountPub));
          final backing = InMemoryWalletLocalStore();
          var readable = true;
          final flakyStore = _MockWalletLocalStore();
          when(() => flakyStore.read(accountPub)).thenAnswer((_) async {
            if (!readable) throw StateError('keystore unavailable');
            return backing.read(accountPub);
          });
          when(() => flakyStore.write(any())).thenAnswer(
            (call) => backing.write(
              call.positionalArguments.single as WalletLocalState,
            ),
          );
          await walletOn(
            backing,
            at: deletionTime.subtract(const Duration(minutes: 1)),
          ).ensureInitialized();
          relayAdvertisement = advertisements().single;
          sent.clear();
          sentTargetRelays.clear();

          int? sharedPendingRetractionAt;
          final retractingWallet = walletOn(
            flakyStore,
            canSendZaps: () => false,
            readPendingNutzapRetractionAt: () => sharedPendingRetractionAt,
            writePendingNutzapRetractionAt: (value) =>
                sharedPendingRetractionAt = value,
          );
          readable = false;
          await retractingWallet.retractReceiveEndpoints();
          await retractingWallet.dispose();
          final deletion = sent.single;
          expect(deletion.kind, WalletKind.deletion);
          expect(sharedPendingRetractionAt, deletion.createdAt);
          sent.clear();
          sentTargetRelays.clear();

          // Storage recovers without persisted nutzapRetractionAt, relay B
          // still returns the matching old 10019, and a replacement
          // repository starts for the same account.
          readable = true;
          expect(
            (await backing.read(accountPub))?.nutzapRetractionAt,
            isNull,
          );
          final replacementWallet = walletOn(
            flakyStore,
            canSendZaps: () => true,
            readPendingNutzapRetractionAt: () => sharedPendingRetractionAt,
            writePendingNutzapRetractionAt: (value) =>
                sharedPendingRetractionAt = value,
          );
          await replacementWallet.ensureInitialized();

          expect(
            advertisements().single.createdAt,
            greaterThan(deletion.createdAt),
          );
          final adIndex = sent.indexWhere(
            (event) => event.kind == WalletKind.nutzapInfo,
          );
          expect(sentTargetRelays[adIndex], nostr.writableRelays);
          expect(sharedPendingRetractionAt, isNull);
        },
      );

      test(
        'republishes past the deletion second on a fresh install after '
        'disposing the retracting repository when one relay still returns '
        'the old 10019',
        () async {
          relaysHonorDeletion = false;
          final priorStore = InMemoryWalletLocalStore();
          await walletOn(
            priorStore,
            at: deletionTime.subtract(const Duration(minutes: 1)),
          ).ensureInitialized();
          relayAdvertisement = advertisements().single;
          sent.clear();
          sentTargetRelays.clear();

          final freshStore = InMemoryWalletLocalStore();
          int? sharedPendingRetractionAt;
          final retractingWallet = walletOn(
            freshStore,
            canSendZaps: () => false,
            readPendingNutzapRetractionAt: () => sharedPendingRetractionAt,
            writePendingNutzapRetractionAt: (value) =>
                sharedPendingRetractionAt = value,
          );
          await retractingWallet.retractReceiveEndpoints();
          await retractingWallet.dispose();
          final deletion = sent.single;
          expect(deletion.kind, WalletKind.deletion);
          expect(await freshStore.read(accountPub), isNull);
          expect(sharedPendingRetractionAt, deletion.createdAt);
          sent.clear();
          sentTargetRelays.clear();

          // Same clock second, fresh install (no local cache), and relay B
          // still returns the pre-retraction 10019 (CurrentVersionFound).
          final replacementWallet = walletOn(
            freshStore,
            canSendZaps: () => true,
            readPendingNutzapRetractionAt: () => sharedPendingRetractionAt,
            writePendingNutzapRetractionAt: (value) =>
                sharedPendingRetractionAt = value,
          );
          await replacementWallet.ensureInitialized();

          expect(
            advertisements().single.createdAt,
            greaterThan(deletion.createdAt),
          );
          final adIndex = sent.indexWhere(
            (event) => event.kind == WalletKind.nutzapInfo,
          );
          expect(sentTargetRelays[adIndex], nostr.writableRelays);
          expect(sharedPendingRetractionAt, isNull);
        },
      );

      test(
        'retractReceiveEndpoints does not sign NIP-98 DELETE after disposal',
        () async {
          final signer = LocalNostrSigner(accountPriv);
          final loadStarted = Completer<void>();
          final releaseLoad = Completer<WalletLocalState?>();
          final store = _MockWalletLocalStore();
          when(() => store.read(accountPub)).thenAnswer((_) {
            if (!loadStarted.isCompleted) loadStarted.complete();
            return releaseLoad.future;
          });
          var deleteRequests = 0;
          var signCalls = 0;
          final httpClient = MockClient((request) async {
            deleteRequests++;
            return http.Response('{}', 200);
          });
          addTearDown(httpClient.close);
          final repository = CashuWalletRepository(
            accountPubkey: accountPub,
            signer: signer,
            nostrClient: nostr,
            localStore: store,
            httpClient: httpClient,
            config: const CashuWalletConfig(
              defaultMintUrl: 'https://mint.example.com',
              lightningAddressApiBaseUrl: 'https://lightning.example.com',
            ),
            signRetractionEvent: (event) async {
              signCalls++;
              return signer.signEvent(event);
            },
          );

          final retractFuture = repository.retractReceiveEndpoints();
          await loadStarted.future;
          final disposeFuture = repository.dispose();
          releaseLoad.complete(null);

          await expectLater(retractFuture, throwsA(isA<CashuException>()));
          await disposeFuture;
          expect(signCalls, 0);
          expect(deleteRequests, 0);
        },
      );

      test(
        'retractReceiveEndpoints drops NIP-98 DELETE if disposed while '
        'awaiting signature',
        () async {
          final signer = LocalNostrSigner(accountPriv);
          final store = InMemoryWalletLocalStore();
          final signStarted = Completer<void>();
          final releaseSign = Completer<void>();
          var deleteRequests = 0;
          final httpClient = MockClient((request) async {
            deleteRequests++;
            return http.Response('{}', 200);
          });
          addTearDown(httpClient.close);
          final repository = CashuWalletRepository(
            accountPubkey: accountPub,
            signer: signer,
            nostrClient: nostr,
            localStore: store,
            httpClient: httpClient,
            config: const CashuWalletConfig(
              defaultMintUrl: 'https://mint.example.com',
              lightningAddressApiBaseUrl: 'https://lightning.example.com',
            ),
            signRetractionEvent: (event) async {
              if (!signStarted.isCompleted) signStarted.complete();
              await releaseSign.future;
              return signer.signEvent(event);
            },
          );

          final retractFuture = repository.retractReceiveEndpoints();
          await signStarted.future;
          final disposeFuture = repository.dispose();
          releaseSign.complete();

          await expectLater(retractFuture, throwsA(isA<CashuException>()));
          await disposeFuture;
          expect(deleteRequests, 0);
        },
      );
    });

    test('withdraw-only refresh skips both Lightning address sync and '
        'incoming Nutzap collection', () async {
      final signer = LocalNostrSigner(accountPriv);
      final senderSigner = LocalNostrSigner(recipientPriv);
      final walletXOnly = xOnlyPubkeyFromPrivateKey(accountPriv);
      final out = blindMessage(
        secret: createP2pkSecret('02$walletXOnly'),
        amount: 8,
        keysetId: mint.keysetId,
      );
      final proof = unblindSignature(
        signature: mint._signOutput(out.message),
        output: out,
        mintPublicKeyHex: mint._pubKeys[8]!,
      );
      final incomingNutzap = (await senderSigner.signEvent(
        Event(
          recipientPub,
          WalletKind.nutzap,
          buildNutzapTags(
            lockedProofs: [proof],
            recipientMintRawUrl: mintUrl,
            recipientPubkey: accountPub,
            relayHint: 'wss://relay.divine.video',
          ),
          'incoming',
        ),
      ))!;
      when(
        () => nostr.readEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer((call) async {
        final filters = call.positionalArguments.first as List<Filter>;
        final wantsNutzaps = filters.any(
          (f) => f.kinds?.contains(WalletKind.nutzap) ?? false,
        );
        return QueryResult(
          events: wantsNutzaps ? [incomingNutzap] : const [],
          endedBy: QueryEnd.complete,
        );
      });

      var lightningSyncCalls = 0;
      final lnAddrClient = LightningAddressClient(
        baseUrl: 'https://names.divine.video',
        signer: signer,
        expectedAccountPubkey: accountPub,
        httpClient: MockClient((request) async {
          lightningSyncCalls++;
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );

      final withdrawOnlyRepo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: signer,
        nostrClient: nostr,
        localStore: store,
        config: const CashuWalletConfig(
          defaultMintUrl: mintUrl,
          nutzapsEnabled: true,
        ),
        canSendZaps: () => false,
        lightningAddressClient: lnAddrClient,
        clock: () => now,
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
      );
      addTearDown(withdrawOnlyRepo.dispose);

      await withdrawOnlyRepo.refresh();

      expect(lightningSyncCalls, 0);
      expect(mint.swapCalls, 0);
      expect(withdrawOnlyRepo.currentSnapshot.totalSats, 0);
    });

    test('nutzapsEnabled false skips auto-collection, blocked senders are '
        'skipped during auto-collection but can be claimed manually, and '
        'unowned/invalid 9321 events are marked unredeemable so pagination '
        'advances', () async {
      final signer = LocalNostrSigner(accountPriv);
      final blockedSenderSigner = LocalNostrSigner(recipientPriv);
      const otherSenderPriv =
          '3333333333333333333333333333333333333333333333333333333333333333';
      final otherSenderSigner = LocalNostrSigner(otherSenderPriv);
      final otherSenderPub = (await otherSenderSigner.getPublicKey())!;
      final walletXOnly = xOnlyPubkeyFromPrivateKey(accountPriv);

      Future<Event> makeLockedNutzap({
        required NostrSigner fromSigner,
        required String fromPubkey,
        required String targetCompressedPubkey,
        required int amount,
        required int createdAt,
        String content = 'zap',
      }) async {
        final out = blindMessage(
          secret: createP2pkSecret(targetCompressedPubkey),
          amount: amount,
          keysetId: mint.keysetId,
        );
        final proof = unblindSignature(
          signature: mint._signOutput(out.message),
          output: out,
          mintPublicKeyHex: mint._pubKeys[amount]!,
        );
        return (await fromSigner.signEvent(
          Event(
            fromPubkey,
            WalletKind.nutzap,
            buildNutzapTags(
              lockedProofs: [proof],
              recipientMintRawUrl: mintUrl,
              recipientPubkey: accountPub,
              relayHint: 'wss://relay.divine.video',
            ),
            content,
            createdAt: createdAt,
          ),
        ))!;
      }

      final blockedSenderNutzap = await makeLockedNutzap(
        fromSigner: blockedSenderSigner,
        fromPubkey: recipientPub,
        targetCompressedPubkey: '02$walletXOnly',
        amount: 8,
        createdAt: 1765500200,
        content: 'from blocked sender',
      );
      final unownedNutzap = await makeLockedNutzap(
        fromSigner: otherSenderSigner,
        fromPubkey: otherSenderPub,
        targetCompressedPubkey: '02$recipientPub',
        amount: 4,
        createdAt: 1765500150,
        content: 'wrong lock key',
      );
      // Fill the rest of page 1 (50 events total) with malformed/invalid 9321
      // events to simulate a spam burst pushing an older valid Nutzap to
      // page 2.
      final fillerInvalidEvents = <Event>[
        for (var i = 0; i < 48; i++)
          Event(
            otherSenderPub,
            WalletKind.nutzap,
            <List<String>>[
              ['p', accountPub],
            ],
            'invalid-$i',
            createdAt: 1765500199 - i,
          ),
      ];
      final validOlderNutzap = await makeLockedNutzap(
        fromSigner: otherSenderSigner,
        fromPubkey: otherSenderPub,
        targetCompressedPubkey: '02$walletXOnly',
        amount: 16,
        createdAt: 1765500100,
        content: 'older valid zap',
      );

      // Simulate paged relay responses: page 1 returns 50 events
      // (blockedSenderNutzap + 48 invalid + unownedNutzap),
      // page 2 (until < 1765500150) returns validOlderNutzap.
      when(
        () => nostr.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      when(
        () => nostr.readEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer((call) async {
        final filters = call.positionalArguments.first as List<Filter>;
        final nutzapFilter = filters.where(
          (f) => f.kinds?.contains(WalletKind.nutzap) ?? false,
        );
        if (nutzapFilter.isEmpty) {
          return const QueryResult(events: [], endedBy: QueryEnd.complete);
        }
        final until = nutzapFilter.first.until;
        if (until == null) {
          return QueryResult(
            events: [
              blockedSenderNutzap,
              ...fillerInvalidEvents,
              unownedNutzap,
            ],
            endedBy: QueryEnd.complete,
          );
        }
        if (until < unownedNutzap.createdAt) {
          return QueryResult(
            events: [validOlderNutzap],
            endedBy: QueryEnd.complete,
          );
        }
        return const QueryResult(events: [], endedBy: QueryEnd.complete);
      });

      // 1. Default nutzapsEnabled: false must not auto-collect anything.
      await repo.refresh();
      expect(repo.currentSnapshot.totalSats, 0);
      expect(mint.swapCalls, 0);

      // 2. With nutzapsEnabled: true and recipientPub blocked:
      //    blockedSenderNutzap is skipped (not swapped, not marked
      //    unredeemable), unownedNutzap is marked unredeemable, and pagination
      //    advances to page 2 and claims validOlderNutzap (16 sats)!
      final blockedSenders = <String>{recipientPub};
      final nutzapRepo = CashuWalletRepository(
        accountPubkey: accountPub,
        signer: signer,
        nostrClient: nostr,
        localStore: store,
        config: const CashuWalletConfig(
          defaultMintUrl: mintUrl,
          nutzapsEnabled: true,
        ),
        isSenderBlocked: blockedSenders.contains,
        clock: () => now,
        mintClientFactory: (url) =>
            CashuMintClient(url, httpClient: mint.createHttpClient()),
      );
      addTearDown(nutzapRepo.dispose);

      await nutzapRepo.refresh();
      expect(nutzapRepo.currentSnapshot.totalSats, 16);
      final afterBlocked = (await store.read(accountPub))!;
      expect(afterBlocked.unredeemableNutzapIds, contains(unownedNutzap.id));
      expect(
        afterBlocked.unredeemableNutzapIds,
        isNot(contains(blockedSenderNutzap.id)),
      );

      // 3. Explicit manual claim works even for a blocked sender.
      final manuallyClaimed = await nutzapRepo.claimNutzapEvent(
        blockedSenderNutzap,
      );
      expect(manuallyClaimed, 8);
      expect(nutzapRepo.currentSnapshot.totalSats, 24);
    });
  });
}
