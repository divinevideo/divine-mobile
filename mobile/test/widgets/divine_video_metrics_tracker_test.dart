// ABOUTME: Lifecycle tests for DivineVideoMetricsTracker view analytics
// ABOUTME: Verifies native player active/inactive, dispose, and video changes

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/generated/product_analytics.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/new_profile_videos_repository.dart';
import 'package:openvine/router/route_extra_codec.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/account_state_write_barrier.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/widgets/divine_video_metrics_tracker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/test_provider_overrides.dart' show MockSharedPreferences;

class _Pending extends Mock implements NewProfileVideosRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockAuthService extends Mock implements AuthService {}

class _MockDivineVideoPlayerController extends Mock
    implements DivineVideoPlayerController {}

class _RecordingAnalyticsService extends AnalyticsService {
  _RecordingAnalyticsService()
    : super(backgroundActivityManager: BackgroundActivityManager());

  final events = <_TrackedAnalyticsEvent>[];
  final impressions = <_RecordedImpression>[];
  final playbackSessions = <_RecordedPlaybackSession>[];

  @override
  Future<String?> recordContentImpression({
    required String contentId,
    required ProductAnalyticsV2Surface surface,
    required int position,
    required int visibleMs,
    String? recommendationId,
  }) async {
    impressions.add(
      _RecordedImpression(
        contentId: contentId,
        surface: surface,
        position: position,
        visibleMs: visibleMs,
      ),
    );
    return 'impression-id';
  }

  @override
  Future<String?> recordPlaybackSession({
    required String playbackSessionId,
    required String contentId,
    required ProductAnalyticsV2Surface surface,
    required int durationMs,
    required int watchedMs,
    required int loopCount,
    required bool completed,
    required ProductAnalyticsV2PlaybackEndReason endReason,
  }) async {
    playbackSessions.add(
      _RecordedPlaybackSession(
        playbackSessionId: playbackSessionId,
        contentId: contentId,
        surface: surface,
        durationMs: durationMs,
        watchedMs: watchedMs,
        loopCount: loopCount,
        completed: completed,
        endReason: endReason,
      ),
    );
    return 'playback-id';
  }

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
  }) async {
    events.add(
      _TrackedAnalyticsEvent(
        video: video,
        userId: userId,
        source: source,
        eventType: eventType,
        sessionToken: sessionToken,
        watchDuration: watchDuration,
        totalDuration: totalDuration,
        loopCount: loopCount,
        completedVideo: completedVideo,
        trafficSource: trafficSource,
        sourceDetail: sourceDetail,
      ),
    );
  }
}

/// Fails every publish, so an unguarded fire-and-forget call surfaces as an
/// unhandled zone error and fails the test.
class _ThrowingAnalyticsService extends _RecordingAnalyticsService {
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
  }) async {
    await super.trackDetailedVideoViewWithUser(
      video,
      userId: userId,
      source: source,
      eventType: eventType,
      sessionToken: sessionToken,
      watchDuration: watchDuration,
      totalDuration: totalDuration,
      loopCount: loopCount,
      completedVideo: completedVideo,
      trafficSource: trafficSource,
      sourceDetail: sourceDetail,
    );
    throw StateError('publish failed');
  }
}

class _RecordingSeenVideosService extends SeenVideosService {
  final records = <_SeenVideoRecord>[];

  @override
  Future<void> recordVideoView(
    String videoId, {
    int? loopCount,
    Duration? watchDuration,
  }) async {
    // Mirrors SeenVideoMetrics.updateSession: one entry per video, and
    // repeat calls accumulate onto it. Recording raw calls instead would
    // make a per-segment flush look like a duplicate seen entry.
    for (final record in records) {
      if (record.videoId != videoId) continue;
      record.loopCount += loopCount ?? 0;
      record.watchDuration += watchDuration ?? Duration.zero;
      return;
    }
    records.add(
      _SeenVideoRecord(
        videoId: videoId,
        loopCount: loopCount ?? 0,
        watchDuration: watchDuration ?? Duration.zero,
      ),
    );
  }
}

class _TrackedAnalyticsEvent {
  const _TrackedAnalyticsEvent({
    required this.video,
    required this.userId,
    required this.source,
    required this.eventType,
    required this.sessionToken,
    required this.watchDuration,
    required this.totalDuration,
    required this.loopCount,
    required this.completedVideo,
    required this.trafficSource,
    required this.sourceDetail,
  });

  final VideoEvent video;
  final String? userId;
  final String source;
  final String eventType;
  final String? sessionToken;
  final Duration? watchDuration;
  final Duration? totalDuration;
  final double? loopCount;
  final bool? completedVideo;
  final ViewTrafficSource trafficSource;
  final String? sourceDetail;
}

class _SeenVideoRecord {
  _SeenVideoRecord({
    required this.videoId,
    required this.loopCount,
    required this.watchDuration,
  });

  final String videoId;
  int loopCount;
  Duration watchDuration;
}

class _RecordedImpression {
  const _RecordedImpression({
    required this.contentId,
    required this.surface,
    required this.position,
    required this.visibleMs,
  });

  final String contentId;
  final ProductAnalyticsV2Surface surface;
  final int position;
  final int visibleMs;
}

class _RecordedPlaybackSession {
  const _RecordedPlaybackSession({
    required this.playbackSessionId,
    required this.contentId,
    required this.surface,
    required this.durationMs,
    required this.watchedMs,
    required this.loopCount,
    required this.completed,
    required this.endReason,
  });

  final String playbackSessionId;
  final String contentId;
  final ProductAnalyticsV2Surface surface;
  final int durationMs;
  final int watchedMs;
  final int loopCount;
  final bool completed;
  final ProductAnalyticsV2PlaybackEndReason endReason;
}

late SharedPreferences _prefs;

