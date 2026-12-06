// ABOUTME: After the notify relay confirms a recipient wrap, the sender asks
// ABOUTME: it to alert a recipient who gave a push ticket, once per wrap.

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show DmFileMetadata;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/isolate_decrypt_signer.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

/// A local key signer whose wraps are built by the gift-wrap build worker,
/// run inline here rather than in a real isolate.
class _IsolateSigner extends LocalNostrSigner implements IsolateDecryptSigner {
  _IsolateSigner(this._key) : super(_key);

  final String _key;

  @override
  bool get canDecryptInIsolate => true;

  @override
  T withPrivateKeyHex<T>(T Function(String hex) operation) => operation(_key);
}

typedef _Request = ({Uri url, String body, String authorization});

class _FakeNotifyClient implements DmNotifyClient {
  final requests = <_Request>[];
  final _changes = StreamController<void>.broadcast();
  DmNotifyOutcome outcome = DmNotifyOutcome.accepted;

  @override
  Future<DmNotifyOutcome> send({
    required Uri url,
    required String body,
    required String authorization,
  }) async {
    requests.add((url: url, body: body, authorization: authorization));
    _changes.add(null);
    return outcome;
  }

  Future<void> untilRequests(int count) async {
    while (requests.length < count) {
      await _changes.stream.first.timeout(const Duration(seconds: 5));
    }
  }
}

const _ownerKey =
    '5426e5b8b4b0e2a1f5e8d3c7a9b2f4e6d8c0a2b4f6e8d0c2a4b6f8e0d2c4a6b8';
const _peerKey =
    '6a1f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3';
const _secondPeerKey =
    '1f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3c4';
const _otherOwnerKey =
    '2f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3c5';

const _divineRelay = 'wss://relay.divine.video';
const _otherRelay = 'wss://relay.example.com';
final Uri _notifyUrl = Uri.parse('https://relay.divine.video/api/dm/notify');

/// How the relays answer a recipient wrap.
enum _Relay {
  /// The notify relay stores it.
  divineAccepts,

  /// No relay answers in time.
  staysSilent,

  /// The notify relay refuses it for good.
  divineRefuses,

