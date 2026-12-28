// ABOUTME: Feed keyboard shortcuts, continuous playback and start-paused feeds
// ABOUTME: Exercises native playback commands through a platform-channel fixture

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:divine_video_player/divine_video_player.dart'
    show DivineVideoPlayerController;
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:likes_repository/likes_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_cache/media_cache.dart' show CancellableCacheOperation;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart'
    show ViewTrafficSource;
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/subtitle_providers.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/services/video_moderation_status_service.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_feed_item/feed_videos.dart';
import 'package:openvine/widgets/video_feed_item/player_gesture_surface.dart';
import 'package:reposts_repository/reposts_repository.dart';

import '../../helpers/divine_video_player_channel.dart';
import '../../helpers/test_provider_overrides.dart';

class _MockVideoPlaybackStatusCubit extends MockCubit<VideoPlaybackStatusState>
    implements VideoPlaybackStatusCubit {}

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

class _MockConnectionStatusService extends Mock
    implements ConnectionStatusService {}

class _MockVideoModerationStatusService extends Mock
    implements VideoModerationStatusService {}

class _MockLikesRepository extends Mock implements LikesRepository {}

class _MockCommentsRepository extends Mock implements CommentsRepository {}

class _MockRepostsRepository extends Mock implements RepostsRepository {}

class _NoopAnalyticsService extends AnalyticsService {
  _NoopAnalyticsService()
    : super(backgroundActivityManager: BackgroundActivityManager());

  @override
  Future<void> trackDetailedVideoViewWithUser(
    VideoEvent video, {
    required String? userId,
    required String source,
    required String eventType,
    String? sessionToken,
    Duration? watchDuration,
    Duration? totalDuration,
    double? loopCount,
    bool? completedVideo,
    ViewTrafficSource trafficSource = ViewTrafficSource.unknown,
    String? sourceDetail,
  }) async {}
}

class _NoopSeenVideosService extends SeenVideosService {
  @override
  Future<void> recordVideoView(
    String videoId, {
    int? loopCount,
    Duration? watchDuration,
  }) async {}
}

/// Stands in for the native players: counts their method calls and reports
/// the status a real player would after `play` and `pause`.
class _NativePlayerHarness {
  _NativePlayerHarness(this.tester);

  final WidgetTester tester;
  final Map<int, List<String>> callsByPlayer = <int, List<String>>{};
  final Set<int> _installedPlayerIds = <int>{};
  int? lastPlayedPlayerId;

  /// A Mac-hosted player shows no frame before its first `play`.
  bool _firstFrameRendered = true;

  static const _globalChannel = MethodChannel('divine_video_player');
  static const _codec = StandardMethodCodec();

  void install({
    Iterable<int> playerIds = const <int>[0, 1, 2],
    bool requiresExplicitPlayback = false,
  }) {
    DivineVideoPlayerController.resetIdCounterForTesting();
    _firstFrameRendered = !requiresExplicitPlayback;
    lastPlayedPlayerId = null;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      (call) async => call.method == 'create'
          ? <Object?, Object?>{
              'requiresExplicitPlayback': requiresExplicitPlayback,
            }
          : null,
    );

