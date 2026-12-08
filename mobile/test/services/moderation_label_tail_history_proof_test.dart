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
  _Label(int sequence, this.createdAt, {this.value = 'spoiler'})
    : id = sequence.toRadixString(16).padLeft(64, '0');
  @override
  final String id;
  @override
  final int createdAt;
  final String value;
  @override
  String get pubkey => ModerationLabelService.fallbackModerationPubkeyHex;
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
  SubscriptionRelayCoverageState state = SubscriptionRelayCoverageState.pending;
  void report() => coverage?.call(
    SubscriptionCoverage(
      deliveredEventCount: delivered,
      relays: {
        _url: SubscriptionRelayCoverage(
          connectionGeneration: generation,
          requestRevision: 0,
          state: state,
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
  _Client({required this.maxLimit});
  final int? maxLimit;
  final events = <Event>[];
  final tails = <_Tail>[];
  final replaySizes = <int>[];
  int fullHistoryStarts = 0;
  int historyFailures = 0;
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
  }) async {
    final filter = filters.single;
    if (filter.until == null) fullHistoryStarts++;
    final limit = maxLimit != null && maxLimit! < filter.limit!
        ? maxLimit!
        : filter.limit!;
    final page = matching(filter).take(limit).toList();
    final capped = page.length >= limit;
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
      sentTo: const [_url],
      possiblyCapped: capped,
      confirmedExhaustive: !capped,
      relays: [
        if (page.isNotEmpty)
          QueryRelaySummary(
            url: _url,
            oldestCreatedAt: page.last.createdAt,
            capped: capped,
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
      final page = matching(tail.filter)
          .take(maxLimit ?? events.length)
          .toList();
      replaySizes.add(page.length);
      if (page.isNotEmpty) onStoredEventsStart?.call();
      page.forEach(tail.deliver);
      tail.state =
          page.isNotEmpty && (maxLimit == null || page.length >= maxLimit!)
          ? SubscriptionRelayCoverageState.possiblyCapped
          : SubscriptionRelayCoverageState.complete;
      tail.report();
      onEose?.call();
      tail.end?.call(
        StoredEventsEnd(
          deliveredEventCount: tail.delivered,
          possiblyCappedRelays: {
            if (tail.state == SubscriptionRelayCoverageState.possiblyCapped)
              _url: page.last.createdAt,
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
  SharedPreferences preferences,
) => ModerationLabelService(
  nostrClient: client,
  authService: _Auth(),
  sharedPreferences: preferences,
  labelerHistoryPageSize: 5,
  pubkeyResolver: ModerationPubkeyResolver(
    lookupPubkey: (_) async =>
        ModerationLabelService.fallbackModerationPubkeyHex,
  ),
);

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
    for (final maxLimit in <int?>[null, 2]) {
      test('steady labels converge with relay max_limit=$maxLimit', () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        fakeAsync((async) {
          final client = _Client(maxLimit: maxLimit);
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
          var sequence = 4;
          final live = Timer.periodic(const Duration(seconds: 30), (_) {
            client.receive(
              _Label(sequence++, clock.now().millisecondsSinceEpoch ~/ 1000),
            );
          });
          async.elapse(const Duration(minutes: 7));
          async.flushMicrotasks();

          expect(client.replaySizes, everyElement(greaterThan(0)));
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
          final client = _Client(maxLimit: 2);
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
          async.elapse(const Duration(seconds: 122));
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