  /// Only a third-party relay stores it; the notify relay stays silent.
  otherOnly,
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  group('DmRepository recipient alerts', () {
    final owner = getPublicKey(_ownerKey);
    final peer = getPublicKey(_peerKey);
    final secondPeer = getPublicKey(_secondPeerKey);
    final peerTicket = '7' * 64;
    final secondPeerTicket = '8' * 64;

    late AppDatabase db;
    late OutgoingDmsDao outgoingDao;
    late _MockNostrClient nostrClient;
    late _FakeNotifyClient notifyClient;
    late List<Event> published;
    late _Relay relay;
    late bool alertsOn;
    late bool inboxUnreadable;
    late bool selfCopiesPublish;
    late Completer<void>? holdRecipientPublish;
    late Completer<void> recipientPublishStarted;
    late DmPushTickets tickets;
    late DmRepository repository;

    List<Event> wrapsTo(String pubkey) => [
      for (final event in published)
        if (event.kind == EventKind.giftWrap &&
            event.tags.any(
              (tag) => tag.length >= 2 && tag[0] == 'p' && tag[1] == pubkey,
            ))
          event,
    ];

    NIP17MessageService messageServiceFor(String key) => NIP17MessageService(
      signer: _IsolateSigner(key),
      senderPublicKey: getPublicKey(key),
      nostrService: nostrClient,
      sendPolicy: (_) async => DmSendPolicyDecision.allowed,
      isOffline: () async => false,
      isolateGiftWrapBatchBuilder: buildGiftWrapBatch,
    );

    DmRepository buildRepository({bool withNotify = true}) => DmRepository(
      nostrClient: nostrClient,
      messageService: messageServiceFor(_ownerKey),
      directMessagesDao: DirectMessagesDao(db),
      conversationsDao: ConversationsDao(db),
      outgoingDmsDao: outgoingDao,
      userPubkey: owner,
      signer: _IsolateSigner(_ownerKey),
      pushTickets: tickets,
      notify: withNotify
          ? DmNotifyConfig(
              client: notifyClient,
              url: _notifyUrl,
              relayUrl: _divineRelay,
              isEnabled: () => alertsOn,
            )
          : null,
      alertRetryDelays: const [Duration.zero, Duration.zero],
    );

    Future<void> receiveTicket(
      String from,
      String ticket, {
      int updatedAt = 1700000000,
    }) => db.dmPushTicketsDao.store(
      ownerPubkey: owner,
      peerPubkey: from,
      direction: DmPushTicketDirection.received,
      ticket: ticket,
      updatedAt: updatedAt,
    );

    /// Lets detached alert work that was going to run, run.
    Future<void> settle() => pumpEventQueue(times: 200);

    setUp(() async {
      db = AppDatabase.test(NativeDatabase.memory());
      outgoingDao = OutgoingDmsDao(db);
      nostrClient = _MockNostrClient();
      notifyClient = _FakeNotifyClient();
      published = [];
      relay = _Relay.divineAccepts;
      alertsOn = true;
      inboxUnreadable = false;
      selfCopiesPublish = true;
      holdRecipientPublish = null;
      recipientPublishStarted = Completer<void>();
      tickets = DmPushTickets(
        dao: db.dmPushTicketsDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: db.outgoingDmsDao,
        hiddenPeers: (_) => const {},
        mayIssue: (_) async => true,
      );

      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(
        () => nostrClient.configuredRelays,
      ).thenReturn(const [_divineRelay, _otherRelay]);
      when(() => nostrClient.isRelayAllowed(any())).thenReturn(true);
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          tempRelays: any(named: 'tempRelays'),
          relayTypes: any(named: 'relayTypes'),
          sendAfterAuth: any(named: 'sendAfterAuth'),
          useCache: any(named: 'useCache'),
          useQueryPool: any(named: 'useQueryPool'),
          timeout: any(named: 'timeout'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          acceptRelayClosedWhenOthersAnswered: any(
            named: 'acceptRelayClosedWhenOthersAnswered',
          ),
          silentRelayTimeout: any(named: 'silentRelayTimeout'),
        ),
      ).thenAnswer(
        (_) async => (
          events: const <Event>[],
          timedOut: false,
          noRelays: inboxUnreadable,
        ),
      );
      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          diagnosticTag: any(named: 'diagnosticTag'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        if (!recipientPublishStarted.isCompleted) {
          recipientPublishStarted.complete();
        }
        await holdRecipientPublish?.future;
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: switch (relay) {
            _Relay.divineAccepts => const [_divineRelay],
            _Relay.otherOnly => const [_otherRelay],
            _ => const <String>[],
          },
          rejectedBy: relay == _Relay.divineRefuses
              ? const {_divineRelay: 'invalid: created_at too old'}
              : const <String, String>{},
          noResponseFrom: switch (relay) {
            _Relay.staysSilent => const [_divineRelay],
            _Relay.otherOnly => const [_divineRelay],
            _ => const <String>[],
          },
        );
      });
      when(
        () => nostrClient.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        if (!selfCopiesPublish) return const PublishFailed();
        return PublishSuccess(event: event);
      });

