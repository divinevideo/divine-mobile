// ABOUTME: Tests for VideoEditorMainBloc - main editor state management.
// ABOUTME: Covers all 18 event handlers, state transitions, and edge cases.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/repositories/editor_view_repository.dart';

class _MockEditorViewRepository extends Mock implements EditorViewRepository {}

void main() {
  group(VideoEditorMainBloc, () {
    VideoEditorMainBloc buildBloc() => VideoEditorMainBloc();

    test('initial state has correct defaults', () async {
      final bloc = buildBloc();
      expect(bloc.state.canUndo, isFalse);
      expect(bloc.state.canRedo, isFalse);
      expect(bloc.state.openSubEditor, isNull);
      expect(bloc.state.isSubEditorOpen, isFalse);
      expect(bloc.state.isLayerInteractionActive, isFalse);
      expect(bloc.state.isLayerOverRemoveArea, isFalse);
      expect(bloc.state.isPlaying, isFalse);
      expect(bloc.state.isPlayerReady, isFalse);
      expect(bloc.state.isExternalPauseRequested, isFalse);
      expect(bloc.state.playbackRestartCounter, equals(0));
      expect(bloc.state.playbackToggleCounter, equals(0));
      expect(bloc.state.seekPosition, equals(Duration.zero));
      expect(bloc.state.seekCounter, equals(0));
      expect(bloc.state.currentPosition, equals(Duration.zero));
      expect(bloc.state.totalDuration, equals(Duration.zero));
      expect(bloc.state.isVolumeEditMode, isFalse);
      expect(bloc.state.isReordering, isFalse);
      await bloc.close();
    });

    group(VideoEditorMainCapabilitiesChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with updated canUndo and canRedo',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoEditorMainCapabilitiesChanged(
            canUndo: true,
            canRedo: true,
          ),
        ),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.canUndo, 'canUndo', isTrue)
              .having((s) => s.canRedo, 'canRedo', isTrue),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with updated capabilities when layers are provided',
        build: buildBloc,
        act: (bloc) {
          bloc.add(
            const VideoEditorMainCapabilitiesChanged(
              canUndo: false,
              canRedo: false,
              layers: [],
            ),
          );
        },
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.canUndo, 'canUndo', isFalse)
              .having((s) => s.canRedo, 'canRedo', isFalse),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'preserves unrelated fields when layers param is null',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isPlaying: true),
        act: (bloc) => bloc.add(
          const VideoEditorMainCapabilitiesChanged(
            canUndo: true,
            canRedo: false,
          ),
        ),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.canUndo, 'canUndo', isTrue)
              .having((s) => s.isPlaying, 'isPlaying', isTrue),
        ],
      );
    });

    group(VideoEditorLayerInteractionStarted, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isLayerInteractionActive true',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorLayerInteractionStarted()),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isLayerInteractionActive,
            'isLayerInteractionActive',
            isTrue,
          ),
        ],
      );
    });

    group(VideoEditorLayerInteractionEnded, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isLayerInteractionActive false '
        'and isLayerOverRemoveArea false',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          isLayerInteractionActive: true,
          isLayerOverRemoveArea: true,
        ),
        act: (bloc) => bloc.add(const VideoEditorLayerInteractionEnded()),
        expect: () => [
          isA<VideoEditorMainState>()
              .having(
                (s) => s.isLayerInteractionActive,
                'isLayerInteractionActive',
                isFalse,
              )
              .having(
                (s) => s.isLayerOverRemoveArea,
                'isLayerOverRemoveArea',
                isFalse,
              ),
        ],
      );
    });

    group(VideoEditorLayerOverRemoveAreaChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isLayerOverRemoveArea true',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorLayerOverRemoveAreaChanged(isOver: true)),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isLayerOverRemoveArea,
            'isLayerOverRemoveArea',
            isTrue,
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'does not emit when value has not changed',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isLayerOverRemoveArea: true),
        act: (bloc) =>
            bloc.add(const VideoEditorLayerOverRemoveAreaChanged(isOver: true)),
        expect: () => <VideoEditorMainState>[],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits when value changes from true to false',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isLayerOverRemoveArea: true),
        act: (bloc) => bloc.add(
          const VideoEditorLayerOverRemoveAreaChanged(isOver: false),
        ),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isLayerOverRemoveArea,
            'isLayerOverRemoveArea',
            isFalse,
          ),
        ],
      );
    });

    group(VideoEditorMainOpenSubEditor, () {
      for (final type in SubEditorType.values) {
        blocTest<VideoEditorMainBloc, VideoEditorMainState>(
          'emits state with openSubEditor set to ${type.name}',
          build: buildBloc,
          act: (bloc) => bloc.add(VideoEditorMainOpenSubEditor(type)),
          expect: () => [
            isA<VideoEditorMainState>()
                .having((s) => s.openSubEditor, 'openSubEditor', type)
                .having((s) => s.isSubEditorOpen, 'isSubEditorOpen', isTrue),
          ],
        );
      }
    });

    group(VideoEditorMainSubEditorClosed, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with openSubEditor cleared',
        build: buildBloc,
        seed: () =>
            const VideoEditorMainState(openSubEditor: SubEditorType.text),
        act: (bloc) => bloc.add(const VideoEditorMainSubEditorClosed()),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.openSubEditor, 'openSubEditor', isNull)
              .having((s) => s.isSubEditorOpen, 'isSubEditorOpen', isFalse),
        ],
      );
    });

    group(VideoEditorPlaybackChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isPlaying true',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorPlaybackChanged(isPlaying: true)),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isPlaying,
            'isPlaying',
            isTrue,
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isPlaying false',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isPlaying: true),
        act: (bloc) =>
            bloc.add(const VideoEditorPlaybackChanged(isPlaying: false)),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isPlaying,
            'isPlaying',
            isFalse,
          ),
        ],
      );
    });

    group(VideoEditorPlayerReady, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isPlayerReady true',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorPlayerReady()),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isPlayerReady,
            'isPlayerReady',
            isTrue,
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'tells a failed load from one in progress, until the next load',
        build: buildBloc,
        act: (bloc) => bloc
          ..add(
            const VideoEditorPlayerReady(isReady: false, hasLoadFailed: true),
          )
          ..add(const VideoEditorPlayerReady(isReady: false)),
        expect: () => const [
          VideoEditorMainState(hasPlayerLoadFailed: true),
          VideoEditorMainState(),
        ],
      );
    });

    group(VideoEditorExternalPauseRequested, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isExternalPauseRequested true',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorExternalPauseRequested(isPaused: true)),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isExternalPauseRequested,
            'isExternalPauseRequested',
            isTrue,
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isExternalPauseRequested false',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isExternalPauseRequested: true),
        act: (bloc) =>
            bloc.add(const VideoEditorExternalPauseRequested(isPaused: false)),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isExternalPauseRequested,
            'isExternalPauseRequested',
            isFalse,
          ),
        ],
      );
    });

    group(VideoEditorPlaybackRestartRequested, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'increments playbackRestartCounter',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorPlaybackRestartRequested()),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.playbackRestartCounter,
            'playbackRestartCounter',
            equals(1),
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'increments from existing counter value',
        build: buildBloc,
        seed: () => const VideoEditorMainState(playbackRestartCounter: 5),
        act: (bloc) => bloc.add(const VideoEditorPlaybackRestartRequested()),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.playbackRestartCounter,
            'playbackRestartCounter',
            equals(6),
          ),
        ],
      );
    });

    group(VideoEditorPlaybackToggleRequested, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'increments playbackToggleCounter',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorPlaybackToggleRequested()),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.playbackToggleCounter,
            'playbackToggleCounter',
            equals(1),
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'increments from existing counter value',
        build: buildBloc,
        seed: () => const VideoEditorMainState(playbackToggleCounter: 3),
        act: (bloc) => bloc.add(const VideoEditorPlaybackToggleRequested()),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.playbackToggleCounter,
            'playbackToggleCounter',
            equals(4),
          ),
        ],
      );
    });

    group(VideoEditorSeekRequested, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with seekPosition and increments seekCounter',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorSeekRequested(Duration(seconds: 5))),
        expect: () => [
          isA<VideoEditorMainState>()
              .having(
                (s) => s.seekPosition,
                'seekPosition',
                equals(const Duration(seconds: 5)),
              )
              .having((s) => s.seekCounter, 'seekCounter', equals(1)),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'increments seekCounter from existing value',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          seekPosition: Duration(seconds: 2),
          seekCounter: 5,
        ),
        act: (bloc) =>
            bloc.add(const VideoEditorSeekRequested(Duration(seconds: 10))),
        expect: () => [
          isA<VideoEditorMainState>()
              .having(
                (s) => s.seekPosition,
                'seekPosition',
                equals(const Duration(seconds: 10)),
              )
              .having((s) => s.seekCounter, 'seekCounter', equals(6)),
        ],
      );
    });

    group(VideoEditorPositionChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with updated currentPosition',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoEditorPositionChanged(Duration(milliseconds: 1500)),
        ),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.currentPosition,
            'currentPosition',
            equals(const Duration(milliseconds: 1500)),
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'updates currentPosition from existing value',
        build: buildBloc,
        seed: () =>
            const VideoEditorMainState(currentPosition: Duration(seconds: 1)),
        act: (bloc) =>
            bloc.add(const VideoEditorPositionChanged(Duration(seconds: 3))),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.currentPosition,
            'currentPosition',
            equals(const Duration(seconds: 3)),
          ),
        ],
      );
    });

    group(VideoEditorDurationChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with updated totalDuration',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorDurationChanged(Duration(seconds: 30))),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.totalDuration,
            'totalDuration',
            equals(const Duration(seconds: 30)),
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'updates totalDuration from existing value',
        build: buildBloc,
        seed: () =>
            const VideoEditorMainState(totalDuration: Duration(seconds: 10)),
        act: (bloc) =>
            bloc.add(const VideoEditorDurationChanged(Duration(seconds: 60))),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.totalDuration,
            'totalDuration',
            equals(const Duration(seconds: 60)),
          ),
        ],
      );
    });

    group(VideoEditorVolumeEditModeToggled, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'toggles isVolumeEditMode from false to true',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorVolumeEditModeToggled()),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isVolumeEditMode,
            'isVolumeEditMode',
            isTrue,
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'toggles isVolumeEditMode from true to false',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isVolumeEditMode: true),
        act: (bloc) => bloc.add(const VideoEditorVolumeEditModeToggled()),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isVolumeEditMode,
            'isVolumeEditMode',
            isFalse,
          ),
        ],
      );
    });

    group(VideoEditorSlidePointPlacementChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'hands the screen to the canvas when placement starts',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoEditorSlidePointPlacementChanged(isPlacing: true),
        ),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isPlacingSlidePoint,
            'isPlacingSlidePoint',
            isTrue,
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'gives the screen back when placement ends',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isPlacingSlidePoint: true),
        act: (bloc) => bloc.add(
          const VideoEditorSlidePointPlacementChanged(isPlacing: false),
        ),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isPlacingSlidePoint,
            'isPlacingSlidePoint',
            isFalse,
          ),
        ],
      );

      // The picker pauses playback through its own event, so entering
      // placement must not disturb anything else the editor is doing.
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'leaves the rest of the editor state alone',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          canUndo: true,
          isPlaying: true,
        ),
        act: (bloc) => bloc.add(
          const VideoEditorSlidePointPlacementChanged(isPlacing: true),
        ),
        expect: () => [
          const VideoEditorMainState(
            canUndo: true,
            isPlaying: true,
            isPlacingSlidePoint: true,
          ),
        ],
      );
    });

    group(VideoEditorTrackRegionMarkingChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'hands the screen to the canvas while a tracked object is framed',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoEditorTrackRegionMarkingChanged(isMarking: true),
        ),
        expect: () => [
          isA<VideoEditorMainState>()
              .having(
                (s) => s.isMarkingTrackRegion,
                'isMarkingTrackRegion',
                isTrue,
              )
              .having(
                (s) => s.isCanvasFullscreen,
                'isCanvasFullscreen',
                isTrue,
              ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'gives the screen back when the region is framed',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isMarkingTrackRegion: true),
        act: (bloc) => bloc.add(
          const VideoEditorTrackRegionMarkingChanged(isMarking: false),
        ),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isCanvasFullscreen,
            'isCanvasFullscreen',
            isFalse,
          ),
        ],
      );
    });

    group(VideoEditorFinishRequested, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'hands the edit over once its sticker fonts are loaded',
        build: () => VideoEditorMainBloc(loadStickerFonts: (_) async {}),
        act: (bloc) => bloc.add(const VideoEditorFinishRequested()),
        expect: () => [
          const VideoEditorMainState(isFinishing: true, finishCounter: 1),
          const VideoEditorMainState(finishCounter: 1, handOverCounter: 1),
        ],
      );

      test('loads the fonts of the sticker texts it is given', () async {
        final loaded = <String>[];
        final bloc = VideoEditorMainBloc(
          loadStickerFonts: (texts) async => loaded.addAll(texts),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoEditorFinishRequested(stickerTexts: ['#party🎉']));
        await pumpEventQueue();

        expect(loaded, ['#party🎉']);
      });

      test('ignores Done while a hand-over waits for its fonts', () async {
        final fonts = Completer<void>();
        var loads = 0;
        final bloc = VideoEditorMainBloc(
          loadStickerFonts: (_) {
            loads++;
            return fonts.future;
          },
        );
        addTearDown(bloc.close);

        bloc
          ..add(const VideoEditorFinishRequested())
          ..add(const VideoEditorFinishRequested());
        await pumpEventQueue();
        expect(bloc.state.isFinishing, isTrue);

        fonts.complete();
        await pumpEventQueue();

        expect(loads, 1);
        expect(bloc.state.handOverCounter, 1);
        expect(bloc.state.isFinishing, isFalse);
      });

      test('waits for the layers still being placed', () async {
        // A dual-camera take's window lands a few seconds after the take; an
        // export captured before then would post without it.
        final placement = Completer<void>();
        final bloc = VideoEditorMainBloc(loadStickerFonts: (_) async {});
        addTearDown(bloc.close);

        bloc.add(VideoEditorFinishRequested(pendingLayers: placement.future));
        await pumpEventQueue();
        expect(bloc.state.isFinishing, isTrue);
        expect(bloc.state.handOverCounter, 0);

        placement.complete();
        await pumpEventQueue();

        expect(bloc.state.handOverCounter, 1);
      });

      test('hands over when placing the layers failed', () async {
        final placement = Completer<void>();
        final bloc = VideoEditorMainBloc(loadStickerFonts: (_) async {});
        addTearDown(bloc.close);

        bloc.add(VideoEditorFinishRequested(pendingLayers: placement.future));
        await pumpEventQueue();
        placement.completeError(StateError('placement failed'));
        await pumpEventQueue();

        expect(bloc.state.handOverCounter, 1);
        expect(bloc.state.isFinishing, isFalse);
      });
    });

    group(VideoEditorFinishCancelled, () {
      test('a cancelled hand-over never hands over', () async {
        final fonts = Completer<void>();
        final bloc = VideoEditorMainBloc(loadStickerFonts: (_) => fonts.future);
        addTearDown(bloc.close);

        bloc.add(const VideoEditorFinishRequested());
        await pumpEventQueue();
        bloc.add(const VideoEditorFinishCancelled());
        await pumpEventQueue();
        expect(bloc.state.isFinishing, isFalse);

        fonts.complete();
        await pumpEventQueue();

        expect(bloc.state.handOverCounter, 0);
      });

      test('a cancelled hand-over cannot complete a newer one', () async {
        final first = Completer<void>();
        final second = Completer<void>();
        final pending = [first, second];
        final bloc = VideoEditorMainBloc(
          loadStickerFonts: (_) => pending.removeAt(0).future,
        );
        addTearDown(bloc.close);

        bloc.add(const VideoEditorFinishRequested());
        await pumpEventQueue();
        bloc
          ..add(const VideoEditorFinishCancelled())
          ..add(const VideoEditorFinishRequested());
        await pumpEventQueue();

        first.complete();
        await pumpEventQueue();
        expect(bloc.state.handOverCounter, 0);
        expect(bloc.state.isFinishing, isTrue);

        second.complete();
        await pumpEventQueue();
        expect(bloc.state.handOverCounter, 1);
      });

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'changes nothing without a pending hand-over',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorFinishCancelled()),
        expect: () => const <VideoEditorMainState>[],
      );
    });

    group(VideoEditorMaskEditingChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'hands the screen to the canvas while a shape mask is edited',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorMaskEditingChanged(isEditing: true)),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.isEditingMask, 'isEditingMask', isTrue)
              .having(
                (s) => s.isCanvasFullscreen,
                'isCanvasFullscreen',
                isTrue,
              ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'gives the screen back when the mask editor closes',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isEditingMask: true),
        act: (bloc) =>
            bloc.add(const VideoEditorMaskEditingChanged(isEditing: false)),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isCanvasFullscreen,
            'isCanvasFullscreen',
            isFalse,
          ),
        ],
      );
    });

    group(VideoEditorDetachedClipOpacityPreviewChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'shows the dragged opacity on its layer',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoEditorDetachedClipOpacityPreviewChanged((
            layerId: 'layer-1',
            opacity: 0.4,
          )),
        ),
        expect: () => [
          const VideoEditorMainState(
            detachedClipOpacityPreview: (layerId: 'layer-1', opacity: 0.4),
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'ends the preview and leaves the rest of the editor state alone',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          isPlaying: true,
          detachedClipOpacityPreview: (layerId: 'layer-1', opacity: 0.4),
        ),
        act: (bloc) => bloc.add(
          const VideoEditorDetachedClipOpacityPreviewChanged(null),
        ),
        expect: () => [const VideoEditorMainState(isPlaying: true)],
      );
    });

    group(VideoEditorReorderingChanged, () {
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isReordering true',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorReorderingChanged(isReordering: true)),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isReordering,
            'isReordering',
            isTrue,
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'emits state with isReordering false',
        build: buildBloc,
        seed: () => const VideoEditorMainState(isReordering: true),
        act: (bloc) =>
            bloc.add(const VideoEditorReorderingChanged(isReordering: false)),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.isReordering,
            'isReordering',
            isFalse,
          ),
        ],
      );
    });

    group('audition ownership', () {
      const window = (start: Duration.zero, end: Duration(seconds: 1));
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'unowned replacement at the same range survives stale owned end',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          audition: window,
          auditionOwner: 'loop',
          isPlaying: true,
        ),
        act: (bloc) => bloc
          ..add(
            const VideoEditorAuditionStarted(
              start: Duration.zero,
              end: Duration(seconds: 1),
            ),
          )
          ..add(const VideoEditorAuditionEnded(owner: 'loop')),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.audition, 'foreign range', window)
              .having((s) => s.auditionOwner, 'foreign owner', isNull),
        ],
      );
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'matching owner can end its audition',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          audition: window,
          auditionOwner: 'loop',
          isPlaying: true,
        ),
        act: (bloc) => bloc.add(const VideoEditorAuditionEnded(owner: 'loop')),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.audition, 'range', isNull)
              .having((s) => s.auditionOwner, 'owner', isNull),
        ],
      );
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'owned start records the owner for the same playback range',
        build: buildBloc,
        seed: () =>
            const VideoEditorMainState(audition: window, isPlaying: true),
        act: (bloc) => bloc.add(
          const VideoEditorAuditionStarted(
            start: Duration.zero,
            end: Duration(seconds: 1),
            owner: 'loop',
          ),
        ),
        expect: () => [
          isA<VideoEditorMainState>().having(
            (s) => s.auditionOwner,
            'owner',
            'loop',
          ),
        ],
      );
      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'generic end preserves existing ability to end an owned audition',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          audition: window,
          auditionOwner: 'loop',
          isPlaying: true,
        ),
        act: (bloc) => bloc.add(const VideoEditorAuditionEnded()),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.audition, 'range', isNull)
              .having((s) => s.auditionOwner, 'owner', isNull),
        ],
      );
      test(
        'copy preserves owner except when replacing or clearing audition',
        () {
          const state = VideoEditorMainState(
            audition: window,
            auditionOwner: 'loop',
          );
          expect(state.copyWith(isPlaying: true).auditionOwner, 'loop');
          expect(state.copyWith(audition: window).auditionOwner, isNull);
          expect(state.copyWith(clearAudition: true).auditionOwner, isNull);
          expect(
            state
                .copyWith(audition: window, auditionOwner: 'other')
                .auditionOwner,
            'other',
          );
          expect(
            state,
            isNot(
              const VideoEditorMainState(
                audition: window,
                auditionOwner: 'other',
              ),
            ),
          );
        },
      );
      test('events include ownership in equality', () {
        expect(
          const VideoEditorAuditionStarted(
            start: Duration.zero,
            end: Duration(seconds: 1),
            owner: 'loop',
          ),
          isNot(
            const VideoEditorAuditionStarted(
              start: Duration.zero,
              end: Duration(seconds: 1),
              owner: 'other',
            ),
          ),
        );
        expect(
          const VideoEditorAuditionEnded(owner: 'loop'),
          isNot(const VideoEditorAuditionEnded(owner: 'other')),
        );
      });
    });

    group(VideoEditorAuditionStarted, () {
      const start = Duration(seconds: 3);
      const end = Duration(seconds: 6);

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'seeks to the start of the stretch, then starts paused playback',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          currentPosition: Duration(seconds: 1),
        ),
        act: (bloc) =>
            bloc.add(const VideoEditorAuditionStarted(start: start, end: end)),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.audition, 'audition', (start: start, end: end))
              .having((s) => s.seekPosition, 'seekPosition', start)
              .having((s) => s.seekCounter, 'seekCounter', 1)
              .having((s) => s.playbackToggleCounter, 'toggles', 0)
              .having((s) => s.pausesAfterAudition, 'pausesAfter', isTrue),
          isA<VideoEditorMainState>().having(
            (s) => s.playbackToggleCounter,
            'toggles',
            1,
          ),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'leaves playback inside the stretch where it is',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          isPlaying: true,
          currentPosition: Duration(seconds: 4),
        ),
        act: (bloc) =>
            bloc.add(const VideoEditorAuditionStarted(start: start, end: end)),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.audition, 'audition', (start: start, end: end))
              .having((s) => s.seekCounter, 'seekCounter', 0)
              .having((s) => s.playbackToggleCounter, 'toggles', 0)
              .having((s) => s.pausesAfterAudition, 'pausesAfter', isFalse),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'ignores an empty stretch',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorAuditionStarted(start: end, end: end)),
        expect: () => <VideoEditorMainState>[],
      );
    });

    group('$VideoEditorPositionChanged during an audition', () {
      const audition = (start: Duration(seconds: 3), end: Duration(seconds: 6));

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'sends playback past the end back to the start once until it lands',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          isPlaying: true,
          audition: audition,
          currentPosition: Duration(milliseconds: 5900),
        ),
        act: (bloc) async {
          bloc.add(const VideoEditorPositionChanged(Duration(seconds: 6)));
          await pumpEventQueue();
          bloc.add(const VideoEditorPositionChanged(Duration(seconds: 7)));
          await pumpEventQueue();
          bloc.add(const VideoEditorPositionChanged(Duration(seconds: 3)));
          await pumpEventQueue();
          bloc.add(const VideoEditorPositionChanged(Duration.zero));
        },
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.seekPosition, 'seekPosition', audition.start)
              .having((s) => s.seekCounter, 'seekCounter', 1),
          isA<VideoEditorMainState>()
              .having(
                (s) => s.currentPosition,
                'position',
                const Duration(seconds: 7),
              )
              .having((s) => s.seekCounter, 'seekCounter', 1),
          isA<VideoEditorMainState>()
              .having((s) => s.isAuditionSeekPending, 'pending', isFalse)
              .having((s) => s.seekCounter, 'seekCounter', 1),
          isA<VideoEditorMainState>()
              .having((s) => s.seekPosition, 'seekPosition', audition.start)
              .having((s) => s.seekCounter, 'seekCounter', 2),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'sends playback back again when the player dropped the seek',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          isPlaying: true,
          audition: audition,
          currentPosition: Duration(milliseconds: 5800),
        ),
        act: (bloc) async {
          // The stretch ends where the video does: the seek goes out as the
          // player's loop starts its next lap, and playback comes round from
          // the start of the video instead.
          bloc.add(const VideoEditorPositionChanged(Duration(seconds: 6)));
          await pumpEventQueue();
          bloc.add(
            const VideoEditorPositionChanged(Duration(milliseconds: 965)),
          );
          await pumpEventQueue();
          bloc.add(
            const VideoEditorPositionChanged(Duration(milliseconds: 1009)),
          );
          await pumpEventQueue();
          bloc.add(const VideoEditorPositionChanged(Duration(seconds: 3)));
        },
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.seekPosition, 'seekPosition', audition.start)
              .having((s) => s.seekCounter, 'seekCounter', 1),
          isA<VideoEditorMainState>()
              .having((s) => s.seekPosition, 'seekPosition', audition.start)
              .having((s) => s.seekCounter, 'seekCounter', 2)
              .having((s) => s.isAuditionSeekPending, 'pending', isTrue),
          isA<VideoEditorMainState>()
              .having(
                (s) => s.currentPosition,
                'position',
                const Duration(milliseconds: 1009),
              )
              .having((s) => s.seekCounter, 'seekCounter', 2),
          isA<VideoEditorMainState>()
              .having((s) => s.isAuditionSeekPending, 'pending', isFalse)
              .having((s) => s.seekCounter, 'seekCounter', 2),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'plays a stretch across the loop point through the restart',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          isPlaying: true,
          audition: (start: Duration(seconds: 5), end: Duration(seconds: 1)),
          currentPosition: Duration(milliseconds: 5500),
        ),
        act: (bloc) async {
          // The player's own loop carries playback from the end to the start.
          bloc.add(
            const VideoEditorPositionChanged(Duration(milliseconds: 200)),
          );
          await pumpEventQueue();
          bloc.add(const VideoEditorPositionChanged(Duration(seconds: 1)));
          await pumpEventQueue();
          bloc.add(const VideoEditorPositionChanged(Duration(seconds: 5)));
        },
        expect: () => [
          isA<VideoEditorMainState>()
              .having(
                (s) => s.currentPosition,
                'position',
                const Duration(milliseconds: 200),
              )
              .having((s) => s.seekCounter, 'seekCounter', 0),
          isA<VideoEditorMainState>()
              .having(
                (s) => s.seekPosition,
                'seekPosition',
                const Duration(seconds: 5),
              )
              .having((s) => s.seekCounter, 'seekCounter', 1),
          isA<VideoEditorMainState>()
              .having((s) => s.isAuditionSeekPending, 'pending', isFalse)
              .having((s) => s.seekCounter, 'seekCounter', 1),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'leaves a paused playhead where it is',
        build: buildBloc,
        seed: () => const VideoEditorMainState(audition: audition),
        act: (bloc) =>
            bloc.add(const VideoEditorPositionChanged(Duration(seconds: 1))),
        expect: () => [
          isA<VideoEditorMainState>()
              .having(
                (s) => s.currentPosition,
                'position',
                const Duration(seconds: 1),
              )
              .having((s) => s.seekCounter, 'seekCounter', 0),
        ],
      );
    });

    group(VideoEditorAuditionEnded, () {
      const audition = (start: Duration(seconds: 3), end: Duration(seconds: 6));

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'pauses playback the audition started',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          isPlaying: true,
          audition: audition,
          pausesAfterAudition: true,
        ),
        act: (bloc) => bloc.add(const VideoEditorAuditionEnded()),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.audition, 'audition', isNull)
              .having((s) => s.playbackToggleCounter, 'toggles', 1),
        ],
      );

      blocTest<VideoEditorMainBloc, VideoEditorMainState>(
        'keeps playback running that was running before',
        build: buildBloc,
        seed: () => const VideoEditorMainState(
          isPlaying: true,
          audition: audition,
        ),
        act: (bloc) => bloc.add(const VideoEditorAuditionEnded()),
        expect: () => [
          isA<VideoEditorMainState>()
              .having((s) => s.audition, 'audition', isNull)
              .having((s) => s.playbackToggleCounter, 'toggles', 0),
        ],
      );
    });
  });

  group('$VideoEditorMainState', () {
    test('isSubEditorOpen returns true when openSubEditor is set', () {
      const state = VideoEditorMainState(openSubEditor: SubEditorType.draw);
      expect(state.isSubEditorOpen, isTrue);
    });

    test('isSubEditorOpen returns false when openSubEditor is null', () {
      const state = VideoEditorMainState();
      expect(state.isSubEditorOpen, isFalse);
    });

    test('isVoiceOverPreview is true only for the voice-over sub-editor', () {
      const recorder = VideoEditorMainState(
        openSubEditor: SubEditorType.voiceOver,
      );
      const text = VideoEditorMainState(openSubEditor: SubEditorType.text);
      expect(recorder.isVoiceOverPreview, isTrue);
      expect(text.isVoiceOverPreview, isFalse);
      expect(const VideoEditorMainState().isVoiceOverPreview, isFalse);
    });

    test('isCanvasFullscreen while placing a slide point, recording a '
        'voice-over or editing captions', () {
      const slidePoint = VideoEditorMainState(isPlacingSlidePoint: true);
      const recorder = VideoEditorMainState(
        openSubEditor: SubEditorType.voiceOver,
      );
      const captions = VideoEditorMainState(
        openSubEditor: SubEditorType.captions,
      );
      const draw = VideoEditorMainState(openSubEditor: SubEditorType.draw);
      expect(captions.isCanvasFullscreen, isTrue);
      expect(slidePoint.isCanvasFullscreen, isTrue);
      expect(recorder.isCanvasFullscreen, isTrue);
      expect(draw.isCanvasFullscreen, isFalse);
      expect(const VideoEditorMainState().isCanvasFullscreen, isFalse);
    });

    test('copyWith preserves all fields by default', () {
      const original = VideoEditorMainState(
        canUndo: true,
        canRedo: true,
        openSubEditor: SubEditorType.text,
        isLayerInteractionActive: true,
        isLayerOverRemoveArea: true,
        isPlaying: true,
        isPlayerReady: true,
        isExternalPauseRequested: true,
        playbackRestartCounter: 5,
        playbackToggleCounter: 3,
        seekPosition: Duration(seconds: 7),
        seekCounter: 2,
        currentPosition: Duration(seconds: 4),
        totalDuration: Duration(seconds: 30),
        isVolumeEditMode: true,
        isReordering: true,
      );

      final copy = original.copyWith();

      expect(copy.canUndo, isTrue);
      expect(copy.canRedo, isTrue);
      expect(copy.openSubEditor, SubEditorType.text);
      expect(copy.isLayerInteractionActive, isTrue);
      expect(copy.isLayerOverRemoveArea, isTrue);
      expect(copy.isPlaying, isTrue);
      expect(copy.isPlayerReady, isTrue);
      expect(copy.isExternalPauseRequested, isTrue);
      expect(copy.playbackRestartCounter, equals(5));
      expect(copy.playbackToggleCounter, equals(3));
      expect(copy.seekPosition, equals(const Duration(seconds: 7)));
      expect(copy.seekCounter, equals(2));
      expect(copy.currentPosition, equals(const Duration(seconds: 4)));
      expect(copy.totalDuration, equals(const Duration(seconds: 30)));
      expect(copy.isVolumeEditMode, isTrue);
      expect(copy.isReordering, isTrue);
    });

    test('copyWith with clearOpenSubEditor sets openSubEditor to null', () {
      const original = VideoEditorMainState(
        openSubEditor: SubEditorType.filter,
      );

      final copy = original.copyWith(clearOpenSubEditor: true);

      expect(copy.openSubEditor, isNull);
    });

    test('supports value equality', () {
      const state1 = VideoEditorMainState(canUndo: true);
      const state2 = VideoEditorMainState(canUndo: true);
      expect(state1, equals(state2));
    });

    test('different states are not equal', () {
      const state1 = VideoEditorMainState(canUndo: true);
      const state2 = VideoEditorMainState(canRedo: true);
      expect(state1, isNot(equals(state2)));
    });
  });

  group('timeline', () {
    late _MockEditorViewRepository viewRepository;

    setUp(() {
      viewRepository = _MockEditorViewRepository();
      when(() => viewRepository.wasTimelineOpen).thenReturn(false);
      when(
        () => viewRepository.saveTimelineOpen(isOpen: any(named: 'isOpen')),
      ).thenAnswer((_) async {});
    });

    VideoEditorMainBloc build() => VideoEditorMainBloc(
      startWithQuickTools: true,
      viewRepository: viewRepository,
    );

    test('opens with the start view when that was used last', () async {
      final bloc = build();
      addTearDown(bloc.close);

      expect(bloc.state.isQuickEdit, isTrue);
    });

    test('opens right away when it was open last', () async {
      when(() => viewRepository.wasTimelineOpen).thenReturn(true);
      final bloc = build();
      addTearDown(bloc.close);

      expect(bloc.state.isQuickEdit, isFalse);
    });

    blocTest<VideoEditorMainBloc, VideoEditorMainState>(
      'remembers that it was opened and closed',
      build: build,
      act: (bloc) async {
        bloc.add(const VideoEditorTimelineOpened());
        await pumpEventQueue();
        bloc.add(const VideoEditorTimelineClosed());
      },
      verify: (_) => verifyInOrder([
        () => viewRepository.saveTimelineOpen(isOpen: true),
        () => viewRepository.saveTimelineOpen(isOpen: false),
      ]),
    );

    blocTest<VideoEditorMainBloc, VideoEditorMainState>(
      'still opens when that cannot be remembered',
      setUp: () => when(
        () => viewRepository.saveTimelineOpen(isOpen: true),
      ).thenThrow(Exception('disk full')),
      build: build,
      act: (bloc) => bloc.add(const VideoEditorTimelineOpened()),
      expect: () => const [VideoEditorMainState()],
      errors: () => [isA<Exception>()],
    );

    blocTest<VideoEditorMainBloc, VideoEditorMainState>(
      'closing it ends its modes and returns to the start view',
      build: VideoEditorMainBloc.new,
      seed: () => const VideoEditorMainState(isVolumeEditMode: true),
      act: (bloc) => bloc.add(const VideoEditorTimelineClosed()),
      expect: () => const [VideoEditorMainState(isQuickEdit: true)],
    );
  });

  group('$VideoEditorMainEvent equality', () {
    test('$VideoEditorMainCapabilitiesChanged with same props are equal', () {
      const event1 = VideoEditorMainCapabilitiesChanged(
        canUndo: true,
        canRedo: false,
      );
      const event2 = VideoEditorMainCapabilitiesChanged(
        canUndo: true,
        canRedo: false,
      );
      expect(event1, equals(event2));
    });

    test('$VideoEditorMainCapabilitiesChanged with different props '
        'are not equal', () {
      const event1 = VideoEditorMainCapabilitiesChanged(
        canUndo: true,
        canRedo: false,
      );
      const event2 = VideoEditorMainCapabilitiesChanged(
        canUndo: false,
        canRedo: true,
      );
      expect(event1, isNot(equals(event2)));
    });

    test('$VideoEditorLayerInteractionStarted events are equal', () {
      const event1 = VideoEditorLayerInteractionStarted();
      const event2 = VideoEditorLayerInteractionStarted();
      expect(event1, equals(event2));
    });

    test('$VideoEditorLayerInteractionEnded events are equal', () {
      const event1 = VideoEditorLayerInteractionEnded();
      const event2 = VideoEditorLayerInteractionEnded();
      expect(event1, equals(event2));
    });

    test(
      '$VideoEditorLayerOverRemoveAreaChanged with same isOver are equal',
      () {
        const event1 = VideoEditorLayerOverRemoveAreaChanged(isOver: true);
        const event2 = VideoEditorLayerOverRemoveAreaChanged(isOver: true);
        expect(event1, equals(event2));
      },
    );

    test('$VideoEditorLayerOverRemoveAreaChanged with different isOver '
        'are not equal', () {
      const event1 = VideoEditorLayerOverRemoveAreaChanged(isOver: true);
      const event2 = VideoEditorLayerOverRemoveAreaChanged(isOver: false);
      expect(event1, isNot(equals(event2)));
    });

    test('$VideoEditorMainOpenSubEditor with same type are equal', () {
      const event1 = VideoEditorMainOpenSubEditor(SubEditorType.text);
      const event2 = VideoEditorMainOpenSubEditor(SubEditorType.text);
      expect(event1, equals(event2));
    });

    test(
      '$VideoEditorMainOpenSubEditor with different types are not equal',
      () {
        const event1 = VideoEditorMainOpenSubEditor(SubEditorType.text);
        const event2 = VideoEditorMainOpenSubEditor(SubEditorType.draw);
        expect(event1, isNot(equals(event2)));
      },
    );

    test('$VideoEditorMainSubEditorClosed events are equal', () {
      const event1 = VideoEditorMainSubEditorClosed();
      const event2 = VideoEditorMainSubEditorClosed();
      expect(event1, equals(event2));
    });

    test('$VideoEditorPlaybackChanged with same isPlaying are equal', () {
      const event1 = VideoEditorPlaybackChanged(isPlaying: true);
      const event2 = VideoEditorPlaybackChanged(isPlaying: true);
      expect(event1, equals(event2));
    });

    test(
      '$VideoEditorPlaybackChanged with different isPlaying are not equal',
      () {
        const event1 = VideoEditorPlaybackChanged(isPlaying: true);
        const event2 = VideoEditorPlaybackChanged(isPlaying: false);
        expect(event1, isNot(equals(event2)));
      },
    );

    test('$VideoEditorPlayerReady events are equal', () {
      const event1 = VideoEditorPlayerReady();
      const event2 = VideoEditorPlayerReady();
      expect(event1, equals(event2));
    });

    test('$VideoEditorExternalPauseRequested with same isPaused are equal', () {
      const event1 = VideoEditorExternalPauseRequested(isPaused: true);
      const event2 = VideoEditorExternalPauseRequested(isPaused: true);
      expect(event1, equals(event2));
    });

    test('$VideoEditorExternalPauseRequested with different isPaused '
        'are not equal', () {
      const event1 = VideoEditorExternalPauseRequested(isPaused: true);
      const event2 = VideoEditorExternalPauseRequested(isPaused: false);
      expect(event1, isNot(equals(event2)));
    });

    test('$VideoEditorPlaybackRestartRequested events are equal', () {
      const event1 = VideoEditorPlaybackRestartRequested();
      const event2 = VideoEditorPlaybackRestartRequested();
      expect(event1, equals(event2));
    });

    test('$VideoEditorPlaybackToggleRequested events are equal', () {
      const event1 = VideoEditorPlaybackToggleRequested();
      const event2 = VideoEditorPlaybackToggleRequested();
      expect(event1, equals(event2));
    });

    test('$VideoEditorSeekRequested with same position are equal', () {
      const event1 = VideoEditorSeekRequested(Duration(seconds: 5));
      const event2 = VideoEditorSeekRequested(Duration(seconds: 5));
      expect(event1, equals(event2));
    });

    test('$VideoEditorSeekRequested with different positions '
        'are not equal', () {
      const event1 = VideoEditorSeekRequested(Duration(seconds: 5));
      const event2 = VideoEditorSeekRequested(Duration(seconds: 10));
      expect(event1, isNot(equals(event2)));
    });

    test('$VideoEditorPositionChanged with same position are equal', () {
      const event1 = VideoEditorPositionChanged(Duration(seconds: 3));
      const event2 = VideoEditorPositionChanged(Duration(seconds: 3));
      expect(event1, equals(event2));
    });

    test('$VideoEditorPositionChanged with different positions '
        'are not equal', () {
      const event1 = VideoEditorPositionChanged(Duration(seconds: 3));
      const event2 = VideoEditorPositionChanged(Duration(seconds: 7));
      expect(event1, isNot(equals(event2)));
    });

    test('$VideoEditorDurationChanged with same duration are equal', () {
      const event1 = VideoEditorDurationChanged(Duration(seconds: 30));
      const event2 = VideoEditorDurationChanged(Duration(seconds: 30));
      expect(event1, equals(event2));
    });

    test('$VideoEditorDurationChanged with different durations '
        'are not equal', () {
      const event1 = VideoEditorDurationChanged(Duration(seconds: 30));
      const event2 = VideoEditorDurationChanged(Duration(seconds: 60));
      expect(event1, isNot(equals(event2)));
    });

    test('$VideoEditorVolumeEditModeToggled events are equal', () {
      const event1 = VideoEditorVolumeEditModeToggled();
      const event2 = VideoEditorVolumeEditModeToggled();
      expect(event1, equals(event2));
    });

    test('$VideoEditorReorderingChanged with same value are equal', () {
      const event1 = VideoEditorReorderingChanged(isReordering: true);
      const event2 = VideoEditorReorderingChanged(isReordering: true);
      expect(event1, equals(event2));
    });

    test('$VideoEditorReorderingChanged with different values '
        'are not equal', () {
      const event1 = VideoEditorReorderingChanged(isReordering: true);
      const event2 = VideoEditorReorderingChanged(isReordering: false);
      expect(event1, isNot(equals(event2)));
    });
  });
}
