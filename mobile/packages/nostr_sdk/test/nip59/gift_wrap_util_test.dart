// ABOUTME: Tests for GiftWrapUtil.getRumorEvent's injectable off-isolate
// ABOUTME: verifier (verifyPart) and the shared verifyGiftWrapPart helper.
// ABOUTME: Covers: the inline (null-verifier) path is unchanged, the injected
// ABOUTME: verifier gates both the outer wrap and the seal, and the inner
// ABOUTME: rumor is intentionally not signature-checked. See #5424.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';

/// A signer that encrypts normally but refuses to sign, returning `null` from
/// [signEvent] exactly as a remote signer does when the user dismisses the
/// Amber approval prompt, a NIP-46 bunker RPC times out, or NIP-07 rejects.
class _RefusesToSignSigner implements NostrSigner {
  _RefusesToSignSigner(this._delegate);

  final LocalNostrSigner _delegate;

  @override
  Future<Event?> signEvent(Event event) async => null;

  @override
  Future<String?> getPublicKey() => _delegate.getPublicKey();

  @override
  Future<Map<dynamic, dynamic>?> getRelays() => _delegate.getRelays();

  @override
  Future<String?> encrypt(String pubkey, String plaintext) =>
      _delegate.encrypt(pubkey, plaintext);

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) =>
      _delegate.decrypt(pubkey, ciphertext);

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) =>
      _delegate.nip44Encrypt(pubkey, plaintext);

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) =>
      _delegate.nip44Decrypt(pubkey, ciphertext);

  @override
  void close() => _delegate.close();
}

/// A signer whose NIP-44 encrypt yields nothing, as a remote signer does when
/// the user declines the request. Signing itself still works.
class _CannotEncryptSigner implements NostrSigner {
  _CannotEncryptSigner(this._delegate);

  final LocalNostrSigner _delegate;

  @override
  Future<Event?> signEvent(Event event) => _delegate.signEvent(event);

  @override
  Future<String?> getPublicKey() => _delegate.getPublicKey();

  @override
  Future<Map<dynamic, dynamic>?> getRelays() => _delegate.getRelays();

  @override
  Future<String?> encrypt(String pubkey, String plaintext) =>
      _delegate.encrypt(pubkey, plaintext);

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) =>
      _delegate.decrypt(pubkey, ciphertext);

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) async => null;

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) =>
      _delegate.nip44Decrypt(pubkey, ciphertext);

  @override
  void close() => _delegate.close();
}

class _ScriptedDecryptSigner implements NostrSigner {
  _ScriptedDecryptSigner(this._delegate, this._plaintexts);

  final LocalNostrSigner _delegate;
  final List<String> _plaintexts;

  @override
  Future<Event?> signEvent(Event event) => _delegate.signEvent(event);

  @override
  Future<String?> getPublicKey() => _delegate.getPublicKey();

  @override
  Future<Map<dynamic, dynamic>?> getRelays() => _delegate.getRelays();

  @override
  Future<String?> encrypt(String pubkey, String plaintext) =>
      _delegate.encrypt(pubkey, plaintext);

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) =>
      _delegate.decrypt(pubkey, ciphertext);

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) =>
      _delegate.nip44Encrypt(pubkey, plaintext);

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) async =>
      _plaintexts.removeAt(0);

  @override
  void close() => _delegate.close();
}

class _CountingSigner implements NostrSigner {
  _CountingSigner(this._delegate);

  final LocalNostrSigner _delegate;
  int nip44EncryptCalls = 0;
  int nip44DecryptCalls = 0;
  int signEventCalls = 0;

  @override
  Future<Event?> signEvent(Event event) {
    signEventCalls++;
    return _delegate.signEvent(event);
  }

  @override
  Future<String?> getPublicKey() => _delegate.getPublicKey();

  @override
  Future<Map<dynamic, dynamic>?> getRelays() => _delegate.getRelays();

  @override
  Future<String?> encrypt(String pubkey, String plaintext) =>
      _delegate.encrypt(pubkey, plaintext);

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) =>
      _delegate.decrypt(pubkey, ciphertext);

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) {
    nip44EncryptCalls++;
    return _delegate.nip44Encrypt(pubkey, plaintext);
  }

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) {
    nip44DecryptCalls++;
    return _delegate.nip44Decrypt(pubkey, ciphertext);
  }

  @override
  void close() => _delegate.close();
}