      repository = buildRepository();
    });

    tearDown(() async {
      await db.close();
    });

    /// Checks [request] is the one for [wrap] and [ticket]: the exact
    /// canonical body, and a NIP-98 proof signed by the wrap's own ephemeral
    /// key that binds the method, URL and the SHA-256 of that body.
    void expectRequestFor(_Request request, Event wrap, String ticket) {
      expect(request.url, equals(_notifyUrl));
      expect(
        request.body,
        equals('{"wrapId":"${wrap.id}","ticket":"$ticket"}'),
      );
      expect(request.authorization, startsWith('Nostr '));
      final proof = Event.fromJson(
        jsonDecode(
              utf8.decode(base64Decode(request.authorization.substring(6))),
            )
            as Map<String, dynamic>,
      );
      expect(proof.kind, equals(EventKind.httpAuth));
      expect(proof.pubkey, equals(wrap.pubkey));
      expect(proof.isValid && proof.isSigned, isTrue);
      expect(
        proof.tags,
        equals([
          ['u', _notifyUrl.toString()],
          ['method', 'POST'],
          ['payload', sha256.convert(utf8.encode(request.body)).toString()],
        ]),
      );
    }

    group('one-to-one sends', () {
      test('asks once for a contact who gave a ticket, after the notify '
          'relay stores the wrap', () async {
        await receiveTicket(peer, peerTicket);

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(
          notifyClient.requests.single,
          wrapsTo(peer).single,
          peerTicket,
        );
      });

      test('asks nothing of a recipient who gave no ticket', () async {
        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      test('asks nothing when only a third-party relay stored the wrap, '
          'though the notify relay was sent it', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.otherOnly;

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      test('asks nothing for a send held on an unreadable inbox', () async {
        await receiveTicket(peer, peerTicket);
        inboxUnreadable = true;

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isFalse);
        expect(result.retryablePending, isTrue);
        expect(notifyClient.requests, isEmpty);
        final row = await outgoingDao.getById(result.queuedRumorId!);
        expect(row!.recipientNotifyProofJson, isNull);
      });

      test('asks nothing while the switch is off, and signs no proof for '
          'the wrap', () async {
        await receiveTicket(peer, peerTicket);
        alertsOn = false;
        relay = _Relay.staysSilent;

        final unconfirmed = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        final row = await outgoingDao.getById(unconfirmed.queuedRumorId!);
        expect(row!.unconfirmedRecipientWrapJson, isNotNull);
        expect(row.recipientNotifyProofJson, isNull);

        relay = _Relay.divineAccepts;
        final delivered = await repository.recoverFullSend(
          rumorId: unconfirmed.queuedRumorId!,
        );
        await settle();

        expect(delivered.success, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      test('asks once when the relay refuses the request: a refusal is '
          'never retried', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.outcome = DmNotifyOutcome.rejected;

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, hasLength(1));
      });

      test('asks nothing without notify wiring', () async {
        await receiveTicket(peer, peerTicket);
        repository = buildRepository(withNotify: false);

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      test('a message to the sender itself asks nothing', () async {
        // Messaging yourself is allowed (#11769), but never alerts.
        final result = await repository.sendMessage(
          recipientPubkey: owner,
          content: 'note to self',
        );
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, isEmpty);
      });

      test('a file message asks too', () async {
        await receiveTicket(peer, peerTicket);

        final result = await repository.sendFileMessage(
          recipientPubkey: peer,
          fileUrl: 'https://blossom.example/file',
          fileMetadata: const DmFileMetadata(
            fileType: 'image/jpeg',
            encryptionAlgorithm: 'aes-gcm',
            decryptionKey: 'key',
            decryptionNonce: 'nonce',
            fileHash: 'hash',
          ),
        );
        await notifyClient.untilRequests(1);

        expect(result.success, isTrue);
        expectRequestFor(
          notifyClient.requests.single,
          wrapsTo(peer).single,
          peerTicket,
        );
      });

      test('the message stays delivered when the notify service is down, '
          'within a bounded number of attempts', () async {
        await receiveTicket(peer, peerTicket);
        notifyClient.outcome = DmNotifyOutcome.retryable;

        final result = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(3);
        await settle();

        expect(result.success, isTrue);
        expect(notifyClient.requests, hasLength(3));
        expect(await outgoingDao.getById(result.rumorEventId!), isNull);
      });

      test('asks nothing when the account switches before the delivery is '
          'recorded', () async {
        await receiveTicket(peer, peerTicket);
        holdRecipientPublish = Completer<void>();

        final sending = repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await recipientPublishStarted.future;
        repository.setCredentials(
          userPubkey: getPublicKey(_otherOwnerKey),
          signer: _IsolateSigner(_otherOwnerKey),
          messageService: messageServiceFor(_otherOwnerKey),
        );
        holdRecipientPublish!.complete();
        await sending;
        await settle();

        expect(wrapsTo(peer), hasLength(1));
        expect(notifyClient.requests, isEmpty);
      });

      test('asks nothing when the send was deleted before its delivery was '
          'recorded', () async {
        await receiveTicket(peer, peerTicket);
        holdRecipientPublish = Completer<void>();

        final sending = repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await recipientPublishStarted.future;
        final rowId = (await outgoingDao.getAllForOwner(owner)).single.id;
        await outgoingDao.deleteById(rowId);
        holdRecipientPublish!.complete();
        await sending;
        await settle();

        expect(notifyClient.requests, isEmpty);
      });
    });

    group('kept wraps and recovery', () {
      test('an unconfirmed wrap keeps its proof, and sending that same wrap '
          'again asks exactly once', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();
        expect(first.retryablePending, isTrue, reason: 'precondition: soft');
        expect(notifyClient.requests, isEmpty);
        final wrap = wrapsTo(peer).single;
        final row = await outgoingDao.getById(first.queuedRumorId!);
        final proof = Event.fromJson(
          jsonDecode(row!.recipientNotifyProofJson!) as Map<String, dynamic>,
        );
        expect(proof.pubkey, equals(wrap.pubkey));

        relay = _Relay.divineAccepts;
        final retried = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(retried.success, isTrue);
        expect(wrapsTo(peer).map((e) => e.id).toSet(), equals({wrap.id}));
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, wrap, peerTicket);
      });

      test('asks nothing for a kept wrap whose recipient has since given a '
          'newer ticket: its proof binds the old one', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await receiveTicket(peer, '9' * 64, updatedAt: 1800000000);

        relay = _Relay.divineAccepts;
        final retried = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        await settle();

        expect(retried.success, isTrue);
        expect(wrapsTo(peer), hasLength(2), reason: 'the same wrap, twice');
        expect(wrapsTo(peer).toSet().map((e) => e.id), hasLength(1));
        expect(notifyClient.requests, isEmpty);
      });

      test('a replacement wrap built on recovery gets its own proof and its '
          'own request', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.divineRefuses;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await settle();
        expect(first.success, isFalse, reason: 'precondition: refused');
        final refusedWrap = wrapsTo(peer).single;

        relay = _Relay.divineAccepts;
        final recovered = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        expect(recovered.success, isTrue);
        await notifyClient.untilRequests(1);
        await settle();

        final replacement = wrapsTo(peer).last;
        expect(replacement.id, isNot(equals(refusedWrap.id)));
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(notifyClient.requests.single, replacement, peerTicket);
      });

      test('the proof is cleared once the recipient wrap is delivered, and '
          'no stored row holds a secret', () async {
        await receiveTicket(peer, peerTicket);
        relay = _Relay.staysSilent;
        final first = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        final kept = await outgoingDao.getById(first.queuedRumorId!);
        for (final value in [
          kept!.rumorEventJson,
          kept.unconfirmedRecipientWrapJson!,
          kept.recipientNotifyProofJson!,
        ]) {
          expect(value, isNot(contains(_ownerKey)));
        }
        expect(kept.unconfirmedRecipientWrapJson, isNot(contains(peerTicket)));
        expect(kept.recipientNotifyProofJson, isNot(contains(peerTicket)));
        expect(
          (jsonDecode(kept.recipientNotifyProofJson!) as Map).keys,
          unorderedEquals([
            'id',
            'pubkey',
            'created_at',
            'kind',
            'tags',
            'content',
            'sig',
          ]),
        );

        // The recipient wrap lands but the sender's own copy does not, so the
        // row survives with the recipient wrap marked sent.
        relay = _Relay.divineAccepts;
        selfCopiesPublish = false;
        final recovered = await repository.recoverFullSend(
          rumorId: first.queuedRumorId!,
        );
        expect(recovered.success, isTrue);
        await notifyClient.untilRequests(1);

        final finalized = await outgoingDao.getById(first.queuedRumorId!);
        expect(finalized!.recipientWrapStatus, OutgoingWrapStatus.sent);
        expect(finalized.recipientNotifyProofJson, isNull);
      });
    });

    group('group sends', () {
      test('asks for each member who gave a ticket, and only them', () async {
        await receiveTicket(peer, peerTicket);
        final thirdPeer = getPublicKey(generatePrivateKey());

        final results = await repository.sendGroupMessage(
          recipientPubkeys: [peer, thirdPeer],
          content: 'hello room',
        );
        await notifyClient.untilRequests(1);
        await settle();

        expect(results.every((r) => r.success), isTrue);
        expect(notifyClient.requests, hasLength(1));
        expectRequestFor(
          notifyClient.requests.single,
          wrapsTo(peer).single,
          peerTicket,
        );
      });

      test('asks once per member when every member gave a ticket', () async {
        await receiveTicket(peer, peerTicket);
        await receiveTicket(secondPeer, secondPeerTicket);

        final results = await repository.sendGroupMessage(
          recipientPubkeys: [peer, secondPeer],
          content: 'hello room',
        );
        expect(results.every((r) => r.success), isTrue);
        await notifyClient.untilRequests(2);
        await settle();

        expect(notifyClient.requests, hasLength(2));
        final bodies = notifyClient.requests.map((r) => r.body).toSet();
        final peerWrap = wrapsTo(peer).single.id;
        final secondWrap = wrapsTo(secondPeer).single.id;
        expect(
          bodies,
          equals({
            '{"wrapId":"$peerWrap","ticket":"$peerTicket"}',
            '{"wrapId":"$secondWrap","ticket":"$secondPeerTicket"}',
          }),
        );
      });
    });

    group('other rumors', () {
      test('deleting a message for everyone asks nothing', () async {
        await receiveTicket(peer, peerTicket);
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'hello',
        );
        await notifyClient.untilRequests(1);
        await settle();

        await repository.deleteMessageForEveryone(sent.rumorEventId!);
        await settle();

        expect(
          wrapsTo(peer).length,
          greaterThan(1),
          reason: 'precondition: the deletion was wrapped to the recipient',
        );
        expect(notifyClient.requests, hasLength(1));
      });
    });
  });
}
