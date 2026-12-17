// ABOUTME: Tests that NIP17MessageService builds the recipient wrap's notify
// ABOUTME: request at build time and watches the Divine relay's OK for it.

import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show NIP17SendFailure, NIP17SendResult;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip59/gift_wrap_batch_wrap.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/isolate_decrypt_signer.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

class _IsolateSigner extends LocalNostrSigner implements IsolateDecryptSigner {
  _IsolateSigner(this._key) : super(_key);

  final String _key;

  @override
  bool get canDecryptInIsolate => true;

  @override
  T withPrivateKeyHex<T>(T Function(String hex) operation) => operation(_key);
}

/// How a [_ServerBatchSigner] answers an alert target.
enum _ServerProof {
  /// An older backend: no proof.
  none,

  /// The proof Keycast signs with the wrap's own ephemeral key.
  valid,

  /// Signed with a key other than the wrap's.
  wrongSigner,

  /// Over a body other than the wrap's.
  wrongPayload,

  /// Naming a URL other than the one asked for.
  wrongUrl,

  /// Signed with the wrap's key, then re-dated, so its id and signature no
  /// longer cover it.
  tamperedId,

  /// Not an event at all.
  garbage,
}

/// A Keycast-style signer that builds both wraps on the server, where the
/// ephemeral keys stay, and signs an alert proof with a wrap's key when it
/// is asked for one.
class _ServerBatchSigner extends LocalNostrSigner
    implements GiftWrapBatchWrapper {
  _ServerBatchSigner(
    super._privateKey, {
    this.proof = _ServerProof.none,
    this.throwFailure = false,
    this.failSlot = false,
    this.slotError,
  });

  final _ServerProof proof;
  final bool throwFailure;
  final bool failSlot;

  /// The code the alert recipient's slot fails with, as Keycast answers one.
  final String? slotError;

  /// The alert targets each batch asked for, in order.
  final targets = <Map<String, GiftWrapNotifyTarget>>[];

  @override
  Future<List<GiftWrapSlot>?> nip17WrapBatch(
    Map<String, dynamic> rumor,
    List<String> recipientPubkeys, {
    Map<String, GiftWrapNotifyTarget> notify = const {},
  }) async {
    targets.add(notify);
    if (throwFailure) throw FormatException(notify.values.single.ticket);
    return [
      for (final recipient in recipientPubkeys) _slot(recipient, notify),
    ];
  }

  GiftWrapSlot _slot(
    String recipient,
    Map<String, GiftWrapNotifyTarget> notify,
  ) {
    final key = generatePrivateKey();
    final wrap = Event(getPublicKey(key), 1059, [
      ['p', recipient],
    ], 'ciphertext')..sign(key);
    final target = notify[recipient];
    if (target != null && failSlot) return GiftWrapSlot.failure(target.ticket);
    final error = slotError;
    if (target != null && error != null) return GiftWrapSlot.failure(error);
    if (target == null || proof == _ServerProof.none) {
      return GiftWrapSlot.success(wrap.toJson());
    }
    if (proof == _ServerProof.garbage) {
      return GiftWrapSlot.success(
        wrap.toJson(),
        notifyProof: const {'kind': 'nope'},
      );
    }
    // Written out as keycast's sign_notify_proof does, not through the
    // template under test.
    final body = proof == _ServerProof.wrongPayload
        ? '{}'
        : '{"wrapId":"${wrap.id}","ticket":"${target.ticket}"}';
    final signer = proof == _ServerProof.wrongSigner
        ? generatePrivateKey()
        : key;
    final u = proof == _ServerProof.wrongUrl
        ? '${target.url}/other'
        : target.url;
    final signed = Event(getPublicKey(signer), 27235, [
      ['u', u],
      ['method', 'POST'],
      ['payload', sha256.convert(utf8.encode(body)).toString()],
    ], '')..sign(signer);
    final json = signed.toJson();
    if (proof == _ServerProof.tamperedId) {
      json['created_at'] = signed.createdAt - 1;
    }
    return GiftWrapSlot.success(wrap.toJson(), notifyProof: json);
  }
}

const _url = 'https://relay.divine.video/api/dm/notify';
const _divineRelay = 'wss://relay.divine.video';
const _otherRelay = 'wss://relay.example.com';

