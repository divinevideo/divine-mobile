// ABOUTME: Pins that the app gives a video the same answer whether a relay or
// ABOUTME: the REST API delivered it, through the providers the app runs on.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/models/moderation_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityRule;

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

final String _creator = testPubkeyFromSeed(2);

Event _video(
  List<List<String>> tags, {
  String? url = 'https://media.divine.video/clip.mp4',
  int createdAt = 1790000000,
}) => Event(
  _creator,
  NIP71VideoKinds.addressableShortVideo,
  [
    ['d', 'clip'],
    if (url != null) ['url', url],
    ['m', 'video/mp4'],
    ...tags,
  ],
  'a video',
  createdAt: createdAt,
);

/// How the REST API returns [event].
VideoStats _row(Event event) => VideoStats.fromJson({
  'event': event.toJson(),
  'stats': const {
    'reactions': 0,
    'comments': 0,
    'reposts': 0,
    'engagement_score': 0,
  },
});

/// Videos both paths show, and the labels the warning over them names.
final _shown = <String, (Event, List<String>)>{
  'without a warning': (_video(const []), const []),
  'marked for flashing lights': (
    _video(const [
      ['content-warning', 'flashing-lights'],
    ]),
    const ['flashing-lights'],
  ),
  // Decided on #10435: a warning without a reason asks for Sensitive Content.
  'with a bare content-warning tag': (
    _video(const [
      ['content-warning'],
    ]),
    const ['content-warning'],
  ),
  'with an empty content-warning reason': (
    _video(const [
      ['content-warning', ''],
    ]),
    const ['content-warning'],
  ),
  "with Divine's own Sensitive Content label": (
    _video(const [
      ['content-warning', 'content-warning'],
      ['L', 'content-warning'],
      ['l', 'content-warning', 'content-warning'],
    ]),
    const ['content-warning'],
  ),
  'with a warning Divine cannot read beside one it can': (
    _video(const [
      ['content-warning', 'flashing images'],
      ['l', 'flashing-lights', 'content-warning'],
    ]),
    const ['flashing-lights'],
  ),
};

/// Videos both paths hide, and what the viewer does first.
final _hidden =
    <String, (Event, Future<void> Function(ProviderContainer, Event)?)>{
      // Decided on #10435: a warning Divine cannot read counts as nudity.
      'whose only warning is free text': (
        _video(const [
          ['content-warning', 'flashing images'],
        ]),
        null,
      ),
      'whose only warning is an unrecognised NIP-32 label': (
        _video(const [
          ['L', 'content-warning'],
          ['l', 'flashing images', 'content-warning'],
        ]),
        null,
      ),
      'labelled nudity': (
        _video(const [
          ['content-warning', 'nudity'],
        ]),
        null,
      ),
      'without a media link': (_video(const [], url: null), null),
      'served over plain HTTP': (
        _video(const [], url: 'http://media.divine.video/clip.mp4'),
        null,
      ),
      'that has expired': (
        _video(const [
          ['expiration', '1'],
        ]),
        null,
      ),
      'hosted elsewhere, by default': (
        _video(const [], url: 'https://example.com/clip.mp4'),
        null,
      ),
      'no camera vouches for, once the viewer asks for that': (
        _video(const []),
        (container, _) => container
            .read(videoProvenanceFilterServiceProvider)
            .setShowVerifiedOnly(true),
      ),
      'by a blocked account': (
        _video(const []),
        (container, video) => container
            .read(contentBlocklistRepositoryProvider)
            .blockUser(video.pubkey),
      ),
      'this device found gone': (
        _video(const []),
        (container, video) async {
          final tracker = await container.read(
            brokenVideoTrackerProvider.future,
          );
          await tracker.markVideoBroken(video.id, 'Confirmed unavailable');
        },
      ),
    };

