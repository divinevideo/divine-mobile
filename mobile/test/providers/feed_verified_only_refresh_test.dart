// ABOUTME: Pins that loaded feeds follow the camera-verified setting and drop
// ABOUTME: deleted videos. Uses the real repository, with its cached pages.

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_scope.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/classic_vines_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/for_you_provider.dart';
import 'package:openvine/providers/new_videos_feed_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/popular_videos_feed_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/profile_pins_repository.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/state/video_feed_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart' show FeedHiddenReason;

import '../helpers/test_pubkeys.dart';

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockProfilePinsRepository extends Mock
    implements ProfilePinsRepository {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _AlwaysAvailableFunnelcake extends FunnelcakeAvailable {
  @override
  Future<bool> build() async => true;
}

final String _author = testPubkeyFromSeed(2);
final String _verifiedId = '1' * 64;
final String _unverifiedId = '2' * 64;

void main() {
  group('loaded feeds', () {
    late ProviderContainer container;
    late _MockVideoEventService videoEvents;
    late int feedReads;

    setUpAll(() {
      registerFallbackValue(PopularVideosVariant.native);
      registerFallbackValue(_FakeVideoEvent());
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      feedReads = 0;
      videoEvents = _MockVideoEventService();
      when(
        () => videoEvents.removedVideoIds,
      ).thenAnswer((_) => const Stream.empty());
      when(
        () => videoEvents.isVideoEventKnownDeleted(any()),
      ).thenReturn(false);
      final auth = _MockAuthService();
      when(() => auth.authState).thenReturn(AuthState.authenticated);
      when(() => auth.authStateStream)
          .thenAnswer((_) => const Stream<AuthState>.empty());
      when(() => auth.currentPublicKeyHex).thenReturn(testPubkeyFromSeed(1));
      when(
        () => auth.authenticationSource,
      ).thenReturn(AuthenticationSource.importedKeys);

      final pins = _MockProfilePinsRepository();
      when(() => pins.readCached(any())).thenAnswer((_) async => null);
      when(() => pins.fetch(any())).thenAnswer((_) async => const []);

      final database = AppDatabase.test(NativeDatabase.memory());
      addTearDown(database.close);

      container = ProviderContainer(
        overrides: [
          appVersionProvider.overrideWithValue('test'),
          sharedPreferencesProvider.overrideWithValue(preferences),
          databaseProvider.overrideWithValue(database),
          videoEventServiceProvider.overrideWithValue(videoEvents),
          authServiceProvider.overrideWithValue(auth),
          nostrServiceProvider.overrideWithValue(_MockNostrClient()),
          funnelcakeApiClientProvider.overrideWithValue(
            _restClient(onFeedRead: () => feedReads++),
          ),
          profilePinsRepositoryProvider.overrideWithValue(pins),
          profileFeedRetryTriggersProvider.overrideWithValue(
            const Stream.empty(),
          ),
          funnelcakeAvailableProvider.overrideWith(
            _AlwaysAvailableFunnelcake.new,
          ),
        ],
      );
      addTearDown(container.dispose);
      // Another suite can leave the app in the background.
      container.read(appForegroundProvider.notifier).setForeground(true);
      await container.read(funnelcakeAvailableProvider.future);
    });

    final latest = newVideosFeedProvider(PublicationFeed.latest);
    final feeds =
        <
          String,
          (
            ProviderListenable<AsyncValue<VideoFeedState>>,
            ProviderListenable<Future<VideoFeedState>>,
          )
        >{
          'Popular': (
            popularVideosFeedProvider,
            popularVideosFeedProvider.future,
          ),
          'For You': (forYouFeedProvider, forYouFeedProvider.future),
          'New': (latest, latest.future),
        };

    for (final MapEntry(key: name, value: (feed, loaded)) in feeds.entries) {
      test(
        'explains why every video disappeared from $name and recovers',
        () async {
          when(
            () => videoEvents.isVideoEventKnownDeleted(
              any(
                that: isA<VideoEvent>().having((v) => v.id, 'id', _verifiedId),
              ),
            ),
          ).thenReturn(true);
          final subscription = container.listen(feed, (_, _) {});
          addTearDown(subscription.close);
          final setting = container.read(videoProvenanceFilterServiceProvider);
          expect(
            (await container.read(loaded)).videos.single.id,
            _unverifiedId,
          );
          await setting.setShowVerifiedOnly(true);
          await pumpEventQueue();
          final hidden = await container.read(loaded);
          expect(hidden.videos, isEmpty);
          expect(hidden.hiddenReasons, contains(FeedHiddenReason.camera));
          await setting.setShowVerifiedOnly(false);
          await pumpEventQueue();
          final restored = await container.read(loaded);
          expect(restored.videos.single.id, _unverifiedId);
          expect(restored.hiddenReasons, isEmpty);
        },
      );

      test('refreshes a loaded $name feed when it changes', () async {
        final subscription = container.listen(feed, (_, _) {});
        addTearDown(subscription.close);
        final setting = container.read(videoProvenanceFilterServiceProvider);

        Future<Set<String>> shownIds() async {
          await pumpEventQueue();
          final state = await container.read(loaded);
          expect(state.error, isNull);
          return {for (final video in state.videos) video.id};
        }

        expect(await shownIds(), {_verifiedId, _unverifiedId});

        await setting.setShowVerifiedOnly(true);
        expect(await shownIds(), {_verifiedId});

        await setting.setShowVerifiedOnly(false);
        expect(await shownIds(), {_verifiedId, _unverifiedId});
      });
    }

    void deleteUnverified() => when(
      () => videoEvents.isVideoEventKnownDeleted(
        any(
          that: isA<VideoEvent>().having((v) => v.id, 'id', _unverifiedId),
        ),
      ),
    ).thenReturn(true);

    for (final MapEntry(key: name, value: (feed, loaded)) in {
      ...feeds,
      'Classics': (classicVinesFeedProvider, classicVinesFeedProvider.future),
    }.entries) {
      test(
        'leave out of the cached $name page a video deleted since',
        () async {
          final subscription = container.listen(feed, (_, _) {});
          addTearDown(subscription.close);
          final before = await container.read(loaded);
          expect(before.videos, hasLength(2));
          final reads = feedReads;
          deleteUnverified();

          // Any block builds every feed again, from the pages already cached.
          container.read(blocklistVersionProvider.notifier).increment();
          await pumpEventQueue();

          final state = await container.read(loaded);
          expect(state.videos.map((video) => video.id), [_verifiedId]);
          expect(feedReads, reads, reason: 'the page came from the cache');
        },
      );

      test(
        'leave out of a $name feed kept in the background a video deleted since',
        () async {
          final subscription = container.listen(feed, (_, _) {});
          addTearDown(subscription.close);
          await container.read(loaded);
          container.read(appForegroundProvider.notifier).setForeground(false);
          await pumpEventQueue();
          expect((await container.read(loaded)).videos, hasLength(2));
          deleteUnverified();

          // A block that syncs in the background builds the feed again.
          container.read(blocklistVersionProvider.notifier).increment();
          await pumpEventQueue();

          final state = await container.read(loaded);
          expect(state.videos.map((video) => video.id), [_verifiedId]);
        },
      );
    }

    testWidgets('refreshes a loaded profile when it changes', (tester) async {
      final setting = container.read(videoProvenanceFilterServiceProvider);
      when(() => videoEvents.authorVideos(_author)).thenReturn(const []);
      when(() => videoEvents.addVideoUpdateListener(any())).thenReturn(() {});
      when(
        () => videoEvents.subscribeToUserVideos(_author),
      ).thenAnswer((_) async {});
      when(
        () => videoEvents.unsubscribeFromUserVideos(_author),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ProfileFeedScope(
                userIdHex: _author,
                child: BlocBuilder<ProfileFeedCubit, ProfileFeedState>(
                  builder: (_, state) => Column(
                    children: [
                      for (final video in state.videos) Text(video.id),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(_verifiedId), findsOneWidget);
      expect(find.text(_unverifiedId), findsOneWidget);

      await setting.setShowVerifiedOnly(true);
      await tester.pumpAndSettle();
      expect(find.text(_verifiedId), findsOneWidget);
      expect(find.text(_unverifiedId), findsNothing);

      await setting.setShowVerifiedOnly(false);
      await tester.pumpAndSettle();
      expect(find.text(_unverifiedId), findsOneWidget);
    });
  });
}

/// Answers every feed with one camera-verified and one unverified video, and
/// calls [onFeedRead] each time an Explore feed asks.
FunnelcakeApiClient _restClient({required void Function() onFeedRead}) {
  final client = _MockFunnelcakeApiClient();
  final videos = [
    _video(
      _verifiedId,
      proof: const ProofVerificationSummary(status: 'verified', version: 1),
    ),
    _video(_unverifiedId),
  ];
  when(() => client.isAvailable).thenReturn(true);
  when(
    () => client.getWatchingVideos(
      limit: any(named: 'limit'),
      before: any(named: 'before'),
    ),
  ).thenAnswer((_) async => []);
  when(
    () => client.getV2PopularVideosPage(
      variant: any(named: 'variant'),
      limit: any(named: 'limit'),
      cursor: any(named: 'cursor'),
      before: any(named: 'before'),
      preferredLanguages: any(named: 'preferredLanguages'),
      viewerCountry: any(named: 'viewerCountry'),
    ),
  ).thenAnswer((_) async {
    onFeedRead();
    return V2PopularVideosResponse(videos: videos, hasMore: false);
  });
  when(
    () => client.getClassicVines(
      limit: any(named: 'limit'),
      offset: any(named: 'offset'),
    ),
  ).thenAnswer((_) async {
    onFeedRead();
    return [
      _video(_verifiedId, isVine: true),
      _video(_unverifiedId, isVine: true),
    ];
  });
  when(
    () => client.getRecommendations(
      pubkey: any(named: 'pubkey'),
      limit: any(named: 'limit'),
      fallback: any(named: 'fallback'),
      category: any(named: 'category'),
      cursor: any(named: 'cursor'),
      seed: any(named: 'seed'),
      seedVideoId: any(named: 'seedVideoId'),
      preferredLanguages: any(named: 'preferredLanguages'),
      viewerCountry: any(named: 'viewerCountry'),
    ),
  ).thenAnswer((_) async {
    onFeedRead();
    return RecommendationsResponse(videos: videos, source: 'personalized');
  });
  when(
    () => client.getRecentVideosPage(
      limit: any(named: 'limit'),
      before: any(named: 'before'),
      cursor: any(named: 'cursor'),
      newCreatorsOnly: any(named: 'newCreatorsOnly'),
    ),
  ).thenAnswer((_) async {
    onFeedRead();
    return RecentVideosResponse(
      videos: videos,
      serverItemCount: videos.length,
      hasMore: false,
    );
  });
  when(
    () => client.getVideosByAuthor(
      pubkey: _author,
      limit: any(named: 'limit'),
      offset: any(named: 'offset'),
      before: any(named: 'before'),
    ),
  ).thenAnswer(
    (_) async => VideosByAuthorResponse(videos: videos, hasMore: false),
  );
  when(() => client.getPinnedVideosByAuthor(pubkey: _author)).thenAnswer(
    (_) async => const PinnedVideosResponse(coordinates: [], videos: []),
  );
  when(
    () => client.getVideoViewStats(any()),
  ).thenAnswer((_) async => const VideoViewStats());
  when(
    () => client.getBulkVideoStats(any()),
  ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
  return client;
}

/// Hosted by Divine and fully tagged, so only the camera-verified setting can
/// hide it and no feed asks relays for missing tags.
VideoStats _video(
  String id, {
  ProofVerificationSummary? proof,
  bool isVine = false,
}) => VideoStats(
  id: id,
  pubkey: _author,
  createdAt: DateTime.utc(2026),
  kind: 34236,
  dTag: 'video-$id',
  title: 'Video $id',
  thumbnail: 'https://media.divine.video/$id.jpg',
  videoUrl: 'https://media.divine.video/$id.mp4',
  reactions: 0,
  comments: 0,
  reposts: 0,
  engagementScore: 0,
  loops: AppConstants.paginationBatchSize,
  rawTags: {
    'd': 'video-$id',
    'x': '1',
    'y': '2',
    'z': '3',
    if (isVine) 'platform': 'vine',
  },
  proofSummary: proof,
  isVerifiedArchive: isVine,
);
