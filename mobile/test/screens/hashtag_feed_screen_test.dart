// ABOUTME: Covers the standalone hashtag feed: app-bar title, pull-to-refresh,
// ABOUTME: relay results while REST is pending, held-page filters and paging.

import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart'
    show Locale, Offset, TargetPlatform, ValueListenableBuilder, ValueNotifier;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/hashtag_feed_screen.dart';
import 'package:openvine/services/hashtag_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/feed_refresh_control.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:videos_repository/videos_repository.dart';

import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart';

class _MockHashtagService extends Mock implements HashtagService {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockVideosRepository extends Mock implements VideosRepository {}

VideoEvent _video(String id) {
  const pubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  return VideoEvent(
    id: id,
    pubkey: pubkey,
    content: 'Test video',
    createdAt: 1,
    timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
    videoUrl: 'https://example.com/$id.mp4',
    thumbnailUrl: 'https://example.com/$id.jpg',
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(<VideoEvent>[]);
    registerFallbackValue(() {});
    registerFallbackValue(_video('fallback'));
  });

  late _MockHashtagService hashtagService;
  late _MockVideoEventService videoEventService;
  late _MockVideosRepository videosRepository;

  setUp(() {
    hashtagService = _MockHashtagService();
    videoEventService = _MockVideoEventService();
    videosRepository = _MockVideosRepository();
    final testVideos = [_video('video-1'), _video('video-2')];

    when(() => hashtagService.getVideosByHashtags(any())).thenReturn(const []);
    when(() => hashtagService.getHashtagStats(any())).thenReturn(null);
    when(
      () => hashtagService.subscribeToHashtagVideos(any()),
    ).thenAnswer((_) async {});
    when(
      () => videoEventService.isVideoEventKnownDeleted(any()),
    ).thenReturn(false);
    stubVideoVisibility(
      videosRepository,
      deletedFilter: videoEventService.isVideoEventKnownDeleted,
    );
    when(
      () =>
          videosRepository.getHashtagFeedVideos(hashtag: any(named: 'hashtag')),
    ).thenAnswer((_) async => HashtagFeedVideosResult.success(testVideos));
  });

  List<Override> screenOverrides() => [
    hashtagServiceProvider.overrideWithValue(hashtagService),
    videoEventServiceProvider.overrideWithValue(videoEventService),
    videosRepositoryProvider.overrideWithValue(videosRepository),
    subscribedListVideoCacheProvider.overrideWithValue(null),
  ];

