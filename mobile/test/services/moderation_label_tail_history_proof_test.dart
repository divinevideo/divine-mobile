// ABOUTME: Drives replay recovery with replies derived from actual REQ filters.
// ABOUTME: Steady live traffic must converge without repeating full history walks.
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

const _url = 'wss://relay.example';
const _target =
    'cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd';

class _Auth extends Mock implements AuthService {}

class _Label extends Fake implements Event {
  _Label(int sequence, this.createdAt, {this.value = 'spoiler', this.author})
    : id = sequence.toRadixString(16).padLeft(64, '0');
  @override
  final String id;
  @override
  final int createdAt;
  final String value;
  final String? author;
  @override
  String get pubkey =>
      author ?? ModerationLabelService.fallbackModerationPubkeyHex;
  @override
  int get kind => 1985;
  @override
  List<List<String>> get tags => [
    ['L', 'content-warning'],
    ['l', value, 'content-warning'],
    ['e', _target],
  ];
}

class _Tail {
  _Tail(this.filter, this.coverage, this.end);
  final Filter filter;
  final void Function(SubscriptionCoverage)? coverage;
  final void Function(StoredEventsEnd)? end;
  final stream = StreamController<Event>(
    onCancel: () {
      final cancelled = Completer<void>();
      scheduleMicrotask(cancelled.complete);
      return cancelled.future;
    },
  );
  int delivered = 0;
  int generation = 1;
  bool storedEventsComplete = false;
  SubscriptionRelayCoverageState state = SubscriptionRelayCoverageState.pending;
  void report() => coverage?.call(
    SubscriptionCoverage(
      deliveredEventCount: delivered,
      relays: {
        _url: SubscriptionRelayCoverage(
          connectionGeneration: generation,
          requestRevision: 0,
          state: state,
          storedEventsComplete: storedEventsComplete,
        ),
      },
    ),
  );
  void deliver(Event event) {
    stream.add(event);
    delivered++;
    report();
  }
}

class _Client extends Mock implements NostrClient {
  _Client({
    required this.maxLimit,
    this.advertiseLimit = true,
    this.historyFinishHints = true,
    this.advertisedMaxLimit,
    this.liveFinishHints = false,
  });
  final int? maxLimit;
  final bool advertiseLimit;
  bool historyFinishHints;
  final int? advertisedMaxLimit;
  final bool liveFinishHints;
  String historyRelay = _url;
  int? get knownLimit => advertiseLimit ? advertisedMaxLimit ?? maxLimit : null;
  final events = <Event>[];
  final tails = <_Tail>[];
  final replaySizes = <int>[];
  int fullHistoryStarts = 0;
  int historyFailures = 0;
  Duration recoveryPageLatency = Duration.zero;
  final historyStartsByAuthor = <String, int>{};
  final historyDurations = <Duration>[];
  final _historyStartedAt = <String, DateTime>{};
  Completer<void>? historyGate;
  void Function()? beforeFirstReplay;
  final statuses =
      StreamController<Map<String, RelayConnectionStatus>>.broadcast(
        sync: true,
      );
  @override
  Map<String, RelayConnectionStatus> get relayStatuses => {
    _url: RelayConnectionStatus.connected(_url),
  };
  @override
  Stream<Map<String, RelayConnectionStatus>> get relayStatusStream =>
      statuses.stream;
  @override
  int get connectedRelayCount => 1;
  @override
  Future<void> retryDisconnectedRelays() async {}

