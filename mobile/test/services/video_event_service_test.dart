// ABOUTME: Compatibility contract for the VideoEventService feed facade.
// ABOUTME: Locks observable behavior that must survive responsibility extraction.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeFilter extends Fake implements Filter {}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[_FakeFilter()]);
  });

  late _MockNostrClient nostrClient;
  late VideoEventService service;
  late List<List<Filter>> requestedFilters;
  late List<StreamController<Event>> subscriptions;

  setUp(() {
    nostrClient = _MockNostrClient();
    requestedFilters = [];
    subscriptions = [];

    when(() => nostrClient.isInitialized).thenReturn(true);
    when(() => nostrClient.publicKey).thenReturn('');
    when(() => nostrClient.connectedRelayCount).thenReturn(1);
    when(() => nostrClient.subscribe(any(), onEose: any(named: 'onEose')))
        .thenAnswer((invocation) {
          requestedFilters.add(
            invocation.positionalArguments.single as List<Filter>,
          );
          final controller = StreamController<Event>.broadcast();
          subscriptions.add(controller);
          return controller.stream;
        });

    service = VideoEventService(
      nostrClient,
      crashReporter: const SilentCrashReporter(),
    );
  });

  tearDown(() async {
    // Unsubscribe before closing controllers so onDone can't arm a 5s
    // reconnection Timer that leaks into later suites in the merged VGV
    // isolate. Mirrors video_event_service_deduplication_test.dart.
    await service.unsubscribeFromVideoFeed();
    service.dispose();
    for (final subscription in subscriptions) {
      await subscription.close();
    }
  });

  group('feed facade compatibility', () {
    test(
      'reuses identical subscriptions and replaces changed filters',
      () async {
        await service.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.homeFeed,
          authors: const ['author-a'],
          limit: 20,
        );
        await service.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.homeFeed,
          authors: const ['author-a'],
          limit: 20,
        );
        await service.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.homeFeed,
          authors: const ['author-b'],
          limit: 20,
        );

        expect(requestedFilters, hasLength(2));
        // everyElement passes vacuously on an empty list, so the length
        // check on each call's filter set is what actually proves a filter
        // (e.g. the kind-5 deletion filter) was not silently dropped.
        expect(requestedFilters[0], hasLength(2));
        expect(
          requestedFilters[0].map((filter) => filter.authors),
          everyElement(['author-a']),
        );
        expect(
          requestedFilters[0].map((filter) => filter.limit),
          everyElement(20),
        );
        expect(requestedFilters[1], hasLength(2));
        expect(
          requestedFilters[1].map((filter) => filter.authors),
          everyElement(['author-b']),
        );
        expect(
          requestedFilters[1].map((filter) => filter.limit),
          everyElement(20),
        );
      },
    );

    test(
      'keeps home, explore, profile, and hashtag feeds isolated',
      () {
        const feedTypes = [
          SubscriptionType.homeFeed,
          SubscriptionType.discovery,
          SubscriptionType.profile,
          SubscriptionType.hashtag,
        ];

        for (final (index, type) in feedTypes.indexed) {
          service.addVideoEventForTesting(
            _video(
              type.name,
              createdAt: index + 1,
              hashtags: type == SubscriptionType.hashtag
                  ? const ['vine']
                  : const [],
            ),
            type,
          );
        }

        for (final type in feedTypes) {
          expect(
            service.getVideos(type).map((video) => video.id),
            [type.name],
            reason: '${type.name} consumers must only observe their own feed',
          );
        }

        // getVideos(hashtag) reads a different, generic list; real
        // hashtag routes read the tag-keyed bucket via hashtagVideos().
        expect(
          service.hashtagVideos('vine').map((video) => video.id),
          ['hashtag'],
          reason: 'hashtag-route consumers must read from the tag bucket',
        );
      },
    );

    test(
      'filtering removes hidden videos and preserves accepted feed order',
      () async {
        // filterVideoList's hide/warn decision only runs with a real
        // ContentFilterService attached; unset, it's a no-op passthrough.
        SharedPreferences.setMockInitialValues({});
        final contentFilterService = ContentFilterService(
          ageVerificationService: AgeVerificationService(
            hasProtectedMinorClearance: () => true,
            preferences: await SharedPreferences.getInstance(),
          ),
        );
        await contentFilterService.initialize();
        service.setContentFilterService(contentFilterService);

        final videos = [
          _video('newest', createdAt: 300),
          _video(
            'hidden',
            createdAt: 250,
            contentWarningLabels: const ['violence'],
          ),
          _video('middle', createdAt: 200),
          _video('oldest', createdAt: 100),
        ];

        final filtered = service.filterVideoList(videos);

        expect(filtered.map((video) => video.id), [
          'newest',
          'middle',
          'oldest',
        ]);
      },
    );

    test('puts the most watched video first, then the newest', () {
      for (final video in [
        _video('newer', createdAt: 200),
        _video('watched', createdAt: 50, originalLoops: 10),
        _video('older', createdAt: 100),
      ]) {
        service.addVideoEventForTesting(video, SubscriptionType.discovery);
      }

      expect(
        service.getVideos(SubscriptionType.discovery).map((video) => video.id),
        ['watched', 'newer', 'older'],
      );
    });

    test('batches synchronous feed additions into one notification', () async {
      var notifications = 0;
      service.addListener(() => notifications++);

      service
        ..addVideoEvent(_video('first', createdAt: 100))
        ..addVideoEvent(_video('second', createdAt: 200));
      await pumpEventQueue();

      expect(notifications, 1);
    });
  });

  group('relay-ready retry', () {
    test(
      'proactively retries disconnected relays when a subscribe finds none '
      'connected',
      () async {
        when(() => nostrClient.connectedRelayCount).thenReturn(0);
        when(
          () => nostrClient.relayStatusStream,
        ).thenAnswer((_) => const Stream.empty());
        when(
          () => nostrClient.retryDisconnectedRelays(),
        ).thenAnswer((_) async {});

        await expectLater(
          service.subscribeToVideoFeed(
            subscriptionType: SubscriptionType.homeFeed,
          ),
          throwsA(isA<RelayNotReadyException>()),
        );

        // A relay pool that idle-disconnected has nothing else prompting it
        // to retry (#8992) — waiting only on relayStatusStream would leave
        // this subscribe (and a user's pull-to-refresh) waiting forever.
        verify(() => nostrClient.retryDisconnectedRelays()).called(1);
      },
    );
  });
}

VideoEvent _video(
  String id, {
  required int createdAt,
  int? originalLoops,
  List<String> contentWarningLabels = const [],
  List<String> hashtags = const [],
}) => VideoEvent(
  id: id,
  pubkey: 'pubkey-$id',
  createdAt: createdAt,
  originalLoops: originalLoops,
  content: id,
  timestamp: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
  videoUrl: 'https://media.example.com/$id.mp4',
  contentWarningLabels: contentWarningLabels,
  hashtags: hashtags,
);