  Future<void> pumpScreen(WidgetTester tester, String hashtag) async {
    await tester.pumpWidget(
      testMaterialApp(
        additionalOverrides: screenOverrides(),
        home: HashtagFeedScreen(hashtag: hashtag),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  group('renders', () {
    testWidgets(
      'relay arrivals render while the REST request is still pending',
      (
        tester,
      ) async {
        final pending = Completer<HashtagFeedVideosResult>();
        addTearDown(() {
          if (!pending.isCompleted) {
            pending.complete(const HashtagFeedVideosResult.success([]));
          }
        });
        when(
          () => videosRepository.getHashtagFeedVideos(
            hashtag: any(named: 'hashtag'),
          ),
        ).thenAnswer((_) => pending.future);
        void Function()? videoChanged;
        when(() => videoEventService.addListener(any()))
            .thenAnswer((invocation) {
              videoChanged =
                  invocation.positionalArguments.first as void Function();
            });
        await pumpScreen(tester, 'fast');
        when(() => hashtagService.getVideosByHashtags(any()))
            .thenReturn([_video('relay-video')]);
        videoChanged!();
        await tester.pump();
        expect(
          tester
              .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
              .videos
              .single
              .id,
          'relay-video',
        );
        expect(pending.isCompleted, isFalse);
      },
    );
  });

  group(HashtagFeedScreen, () {
    testWidgets(
      'loads more from a short grid and skips a duplicate page',
      (
        tester,
      ) async {
        final first = _video('video-1');
        final next = _video('video-2');
        when(() => videosRepository.getHashtagFeedVideos(hashtag: 'loops'))
            .thenAnswer(
              (_) async => HashtagFeedVideosResult.success(
                [first],
                nextCursor: 'o:50',
              ),
            );
        when(
          () => videosRepository.getHashtagFeedVideos(
            hashtag: 'loops',
            cursor: 'o:50',
          ),
        ).thenAnswer(
          (_) async => HashtagFeedVideosResult.success(
            [first],
            nextCursor: 'o:100',
          ),
        );
        when(
          () => videosRepository.getHashtagFeedVideos(
            hashtag: 'loops',
            cursor: 'o:100',
          ),
        ).thenAnswer((_) async => HashtagFeedVideosResult.success([next]));

        await pumpScreen(tester, 'loops');
        final grid = find.byType(ComposableVideoGrid);
        expect(tester.widget<ComposableVideoGrid>(grid).videos, [first]);
        expect(tester.widget<ComposableVideoGrid>(grid).hasMoreContent, isTrue);

        await tester.drag(grid, const Offset(0, -300));
        await tester.pumpAndSettle();

        expect(tester.widget<ComposableVideoGrid>(grid).videos, [first, next]);
        expect(
          tester.widget<ComposableVideoGrid>(grid).hasMoreContent,
          isFalse,
        );
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );

    testWidgets(
      'loads the new hashtag when the screen is reused for another tag',
      (
        tester,
      ) async {
        final cats = _video('video-2');
        when(
          () => videosRepository.getHashtagFeedVideos(hashtag: 'cats'),
        ).thenAnswer((_) async => HashtagFeedVideosResult.success([cats]));
        final tag = ValueNotifier('loops');
        addTearDown(tag.dispose);
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: screenOverrides(),
            home: ValueListenableBuilder<String>(
              valueListenable: tag,
              builder: (context, value, _) => HashtagFeedScreen(hashtag: value),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        tag.value = 'cats';
        await tester.pump();
        await tester.pump();
        await tester.pump();

        final grid = find.byType(ComposableVideoGrid);
        expect(tester.widget<ComposableVideoGrid>(grid).videos, [cats]);
      },
    );

    group('held pages', () {
      testWidgets('hides a video deleted after its page loaded', (
        tester,
      ) async {
        final deleted = _video('video-1');
        final kept = _video('video-2');
        when(
          () => videosRepository.getHashtagFeedVideos(hashtag: 'loops'),
        ).thenAnswer(
          (_) async => HashtagFeedVideosResult.success([deleted, kept]),
        );
        void Function()? videoChanged;
        when(() => videoEventService.addListener(any())).thenAnswer((
          invocation,
        ) {
          videoChanged =
              invocation.positionalArguments.first as void Function();
        });
        await pumpScreen(tester, 'loops');
        final grid = find.byType(ComposableVideoGrid);
        expect(tester.widget<ComposableVideoGrid>(grid).videos, [
          deleted,
          kept,
        ]);

        when(
          () => videoEventService.isVideoEventKnownDeleted(deleted),
        ).thenReturn(true);
        videoChanged!();
        await tester.pump();

        expect(tester.widget<ComposableVideoGrid>(grid).videos, [kept]);
      });

      testWidgets('hides an expired video from the held pages', (
        tester,
      ) async {
        final expired = VideoEvent(
          id: 'video-1',
          pubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          content: 'Test video',
          createdAt: 1,
          timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
          videoUrl: 'https://example.com/video-1.mp4',
          expirationTimestamp: 2,
        );
        final kept = _video('video-2');
        when(
          () => videosRepository.getHashtagFeedVideos(hashtag: 'loops'),
        ).thenAnswer(
          (_) async => HashtagFeedVideosResult.success([expired, kept]),
        );

        await pumpScreen(tester, 'loops');

        final grid = find.byType(ComposableVideoGrid);
        expect(tester.widget<ComposableVideoGrid>(grid).videos, [kept]);
      });

      testWidgets('hides a thread reply that only its relay copy shows', (
        tester,
      ) async {
        // The API lists hashtag videos without their tags.
        final listed = _video('video-1');
        final kept = _video('video-2');
        when(
          () => videosRepository.getHashtagFeedVideos(hashtag: 'loops'),
        ).thenAnswer(
          (_) async => HashtagFeedVideosResult.success([listed, kept]),
        );
        when(() => hashtagService.getVideosByHashtags(any())).thenReturn([
          listed.copyWith(
            eventKind: 34236,
            rawTags: const {'E': 'root', 'e': 'parent'},
          ),
          kept,
        ]);

        await pumpScreen(tester, 'loops');

        final grid = find.byType(ComposableVideoGrid);
        expect(tester.widget<ComposableVideoGrid>(grid).videos, [kept]);
      });

      testWidgets('hides a thread reply that a blocked account reposted', (
        tester,
      ) async {
        final listed = _video('video-1');
        final kept = _video('video-2');
        stubVideoVisibility(
          videosRepository,
          visibilityPolicy: VideoVisibilityPolicy(
            isReposterBlocked: (pubkey) => pubkey == 'reposter',
          ),
        );
        when(
          () => videosRepository.getHashtagFeedVideos(hashtag: 'loops'),
        ).thenAnswer(
          (_) async => HashtagFeedVideosResult.success([listed, kept]),
        );
        when(() => hashtagService.getVideosByHashtags(any())).thenReturn([
          listed.copyWith(
            eventKind: 34236,
            rawTags: const {'E': 'root', 'e': 'parent'},
            reposterPubkey: 'reposter',
          ),
        ]);

        await pumpScreen(tester, 'loops');

        final grid = find.byType(ComposableVideoGrid);
        expect(tester.widget<ComposableVideoGrid>(grid).videos, [kept]);
      });

      for (final (name, relayCopy, policy) in [
        (
          'the server knows from the Vine archive',
          _video('video-1'),
          VideoVisibilityPolicy(
            isSourceHidden: (video) => !video.isVerifiedArchive,
          ),
        ),
        (
          'a blocked account reposted',
          _video('video-1').copyWith(reposterPubkey: 'reposter'),
          VideoVisibilityPolicy(
            isReposterBlocked: (pubkey) => pubkey == 'reposter',
          ),
        ),
      ]) {
        testWidgets('keeps an API video that $name', (tester) async {
          final listed = [
            for (final id in ['video-1', 'video-2'])
              _video(id).copyWith(isVerifiedArchive: true),
          ];
          stubVideoVisibility(videosRepository, visibilityPolicy: policy);
          when(
            () => videosRepository.getHashtagFeedVideos(hashtag: 'loops'),
          ).thenAnswer((_) async => HashtagFeedVideosResult.success(listed));
          when(
            () => hashtagService.getVideosByHashtags(any()),
          ).thenReturn([relayCopy]);

          await pumpScreen(tester, 'loops');

          final grid = find.byType(ComposableVideoGrid);
          expect(tester.widget<ComposableVideoGrid>(grid).videos, listed);
        });
      }
    });

    testWidgets('hides a thread reply while the API lists nothing', (
      tester,
    ) async {
      final reply = _video('video-1').copyWith(
        eventKind: 34236,
        rawTags: const {'E': 'root', 'e': 'parent'},
      );
      final kept = _video('video-2');
      when(
        () => videosRepository.getHashtagFeedVideos(hashtag: 'loops'),
      ).thenAnswer((_) async => const HashtagFeedVideosResult.success([]));
      when(
        () => hashtagService.getVideosByHashtags(any()),
      ).thenReturn([reply, kept]);

      await pumpScreen(tester, 'loops');

      final grid = find.byType(ComposableVideoGrid);
      expect(tester.widget<ComposableVideoGrid>(grid).videos, [kept]);
    });

    testWidgets('titles its app bar with the hashtag', (tester) async {
      await pumpScreen(tester, 'bitcoin');

      expect(find.text('#bitcoin'), findsOneWidget);
    });

    testWidgets('offers pull-to-refresh over the results', (tester) async {
      await pumpScreen(tester, 'bitcoin');

      // FeedRefreshControl is only inserted when the grid is given an
      // onRefresh, so its presence is what proves the screen wired one.
      expect(find.byType(FeedRefreshControl), findsOneWidget);
    });

    testWidgets('a pull asks the relays again', (tester) async {
      Future<void> refresh() =>
          hashtagService.subscribeToHashtagVideos(['bitcoin'], refresh: true);
      when(refresh).thenAnswer((_) async {});
      await pumpScreen(tester, 'bitcoin');
      verifyNever(refresh);

      await tester.fling(
        find.byType(ComposableVideoGrid),
        const Offset(0, 400),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      verify(refresh).called(1);
    });

    testWidgets('cuts an over-long hashtag off in the empty state', (
      tester,
    ) async {
      when(
        () => videosRepository.getHashtagFeedVideos(
          hashtag: any(named: 'hashtag'),
        ),
      ).thenAnswer((_) async => const HashtagFeedVideosResult.success([]));
      final pastedList = 'VineHashtagsMasterList' * 40;

      await pumpScreen(tester, pastedList);

      final title = find.text(
        lookupAppLocalizations(
          const Locale('en'),
        ).hashtagFeedEmptyTitle(pastedList),
      );
      expect(title, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(title);
      expect(paragraph.didExceedMaxLines, isTrue);
    });
  });
}
