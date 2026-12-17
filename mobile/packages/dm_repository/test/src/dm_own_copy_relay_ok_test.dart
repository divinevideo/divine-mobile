// ABOUTME: #11524 — the sender's own copy of a DM counts as sent only when a
// ABOUTME: relay answers OK true; otherwise its queue row keeps owing it, and
// ABOUTME: a copy no relay accepted is re-sent as the same signed event unless
// ABOUTME: a relay refused it for good.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

/// A database error that quotes its bound values, as SQLite's does: the
/// stored gift wrap travels inside its text.
class _QuotingDatabaseError implements Exception {
  _QuotingDatabaseError(this.parameters);

  final String parameters;

  @override
  String toString() =>
      'SqliteException(5): database is locked, parameters: $parameters';
}

/// A queue whose write of an own copy fails with [_QuotingDatabaseError].
class _UnkeepableOwnCopyDao extends OutgoingDmsDao {
  _UnkeepableOwnCopyDao(super.attachedDatabase);

  @override
  Future<bool> recordUnconfirmedSelfWrap({
    required String id,
    required String wrapJson,
  }) => Future.error(_QuotingDatabaseError(wrapJson));
}

const _ownerKey =
    '5426e5b8b4b0e2a1f5e8d3c7a9b2f4e6d8c0a2b4f6e8d0c2a4b6f8e0d2c4a6b8';
const _peerKey =
    '6a1f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3';
const _secondPeerKey =
    '1f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3c4';

const _poolRelay = 'wss://relay.divine.video';

