// ABOUTME: Tests the viewfinder level's cubit: horizon angle, the snap to
// ABOUTME: level with its slack, the flat-phone cutoff and a missing sensor.

import 'dart:async';
import 'dart:math' as math;

import 'package:divine_camera/divine_camera.dart' show DeviceGravity;
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/camera_level/camera_level_cubit.dart';
import 'package:openvine/blocs/camera_level/camera_level_state.dart';

/// Gravity for a phone turned [degrees] clockwise from upright and tipped
/// back so that [flatness] of gravity runs into the screen.
DeviceGravity _gravity(double degrees, {double flatness = 0}) {
  final roll = degrees * math.pi / 180;
  final inPlane = math.sqrt(1 - flatness * flatness);
  return DeviceGravity(
    x: math.sin(roll) * inPlane,
    y: -math.cos(roll) * inPlane,
    z: -flatness,
  );
}

double _radians(double degrees) => degrees * math.pi / 180;

void main() {
  group(CameraLevelCubit, () {
    late StreamController<DeviceGravity> readings;
    late CameraLevelCubit cubit;

    setUp(() {
      readings = StreamController<DeviceGravity>();
      cubit = CameraLevelCubit(gravityUpdates: readings.stream);
    });

    tearDown(() async {
      await cubit.close();
      await readings.close();
    });

    Future<CameraLevelState> read(DeviceGravity gravity) async {
      readings.add(gravity);
      await pumpEventQueue();
      return cubit.state;
    }

    test('draws nothing before the first reading', () {
      expect(cubit.state.lineAngle, isNull);
    });

    test('runs the horizon against the turn of the phone', () async {
      final state = await read(_gravity(5));

      expect(state.lineAngle, closeTo(_radians(-5), 1e-3));
      expect(state.referenceAngle, 0);
      expect(state.isLevel, isFalse);
    });

    test('snaps to level within a degree', () async {
      final state = await read(_gravity(0.8));

      expect(state.isLevel, isTrue);
      expect(state.lineAngle, 0);
    });

    test(
      'stays level until the phone turns past a degree and a half',
      () async {
        await read(_gravity(0.5));

        expect((await read(_gravity(1.3))).isLevel, isTrue);
        expect((await read(_gravity(1.7))).isLevel, isFalse);
        expect((await read(_gravity(1.3))).isLevel, isFalse);
      },
    );

    test(
      'levels a phone held sideways against the side of the screen',
      () async {
        final state = await read(_gravity(90.5));

        expect(state.isLevel, isTrue);
        expect(state.referenceAngle, closeTo(-math.pi / 2, 1e-9));
        expect(state.lineAngle, closeTo(-math.pi / 2, 1e-9));
      },
    );

    test('hides while the phone lies flat, with some slack', () async {
      expect((await read(_gravity(3, flatness: 0.95))).lineAngle, isNull);
      expect((await read(_gravity(3, flatness: 0.9))).lineAngle, isNull);
      expect((await read(_gravity(3, flatness: 0.85))).lineAngle, isNotNull);
      expect((await read(_gravity(3, flatness: 0.9))).lineAngle, isNotNull);
    });

    test('draws nothing when the device has no motion sensor', () async {
      await read(_gravity(5));
      readings.addError(StateError('unavailable'));
      await pumpEventQueue();

      expect(cubit.state.lineAngle, isNull);
    });

    test('stops reading when closed', () async {
      await cubit.close();

      expect(readings.hasListener, isFalse);
    });
  });
}