typedef _Armed = ({DmNotifyRequest request, Future<bool> divineAck});

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
  });

  group('NIP17MessageService notify request', () {
    late _MockNostrClient client;
    late String senderKey;
    late String recipient;
    final ticket = 'b' * 64;
    late List<Event> published;
    late List<_Armed> armed;
    late List<String> watched;
    late List<int> publishedWhenWatched;

    DmNotifySpec spec({String? forTicket}) => DmNotifySpec(
      url: _url,
      recipientPubkey: recipient,
      ticket: forTicket ?? ticket,
    );

    setUp(() {
      client = _MockNostrClient();
      senderKey = generatePrivateKey();
      recipient = getPublicKey(generatePrivateKey());
      published = [];
      armed = [];
      watched = [];
      publishedWhenWatched = [];
      when(() => client.connectedRelayCount).thenReturn(1);
      when(
        () => client.watchRelayAcceptance(
          any(),
          relayUrl: any(named: 'relayUrl'),
          within: any(named: 'within'),
        ),
      ).thenAnswer((inv) async {
        watched.add(inv.positionalArguments[0] as String);
        publishedWhenWatched.add(published.length);
        return true;
      });
    });

    bool isOwnCopy(Event wrap) =>
        wrap.kind == EventKind.giftWrap &&
        wrap.tags.any(
          (tag) =>
              tag.length >= 2 &&
              tag[0] == 'p' &&
              tag[1] == getPublicKey(senderKey),
        );

    void answerRecipient({
      List<String> accepted = const [],
      List<String> noResponse = const [],
    }) {
      when(
        () => client.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((inv) async {
        final wrap = inv.positionalArguments[0] as Event;
        published.add(wrap);
        return PublishOutcome(
          eventId: wrap.id,
          acceptedBy: accepted,
          rejectedBy: const {},
          noResponseFrom: noResponse,
        );
      });
      when(
        () => client.publishEventAwaitOk(any(), timeout: any(named: 'timeout')),
      ).thenAnswer((inv) async {
        final wrap = inv.positionalArguments[0] as Event;
        published.add(wrap);
        return PublishOutcome(
          eventId: wrap.id,
          acceptedBy: accepted,
          rejectedBy: const {},
          noResponseFrom: noResponse,
        );
      });
      // The sender's own copy waits for an `OK` too (#11524). A relay takes
      // it whatever the recipient's wrap hears, and it is not that wrap.
      when(
        () => client.publishEventAwaitOk(
          any(that: predicate<Event>(isOwnCopy, 'the own copy')),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          diagnosticTag: any(named: 'diagnosticTag'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((inv) async {
        final wrap = inv.positionalArguments[0] as Event;
        return PublishOutcome(
          eventId: wrap.id,
          acceptedBy: const [_divineRelay],
          rejectedBy: const {},
          noResponseFrom: const [],
        );
      });
    }

    NIP17MessageService service(NostrSigner signer) => NIP17MessageService(
      signer: signer,
      senderPublicKey: getPublicKey(senderKey),
      nostrService: client,
      isolateGiftWrapBatchBuilder: buildGiftWrapBatch,
    );

    Future<NIP17SendResult> send(
      NIP17MessageService messages, {
      DmNotifySpec? notify,
      Event? recipientWrap,
      DmNotifyRequest? recipientWrapNotifyRequest,
      List<String>? targetRelays,
      int kind = EventKind.privateDirectMessage,
      String? to,
      NIP17SendResult? Function()? publishRefusal,
    }) {
      final receiver = to ?? recipient;
      final rumor = messages.buildRumor(
        recipientPubkey: receiver,
        content: kind == EventKind.reaction ? '+' : 'hello',
        eventKind: kind,
      );
      return messages.sendRumor(
        rumorEvent: rumor,
        recipientPubkey: receiver,
        awaitRecipientOk: true,
        targetRelays: targetRelays,
        recipientNotify: notify,
        recipientWrap: recipientWrap,
        recipientWrapNotifyRequest: recipientWrapNotifyRequest,
        notifyRelayUrl: _divineRelay,
        publishRefusal: publishRefusal,
        onRecipientNotify: (request, divineAck) =>
            armed.add((request: request, divineAck: divineAck)),
      );
    }

    void expectRequestFor(DmNotifyRequest request, Event wrap, String t) {
      final body = dmNotifyBody(wrapId: wrap.id, ticket: t);
      expect(request.wrapId, equals(wrap.id));
      expect(request.body, equals(body));
      expect(request.belongsTo(wrap), isTrue);
      final proof = Event.fromJson(
        jsonDecode(request.proofJson) as Map<String, dynamic>,
      );
      expect(proof.isValid && proof.isSigned, isTrue);
      expect(dmNotifyPayloadOf(proof), equals(dmNotifyPayloadHash(body)));
    }

    test('a local key signs the request in the build worker', () async {
      answerRecipient(accepted: const [_divineRelay]);

      final result = await send(
        service(_IsolateSigner(senderKey)),
        notify: spec(),
      );

      expect(result.success, isTrue);
      expectRequestFor(armed.single.request, published.single, ticket);
    });

    test('a remote signer signs the request beside the main-isolate '
        'build', () async {
      answerRecipient(accepted: const [_divineRelay]);

      await send(service(LocalNostrSigner(senderKey)), notify: spec());

      expectRequestFor(armed.single.request, published.single, ticket);
    });

    for (final failSlot in [false, true]) {
      test(
        'redacts untrusted batch ${failSlot ? 'slot' : 'request'} errors',
        () async {
          final logCapture = LogCaptureService();
          await logCapture.clearAllLogs();
          addTearDown(logCapture.clearAllLogs);
          answerRecipient(accepted: const [_divineRelay]);
          final signer = _ServerBatchSigner(
            senderKey,
            throwFailure: !failSlot,
            failSlot: failSlot,
          );

          final result = await send(service(signer), notify: spec());

          expect(result.success, isTrue);
          final logs = (await logCapture.getAllLogsAsText()).join('\n');
          expect(logs, contains('falling back to the per-wrap signing path'));
          expect(logs, isNot(contains(ticket)));
        },
      );
    }

    // Fixed codes, never a quote of the request, so the log keeps them.
    for (final code in [
      'invalid_recipient',
      'permission_denied',
      'encrypt_failed',
      'sign_failed',
      'wrap_failed',
      'authorization_invalid',
      'internal',
      'invalid_slot',
    ]) {
      test('logs a failed recipient slot by its code $code', () async {
        final logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);
        answerRecipient(accepted: const [_divineRelay]);
        final signer = _ServerBatchSigner(senderKey, slotError: code);

        final result = await send(service(signer), notify: spec());

        expect(result.success, isTrue);
        final logs = (await logCapture.getAllLogsAsText()).join('\n');
        expect(logs, contains('recipient slot failed ($code)'));
      });
    }

    test('watches the Divine relay for the wrap before publishing it, for '
        'the ACK window', () async {
      answerRecipient(accepted: const [_otherRelay]);

      await send(service(_IsolateSigner(senderKey)), notify: spec());

      expect(await armed.single.divineAck, isTrue);
      expect(watched, equals([published.single.id]));
      expect(
        publishedWhenWatched,
        equals([0]),
        reason: 'armed before the wrap went out',
      );
      verify(
        () => client.watchRelayAcceptance(
          published.single.id,
          relayUrl: _divineRelay,
          within: dmNotifyAckWindow,
        ),
      ).called(1);
    });

    test('a publish that leaves out the Divine relay is never ACKed by '
        'it', () async {
      answerRecipient(accepted: const [_otherRelay]);

      await send(
        service(_IsolateSigner(senderKey)),
        notify: spec(),
        targetRelays: const [_otherRelay],
      );

      expect(await armed.single.divineAck, isFalse);
      expect(watched, isEmpty);
    });

    test('no request is built without a notify spec', () async {
      answerRecipient(accepted: const [_divineRelay]);

      final result = await send(service(_IsolateSigner(senderKey)));

      expect(result.success, isTrue);
      expect(armed, isEmpty);
      expect(watched, isEmpty);
    });

    test('a reaction never gets a request', () async {
      answerRecipient(accepted: const [_divineRelay]);

      await send(
        service(_IsolateSigner(senderKey)),
        notify: spec(),
        kind: EventKind.reaction,
      );

      expect(published, hasLength(1));
      expect(armed, isEmpty);
      expect(watched, isEmpty);
    });

    test('a message to the sender never gets a request', () async {
      answerRecipient(accepted: const [_divineRelay]);
      final sender = getPublicKey(senderKey);

      await send(
        service(_IsolateSigner(senderKey)),
        notify: DmNotifySpec(
          url: _url,
          recipientPubkey: sender,
          ticket: ticket,
        ),
        to: sender,
      );

      expect(armed, isEmpty);
    });

    group('a wrap the signer backend builds', () {
      test('carries the proof the backend signed with its key, armed as '
          'a request with the exact body', () async {
        answerRecipient(accepted: const [_divineRelay]);
        final signer = _ServerBatchSigner(
          senderKey,
          proof: _ServerProof.valid,
        );

        final result = await send(service(signer), notify: spec());

        expect(result.success, isTrue);
        final wrap = published.firstWhere(
          (event) => event.tags.any((tag) => tag[1] == recipient),
        );
        expect(armed.single.request.wrapId, equals(wrap.id));
        expectRequestFor(armed.single.request, wrap, ticket);
        expect(watched.single, equals(wrap.id));
      });

      test('asks for a proof for the recipient wrap only, never the self '
          'copy', () async {
        answerRecipient(accepted: const [_divineRelay]);
        final signer = _ServerBatchSigner(
          senderKey,
          proof: _ServerProof.valid,
        );

        await send(service(signer), notify: spec());

        final asked = signer.targets.single;
        expect(asked.keys, equals([recipient]));
        expect(asked[recipient]!.url, equals(_url));
        expect(asked[recipient]!.ticket, equals(ticket));
      });

      test('asks for no proof without a ticket', () async {
        answerRecipient(accepted: const [_divineRelay]);
        final signer = _ServerBatchSigner(
          senderKey,
          proof: _ServerProof.valid,
        );

        await send(service(signer));

        expect(signer.targets.single, isEmpty);
        expect(armed, isEmpty);
      });

      for (final (name, kind) in [
        ('an older backend that returns no proof', _ServerProof.none),
        ('a proof signed by another key', _ServerProof.wrongSigner),
        ('a proof over another body', _ServerProof.wrongPayload),
        ('a proof naming another URL', _ServerProof.wrongUrl),
        ('a proof re-dated after it was signed', _ServerProof.tamperedId),
        ('a proof that is not an event', _ServerProof.garbage),
      ]) {
        test('$name still delivers the wrap and arms nothing', () async {
          answerRecipient(accepted: const [_divineRelay]);

          final result = await send(
            service(_ServerBatchSigner(senderKey, proof: kind)),
            notify: spec(),
          );

          expect(result.success, isTrue);
          expect(
            published.where(
              (event) => event.tags.any((tag) => tag[1] == recipient),
            ),
            hasLength(1),
          );
          expect(armed, isEmpty);
        });
      }
    });

    test('a refused publish arms nothing', () async {
      answerRecipient(accepted: const [_divineRelay]);

      await send(
        service(_IsolateSigner(senderKey)),
        notify: spec(),
        publishRefusal: () => const NIP17SendResult.failure('blocked'),
      );

      expect(published, isEmpty);
      expect(armed, isEmpty);
      expect(watched, isEmpty);
    });

    test('a wrap sent again keeps the exact request built with it, even '
        'when the ticket changed since', () async {
      answerRecipient(noResponse: const [_divineRelay]);
      final messages = service(_IsolateSigner(senderKey));
      final first = await send(messages, notify: spec()) as NIP17SendFailure;
      final kept = armed.single.request;
      answerRecipient(accepted: const [_divineRelay]);

      await send(
        messages,
        notify: spec(forTicket: 'c' * 64),
        recipientWrap: first.unconfirmedRecipientWrap,
        recipientWrapNotifyRequest: kept,
      );

      expect(published.last.id, equals(first.unconfirmedRecipientWrap!.id));
      expect(armed, hasLength(2));
      expect(armed.last.request.body, equals(kept.body));
      expect(armed.last.request.proofJson, equals(kept.proofJson));
      expectRequestFor(armed.last.request, published.last, ticket);
    });

    test('a kept request of another wrap is not reused', () async {
      answerRecipient(noResponse: const [_divineRelay]);
      final messages = service(_IsolateSigner(senderKey));
      final first = await send(messages, notify: spec()) as NIP17SendFailure;
      final firstRequest = armed.single.request;
      answerRecipient(noResponse: const [_divineRelay]);
      final second = await send(messages, notify: spec()) as NIP17SendFailure;
      armed.clear();
      answerRecipient(accepted: const [_divineRelay]);

      await send(
        messages,
        recipientWrap: second.unconfirmedRecipientWrap,
        recipientWrapNotifyRequest: firstRequest,
      );

      expect(first.unconfirmedRecipientWrap!.id, isNot(published.last.id));
      expect(armed, isEmpty);
    });
  });
}
