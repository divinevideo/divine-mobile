// ABOUTME: Tests which arriving videos VideoEventService lets into a feed
// ABOUTME: Drives a real feed subscription, the way a relay delivers events

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' hide NIP71VideoKinds;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy, VideoVisibilityRule;

import '../helpers/synced_viewer.dart';
import '../helpers/test_pubkeys.dart';
import '../helpers/test_video_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

final String _author = testPubkeyFromSeed(1);
final String _otherAuthor = testPubkeyFromSeed(2);
final String _viewer = testPubkeyFromSeed(3);

Event _video({
  String? author,
  String? url = 'https://media.divine.video/clip.mp4',
  int createdAt = 1790000000,
  List<List<String>> extraTags = const [],
}) => Event(
  author ?? _author,
  NIP71VideoKinds.addressableShortVideo,
  [
    ['d', 'clip'],
    if (url != null) ['url', url],
    ['m', 'video/mp4'],
    ['t', 'cats'],
    ...extraTags,
  ],
  '',
  createdAt: createdAt,
);

const _expired = [
  ['expiration', '1'],
];

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
  });

  group('VideoEventService arriving videos', () {
    const feed = SubscriptionType.hashtag;

    late StreamController<Event> relay;
    late _MockNostrClient nostrClient;

    VideoEventService serviceWith(VideoVisibilityPolicy policy) {
      final service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: policy,
      );
      addTearDown(service.dispose);
      return service;
    }

    Future<void> open(VideoEventService service, String hashtag) =>
        service.subscribeToVideoFeed(
          subscriptionType: feed,
          hashtags: [hashtag],
          replace: false,
        );

    Future<void> deliver(Event video) async {
      relay.add(video);
      await pumpEventQueue();
    }

    setUp(() {
      relay = StreamController<Event>.broadcast();
      addTearDown(relay.close);
      nostrClient = _MockNostrClient();
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.publicKey).thenReturn(_viewer);
      when(
        () => nostrClient.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer((_) => relay.stream);
    });

    for (final type in SubscriptionType.values) {
      test('keeps a blocked author out of the ${type.name} feed', () async {
        final service = serviceWith(
          VideoVisibilityPolicy(isAuthorBlocked: (pubkey) => pubkey == _author),
        );
        await service.subscribeToVideoFeed(subscriptionType: type);

        relay
          ..add(_video())
          ..add(_video(author: _otherAuthor));
        await pumpEventQueue();

        expect(
          service.getVideos(type).map((video) => video.pubkey),
          equals([_otherAuthor]),
        );
      });
    }

    group('asks the visibility policy', () {
      for (final (rule, policy, video) in [
        (
          VideoVisibilityRule.missingMedia,
          const VideoVisibilityPolicy(),
          _video(url: null),
        ),
        (
          VideoVisibilityRule.insecureMedia,
          const VideoVisibilityPolicy(),
          _video(url: 'http://media.example.com/clip.mp4'),
        ),
        (
          VideoVisibilityRule.expired,
          const VideoVisibilityPolicy(),
          _video(extraTags: _expired),
        ),
        (
          VideoVisibilityRule.unavailable,
          VideoVisibilityPolicy(isUnavailable: (_) => true),
          _video(),
        ),
        (
          VideoVisibilityRule.source,
          VideoVisibilityPolicy(isSourceHidden: (_) => true),
          _video(),
        ),
        (
          VideoVisibilityRule.contentLabel,
          VideoVisibilityPolicy(
            resolveLabels: (_) => (hide: true, warnLabels: const []),
          ),
          _video(),
        ),
      ]) {
        test('and refuses a video its ${rule.name} rule hides', () async {
          expect(
            policy.decide(VideoEvent.fromNostrEvent(video)).hiddenBy,
            equals(rule),
          );
          final service = serviceWith(policy);
          await open(service, 'cats');

          await deliver(video);

          expect(service.getVideos(feed), isEmpty);
        });
      }

      for (final (rule, policy, video) in [
        (
          VideoVisibilityRule.threadOnlyReply,
          const VideoVisibilityPolicy(),
          _video(
            extraTags: [
              ['E', '1' * 64],
              ['e', '2' * 64],
            ],
          ),
        ),
        (
          VideoVisibilityRule.feedShape,
          VideoVisibilityPolicy(isShapeHidden: (_) => true),
          _video(),
        ),
      ]) {
        test('but keeps a video its ${rule.name} rule hides, which some pages '
            'show', () async {
          expect(
            policy.decide(VideoEvent.fromNostrEvent(video)).hiddenBy,
            equals(rule),
          );
          final service = serviceWith(policy);
          await open(service, 'cats');

          await deliver(video);

          expect(service.getVideos(feed), hasLength(1));
        });
      }

      test('for the labels a warning overlay names', () async {
        final service = serviceWith(
          VideoVisibilityPolicy(
            resolveLabels: (_) => (hide: false, warnLabels: const ['violence']),
          ),
        );
        await open(service, 'cats');

        await deliver(_video());

        expect(
          service.getVideos(feed).single.warnLabels,
          equals(['violence']),
        );
      });
    });

    group('replaces an older revision', () {
      for (final (name, newer) in [
        (
          'that has expired',
          _video(createdAt: 1790000001, extraTags: _expired),
        ),
        ('without media', _video(createdAt: 1790000001, url: null)),
      ]) {
        test('with a newer one $name', () async {
          final service = serviceWith(const VideoVisibilityPolicy());
          await open(service, 'cats');
          await deliver(_video());
          expect(service.getVideos(feed), hasLength(1));

          await deliver(newer);

          expect(service.getVideos(feed), isEmpty);
        });
      }
    });

    group('missing from the feed', () {
      test('an unblocked author returns with the next delivery', () async {
        final blocklist = ContentBlocklistRepository();
        addTearDown(blocklist.dispose);
        final service = serviceWith(
          testVideoVisibilityPolicy(blocklistRepository: blocklist),
        );
        await open(service, 'cats');
        final video = _video();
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
        final service = serviceWith(
          testVideoVisibilityPolicy(divineHostFilterService: hosting),
        );
        await open(service, 'cats');
        final video = _video(url: 'https://example.com/clip.mp4');
        await deliver(video);
        expect(service.getVideos(feed), isEmpty);

        await hosting.setShowDivineHostedOnly(false);
        await deliver(video);

        expect(service.getVideos(feed), hasLength(1));
      });

      for (final webOnlyControls in [true, false]) {
        test(
          'an 18+ video returns with the next delivery '
          '(${webOnlyControls ? 'iOS and macOS' : 'Android and web'})',
          () async {
            debugUsesWebOnlyNsfwControlsOverride = webOnlyControls;
            addTearDown(() => debugUsesWebOnlyNsfwControlsOverride = null);
            final viewer = await createSyncedViewer(pubkey: _viewer);
            final service = serviceWith(
              testVideoVisibilityPolicy(contentFilterService: viewer.filters),
            );
            await open(service, 'cats');
            final video = _video(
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
          },
        );
      }

      test('a cleared feed fills again with the next delivery', () async {
        final service = serviceWith(const VideoVisibilityPolicy());
        await open(service, 'cats');
        final video = _video();
        await deliver(video);
        expect(service.getVideos(feed), hasLength(1));

        service.clearVideoEvents();
        expect(service.getVideos(feed), isEmpty);
        await deliver(video);

        expect(service.getVideos(feed), hasLength(1));
      });

      test('a video returns when its hashtag is open again', () async {
        final service = serviceWith(const VideoVisibilityPolicy());
        await open(service, 'cats');
        final video = _video();
        service.unsubscribeFromHashtagVideos('cats');
        await open(service, 'dogs');
        await deliver(video);
        expect(service.getVideos(feed), isEmpty);

        await open(service, 'cats');
        await deliver(video);

        expect(service.getVideos(feed), hasLength(1));
      });
    });
  });
}