void main() {
  group(DivineVideoMetricsTracker, () {
    late _MockAuthService authService;
    late _RecordingAnalyticsService analyticsService;
    late _RecordingSeenVideosService seenVideosService;
    late DateTime now;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      _prefs = await SharedPreferences.getInstance();
      authService = _MockAuthService();
      analyticsService = _RecordingAnalyticsService();
      seenVideosService = _RecordingSeenVideosService();
      now = DateTime.fromMillisecondsSinceEpoch(1700000000000);

      when(() => authService.currentPublicKeyHex).thenReturn('viewer_pubkey');
    });

    testWidgets('only real playback updates the avatar and card', (
      tester,
    ) async {
      final pending = _Pending();
      when(() => pending.recordPlayback(_video)).thenAnswer((_) async {});
      final controller = _stubController(isPlaying: false);
      addTearDown(controller.close);
      await tester.pumpWidget(
        RepositoryProvider<NewProfileVideosRepository>.value(
          value: pending,
          child: _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clock: () => now,
          ),
        ),
      );
      verifyNever(() => pending.recordPlayback(_video));
      controller.setState(
        const DivineVideoPlayerState(status: PlaybackStatus.playing),
      );
      await tester.pump();
      verify(() => pending.recordPlayback(_video)).called(1);
    });

    const subSecondClip = Duration(milliseconds: 67);

    /// Plays a 67 ms clip through [wraps] restarts, one every 70 ms of
    /// playback, advancing the test clock as it goes.
    Future<void> playSubSecondClip(
      WidgetTester tester,
      void Function(DivineVideoPlayerState state) setState, {
      required int wraps,
    }) async {
      for (var wrap = 0; wrap < wraps; wrap++) {
        for (final position in const [
          Duration(milliseconds: 60),
          Duration(milliseconds: 5),
        ]) {
          now = now.add(const Duration(milliseconds: 35));
          setState(
            DivineVideoPlayerState(
              status: PlaybackStatus.playing,
              duration: subSecondClip,
              position: position,
              isFirstFrameRendered: true,
            ),
          );
          await tester.pump();
        }
      }
    }

    testWidgets('records qualified watch progress for the playback viewer', (
      tester,
    ) async {
      final viewer = authService.currentPublicKeyHex!;
      await ClassicsWarmup.enroll(_prefs, viewer);
      final controller = _stubController(isPlaying: true);
      addTearDown(controller.close);

      await tester.pumpWidget(
        _buildTracker(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          isActive: true,
          clock: () => now,
        ),
      );
      final key = ClassicsWarmup.storageKey(viewer);
      expect(_prefs.getStringList(key), isEmpty);

      now = now.add(const Duration(seconds: 1));
      await tester.pumpWidget(const SizedBox.shrink());
      expect(_prefs.getStringList(key), [_video.id]);
    });

    testWidgets('completes Classics warmup when a qualifying clip pauses', (
      tester,
    ) async {
      final viewer = authService.currentPublicKeyHex!;
      await _prefs.setStringList(
        ClassicsWarmup.storageKey(viewer),
        List.generate(99, (index) => 'watched-$index'),
      );
      final controller = _stubController(isPlaying: true);
      addTearDown(controller.close);
      await tester.pumpWidget(
        _buildTracker(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          isActive: true,
          clock: () => now,
        ),
      );
      expect(ClassicsWarmup.startsInClassics(_prefs, viewer), isTrue);

      now = now.add(const Duration(seconds: 1));
      controller.setState(
        const DivineVideoPlayerState(status: PlaybackStatus.paused),
      );
      await tester.pump();

      expect(ClassicsWarmup.startsInClassics(_prefs, viewer), isFalse);
    });

    testWidgets('counts a republished video once toward Classics warmup', (
      tester,
    ) async {
      final viewer = authService.currentPublicKeyHex!;
      await ClassicsWarmup.enroll(_prefs, viewer);
      final first = _video.copyWith(addressableDTag: 'same-clip');
      final revised = first.copyWith(id: _secondVideo.id);
      expect(first.id, isNot(revised.id));
      expect(first.feedDedupKey, revised.feedDedupKey);

      final controller = _stubController(isPlaying: true);
      addTearDown(controller.close);
      for (final video in [first, revised]) {
        await tester.pumpWidget(
          _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clock: () => now,
            video: video,
          ),
        );
        now = now.add(const Duration(seconds: 1));
        await tester.pumpWidget(const SizedBox.shrink());
      }

      expect(
        _prefs.getStringList(ClassicsWarmup.storageKey(viewer)),
        hasLength(1),
      );
    });

    testWidgets('account cleanup drains warmup writes and stops the writer', (
      tester,
    ) async {
      final viewer = authService.currentPublicKeyHex!;
      final key = ClassicsWarmup.storageKey(viewer);
      final prefs = MockSharedPreferences();
      when(() => prefs.getStringList(key)).thenReturn(const []);
      final nativeWrite = Completer<bool>();
      when(() => prefs.setStringList(key, any())).thenAnswer(
        (_) => nativeWrite.future,
      );
      _prefs = prefs;
      final barrier = AccountStateWriteBarrier();
      final controller = _stubController(isPlaying: true);
      addTearDown(controller.close);
      addTearDown(() {
        if (!nativeWrite.isCompleted) nativeWrite.complete(true);
      });

      Future<void> watch(VideoEvent video) async {
        await tester.pumpWidget(
          _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clock: () => now,
            video: video,
            writeBarrier: barrier,
          ),
        );
        now = now.add(const Duration(seconds: 16));
        await tester.pump(const Duration(seconds: 16));
      }

      await watch(_video);
      verify(() => prefs.setStringList(key, [_video.id])).called(1);
      var drained = false;
      final stopping = barrier.stop(viewer).then((_) => drained = true);
      await tester.pump();
      expect(drained, isFalse);
      nativeWrite.complete(true);
      await stopping;
      expect(drained, isTrue);

      await watch(_secondVideo);
      verifyNever(() => prefs.setStringList(key, [_secondVideo.id]));
    });

    group('in a player of several clips', () {
      DivineVideoPlayerState clipState(int index) => DivineVideoPlayerState(
        status: PlaybackStatus.playing,
        duration: const Duration(seconds: 15),
        position: Duration(seconds: index * 5 + 1),
        currentClipIndex: index,
        clipCount: 3,
        clipPosition: const Duration(seconds: 1),
        clipDuration: const Duration(seconds: 5),
        isFirstFrameRendered: true,
      );

      testWidgets('starts the view only once its own clip plays', (
        tester,
      ) async {
        final controller = _stubController(isPlaying: true);
        addTearDown(controller.close);
        controller.setStateSilently(clipState(0));

        await tester.pumpWidget(
          _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clipIndex: 1,
            clock: () => now,
          ),
        );

        expect(
          analyticsService.events.map((event) => event.eventType),
          isNot(contains('view_start')),
        );

        controller.setState(clipState(1));
        await tester.pump();

        expect(
          analyticsService.events.map((event) => event.eventType),
          contains('view_start'),
        );
      });

      testWidgets('records the clip as seen as soon as playback moves to '
          'another clip, without duplicating on dispose', (tester) async {
        final controller = _stubController(isPlaying: true);
        addTearDown(controller.close);
        controller.setStateSilently(clipState(1));

        await tester.pumpWidget(
          _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clipIndex: 1,
            clock: () => now,
          ),
        );
        now = now.add(const Duration(seconds: 3));
        controller.setState(clipState(2));
        await tester.pump();

        expect(seenVideosService.records, hasLength(1));
        expect(seenVideosService.records.single.videoId, _video.id);
        expect(
          seenVideosService.records.single.watchDuration,
          const Duration(seconds: 3),
        );

        // Subsequent ticks while another clip plays and disposal must not
        // double-record the same watch time.
        now = now.add(const Duration(seconds: 4));
        controller.setState(clipState(2));
        await tester.pump();
        await tester.pumpWidget(const SizedBox.shrink());

        expect(seenVideosService.records, hasLength(1));
      });

      testWidgets('measures the view by its own clip, not the whole player', (
        tester,
      ) async {
        final controller = _stubController(isPlaying: true);
        addTearDown(controller.close);
        controller.setStateSilently(clipState(1));

        await tester.pumpWidget(
          _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clipIndex: 1,
            clock: () => now,
          ),
        );
        now = now.add(const Duration(seconds: 3));
        // The player moves on to the next clip: this one stops playing.
        controller.setState(clipState(2));
        await tester.pump();
        now = now.add(const Duration(seconds: 4));
        await tester.pumpWidget(const SizedBox.shrink());

        final end = _viewEndEvents(analyticsService).single;
        expect(end.totalDuration, const Duration(seconds: 5));
        expect(end.watchDuration, const Duration(seconds: 3));
      });

      group('coming back to its clip', () {
        late VideoLoopsCubit counts;

        setUp(() {
          final repository = _MockVideosRepository();
          when(
            () => repository.fetchLoopCount(_video),
          ).thenAnswer((_) async => 10);
          counts = VideoLoopsCubit(
            video: _video,
            videosRepository: repository,
            clock: () => now,
          );
        });

        tearDown(() => counts.close());

        DivineVideoPlayerState at(int index, int clipPositionMs) => clipState(
          index,
        ).copyWith(clipPosition: Duration(milliseconds: clipPositionMs));

        /// Plays clip 1 to [endMs] and then the others, until clip 1 starts
        /// again, as a series that starts over does.
        Future<void> playAround(
          WidgetTester tester,
          void Function(DivineVideoPlayerState state) setState, {
          int endMs = 4600,
        }) async {
          now = now.add(const Duration(seconds: 5));
          for (final state in [at(1, endMs), at(2, 0), at(0, 0), at(1, 0)]) {
            setState(state);
            await tester.pump();
          }
        }

        testWidgets(
          'after playing it to the end counts a loop, three at most',
          (
            tester,
          ) async {
            final controller = _stubController(isPlaying: true);
            addTearDown(controller.close);
            controller.setStateSilently(at(1, 0));
            await tester.pumpWidget(
              _buildTracker(
                authService: authService,
                analyticsService: analyticsService,
                seenVideosService: seenVideosService,
                controller: controller.controller,
                isActive: true,
                clipIndex: 1,
                loopCounts: counts,
                clock: () => now,
              ),
            );
            await tester.pump();
            expect(counts.state.count, 10);

            for (var pass = 0; pass < 5; pass++) {
              await playAround(tester, controller.setState);
            }

            expect(counts.state.count, 13);
            expect(
              analyticsService.events.where(
                (event) => event.eventType == 'view_start',
              ),
              hasLength(1),
            );
          },
        );

        testWidgets('after leaving it early counts no loop', (tester) async {
          final controller = _stubController(isPlaying: true);
          addTearDown(controller.close);
          controller.setStateSilently(at(1, 0));
          await tester.pumpWidget(
            _buildTracker(
              authService: authService,
              analyticsService: analyticsService,
              seenVideosService: seenVideosService,
              controller: controller.controller,
              isActive: true,
              clipIndex: 1,
              loopCounts: counts,
              clock: () => now,
            ),
          );
          await tester.pump();
          expect(counts.state.count, 10);

          await playAround(tester, controller.setState, endMs: 2000);

          expect(counts.state.count, 10);
        });
      });

      testWidgets('keeps its own length once a shorter clip plays', (
        tester,
      ) async {
        final controller = _stubController(isPlaying: true);
        addTearDown(controller.close);
        controller.setStateSilently(clipState(1));

        await tester.pumpWidget(
          _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clipIndex: 1,
            clock: () => now,
          ),
        );
        now = now.add(const Duration(seconds: 5));
        controller.setState(
          clipState(2).copyWith(clipDuration: const Duration(seconds: 2)),
        );
        await tester.pump();
        await tester.pumpWidget(const SizedBox.shrink());

        final end = _viewEndEvents(analyticsService).single;
        expect(end.totalDuration, const Duration(seconds: 5));
      });
    });

    testWidgets('active tracker sends view_start once playback starts', (
      tester,
    ) async {
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTracker(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          isActive: true,
          clock: () => now,
        ),
      );

      expect(
        analyticsService.events.map((event) => event.eventType),
        contains('view_start'),
      );

      await controller.close();
    });

    testWidgets(
      'counts completed loops and refreshes on stale reactivation without watch-tick polling',
      (tester) async {
        final controller = _stubController(
          isPlaying: true,
          duration: const Duration(seconds: 6),
        );
        final repository = _MockVideosRepository();
        when(() => repository.fetchLoopCount(_video))
            .thenAnswer((_) async => 10);
        final counts = VideoLoopsCubit(
          video: _video,
          videosRepository: repository,
          clock: () => now,
        );
        addTearDown(counts.close);
        final active = ValueNotifier(true);
        final visible = ValueNotifier(true);
        final video = ValueNotifier(_video);
        addTearDown(active.dispose);
        addTearDown(visible.dispose);
        addTearDown(video.dispose);
        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: active,
            isFeedVisible: visible,
            clock: () => now,
            loopCounts: counts,
          ),
        );
        await tester.pump();
        expect(counts.state.count, 10);
        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.playing,
            duration: Duration(seconds: 6),
            position: Duration(milliseconds: 5700),
          ),
        );
        await tester.pump();
        // Native seek-based looping can buffer at the wrap boundary.
        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.buffering,
            duration: Duration(seconds: 6),
          ),
        );
        await tester.pump();
        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.playing,
            duration: Duration(seconds: 6),
            position: Duration(milliseconds: 100),
          ),
        );
        await tester.pump();
        expect(counts.state.count, 11);
        now = now.add(const Duration(seconds: 15));
        await tester.pump(const Duration(seconds: 15));
        // Only the initial unseeded activation fetches; the 15s watch tick does not.
        verify(() => repository.fetchLoopCount(_video)).called(1);
        visible.value = false;
        await tester.pump();
        now = now.add(const Duration(seconds: 30));
        await tester.pump(const Duration(seconds: 30));
        verifyNever(() => repository.fetchLoopCount(_video));
        expect(counts.state.isActive, isFalse);
        visible.value = true;
        await tester.pump();
        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.playing,
            duration: Duration(seconds: 6),
            position: Duration(milliseconds: 5700),
          ),
        );
        await tester.pump();
        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.buffering,
            duration: Duration(seconds: 6),
          ),
        );
        await tester.pump();
        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.paused,
            duration: Duration(seconds: 6),
          ),
        );
        await tester.pump();
        verifyNever(() => repository.fetchLoopCount(_video));
        now = now.add(const Duration(minutes: 6));
        await tester.pump(const Duration(seconds: 30));
        verifyNever(() => repository.fetchLoopCount(_video));
        expect(counts.state.count, 11);
        expect(counts.state.isActive, isFalse);
        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.playing,
            duration: Duration(seconds: 6),
            position: Duration(milliseconds: 100),
          ),
        );
        await tester.pump();
        // Re-activating after the 5-minute staleness threshold refreshes once.
        verify(() => repository.fetchLoopCount(_video)).called(1);
        expect(counts.state.count, 11);
        await tester.pumpWidget(const SizedBox.shrink());
        await controller.close();
      },
    );

    testWidgets(
      'reports watch deltas while still playing, without another view start',
      (tester) async {
        final controller = _stubController(
          isPlaying: true,
          duration: const Duration(seconds: 6),
        );
        await tester.pumpWidget(
          _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clock: () => now,
          ),
        );
        now = now.add(const Duration(seconds: 15));
        await tester.pump(const Duration(seconds: 15));
        expect(_viewEndEvents(analyticsService), hasLength(1));
        expect(
          _viewEndEvents(analyticsService).single.watchDuration,
          const Duration(seconds: 15),
        );
        now = now.add(const Duration(seconds: 15));
        await tester.pump(const Duration(seconds: 15));
        expect(_viewEndEvents(analyticsService), hasLength(2));
        expect(
          _viewEndEvents(analyticsService).last.watchDuration,
          const Duration(seconds: 15),
        );
        expect(
          analyticsService.events.where((e) => e.eventType == 'view_start'),
          hasLength(1),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        expect(_viewEndEvents(analyticsService), hasLength(2));
        await controller.close();
      },
    );

    testWidgets(
      'restored message playback emits no clip, viewer or impression analytics',
      (tester) async {
        final viewer = authService.currentPublicKeyHex!;
        await ClassicsWarmup.enroll(_prefs, viewer);
        final controller = _stubController(isPlaying: true);
        await tester.pumpWidget(
          _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clock: () => now,
            trafficSource: ViewTrafficSource.share,
            fromMessage: _restoreVideoOrigin(fromMessage: true),
          ),
        );
        now = now.add(const Duration(seconds: 16));
        await tester.pump(const Duration(seconds: 16));
        await tester.pumpWidget(const SizedBox.shrink());
        expect(
          _prefs.getStringList(ClassicsWarmup.storageKey(viewer)),
          isEmpty,
        );
        expect(analyticsService.events, isEmpty);
        expect(analyticsService.impressions, isEmpty);
        expect(analyticsService.playbackSessions, isEmpty);
        expect(seenVideosService.records.single.videoId, _video.id);
        await controller.close();
      },
    );

    testWidgets(
      'public video detail retains playback telemetry under share attribution',
      (tester) async {
        final controller = _stubController(isPlaying: true);
        await tester.pumpWidget(
          _buildTracker(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            isActive: true,
            clock: () => now,
            trafficSource: ViewTrafficSource.share,
            fromMessage: _restoreVideoOrigin(fromMessage: false),
          ),
        );
        now = now.add(const Duration(seconds: 16));
        await tester.pump(const Duration(seconds: 16));
        await tester.pumpWidget(const SizedBox.shrink());
        expect(analyticsService.events, isNotEmpty);
        expect(analyticsService.impressions, isNotEmpty);
        expect(analyticsService.playbackSessions, isNotEmpty);
        expect(seenVideosService.records.single.videoId, _video.id);
        await controller.close();
      },
    );

    testWidgets('records one impression after one visible second', (
      tester,
    ) async {
      final controller = _stubController(isPlaying: false);

      await tester.pumpWidget(
        _buildTracker(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          isActive: true,
          clock: () => now,
        ),
      );
      await tester.pump(const Duration(milliseconds: 999));
      expect(analyticsService.impressions, isEmpty);

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(seconds: 2));

      expect(analyticsService.impressions, hasLength(1));
      expect(analyticsService.impressions.single.contentId, _video.id);
      expect(
        analyticsService.impressions.single.surface,
        ProductAnalyticsV2Surface.feed,
      );
      expect(analyticsService.impressions.single.position, 0);
      expect(analyticsService.impressions.single.visibleMs, 1000);
      expect(analyticsService.events, isEmpty);

      await controller.close();
    });

    testWidgets('records aggregate playback when navigation interrupts it', (
      tester,
    ) async {
      final isActive = ValueNotifier(true);
      final isFeedVisible = ValueNotifier(true);
      final video = ValueNotifier(_video);
      final controller = _stubController(
        isPlaying: true,
        duration: const Duration(seconds: 6),
      );

      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: isActive,
          isFeedVisible: isFeedVisible,
          clock: () => now,
        ),
      );
      now = now.add(const Duration(milliseconds: 2500));

      isFeedVisible.value = false;
      await tester.pump();

      expect(analyticsService.playbackSessions, hasLength(1));
      final playback = analyticsService.playbackSessions.single;
      expect(playback.contentId, _video.id);
      expect(playback.surface, ProductAnalyticsV2Surface.feed);
      expect(playback.durationMs, 6000);
      expect(playback.watchedMs, 2500);
      expect(playback.loopCount, 0);
      expect(playback.completed, isFalse);
      expect(
        playback.endReason,
        ProductAnalyticsV2PlaybackEndReason.navigation,
      );
      expect(playback.playbackSessionId, isNotEmpty);

      isActive.dispose();
      isFeedVisible.dispose();
      video.dispose();
      await controller.close();
    });

    testWidgets('a failing publish does not escape either phase', (
      tester,
    ) async {
      final failingAnalytics = _ThrowingAnalyticsService();
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTracker(
          authService: authService,
          analyticsService: failingAnalytics,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          isActive: true,
          clock: () => now,
        ),
      );

      // Dispose flushes an end segment, so both phases attempt a publish.
      now = now.add(const Duration(seconds: 2));
      await tester.pumpWidget(const SizedBox.shrink());

      expect(
        failingAnalytics.events.map((event) => event.eventType),
        containsAll(<String>['view_start', 'view_end']),
      );

      await controller.close();
    });

    testWidgets('active to inactive after one second sends one view_end', (
      tester,
    ) async {
      final consumptionSink = _RecordingEventSink();
      final isActive = ValueNotifier(true);
      final video = ValueNotifier(_video);
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: isActive,
          clock: () => now,
          legacyAnalytics: consumptionSink,
        ),
      );

      now = now.add(const Duration(milliseconds: 1100));
      isActive.value = false;
      await tester.pump();

      expect(consumptionSink.eventNames, isEmpty);
      expect(analyticsService.playbackSessions, hasLength(1));
      expect(analyticsService.playbackSessions.single.watchedMs, 1100);
      expect(analyticsService.playbackSessions.single.completed, isFalse);

      final viewEndEvents = _viewEndEvents(analyticsService);
      expect(viewEndEvents, hasLength(1));
      expect(viewEndEvents.single.video.id, equals('video_id'));
      expect(viewEndEvents.single.userId, equals('viewer_pubkey'));
      expect(
        viewEndEvents.single.watchDuration,
        const Duration(seconds: 1),
      );
      expect(viewEndEvents.single.totalDuration, const Duration(seconds: 5));
      expect(viewEndEvents.single.trafficSource, ViewTrafficSource.home);
      expect(seenVideosService.records.single.videoId, equals('video_id'));

      isActive.dispose();
      video.dispose();
      await controller.close();
    });

    testWidgets(
      'governed playback falls back to the current controller duration',
      (tester) async {
        final consumptionSink = _RecordingEventSink();
        final isActive = ValueNotifier(true);
        final video = ValueNotifier(_video);
        final controller = _stubController(
          isPlaying: true,
          duration: Duration.zero,
        );

        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: isActive,
            clock: () => now,
            legacyAnalytics: consumptionSink,
          ),
        );

        now = now.add(const Duration(seconds: 5));
        controller.setStateSilently(
          const DivineVideoPlayerState(
            status: PlaybackStatus.playing,
            duration: Duration(seconds: 5),
            isFirstFrameRendered: true,
          ),
        );
        isActive.value = false;
        await tester.pump();

        expect(consumptionSink.eventNames, isEmpty);
        expect(analyticsService.playbackSessions, hasLength(1));
        final playback = analyticsService.playbackSessions.single;
        expect(playback.durationMs, 5000);
        expect(playback.watchedMs, 5000);
        expect(playback.loopCount, 1);
        expect(playback.completed, isTrue);

        isActive.dispose();
        video.dispose();
        await controller.close();
      },
    );

    testWidgets(
      'active to inactive under one second records a partial-loop view',
      (tester) async {
        final isActive = ValueNotifier(true);
        final video = ValueNotifier(_video);
        final controller = _stubController(isPlaying: true);

        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: isActive,
            clock: () => now,
          ),
        );

        now = now.add(const Duration(milliseconds: 900));
        isActive.value = false;
        await tester.pump();

        expect(_viewEndEvents(analyticsService), hasLength(1));
        expect(seenVideosService.records, hasLength(1));
        expect(seenVideosService.records.single.videoId, equals('video_id'));
        expect(
          seenVideosService.records.single.watchDuration,
          const Duration(milliseconds: 900),
        );

        isActive.dispose();
        video.dispose();
        await controller.close();
      },
    );

    testWidgets(
      'fling-speed active session records a partial-loop view and seen state',
      (tester) async {
        final isActive = ValueNotifier(true);
        final video = ValueNotifier(_video);
        final controller = _stubController(isPlaying: true);

        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: isActive,
            clock: () => now,
          ),
        );

        now = now.add(const Duration(milliseconds: 400));
        isActive.value = false;
        await tester.pump();

        expect(_viewEndEvents(analyticsService), hasLength(1));
        expect(seenVideosService.records, hasLength(1));
        expect(seenVideosService.records.single.videoId, equals('video_id'));
        expect(seenVideosService.records.single.loopCount, equals(0));
        expect(
          seenVideosService.records.single.watchDuration,
          const Duration(milliseconds: 400),
        );

        isActive.dispose();
        video.dispose();
        await controller.close();
      },
    );

    testWidgets('zero-duration active session records nothing', (tester) async {
      final isActive = ValueNotifier(true);
      final video = ValueNotifier(_video);
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: isActive,
          clock: () => now,
        ),
      );

      isActive.value = false;
      await tester.pump();

      expect(_viewEndEvents(analyticsService), isEmpty);
      expect(seenVideosService.records, isEmpty);

      isActive.dispose();
      video.dispose();
      await controller.close();
    });

    testWidgets('dispose under one second records seen once', (tester) async {
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTracker(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          isActive: true,
          clock: () => now,
        ),
      );

      now = now.add(const Duration(milliseconds: 900));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const SizedBox.shrink());

      expect(_viewEndEvents(analyticsService), hasLength(1));
      expect(seenVideosService.records, hasLength(1));
      expect(
        seenVideosService.records.single.watchDuration,
        const Duration(milliseconds: 900),
      );

      await controller.close();
    });

    testWidgets('dispose after one second sends one view_end', (tester) async {
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTracker(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          isActive: true,
          clock: () => now,
        ),
      );

      now = now.add(const Duration(milliseconds: 1200));
      await tester.pumpWidget(const SizedBox.shrink());

      final viewEndEvents = _viewEndEvents(analyticsService);
      expect(viewEndEvents, hasLength(1));
      // Whole seconds: the wire format carries seconds, so the tracker
      // truncates once and keeps the 200ms remainder for the next segment
      // rather than letting every segment drop its own tail.
      expect(viewEndEvents.single.watchDuration, const Duration(seconds: 1));
      expect(seenVideosService.records, hasLength(1));

      await controller.close();
    });

    testWidgets('active video that never plays records seen only (no view)', (
      tester,
    ) async {
      final isActive = ValueNotifier(true);
      final video = ValueNotifier(_video);
      final controller = _stubController(isPlaying: false);

      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: isActive,
          clock: () => now,
        ),
      );

      now = now.add(const Duration(milliseconds: 900));
      isActive.value = false;
      await tester.pump();

      expect(_viewEndEvents(analyticsService), isEmpty);
      expect(seenVideosService.records, hasLength(1));
      expect(seenVideosService.records.single.videoId, equals('video_id'));
      expect(seenVideosService.records.single.watchDuration, Duration.zero);

      isActive.dispose();
      video.dispose();
      await controller.close();
    });

    testWidgets('inactive then dispose does not duplicate view_end', (
      tester,
    ) async {
      final isActive = ValueNotifier(true);
      final video = ValueNotifier(_video);
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: isActive,
          clock: () => now,
        ),
      );

      now = now.add(const Duration(milliseconds: 1100));
      isActive.value = false;
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());

      expect(_viewEndEvents(analyticsService), hasLength(1));
      expect(seenVideosService.records, hasLength(1));

      isActive.dispose();
      video.dispose();
      await controller.close();
    });

    testWidgets('sub-second session finalizes once', (tester) async {
      final isActive = ValueNotifier(true);
      final video = ValueNotifier(_video);
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: isActive,
          clock: () => now,
        ),
      );

      // A glance counts because playback started, even without a full loop.
      now = now.add(const Duration(milliseconds: 300));
      isActive.value = false;
      await tester.pump();

      expect(_viewEndEvents(analyticsService), hasLength(1));
      expect(seenVideosService.records, hasLength(1));
      expect(
        seenVideosService.records.single.watchDuration,
        const Duration(milliseconds: 300),
      );
      expect(seenVideosService.records.single.videoId, equals('video_id'));

      isActive.dispose();
      video.dispose();
      await controller.close();
    });

    testWidgets('reactivation starts a new view session', (tester) async {
      final isActive = ValueNotifier(true);
      final video = ValueNotifier(_video);
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: isActive,
          clock: () => now,
        ),
      );

      // A partial loop still counts because playback started.
      now = now.add(const Duration(milliseconds: 700));
      isActive.value = false;
      await tester.pump();

      expect(_viewEndEvents(analyticsService), hasLength(1));
      expect(seenVideosService.records, hasLength(1));

      // The inactive gap ends the first continuous viewing session. Returning
      // to the same video starts another session and must publish another view.
      analyticsService.events.clear();
      isActive.value = true;
      await tester.pump();
      now = now.add(const Duration(seconds: 5));
      isActive.value = false;
      await tester.pump();

      final viewEndEvents = _viewEndEvents(analyticsService);
      expect(viewEndEvents, hasLength(1));
      expect(viewEndEvents.single.watchDuration, const Duration(seconds: 5));
      expect(
        analyticsService.events.where(
          (event) => event.eventType == 'view_start',
        ),
        hasLength(1),
      );
      // Seen-video history remains deduplicated across playback sessions.
      expect(seenVideosService.records, hasLength(1));

      isActive.dispose();
      video.dispose();
      await controller.close();
    });

    testWidgets('reactivation without playback does not publish a view_end', (
      tester,
    ) async {
      final isActive = ValueNotifier(true);
      final video = ValueNotifier(_video);
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: isActive,
          clock: () => now,
        ),
      );

      now = now.add(const Duration(milliseconds: 700));
      isActive.value = false;
      await tester.pump();

      expect(_viewEndEvents(analyticsService), hasLength(1));
      expect(seenVideosService.records, hasLength(1));

      analyticsService.events.clear();
      controller.setState(
        const DivineVideoPlayerState(
          status: PlaybackStatus.ready,
          duration: Duration(seconds: 5),
          isFirstFrameRendered: true,
        ),
      );
      isActive.value = true;
      await tester.pump();
      now = now.add(const Duration(seconds: 5));
      isActive.value = false;
      await tester.pump();

      expect(_viewEndEvents(analyticsService), isEmpty);
      expect(seenVideosService.records, hasLength(1));

      isActive.dispose();
      video.dispose();
      await controller.close();
    });

    testWidgets(
      'covering the feed (comment sheet) flushes one segment and keeps the '
      'session — later loops still publish',
      (tester) async {
        final isActive = ValueNotifier(true);
        final isFeedVisible = ValueNotifier(true);
        final video = ValueNotifier(_video);
        final controller = _stubController(isPlaying: true);

        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: isActive,
            isFeedVisible: isFeedVisible,
            clock: () => now,
          ),
        );

        // 2s watched, then a sheet covers the feed. The item is still the
        // current one — only the feed stopped being visible.
        now = now.add(const Duration(seconds: 2));
        isFeedVisible.value = false;
        await tester.pump();

        // Back from the sheet, 2s more, then dispose.
        isFeedVisible.value = true;
        await tester.pump();
        now = now.add(const Duration(seconds: 2));
        await tester.pumpWidget(const SizedBox.shrink());

        final starts = analyticsService.events
            .where((event) => event.eventType == 'view_start')
            .toList();
        expect(starts, hasLength(1));
        expect(starts.single.sessionToken, isNotNull);

        final ends = _viewEndEvents(analyticsService);
        expect(ends, hasLength(2));
        expect(ends[0].watchDuration, const Duration(seconds: 2));
        expect(ends[1].watchDuration, const Duration(seconds: 2));
        // Fractional loops per segment: 2s of a 5s video = 0.4.
        expect(ends[0].loopCount, 0.4);
        expect(ends[1].loopCount, 0.4);
        expect(seenVideosService.records, hasLength(1));

        isActive.dispose();
        isFeedVisible.dispose();
        video.dispose();
        await controller.close();
      },
    );

    testWidgets(
      'scrolling away ends the session — returning counts a new view',
      (tester) async {
        final isActive = ValueNotifier(true);
        final isFeedVisible = ValueNotifier(true);
        final video = ValueNotifier(_video);
        final controller = _stubController(isPlaying: true);

        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: isActive,
            isFeedVisible: isFeedVisible,
            clock: () => now,
          ),
        );

        // 2s watched, then the viewer scrolls to another video. Unlike a
        // cover, this ends the session outright.
        now = now.add(const Duration(seconds: 2));
        isActive.value = false;
        await tester.pump();

        // Scrolling back is a fresh watch and must report its own start.
        isActive.value = true;
        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.playing,
            duration: Duration(seconds: 5),
            isFirstFrameRendered: true,
          ),
        );
        await tester.pump();
        now = now.add(const Duration(seconds: 2));
        await tester.pumpWidget(const SizedBox.shrink());

        final starts = analyticsService.events
            .where((event) => event.eventType == 'view_start')
            .toList();
        expect(starts, hasLength(2));
        // A new session means a new token, or the dedupe would swallow it.
        expect(starts[0].sessionToken, isNot(equals(starts[1].sessionToken)));

        isActive.dispose();
        isFeedVisible.dispose();
        video.dispose();
        await controller.close();
      },
    );

    testWidgets(
      'credits a sub-second clip at most once per second and three times per session',
      (tester) async {
        final controller = _stubController(
          isPlaying: true,
          duration: subSecondClip,
        );
        final repository = _MockVideosRepository();
        when(
          () => repository.fetchLoopCount(_video),
        ).thenAnswer((_) async => 488);
        final counts = VideoLoopsCubit(
          video: _video,
          videosRepository: repository,
          clock: () => now,
        );
        addTearDown(counts.close);
        final active = ValueNotifier(true);
        final video = ValueNotifier(_video);
        addTearDown(active.dispose);
        addTearDown(video.dispose);
        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: active,
            clock: () => now,
            loopCounts: counts,
          ),
        );
        await tester.pump();
        expect(counts.state.count, 488);

        // 42 wraps in 2.94 s of playback, which holds only two full seconds.
        await playSubSecondClip(tester, controller.setState, wraps: 42);

        expect(counts.state.count, 490);

        await playSubSecondClip(tester, controller.setState, wraps: 70);
        expect(counts.state.count, 491);

        await tester.pumpWidget(const SizedBox.shrink());
        await controller.close();
      },
    );

    testWidgets('caps all recorded loops for a sub-second clip at three', (
      tester,
    ) async {
      final controller = _stubController(
        isPlaying: true,
        duration: subSecondClip,
      );
      final active = ValueNotifier(true);
      final video = ValueNotifier(_video);
      addTearDown(active.dispose);
      addTearDown(video.dispose);
      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: active,
          clock: () => now,
        ),
      );
      await tester.pump();

      now = now.add(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox.shrink());

      final end = _viewEndEvents(analyticsService).single;
      expect(end.watchDuration, const Duration(seconds: 5));
      // 5 s / 67 ms would be 74.6 loops, and the one-second floor still
      // allows 5; the cap holds it at 3.
      expect(end.loopCount, 3.0);
      expect(seenVideosService.records.single.loopCount, 3);
      expect(analyticsService.playbackSessions.single.loopCount, 3);

      await controller.close();
    });

    testWidgets('seen history counts whole watched seconds for a short clip', (
      tester,
    ) async {
      final controller = _stubController(
        isPlaying: true,
        duration: subSecondClip,
      );
      final active = ValueNotifier(true);
      final video = ValueNotifier(_video);
      addTearDown(active.dispose);
      addTearDown(video.dispose);
      addTearDown(controller.close);
      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: active,
          clock: () => now,
        ),
      );

      now = now.add(const Duration(milliseconds: 600));
      active.value = false;
      await tester.pump();
      expect(seenVideosService.records.single.loopCount, 0);

      active.value = true;
      await tester.pump();
      now = now.add(const Duration(milliseconds: 1600));
      await tester.pumpWidget(const SizedBox.shrink());

      final seen = seenVideosService.records.single;
      expect(seen.loopCount, 1);
      expect(seen.watchDuration, const Duration(milliseconds: 2200));
    });

    testWidgets(
      'a pause does not count toward the second between sub-second loops',
      (tester) async {
        final controller = _stubController(
          isPlaying: true,
          duration: subSecondClip,
        );
        final repository = _MockVideosRepository();
        when(
          () => repository.fetchLoopCount(_video),
        ).thenAnswer((_) async => 488);
        final counts = VideoLoopsCubit(
          video: _video,
          videosRepository: repository,
          clock: () => now,
        );
        addTearDown(counts.close);
        final active = ValueNotifier(true);
        final video = ValueNotifier(_video);
        addTearDown(active.dispose);
        addTearDown(video.dispose);
        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: active,
            clock: () => now,
            loopCounts: counts,
          ),
        );
        await tester.pump();

        // 1.05 s of playback: the first loop counts.
        await playSubSecondClip(tester, controller.setState, wraps: 15);
        expect(counts.state.count, 489);

        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.paused,
            duration: subSecondClip,
            position: Duration(milliseconds: 30),
            isFirstFrameRendered: true,
          ),
        );
        await tester.pump();
        now = now.add(const Duration(seconds: 10));
        controller.setState(
          const DivineVideoPlayerState(
            status: PlaybackStatus.playing,
            duration: subSecondClip,
            isFirstFrameRendered: true,
          ),
        );
        await tester.pump();

        // 0.35 s of playback after a 10 s pause is still within the second.
        await playSubSecondClip(tester, controller.setState, wraps: 5);
        expect(counts.state.count, 489);

        // 1.05 s of playback since the counted loop: the next one counts.
        await playSubSecondClip(tester, controller.setState, wraps: 10);
        expect(counts.state.count, 490);

        await tester.pumpWidget(const SizedBox.shrink());
        await controller.close();
      },
    );

    testWidgets(
      'scrolling back to a sub-second clip starts a fresh second for its loops',
      (tester) async {
        final controller = _stubController(
          isPlaying: true,
          duration: subSecondClip,
        );
        final repository = _MockVideosRepository();
        when(
          () => repository.fetchLoopCount(_video),
        ).thenAnswer((_) async => 488);
        final counts = VideoLoopsCubit(
          video: _video,
          videosRepository: repository,
          clock: () => now,
        );
        addTearDown(counts.close);
        final active = ValueNotifier(true);
        final video = ValueNotifier(_video);
        addTearDown(active.dispose);
        addTearDown(video.dispose);
        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: active,
            clock: () => now,
            loopCounts: counts,
          ),
        );
        await tester.pump();

        await playSubSecondClip(tester, controller.setState, wraps: 15);
        expect(counts.state.count, 489);

        active.value = false;
        await tester.pump();
        active.value = true;
        await tester.pump();

        // The new session's first second of playback holds a loop of its own,
        // even though the previous session counted one at the same mark.
        await playSubSecondClip(tester, controller.setState, wraps: 15);
        expect(counts.state.count, 490);

        await tester.pumpWidget(const SizedBox.shrink());
        await controller.close();
      },
    );

    testWidgets('reconciled credit at the cap stops local loop increments', (
      tester,
    ) async {
      final controller = _stubController(
        isPlaying: true,
        duration: subSecondClip,
      );
      final repository = _MockVideosRepository();
      var serverCount = 488;
      when(
        () => repository.fetchLoopCount(_video),
      ).thenAnswer((_) async => serverCount);
      final counts = VideoLoopsCubit(
        video: _video,
        videosRepository: repository,
        clock: () => now,
      );
      addTearDown(counts.close);
      final active = ValueNotifier(true);
      final visible = ValueNotifier(true);
      final video = ValueNotifier(_video);
      addTearDown(active.dispose);
      addTearDown(visible.dispose);
      addTearDown(video.dispose);
      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: active,
          isFeedVisible: visible,
          clock: () => now,
          loopCounts: counts,
        ),
      );
      await tester.pump();
      expect(counts.state.count, 488);

      now = now.add(const Duration(seconds: 5));
      visible.value = false;
      await tester.pump();
      expect(_viewEndEvents(analyticsService).single.loopCount, 3.0);
      serverCount = 491;
      now = now.add(const Duration(minutes: 6));
      visible.value = true;
      await tester.pump();
      expect(counts.state.count, 491);

      await playSubSecondClip(tester, controller.setState, wraps: 60);
      expect(counts.state.count, 491);

      await tester.pumpWidget(const SizedBox.shrink());
      await controller.close();
    });

    testWidgets(
      'raises loop count on same-ID video metadata update while mounted',
      (tester) async {
        final now = DateTime.utc(2026, 6, 1, 12);
        final controller = _stubController(isPlaying: true);
        final initialVideo = _video.copyWith(rawTags: const {'views': '80'});
        final repository = _MockVideosRepository();
        when(
          () => repository.fetchLoopCount(initialVideo),
        ).thenAnswer((_) async => 80);
        final counts = VideoLoopsCubit(
          video: initialVideo,
          videosRepository: repository,
          clock: () => now,
        );
        addTearDown(counts.close);
        final active = ValueNotifier(true);
        final visible = ValueNotifier(true);
        final video = ValueNotifier(initialVideo);
        addTearDown(active.dispose);
        addTearDown(visible.dispose);
        addTearDown(video.dispose);

        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: active,
            isFeedVisible: visible,
            clock: () => now,
            loopCounts: counts,
          ),
        );
        await tester.pump();
        expect(counts.state.count, 80);

        counts.loopCompleted();
        expect(counts.state.count, 81);

        // Same-ID metadata update with higher liveLoops raises the count.
        final updatedVideo = ValueNotifier(
          initialVideo.copyWith(liveLoops: 119),
        );
        addTearDown(updatedVideo.dispose);
        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: updatedVideo,
            isActive: active,
            isFeedVisible: visible,
            clock: () => now,
            loopCounts: counts,
          ),
        );
        await tester.pump();
        expect(counts.state.count, 119);

        await tester.pumpWidget(const SizedBox.shrink());
        await controller.close();
      },
    );

    testWidgets('leaving the clip while covered resets its loop budget', (
      tester,
    ) async {
      final controller = _stubController(
        isPlaying: true,
        duration: subSecondClip,
      );
      final active = ValueNotifier(true);
      final visible = ValueNotifier(true);
      final video = ValueNotifier(_video);
      addTearDown(active.dispose);
      addTearDown(visible.dispose);
      addTearDown(video.dispose);
      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: active,
          isFeedVisible: visible,
          clock: () => now,
        ),
      );
      await tester.pump();

      now = now.add(const Duration(seconds: 5));
      visible.value = false;
      await tester.pump();
      expect(_viewEndEvents(analyticsService).single.loopCount, 3.0);

      active.value = false;
      await tester.pump();
      active.value = true;
      visible.value = true;
      await tester.pump();
      now = now.add(const Duration(seconds: 1));
      await tester.pumpWidget(const SizedBox.shrink());

      final starts = analyticsService.events.where(
        (event) => event.eventType == 'view_start',
      );
      expect(starts, hasLength(2));
      expect(_viewEndEvents(analyticsService).last.loopCount, 1.0);
      await controller.close();
    });

    testWidgets('a longer corrected duration keeps loop credit already sent', (
      tester,
    ) async {
      final controller = _stubController(
        isPlaying: true,
        duration: subSecondClip,
      );
      final active = ValueNotifier(true);
      final visible = ValueNotifier(true);
      final video = ValueNotifier(_video);
      addTearDown(active.dispose);
      addTearDown(visible.dispose);
      addTearDown(video.dispose);
      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: active,
          isFeedVisible: visible,
          clock: () => now,
        ),
      );
      await tester.pump();

      now = now.add(const Duration(seconds: 5));
      visible.value = false;
      await tester.pump();
      expect(_viewEndEvents(analyticsService).single.loopCount, 3.0);

      // 6 s of a 6 s clip is one loop, below the three already reported.
      controller.setStateSilently(
        const DivineVideoPlayerState(
          status: PlaybackStatus.playing,
          duration: Duration(seconds: 6),
          isFirstFrameRendered: true,
        ),
      );
      visible.value = true;
      await tester.pump();
      now = now.add(const Duration(seconds: 1));
      await tester.pumpWidget(const SizedBox.shrink());

      final last = _viewEndEvents(analyticsService).last;
      expect(last.watchDuration, const Duration(seconds: 1));
      expect(last.loopCount, 0.0);
      expect(seenVideosService.records.single.loopCount, 3);
      await controller.close();
    });

    testWidgets(
      'periodic reports share the three-loop budget and still report watch time',
      (tester) async {
        final controller = _stubController(
          isPlaying: true,
          duration: subSecondClip,
        );
        final active = ValueNotifier(true);
        final video = ValueNotifier(_video);
        addTearDown(active.dispose);
        addTearDown(video.dispose);
        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: active,
            clock: () => now,
          ),
        );
        await tester.pump();

        now = now.add(const Duration(seconds: 15));
        await tester.pump(const Duration(seconds: 15));
        now = now.add(const Duration(milliseconds: 5500));
        await tester.pumpWidget(const SizedBox.shrink());

        final ends = _viewEndEvents(analyticsService);
        expect(ends, hasLength(2));
        expect(ends.first.loopCount, 3.0);
        expect(ends.last.loopCount, 0.0);
        expect(ends.last.watchDuration, const Duration(seconds: 5));

        await controller.close();
      },
    );

    testWidgets(
      'credits zero loops when the player never reports a clip length',
      (tester) async {
        final controller = _stubController(
          isPlaying: true,
          duration: Duration.zero,
        );
        final active = ValueNotifier(true);
        final video = ValueNotifier(_video);
        addTearDown(active.dispose);
        addTearDown(video.dispose);
        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: active,
            clock: () => now,
          ),
        );
        await tester.pump();

        now = now.add(const Duration(seconds: 5));
        await tester.pumpWidget(const SizedBox.shrink());

        // Without a clip length the session credits nothing, which keeps the
        // relay from estimating loops for time a later segment may credit.
        final end = _viewEndEvents(analyticsService).single;
        expect(end.watchDuration, const Duration(seconds: 5));
        expect(end.loopCount, 0.0);

        await controller.close();
      },
    );

    testWidgets(
      'an interrupted session reports the same loops as an uninterrupted one',
      (tester) async {
        final isActive = ValueNotifier(true);
        final isFeedVisible = ValueNotifier(true);
        final video = ValueNotifier(_video);
        final controller = _stubController(
          isPlaying: true,
          duration: const Duration(seconds: 6),
        );

        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: isActive,
            isFeedVisible: isFeedVisible,
            clock: () => now,
          ),
        );

        Future<void> wrapOnce() async {
          for (final position in const [
            Duration(milliseconds: 5900),
            Duration(milliseconds: 50),
          ]) {
            controller.setState(
              DivineVideoPlayerState(
                status: PlaybackStatus.playing,
                duration: const Duration(seconds: 6),
                position: position,
                isFirstFrameRendered: true,
              ),
            );
            await tester.pump();
          }
        }

        // 7s watched, one wrap-around seen.
        now = now.add(const Duration(seconds: 7));
        await wrapOnce();

        isFeedVisible.value = false;
        await tester.pump();
        isFeedVisible.value = true;
        await tester.pump();

        // 5s more, one further wrap-around.
        now = now.add(const Duration(seconds: 5));
        await wrapOnce();

        await tester.pumpWidget(const SizedBox.shrink());

        // 12s of a 6s clip is 2 loops however the session is split, and stays
        // under the cap. Taking the larger of wraps and watch ratio per
        // segment instead reports 7/6 + 1 = 2.17.
        final total = _viewEndEvents(
          analyticsService,
        ).fold<double>(0, (sum, event) => sum + (event.loopCount ?? 0));
        expect(total, closeTo(2, 0.001));

        isActive.dispose();
        isFeedVisible.dispose();
        video.dispose();
        await controller.close();
      },
    );

    testWidgets(
      'sub-second remainders carry across flushes instead of being dropped',
      (tester) async {
        final isActive = ValueNotifier(true);
        final isFeedVisible = ValueNotifier(true);
        final video = ValueNotifier(_video);
        final controller = _stubController(isPlaying: true);

        await tester.pumpWidget(
          _buildTrackerHarness(
            authService: authService,
            analyticsService: analyticsService,
            seenVideosService: seenVideosService,
            controller: controller.controller,
            video: video,
            isActive: isActive,
            isFeedVisible: isFeedVisible,
            clock: () => now,
          ),
        );

        // Four 1.5s stretches, each interrupted by a cover: 6s watched.
        for (var i = 0; i < 4; i++) {
          now = now.add(const Duration(milliseconds: 1500));
          isFeedVisible.value = false;
          await tester.pump();
          isFeedVisible.value = true;
          await tester.pump();
        }

        final reported = _viewEndEvents(analyticsService).fold<int>(
          0,
          (sum, event) => sum + (event.watchDuration?.inSeconds ?? 0),
        );

        // The wire carries whole seconds. Truncating each 1.5s segment on its
        // own reports 1+1+1+1 = 4s of the 6s actually watched; carrying the
        // remainder reports the full 6.
        expect(reported, equals(6));

        isActive.dispose();
        isFeedVisible.dispose();
        video.dispose();
        await controller.close();
      },
    );

    testWidgets('video id change finalizes old video and starts new one', (
      tester,
    ) async {
      final isActive = ValueNotifier(true);
      final video = ValueNotifier(_video);
      final controller = _stubController(isPlaying: true);

      await tester.pumpWidget(
        _buildTrackerHarness(
          authService: authService,
          analyticsService: analyticsService,
          seenVideosService: seenVideosService,
          controller: controller.controller,
          video: video,
          isActive: isActive,
          clock: () => now,
        ),
      );

      now = now.add(const Duration(milliseconds: 1300));
      video.value = _secondVideo;
      await tester.pump();

      final viewEndEvents = _viewEndEvents(analyticsService);
      expect(viewEndEvents, hasLength(1));
      expect(viewEndEvents.single.video.id, equals('video_id'));
      expect(
        analyticsService.events.where(
          (event) => event.eventType == 'view_start',
        ),
        hasLength(2),
      );
      expect(seenVideosService.records.single.videoId, equals('video_id'));

      isActive.dispose();
      video.dispose();
      await controller.close();
    });
  });
}

