// ABOUTME: Durable background sends release the composer before network work.
// ABOUTME: Real SQLite, signing and held discovery cover delivery safety.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    when(() => unsubscribe(any())).thenAnswer((_) async {});
  }
}

/// Holds the first real SQLite conversation read until the test resumes it.
class _HeldConversationDao extends ConversationsDao {
  _HeldConversationDao(super.attachedDatabase);

  final started = Completer<void>();
  final resume = Completer<void>();

  @override
  Future<ConversationRow?> getConversation(
    String id, {
    String? ownerPubkey,
  }) async {
    if (!started.isCompleted) {
      started.complete();
      await resume.future;
    }
    return super.getConversation(id, ownerPubkey: ownerPubkey);
  }
}

/// A conversation store whose transactions fail, so a group send throws while
/// it persists the batch.
class _FailingTransactionConversationsDao extends ConversationsDao {
  _FailingTransactionConversationsDao(super.attachedDatabase);

  @override
  Future<T> runInTransaction<T>(Future<T> Function() action) =>
      Future.error(StateError('database is locked'));
}

/// A queue that holds the first write marking a recipient wrap failed until
/// the test completes [resume].
class _HeldFailureOutgoingDmsDao extends OutgoingDmsDao {
  _HeldFailureOutgoingDmsDao(super.attachedDatabase);

  final started = Completer<void>();
  final resume = Completer<void>();

  @override
  Future<bool> markRecipientWrapStatus({
    required String id,
    required OutgoingWrapStatus status,
    String? eventId,
    String? lastError,
  }) async {
    if (status == OutgoingWrapStatus.failed && !started.isCompleted) {
      started.complete();
      await resume.future;
    }
    return super.markRecipientWrapStatus(
      id: id,
      status: status,
      eventId: eventId,
      lastError: lastError,
    );
  }
}

class _FakeEvent extends Fake implements Event {}

/// The pubkey a gift wrap is addressed to: its `p` tag.
String? _recipientOf(Event wrap) {
  for (final tag in wrap.tags) {
    if (tag.length >= 2 && tag[0] == 'p') return tag[1];
  }
  return null;
}

// Real curve keys: the real message service encrypts every wrap, so each
// pubkey has to be a point the NIP-44 key agreement accepts.
const _ownerKey =
    '5426e5b8b4b0e2a1f5e8d3c7a9b2f4e6d8c0a2b4f6e8d0c2a4b6f8e0d2c4a6b8';
const _peerBKey =
    '6a1f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3';
const _peerCKey =
    '7b2e3f4a5b6c7d8e9f0a1b2c3d4e5f60718293a4b5c6d7e8f9a0b1c2d3e4f5a6';
const _peerDKey =
    '8c3f4a5b6c7d8e9fa0b1c2d3e4f5061728394a5b6c7d8e9fa0b1c2d3e4f5a6b7';

const _poolRelay = 'wss://relay.divine.video';
const _advertisedInbox = 'wss://inbox.example.com';

/// What a recipient's kind-10050 lookup comes back as.
enum _Inbox {
  /// The recipient's list is in hand.
  found,

  /// Every relay answered and none holds a list.
  absent,