    for (final playerId in playerIds) {
      _installedPlayerIds.add(playerId);
      final eventChannelName = 'divine_video_player/player_$playerId/events';

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel('divine_video_player/player_$playerId'),
        (call) async {
          (callsByPlayer[playerId] ??= <String>[]).add(call.method);
          if (call.method == 'play') {
            lastPlayedPlayerId = playerId;
            _firstFrameRendered = true;
            _report(eventChannelName, 'playing');
          }
          if (call.method == 'pause') _report(eventChannelName, 'paused');
          return null;
        },
      );

      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        eventChannelName,
        (message) async {
          final call = _codec.decodeMethodCall(message);
          if (call.method == 'listen') _report(eventChannelName, 'ready');
          return _codec.encodeSuccessEnvelope(null);
        },
      );
    }
  }

  void _report(String eventChannelName, String status) {
    scheduleMicrotask(() => _sendState(eventChannelName, status));
  }

  Future<void> _sendState(
    String eventChannelName,
    String status, {
    int? positionMs,
    int? durationMs,
    bool? didCompleteLoop,
  }) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      eventChannelName,
      _codec.encodeSuccessEnvelope(<Object?, Object?>{
        'status': status,
        'videoWidth': 1280,
        'videoHeight': 720,
        'isFirstFrameRendered': _firstFrameRendered,
        'positionMs': ?positionMs,
        'durationMs': ?durationMs,
        'didCompleteLoop': ?didCompleteLoop,
      }),
      (_) {},
    );
  }

  Future<void> completePlay(int playerId) async {
    final channel = 'divine_video_player/player_$playerId/events';
    await _sendState(channel, 'playing', positionMs: 5850, durationMs: 6000);
    await _sendState(channel, 'playing', positionMs: 100, durationMs: 6000);
  }

  Future<void> restartHlsLoop(int playerId) async {
    final channel = 'divine_video_player/player_$playerId/events';
    await _sendState(channel, 'playing', positionMs: 5850, durationMs: 6000);
    await _sendState(
      channel,
      'buffering',
      positionMs: 6000,
      durationMs: 6000,
      didCompleteLoop: true,
    );
    await _sendState(channel, 'buffering', positionMs: 0, durationMs: 6000);
    await _sendState(channel, 'playing', positionMs: 100, durationMs: 6000);
  }

  int countCalls(String method) => callsByPlayer.values
      .expand((calls) => calls)
      .where((call) => call == method)
      .length;

  void dispose() {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _globalChannel,
      null,
    );
    for (final playerId in _installedPlayerIds) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel('divine_video_player/player_$playerId'),
        null,
      );
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'divine_video_player/player_$playerId/events',
        null,
      );
    }
    _installedPlayerIds.clear();
  }
}

const _testPubkey =
    'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3';

VideoEvent _makeVideo(int index, {List<String> warnLabels = const []}) =>
    VideoEvent(
      id: index.toRadixString(16).padLeft(64, 'a'),
      pubkey: _testPubkey,
      createdAt: 1704067200 + index,
      content: 'Video $index',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
      videoUrl: 'https://example.com/video$index.mp4',
      warnLabels: warnLabels,
    );

