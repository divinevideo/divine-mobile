// ABOUTME: Outgoing 1:1 rumors carry the sender's private push ticket, group
// ABOUTME: rumors carry none, and decrypted rumors store their tickets.

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show DmFileMetadata, NIP17SendResult;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/nip44/nip44_v2.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import 'support/live_dm_reads.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    stubQuietLiveDeletions(this);
  }
}

class _MockMessageService extends Mock implements NIP17MessageService {}

/// An operational ticket-store failure, as a busy or full database raises.
class _StoreFailure implements Exception {
  const _StoreFailure();
}

/// An operational failure whose text quotes [ticket], as a database error
/// quotes the values it bound.
class _StoreFailureQuoting implements Exception {
  const _StoreFailureQuoting(this.ticket);

  final String ticket;

  @override
  String toString() => 'constraint failed on $ticket';
}

/// A real ticket store whose next call named [failOn] throws, by default a
/// [_StoreFailure]. A read is named with its direction, as in
/// `newestTicketForService.issued`.
class _FlakyTicketsDao extends DmPushTicketsDao {
  _FlakyTicketsDao(super.attachedDatabase);

  String? failOn;
  Never Function() fail = () => throw const _StoreFailure();

  void _failIfArmed(String call) {
    if (call != failOn) return;
    failOn = null;
    fail();
  }

  @override
  Future<String?> newestTicketForService({
    required String ownerPubkey,
    required String peerPubkey,
    required DmPushTicketDirection direction,
    required String? notifyUrl,
  }) {
    _failIfArmed('newestTicketForService.${direction.name}');
    return super.newestTicketForService(
      ownerPubkey: ownerPubkey,
      peerPubkey: peerPubkey,
      direction: direction,
      notifyUrl: notifyUrl,
    );
  }

  @override
  Future<List<DmPushTicketHandoffRow>> handoffsFor(String ownerPubkey) {
    _failIfArmed('handoffsFor');
    return super.handoffsFor(ownerPubkey);
  }

  @override
  Future<void> deferRevocationCheck({
    required String ownerPubkey,
    required String peerPubkey,
    required int since,
  }) {
    _failIfArmed('deferRevocationCheck');
    return super.deferRevocationCheck(
      ownerPubkey: ownerPubkey,
      peerPubkey: peerPubkey,
      since: since,
    );
  }

  @override
  Future<bool> store({
    required String ownerPubkey,
    required String peerPubkey,
    required DmPushTicketDirection direction,
    required String ticket,
    required int updatedAt,
    String? notifyUrl,
    String Function(String ticket)? hashPruned,
    bool locallyMinted = false,
    int? rumorCreatedAt,
  }) {
    _failIfArmed('store');
    return super.store(
      ownerPubkey: ownerPubkey,
      peerPubkey: peerPubkey,
      direction: direction,
      ticket: ticket,
      updatedAt: updatedAt,
      notifyUrl: notifyUrl,
      hashPruned: hashPruned,
      locallyMinted: locallyMinted,
      rumorCreatedAt: rumorCreatedAt,
    );
  }

  @override
  Future<void> revoke({
    required String ownerPubkey,
    required Map<String, String> tickets,
    required int revokedAt,
    Set<String> revokedHashes = const {},
  }) {
    _failIfArmed('revoke');
    return super.revoke(
      ownerPubkey: ownerPubkey,
      tickets: tickets,
      revokedAt: revokedAt,
      revokedHashes: revokedHashes,
    );
  }
}

/// Pauses the self-copy before its first transaction acquires the database.
class _PausedTicketDao extends DmPushTicketsDao {
  _PausedTicketDao(super.attachedDatabase);

  final waiting = Completer<void>();
  final resume = Completer<void>();

  @override
  Future<T> transaction<T>(
    Future<T> Function() action, {
    bool requireNew = false,
  }) async {
    if (!waiting.isCompleted) {
      waiting.complete();
      await resume.future;
    }
    return super.transaction(action, requireNew: requireNew);
  }
}

/// A relay that hands its stored events over each time the app subscribes.
class _Relay {
  _Relay(this.stored);

  final List<Event> stored;
  final StreamController<Event> controller =
      StreamController<Event>.broadcast();
  void Function(StoredEventsEnd)? onEnd;

  void deliverStored() {
    stored.forEach(controller.add);
    onEnd?.call(StoredEventsEnd(deliveredEventCount: stored.length));
  }
}

// Throwaway test-only keys; they sign nothing outside this file.
final String _ownerSecret = '1' * 64;
final String _peerSecret = '3' * 64;
final String _forgerSecret = '4' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _peer = getPublicKey(_peerSecret);
final String _forger = getPublicKey(_forgerSecret);
final String _ticket = '7' * 64;

const _settleTimeout = Duration(seconds: 20);

const _storedSql = '''
SELECT EXISTS (SELECT 1 FROM direct_messages WHERE gift_wrap_id = ?1)
  OR EXISTS (SELECT 1 FROM processed_gift_wraps WHERE gift_wrap_id = ?1)
  AS stored
''';

/// [_storedSql], or back on the retry queue.
const _storedOrQueuedSql = '''
SELECT EXISTS (SELECT 1 FROM direct_messages WHERE gift_wrap_id = ?1)
  OR EXISTS (SELECT 1 FROM processed_gift_wraps WHERE gift_wrap_id = ?1)
  OR EXISTS (SELECT 1 FROM pending_gift_wraps WHERE gift_wrap_id = ?1)
  AS stored
''';

int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

