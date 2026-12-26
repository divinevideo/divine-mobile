import 'dart:math' as math;

import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(DeviceGravity, () {
    group('fromList', () {
      test('reads x, y and z from the platform list', () {
        expect(
          DeviceGravity.fromList(const [0.1, -0.9, 0]),
          equals(const DeviceGravity(x: 0.1, y: -0.9, z: 0)),
        );
      });
    });

    group('roll', () {
      test('is 0 for a phone held upright', () {
        expect(const DeviceGravity(x: 0, y: -1, z: 0).roll, equals(0));
      });

      test('is positive when the phone turns clockwise', () {
        const turned = math.pi / 18;
        final gravity = DeviceGravity(
          x: math.sin(turned),
          y: -math.cos(turned),
          z: 0,
        );
        expect(gravity.roll, closeTo(turned, 1e-9));
      });

      test('is a quarter turn for a phone on its left side', () {
        expect(
          const DeviceGravity(x: 1, y: 0, z: 0).roll,
          closeTo(math.pi / 2, 1e-9),
        );
      });
    });

    test('toString names every axis', () {
      expect(
        const DeviceGravity(x: 0.5, y: -0.5, z: 0).toString(),
        equals('DeviceGravity(x: 0.5, y: -0.5, z: 0.0)'),
      );
    });

    group('flatness', () {
      test('is 0 upright and 1 lying face up', () {
        expect(const DeviceGravity(x: 0, y: -1, z: 0).flatness, equals(0));
        expect(const DeviceGravity(x: 0, y: 0, z: -1).flatness, equals(1));
      });
    });
  });
}
