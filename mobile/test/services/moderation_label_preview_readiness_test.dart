// ABOUTME: Requires complete trusted-labeler state before exposing previews.
import 'dart:async';

import 'package:clock/clock.dart';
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
  }) async {
    final old = await queryEventsDetailed(
      filters,
      requireAllRelaysSettled: requireAllRelaysSettled,
    );
    return QueryResult(
      events: old.events,
      endedBy: old.noRelays
          ? QueryEnd.noRelay
          : old.timedOut
          ? QueryEnd.deadline
          : QueryEnd.complete,
      answeredNetworkRelayCount: old.noRelays ? 0 : 1,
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
    late List<void Function()> eoses;
    late List<void Function()> starts;
    late List<void Function(StoredEventsEnd)> ends;
    late StreamController<Map<String, RelayConnectionStatus>> statuses;
    Map<String, RelayConnectionStatus> statusValue = {};
    void completeTail() {
      eoses.last();
      ends.last(const StoredEventsEnd(deliveredEventCount: 0));
    }

    setUpAll(() => registerFallbackValue(<Filter>[_Filter()]));
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      client = _Client();
      tails = [];
      eoses = [];
      starts = [];
      ends = [];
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
        ),
      ).thenAnswer((call) {
        eoses.add(call.namedArguments[#onEose] as void Function());
        starts.add(
          call.namedArguments[#onStoredEventsStart] as void Function(),
        );
        ends.add(
          call.namedArguments[#onStoredEventsEnd]
              as void Function(StoredEventsEnd),
        );
        final tail = StreamController<Event>.broadcast();
        tails.add(tail);
        return tail.stream;
      });
      service = ModerationLabelService(
        nostrClient: client,
        authService: _Auth(),
        sharedPreferences: await SharedPreferences.getInstance(),
        pubkeyResolver: ModerationPubkeyResolver(
          lookupPubkey: (_) async =>
              ModerationLabelService.fallbackModerationPubkeyHex,
        ),
      );
    });
    tearDown(() async {
      service.dispose();
      await statuses.close();
      for (final tail in tails) {
        await tail.close();
      }
    });
    test('initial EOSE alone cannot attest complete stored events', () async {
      await service.initialize();
      eoses.last();
      expect(service.previewLabelsReady(), isFalse);
      ends.last(const StoredEventsEnd(deliveredEventCount: 0));
      expect(service.previewLabelsReady(), isTrue);
    });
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
      expect(service.getContentWarnings('cd' * 32), isNotEmpty);
      expect(service.previewLabelsReady(), isFalse);
    });
    test('requires history and matching tail EOSE', () async {
      expect(service.previewLabelsReady(), isFalse);
      await service.initialize();
      expect(service.previewLabelsReady(), isFalse);
      completeTail();
      expect(service.previewLabelsReady(), isTrue);
      service.suspend();
      expect(service.previewLabelsReady(), isFalse);
      service.resume();
      expect(service.previewLabelsReady(), isTrue);
    });
    test('notifies new warnings and invalidates a disconnected tail', () async {
      await service.initialize();
      completeTail();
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
          expect(service.previewLabelsReady(), isTrue);
          statuses.add({
            'wss://relay.example': RelayConnectionStatus.disconnected(
              'wss://relay.example',
            ),
          });
          expect(service.previewLabelsReady(), isFalse);
          ends.last(const StoredEventsEnd(deliveredEventCount: 0));
          expect(service.previewLabelsReady(), isFalse);
          statuses.add(statusValue);
          expect(service.previewLabelsReady(), isFalse);
          final start = testTime.millisecondsSinceEpoch ~/ 1000;
          testTime = testTime.add(const Duration(minutes: 20));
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
        expect(service.previewLabelsReady(), isTrue);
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
          await rebuilding.initialize();
          completeTail();
          expect(rebuilding.previewLabelsReady(), isTrue);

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

          expect(rebuilding.previewLabelsReady(), isFalse);
        });
      },
    );

    test(
      'a stored phase as large as a history page keeps previews closed',
      () async {
        final small = ModerationLabelService(
          nostrClient: client,
          authService: _Auth(),
          sharedPreferences: await SharedPreferences.getInstance(),
          pubkeyResolver: ModerationPubkeyResolver(
            lookupPubkey: (_) async =>
                ModerationLabelService.fallbackModerationPubkeyHex,
          ),
          labelerHistoryPageSize: 2,
        );
        addTearDown(small.dispose);
        await small.initialize();
        final stamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        tails.last
          ..add(_Label(eventId: '11' * 32, stamp: stamp))
          ..add(_Label(eventId: '22' * 32, stamp: stamp));
        await pumpEventQueue();
        eoses.last();
        ends.last(const StoredEventsEnd(deliveredEventCount: 2));
        await pumpEventQueue();
        expect(small.previewLabelsReady(), isFalse);

        starts.last();
        tails.last.add(_Label(eventId: '33' * 32, stamp: stamp));
        await pumpEventQueue();
        ends.last(const StoredEventsEnd(deliveredEventCount: 3));
        await pumpEventQueue();
        expect(small.previewLabelsReady(), isTrue);
      },
    );

    test('a relay that refused the tail keeps previews closed', () async {
      await service.initialize();
      eoses.last();
      ends.last(
        const StoredEventsEnd(
          deliveredEventCount: 0,
          refusedRelays: {'wss://refusing.example'},
        ),
      );
      await pumpEventQueue();

      expect(service.previewLabelsReady(), isFalse);
    });

    test('requires the full confirmed intended followed-labeler set', () async {
      await service.initialize();
      completeTail();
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
