// ABOUTME: Requires complete trusted-labeler state before exposing previews.
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/moderation_pubkey_resolver.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Client extends Mock implements NostrClient {
  QueryResult? historyOverride;
  Future<QueryResult> Function(List<Filter>)? historyRead;
  int historyReads = 0;
  @override
  Future<QueryResult> readEvents(
    List<Filter> filters, {
    String? subscriptionId,
    List<String>? tempRelays,
    List<int> relayTypes = const [],
    bool sendAfterAuth = false,
    bool useCache = true,
    bool useQueryPool = true,
    Duration timeout = const Duration(seconds: 5),
    bool requireAllRelaysSettled = false,
    Duration? silentRelayTimeout,
    int? maxCollectedEvents,
    int? maxCollectedBytes,
    bool preserveAllPageEvents = false,
  }) async {
    historyReads++;
    if (historyRead case final read?) return read(filters);
    if (historyOverride case final result?) return result;
    final old = await queryEventsDetailed(
      filters,
      requireAllRelaysSettled: requireAllRelaysSettled,
    );
    final capped = old.events.length >= (filters.single.limit ?? 500);
    final queried = relayStatuses.keys.toList();
    return QueryResult(
      relays: [
        if (old.events.isNotEmpty)
          for (final url in queried)
            QueryRelaySummary(
              url: url,
              oldestCreatedAt: old.events
                  .map((e) => e.createdAt)
                  .reduce(
                    (a, b) => a < b ? a : b,
                  ),
              capped: capped,
            ),
      ],
      sentTo: old.noRelays ? const [] : queried,
      confirmedExhaustive: !old.noRelays && !old.timedOut && !capped,
      possiblyCapped: capped,
      events: old.events,
      endedBy: old.noRelays
          ? QueryEnd.noRelay
          : old.timedOut
          ? QueryEnd.deadline
          : QueryEnd.complete,
      answeredNetworkRelayCount: old.noRelays ? 0 : queried.length,
    );
  }
}

class _Auth extends Mock implements AuthService {}

class _Filter extends Fake implements Filter {}

class _Label extends Fake implements Event {
  _Label({this.eventId, this.stamp, this.value = 'profanity'});
  final String value;
  final String? eventId;
  final int? stamp;
  @override
  String get id => eventId ?? 'ab' * 32;
  @override
  String get pubkey => ModerationLabelService.fallbackModerationPubkeyHex;
  @override
  int get kind => 1985;
  @override
  int get createdAt => stamp ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
  @override
  List<List<String>> get tags => [
    ['L', 'content-warning'],
    ['l', value, 'content-warning'],
    ['e', 'cd' * 32],
  ];
}

