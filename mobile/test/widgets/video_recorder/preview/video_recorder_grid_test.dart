// ABOUTME: Tests the viewfinder grid: the lines each style draws, and that
// ABOUTME: they stay on screen during a take in every mode with a grid.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/models/video_recorder/camera_grid_style.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_state.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_grid.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

/// Collects where a painter draws lines down and across, once per place.
class _LineRecorder extends Fake implements Canvas {
  final xs = <double>{};
  final ys = <double>{};

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) {
    if (p1.dx == p2.dx) xs.add(p1.dx);
    if (p1.dy == p2.dy) ys.add(p1.dy);
  }
}

void main() {
  group(CameraGridPainter, () {
    _LineRecorder linesOf(CameraGridStyle style, Size size) {
      final canvas = _LineRecorder();
      CameraGridPainter(style).paint(canvas, size);
      return canvas;
    }

    group('paint', () {
      for (final (style, xs, ys) in [
        (CameraGridStyle.thirds, [120.0, 240.0], [240.0, 480.0]),
        (CameraGridStyle.halves, [180.0], [360.0]),
        (CameraGridStyle.quarters, [90.0, 180.0, 270.0], [180.0, 360.0, 540.0]),
      ]) {
        test('splits the picture into ${style.name}', () {
          final lines = linesOf(style, const Size(360, 720));

          expect(lines.xs, unorderedEquals(xs));
          expect(lines.ys, unorderedEquals(ys));
        });
      }

      test('counts equal squares out from the middle', () {
        // The height is no multiple of the 45 px squares.
        final lines = linesOf(CameraGridStyle.squares, const Size(360, 700));

        final xs = lines.xs.toList()..sort();
        final ys = lines.ys.toList()..sort();
        expect(xs, hasLength(7));
        expect(xs, contains(180));
        expect(ys, contains(350));
        for (final places in [xs, ys]) {
          for (var i = 1; i < places.length; i++) {
            expect(places[i] - places[i - 1], closeTo(45, 0.001));
          }
        }
        expect(ys.first, closeTo(700 - ys.last, 0.001));
      });
    });
  });

  group(VideoRecorderGrid, () {
    late _MockVideoRecorderBloc recorderBloc;

    setUp(() => recorderBloc = _MockVideoRecorderBloc());

    Future<double> opacityFor(
      WidgetTester tester, {
      VideoRecorderMode mode = VideoRecorderMode.capture,
      VideoRecorderState recordingState = VideoRecorderState.recording,
      bool showGridLines = true,
    }) async {
      when(() => recorderBloc.state).thenReturn(
        VideoRecorderBlocState(
          recorderMode: mode,
          showGridLines: showGridLines,
          gridStyle: CameraGridStyle.halves,
          recordingState: recordingState,
        ),
      );
      await tester.pumpWidget(
        BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: const VideoRecorderGrid(),
        ),
      );
      return tester
          .widget<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .opacity;
    }

    group('renders', () {
      for (final mode in VideoRecorderMode.values.where(
        (mode) => mode.supportGridLines,
      )) {
        testWidgets('keeps the grid during a take in ${mode.name} mode', (
          tester,
        ) async {
          expect(await opacityFor(tester, mode: mode), equals(1));
        });
      }

      testWidgets('shows the grid before a take', (tester) async {
        expect(
          await opacityFor(tester, recordingState: VideoRecorderState.idle),
          equals(1),
        );
      });

      testWidgets('shows nothing while the grid is off', (tester) async {
        expect(await opacityFor(tester, showGridLines: false), equals(0));
      });

      testWidgets('puts a dark edge under the lines', (tester) async {
        await opacityFor(tester);

        expect(
          tester.renderObject(find.byType(CustomPaint)),
          paints
            ..line(color: VineTheme.scrim30)
            ..line(color: VineTheme.scrim30)
            ..line(color: VineTheme.whiteText)
            ..line(color: VineTheme.whiteText),
        );
      });
    });
  });
}
