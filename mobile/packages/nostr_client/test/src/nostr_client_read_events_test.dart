import 'dart:async';

import 'package:db_client/db_client.dart' hide Filter;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:nostr_sdk/relay/relay_info.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockRelayManager extends Mock implements RelayManager {}

class _MockAppDbClient extends Mock implements AppDbClient {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockNostrEventsDao extends Mock implements NostrEventsDao {}

class _FakeFilter extends Fake implements Filter {}

/// Hands the client one fixed walk, so the client's own handling of what the
/// pager returned can be exercised without a relay in the way.
class _StubPagerNostr extends Mock implements Nostr {
  _StubPagerNostr(this.walk);

  final PagedQueryResult walk;

  /// The deadline the client handed the pager, null until it has walked.
  DateTime? seenDeadline;
  List<String>? seenTempRelays;

  @override
  Future<PagedQueryResult> readAllEvents(
    Map<String, dynamic> filter, {
    int pageSize = 500,
    int maxPages = 50,
    Duration pageTimeout = const Duration(seconds: 10),
    DateTime? deadline,
    List<String>? tempRelays,
    List<int> relayTypes = RelayType.all,
  }) async {
    seenDeadline = deadline;
    seenTempRelays = tempRelays;
    return walk;
  }
}

/// Answers each one-shot read with the next scripted [QueryResult], so the
/// client's settlement of a read can be tested without a relay pool. Records
/// the deadline each read was given.
class _ScriptedReadsNostr extends Mock implements Nostr {
  _ScriptedReadsNostr(this.results) {
    when(beginClose).thenReturn(null);
    when(close).thenReturn(null);
  }

  final List<QueryResult> results;
  final List<DateTime?> deadlines = [];

  @override
  Future<QueryResult> readEvents(
    List<Map<String, dynamic>> filters, {
    String? id,
    List<String>? tempRelays,
    List<int> relayTypes = RelayType.all,
    bool sendAfterAuth = false,
    Duration timeout = const Duration(seconds: 5),
    DateTime? deadline,
    bool requireAllRelaysSettled = false,
    Duration? silentRelayTimeout,
    int? maxCollectedEvents,
    int? maxCollectedBytes,
  }) async {
    deadlines.add(deadline);
    return results[deadlines.length - 1];
  }
}

/// Holds network reads until the test explicitly releases its query slots.
class _ControlledNostr extends Mock implements Nostr {
  _ControlledNostr() {
    when(beginClose).thenReturn(null);
    when(close).thenReturn(null);
  }

  final pendingReads = <Completer<QueryResult>>[];

  @override
  Future<QueryResult> readEvents(
    List<Map<String, dynamic>> filters, {
    String? id,
    List<String>? tempRelays,
    List<int>? relayTypes,
    bool sendAfterAuth = false,
    Duration timeout = const Duration(seconds: 5),
    DateTime? deadline,
    bool requireAllRelaysSettled = false,
    Duration? silentRelayTimeout,
    int? maxCollectedEvents,
    int? maxCollectedBytes,
  }) {
    final pending = Completer<QueryResult>();
    pendingReads.add(pending);
    return pending.future;
  }
}

/// A relay whose every frame the test writes by hand, so a read can be held
/// open past its deadline, closed mid-replay, or left silent on purpose.
class _ScriptedRelay extends Relay {
  _ScriptedRelay(String url) : super(url, RelayStatus(url));

  /// Subscription ids of the `REQ`s this relay was sent, in order.
  final List<String> reqSubIds = [];

  bool acceptRequests = true;

  /// The filters of each of those `REQ`s, in the same order.
  final List<List<Map<String, dynamic>>> reqFilters = [];

  @override
  Future<bool> doConnect() async {
    relayStatus.connected = ClientConnected.connected;
    return true;
  }

  @override
  Future<void> disconnect() async {
    relayStatus.connected = ClientConnected.disconnect;
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    if (message.isNotEmpty && message[0] == 'REQ' && message.length > 1) {
      reqSubIds.add(message[1] as String);
      reqFilters.add([
        for (final filter in message.skip(2)) filter as Map<String, dynamic>,
      ]);
      return acceptRequests;
    }
    return true;
  }

  Future<void> deliver(List<dynamic> json) async {
    final handler = onMessage;
    expect(handler, isNotNull, reason: 'RelayPool did not wire onMessage');
    final dynamic result = handler!(this, json);
    if (result is Future) await result;
  }

