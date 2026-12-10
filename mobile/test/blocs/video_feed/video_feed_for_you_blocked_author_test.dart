// ABOUTME: A person the viewer blocks stays out of For You when Home shows the
// ABOUTME: first page it cached before the block, with the real repository.

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/video_feed/home_feed_cache.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  // A live client reports false; an unstubbed mock getter would return null.
  @override
  bool isDisposed = false;
}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _WindowHomeFeedCache extends HomeFeedCache {
  _WindowHomeFeedCache(this.window);

  final List<VideoEvent>? window;

  @override
  Future<List<VideoEvent>?> readVideos({
    required String? pubkey,
    required String mode,
  }) async => window;

  @override
  Future<void> writeVideos({
    required String? pubkey,
    required String mode,
    required List<VideoEvent> videos,
  }) async {}

  @override
  Future<void> clearVideos({
    required String? pubkey,
    required String mode,
  }) async {}
}

final String _viewer = testPubkeyFromSeed(1);
final String _blockedAuthor = testPubkeyFromSeed(2);
final String _otherAuthor = testPubkeyFromSeed(3);
final String _windowAuthor = testPubkeyFromSeed(4);

VideoStats _stats(String digit, {required String pubkey}) => VideoStats(
  id: digit * 64,
  pubkey: pubkey,
  createdAt: DateTime.utc(2026),
  kind: EventKind.videoVertical,
  dTag: 'dtag-$digit',
  title: 'Synthetic clip',
  thumbnail: 'https://example.com/$digit.jpg',
  videoUrl: 'https://example.com/$digit.mp4',
  reactions: 0,
  comments: 0,
  reposts: 0,
  engagementScore: 0,
);

void main() {
  group(VideoFeedBloc, () {
    late _MockFunnelcakeApiClient funnelcake;
    late _MockFollowRepository follows;
    late _MockCuratedListRepository lists;
    late List<Future<RecommendationsResponse> Function()> firstPages;
    late Set<String> blocked;
    late VideosRepository repository;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      funnelcake = _MockFunnelcakeApiClient();
      follows = _MockFollowRepository();
      lists = _MockCuratedListRepository();
      firstPages = [];
      blocked = {};

      when(() => funnelcake.isAvailable).thenReturn(true);
      when(
        () => funnelcake.getRecommendations(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          seed: any(named: 'seed'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
        ),
      ).thenAnswer((invocation) {
        // Later pages never arrive; this test is about the first page.
        if (invocation.namedArguments[#cursor] != null) {
          return Completer<RecommendationsResponse>().future;
        }
        return firstPages.removeAt(0)();
      });
      when(() => follows.followingPubkeys).thenReturn([]);
      when(
        () => follows.followingStream,
      ).thenAnswer((_) => BehaviorSubject<List<String>>.seeded([]));
      when(lists.getSubscribedLists).thenReturn([]);
      when(
        () => lists.subscriptionSnapshots,
      ).thenAnswer((_) => const Stream.empty());

      repository = VideosRepository(
        nostrClient: _MockNostrClient(),
        funnelcakeApiClient: funnelcake,
        inMemoryFeedCache: InMemoryFeedCache(),
        blockFilter: blocked.contains,
        viewerPubkey: () => _viewer,
      );
    });

    Future<VideoFeedBloc> startHome({
      required bool serveCachedHomeFeed,
      List<VideoEvent>? window,
    }) async {
      final bloc = VideoFeedBloc(
        videosRepository: repository,
        followRepository: follows,
        curatedListRepository: lists,
        sharedPreferences: await SharedPreferences.getInstance(),
        userPubkey: _viewer,
        serveCachedHomeFeed: serveCachedHomeFeed,
        homeFeedCache: _WindowHomeFeedCache(window),
      );
      addTearDown(bloc.close);
      final shown = bloc.stream.firstWhere(
        (state) =>
            state.status == VideoFeedStatus.success && state.videos.isNotEmpty,
      );
      bloc.add(const VideoFeedStarted());
      await shown;
      return bloc;
    }

    group(VideoFeedLoadMoreRequested, () {
      test(
        'a reopened Home that reads its cached For You page leaves out a '
        'person blocked since',
        () async {
          firstPages.add(
            () async => RecommendationsResponse(
              videos: [
                _stats('1', pubkey: _otherAuthor),
                _stats('2', pubkey: _blockedAuthor),
              ],
              source: 'personalized',
              hasMore: true,
              nextCursor: 'c1',
            ),
          );
          final first = await startHome(serveCachedHomeFeed: false);
          expect(first.state.videos, hasLength(2));
          await first.close();

          blocked.add(_blockedAuthor);

          // Home opens again on its saved window while the start-up read of
          // the first page is slow, and the viewer reaches the window's end.
          final slowStart = Completer<RecommendationsResponse>();
          firstPages.add(() => slowStart.future);
          final reopened = await startHome(
            serveCachedHomeFeed: true,
            window: [
              VideoEvent(
                id: '9' * 64,
                pubkey: _windowAuthor,
                createdAt: 1767225600,
                content: 'Synthetic clip',
                timestamp: DateTime.utc(2026),
                videoUrl: 'https://example.com/9.mp4',
              ),
            ],
          );
          final loadedMore = reopened.stream.firstWhere(
            (state) => state.videos.length > 1 && !state.isLoadingMore,
          );
          reopened.add(const VideoFeedLoadMoreRequested());
          final shown = await loadedMore;

          expect(shown.videos.map((v) => v.id), equals(['9' * 64, '1' * 64]));
        },
      );
    });
  });
}
