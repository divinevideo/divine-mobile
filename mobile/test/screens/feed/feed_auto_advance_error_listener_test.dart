// ABOUTME: Tests FeedAutoAdvancePastErrorListener firing rules: it should fire
// ABOUTME: onSkipBrokenVideo exactly once when the active item's playback
// ABOUTME: status goes non-ready, and only while Auto is effectively active.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/screens/feed/feed_auto_advance_error_listener.dart';

class _MockPlaybackStatusCubit extends MockCubit<VideoPlaybackStatusState>
    implements VideoPlaybackStatusCubit {}

Widget _host({
  required VideoPlaybackStatusCubit cubit,
  required String videoId,
  required bool isActive,
  required bool isAutoAdvanceActive,
  required VoidCallback onSkip,
  Future<bool> Function()? confirmAndMarkMissing,
  bool holdsViewer = false,
}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: BlocProvider<VideoPlaybackStatusCubit>.value(
      value: cubit,
      child: FeedAutoAdvancePastErrorListener(
        videoId: videoId,
        isActive: isActive,
        isAutoAdvanceActive: isAutoAdvanceActive,
        onSkipBrokenVideo: onSkip,
        confirmAndMarkMissing: confirmAndMarkMissing,
        holdsViewer: holdsViewer,
        child: const SizedBox.shrink(),
      ),
    ),
  );
}

