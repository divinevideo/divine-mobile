import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(CameraPictureSettings, () {
    const custom = CameraPictureSettings(
      exposureOffset: -0.7,
      isExposureLocked: true,
      isFocusLocked: true,
      isWhiteBalanceLocked: true,
      whiteBalanceMode: DivineWhiteBalanceMode.cloudy,
    );

    group('fromMap', () {
      test('reads every value', () {
        expect(CameraPictureSettings.fromMap(custom.toMap()), custom);
      });

      test('falls back to auto for missing values', () {
        expect(
          CameraPictureSettings.fromMap(const {}),
          const CameraPictureSettings(),
        );
      });
    });

    group('isCustomized', () {
      test('is false for the automatic defaults', () {
        expect(const CameraPictureSettings().isCustomized, isFalse);
      });

      test('is true once any value differs from auto', () {
        expect(
          const CameraPictureSettings(isFocusLocked: true).isCustomized,
          isTrue,
        );
      });
    });

    group('copyWith', () {
      test('replaces only the given values', () {
        expect(
          custom.copyWith(exposureOffset: 1, isFocusLocked: false),
          const CameraPictureSettings(
            exposureOffset: 1,
            isExposureLocked: true,
            isWhiteBalanceLocked: true,
            whiteBalanceMode: DivineWhiteBalanceMode.cloudy,
          ),
        );
      });

      test('keeps every value when given none', () {
        expect(custom.copyWith(), custom);
      });
    });

    group('toString', () {
      test('names every value', () {
        expect(
          custom.toString(),
          allOf(
            contains('exposureOffset: -0.7'),
            contains('isExposureLocked: true'),
            contains('isFocusLocked: true'),
            contains('isWhiteBalanceLocked: true'),
            contains('cloudy'),
          ),
        );
      });
    });
  });
}
