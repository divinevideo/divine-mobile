// ABOUTME: Tests which arriving videos VideoEventService lets into a feed
// ABOUTME: Drives a real feed subscription, the way a relay delivers events

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' hide NIP71VideoKinds;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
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

    /// Lets the next feed to open read from a relay of its own.
    void useNewRelay() {
      relay = StreamController<Event>.broadcast();
      addTearDown(relay.close);
    }

    setUp(() {
      useNewRelay();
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

        // An open list judges the older revisions of a video by a newer one
        // that its labels hide.
        final isKept = rule == VideoVisibilityRule.contentLabel;
        test('and ${isKept ? 'keeps' : 'refuses'} a video its ${rule.name} '
            'rule hides when the app adds it', () {
          final service = serviceWith(policy)
            ..addVideoEvent(VideoEvent.fromNostrEvent(video));

          expect(service.discoveryVideos, isKept ? hasLength(1) : isEmpty);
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
      const newerAt = 1790000001;
      final hidesNewer = VideoVisibilityPolicy(
        resolveLabels: (video) =>
            (hide: video.createdAt == newerAt, warnLabels: const []),
      );

      for (final (name, policy, newer) in [
        (
          'that has expired',
          const VideoVisibilityPolicy(),
          _video(createdAt: newerAt, extraTags: _expired),
        ),
        (
          'without media',
          const VideoVisibilityPolicy(),
          _video(createdAt: newerAt, url: null),
        ),
        (
          'a setting of the viewer hides',
          hidesNewer,
          _video(createdAt: newerAt),
        ),
      ]) {
        test('with a newer one $name, and redraws open pages', () async {
          final service = serviceWith(policy);
          await open(service, 'cats');
          await deliver(_video());
          expect(service.getVideos(feed), hasLength(1));
          var redraws = 0;
          service.addListener(() => redraws++);

          await deliver(newer);

          expect(service.getVideos(feed), isEmpty);
          expect(redraws, 1);
        });
      }

      test('on a profile, with a newer one the viewer hides', () async {
        final service = serviceWith(hidesNewer);
        await service.subscribeToUserVideos(_author);
        await deliver(_video());
        expect(service.authorVideos(_author), hasLength(1));

        await deliver(_video(createdAt: newerAt));

        expect(service.authorVideos(_author), isEmpty);
      });

      test(
        'on an open profile, when another feed gets the newer one',
        () async {
          final service = serviceWith(hidesNewer);
          await service.subscribeToUserVideos(_author);
          await deliver(_video());
          expect(service.authorVideos(_author), hasLength(1));
          useNewRelay();
          await open(service, 'cats');
          var redraws = 0;
          service.addListener(() => redraws++);

          await deliver(_video(createdAt: newerAt));

          expect(service.authorVideos(_author), isEmpty);
          expect(redraws, 1);
        },
      );

      test('on a profile, when another feed gets it later', () async {
        final service = serviceWith(hidesNewer);
        await service.subscribeToUserVideos(_author);
        await deliver(_video(createdAt: newerAt));
        useNewRelay();
        await open(service, 'cats');

        await deliver(_video());

        expect(service.getVideos(feed), hasLength(1));
        expect(service.authorVideos(_author), isEmpty);
      });

      test(
        'on a profile opened again, while the newer one is hidden',
        () async {
          var isHidden = true;
          final service = serviceWith(
            VideoVisibilityPolicy(
              resolveLabels: (video) => (
                hide: isHidden && video.createdAt == newerAt,
                warnLabels: const [],
              ),
            ),
          );
          await open(service, 'cats');
          await deliver(_video());
          useNewRelay();
          await service.subscribeToUserVideos(_author);
          await deliver(_video(createdAt: newerAt));

          await service.subscribeToUserVideos(_author);
          expect(service.authorVideos(_author), isEmpty);

          isHidden = false;
          await service.subscribeToUserVideos(_author);
          expect(service.authorVideos(_author), hasLength(1));
        },
      );

      test('on a hashtag page, when another feed holds it', () async {
        final service = serviceWith(hidesNewer);
        await service.subscribeToUserVideos(_author);
        await deliver(_video());
        expect(service.getVideoEventsByHashtags(['cats']), hasLength(1));
        useNewRelay();
        await open(service, 'cats');

        await deliver(_video(createdAt: newerAt));

        expect(service.getVideoEventsByHashtags(['cats']), isEmpty);
      });

      test('that was hidden, on a profile', () async {
        final service = serviceWith(const VideoVisibilityPolicy());
        await open(service, 'cats');
        await deliver(_video(extraTags: _expired));
        useNewRelay();
        await service.subscribeToUserVideos(_author);

        await deliver(_video(createdAt: newerAt));

        expect(service.authorVideos(_author), hasLength(1));
      });

      test('that arrives after a newer one the viewer hides', () async {
        final service = serviceWith(hidesNewer);
        await open(service, 'cats');
        await deliver(_video(createdAt: newerAt));

        await deliver(_video());

        expect(service.getVideos(feed), isEmpty);
      });
    });

    group('keeps the older revision when the newer one was deleted', () {
      const newerAt = 1790000001;

      for (final (name, policy) in [
        ('and is visible', const VideoVisibilityPolicy()),
        (
          'and is hidden',
          VideoVisibilityPolicy(
            resolveLabels: (video) =>
                (hide: video.createdAt == newerAt, warnLabels: const []),
          ),
        ),
      ]) {
        final older = _video();
        final newer = _video(createdAt: newerAt);
        final deletion = Event(
          _author,
          EventKind.eventDeletion,
          [
            ['e', newer.id],
          ],
          '',
          createdAt: newerAt + 1,
        );
        for (final (order, arrivals) in [
          ('before it arrives', [older, deletion, newer]),
          ('after it arrives', [newer, deletion, older]),
          ('after it replaced it', [older, newer, deletion, older]),
        ]) {
          test('$order $name', () async {
            final service = serviceWith(policy);
            await service.subscribeToUserVideos(_author);

            for (final event in arrivals) {
              await deliver(event);
            }

            expect(
              service.authorVideos(_author).map((video) => video.id),
              equals([older.id]),
            );
            expect(
              service.getVideos(SubscriptionType.profile).map((v) => v.id),
              equals([older.id]),
            );
          });
        }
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
