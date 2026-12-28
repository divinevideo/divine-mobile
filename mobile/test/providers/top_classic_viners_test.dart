// ABOUTME: Pins that ClassicViner.authorName reaches the viner slider as
// ABOUTME: well-formed UTF-16 from both /api/users/top and feed fallback.

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/classic_vines_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart';

class _TestCurrentAuth extends CurrentAuthState {
  @override
  AuthState build() => AuthState.unauthenticated;
}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _TestFunnelcakeAvailable extends FunnelcakeAvailable {
  @override
  Future<bool> build() async => true;
}

void main() {
  group('topClassicViners', () {
    late _MockVideosRepository mockVideosRepository;
    late _MockVideoEventService mockVideoEventService;
    late _MockContentBlocklistRepository mockBlocklistRepository;
    late _MockFunnelcakeApiClient mockFunnelcakeApiClient;
    late SharedPreferences sharedPreferences;
    late TestAnalyticsService analytics;

    setUp(() async {
      analytics = TestAnalyticsService();
      addTearDown(analytics.dispose);
      SharedPreferences.setMockInitialValues({});
      sharedPreferences = await SharedPreferences.getInstance();

      mockVideosRepository = _MockVideosRepository();
      mockVideoEventService = _MockVideoEventService();
      mockBlocklistRepository = _MockContentBlocklistRepository();
      mockFunnelcakeApiClient = _MockFunnelcakeApiClient();

      when(() => mockVideoEventService.discoveryVideos).thenReturn(const []);
      stubVideoVisibility(mockVideosRepository);
      when(
        () => mockBlocklistRepository.shouldFilterFromFeeds(any()),
      ).thenReturn(false);
      when(() => mockFunnelcakeApiClient.isAvailable).thenReturn(true);
      when(
        () => mockFunnelcakeApiClient.getTopCreators(
          limit: any(named: 'limit'),
          platform: any(named: 'platform'),
        ),
      ).thenAnswer((_) async => const []);
    });

    ProviderContainer createContainer() => ProviderContainer(
      overrides: [
        appReadyProvider.overrideWithValue(true),
        analyticsServiceProvider.overrideWithValue(analytics),
        currentAuthStateProvider.overrideWith(_TestCurrentAuth.new),
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        videosRepositoryProvider.overrideWithValue(mockVideosRepository),
        videoEventServiceProvider.overrideWithValue(mockVideoEventService),
        contentBlocklistRepositoryProvider.overrideWithValue(
          mockBlocklistRepository,
        ),
        funnelcakeApiClientProvider.overrideWithValue(mockFunnelcakeApiClient),
        funnelcakeAvailableProvider.overrideWith(_TestFunnelcakeAvailable.new),
      ],
    );

    test(
      'loads archive-wide top Viners from /api/users/top with sanitized names '
      'and blocklist filtering without waiting for the video feed',
      () async {
        const blockedPubkey = 'blocked-viner';
        when(
          () => mockBlocklistRepository.shouldFilterFromFeeds(blockedPubkey),
        ).thenReturn(true);
        when(
          () => mockFunnelcakeApiClient.getTopCreators(
            platform: 'vine',
          ),
        ).thenAnswer(
          (_) async => [
            TopCreator(
              pubkey: 'author-top-1',
              name: 'Zach${String.fromCharCode(0xD83D)}',
              picture: 'https://example.com/top-1.jpg',
              totalLoops: 8129352476,
              videoCount: 597,
              platform: 'vine',
            ),
            const TopCreator(
              pubkey: blockedPubkey,
              name: 'Blocked Viner',
              picture: 'https://example.com/blocked.jpg',
              totalLoops: 999999,
              videoCount: 10,
              platform: 'vine',
            ),
          ],
        );

        final container = createContainer();
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        final subscription = container.listen(
          topClassicVinersProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final viners = await container.read(topClassicVinersProvider.future);

        expect(viners, hasLength(1));
        expect(viners.single.pubkey, equals('author-top-1'));
        expect(viners.single.authorName, equals('Zach\uFFFD'));
        expect(viners.single.totalLoops, equals(8129352476));
        expect(viners.single.videoCount, equals(597));
        verifyNever(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        );
      },
    );

    // The archive's author names are free text, and the slider renders them
    // straight into a Text. VideoEvent's constructor is the sanitizing
    // boundary — this pins that ClassicViner inherits it on fallback too.
    test(
      'falls back to feed aggregation and carries sanitized authorName when '
      '/api/users/top fails',
      () async {
        when(
          () => mockFunnelcakeApiClient.getTopCreators(
            limit: any(named: 'limit'),
            platform: any(named: 'platform'),
          ),
        ).thenThrow(
          const FunnelcakeApiException(
            message: 'unavailable',
            statusCode: 503,
          ),
        );
        when(
          () => mockVideosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(
            videos: [
              _classicVideo(authorName: 'Zach${String.fromCharCode(0xD83D)}'),
            ],
            hasMore: false,
          ),
        );

        final container = createContainer();
        addTearDown(container.dispose);

        await container.read(funnelcakeAvailableProvider.future);
        // topClassicViners auto-disposes; without a listener it is torn down
        // mid-load and never emits.
        final subscription = container.listen(
          topClassicVinersProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        await container.read(classicVinesFeedProvider.future);
        final viners = await container.read(topClassicVinersProvider.future);

        expect(viners.single.authorName, equals('Zach\uFFFD'));
        verify(
          () => mockFunnelcakeApiClient.getTopCreators(platform: 'vine'),
        ).called(1);
      },
    );
  });
}

VideoEvent _classicVideo({required String authorName}) => VideoEvent(
  id: 'classic-1',
  pubkey: 'author-classic-1',
  createdAt: DateTime(2026, 3, 17).millisecondsSinceEpoch ~/ 1000,
  content: 'classic-1',
  timestamp: DateTime(2026, 3, 17),
  title: 'classic-1',
  videoUrl: 'https://example.com/classic-1.mp4',
  thumbnailUrl: 'https://example.com/classic-1.jpg',
  originalLoops: 100,
  authorName: authorName,
  // Non-null so the provider skips its profile prefetch side effect.
  authorAvatar: 'https://example.com/classic-1-avatar.jpg',
);