bool _restoreVideoOrigin({required bool fromMessage}) {
  final before = RouteExtraCodec().encode(
    VideoDetailRouteExtra(fromMessage: fromMessage),
  );
  final after = RouteExtraCodec().decode(before) as VideoDetailRouteExtra?;
  return after?.fromMessage ?? false;
}

Widget _buildTracker({
  required AuthService authService,
  required AnalyticsService analyticsService,
  required SeenVideosService seenVideosService,
  required DivineVideoPlayerController controller,
  required bool isActive,
  required DateTime Function() clock,
  ViewTrafficSource trafficSource = ViewTrafficSource.home,
  bool fromMessage = false,
  AnalyticsEventSink? legacyAnalytics,
  VideoLoopsCubit? loopCounts,
  VideoEvent? video,
  AccountStateWriteBarrier? writeBarrier,
  int? clipIndex,
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(_prefs),
      if (writeBarrier != null)
        accountStateWriteBarrierProvider.overrideWithValue(writeBarrier),
      authServiceProvider.overrideWithValue(authService),
      analyticsServiceProvider.overrideWithValue(analyticsService),
      seenVideosServiceProvider.overrideWithValue(seenVideosService),
      analyticsEventSinkProvider.overrideWithValue(
        legacyAnalytics ?? const NoOpAnalyticsEventSink(),
      ),
    ],
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: DivineVideoMetricsTracker(
        video: video ?? _video,
        loopCounts: loopCounts,
        controller: controller,
        isActive: isActive,
        trafficSource: trafficSource,
        fromMessage: fromMessage,
        clipIndex: clipIndex,
        clock: clock,
        child: const SizedBox.shrink(),
      ),
    ),
  );
}

