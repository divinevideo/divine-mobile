import 'dart:async';
import 'dart:io';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/text_wrap_hint/text_wrap_hint_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_history_direction.dart';
import 'package:openvine/models/video_editor/clip_snapshot_sync_op.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        ImportStateHistory,
        LayerMask,
        LayerMaskShape,
        ProImageEditorState,
        ProVideoController,
        SubEditor;
import 'package:pro_video_editor/pro_video_editor.dart'
    show ClipTransition, ClipTransitionType, EditorVideo, SegmentKeyframe;

void main() {
  group('VideoEditorCanvas.seriesCutsAfterHistoryChange', () {
    const cuts = [Duration(seconds: 4)];

    test("puts back the entry's own cuts on any change", () {
      for (final direction in ClipHistoryDirection.values) {
        expect(
          VideoEditorCanvas.seriesCutsAfterHistoryChange(
            cuts,
            direction: direction,
          ),
          cuts,
          reason: direction.name,
        );
      }
    });

    test('goes back to the default cuts when undo or redo reaches an entry '
        'from before the first cut edit', () {
      for (final direction in [
        ClipHistoryDirection.undo,
        ClipHistoryDirection.redo,
      ]) {
        expect(
          VideoEditorCanvas.seriesCutsAfterHistoryChange(
            null,
            direction: direction,
          ),
          isEmpty,
          reason: direction.name,
        );
      }
    });

    test('leaves the cuts alone on another change of such an entry', () {
      expect(
        VideoEditorCanvas.seriesCutsAfterHistoryChange(
          null,
          direction: ClipHistoryDirection.none,
        ),
        isNull,
      );
    });
  });

  group('VideoEditorCanvas.overlayHistoryDuration', () {
    test('does not clamp restored overlays to an uncommitted preview trim', () {
      final original = DivineVideoClip(
        id: 'clip',
        video: EditorVideo.file('/docs/clip.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );
      expect(
        VideoEditorCanvas.overlayHistoryDuration(
          historyClips: [original],
          liveDuration: const Duration(milliseconds: 2500),
        ),
        const Duration(seconds: 3),
      );
    });

    test('keeps live duration for legacy history without clip metadata', () {
      expect(
        VideoEditorCanvas.overlayHistoryDuration(
          historyClips: const [],
          liveDuration: const Duration(seconds: 3),
        ),
        const Duration(seconds: 3),
      );
    });
  });

  group('renders', () {
    testWidgets('VideoEditorCanvas renders safely with no clips', (
      tester,
    ) async {
      final bodySizeNotifier = ValueNotifier(Size.zero);
      addTearDown(bodySizeNotifier.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => VideoEditorMainBloc()),
                BlocProvider(create: (_) => VideoEditorDrawBloc()),
                BlocProvider(create: (_) => VideoEditorFilterBloc()),
                BlocProvider(create: (_) => TextWrapHintCubit()),
              ],
              child: VideoEditorScope(
                editorKey: GlobalKey(),
                removeAreaKey: GlobalKey(),
                onOpenCamera: () {},
                onAddStickers: () {},
                onOpenClipsEditor: () {},
                onOpenMusicLibrary: () {},
                onOpenVoiceOver: () {},
                onOpenCaptions: () {},
                onOpenEffects: () {},
                onAddEditTextLayer: ([_]) async => null,
                originalClipAspectRatio: 9 / 16,
                bodySizeNotifier: bodySizeNotifier,
                zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
                playTimeNotifier: ValueNotifier(Duration.zero),
                playheadAdvancingNotifier: ValueNotifier<bool>(false),
                fromLibrary: false,
                child: const Scaffold(body: VideoEditorCanvas()),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('VideoEditorCanvas.syncPositionAfterTrimRelease', () {
    late _SpyVideoEditorMainBloc mainBloc;
    late ProVideoController controller;

    setUp(() {
      mainBloc = _SpyVideoEditorMainBloc();
      controller = ProVideoController(
        videoPlayer: const SizedBox.shrink(),
        videoDuration: Duration.zero,
        initialResolution: Size.zero,
        fileSize: 0,
      );
    });

    tearDown(() async {
      await mainBloc.close();
    });

    test('dispatches VideoEditorPositionChanged(startPosition) and updates '
        'playTime when the trim-end position was not pre-dispatched', () {
      const startPosition = Duration(seconds: 2);

      VideoEditorCanvas.syncPositionAfterTrimRelease(
        mainBloc: mainBloc,
        proVideoController: controller,
        startPosition: startPosition,
        trimEndAlreadyDispatched: false,
      );

      expect(
        mainBloc.events,
        contains(
          isA<VideoEditorPositionChanged>().having(
            (e) => e.position,
            'position',
            startPosition,
          ),
        ),
      );
      expect(controller.playTimeNotifier.value, equals(startPosition));
    });

    test('skips the bloc dispatch but still updates playTime when the '
        'trim-end position was already pushed pre-await', () {
      const startPosition = Duration(milliseconds: 1500);

      VideoEditorCanvas.syncPositionAfterTrimRelease(
        mainBloc: mainBloc,
        proVideoController: controller,
        startPosition: startPosition,
        trimEndAlreadyDispatched: true,
      );

      expect(mainBloc.events.whereType<VideoEditorPositionChanged>(), isEmpty);
      expect(controller.playTimeNotifier.value, equals(startPosition));
    });
  });

  group('VideoEditorCanvas.clipMotionChanged', () {
    test('sees a clip whose keyframes changed', () {
      final clip = _createClip(id: 'a');

      expect(
        VideoEditorCanvas.clipMotionChanged(
          [clip],
          [
            clip.copyWith(
              keyframes: const [
                SegmentKeyframe(time: Duration(seconds: 1), scale: 2),
              ],
            ),
          ],
        ),
        isTrue,
      );
    });

    test('ignores clips that move as they did', () {
      final clip = _createClip(id: 'a');

      expect(
        VideoEditorCanvas.clipMotionChanged(
          [clip],
          [clip.copyWith(thumbnailPath: '/tmp/poster.jpg')],
        ),
        isFalse,
      );
    });

    test('sees clips added, removed or reordered', () {
      final a = _createClip(id: 'a');
      final b = _createClip(id: 'b');

      expect(VideoEditorCanvas.clipMotionChanged([a], [a, b]), isTrue);
      expect(VideoEditorCanvas.clipMotionChanged([a, b], [b, a]), isTrue);
    });
  });

  group('VideoEditorCanvas.shouldSyncPlayerForClipStateChange', () {
    test('skips split render intermediate clip updates', () {
      final source = _createClip(id: 'source');
      final start = _createClip(id: 'start');
      final previewEnd = _createClip(id: 'end');

      final previous = ClipEditorState(clips: [source], isSplitting: true);
      final current = ClipEditorState(
        clips: [start, previewEnd],
        isSplitting: true,
      );

      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: previous,
          current: current,
        ),
        isFalse,
      );
    });

    test('syncs once when split rendering finishes', () {
      final start = _createClip(id: 'start');
      final end = _createClip(id: 'end');
      final clips = [start, end];

      final previous = ClipEditorState(clips: clips, isSplitting: true);
      final current = ClipEditorState(clips: clips);

      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: previous,
          current: current,
        ),
        isTrue,
      );
    });

    test('keeps syncing ordinary non-trim clip changes', () {
      final source = _createClip(id: 'source');
      final copy = _createClip(id: 'copy');

      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: ClipEditorState(clips: [source]),
          current: ClipEditorState(clips: [source, copy]),
        ),
        isTrue,
      );
    });

    test('skips a thumbnail-only change (poster refresh after a split)', () {
      final clip = _createClip(id: 'end');

      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: ClipEditorState(clips: [clip]),
          current: ClipEditorState(
            clips: [clip.copyWith(thumbnailPath: '/thumbs/end.jpg')],
          ),
        ),
        isFalse,
      );
    });

    test('skips a shape-mask change, which is drawn over the frame', () {
      final clip = _createClip(id: 'end');

      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: ClipEditorState(clips: [clip]),
          current: ClipEditorState(
            clips: [
              clip.copyWith(mask: const LayerMask(shape: LayerMaskShape.heart)),
            ],
          ),
        ),
        isFalse,
      );
    });

    test('skips a mask background-color change, which is drawn over the '
        'frame', () {
      final clip = _createClip(id: 'end')
          .copyWith(mask: const LayerMask(shape: LayerMaskShape.heart));

      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: ClipEditorState(clips: [clip]),
          current: ClipEditorState(
            clips: [
              clip.copyWith(maskBackgroundColor: const Color(0xFFFF0000)),
            ],
          ),
        ),
        isFalse,
      );
    });

    test('syncs a switch between square and 9:16 that also moves a mask, '
        'so the transition seams are rendered at the new shape', () {
      final clip = _createClip(id: 'end')
          .copyWith(mask: const LayerMask(shape: LayerMaskShape.heart));

      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: ClipEditorState(clips: [clip]),
          current: ClipEditorState(
            clips: [
              clip.copyWith(
                targetAspectRatio: model.AspectRatio.square,
                mask: const LayerMask(
                  shape: LayerMaskShape.heart,
                  size: Size(0.6, 0.6),
                ),
              ),
            ],
          ),
        ),
        isTrue,
      );
    });

    test('skips a keyframe change, which moves the drawn frame', () {
      final clip = _createClip(id: 'end');

      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: ClipEditorState(clips: [clip]),
          current: ClipEditorState(
            clips: [
              clip.copyWith(
                keyframes: const [
                  SegmentKeyframe(time: Duration(seconds: 1), scale: 2),
                ],
              ),
            ],
          ),
        ),
        isFalse,
      );
    });

    test('syncs keyframe changes when a transition bakes their motion', () {
      final clip = _createClip(id: 'end').copyWith(
        transition: const ClipTransition(type: ClipTransitionType.dissolve),
      );
      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: ClipEditorState(clips: [clip]),
          current: ClipEditorState(
            clips: [
              clip.copyWith(
                keyframes: const [
                  SegmentKeyframe(time: Duration.zero, scale: 2),
                ],
              ),
            ],
          ),
        ),
        isTrue,
      );
    });

    test('still syncs when a trim changes alongside the thumbnail', () {
      final clip = _createClip(id: 'end');

      expect(
        VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
          previous: ClipEditorState(clips: [clip]),
          current: ClipEditorState(
            clips: [
              clip.copyWith(
                thumbnailPath: '/thumbs/end.jpg',
                trimStart: const Duration(seconds: 1),
              ),
            ],
          ),
        ),
        isTrue,
      );
    });
  });

  group('VideoEditorCanvas.canWriteHistory', () {
    test('writes right away in a session that starts without a history', () {
      expect(
        VideoEditorCanvas.canWriteHistory(
          startsFromHistory: false,
          isHistoryImported: false,
        ),
        isTrue,
      );
    });

    test('waits while a saved history is still being imported', () {
      expect(
        VideoEditorCanvas.canWriteHistory(
          startsFromHistory: true,
          isHistoryImported: false,
        ),
        isFalse,
      );
    });

    test('writes once the saved history is imported', () {
      expect(
        VideoEditorCanvas.canWriteHistory(
          startsFromHistory: true,
          isHistoryImported: true,
        ),
        isTrue,
      );
    });
  });

  group('VideoEditorCanvas.resolveInitStateHistory', () {
    const draftHistory = <String, dynamic>{
      'position': 1,
      'history': [
        {
          'meta': {'step': 1},
        },
        {
          'meta': {'step': 2},
        },
      ],
    };

    test('parses the draft history for the build that creates the editor', () {
      final history = VideoEditorCanvas.resolveInitStateHistory(
        isEditorMounted: false,
        current: null,
        editorStateHistory: draftHistory,
      );

      expect(history?.stateHistory, hasLength(2));
    });

    test('starts a new session without a history', () {
      expect(
        VideoEditorCanvas.resolveInitStateHistory(
          isEditorMounted: false,
          current: null,
          editorStateHistory: const {},
        ),
        isNull,
      );
    });

    test('starts a new session when every edit was undone', () {
      expect(
        VideoEditorCanvas.resolveInitStateHistory(
          isEditorMounted: false,
          current: null,
          editorStateHistory: const {'position': -1},
        ),
        isNull,
      );
    });

    // The first app versions with this editor saved drafts with short keys.
    test('parses the edits of a minified history', () {
      final history = VideoEditorCanvas.resolveInitStateHistory(
        isEditorMounted: false,
        current: null,
        editorStateHistory: const {
          'm': true,
          'p': 1,
          'h': [
            {
              'm': {'step': 1},
            },
            {
              'm': {'step': 2},
            },
          ],
        },
      );

      expect(history?.stateHistory, hasLength(2));
    });

    test('hands a mounted editor its history without parsing again', () {
      final started = ImportStateHistory.fromMap(draftHistory);

      // Parsing this would throw, so the result proves nothing was parsed.
      final history = VideoEditorCanvas.resolveInitStateHistory(
        isEditorMounted: true,
        current: started,
        editorStateHistory: const {'history': 'not a list'},
      );

      expect(history, same(started));
    });
  });

  group('VideoEditorCanvas.shouldAcceptPlayerReport', () {
    const target = Duration(seconds: 3, milliseconds: 500);

    test(
      'accepts any report while playing, regardless of a pending target',
      () {
        // Playback owns the play time, so the settle guard never applies.
        expect(
          VideoEditorCanvas.shouldAcceptPlayerReport(
            report: Duration.zero,
            seekTarget: target,
            isPlaying: true,
          ),
          isTrue,
        );
      },
    );

    test('accepts any report when no scrub / swap target is pending', () {
      expect(
        VideoEditorCanvas.shouldAcceptPlayerReport(
          report: const Duration(seconds: 2),
          seekTarget: null,
          isPlaying: false,
        ),
        isTrue,
      );
    });

    test('accepts a paused report that has converged on the target', () {
      // Within tolerance on either side (frame snapping after an exact seek).
      expect(
        VideoEditorCanvas.shouldAcceptPlayerReport(
          report: target + const Duration(milliseconds: 40),
          seekTarget: target,
          isPlaying: false,
        ),
        isTrue,
      );
      expect(
        VideoEditorCanvas.shouldAcceptPlayerReport(
          report: target - const Duration(milliseconds: 40),
          seekTarget: target,
          isPlaying: false,
        ),
        isTrue,
      );
    });

    test('rejects the position-0 reset report a seam swap emits while paused', () {
      // The reported regression: a transition finishes rendering, the player
      // loads the seam file and reports position 0. Accepting it would snap the
      // playhead back to the start.
      expect(
        VideoEditorCanvas.shouldAcceptPlayerReport(
          report: Duration.zero,
          seekTarget: target,
          isPlaying: false,
        ),
        isFalse,
      );
    });

    test('rejects a stale paused report from a superseded scrub seek', () {
      // Scrubbed 2s -> 4s -> 3.5s; a late report for the 2s leading seek must
      // not drive the play time back to 2s.
      expect(
        VideoEditorCanvas.shouldAcceptPlayerReport(
          report: const Duration(seconds: 2),
          seekTarget: target,
          isPlaying: false,
        ),
        isFalse,
      );
    });

    test('accepts a paused report exactly at the tolerance boundary', () {
      expect(
        VideoEditorCanvas.shouldAcceptPlayerReport(
          report: target + VideoEditorCanvas.seekSettleTolerance,
          seekTarget: target,
          isPlaying: false,
        ),
        isTrue,
      );
      expect(
        VideoEditorCanvas.shouldAcceptPlayerReport(
          report:
              target +
              VideoEditorCanvas.seekSettleTolerance +
              const Duration(milliseconds: 1),
          seekTarget: target,
          isPlaying: false,
        ),
        isFalse,
      );
    });
  });

  group('VideoEditorCanvas.playheadAnchor', () {
    final now = DateTime(2026, 11, 17, 12);

    test('follows the clock where the player does not say what it shows', () {
      const state = DivineVideoPlayerState(
        status: PlaybackStatus.playing,
        position: Duration(milliseconds: 1000),
      );

      expect(
        VideoEditorCanvas.playheadAnchor(state, now: now),
        const Duration(milliseconds: 1000),
      );
    });

    test('follows the picture, moved on by the time since it went up', () {
      final state = DivineVideoPlayerState(
        status: PlaybackStatus.playing,
        position: const Duration(milliseconds: 1000),
        shownPosition: const Duration(milliseconds: 1033),
        shownAt: now.subtract(const Duration(milliseconds: 20)),
      );

      expect(
        VideoEditorCanvas.playheadAnchor(state, now: now),
        const Duration(milliseconds: 1053),
      );
    });

    test('moves on at the playback speed', () {
      final state = DivineVideoPlayerState(
        status: PlaybackStatus.playing,
        position: const Duration(milliseconds: 1000),
        shownPosition: const Duration(milliseconds: 1033),
        shownAt: now.subtract(const Duration(milliseconds: 20)),
        playbackSpeed: 2,
      );

      expect(
        VideoEditorCanvas.playheadAnchor(state, now: now),
        const Duration(milliseconds: 1073),
      );
    });

    test('falls back to the clock for a frame reported long ago', () {
      final state = DivineVideoPlayerState(
        status: PlaybackStatus.playing,
        position: const Duration(milliseconds: 1000),
        shownPosition: const Duration(milliseconds: 1033),
        shownAt: now.subtract(const Duration(seconds: 1)),
      );

      expect(
        VideoEditorCanvas.playheadAnchor(state, now: now),
        const Duration(milliseconds: 1000),
      );
    });
  });

  group('VideoEditorCanvas.guardClipLoad', () {
    test('returns true when the composition builds', () async {
      final built = await VideoEditorCanvas.guardClipLoad(() async {});

      expect(built, isTrue);
    });

    test(
      'returns false and swallows a COMPOSITION_ERROR rejection (#3410)',
      () async {
        // The iOS player rejects an unbuildable composition for stale draft
        // clips. The rejection must not escape as an unhandled async error and
        // surface as a Crashlytics non-fatal.
        Future<bool> guard() => VideoEditorCanvas.guardClipLoad(
          () async => throw PlatformException(
            code: 'COMPOSITION_ERROR',
            message: 'Video composition has an invalid render size.',
          ),
        );

        await expectLater(guard(), completion(isFalse));
      },
    );

    test('returns false for a NOT_READY timeout from the native player', () {
      expect(
        VideoEditorCanvas.guardClipLoad(
          () async => throw PlatformException(
            code: 'NOT_READY',
            message: 'setClips timed out before player reached STATE_READY',
          ),
        ),
        completion(isFalse),
      );
    });

    test('returns false for a PLAYER_ERROR from the native player', () {
      expect(
        VideoEditorCanvas.guardClipLoad(
          () async => throw PlatformException(
            code: 'PLAYER_ERROR',
            message: 'Decoder failed while loading clips.',
          ),
        ),
        completion(isFalse),
      );
    });

    test('rethrows a non-platform error so genuine bugs still surface', () {
      // A programming-invariant violation (StateError/ArgumentError) is not a
      // composition rejection — it must propagate so it reaches Crashlytics
      // instead of being hidden behind a silent thumbnail fallback.
      expect(
        VideoEditorCanvas.guardClipLoad(
          () async => throw ArgumentError('clips must not be empty'),
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rethrows unexpected platform errors', () {
      expect(
        VideoEditorCanvas.guardClipLoad(
          () async => throw PlatformException(
            code: 'INVALID_ARGS',
            message: 'clips list required',
          ),
        ),
        throwsA(
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'INVALID_ARGS',
          ),
        ),
      );
    });
  });

  group('VideoEditorCanvas.releaseDecodersForExport', () {
    test('completes once every release has settled', () async {
      final preview = Completer<void>();
      final detached = Completer<void>();
      var released = false;
      unawaited(
        VideoEditorCanvas.releaseDecodersForExport([
          () => preview.future,
          () => detached.future,
        ]).then((_) => released = true),
      );

      preview.complete();
      await pumpEventQueue();
      expect(released, isFalse, reason: 'a detached clip still holds one');

      detached.complete();
      await pumpEventQueue();
      expect(released, isTrue);
    });

    test('carries on past a release that throws', () async {
      var detachedReleased = false;

      // The Done flow awaits this before it can reopen the players on return.
      await expectLater(
        VideoEditorCanvas.releaseDecodersForExport([
          () async => throw PlatformException(code: 'DISPOSE_FAILED'),
          () async => detachedReleased = true,
        ]),
        completes,
      );
      expect(detachedReleased, isTrue);
    });

    test('stops waiting for a release that never settles', () {
      fakeAsync((async) {
        var released = false;
        unawaited(
          VideoEditorCanvas.releaseDecodersForExport([
            () => Completer<void>().future,
          ]).then((_) => released = true),
        );

        async.elapse(
          VideoEditorConstants.decoderReleaseTimeout -
              const Duration(milliseconds: 1),
        );
        expect(released, isFalse);

        // The export would otherwise never start.
        async.elapse(const Duration(milliseconds: 1));
        expect(released, isTrue);
      });
    });
  });

  group('VideoEditorCanvas.isLatestDoneAfterRender', () {
    test('lets the Done that started the export reopen the players', () {
      expect(
        VideoEditorCanvas.isLatestDoneAfterRender(
          done: 1,
          latestDone: () => 1,
          waitForRenderIdle: () async {},
        ),
        completion(isTrue),
      );
    });

    test('hands the return to a Done that landed during the wait', () async {
      var latestDone = 1;
      final render = Completer<void>();
      final isLatest = VideoEditorCanvas.isLatestDoneAfterRender(
        done: 1,
        latestDone: () => latestDone,
        waitForRenderIdle: () => render.future,
      );

      // Back from the post screen and Done again while the first export runs.
      latestDone = 2;
      render.complete();

      expect(await isLatest, isFalse);
    });
  });

  group('VideoEditorCanvas.shouldPublishClipLoad', () {
    test('publishes the active clip load generation', () {
      expect(
        VideoEditorCanvas.shouldPublishClipLoad(
          generation: 3,
          currentGeneration: 3,
        ),
        isTrue,
      );
    });

    test('rejects a superseded clip load generation', () {
      expect(
        VideoEditorCanvas.shouldPublishClipLoad(
          generation: 3,
          currentGeneration: 4,
        ),
        isFalse,
      );
    });
  });

  group('VideoEditorCanvas.resolveClipSnapshotSync', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('canvas_orphan_sync');
    });

    tearDown(() async {
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    });

    DivineVideoClip resolvableClip(String id) {
      final path = '${tempDir.path}/$id.mp4';
      File(path).writeAsBytesSync(const [0]);
      return _createClip(id: id, videoPath: path);
    }

    DivineVideoClip orphanClip(String id) =>
        _createClip(id: id, videoPath: '${tempDir.path}/$id-missing.mp4');

    test('syncs only the clips whose source files still exist', () {
      final resolvable = resolvableClip('a');
      final decision = VideoEditorCanvas.resolveClipSnapshotSync(
        snapshot: [resolvable, orphanClip('b')],
        direction: ClipHistoryDirection.undo,
        canUndo: true,
        canRedo: false,
        didReverse: false,
      );

      expect(decision.op, ClipSnapshotSyncOp.sync);
      expect(decision.resolvableClips, equals([resolvable]));
      expect(decision.reversed, isFalse);
    });

    test('skips a history entry that carries no clips', () {
      final decision = VideoEditorCanvas.resolveClipSnapshotSync(
        snapshot: const [],
        direction: ClipHistoryDirection.none,
        canUndo: true,
        canRedo: true,
        didReverse: false,
      );

      expect(decision.op, ClipSnapshotSyncOp.skip);
      expect(decision.resolvableClips, isEmpty);
    });

    test('steps backward when undo restores only deleted-source clips', () {
      final decision = VideoEditorCanvas.resolveClipSnapshotSync(
        snapshot: [orphanClip('a'), orphanClip('b')],
        direction: ClipHistoryDirection.undo,
        canUndo: true,
        canRedo: false,
        didReverse: false,
      );

      expect(decision.op, ClipSnapshotSyncOp.stepBackward);
      expect(decision.resolvableClips, isEmpty);
      expect(decision.reversed, isFalse);
    });

    test('steps forward when redo restores only deleted-source clips', () {
      final decision = VideoEditorCanvas.resolveClipSnapshotSync(
        snapshot: [orphanClip('a')],
        direction: ClipHistoryDirection.redo,
        canUndo: false,
        canRedo: true,
        didReverse: false,
      );

      expect(decision.op, ClipSnapshotSyncOp.stepForward);
      expect(decision.reversed, isFalse);
    });

    test(
      'reverses to redo once when an orphan-only state is at the undo boundary',
      () {
        final decision = VideoEditorCanvas.resolveClipSnapshotSync(
          snapshot: [orphanClip('a')],
          direction: ClipHistoryDirection.undo,
          canUndo: false,
          canRedo: true,
          didReverse: false,
        );

        expect(decision.op, ClipSnapshotSyncOp.stepForward);
        expect(decision.reversed, isTrue);
      },
    );

    test(
      'reverses to undo once when an orphan-only state is at the redo boundary',
      () {
        final decision = VideoEditorCanvas.resolveClipSnapshotSync(
          snapshot: [orphanClip('a')],
          direction: ClipHistoryDirection.redo,
          canUndo: true,
          canRedo: false,
          didReverse: false,
        );

        expect(decision.op, ClipSnapshotSyncOp.stepBackward);
        expect(decision.reversed, isTrue);
      },
    );

    test('does not reverse a second time once a reversal already happened', () {
      final decision = VideoEditorCanvas.resolveClipSnapshotSync(
        snapshot: [orphanClip('a')],
        direction: ClipHistoryDirection.undo,
        canUndo: false,
        canRedo: true,
        didReverse: true,
      );

      expect(decision.op, ClipSnapshotSyncOp.skip);
    });

    test('skips when an orphan-only history has no reachable neighbour', () {
      final decision = VideoEditorCanvas.resolveClipSnapshotSync(
        snapshot: [orphanClip('a')],
        direction: ClipHistoryDirection.none,
        canUndo: false,
        canRedo: false,
        didReverse: false,
      );

      expect(decision.op, ClipSnapshotSyncOp.skip);
    });

    test(
      'treats a stop-motion clip whose stills exist as resolvable',
      () async {
        // Frames-only clips have no video by design; without the stop-motion
        // branch in hasResolvableVideoFile every history sync would classify
        // them as orphaned and step the history backwards, silently undoing
        // frame edits.
        final framePath = '${tempDir.path}/frame0.jpg';
        File(framePath).writeAsBytesSync(const [0]);
        final clip = DivineVideoClip(
          id: 'sm',
          stopMotionFrames: [
            StopMotionClipFrame(
              path: framePath,
              duration: const Duration(milliseconds: 83),
            ),
          ],
          duration: const Duration(milliseconds: 83),
          recordedAt: DateTime(2024),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );

        final decision = VideoEditorCanvas.resolveClipSnapshotSync(
          snapshot: [clip],
          direction: ClipHistoryDirection.none,
          canUndo: true,
          canRedo: false,
          didReverse: false,
        );

        expect(decision.op, ClipSnapshotSyncOp.sync);
        expect(decision.resolvableClips, [clip]);
      },
    );
  });

  group('VideoEditorCanvas.playheadAfterClipSpeedChange', () {
    test('keeps the source frame when a speed-up ends the clip before the '
        'playhead', () {
      final clip = _createClip(id: 'a', duration: const Duration(seconds: 6));

      expect(
        VideoEditorCanvas.playheadAfterClipSpeedChange(
          previous: [clip],
          current: [clip.copyWith(playbackSpeed: 3)],
          position: const Duration(seconds: 3),
        ),
        equals(const Duration(seconds: 1)),
      );
    });

    test('shifts a playhead on a later clip when an earlier clip slows '
        'down', () {
      final a = _createClip(id: 'a');
      final b = _createClip(id: 'b');

      expect(
        VideoEditorCanvas.playheadAfterClipSpeedChange(
          previous: [a, b],
          current: [a.copyWith(playbackSpeed: 0.5), b],
          position: const Duration(seconds: 3),
        ),
        equals(const Duration(seconds: 5)),
      );
    });

    test('keeps the position when no clip speed changed', () {
      final clip = _createClip(id: 'a', duration: const Duration(seconds: 6));

      expect(
        VideoEditorCanvas.playheadAfterClipSpeedChange(
          previous: [clip],
          current: [clip.copyWith(trimStart: const Duration(seconds: 2))],
          position: const Duration(seconds: 3),
        ),
        equals(const Duration(seconds: 3)),
      );
    });

    test('keeps the position when a clip was removed', () {
      final a = _createClip(id: 'a');
      final b = _createClip(id: 'b');

      expect(
        VideoEditorCanvas.playheadAfterClipSpeedChange(
          previous: [a, b],
          current: [b],
          position: const Duration(seconds: 3),
        ),
        equals(const Duration(seconds: 3)),
      );
    });
  });

  group('VideoEditorCanvas.clipsChanged', () {
    const hold2 = Duration(milliseconds: 83);
    const hold4 = Duration(milliseconds: 167);

    test('is false for equal-content lists (different instances)', () {
      final a = _createStopMotionClip(id: 'sm', holds: [hold2, hold2]);
      final b = _createStopMotionClip(id: 'sm', holds: [hold2, hold2]);

      expect(VideoEditorCanvas.clipsChanged([a], [b]), isFalse);
    });

    test('detects a frame-hold change', () {
      final a = _createStopMotionClip(id: 'sm', holds: [hold2, hold2]);
      final b = _createStopMotionClip(id: 'sm', holds: [hold4, hold4]);

      expect(VideoEditorCanvas.clipsChanged([a], [b]), isTrue);
    });

    test('detects a deleted frame', () {
      final a = _createStopMotionClip(id: 'sm', holds: [hold2, hold2]);
      final b = _createStopMotionClip(id: 'sm', holds: [hold2]);

      expect(VideoEditorCanvas.clipsChanged([a], [b]), isTrue);
    });

    test('detects a shape-mask change, so undo and redo restore it', () {
      final a = _createClip(id: 'c');
      final b = a.copyWith(mask: const LayerMask(shape: LayerMaskShape.heart));

      expect(VideoEditorCanvas.clipsChanged([a], [b]), isTrue);
    });

    test('detects a mask background-color change, so the export, undo and '
        'redo see it', () {
      final a = _createClip(id: 'c')
          .copyWith(mask: const LayerMask(shape: LayerMaskShape.heart));
      final b = a.copyWith(maskBackgroundColor: const Color(0xFFFF0000));

      expect(VideoEditorCanvas.clipsChanged([a], [b]), isTrue);
    });

    test('detects a keyframe change, so the export renders the motion', () {
      final a = _createClip(id: 'c');
      final b = a.copyWith(
        keyframes: const [SegmentKeyframe(time: Duration.zero, scale: 1.5)],
      );

      expect(VideoEditorCanvas.clipsChanged([a], [b]), isTrue);
    });

    test('detects smooth slow motion switched on, so the export blends', () {
      final a = _createClip(id: 'c').copyWith(playbackSpeed: 0.5);
      final b = a.copyWith(smoothSlowMotion: true);

      expect(VideoEditorCanvas.clipsChanged([a], [b]), isTrue);
    });

    test('detects a clip-count change', () {
      final a = _createStopMotionClip(id: 'sm', holds: [hold2]);

      expect(VideoEditorCanvas.clipsChanged([a], []), isTrue);
    });

    test('detects a switch between square and 9:16, so the canvas, the '
        'export, undo and redo see it', () {
      final a = _createClip(id: 'c');
      final b = a.copyWith(targetAspectRatio: model.AspectRatio.square);

      expect(VideoEditorCanvas.clipsChanged([a], [b]), isTrue);
    });
  });

  group('VideoEditorCanvas.handleBodyTap', () {
    List<VideoEditorMainEvent> eventsOf({
      bool startWithQuickTools = true,
      bool isOnLayer = false,
      bool isWideLandscape = false,
    }) {
      final bloc = _SpyVideoEditorMainBloc(
        startWithQuickTools: startWithQuickTools,
      );
      addTearDown(bloc.close);
      VideoEditorCanvas.handleBodyTap(
        isOnLayer: isOnLayer,
        isWideLandscape: isWideLandscape,
        bloc: bloc,
      );
      return bloc.events;
    }

    test('toggles playback in the start view', () {
      expect(eventsOf(), [const VideoEditorPlaybackToggleRequested()]);
    });

    test('leaves playback alone for a tap on a layer', () {
      expect(eventsOf(isOnLayer: true), isEmpty);
    });

    test('leaves playback to the timeline while that is open', () {
      expect(eventsOf(startWithQuickTools: false), isEmpty);
      expect(eventsOf(isWideLandscape: true), isEmpty);
    });
  });

  group('VideoEditorCanvas.handleOpenSubEditor', () {
    late _MockProImageEditorState editor;
    late _SpyVideoEditorMainBloc bloc;

    setUp(() {
      editor = _MockProImageEditorState();
      bloc = _SpyVideoEditorMainBloc();
      addTearDown(bloc.close);
    });

    for (final (mode, type) in [
      (SubEditor.paint, SubEditorType.draw),
      (SubEditor.filter, SubEditorType.filter),
      (SubEditor.tune, SubEditorType.tune),
    ]) {
      test('resets the zoom and opens $type for $mode', () {
        VideoEditorCanvas.handleOpenSubEditor(mode, editor: editor, bloc: bloc);

        verify(() => editor.resetZoom()).called(1);
        expect(bloc.events, [VideoEditorMainOpenSubEditor(type)]);
      });
    }

    for (final (mode, type) in [
      (SubEditor.text, SubEditorType.text),
      (SubEditor.sticker, SubEditorType.stickers),
    ]) {
      test('keeps the zoom and opens $type for $mode', () {
        VideoEditorCanvas.handleOpenSubEditor(mode, editor: editor, bloc: bloc);

        verifyNever(() => editor.resetZoom());
        expect(bloc.events, [VideoEditorMainOpenSubEditor(type)]);
      });
    }

    test('keeps the zoom and opens nothing for an unmapped editor', () {
      VideoEditorCanvas.handleOpenSubEditor(
        SubEditor.cropRotate,
        editor: editor,
        bloc: bloc,
      );

      verifyNever(() => editor.resetZoom());
      expect(bloc.events, isEmpty);
    });
  });
}

