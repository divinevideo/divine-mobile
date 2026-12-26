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
    const manual = CameraPictureSettings(
      manualExposure: CameraManualExposure(
        iso: 200,
        exposureDuration: Duration(microseconds: 10000),
      ),
      manualFocus: CameraManualFocus(position: 0.4),
      manualWhiteBalance: CameraManualWhiteBalance(temperature: 3200, tint: 5),
    );

    group('fromMap', () {
      test('reads every value', () {
        expect(CameraPictureSettings.fromMap(custom.toMap()), custom);
      });

      test('reads the manual values', () {
        expect(CameraPictureSettings.fromMap(manual.toMap()), manual);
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

      test('is true with a manual value', () {
        expect(
          const CameraPictureSettings(
            manualFocus: CameraManualFocus(),
          ).isCustomized,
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
        expect(manual.copyWith(), manual);
      });

      test('sets manual values', () {
        expect(
          const CameraPictureSettings().copyWith(
            manualExposure: manual.manualExposure,
            manualFocus: manual.manualFocus,
            manualWhiteBalance: manual.manualWhiteBalance,
          ),
          manual,
        );
      });

      test('puts manual values back on auto', () {
        expect(
          manual.copyWith(
            clearManualExposure: true,
            clearManualFocus: true,
            clearManualWhiteBalance: true,
          ),
          const CameraPictureSettings(),
        );
      });
    });

    group('toMap', () {
      test('leaves out manual values that are not set', () {
        expect(
          const CameraPictureSettings().toMap().keys,
          isNot(
            anyOf(
              contains('manualExposure'),
              contains('manualFocus'),
              contains('manualWhiteBalance'),
            ),
          ),
        );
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
        expect(
          manual.toString(),
          allOf(
            contains('manualExposure: CameraManualExposure(iso: 200.0'),
            contains('manualFocus: CameraManualFocus(position: 0.4)'),
            contains('manualWhiteBalance: CameraManualWhiteBalance('),
          ),
        );
      });
    });
  });
}
