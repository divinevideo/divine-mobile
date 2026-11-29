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

  group('dmNotifyAuthorization', () {
    test('is the base64 of the signed proof JSON after "Nostr "', () {
      final key = generatePrivateKey();
      final proof = Event(getPublicKey(key), EventKind.httpAuth, const [
        ['method', 'POST'],
      ], '')..sign(key);

      final header = dmNotifyAuthorization(proof);

      expect(header, startsWith('Nostr '));
      final decoded =
          jsonDecode(utf8.decode(base64Decode(header.substring(6))))
              as Map<String, dynamic>;
      expect(decoded['id'], equals(proof.id));
      expect(decoded['sig'], equals(proof.sig));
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