DivineVideoClip _createClip({
  required String id,
  String? videoPath,
  Duration duration = const Duration(seconds: 2),
}) {
  return DivineVideoClip(
    id: id,
    video: EditorVideo.file(videoPath ?? '/test/$id.mp4'),
    duration: duration,
    recordedAt: DateTime(2024),
    targetAspectRatio: model.AspectRatio.vertical,
    originalAspectRatio: 9 / 16,
  );
}

DivineVideoClip _createStopMotionClip({
  required String id,
  required List<Duration> holds,
}) {
  return DivineVideoClip(
    id: id,
    stopMotionFrames: [
      for (var i = 0; i < holds.length; i++)
        StopMotionClipFrame(path: '/frames/$id-$i.jpg', duration: holds[i]),
    ],
    duration: holds.fold(Duration.zero, (sum, hold) => sum + hold),
    recordedAt: DateTime(2024),
    targetAspectRatio: model.AspectRatio.vertical,
    originalAspectRatio: 9 / 16,
  );
}

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

/// Captures every event added to the bloc so tests can assert
/// dispatches that don't change the resulting state value (and would
/// therefore not appear on `bloc.stream`).
class _SpyVideoEditorMainBloc extends VideoEditorMainBloc {
  _SpyVideoEditorMainBloc({super.startWithQuickTools});

  final List<VideoEditorMainEvent> events = [];

  @override
  void add(VideoEditorMainEvent event) {
    events.add(event);
    super.add(event);
  }
}
