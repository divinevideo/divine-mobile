import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(CameraManualWhiteBalance, () {
    const whiteBalance = CameraManualWhiteBalance(temperature: 4200, tint: -12);

    group('fromMap', () {
      test('reads every value', () {
        expect(
          CameraManualWhiteBalance.fromMap(whiteBalance.toMap()),
          whiteBalance,
        );
      });

      test('leaves missing values to the measured ones', () {
        expect(
          CameraManualWhiteBalance.fromMap(const {}),
          const CameraManualWhiteBalance(),
        );
      });
    });

    group('copyWith', () {
      test('replaces only the given values', () {
        expect(
          whiteBalance.copyWith(temperature: 6500),
          const CameraManualWhiteBalance(temperature: 6500, tint: -12),
        );
        expect(
          whiteBalance.copyWith(tint: 30),
          const CameraManualWhiteBalance(temperature: 4200, tint: 30),
        );
      });
    });

    group('toString', () {
      test('names every value', () {
        expect(
          whiteBalance.toString(),
          allOf(contains('temperature: 4200'), contains('tint: -12')),
        );
      });
    });
  });
}
