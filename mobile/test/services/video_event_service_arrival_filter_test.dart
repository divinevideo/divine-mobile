// ABOUTME: Tests which arriving videos VideoEventService lets into a feed
// ABOUTME: Drives a real feed subscription, the way a relay delivers events

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/synced_viewer.dart';
import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

final String _author = testPubkeyFromSeed(1);
final String _otherAuthor = testPubkeyFromSeed(2);
final String _viewer = testPubkeyFromSeed(3);

Event _video({
  required String author,
  String host = 'media.divine.video',
  List<List<String>> extraTags = const [],
}) => Event(
  author,
  NIP71VideoKinds.addressableShortVideo,
  [
    ['d', 'clip'],
    ['url', 'https://$host/clip.mp4'],
    ['m', 'video/mp4'],
    ['t', 'cats'],
    ...extraTags,
  ],
  '',
  createdAt: 1790000000,
);

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
  });

  group('VideoEventService arriving videos', () {
    late StreamController<Event> relay;
    late ContentBlocklistRepository blocklist;
    late VideoEventService service;

    setUp(() {
      relay = StreamController<Event>.broadcast();
      final nostrClient = _MockNostrClient();
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.publicKey).thenReturn(_viewer);
      when(
        () => nostrClient.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer((_) => relay.stream);
      blocklist = ContentBlocklistRepository();
      service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
      )..setBlocklistRepository(blocklist);
    });

    tearDown(() async {
      service.dispose();
      blocklist.dispose();
      await relay.close();
    });

    for (final type in SubscriptionType.values) {
      test('keeps a blocked author out of the ${type.name} feed', () async {
        await blocklist.blockUser(_author);
        await service.subscribeToVideoFeed(subscriptionType: type);

        relay
          ..add(_video(author: _author))
          ..add(_video(author: _otherAuthor));
        await pumpEventQueue();

        expect(
          service.getVideos(type).map((video) => video.pubkey),
          equals([_otherAuthor]),
        );
      });
    }

    group('missing from the feed', () {
      const feed = SubscriptionType.hashtag;

      Future<void> open(String hashtag) => service.subscribeToVideoFeed(
        subscriptionType: feed,
        hashtags: [hashtag],
        replace: false,
      );

      Future<void> deliver(Event video) async {
        relay.add(video);
        await pumpEventQueue();
      }

      setUp(() => open('cats'));

      test('an unblocked author returns with the next delivery', () async {
        final video = _video(author: _author);
        await blocklist.blockUser(_author);
        await deliver(video);
        expect(service.getVideos(feed), isEmpty);

        await blocklist.unblockUser(_author);
        await deliver(video);

        expect(service.getVideos(feed), hasLength(1));
      });

      test('a video hosted elsewhere returns with the next delivery', () async {
        SharedPreferences.setMockInitialValues({});
        final hosting = DivineHostFilterService(
          await SharedPreferences.getInstance(),
        );
        addTearDown(hosting.dispose);
        service.setDivineHostFilterService(hosting);
        final video = _video(author: _author, host: 'example.com');
        await deliver(video);
        expect(service.getVideos(feed), isEmpty);

        await hosting.setShowDivineHostedOnly(false);
        await deliver(video);

        expect(service.getVideos(feed), hasLength(1));
      });

      test('an 18+ video returns with the next delivery', () async {
        debugUsesWebOnlyNsfwControlsOverride = true;
        addTearDown(() => debugUsesWebOnlyNsfwControlsOverride = null);
        final viewer = await createSyncedViewer(pubkey: _viewer);
        service.setContentFilterService(viewer.filters);
        final video = _video(
          author: _author,
          extraTags: [
            ['l', 'alcohol', 'content-warning'],
          ],
        );
        await viewer.age.setMatureContentVerified(true);
        await viewer.filters.unlockAdultCategories();
        await deliver(video);
        expect(service.getVideos(feed), hasLength(1));

        await viewer.age.setMatureContentVerified(false);
        await viewer.filters.lockAdultCategories();
        service.filterAdultContentFromExistingVideos();
        expect(service.getVideos(feed), isEmpty);

        await viewer.age.setMatureContentVerified(true);
        await viewer.filters.unlockAdultCategories();
        await deliver(video);

        expect(service.getVideos(feed), hasLength(1));
      });

      test('a cleared feed fills again with the next delivery', () async {
        final video = _video(author: _author);
        await deliver(video);
        expect(service.getVideos(feed), hasLength(1));

        service.clearVideoEvents();
        expect(service.getVideos(feed), isEmpty);
        await deliver(video);

        expect(service.getVideos(feed), hasLength(1));
      });

      test('a video returns when its hashtag is open again', () async {
        final video = _video(author: _author);
        service.unsubscribeFromHashtagVideos('cats');
        await open('dogs');
        await deliver(video);
        expect(service.getVideos(feed), isEmpty);

        await open('cats');
        await deliver(video);

        expect(service.getVideos(feed), hasLength(1));
      });
    });
  });
}