  /// Waits for the pool to register the [index]th `REQ` this relay was sent.
  Future<String> awaitReq(int index) async {
    for (var attempt = 0; attempt < 400; attempt++) {
      if (reqSubIds.length > index && checkQuery(reqSubIds[index])) {
        return reqSubIds[index];
      }
      await pumpEventQueue();
    }
    fail('RelayPool never registered a pending query at index $index');
  }
}

const _secretKey =
    '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';

/// An author for events handed straight to the client by a stubbed pager.
/// Nothing verifies these, so only the shape has to be well-formed.
const _pubkey =
    '82341f882b6eabcd2ba7f1ef90aad961cf074af15b9ef44a09f9d2a8fbfbe6a2';

Nostr _newNostr({RelayDiagnosticsSink? diagnosticsSink}) => Nostr(
  LocalNostrSigner(_secretKey),
  [],
  (url) => RelayBase(url, RelayStatus(url)),
  diagnosticsSink: diagnosticsSink,
);

Future<List<Event>> _signedNotes(Nostr nostr, int count) async {
  final pubkey = await nostr.ensurePublicKey();
  final base = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  return [
    for (var i = 0; i < count; i++)
      (await nostr.nostrSigner.signEvent(
        Event(
          pubkey,
          EventKind.textNote,
          const [],
          'read-events-$i',
          createdAt: base - (i * 10),
        ),
      ))!,
  ];
}

NostrClient _clientOver(
  Nostr nostr, {
  required List<String> connectedRelays,
  AppDbClient? dbClient,
  RelayDiagnosticsSink? diagnosticsSink,
  bool Function(String url)? isRelayAllowed,
}) {
  final relayManager = _MockRelayManager();
  when(() => relayManager.connectedRelays).thenReturn(connectedRelays);
  when(() => relayManager.isRelayAllowed(any())).thenAnswer(
    (invocation) =>
        isRelayAllowed?.call(invocation.positionalArguments.single as String) ??
        true,
  );
  when(() => relayManager.diagnosticsSink).thenReturn(diagnosticsSink);
  when(relayManager.dispose).thenAnswer((_) async {});
  when(relayManager.retryDisconnectedRelays).thenAnswer((_) async {});
  return NostrClient.forTesting(
    nostr: nostr,
    relayManager: relayManager,
    dbClient: dbClient,
  );
}

Filter _textNotes() => Filter(kinds: const [EventKind.textNote]);

/// The pooled relay [_saturatedPool] fills every query slot against.
const _pooledRelayUrl = 'wss://pool.example';

/// A client whose one pooled relay holds every query slot with a read it never
/// answers, plus a [_ScriptedRelay] for each temp relay a read dials.
/// `disallowed` relays fail the environment lock. With `saturate` false the
/// pool is left empty.
///
/// The occupying reads end on their own deadline, [holdFor], so a test must
/// await `occupants` before it ends.
Future<
  ({
    NostrClient client,
    Nostr nostr,
    _ScriptedRelay pooled,
    Map<String, _ScriptedRelay> tempRelays,
    Future<void> occupants,
  })
>
_saturatedPool({
  required Duration holdFor,
  Set<String> disallowed = const {},
  bool saturate = true,
}) async {
  final tempRelays = <String, _ScriptedRelay>{};
  final nostr = Nostr(
    LocalNostrSigner(_secretKey),
    [],
    (url) => tempRelays.putIfAbsent(url, () => _ScriptedRelay(url)),
  );
  final pooled = _ScriptedRelay(_pooledRelayUrl);
  expect(await nostr.relayPool.add(pooled), isTrue);
  final relayManager = _MockRelayManager();
  when(() => relayManager.connectedRelays).thenReturn([_pooledRelayUrl]);
  when(() => relayManager.configuredRelays).thenReturn([_pooledRelayUrl]);
  when(
    () => relayManager.isRelayAllowed(any()),
  ).thenAnswer((call) => !disallowed.contains(call.positionalArguments.single));
  when(() => relayManager.diagnosticsSink).thenReturn(null);
  when(relayManager.dispose).thenAnswer((_) async {});
  final client = NostrClient.forTesting(
    nostr: nostr,
    relayManager: relayManager,
  );
  addTearDown(client.dispose);
  if (!saturate) {
    return (
      client: client,
      nostr: nostr,
      pooled: pooled,
      tempRelays: tempRelays,
      occupants: Future<void>.value(),
    );
  }
  final occupants = Future.wait([
    for (var i = 0; i < NostrClient.maxConcurrentQueries; i++)
      client.readEvents([_textNotes()], useCache: false, timeout: holdFor),
  ]);
  await pooled.awaitReq(NostrClient.maxConcurrentQueries - 1);
  return (
    client: client,
    nostr: nostr,
    pooled: pooled,
    tempRelays: tempRelays,
    occupants: occupants,
  );
}

/// The temp relay the pool dialled for [url], whatever trailing slash the
/// pool's address handling gave it.
_ScriptedRelay? _tempRelayFor(Map<String, _ScriptedRelay> relays, String url) {
  for (final entry in relays.entries) {
    if (entry.key.startsWith(url)) return entry.value;
  }
  return null;
}

/// The `queryCompletion` entries in [lines], whoever filed them. The relay
/// pool also reports connection and dispatch activity into the same sink.
List<RelayDiagnostic> _completionLines(List<RelayDiagnostic> lines) => [
  for (final line in lines)
    if (line.site == RelayDiagnosticSite.queryCompletion) line,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(_FakeFilter());
    registerFallbackValue(<Event>[]);
  });

  group('NostrClient.readEvents', () {
    test(
      'ranks a later relay answer before applying the filter limit',
      () async {
        final nostr = _newNostr();
        final first = _ScriptedRelay('wss://first.example');
        final second = _ScriptedRelay('wss://second.example');
        await nostr.relayPool.add(first);
        await nostr.relayPool.add(second);
        final client = _clientOver(
          nostr,
          connectedRelays: [first.url, second.url],
        );
        addTearDown(client.dispose);
        final [newest, older, oldest] = await _signedNotes(nostr, 3);
        final pending = client.readEvents(
          [
            Filter(kinds: [EventKind.textNote], limit: 2),
          ],
          useCache: false,
          requireAllRelaysSettled: true,
        );
        final firstId = await first.awaitReq(0);
        final secondId = await second.awaitReq(0);
        await first.deliver(['EVENT', firstId, older.toJson()]);
        await first.deliver(['EVENT', firstId, oldest.toJson()]);
        await first.deliver(['EOSE', firstId]);
        await second.deliver(['EVENT', secondId, newest.toJson()]);
        await second.deliver(['EOSE', secondId]);

        final result = await pending;
        expect(result.isComplete, isTrue);
        expect(result.events.map((event) => event.id), [newest.id, older.id]);
      },
    );

    test(
      'preserves all page rows and relay evidence only when requested',
      () async {
        final source = _newNostr();
        final notes = await _signedNotes(source, 3);
        const summary = QueryRelaySummary(
          url: 'wss://page.example',
          oldestCreatedAt: 100,
          capped: true,
          boundaryComplete: true,
        );
        final page = QueryResult(
          events: notes,
          endedBy: QueryEnd.complete,
          answeredRelays: ['wss://page.example'],
          relays: [summary],
          cappedWithoutEvents: ['wss://empty.example'],
          authRestrictedRelays: ['wss://empty.example'],
          moreRelays: ['wss://page.example'],
          sentTo: ['wss://page.example'],
        );
        final nostr = _ScriptedReadsNostr([page, page]);
        final client = _clientOver(
          nostr,
          connectedRelays: ['wss://page.example'],
        );
        final ordinary = await client.readEvents(
          [
            Filter(kinds: [1], limit: 1),
          ],
          useCache: false,
          useQueryPool: false,
        );
        expect(ordinary.events, hasLength(1));
        final preserved = await client.readEvents(
          [
            Filter(kinds: [1], limit: 1),
          ],
          useCache: false,
          useQueryPool: false,
          preserveAllPageEvents: true,
        );
        expect(preserved.events, hasLength(3));
        expect(preserved.relays, [summary]);
        expect(preserved.relays.single.boundaryComplete, isTrue);
        expect(preserved.cappedWithoutEvents, ['wss://empty.example']);
        expect(preserved.authRestrictedRelays, ['wss://empty.example']);
        expect(preserved.moreRelays, ['wss://page.example']);
        expect(preserved.answeredRelays, ['wss://page.example']);
        expect(preserved.sentTo, ['wss://page.example']);
        await client.dispose();
        source.close();
      },
    );

    test(
      'carries actual SDK per-relay page evidence through the client',
      () async {
        final nostr = _newNostr();
        final a = _ScriptedRelay('wss://a.example');
        final b = _ScriptedRelay('wss://b.example');
        await nostr.relayPool.add(a);
        await nostr.relayPool.add(b);
        final note = (await _signedNotes(nostr, 1)).single;
        final client = _clientOver(nostr, connectedRelays: [a.url, b.url]);
        final pending = client.readEvents(
          [_textNotes()],
          subscriptionId: 'page-evidence',
          useCache: false,
          useQueryPool: false,
          requireAllRelaysSettled: true,
          preserveAllPageEvents: true,
        );
        await a.awaitReq(0);
        await b.awaitReq(0);
        await a.deliver(['EVENT', 'page-evidence', note.toJson()]);
        await a.deliver([
          'EOSE',
          'page-evidence',
          ['more', 'auth'],
        ]);
        await b.deliver([
          'EOSE',
          'page-evidence',
          ['more', 'auth'],
        ]);
        final result = await pending;
        expect(result.relays, hasLength(1));
        expect(result.relays.single.url, a.url);
        expect(result.relays.single.oldestCreatedAt, note.createdAt);
        expect(result.relays.single.capped, isTrue);
        expect(result.cappedWithoutEvents, [b.url]);
        expect(result.authRestrictedRelays, unorderedEquals([a.url, b.url]));
        expect(result.relays.single.authRestricted, isTrue);
        expect(result.sentTo, unorderedEquals([a.url, b.url]));
        await client.dispose();
      },
    );

    test('forwards live request coverage from the SDK', () async {
      final nostr = _newNostr();
      final relay = _ScriptedRelay('wss://live.example');
      await nostr.relayPool.add(relay);
      final client = _clientOver(nostr, connectedRelays: [relay.url]);
      final coverage = <SubscriptionCoverage>[];
      final stream = client.subscribe(
        [_textNotes()],
        subscriptionId: 'coverage-forward',
        onCoverageChanged: coverage.add,
      );
      final listener = stream.listen((_) {});
      await pumpEventQueue();
      await relay.deliver(['EOSE', 'coverage-forward']);
      expect(
        coverage.last.relays[relay.url]!.state,
        SubscriptionRelayCoverageState.complete,
      );
      await listener.cancel();
      await client.dispose();
    });

    test(
      'keeps the events a relay already sent when the deadline fires',
      () async {
        final nostr = _newNostr();
        final relay = _ScriptedRelay('wss://slow.example');
        expect(await nostr.relayPool.add(relay), isTrue);
        final notes = await _signedNotes(nostr, 3);
        final client = _clientOver(
          nostr,
          connectedRelays: ['wss://slow.example'],
        );

        // Delivery must precede expiry even when the host is busy. A fixed
        // clock also catches a client/SDK mismatch in absolute deadline time.
        fakeAsync((async) {
          QueryResult? result;
          unawaited(
            client
                .readEvents(
                  [_textNotes()],
                  useCache: false,
                  timeout: const Duration(milliseconds: 400),
                )
                .then((value) => result = value),
          );
          async.flushMicrotasks();
          expect(relay.reqSubIds, hasLength(1));
          final subId = relay.reqSubIds.single;
          expect(relay.checkQuery(subId), isTrue);
          for (final note in notes) {
            var delivered = false;
            unawaited(
              relay
                  .deliver(['EVENT', subId, note.toJson()])
                  .then((_) => delivered = true),
            );
            async.flushMicrotasks();
            expect(delivered, isTrue);
          }
          expect(result, isNull);
          async.elapse(const Duration(milliseconds: 400));
          final completed = result;
          expect(completed, isNotNull);
          expect(completed!.endedBy, QueryEnd.deadline);
          expect(completed.isComplete, isFalse);
          expect(
            completed.events.map((event) => event.id),
            unorderedEquals(notes.map((note) => note.id)),
            reason: 'the deadline preserves every admitted event',
          );
        }, initialTime: DateTime.utc(2000));
      },
    );

    test('reports a CLOSED after a partial replay as relayClosed', () async {
      final nostr = _newNostr();
      final relay = _ScriptedRelay('wss://budget.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final notes = await _signedNotes(nostr, 3);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://budget.example'],
      );

      final read = client.readEvents(
        [_textNotes()],
        useCache: false,
        timeout: const Duration(seconds: 3),
      );
      final subId = await relay.awaitReq(0);
      for (final note in notes) {
        await relay.deliver(['EVENT', subId, note.toJson()]);
      }
      await relay.deliver(['CLOSED', subId, 'error: stored replay timed out']);

      final result = await read;

      expect(result.endedBy, QueryEnd.relayClosed);
      expect(result.events, hasLength(3));
    });

    test(
      'keeps a prompt CLOSED inconclusive for strict legacy callers',
      () async {
        final nostr = _newNostr();
        final relay = _ScriptedRelay('wss://refuses.example');
        expect(await nostr.relayPool.add(relay), isTrue);
        final client = _clientOver(
          nostr,
          connectedRelays: ['wss://refuses.example'],
        );

        final pending = client.queryEventsDetailed(
          [_textNotes()],
          useCache: false,
          timeout: const Duration(seconds: 2),
          requireAllRelaysSettled: true,
        );
        final subId = await relay.awaitReq(0);
        await relay.deliver([
          'CLOSED',
          subId,
          'error: unsupported filter',
        ]);

        final result = await pending;

        expect(result.events, isEmpty);
        expect(
          result.timedOut,
          isTrue,
          reason:
              'prompt transport completion must not make a refusal '
              'authoritative for compatibility callers',
        );
        expect(result.noRelays, isFalse);
      },
    );

    test(
      'reports a relay skipped past the settle window as settledEarly',
      () async {
        final nostr = _newNostr();
        final answering = _ScriptedRelay('wss://answers.example');
        final silent = _ScriptedRelay('wss://silent.example');
        expect(await nostr.relayPool.add(answering), isTrue);
        expect(await nostr.relayPool.add(silent), isTrue);
        final notes = await _signedNotes(nostr, 2);
        final client = _clientOver(
          nostr,
          connectedRelays: ['wss://answers.example', 'wss://silent.example'],
        );

        // Comfortably past RelayPool.querySettleWindow, so the silent relay
        // is skipped past rather than the whole read timing out.
        final read = client.readEvents(
          [_textNotes()],
          useCache: false,
          timeout: const Duration(seconds: 3),
        );
        final subId = await answering.awaitReq(0);
        await silent.awaitReq(0);
        for (final note in notes) {
          await answering.deliver(['EVENT', subId, note.toJson()]);
        }
        await answering.deliver(['EOSE', subId]);

        final result = await read;

        expect(result.endedBy, QueryEnd.settledEarly);
        expect(result.events, hasLength(2));
      },
    );

    test('reports an unsent REQ to a readable network relay', () async {
      final nostr = _newNostr();
      addTearDown(nostr.close);
      final answering = _ScriptedRelay('wss://answers.example');
      final unreachable = _ScriptedRelay('wss://unreachable.example')
        ..acceptRequests = false;
      final writeOnly = _ScriptedRelay('wss://write-only.example');
      writeOnly.relayStatus.readAccess = false;
      for (final relay in [answering, unreachable, writeOnly]) {
        expect(await nostr.relayPool.add(relay), isTrue);
      }
      final client = _clientOver(
        nostr,
        connectedRelays: [answering.url, writeOnly.url],
      );

      final pending = client.readEvents([_textNotes()], useCache: false);
      final subId = await answering.awaitReq(0);
      await answering.deliver(['EOSE', subId]);
      final result = await pending;

      expect(result.endedBy, QueryEnd.complete);
      expect(result.answeredNetworkRelayCount, 1);
      expect(result.unsentNetworkRelayCount, 1);
      expect(unreachable.reqSubIds, [subId]);
      expect(writeOnly.reqSubIds, isEmpty);
    });

    test(
      'merges a cached row without making a cut-short read complete',
      () async {
        final nostr = _newNostr();
        final relay = _ScriptedRelay('wss://slow.example');
        expect(await nostr.relayPool.add(relay), isTrue);
        final notes = await _signedNotes(nostr, 2);
        final fromRelay = notes.first;
        final fromCache = notes.last;

        final dbClient = _MockAppDbClient();
        final database = _MockAppDatabase();
        final dao = _MockNostrEventsDao();
        when(() => dbClient.database).thenReturn(database);
        when(() => database.nostrEventsDao).thenReturn(dao);
        when(
          () => dao.getEventsByFilter(any()),
        ).thenAnswer((_) async => [fromCache]);
        when(() => dao.upsertEventsBatch(any())).thenAnswer((_) async {});

        final client = _clientOver(
          nostr,
          connectedRelays: ['wss://slow.example'],
          dbClient: dbClient,
        );

        final read = client.readEvents(
          [_textNotes()],
          timeout: const Duration(milliseconds: 400),
        );
        final subId = await relay.awaitReq(0);
        await relay.deliver(['EVENT', subId, fromRelay.toJson()]);

        final result = await read;

        expect(
          result.endedBy,
          QueryEnd.deadline,
          reason: 'a cached row cannot finish a read the relays never finished',
        );
        expect(result.confirmedExhaustive, isFalse);
        expect(
          result.events.map((event) => event.id),
          unorderedEquals([fromRelay.id, fromCache.id]),
        );
      },
    );

    for (final settled in [false, true]) {
      test(
        'keeps the relays own ending when the snapshot listed none '
        '(requireAllRelaysSettled: $settled)',
        () async {
          // The pre-flight snapshot can be stale — a relay whose socket came
          // up since is still asked, and answers. Calling that read `noRelay`
          // would be untrue, and would make a full-settlement caller read a
          // settled answer as a timeout.
          final nostr = _newNostr();
          final relay = _ScriptedRelay('wss://late.example');
          expect(await nostr.relayPool.add(relay), isTrue);
          final notes = await _signedNotes(nostr, 1);
          final client = _clientOver(nostr, connectedRelays: const []);

          final read = client.readEvents(
            [_textNotes()],
            useCache: false,
            requireAllRelaysSettled: settled,
            timeout: const Duration(seconds: 3),
          );
          final detailed = client.queryEventsDetailed(
            [_textNotes()],
            useCache: false,
            requireAllRelaysSettled: settled,
            timeout: const Duration(seconds: 3),
          );
          for (final index in [0, 1]) {
            final subId = await relay.awaitReq(index);
            await relay.deliver(['EVENT', subId, notes.single.toJson()]);
            await relay.deliver(['EOSE', subId]);
          }

          expect((await read).endedBy, QueryEnd.complete);
          final flags = await detailed;
          expect(
            flags.noRelays,
            isTrue,
            reason: 'this client still knew of no connected relay',
          );
          expect(
            flags.timedOut,
            isFalse,
            reason: 'the relays answered and settled inside the budget',
          );
          expect(flags.events, hasLength(1));
        },
      );
    }

    test('maps a disposed client to noRelay', () async {
      final nostr = _newNostr();
      final client = _clientOver(nostr, connectedRelays: ['wss://a.example']);
      await client.dispose();

      final result = await client.readEvents([_textNotes()]);

      expect(result.endedBy, QueryEnd.noRelay);
      expect(result.events, isEmpty);
    });

    test('maps a query pool closed mid-call to deadline', () async {
      final nostr = _newNostr();
      final dbClient = _MockAppDbClient();
      final database = _MockAppDatabase();
      final dao = _MockNostrEventsDao();
      when(() => dbClient.database).thenReturn(database);
      when(() => database.nostrEventsDao).thenReturn(dao);
      final cacheGate = Completer<List<Event>>();
      when(
        () => dao.getEventsByFilter(any()),
      ).thenAnswer((_) => cacheGate.future);

      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://a.example'],
        dbClient: dbClient,
      );

      final pending = client.readEvents([_textNotes()]);
      await pumpEventQueue();
      await client.dispose();
      cacheGate.complete(const []);

      final result = await pending;

      expect(
        result.endedBy,
        QueryEnd.deadline,
        reason: 'the relays were reachable; only this one read was dropped',
      );
    });
  });

  group('NostrClient.queryEventsDetailed', () {
    test(
      'keeps the events a deadline cut short and still reports timedOut',
      () async {
        final nostr = _newNostr();
        final relay = _ScriptedRelay('wss://slow.example');
        expect(await nostr.relayPool.add(relay), isTrue);
        final notes = await _signedNotes(nostr, 3);
        final client = _clientOver(
          nostr,
          connectedRelays: ['wss://slow.example'],
        );

        // Delivery must precede expiry even when the host is busy. A fixed
        // clock also catches a client/SDK mismatch in absolute deadline time.
        fakeAsync((async) {
          ({List<Event> events, bool timedOut, bool noRelays})? result;
          unawaited(
            client
                .queryEventsDetailed(
                  [_textNotes()],
                  useCache: false,
                  timeout: const Duration(milliseconds: 400),
                )
                .then((value) => result = value),
          );
          async.flushMicrotasks();
          expect(relay.reqSubIds, hasLength(1));
          final subId = relay.reqSubIds.single;
          expect(relay.checkQuery(subId), isTrue);
          for (final note in notes) {
            var delivered = false;
            unawaited(
              relay
                  .deliver(['EVENT', subId, note.toJson()])
                  .then((_) => delivered = true),
            );
            async.flushMicrotasks();
            expect(delivered, isTrue);
          }
          expect(result, isNull);
          async.elapse(const Duration(milliseconds: 400));
          final completed = result;
          expect(completed, isNotNull);
          expect(completed!.timedOut, isTrue);
          expect(completed.noRelays, isFalse);
          expect(
            completed.events.map((event) => event.id),
            unorderedEquals(notes.map((note) => note.id)),
            reason: 'the deadline preserves every admitted event',
          );
        }, initialTime: DateTime.utc(2000));
      },
    );

    test(
      'leaves a display read unflagged when the query pool closed',
      () async {
        // `endedBy` calls this a deadline because the read never ran, but the
        // flag has always told a display read that its cached fallback stands.
        final nostr = _newNostr();
        final dbClient = _MockAppDbClient();
        final database = _MockAppDatabase();
        final dao = _MockNostrEventsDao();
        when(() => dbClient.database).thenReturn(database);
        when(() => database.nostrEventsDao).thenReturn(dao);
        final cacheGate = Completer<List<Event>>();
        when(
          () => dao.getEventsByFilter(any()),
        ).thenAnswer((_) => cacheGate.future);

        final client = _clientOver(
          nostr,
          connectedRelays: ['wss://a.example'],
          dbClient: dbClient,
        );

        final pending = client.queryEventsDetailed([_textNotes()]);
        await pumpEventQueue();
        await client.dispose();
        cacheGate.complete(const []);

        final result = await pending;

        expect(result.timedOut, isFalse);
        expect(result.noRelays, isFalse);
      },
    );

    test('reports a CLOSED-ended read as not timed out', () async {
      final nostr = _newNostr();
      final relay = _ScriptedRelay('wss://budget.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final notes = await _signedNotes(nostr, 1);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://budget.example'],
      );

      final read = client.queryEventsDetailed(
        [_textNotes()],
        useCache: false,
        timeout: const Duration(seconds: 3),
      );
      final subId = await relay.awaitReq(0);
      await relay.deliver(['EVENT', subId, notes.single.toJson()]);
      await relay.deliver(['CLOSED', subId, 'error: stored replay timed out']);

      final result = await read;

      expect(result.timedOut, isFalse);
      expect(result.noRelays, isFalse);
      expect(result.events, hasLength(1));
    });

    group('with acceptRelayClosedWhenOthersAnswered', () {
      late Nostr nostr;
      late _ScriptedRelay answering;
      late _ScriptedRelay refusing;
      late NostrClient client;

      setUp(() async {
        nostr = _newNostr();
        answering = _ScriptedRelay('wss://answers.example');
        refusing = _ScriptedRelay('wss://refuses.example');
        expect(await nostr.relayPool.add(answering), isTrue);
        expect(await nostr.relayPool.add(refusing), isTrue);
        client = _clientOver(
          nostr,
          connectedRelays: ['wss://answers.example', 'wss://refuses.example'],
        );
      });

      Future<({List<Event> events, bool timedOut, bool noRelays})> read({
        bool optIn = true,
        Duration timeout = const Duration(seconds: 3),
      }) => client.queryEventsDetailed(
        [_textNotes()],
        useCache: false,
        timeout: timeout,
        requireAllRelaysSettled: true,
        acceptRelayClosedWhenOthersAnswered: optIn,
      );

      /// Has the answering relay send EOSE and the refusing relay [reason] for
      /// the REQ each of them was sent.
      Future<void> answerAndRefuse(String reason) async {
        final answeringSub = await answering.awaitReq(0);
        final refusingSub = await refusing.awaitReq(0);
        await answering.deliver(['EOSE', answeringSub]);
        await refusing.deliver(['CLOSED', refusingSub, reason]);
      }

      test('keeps a CLOSED refusal timed out without the opt-in', () async {
        final pending = read(optIn: false);
        await answerAndRefuse('restricted: members only');

        expect((await pending).timedOut, isTrue);
      });

      test('leaves an error refusal for the caller deferred retry', () async {
        final pending = read();
        await answerAndRefuse('error: unsupported request');

        expect((await pending).timedOut, isTrue);
        expect(answering.reqSubIds, hasLength(1));
        expect(refusing.reqSubIds, hasLength(1));
      });

      test(
        'keeps a strfry-style ERROR: auth-required refusal timed out for a '
        'later attempt to confirm',
        () async {
          // strfry prefixes every CLOSED reason with "ERROR: ", so its NIP-42
          // refusal is categorised `error`, not `auth-required`.
          const reason =
              'ERROR: auth-required: requested filter requires authentication';
          final pending = read();
          await answerAndRefuse(reason);

          expect((await pending).timedOut, isTrue);
          expect(refusing.reqSubIds, hasLength(1));
        },
      );

      for (final reason in const [
        'restricted: members only',
        'blocked: not accepting reads',
        'unsupported: filter contains unknown elements',
      ]) {
        test(
          'settles when the other relay refuses with "$reason"',
          () async {
            final pending = read();
            await answerAndRefuse(reason);

            expect((await pending).timedOut, isFalse);
            expect(answering.reqSubIds, hasLength(1));
            expect(refusing.reqSubIds, hasLength(1));
          },
        );
      }

      test('keeps an auth-required refusal timed out', () async {
        // The pool parks the query for its post-AUTH replay, so the read
        // runs to its deadline rather than settling on the refusal.
        final pending = read(timeout: const Duration(milliseconds: 800));
        await answerAndRefuse('auth-required: authenticate first');

        expect((await pending).timedOut, isTrue);
        expect(refusing.reqSubIds, hasLength(1));
      });

      test(
        'keeps a new ambiguous refusal incomplete without a confirmation read',
        () async {
          final third = _ScriptedRelay('wss://third.example');
          expect(await nostr.relayPool.add(third), isTrue);
          client = _clientOver(
            nostr,
            connectedRelays: [
              'wss://answers.example',
              'wss://refuses.example',
              'wss://third.example',
            ],
          );

          final pending = read();
          final thirdSub = await third.awaitReq(0);
          await answerAndRefuse('error: temporary failure');
          await third.deliver(['EOSE', thirdSub]);

          expect((await pending).timedOut, isTrue);
          expect(answering.reqSubIds, hasLength(1));
          expect(refusing.reqSubIds, hasLength(1));
          expect(third.reqSubIds, hasLength(1));
        },
      );
    });

    group('with acceptRelayClosedWhenOthersAnswered and a scripted pool', () {
      const refusedWithError = QueryResult(
        events: [],
        endedBy: QueryEnd.relayClosed,
        answeredNetworkRelayCount: 1,
        closedRelayReasons: {'wss://refuses.example': 'error'},
      );

      Future<({List<Event> events, bool timedOut, bool noRelays})> readWith(
        _ScriptedReadsNostr nostr,
      ) =>
          _clientOver(
            nostr,
            connectedRelays: ['wss://answers.example', 'wss://refuses.example'],
          ).queryEventsDetailed(
            [_textNotes()],
            useCache: false,
            requireAllRelaysSettled: true,
            acceptRelayClosedWhenOthersAnswered: true,
          );

      test('keeps an error refusal timed out after a single read', () async {
        final nostr = _ScriptedReadsNostr([refusedWithError]);

        final result = await readWith(nostr);

        expect(result.timedOut, isTrue);
        expect(nostr.deadlines, hasLength(1));
      });

      test(
        'keeps an auth-required refusal settled by the auth gate timed out '
        'for a later attempt to confirm',
        () async {
          // A relay with no live AUTH handshake has its gate closed and the
          // read settles on `auth-required`, a gate that may open moments
          // later once a remote signer produces the signature.
          final nostr = _ScriptedReadsNostr([
            const QueryResult(
              events: [],
              endedBy: QueryEnd.relayClosed,
              answeredNetworkRelayCount: 1,
              closedRelayReasons: {'wss://refuses.example': 'auth-required'},
            ),
          ]);

          final result = await readWith(nostr);

          expect(result.timedOut, isTrue);
          expect(nostr.deadlines, hasLength(1));
        },
      );

      test('keeps a read with an unanswered relay timed out', () async {
        final nostr = _ScriptedReadsNostr([
          const QueryResult(
            events: [],
            endedBy: QueryEnd.relayClosed,
            answeredNetworkRelayCount: 1,
            unansweredRelayCount: 1,
            closedRelayReasons: {'wss://refuses.example': 'restricted'},
          ),
        ]);

        final result = await readWith(nostr);

        expect(result.timedOut, isTrue);
        expect(nostr.deadlines, hasLength(1));
      });
    });

    test(
      'leaves a read that was not held for full settlement as it settled',
      () async {
        final nostr = _newNostr();
        final answering = _ScriptedRelay('wss://answers.example');
        final refusing = _ScriptedRelay('wss://refuses.example');
        expect(await nostr.relayPool.add(answering), isTrue);
        expect(await nostr.relayPool.add(refusing), isTrue);
        final client = _clientOver(
          nostr,
          connectedRelays: ['wss://answers.example', 'wss://refuses.example'],
        );

        // Without full settlement a refusal never reports `timedOut`, so the
        // opt-in has nothing to change.
        final pending = client.queryEventsDetailed(
          [_textNotes()],
          useCache: false,
          timeout: const Duration(milliseconds: 800),
          acceptRelayClosedWhenOthersAnswered: true,
        );
        final answeringSub = await answering.awaitReq(0);
        final refusingSub = await refusing.awaitReq(0);
        await answering.deliver(['EOSE', answeringSub]);
        await refusing.deliver([
          'CLOSED',
          refusingSub,
          'error: unsupported request',
        ]);
        final result = await pending;

        expect(result.timedOut, isFalse);
        expect(answering.reqSubIds, hasLength(1));
        expect(refusing.reqSubIds, hasLength(1));
      },
    );

    test('returns events collected before an ambiguous refusal', () async {
      final nostr = _newNostr();
      final answering = _ScriptedRelay('wss://answers.example');
      final refusing = _ScriptedRelay('wss://refuses.example');
      expect(await nostr.relayPool.add(answering), isTrue);
      expect(await nostr.relayPool.add(refusing), isTrue);
      final notes = await _signedNotes(nostr, 2);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://answers.example', 'wss://refuses.example'],
      );

      final pending = client.queryEventsDetailed(
        [_textNotes()],
        useCache: false,
        timeout: const Duration(seconds: 3),
        requireAllRelaysSettled: true,
        acceptRelayClosedWhenOthersAnswered: true,
      );
      final answeringSub = await answering.awaitReq(0);
      final refusingSub = await refusing.awaitReq(0);
      for (final note in notes) {
        await answering.deliver(['EVENT', answeringSub, note.toJson()]);
      }
      await answering.deliver(['EOSE', answeringSub]);
      await refusing.deliver([
        'CLOSED',
        refusingSub,
        'error: unsupported request',
      ]);
      final result = await pending;

      expect(result.timedOut, isTrue);
      expect(answering.reqSubIds, hasLength(1));
      expect(refusing.reqSubIds, hasLength(1));
      expect(
        result.events.map((event) => event.id),
        unorderedEquals(notes.map((note) => note.id)),
      );
    });

    group('keeps an opted-in read timed out', () {
      late Nostr nostr;
      late _ScriptedRelay first;
      late _ScriptedRelay second;
      late NostrClient client;

      setUp(() async {
        nostr = _newNostr();
        first = _ScriptedRelay('wss://first.example');
        second = _ScriptedRelay('wss://second.example');
        expect(await nostr.relayPool.add(first), isTrue);
        expect(await nostr.relayPool.add(second), isTrue);
        client = _clientOver(
          nostr,
          connectedRelays: ['wss://first.example', 'wss://second.example'],
        );
      });

      /// Starts an opted-in read and returns once both relays hold its `REQ`;
      /// the record keeps `await` from flattening the pending `timedOut`.
      Future<({Future<bool> timedOut})> optedInRead({
        Duration timeout = const Duration(seconds: 3),
      }) async {
        final pending = client.queryEventsDetailed(
          [_textNotes()],
          useCache: false,
          timeout: timeout,
          requireAllRelaysSettled: true,
          acceptRelayClosedWhenOthersAnswered: true,
        );
        await first.awaitReq(0);
        await second.awaitReq(0);
        return (timedOut: pending.then((result) => result.timedOut));
      }

      test('when the refusal is a rate limit', () async {
        final read = await optedInRead();
        await first.deliver(['EOSE', first.reqSubIds.single]);
        await second.deliver([
          'CLOSED',
          second.reqSubIds.single,
          'rate-limited: slow down',
        ]);

        expect(await read.timedOut, isTrue);
      });

      test('when every relay refused and none answered', () async {
        final read = await optedInRead();
        await first.deliver([
          'CLOSED',
          first.reqSubIds.single,
          'error: unsupported request',
        ]);
        await second.deliver([
          'CLOSED',
          second.reqSubIds.single,
          'error: unsupported request',
        ]);

        expect(await read.timedOut, isTrue);
        // Settled on its own refusals rather than by running out the
        // deadline.
        expect(first.reqSubIds, hasLength(1));
        expect(second.reqSubIds, hasLength(1));
      });

      test('when another relay dropped its socket', () async {
        final read = await optedInRead(
          timeout: const Duration(milliseconds: 400),
        );
        await first.deliver(['EOSE', first.reqSubIds.single]);
        second.onError('socket closed');

        expect(await read.timedOut, isTrue);
      });

      test('when a refusal still needs confirming', () async {
        final read = await optedInRead();
        await first.deliver([
          'CLOSED',
          first.reqSubIds.single,
          'error: temporary failure',
        ]);
        await second.deliver(['EOSE', second.reqSubIds.single]);

        expect(await read.timedOut, isTrue);
        expect(first.reqSubIds, hasLength(1));
        expect(second.reqSubIds, hasLength(1));
      });

      test('when another relay stayed silent', () async {
        final read = await optedInRead(
          timeout: const Duration(milliseconds: 400),
        );
        await first.deliver(['EOSE', first.reqSubIds.single]);

        expect(await read.timedOut, isTrue);
      });
    });
  });

  group('NostrClient.queryEvents', () {
    test('returns the events a deadline cut short', () async {
      final nostr = _newNostr();
      final relay = _ScriptedRelay('wss://slow.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final notes = await _signedNotes(nostr, 3);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://slow.example'],
      );

      final read = client.queryEvents(
        [_textNotes()],
        useCache: false,
        timeout: const Duration(milliseconds: 400),
      );
      final subId = await relay.awaitReq(0);
      for (final note in notes) {
        await relay.deliver(['EVENT', subId, note.toJson()]);
      }

      expect(
        (await read).map((event) => event.id),
        unorderedEquals(notes.map((note) => note.id)),
      );
    });
  });

  group('NostrClient queryCompletion diagnostics', () {
    test('files one line for a read the relay pool never saw', () async {
      final lines = <RelayDiagnostic>[];
      final nostr = _newNostr(diagnosticsSink: lines.add);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://a.example'],
        diagnosticsSink: lines.add,
      );
      await client.dispose();

      await client.readEvents([_textNotes()]);

      final completions = _completionLines(lines);
      expect(completions, hasLength(1));
      expect(completions.single.relayUrl, 'nostr-client');
      expect(completions.single.level, RelayDiagnosticLevel.warning);
      expect(completions.single.message, contains('noRelay'));
      expect(completions.single.message, contains('kinds: [1]'));
    });

    test('files no line for a read the relay pool judged itself', () async {
      // Both the pool and the client report into this one sink, so a client
      // line for a read the pool already judged would show up as a second
      // entry rather than going unseen.
      final lines = <RelayDiagnostic>[];
      final nostr = _newNostr(diagnosticsSink: lines.add);
      final relay = _ScriptedRelay('wss://slow.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://slow.example'],
        diagnosticsSink: lines.add,
      );

      final read = client.readEvents(
        [_textNotes()],
        useCache: false,
        timeout: const Duration(milliseconds: 400),
      );
      await relay.awaitReq(0);
      final result = await read;

      expect(result.endedBy, QueryEnd.deadline);
      final completions = _completionLines(lines);
      expect(
        completions,
        hasLength(1),
        reason: 'the pool files this read; a client line double-counts it',
      );
      expect(
        completions.single.relayUrl,
        isNot('nostr-client'),
        reason: "the one line is the relay pool's own",
      );
    });
  });

  group('NostrClient.readAllEvents', () {
    test(
      'passes a public relay to the pager without connected relays',
      () async {
        final nostr = _StubPagerNostr(
          const PagedQueryResult(events: [], isComplete: true, pages: 1),
        );
        final client = _clientOver(nostr, connectedRelays: []);

        final result = await client.readAllEvents(
          _textNotes(),
          tempRelays: ['wss://relay.example'],
        );

        expect(result.isComplete, isTrue);
        expect(nostr.seenTempRelays, ['wss://relay.example']);
      },
    );

    test('preserves a missed readable relay on a settled walk', () async {
      final nostr = _StubPagerNostr(
        const PagedQueryResult(
          events: [],
          isComplete: true,
          pages: 1,
          missedReadableRelay: true,
        ),
      );
      final client = _clientOver(nostr, connectedRelays: []);

      final result = await client.readAllEvents(_textNotes());

      expect(result.isComplete, isTrue);
      expect(result.missedReadableRelay, isTrue);
    });

    test('drops a public relay outside the environment', () async {
      final nostr = _StubPagerNostr(
        const PagedQueryResult(events: [], isComplete: true, pages: 1),
      );
      final client = _clientOver(
        nostr,
        connectedRelays: [],
        isRelayAllowed: (url) => url == 'wss://relay.example',
      );

      await client.readAllEvents(
        _textNotes(),
        tempRelays: ['wss://relay.example', 'wss://elsewhere.example'],
      );

      expect(nostr.seenTempRelays, ['wss://relay.example']);
    });

    test('asks one relay alone when told to leave the pool out', () async {
      final nostr = _newNostr();
      final asked = _ScriptedRelay('wss://asked.example');
      final other = _ScriptedRelay('wss://other.example');
      expect(await nostr.relayPool.add(asked), isTrue);
      expect(await nostr.relayPool.add(other), isTrue);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://asked.example', 'wss://other.example'],
      );

      final walk = client.readAllEvents(
        _textNotes(),
        pageTimeout: const Duration(seconds: 1),
        tempRelays: ['wss://asked.example'],
        relayTypes: RelayType.onlyTemp,
      );
      await asked.deliver(['EOSE', await asked.awaitReq(0)]);

      expect((await walk).isComplete, isTrue);
      expect(other.reqSubIds, isEmpty);
    });

    test('walks two pages and stops on the empty page', () async {
      final nostr = _newNostr();
      final relay = _ScriptedRelay('wss://pages.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final notes = await _signedNotes(nostr, 2);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://pages.example'],
      );

      final walk = client.readAllEvents(_textNotes(), pageSize: 10);

      final firstPage = await relay.awaitReq(0);
      for (final note in notes) {
        await relay.deliver(['EVENT', firstPage, note.toJson()]);
      }
      await relay.deliver(['EOSE', firstPage]);

      final secondPage = await relay.awaitReq(1);
      await relay.deliver(['EOSE', secondPage]);

      final result = await walk;

      expect(result.pages, 2);
      expect(result.isComplete, isTrue);
      expect(result.stoppedBy, isNull);
      expect(
        result.events.map((event) => event.id),
        unorderedEquals(notes.map((note) => note.id)),
      );
      expect(
        relay.reqFilters[1].single['until'],
        notes.last.createdAt,
        reason: 'the second page resumes at the oldest event of the first',
      );
    });

    test('settles the relay set before the first page', () async {
      final nostr = _newNostr();
      final relay = _ScriptedRelay('wss://cold.example');
      expect(await nostr.relayPool.add(relay), isTrue);

      final relayManager = _MockRelayManager();
      var connected = false;
      when(
        () => relayManager.connectedRelays,
      ).thenAnswer((_) => connected ? ['wss://cold.example'] : <String>[]);
      when(() => relayManager.diagnosticsSink).thenReturn(null);
      when(relayManager.dispose).thenAnswer((_) async {});
      when(relayManager.retryDisconnectedRelays).thenAnswer((_) async {
        connected = true;
      });
      final client = NostrClient.forTesting(
        nostr: nostr,
        relayManager: relayManager,
      );

      final walk = client.readAllEvents(_textNotes(), pageSize: 10);
      final page = await relay.awaitReq(0);
      await relay.deliver(['EOSE', page]);

      final result = await walk;

      verify(relayManager.retryDisconnectedRelays).called(1);
      expect(result.pages, 1);
      expect(result.isComplete, isTrue);
    });

    test('drops a walked event that does not match the filter', () async {
      // The relay pool gates on the page filter, so a relay cannot put an
      // off-filter event into a walk; this pins the client's own re-check of
      // what the pager handed back, as the one-shot read leg is pinned too.
      final matching = Event(_pubkey, EventKind.textNote, const [], 'kept');
      final offFilter = Event(_pubkey, EventKind.reaction, const [], 'dropped');
      final nostr = _StubPagerNostr(
        PagedQueryResult(
          events: [offFilter, matching],
          isComplete: false,
          pages: 3,
          stoppedBy: QueryEnd.relayClosed,
        ),
      );
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://pages.example'],
      );

      final result = await client.readAllEvents(_textNotes());

      expect(
        result.events.map((event) => event.id),
        [matching.id],
        reason: 'the reaction was never asked for',
      );
      expect(
        (result.pages, result.isComplete, result.stoppedBy),
        (3, false, QueryEnd.relayClosed),
        reason: "how the walk went is the pager's account, not a re-derivation",
      );
    });

    test('bounds a walk given no timeout with a default budget', () async {
      // The walk holds a query-pool slot for its whole length, so omitting a
      // timeout must not leave it unbounded.
      final nostr = _StubPagerNostr(
        const PagedQueryResult(events: [], isComplete: true, pages: 1),
      );
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://pages.example'],
      );
      final before = DateTime.now();

      await client.readAllEvents(_textNotes());

      final deadline = nostr.seenDeadline;
      expect(deadline, isNotNull, reason: 'an omitted timeout still bounds it');
      expect(
        deadline!.difference(before).inSeconds,
        // The budget starts at the client's own `now`, so any stall between
        // the two lands above 120; the upper bound leaves room rather than
        // sitting on the expected value.
        inInclusiveRange(60, 180),
        reason: 'the default budget is minutes, not unbounded and not a page',
      );
    });

    test('leaves a walk asked for no bound unbounded', () async {
      final nostr = _StubPagerNostr(
        const PagedQueryResult(events: [], isComplete: true, pages: 1),
      );
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://pages.example'],
      );

      final result = await client.readAllEvents(_textNotes(), timeout: null);

      // Without this the test passes on a walk that never happened:
      // `seenDeadline` starts null, and every early return leaves it that way.
      expect(
        (result.pages, result.isComplete),
        (1, true),
        reason: 'the pager ran, so a null deadline is its account, not a skip',
      );
      expect(
        nostr.seenDeadline,
        isNull,
        reason: 'an explicit null still asks for maxPages and pageTimeout only',
      );
    });

    test('maps a disposed client to a noRelay stop', () async {
      final nostr = _newNostr();
      final client = _clientOver(nostr, connectedRelays: ['wss://a.example']);
      await client.dispose();

      final result = await client.readAllEvents(_textNotes());

      expect(result.pages, 0);
      expect(result.isComplete, isFalse);
      expect(result.stoppedBy, QueryEnd.noRelay);
      expect(result.events, isEmpty);
    });

    test('maps a query pool closed mid-walk to a deadline stop', () async {
      final nostr = _newNostr();
      final relayManager = _MockRelayManager();
      when(() => relayManager.connectedRelays).thenReturn(const []);
      when(() => relayManager.diagnosticsSink).thenReturn(null);
      when(relayManager.dispose).thenAnswer((_) async {});
      final reconnectGate = Completer<void>();
      when(
        relayManager.retryDisconnectedRelays,
      ).thenAnswer((_) => reconnectGate.future);
      final client = NostrClient.forTesting(
        nostr: nostr,
        relayManager: relayManager,
      );

      final walk = client.readAllEvents(_textNotes());
      await pumpEventQueue();
      await client.dispose();
      reconnectGate.complete();

      final result = await walk;

      expect(result.stoppedBy, QueryEnd.deadline);
      expect(result.pages, 0);
    });

    test('stops on the deadline when no query slot arrives in time', () async {
      final originalMax = NostrClient.maxConcurrentQueries;
      NostrClient.maxConcurrentQueries = 1;
      addTearDown(() => NostrClient.maxConcurrentQueries = originalMax);

      final nostr = _newNostr();
      final relay = _ScriptedRelay('wss://busy.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://busy.example'],
      );

      // Holds the pool's only slot until its own deadline.
      final holding = client.readEvents(
        [_textNotes()],
        useCache: false,
        timeout: const Duration(milliseconds: 300),
      );
      await relay.awaitReq(0);

      final result = await client.readAllEvents(
        _textNotes(),
        timeout: Duration.zero,
      );

      expect(result.stoppedBy, QueryEnd.deadline);
      expect(result.pages, 0);
      expect(
        relay.reqSubIds,
        hasLength(1),
        reason: 'the walk that never got a slot must not have asked anything',
      );
      await holding;
    });

    test(
      'stops without asking when the budget is gone before page 1',
      () async {
        final nostr = _newNostr();
        final relay = _ScriptedRelay('wss://cold.example');
        expect(await nostr.relayPool.add(relay), isTrue);
        final relayManager = _MockRelayManager();
        when(() => relayManager.connectedRelays).thenReturn(const []);
        when(() => relayManager.diagnosticsSink).thenReturn(null);
        when(relayManager.dispose).thenAnswer((_) async {});
        final stalledReconnect = Completer<void>();
        addTearDown(() {
          if (!stalledReconnect.isCompleted) stalledReconnect.complete();
        });
        when(
          relayManager.retryDisconnectedRelays,
        ).thenAnswer((_) => stalledReconnect.future);
        final client = NostrClient.forTesting(
          nostr: nostr,
          relayManager: relayManager,
        );

        final result = await client.readAllEvents(
          _textNotes(),
          timeout: Duration.zero,
        );

        expect(result.pages, 0);
        expect(result.isComplete, isFalse);
        expect(
          result.stoppedBy,
          isNull,
          reason:
              'the pager itself saw the spent deadline and opened no page. '
              'A deadline stop here would mean the slot wait timed out first, '
              'which is the other test',
        );
        expect(
          relay.reqSubIds,
          isEmpty,
          reason: 'a walk with no budget left must not open a page',
        );
      },
    );
  });

  // The query pool throttles REQs to the relays it holds. A read that asks
  // none of them has nothing to throttle, and queueing it behind feed reads
  // only starved it: a recipient-inbox lookup right after a publish was
  // skipped for want of a slot and held the invite (#10004).
  group('NostrClient query pool', () {
    const indexerUrl = 'wss://indexer.example';
    // The recipient-inbox lookup's own shape: a 2s indexer leg, which leaves
    // 1s to win a slot. The occupants outlast that window.
    const lookupTimeout = Duration(seconds: 2);
    const holdFor = Duration(milliseconds: 1500);
    Filter inboxList() => Filter(kinds: const [EventKind.dmRelaysList]);

    test(
      'a temp-only read over relays outside the pool does not wait for a '
      'query slot',
      () async {
        final setup = await _saturatedPool(holdFor: holdFor);
        final pubkey = await setup.nostr.ensurePublicKey();
        final inbox = (await setup.nostr.nostrSigner.signEvent(
          Event(pubkey, EventKind.dmRelaysList, const [
            ['relay', 'wss://inbox.example'],
          ], ''),
        ))!;
        var occupantsDone = false;
        unawaited(setup.occupants.then((_) => occupantsDone = true));

        final read = setup.client.queryEventsDetailed(
          [inboxList()],
          useCache: false,
          tempRelays: const [indexerUrl],
          relayTypes: const [RelayType.temp],
          requireAllRelaysSettled: true,
          timeout: lookupTimeout,
        );
        await pumpEventQueue();
        final indexer = _tempRelayFor(setup.tempRelays, indexerUrl);
        expect(
          indexer,
          isNotNull,
          reason: 'the read must dial the indexer while every slot is held',
        );
        final subId = await indexer!.awaitReq(0);
        expect(occupantsDone, isFalse, reason: 'the pool is still saturated');
        await indexer.deliver(['EVENT', subId, inbox.toJson()]);
        await indexer.deliver(['EOSE', subId]);

        final result = await read;

        expect(result.timedOut, isFalse);
        expect(result.events.map((event) => event.id), [inbox.id]);
        expect(
          setup.pooled.reqSubIds,
          hasLength(NostrClient.maxConcurrentQueries),
          reason: 'the pooled relay was asked nothing beyond the occupants',
        );
        await setup.occupants;
      },
    );

    test(
      'a read that also asks the normal relays stays on the main pool, '
      'whatever its temp relays',
      () async {
        final setup = await _saturatedPool(holdFor: holdFor);

        final result = await setup.client.queryEventsDetailed(
          [inboxList()],
          useCache: false,
          tempRelays: const [indexerUrl],
          relayTypes: const [RelayType.temp, RelayType.normal],
          requireAllRelaysSettled: true,
          timeout: lookupTimeout,
        );

        expect(result.timedOut, isTrue);
        expect(
          _tempRelayFor(setup.tempRelays, indexerUrl),
          isNull,
          reason: 'only a temp-only read may take the outside pool',
        );
        await setup.occupants;
      },
    );

    test(
      'an outside-only read that finds the pools closing mid-call ends as a '
      'skipped read rather than throwing',
      () async {
        final nostr = _newNostr();
        final dbClient = _MockAppDbClient();
        final database = _MockAppDatabase();
        final dao = _MockNostrEventsDao();
        when(() => dbClient.database).thenReturn(database);
        when(() => database.nostrEventsDao).thenReturn(dao);
        final cacheGate = Completer<List<Event>>();
        when(
          () => dao.getEventsByFilter(any()),
        ).thenAnswer((_) => cacheGate.future);
        final relayManager = _MockRelayManager();
        when(() => relayManager.connectedRelays).thenReturn([_pooledRelayUrl]);
        when(
          () => relayManager.configuredRelays,
        ).thenReturn([_pooledRelayUrl]);
        when(() => relayManager.isRelayAllowed(any())).thenReturn(true);
        when(() => relayManager.diagnosticsSink).thenReturn(null);
        when(relayManager.dispose).thenAnswer((_) async {});
        final client = NostrClient.forTesting(
          nostr: nostr,
          relayManager: relayManager,
          dbClient: dbClient,
        );

        // Held at the cache read until both pools have closed.
        final pending = client.readEvents(
          [inboxList()],
          tempRelays: const [indexerUrl],
          relayTypes: const [RelayType.temp],
        );
        await pumpEventQueue();
        await client.dispose();
        cacheGate.complete(const []);

        final result = await pending;

        expect(result.endedBy, QueryEnd.deadline);
        expect(result.events, isEmpty);
      },
    );

    test(
      'an outside-only read whose slot arrives after dispose began is '
      'skipped without reaching the relay',
      () async {
        final setup = await _saturatedPool(holdFor: holdFor, saturate: false);
        // Released inside the queued read's 1s slot window, so its slot
        // arrives while dispose is still waiting for the pool to drain.
        final outsideOccupants = Future.wait([
          for (var i = 0; i < NostrClient.maxConcurrentQueries; i++)
            setup.client.readEvents(
              [inboxList()],
              useCache: false,
              tempRelays: const [indexerUrl],
              relayTypes: const [RelayType.temp],
              timeout: const Duration(milliseconds: 300),
            ),
        ]);
        await pumpEventQueue();
        final indexer = _tempRelayFor(setup.tempRelays, indexerUrl)!;
        await indexer.awaitReq(NostrClient.maxConcurrentQueries - 1);

        final reasons = <String>[];
        final queued = NostrClient.observeSkippedReads(
          () => setup.client.queryEventsDetailed(
            [inboxList()],
            useCache: false,
            tempRelays: const [indexerUrl],
            relayTypes: const [RelayType.temp],
            requireAllRelaysSettled: true,
            timeout: lookupTimeout,
          ),
          onSkipped: reasons.add,
        );
        await pumpEventQueue();
        await setup.client.dispose();

        final result = await queued;
        expect(result.timedOut, isTrue);
        expect(result.events, isEmpty);
        expect(reasons, [contains('query pool closed')]);
        expect(
          indexer.reqSubIds,
          hasLength(NostrClient.maxConcurrentQueries),
          reason: 'a slot that arrives after dispose began must not send a REQ',
        );
        await outsideOccupants;
      },
    );

    test(
      'a pooled read whose slot arrives after dispose began is skipped '
      'without reaching the relay',
      () async {
        final setup = await _saturatedPool(
          holdFor: const Duration(milliseconds: 300),
        );

        final queued = setup.client.queryEventsDetailed(
          [inboxList()],
          useCache: false,
          requireAllRelaysSettled: true,
          timeout: lookupTimeout,
        );
        await pumpEventQueue();
        await setup.client.dispose();

        final result = await queued;
        expect(result.timedOut, isTrue);
        expect(result.events, isEmpty);
        expect(
          setup.pooled.reqSubIds,
          hasLength(NostrClient.maxConcurrentQueries),
          reason: 'a slot that arrives after dispose began must not send a REQ',
        );
        await setup.occupants;
      },
    );

    test('a temp read naming a pool member still waits for a slot', () async {
      final setup = await _saturatedPool(holdFor: holdFor);

      final result = await setup.client.queryEventsDetailed(
        [inboxList()],
        useCache: false,
        // A trailing slash must not make a pool member look like an outsider.
        tempRelays: const ['$_pooledRelayUrl/'],
        relayTypes: const [RelayType.temp],
        requireAllRelaysSettled: true,
        timeout: lookupTimeout,
      );

      expect(result.timedOut, isTrue);
      expect(
        setup.pooled.reqSubIds,
        hasLength(NostrClient.maxConcurrentQueries),
        reason: 'no slot arrived, so the pooled relay must not be asked',
      );
      await setup.occupants;
    });

    test(
      'a temp read naming a pool member beside an outsider still waits',
      () async {
        final setup = await _saturatedPool(holdFor: holdFor);

        final result = await setup.client.queryEventsDetailed(
          [inboxList()],
          useCache: false,
          tempRelays: const [indexerUrl, _pooledRelayUrl],
          relayTypes: const [RelayType.temp],
          requireAllRelaysSettled: true,
          timeout: lookupTimeout,
        );

        expect(result.timedOut, isTrue);
        expect(_tempRelayFor(setup.tempRelays, indexerUrl), isNull);
        expect(
          setup.pooled.reqSubIds,
          hasLength(NostrClient.maxConcurrentQueries),
        );
        await setup.occupants;
      },
    );

    test(
      'an outsider the environment lock drops does not free a read of the '
      'pool members left',
      () async {
        const lockedOut = 'wss://locked-out.example';
        final setup = await _saturatedPool(
          holdFor: holdFor,
          disallowed: {lockedOut},
        );

        final result = await setup.client.queryEventsDetailed(
          [inboxList()],
          useCache: false,
          tempRelays: const [lockedOut, _pooledRelayUrl],
          relayTypes: const [RelayType.temp],
          requireAllRelaysSettled: true,
          timeout: lookupTimeout,
        );

        expect(result.timedOut, isTrue);
        expect(_tempRelayFor(setup.tempRelays, lockedOut), isNull);
        expect(
          setup.pooled.reqSubIds,
          hasLength(NostrClient.maxConcurrentQueries),
          reason: 'only the pool member is asked, so the read keeps the pool',
        );
        await setup.occupants;
      },
    );

    test(
      'a read whose every outsider the environment lock drops still waits',
      () async {
        const lockedOut = 'wss://locked-out.example';
        final setup = await _saturatedPool(
          holdFor: holdFor,
          disallowed: {lockedOut},
        );

        final result = await setup.client.queryEventsDetailed(
          [inboxList()],
          useCache: false,
          tempRelays: const [lockedOut],
          relayTypes: const [RelayType.temp],
          requireAllRelaysSettled: true,
          timeout: lookupTimeout,
        );

        // Nothing it may dial is left, so it reads like any other pooled read
        // the slot never reached, not like a fan-out that ran and found no
        // relay.
        expect(result.timedOut, isTrue);
        expect(result.noRelays, isFalse);
        expect(_tempRelayFor(setup.tempRelays, lockedOut), isNull);
        await setup.occupants;
      },
    );

    test(
      'reads that ask only relays outside the pool are bounded by their own '
      'pool',
      () async {
        final setup = await _saturatedPool(holdFor: holdFor, saturate: false);
        // Outside-only reads the indexer never answers fill every slot their
        // pool has, the way a group send's inbox lookups would.
        final outsideOccupants = Future.wait([
          for (var i = 0; i < NostrClient.maxConcurrentQueries; i++)
            setup.client.readEvents(
              [inboxList()],
              useCache: false,
              tempRelays: const [indexerUrl],
              relayTypes: const [RelayType.temp],
              timeout: holdFor,
            ),
        ]);
        await pumpEventQueue();
        final indexer = _tempRelayFor(setup.tempRelays, indexerUrl)!;
        await indexer.awaitReq(NostrClient.maxConcurrentQueries - 1);

        final waiting = await setup.client.queryEventsDetailed(
          [inboxList()],
          useCache: false,
          tempRelays: const [indexerUrl],
          relayTypes: const [RelayType.temp],
          requireAllRelaysSettled: true,
          timeout: lookupTimeout,
        );

        expect(waiting.timedOut, isTrue);
        expect(
          indexer.reqSubIds,
          hasLength(NostrClient.maxConcurrentQueries),
          reason: 'no slot arrived, so the indexer must not take another REQ',
        );

        // Feed reads still have the main pool to themselves.
        final feed = setup.client.readEvents(
          [_textNotes()],
          useCache: false,
          timeout: const Duration(milliseconds: 300),
        );
        await setup.pooled.awaitReq(0);
        await feed;
        await outsideOccupants;
      },
    );

    test(
      'tells an observer why a read was skipped without being sent',
      () {
        final nostr = _ControlledNostr();
        final manager = _MockRelayManager();
        when(() => manager.connectedRelays).thenReturn([_pooledRelayUrl]);
        when(() => manager.configuredRelays).thenReturn([_pooledRelayUrl]);
        when(() => manager.isRelayAllowed(any())).thenReturn(true);
        when(() => manager.diagnosticsSink).thenReturn(null);
        when(manager.dispose).thenAnswer((_) async {});
        final client = NostrClient.forTesting(
          nostr: nostr,
          relayManager: manager,
        );
        fakeAsync((async) {
          var occupantsDone = false;
          unawaited(
            Future.wait([
              for (var i = 0; i < NostrClient.maxConcurrentQueries; i++)
                client.readEvents(
                  [_textNotes()],
                  useCache: false,
                  timeout: holdFor,
                ),
            ]).then((_) => occupantsDone = true),
          );
          async.flushMicrotasks();
          expect(
            nostr.pendingReads,
            hasLength(NostrClient.maxConcurrentQueries),
          );
          try {
            final reasons = <String>[];
            bool? timedOut;
            unawaited(
              NostrClient.observeSkippedReads(
                () => client.queryEventsDetailed(
                  [inboxList()],
                  useCache: false,
                  tempRelays: const [_pooledRelayUrl],
                  relayTypes: const [RelayType.temp],
                  requireAllRelaysSettled: true,
                  timeout: lookupTimeout,
                ),
                onSkipped: reasons.add,
              ).then((result) => timedOut = result.timedOut),
            );
            async.flushMicrotasks();
            expect(timedOut, isNull);
            async.elapse(lookupTimeout - RelayPool.querySettleWindow);
            expect(timedOut, isTrue);
            expect(reasons, [contains('no query-pool slot arrived')]);
            expect(occupantsDone, isFalse);
            expect(
              nostr.pendingReads,
              hasLength(NostrClient.maxConcurrentQueries),
            );
          } finally {
            for (final read in nostr.pendingReads) {
              read.complete(
                const QueryResult(events: [], endedBy: QueryEnd.complete),
              );
            }
            async.flushMicrotasks();
            expect(occupantsDone, isTrue);
            var disposed = false;
            unawaited(client.dispose().then((_) => disposed = true));
            async.flushMicrotasks();
            expect(disposed, isTrue);
          }
        });
      },
    );

    test(
      'a skipped-read observer that throws leaves the read its answer',
      () async {
        await LogCaptureService().clearAllLogs();
        final setup = await _saturatedPool(
          holdFor: const Duration(milliseconds: 300),
        );

        // The listener is diagnostics, so its failure stays out of the read.
        final despiteThrow = await NostrClient.observeSkippedReads(
          () => setup.client.queryEventsDetailed(
            [inboxList()],
            useCache: false,
            tempRelays: const [_pooledRelayUrl],
            relayTypes: const [RelayType.temp],
            requireAllRelaysSettled: true,
            timeout: const Duration(milliseconds: 200),
          ),
          onSkipped: (_) => throw StateError('listener'),
        );

        expect(despiteThrow.timedOut, isTrue);
        expect(despiteThrow.events, isEmpty);
        expect(
          LogCaptureService().getRecentLogs().map((entry) => entry.message),
          contains(contains('skipped-read listener threw')),
          reason: 'the failure must reach the logs a support export carries',
        );
        await setup.occupants;
      },
    );

    test(
      'does not tell an observer about a read that reached a relay',
      () async {
        final setup = await _saturatedPool(holdFor: holdFor, saturate: false);
        final reasons = <String>[];

        final sent = NostrClient.observeSkippedReads(
          () => setup.client.queryEventsDetailed(
            [inboxList()],
            useCache: false,
            tempRelays: const [indexerUrl],
            relayTypes: const [RelayType.temp],
            requireAllRelaysSettled: true,
            timeout: lookupTimeout,
          ),
          onSkipped: reasons.add,
        );
        await pumpEventQueue();
        final indexer = _tempRelayFor(setup.tempRelays, indexerUrl)!;
        await indexer.deliver(['EOSE', await indexer.awaitReq(0)]);

        expect((await sent).timedOut, isFalse);
        expect(reasons, isEmpty);
      },
    );

    test(
      'a read that also asks the pooled relays still waits, whatever temp '
      'relays it names',
      () async {
        final setup = await _saturatedPool(holdFor: holdFor);

        final result = await setup.client.queryEventsDetailed(
          [inboxList()],
          useCache: false,
          tempRelays: const [indexerUrl],
          requireAllRelaysSettled: true,
          timeout: lookupTimeout,
        );

        expect(result.timedOut, isTrue);
        expect(_tempRelayFor(setup.tempRelays, indexerUrl), isNull);
        expect(
          setup.pooled.reqSubIds,
          hasLength(NostrClient.maxConcurrentQueries),
        );
        await setup.occupants;
      },
    );
  });

  group('NostrClient.storedEventsPossiblyCapped', () {
    test('tells a capped batch before every relay has answered', () async {
      final nostr = _newNostr();
      final capping = _ScriptedRelay('wss://capping.example')
        ..info = RelayInfo('', '', '', '', const [], '', '', maxLimit: 1);
      final slow = _ScriptedRelay('wss://slow.example');
      expect(await nostr.relayPool.add(capping), isTrue);
      expect(await nostr.relayPool.add(slow), isTrue);
      final client = _clientOver(
        nostr,
        connectedRelays: ['wss://capping.example', 'wss://slow.example'],
      );
      final note = (await _signedNotes(nostr, 1)).single;
      final subscription = client
          .subscribe(
            [_textNotes()],
            subscriptionId: 'capped-probe',
            onStoredEventsEnd: (_) {},
          )
          .listen((_) {});
      await pumpEventQueue();

      await capping.deliver(['EVENT', 'capped-probe', note.toJson()]);
      await capping.deliver(['EOSE', 'capped-probe']);

      expect(client.storedEventsPossiblyCapped('capped-probe'), {
        'wss://capping.example': note.createdAt,
      });
      await subscription.cancel();
    });
  });
}