void main() {
  group('preview label readiness', () {
    late _Client client;
    late ModerationLabelService service;
    late List<StreamController<Event>> tails;
    late List<Event> storedRows;
    late List<List<Filter>> tailFilters;
    late List<String?> requestedTailIds;
    late List<void Function()> eoses;
    late List<void Function()> starts;
    late List<void Function(StoredEventsEnd)> ends;
    late List<void Function(StoredEventsEnd)> rawEnds;
    late List<void Function(SubscriptionCoverage)?> coverageCallbacks;
    late StreamController<Map<String, RelayConnectionStatus>> statuses;
    Map<String, RelayConnectionStatus> statusValue = {};
    var coverageGeneration = 1;
    void reportCoverage({
      Map<String, SubscriptionRelayCoverageState>? states,
      int delivered = 0,
      int? generation,
    }) {
      coverageCallbacks.last?.call(
        SubscriptionCoverage(
          deliveredEventCount: delivered,
          relays:
              (states ??
                      {
                        for (final url in statusValue.keys)
                          url: SubscriptionRelayCoverageState.complete,
                      })
                  .map(
                    (url, state) => MapEntry(
                      url,
                      SubscriptionRelayCoverage(
                        connectionGeneration: generation ?? coverageGeneration,
                        requestRevision: 0,
                        state: state,
                        // Positive fixture states model empty/finish answers.
                        storedEventsComplete:
                            state == SubscriptionRelayCoverageState.complete,
                      ),
                    ),
                  ),
        ),
      );
    }

    ModerationLabelService buildService(
      SharedPreferences preferences, {
      bool observePreviews = true,
      Duration historyBudget =
          ModerationLabelService.defaultLabelerHistoryBudget,
      int maxHistoryPages =
          ModerationLabelService.defaultMaxLabelerHistoryPages,
      int historyPageSize =
          ModerationLabelService.defaultLabelerHistoryPageSize,
    }) {
      final service = ModerationLabelService(
        nostrClient: client,
        authService: _Auth(),
        sharedPreferences: preferences,
        labelerHistoryPageSize: historyPageSize,
        maxLabelerHistoryPages: maxHistoryPages,
        labelerHistoryBudget: historyBudget,
        pubkeyResolver: ModerationPubkeyResolver(
          lookupPubkey: (_) async =>
              ModerationLabelService.fallbackModerationPubkeyHex,
        ),
      );
      if (observePreviews) {
        // These coverage tests model a visible preview surface. The service
        // owns completion of this stream when the fixture disposes it.
        service.previewChanges.listen((_) {});
      }
      return service;
    }

    void completeTail() {
      eoses.last();
      ends.last(const StoredEventsEnd(deliveredEventCount: 0));
    }

    setUpAll(() => registerFallbackValue(<Filter>[_Filter()]));
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      client = _Client();
      tails = [];
      storedRows = [];
      tailFilters = [];
      requestedTailIds = [];
      eoses = [];
      starts = [];
      ends = [];
      rawEnds = [];
      coverageCallbacks = [];
      coverageGeneration = 1;
      statuses = StreamController<Map<String, RelayConnectionStatus>>.broadcast(
        sync: true,
      );
      statusValue = {
        'wss://relay.example': RelayConnectionStatus.connected(
          'wss://relay.example',
        ),
      };
      when(() => client.relayStatuses).thenAnswer((_) => statusValue);
      when(() => client.relayStatusStream).thenAnswer((_) => statuses.stream);
      when(() => client.connectedRelayCount).thenReturn(1);
      when(() => client.retryDisconnectedRelays()).thenAnswer((_) async {});
      when(
        () => client.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: <Event>[], timedOut: false, noRelays: false),
      );
      when(
        () => client.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          onEose: any(named: 'onEose'),
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
          onCoverageChanged: any(named: 'onCoverageChanged'),
        ),
      ).thenAnswer((call) {
        tailFilters.add(call.positionalArguments.first as List<Filter>);
        requestedTailIds.add(call.namedArguments[#subscriptionId] as String?);
        eoses.add(call.namedArguments[#onEose] as void Function());
        final start =
            call.namedArguments[#onStoredEventsStart] as void Function();
        starts.add(() {
          reportCoverage(
            states: {
              for (final url in statusValue.keys)
                url: SubscriptionRelayCoverageState.pending,
            },
          );
          start();
        });
        coverageCallbacks.add(
          call.namedArguments[#onCoverageChanged]
              as void Function(SubscriptionCoverage)?,
        );
        final end =
            call.namedArguments[#onStoredEventsEnd]
                as void Function(StoredEventsEnd);
        rawEnds.add(end);
        // This fixture reports independent coverage after the stored phase.
        // rawEnds remains available to prove the old callback is insufficient.
        ends.add((value) {
          end(value);
          reportCoverage(
            delivered: value.deliveredEventCount,
            states: {
              for (final url in statusValue.keys)
                url: value.possiblyCappedRelays.containsKey(url)
                    ? SubscriptionRelayCoverageState.possiblyCapped
                    : SubscriptionRelayCoverageState.complete,
            },
          );
        });
        final tail = StreamController<Event>(
          onCancel: () {
            // Keep cancellation acknowledgment in the requesting fake zone.
            final cancelled = Completer<void>();
            scheduleMicrotask(cancelled.complete);
            return cancelled.future;
          },
        );
        tails.add(tail);
        // Script actual stored replay from the emitted REQ, including limit:0.
        final filter = (call.positionalArguments.first as List<Filter>).single;
        scheduleMicrotask(() {
          storedRows
              .where(filter.checkEvent)
              .take(filter.limit ?? storedRows.length)
              .forEach(tail.add);
        });
        return tail.stream;
      });
      service = buildService(await SharedPreferences.getInstance());
    });
    tearDown(() async {
      service.dispose();
      await statuses.close();
      for (final tail in tails) {
        await tail.close();
      }
    });
    test(
      'without a preview observer tail epochs keep the ordinary mirror only',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences, observePreviews: false);
          var reads = 0;
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) async {
            reads++;
            return (events: <Event>[], timedOut: false, noRelays: false);
          });
          unawaited(service.initialize());
          async.flushMicrotasks();
          expect(reads, 1);
          completeTail();
          async.flushMicrotasks();
          expect(reads, 1, reason: 'no preview needs a post-EOSE proof');
          coverageGeneration++;
          reportCoverage(
            states: {
              'wss://relay.example': SubscriptionRelayCoverageState.pending,
            },
          );
          reportCoverage();
          async.flushMicrotasks();
          expect(reads, 1);
          tails.last.add(_Label(value: 'nudity'));
          async.flushMicrotasks();
          expect(
            service.getContentWarnings('cd' * 32).single.labelValue,
            'nudity',
          );
          service.dispose();
        });
      },
    );
    test(
      'ordinary reconnect replays a warning missed without preview demand',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences, observePreviews: false);
          var reads = 0;
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((call) async {
            reads++;
            final filter =
                (call.positionalArguments.first as List<Filter>).single;
            return (
              events: storedRows.where(filter.checkEvent).toList(),
              timedOut: false,
              noRelays: false,
            );
          });
          unawaited(service.initialize());
          async.flushMicrotasks();
          completeTail();
          async.flushMicrotasks();
          tails.last.addError(StateError('relay disconnected'));
          async.flushMicrotasks();
          storedRows.add(_Label(value: 'nudity'));
          expect(service.getContentWarnings('cd' * 32), isEmpty);
          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          completeTail();
          async.flushMicrotasks();
          expect(
            service.getContentWarnings('cd' * 32).single.labelValue,
            'nudity',
          );
          expect(
            reads,
            1,
            reason: 'ordinary recent replay needs no full-history proof',
          );
          service.dispose();
        });
      },
    );
    test(
      'the last preview observer retires and a new one renews history proof',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences, observePreviews: false);
          var reads = 0;
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) async {
            reads++;
            return (events: <Event>[], timedOut: false, noRelays: false);
          });
          unawaited(service.initialize());
          async.flushMicrotasks();
          final first = service.previewChanges.listen((_) {});
          final retained = service.previewChanges.listen((_) {});
          async.flushMicrotasks();
          completeTail();
          async.flushMicrotasks();
          expect(reads, 2);
          expect(service.previewLabelsReady(), isTrue);
          unawaited(first.cancel());
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
          unawaited(retained.cancel());
          async.flushMicrotasks();
          coverageGeneration++;
          reportCoverage(
            states: {
              'wss://relay.example': SubscriptionRelayCoverageState.pending,
            },
          );
          reportCoverage();
          async.flushMicrotasks();
          expect(reads, 2, reason: 'all preview consumers have closed');
          expect(service.previewLabelsReady(), isFalse);
          final replacement = service.previewChanges.listen((_) {});
          async.flushMicrotasks();
          expect(reads, 2, reason: 'the new request must settle first');
          expect(service.previewLabelsReady(), isFalse);
          completeTail();
          async.flushMicrotasks();
          expect(reads, 3);
          expect(service.previewLabelsReady(), isTrue);
          unawaited(replacement.cancel());
          service.dispose();
        });
      },
    );
    test(
      'immediate observer replacement still requires a fresh held request',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences, observePreviews: false);
          final first = service.previewChanges.listen((_) {});
          unawaited(service.initialize());
          async.flushMicrotasks();
          completeTail();
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
          final requests = tails.length;
          unawaited(first.cancel());
          final next = service.previewChanges.listen((_) {});
          expect(service.previewLabelsReady(), isFalse);
          async.flushMicrotasks();
          expect(tails, hasLength(requests + 1));
          expect(tailFilters.last.single.limit, 0);
          expect(service.previewLabelsReady(), isFalse);
          completeTail();
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
          unawaited(next.cancel());
          service.dispose();
        });
      },
    );
    for (final paged in [false, true]) {
      for (final reacquire in [false, true]) {
        test(
          'closing preview demand stops ${paged ? 'pages' : 'authors'}; immediate reacquire=$reacquire',
          () async {
            service.dispose();
            final preferences = await SharedPreferences.getInstance();
            fakeAsync((async) {
              service = buildService(
                preferences,
                observePreviews: false,
                historyPageSize: paged ? 2 : 500,
              );
              var recovering = false;
              final reads = <Filter>[];
              final held =
                  Completer<
                    ({List<Event> events, bool timedOut, bool noRelays})
                  >();
              final fresh =
                  Completer<
                    ({List<Event> events, bool timedOut, bool noRelays})
                  >();
              when(
                () => client.queryEventsDetailed(
                  any(),
                  requireAllRelaysSettled: any(
                    named: 'requireAllRelaysSettled',
                  ),
                ),
              ).thenAnswer((call) {
                final filter =
                    (call.positionalArguments.first as List<Filter>).single;
                if (recovering) {
                  reads.add(filter);
                  if (reads.length == 1) return held.future;
                  if (reacquire && reads.length == 2) return fresh.future;
                }
                return Future.value((
                  events: <Event>[],
                  timedOut: false,
                  noRelays: false,
                ));
              });
              unawaited(service.initialize());
              async.flushMicrotasks();
              if (!paged) {
                for (final key in ['11' * 32, '22' * 32]) {
                  unawaited(service.addLabeler(key));
                  async.flushMicrotasks();
                }
              }
              tails.last.add(_Label(eventId: '51' * 32, value: 'nudity'));
              async.flushMicrotasks();
              recovering = true;
              final observer = service.previewChanges.listen((_) {});
              async.flushMicrotasks();
              completeTail();
              async.flushMicrotasks();
              expect(reads, hasLength(1));
              unawaited(observer.cancel());
              final next = reacquire
                  ? service.previewChanges.listen((_) {})
                  : null;
              async.flushMicrotasks();
              final now = clock.now().millisecondsSinceEpoch ~/ 1000;
              held.complete((
                events: [
                  _Label(
                    eventId: '52' * 32,
                    stamp: now - 1,
                    value: 'flashing_lights',
                  ),
                  if (paged)
                    _Label(
                      eventId: '53' * 32,
                      stamp: now - 2,
                      value: 'spoiler',
                    ),
                ],
                timedOut: false,
                noRelays: false,
              ));
              async.flushMicrotasks();
              expect(
                reads,
                hasLength(1),
                reason: 'the old lease cannot issue a next author/page',
              );
              expect(
                service
                    .getContentWarnings('cd' * 32)
                    .map((label) => label.labelValue),
                contains('nudity'),
              );
              expect(
                service
                    .getContentWarnings('cd' * 32)
                    .map((label) => label.labelValue),
                contains('flashing_lights'),
              );
              expect(service.previewLabelsReady(), isFalse);
              if (reacquire) {
                expect(tailFilters.last.single.limit, 0);
                completeTail();
                async.flushMicrotasks();
                expect(
                  reads.length,
                  greaterThan(1),
                  reason: 'only the new settled request may start new work',
                );
                expect(
                  service.previewLabelsReady(),
                  isFalse,
                  reason: 'the new cohort has not completed its own held read',
                );
                fresh.complete((
                  events: <Event>[],
                  timedOut: false,
                  noRelays: false,
                ));
                async.flushMicrotasks();
                expect(service.previewLabelsReady(), isTrue);
                unawaited(next!.cancel());
              } else {
                expect(tailFilters.last.single.limit, isNull);
                expect(tailFilters.last.single.since, isNotNull);
                async.elapse(const Duration(minutes: 5));
                async.flushMicrotasks();
                expect(reads, hasLength(1));
                tails.last.add(_Label(eventId: '54' * 32));
                async.flushMicrotasks();
                expect(
                  service
                      .getContentWarnings('cd' * 32)
                      .map((label) => label.labelValue),
                  contains('profanity'),
                );
              }
              service.dispose();
            });
          },
        );
      }
    }
    test(
      'closing preview demand does not cancel an ordinary cold paged load',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(
            preferences,
            observePreviews: false,
            historyPageSize: 2,
          );
          var reads = 0;
          final held =
              Completer<({List<Event> events, bool timedOut, bool noRelays})>();
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) {
            reads++;
            return reads == 1
                ? held.future
                : Future.value((
                    events: <Event>[],
                    timedOut: false,
                    noRelays: false,
                  ));
          });
          final observer = service.previewChanges.listen((_) {});
          unawaited(service.initialize());
          async.flushMicrotasks();
          expect(reads, 1);
          unawaited(observer.cancel());
          async.flushMicrotasks();
          final now = clock.now().millisecondsSinceEpoch ~/ 1000;
          held.complete((
            events: [
              _Label(eventId: '61' * 32, stamp: now - 1, value: 'nudity'),
              _Label(eventId: '62' * 32, stamp: now - 2, value: 'spoiler'),
            ],
            timedOut: false,
            noRelays: false,
          ));
          async.flushMicrotasks();
          expect(reads, 2);
          expect(
            service
                .getContentWarnings('cd' * 32)
                .map((label) => label.labelValue),
            containsAll(['nudity', 'spoiler']),
          );
          expect(tailFilters.last.single.limit, isNull);
          service.dispose();
        });
      },
    );
    test('a stored history batch publishes one preview refresh', () async {
      service.dispose();
      final preferences = await SharedPreferences.getInstance();
      fakeAsync((async) {
        service = buildService(preferences, observePreviews: false);
        var reads = 0;
        final history =
            Completer<({List<Event> events, bool timedOut, bool noRelays})>();
        when(
          () => client.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer((_) {
          reads++;
          return reads == 2
              ? history.future
              : Future.value((
                  events: <Event>[],
                  timedOut: false,
                  noRelays: false,
                ));
        });
        final revisions = <int>[];
        final observer = service.previewChanges.listen(revisions.add);
        unawaited(service.initialize());
        async.flushMicrotasks();
        completeTail();
        async.flushMicrotasks();
        revisions.clear();
        history.complete((
          events: List.generate(
            20,
            (index) => _Label(
              eventId: index.toRadixString(16).padLeft(64, '0'),
              value: 'custom-$index',
            ),
          ),
          timedOut: false,
          noRelays: false,
        ));
        async.flushMicrotasks();
        expect(service.getContentWarnings('cd' * 32), hasLength(20));
        expect(service.previewLabelsReady(), isTrue);
        expect(revisions, hasLength(1));
        unawaited(observer.cancel());
        service.dispose();
      });
    });
    test(
      'a healthy EOSE resets reconnect delay despite another offline relay',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          statusValue['wss://offline.example'] =
              RelayConnectionStatus.disconnected('wss://offline.example');
          service = buildService(preferences, observePreviews: false);
          unawaited(service.initialize());
          async.flushMicrotasks();
          tails.last.addError(StateError('first drop'));
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          expect(tails, hasLength(2));
          tails.last.addError(StateError('second drop'));
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 4));
          async.flushMicrotasks();
          expect(tails, hasLength(3));
          eoses.last();
          expect(service.previewLabelsReady(), isFalse);
          tails.last.addError(StateError('after healthy EOSE'));
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          expect(tails, hasLength(4));
          service.dispose();
        });
      },
    );
    test(
      'ordinary auth history pages beyond 500 healthy warnings',
      () async {
        service.dispose();
        service = buildService(
          await SharedPreferences.getInstance(),
          observePreviews: false,
        );
        const restricted = 'wss://restricted.example';
        const healthy = 'wss://relay.example';
        statusValue[restricted] = RelayConnectionStatus.connected(restricted);
        final now = clock.now().millisecondsSinceEpoch ~/ 1000;
        final recent = List.generate(
          500,
          (i) => _Label(
            eventId: (i + 1).toRadixString(16).padLeft(64, '0'),
            stamp: now - 3600 - i,
            value: 'custom-$i',
          ),
        );
        final older = _Label(
          eventId: 'fe' * 32,
          stamp: now - 7200,
          value: 'flashing_lights',
        );
        final cursors = <int?>[];
        client.historyRead = (filters) async {
          final until = filters.single.until;
          cursors.add(until);
          final rows = until == null
              ? recent
              : until == recent.last.createdAt
              ? [older]
              : <Event>[];
          return QueryResult(
            events: rows,
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 2,
            sentTo: const [healthy, restricted],
            possiblyCapped: true,
            authRestrictedRelays: const [restricted],
            cappedWithoutEvents: const [restricted],
            relays: [
              if (rows.isNotEmpty)
                QueryRelaySummary(
                  url: healthy,
                  oldestCreatedAt: rows.last.createdAt,
                  capped: until == null,
                  boundaryComplete: until != null,
                ),
            ],
          );
        };
        await service.initialize();
        expect(
          service.getContentWarnings('cd' * 32).map((l) => l.labelValue),
          contains('flashing_lights'),
          reason: 'a healthy warning older than the replay window must load',
        );
        expect(cursors, [null, recent.last.createdAt, older.createdAt]);
        expect(tailFilters.single.single.since, greaterThan(older.createdAt));
        expect(tailFilters.single.single.limit, isNull);
        final reads = client.historyReads;
        await service.subscribeToLabeler(
          ModerationLabelService.fallbackModerationPubkeyHex,
        );
        expect(client.historyReads, reads);
        final observer = service.previewChanges.listen((_) {});
        await pumpEventQueue();
        completeTail();
        await pumpEventQueue();
        expect(service.previewLabelsReady(), isFalse);
        expect(
          service.getContentWarnings('cd' * 32).map((l) => l.labelValue),
          contains('flashing_lights'),
        );
        await observer.cancel();
      },
    );
    test('an auth page cap keeps healthy history retryable', () async {
      service.dispose();
      service = buildService(
        await SharedPreferences.getInstance(),
        observePreviews: false,
        maxHistoryPages: 1,
      );
      client.historyOverride = QueryResult(
        events: [_Label(stamp: 100, eventId: 'aa' * 32)],
        endedBy: QueryEnd.complete,
        answeredNetworkRelayCount: 2,
        sentTo: const ['wss://relay.example', 'wss://restricted.example'],
        possiblyCapped: true,
        authRestrictedRelays: const ['wss://restricted.example'],
        cappedWithoutEvents: const ['wss://restricted.example'],
        relays: const [
          QueryRelaySummary(
            url: 'wss://relay.example',
            oldestCreatedAt: 100,
            capped: true,
          ),
        ],
      );
      await service.initialize();
      expect(tails, isEmpty, reason: 'positive history has not finished');
      expect(service.getContentWarnings('cd' * 32), hasLength(1));
      final reads = client.historyReads;
      client.historyOverride = const QueryResult(
        events: [],
        endedBy: QueryEnd.complete,
        answeredNetworkRelayCount: 1,
        sentTo: ['wss://relay.example'],
        confirmedExhaustive: true,
      );
      await service.subscribeToLabeler(
        ModerationLabelService.fallbackModerationPubkeyHex,
      );
      expect(client.historyReads, reads + 1);
      expect(tails, hasLength(1));
    });
    test('later healthy-page failure after auth remains retryable', () async {
      service.dispose();
      service = buildService(
        await SharedPreferences.getInstance(),
        observePreviews: false,
      );
      client.historyRead = (_) async => client.historyReads == 1
          ? QueryResult(
              events: [_Label(stamp: 100, eventId: 'aa' * 32)],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 2,
              sentTo: const ['wss://relay.example', 'wss://restricted.example'],
              possiblyCapped: true,
              authRestrictedRelays: const ['wss://restricted.example'],
              cappedWithoutEvents: const ['wss://restricted.example'],
              relays: const [
                QueryRelaySummary(
                  url: 'wss://relay.example',
                  oldestCreatedAt: 100,
                  capped: true,
                ),
              ],
            )
          : const QueryResult(events: [], endedBy: QueryEnd.deadline);
      await service.initialize();
      expect(client.historyReads, 2);
      expect(tails, isEmpty, reason: 'positive history has not finished');
      expect(service.getContentWarnings('cd' * 32), hasLength(1));
      client.historyRead = null;
      final reads = client.historyReads;
      await service.subscribeToLabeler(
        ModerationLabelService.fallbackModerationPubkeyHex,
      );
      expect(client.historyReads, reads + 1);
      expect(tails, hasLength(1));
    });
    test(
      'a newly configured relay refusal retries the existing request',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences, observePreviews: false);
          unawaited(service.initialize());
          async.flushMicrotasks();
          const added = 'wss://added.example';
          statusValue[added] = RelayConnectionStatus.connected(added);
          reportCoverage(
            states: {
              'wss://relay.example': SubscriptionRelayCoverageState.complete,
              added: SubscriptionRelayCoverageState.closed,
            },
          );
          eoses.last();
          tails.last.add(_Label(eventId: 'ad' * 32));
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          expect(tails, hasLength(2));
          expect(service.getContentWarnings('cd' * 32), hasLength(1));
          reportCoverage(
            states: {
              'wss://relay.example': SubscriptionRelayCoverageState.complete,
              added: SubscriptionRelayCoverageState.closed,
            },
          );
          statusValue.remove(added);
          reportCoverage();
          async.elapse(const Duration(minutes: 2));
          async.flushMicrotasks();
          expect(
            tails,
            hasLength(2),
            reason: 'removed relay cancels its retry',
          );
          tails.last.addError(StateError('drop after in-place relay removal'));
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          expect(tails, hasLength(3));
          service.dispose();
        });
      },
    );
    test('a removed refused relay does not poison a later request', () async {
      service.dispose();
      final preferences = await SharedPreferences.getInstance();
      fakeAsync((async) {
        const refused = 'wss://refused.example';
        statusValue[refused] = RelayConnectionStatus.connected(refused);
        service = buildService(preferences, observePreviews: false);
        unawaited(service.initialize());
        async.flushMicrotasks();
        for (final delay in [2, 4]) {
          reportCoverage(
            states: {
              'wss://relay.example': SubscriptionRelayCoverageState.complete,
              refused: SubscriptionRelayCoverageState.closed,
            },
          );
          async.elapse(Duration(seconds: delay));
          async.flushMicrotasks();
        }
        reportCoverage(
          states: {
            'wss://relay.example': SubscriptionRelayCoverageState.complete,
            refused: SubscriptionRelayCoverageState.closed,
          },
        );
        statusValue.remove(refused);
        // The queued next request snapshots the now smaller intended cohort.
        async.elapse(const Duration(seconds: 8));
        async.flushMicrotasks();
        eoses.last();
        final count = tails.length;
        tails.last.addError(StateError('drop after relay removal'));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 2));
        async.flushMicrotasks();
        expect(tails, hasLength(count + 1));
        service.dispose();
      });
    });
    for (final refusal in [
      SubscriptionRelayCoverageState.closed,
      SubscriptionRelayCoverageState.authBlocked,
    ]) {
      for (final eoseFirst in [false, true]) {
        test(
          'ordinary $refusal backs off despite healthy EOSE and events; EOSE first=$eoseFirst',
          () async {
            service.dispose();
            final preferences = await SharedPreferences.getInstance();
            fakeAsync((async) {
              const refused = 'wss://refused.example';
              statusValue[refused] = RelayConnectionStatus.connected(refused);
              service = buildService(preferences, observePreviews: false);
              unawaited(service.initialize());
              async.flushMicrotasks();
              var cycle = 0;
              for (final seconds in [2, 4, 8, 16, 32, 60, 60]) {
                if (eoseFirst) eoses.last();
                reportCoverage(
                  states: {
                    'wss://relay.example':
                        SubscriptionRelayCoverageState.complete,
                    refused: refusal,
                  },
                );
                if (!eoseFirst) eoses.last();
                tails.last.add(
                  _Label(
                    eventId: (++cycle).toRadixString(16).padLeft(64, '0'),
                    value: 'custom-$cycle',
                  ),
                );
                async.flushMicrotasks();
                expect(
                  service
                      .getContentWarnings('cd' * 32)
                      .map((l) => l.labelValue),
                  contains('custom-$cycle'),
                );
                final count = tails.length;
                async.elapse(Duration(seconds: seconds - 1));
                async.flushMicrotasks();
                expect(tails, hasLength(count));
                async.elapse(const Duration(seconds: 1));
                async.flushMicrotasks();
                expect(tails, hasLength(count + 1));
                expect(tailFilters.last.single.limit, isNull);
              }
              // A refusal recovers on this same held request: cancel its queued
              // rebuild, then let a later ordinary stream drop start at 2s.
              reportCoverage(
                states: {
                  'wss://relay.example':
                      SubscriptionRelayCoverageState.complete,
                  refused: refusal,
                },
              );
              reportCoverage();
              final count = tails.length;
              async.elapse(const Duration(minutes: 2));
              async.flushMicrotasks();
              expect(tails, hasLength(count));
              tails.last.addError(StateError('drop after actual recovery'));
              async.flushMicrotasks();
              async.elapse(const Duration(seconds: 1));
              async.flushMicrotasks();
              expect(tails, hasLength(count));
              async.elapse(const Duration(seconds: 1));
              async.flushMicrotasks();
              expect(tails, hasLength(count + 1));
              service.dispose();
            });
          },
        );
      }
    }
    for (final scenario in [
      (bound: 'page', firstAuth: false, retryAuth: false),
      (bound: 'time', firstAuth: false, retryAuth: false),
      (bound: 'deadline', firstAuth: false, retryAuth: false),
      (bound: 'page', firstAuth: true, retryAuth: false),
      (bound: 'page', firstAuth: true, retryAuth: true),
    ]) {
      test(
        'incomplete retry accumulates warnings: $scenario',
        () async {
          service.dispose();
          final restrictedRelay = scenario.firstAuth || scenario.retryAuth;
          if (restrictedRelay) {
            statusValue['wss://restricted.example'] =
                RelayConnectionStatus.connected('wss://restricted.example');
          }
          service = buildService(
            await SharedPreferences.getInstance(),
            maxHistoryPages: 1,
            historyBudget: scenario.bound == 'time'
                ? Duration.zero
                : ModerationLabelService.defaultLabelerHistoryBudget,
          );
          final first = _Label(eventId: 'a1' * 32, stamp: 100, value: 'nudity');
          final second = _Label(
            eventId: 'b2' * 32,
            stamp: 90,
            value: 'spoiler',
          );
          QueryResult partial(Event event, bool auth) => QueryResult(
            events: [event],
            endedBy: scenario.bound == 'deadline'
                ? QueryEnd.deadline
                : QueryEnd.complete,
            answeredNetworkRelayCount: scenario.bound == 'deadline'
                ? 0
                : restrictedRelay
                ? 2
                : 1,
            unansweredRelayCount: scenario.bound == 'deadline' ? 1 : 0,
            sentTo: [
              'wss://relay.example',
              if (restrictedRelay) 'wss://restricted.example',
            ],
            possiblyCapped: true,
            authRestrictedRelays: [if (auth) 'wss://restricted.example'],
            cappedWithoutEvents: [if (auth) 'wss://restricted.example'],
            relays: [
              QueryRelaySummary(
                url: 'wss://relay.example',
                oldestCreatedAt: event.createdAt,
                capped: true,
              ),
            ],
          );
          List<String> warnings() => service
              .getContentWarnings('cd' * 32)
              .map((label) => label.labelValue)
              .toList();
          client.historyOverride = partial(first, scenario.firstAuth);
          await service.initialize();
          expect(warnings(), ['nudity']);
          expect(service.previewLabelsReady(), isFalse);
          expect(tails, isEmpty);
          client.historyOverride = partial(second, scenario.retryAuth);
          await service.subscribeToLabeler(
            ModerationLabelService.fallbackModerationPubkeyHex,
          );
          expect(warnings(), unorderedEquals(['nudity', 'spoiler']));
          expect(service.previewLabelsReady(), isFalse);
          expect(
            tails,
            isEmpty,
            reason: 'positive history is still unfinished',
          );
          // Replaying the same partial page must neither duplicate it nor erase A.
          await service.subscribeToLabeler(
            ModerationLabelService.fallbackModerationPubkeyHex,
          );
          expect(warnings(), unorderedEquals(['nudity', 'spoiler']));
          client.historyOverride = const QueryResult(
            events: [],
            endedBy: QueryEnd.deadline,
          );
          await service.subscribeToLabeler(
            ModerationLabelService.fallbackModerationPubkeyHex,
          );
          expect(warnings(), unorderedEquals(['nudity', 'spoiler']));
          expect(service.previewLabelsReady(), isFalse);
          statusValue.remove('wss://restricted.example');
          client.historyOverride = QueryResult(
            events: [second],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            sentTo: const ['wss://relay.example'],
            confirmedExhaustive: true,
          );
          await service.subscribeToLabeler(
            ModerationLabelService.fallbackModerationPubkeyHex,
          );
          expect(warnings(), [
            'spoiler',
          ], reason: 'complete initial retry replaces obsolete A');
          expect(tails, hasLength(1));
          expect(
            service.previewLabelsReady(),
            isFalse,
            reason: 'the new live tail has not established its own proof',
          );
        },
      );
    }
    test('complete initial retry replaces obsolete partial warnings', () async {
      service.dispose();
      service = buildService(await SharedPreferences.getInstance());
      client.historyOverride = QueryResult(
        events: [_Label(eventId: 'c3' * 32, value: 'nudity')],
        endedBy: QueryEnd.deadline,
      );
      await service.initialize();
      client.historyOverride = QueryResult(
        events: [_Label(eventId: 'd4' * 32, value: 'spoiler')],
        endedBy: QueryEnd.complete,
        answeredNetworkRelayCount: 1,
        sentTo: const ['wss://relay.example'],
        confirmedExhaustive: true,
      );
      await service.subscribeToLabeler(
        ModerationLabelService.fallbackModerationPubkeyHex,
      );
      expect(service.getContentWarnings('cd' * 32).map((l) => l.labelValue), [
        'spoiler',
      ]);
      expect(service.previewLabelsReady(), isFalse);
    });
    test(
      'a complete empty initial retry removes obsolete partial warnings',
      () async {
        service.dispose();
        service = buildService(await SharedPreferences.getInstance());
        client.historyOverride = QueryResult(
          events: [_Label(eventId: 'f6' * 32, value: 'nudity')],
          endedBy: QueryEnd.deadline,
        );
        await service.initialize();
        client.historyOverride = const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
          sentTo: ['wss://relay.example'],
          confirmedExhaustive: true,
        );
        await service.subscribeToLabeler(
          ModerationLabelService.fallbackModerationPubkeyHex,
        );
        expect(service.getContentWarnings('cd' * 32), isEmpty);
        expect(tails, hasLength(1));
        expect(service.previewLabelsReady(), isFalse);
      },
    );
    test(
      'a completed live refresh retains a warning received while reading',
      () async {
        service.dispose();
        service = buildService(
          await SharedPreferences.getInstance(),
          observePreviews: false,
        );
        client.historyOverride = const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
          sentTo: ['wss://relay.example'],
          confirmedExhaustive: true,
        );
        await service.initialize();
        final initialReads = client.historyReads;
        final pending = Completer<QueryResult>();
        client.historyRead = (_) => pending.future;
        final observer = service.previewChanges.listen((_) {});
        await pumpEventQueue();
        completeTail();
        await pumpEventQueue();
        expect(client.historyReads, initialReads + 1);
        tails.last.add(_Label(eventId: 'f7' * 32, value: 'nudity'));
        await pumpEventQueue();
        expect(service.getContentWarnings('cd' * 32).map((l) => l.labelValue), [
          'nudity',
        ]);
        pending.complete(
          const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            sentTo: ['wss://relay.example'],
            confirmedExhaustive: true,
          ),
        );
        await pumpEventQueue();
        expect(service.getContentWarnings('cd' * 32).map((l) => l.labelValue), [
          'nudity',
        ]);
        expect(
          tails,
          hasLength(2),
          reason: 'the proved held request stays current',
        );
        await observer.cancel();
      },
    );
    test(
      'empty incomplete retry keeps warnings and preview readiness unknown',
      () async {
        service.dispose();
        service = buildService(await SharedPreferences.getInstance());
        client.historyOverride = QueryResult(
          events: [_Label(eventId: 'e5' * 32, value: 'nudity')],
          endedBy: QueryEnd.deadline,
        );
        await service.initialize();
        client.historyOverride = const QueryResult(
          events: [],
          endedBy: QueryEnd.deadline,
        );
        await service.subscribeToLabeler(
          ModerationLabelService.fallbackModerationPubkeyHex,
        );
        expect(service.getContentWarnings('cd' * 32).map((l) => l.labelValue), [
          'nudity',
        ]);
        expect(service.previewLabelsReady(), isFalse);
        expect(tails, isEmpty);
      },
    );
    test(
      'restricted history augments warnings from an earlier partial read',
      () async {
        service.dispose();
        service = buildService(
          await SharedPreferences.getInstance(),
          observePreviews: false,
        );
        client.historyOverride = QueryResult(
          events: [_Label(eventId: '41' * 32, value: 'nudity')],
          endedBy: QueryEnd.deadline,
        );
        await service.initialize();
        expect(
          service.getContentWarnings('cd' * 32).single.labelValue,
          'nudity',
        );
        client.historyOverride = QueryResult(
          events: [_Label(eventId: '42' * 32, value: 'spoiler')],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
          sentTo: const ['wss://relay.example'],
          possiblyCapped: true,
          authRestrictedRelays: const ['wss://relay.example'],
        );
        await service.subscribeToLabeler(
          ModerationLabelService.fallbackModerationPubkeyHex,
        );
        expect(
          service
              .getContentWarnings('cd' * 32)
              .map((label) => label.labelValue),
          containsAll(['nudity', 'spoiler']),
        );
        expect(tails, hasLength(1));
        tails.last.add(_Label(eventId: '43' * 32));
        await pumpEventQueue();
        expect(
          service
              .getContentWarnings('cd' * 32)
              .map((label) => label.labelValue),
          containsAll(['nudity', 'spoiler', 'profanity']),
        );
      },
    );
    for (final hasStoredRows in [false, true]) {
      test(
        'auth-restricted ${hasStoredRows ? 'nonempty' : 'empty'} history keeps live warnings without certifying previews',
        () async {
          service.dispose();
          final preferences = await SharedPreferences.getInstance();
          service = buildService(preferences, observePreviews: false);
          statusValue['wss://healthy.example'] =
              RelayConnectionStatus.connected('wss://healthy.example');
          final known = _Label(eventId: '11' * 32, value: 'spoiler');
          client.historyRead = (filters) async {
            final until = filters.single.until;
            final hasRows =
                hasStoredRows && (until == null || known.createdAt <= until);
            return QueryResult(
              events: [if (hasRows) known],
              endedBy: QueryEnd.complete,
              answeredNetworkRelayCount: 2,
              sentTo: const ['wss://relay.example', 'wss://healthy.example'],
              possiblyCapped: true,
              authRestrictedRelays: const ['wss://relay.example'],
              cappedWithoutEvents: hasRows
                  ? const []
                  : const ['wss://relay.example'],
              relays: [
                if (hasRows)
                  QueryRelaySummary(
                    url: 'wss://relay.example',
                    oldestCreatedAt: known.createdAt,
                    capped: true,
                    authRestricted: true,
                  ),
              ],
            );
          };
          await service.initialize();
          expect(
            tails,
            hasLength(1),
            reason: 'authorization limits history, not healthy live deliveries',
          );
          final admittedReads = client.historyReads;
          await service.subscribeToLabeler(
            ModerationLabelService.fallbackModerationPubkeyHex,
          );
          expect(
            client.historyReads,
            admittedReads,
            reason: 'ordinary subscription is already admitted; only fresh preview epochs retry certification',
          );
          tails.last.add(_Label(eventId: '22' * 32, value: 'nudity'));
          await pumpEventQueue();
          expect(
            service
                .getContentWarnings('cd' * 32)
                .map((label) => label.labelValue),
            contains('nudity'),
          );
          final observer = service.previewChanges.listen((_) {});
          await pumpEventQueue();
          completeTail();
          await pumpEventQueue();
          expect(service.previewLabelsReady(), isFalse);
          expect(
            service
                .getContentWarnings('cd' * 32)
                .map((label) => label.labelValue),
            contains('nudity'),
            reason: 'a later restricted history must not erase a known live warning',
          );
          tails.last.add(_Label(eventId: '33' * 32, value: 'flashing_lights'));
          await pumpEventQueue();
          expect(
            service
                .getContentWarnings('cd' * 32)
                .map((label) => label.labelValue),
            contains('flashing_lights'),
          );
          await observer.cancel();
        },
      );
    }
    test(
      'the shared mirror retains warnings beyond 500 stored events',
      () async {
        await service.initialize();
        final now = clock.now().millisecondsSinceEpoch ~/ 1000;
        final labels = List.generate(
          501,
          (index) => _Label(
            eventId: index.toRadixString(16).padLeft(64, '0'),
            stamp: now + 500 - index,
            value: index == 500 ? 'nudity' : 'spoiler',
          ),
        );
        // These are newly received events after the live-only stored phase.
        completeTail();
        await pumpEventQueue();
        await pumpEventQueue();
        final limit = tailFilters.single.single.limit;
        labels.forEach(tails.single.add);
        await pumpEventQueue();
        expect(
          service
              .getContentWarnings('cd' * 32)
              .map((label) => label.labelValue),
          contains('nudity'),
        );
        expect(limit, 0);
      },
    );
    test(
      'a complete tail admits backdated labels synced after history',
      () async {
        final opened = DateTime.utc(2026, 12, 10);
        await withClock(Clock(() => opened), () async {
          await service.initialize();
          completeTail();
          await pumpEventQueue();
          await pumpEventQueue();
          expect(service.previewLabelsReady(), isTrue);
          final late = _Label(
            eventId: '77' * 32,
            stamp: opened.millisecondsSinceEpoch ~/ 1000 - 86400,
            value: 'nudity',
          );
          // The SDK filters live arrivals using this actual REQ, even after
          // its empty stored answer has been certified.
          expect(tailFilters.last.single.checkEvent(late), isTrue);
          tails.last.add(late);
          await pumpEventQueue();
          expect(
            service.getContentWarnings('cd' * 32).map((l) => l.labelValue),
            contains('nudity'),
          );
        });
      },
    );

    test(
      'live-only completeness waits for post-EOSE history and stays bounded',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences);
          var reads = 0;
          final history =
              Completer<({List<Event> events, bool timedOut, bool noRelays})>();
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) {
            reads++;
            if (reads == 2) return history.future;
            return Future.value((
              events: <Event>[],
              timedOut: false,
              noRelays: false,
            ));
          });
          unawaited(service.initialize());
          async.flushMicrotasks();
          final request = tailFilters.single.single;
          expect(request.since, isNull);
          expect(request.limit, 0);
          completeTail();
          async.flushMicrotasks();
          expect(reads, 2);
          expect(
            service.previewLabelsReady(),
            isFalse,
            reason: 'an empty live-only EOSE did not retrieve history',
          );
          final label = _Label(eventId: '88' * 32, stamp: 1, value: 'nudity');
          expect(request.checkEvent(label), isTrue);
          tails.single.add(label);
          async.flushMicrotasks();
          history.complete((
            events: <Event>[],
            timedOut: false,
            noRelays: false,
          ));
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
          expect(service.getContentWarnings('cd' * 32), hasLength(1));
          for (var i = 0; i < 288; i++) {
            async.elapse(const Duration(minutes: 5));
            tails.single.add(label);
            async.flushMicrotasks();
            expect(service.previewLabelsReady(), isTrue);
          }
          expect(reads, 2);
          expect(tails, hasLength(1));
          expect(service.getContentWarnings('cd' * 32), hasLength(1));
          coverageGeneration++;
          reportCoverage(
            states: {
              'wss://relay.example': SubscriptionRelayCoverageState.pending,
            },
          );
          expect(service.previewLabelsReady(), isFalse);
          reportCoverage();
          async.flushMicrotasks();
          expect(reads, 3);
          expect(service.previewLabelsReady(), isTrue);
          expect(tails, hasLength(1));
          service.dispose();
        });
      },
    );

    test('rebuilt tails delegate fresh wire identities to the SDK', () async {
      await service.initialize();
      expect(requestedTailIds.single, isNull);
    });
    test('legacy stored callbacks cannot attest relay coverage', () async {
      await service.initialize();
      eoses.last();
      rawEnds.last(const StoredEventsEnd(deliveredEventCount: 0));
      expect(service.previewLabelsReady(), isFalse);
      reportCoverage();
      await pumpEventQueue();
      expect(service.previewLabelsReady(), isTrue);
    });
    test('a refused required relay never counts as covered', () async {
      statusValue['wss://other.example'] = RelayConnectionStatus.connected(
        'wss://other.example',
      );
      await service.initialize();
      eoses.last();
      rawEnds.last(const StoredEventsEnd(deliveredEventCount: 0));
      reportCoverage(
        states: {
          'wss://relay.example': SubscriptionRelayCoverageState.complete,
          'wss://other.example': SubscriptionRelayCoverageState.closed,
        },
      );
      expect(service.previewLabelsReady(), isFalse);
    });
    test('a late relay refusal retires ready previews', () async {
      await service.initialize();
      completeTail();
      await pumpEventQueue();
      expect(service.previewLabelsReady(), isTrue);
      reportCoverage(
        states: {
          'wss://relay.example': SubscriptionRelayCoverageState.closed,
        },
      );
      expect(service.previewLabelsReady(), isFalse);
    });
    test('an empty reconnect EOSE restores complete coverage', () async {
      await service.initialize();
      completeTail();
      await pumpEventQueue();
      expect(service.previewLabelsReady(), isTrue);
      statusValue = {
        'wss://relay.example': RelayConnectionStatus.disconnected(
          'wss://relay.example',
        ),
      };
      statuses.add(statusValue);
      expect(service.previewLabelsReady(), isFalse);
      reportCoverage(
        states: {
          'wss://relay.example': SubscriptionRelayCoverageState.pending,
        },
        generation: 2,
      );
      statusValue = {
        'wss://relay.example': RelayConnectionStatus.connected(
          'wss://relay.example',
        ),
      };
      statuses.add(statusValue);
      expect(service.previewLabelsReady(), isFalse);
      eoses.last();
      reportCoverage(generation: 2);
      await pumpEventQueue();
      expect(service.previewLabelsReady(), isTrue);
    });
    test(
      'lagging socket status requires fresh current-epoch history',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences);
          unawaited(service.initialize());
          async.flushMicrotasks();
          completeTail();
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
          reportCoverage(
            states: {
              'wss://relay.example': SubscriptionRelayCoverageState.pending,
            },
            generation: 2,
          );
          reportCoverage(generation: 2);
          statuses.add({
            'wss://relay.example': RelayConnectionStatus.disconnected(
              'wss://relay.example',
            ),
          });
          expect(service.previewLabelsReady(), isFalse);
          statuses.add(statusValue);
          async.flushMicrotasks();
          // The read started before the status loss cannot certify this epoch;
          // its incomplete result uses the existing four-second retry step.
          expect(service.previewLabelsReady(), isFalse);
          async.elapse(const Duration(seconds: 4));
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
        });
      },
    );
    test('coverage waits until queued labels have applied', () async {
      await service.initialize();
      reportCoverage(delivered: 1);
      expect(service.previewLabelsReady(), isFalse);
      tails.last.add(_Label());
      await pumpEventQueue();
      expect(service.getContentWarnings('cd' * 32), isNotEmpty);
      expect(service.previewLabelsReady(), isTrue);
    });
    test('expired replay automatically reloads history without dropping known warnings', () async {
      service.dispose();
      final preferences = await SharedPreferences.getInstance();
      fakeAsync((async) {
        service = buildService(preferences);
        final pending =
            <Completer<({List<Event> events, bool timedOut, bool noRelays})>>[];
        var initialReads = 0;
        when(
          () => client.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer((_) {
          if (initialReads++ < 2) {
            return Future.value((
              events: <Event>[],
              timedOut: false,
              noRelays: false,
            ));
          }
          final page =
              Completer<({List<Event> events, bool timedOut, bool noRelays})>();
          pending.add(page);
          return page.future;
        });
        unawaited(service.initialize());
        async.flushMicrotasks();
        completeTail();
        async.flushMicrotasks();
        expect(service.previewLabelsReady(), isTrue);
        final start = clock.now().millisecondsSinceEpoch ~/ 1000;
        final first = _Label(
          eventId: '11' * 32,
          stamp: start + 600,
          value: 'spoiler',
        );
        final older = _Label(
          eventId: '22' * 32,
          stamp: start + 60,
          value: 'nudity',
        );
        final extra = _Label(
          eventId: '33' * 32,
          stamp: start + 90,
          value: 'violence',
        );
        starts.last();
        tails.last.add(first);
        async.flushMicrotasks();
        async.elapse(
          ModerationLabelService.defaultTailReplayMaxDuration +
              const Duration(seconds: 1),
        );
        tails.last.add(older);
        ends.last(const StoredEventsEnd(deliveredEventCount: 2));
        async.flushMicrotasks();
        expect(service.previewLabelsReady(), isFalse);
        async.elapse(const Duration(seconds: 2));
        async.flushMicrotasks();
        expect(pending, hasLength(1));
        pending.single.complete((
          events: <Event>[extra],
          timedOut: true,
          noRelays: false,
        ));
        async.flushMicrotasks();
        expect(
          service
              .getContentWarnings('cd' * 32)
              .map((label) => label.labelValue),
          containsAll(['spoiler', 'nudity', 'violence']),
        );
        expect(service.previewLabelsReady(), isFalse);
        async.elapse(const Duration(seconds: 4));
        async.flushMicrotasks();
        expect(pending, hasLength(2));
        pending.last.complete((
          events: <Event>[first, older, extra],
          timedOut: false,
          noRelays: false,
        ));
        async.flushMicrotasks();
        async.elapse(Duration.zero);
        async.flushMicrotasks();
        // This post-EOSE history walk bridges the original continuous tail.
        expect(tails, hasLength(1));
        expect(service.getContentWarnings('cd' * 32), hasLength(3));
        expect(service.previewLabelsReady(), isTrue);
      });
    });
    test(
      'a newly required relay needs its full history before previews recover',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences);
          var reads = 0;
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) async {
            reads++;
            return (events: <Event>[], timedOut: false, noRelays: false);
          });
          unawaited(service.initialize());
          async.flushMicrotasks();
          completeTail();
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
          expect(reads, 2);
          statusValue['wss://other.example'] = RelayConnectionStatus.connected(
            'wss://other.example',
          );
          statuses.add(statusValue);
          reportCoverage();
          expect(service.previewLabelsReady(), isFalse);
          async.elapse(const Duration(seconds: 2));
          async.flushMicrotasks();
          expect(reads, 3);
          completeTail();
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
        });
      },
    );
    test('a silent replay reaches its deadline and refreshes without another event', () async {
      service.dispose();
      final preferences = await SharedPreferences.getInstance();
      fakeAsync((async) {
        service = buildService(preferences);
        var reads = 0;
        when(
          () => client.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer((_) async {
          reads++;
          return (events: <Event>[], timedOut: false, noRelays: false);
        });
        unawaited(service.initialize());
        async.flushMicrotasks();
        completeTail();
        async.flushMicrotasks();
        expect(reads, 2);
        expect(service.previewLabelsReady(), isTrue);
        starts.last();
        expect(service.previewLabelsReady(), isFalse);
        async.elapse(
          ModerationLabelService.defaultTailReplayMaxDuration +
              const Duration(seconds: 2),
        );
        async.flushMicrotasks();
        expect(reads, 3);
        completeTail();
        async.flushMicrotasks();
        expect(service.previewLabelsReady(), isTrue);
      });
    });
    test(
      'a pending socket replay owns a deadline without any stored callback',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences);
          var reads = 0;
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) async {
            reads++;
            return (events: <Event>[], timedOut: false, noRelays: false);
          });
          unawaited(service.initialize());
          async.flushMicrotasks();
          completeTail();
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);

          // A completed request must not start recovery during the offline
          // gap, even though the SDK reports disconnected coverage first.
          reportCoverage(
            states: {
              'wss://relay.example':
                  SubscriptionRelayCoverageState.disconnected,
            },
          );
          async.elapse(
            ModerationLabelService.defaultTailReplayMaxDuration +
                const Duration(seconds: 2),
          );
          async.flushMicrotasks();
          expect(reads, 2);

          // A socket resend reports pending before EVENT, EOSE or CLOSED. It
          // need not invoke onStoredEventsStart at all.
          coverageGeneration++;
          reportCoverage(
            states: {
              'wss://relay.example': SubscriptionRelayCoverageState.pending,
            },
          );
          expect(service.previewLabelsReady(), isFalse);
          async.elapse(
            ModerationLabelService.defaultTailReplayMaxDuration +
                const Duration(seconds: 2),
          );
          async.flushMicrotasks();

          expect(reads, 3);
          expect(tails, hasLength(2));
          expect(service.previewLabelsReady(), isFalse);
          completeTail();
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
        });
      },
    );

    test(
      'a possibly capped EOSE retains its recovery deadline and warnings',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences);
          var reads = 0;
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) async {
            reads++;
            return (events: <Event>[], timedOut: false, noRelays: false);
          });
          unawaited(service.initialize());
          async.flushMicrotasks();
          completeTail();
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);

          starts.last();
          tails.last.add(_Label());
          async.flushMicrotasks();
          // This is also the SDK's coverage for one event when NIP-11 does not
          // provide max_limit. Applied events alone cannot complete that proof.
          ends.last(
            const StoredEventsEnd(
              deliveredEventCount: 1,
              possiblyCappedRelays: {'wss://relay.example': 1},
            ),
          );
          expect(service.previewLabelsReady(), isFalse);
          async.elapse(
            ModerationLabelService.defaultTailReplayMaxDuration +
                const Duration(seconds: 2),
          );
          async.flushMicrotasks();

          expect(reads, 3);
          expect(tails, hasLength(1));
          expect(service.getContentWarnings('cd' * 32), isNotEmpty);
          expect(service.previewLabelsReady(), isTrue);
        });
      },
    );

    test(
      'completed current relay coverage cancels recovery after readiness',
      () async {
        service.dispose();
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          service = buildService(preferences);
          var reads = 0;
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) async {
            reads++;
            return (events: <Event>[], timedOut: false, noRelays: false);
          });
          unawaited(service.initialize());
          async.flushMicrotasks();
          completeTail();
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
          async.elapse(
            ModerationLabelService.defaultTailReplayMaxDuration +
                const Duration(seconds: 2),
          );
          async.flushMicrotasks();

          expect(reads, 2);
          expect(tails, hasLength(1));
          expect(service.previewLabelsReady(), isTrue);
        });
      },
    );

    test('a saturated historical second remains preview-incomplete', () async {
      final page = List<Event>.generate(
        500,
        (i) => _Label(eventId: i.toRadixString(16).padLeft(64, '0'), stamp: 1),
      );
      when(
        () => client.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer((call) async {
        final filters = call.positionalArguments.first as List<Filter>;
        return (
          events: filters.single.until == 0 ? <Event>[] : page,
          timedOut: false,
          noRelays: false,
        );
      });
      await service.initialize();
      completeTail();
      await pumpEventQueue();
      expect(service.getContentWarnings('cd' * 32), isNotEmpty);
      expect(service.previewLabelsReady(), isFalse);
    });
    test('requires history and matching tail EOSE', () async {
      expect(service.previewLabelsReady(), isFalse);
      await service.initialize();
      expect(service.previewLabelsReady(), isFalse);
      completeTail();
      await pumpEventQueue();
      expect(service.previewLabelsReady(), isTrue);
      service.suspend();
      expect(service.previewLabelsReady(), isFalse);
      service.resume();
      expect(service.previewLabelsReady(), isTrue);
    });
    test('notifies new warnings and invalidates a disconnected tail', () async {
      await service.initialize();
      completeTail();
      await pumpEventQueue();
      final revisions = <int>[];
      final subscription = service.previewChanges.listen(revisions.add);
      tails.last.add(_Label());
      await pumpEventQueue();
      expect(
        service.getContentWarnings('cd' * 32).single.labelValue,
        'profanity',
      );
      expect(revisions, isNotEmpty);
      await tails.last.close();
      await pumpEventQueue();
      expect(service.previewLabelsReady(), isFalse);
      completeTail(); // A delayed callback from the closed subscription.
      expect(service.previewLabelsReady(), isFalse);
      await subscription.cancel();
    });
    test(
      'same-stream replay waits for applied events and rejects capped coverage',
      () async {
        var testTime = DateTime.utc(2026, 12, 8);
        await withClock(Clock(() => testTime), () async {
          await service.initialize();
          completeTail();
          await pumpEventQueue();
          expect(service.previewLabelsReady(), isTrue);
          statuses.add({
            'wss://relay.example': RelayConnectionStatus.disconnected(
              'wss://relay.example',
            ),
          });
          expect(service.previewLabelsReady(), isFalse);
          rawEnds.last(const StoredEventsEnd(deliveredEventCount: 0));
          expect(service.previewLabelsReady(), isFalse);
          final start = testTime.millisecondsSinceEpoch ~/ 1000;
          // The offline gap precedes the new pending request, whose coverage
          // now owns its deadline even before stored events begin arriving.
          testTime = testTime.add(const Duration(minutes: 20));
          coverageGeneration = 2;
          reportCoverage(
            states: {
              'wss://relay.example': SubscriptionRelayCoverageState.pending,
            },
          );
          statuses.add(statusValue);
          expect(service.previewLabelsReady(), isFalse);
          starts.last();
          tails.last.add(
            _Label(
              eventId: '11' * 32,
              stamp: start + 18 * 60,
              value: 'spoiler',
            ),
          );
          tails.last.add(
            _Label(eventId: '22' * 32, stamp: start + 2 * 60, value: 'nudity'),
          );
          ends.last(const StoredEventsEnd(deliveredEventCount: 2));
          expect(
            service.previewLabelsReady(),
            isFalse,
            reason: 'events are still queued',
          );
          await pumpEventQueue();
          expect(
            service
                .getContentWarnings('cd' * 32)
                .map((label) => label.labelValue),
            containsAll(['nudity', 'spoiler']),
          );
          expect(service.previewLabelsReady(), isTrue);
          starts.last();
          ends.last(
            const StoredEventsEnd(
              deliveredEventCount: 2,
              possiblyCappedRelays: {'wss://relay.example': 1},
            ),
          );
          expect(service.previewLabelsReady(), isFalse);
        });
      },
    );

    test('a replayed older warning delivered twice is cached once', () async {
      var testTime = DateTime.utc(2026, 12, 8);
      await withClock(Clock(() => testTime), () async {
        await service.initialize();
        completeTail();
        await pumpEventQueue();
        final start = testTime.millisecondsSinceEpoch ~/ 1000;
        testTime = testTime.add(const Duration(minutes: 20));
        starts.last();
        final older = _Label(
          eventId: '22' * 32,
          stamp: start + 2 * 60,
          value: 'nudity',
        );
        tails.last
          ..add(
            _Label(
              eventId: '11' * 32,
              stamp: start + 18 * 60,
              value: 'spoiler',
            ),
          )
          ..add(older)
          ..add(older);
        ends.last(const StoredEventsEnd(deliveredEventCount: 3));
        await pumpEventQueue();

        expect(
          service
              .getContentWarnings('cd' * 32)
              .where((label) => label.labelValue == 'nudity'),
          hasLength(1),
        );
      });
    });

    test('a batch starting mid-replay cannot raise the replay floor', () async {
      var testTime = DateTime.utc(2026, 12, 8);
      await withClock(Clock(() => testTime), () async {
        await service.initialize();
        completeTail();
        await pumpEventQueue();
        starts.last();
        final start = testTime.millisecondsSinceEpoch ~/ 1000;
        testTime = testTime.add(const Duration(minutes: 1));
        tails.last.add(
          _Label(eventId: '11' * 32, stamp: start + 18 * 60, value: 'spoiler'),
        );
        await pumpEventQueue();
        starts.last();
        tails.last.add(
          _Label(eventId: '22' * 32, stamp: start + 2 * 60, value: 'nudity'),
        );
        ends.last(const StoredEventsEnd(deliveredEventCount: 2));
        await pumpEventQueue();

        expect(
          service
              .getContentWarnings('cd' * 32)
              .map((label) => label.labelValue),
          containsAll(['nudity', 'spoiler']),
        );
      });
    });

    test('a replay that outlives its bound keeps previews closed', () async {
      var testTime = DateTime.utc(2026, 12, 8);
      await withClock(Clock(() => testTime), () async {
        await service.initialize();
        completeTail();
        await pumpEventQueue();
        expect(service.previewLabelsReady(), isTrue);
        final history =
            Completer<({List<Event> events, bool timedOut, bool noRelays})>();
        when(
          () => client.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer((_) => history.future);

        starts.last();
        final start = testTime.millisecondsSinceEpoch ~/ 1000;
        testTime = testTime.add(
          ModerationLabelService.defaultTailReplayMaxDuration +
              const Duration(seconds: 1),
        );
        tails.last.add(
          _Label(eventId: '11' * 32, stamp: start + 60, value: 'spoiler'),
        );
        ends.last(const StoredEventsEnd(deliveredEventCount: 1));
        await pumpEventQueue();

        expect(
          service
              .getContentWarnings('cd' * 32)
              .map((label) => label.labelValue),
          contains('spoiler'),
        );
        expect(service.previewLabelsReady(), isFalse);
        history.complete((events: <Event>[], timedOut: true, noRelays: false));
        await pumpEventQueue();
      });
    });

    test(
      'a tail rebuild after an expired replay keeps previews closed',
      () async {
        var testTime = DateTime.utc(2026, 12, 8);
        await withClock(Clock(() => testTime), () async {
          final rebuilding = ModerationLabelService(
            nostrClient: client,
            authService: _Auth(),
            sharedPreferences: await SharedPreferences.getInstance(),
            pubkeyResolver: ModerationPubkeyResolver(
              lookupPubkey: (_) async =>
                  ModerationLabelService.fallbackModerationPubkeyHex,
            ),
            tailReconnectDelay: Duration.zero,
          );
          addTearDown(rebuilding.dispose);
          rebuilding.previewChanges.listen((_) {});
          await rebuilding.initialize();
          completeTail();
          await pumpEventQueue();
          expect(rebuilding.previewLabelsReady(), isTrue);
          final history =
              Completer<({List<Event> events, bool timedOut, bool noRelays})>();
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            ),
          ).thenAnswer((_) => history.future);

          starts.last();
          final start = testTime.millisecondsSinceEpoch ~/ 1000;
          tails.last.add(
            _Label(eventId: '11' * 32, stamp: start + 600, value: 'spoiler'),
          );
          await pumpEventQueue();
          testTime = testTime.add(
            ModerationLabelService.defaultTailReplayMaxDuration +
                const Duration(seconds: 1),
          );
          tails.last.add(
            _Label(eventId: '22' * 32, stamp: start + 60, value: 'nudity'),
          );
          ends.last(const StoredEventsEnd(deliveredEventCount: 2));
          await pumpEventQueue();
          final subscribed = tails.length;

          await tails.last.close();
          await pumpEventQueue();
          expect(tails.length, greaterThan(subscribed));
          completeTail();
          await pumpEventQueue();
          await pumpEventQueue();

          expect(rebuilding.previewLabelsReady(), isFalse);
          history.complete((
            events: <Event>[],
            timedOut: true,
            noRelays: false,
          ));
          await pumpEventQueue();
        });
      },
    );

    test('a same-stream replay keeps a warning at or above the requested '
        'since', () async {
      final testTime = DateTime.utc(2026, 12, 8);
      await withClock(Clock(() => testTime), () async {
        await service.initialize();
        completeTail();
        await pumpEventQueue();
        final opened = testTime.millisecondsSinceEpoch ~/ 1000;
        tails.last.add(
          _Label(eventId: '11' * 32, stamp: opened + 1200, value: 'spoiler'),
        );
        await pumpEventQueue();

        starts.last();
        tails.last.add(
          _Label(eventId: '22' * 32, stamp: opened + 600, value: 'nudity'),
        );
        await pumpEventQueue();
        ends.last(const StoredEventsEnd(deliveredEventCount: 2));
        await pumpEventQueue();

        expect(
          service
              .getContentWarnings('cd' * 32)
              .map((label) => label.labelValue),
          containsAll(['spoiler', 'nudity']),
        );
      });
    });

    test('requires the full confirmed intended followed-labeler set', () async {
      await service.initialize();
      completeTail();
      await pumpEventQueue();
      final first =
          Completer<({List<Event> events, bool timedOut, bool noRelays})>();
      final second =
          Completer<({List<Event> events, bool timedOut, bool noRelays})>();
      final firstKey = '11' * 32;
      final secondKey = '22' * 32;
      var requested = 0;
      when(
        () => client.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer((_) => requested++ == 0 ? first.future : second.future);
      final sync = service.setFollowingModerationEnabled(
        true,
        followedPubkeys: {firstKey, secondKey},
      );
      await pumpEventQueue();
      expect(service.previewLabelsReady(), isFalse);
      first.complete((events: <Event>[], timedOut: false, noRelays: false));
      await pumpEventQueue();
      expect(requested, 2);
      expect(
        service.previewLabelsReady(
          confirmedFollowedPubkeys: {firstKey, secondKey},
        ),
        isFalse,
      );
      second.complete((events: <Event>[], timedOut: false, noRelays: false));
      await sync;
      completeTail();
      await pumpEventQueue();
      expect(service.previewLabelsReady(), isFalse);
      expect(
        service.previewLabelsReady(confirmedFollowedPubkeys: {firstKey}),
        isFalse,
      );
      expect(
        service.previewLabelsReady(
          confirmedFollowedPubkeys: {firstKey, secondKey},
        ),
        isTrue,
      );
    });
  });
}
