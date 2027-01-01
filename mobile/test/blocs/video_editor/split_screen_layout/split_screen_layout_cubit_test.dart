// ABOUTME: Tests for the split-screen layout cubit: filling cells, switching
// ABOUTME: layouts, framing a cell, and the render that turns it into a clip

import 'dart:async';
import 'dart:ui';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/painting.dart' show Alignment;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/split_screen_layout/split_screen_layout_cubit.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/video_editor/split_screen_layout_render_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ChromaKey, EditorVideo, RenderEncoderException;

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);

DivineVideoClip _clip(String id, {int seconds = 2}) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/documents/$id.mp4'),
  duration: Duration(seconds: seconds),
  recordedAt: DateTime(2026),
  targetAspectRatio: .vertical,
  originalAspectRatio: 9 / 16,
);

/// A take recorded with the color mask whose key is not baked in yet.
DivineVideoClip _recordedWithKey(String id) =>
    _clip(id).copyWith(captureChromaKey: const ClipChromaKey(key: ChromaKey()));

/// Stands in for the renderer, recording what it was asked to render.
class _FakeRender {
  final List<({List<SplitScreenRenderCell> cells, Color background})> calls =
      [];
  final List<String?> cleanedUp = [];
  bool fail = false;
  Object? error;

  SplitScreenLayoutCubit cubit({
    SplitScreenBakeChromaKeyFn? bake,
    SplitScreenReleaseDecodersFn? releasePreviewDecoders,
  }) => SplitScreenLayoutCubit(
    aspectRatio: model.AspectRatio.vertical,
    borderColor: _red,
    bakeCapturedChromaKey: bake,
    releasePreviewDecoders: releasePreviewDecoders,
    renderLayout:
        ({
          required cells,
          required aspectRatio,
          required backgroundColor,
          required taskId,
        }) async {
          calls.add((cells: cells, background: backgroundColor));
          if (error case final error?) throw error;
          return fail ? null : _clip('layout', seconds: 3);
        },
    deferFileCleanup: cleanedUp.addAll,
  );
}

