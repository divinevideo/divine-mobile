import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeConnectionStatusService extends ConnectionStatusService {
  bool online = true;

  @override
  bool get isOnline => online;

  @override
  bool get isConnected => online;
}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
  });

  group('VideoEventService Timeout Cleanup', () {
    late VideoEventService videoEventService;
    late _MockNostrClient mockNostrService;

    setUp(() {
      mockNostrService = _MockNostrClient();

      // Setup mock NostrService
      when(() => mockNostrService.isInitialized).thenReturn(true);
      when(() => mockNostrService.connectedRelayCount).thenReturn(1);
      // Ensure we return a stream that hangs (never emits) to simulate
      // timeout conditions. Stream.empty() closes immediately, triggering
      // onDone - we want it to HANG.
      when(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer((_) {
        final controller = StreamController<Event>();
        addTearDown(controller.close);
        return controller.stream;
      });

      videoEventService = VideoEventService(
        mockNostrService,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );
    });

    test(
      'should clean up active subscription on timeout so retry is possible',
      () {
        bool wasCancelled = false;
        final controller = StreamController<Event>(
          onCancel: () {
            wasCancelled = true;
          },
        );
        addTearDown(controller.close);

        // Override mock to use our tracked controller
        when(
          () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
        ).thenAnswer((_) => controller.stream);

        fakeAsync((async) {
          // 1. Initial subscription
          unawaited(
            videoEventService.subscribeToVideoFeed(
              subscriptionType: SubscriptionType.discovery,
            ),
          );

          async.flushMicrotasks();

          // Verify subscription started
          verify(
            () =>
                mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
          ).called(1);

          reset(mockNostrService);
          when(() => mockNostrService.isInitialized).thenReturn(true);
          when(() => mockNostrService.connectedRelayCount).thenReturn(1);
          when(
            () =>
                mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
          ).thenAnswer((_) {
            final c = StreamController<Event>();
            addTearDown(c.close);
            return c.stream;
          });

          expect(
            videoEventService.isSubscribed(SubscriptionType.discovery),
            isTrue,
            reason: 'Should be subscribed initially',
          );

          // 2. Fast forward 30 seconds to trigger timeout
          async.elapse(const Duration(seconds: 31));

          // Verify that cleanup happened
          expect(
            videoEventService.isSubscribed(SubscriptionType.discovery),
            isFalse,
            reason: 'Should be unsubscribed after timeout cleanup',
          );

          // Verify subscription was cancelled (Fix #1 verification)
          expect(
            wasCancelled,
            isTrue,
            reason: 'StreamSubscription should be cancelled on timeout',
          );

          // 3. Try to subscribe again (simulate user coming back)
          unawaited(
            videoEventService.subscribeToVideoFeed(
              subscriptionType: SubscriptionType.discovery,
            ),
          );

          async.flushMicrotasks();

          // 4. Verify that subscribe was called A SECOND TIME
          verify(
            () =>
                mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
          ).called(1);
        });
      },
    );
  });

  // A relay that answers with nothing at all used to be terminal: the timeout
  // dropped the stored filters and scheduled no retry, so the feed stayed empty
  // until the user navigated away and back (#7124).
  group('VideoEventService timeout recovery', () {
    const author =
        '385c3a6ec0b9d57a4330dbd6284989be5bd00e41c535f9ca39b6ae7c521b81cd';

    late VideoEventService service;
    late _MockNostrClient mockNostrService;
    late _FakeConnectionStatusService connectionService;
    late List<List<Filter>> subscribeCalls;
    late List<void Function()> eoseCallbacks;
    late List<StreamController<Event>> relayStreams;

    setUp(() {
      mockNostrService = _MockNostrClient();
      connectionService = _FakeConnectionStatusService();
      subscribeCalls = [];
      eoseCallbacks = [];
      relayStreams = [];

      when(() => mockNostrService.isInitialized).thenReturn(true);
      when(() => mockNostrService.connectedRelayCount).thenReturn(1);
      when(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer((invocation) {
        subscribeCalls.add(
          (invocation.positionalArguments.first as List<Filter>).toList(),
        );
        final onEose = invocation.namedArguments[#onEose] as void Function()?;
        if (onEose != null) eoseCallbacks.add(onEose);
        // Never emits and never EOSEs: the relay that swallowed the REQ.
        final controller = StreamController<Event>(onCancel: () async {});
        addTearDown(controller.close);
        relayStreams.add(controller);
        return controller.stream;
      });

      service = VideoEventService(
        mockNostrService,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
        connectionService: connectionService,
      );
    });

    tearDown(() {
      service.dispose();
      connectionService.dispose();
    });

    void openProfile({bool force = false}) => unawaited(
      service
          .subscribeToVideoFeed(
            subscriptionType: SubscriptionType.profile,
            authors: [author],
            force: force,
          )
          .catchError((Object _) {}, test: (e) => e is RelayNotReadyException),
    );

    test('re-issues the timed-out feed with its original filters', () {
      fakeAsync((fake) {
        unawaited(
          service.subscribeToVideoFeed(
            subscriptionType: SubscriptionType.profile,
            authors: [author],
          ),
        );
        fake.flushMicrotasks();
        expect(subscribeCalls, hasLength(1));

        fake
          ..elapse(const Duration(seconds: 31))
          ..flushMicrotasks();
        expect(
          subscribeCalls,
          hasLength(1),
          reason: 'the timeout itself must not re-subscribe',
        );

        fake
          ..elapse(const Duration(seconds: 10))
          ..flushMicrotasks();

        expect(subscribeCalls, hasLength(2));
        expect(
          subscribeCalls.last.any(
            (filter) => filter.authors?.contains(author) ?? false,
          ),
          isTrue,
          reason:
              'the retry must re-establish the feed that timed out, which is '
              'only possible if the timeout kept its stored parameters',
        );
      });
    });

    test('re-issues a profile whose relay sent deletions but no video', () {
      fakeAsync((fake) {
        openProfile();
        fake.flushMicrotasks();
        relayStreams.single.add(
          Event(
            author,
            EventKind.eventDeletion,
            [
              ['e', 'f' * 64],
            ],
            '',
            createdAt: 1000,
          ),
        );
        fake.elapse(const Duration(seconds: 41));

        expect(subscribeCalls, hasLength(2));
      });
    });

    test('does not re-issue a timed-out profile feed that was closed', () {
      fakeAsync((fake) {
        unawaited(service.subscribeToUserVideos(author));
        fake
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 31));
        expect(service.isSubscribed(SubscriptionType.profile), isFalse);

        unawaited(service.unsubscribeFromUserVideos(author));
        fake.elapse(const Duration(minutes: 5));

        expect(subscribeCalls, hasLength(1));
      });
    });

    test('gives up after the retry budget instead of re-issuing forever', () {
      fakeAsync((fake) {
        unawaited(
          service.subscribeToVideoFeed(
            subscriptionType: SubscriptionType.profile,
            authors: [author],
          ),
        );
        fake.flushMicrotasks();

        for (var i = 0; i < 30; i++) {
          fake
            ..elapse(const Duration(seconds: 10))
            ..flushMicrotasks();
        }

        expect(
          subscribeCalls,
          hasLength(4),
          reason:
              'the initial load plus three retries. Issuing a REQ always '
              'succeeds, so the retry cycle re-arms its own budget on every '
              'attempt — without a cap on consecutive timeouts a silent relay '
              'is re-subscribed every ~40s for the life of the process',
        );
      });
    });

    test('a load the relay answers restores the retry budget', () {
      fakeAsync((fake) {
        unawaited(
          service.subscribeToVideoFeed(
            subscriptionType: SubscriptionType.profile,
            authors: [author],
          ),
        );
        fake
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 41))
          ..flushMicrotasks();
        expect(subscribeCalls, hasLength(2));

        // The retry is served, so the feed is healthy again.
        eoseCallbacks.last();
        fake.flushMicrotasks();

        // A later load onto a relay that has gone silent again gets the whole
        // budget, not the remainder of the one that timed out before.
        final servedCalls = subscribeCalls.length;
        unawaited(
          service.subscribeToVideoFeed(
            subscriptionType: SubscriptionType.profile,
            authors: [author],
            force: true,
          ),
        );
        fake.flushMicrotasks();
        for (var i = 0; i < 30; i++) {
          fake
            ..elapse(const Duration(seconds: 10))
            ..flushMicrotasks();
        }

        expect(
          subscribeCalls.length - servedCalls,
          4,
          reason: 'the second load plus a full three retries',
        );
      });
    });

    test('an answered load that breaks off gets the whole retry budget', () {
      fakeAsync((fake) {
        openProfile();
        fake.elapse(const Duration(seconds: 41));
        expect(subscribeCalls, hasLength(2));

        // Nobody opens the feed again, so only the answer can restore it.
        eoseCallbacks.last();
        relayStreams.last.addError(Exception('connection lost'));
        subscribeCalls.clear();
        fake.elapse(const Duration(minutes: 5));

        expect(
          subscribeCalls,
          hasLength(4),
          reason: 'the re-issued load plus a full three retries',
        );
      });
    });

    test('opening the feed again while its last try is loading restores the '
        'retry budget', () {
      fakeAsync((fake) {
        openProfile();
        // The fourth load, which is the last one a silent relay is allowed.
        fake.elapse(const Duration(seconds: 121));
        expect(subscribeCalls, hasLength(4));

        openProfile();
        fake.flushMicrotasks();
        expect(subscribeCalls, hasLength(4), reason: 'the open load is reused');
        fake.elapse(const Duration(minutes: 5));

        expect(subscribeCalls, hasLength(7));
      });
    });

    test('refreshing a given-up feed without a relay restores the retry '
        'budget', () {
      fakeAsync((fake) {
        final relayStatuses =
            StreamController<Map<String, RelayConnectionStatus>>.broadcast();
        addTearDown(relayStatuses.close);
        when(
          () => mockNostrService.relayStatusStream,
        ).thenAnswer((_) => relayStatuses.stream);
        when(
          mockNostrService.retryDisconnectedRelays,
        ).thenAnswer((_) async {});

        openProfile();
        fake.elapse(const Duration(minutes: 5));
        expect(subscribeCalls, hasLength(4));

        connectionService.online = false;
        openProfile(force: true);
        fake.flushMicrotasks();
        expect(subscribeCalls, hasLength(4));

        connectionService.online = true;
        relayStatuses.add({
          'wss://relay.divine.video': RelayConnectionStatus.connected(
            'wss://relay.divine.video',
          ),
        });
        fake.elapse(const Duration(minutes: 5));

        expect(
          subscribeCalls,
          hasLength(8),
          reason: 'the refresh plus a full three retries',
        );
      });
    });

    test('hands a timed-out feed to the relay-ready retry once the pool '
        'reads offline, and re-issues it when a relay is back', () {
      fakeAsync((fake) {
        final relayStatuses =
            StreamController<Map<String, RelayConnectionStatus>>.broadcast();
        addTearDown(relayStatuses.close);
        when(
          () => mockNostrService.relayStatusStream,
        ).thenAnswer((_) => relayStatuses.stream);
        when(
          () => mockNostrService.retryDisconnectedRelays(),
        ).thenAnswer((_) async {});

        unawaited(
          service.subscribeToVideoFeed(
            subscriptionType: SubscriptionType.profile,
            authors: [author],
          ),
        );
        fake
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 31))
          ..flushMicrotasks();

        // Offline is relay reachability (#8331). The online poll cannot see
        // the pool come back on its own — a pool that spent its self-heal
        // budget stays down until something dials it (#8992) — so the cycle
        // hands over to the relay-ready retry, which dials.
        connectionService.online = false;
        fake
          ..elapse(const Duration(seconds: 30))
          ..flushMicrotasks();
        expect(subscribeCalls, hasLength(1));
        verify(() => mockNostrService.retryDisconnectedRelays()).called(1);

        connectionService.online = true;
        relayStatuses.add({
          'wss://relay.divine.video': RelayConnectionStatus.connected(
            'wss://relay.divine.video',
          ),
        });
        fake.flushMicrotasks();
        expect(subscribeCalls, hasLength(2));
        expect(
          subscribeCalls.last.any(
            (filter) => filter.authors?.contains(author) ?? false,
          ),
          isTrue,
        );
      });
    });

    test('notifies listeners when the load times out', () {
      fakeAsync((fake) {
        unawaited(
          service.subscribeToVideoFeed(
            subscriptionType: SubscriptionType.profile,
            authors: [author],
          ),
        );
        fake.flushMicrotasks();

        var notifications = 0;
        void onChange() => notifications++;
        service.addListener(onChange);
        addTearDown(() => service.removeListener(onChange));

        fake
          ..elapse(const Duration(seconds: 31))
          ..flushMicrotasks();

        expect(
          notifications,
          greaterThan(0),
          reason:
              'every other completion path notifies; without this nothing '
              're-reads the feed',
        );
      });
    });

    test(
      'cancelling before the fuse expires does not resubscribe or unmap a '
      'replacement',
      () {
        fakeAsync((fake) {
          const authorB =
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

          unawaited(
            service.subscribeToVideoFeed(
              subscriptionType: SubscriptionType.profile,
              authors: [author],
            ),
          );
          fake.flushMicrotasks();
          expect(subscribeCalls, hasLength(1));

          // User leaves / replaces the feed well inside the 30s window.
          unawaited(
            service.subscribeToVideoFeed(
              subscriptionType: SubscriptionType.profile,
              authors: [authorB],
              force: true,
            ),
          );
          fake.flushMicrotasks();
          expect(subscribeCalls, hasLength(2));
          expect(service.isSubscribed(SubscriptionType.profile), isTrue);

          // Stay inside B's fuse so only a leaked A fuse could fire recovery.
          fake
            ..elapse(const Duration(seconds: 29))
            ..flushMicrotasks();

          expect(
            subscribeCalls,
            hasLength(2),
            reason:
                "A's cancelled fuse must not schedule a retry after replace",
          );
          expect(
            service.isSubscribed(SubscriptionType.profile),
            isTrue,
            reason: "A's cancelled fuse must not unmap B's live subscription",
          );
          expect(
            subscribeCalls.last.any(
              (filter) => filter.authors?.contains(authorB) ?? false,
            ),
            isTrue,
          );
        });
      },
    );

    test(
      'an explicit subscribe after give-up re-arms the timeout retry budget',
      () {
        fakeAsync((fake) {
          unawaited(
            service.subscribeToVideoFeed(
              subscriptionType: SubscriptionType.profile,
              authors: [author],
            ),
          );
          fake.flushMicrotasks();

          // Exhaust the consecutive-timeout budget (initial + 3 retries).
          for (var i = 0; i < 30; i++) {
            fake
              ..elapse(const Duration(seconds: 10))
              ..flushMicrotasks();
          }
          expect(subscribeCalls, hasLength(4));

          // User comes back with an explicit subscribe — must not stay latched.
          unawaited(
            service.subscribeToVideoFeed(
              subscriptionType: SubscriptionType.profile,
              authors: [author],
              force: true,
            ),
          );
          fake.flushMicrotasks();
          final afterExplicit = subscribeCalls.length;

          for (var i = 0; i < 30; i++) {
            fake
              ..elapse(const Duration(seconds: 10))
              ..flushMicrotasks();
          }

          expect(
            subscribeCalls.length - afterExplicit,
            3,
            reason:
                'explicit subscribe clears the latch so the new load gets a '
                'full three retries again',
          );
        });
      },
    );
  });
}