void main() {
  Relay dummyRelay(String url) => RelayBase(url, RelayStatus(url));

  Event signedEvent(
    String privateKey,
    int kind, {
    String content = 'hi',
    List<List<String>> tags = const <List<String>>[],
  }) {
    return Event(getPublicKey(privateKey), kind, tags, content)
      ..sign(privateKey);
  }

  /// Builds a real NIP-17 gift wrap for [rumor] addressed to [recipientPubkey],
  /// sealed and signed by [senderPrivateKey]. When [keepRumorSig] is true the
  /// rumor's signature is left intact (a non-compliant, signed inner rumor).
  Future<Event> buildGiftWrap({
    required Event rumor,
    required String senderPrivateKey,
    required String recipientPubkey,
    bool keepRumorSig = false,
    void Function(Map<String, dynamic> rumorMap)? mutateRumorMap,
    int wrapKind = EventKind.giftWrap,
    int sealKind = EventKind.sealEventKind,
    void Function(Event seal)? mutateSeal,
    String? sealPlaintext,
    String? rawSealContent,
    String? wrapPlaintext,
  }) async {
    final senderPubkey = getPublicKey(senderPrivateKey);
    final rumorMap = rumor.toJson();
    if (!keepRumorSig) rumorMap.remove('sig');
    mutateRumorMap?.call(rumorMap);
    final sealKey = NIP44V2.shareSecret(senderPrivateKey, recipientPubkey);
    final sealContent =
        rawSealContent ??
        await NIP44V2.encrypt(sealPlaintext ?? jsonEncode(rumorMap), sealKey);
    final sealEvent = Event(
      senderPubkey,
      sealKind,
      const <List<String>>[],
      sealContent,
    )..sign(senderPrivateKey);
    mutateSeal?.call(sealEvent);

    final ephemeralPrivateKey = generatePrivateKey();
    final ephemeralPubkey = getPublicKey(ephemeralPrivateKey);
    final wrapKey = NIP44V2.shareSecret(ephemeralPrivateKey, recipientPubkey);
    final wrapContent = await NIP44V2.encrypt(
      wrapPlaintext ?? jsonEncode(sealEvent.toJson()),
      wrapKey,
    );
    return Event(ephemeralPubkey, wrapKind, <List<String>>[
      ['p', recipientPubkey],
    ], wrapContent)..sign(ephemeralPrivateKey);
  }

  group('verifyGiftWrapPart', () {
    test('returns true for a self-valid signed event', () {
      final event = signedEvent(generatePrivateKey(), EventKind.textNote);
      expect(verifyGiftWrapPart(event), isTrue);
    });

    test('returns false when the signature does not verify', () {
      final event = signedEvent(generatePrivateKey(), EventKind.textNote)
        ..sig = '0' * 128;
      expect(verifyGiftWrapPart(event), isFalse);
    });

    test('returns false when the id no longer matches the content', () {
      final event = signedEvent(generatePrivateKey(), EventKind.textNote)
        ..content = 'tampered after signing';
      expect(verifyGiftWrapPart(event), isFalse);
    });
  });

  group('verifyGiftWrapPartJson', () {
    test('true for a valid event toJson round-trip', () {
      final event = signedEvent(generatePrivateKey(), EventKind.textNote);
      expect(verifyGiftWrapPartJson(event.toJson()), isTrue);
    });

    test('false for malformed json rather than throwing', () {
      expect(verifyGiftWrapPartJson(<String, dynamic>{}), isFalse);
    });
  });

  group('getRumorEvent', () {
    late String recipientPrivateKey;
    late String senderPrivateKey;
    late String senderPubkey;
    late Nostr recipientNostr;

    setUp(() {
      recipientPrivateKey = generatePrivateKey();
      senderPrivateKey = generatePrivateKey();
      senderPubkey = getPublicKey(senderPrivateKey);
      recipientNostr = Nostr(
        LocalNostrSigner(recipientPrivateKey),
        const [],
        dummyRelay,
      );
    });

    Future<Event> validWrap() async {
      final rumor = Event(
        senderPubkey,
        EventKind.privateDirectMessage,
        const <List<String>>[],
        'secret message',
      );
      return buildGiftWrap(
        rumor: rumor,
        senderPrivateKey: senderPrivateKey,
        recipientPubkey: getPublicKey(recipientPrivateKey),
      );
    }

    test('inline path (no verifier) unwraps a valid wrap', () async {
      final rumor = await GiftWrapUtil.getRumorEvent(
        recipientNostr,
        await validWrap(),
      );
      expect(rumor, isNotNull);
      expect(rumor!.content, equals('secret message'));
      expect(rumor.pubkey, equals(senderPubkey));
    });

    test(
      'rejects oversized remote-signer plaintext before JSON parsing',
      () async {
        final delegate = LocalNostrSigner(recipientPrivateKey);
        final scriptedNostr = Nostr(
          _ScriptedDecryptSigner(delegate, [
            'x' * (maxNip17ReceivePlaintextBytes + 1),
          ]),
          const [],
          dummyRelay,
        );

        final rumor = await GiftWrapUtil.getRumorEvent(
          scriptedNostr,
          await validWrap(),
        );

        expect(rumor, isNull);
      },
    );

    test('rejects oversized remote-signer rumor before JSON parsing', () async {
      final seal = Event(
        senderPubkey,
        EventKind.sealEventKind,
        const <List<String>>[],
        'scripted ciphertext',
      )..sign(senderPrivateKey);
      final delegate = LocalNostrSigner(recipientPrivateKey);
      final scriptedNostr = Nostr(
        _ScriptedDecryptSigner(delegate, [
          jsonEncode(seal.toJson()),
          'x' * (maxNip17ReceivePlaintextBytes + 1),
        ]),
        const [],
        dummyRelay,
      );

      final rumor = await GiftWrapUtil.getRumorEvent(
        scriptedNostr,
        await validWrap(),
      );

      expect(rumor, isNull);
    });

    test(
      'injected verifier is invoked for the outer wrap then the seal',
      () async {
        final verifiedKinds = <int>[];
        Future<bool> verifier(Event event) async {
          verifiedKinds.add(event.kind);
          return verifyGiftWrapPart(event);
        }

        final rumor = await GiftWrapUtil.getRumorEvent(
          recipientNostr,
          await validWrap(),
          verifyPart: verifier,
        );

        expect(rumor, isNotNull);
        expect(rumor!.content, equals('secret message'));
        expect(
          verifiedKinds,
          orderedEquals(<int>[EventKind.giftWrap, EventKind.sealEventKind]),
        );
      },
    );

    test(
      'returns null when the injected verifier rejects the outer wrap',
      () async {
        final verifiedKinds = <int>[];
        Future<bool> rejectOuter(Event event) async {
          verifiedKinds.add(event.kind);
          return event.kind != EventKind.giftWrap;
        }

        final rumor = await GiftWrapUtil.getRumorEvent(
          recipientNostr,
          await validWrap(),
          verifyPart: rejectOuter,
        );

        expect(rumor, isNull);
        // Rejected at the outer wrap — the seal is never reached/verified.
        expect(verifiedKinds, equals(<int>[EventKind.giftWrap]));
      },
    );

    test('returns null when the injected verifier rejects the seal', () async {
      Future<bool> rejectSeal(Event event) async =>
          event.kind != EventKind.sealEventKind;

      final rumor = await GiftWrapUtil.getRumorEvent(
        recipientNostr,
        await validWrap(),
        verifyPart: rejectSeal,
      );

      expect(rumor, isNull);
    });

    test('a signed inner rumor still unwraps (3rd verify removed)', () async {
      final signedRumor = signedEvent(
        senderPrivateKey,
        EventKind.privateDirectMessage,
        content: 'still delivered',
      );
      final wrap = await buildGiftWrap(
        rumor: signedRumor,
        senderPrivateKey: senderPrivateKey,
        recipientPubkey: getPublicKey(recipientPrivateKey),
        keepRumorSig: true,
      );

      final rumor = await GiftWrapUtil.getRumorEvent(recipientNostr, wrap);

      expect(rumor, isNotNull);
      expect(rumor!.content, equals('still delivered'));
      expect(rumor.pubkey, equals(senderPubkey));
    });

    group('inner rumor id is derived, never trusted', () {
      // NIP-59 leaves the rumor unsigned, so nothing binds its claimed `id`
      // to its body — yet that id becomes the direct_messages primary key
      // and the reaction upsert key. A sender who claims an id already in
      // use could otherwise silently overwrite another user's row.
      test(
        'a claimed non-canonical id is replaced by the canonical one',
        () async {
          final tampered = Event(
            senderPubkey,
            EventKind.privateDirectMessage,
            const <List<String>>[],
            'secret message',
          );
          final canonicalId = tampered.id;
          // Claim an id that does not match the body at all.
          tampered.id = 'f' * 64;

          final wrap = await buildGiftWrap(
            rumor: tampered,
            senderPrivateKey: senderPrivateKey,
            recipientPubkey: getPublicKey(recipientPrivateKey),
          );

          final rumor = await GiftWrapUtil.getRumorEvent(recipientNostr, wrap);

          expect(rumor, isNotNull);
          expect(rumor!.id, isNot(equals('f' * 64)));
          expect(rumor.id, equals(canonicalId));
          expect(rumor.isValid, isTrue);
          // Body is untouched — only the id is re-derived.
          expect(rumor.content, equals('secret message'));
          expect(rumor.pubkey, equals(senderPubkey));
        },
      );

      test('an honest sender sees no divergence in the id', () async {
        final honest = Event(
          senderPubkey,
          EventKind.privateDirectMessage,
          const <List<String>>[
            ['p', 'abc'],
          ],
          'round trip',
        );
        final wrap = await buildGiftWrap(
          rumor: honest,
          senderPrivateKey: senderPrivateKey,
          recipientPubkey: getPublicKey(recipientPrivateKey),
        );

        final rumor = await GiftWrapUtil.getRumorEvent(recipientNostr, wrap);

        // Our own send path builds rumors through the same constructor, so
        // the self-wrap round trip and outgoing-queue key stay consistent.
        expect(rumor!.id, equals(honest.id));
      });

      test('a spoofed author is re-attributed AND its id re-derived from the '
          'seal pubkey', () async {
        final impostorPubkey = getPublicKey(generatePrivateKey());
        final spoofed = Event(
          impostorPubkey,
          EventKind.privateDirectMessage,
          const <List<String>>[],
          'i am someone else',
        );
        final spoofedId = spoofed.id;

        final wrap = await buildGiftWrap(
          rumor: spoofed,
          // Sealed and signed by the real sender, claiming another author.
          senderPrivateKey: senderPrivateKey,
          recipientPubkey: getPublicKey(recipientPrivateKey),
        );

        final rumor = await GiftWrapUtil.getRumorEvent(recipientNostr, wrap);

        expect(rumor, isNotNull);
        expect(rumor!.pubkey, equals(senderPubkey));
        expect(rumor.id, isNot(equals(spoofedId)));
        expect(rumor.isValid, isTrue);
      });

      test('an omitted claimed id and pubkey still unwraps', () async {
        final honest = Event(
          senderPubkey,
          EventKind.privateDirectMessage,
          const <List<String>>[
            ['p', 'abc'],
          ],
          'minimal rumor',
        );
        final expectedId = honest.id;
        final wrap = await buildGiftWrap(
          rumor: honest,
          senderPrivateKey: senderPrivateKey,
          recipientPubkey: getPublicKey(recipientPrivateKey),
          mutateRumorMap: (rumorMap) {
            rumorMap.remove('id');
            rumorMap.remove('pubkey');
          },
        );

        final rumor = await GiftWrapUtil.getRumorEvent(recipientNostr, wrap);

        expect(rumor, isNotNull);
        expect(rumor!.id, equals(expectedId));
        expect(rumor.pubkey, equals(senderPubkey));
        expect(rumor.content, equals('minimal rumor'));
      });
    });
  });

  group('openGiftWrap', () {
    late String recipientPrivateKey;
    late String senderPrivateKey;
    late String senderPubkey;
    late Nostr recipientNostr;

    setUp(() {
      recipientPrivateKey = generatePrivateKey();
      senderPrivateKey = generatePrivateKey();
      senderPubkey = getPublicKey(senderPrivateKey);
      recipientNostr = Nostr(
        LocalNostrSigner(recipientPrivateKey),
        const [],
        dummyRelay,
      );
    });

    Event rumor({String? pubkey}) => Event(
      pubkey ?? senderPubkey,
      EventKind.privateDirectMessage,
      <List<String>>[
        ['p', getPublicKey(recipientPrivateKey)],
      ],
      'secret message',
    );

    Future<Event> wrap({
      Event? rumorEvent,
      int wrapKind = EventKind.giftWrap,
      int sealKind = EventKind.sealEventKind,
      void Function(Map<String, dynamic> rumorMap)? mutateRumorMap,
      void Function(Event seal)? mutateSeal,
      String? recipientPubkey,
      String? sealPlaintext,
      String? rawSealContent,
      String? wrapPlaintext,
    }) => buildGiftWrap(
      rumor: rumorEvent ?? rumor(),
      senderPrivateKey: senderPrivateKey,
      recipientPubkey: recipientPubkey ?? getPublicKey(recipientPrivateKey),
      wrapKind: wrapKind,
      sealKind: sealKind,
      mutateRumorMap: mutateRumorMap,
      mutateSeal: mutateSeal,
      sealPlaintext: sealPlaintext,
      rawSealContent: rawSealContent,
      wrapPlaintext: wrapPlaintext,
    );

    Future<void> expectValidWrapOpens() async {
      expect(
        await GiftWrapUtil.openGiftWrap(recipientNostr, await wrap()),
        isNotNull,
      );
    }

    test('returns the seal and rumor json of a valid wrap', () async {
      final opened = await GiftWrapUtil.openGiftWrap(
        recipientNostr,
        await wrap(),
      );

      expect(opened, isNotNull);
      expect(opened!.seal.kind, equals(EventKind.sealEventKind));
      expect(opened.seal.pubkey, equals(senderPubkey));
      expect(opened.rumorJson['pubkey'], equals(senderPubkey));
      expect(opened.rumorJson['kind'], equals(EventKind.privateDirectMessage));
      expect(opened.rumorJson['content'], equals('secret message'));
    });

    test('opens an ephemeral kind 21059 wrap', () async {
      final ephemeral = await wrap(wrapKind: EventKind.ephemeralGiftWrap);
      expect(ephemeral.kind, equals(21059));

      final opened = await GiftWrapUtil.openGiftWrap(recipientNostr, ephemeral);

      expect(opened, isNotNull);
      expect(opened!.seal.pubkey, equals(senderPubkey));
      expect(opened.rumorJson['content'], equals('secret message'));
    });

    test('returns null when the outer wrap signature is tampered', () async {
      final valid = await wrap();
      expect(await GiftWrapUtil.openGiftWrap(recipientNostr, valid), isNotNull);

      final tampered = Event.fromJson(valid.toJson())..sig = '0' * 128;

      expect(await GiftWrapUtil.openGiftWrap(recipientNostr, tampered), isNull);
    });

    test('returns null when the seal is not kind 13', () async {
      final opened = await GiftWrapUtil.openGiftWrap(
        recipientNostr,
        await wrap(sealKind: EventKind.privateDirectMessage),
      );

      expect(opened, isNull);
    });

    test('returns null when the seal signature is tampered', () async {
      final opened = await GiftWrapUtil.openGiftWrap(
        recipientNostr,
        await wrap(mutateSeal: (seal) => seal.sig = '0' * 128),
      );

      expect(opened, isNull);
    });

    test(
      'uses the injected verifier for the outer wrap and the seal',
      () async {
        final verifiedKinds = <int>[];
        Future<bool> verifier(Event event) async {
          verifiedKinds.add(event.kind);
          return verifyGiftWrapPart(event);
        }

        final opened = await GiftWrapUtil.openGiftWrap(
          recipientNostr,
          await wrap(wrapKind: EventKind.ephemeralGiftWrap),
          verifyPart: verifier,
        );

        expect(opened, isNotNull);
        expect(
          verifiedKinds,
          equals([EventKind.ephemeralGiftWrap, EventKind.sealEventKind]),
        );
      },
    );

    test('returns null when the injected verifier rejects the seal', () async {
      final opened = await GiftWrapUtil.openGiftWrap(
        recipientNostr,
        await wrap(),
        verifyPart: (event) async => event.kind != EventKind.sealEventKind,
      );

      expect(opened, isNull);
    });

    group('untrusted or malformed wraps return null instead of throwing', () {
      test('outer content that cannot be decrypted', () async {
        await expectValidWrapOpens();
        final ephemeralKey = generatePrivateKey();
        final garbage = Event(
          getPublicKey(ephemeralKey),
          EventKind.ephemeralGiftWrap,
          <List<String>>[
            ['p', getPublicKey(recipientPrivateKey)],
          ],
          'not a nip44 payload',
        )..sign(ephemeralKey);
        expect(verifyGiftWrapPart(garbage), isTrue);

        expect(
          await GiftWrapUtil.openGiftWrap(recipientNostr, garbage),
          isNull,
        );
      });

      test('a wrap addressed to a different recipient', () async {
        await expectValidWrapOpens();
        final elsewhere = await wrap(
          recipientPubkey: getPublicKey(generatePrivateKey()),
        );

        expect(
          await GiftWrapUtil.openGiftWrap(recipientNostr, elsewhere),
          isNull,
        );
      });

      test('seal content that cannot be decrypted', () async {
        await expectValidWrapOpens();
        final garbageSeal = await wrap(rawSealContent: 'not a nip44 payload');

        expect(
          await GiftWrapUtil.openGiftWrap(recipientNostr, garbageSeal),
          isNull,
        );
      });

      test('outer plaintext that is not an event', () async {
        await expectValidWrapOpens();
        final notJson = await wrap(wrapPlaintext: 'not json');

        expect(
          await GiftWrapUtil.openGiftWrap(recipientNostr, notJson),
          isNull,
        );
      });

      test('rumor plaintext that is not json', () async {
        await expectValidWrapOpens();
        final notJson = await wrap(sealPlaintext: 'not json');

        expect(
          await GiftWrapUtil.openGiftWrap(recipientNostr, notJson),
          isNull,
        );
      });

      test('a rumor pubkey that is not a string', () async {
        await expectValidWrapOpens();
        final numeric = await wrap(
          mutateRumorMap: (map) => map['pubkey'] = 123,
        );

        expect(
          await GiftWrapUtil.openGiftWrap(recipientNostr, numeric),
          isNull,
        );
      });

      test('plaintext over the receive limit', () async {
        final valid = await wrap();
        expect(
          await GiftWrapUtil.openGiftWrap(recipientNostr, valid),
          isNotNull,
        );

        expect(
          await GiftWrapUtil.openGiftWrap(
            recipientNostr,
            valid,
            maxPlaintextSize: 10,
          ),
          isNull,
        );
      });

      // The seal carries the encrypted rumor, so it is the larger layer: a
      // limit the rumor fits leaves the seal's own check to reject it.
      test('a seal over the receive limit when its rumor fits', () async {
        final unsealed = rumor();
        final valid = await wrap(rumorEvent: unsealed);
        expect(
          await GiftWrapUtil.openGiftWrap(recipientNostr, valid),
          isNotNull,
        );
        final rumorBytes = utf8
            .encode(jsonEncode(unsealed.toJson()..remove('sig')))
            .length;

        expect(
          await GiftWrapUtil.openGiftWrap(
            recipientNostr,
            valid,
            maxPlaintextSize: rumorBytes,
          ),
          isNull,
        );
      });
    });

    group('rumor author differs from the seal signer', () {
      final impostorPubkey = getPublicKey(generatePrivateKey());

      test('openGiftWrap rejects it, getRumorEvent substitutes the seal '
          'pubkey', () async {
        final mismatched = await wrap(
          rumorEvent: rumor(pubkey: impostorPubkey),
        );

        final opened = await GiftWrapUtil.openGiftWrap(
          recipientNostr,
          mismatched,
        );
        final lenient = await GiftWrapUtil.getRumorEvent(
          recipientNostr,
          mismatched,
        );

        expect(opened, isNull);
        expect(lenient, isNotNull);
        expect(lenient!.pubkey, equals(senderPubkey));
      });

      test('openGiftWrap rejects a rumor with no pubkey', () async {
        final opened = await GiftWrapUtil.openGiftWrap(
          recipientNostr,
          await wrap(mutateRumorMap: (map) => map.remove('pubkey')),
        );

        expect(opened, isNull);
      });
    });
  });

  group('getGiftWrapEvent refuses to ship an unsigned seal', () {
    late String senderPrivateKey;
    late String recipientPubkey;

    setUp(() {
      senderPrivateKey = generatePrivateKey();
      recipientPubkey = getPublicKey(generatePrivateKey());
    });

    Event rumorFor(String senderPubkey) =>
        Event(senderPubkey, EventKind.privateDirectMessage, <List<String>>[
          ['p', recipientPubkey],
        ], 'never delivered');

    test('returns null when the signer declines to sign the seal', () async {
      final signer = _RefusesToSignSigner(LocalNostrSigner(senderPrivateKey));
      final nostr = Nostr(signer, const [], dummyRelay);
      await nostr.refreshPublicKey();

      final wrap = await GiftWrapUtil.getGiftWrapEvent(
        nostr,
        rumorFor(getPublicKey(senderPrivateKey)),
        recipientPubkey,
      );

      // A wrap here would be signed by a valid ephemeral key, so relays would
      // accept it and the send would report delivered — while every recipient
      // dropped it at the seal signature check.
      expect(wrap, isNull);
    });

    test('still builds a signed wrap when the signer cooperates', () async {
      final nostr = Nostr(
        LocalNostrSigner(senderPrivateKey),
        const [],
        dummyRelay,
      );
      await nostr.refreshPublicKey();

      final wrap = await GiftWrapUtil.getGiftWrapEvent(
        nostr,
        rumorFor(getPublicKey(senderPrivateKey)),
        recipientPubkey,
      );

      expect(wrap, isNotNull);
      expect(verifyGiftWrapPart(wrap!), isTrue);
    });

    test(
      'buildGiftWrapFromHex fails loudly on a key Event.sign would no-op on',
      () async {
        // Event.sign silently no-ops when keyIsValid is false, which would
        // otherwise produce the same unsigned seal as a declining signer. On
        // this path getPublicKey rejects those keys first, so the build throws
        // instead of returning a wrap — no unsigned DM can escape either way.
        expect(
          () => buildGiftWrapFromHex(
            senderPrivateKeyHex: 'not-a-valid-private-key',
            rumorJson: rumorFor(getPublicKey(generatePrivateKey())).toJson(),
            receiverPublicKey: recipientPubkey,
          ),
          throwsArgumentError,
        );
      },
    );

    test('buildGiftWrapFromHex still builds for a valid key', () async {
      final wrap = await buildGiftWrapFromHex(
        senderPrivateKeyHex: senderPrivateKey,
        rumorJson: rumorFor(getPublicKey(senderPrivateKey)).toJson(),
        receiverPublicKey: recipientPubkey,
      );

      expect(wrap, isNotNull);
      expect(verifyGiftWrapPart(wrap!), isTrue);
    });
  });

  group('getEphemeralGiftWrapEvent', () {
    const nowSeconds = 1800000000;
    late String senderPrivateKey;
    late String recipientPrivateKey;
    late String recipientPubkey;
    late Event rumor;

    setUp(() {
      senderPrivateKey = generatePrivateKey();
      recipientPrivateKey = generatePrivateKey();
      recipientPubkey = getPublicKey(recipientPrivateKey);
      rumor = Event(getPublicKey(senderPrivateKey), 23311, <List<String>>[
        ['p', recipientPubkey],
      ], '');
    });

    Future<Nostr> senderNostr(NostrSigner signer) async {
      final nostr = Nostr(signer, const [], dummyRelay);
      await nostr.refreshPublicKey();
      return nostr;
    }

    test(
      'builds a kind-21059 wrap dated now around a backdated kind-13 seal',
      () async {
        final nostr = await senderNostr(LocalNostrSigner(senderPrivateKey));

        final wrap = await GiftWrapUtil.getEphemeralGiftWrapEvent(
          nostr,
          rumor,
          recipientPubkey,
          nowSeconds: nowSeconds,
        );

        expect(wrap, isNotNull);
        expect(wrap!.kind, equals(21059));
        expect(wrap.kind, equals(EventKind.ephemeralGiftWrap));
        expect(wrap.createdAt, equals(nowSeconds));
        expect(
          wrap.tags,
          equals([
            ['p', recipientPubkey],
          ]),
        );
        expect(wrap.pubkey, isNot(equals(getPublicKey(senderPrivateKey))));
        expect(verifyGiftWrapPart(wrap), isTrue);

        final recipientNostr = Nostr(
          LocalNostrSigner(recipientPrivateKey),
          const [],
          dummyRelay,
        );
        final opened = await GiftWrapUtil.openGiftWrap(recipientNostr, wrap);

        expect(opened, isNotNull);
        expect(opened!.seal.kind, equals(EventKind.sealEventKind));
        expect(opened.seal.pubkey, equals(getPublicKey(senderPrivateKey)));
        final wallClockNow = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        expect(opened.seal.createdAt, lessThanOrEqualTo(wallClockNow));
        expect(
          opened.seal.createdAt,
          greaterThanOrEqualTo(wallClockNow - 172800 - 5),
        );
        expect(opened.rumorJson['kind'], equals(23311));
        expect(opened.rumorJson['content'], equals(''));
        expect(
          opened.rumorJson['tags'],
          equals([
            ['p', recipientPubkey],
          ]),
        );
      },
    );

    test('asks the signer once to encrypt and once to sign', () async {
      final signer = _CountingSigner(LocalNostrSigner(senderPrivateKey));
      final nostr = await senderNostr(signer);

      final wrap = await GiftWrapUtil.getEphemeralGiftWrapEvent(
        nostr,
        rumor,
        recipientPubkey,
        nowSeconds: nowSeconds,
      );

      expect(wrap, isNotNull);
      expect(signer.nip44EncryptCalls, equals(1));
      expect(signer.signEventCalls, equals(1));
      expect(signer.nip44DecryptCalls, equals(0));
    });

    test('returns null when the signer does not sign the seal', () async {
      final nostr = await senderNostr(
        _RefusesToSignSigner(LocalNostrSigner(senderPrivateKey)),
      );

      final wrap = await GiftWrapUtil.getEphemeralGiftWrapEvent(
        nostr,
        rumor,
        recipientPubkey,
        nowSeconds: nowSeconds,
      );

      expect(wrap, isNull);
    });

    test('returns null when canContinue turns false', () async {
      final signer = _CountingSigner(LocalNostrSigner(senderPrivateKey));
      final nostr = await senderNostr(signer);

      final wrap = await GiftWrapUtil.getEphemeralGiftWrapEvent(
        nostr,
        rumor,
        recipientPubkey,
        nowSeconds: nowSeconds,
        canContinue: () => signer.nip44EncryptCalls == 0,
      );

      expect(signer.nip44EncryptCalls, equals(1));
      expect(signer.signEventCalls, equals(0));
      expect(wrap, isNull);
    });

    test(
      'returns null when canContinue turns false after the wrap is encrypted',
      () async {
        final signer = _CountingSigner(LocalNostrSigner(senderPrivateKey));
        final nostr = await senderNostr(signer);
        var checks = 0;

        final wrap = await GiftWrapUtil.getEphemeralGiftWrapEvent(
          nostr,
          rumor,
          recipientPubkey,
          nowSeconds: nowSeconds,
          // The seal step consults canContinue three times (before encrypting,
          // after encrypting, after signing); the fourth check is the one made
          // once the wrap itself has been encrypted.
          canContinue: () => ++checks <= 3,
        );

        expect(signer.signEventCalls, equals(1));
        expect(checks, equals(4));
        expect(wrap, isNull);
      },
    );

    test('returns null when the signer cannot encrypt', () async {
      final nostr = await senderNostr(
        _CannotEncryptSigner(LocalNostrSigner(senderPrivateKey)),
      );

      final wrap = await GiftWrapUtil.getEphemeralGiftWrapEvent(
        nostr,
        rumor,
        recipientPubkey,
        nowSeconds: nowSeconds,
      );

      expect(wrap, isNull);
    });
  });
}
