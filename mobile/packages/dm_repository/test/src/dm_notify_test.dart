// ABOUTME: Tests for the DM notify request shape: the canonical body, the
// ABOUTME: NIP-98 proof bound to it, and the Authorization header.

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';

void main() {
  final wrapId = 'a' * 64;
  final ticket = 'b' * 64;
  const url = 'https://relay.divine.video/api/dm/notify';

  group('dmNotifyBody', () {
    test('writes wrapId then ticket with no whitespace', () {
      expect(
        dmNotifyBody(wrapId: wrapId, ticket: ticket),
        equals('{"wrapId":"$wrapId","ticket":"$ticket"}'),
      );
    });

    test('parses back to the same two fields', () {
      final decoded =
          jsonDecode(dmNotifyBody(wrapId: wrapId, ticket: ticket))
              as Map<String, dynamic>;

      expect(decoded, equals({'wrapId': wrapId, 'ticket': ticket}));
    });

    test('refuses a value that is not 64 lowercase hex characters', () {
      expect(
        () => dmNotifyBody(wrapId: 'A' * 64, ticket: ticket),
        throwsArgumentError,
      );
      expect(
        () => dmNotifyBody(wrapId: wrapId, ticket: '"injected'),
        throwsArgumentError,
      );
    });

    test('never quotes the ticket in its error', () {
      final bad = 'z' * 64;

      expect(
        () => dmNotifyBody(wrapId: wrapId, ticket: bad),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.toString(),
            'message',
            isNot(contains(bad)),
          ),
        ),
      );
    });
  });

  group('dmNotifyProofTemplate', () {
    late String ephemeralKey;
    late Event wrap;

    setUp(() {
      ephemeralKey = generatePrivateKey();
      wrap = Event(getPublicKey(ephemeralKey), EventKind.giftWrap, [
        ['p', 'c' * 64],
      ], 'ciphertext')..sign(ephemeralKey);
    });

    test('binds the method, URL and SHA-256 of the exact body', () {
      final spec = DmNotifySpec(
        url: url,
        recipientPubkey: 'c' * 64,
        ticket: ticket,
      );

      final proof = dmNotifyProofTemplate(
        giftWrap: wrap,
        spec: spec,
        createdAt: 1700000000,
      )..sign(ephemeralKey);

      final body = dmNotifyBody(wrapId: wrap.id, ticket: ticket);
      expect(proof.kind, equals(EventKind.httpAuth));
      expect(proof.pubkey, equals(wrap.pubkey));
      expect(proof.createdAt, equals(1700000000));
      expect(proof.content, isEmpty);
      expect(
        proof.tags,
        equals([
          ['u', url],
          ['method', 'POST'],
          ['payload', sha256.convert(utf8.encode(body)).toString()],
        ]),
      );
      expect(dmNotifyPayloadOf(proof), equals(dmNotifyPayloadHash(body)));
    });

    test('stamps the current time, not the backdated wrap time', () {
      final before = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      final proof = dmNotifyProofTemplate(
        giftWrap: wrap,
        spec: DmNotifySpec(url: url, recipientPubkey: 'c' * 64, ticket: ticket),
      );

      expect(proof.createdAt, greaterThanOrEqualTo(before));
    });
  });

  group(DmNotifyRequest, () {
    late String ephemeralKey;
    late Event wrap;
    late Event proof;
    late String body;

    setUp(() {
      ephemeralKey = generatePrivateKey();
      wrap = Event(getPublicKey(ephemeralKey), EventKind.giftWrap, [
        ['p', 'c' * 64],
      ], 'ciphertext')..sign(ephemeralKey);
      proof = dmNotifyProofTemplate(
        giftWrap: wrap,
        spec: DmNotifySpec(url: url, recipientPubkey: 'c' * 64, ticket: ticket),
        createdAt: 1700000000,
      )..sign(ephemeralKey);
      body = dmNotifyBody(wrapId: wrap.id, ticket: ticket);
    });

    test('authorizes with the base64 of the stored proof JSON', () {
      final request = DmNotifyRequest.signed(
        wrap: wrap,
        proof: proof,
        body: body,
      );

      expect(request.authorization, startsWith('Nostr '));
      expect(
        utf8.decode(base64Decode(request.authorization.substring(6))),
        equals(request.proofJson),
      );
      final decoded = jsonDecode(request.proofJson) as Map<String, dynamic>;
      expect(decoded['id'], equals(proof.id));
      expect(decoded['sig'], equals(proof.sig));
    });

    test('keeps the exact body and names its wrap', () {
      final request = DmNotifyRequest.signed(
        wrap: wrap,
        proof: proof,
        body: body,
      );

      expect(request.body, equals(body));
      expect(request.wrapId, equals(wrap.id));
      expect(request.belongsTo(wrap), isTrue);
    });

    test('expires inside the relay proof age, counted from the proof', () {
      final request = DmNotifyRequest.signed(
        wrap: wrap,
        proof: proof,
        body: body,
      );

      expect(
        request.expiresAt,
        equals(1700000000 + dmNotifyRequestLifetime.inSeconds),
      );
    });

    test('round-trips from what is stored', () {
      final signed = DmNotifyRequest.signed(
        wrap: wrap,
        proof: proof,
        body: body,
      );

      final stored = DmNotifyRequest.stored(
        wrapId: signed.wrapId,
        body: signed.body,
        proofJson: signed.proofJson,
      );

      expect(stored, isNotNull);
      expect(stored!.authorization, equals(signed.authorization));
      expect(stored.expiresAt, equals(signed.expiresAt));
      expect(stored.belongsTo(wrap), isTrue);
    });

    test('reads nothing from an unreadable stored proof', () {
      expect(
        DmNotifyRequest.stored(
          wrapId: wrap.id,
          body: body,
          proofJson: 'not json',
        ),
        isNull,
      );
    });

    test('does not belong to a wrap another key signed', () {
      final otherKey = generatePrivateKey();
      final otherWrap = Event(getPublicKey(otherKey), EventKind.giftWrap, [
        ['p', 'c' * 64],
      ], 'ciphertext')..sign(otherKey);

      expect(
        DmNotifyRequest.signed(
          wrap: wrap,
          proof: proof,
          body: body,
        ).belongsTo(otherWrap),
        isFalse,
      );
    });

    test('toString never prints the body or the proof', () {
      final request = DmNotifyRequest.signed(
        wrap: wrap,
        proof: proof,
        body: body,
      );

      expect(request.toString(), isNot(contains(ticket)));
      expect(request.toString(), isNot(contains(proof.sig)));
    });
  });

  group('dmNotifyAppliesToKind', () {
    test('applies to messages and files', () {
      expect(dmNotifyAppliesToKind(EventKind.privateDirectMessage), isTrue);
      expect(dmNotifyAppliesToKind(EventKind.fileMessage), isTrue);
    });

    test('never applies to reactions, deletions or ticket handoffs', () {
      expect(dmNotifyAppliesToKind(EventKind.reaction), isFalse);
      expect(dmNotifyAppliesToKind(EventKind.eventDeletion), isFalse);
      expect(dmNotifyAppliesToKind(EventKind.appSpecificData), isFalse);
    });
  });

  group('timing constants', () {
    test('the Divine ACK is watched for ten seconds, the recipient OK '
        'budget', () {
      expect(dmNotifyAckWindow, equals(const Duration(seconds: 10)));
      expect(dmNotifyAckWindow, equals(DmSendBudget.recipientOkConfirm));
    });

    test('a request expires a day inside the relay proof age', () {
      expect(dmNotifyProofMaxAge, equals(const Duration(days: 7)));
      expect(dmNotifyRequestLifetime, equals(const Duration(days: 6)));
      expect(dmNotifyRequestLifetime, lessThan(dmNotifyProofMaxAge));
    });
  });

  group(DmNotifySpec, () {
    test('toString never prints the ticket', () {
      final spec = DmNotifySpec(
        url: url,
        recipientPubkey: 'c' * 64,
        ticket: ticket,
      );

      expect(spec.toString(), isNot(contains(ticket)));
    });
  });
}