/// What the relay does with the sender's own copy: accepts it, refuses it for
/// good, refuses it for now, takes it without answering, or is never reached.
enum _OwnCopy { accepted, refused, rateLimited, unanswered, unreached }

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  group('#11524 the own copy needs a relay OK', () {
    final owner = getPublicKey(_ownerKey);
    final peer = getPublicKey(_peerKey);
    final secondPeer = getPublicKey(_secondPeerKey);

    late AppDatabase db;
    late OutgoingDmsDao outgoingDao;
    late _MockNostrClient nostrClient;
    late List<Event> ownCopies;
    late _OwnCopy relay;
    // Recipients whose wrap the relay takes without answering; every other
    // recipient's wrap is accepted.
    late Set<String> silentRecipients;
    late bool offline;

    bool addressedTo(Event event, String pubkey) =>
        event.kind == EventKind.giftWrap &&
        event.tags.any(
          (tag) => tag.length >= 2 && tag[0] == 'p' && tag[1] == pubkey,
        );

    DmRepository buildRepository({
      bool? Function(String owner, String recipient)? isHidden,
      DmRepositoryErrorReporter? errorReporter,
    }) {
      final signer = LocalNostrSigner(_ownerKey);
      return DmRepository(
        nostrClient: nostrClient,
        messageService: NIP17MessageService(
          signer: signer,
          senderPublicKey: owner,
          nostrService: nostrClient,
          sendPolicy: (_) async => DmSendPolicyDecision.allowed,
          isOffline: () async => offline,
        ),
        directMessagesDao: DirectMessagesDao(db),
        conversationsDao: ConversationsDao(db),
        outgoingDmsDao: outgoingDao,
        userPubkey: owner,
        signer: signer,
        isDmRecipientHidden: isHidden,
        errorReporter: errorReporter,
      );
    }

    Event? keptOwnCopy(OutgoingDm row) {
      final json = row.unconfirmedSelfWrapJson;
      if (json == null) return null;
      return Event.fromJson(jsonDecode(json) as Map<String, dynamic>);
    }

    Future<OutgoingDm> rowOf(String id) async =>
        (await outgoingDao.getById(id))!;

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      outgoingDao = OutgoingDmsDao(db);
      nostrClient = _MockNostrClient();
      ownCopies = [];
      relay = _OwnCopy.accepted;
      silentRecipients = {};
      offline = false;

      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelays).thenReturn(const [_poolRelay]);
      when(() => nostrClient.isRelayAllowed(any())).thenReturn(true);
      // Nobody advertises a kind 10050: every wrap goes to the pool.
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
        (_) async =>
            (events: const <Event>[], timedOut: false, noRelays: false),
      );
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
        if (!addressedTo(event, owner)) {
          final silent = silentRecipients.any(
            (pubkey) => addressedTo(event, pubkey),
          );
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: silent ? const [] : const [_poolRelay],
            rejectedBy: const {},
            noResponseFrom: silent ? const [_poolRelay] : const [],
          );
        }
        ownCopies.add(event);
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: relay == _OwnCopy.accepted
              ? const [_poolRelay]
              : const [],
          rejectedBy: switch (relay) {
            _OwnCopy.refused => const {_poolRelay: 'blocked: not here'},
            _OwnCopy.rateLimited => const {
              _poolRelay: 'rate-limited: slow down',
            },
            _ => const <String, String>{},
          },
          noResponseFrom: relay == _OwnCopy.unanswered
              ? const [_poolRelay]
              : const [],
        );
      });
      // A socket takes every frame: that alone must not settle an own copy.
      when(
        () => nostrClient.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer(
        (invocation) async => PublishSuccess(
          event: invocation.positionalArguments.first as Event,
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    group('sendMessage', () {
      test(
        'keeps the row owing its own copy when the relay refuses it',
        () async {
          relay = _OwnCopy.refused;
          final repository = buildRepository();

          final sent = await repository.sendMessage(
            recipientPubkey: peer,
            content: 'own copy refused',
          );

          expect(sent.success, isTrue, reason: 'the recipient has it');
          expect(sent.selfWrapPublished, isFalse);
          final row = await outgoingDao.getById(sent.rumorEventId!);
          expect(row, isNotNull, reason: 'the row is all recoverSelfWrap has');
          expect(row!.recipientWrapStatus, OutgoingWrapStatus.sent);
          expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
          expect(
            row.unconfirmedSelfWrapJson,
            isNull,
            reason:
                'the relay refused it for good, so the retry builds a new copy',
          );
        },
      );

      test('keeps an own copy no relay answered on its row', () async {
        relay = _OwnCopy.unanswered;
        final repository = buildRepository();

        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'own copy unanswered',
        );

        final row = await outgoingDao.getById(sent.rumorEventId!);
        expect(row!.selfWrapStatus, OutgoingWrapStatus.failed);
        expect(keptOwnCopy(row)?.id, ownCopies.single.id);
      });

      test('keeps an own copy the relay refused for a reason a retry can get '
          'past', () async {
        relay = _OwnCopy.rateLimited;
        final repository = buildRepository();

        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'own copy rate limited',
        );

        final row = await rowOf(sent.rumorEventId!);
        expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
        expect(keptOwnCopy(row)?.id, ownCopies.single.id);
      });

      test('reports an own copy it could not keep by the error type '
          'alone', () async {
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
        final reported = <({Object error, String site})>[];
        outgoingDao = _UnkeepableOwnCopyDao(db);
        relay = _OwnCopy.unanswered;
        final repository = buildRepository(
          errorReporter: (error, _, {required site}) =>
              reported.add((error: error, site: site)),
        );

        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'own copy not kept',
        );

        expect(sent.success, isTrue, reason: 'the send stands');
        final copy = ownCopies.single;
        expect(reported, hasLength(1));
        expect(
          reported.single.site,
          DmRepositoryReportableSites.keepUnconfirmedOwnCopy,
        );
        expect(
          reported.single.error,
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'keep own copy failed: _QuotingDatabaseError',
          ),
        );
        final logs = (await LogCaptureService().getAllLogsAsText()).join('\n');
        expect(
          logs,
          contains(
            'Failed to keep the own copy for outgoing_dms row '
            '${sent.rumorEventId}: _QuotingDatabaseError',
          ),
        );
        expect(
          logs,
          isNot(contains(copy.content)),
          reason: 'the stored gift wrap must not reach the logs',
        );
      });

      test('deletes the row once a relay accepts the own copy', () async {
        final repository = buildRepository();

        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'own copy accepted',
        );

        expect(ownCopies, hasLength(1));
        expect(sent.selfWrapPublished, isTrue);
        expect(await outgoingDao.getById(sent.rumorEventId!), isNull);
      });
    });

    group('recoverSelfWrap', () {
      test('sends the kept own copy again, and settles the row once it is '
          'accepted', () async {
        relay = _OwnCopy.unanswered;
        final repository = buildRepository();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'retried own copy',
        );
        final kept = ownCopies.single;

        relay = _OwnCopy.accepted;
        final recovered = await repository.recoverSelfWrap(
          rumorId: sent.rumorEventId!,
        );

        expect(recovered.success, isTrue);
        expect(
          ownCopies.map((event) => event.id),
          [kept.id, kept.id],
          reason: 'a relay may already hold the first copy: send that event',
        );
        expect(await outgoingDao.getById(sent.rumorEventId!), isNull);
      });

      test(
        'builds a new own copy when the kept one no longer parses',
        () async {
          relay = _OwnCopy.unanswered;
          final repository = buildRepository();
          final sent = await repository.sendMessage(
            recipientPubkey: peer,
            content: 'kept copy damaged',
          );
          final kept = ownCopies.single;
          await outgoingDao.recordUnconfirmedSelfWrap(
            id: sent.rumorEventId!,
            wrapJson: '{not json',
          );

          relay = _OwnCopy.accepted;
          final recovered = await repository.recoverSelfWrap(
            rumorId: sent.rumorEventId!,
          );

          expect(recovered.success, isTrue);
          expect(ownCopies, hasLength(2));
          expect(
            ownCopies.last.id,
            isNot(kept.id),
            reason: 'an unreadable kept copy cannot be sent, so build another',
          );
          expect(await outgoingDao.getById(sent.rumorEventId!), isNull);
        },
      );

      test('keeps the row owing its own copy when the relay refuses the '
          'retry too', () async {
        relay = _OwnCopy.refused;
        final repository = buildRepository();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'refused twice',
        );

        final recovered = await repository.recoverSelfWrap(
          rumorId: sent.rumorEventId!,
        );

        expect(recovered.success, isFalse);
        expect(ownCopies, hasLength(2));
        final row = await outgoingDao.getById(sent.rumorEventId!);
        expect(row, isNotNull);
        expect(row!.recipientWrapStatus, OutgoingWrapStatus.sent);
        expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
      });

      test('keeps the own copy through a refusal a retry can get past, and '
          'sends it again', () async {
        relay = _OwnCopy.unanswered;
        final repository = buildRepository();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'own copy rate limited on retry',
        );
        final rowId = sent.rumorEventId!;
        final kept = ownCopies.single;

        relay = _OwnCopy.rateLimited;
        final limited = await repository.recoverSelfWrap(rumorId: rowId);
        expect(limited.success, isFalse);
        expect(keptOwnCopy(await rowOf(rowId))?.id, kept.id);

        relay = _OwnCopy.accepted;
        final recovered = await repository.recoverSelfWrap(rumorId: rowId);

        expect(recovered.success, isTrue);
        expect(ownCopies.map((event) => event.id), [kept.id, kept.id, kept.id]);
      });

      test('keeps the copy an attempt that reached no relay built, and sends '
          'that one next', () async {
        relay = _OwnCopy.refused;
        final repository = buildRepository();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'own copy reached nothing',
        );
        final rowId = sent.rumorEventId!;
        expect(keptOwnCopy(await rowOf(rowId)), isNull);

        relay = _OwnCopy.unreached;
        final unreached = await repository.recoverSelfWrap(rumorId: rowId);
        expect(unreached.reachedNoRelay, isTrue);

        relay = _OwnCopy.accepted;
        final recovered = await repository.recoverSelfWrap(rumorId: rowId);

        expect(recovered.success, isTrue);
        expect(ownCopies, hasLength(3));
        expect(
          ownCopies.last.id,
          ownCopies[1].id,
          reason: 'it never left the device, so no signer is asked for another',
        );
      });

      test('keeps the own copy through a retry that reached no relay, and '
          'sends it again', () async {
        relay = _OwnCopy.unanswered;
        final repository = buildRepository();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'own copy retried offline',
        );
        final rowId = sent.rumorEventId!;
        final kept = ownCopies.single;

        offline = true;
        final offlineRetry = await repository.recoverSelfWrap(rumorId: rowId);
        expect(offlineRetry.reachedNoRelay, isTrue);
        expect(keptOwnCopy(await rowOf(rowId))?.id, kept.id);

        offline = false;
        relay = _OwnCopy.accepted;
        final recovered = await repository.recoverSelfWrap(rumorId: rowId);

        expect(recovered.success, isTrue);
        expect(ownCopies.map((event) => event.id), [kept.id, kept.id]);
      });

      test('builds a new own copy once a relay refused the kept one for '
          'good', () async {
        relay = _OwnCopy.unanswered;
        final repository = buildRepository();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'kept copy refused for good',
        );
        final rowId = sent.rumorEventId!;
        final kept = ownCopies.single;

        relay = _OwnCopy.refused;
        final refused = await repository.recoverSelfWrap(rumorId: rowId);
        expect(refused.success, isFalse);
        expect(
          keptOwnCopy(await rowOf(rowId)),
          isNull,
          reason: 'that relay would refuse the same event again',
        );

        relay = _OwnCopy.accepted;
        final recovered = await repository.recoverSelfWrap(rumorId: rowId);

        expect(recovered.success, isTrue);
        final ids = ownCopies.map((event) => event.id).toList();
        expect(ids, hasLength(3));
        expect(ids.take(2), [kept.id, kept.id]);
        expect(ids.last, isNot(kept.id));
      });

      test('logs a kept copy it cannot read by the error type alone', () async {
        relay = _OwnCopy.unanswered;
        final repository = buildRepository();
        final sent = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'kept copy cut short',
        );
        final rowId = sent.rumorEventId!;
        final stored = (await rowOf(rowId)).unconfirmedSelfWrapJson!;
        // A JSON parse error quotes the text around where it stopped.
        await outgoingDao.recordUnconfirmedSelfWrap(
          id: rowId,
          wrapJson: stored.substring(0, stored.length - 1),
        );
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);

        relay = _OwnCopy.accepted;
        final recovered = await repository.recoverSelfWrap(rumorId: rowId);

        expect(recovered.success, isTrue);
        expect(
          LogCaptureService().getRecentLogs().map((entry) => entry.message),
          contains(
            'Ignoring the unreadable own copy kept for queued DM $rowId: '
            'FormatException',
          ),
        );
      });
    });

    group('withheld own copy (#8353)', () {
      Future<String> withheldSend(DmRepository repository) async {
        final queued = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'to someone hidden',
        );
        final rowId = queued.queuedRumorId!;
        expect(
          (await outgoingDao.getById(rowId))!.recipientWrapStatus,
          OutgoingWrapStatus.withheld,
          reason: 'precondition: nothing went to the hidden recipient',
        );
        return rowId;
      }

      test(
        'stays owed, and out of history, while no relay accepts it',
        () async {
          final repository = buildRepository(
            isHidden: (_, recipient) => recipient == peer,
          );
          final rowId = await withheldSend(repository);

          relay = _OwnCopy.refused;
          final recovered = await repository.recoverSelfWrap(rumorId: rowId);

          expect(recovered.success, isFalse);
          final row = await outgoingDao.getById(rowId);
          expect(row!.recipientWrapStatus, OutgoingWrapStatus.withheld);
          expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
          expect(
            await DirectMessagesDao(
              db,
            ).getMessageById(rowId, ownerPubkey: owner),
            isNull,
            reason: 'the message joins history when its own copy lands',
          );
        },
      );

      test('keeps an own copy no relay answered on the withheld row', () async {
        final repository = buildRepository(
          isHidden: (_, recipient) => recipient == peer,
        );
        final rowId = await withheldSend(repository);

        relay = _OwnCopy.unanswered;
        final recovered = await repository.recoverSelfWrap(rumorId: rowId);

        expect(recovered.success, isFalse);
        final row = await outgoingDao.getById(rowId);
        expect(row!.selfWrapStatus, OutgoingWrapStatus.failed);
        expect(keptOwnCopy(row)?.id, ownCopies.single.id);
      });
    });

    group('group send (#10016)', () {
      test('keeps every member row owing the one own copy when the relay '
          'refuses it', () async {
        relay = _OwnCopy.refused;
        final repository = buildRepository();

        final results = await repository.sendGroupMessage(
          recipientPubkeys: [peer, secondPeer],
          content: 'group own copy refused',
        );

        expect(results.every((result) => result.success), isTrue);
        expect(ownCopies, hasLength(1), reason: 'one copy per group send');
        final rows = await outgoingDao.getAllForOwner(owner);
        expect(rows, hasLength(2));
        for (final row in rows) {
          expect(row.recipientWrapStatus, OutgoingWrapStatus.sent);
          expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
        }
      });

      test(
        "keeps an own copy no relay answered on the members' rows",
        () async {
          relay = _OwnCopy.unanswered;
          final repository = buildRepository();

          final results = await repository.sendGroupMessage(
            recipientPubkeys: [peer, secondPeer],
            content: 'group own copy unanswered',
          );

          expect(results.every((result) => result.success), isTrue);

          final rows = await outgoingDao.getAllForOwner(owner);
          expect(rows, hasLength(2));
          for (final row in rows) {
            expect(keptOwnCopy(row)?.id, ownCopies.single.id);
          }
        },
      );

      test('a member replay sends the copy the batch kept rather than a new '
          'one', () async {
        silentRecipients = {secondPeer};
        relay = _OwnCopy.unanswered;
        final repository = buildRepository();
        final sent = await repository.sendGroupMessage(
          recipientPubkeys: [peer, secondPeer],
          content: 'group own copy kept for the replay',
        );
        expect(sent.map((result) => result.success), [true, false]);
        final kept = ownCopies.single;
        final waiting = (await outgoingDao.getAllForOwner(
          owner,
        )).singleWhere((row) => row.recipientPubkey == secondPeer);
        expect(waiting.recipientWrapStatus, OutgoingWrapStatus.pending);
        expect(waiting.selfWrapStatus, OutgoingWrapStatus.pending);
        expect(keptOwnCopy(waiting)?.id, kept.id);

        silentRecipients = {};
        relay = _OwnCopy.accepted;
        final replayed = await repository.recoverFullSend(rumorId: waiting.id);

        expect(replayed.success, isTrue);
        expect(
          ownCopies.map((event) => event.id),
          [kept.id, kept.id],
          reason: 'a relay may already hold the batch copy: send that event',
        );
      });
    });
  });
}
