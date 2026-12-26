import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

class _MockNostrClient extends Mock implements NostrClient {}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
  });

  group('VideoEventService Subscription Deduplication', () {
    final author1 = '1' * 64;
    final author2 = '2' * 64;
    final author3 = '3' * 64;
    final author4 = '4' * 64;
    late VideoEventService videoEventService;
    late _MockNostrClient mockNostrService;
    late List<StreamController<Event>> streams;

    setUp(() {
      mockNostrService = _MockNostrClient();
      streams = [];

      // Setup mock NostrService
      when(() => mockNostrService.isInitialized).thenReturn(true);
      when(() => mockNostrService.connectedRelayCount).thenReturn(1);
      when(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer((_) {
        final controller = StreamController<Event>();
        streams.add(controller);
        return controller.stream;
      });
      // Home-feed backfill is separate from the persistent subscription.
      when(
        () => mockNostrService.subscribe(
          any(),
          subscriptionId: any(
            named: 'subscriptionId',
            that: startsWith('seed_home_'),
          ),
          onEose: any(named: 'onEose'),
        ),
      ).thenAnswer((_) => const Stream<Event>.empty());

      videoEventService = VideoEventService(
        mockNostrService,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );
    });

    tearDown(() async {
      await videoEventService.unsubscribeFromVideoFeed();
      videoEventService.dispose();
      for (final controller in streams) {
        await controller.close();
      }
    });

    test('reuses a live subscription for identical parameters', () async {
      await videoEventService.subscribeToDiscovery();
      expect(streams.single.hasListener, isTrue);

      await videoEventService.subscribeToDiscovery();

      verify(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).called(1);
      expect(streams.single.hasListener, isTrue);
    });

    test(
      'keeps different subscription types active independently',
      () async {
        // Subscribe to discovery
        await videoEventService.subscribeToDiscovery();

        // Subscribe to home feed with same limit
        await videoEventService.subscribeToHomeFeed([author1]);

        // Both should create separate subscriptions
        verify(
          () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
        ).called(2);
        expect(streams.every((stream) => stream.hasListener), isTrue);
      },
    );

    test('replaces the subscription when authors change', () async {
      // Subscribe with first set of authors
      await videoEventService.subscribeToHomeFeed([author1, author2]);

      // Subscribe with different authors
      await videoEventService.subscribeToHomeFeed([author3, author4]);

      // Both should create separate subscriptions
      verify(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).called(2);
      expect(streams.first.hasListener, isFalse);
      expect(streams.last.hasListener, isTrue);
    });

    test(
      'reuses the same ID for reordered authors without replacement',
      () async {
        // Subscribe with authors in one order
        await videoEventService.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.homeFeed,
          authors: [author1, author2, author3],
          replace: false,
        );
        expect(streams.single.hasListener, isTrue);

        // Keep the existing subscription so this reaches ID-based reuse rather
        // than the default replacement path's order-sensitive parameter check.
        await videoEventService.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.homeFeed,
          authors: [author3, author1, author2],
          replace: false,
        );

        verify(
          () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
        ).called(1);
        expect(streams.single.hasListener, isTrue);
      },
    );

    test(
      'a forced subscribe replaces only the request with the same parameters',
      () async {
        Future<void> open(String hashtag, {bool force = false}) =>
            videoEventService.subscribeToVideoFeed(
              subscriptionType: SubscriptionType.hashtag,
              hashtags: [hashtag],
              replace: false,
              force: force,
            );
        await open('cats');
        await open('dogs');

        await open('cats', force: true);

        expect(
          streams.map((stream) => stream.hasListener),
          equals([false, true, true]),
        );
      },
    );

    test('a failed refresh does not block the next subscribe', () async {
      Future<void> open({bool force = false}) =>
          videoEventService.subscribeToVideoFeed(
            subscriptionType: SubscriptionType.hashtag,
            hashtags: ['cats'],
            replace: false,
            force: force,
          );
      await open();
      when(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenThrow(Exception('client disposed'));
      await open(force: true);

      await open();

      verify(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).called(3);
    });

    test('replaces the subscription when hashtags change', () async {
      // Subscribe with first hashtag
      await videoEventService.subscribeToVideoFeed(
        subscriptionType: SubscriptionType.hashtag,
        hashtags: ['funny'],
      );

      // Subscribe with different hashtag
      await videoEventService.subscribeToVideoFeed(
        subscriptionType: SubscriptionType.hashtag,
        hashtags: ['music'],
      );

      // Both should create separate subscriptions
      verify(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).called(2);
      expect(streams.first.hasListener, isFalse);
      expect(streams.last.hasListener, isTrue);
    });

    test('should not create duplicate subscriptions for rapid calls', () async {
      // Simulate rapid subscription calls (like from multiple UI components)
      final futures = <Future>[];

      for (int i = 0; i < 5; i++) {
        futures.add(videoEventService.subscribeToDiscovery());
      }

      await Future.wait(futures);

      // Should only create one subscription despite 5 calls
      verify(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).called(1);
    });

    test('subscription count should stay reasonable', () async {
      // Create various subscription types
      await videoEventService.subscribeToDiscovery();
      await videoEventService.subscribeToHomeFeed([author1]);
      await videoEventService.subscribeToVideoFeed(
        subscriptionType: SubscriptionType.hashtag,
        hashtags: ['funny'],
      );

      // Should have 3 active subscription types
      expect(
        SubscriptionType.values.where(videoEventService.isSubscribed),
        unorderedEquals([
          SubscriptionType.discovery,
          SubscriptionType.homeFeed,
          SubscriptionType.hashtag,
        ]),
      );
    });

    test('should handle subscription replacement correctly', () async {
      // First subscription
      await videoEventService.subscribeToDiscovery(limit: 50);

      // Replace with different parameters
      await videoEventService.subscribeToDiscovery();

      // Should create two subscriptions (old one cancelled, new one created)
      verify(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).called(2);
      expect(streams.first.hasListener, isFalse);
      expect(streams.last.hasListener, isTrue);

      // But only one should be active
      expect(
        SubscriptionType.values.where(videoEventService.isSubscribed),
        [SubscriptionType.discovery],
      );
    });
  });
}
