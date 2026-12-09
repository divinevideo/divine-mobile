import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(CameraPictureCapabilities, () {
    const full = CameraPictureCapabilities(
      minExposureOffset: -3,
      maxExposureOffset: 3,
      exposureOffsetStep: 1 / 6,
      isExposureLockSupported: true,
      isFocusLockSupported: true,
      isWhiteBalanceLockSupported: true,
      availableWhiteBalanceModes: [
        DivineWhiteBalanceMode.auto,
        DivineWhiteBalanceMode.daylight,
      ],
      isLowLightBoostSupported: true,
      isManualExposureSupported: true,
      minIso: 32,
      maxIso: 3072,
      minExposureDuration: Duration(microseconds: 14),
      maxExposureDuration: Duration(microseconds: 33333),
      isManualFocusSupported: true,
      isManualWhiteBalanceSupported: true,
    );

    group('fromMap', () {
      test('reads every value', () {
        expect(CameraPictureCapabilities.fromMap(full.toMap()), full);
      });

      test('reads a camera without any control from an empty map', () {
        final none = CameraPictureCapabilities.fromMap(const {});

        expect(none, const CameraPictureCapabilities());
        expect(none.hasAny, isFalse);
      });
    });

    group('isExposureOffsetSupported', () {
      test('is true with a step and a range', () {
        expect(full.isExposureOffsetSupported, isTrue);
      });

      test('is false without a step', () {
        expect(
          const CameraPictureCapabilities(
            minExposureOffset: -2,
            maxExposureOffset: 2,
          ).isExposureOffsetSupported,
          isFalse,
        );
      });
    });

    group('isWhiteBalancePresetSupported', () {
      test('is true with a preset beyond auto', () {
        expect(full.isWhiteBalancePresetSupported, isTrue);
      });

      test('is false with auto alone', () {
        expect(
          const CameraPictureCapabilities().isWhiteBalancePresetSupported,
          isFalse,
        );
      });
    });

    group('hasAny', () {
      test('is true when only a lock is supported', () {
        expect(
          const CameraPictureCapabilities(
            isFocusLockSupported: true,
          ).hasAny,
          isTrue,
        );
      });
    });

    group('hasAny with the low-light boost', () {
      test('is true when only the boost is supported', () {
        expect(
          const CameraPictureCapabilities(
            isLowLightBoostSupported: true,
          ).hasAny,
          isTrue,
        );
      });
    });

    group('hasAny with manual controls', () {
      test('is true when only manual exposure is supported', () {
        expect(
          const CameraPictureCapabilities(
            isManualExposureSupported: true,
          ).hasAny,
          isTrue,
        );
      });

      test('is true when only manual focus is supported', () {
        expect(
          const CameraPictureCapabilities(isManualFocusSupported: true).hasAny,
          isTrue,
        );
      });

      test('is true when only manual white balance is supported', () {
        expect(
          const CameraPictureCapabilities(
            isManualWhiteBalanceSupported: true,
          ).hasAny,
          isTrue,
        );
      });
    });

    group('toString', () {
      test('names every value', () {
        expect(
          full.toString(),
          allOf(
            contains('minExposureOffset: -3'),
            contains('isFocusLockSupported: true'),
            contains('daylight'),
            contains('isLowLightBoostSupported: true'),
          ),
        );
        expect(
          full.toString(),
          allOf(
            contains('isManualExposureSupported: true'),
            contains('minIso: 32'),
            contains('maxExposureDuration: 0:00:00.033333'),
            contains('isManualFocusSupported: true'),
            contains('isManualWhiteBalanceSupported: true'),
          ),
        );
      });
    });
  });
}
