// ABOUTME: Tests that a feed's own-account video reaches the own-profile bucket
// ABOUTME: from the injected signed-in pubkey, not the client's key cache.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

Event _videoEvent(String id, {required String pubkey}) {
  final event = Event(
    pubkey,
    34236,
    [
      ['d', id],
      ['url', 'https://example.com/$id.mp4'],
      ['title', 'Video $id'],
    ],
    'content',
    createdAt: 1000,
  );
  event.id = id;
  return event;
}

void main() {
  group('VideoEventService own-profile bucket', () {
    final owner = testPubkeyFromSeed(1);
    final stranger = testPubkeyFromSeed(2);

    late VideoEventService service;

    setUp(() {
      final nostr = _MockNostrClient();
      when(() => nostr.isInitialized).thenReturn(true);
      when(() => nostr.connectedRelayCount).thenReturn(1);
      // The client's key cache stays '' until its key refresh (#8321).
      when(() => nostr.publicKey).thenReturn('');
      service = VideoEventService(
        nostr,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );
      addTearDown(service.dispose);
    });

    test("adds the signed-in account's video from a feed while the client's "
        'key cache is still empty', () {
      service
        ..setCurrentUserPubkeyProvider(() => owner)
        ..handleEventForTesting(
          _videoEvent('own', pubkey: owner),
          SubscriptionType.discovery,
        );

      expect(service.authorVideos(owner).map((v) => v.id), equals(['own']));
    });

    test("leaves another author's feed video out of a bucket", () {
      service
        ..setCurrentUserPubkeyProvider(() => owner)
        ..handleEventForTesting(
          _videoEvent('theirs', pubkey: stranger),
          SubscriptionType.discovery,
        );

      expect(service.discoveryVideos, hasLength(1));
      expect(service.authorVideos(stranger), isEmpty);
    });

    test('adds nothing to the bucket while signed out', () {
      service
        ..setCurrentUserPubkeyProvider(() => null)
        ..handleEventForTesting(
          _videoEvent('own', pubkey: owner),
          SubscriptionType.discovery,
        );

      expect(service.discoveryVideos, hasLength(1));
      expect(service.authorVideos(owner), isEmpty);
    });
  });
}
