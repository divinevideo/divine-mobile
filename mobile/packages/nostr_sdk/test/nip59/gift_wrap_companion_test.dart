// ABOUTME: Tests for the gift-wrap builders that sign a companion event with
// ABOUTME: the wrap's own ephemeral key, which never leaves the builder.

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';

void main() {
  Relay dummyRelay(String url) => RelayBase(url, RelayStatus(url));

  late String senderPrivateKey;
  late String senderPubkey;
  late String recipientPubkey;

  setUp(() {
    senderPrivateKey = generatePrivateKey();
    senderPubkey = getPublicKey(senderPrivateKey);
    recipientPubkey = getPublicKey(generatePrivateKey());
  });

  Event rumor() => Event(senderPubkey, EventKind.privateDirectMessage, [
    ['p', recipientPubkey],
  ], 'hello');

  Event companionFor(Event wrap) => Event(wrap.pubkey, 27235, [
    ['wrap', wrap.id],
  ], '');

  group('buildGiftWrapWithCompanionFromHex', () {
    test('signs the companion with the wrap ephemeral key', () async {
      final built = await buildGiftWrapWithCompanionFromHex(
        senderPrivateKeyHex: senderPrivateKey,
        rumorJson: rumor().toJson(),
        receiverPublicKey: recipientPubkey,
        companion: companionFor,
      );

      final companion = built!.companion!;
      expect(companion.pubkey, equals(built.wrap.pubkey));
      expect(companion.tags.single, equals(['wrap', built.wrap.id]));
      expect(verifyGiftWrapPart(companion), isTrue);
      expect(verifyGiftWrapPart(built.wrap), isTrue);
    });

    test('returns no companion when none is asked for', () async {
      final built = await buildGiftWrapWithCompanionFromHex(
        senderPrivateKeyHex: senderPrivateKey,
        rumorJson: rumor().toJson(),
        receiverPublicKey: recipientPubkey,
      );

      expect(built!.companion, isNull);
      expect(verifyGiftWrapPart(built.wrap), isTrue);
    });

    test('drops a companion that names another signer', () async {
      final built = await buildGiftWrapWithCompanionFromHex(
        senderPrivateKeyHex: senderPrivateKey,
        rumorJson: rumor().toJson(),
        receiverPublicKey: recipientPubkey,
        companion: (_) => Event(senderPubkey, 27235, const [], ''),
      );

      expect(built!.companion, isNull);
      expect(verifyGiftWrapPart(built.wrap), isTrue);
    });

    test('keeps the wrap when the companion builder throws', () async {
      final built = await buildGiftWrapWithCompanionFromHex(
        senderPrivateKeyHex: senderPrivateKey,
        rumorJson: rumor().toJson(),
        receiverPublicKey: recipientPubkey,
        companion: (_) => throw StateError('no companion'),
      );

      expect(built!.companion, isNull);
      expect(verifyGiftWrapPart(built.wrap), isTrue);
    });
  });

  group('GiftWrapUtil.getGiftWrapEventWithCompanion', () {
    test('a session ending inside the companion builder keeps its proof '
        'unsigned', () async {
      final nostr = Nostr(
        LocalNostrSigner(senderPrivateKey),
        const [],
        dummyRelay,
      );
      await nostr.refreshPublicKey();
      var current = true;
      Event? candidate;
      final built = await GiftWrapUtil.getGiftWrapEventWithCompanion(
        nostr,
        rumor(),
        recipientPubkey,
        canContinue: () => current,
        companion: (wrap) {
          current = false;
          return candidate = companionFor(wrap);
        },
      );
      expect(candidate, isNotNull);
      expect(candidate!.sig, isEmpty);
      expect(built!.companion, isNull);
    });

    test('signs the companion with the wrap ephemeral key', () async {
      final nostr = Nostr(
        LocalNostrSigner(senderPrivateKey),
        const [],
        dummyRelay,
      );
      await nostr.refreshPublicKey();

      final built = await GiftWrapUtil.getGiftWrapEventWithCompanion(
        nostr,
        rumor(),
        recipientPubkey,
        companion: companionFor,
      );

      final companion = built!.companion!;
      expect(companion.pubkey, equals(built.wrap.pubkey));
      expect(companion.pubkey, isNot(equals(senderPubkey)));
      expect(companion.tags.single, equals(['wrap', built.wrap.id]));
      expect(verifyGiftWrapPart(companion), isTrue);
    });
  });
}