  List<Event> matching(Filter filter) =>
      events.where(filter.checkEvent).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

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
    QueryPriority? priority,
  }) async {
    final filter = filters.single;
    final authors = filter.authors!;
    if (filter.until == null) {
      fullHistoryStarts++;
      for (final author in authors) {
        historyStartsByAuthor.update(
          author,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        _historyStartedAt[author] = clock.now();
      }
    }
    if (tails.isNotEmpty && recoveryPageLatency > Duration.zero) {
      final response = Completer<void>();
      final timer = Timer(recoveryPageLatency, response.complete);
      await response.future.whenComplete(timer.cancel);
    }
    final limit = maxLimit != null && maxLimit! < filter.limit!
        ? maxLimit!
        : filter.limit!;
    final eligible = matching(filter);
    final page = eligible.take(limit).toList();
    // This scripted relay emits NIP-67 finish only when configured and it
    // actually returned every match. A short plain EOSE never implies finish.
    final finish = historyFinishHints && page.length == eligible.length;
    final judgedLimit = knownLimit != null && knownLimit! < filter.limit!
        ? knownLimit!
        : filter.limit!;
    final capped = !finish && page.length >= judgedLimit;
    if (!capped) {
      for (final author in authors) {
        historyDurations.add(
          clock.now().difference(_historyStartedAt[author]!),
        );
      }
    }
    if (filter.until == null && fullHistoryStarts > 1) {
      final gate = historyGate;
      if (gate != null) await gate.future;
      if (historyFailures > 0) {
        historyFailures--;
        return QueryResult(events: page, endedBy: QueryEnd.deadline);
      }
    }
    return QueryResult(
      events: page,
      endedBy: QueryEnd.complete,
      answeredNetworkRelayCount: 1,
      sentTo: [historyRelay],
      possiblyCapped: capped,
      confirmedExhaustive: finish,
      relays: [
        if (page.isNotEmpty)
          QueryRelaySummary(
            url: historyRelay,
            oldestCreatedAt: page.last.createdAt,
            capped: capped,
            boundaryComplete: !capped && finish,
          ),
      ],
    );
  }

  @override
  Stream<Event> subscribe(
    List<Filter> filters, {
    String? subscriptionId,
    List<String>? tempRelays,
    List<String>? targetRelays,
    List<int> relayTypes = const [],
    bool sendAfterAuth = false,
    void Function()? onEose,
    bool closeOnEose = false,
    bool handleDeletionRequests = true,
    void Function()? onStoredEventsStart,
    void Function(StoredEventsEnd)? onStoredEventsEnd,
    void Function(SubscriptionCoverage)? onCoverageChanged,
  }) {
    final tail = _Tail(filters.single, onCoverageChanged, onStoredEventsEnd);
    tails.add(tail);
    scheduleMicrotask(() {
      if (tails.length == 1) beforeFirstReplay?.call();
      tail.report();
      final eligible = matching(tail.filter);
      final requestedLimit = tail.filter.limit ?? events.length;
      final liveLimit = maxLimit != null && maxLimit! < requestedLimit
          ? maxLimit!
          : requestedLimit;
      final page = eligible.take(liveLimit).toList();
      replaySizes.add(page.length);
      if (page.isNotEmpty) onStoredEventsStart?.call();
      page.forEach(tail.deliver);
      final finish = liveFinishHints && page.length == eligible.length;
      tail.state =
          !finish &&
              (liveLimit == 0 ||
                  page.isNotEmpty &&
                      (knownLimit == null || page.length >= knownLimit!))
          ? SubscriptionRelayCoverageState.possiblyCapped
          : SubscriptionRelayCoverageState.complete;
      tail.storedEventsComplete =
          tail.state == SubscriptionRelayCoverageState.complete &&
          (page.isEmpty || finish);
      tail.report();
      onEose?.call();
      tail.end?.call(
        StoredEventsEnd(
          deliveredEventCount: tail.delivered,
          possiblyCappedRelays: {
            if (tail.state == SubscriptionRelayCoverageState.possiblyCapped)
              _url: page.lastOrNull?.createdAt,
          },
        ),
      );
    });
    return tail.stream.stream;
  }

  void receive(Event event) {
    events.add(event);
    final tail = tails.last;
    if (tail.filter.checkEvent(event)) tail.deliver(event);
  }
}

ModerationLabelService _service(
  _Client client,
  SharedPreferences preferences, {
  Duration? reconnectDelay,
}) {
  final service = ModerationLabelService(
    nostrClient: client,
    authService: _Auth(),
    sharedPreferences: preferences,
    labelerHistoryPageSize: 5,
    tailReconnectDelay:
        reconnectDelay ?? ModerationLabelService.defaultTailReconnectDelay,
    tailMaxReconnectDelay:
        reconnectDelay ?? ModerationLabelService.defaultTailMaxReconnectDelay,
    pubkeyResolver: ModerationPubkeyResolver(
      lookupPubkey: (_) async =>
          ModerationLabelService.fallbackModerationPubkeyHex,
    ),
  );
  // Every proof fixture represents an active preview observer; no-consumer
  // behavior is exercised independently by the readiness suite.
  service.previewChanges.listen((_) {});
  return service;
}

