import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(CameraManualExposure, () {
    const exposure = CameraManualExposure(
      iso: 640,
      exposureDuration: Duration(microseconds: 8000),
    );

    group('fromMap', () {
      test('reads every value', () {
        expect(CameraManualExposure.fromMap(exposure.toMap()), exposure);
      });

      test('rounds a fractional duration to whole microseconds', () {
        expect(
          CameraManualExposure.fromMap(const {
            'iso': 100,
            'exposureDurationUs': 33333.4,
          }),
          const CameraManualExposure(
            iso: 100,
            exposureDuration: Duration(microseconds: 33333),
          ),
        );
      });

      test('leaves missing values to the metered ones', () {
        expect(
          CameraManualExposure.fromMap(const {}),
          const CameraManualExposure(),
        );
      });
    });

    group('copyWith', () {
      test('replaces only the given values', () {
        expect(
          exposure.copyWith(iso: 100),
          const CameraManualExposure(
            iso: 100,
            exposureDuration: Duration(microseconds: 8000),
          ),
        );
        expect(
          exposure.copyWith(exposureDuration: const Duration(milliseconds: 4)),
          const CameraManualExposure(
            iso: 640,
            exposureDuration: Duration(milliseconds: 4),
          ),
        );
      });
    });

    group('toString', () {
      test('names every value', () {
        expect(
          exposure.toString(),
          allOf(contains('iso: 640'), contains('exposureDuration: 0:00:00')),
        );
      });
    });
  });
}