/// A real NIP-59 gift wrap to the owner. The seal is signed by [sealSecret];
/// the rumor inside claims [claimedAuthor], which defaults to the seal's.
Future<Event> _wrap({
  required String sealSecret,
  required int kind,
  required List<List<String>> tags,
  String content = 'hello',
  String? claimedAuthor,
}) async {
  final sealAuthor = getPublicKey(sealSecret);
  final wire = _now() - 3600;
  final rumor = Event(
    claimedAuthor ?? sealAuthor,
    kind,
    tags,
    content,
    createdAt: wire,
  );
  final seal = Event(
    sealAuthor,
    EventKind.sealEventKind,
    [],
    await NIP44V2.encrypt(
      jsonEncode(rumor.toJson()..remove('sig')),
      NIP44V2.shareSecret(sealSecret, _owner),
    ),
    createdAt: wire,
  )..sign(sealSecret);
  final ephemeral = generatePrivateKey();
  return Event(
    getPublicKey(ephemeral),
    EventKind.giftWrap,
    [
      ['p', _owner],
    ],
    await NIP44V2.encrypt(
      jsonEncode(seal.toJson()),
      NIP44V2.shareSecret(ephemeral, _owner),
    ),
    createdAt: wire,
  )..sign(ephemeral);
}

void main() {
  late AppDatabase db;
  late _FlakyTicketsDao ticketsDao;
  late DmPushTickets tickets;
  late bool alertsOn;
  late Set<String> followed;
  late bool followKnown;
  late List<({Object error, String site})> reported;

  void report(Object error, StackTrace stackTrace, {required String site}) =>
      reported.add((error: error, site: site));

  /// The captured log entry whose message starts with [prefix].
  LogEntry loggedFailure(String prefix) => LogCaptureService()
      .getRecentLogs()
      .singleWhere((entry) => entry.message.startsWith(prefix));

  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(Event(_owner, 1, const [], ''));
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  DmPushTickets ticketService(DmPushTicketsDao dao) => DmPushTickets(
    notifyUrl: Uri.parse('https://relay.example.com/notify'),
    dao: dao,
    conversationsDao: db.conversationsDao,
    outgoingDmsDao: db.outgoingDmsDao,
    hiddenPeers: (_) => const {},
    follows: (_, peer) => followKnown ? followed.contains(peer) : null,
    settledFollows: (_, peer) => followKnown ? followed.contains(peer) : null,
    mayIssue: (_) async => alertsOn,
  );

  setUp(() {
    db = AppDatabase.test(NativeDatabase.memory());
    ticketsDao = _FlakyTicketsDao(db);
    alertsOn = true;
    followed = {};
    reported = [];
    followKnown = true;
    tickets = ticketService(ticketsDao);
  });

  tearDown(() async {
    await db.close();
  });

  group(DmRepository, () {
    group('outgoing push tickets', () {
      late _MockMessageService messageService;
      late DmRepository repository;

      setUp(() {
        final client = _MockNostrClient();
        when(() => client.connectedRelayCount).thenReturn(1);
        when(() => client.configuredRelayCount).thenReturn(1);
        messageService = _MockMessageService();
        when(
          () => messageService.canSendTo(any()),
        ).thenAnswer((_) async => true);
        when(
          () => messageService.buildRumor(
            recipientPubkey: any(named: 'recipientPubkey'),
            content: any(named: 'content'),
            createdAt: any(named: 'createdAt'),
            additionalTags: any(named: 'additionalTags'),
          ),
        ).thenAnswer((invocation) {
          final named = invocation.namedArguments;
          return Event(
            _owner,
            EventKind.privateDirectMessage,
            [
              ['p', named[#recipientPubkey] as String],
              ...named[#additionalTags] as List<List<String>>,
            ],
            named[#content] as String,
            createdAt: named[#createdAt] as int?,
          );
        });
        repository = DmRepository(
          nostrClient: client,
          messageService: messageService,
          directMessagesDao: DirectMessagesDao(db),
          conversationsDao: ConversationsDao(db),
          outgoingDmsDao: OutgoingDmsDao(db),
          userPubkey: _owner,
          signer: LocalNostrSigner(_ownerSecret),
          pushTickets: tickets,
          errorReporter: report,
        );
      });

      test('a 1:1 rumor carries the ticket issued to its recipient', () async {
        final result = await repository.enqueueSend(
          recipientPubkey: _peer,
          content: 'hi',
        );

        final row = await OutgoingDmsDao(db).getById(result.queuedRumorId!);
        final rumor = Event.fromJson(
          jsonDecode(row!.rumorEventJson) as Map<String, dynamic>,
        );
        final issued = await tickets.ticketFor(_owner, _peer);
        expect(issued, isNotNull);
        expect(
          rumor.tags,
          contains(
            equals([
              'dm_push_ticket',
              issued,
              'https://relay.example.com/notify',
            ]),
          ),
        );
      });

      test(
        'a revoked grant still syncs the delivered rumor to the sender',
        () async {
          final queued = await repository.enqueueSend(
            recipientPubkey: _peer,
            content: 'delivered message',
          );
          final id = queued.queuedRumorId!;
          final dao = db.outgoingDmsDao;
          final issued = (await tickets.ticketFor(_owner, _peer))!;
          await dao.markRecipientWrapStatus(
            id: id,
            status: OutgoingWrapStatus.sent,
          );
          await dao.markSelfWrapStatus(
            id: id,
            status: OutgoingWrapStatus.failed,
          );
          final before = (await dao.getById(id))!;
          await db.dmPushTicketsDao.revoke(
            ownerPubkey: _owner,
            tickets: {issued: DmPushTickets.hashOf(issued)},
            revokedAt: _now(),
          );

          alertsOn = false;
          clearInteractions(messageService);
          when(
            () => messageService.publishSelfWrap(
              rumorEvent: any(named: 'rumorEvent'),
              targetRelays: any(named: 'targetRelays'),
              sessionRefusal: any(named: 'sessionRefusal'),
            ),
          ).thenAnswer(
            (_) async => NIP17SendResult.success(
              rumorEventId: id,
              messageEventId: id,
              recipientPubkey: _owner,
            ),
          );

          final result = await repository.recoverSelfWrap(rumorId: id);

          expect(result.success, isTrue);
          final copy =
              verify(
                    () => messageService.publishSelfWrap(
                      rumorEvent: captureAny(named: 'rumorEvent'),
                      targetRelays: any(named: 'targetRelays'),
                      sessionRefusal: any(named: 'sessionRefusal'),
                    ),
                  ).captured.single
                  as Event;
          expect(copy.id, id);
          expect(DmPushTickets.ticketIn(copy) == issued, isTrue);
          expect(jsonEncode(copy.toJson()) == before.rumorEventJson, isTrue);
          verifyNoMoreInteractions(messageService);
          expect(await dao.getById(id), isNull);
        },
      );

      test('an idempotent send carries no ticket, so a replay after a newer '
          'ticket rebuilds the same rumor', () async {
        Future<String> enqueue() async {
          final result = await repository.enqueueSend(
            recipientPubkey: _peer,
            content: 'report',
            idempotencyKey: 'a' * 32,
            createdAt: 1700000000,
          );
          return result.queuedRumorId!;
        }

        final first = await enqueue();
        await db.dmPushTicketsDao.store(
          ownerPubkey: _owner,
          peerPubkey: _peer,
          direction: DmPushTicketDirection.issued,
          notifyUrl: 'https://relay.example.com/notify',
          ticket: _ticket,
          updatedAt: _now(),
        );
        // The ticket a non-idempotent send would now carry.
        expect(await tickets.ticketFor(_owner, _peer), equals(_ticket));
        final replay = await enqueue();

        expect(replay, equals(first));
        final row = await OutgoingDmsDao(db).getById(replay);
        final rumor = Event.fromJson(
          jsonDecode(row!.rumorEventJson) as Map<String, dynamic>,
        );
        expect(
          rumor.tags.map((tag) => tag.first),
          isNot(contains('dm_push_ticket')),
        );
      });

      test('a group rumor carries no ticket', () async {
        when(
          () => messageService.buildGroupRumor(
            recipientPubkeys: any(named: 'recipientPubkeys'),
            content: any(named: 'content'),
            additionalTags: any(named: 'additionalTags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer(
          // Oversized, so the send stops right after building the rumor.
          (_) => Event(
            _owner,
            EventKind.privateDirectMessage,
            const [],
            'x' * (maxDmRumorBytes + 1),
          ),
        );

        final results = await repository.sendGroupMessage(
          recipientPubkeys: [_peer, _forger],
          content: 'hi all',
        );
        expect(results.every((result) => result.tooLong), isTrue);

        final tags =
            verify(
                  () => messageService.buildGroupRumor(
                    recipientPubkeys: any(named: 'recipientPubkeys'),
                    content: any(named: 'content'),
                    additionalTags: captureAny(named: 'additionalTags'),
                    createdAt: any(named: 'createdAt'),
                  ),
                ).captured.single
                as List<List<String>>;
        expect(tags, isNotEmpty);
        expect(tags.map((tag) => tag.first), isNot(contains('dm_push_ticket')));
        expect(
          await db.dmPushTicketsDao.ticketsFor(
            ownerPubkey: _owner,
            direction: DmPushTicketDirection.issued,
          ),
          isEmpty,
        );
      });

      group('when the ticket cannot be read', () {
        setUp(() async {
          await db.dmPushTicketsDao.store(
            ownerPubkey: _owner,
            peerPubkey: _peer,
            direction: DmPushTicketDirection.issued,
            notifyUrl: 'https://relay.example.com/notify',
            ticket: _ticket,
            updatedAt: _now(),
          );
          await LogCaptureService().clearAllLogs();
          addTearDown(LogCaptureService().clearAllLogs);
          ticketsDao.failOn = 'newestTicketForService.issued';
        });

        Future<List<String>> queuedTagNames() async {
          final result = await repository.enqueueSend(
            recipientPubkey: _peer,
            content: 'hi',
          );
          final row = await OutgoingDmsDao(db).getById(result.queuedRumorId!);
          return Event.fromJson(
            jsonDecode(row!.rumorEventJson) as Map<String, dynamic>,
          ).tags.map((tag) => tag.first).toList();
        }

        test('the message is queued without a ticket, and a programming '
            'error is reported as a bare type', () async {
          ticketsDao.fail = () => throw StateError('corrupt row $_ticket');

          final tagNames = await queuedTagNames();

          expect(tagNames, contains('p'));
          expect(tagNames, isNot(contains('dm_push_ticket')));
          expect(reported, hasLength(1));
          expect(
            reported.single.site,
            equals(
              DmRepositoryReportableSites.pushTicketIssueUnexpectedFailure,
            ),
          );
          expect(reported.single.error, isA<StateError>());
          expect(
            reported.single.error.toString(),
            allOf(contains('StateError'), isNot(contains(_ticket))),
          );
        });

        test('an ordinary failure is logged with its stack trace, never its '
            'text, and is not reported', () async {
          ticketsDao.fail = () => throw _StoreFailureQuoting(_ticket);

          final tagNames = await queuedTagNames();

          expect(tagNames, isNot(contains('dm_push_ticket')));
          expect(reported, isEmpty);
          final entry = loggedFailure('Could not issue a DM push ticket');
          expect(entry.message, contains('_StoreFailureQuoting'));
          expect(entry.stackTrace, isNotNull);
          expect(
            (await LogCaptureService().getAllLogsAsText()).join('\n'),
            isNot(contains(_ticket)),
          );
        });
      });
    });

    group('ticket issuance', () {
      late _MockMessageService messageService;
      late DmRepository repository;
      late bool handoffsOn;

      setUp(() {
        handoffsOn = false;
        final client = _MockNostrClient();
        when(() => client.connectedRelayCount).thenReturn(1);
        when(() => client.configuredRelayCount).thenReturn(1);
        messageService = _MockMessageService();
        when(
          () => messageService.canSendTo(any()),
        ).thenAnswer((_) async => true);
        when(
          () => messageService.buildRumor(
            recipientPubkey: any(named: 'recipientPubkey'),
            content: any(named: 'content'),
            createdAt: any(named: 'createdAt'),
            additionalTags: any(named: 'additionalTags'),
          ),
        ).thenAnswer((invocation) {
          final named = invocation.namedArguments;
          return Event(
            _owner,
            EventKind.privateDirectMessage,
            [
              ['p', named[#recipientPubkey] as String],
              ...named[#additionalTags] as List<List<String>>,
            ],
            named[#content] as String,
            createdAt: named[#createdAt] as int?,
          );
        });
        repository = DmRepository(
          nostrClient: client,
          messageService: messageService,
          directMessagesDao: DirectMessagesDao(db),
          conversationsDao: ConversationsDao(db),
          outgoingDmsDao: OutgoingDmsDao(db),
          userPubkey: _owner,
          signer: LocalNostrSigner(_ownerSecret),
          pushTickets: tickets,
          errorReporter: report,
          ticketHandoffsEnabled: () => handoffsOn,
        );
      });

      Future<List<List<String>>> queuedTags(String recipient) async {
        final result = await repository.enqueueSend(
          recipientPubkey: recipient,
          content: 'hi',
        );
        final row = await OutgoingDmsDao(db).getById(result.queuedRumorId!);
        return Event.fromJson(
          jsonDecode(row!.rumorEventJson) as Map<String, dynamic>,
        ).tags;
      }

      // A confirmed send stores the conversation as one the owner sent in;
      // a queued send alone stores none.
      Future<void> confirmedConversationWith(String peer) =>
          ConversationsDao(db).upsertConversation(
            id: DmRepository.computeConversationId([_owner, peer]),
            participantPubkeys: jsonEncode([_owner, peer]),
            isGroup: false,
            createdAt: _now(),
            currentUserHasSent: true,
            ownerPubkey: _owner,
          );

      Future<List<DmPushTicketRow>> issued() => db.dmPushTicketsDao.ticketsFor(
        ownerPubkey: _owner,
        direction: DmPushTicketDirection.issued,
      );

      test('a first message to a stranger carries a ticket, and sending it '
          'makes them someone who qualifies', () async {
        final tags = await queuedTags(_peer);

        final ticket = (await issued()).single.ticket;
        expect(
          tags,
          contains(
            equals([
              'dm_push_ticket',
              ticket,
              'https://relay.example.com/notify',
            ]),
          ),
        );
        expect(await tickets.qualifies(_owner, _peer), isTrue);
        await tickets.revokeUnlessQualified(_owner, _peer);
        expect(await db.dmPushTicketsDao.revokedHashes(_owner), isEmpty);
      });

      test('a message to yourself carries no ticket', () async {
        final tags = await queuedTags(_owner);

        expect(tags.map((tag) => tag.first), isNot(contains('dm_push_ticket')));
        expect(await issued(), isEmpty);
      });

      test('nothing is attached while DM alerts are off', () async {
        alertsOn = false;

        final tags = await queuedTags(_peer);

        expect(tags.map((tag) => tag.first), isNot(contains('dm_push_ticket')));
        expect(await issued(), isEmpty);
      });

      test('removing the conversation with a peer the account does not follow '
          'revokes their ticket, and a followed peer keeps theirs', () async {
        await queuedTags(_peer);
        await queuedTags(_forger);
        await confirmedConversationWith(_peer);
        await confirmedConversationWith(_forger);
        final rows = await issued();
        final peerTicket = rows.singleWhere((r) => r.peerPubkey == _peer);
        final forgerTicket = rows.singleWhere((r) => r.peerPubkey == _forger);
        followed = {_forger};

        await repository.removeConversations([
          DmRepository.computeConversationId([_owner, _peer]),
          DmRepository.computeConversationId([_owner, _forger]),
        ]);

        expect(
          (await issued()).map((row) => row.ticket),
          equals([forgerTicket.ticket]),
        );
        expect(
          await db.dmPushTicketsDao.revokedHashes(_owner),
          equals({DmPushTickets.hashOf(peerTicket.ticket)}),
        );
        // Both checks were made, so neither waits for a recheck.
        expect(
          await db.dmPushTicketsDao.deferredRevocationChecks(_owner),
          isEmpty,
        );
      });

      test(
        'a failed revocation journal rolls the conversation removal back',
        () async {
          await queuedTags(_peer);
          await confirmedConversationWith(_peer);
          final conversationId = DmRepository.computeConversationId([
            _owner,
            _peer,
          ]);
          await db.customStatement(
            'CREATE TRIGGER fail_ticket_journal BEFORE INSERT ON '
            'dm_push_ticket_handoffs '
            "BEGIN SELECT RAISE(FAIL, 'injected journal failure'); END",
          );

          await expectLater(
            repository.removeConversation(conversationId),
            throwsA(isA<Exception>()),
          );

          expect(
            await db.conversationsDao.getConversation(
              conversationId,
              ownerPubkey: _owner,
            ),
            isNotNull,
          );
          expect(await issued(), hasLength(1));
          expect(
            await db.dmPushTicketsDao.deferredRevocationChecks(_owner),
            isEmpty,
          );
          await db.customStatement('DROP TRIGGER fail_ticket_journal');
        },
      );

      for (final bulk in [false, true]) {
        test(
          'removal journals revocation before a failed '
          '${bulk ? 'bulk' : 'single'} cleanup',
          () async {
            await queuedTags(_peer);
            await confirmedConversationWith(_peer);
            final hash = DmPushTickets.hashOf((await issued()).single.ticket);
            await db.customStatement(
              'CREATE TRIGGER fail_ticket_revoke BEFORE INSERT ON '
              'dm_push_ticket_revocations '
              "BEGIN SELECT RAISE(FAIL, 'injected storage failure'); END",
            );
            final conversationId = DmRepository.computeConversationId([
              _owner,
              _peer,
            ]);

            if (bulk) {
              await repository.removeConversations([conversationId]);
            } else {
              await repository.removeConversation(conversationId);
            }

            expect(
              await db.conversationsDao.getConversation(
                conversationId,
                ownerPubkey: _owner,
              ),
              isNull,
            );
            expect(await issued(), hasLength(1));
            expect(await db.dmPushTicketsDao.deferredRevocationChecks(_owner), [
              _peer,
            ]);
            await db.customStatement('DROP TRIGGER fail_ticket_revoke');
            // A fresh service drains the committed journal after restart.
            final restarted = DmPushTickets(
              notifyUrl: Uri.parse('https://relay.example.com/notify'),
              dao: db.dmPushTicketsDao,
              conversationsDao: db.conversationsDao,
              outgoingDmsDao: db.outgoingDmsDao,
              hiddenPeers: (_) => const {},
              follows: (_, peer) => followed.contains(peer),
              settledFollows: (_, peer) => followed.contains(peer),
              mayIssue: (_) async => alertsOn,
            );
            await restarted.recheckDeferredRevocations(_owner);
            expect(await issued(), isEmpty);
            expect(await db.dmPushTicketsDao.revokedHashes(_owner), {hash});
            expect(
              await db.dmPushTicketsDao.deferredRevocationChecks(_owner),
              isEmpty,
            );
          },
        );
      }

      test('removing one conversation revokes the same way', () async {
        await queuedTags(_peer);
        await confirmedConversationWith(_peer);

        await repository.removeConversation(
          DmRepository.computeConversationId([_owner, _peer]),
        );

        expect(await issued(), isEmpty);
        expect(await db.dmPushTicketsDao.revokedHashes(_owner), hasLength(1));
      });

      group('when the revocation after a removal fails', () {
        final removals = {
          'removeConversation': (String id) async {
            await repository.removeConversation(id);
          },
          'removeConversations': (String id) async {
            await repository.removeConversations([id]);
          },
        };

        for (final MapEntry(key: name, value: remove) in removals.entries) {
          test('$name leaves the check for the next recheck to make', () async {
            await queuedTags(_peer);
            await confirmedConversationWith(_peer);
            final ticket = (await issued()).single.ticket;
            ticketsDao.failOn = 'revoke';

            await remove(DmRepository.computeConversationId([_owner, _peer]));

            expect(await db.select(db.conversations).get(), isEmpty);
            expect((await issued()).map((row) => row.ticket), equals([ticket]));

            await tickets.recheckDeferredRevocations(_owner);

            expect(await issued(), isEmpty);
            expect(
              await db.dmPushTicketsDao.revokedHashes(_owner),
              equals({DmPushTickets.hashOf(ticket)}),
            );
            expect(
              await db.dmPushTicketsDao.deferredRevocationChecks(_owner),
              isEmpty,
            );
          });
        }

        test('a programming error is reported as a bare type, and the '
            'removal stands', () async {
          await queuedTags(_peer);
          await confirmedConversationWith(_peer);
          final ticket = (await issued()).single.ticket;
          ticketsDao
            ..failOn = 'revoke'
            ..fail = () => throw StateError('constraint failed on $ticket');

          final outcome = await repository.removeConversation(
            DmRepository.computeConversationId([_owner, _peer]),
          );

          expect(outcome, equals(ConversationRemovalOutcome.removed));
          expect(await db.select(db.conversations).get(), isEmpty);
          expect(reported, hasLength(1));
          expect(
            reported.single.site,
            equals(
              DmRepositoryReportableSites.pushTicketRevocationUnexpectedFailure,
            ),
          );
          expect(reported.single.error.toString(), isNot(contains(ticket)));
        });
      });

      test(
        'a failed journal write leaves the conversation for a removal retry',
        () async {
          await queuedTags(_peer);
          await confirmedConversationWith(_peer);
          ticketsDao.failOn = 'deferRevocationCheck';
          final conversationId = DmRepository.computeConversationId([
            _owner,
            _peer,
          ]);
          final ticket = (await issued()).single.ticket;

          await expectLater(
            repository.removeConversation(conversationId),
            throwsA(isA<Exception>()),
          );

          expect(
            await db.conversationsDao.getConversation(
              conversationId,
              ownerPubkey: _owner,
            ),
            isNotNull,
          );
          expect((await issued()).single.ticket, ticket);
          expect(
            await db.dmPushTicketsDao.deferredRevocationChecks(_owner),
            isEmpty,
          );

          final outcome = await repository.removeConversation(conversationId);
          expect(outcome, equals(ConversationRemovalOutcome.removed));
          expect(await db.select(db.conversations).get(), isEmpty);
          expect(await issued(), isEmpty);
          expect(await db.dmPushTicketsDao.revokedHashes(_owner), hasLength(1));
        },
      );

      test('a programming error in a handoff run is reported as a bare '
          'type', () async {
        await confirmedConversationWith(_peer);
        handoffsOn = true;
        ticketsDao
          ..failOn = 'handoffsFor'
          ..fail = () => throw StateError('handoff rows unreadable');

        expect(await repository.handOffTickets(_owner), isZero);

        expect(reported, hasLength(1));
        expect(
          reported.single.site,
          equals(
            DmRepositoryReportableSites.pushTicketHandoffUnexpectedFailure,
          ),
        );
        expect(reported.single.error, isA<StateError>());
      });

      group('a queued 1:1 rumor that no longer parses', () {
        late String rumorId;
        late String truncatedJson;

        setUp(() async {
          await LogCaptureService().clearAllLogs();
          addTearDown(LogCaptureService().clearAllLogs);
          final rumor = Event(_owner, EventKind.privateDirectMessage, [
            ['p', _peer],
            ['dm_push_ticket', _ticket],
          ], 'hi');
          final json = jsonEncode(rumor.toJson());
          rumorId = rumor.id;
          // Cut short just after the ticket: the parse error quotes the last
          // 75 characters, which hold the ticket but not its whole tag name.
          truncatedJson = json.substring(
            0,
            json.indexOf(_ticket) + _ticket.length + 1,
          );
        });

        Future<void> queue({required OutgoingWrapStatus recipientWrap}) =>
            OutgoingDmsDao(db).enqueue(
              OutgoingDm(
                id: rumorId,
                conversationId: DmRepository.computeConversationId([
                  _owner,
                  _peer,
                ]),
                recipientPubkey: _peer,
                content: 'hi',
                createdAt: _now(),
                rumorEventJson: truncatedJson,
                recipientWrapStatus: recipientWrap,
                selfWrapStatus: OutgoingWrapStatus.failed,
                queuedAt: DateTime.now(),
                ownerPubkey: _owner,
              ),
            );

        Future<String> capturedLogs() async =>
            (await LogCaptureService().getAllLogsAsText()).join('\n');

        test('fails with a parse error that quotes the ticket past the log '
            'redaction', () {
          // The error itself must leak the ticket, or the tests below prove
          // nothing.
          expect(
            () => jsonDecode(truncatedJson),
            throwsA(
              isA<FormatException>().having(
                (error) => redactLogSecrets('$error'),
                'redacted text',
                contains(_ticket),
              ),
            ),
          );
        });

        test(
          'a full-send recovery logs and keeps only the error type',
          () async {
            await queue(recipientWrap: OutgoingWrapStatus.failed);

            final result = await repository.recoverFullSend(rumorId: rumorId);

            expect(result.success, isFalse);
            final logs = await capturedLogs();
            expect(logs, contains('Failed to parse rumor JSON for $rumorId'));
            expect(logs, isNot(contains(_ticket)));
            expect(result.error, isNot(contains(_ticket)));
            final row = await OutgoingDmsDao(db).getById(rumorId);
            expect(row!.recipientWrapLastError, contains('FormatException'));
            expect(row.recipientWrapLastError, isNot(contains(_ticket)));
            expect(row.selfWrapLastError, isNot(contains(_ticket)));
            expect(
              reported.map((call) => '${call.error}'),
              everyElement(isNot(contains(_ticket))),
            );
          },
        );

        test('a self-wrap recovery logs only the error type and reports a '
            'stand-in naming it', () async {
          await queue(recipientWrap: OutgoingWrapStatus.sent);

          final result = await repository.recoverSelfWrap(rumorId: rumorId);

          expect(result.success, isFalse);
          final logs = await capturedLogs();
          expect(logs, contains('Failed to parse rumor JSON for $rumorId'));
          expect(logs, isNot(contains(_ticket)));
          expect(reported, hasLength(1));
          expect(
            reported.single.site,
            equals(DmRepositoryReportableSites.recoverSelfWrapRumorJsonParse),
          );
          expect(
            reported.single.error.toString(),
            allOf(contains('FormatException'), isNot(contains(_ticket))),
          );
          expect(result.error, isNot(contains(_ticket)));
          final row = await OutgoingDmsDao(db).getById(rumorId);
          expect(row!.selfWrapLastError, isNot(contains(_ticket)));
        });
      });
    });

    group('incoming push tickets', () {
      late SharedPreferences prefs;

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        prefs = await SharedPreferences.getInstance();
      });

      _MockNostrClient clientFor(_Relay relay) {
        final client = _MockNostrClient();
        when(() => client.connectedRelayCount).thenReturn(1);
        when(() => client.configuredRelayCount).thenReturn(1);
        when(() => client.configuredRelays).thenReturn(const ['wss://r']);
        when(
          () => client.queryEvents(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => const <Event>[]);
        when(
          () => client.queryEventsDetailed(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            useCache: any(named: 'useCache'),
            tempRelays: any(named: 'tempRelays'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            acceptRelayClosedWhenOthersAnswered: any(
              named: 'acceptRelayClosedWhenOthersAnswered',
            ),
            timeout: any(named: 'timeout'),
            silentRelayTimeout: any(named: 'silentRelayTimeout'),
          ),
        ).thenAnswer(
          (_) async => (
            events: const <Event>[],
            timedOut: false,
            noRelays: false,
          ),
        );
        when(() => client.unsubscribe(any())).thenAnswer((_) async {});
        when(
          () => client.subscribe(
            any(that: isLiveDmRead),
            subscriptionId: any(named: 'subscriptionId'),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
            onStoredEventsStart: any(named: 'onStoredEventsStart'),
            onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
          ),
        ).thenAnswer((invocation) {
          relay.onEnd =
              invocation.namedArguments[#onStoredEventsEnd]
                  as void Function(StoredEventsEnd)?;
          return relay.controller.stream;
        });
        return client;
      }

      Future<void> handled(Event wrap, {bool orQueued = false}) => db
          .customSelect(
            orQueued ? _storedOrQueuedSql : _storedSql,
            variables: [Variable.withString(wrap.id)],
            readsFrom: {
              db.directMessages,
              db.processedGiftWraps,
              db.pendingGiftWraps,
            },
          )
          .watchSingle()
          .firstWhere((row) => row.read<bool>('stored'))
          .timeout(
            _settleTimeout,
            onTimeout: () => fail('gift wrap ${wrap.id} was never handled'),
          );

      /// Delivers [wraps] to a fresh repository and waits until each one is
      /// handled, or with [orQueued] back on the retry queue.
      Future<void> receive(
        List<Event> wraps, {
        bool orQueued = false,
        DmPushTickets? ingestTickets,
      }) async {
        final relay = _Relay(wraps);
        final messagesDao = DirectMessagesDao(db);
        final conversationsDao = ConversationsDao(db);
        final repository = DmRepository(
          nostrClient: clientFor(relay),
          directMessagesDao: messagesDao,
          conversationsDao: conversationsDao,
          processedGiftWrapsDao: ProcessedGiftWrapsDao(db),
          pendingGiftWrapsDao: PendingGiftWrapsDao(db),
          removedConversationsDao: RemovedConversationsDao(db),
          outgoingDmsDao: OutgoingDmsDao(db),
          reactionsRepository: DmReactionsRepository(
            reactionsDao: DmReactionsDao(db),
            conversationsDao: conversationsDao,
            directMessagesDao: messagesDao,
            userPubkey: _owner,
          ),
          syncState: DmSyncState(prefs),
          userPubkey: _owner,
          signer: LocalNostrSigner(_ownerSecret),
          pushTickets: ingestTickets ?? tickets,
          errorReporter: report,
        );
        addTearDown(repository.stopListening);
        await repository.startListening();
        relay.deliverStored();
        for (final wrap in wraps) {
          await handled(wrap, orQueued: orQueued);
        }
        await repository.stopListening();
      }

      test('a removal committed while a self-copy waits to store its ticket '
          'keeps that ticket out of registration', () async {
        final conversationId = DmRepository.computeConversationId([
          _owner,
          _peer,
        ]);
        await db.conversationsDao.upsertConversation(
          id: conversationId,
          participantPubkeys: jsonEncode([_owner, _peer]),
          isGroup: false,
          currentUserHasSent: true,
          createdAt: _now(),
          ownerPubkey: _owner,
        );
        final remover = DmRepository(
          nostrClient: _MockNostrClient(),
          directMessagesDao: db.directMessagesDao,
          conversationsDao: db.conversationsDao,
          removedConversationsDao: db.removedConversationsDao,
          outgoingDmsDao: db.outgoingDmsDao,
          userPubkey: _owner,
          pushTickets: tickets,
        );
        final wrap = await _wrap(
          sealSecret: _ownerSecret,
          kind: EventKind.appSpecificData,
          content: '',
          tags: [
            ['d', DmPushTickets.handoffDTag],
            ['p', _peer],
            ['dm_push_ticket', _ticket, 'https://relay.example.com/notify'],
          ],
        );
        final paused = _PausedTicketDao(db);
        final ingest = receive([wrap], ingestTickets: ticketService(paused));
        try {
          await paused.waiting.future.timeout(_settleTimeout);
          await remover.removeConversation(conversationId);
          expect(
            await db.removedConversationsDao.removedAtFor(
              conversationId: conversationId,
              ownerPubkey: _owner,
            ),
            isNotNull,
          );
          expect(
            await db.dmPushTicketsDao.deferredRevocationChecks(_owner),
            isEmpty,
          );
          expect(await db.dmPushTicketsDao.revokedHashes(_owner), isEmpty);
        } finally {
          paused.resume.complete();
          await ingest;
        }

        expect((await tickets.state(_owner))!.active, isEmpty);
        expect(await db.dmPushTicketsDao.revokedHashes(_owner), {
          DmPushTickets.hashOf(_ticket),
        });
      });

      for (final hidden in [false, true]) {
        for (final unknown in [false, true]) {
          test(
            'old ${hidden ? 'handoff' : 'message'} self-copy cannot register '
            'after removal with ${unknown ? 'unknown' : 'settled'} '
            'follow state',
            () async {
              final conversationId = DmRepository.computeConversationId([
                _owner,
                _peer,
              ]);
              await db.removedConversationsDao.record(
                conversationId: conversationId,
                ownerPubkey: _owner,
                removedAt: _now(),
              );
              followKnown = !unknown;
              final wrap = await _wrap(
                sealSecret: _ownerSecret,
                kind: hidden
                    ? EventKind.appSpecificData
                    : EventKind.privateDirectMessage,
                content: hidden ? '' : 'removed history',
                tags: [
                  if (hidden) ['d', DmPushTickets.handoffDTag],
                  ['p', _peer],
                  [
                    'dm_push_ticket',
                    _ticket,
                    'https://relay.example.com/notify',
                  ],
                ],
              );

              await receive([wrap]);

              expect((await tickets.state(_owner))!.active, isEmpty);
              expect(
                await db.conversationsDao.getConversation(
                  conversationId,
                  ownerPubkey: _owner,
                ),
                isNull,
              );
              if (unknown) {
                expect(
                  await db.dmPushTicketsDao.deferredRevocationChecks(_owner),
                  [_peer],
                );
                followKnown = true;
                await tickets.recheckDeferredRevocations(_owner);
              }
              expect(await db.dmPushTicketsDao.revokedHashes(_owner), {
                DmPushTickets.hashOf(_ticket),
              });
            },
          );
        }
      }

      test("stores a peer's ticket as received from them", () async {
        final wrap = await _wrap(
          sealSecret: _peerSecret,
          kind: EventKind.privateDirectMessage,
          tags: [
            ['p', _owner],
            ['dm_push_ticket', _ticket],
          ],
        );

        await receive([wrap]);

        expect(await tickets.receivedFrom(_owner, _peer), equals(_ticket));
      });

      test(
        "stores the owner's self-copy ticket as issued to its recipient",
        () async {
          final wrap = await _wrap(
            sealSecret: _ownerSecret,
            kind: EventKind.privateDirectMessage,
            tags: [
              ['p', _peer],
              ['dm_push_ticket', _ticket, 'https://relay.example.com/notify'],
            ],
          );

          await receive([wrap]);

          expect(await tickets.ticketFor(_owner, _peer), equals(_ticket));
        },
      );

      test('a rumor claiming another author stores the ticket under its seal '
          'author only', () async {
        final wrap = await _wrap(
          sealSecret: _forgerSecret,
          claimedAuthor: _peer,
          kind: EventKind.privateDirectMessage,
          tags: [
            ['p', _owner],
            ['dm_push_ticket', _ticket],
          ],
        );

        await receive([wrap]);

        expect(await tickets.receivedFrom(_owner, _peer), isNull);
        expect(await tickets.receivedFrom(_owner, _forger), equals(_ticket));
      });

      test('no ticket value reaches the captured logs', () async {
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
        final wraps = [
          await _wrap(
            sealSecret: _peerSecret,
            kind: EventKind.privateDirectMessage,
            tags: [
              ['p', _owner],
              ['dm_push_ticket', _ticket],
            ],
          ),
          await _wrap(
            sealSecret: _ownerSecret,
            kind: EventKind.privateDirectMessage,
            tags: [
              ['p', _peer],
              ['dm_push_ticket', '8' * 64],
            ],
          ),
        ];

        await receive(wraps);

        final logs = (await LogCaptureService().getAllLogsAsText()).join('\n');
        // The run must really have logged the persists, or this proves nothing.
        expect(logs, contains('Persisted NIP-17 DM'));
        expect(logs, isNot(contains(_ticket)));
        expect(logs, isNot(contains('8' * 64)));
      });

      test('a hidden ticket handoff stores the ticket and creates no message '
          'or conversation', () async {
        final wrap = await _wrap(
          sealSecret: _peerSecret,
          kind: EventKind.appSpecificData,
          content: '',
          tags: [
            ['d', DmPushTickets.handoffDTag],
            ['p', _owner],
            ['dm_push_ticket', _ticket],
          ],
        );

        await receive([wrap]);

        expect(await tickets.receivedFrom(_owner, _peer), equals(_ticket));
        expect(await db.select(db.directMessages).get(), isEmpty);
        expect(await db.select(db.conversations).get(), isEmpty);
        expect(await db.processedGiftWrapsDao.count(), equals(1));
      });

      test('a handoff whose ticket failed to store is kept for a retry, and '
          'stores it when delivered again', () async {
        final wrap = await _wrap(
          sealSecret: _peerSecret,
          kind: EventKind.appSpecificData,
          content: '',
          tags: [
            ['d', DmPushTickets.handoffDTag],
            ['p', _owner],
            ['dm_push_ticket', _ticket],
          ],
        );
        ticketsDao.failOn = 'store';

        await receive([wrap], orQueued: true);

        expect(await tickets.receivedFrom(_owner, _peer), isNull);
        expect(await db.processedGiftWrapsDao.count(), isZero);
        expect(
          (await db.select(db.pendingGiftWraps).get()).map(
            (row) => row.giftWrapId,
          ),
          equals([wrap.id]),
        );

        await receive([wrap]);

        expect(await tickets.receivedFrom(_owner, _peer), equals(_ticket));
        expect(await db.processedGiftWrapsDao.count(), equals(1));
        expect(await db.select(db.pendingGiftWraps).get(), isEmpty);
      });

      test('a message whose ticket fails to store is still stored, and a '
          'programming error is reported as a bare type', () async {
        final wrap = await _wrap(
          sealSecret: _peerSecret,
          kind: EventKind.privateDirectMessage,
          tags: [
            ['p', _owner],
            ['dm_push_ticket', _ticket],
          ],
        );
        ticketsDao
          ..failOn = 'store'
          ..fail = () => throw StateError('constraint failed on $_ticket');

        await receive([wrap]);

        expect(await db.select(db.directMessages).get(), hasLength(1));
        expect(await tickets.receivedFrom(_owner, _peer), isNull);
        expect(reported, hasLength(1));
        expect(
          reported.single.site,
          equals(DmRepositoryReportableSites.pushTicketIngestUnexpectedFailure),
        );
        expect(reported.single.error.toString(), isNot(contains(_ticket)));
      });
    });

    group('file messages', () {
      test('a kind-15 rumor carries the ticket issued to its '
          'recipient', () async {
        final client = _MockNostrClient();
        final published = <Event>[];
        when(() => client.connectedRelayCount).thenReturn(1);
        when(() => client.configuredRelayCount).thenReturn(1);
        when(() => client.configuredRelays).thenReturn(const ['wss://r']);
        when(() => client.isRelayAllowed(any())).thenReturn(true);
        when(
          () => client.queryEventsDetailed(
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
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
            diagnosticTag: any(named: 'diagnosticTag'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://r'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });
        when(
          () => client.publishEvent(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer(
          (invocation) async => PublishSuccess(
            event: invocation.positionalArguments.first as Event,
          ),
        );
        final signer = LocalNostrSigner(_ownerSecret);
        final repository = DmRepository(
          nostrClient: client,
          messageService: NIP17MessageService(
            signer: signer,
            senderPublicKey: _owner,
            nostrService: client,
          ),
          directMessagesDao: DirectMessagesDao(db),
          conversationsDao: ConversationsDao(db),
          outgoingDmsDao: OutgoingDmsDao(db),
          userPubkey: _owner,
          signer: signer,
          pushTickets: tickets,
        );
        addTearDown(repository.stopListening);

        final result = await repository.sendFileMessage(
          recipientPubkey: _peer,
          fileUrl: 'https://media.example.com/encrypted-file',
          fileMetadata: DmFileMetadata(
            fileType: 'image/jpeg',
            encryptionAlgorithm: 'aes-gcm',
            decryptionKey: 'f1e2' * 16,
            decryptionNonce: 'a1b2c3d4e5f60718293a4b5c',
            fileHash: '0f1e' * 16,
          ),
        );
        expect(result.success, isTrue);

        // Open the wrap the recipient receives, as the recipient would.
        final wrap = published.singleWhere(
          (event) =>
              event.kind == EventKind.giftWrap &&
              event.tags.any((tag) => tag.length >= 2 && tag[1] == _peer),
        );
        final seal = Event.fromJson(
          jsonDecode(
                await NIP44V2.decrypt(
                  wrap.content,
                  NIP44V2.shareSecret(_peerSecret, wrap.pubkey),
                ),
              )
              as Map<String, dynamic>,
        );
        final rumor =
            jsonDecode(
                  await NIP44V2.decrypt(
                    seal.content,
                    NIP44V2.shareSecret(_peerSecret, seal.pubkey),
                  ),
                )
                as Map<String, dynamic>;
        final issued = await tickets.ticketFor(_owner, _peer);
        expect(rumor['kind'], equals(EventKind.fileMessage));
        expect(
          rumor['tags'],
          contains(
            equals([
              'dm_push_ticket',
              issued,
              'https://relay.example.com/notify',
            ]),
          ),
        );
      });
    });

    group('ticket redaction', () {
      test(
        'a logged database error quoting a rumor omits its ticket',
        () async {
          await LogCaptureService().clearAllLogs();
          addTearDown(LogCaptureService().clearAllLogs);
          final tagsJson = jsonEncode([
            ['p', _peer],
            ['dm_push_ticket', _ticket],
          ]);
          Object? failure;
          try {
            // Missing NOT NULL columns: a real SqliteException that quotes its
            // statement's parameters, the rumor's tags among them.
            await db.customStatement(
              'INSERT INTO direct_messages (id, tags_json) VALUES (?, ?)',
              ['rumor', tagsJson],
            );
          } on Object catch (e) {
            failure = e;
          }
          // The error itself quotes the ticket, or this proves nothing.
          expect(failure.toString(), contains(_ticket));

          Log.error('Failed to persist DM: $failure', error: failure);

          final entry = LogCaptureService().getRecentLogs().last;
          expect(entry.message, contains('Failed to persist DM'));
          expect(entry.message, isNot(contains(_ticket)));
          expect(entry.error, isNot(contains(_ticket)));
        },
      );
    });
  });
}