void _dispose(_Client client, ModerationLabelService service, FakeAsync async) {
  service.dispose();
  unawaited(client.statuses.close());
  for (final tail in client.tails) {
    unawaited(tail.stream.close());
  }
  async.flushMicrotasks();
}

void main() {
  group('history coverage on a continuous live tail', () {
    for (final finish in [false, true]) {
      test(
        'initialize-only singleton bounds history recovery with finish=$finish',
        () async {
          SharedPreferences.setMockInitialValues({});
          final preferences = await SharedPreferences.getInstance();
          fakeAsync((async) {
            final client = _Client(maxLimit: 5000, historyFinishHints: finish);
            client.events.add(
              _Label(1, clock.now().millisecondsSinceEpoch ~/ 1000),
            );
            final service = _service(client, preferences);
            unawaited(service.initialize());
            async.flushMicrotasks();
            final request = client.tails.single;

            // No preview consumer is needed to reproduce background recovery.
            async.elapse(const Duration(minutes: 30));
            expect(client.fullHistoryStarts, 2);
            expect(client.tails, [request]);
            expect(service.getContentWarnings(_target), isNotEmpty);
            for (var minute = 0; minute < 30; minute++) {
              expect(service.previewLabelsReady(), finish);
              async.elapse(const Duration(minutes: 1));
            }
            expect(client.fullHistoryStarts, 2);
            expect(client.tails, [request]);
            _dispose(client, service, async);
          });
        },
      );
    }

    test('a new request retries a previously uncertifiable history', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      fakeAsync((async) {
        final client = _Client(maxLimit: 5000, historyFinishHints: false);
        client.events.add(
          _Label(1, clock.now().millisecondsSinceEpoch ~/ 1000),
        );
        final service = _service(client, preferences);
        unawaited(service.initialize());
        async.flushMicrotasks();
        async.elapse(const Duration(minutes: 30));
        expect(client.fullHistoryStarts, 2);
        expect(service.previewLabelsReady(), isFalse);
        final request = client.tails.single;

        request.generation++;
        request.report();
        async.elapse(const Duration(minutes: 30));
        expect(client.fullHistoryStarts, 3);
        expect(service.previewLabelsReady(), isFalse);
        expect(service.getContentWarnings(_target), isNotEmpty);

        // A later request can gain stronger evidence; the previous result
        // must not latch this author out of future recovery.
        client.historyFinishHints = true;
        request.generation++;
        request.report();
        async.elapse(const Duration(minutes: 30));
        expect(client.fullHistoryStarts, 4);
        expect(service.previewLabelsReady(), isTrue);
        expect(client.tails, [request]);
        _dispose(client, service, async);
      });
    });

    test(
      'a request change during an uncertifiable walk retries once',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          final gate = Completer<void>();
          final client = _Client(maxLimit: 5000, historyFinishHints: false)
            ..historyGate = gate;
          client.events.add(
            _Label(1, clock.now().millisecondsSinceEpoch ~/ 1000),
          );
          final service = _service(client, preferences);
          unawaited(service.initialize());
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 122));
          expect(client.fullHistoryStarts, 2);
          final request = client.tails.single;
          request.generation++;
          request.report();
          // Let the new request's deadline expire while the old read is held.
          async.elapse(const Duration(seconds: 122));
          expect(client.fullHistoryStarts, 2);
          gate.complete();
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 30));
          expect(client.fullHistoryStarts, 3);
          expect(service.previewLabelsReady(), isFalse);
          expect(service.getContentWarnings(_target), isNotEmpty);
          expect(client.tails, [request]);
          _dispose(client, service, async);
        });
      },
    );

    test('an uncertifiable walk retries a missing relay cohort', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      fakeAsync((async) {
        final gate = Completer<void>();
        final client = _Client(maxLimit: 5000, historyFinishHints: false)
          ..historyGate = gate;
        client.events.add(
          _Label(1, clock.now().millisecondsSinceEpoch ~/ 1000),
        );
        final service = _service(client, preferences);
        unawaited(service.initialize());
        async.flushMicrotasks();
        final request = client.tails.single;
        client.historyRelay = 'wss://previous.example';
        gate.complete();
        async.flushMicrotasks();
        expect(client.fullHistoryStarts, 2);
        expect(service.previewLabelsReady(), isFalse);
        async.elapse(const Duration(seconds: 4));
        expect(client.fullHistoryStarts, 3);
        client.historyRelay = _url;
        async.elapse(const Duration(minutes: 30));
        expect(client.fullHistoryStarts, 4);
        expect(service.previewLabelsReady(), isFalse);
        expect(service.getContentWarnings(_target), isNotEmpty);
        expect(client.tails, [request]);
        _dispose(client, service, async);
      });
    });

    test('transient history failures back off before recovering', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      fakeAsync((async) {
        final client = _Client(maxLimit: 5000)..historyFailures = 3;
        client.events.add(
          _Label(1, clock.now().millisecondsSinceEpoch ~/ 1000),
        );
        final service = _service(client, preferences);
        unawaited(service.initialize());
        async.flushMicrotasks();
        final request = client.tails.single;

        expect(client.fullHistoryStarts, 2);
        expect(service.previewLabelsReady(), isFalse);
        expect(service.getContentWarnings(_target), isNotEmpty);
        for (final delay in [4, 8, 16]) {
          final previous = client.fullHistoryStarts;
          async.elapse(Duration(seconds: delay - 1));
          expect(client.fullHistoryStarts, previous);
          async.elapse(const Duration(seconds: 1));
          expect(client.fullHistoryStarts, previous + 1);
        }
        expect(service.previewLabelsReady(), isTrue);
        async.elapse(const Duration(minutes: 30));
        expect(client.fullHistoryStarts, 5);
        expect(client.tails, [request]);
        _dispose(client, service, async);
      });
    });

    for (final finish in [false, true]) {
      test(
        'unknown singleton requires explicit history finish=$finish',
        () async {
          SharedPreferences.setMockInitialValues({});
          final preferences = await SharedPreferences.getInstance();
          fakeAsync((async) {
            final client = _Client(maxLimit: null, historyFinishHints: finish);
            client.events.add(
              _Label(1, clock.now().millisecondsSinceEpoch ~/ 1000),
            );
            final service = _service(client, preferences);
            unawaited(service.initialize());
            async.flushMicrotasks();
            async.elapse(const Duration(minutes: 3));
            final ready = service.previewLabelsReady();
            expect(service.getContentWarnings(_target), isNotEmpty);
            _dispose(client, service, async);
            expect(ready, finish);
          });
        },
      );
    }
    for (final gap in [
      const Duration(seconds: 2),
      const Duration(minutes: 20),
    ]) {
      test(
        'future timestamps cannot move reconnect past warnings after $gap',
        () async {
          SharedPreferences.setMockInitialValues({});
          final preferences = await SharedPreferences.getInstance();
          fakeAsync((async) {
            final client = _Client(maxLimit: 100, liveFinishHints: true);
            final now = clock.now().millisecondsSinceEpoch ~/ 1000;
            client.events.add(_Label(1, now));
            final service = _service(client, preferences, reconnectDelay: gap);
            unawaited(service.initialize());
            async.flushMicrotasks();
            expect(service.previewLabelsReady(), isTrue);
            client.receive(_Label(2, now + 600));
            async.flushMicrotasks();
            unawaited(client.tails.single.stream.close());
            async.flushMicrotasks();
            final gapWarning = _Label(3, now + 1, value: 'nudity');
            client.events.add(gapWarning);
            async.elapse(gap);
            async.flushMicrotasks();
            final freshWarning = _Label(
              4,
              clock.now().millisecondsSinceEpoch ~/ 1000,
              value: 'profanity',
            );
            client.receive(freshWarning);
            async.flushMicrotasks();
            final filter = client.tails.last.filter;
            final warnings = service
                .getContentWarnings(_target)
                .map((label) => label.labelValue)
                .toList();
            final ready = service.previewLabelsReady();
            _dispose(client, service, async);
            expect(filter.since, isNull);
            expect(filter.limit, 0);
            expect(warnings, containsAll(['nudity', 'profanity']));
            expect(ready, isTrue);
          });
        },
      );
    }

    for (final hiddenCap in [1, 2]) {
      for (final advertise in [false, true]) {
        test(
          'hidden cap $hiddenCap advertised=$advertise cannot certify a same-second gap',
          () async {
            SharedPreferences.setMockInitialValues({});
            final preferences = await SharedPreferences.getInstance();
            fakeAsync((async) {
              final client = _Client(
                maxLimit: hiddenCap,
                advertiseLimit: advertise,
                advertisedMaxLimit: 100,
                historyFinishHints: false,
              );
              final now = clock.now().millisecondsSinceEpoch ~/ 1000;
              for (var index = 0; index <= hiddenCap; index++) {
                client.events.add(
                  _Label(
                    index + 1,
                    now - 20,
                    value: index == hiddenCap ? 'nudity' : 'spoiler',
                  ),
                );
              }
              final service = _service(client, preferences);
              unawaited(service.initialize());
              async.flushMicrotasks();
              async.elapse(const Duration(minutes: 3));
              final ready = service.previewLabelsReady();
              final warnings = service.getContentWarnings(_target);
              _dispose(client, service, async);
              expect(warnings, isNotEmpty);
              expect(
                warnings.any((label) => label.labelValue == 'nudity'),
                isFalse,
              );
              expect(
                ready,
                isFalse,
                reason: 'short plain EOSE is not proof that a timestamp bucket is complete',
              );
            });
          },
        );
      }
    }

    for (final finish in [false, true]) {
      test(
        'stored live evidence after an empty snapshot (finish=$finish)',
        () async {
          SharedPreferences.setMockInitialValues({});
          final preferences = await SharedPreferences.getInstance();
          fakeAsync((async) {
            final client = _Client(
              maxLimit: finish ? 100 : 2,
              advertisedMaxLimit: 100,
              liveFinishHints: finish,
            );
            final now = clock.now().millisecondsSinceEpoch ~/ 1000;
            client.beforeFirstReplay = () => client.events.addAll([
              _Label(1, now),
              _Label(2, now),
              _Label(3, now, value: 'nudity'),
            ]);
            final service = _service(client, preferences);
            unawaited(service.initialize());
            async.flushMicrotasks();
            final ready = service.previewLabelsReady();
            final hasWarning = service
                .getContentWarnings(_target)
                .any((label) => label.labelValue == 'nudity');
            _dispose(client, service, async);
            expect(hasWarning, finish);
            expect(ready, finish);
          });
        },
      );
    }

    for (final authorCount in [4, 7, 16]) {
      test(
        '$authorCount healthy serial histories preserve cohort progress',
        () async {
          final extraAuthors = List.generate(
            authorCount - 1,
            (index) => (index + 100).toRadixString(16).padLeft(64, '0'),
          );
          SharedPreferences.setMockInitialValues({
            ModerationLabelService.subscribedLabelersStorageKey: extraAuthors,
          });
          final preferences = await SharedPreferences.getInstance();
          fakeAsync((async) {
            final client = _Client(maxLimit: null)
              ..recoveryPageLatency = const Duration(seconds: 1);
            final authors = [
              ...extraAuthors,
              ModerationLabelService.fallbackModerationPubkeyHex,
            ];
            final now = clock.now().millisecondsSinceEpoch ~/ 1000;
            var sequence = 0;
            for (final author in authors) {
              for (var index = 0; index < 90; index++) {
                client.events.add(
                  _Label(
                    ++sequence,
                    now - 20 - index * 2,
                    author: author,
                    value: 'nudity',
                  ),
                );
              }
            }
            final service = _service(client, preferences);
            unawaited(service.initialize());
            async.flushMicrotasks();
            expect(client.tails, hasLength(1));
            expect(client.replaySizes.single, 0);
            expect(service.previewLabelsReady(), isFalse);
            final live = Timer.periodic(const Duration(seconds: 30), (_) {
              client.receive(
                _Label(++sequence, clock.now().millisecondsSinceEpoch ~/ 1000),
              );
            });
            async.elapse(const Duration(minutes: 15));
            async.flushMicrotasks();
            final ready = service.previewLabelsReady();
            live.cancel();
            _dispose(client, service, async);
            expect(ready, isTrue);
            expect(client.fullHistoryStarts, authorCount * 2);
            expect(client.historyStartsByAuthor.values, everyElement(2));
            expect(client.tails, hasLength(1));
            expect(client.historyDurations, hasLength(authorCount * 2));
            expect(
              client.historyDurations,
              everyElement(lessThan(const Duration(seconds: 30))),
            );
            final recoveryDurations = client.historyDurations.where(
              (duration) => duration > Duration.zero,
            );
            expect(recoveryDurations, hasLength(authorCount));
            expect(
              recoveryDurations.fold(
                Duration.zero,
                (sum, duration) => sum + duration,
              ),
              authorCount == 4
                  ? lessThan(
                      ModerationLabelService.defaultTailReplayMaxDuration,
                    )
                  : greaterThan(
                      ModerationLabelService.defaultTailReplayMaxDuration,
                    ),
            );
          });
        },
      );
    }

    test(
      'a new epoch deadline preserves its current proofs and reads',
      () async {
        final extraAuthors = List.generate(
          6,
          (index) => (index + 100).toRadixString(16).padLeft(64, '0'),
        );
        SharedPreferences.setMockInitialValues({
          ModerationLabelService.subscribedLabelersStorageKey: extraAuthors,
        });
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          final client = _Client(maxLimit: null)
            ..recoveryPageLatency = const Duration(seconds: 1);
          final authors = [
            ...extraAuthors,
            ModerationLabelService.fallbackModerationPubkeyHex,
          ];
          final now = clock.now().millisecondsSinceEpoch ~/ 1000;
          var sequence = 0;
          for (final author in authors) {
            for (var index = 0; index < 90; index++) {
              client.events.add(
                _Label(
                  ++sequence,
                  now - 20 - index * 2,
                  author: author,
                  value: 'nudity',
                ),
              );
            }
          }
          final service = _service(client, preferences);
          unawaited(service.initialize());
          async.flushMicrotasks();
          final live = Timer.periodic(const Duration(seconds: 30), (_) {
            client.receive(
              _Label(++sequence, clock.now().millisecondsSinceEpoch ~/ 1000),
            );
          });
          // Advance by the injected page latency until the third author has
          // started its post-EOSE walk, preserving the original epoch-race case.
          for (
            var page = 0;
            page < 120 && (client.historyStartsByAuthor[authors[2]] ?? 0) < 2;
            page++
          ) {
            async.elapse(const Duration(seconds: 1));
          }
          expect(client.historyStartsByAuthor[authors[2]], 2);
          final tail = client.tails.single;
          tail.generation++;
          tail.state = SubscriptionRelayCoverageState.pending;
          tail.report();
          final replay = client.matching(tail.filter);
          expect(replay, isNotEmpty);
          replay.forEach(tail.deliver);
          tail.state = SubscriptionRelayCoverageState.possiblyCapped;
          tail.report();
          tail.end?.call(
            StoredEventsEnd(
              deliveredEventCount: tail.delivered,
              possiblyCappedRelays: {_url: replay.last.createdAt},
            ),
          );
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isFalse);
          async.elapse(const Duration(minutes: 15));
          final ready = service.previewLabelsReady();
          live.cancel();
          _dispose(client, service, async);
          expect(ready, isTrue);
          // Only the old epoch's first two proofs and interrupted third read
          // need another walk. Work already in the new epoch is preserved.
          for (var index = 0; index < authors.length; index++) {
            expect(
              client.historyStartsByAuthor[authors[index]],
              index < 3 ? 3 : 2,
            );
          }
          expect(client.tails, hasLength(1));
        });
      },
    );

    for (final maxLimit in <int?>[null, 2]) {
      test('steady labels converge with relay max_limit=$maxLimit', () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          final gate = Completer<void>();
          final client = _Client(maxLimit: maxLimit)..historyGate = gate;
          final now = clock.now().millisecondsSinceEpoch ~/ 1000;
          client.events.addAll([
            _Label(1, now - 120, value: 'nudity'),
            _Label(2, now - 60),
            _Label(3, now - 30, value: 'flashing-lights'),
          ]);
          final service = _service(client, preferences);
          unawaited(service.initialize());
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isFalse);
          gate.complete();
          var sequence = 4;
          final live = Timer.periodic(const Duration(seconds: 30), (_) {
            client.receive(
              _Label(sequence++, clock.now().millisecondsSinceEpoch ~/ 1000),
            );
          });
          async.elapse(const Duration(minutes: 7));
          async.flushMicrotasks();

          expect(client.replaySizes, everyElement(0));
          expect(service.previewLabelsReady(), isTrue);
          expect(client.fullHistoryStarts, 2);
          expect(client.tails, hasLength(1));
          // The actual retained REQ still admits this timestamp after history
          // advances the watermark. Repeated old deliveries stay deduplicated.
          final late = _Label(sequence++, now - 240, value: 'profanity');
          client.receive(late);
          client.receive(late);
          async.flushMicrotasks();
          expect(
            service
                .getContentWarnings(_target)
                .map((label) => label.labelValue),
            containsAll(['nudity', 'flashing-lights', 'profanity']),
          );
          expect(
            service
                .getContentWarnings(_target)
                .where((label) => label.labelValue == 'profanity'),
            hasLength(1),
          );
          live.cancel();
          _dispose(client, service, async);
        });
      });
    }

    test(
      'history bridges future-dated labels omitted by a capped replay',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          final gate = Completer<void>();
          final client = _Client(maxLimit: 2)..historyGate = gate;
          final now = clock.now().millisecondsSinceEpoch ~/ 1000;
          client.events.add(_Label(1, now - 60));
          client.beforeFirstReplay = () => client.events.addAll([
            _Label(2, now + 3600, value: 'flashing-lights'),
            _Label(3, now + 5400),
            _Label(4, now + 7200),
          ]);
          final service = _service(client, preferences);
          unawaited(service.initialize());
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isFalse);
          expect(
            service
                .getContentWarnings(_target)
                .any((label) => label.labelValue == 'flashing-lights'),
            isFalse,
          );
          gate.complete();
          async.elapse(const Duration(seconds: 122));
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
          expect(client.tails, hasLength(1));
          expect(
            service
                .getContentWarnings(_target)
                .any((label) => label.labelValue == 'flashing-lights'),
            isTrue,
          );
          _dispose(client, service, async);
        });
      },
    );

    test(
      'failed history keeps warnings and retries before certifying',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          final client = _Client(maxLimit: null)..historyFailures = 1;
          client.events.add(
            _Label(
              1,
              clock.now().millisecondsSinceEpoch ~/ 1000,
              value: 'nudity',
            ),
          );
          final service = _service(client, preferences);
          unawaited(service.initialize());
          async.flushMicrotasks();

          async.flushMicrotasks();
          expect(client.fullHistoryStarts, 2);
          expect(service.previewLabelsReady(), isFalse);
          expect(service.getContentWarnings(_target), isNotEmpty);
          async.elapse(const Duration(seconds: 4));
          async.flushMicrotasks();
          expect(service.previewLabelsReady(), isTrue);
          expect(client.fullHistoryStarts, 3);
          expect(client.tails, hasLength(1));
          _dispose(client, service, async);
        });
      },
    );

    test('a history bridge waits for every queued live callback', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      fakeAsync((async) {
        final gate = Completer<void>();
        final client = _Client(maxLimit: null)..historyGate = gate;
        final now = clock.now().millisecondsSinceEpoch ~/ 1000;
        client.events.add(_Label(1, now));
        final service = _service(client, preferences);
        unawaited(service.initialize());
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 122));
        async.flushMicrotasks();
        final tail = client.tails.single;
        tail.delivered++;
        tail.report();
        gate.complete();
        async.flushMicrotasks();
        expect(client.fullHistoryStarts, 2);
        expect(service.previewLabelsReady(), isFalse);
        tail.stream.add(_Label(2, now + 122, value: 'nudity'));
        async.flushMicrotasks();
        expect(service.previewLabelsReady(), isTrue);
        expect(
          service
              .getContentWarnings(_target)
              .any((label) => label.labelValue == 'nudity'),
          isTrue,
        );
        _dispose(client, service, async);
      });
    });

    for (final dispose in [false, true]) {
      test(
        'late history cannot certify after ${dispose ? 'dispose' : 'socket change'}',
        () async {
          SharedPreferences.setMockInitialValues({});
          final preferences = await SharedPreferences.getInstance();
          fakeAsync((async) {
            final gate = Completer<void>();
            final client = _Client(maxLimit: null)..historyGate = gate;
            client.events.add(
              _Label(1, clock.now().millisecondsSinceEpoch ~/ 1000),
            );
            final service = _service(client, preferences);
            unawaited(service.initialize());
            async.flushMicrotasks();
            async.elapse(const Duration(seconds: 122));
            async.flushMicrotasks();
            expect(client.fullHistoryStarts, 2);
            expect(service.previewLabelsReady(), isFalse);
            if (dispose) {
              service.dispose();
            } else {
              client.tails.single.generation++;
              client.tails.single
                ..state = SubscriptionRelayCoverageState.pending
                ..report();
            }
            gate.complete();
            async.flushMicrotasks();
            expect(service.previewLabelsReady(), isFalse);
            _dispose(client, service, async);
          });
        },
      );
    }
  });
}