void main() {
  setUpAll(() {
    registerFallbackValue(const VideoInteractionsSubscriptionRequested());
    InfiniteVideoFeed.debugIsSupportedOverride = true;
  });

  tearDownAll(() {
    InfiniteVideoFeed.debugIsSupportedOverride = null;
  });

  group(FeedVideos, () {
    late _NativePlayerHarness harness;
    late _MockVideoVolumeCubit volumeCubit;
    late List<int> activeIndices;
    late ProviderContainer container;

    Future<void> pumpFeed(
      WidgetTester tester,
      List<VideoEvent> videos, {
      bool autoAdvance = false,
      bool replaceInPlaceOnAdvance = false,
      bool startPaused = false,
      GlobalKey<FeedVideosState>? feedKey,
      bool requiresExplicitPlayback = false,
      Iterable<int> playerIds = const <int>[0, 1, 2],
    }) async {
      harness = _NativePlayerHarness(tester)
        ..install(
          playerIds: playerIds,
          requiresExplicitPlayback: requiresExplicitPlayback,
        );
      addTearDown(harness.dispose);
      activeIndices = <int>[];

      final likes = _MockLikesRepository();
      when(
        likes.watchLikedEventIds,
      ).thenAnswer((_) => const Stream<List<String>>.empty());
      when(
        () => likes.isLikedResolvingCoordinate(
          eventId: any(named: 'eventId'),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenAnswer((_) async => false);
      when(
        () => likes.getLikeCount(
          any(),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenAnswer((_) async => 0);
      final comments = _MockCommentsRepository();
      when(
        () => comments.getCommentsCount(
          any(),
          rootAddressableId: any(named: 'rootAddressableId'),
        ),
      ).thenAnswer((_) async => 0);
      final reposts = _MockRepostsRepository();
      when(
        reposts.watchRepostedAddressableIds,
      ).thenAnswer((_) => const Stream<Set<String>>.empty());
      when(
        () => reposts.getRepostCountByEventId(any()),
      ).thenAnswer((_) async => 0);

      final playbackCubit = _MockVideoPlaybackStatusCubit();
      when(() => playbackCubit.state).thenReturn(VideoPlaybackStatusState());
      whenListen(
        playbackCubit,
        const Stream<VideoPlaybackStatusState>.empty(),
      );
      final autoAdvanceCubit = FeedAutoAdvanceCubit()
        ..setEnabled(enabled: autoAdvance);
      addTearDown(autoAdvanceCubit.close);
      volumeCubit = _MockVideoVolumeCubit();
      when(() => volumeCubit.state).thenReturn(const VideoVolumeState());
      whenListen(volumeCubit, const Stream<VideoVolumeState>.empty());

      // Three videos prefetch their neighbours to disk.
      final cache = createMockMediaCacheManager();
      when(
        () => cache.cacheFileCancellable(
          any(),
          key: any(named: 'key'),
          authHeaders: any(named: 'authHeaders'),
        ),
      ).thenAnswer(
        (_) => CancellableCacheOperation.fromStream(const Stream.empty()),
      );

      container = ProviderContainer(
        overrides: [
          ...getStandardTestOverrides(
            mockAuthService: createMockAuthService(),
            analyticsService: _NoopAnalyticsService(),
            mockMediaCacheManager: cache,
          ),
          seenVideosServiceProvider.overrideWithValue(_NoopSeenVideosService()),
          connectionStatusServiceProvider.overrideWithValue(
            _MockConnectionStatusService(),
          ),
          videoModerationStatusServiceProvider.overrideWithValue(
            _MockVideoModerationStatusService(),
          ),
          subtitleVisibilityProvider.overrideWithValue(false),
          likesRepositoryProvider.overrideWithValue(likes),
          commentsRepositoryProvider.overrideWithValue(comments),
          repostsRepositoryProvider.overrideWithValue(reposts),
        ].cast(),
      );
      container.read(appForegroundProvider.notifier).setForeground(true);
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<FeedAutoAdvanceCubit>.value(
                  value: autoAdvanceCubit,
                ),
                BlocProvider<VideoPlaybackStatusCubit>.value(
                  value: playbackCubit,
                ),
                BlocProvider<VideoVolumeCubit>.value(value: volumeCubit),
              ],
              child: Scaffold(
                body: FeedVideos(
                  key: feedKey,
                  videos: videos,
                  startPaused: startPaused,
                  replaceInPlaceOnAdvance: replaceInPlaceOnAdvance,
                  onNearEnd: () {},
                  onActiveVideoChanged: (_, index) => activeIndices.add(index),
                ),
              ),
            ),
          ),
        ),
      );
      // Let the current player start and the feed take the focus.
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      // A page animation starts on the next frame, then runs its course.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }

    group('continuous playback', () {
      Future<void> finishPlays(
        WidgetTester tester,
        int playerId,
        int count,
      ) async {
        for (var i = 0; i < count; i++) {
          await harness.completePlay(playerId);
          await tester.pump();
        }
        await tester.pump();
      }

      testWidgets('keeps looping past ten unattended plays without pausing', (
        tester,
      ) async {
        await pumpFeed(tester, [_makeVideo(0)]);
        final pauses = harness.countCalls('pause');

        await finishPlays(tester, 0, 15);
        expect(harness.countCalls('pause'), pauses);
        expect(
          find.byKey(const ValueKey('paused-playback-controls')),
          findsNothing,
        );
        await unmount(tester);
      });

      testWidgets('keeps looping across native HLS restarts without pausing', (
        tester,
      ) async {
        await pumpFeed(tester, [_makeVideo(0), _makeVideo(1)]);
        final pauses = harness.countCalls('pause');

        for (var lap = 0; lap < 12; lap++) {
          await harness.restartHlsLoop(0);
          await tester.pump();
        }
        expect(harness.countCalls('pause'), pauses);
        expect(
          find.byKey(const ValueKey('paused-playback-controls')),
          findsNothing,
        );
        expect(activeIndices, isEmpty);

        // The same restart moves Auto on, so the laps above did complete.
        tester
            .element(find.byType(FeedVideos))
            .read<FeedAutoAdvanceCubit>()
            .setEnabled(enabled: true);
        await tester.pump();
        await harness.restartHlsLoop(0);
        // A page animation starts on the next frame, then runs its course.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        expect(activeIndices, equals([1]));
        await unmount(tester);
      });

      testWidgets('keeps auto-advancing past ten unattended videos', (
        tester,
      ) async {
        await pumpFeed(tester, [
          _makeVideo(0),
          _makeVideo(1),
        ], autoAdvance: true);

        for (var play = 0; play < 12; play++) {
          await finishPlays(tester, play.isEven ? 0 : 1, 1);
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump();
          expect(activeIndices, hasLength(play + 1));
          expect(activeIndices.last, play.isEven ? 1 : 0);
        }

        expect(
          find.byKey(const ValueKey('paused-playback-controls')),
          findsNothing,
        );
        await unmount(tester);
      });

      group('startPaused handoff', () {
        testWidgets('starts paused, stays paused on foregrounding, and '
            'resumes on one tap', (tester) async {
          await pumpFeed(tester, [_makeVideo(0)], startPaused: true);
          expect(harness.countCalls('play'), 0);

          container.read(appForegroundProvider.notifier).setForeground(false);
          await tester.pump();
          container.read(appForegroundProvider.notifier).setForeground(true);
          await tester.pump();
          await tester.pump();
          expect(harness.countCalls('play'), 0);

          final volumeUpdates = harness.countCalls('setVolume');
          await tester.tap(find.byType(PlayerGestureSurface));
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump();
          expect(harness.countCalls('play'), 1);
          // Playing through the feed applies the volume; a direct controller
          // play skips it.
          expect(harness.countCalls('setVolume'), volumeUpdates + 1);
          await unmount(tester);
        });

        testWidgets('Up on the first page keeps the hold, so a tap still '
            'plays through the feed', (tester) async {
          await pumpFeed(tester, [_makeVideo(0)], startPaused: true);

          await press(tester, LogicalKeyboardKey.arrowUp);
          expect(harness.countCalls('play'), 0);

          final volumeUpdates = harness.countCalls('setVolume');
          await tester.tap(find.byType(PlayerGestureSurface));
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump();
          expect(harness.countCalls('play'), 1);
          // Playing through the feed applies the volume; a direct controller
          // play skips it.
          expect(harness.countCalls('setVolume'), volumeUpdates + 1);
          await unmount(tester);
        });

        testWidgets('a manual page change resumes while programmatic moves '
            'keep the pause hold', (tester) async {
          final feedKey = GlobalKey<FeedVideosState>();
          await pumpFeed(
            tester,
            [_makeVideo(0), _makeVideo(1), _makeVideo(2)],
            feedKey: feedKey,
            startPaused: true,
          );
          expect(harness.countCalls('play'), 0);

          final advance = feedKey.currentState!.animateToPage(2);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 150));
          expect(activeIndices, [1]);
          expect(harness.countCalls('play'), 0);
          await tester.pump(const Duration(milliseconds: 350));
          await advance;
          expect(activeIndices, [1, 2]);
          expect(harness.countCalls('play'), 0);

          await press(tester, LogicalKeyboardKey.arrowUp);
          expect(activeIndices, [1, 2, 1]);
          expect(harness.countCalls('play'), 1);
          await unmount(tester);
        });

        testWidgets('View Anyway plays the video', (tester) async {
          await pumpFeed(tester, [
            _makeVideo(0, warnLabels: const ['nsfw']),
          ], startPaused: true);
          expect(harness.countCalls('play'), 0);

          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.contentWarningViewAnyway));
          await tester.pump();
          await tester.pump();
          expect(harness.countCalls('play'), 1);
          await unmount(tester);
        });

        testWidgets('enables Auto from a startPaused series under reduced '
            'motion', (tester) async {
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          await pumpFeed(
            tester,
            [_makeVideo(0), _makeVideo(1)],
            replaceInPlaceOnAdvance: true,
            startPaused: true,
          );
          expect(harness.countCalls('play'), 0);

          tester
              .element(find.byType(FeedVideos))
              .read<FeedAutoAdvanceCubit>()
              .setEnabled(enabled: true);
          await tester.pump();
          await tester.pump();
          expect(harness.countCalls('play'), 1);

          await finishPlays(tester, 0, 1);
          expect(activeIndices, equals([1]));
          await unmount(tester);
        });
      });

      group('replaceInPlaceOnAdvance', () {
        Future<(InfiniteVideoFeedState, List<double>)> pumpSeries(
          WidgetTester tester, {
          bool autoAdvance = false,
          GlobalKey<FeedVideosState>? feedKey,
        }) async {
          await pumpFeed(
            tester,
            [_makeVideo(0), _makeVideo(1), _makeVideo(2)],
            feedKey: feedKey,
            autoAdvance: autoAdvance,
            replaceInPlaceOnAdvance: true,
          );
          final feed = tester.state<InfiniteVideoFeedState>(
            find.byType(InfiniteVideoFeed),
          );
          final observedPositions = <double>[];
          feed.pagePositionListenable.addListener(
            () => observedPositions.add(feed.pagePositionListenable.value),
          );
          return (feed, observedPositions);
        }

        testWidgets('the paused overlay offers Auto under reduced motion', (
          tester,
        ) async {
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          await pumpSeries(tester);

          await tester.tap(find.byType(PlayerGestureSurface));
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump(const Duration(milliseconds: 220));

          final l10n = lookupAppLocalizations(const Locale('en'));
          final toggle = find.bySemanticsLabel(
            l10n.videoActionEnableAutoAdvance,
          );
          expect(toggle, findsOneWidget);
          await tester.tap(toggle);
          await tester.pump();
          await finishPlays(tester, 0, 1);
          expect(activeIndices, equals([1]));
          await unmount(tester);
        });

        testWidgets('Auto cuts between episodes and wraps to a warm start', (
          tester,
        ) async {
          final (feed, observedPositions) = await pumpSeries(
            tester,
            autoAdvance: true,
          );

          // A single position update per move means no intermediate frames.
          await finishPlays(tester, 0, 1);
          expect(feed.currentIndex, equals(1));
          expect(activeIndices, equals([1]));
          expect(observedPositions, equals([1.0]));

          await finishPlays(tester, 1, 1);
          expect(feed.currentIndex, equals(2));
          expect(activeIndices, equals([1, 2]));
          expect(observedPositions, equals([1.0, 2.0]));
          // The first episode stays loaded for the wrap.
          expect(feed.debugLiveControllerIndices, contains(0));

          // The wrap cuts back to 0 without passing through 1.
          await finishPlays(tester, 2, 1);
          expect(feed.currentIndex, equals(0));
          expect(activeIndices, equals([1, 2, 0]));
          expect(observedPositions, equals([1.0, 2.0, 0.0]));

          await unmount(tester);
        });

        testWidgets('Auto keeps advancing past ten episodes without pausing', (
          tester,
        ) async {
          await pumpFeed(
            tester,
            List<VideoEvent>.generate(13, _makeVideo),
            autoAdvance: true,
            replaceInPlaceOnAdvance: true,
            playerIds: List<int>.generate(15, (i) => i),
          );
          final feed = tester.state<InfiniteVideoFeedState>(
            find.byType(InfiniteVideoFeed),
          );

          for (var episode = 0; episode < 12; episode++) {
            await finishPlays(tester, harness.lastPlayedPlayerId!, 1);
            expect(feed.currentIndex, equals(episode + 1));
          }

          expect(activeIndices, equals(List<int>.generate(12, (i) => i + 1)));
          expect(
            find.byKey(const ValueKey('paused-playback-controls')),
            findsNothing,
          );
          await unmount(tester);
        });

        testWidgets('a bottom-bar jump plays after a paused start', (
          tester,
        ) async {
          final feedKey = GlobalKey<FeedVideosState>();
          await pumpFeed(
            tester,
            [_makeVideo(0), _makeVideo(1)],
            feedKey: feedKey,
            replaceInPlaceOnAdvance: true,
            startPaused: true,
          );
          expect(harness.countCalls('play'), 0);

          await feedKey.currentState!.advanceFromUserAction(1);
          await tester.pump();
          await tester.pump();
          expect(activeIndices, equals([1]));
          expect(harness.countCalls('play'), 1);
          await unmount(tester);
        });

        testWidgets('a bottom-bar jump cuts straight to the episode', (
          tester,
        ) async {
          final feedKey = GlobalKey<FeedVideosState>();
          final (feed, observedPositions) = await pumpSeries(
            tester,
            feedKey: feedKey,
          );

          await feedKey.currentState!.advanceFromUserAction(2);

          expect(feed.currentIndex, equals(2));
          expect(activeIndices, equals([2]));
          expect(observedPositions, equals([2.0]));
          await unmount(tester);
        });

        testWidgets('keyboard next and previous cut without animating', (
          tester,
        ) async {
          final (feed, observedPositions) = await pumpSeries(tester);

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump();
          expect(feed.currentIndex, equals(1));
          expect(observedPositions, equals([1.0]));

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pump();
          expect(feed.currentIndex, equals(0));
          expect(observedPositions, equals([1.0, 0.0]));
          await unmount(tester);
        });
      });
    });

    testWidgets('Down moves to the next video and Up back', (tester) async {
      await pumpFeed(tester, [_makeVideo(0), _makeVideo(1), _makeVideo(2)]);

      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowUp);

      expect(activeIndices, equals([1, 0]));
      await unmount(tester);
    });

    testWidgets('Space pauses the video on screen and plays it again', (
      tester,
    ) async {
      await pumpFeed(tester, [_makeVideo(0)]);
      expect(harness.countCalls('play'), greaterThanOrEqualTo(1));
      final plays = harness.countCalls('play');
      final pauses = harness.countCalls('pause');

      await press(tester, LogicalKeyboardKey.space);
      expect(harness.countCalls('pause'), equals(pauses + 1));

      await press(tester, LogicalKeyboardKey.space);
      expect(harness.countCalls('play'), equals(plays + 1));
      await unmount(tester);
    });

    group('on a Mac host', () {
      testWidgets(
        'autoplays while foregrounded and continues on auto-advance',
        (
          tester,
        ) async {
          await pumpFeed(
            tester,
            [_makeVideo(0), _makeVideo(1)],
            requiresExplicitPlayback: true,
            autoAdvance: true,
          );
          expect(harness.countCalls('play'), 1);

          await harness.completePlay(0);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump();
          expect(activeIndices.last, 1);
          expect(harness.callsByPlayer[1], contains('play'));
          await unmount(tester);
        },
      );

      testWidgets('toggling Auto on resumes playback after focus loss', (
        tester,
      ) async {
        await pumpFeed(
          tester,
          [_makeVideo(0), _makeVideo(1)],
          requiresExplicitPlayback: true,
        );
        expect(harness.countCalls('play'), 1);

        final focus = container.read(playbackWindowFocusedProvider.notifier);
        focus.setFocused(false);
        await tester.pump();
        focus.setFocused(true);
        await tester.pump();
        expect(harness.countCalls('play'), 1);

        tester
            .element(find.byType(FeedVideos))
            .read<FeedAutoAdvanceCubit>()
            .setEnabled(enabled: true);
        await tester.pump();
        await tester.pump();
        expect(harness.countCalls('play'), 2);
        await unmount(tester);
      });

      testWidgets('ignores a delayed tap across a host interruption', (
        tester,
      ) async {
        await pumpFeed(tester, [_makeVideo(0)], requiresExplicitPlayback: true);
        expect(harness.countCalls('play'), 1);
        final focus = container.read(playbackWindowFocusedProvider.notifier);
        focus.setFocused(false);
        await tester.pump();
        focus.setFocused(true);
        await tester.pump();
        expect(harness.countCalls('play'), 1);

        final surface = find.byType(PlayerGestureSurface);
        await tester.tap(surface);
        await interruptHostPlayback(tester);
        await tester.pump(kDoubleTapTimeout);
        await tester.pump();
        expect(harness.countCalls('play'), 1);

        await tester.tap(surface);
        await tester.pump(kDoubleTapTimeout);
        await tester.pump();
        expect(harness.countCalls('play'), 2);
        await unmount(tester);
      });

      testWidgets('a tap starting unfocused cannot play after refocus', (
        tester,
      ) async {
        await pumpFeed(tester, [_makeVideo(0)], requiresExplicitPlayback: true);
        expect(harness.countCalls('play'), 1);
        final focus = container.read(playbackWindowFocusedProvider.notifier);
        focus.setFocused(false);
        await tester.pump();
        await tester.tap(find.byType(PlayerGestureSurface));
        focus.setFocused(true);
        await tester.pump(kDoubleTapTimeout);
        await tester.pump();
        expect(harness.countCalls('play'), 1);

        // A screen reader's fresh Play action has no pointer-down event.
        final l10n = lookupAppLocalizations(const Locale('en'));
        final node = tester.getSemantics(find.byType(PlayerGestureSurface));
        expect(node.label, l10n.videoPlayerPlayVideo);
        node.owner!.performAction(node.id, SemanticsAction.tap);
        await tester.pump();
        expect(harness.countCalls('play'), 2);
        await unmount(tester);
      });

      testWidgets(
        'pauses on focus loss, stays paused on refocus, and starts on tap',
        (tester) async {
          await pumpFeed(
            tester,
            [_makeVideo(0)],
            requiresExplicitPlayback: true,
          );
          expect(harness.countCalls('play'), 1);

          final focus = container.read(playbackWindowFocusedProvider.notifier);
          focus.setFocused(false);
          await tester.pump();
          focus.setFocused(true);
          await tester.pump();
          expect(harness.countCalls('play'), 1);

          await tester.tap(find.byType(PlayerGestureSurface));
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump();
          expect(harness.countCalls('play'), 2);
          await unmount(tester);
        },
      );

      // The feed sets its volume before every play it starts itself, so the
      // volume call is how the tap shows it went through the feed, which
      // also arms the load watchdog and keeps the play across a failover.
      testWidgets('a tap after focus loss resumes the video through the feed', (
        tester,
      ) async {
        await pumpFeed(
          tester,
          [_makeVideo(0)],
          requiresExplicitPlayback: true,
        );
        final focus = container.read(playbackWindowFocusedProvider.notifier);
        focus.setFocused(false);
        await tester.pump();
        focus.setFocused(true);
        await tester.pump();
        harness.callsByPlayer[0]!.clear();

        await tester.tap(find.byType(PlayerGestureSurface));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        expect(
          harness.callsByPlayer[0],
          containsAllInOrder(['setVolume', 'play']),
        );
        await unmount(tester);
      });

      testWidgets('a paused video resumes when Auto is turned on', (
        tester,
      ) async {
        await pumpFeed(
          tester,
          [_makeVideo(0)],
          requiresExplicitPlayback: true,
        );
        expect(harness.countCalls('play'), 1);

        await tester.tap(find.byType(PlayerGestureSurface));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump();
        expect(harness.countCalls('pause'), greaterThanOrEqualTo(1));

        tester
            .element(find.byType(FeedVideos))
            .read<FeedAutoAdvanceCubit>()
            .setEnabled(enabled: true);
        await tester.pump();
        await tester.pump();
        expect(harness.countCalls('play'), 2);
        await unmount(tester);
      });

      testWidgets('Space starts a video held paused after focus loss', (
        tester,
      ) async {
        await pumpFeed(
          tester,
          [_makeVideo(0)],
          requiresExplicitPlayback: true,
        );
        expect(harness.countCalls('play'), 1);

        final focus = container.read(playbackWindowFocusedProvider.notifier);
        focus.setFocused(false);
        await tester.pump();
        focus.setFocused(true);
        await tester.pump();
        expect(harness.countCalls('play'), 1);

        await press(tester, LogicalKeyboardKey.space);
        expect(harness.countCalls('play'), 2);
        await unmount(tester);
      });
    });

    testWidgets('Space pauses the video paged to, not the one before', (
      tester,
    ) async {
      await pumpFeed(tester, [_makeVideo(0), _makeVideo(1)]);
      await press(tester, LogicalKeyboardKey.arrowDown);
      final plays = harness.countCalls('play');
      final pauses = harness.countCalls('pause');

      await press(tester, LogicalKeyboardKey.space);

      expect(harness.countCalls('pause'), equals(pauses + 1));
      expect(harness.countCalls('play'), equals(plays));
      await unmount(tester);
    });

    testWidgets('Space does not start a video behind a content warning', (
      tester,
    ) async {
      await pumpFeed(tester, [
        _makeVideo(0, warnLabels: const ['nsfw']),
      ]);
      expect(find.byType(ContentWarningBlurOverlay), findsOneWidget);

      await press(tester, LogicalKeyboardKey.space);

      expect(harness.countCalls('play'), equals(0));
      await unmount(tester);
    });

    testWidgets('M mutes', (tester) async {
      await pumpFeed(tester, [_makeVideo(0)]);

      await press(tester, LogicalKeyboardKey.keyM);

      verify(() => volumeCubit.toggleMute()).called(1);
      await unmount(tester);
    });
  });
}