void main() {
  group('relay and REST videos', () {
    const feed = SubscriptionType.discovery;
    late _MockFunnelcakeApiClient api;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      api = _MockFunnelcakeApiClient();
      when(() => api.isAvailable).thenReturn(true);
      container = ProviderContainer(
        overrides: [
          ...getStandardTestOverrides(
            mockSharedPreferences: await SharedPreferences.getInstance(),
          ),
          funnelcakeApiClientProvider.overrideWithValue(api),
        ].cast(),
      );
      addTearDown(container.dispose);
    });

    /// The warning labels of [event] in a feed of each path, or null where the
    /// path hides it.
    Future<Map<String, List<String>?>> answersFor(Event event) async {
      final service = container.read(videoEventServiceProvider)
        ..handleEventForTesting(event, feed);
      when(
        () => api.getVideosByHashtagPage(hashtag: any(named: 'hashtag')),
      ).thenAnswer((_) async => (videos: [_row(event)], nextCursor: null));
      final repository = container.read(videosRepositoryProvider);
      final page = await repository.getHashtagFeedVideos(hashtag: 'any');
      expect(page.succeeded, isTrue);

      return {
        'relay': service.getVideos(feed).singleOrNull?.warnLabels,
        'REST': repository
            .applyContentPreferences(page.videos)
            .singleOrNull
            ?.warnLabels,
      };
    }

    for (final MapEntry(key: name, value: (video, labels)) in _shown.entries) {
      test('both show a video $name', () async {
        expect(
          await answersFor(video),
          equals({'relay': labels, 'REST': labels}),
        );
      });
    }

    for (final MapEntry(key: name, value: (video, prepare))
        in _hidden.entries) {
      test('both hide a video $name', () async {
        await prepare?.call(container, video);

        expect(await answersFor(video), equals({'relay': null, 'REST': null}));
      });
    }

    test(
      "both read a trusted label beside a creator's unreadable one",
      () async {
        final video = _video(const [
          ['content-warning', 'flashing images'],
        ]);
        final moderation = container.read(moderationLabelServiceProvider);
        when(() => moderation.getContentWarnings(video.id)).thenReturn([
          ModerationLabel(
            labelerPubkey: testPubkeyFromSeed(3),
            labelValue: 'flashing-lights',
            targetEventId: video.id,
          ),
        ]);

        expect(
          await answersFor(video),
          equals({
            'relay': ['flashing-lights'],
            'REST': ['flashing-lights'],
          }),
        );
      },
    );

    test('a lookup by id hides what the feeds hide', () async {
      final relays = container.read(nostrServiceProvider);
      Future<VideoEvent?> lookUp(Event video) {
        when(
          () => relays.subscribe(any()),
        ).thenAnswer((_) => Stream.value(video));
        return container.read(videoEventResolverProvider).resolveById(video.id);
      }

      expect(await lookUp(_video(const [])), isNotNull);
      expect(
        await lookUp(_video(const [], url: 'https://example.com/clip.mp4')),
        isNull,
      );
    });

    test('only the signed-in creator sees their video on another host', () {
      final video = VideoEvent.fromNostrEvent(
        _video(const [], url: 'https://example.com/clip.mp4'),
      );
      // Both paths keep one policy across an account switch.
      final policy = container.read(videoVisibilityPolicyProvider);
      void signIn(String pubkey) => container
          .read(nostrSessionProvider.notifier)
          .update(NostrSessionReadiness.identityKnown(pubkey: pubkey));

      signIn(_creator);
      expect(policy.decide(video).hiddenBy, isNull);

      signIn(testPubkeyFromSeed(4));
      expect(policy.decide(video).hiddenBy, VideoVisibilityRule.source);
    });

    group('an old version the API still lists', () {
      final old = _video(const []);

      void receive(List<List<String>> tags, {required int createdAt}) =>
          container
              .read(videoEventServiceProvider)
              .handleEventForTesting(
                _video(tags, createdAt: createdAt),
                SubscriptionType.homeFeed,
              );

      /// What a hashtag page and the creator's profile show of the API's list.
      Future<Map<String, List<String>>> idsShown() async {
        when(
          () => api.getVideosByHashtagPage(hashtag: any(named: 'hashtag')),
        ).thenAnswer((_) async => (videos: [_row(old)], nextCursor: null));
        when(
          () => api.getVideosByAuthor(pubkey: _creator),
        ).thenAnswer(
          (_) async => VideosByAuthorResponse(videos: [_row(old)]),
        );
        when(
          () => api.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        when(
          () => api.getVideoViewStats(any()),
        ).thenAnswer((_) async => const VideoViewStats());
        final repository = container.read(videosRepositoryProvider);
        final page = await repository.getHashtagFeedVideos(hashtag: 'any');
        final profile = await repository.getAuthorFeed(authorPubkey: _creator);
        return {
          for (final (name, videos) in [
            ('hashtag', repository.applyContentPreferences(page.videos)),
            (
              'profile',
              repository.applyContentPreferences(
                profile.videos,
                includeFeedShape: false,
                includeReplyOnly: true,
              ),
            ),
          ])
            name: [for (final video in videos) video.id],
        };
      }

      test('shows while no relay sent an edit', () async {
        expect(
          await idsShown(),
          equals({
            'hashtag': [old.id],
            'profile': [old.id],
          }),
        );
      });

      test('is hidden once a relay sent an edit the viewer hides', () async {
        receive(const [
          ['content-warning', 'nudity'],
        ], createdAt: 1790000500);

        expect(await idsShown(), equals({'hashtag': [], 'profile': []}));
      });

      const threadOnly = [
        ['E', 'root', ''],
        ['e', 'root', ''],
      ];

      test('leaves feeds once an edit keeps it in its thread', () async {
        receive(threadOnly, createdAt: 1790000500);

        expect(
          await idsShown(),
          equals({
            'hashtag': [],
            'profile': [old.id],
          }),
        );
      });

      test('shows when it is newer than the relay version', () async {
        receive(threadOnly, createdAt: 1789999500);

        expect(
          await idsShown(),
          equals({
            'hashtag': [old.id],
            'profile': [old.id],
          }),
        );
      });
    });

    test('a block announces the loaded videos of that account', () async {
      final video = VideoEvent.fromNostrEvent(_video(const []));
      final service = container.read(videoEventServiceProvider)
        ..debugSeedAuthorBucket(video.pubkey, [video]);
      final removed = <String>[];
      final subscription = service.removedVideoIds.listen(removed.add);
      addTearDown(subscription.cancel);

      await container
          .read(contentBlocklistRepositoryProvider)
          .blockUser(video.pubkey);
      await pumpEventQueue();

      expect(removed, equals([video.id]));
    });
  });
}