void main() {
  group(FeedAutoAdvancePastErrorListener, () {
    late _MockPlaybackStatusCubit cubit;
    late int skipCount;

    setUp(() {
      cubit = _MockPlaybackStatusCubit();
      when(() => cubit.state).thenReturn(VideoPlaybackStatusState());
      whenListen(
        cubit,
        const Stream<VideoPlaybackStatusState>.empty(),
        initialState: VideoPlaybackStatusState(),
      );
      skipCount = 0;
    });

    testWidgets(
      'fires onSkipBrokenVideo when status becomes non-ready for the active item',
      (tester) async {
        final states = <VideoPlaybackStatusState>[VideoPlaybackStatusState()];
        final updated = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.generic,
        );
        when(() => cubit.state).thenReturn(states.last);
        whenListen(
          cubit,
          Stream<VideoPlaybackStatusState>.fromIterable([updated]),
          initialState: states.last,
        );

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: true,
            onSkip: () => skipCount++,
          ),
        );

        await tester.pump(); // deliver stream event
        await tester.pump(); // run post-frame callback

        expect(skipCount, equals(1));
      },
    );

    testWidgets('does not fire when Auto is inactive', (tester) async {
      final updated = VideoPlaybackStatusState().withStatus(
        'video-1',
        PlaybackStatus.generic,
      );
      whenListen(
        cubit,
        Stream<VideoPlaybackStatusState>.fromIterable([updated]),
        initialState: VideoPlaybackStatusState(),
      );

      await tester.pumpWidget(
        _host(
          cubit: cubit,
          videoId: 'video-1',
          isActive: true,
          isAutoAdvanceActive: false,
          onSkip: () => skipCount++,
        ),
      );

      await tester.pump();
      await tester.pump();
      expect(skipCount, equals(0));
    });

    testWidgets('does not fire when the item is not active', (tester) async {
      final updated = VideoPlaybackStatusState().withStatus(
        'video-1',
        PlaybackStatus.generic,
      );
      whenListen(
        cubit,
        Stream<VideoPlaybackStatusState>.fromIterable([updated]),
        initialState: VideoPlaybackStatusState(),
      );

      await tester.pumpWidget(
        _host(
          cubit: cubit,
          videoId: 'video-1',
          isActive: false,
          isAutoAdvanceActive: true,
          onSkip: () => skipCount++,
        ),
      );

      await tester.pump();
      await tester.pump();
      expect(skipCount, equals(0));
    });

    testWidgets('only fires once per broken streak', (tester) async {
      final generic = VideoPlaybackStatusState().withStatus(
        'video-1',
        PlaybackStatus.generic,
      );
      final notFound = VideoPlaybackStatusState().withStatus(
        'video-1',
        PlaybackStatus.notFound,
      );
      whenListen(
        cubit,
        Stream<VideoPlaybackStatusState>.fromIterable([generic, notFound]),
        initialState: VideoPlaybackStatusState(),
      );

      await tester.pumpWidget(
        _host(
          cubit: cubit,
          videoId: 'video-1',
          isActive: true,
          isAutoAdvanceActive: true,
          onSkip: () => skipCount++,
        ),
      );

      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(skipCount, equals(1));
    });

    testWidgets('fires when the user swipes onto an already-errored video', (
      tester,
    ) async {
      final errored = VideoPlaybackStatusState().withStatus(
        'video-1',
        PlaybackStatus.generic,
      );
      when(() => cubit.state).thenReturn(errored);
      whenListen(
        cubit,
        const Stream<VideoPlaybackStatusState>.empty(),
        initialState: errored,
      );

      await tester.pumpWidget(
        _host(
          cubit: cubit,
          videoId: 'video-1',
          isActive: false,
          isAutoAdvanceActive: true,
          onSkip: () => skipCount++,
        ),
      );
      await tester.pump();
      expect(skipCount, equals(0));

      // User swipes onto the broken item → isActive flips true.
      await tester.pumpWidget(
        _host(
          cubit: cubit,
          videoId: 'video-1',
          isActive: true,
          isAutoAdvanceActive: true,
          onSkip: () => skipCount++,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(skipCount, equals(1));
    });

    testWidgets(
      'resets guard when the video id changes and fires again for a new error',
      (tester) async {
        final firstError = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.generic,
        );
        final secondError = firstError.withStatus(
          'video-2',
          PlaybackStatus.generic,
        );
        when(() => cubit.state).thenReturn(firstError);
        whenListen(
          cubit,
          Stream<VideoPlaybackStatusState>.fromIterable([secondError]),
          initialState: firstError,
        );

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: true,
            onSkip: () => skipCount++,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(skipCount, equals(1));

        // The item recycles to a new video, and that one fails too.
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-2',
            isActive: true,
            isAutoAdvanceActive: true,
            onSkip: () => skipCount++,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(skipCount, equals(2));
      },
    );

    testWidgets(
      'manual scroll: skips when confirmAndMarkMissing confirms unavailable media',
      (tester) async {
        var confirmCalls = 0;
        final updated = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.notFound,
        );
        whenListen(
          cubit,
          Stream<VideoPlaybackStatusState>.fromIterable([updated]),
          initialState: VideoPlaybackStatusState(),
        );

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false, // manual scroll
            onSkip: () => skipCount++,
            confirmAndMarkMissing: () async {
              confirmCalls++;
              return true; // confirmed unavailable
            },
          ),
        );

        await tester.pump(); // deliver stream event
        await tester.pump(); // resolve confirm future
        await tester.pump(); // run post-frame skip

        expect(confirmCalls, equals(1));
        expect(skipCount, equals(1));
      },
    );

    testWidgets(
      'manual scroll: does NOT skip when the guard rejects the prune',
      (tester) async {
        var confirmCalls = 0;
        final updated = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.generic,
        );
        whenListen(
          cubit,
          Stream<VideoPlaybackStatusState>.fromIterable([updated]),
          initialState: VideoPlaybackStatusState(),
        );

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false, // manual scroll
            onSkip: () => skipCount++,
            confirmAndMarkMissing: () async {
              confirmCalls++;
              return false; // transient / non-404 — keep the item
            },
          ),
        );

        await tester.pump();
        await tester.pump();
        await tester.pump();

        expect(confirmCalls, equals(1));
        expect(skipCount, equals(0));
      },
    );

    testWidgets(
      'auto mode: skips immediately and still runs confirmAndMarkMissing',
      (tester) async {
        var confirmCalls = 0;
        final updated = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.notFound,
        );
        whenListen(
          cubit,
          Stream<VideoPlaybackStatusState>.fromIterable([updated]),
          initialState: VideoPlaybackStatusState(),
        );

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: true, // auto
            onSkip: () => skipCount++,
            confirmAndMarkMissing: () async {
              confirmCalls++;
              return true;
            },
          ),
        );

        await tester.pump();
        await tester.pump();

        expect(skipCount, equals(1));
        expect(confirmCalls, equals(1));
      },
    );

    testWidgets(
      'manual scroll: retries confirmation once the guard becomes available '
      'for an item that already failed while it was still null',
      (tester) async {
        var confirmCalls = 0;
        final confirmCompleter = Completer<bool>();
        final notFound = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.notFound,
        );
        when(() => cubit.state).thenReturn(notFound);
        whenListen(
          cubit,
          const Stream<VideoPlaybackStatusState>.empty(),
          initialState: notFound,
        );

        // Mounts already-failed with no guard loaded yet (deadMediaFeedGuard
        // is still resolving its async provider).
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false, // manual scroll
            onSkip: () => skipCount++,
          ),
        );
        await tester.pump();

        expect(
          confirmCalls,
          equals(0),
          reason: 'no confirm attempt is possible without the guard',
        );
        expect(skipCount, equals(0));

        // The guard finishes loading — confirmAndMarkMissing flips null →
        // non-null for the same still-failed item.
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false,
            onSkip: () => skipCount++,
            confirmAndMarkMissing: () {
              confirmCalls++;
              return confirmCompleter.future;
            },
          ),
        );

        expect(
          confirmCalls,
          equals(1),
          reason:
              'didUpdateWidget must retry the confirm attempt as soon as '
              'confirmAndMarkMissing becomes available for this same item',
        );

        confirmCompleter.complete(true); // confirmed unavailable
        // A bare completer resolving outside any widget rebuild doesn't
        // schedule a frame on its own, so nudge the test binding to draw one
        // — otherwise pump() only flushes microtasks and the post-frame
        // callback that fires the skip never runs.
        tester.binding.scheduleFrame();
        await tester.pump();

        expect(skipCount, equals(1));
      },
    );

    testWidgets(
      'manual scroll: ignores a stale confirm result once the item is no '
      'longer active',
      (tester) async {
        var confirmCalls = 0;
        final confirmCompleter = Completer<bool>();
        final updated = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.notFound,
        );
        whenListen(
          cubit,
          Stream<VideoPlaybackStatusState>.fromIterable([updated]),
          initialState: VideoPlaybackStatusState(),
        );
        Future<bool> confirm() {
          confirmCalls++;
          return confirmCompleter.future;
        }

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false, // manual scroll
            onSkip: () => skipCount++,
            confirmAndMarkMissing: confirm,
          ),
        );
        await tester.pump(); // deliver stream event -> starts confirm()

        // The user scrolls away before the HEAD confirmation resolves.
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: false,
            isAutoAdvanceActive: false,
            onSkip: () => skipCount++,
            confirmAndMarkMissing: confirm,
          ),
        );

        confirmCompleter.complete(true); // confirms unavailable media, too late
        await tester.pump();
        await tester.pump();

        expect(confirmCalls, equals(1));
        expect(
          skipCount,
          equals(0),
          reason:
              'a confirmation racing a deactivation must not move a '
              'page the user is no longer on',
        );
      },
    );

    testWidgets(
      'manual scroll: ignores a stale confirm result once the item recycled '
      'to a different video',
      (tester) async {
        var confirmCalls = 0;
        final confirmCompleter = Completer<bool>();
        final updated = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.notFound,
        );
        whenListen(
          cubit,
          Stream<VideoPlaybackStatusState>.fromIterable([updated]),
          initialState: VideoPlaybackStatusState(),
        );
        Future<bool> confirm() {
          confirmCalls++;
          return confirmCompleter.future;
        }

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false, // manual scroll
            onSkip: () => skipCount++,
            confirmAndMarkMissing: confirm,
          ),
        );
        await tester.pump(); // deliver stream event -> starts confirm()

        // The pooled feed item recycles to a different video before the HEAD
        // confirmation for the old one resolves.
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-2',
            isActive: true,
            isAutoAdvanceActive: false,
            onSkip: () => skipCount++,
            confirmAndMarkMissing: confirm,
          ),
        );

        confirmCompleter.complete(true); // confirms video-1, now stale
        await tester.pump();
        await tester.pump();

        expect(confirmCalls, equals(1));
        expect(
          skipCount,
          equals(0),
          reason:
              'a stale confirmation for the previous video must not '
              'skip the newly recycled one',
        );
      },
    );

    testWidgets(
      'preloaded inactive item confirms unavailability in the background '
      'without skipping and reuses that check if swiped onto',
      (tester) async {
        var confirmCalls = 0;
        final confirmCompleter = Completer<bool>();
        final failed = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.notFound,
        );
        when(() => cubit.state).thenReturn(failed);
        whenListen(
          cubit,
          const Stream<VideoPlaybackStatusState>.empty(),
          initialState: failed,
        );
        Future<bool> confirm() {
          confirmCalls++;
          return confirmCompleter.future;
        }

        // Preloaded off-screen item fails: confirms in background, never skips.
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: false,
            isAutoAdvanceActive: false,
            onSkip: () => skipCount++,
            confirmAndMarkMissing: confirm,
          ),
        );
        await tester.pump();
        expect(confirmCalls, equals(1));
        expect(skipCount, equals(0));

        // User swipes onto the item before confirmation resolves: reuses the
        // in-flight confirmation instead of issuing a second HEAD probe.
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false,
            onSkip: () => skipCount++,
            confirmAndMarkMissing: confirm,
          ),
        );
        expect(confirmCalls, equals(1));

        confirmCompleter.complete(true);
        tester.binding.scheduleFrame();
        await tester.pump();

        expect(confirmCalls, equals(1));
        expect(skipCount, equals(1));
      },
    );

    group('while something holds the viewer on the video', () {
      late VideoPlaybackStatusState errored;

      setUp(() {
        errored = VideoPlaybackStatusState().withStatus(
          'video-1',
          PlaybackStatus.generic,
        );
      });

      void stubErrored() {
        when(() => cubit.state).thenReturn(errored);
        whenListen(
          cubit,
          const Stream<VideoPlaybackStatusState>.empty(),
          initialState: errored,
        );
      }

      testWidgets('Auto does not skip a video that fails to play', (
        tester,
      ) async {
        stubErrored();

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: true,
            holdsViewer: true,
            onSkip: () => skipCount++,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(skipCount, equals(0));
      });

      testWidgets('Auto skips the failed video once the hold lifts', (
        tester,
      ) async {
        stubErrored();
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: true,
            holdsViewer: true,
            onSkip: () => skipCount++,
          ),
        );
        await tester.pump();
        expect(skipCount, equals(0));

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: true,
            onSkip: () => skipCount++,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(skipCount, equals(1));
      });

      testWidgets('a skip decided just before the hold began waits for the '
          'hold to lift', (tester) async {
        final statuses = StreamController<VideoPlaybackStatusState>();
        addTearDown(statuses.close);
        whenListen(
          cubit,
          statuses.stream,
          initialState: VideoPlaybackStatusState(),
        );
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: true,
            onSkip: () => skipCount++,
          ),
        );

        // The failure is delivered, and the skip decided, before the frame
        // in which the hold begins; the skip itself would run after it.
        statuses.add(errored);
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: true,
            holdsViewer: true,
            onSkip: () => skipCount++,
          ),
        );
        await tester.pump();
        expect(skipCount, equals(0));

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: true,
            onSkip: () => skipCount++,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(skipCount, equals(1));
      });

      testWidgets('a video confirmed missing stays until the hold lifts, and '
          'is not probed again', (tester) async {
        stubErrored();
        final confirmCompleter = Completer<bool>();
        var confirmCalls = 0;
        Future<bool> confirm() {
          confirmCalls++;
          return confirmCompleter.future;
        }

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false,
            onSkip: () => skipCount++,
            confirmAndMarkMissing: confirm,
          ),
        );
        expect(confirmCalls, equals(1));

        // The hold begins while the confirmation is still in flight.
        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false,
            holdsViewer: true,
            onSkip: () => skipCount++,
            confirmAndMarkMissing: confirm,
          ),
        );
        confirmCompleter.complete(true);
        tester.binding.scheduleFrame();
        await tester.pump();
        expect(skipCount, equals(0));

        await tester.pumpWidget(
          _host(
            cubit: cubit,
            videoId: 'video-1',
            isActive: true,
            isAutoAdvanceActive: false,
            onSkip: () => skipCount++,
            confirmAndMarkMissing: confirm,
          ),
        );
        tester.binding.scheduleFrame();
        await tester.pump();

        expect(confirmCalls, equals(1));
        expect(skipCount, equals(1));
      });
    });
  });
}