void main() {
  group(SplitScreenLayoutCubit, () {
    late _FakeRender renders;

    setUp(() => renders = _FakeRender());

    group('clipsPicked', () {
      test('fills the selected cell, then the empty ones after it', () {
        final cubit = renders.cubit()
          ..presetSelected(SplitScreenLayoutPreset.grid)
          ..clipsPicked([_clip('first')])
          ..cellSelected(2);

        final leftOver = cubit.clipsPicked([
          _clip('a'),
          _clip('b'),
          _clip('c'),
        ]);

        expect(
          cubit.state.cells.map((cell) => cell?.clip.id),
          ['first', 'c', 'a', 'b'],
        );
        expect(leftOver, 0);
        addTearDown(cubit.close);
      });

      test('keeps what the layout has no cell for for a bigger one', () {
        final cubit = renders.cubit();

        final leftOver = cubit.clipsPicked([
          _clip('a'),
          _clip('b'),
          _clip('c'),
        ]);

        expect(cubit.state.activeCells.map((cell) => cell?.clip.id), [
          'a',
          'b',
        ]);
        expect(leftOver, 0);

        cubit.presetSelected(SplitScreenLayoutPreset.threeColumns);

        expect(cubit.state.activeCells.map((cell) => cell?.clip.id), [
          'a',
          'b',
          'c',
        ]);
        addTearDown(cubit.close);
      });

      test('reports the clips not even the biggest layout has room for', () {
        final cubit = renders.cubit();

        final leftOver = cubit.clipsPicked([
          for (final id in ['a', 'b', 'c', 'd', 'e']) _clip(id),
        ]);

        expect(leftOver, 1);
        addTearDown(cubit.close);
      });

      test('moves the selection on to the next empty cell', () {
        final cubit = renders.cubit()
          ..presetSelected(SplitScreenLayoutPreset.threeStacked);

        cubit.clipsPicked([_clip('a')]);

        expect(cubit.state.selectedCellIndex, 1);
        addTearDown(cubit.close);
      });

      test('puts a clip into a cell the layout has stopped showing', () {
        final cubit = renders.cubit()
          ..presetSelected(SplitScreenLayoutPreset.grid)
          ..clipsPicked([_clip('a'), _clip('b')])
          ..cellSelected(3)
          ..presetSelected(SplitScreenLayoutPreset.sideBySide);
        addTearDown(cubit.close);

        final leftOver = cubit.clipsPicked([_clip('recorded')], cellIndex: 3);

        expect(leftOver, 0);
        expect(cubit.state.cells.map((cell) => cell?.clip.id), [
          'a',
          'b',
          null,
          'recorded',
        ]);
        expect(cubit.state.selectedCellIndex, 1);
      });

      test('keeps what was picked later than a recording that comes in '
          'last', () {
        final cubit = renders.cubit();
        addTearDown(cubit.close);
        final recording = cubit.clipsRequested();
        final pick = cubit.clipsRequested();

        cubit
          ..clipsPicked([_clip('picked')], cellIndex: 0, request: pick)
          ..clipsPicked(
            [_clip('recorded')],
            cellIndex: 0,
            request: recording,
          );

        expect(cubit.state.activeCells.map((cell) => cell?.clip.id), [
          'picked',
          'recorded',
        ]);
      });

      test('keeps a recording that came into the cell after a pick for it '
          'was asked for', () {
        final cubit = renders.cubit();
        addTearDown(cubit.close);
        final first = cubit.clipsRequested();
        final second = cubit.clipsRequested();

        cubit
          ..clipsPicked([_clip('first')], cellIndex: 0, request: first)
          ..clipsPicked([_clip('second')], cellIndex: 0, request: second);

        expect(cubit.state.activeCells.map((cell) => cell?.clip.id), [
          'second',
          'first',
        ]);
      });

      test('replaces the clip the cell had when another was asked for', () {
        final cubit = renders.cubit()..clipsPicked([_clip('old')]);
        addTearDown(cubit.close);
        final old = cubit.state.cells.first!.clip;

        cubit.clipsPicked(
          [_clip('new')],
          cellIndex: 0,
          request: cubit.clipsRequested(),
          replaces: old,
        );

        expect(cubit.state.activeCells.map((cell) => cell?.clip.id), [
          'new',
          null,
        ]);
      });

      for (final recordingFirst in [true, false]) {
        test('keeps every take when a pick for another cell comes in '
            '${recordingFirst ? 'after' : 'before'} them', () {
          final cubit = renders.cubit()
            ..presetSelected(SplitScreenLayoutPreset.threeColumns);
          addTearDown(cubit.close);
          final recording = cubit.clipsRequested();
          final pick = cubit.clipsRequested();
          void record() => cubit.clipsPicked(
            [_clip('a'), _clip('b')],
            cellIndex: 0,
            request: recording,
          );

          if (recordingFirst) record();
          final leftOver = cubit.clipsPicked(
            [_clip('c')],
            cellIndex: 1,
            request: pick,
          );
          if (!recordingFirst) record();

          expect(leftOver, 0);
          expect(cubit.state.activeCells.map((cell) => cell?.clip.id), [
            'a',
            'c',
            'b',
          ]);
        });
      }

      for (final taken in [0, 3]) {
        test('keeps a take that came in during a pick for its cell when '
            '$taken other cells are taken', () {
          final cubit = renders.cubit()
            ..presetSelected(SplitScreenLayoutPreset.grid);
          addTearDown(cubit.close);
          final recording = cubit.clipsRequested();
          final pick = cubit.clipsRequested();
          for (var i = 1; i <= taken; i++) {
            cubit.clipsPicked([_clip('taken $i')], cellIndex: i);
          }
          cubit.clipsPicked(
            [_clip('take')],
            cellIndex: 0,
            request: recording,
          );

          final leftOver = cubit.clipsPicked(
            [
              for (final id in ['a', 'b', 'c', 'd']) _clip(id),
            ],
            cellIndex: 0,
            request: pick,
          );

          expect(leftOver, 1 + taken);
          expect(
            cubit.state.cells.map((cell) => cell?.clip.id),
            taken == 0
                ? ['a', 'b', 'c', 'take']
                : ['take', 'taken 1', 'taken 2', 'taken 3'],
          );
        });
      }

      test('reports a late recording when every cell is taken', () {
        final cubit = renders.cubit();
        addTearDown(cubit.close);
        final recording = cubit.clipsRequested();
        cubit.clipsPicked(
          [
            for (final id in ['a', 'b', 'c', 'd']) _clip(id),
          ],
          request: cubit.clipsRequested(),
        );

        final leftOver = cubit.clipsPicked(
          [_clip('recorded')],
          cellIndex: 0,
          request: recording,
        );

        expect(leftOver, 1);
        expect(cubit.state.cells.map((cell) => cell?.clip.id), [
          'a',
          'b',
          'c',
          'd',
        ]);
      });
    });

    group('presetSelected', () {
      test('keeps clips a smaller layout hides for when it grows again', () {
        final cubit = renders.cubit()
          ..presetSelected(SplitScreenLayoutPreset.grid)
          ..clipsPicked([_clip('a'), _clip('b'), _clip('c'), _clip('d')])
          ..cellSelected(3)
          ..presetSelected(SplitScreenLayoutPreset.sideBySide);

        expect(cubit.state.activeCells, hasLength(2));
        expect(cubit.state.selectedCellIndex, 1);

        cubit.presetSelected(SplitScreenLayoutPreset.grid);

        expect(cubit.state.activeCells.map((cell) => cell?.clip.id), [
          'a',
          'b',
          'c',
          'd',
        ]);
        addTearDown(cubit.close);
      });
    });

    group('clipCountSelected', () {
      test('starts with the first layout for that many clips', () {
        final cubit = renders.cubit()..clipCountSelected(3);
        addTearDown(cubit.close);

        expect(cubit.state.preset, SplitScreenLayoutPreset.threeColumns);
      });

      test('returns to the layout last used for that many clips', () {
        final cubit = renders.cubit()
          ..presetSelected(SplitScreenLayoutPreset.circleTopLeft)
          ..clipCountSelected(4);
        addTearDown(cubit.close);
        expect(cubit.state.preset, SplitScreenLayoutPreset.grid);

        cubit.clipCountSelected(2);

        expect(cubit.state.preset, SplitScreenLayoutPreset.circleTopLeft);
      });
    });

    group('borderColorChanged', () {
      test('opens a gap to show the color in when there is none', () {
        final cubit = renders.cubit()..borderColorChanged(_blue);
        addTearDown(cubit.close);

        expect(cubit.state.borderColor, _blue);
        expect(cubit.state.gap, SplitScreenLayoutGeometry.defaultGap);
      });

      test('leaves a gap the user set alone', () {
        final cubit = renders.cubit()
          ..gapChanged(0.05)
          ..borderColorChanged(_blue);
        addTearDown(cubit.close);

        expect(cubit.state.borderColor, _blue);
        expect(cubit.state.gap, 0.05);
      });
    });

    group('pickableClipCountFor', () {
      test('counts the cell and every other empty one', () {
        final cubit = renders.cubit()
          ..presetSelected(SplitScreenLayoutPreset.grid)
          ..clipsPicked([_clip('a')]);

        expect(
          cubit.state.pickableClipCountFor(
            0,
            replaces: cubit.state.cells[0]!.clip,
          ),
          4,
        );
        expect(cubit.state.pickableClipCountFor(2, replaces: null), 3);
        addTearDown(cubit.close);
      });

      test('leaves a cell for a clip that came into the asked one', () {
        final cubit = renders.cubit()
          ..presetSelected(SplitScreenLayoutPreset.grid)
          ..clipsPicked([_clip('a'), _clip('b')]);
        addTearDown(cubit.close);

        expect(cubit.state.pickableClipCountFor(1, replaces: null), 2);
        expect(
          cubit.state.pickableClipCountFor(1, replaces: _clip('before')),
          2,
        );
      });

      test('counts the cells only a bigger layout shows', () {
        final cubit = renders.cubit();

        expect(
          cubit.state.pickableClipCountFor(0, replaces: null),
          cubit.state.cells.length,
        );
        addTearDown(cubit.close);
      });

      test('keeps a cell for every cell of the biggest layout', () {
        final cubit = renders.cubit();

        for (final preset in SplitScreenLayoutPreset.values) {
          expect(
            preset.cellCount,
            lessThanOrEqualTo(cubit.state.cells.length),
            reason: preset.name,
          );
        }
        addTearDown(cubit.close);
      });
    });

    group(SplitScreenLayoutCell, () {
      test('plays a short stop-motion set as long as its assembly', () {
        const still = StopMotionClipFrame(
          path: '/frames/f0.jpg',
          duration: Duration(milliseconds: 100),
        );
        final set = DivineVideoClip(
          id: 'set',
          stopMotionFrames: const [still, still, still],
          duration: const Duration(milliseconds: 300),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );

        // Three 100 ms stills loop four times to reach the 1 s minimum.
        expect(set.playbackDuration, const Duration(milliseconds: 300));
        expect(
          SplitScreenLayoutCell(clip: set).playbackDuration,
          const Duration(milliseconds: 1200),
        );
      });

      test('plays a long enough stop-motion set for its own length', () {
        const still = StopMotionClipFrame(
          path: '/frames/f0.jpg',
          duration: Duration(milliseconds: 300),
        );
        final set = DivineVideoClip(
          id: 'set',
          stopMotionFrames: const [still, still, still, still],
          duration: const Duration(milliseconds: 1200),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );

        expect(
          SplitScreenLayoutCell(clip: set).playbackDuration,
          const Duration(milliseconds: 1200),
        );
      });

      test('plays a video clip for its own playback length', () {
        final clip = _clip('a').copyWith(playbackSpeed: 2);

        expect(
          SplitScreenLayoutCell(clip: clip).playbackDuration,
          const Duration(seconds: 1),
        );
      });
    });

    group('cellReframed', () {
      test('zooms into the footage of a filled cell', () {
        final cubit = renders.cubit()..clipsPicked([_clip('a')]);

        cubit.cellReframed(
          0,
          focalPoint: const Offset(45, 0),
          delta: Offset.zero,
          zoom: 2,
          cellSize: const Size(90, 320),
        );

        final cell = cubit.state.cells.first!;
        expect(cell.zoom, 2);
        // Pinched at the top edge, so the top of the footage stays put.
        expect(cell.alignment.y, -1);
        addTearDown(cubit.close);
      });

      test('leaves an empty cell alone', () {
        final cubit = renders.cubit();

        cubit.cellReframed(
          1,
          focalPoint: Offset.zero,
          delta: const Offset(10, 10),
          zoom: 2,
          cellSize: const Size(90, 320),
        );

        expect(cubit.state.cells[1], isNull);
        addTearDown(cubit.close);
      });
    });

    group('apply', () {
      test('renders every filled cell, framed, into one clip', () async {
        final cubit = renders.cubit()
          ..clipsPicked([_clip('a', seconds: 3), _clip('b')])
          ..cellReframed(
            0,
            focalPoint: const Offset(45, 160),
            delta: Offset.zero,
            zoom: 2,
            cellSize: const Size(90, 320),
          );

        await cubit.apply();

        final call = renders.calls.single;
        expect(call.background, _red);
        expect(call.cells.map((cell) => cell.clip.id), ['a', 'b']);
        expect(call.cells.map((cell) => cell.rect), cubit.state.cellRects);
        expect(call.cells.map((cell) => cell.zoom), [2, 1]);
        expect(cubit.state.status, SplitScreenLayoutStatus.applied);
        expect(cubit.state.result?.id, 'layout');
        addTearDown(cubit.close);
      });

      test('keeps the layout as it was when the render fails', () async {
        renders.fail = true;
        final cubit = renders.cubit()..clipsPicked([_clip('a')]);

        await cubit.apply();

        expect(cubit.state.status, SplitScreenLayoutStatus.failure);
        expect(cubit.state.result, isNull);
        expect(cubit.state.cells.first?.clip.id, 'a');
        expect(cubit.state.cells.first?.alignment, Alignment.center);
        expect(cubit.state.canApply, isTrue);
        addTearDown(cubit.close);
      });

      blocTest<SplitScreenLayoutCubit, SplitScreenLayoutState>(
        'reports a broken invariant in the render for a crash report',
        build: () {
          renders.error = StateError('impossible');
          return renders.cubit()..clipsPicked([_clip('a')]);
        },
        act: (cubit) => cubit.apply(),
        errors: () => [
          isA<Reportable<Object>>().having(
            (error) => error.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        ],
      );

      for (final error in <Object>[
        const RenderEncoderException.transient('no decoder left'),
        PlatformException(code: 'RENDER_ERROR'),
      ]) {
        blocTest<SplitScreenLayoutCubit, SplitScreenLayoutState>(
          'reports a render the device gave up on: ${error.runtimeType}',
          build: () {
            renders.error = error;
            return renders.cubit()..clipsPicked([_clip('a')]);
          },
          act: (cubit) => cubit.apply(),
          errors: () => [
            isA<Reportable<Object>>().having(
              (reported) => reported.unwrap(),
              'unwrap',
              same(error),
            ),
          ],
        );
      }

      blocTest<SplitScreenLayoutCubit, SplitScreenLayoutState>(
        'keeps an expected render failure out of crash reports',
        build: () {
          renders.error = Exception('encoder busy');
          return renders.cubit()..clipsPicked([_clip('a')]);
        },
        act: (cubit) => cubit.apply(),
        errors: () => [
          isA<Exception>().having(
            (error) => error is ReportableError,
            'is reportable',
            isFalse,
          ),
        ],
      );

      test('waits for the decoders of the preview under it before it bakes '
          'or renders', () async {
        final released = Completer<void>();
        final bakes = <String>[];
        final cubit = renders.cubit(
          bake: (clip) async {
            bakes.add(clip.id);
            return _clip('a_keyed');
          },
          releasePreviewDecoders: () => released.future,
        )..clipsPicked([_recordedWithKey('a')]);
        addTearDown(cubit.close);

        final applying = cubit.apply();
        await pumpEventQueue();

        expect(cubit.state.status, SplitScreenLayoutStatus.applying);
        expect(bakes, isEmpty);
        expect(renders.calls, isEmpty);

        released.complete();
        await applying;

        expect(bakes, ['a']);
        expect(renders.calls, hasLength(1));
        expect(cubit.state.status, SplitScreenLayoutStatus.applied);
      });

      test('renders nothing once closed while the decoders free up', () async {
        final released = Completer<void>();
        final cubit = renders.cubit(
          releasePreviewDecoders: () => released.future,
        )..clipsPicked([_clip('a')]);

        final applying = cubit.apply();
        await cubit.close();
        released.complete();
        await applying;

        expect(renders.calls, isEmpty);
      });

      test('blocks the layout while a recorded key is being baked', () async {
        final baked = Completer<DivineVideoClip>();
        final cubit = renders.cubit(bake: (_) => baked.future)
          ..clipsPicked([_recordedWithKey('a')]);
        addTearDown(cubit.close);

        final applying = cubit.apply();

        expect(cubit.state.status, SplitScreenLayoutStatus.applying);
        expect(cubit.state.canApply, isFalse);
        cubit.presetSelected(SplitScreenLayoutPreset.grid);
        expect(cubit.state.preset, SplitScreenLayoutPreset.sideBySide);

        baked.complete(_clip('a_keyed'));
        await applying;

        expect(
          renders.calls.single.cells.single.clip.video?.file?.path,
          '/documents/a_keyed.mp4',
        );
        expect(cubit.state.status, SplitScreenLayoutStatus.applied);
      });

      test('reports a failure ahead of the render on every try', () async {
        final cubit = renders.cubit(
          bake: (_) async => throw Exception('backdrop is gone'),
        )..clipsPicked([_recordedWithKey('a')]);
        addTearDown(cubit.close);
        final statuses = <SplitScreenLayoutStatus>[];
        final subscription = cubit.stream.listen(
          (state) => statuses.add(state.status),
        );
        addTearDown(subscription.cancel);

        await cubit.apply();
        await cubit.apply();
        await pumpEventQueue();

        expect(statuses, const [
          SplitScreenLayoutStatus.applying,
          SplitScreenLayoutStatus.failure,
          SplitScreenLayoutStatus.applying,
          SplitScreenLayoutStatus.failure,
        ]);
        expect(renders.calls, isEmpty);
      });

      test('bakes and renders nothing once it is closed', () async {
        final baked = <String>[];
        final cubit = renders.cubit(
          bake: (clip) async {
            baked.add(clip.id);
            return clip;
          },
        )..clipsPicked([_recordedWithKey('a')]);
        expect(cubit.state.canApply, isTrue);
        await cubit.close();

        await cubit.apply();

        expect(baked, isEmpty);
        expect(renders.calls, isEmpty);
      });
    });
  });
}
