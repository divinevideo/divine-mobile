// ABOUTME: Tests the viewfinder level: it reads the sensors only while on,
// ABOUTME: and draws the horizon the readings describe.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_camera/divine_camera.dart' show DeviceGravity;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_level.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

void main() {
  group(VideoRecorderLevel, () {
    late _MockVideoRecorderBloc recorderBloc;
    late StreamController<DeviceGravity> readings;

    setUp(() {
      recorderBloc = _MockVideoRecorderBloc();
      readings = StreamController<DeviceGravity>.broadcast();
      when(() => recorderBloc.gravityUpdates)
          .thenAnswer((_) => readings.stream);
    });

    tearDown(() => readings.close());

    Widget buildWidget({required bool showLevel}) {
      when(() => recorderBloc.state).thenReturn(
        VideoRecorderBlocState(
          isCameraInitialized: true,
          isLevelSupported: true,
          showLevel: showLevel,
        ),
      );
      return BlocProvider<VideoRecorderBloc>.value(
        value: recorderBloc,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: VideoRecorderLevel(),
        ),
      );
    }

    LevelPainter? painter(WidgetTester tester) {
      final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      return paints.map((p) => p.painter).whereType<LevelPainter>().firstOrNull;
    }

    group('renders', () {
      testWidgets('reads no sensor while the level is off', (tester) async {
        await tester.pumpWidget(buildWidget(showLevel: false));

        expect(readings.hasListener, isFalse);
        expect(painter(tester), isNull);
      });

      testWidgets('draws the horizon once a reading arrives', (tester) async {
        await tester.pumpWidget(buildWidget(showLevel: true));
        expect(painter(tester), isNull);

        readings.add(const DeviceGravity(x: 0, y: -1, z: 0));
        // One pump delivers the reading, the next draws what it changed.
        await tester.pump();
        await tester.pump();

        expect(painter(tester)?.isLevel, isTrue);
      });

      testWidgets('stops reading the sensor when taken off screen', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(showLevel: true));
        expect(readings.hasListener, isTrue);

        await tester.pumpWidget(const SizedBox());

        expect(readings.hasListener, isFalse);
      });
    });
  });

  group(LevelPainter, () {
    test('repaints only when what it draws changes', () {
      const painter = LevelPainter(
        lineAngle: 0.1,
        referenceAngle: 0,
        isLevel: false,
      );

      expect(
        painter.shouldRepaint(
          const LevelPainter(lineAngle: 0.1, referenceAngle: 0, isLevel: false),
        ),
        isFalse,
      );
      expect(
        painter.shouldRepaint(
          const LevelPainter(lineAngle: 0, referenceAngle: 0, isLevel: true),
        ),
        isTrue,
      );
    });
  });
}
