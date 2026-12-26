// ABOUTME: Regression tests for case-insensitive hashtag filtering in VideoEventService
// ABOUTME: Pins that a capitalised hashtag keeps the lowercase-tagged videos relays return
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

class _MockNostrClient extends Mock implements NostrClient {}

Event _videoEvent({required String id, required String hashtag}) {
  final event = Event(
    'a' * 64,
    NIP71VideoKinds.addressableShortVideo,
    [
      ['d', 'vine_$id'],
      ['url', 'https://media.divine.video/$id.mp4'],
      ['m', 'video/mp4'],
      ['t', hashtag],
    ],
    '',
    createdAt: 1787236269,
  );
  event.id = id;
  return event;
}

void main() {
  group(VideoEventService, () {
    late _MockNostrClient nostrClient;
    late VideoEventService service;

    setUp(() {
      nostrClient = _MockNostrClient();
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.isDisposed).thenReturn(false);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );
    });

    tearDown(() => service.dispose());

    group('hashtag filter casing', () {
      // `subscribeToVideoFeed` lowercases the tag for the relay REQ (NIP-24)
      // but stores the caller's original casing in `_activeHashtagFilters`, so
      // every event the relay returns carries the lowercase form. A
      // case-sensitive compare would reject 100% of them whenever the hashtag
      // had any uppercase character.
      test('keeps a lowercase-tagged video under a capitalised filter', () {
        service
          ..setActiveHashtagFilterForTesting(
            SubscriptionType.hashtag,
            ['DivineUniversity'],
          )
          ..handleEventForTesting(
            _videoEvent(id: 'b' * 64, hashtag: 'divineuniversity'),
            SubscriptionType.hashtag,
          );

        expect(
          service.getVideos(SubscriptionType.hashtag).map((v) => v.id),
          ['b' * 64],
        );
      });

      test('rejects a video with an unrelated hashtag', () {
        service
          ..setActiveHashtagFilterForTesting(
            SubscriptionType.hashtag,
            ['DivineUniversity'],
          )
          ..handleEventForTesting(
            _videoEvent(id: 'e' * 64, hashtag: 'cats'),
            SubscriptionType.hashtag,
          );

        expect(service.getVideos(SubscriptionType.hashtag), isEmpty);
      });
    });
  });
}