  /// No relay took the REQ: we could not read it.
  unreadable,
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  group('background message delivery', () {
    final owner = getPublicKey(_ownerKey);
    final peerB = getPublicKey(_peerBKey);
    final peerC = getPublicKey(_peerCKey);
    final peerD = getPublicKey(_peerDKey);

    late AppDatabase db;
    late OutgoingDmsDao outgoingDao;
    late _MockNostrClient nostrClient;
    late Map<String, _Inbox> inboxes;
    late List<Event> published;
    late DmRepository repository;
    late Completer<void> discovery;
    late List<String> lookups;
    late bool failPublishes;
    String? acceptingRelayOverride;
    // Holds one recipient's inbox read, after `discovery`, so a send to that
    // recipient can sit at the head of the background queue while others
    // resolve at once.
    late Map<String, Completer<void>> lookupHolds;
    // Fails the sender's own copy (the wrap addressed to [owner]) at the
    // socket, the way a dropped connection does.
    late bool failSelfWraps;

    ({List<Event> events, bool timedOut, bool noRelays}) answerLookup(
      List<nostr_filter.Filter> filters,
    ) {
      final pubkey = filters.first.authors!.single;
      return switch (inboxes[pubkey] ?? _Inbox.absent) {
        _Inbox.found => (
          events: [
            Event(
              pubkey,
              EventKind.dmRelaysList,
              [
                ['relay', _advertisedInbox],
              ],
              '',
              createdAt: 1700000000,
            ),
          ],
          timedOut: false,
          noRelays: false,
        ),
        _Inbox.absent => (
          events: const <Event>[],
          timedOut: false,
          noRelays: false,
        ),
        _Inbox.unreadable => (
          events: const <Event>[],
          timedOut: false,
          noRelays: true,
        ),
      };
    }

    /// A repository on the real message service; [queue] null is a send
    /// with no durable row to hold.
    DmRepository buildRepository({
      required OutgoingDmsDao? queue,
      ConversationsDao? conversationStore,
      DmSendPolicy? sendPolicy,
    }) {
      final signer = LocalNostrSigner(_ownerKey);
      return DmRepository(
        nostrClient: nostrClient,
        messageService: NIP17MessageService(
          signer: signer,
          senderPublicKey: owner,
          nostrService: nostrClient,
          sendPolicy: sendPolicy,
        ),
        directMessagesDao: DirectMessagesDao(db),
        conversationsDao: conversationStore ?? ConversationsDao(db),
        outgoingDmsDao: queue,
        userPubkey: owner,
        signer: signer,
      );
    }

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      outgoingDao = OutgoingDmsDao(db);
      nostrClient = _MockNostrClient();
      inboxes = {};
      published = [];
      discovery = Completer<void>();
      lookups = [];
      failPublishes = false;
      acceptingRelayOverride = null;
      lookupHolds = {};
      failSelfWraps = false;

      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelays).thenReturn(const [_poolRelay]);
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
        (invocation) async {
          final filters = (invocation.positionalArguments.first as List)
              .cast<nostr_filter.Filter>();
          final authors = filters.expand((f) => f.authors ?? <String>[]);
          lookups.addAll(authors);
          await discovery.future;
          for (final author in authors) {
            await lookupHolds[author]?.future;
          }
          return answerLookup(
            (invocation.positionalArguments.first as List)
                .cast<nostr_filter.Filter>(),
          );
        },
      );
      // Every relay confirms every recipient wrap: a confirmed pool `OK` on
      // an unreadable inbox is the exact case #7317 holds pending.
      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          diagnosticTag: any(named: 'diagnosticTag'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        final selfCopyFails = failSelfWraps && _recipientOf(event) == owner;
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: failPublishes || selfCopyFails
              ? const []
              : acceptingRelayOverride != null
              ? [acceptingRelayOverride!]
              : (invocation.namedArguments[#targetRelays] as List<String>?) ??
                    const [_poolRelay],
          rejectedBy: failPublishes
              ? const {_poolRelay: 'error: temporarily unavailable'}
              : const {},
          noResponseFrom: const [],
        );
      });
      when(
        () => nostrClient.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        if (failSelfWraps && _recipientOf(event) == owner) {
          return const PublishFailed();
        }
        return PublishSuccess(event: event);
      });

      repository = buildRepository(queue: outgoingDao);
    });

    tearDown(() async {
      await repository.stopListening();
      await db.close();
    });

    test(
      'returns a durable visible message while discovery is unresolved',
      () async {
        final send = repository.sendMessage(
          recipientPubkey: peerB,
          content: 'fast note',
          backgroundDelivery: true,
        );
        final NIP17SendResult result;
        try {
          result = await send.timeout(const Duration(seconds: 2));
        } on TimeoutException {
          // Drain the held transport before rethrowing a regression failure.
          discovery.complete();
          await send;
          rethrow;
        }
        expect(result.success, isFalse);
        expect(result.retryablePending, isTrue);
        final row = await outgoingDao.getById(result.queuedRumorId!);
        expect(row, isNotNull);
        expect(row!.content, 'fast note');
        expect(published, isEmpty);
        expect(
          await ConversationsDao(
            db,
          ).getConversation(row.conversationId, ownerPubkey: owner),
          isNotNull,
        );
        final echo = await repository.watchOutgoing(row.conversationId).first;
        expect(echo.single.content, 'fast note');
        final finished = repository.recoverFullSend(rumorId: row.id);
        discovery.complete();
        expect((await finished).success, isTrue);
        expect(await outgoingDao.getById(row.id), isNull);
        final messages = await repository.getMessages(row.conversationId);
        expect(messages.single.id, row.rumorId);
      },
    );

    test('dates a message with the time it is given', () async {
      final queued = await repository.sendMessage(
        recipientPubkey: peerB,
        content: 'sent after a sticker',
        backgroundDelivery: true,
        createdAt: 1700000123,
      );
      final row = (await outgoingDao.getById(queued.queuedRumorId!))!;
      expect(row.createdAt, equals(1700000123));
      final finished = repository.recoverFullSend(rumorId: row.id);
      discovery.complete();
      expect((await finished).success, isTrue);
      final messages = await repository.getMessages(row.conversationId);
      expect(messages.single.createdAt, equals(1700000123));
    });

    test(
      'previews the first message of a new conversation with its own time',
      () async {
        final queued = await repository.sendMessage(
          recipientPubkey: peerB,
          content: 'first words',
          backgroundDelivery: true,
          createdAt: 1700000123,
        );
        final row = (await outgoingDao.getById(queued.queuedRumorId!))!;
        Future<ConversationRow> preview() async => (await ConversationsDao(
          db,
        ).getConversation(row.conversationId, ownerPubkey: owner))!;
        final shown = await preview();
        expect(shown.lastMessageId, row.rumorId);
        expect(shown.lastMessageTimestamp, 1700000123);

        final finished = repository.recoverFullSend(rumorId: row.id);
        discovery.complete();
        expect((await finished).success, isTrue);

        final stored = await preview();
        expect(stored.lastMessageId, row.rumorId);
        expect(stored.lastMessageTimestamp, 1700000123);
      },
    );

    test('a retried message keeps its own time in the preview', () async {
      failPublishes = true;
      final queued = await repository.sendMessage(
        recipientPubkey: peerB,
        content: 'retry me',
        backgroundDelivery: true,
        createdAt: 1700000123,
      );
      final row = (await outgoingDao.getById(queued.queuedRumorId!))!;
      final attempt = repository.recoverFullSend(rumorId: row.id);
      discovery.complete();
      expect((await attempt).success, isFalse);
      failPublishes = false;

      expect(
        (await repository.recoverFullSend(rumorId: row.id)).success,
        isTrue,
      );

      final preview = (await ConversationsDao(
        db,
      ).getConversation(row.conversationId, ownerPubkey: owner))!;
      expect(preview.lastMessageId, row.rumorId);
      expect(preview.lastMessageTimestamp, 1700000123);
    });

    test(
      'a synced self-copy stays queued until the recipient route accepts',
      () async {
        final queued = await repository.sendMessage(
          recipientPubkey: peerB,
          content: 'shared video',
          backgroundDelivery: true,
        );
        final id = queued.queuedRumorId!;
        final row = (await outgoingDao.getById(id))!;
        final states = repository.watchDeliveryState(
          ownerPubkey: owner,
          rumorId: id,
        );
        try {
          await DirectMessagesDao(db).insertMessage(
            id: id,
            conversationId: row.conversationId,
            senderPubkey: owner,
            content: row.content,
            createdAt: row.createdAt,
            giftWrapId: 'history-wrap',
            ownerPubkey: owner,
          );
          expect(await states.first, DmDeliveryState.queued);
        } finally {
          final finished = repository.recoverFullSend(rumorId: id);
          discovery.complete();
          await finished;
        }
        expect(await outgoingDao.getById(id), isNull);
        expect(await states.first, DmDeliveryState.accepted);
        expect(
          await repository
              .watchDeliveryState(ownerPubkey: peerC, rumorId: id)
              .first,
          DmDeliveryState.cancelled,
        );
      },
    );

    test(
      'an OK from outside the advertised inbox never confirms a share',
      () async {
        inboxes[peerB] = _Inbox.found;
        acceptingRelayOverride = _poolRelay;
        final queued = await repository.sendMessage(
          recipientPubkey: peerB,
          content: 'share',
          backgroundDelivery: true,
        );
        final id = queued.queuedRumorId!;
        final attempt = repository.recoverFullSend(rumorId: id);
        discovery.complete();
        expect((await attempt).success, isFalse);
        expect(
          await repository
              .watchDeliveryState(ownerPubkey: owner, rumorId: id)
              .first,
          DmDeliveryState.queued,
        );
        acceptingRelayOverride = null;
        expect((await repository.recoverFullSend(rumorId: id)).success, isTrue);
        expect(
          await repository
              .watchDeliveryState(ownerPubkey: owner, rumorId: id)
              .first,
          DmDeliveryState.accepted,
        );
      },
    );

    test('queues every group recipient before network discovery', () async {
      final results = await repository
          .sendGroupMessage(
            recipientPubkeys: [peerB, peerC],
            content: 'group note',
            backgroundDelivery: true,
          )
          .timeout(const Duration(seconds: 2));
      expect(results.every((r) => r.retryablePending), isTrue);
      final rows = await Future.wait([
        for (final r in results) outgoingDao.getById(r.queuedRumorId!),
      ]);
      expect(rows.every((r) => r != null), isTrue);
      expect(rows.map((r) => r!.rumorId).toSet(), hasLength(1));
      expect(published, isEmpty);
      discovery.complete();
      await repository
          .watchOutgoing(rows.first!.conversationId)
          .firstWhere((rows) => rows.isEmpty);
      expect(
        await repository.getMessages(rows.first!.conversationId),
        hasLength(1),
      );
    });

    test(
      'cancelling during discovery does not publish the queued note',
      () async {
        final result = await repository
            .sendMessage(
              recipientPubkey: peerB,
              content: 'cancel this',
              backgroundDelivery: true,
            )
            .timeout(const Duration(seconds: 2));
        final id = result.queuedRumorId!;
        final finished = repository.recoverFullSend(rumorId: id);
        await repository.cancelOutgoingSend(rumorId: id);
        discovery.complete();
        expect((await finished).success, isFalse);
        expect(published, isEmpty);
      },
    );
    test(
      'queues a second note without starting a concurrent transport',
      () async {
        final first = await repository.sendMessage(
          recipientPubkey: peerB,
          content: 'first',
          backgroundDelivery: true,
        );
        final second = await repository.sendMessage(
          recipientPubkey: peerC,
          content: 'second',
          backgroundDelivery: true,
        );
        expect(second.retryablePending, isTrue);
        expect(lookups, isNot(contains(peerC)));
        final finished = [
          repository.recoverFullSend(rumorId: first.queuedRumorId!),
          repository.recoverFullSend(rumorId: second.queuedRumorId!),
        ];
        discovery.complete();
        expect((await Future.wait(finished)).every((r) => r.success), isTrue);
      },
    );

    test('a failed durable write never accepts or publishes a note', () async {
      await db.customStatement(
        'CREATE TRIGGER refuse_queue BEFORE INSERT ON outgoing_dms '
        "BEGIN SELECT RAISE(FAIL, 'test disk full'); END",
      );
      await expectLater(
        repository.sendMessage(
          recipientPubkey: peerB,
          content: 'not saved',
          backgroundDelivery: true,
        ),
        throwsA(isA<Exception>()),
      );
      expect(published, isEmpty);
      expect(lookups, isEmpty);
      final rows = await db
          .customSelect('SELECT COUNT(*) AS n FROM outgoing_dms')
          .getSingle();
      expect(rows.read<int>('n'), 0);
    });

    test(
      'cancelling a note waiting its background turn prevents publication',
      () async {
        final first = await repository.sendMessage(
          recipientPubkey: peerB,
          content: 'first',
          backgroundDelivery: true,
        );
        final second = await repository.sendMessage(
          recipientPubkey: peerC,
          content: 'cancel waiting',
          backgroundDelivery: true,
        );
        final finished = [
          repository.recoverFullSend(rumorId: first.queuedRumorId!),
          repository.recoverFullSend(rumorId: second.queuedRumorId!),
        ];
        await repository.cancelOutgoingSend(rumorId: second.queuedRumorId!);
        discovery.complete();
        final results = await Future.wait(finished);
        expect(results.first.success, isTrue);
        expect(results.last.success, isFalse);
        expect(
          published.where(
            (e) => e.tags.any(
              (t) => t.length >= 2 && t[0] == 'p' && t[1] == peerC,
            ),
          ),
          isEmpty,
        );
      },
    );

    test(
      'account switching fences both active discovery and queued transport',
      () async {
        final first = await repository.sendMessage(
          recipientPubkey: peerB,
          content: 'old account active',
          backgroundDelivery: true,
        );
        final second = await repository.sendMessage(
          recipientPubkey: peerC,
          content: 'old account waiting',
          backgroundDelivery: true,
        );
        final finished = [
          repository.recoverFullSend(rumorId: first.queuedRumorId!),
          repository.recoverFullSend(rumorId: second.queuedRumorId!),
        ];
        final signer = LocalNostrSigner(_peerCKey);
        repository.setCredentials(
          userPubkey: peerC,
          signer: signer,
          messageService: NIP17MessageService(
            signer: signer,
            senderPublicKey: peerC,
            nostrService: nostrClient,
          ),
        );
        discovery.complete();
        expect(
          (await Future.wait(finished)).every((r) => r.retryablePending),
          isTrue,
        );
        expect(published, isEmpty);
        for (final result in [first, second]) {
          expect(
            (await outgoingDao.getById(result.queuedRumorId!))!.ownerPubkey,
            owner,
          );
        }
      },
    );

    test(
      'failed delivery replays the stored rumor without a new intent',
      () async {
        failPublishes = true;
        final result = await repository.sendMessage(
          recipientPubkey: peerB,
          content: 'retry me',
          backgroundDelivery: true,
        );
        final id = result.queuedRumorId!;
        final finished = repository.recoverFullSend(rumorId: id);
        discovery.complete();
        expect((await finished).success, isFalse);
        final failedRow = await outgoingDao.getById(id);
        expect(failedRow!.recipientWrapStatus, OutgoingWrapStatus.failed);
        failPublishes = false;
        final retry = await repository.recoverFullSend(rumorId: id);
        expect(retry.success, isTrue);
        expect(await outgoingDao.getById(id), isNull);
        final messages = await repository.getMessages(failedRow.conversationId);
        expect(messages.single.id, failedRow.rumorId);
      },
    );
    test(
      'switching accounts during conversation visibility cannot cross owners',
      () async {
        final held = _HeldConversationDao(db);
        repository = buildRepository(
          queue: outgoingDao,
          conversationStore: held,
        );
        final send = repository.sendMessage(
          recipientPubkey: peerB,
          content: 'old account private note',
          backgroundDelivery: true,
        );
        await held.started.future;
        final signer = LocalNostrSigner(_peerCKey);
        repository.setCredentials(
          userPubkey: peerC,
          signer: signer,
          messageService: NIP17MessageService(
            signer: signer,
            senderPublicKey: peerC,
            nostrService: nostrClient,
          ),
        );
        held.resume.complete();
        final result = await send;
        final row = await outgoingDao.getById(result.queuedRumorId!);
        expect(row!.ownerPubkey, owner);
        expect(
          await ConversationsDao(
            db,
          ).getConversation(row.conversationId, ownerPubkey: peerC),
          isNull,
        );
        expect(published, isEmpty);
        discovery.complete();
      },
    );
    for (final groupSend in [false, true]) {
      test(
        'account switch during policy cannot enqueue under the next owner '
        '(group=$groupSend)',
        () async {
          final policyStarted = Completer<void>();
          final policy = Completer<DmSendPolicyDecision>();
          repository = buildRepository(
            queue: outgoingDao,
            sendPolicy: (_) {
              if (!policyStarted.isCompleted) policyStarted.complete();
              return policy.future;
            },
          );
          final send = groupSend
              ? repository.sendGroupMessage(
                  recipientPubkeys: [peerB, peerC],
                  content: 'private old account intent',
                  backgroundDelivery: true,
                )
              : repository
                    .sendMessage(
                      recipientPubkey: peerB,
                      content: 'private old account intent',
                      backgroundDelivery: true,
                    )
                    .then((r) => [r]);
          await policyStarted.future;
          final signer = LocalNostrSigner(_peerCKey);
          repository.setCredentials(
            userPubkey: peerC,
            signer: signer,
            messageService: NIP17MessageService(
              signer: signer,
              senderPublicKey: peerC,
              nostrService: nostrClient,
            ),
          );
          policy.complete(DmSendPolicyDecision.allowed);
          final results = await send;
          expect(
            results.every((r) => !r.success && !r.retryablePending),
            isTrue,
          );
          final rows = await db
              .customSelect('SELECT COUNT(*) AS n FROM outgoing_dms')
              .getSingle();
          expect(rows.read<int>('n'), 0);
          expect(published, isEmpty);
          discovery.complete();
        },
      );
    }

    /// Distinct gift wraps addressed to [pubkey].
    Set<String> wrapsTo(String pubkey) => {
      for (final event in published)
        if (_recipientOf(event) == pubkey) event.id,
    };

    /// Lets queued work run until [done] holds, for at most [turns] passes of
    /// the event queue: far more than a retry that is free to run needs.
    Future<void> pumpUntil(bool Function() done, {int turns = 200}) async {
      for (var i = 0; i < turns && !done(); i++) {
        await pumpEventQueue();
      }
    }

    /// Releases discovery, then puts a send to [peerD] at the head of the
    /// background queue, held in its inbox read until the returned completer
    /// completes.
    Future<Completer<void>> queueBehindASlowSend() async {
      discovery.complete();
      final ahead = Completer<void>();
      lookupHolds[peerD] = ahead;
      final first = await repository.sendMessage(
        recipientPubkey: peerD,
        content: 'sent first',
        backgroundDelivery: true,
      );
      expect(first.retryablePending, isTrue);
      await pumpUntil(() => lookups.contains(peerD));
      expect(lookups, contains(peerD));
      return ahead;
    }

    int readsOf(String pubkey) => lookups.where((p) => p == pubkey).length;

    /// How many relay reads one inbox resolution of [pubkey] makes, measured
    /// rather than restated.
    Future<int> readsPerResolution(String pubkey) async {
      final before = readsOf(pubkey);
      await repository.resolveDmInboxRelaysDetailed(pubkey);
      final reads = readsOf(pubkey) - before;
      expect(reads, greaterThan(0));
      return reads;
    }

    test(
      'a retry of a group member while the group waits behind earlier sends '
      'joins the group send instead of sending it itself (#8627)',
      () async {
        final ahead = await queueBehindASlowSend();
        final perResolution = await readsPerResolution(peerB);
        final readsBefore = readsOf(peerB);
        final results = await repository.sendGroupMessage(
          recipientPubkeys: [peerB, peerC],
          content: 'group note',
          backgroundDelivery: true,
        );

        // The retry sweep's interrupted-send arm makes this call once the
        // waiting rows look older than its min-age.
        var retryDone = false;
        final retry = repository
            .recoverFullSend(rumorId: results.first.queuedRumorId!)
            .whenComplete(() => retryDone = true);
        await pumpUntil(() => retryDone || wrapsTo(peerB).isNotEmpty);

        expect(wrapsTo(peerB), isEmpty);
        expect(retryDone, isFalse);

        ahead.complete();
        expect((await retry).success, isTrue);
        expect(wrapsTo(peerB), hasLength(1));
        // Only the group send read the member's inbox: a retry that ran its
        // own attempt would have read it again.
        expect(readsOf(peerB) - readsBefore, perResolution);
      },
    );

    test(
      'a retry that joined a group send which then fails is released with a '
      'failure instead of waiting forever (#8627)',
      () async {
        repository = buildRepository(
          queue: outgoingDao,
          conversationStore: _FailingTransactionConversationsDao(db),
        );
        final send = repository.sendGroupMessage(
          recipientPubkeys: [peerB, peerC],
          content: 'group note',
        );
        await pumpUntil(() => lookups.contains(peerB));
        final rows = await outgoingDao.getAllForOwner(owner);
        expect(rows, hasLength(2));
        final retry = repository.recoverFullSend(rumorId: rows.first.id);

        discovery.complete();
        await expectLater(send, throwsA(isA<StateError>()));
        final released = await retry;
        expect(released.success, isFalse);
        expect(released.error, contains('group send failed'));
      },
    );

    test(
      'a group member is sent the message once when its sender copy fails '
      'to publish (#8627)',
      () async {
        final ahead = await queueBehindASlowSend();
        final results = await repository.sendGroupMessage(
          recipientPubkeys: [peerB, peerC],
          content: 'group note',
          backgroundDelivery: true,
        );
        failSelfWraps = true;

        final retry = repository.recoverFullSend(
          rumorId: results.first.queuedRumorId!,
        );
        await pumpUntil(() => wrapsTo(peerB).isNotEmpty);
        ahead.complete();
        await retry;
        await pumpUntil(() => wrapsTo(peerC).isNotEmpty);
        expect(wrapsTo(peerC), hasLength(1));

        final row = await outgoingDao.getById(results.first.queuedRumorId!);
        expect(row?.recipientWrapStatus, OutgoingWrapStatus.sent);
        expect(row?.selfWrapStatus, OutgoingWrapStatus.failed);
        expect(wrapsTo(peerB), hasLength(1));
      },
    );

    test(
      'a retry before the group send returns joins the queued batch',
      () async {
        final conversations = _HeldConversationDao(db);
        repository = buildRepository(
          queue: outgoingDao,
          conversationStore: conversations,
        );
        failSelfWraps = true;
        final send = repository.sendGroupMessage(
          recipientPubkeys: [peerB, peerC],
          content: 'group note',
          backgroundDelivery: true,
        );
        await conversations.started.future;
        final rows = await outgoingDao.getAllForOwner(owner);
        final row = rows.singleWhere((row) => row.recipientPubkey == peerB);

        discovery.complete();
        final retry = repository.recoverFullSend(rumorId: row.id);
        await pumpUntil(() => wrapsTo(peerB).isNotEmpty);
        final wrapsBeforeSendContinued = wrapsTo(peerB);
        conversations.resume.complete();

        final queued = await send;
        final result = await retry;
        expect(wrapsBeforeSendContinued, isEmpty);
        expect(queued.first.queuedRumorId, row.id);
        expect(result.success, isTrue);
        expect(result.selfWrapPublished, isFalse);
        expect(wrapsTo(peerB), hasLength(1));
      },
    );

    test(
      'joined background retry waits for failed rows to be finalized',
      () async {
        final queue = _HeldFailureOutgoingDmsDao(db);
        repository = buildRepository(
          queue: queue,
          conversationStore: _FailingTransactionConversationsDao(db),
        );
        final queued = await repository.sendGroupMessage(
          recipientPubkeys: [peerB, peerC],
          content: 'group note',
          backgroundDelivery: true,
        );
        final id = queued.first.queuedRumorId!;
        final retry = repository.recoverFullSend(rumorId: id).then((
          result,
        ) async {
          final row = await queue.getById(id);
          return (result, row);
        });

        discovery.complete();
        await queue.started.future;
        try {
          expect(
            (await queue.getById(id))?.recipientWrapStatus,
            OutgoingWrapStatus.pending,
          );
          await pumpEventQueue();
        } finally {
          queue.resume.complete();
        }
        final (result, row) = await retry;
        expect(result.success, isFalse);
        expect(row?.recipientWrapStatus, OutgoingWrapStatus.failed);
        expect(row?.selfWrapStatus, OutgoingWrapStatus.failed);
      },
    );
  });
}
