// ABOUTME: Tests for buildGiftWrapBatch — the off-main-isolate NIP-17 gift-wrap
// ABOUTME: build worker. Covers per-receiver ordering, round-trip decrypt, the
// ABOUTME: never-throws contract, and a real compute() isolate run.

import 'dart:convert';

import 'package:dm_repository/dm_repository.dart';
import 'package:dm_repository/src/compute.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';

import 'support/secret_key_scan.dart';

void main() {
  Relay dummyRelay(String url) => RelayBase(url, RelayStatus(url));

  late String senderPrivateKey;
  late String senderPubkey;
  late String recipientPrivateKey;
  late String recipientPubkey;

  setUp(() {
    senderPrivateKey = generatePrivateKey();
    senderPubkey = getPublicKey(senderPrivateKey);
    recipientPrivateKey = generatePrivateKey();
    recipientPubkey = getPublicKey(recipientPrivateKey);
  });

  Map<String, dynamic> rumorJson({String content = 'hi'}) => Event(
    senderPubkey,
    EventKind.privateDirectMessage,
    const <List<String>>[],
    content,
  ).toJson();

  Future<Event?> decryptFor(
    String recipientPriv,
    Map<String, dynamic> wrapJson,
  ) {
    final nostr = Nostr(LocalNostrSigner(recipientPriv), const [], dummyRelay);
    return GiftWrapUtil.getRumorEvent(nostr, Event.fromJson(wrapJson));
  }

  group('buildGiftWrapBatch', () {
    test(
      'returns one result per receiver, in order, and both round-trip',
      () async {
        final results = await buildGiftWrapBatch(
          BuildGiftWrapRequest(
            privateKeyHex: senderPrivateKey,
            rumorJson: rumorJson(content: 'batched'),
            receiverPublicKeys: [recipientPubkey, senderPubkey],
          ),
        );

        expect(results, hasLength(2));
        expect(results.every((r) => r.isSuccess), isTrue);

        // results[0] = recipient wrap, results[1] = self wrap; order preserved.
        final toRecipient = await decryptFor(
          recipientPrivateKey,
          results[0].giftWrap!,
        );
        expect(toRecipient, isNotNull);
        expect(toRecipient!.content, equals('batched'));
        expect(toRecipient.pubkey, equals(senderPubkey));

        final toSelf = await decryptFor(senderPrivateKey, results[1].giftWrap!);
        expect(toSelf, isNotNull);
        expect(toSelf!.content, equals('batched'));
      },
    );

    test(
      'never throws on a malformed receiver — emits a failure entry',
      () async {
        final results = await buildGiftWrapBatch(
          BuildGiftWrapRequest(
            privateKeyHex: senderPrivateKey,
            rumorJson: rumorJson(),
            receiverPublicKeys: ['not-a-valid-pubkey', recipientPubkey],
          ),
        );

        expect(results, hasLength(2));
        expect(results[0].isSuccess, isFalse);
        expect(results[0].error, isNotNull);
        // A valid receiver still succeeds despite the bad one.
        expect(results[1].isSuccess, isTrue);
      },
    );

    test('empty receiver list yields an empty result list', () async {
      final results = await buildGiftWrapBatch(
        BuildGiftWrapRequest(
          privateKeyHex: senderPrivateKey,
          rumorJson: rumorJson(),
          receiverPublicKeys: const [],
        ),
      );
      expect(results, isEmpty);
    });

    test('runs inside a real compute() isolate and round-trips', () async {
      final results = await compute(
        buildGiftWrapBatch,
        BuildGiftWrapRequest(
          privateKeyHex: senderPrivateKey,
          rumorJson: rumorJson(content: 'from isolate'),
          receiverPublicKeys: [recipientPubkey],
        ),
      );
      expect(results, hasLength(1));
      expect(results.single.isSuccess, isTrue);
      final decrypted = await decryptFor(
        recipientPrivateKey,
        results.single.giftWrap!,
      );
      expect(decrypted, isNotNull);
      expect(decrypted!.content, equals('from isolate'));
    });

    group('notify proof', () {
      const url = 'https://relay.divine.video/api/dm/notify';
      final ticket = 'b' * 64;

      DmNotifySpec spec() => DmNotifySpec(
        url: url,
        recipientPubkey: recipientPubkey,
        ticket: ticket,
      );

      test('is signed by the recipient wrap ephemeral key, for that wrap '
          'only', () async {
        final results = await buildGiftWrapBatch(
          BuildGiftWrapRequest(
            privateKeyHex: senderPrivateKey,
            rumorJson: rumorJson(),
            receiverPublicKeys: [recipientPubkey, senderPubkey],
            recipientNotify: spec(),
          ),
        );

        final wrap = Event.fromJson(results[0].giftWrap!);
        final proof = Event.fromJson(results[0].notifyProof!);
        expect(proof.pubkey, equals(wrap.pubkey));
        expect(proof.isValid && proof.isSigned, isTrue);
        expect(
          dmNotifyPayloadOf(proof),
          equals(
            dmNotifyPayloadHash(
              dmNotifyBody(wrapId: wrap.id, ticket: ticket),
            ),
          ),
        );
        expect(
          results[0].notifyBody,
          equals(dmNotifyBody(wrapId: wrap.id, ticket: ticket)),
        );
        expect(results[1].notifyProof, isNull);
        expect(results[1].notifyBody, isNull);
      });

      test('is not signed without a notify request', () async {
        final results = await buildGiftWrapBatch(
          BuildGiftWrapRequest(
            privateKeyHex: senderPrivateKey,
            rumorJson: rumorJson(),
            receiverPublicKeys: [recipientPubkey],
          ),
        );

        expect(results.single.isSuccess, isTrue);
        expect(results.single.notifyProof, isNull);
        expect(results.single.notifyBody, isNull);
      });

      test(
        'crosses a real compute() isolate with no secret beside it',
        () async {
          final results = await compute(
            buildGiftWrapBatch,
            BuildGiftWrapRequest(
              privateKeyHex: senderPrivateKey,
              rumorJson: rumorJson(),
              receiverPublicKeys: [recipientPubkey],
              recipientNotify: spec(),
            ),
          );

          final result = results.single;
          final proof = result.notifyProof!;
          expect(
            proof.keys,
            unorderedEquals(
              ['id', 'pubkey', 'created_at', 'kind', 'tags', 'content', 'sig'],
            ),
          );
          expect(jsonEncode(proof), isNot(contains(senderPrivateKey)));
          final wrap = Event.fromJson(result.giftWrap!);
          final returned = jsonEncode([
            result.giftWrap,
            result.notifyProof,
            result.notifyBody,
            result.error,
          ]);
          expect(
            holdsSecretKeyOf(returned, wrap.pubkey),
            isFalse,
            reason: "the wrap's ephemeral key signed the proof",
          );
          expect(
            holdsSecretKeyOf(senderPrivateKey, getPublicKey(senderPrivateKey)),
            isTrue,
            reason: 'the scan finds a key it is shown',
          );
        },
      );
    });
  });
}
