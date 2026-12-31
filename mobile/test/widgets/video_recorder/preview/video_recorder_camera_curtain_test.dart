// ABOUTME: Tests for the cover over the camera preview while the camera starts
// ABOUTME: Reads the pixels it draws, as its picture has no widget to find

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/models/video_recorder/camera_initialization_error.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_camera_curtain.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_camera_placeholder.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

const _size = Size(200, 400);

/// The shutter sits 50 above the bottom edge.
const _shutter = Offset(100, 350);
const _farCorner = Offset(4, 4);

const _before = Color(0xFFFF0000);
const _after = Color(0xFF00FF00);
const _live = VideoRecorderBlocState(isCameraInitialized: true);
const _leaving = VideoRecorderBlocState(
  isCameraInitialized: true,
  recordingLockedForNavigation: true,
);
const _released = VideoRecorderBlocState(recordingLockedForNavigation: true);
const _starting = VideoRecorderBlocState();

void main() {
  group(VideoRecorderCameraCurtain, () {
    late _MockVideoRecorderBloc bloc;
    late StreamController<VideoRecorderBlocState> states;
    late ValueNotifier<Color> camera;

    setUp(() {
      bloc = _MockVideoRecorderBloc();
      states = StreamController<VideoRecorderBlocState>.broadcast();
      camera = ValueNotifier(_before);
    });

    tearDown(() async {
      camera.dispose();
      await states.close();
    });

    Future<void> pump(
      WidgetTester tester, {
      required VideoRecorderBlocState initial,
      bool reduceMotion = false,
    }) {
      whenListen(bloc, states.stream, initialState: initial);
      return tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: BlocProvider<VideoRecorderBloc>.value(
              value: bloc,
              child: Center(
                child: RepaintBoundary(
                  key: const ValueKey('screen'),
                  child: SizedBox.fromSize(
                    size: _size,
                    child: VideoRecorderCameraCurtain(
                      shutterOffset: _shutter - _size.center(Offset.zero),
                      child: ValueListenableBuilder(
                        valueListenable: camera,
                        builder: (_, color, _) => ColoredBox(color: color),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    /// A frame for the state to arrive, and one for what it starts.
    Future<void> emit(WidgetTester tester, VideoRecorderBlocState state) async {
      states.add(state);
      await tester.pump();
      await tester.pump();
    }

    Future<Color> colorAt(WidgetTester tester, Offset position) async {
      final screen = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('screen')),
      );
      final pixels = await tester.runAsync(() async {
        final image = await screen.toImage();
        final data = await image.toByteData();
        image.dispose();
        return data!;
      });
      final index =
          4 * (position.dy.toInt() * _size.width.toInt() + position.dx.toInt());
      return Color.fromARGB(
        pixels!.getUint8(index + 3),
        pixels.getUint8(index),
        pixels.getUint8(index + 1),
        pixels.getUint8(index + 2),
      );
    }

    /// From the running camera to the page that is about to come back.
    Future<void> leave(WidgetTester tester) async {
      await emit(tester, _leaving);
      camera.value = _after;
      await emit(tester, _released);
    }

    testWidgets('shows what the camera saw last until it is back', (
      tester,
    ) async {
      await pump(tester, initial: _live);
      expect(await colorAt(tester, _shutter), equals(_before));

      await leave(tester);
      for (final position in [_shutter, _farCorner]) {
        final color = await colorAt(tester, position);
        // Darker than the camera's own picture, and all of it that one.
        expect(color.r, inExclusiveRange(0.5, 0.9));
        expect(color.g, equals(0));
      }
    });

    testWidgets('opens the new picture around the shutter', (tester) async {
      await pump(tester, initial: _live);
      await leave(tester);

      await emit(tester, _live);
      await tester.pump(VideoRecorderCameraCurtain.openDuration * 0.45);
      expect(await colorAt(tester, _shutter), equals(_after));
      expect((await colorAt(tester, _farCorner)).g, equals(0));

      await tester.pumpAndSettle();
      expect(await colorAt(tester, _farCorner), equals(_after));
    });

    testWidgets('fades a plain cover without a last picture', (tester) async {
      await pump(tester, initial: _starting);
      expect(
        await colorAt(tester, _shutter),
        equals(VideoRecorderCameraPlaceholder.color),
      );

      camera.value = _after;
      await emit(tester, _live);
      await tester.pump(VideoRecorderCameraCurtain.fadeDuration * 0.3);
      final atShutter = await colorAt(tester, _shutter);
      expect(atShutter.g, inExclusiveRange(0.1, 1));
      expect(await colorAt(tester, _farCorner), equals(atShutter));

      await tester.pumpAndSettle();
      expect(await colorAt(tester, _shutter), equals(_after));
    });

    testWidgets('does not show a picture again that has been opened', (
      tester,
    ) async {
      await pump(tester, initial: _live);
      await leave(tester);
      await emit(tester, _live);
      await tester.pumpAndSettle();

      // Another start of the camera, without the recorder having been left.
      await emit(tester, _starting);
      expect(
        await colorAt(tester, _shutter),
        equals(VideoRecorderCameraPlaceholder.color),
      );
    });

    testWidgets('keeps the picture when left again before the camera is back', (
      tester,
    ) async {
      await pump(tester, initial: _live);
      await leave(tester);
      await emit(tester, _starting);

      await emit(tester, _released);
      // The camera still starts to the end before it is released.
      await emit(tester, _leaving);
      await emit(tester, _released);
      expect((await colorAt(tester, _shutter)).r, greaterThan(0.5));
    });

    testWidgets('takes a new picture when left while one opens', (
      tester,
    ) async {
      await pump(tester, initial: _live);
      await leave(tester);
      await emit(tester, _live);
      await tester.pump(VideoRecorderCameraCurtain.openDuration * 0.45);

      await leave(tester);
      final color = await colorAt(tester, _farCorner);
      expect(color.g, greaterThan(0.5));
      expect(color.r, equals(0));
    });

    testWidgets('never covers the message of a failed camera', (tester) async {
      await pump(tester, initial: _live);
      await leave(tester);

      await emit(
        tester,
        const VideoRecorderBlocState(
          initializationError: CameraInitializationError.failed,
        ),
      );
      await tester.pumpAndSettle();
      expect(await colorAt(tester, _farCorner), equals(_after));
    });

    testWidgets('gives way at once with reduced motion', (tester) async {
      await pump(tester, initial: _live, reduceMotion: true);
      await leave(tester);
      expect((await colorAt(tester, _shutter)).r, greaterThan(0.5));

      await emit(tester, _live);
      expect(await colorAt(tester, _farCorner), equals(_after));
    });
  });
}
