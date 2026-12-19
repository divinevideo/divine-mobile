// ABOUTME: Tests for VideoEditorDrawBloc - tool selection, color selection, capabilities.
// ABOUTME: Covers initial state, draw events, and state transitions.

import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/utils/editor_draw_brushes.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ClipTransition, ClipTransitionType, EditorVideo;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const second = Duration(seconds: 1);
  const fiveSeconds = Duration(seconds: 5);
  const DrawFrameSettings on = (
    enabled: true,
    frameLength: .three,
    onionSkinFrames: 2,
  );

  DivineVideoClip clip(
    String id,
    Duration duration, {
    ClipTransition? transition,
  }) => DivineVideoClip(
    id: id,
    video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
    duration: duration,
    recordedAt: DateTime(2026),
    targetAspectRatio: model.AspectRatio.vertical,
    originalAspectRatio: 9 / 16,
    transition: transition,
  );

  final fiveSecondTimeline = DrawFrameTimeline.fromClips([
    clip('a', fiveSeconds),
  ]);
  // 500 ms long, the default.
  const halfSecondDissolve = ClipTransition(type: ClipTransitionType.dissolve);

  group('VideoEditorDrawBloc', () {
    VideoEditorDrawBloc buildBloc() {
      return VideoEditorDrawBloc();
    }

    test('initial state has correct default values', () async {
      final bloc = buildBloc();
      expect(bloc.state.canUndo, isFalse);
      expect(bloc.state.canRedo, isFalse);
      expect(bloc.state.selectedTool, DrawToolType.pencil);
      expect(bloc.state.strokeWidth, DrawToolType.pencil.config.strokeWidth);
      expect(bloc.state.opacity, 1.0);
      expect(bloc.state.selectedColor, VideoEditorConstants.drawDefaultColor);
      expect(bloc.state.mode, PaintMode.freeStyle);
      await bloc.close();
    });

    group('VideoEditorDrawCapabilitiesChanged', () {
      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'emits state with updated canUndo and canRedo',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoEditorDrawCapabilitiesChanged(
            canUndo: true,
            canRedo: false,
          ),
        ),
        expect: () => [
          isA<VideoEditorDrawState>()
              .having((s) => s.canUndo, 'canUndo', isTrue)
              .having((s) => s.canRedo, 'canRedo', isFalse),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'updates both canUndo and canRedo to true',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoEditorDrawCapabilitiesChanged(
            canUndo: true,
            canRedo: true,
          ),
        ),
        expect: () => [
          isA<VideoEditorDrawState>()
              .having((s) => s.canUndo, 'canUndo', isTrue)
              .having((s) => s.canRedo, 'canRedo', isTrue),
        ],
      );
    });

    group('VideoEditorDrawColorSelected', () {
      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'emits state with new color when color is selected',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorDrawColorSelected(Colors.red)),
        expect: () => [
          isA<VideoEditorDrawState>().having(
            (s) => s.selectedColor,
            'selectedColor',
            Colors.red,
          ),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'updates color while preserving other state values',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(
          selectedTool: DrawToolType.marker,
          strokeWidths: {DrawToolType.marker: 20.0},
          opacity: 0.7,
        ),
        act: (bloc) =>
            bloc.add(const VideoEditorDrawColorSelected(Colors.blue)),
        expect: () => [
          isA<VideoEditorDrawState>()
              .having((s) => s.selectedColor, 'selectedColor', Colors.blue)
              .having(
                (s) => s.selectedTool,
                'selectedTool',
                DrawToolType.marker,
              )
              .having((s) => s.strokeWidth, 'strokeWidth', 20.0)
              .having((s) => s.opacity, 'opacity', 0.7),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'can select multiple colors in sequence',
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const VideoEditorDrawColorSelected(Colors.red))
            ..add(const VideoEditorDrawColorSelected(Colors.green))
            ..add(const VideoEditorDrawColorSelected(Colors.blue));
        },
        expect: () => [
          isA<VideoEditorDrawState>().having(
            (s) => s.selectedColor,
            'selectedColor',
            Colors.red,
          ),
          isA<VideoEditorDrawState>().having(
            (s) => s.selectedColor,
            'selectedColor',
            Colors.green,
          ),
          isA<VideoEditorDrawState>().having(
            (s) => s.selectedColor,
            'selectedColor',
            Colors.blue,
          ),
        ],
      );
    });

    group('VideoEditorDrawCensorIntensityChanged', () {
      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'sets the intensity of the selected censor tool only',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(
          selectedTool: DrawToolType.pixelate,
          mode: PaintMode.pixelate,
        ),
        act: (bloc) =>
            bloc.add(const VideoEditorDrawCensorIntensityChanged(0.8)),
        expect: () => [
          isA<VideoEditorDrawState>()
              .having((s) => s.pixelateIntensity, 'pixelateIntensity', 0.8)
              .having(
                (s) => s.blurIntensity,
                'blurIntensity',
                VideoEditorConstants.censorDefaultIntensity,
              ),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'ignores an intensity while drawing',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorDrawCensorIntensityChanged(0.8)),
        expect: () => const <VideoEditorDrawState>[],
      );
    });

    group('VideoEditorDrawBrushSizeChanged', () {
      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'sets the stroke width of the selected drawing tool only',
        build: buildBloc,
        seed: () =>
            const VideoEditorDrawState(selectedTool: DrawToolType.marker),
        act: (bloc) => bloc.add(const VideoEditorDrawBrushSizeChanged(1)),
        expect: () => [
          isA<VideoEditorDrawState>()
              .having(
                (s) => s.strokeWidth,
                'strokeWidth',
                VideoEditorConstants.drawMaxStrokeWidth,
              )
              .having((s) => s.brushSize, 'brushSize', 1.0)
              .having(
                (s) => s.strokeWidthOf(DrawToolType.pencil),
                'pencil strokeWidth',
                DrawToolType.pencil.config.strokeWidth,
              ),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'ignores a brush size while hiding areas',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(selectedTool: DrawToolType.blur),
        act: (bloc) => bloc.add(const VideoEditorDrawBrushSizeChanged(1)),
        expect: () => const <VideoEditorDrawState>[],
      );
    });

    group('VideoEditorDrawToolSelected', () {
      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'draws with the stroke width last set for that tool',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(
          selectedTool: DrawToolType.marker,
          strokeWidths: {DrawToolType.pencil: 20.0},
        ),
        act: (bloc) =>
            bloc.add(const VideoEditorDrawToolSelected(DrawToolType.pencil)),
        expect: () => [
          isA<VideoEditorDrawState>()
              .having(
                (s) => s.selectedTool,
                'selectedTool',
                DrawToolType.pencil,
              )
              .having((s) => s.strokeWidth, 'strokeWidth', 20.0),
        ],
      );
    });

    group('VideoEditorDrawOpened', () {
      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'opens to hide an area with the blur tool',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorDrawOpened(censor: true)),
        expect: () => [
          isA<VideoEditorDrawState>()
              .having((s) => s.selectedTool, 'selectedTool', DrawToolType.blur)
              .having((s) => s.mode, 'mode', PaintMode.blur)
              .having((s) => s.isCensorMode, 'isCensorMode', isTrue),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'keeps the last hide tool when it opens to hide again',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(
          selectedTool: DrawToolType.pixelate,
          mode: PaintMode.pixelate,
        ),
        act: (bloc) => bloc.add(const VideoEditorDrawOpened(censor: true)),
        expect: () => const <VideoEditorDrawState>[],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'opens to draw with the pencil after hiding an area',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(
          selectedTool: DrawToolType.pixelate,
          mode: PaintMode.pixelate,
        ),
        act: (bloc) => bloc.add(const VideoEditorDrawOpened(censor: false)),
        expect: () => [
          isA<VideoEditorDrawState>()
              .having(
                (s) => s.selectedTool,
                'selectedTool',
                DrawToolType.pencil,
              )
              .having((s) => s.mode, 'mode', PaintMode.freeStyle),
        ],
      );
    });

    group('VideoEditorDrawFrameSettingsChanged', () {
      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'turns frame-by-frame drawing on at the frame of the playhead',
        build: buildBloc,
        act: (bloc) => bloc.add(
          VideoEditorDrawFrameSettingsChanged(
            on,
            playhead: const Duration(milliseconds: 1010),
            timeline: fiveSecondTimeline,
          ),
        ),
        expect: () => [
          const VideoEditorDrawState(
            frameMode: true,
            frameLength: .three,
            onionSkinFrames: 2,
            frameIndex: 30,
          ),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'keeps the frame when only the settings change',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(frameMode: true, frameIndex: 40),
        act: (bloc) => bloc.add(
          VideoEditorDrawFrameSettingsChanged(
            on,
            playhead: second,
            timeline: fiveSecondTimeline,
          ),
        ),
        expect: () => [
          const VideoEditorDrawState(
            frameMode: true,
            frameLength: .three,
            onionSkinFrames: 2,
            frameIndex: 40,
          ),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'turns frame-by-frame drawing off',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(frameMode: true, frameIndex: 40),
        act: (bloc) => bloc.add(
          VideoEditorDrawFrameSettingsChanged(
            (
              enabled: false,
              frameLength: on.frameLength,
              onionSkinFrames: on.onionSkinFrames,
            ),
            playhead: second,
            timeline: fiveSecondTimeline,
          ),
        ),
        expect: () => [
          const VideoEditorDrawState(
            frameLength: .three,
            onionSkinFrames: 2,
            frameIndex: 40,
          ),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'ignores a number of previous frames the sheet does not offer',
        build: buildBloc,
        act: (bloc) => bloc.add(
          VideoEditorDrawFrameSettingsChanged(
            (enabled: true, frameLength: .one, onionSkinFrames: 7),
            playhead: second,
            timeline: fiveSecondTimeline,
          ),
        ),
        expect: () => <VideoEditorDrawState>[],
      );
    });

    group('VideoEditorDrawFrameStepped', () {
      const drawing = VideoEditorDrawState(
        frameMode: true,
        frameLength: .three,
        frameIndex: 30,
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'moves on by one frame, whatever the frame length',
        build: buildBloc,
        seed: () => drawing,
        act: (bloc) => bloc.add(
          VideoEditorDrawFrameStepped(
            forward: true,
            timeline: fiveSecondTimeline,
          ),
        ),
        expect: () => [drawing.copyWith(frameIndex: 31)],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'moves back by one frame, whatever the frame length',
        build: buildBloc,
        seed: () => drawing,
        act: (bloc) => bloc.add(
          VideoEditorDrawFrameStepped(
            forward: false,
            timeline: fiveSecondTimeline,
          ),
        ),
        expect: () => [drawing.copyWith(frameIndex: 29)],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'stays on the first frame',
        build: buildBloc,
        seed: () => drawing.copyWith(frameIndex: 0),
        act: (bloc) => bloc.add(
          VideoEditorDrawFrameStepped(
            forward: false,
            timeline: fiveSecondTimeline,
          ),
        ),
        expect: () => <VideoEditorDrawState>[],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'does not move while frame-by-frame drawing is off',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(frameIndex: 30),
        act: (bloc) => bloc.add(
          VideoEditorDrawFrameStepped(
            forward: true,
            timeline: fiveSecondTimeline,
          ),
        ),
        expect: () => <VideoEditorDrawState>[],
      );
    });

    group('VideoEditorDrawReset', () {
      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'clears undo and redo, goes on from the frame of the playhead and '
        'counts the visit',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(
          canUndo: true,
          canRedo: true,
          frameMode: true,
          frameIndex: 12,
          openCount: 2,
        ),
        act: (bloc) => bloc.add(
          VideoEditorDrawReset(
            playhead: const Duration(seconds: 2),
            timeline: fiveSecondTimeline,
          ),
        ),
        expect: () => [
          const VideoEditorDrawState(
            frameMode: true,
            frameIndex: 60,
            openCount: 3,
          ),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'counts the frame of the export inside a dissolve',
        build: buildBloc,
        act: (bloc) => bloc.add(
          VideoEditorDrawReset(
            playhead: const Duration(milliseconds: 1500),
            timeline: DrawFrameTimeline.fromClips([
              clip('a', second, transition: halfSecondDissolve),
              clip('b', second),
            ]),
          ),
        ),
        // The dissolve plays the editor's 0.5 to 1.5 s in the export's 0.5
        // to 1 s.
        expect: () => [
          const VideoEditorDrawState(frameIndex: 30, openCount: 1),
        ],
      );

      blocTest<VideoEditorDrawBloc, VideoEditorDrawState>(
        'starts on the first frame without a timeline',
        build: buildBloc,
        seed: () => const VideoEditorDrawState(frameIndex: 12),
        act: (bloc) => bloc.add(const VideoEditorDrawReset(playhead: second)),
        expect: () => [const VideoEditorDrawState(openCount: 1)],
      );
    });
  });

  group('VideoEditorDrawState', () {
    test('supports value equality', () {
      const state1 = VideoEditorDrawState();
      const state2 = VideoEditorDrawState();
      expect(state1, equals(state2));
    });

    test('different canUndo values are not equal', () {
      const state1 = VideoEditorDrawState(canUndo: true);
      const state2 = VideoEditorDrawState();
      expect(state1, isNot(equals(state2)));
    });

    test('different canRedo values are not equal', () {
      const state1 = VideoEditorDrawState(canRedo: true);
      const state2 = VideoEditorDrawState();
      expect(state1, isNot(equals(state2)));
    });

    test('different selectedTool values are not equal', () {
      const state1 = VideoEditorDrawState();
      const state2 = VideoEditorDrawState(selectedTool: DrawToolType.marker);
      expect(state1, isNot(equals(state2)));
    });

    test('different strokeWidths values are not equal', () {
      const state1 = VideoEditorDrawState(
        strokeWidths: {DrawToolType.pencil: 6.0},
      );
      const state2 = VideoEditorDrawState(
        strokeWidths: {DrawToolType.pencil: 12.0},
      );
      expect(state1, isNot(equals(state2)));
    });

    test('different opacity values are not equal', () {
      const state1 = VideoEditorDrawState();
      const state2 = VideoEditorDrawState(opacity: 0.7);
      expect(state1, isNot(equals(state2)));
    });

    test('different selectedColor values are not equal', () {
      const state1 = VideoEditorDrawState(selectedColor: Colors.red);
      const state2 = VideoEditorDrawState(selectedColor: Colors.blue);
      expect(state1, isNot(equals(state2)));
    });

    test('different mode values are not equal', () {
      const state1 = VideoEditorDrawState();
      const state2 = VideoEditorDrawState(mode: PaintMode.arrow);
      expect(state1, isNot(equals(state2)));
    });

    test(
      'copyWith creates copy with same values when no arguments provided',
      () {
        const original = VideoEditorDrawState(
          canUndo: true,
          canRedo: true,
          selectedTool: DrawToolType.marker,
          strokeWidths: {DrawToolType.marker: 20.0},
          opacity: 0.7,
          selectedColor: Colors.red,
          mode: PaintMode.arrow,
        );
        final copy = original.copyWith();
        expect(copy, equals(original));
      },
    );

    test('copyWith updates canUndo', () {
      const original = VideoEditorDrawState();
      final copy = original.copyWith(canUndo: true);
      expect(copy.canUndo, isTrue);
      expect(original.canUndo, isFalse);
    });

    test('copyWith updates canRedo', () {
      const original = VideoEditorDrawState();
      final copy = original.copyWith(canRedo: true);
      expect(copy.canRedo, isTrue);
      expect(original.canRedo, isFalse);
    });

    test('copyWith updates selectedTool', () {
      const original = VideoEditorDrawState();
      final copy = original.copyWith(selectedTool: DrawToolType.eraser);
      expect(copy.selectedTool, DrawToolType.eraser);
      expect(original.selectedTool, DrawToolType.pencil);
    });

    test('copyWith updates strokeWidths', () {
      const original = VideoEditorDrawState();
      final copy = original.copyWith(
        strokeWidths: {DrawToolType.pencil: 16.0},
      );
      expect(copy.strokeWidth, 16.0);
      expect(original.strokeWidth, DrawToolType.pencil.config.strokeWidth);
    });

    test('copyWith updates opacity', () {
      const original = VideoEditorDrawState();
      final copy = original.copyWith(opacity: 0.5);
      expect(copy.opacity, 0.5);
      expect(original.opacity, 1.0);
    });

    test('copyWith updates selectedColor', () {
      const original = VideoEditorDrawState(selectedColor: Colors.white);
      final copy = original.copyWith(selectedColor: Colors.black);
      expect(copy.selectedColor, Colors.black);
      expect(original.selectedColor, Colors.white);
    });

    test('copyWith updates mode', () {
      const original = VideoEditorDrawState();
      final copy = original.copyWith(mode: PaintMode.eraser);
      expect(copy.mode, PaintMode.eraser);
      expect(original.mode, PaintMode.freeStyle);
    });

    test('copyWith can update multiple values at once', () {
      const original = VideoEditorDrawState();
      final copy = original.copyWith(
        canUndo: true,
        canRedo: true,
        selectedTool: DrawToolType.neon,
        strokeWidths: {DrawToolType.neon: 10.0},
        opacity: 0.8,
        selectedColor: Colors.green,
        mode: PaintMode.arrow,
      );
      expect(copy.canUndo, isTrue);
      expect(copy.canRedo, isTrue);
      expect(copy.selectedTool, DrawToolType.neon);
      expect(copy.strokeWidth, 10.0);
      expect(copy.opacity, 0.8);
      expect(copy.selectedColor, Colors.green);
      expect(copy.mode, PaintMode.arrow);
    });

    test('props contains all properties', () {
      const state = VideoEditorDrawState(
        canUndo: true,
        canRedo: true,
        selectedTool: DrawToolType.marker,
        strokeWidths: {DrawToolType.marker: 20.0},
        opacity: 0.7,
        selectedColor: Colors.red,
        mode: PaintMode.arrow,
        blurIntensity: 0.2,
        pixelateIntensity: 0.9,
        frameMode: true,
        frameLength: .three,
        onionSkinFrames: 2,
        frameIndex: 9,
        openCount: 4,
      );
      expect(state.props, [
        true, // canUndo
        true, // canRedo
        DrawToolType.marker,
        {DrawToolType.marker: 20.0}, // strokeWidths
        0.7, // opacity
        Colors.red,
        PaintMode.arrow,
        0.2, // blurIntensity
        0.9, // pixelateIntensity
        true, // frameMode
        DrawFrameLength.three,
        2, // onionSkinFrames
        9, // frameIndex
        4, // openCount
      ]);
    });
  });

  group('drawVideoFrameAt', () {
    test('counts the frame a position falls in', () {
      expect(drawVideoFrameAt(Duration.zero), 0);
      expect(drawVideoFrameAt(second), 30);
      expect(drawVideoFrameAt(const Duration(milliseconds: 1050)), 31);
    });

    test('counts a frame from its start on, never before it', () {
      final start = drawVideoFrameStart(80);

      expect(drawVideoFrameAt(start), 80);
      expect(drawVideoFrameAt(start - const Duration(microseconds: 1)), 79);
      expect(drawVideoFrameAt(drawVideoFrameStart(1)), 1);
    });
  });

  group('drawVideoFrameCount', () {
    test('counts the frames of the video', () {
      expect(drawVideoFrameCount(fiveSeconds), 150);
    });

    test('counts a part frame at the end', () {
      expect(drawVideoFrameCount(const Duration(milliseconds: 5010)), 151);
    });

    test('counts one frame for an empty video', () {
      expect(drawVideoFrameCount(Duration.zero), 1);
    });
  });

  group('drawVideoFrameStart', () {
    test('starts each frame a thirtieth of a second after the one before', () {
      expect(drawVideoFrameStart(1), const Duration(microseconds: 33333));
      expect(drawVideoFrameStart(30), second);
    });

    test('starts each frame where the export samples it', () {
      // The export samples frame n at n / 30 s, cut down to the microsecond.
      expect(drawVideoFrameStart(2), const Duration(microseconds: 66666));
      for (var frame = 0; frame < 150; frame++) {
        final sample = Duration(microseconds: frame * 1000000 ~/ 30);
        final window = drawFrameWindowOf(frame, .one, fiveSeconds);

        expect(sample, greaterThanOrEqualTo(window.start), reason: '$frame');
        expect(sample, lessThan(window.end!), reason: '$frame');
      }
    });
  });

  group('drawVideoFrameIndexAt', () {
    test('takes the last frame at the end of the video', () {
      expect(drawVideoFrameIndexAt(fiveSeconds, fiveSeconds), 149);
    });
  });

  group('drawFramePlayhead', () {
    test('sits just before the next frame starts', () {
      expect(
        drawFramePlayhead(30, fiveSeconds),
        drawVideoFrameStart(31) - const Duration(microseconds: 1),
      );
    });

    test('stays within the frame it shows', () {
      final playhead = drawFramePlayhead(30, fiveSeconds);

      expect(drawVideoFrameAt(playhead), 30);
    });

    test('stays within a video that ends inside the last frame', () {
      const videoDuration = Duration(milliseconds: 4990);

      expect(
        drawFramePlayhead(149, videoDuration),
        videoDuration - const Duration(microseconds: 1),
      );
    });
  });

  group('drawFrameWindowOf', () {
    test('lasts the frame length from the start of the frame', () {
      expect(drawFrameWindowOf(30, .three, fiveSeconds), (
        start: second,
        end: const Duration(milliseconds: 1100),
      ));
    });

    test('ends with the video', () {
      expect(drawFrameWindowOf(149, .three, fiveSeconds), (
        start: drawVideoFrameStart(149),
        end: fiveSeconds,
      ));
    });

    test('lasts to the end of the video from the frame it is drawn on', () {
      expect(drawFrameWindowOf(86, .toEnd, fiveSeconds), (
        start: drawVideoFrameStart(86),
        end: null,
      ));
    });
  });

  group('drawFrameStep', () {
    int? step(int index, {bool forward = true}) => drawFrameStep(
      index: index,
      videoDuration: fiveSeconds,
      forward: forward,
    );

    test('moves on by one frame', () {
      expect(step(30), 31);
    });

    test('moves back by one frame', () {
      expect(step(30, forward: false), 29);
    });

    test('has nowhere to go past the first or the last frame', () {
      expect(step(0, forward: false), isNull);
      expect(step(149), isNull);
    });
  });

  group('drawOnionSkinReach', () {
    // Measured from the start of frame 30, the frame drawn on.
    Duration distanceTo(int drawnOn, DrawFrameLength length) =>
        drawVideoFrameStart(30) -
        drawFrameWindowOf(drawnOn, length, fiveSeconds).end!;

    test('reaches the drawings on screen in the frames before', () {
      // Drawn on frame 25 and three frames long, it is last on screen on
      // frame 27, three frames before 30.
      expect(distanceTo(25, .three), lessThanOrEqualTo(drawOnionSkinReach(3)));
      expect(distanceTo(29, .one), lessThanOrEqualTo(drawOnionSkinReach(1)));
    });

    test('leaves out the drawings that left the screen before them', () {
      expect(distanceTo(24, .three), greaterThan(drawOnionSkinReach(3)));
      expect(distanceTo(28, .one), greaterThan(drawOnionSkinReach(1)));
    });

    test('reaches nowhere for no frames', () {
      expect(drawOnionSkinReach(0), Duration.zero);
    });
  });

  group(DrawFrameTimeline, () {
    // Two one-second clips with a 500 ms dissolve: the export plays the
    // editor's 0.5 to 1.5 s in its 0.5 to 1 s, so it lasts 1.5 s.
    final dissolve = DrawFrameTimeline.fromClips([
      clip('a', second, transition: halfSecondDissolve),
      clip('b', second),
    ]);
    final frames = List.generate(dissolve.frameCount, (i) => i);

    test('counts the frames of the export, not of the editor timeline', () {
      expect(fiveSecondTimeline.frameCount, 150);
      expect(dissolve.frameCount, 45);
    });

    test('counts the frames of a 60s session past a single video', () {
      final twentySeconds = [clip('a', const Duration(seconds: 20))];

      expect(DrawFrameTimeline.fromClips(twentySeconds).frameCount, 189);
      expect(
        DrawFrameTimeline.fromClips(
          twentySeconds,
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        ).frameCount,
        600,
      );
    });

    test('lays frames out as the helpers do without a transition', () {
      for (final index in [0, 1, 29, 149]) {
        expect(
          fiveSecondTimeline.windowOf(index, .two),
          drawFrameWindowOf(index, .two, fiveSeconds),
        );
        expect(
          fiveSecondTimeline.playheadOf(index),
          drawFramePlayhead(index, fiveSeconds),
        );
      }
    });

    test('gives every one-frame drawing in a dissolve an exported frame', () {
      // Frame 16 of the export runs from 533,333 µs: the editor's
      // 566,666 µs, with the editor running at twice the export's speed.
      expect(dissolve.windowOf(16, .one), (
        start: const Duration(microseconds: 566666),
        end: const Duration(microseconds: 633332),
      ));
      for (final index in frames) {
        final window = dissolve.windowOf(index, .one);
        expect(
          dissolve.map.editorToOutput(window.start),
          drawVideoFrameStart(index),
          reason: 'frame $index starts where the export samples it',
        );
        if (index < frames.last) {
          expect(window.end, dissolve.windowOf(index + 1, .one).start);
        }
      }
    });

    test('finds the frame a playhead it moved to is on', () {
      expect(
        [
          for (final index in frames)
            dissolve.frameIndexAt(dissolve.playheadOf(index)),
        ],
        frames,
      );
    });

    test('reaches the drawings of the frames before inside a dissolve', () {
      // Measured from the start of frame 20, inside the dissolve.
      Duration distanceTo(int drawnOn) =>
          dissolve.windowOf(20, .one).start -
          dissolve.windowOf(drawnOn, .one).end!;

      expect(
        distanceTo(19),
        lessThanOrEqualTo(dissolve.onionSkinReachOf(20, 1)),
      );
      expect(distanceTo(18), greaterThan(dissolve.onionSkinReachOf(20, 1)));
      expect(
        distanceTo(18),
        lessThanOrEqualTo(dissolve.onionSkinReachOf(20, 2)),
      );
      expect(dissolve.onionSkinReachOf(20, 0), Duration.zero);
    });
  });

  group('VideoEditorDrawState frameSettings', () {
    test('carries the animation settings', () {
      const state = VideoEditorDrawState(
        frameMode: true,
        frameLength: .toEnd,
        onionSkinFrames: 3,
      );

      expect(state.frameSettings, (
        enabled: true,
        frameLength: DrawFrameLength.toEnd,
        onionSkinFrames: 3,
      ));
    });
  });

  group('DrawToolType', () {
    test(
      'drawingTools lists every tool that draws, once, and no hide tool',
      () {
        expect(
          DrawToolType.drawingTools,
          hasLength(DrawToolType.values.length - 2),
        );
        expect(
          DrawToolType.drawingTools.toSet(),
          DrawToolType.values.where((tool) => !tool.isCensor).toSet(),
        );
      },
    );

    test('the brushes draw in the modes the editor has builders for', () {
      for (final (tool, mode) in [
        (DrawToolType.neon, EditorDrawBrushes.neon),
        (DrawToolType.rainbow, EditorDrawBrushes.rainbow),
        (DrawToolType.calligraphy, EditorDrawBrushes.calligraphy),
      ]) {
        expect(tool.config.mode, mode, reason: tool.name);
        expect(EditorDrawBrushes.pathBuilders, contains(mode));
        expect(EditorDrawBrushes.freeStyleModes, contains(mode));
      }
    });
  });

  group('drawStrokeWidthOf', () {
    test('spans the stroke widths of the slider ends', () {
      expect(drawStrokeWidthOf(0), VideoEditorConstants.drawMinStrokeWidth);
      expect(drawStrokeWidthOf(1), VideoEditorConstants.drawMaxStrokeWidth);
    });

    test('gives the thin end more of the slider', () {
      const midpoint =
          (VideoEditorConstants.drawMinStrokeWidth +
              VideoEditorConstants.drawMaxStrokeWidth) /
          2;
      expect(drawStrokeWidthOf(0.5), lessThan(midpoint));
    });

    test('is undone by drawBrushSizeOf', () {
      expect(drawBrushSizeOf(drawStrokeWidthOf(0.3)), closeTo(0.3, 1e-9));
    });
  });

  group('VideoEditorDrawEvent', () {
    test('VideoEditorDrawCapabilitiesChanged supports value equality', () {
      const event1 = VideoEditorDrawCapabilitiesChanged(
        canUndo: true,
        canRedo: false,
      );
      const event2 = VideoEditorDrawCapabilitiesChanged(
        canUndo: true,
        canRedo: false,
      );
      expect(event1, equals(event2));
    });

    test(
      'VideoEditorDrawCapabilitiesChanged is not equal with different values',
      () {
        const event1 = VideoEditorDrawCapabilitiesChanged(
          canUndo: true,
          canRedo: false,
        );
        const event2 = VideoEditorDrawCapabilitiesChanged(
          canUndo: false,
          canRedo: true,
        );
        expect(event1, isNot(equals(event2)));
      },
    );

    test('VideoEditorDrawCapabilitiesChanged props contains values', () {
      const event = VideoEditorDrawCapabilitiesChanged(
        canUndo: true,
        canRedo: false,
      );
      expect(event.props, [true, false]);
    });

    test(
      'VideoEditorDrawToolSelected supports value equality with same tool',
      () {
        const event1 = VideoEditorDrawToolSelected(DrawToolType.pencil);
        const event2 = VideoEditorDrawToolSelected(DrawToolType.pencil);
        expect(event1, equals(event2));
      },
    );

    test('VideoEditorDrawToolSelected is not equal with different tool', () {
      const event1 = VideoEditorDrawToolSelected(DrawToolType.pencil);
      const event2 = VideoEditorDrawToolSelected(DrawToolType.marker);
      expect(event1, isNot(equals(event2)));
    });

    test('VideoEditorDrawToolSelected props contains tool', () {
      const event = VideoEditorDrawToolSelected(DrawToolType.neon);
      expect(event.props, [DrawToolType.neon]);
    });

    test(
      'VideoEditorDrawColorSelected supports value equality with same color',
      () {
        const event1 = VideoEditorDrawColorSelected(Colors.red);
        const event2 = VideoEditorDrawColorSelected(Colors.red);
        expect(event1, equals(event2));
      },
    );

    test('VideoEditorDrawColorSelected is not equal with different color', () {
      const event1 = VideoEditorDrawColorSelected(Colors.red);
      const event2 = VideoEditorDrawColorSelected(Colors.blue);
      expect(event1, isNot(equals(event2)));
    });

    test('VideoEditorDrawColorSelected props contains color', () {
      const event = VideoEditorDrawColorSelected(Colors.green);
      expect(event.props, [Colors.green]);
    });
  });
}