/// Shared always-visible feed signal for tests that only vary scroll position.
final _alwaysFeedVisible = ValueNotifier<bool>(true);

Widget _buildTrackerHarness({
  required AuthService authService,
  required AnalyticsService analyticsService,
  required SeenVideosService seenVideosService,
  required DivineVideoPlayerController controller,
  required ValueListenable<VideoEvent> video,
  required ValueListenable<bool> isActive,
  required DateTime Function() clock,
  ValueListenable<bool>? isFeedVisible,
  AnalyticsEventSink? legacyAnalytics,
  VideoLoopsCubit? loopCounts,
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(_prefs),
      authServiceProvider.overrideWithValue(authService),
      analyticsServiceProvider.overrideWithValue(analyticsService),
      seenVideosServiceProvider.overrideWithValue(seenVideosService),
      analyticsEventSinkProvider.overrideWithValue(
        legacyAnalytics ?? const NoOpAnalyticsEventSink(),
      ),
    ],
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: ValueListenableBuilder<VideoEvent>(
        valueListenable: video,
        builder: (context, currentVideo, _) => ValueListenableBuilder<bool>(
          valueListenable: isActive,
          builder: (context, active, _) => ValueListenableBuilder<bool>(
            valueListenable: isFeedVisible ?? _alwaysFeedVisible,
            builder: (context, feedVisible, _) => DivineVideoMetricsTracker(
              video: currentVideo,
              loopCounts: loopCounts,
              controller: controller,
              isActive: active,
              isFeedVisible: feedVisible,
              trafficSource: ViewTrafficSource.home,
              clock: clock,
              child: const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ),
  );
}

class _RecordingEventSink extends NoOpAnalyticsEventSink {
  final eventNames = <String>[];

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    eventNames.add(name);
  }
}

List<_TrackedAnalyticsEvent> _viewEndEvents(
  _RecordingAnalyticsService analyticsService,
) => analyticsService.events
    .where((event) => event.eventType == 'view_end')
    .toList();

({
  DivineVideoPlayerController controller,
  void Function(DivineVideoPlayerState state) setState,
  void Function(DivineVideoPlayerState state) setStateSilently,
  Future<void> Function() close,
})
_stubController({
  required bool isPlaying,
  Duration duration = const Duration(seconds: 5),
}) {
  final controller = _MockDivineVideoPlayerController();
  final stateController = StreamController<DivineVideoPlayerState>.broadcast();
  var state = DivineVideoPlayerState(
    status: isPlaying ? PlaybackStatus.playing : PlaybackStatus.ready,
    duration: duration,
    isFirstFrameRendered: true,
  );

  when(() => controller.isInitialized).thenReturn(true);
  when(() => controller.state).thenAnswer((_) => state);
  when(() => controller.stateStream).thenAnswer((_) => stateController.stream);

  return (
    controller: controller,
    setState: (DivineVideoPlayerState next) {
      state = next;
      stateController.add(next);
    },
    setStateSilently: (DivineVideoPlayerState next) => state = next,
    close: () async {
      await stateController.close();
      state = const DivineVideoPlayerState();
    },
  );
}

final _video = VideoEvent(
  id: 'video_id',
  pubkey: 'creator_pubkey',
  createdAt: 1700000000,
  content: 'test video',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000000),
);

final _secondVideo = VideoEvent(
  id: 'second_video_id',
  pubkey: 'creator_pubkey',
  createdAt: 1700000001,
  content: 'second test video',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000001000),
);
