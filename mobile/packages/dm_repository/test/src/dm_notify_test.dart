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
      // NIP-59 backdates a gift wrap by up to two days.
      final twoDaysAgo = DateTime.now().subtract(const Duration(days: 2));
      wrap = Event(
        getPublicKey(ephemeralKey),
        EventKind.giftWrap,
        [
          ['p', 'd' * 64],
        ],
        'ciphertext',
        createdAt: twoDaysAgo.millisecondsSinceEpoch ~/ 1000,
      )..sign(ephemeralKey);
    });

    test('binds the method, URL and SHA-256 of the exact body', () {
      final spec = DmNotifySpec(
        url: url,
        recipientPubkey: 'd' * 64,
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
      expect(wrap.createdAt, lessThan(before));

      final proof = dmNotifyProofTemplate(
        giftWrap: wrap,
        spec: DmNotifySpec(url: url, recipientPubkey: 'd' * 64, ticket: ticket),
      );

      final after = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      expect(proof.createdAt, inInclusiveRange(before, after));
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
        ['p', 'd' * 64],
      ], 'ciphertext')..sign(ephemeralKey);
      proof = dmNotifyProofTemplate(
        giftWrap: wrap,
        spec: DmNotifySpec(url: url, recipientPubkey: 'd' * 64, ticket: ticket),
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

    group('stored proof validation', () {
      Event sign({
        String? forBody,
        int kind = EventKind.httpAuth,
        String method = 'POST',
        List<List<String>> extraTags = const [],
      }) => Event(wrap.pubkey, kind, [
        ['u', url],
        ['method', method],
        ['payload', dmNotifyPayloadHash(forBody ?? body)],
        ...extraTags,
      ], '')..sign(ephemeralKey);

      DmNotifyRequest? restore(Event event, {String? rowId, String? rawBody}) =>
          DmNotifyRequest.stored(
            wrapId: rowId ?? wrap.id,
            body: rawBody ?? body,
            proofJson: jsonEncode(event.toJson()),
          );

      test('rejects a forged signature or changed event id', () {
        expect(restore(sign()..sig = '0' * 128), isNull);
        expect(restore(sign()..createdAt = 123), isNull);
      });

      test('rejects a signature with bytes after its 64-byte signature', () {
        expect(restore(sign()..sig += '00'), isNull);
      });

      test('requires the notify kind, POST, and the hash of the raw body', () {
        expect(restore(sign(kind: EventKind.textNote)), isNull);
        expect(restore(sign(method: 'GET')), isNull);
        expect(restore(sign(forBody: '{}')), isNull);
      });

      test('rejects ambiguous signed authorization tags', () {
        for (final tag in [
          ['u', 'https://other.example/api/dm/notify'],
          ['method', 'GET'],
          ['payload', dmNotifyPayloadHash('{}')],
        ]) {
          expect(restore(sign(extraTags: [tag])), isNull);
        }
      });

      test('requires the canonical body and the stored wrap id', () {
        expect(restore(sign(), rowId: 'f' * 64), isNull);
        for (final invalid in [
          ' $body',
          '{"ticket":"$ticket","wrapId":"${wrap.id}"}',
          '{"wrapId":"${wrap.id}","ticket":"invalid"}',
          '{"wrapId":"${wrap.id}","extra":1,"ticket":"$ticket"}',
        ]) {
          expect(restore(sign(forBody: invalid), rawBody: invalid), isNull);
        }
      });

      test('preserves the original proof bytes after verifying the event', () {
        final rawProof = const JsonEncoder.withIndent(
          '  ',
        ).convert(proof.toJson());
        final request = DmNotifyRequest.stored(
          wrapId: wrap.id,
          body: body,
          proofJson: rawProof,
        );
        expect(request, isNotNull);
        expect(request!.body == body, isTrue);
        expect(
          request.authorization ==
              'Nostr ${base64Encode(utf8.encode(rawProof))}',
          isTrue,
        );
      });
    });

    test('does not belong to a wrap another key signed', () {
      final otherKey = generatePrivateKey();
      final otherWrap = Event(getPublicKey(otherKey), EventKind.giftWrap, [
        ['p', 'd' * 64],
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

  group('cross-language vector', () {
    // Pinned with keycast core/src/dm_notify.rs
    // `body_matches_the_pinned_mobile_vector_byte_for_byte`. The payload was
    // computed with `printf '%s' "$BODY" | shasum -a 256`, not by this code.
    const vectorWrapId =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
    const vectorTicket =
        'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';

    test('the body and payload match the bytes Keycast signs', () {
      final body = dmNotifyBody(wrapId: vectorWrapId, ticket: vectorTicket);

      expect(
        body,
        equals(
          '{"wrapId":"0123456789abcdef0123456789abcdef0123456789abcdef'
          '0123456789abcdef","ticket":"fedcba9876543210fedcba9876543210'
          'fedcba9876543210fedcba9876543210"}',
        ),
      );
      expect(utf8.encode(body), hasLength(153));
      expect(
        dmNotifyPayloadHash(body),
        equals(
          '8d420144c06ce29a9c785a23a33d42e298fa5d73c9ecec91f1afb8094c8afa25',
        ),
      );
    });
  });

  group('DmNotifyRequest.fromBackendProof', () {
    late String ephemeralKey;
    late Event wrap;
    late DmNotifySpec spec;
    late String body;

    setUp(() {
      ephemeralKey = generatePrivateKey();
      wrap = Event(getPublicKey(ephemeralKey), EventKind.giftWrap, [
        ['p', 'd' * 64],
      ], 'ciphertext')..sign(ephemeralKey);
      spec = DmNotifySpec(url: url, recipientPubkey: 'd' * 64, ticket: ticket);
      body = '{"wrapId":"${wrap.id}","ticket":"$ticket"}';
    });

    /// A proof built the way Keycast builds it, written out here rather than
    /// through [dmNotifyProofTemplate].
    Map<String, dynamic> backendProof({
      String? key,
      String? u,
      String? payload,
      String method = 'POST',
      int kind = EventKind.httpAuth,
      int? createdAt,
    }) {
      final signer = key ?? ephemeralKey;
      return (Event(
        getPublicKey(signer),
        kind,
        [
          ['u', u ?? url],
          ['method', method],
          ['payload', payload ?? sha256.convert(utf8.encode(body)).toString()],
        ],
        '',
        createdAt: createdAt,
      )..sign(signer)).toJson();
    }

    int nowSeconds() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

    test('takes a proof signed with the wrap key over the exact body', () {
      final proof = backendProof();

      final request = DmNotifyRequest.fromBackendProof(
        wrap: wrap,
        proof: proof,
        spec: spec,
      );

      expect(request, isNotNull);
      expect(request!.wrapId, equals(wrap.id));
      expect(request.body, equals(body));
      expect(request.proofJson, equals(jsonEncode(proof)));
      expect(request.belongsTo(wrap), isTrue);
    });

    test('is stored and sent exactly as a locally signed request', () {
      final proof = Event.fromJson(backendProof());

      final fromBackend = DmNotifyRequest.fromBackendProof(
        wrap: wrap,
        proof: proof.toJson(),
        spec: spec,
      )!;
      final local = DmNotifyRequest.signed(
        wrap: wrap,
        proof: proof,
        body: body,
      );

      expect(fromBackend.body, equals(local.body));
      expect(fromBackend.proofJson, equals(local.proofJson));
      expect(fromBackend.authorization, equals(local.authorization));
      expect(fromBackend.expiresAt, equals(local.expiresAt));
    });

    test('refuses no proof at all: an older backend', () {
      expect(
        DmNotifyRequest.fromBackendProof(wrap: wrap, proof: null, spec: spec),
        isNull,
      );
    });

    test('refuses a proof signed by any key but the wrap key', () {
      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(key: generatePrivateKey()),
          spec: spec,
        ),
        isNull,
      );
    });

    test('refuses a payload that is not the hash of the body', () {
      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(payload: dmNotifyPayloadHash('{}')),
          spec: spec,
        ),
        isNull,
      );
    });

    test('refuses a proof naming another URL', () {
      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(u: 'https://relay.divine.video/api/dm/other'),
          spec: spec,
        ),
        isNull,
      );
    });

    test('refuses another method or kind', () {
      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(method: 'GET'),
          spec: spec,
        ),
        isNull,
      );
      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(kind: EventKind.textNote),
          spec: spec,
        ),
        isNull,
      );
    });

    test('refuses a proof whose id or signature does not check out', () {
      // Re-dated by a second: still fresh, but no longer the event its id
      // and signature cover.
      final tampered = backendProof();
      tampered['created_at'] = (tampered['created_at'] as int) - 1;
      final unsigned = backendProof()..['sig'] = '0' * 128;

      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: tampered,
          spec: spec,
        ),
        isNull,
      );
      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: unsigned,
          spec: spec,
        ),
        isNull,
      );
    });

    test('refuses a proof dated further ahead than clock skew allows', () {
      // Its request would expire a lifetime after that date, outliving one
      // signed now.
      final ahead = nowSeconds() + dmNotifyProofMaxFutureSkew.inSeconds;

      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(createdAt: ahead + 60),
          spec: spec,
        ),
        isNull,
      );
    });

    test('refuses a proof too old for its request to be sent', () {
      final expired = nowSeconds() - dmNotifyRequestLifetime.inSeconds;

      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(createdAt: expired - 60),
          spec: spec,
        ),
        isNull,
      );
    });

    test('takes a proof from a backend whose clock is two minutes ahead, and '
        'one signed nearly a lifetime ago', () {
      final now = nowSeconds();

      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(
            createdAt: now + const Duration(minutes: 2).inSeconds,
          ),
          spec: spec,
        ),
        isNotNull,
      );
      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(
            createdAt: now - dmNotifyRequestLifetime.inSeconds + 60,
          ),
          spec: spec,
        ),
        isNotNull,
      );
    });

    test('refuses a proof that does not read as an event', () {
      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: const {'kind': 'nope'},
          spec: spec,
        ),
        isNull,
      );
    });

    test('refuses a spec whose ticket cannot form a body', () {
      expect(
        DmNotifyRequest.fromBackendProof(
          wrap: wrap,
          proof: backendProof(),
          spec: DmNotifySpec(
            url: url,
            recipientPubkey: 'd' * 64,
            ticket: 'not-hex',
          ),
        ),
        isNull,
      );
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
    test('a request expires inside the relay proof age', () {
      expect(dmNotifyRequestLifetime, lessThan(dmNotifyProofMaxAge));
    });
  });

  group(DmNotifySpec, () {
    test('toString never prints the ticket', () {
      final spec = DmNotifySpec(
        url: url,
        recipientPubkey: 'd' * 64,
        ticket: ticket,
      );

      expect(spec.toString(), isNot(contains(ticket)));
    });
  });
}
