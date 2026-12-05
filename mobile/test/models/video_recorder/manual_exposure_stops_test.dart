import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_recorder/manual_exposure_stops.dart';

void main() {
  group(ManualExposureStops, () {
    group('isoStops', () {
      test('runs in third stops between the camera limits', () {
        expect(
          ManualExposureStops.isoStops(min: 34, max: 2176),
          equals([
            34, 40, 50, 64, 80, 100, 125, 160, 200, 250, 320, 400, 500, //
            640, 800, 1000, 1250, 1600, 2176,
          ]),
        );
      });

      test('drops a standard value too close to a limit', () {
        expect(
          ManualExposureStops.isoStops(min: 50, max: 3300),
          equals([
            50, 64, 80, 100, 125, 160, 200, 250, 320, 400, 500, 640, 800, //
            1000, 1250, 1600, 2000, 2500, 3300,
          ]),
        );
      });

      test('is empty without a range', () {
        expect(ManualExposureStops.isoStops(min: 0, max: 0), isEmpty);
      });
    });

    group('shutterStops', () {
      test('runs from the fastest speed to 1/30', () {
        final stops = ManualExposureStops.shutterStops(
          min: const Duration(microseconds: 100),
          max: const Duration(microseconds: 33333),
        );

        expect(
          stops.map(ManualExposureStops.shutterDenominator),
          equals([
            10000, 8000, 6400, 5000, 4000, 3200, 2500, 2000, 1600, 1250, //
            1000, 800, 640, 500, 400, 320, 250, 200, 160, 125, 100, 80, 60,
            50, 40, 30,
          ]),
        );
      });

      test('ends at a sensor limit shorter than a frame', () {
        final stops = ManualExposureStops.shutterStops(
          min: const Duration(microseconds: 100),
          max: const Duration(milliseconds: 20),
        );

        expect(stops.last, equals(const Duration(milliseconds: 20)));
      });

      test('is empty without a range', () {
        expect(
          ManualExposureStops.shutterStops(
            min: Duration.zero,
            max: Duration.zero,
          ),
          isEmpty,
        );
      });
    });

    group('nearestIndex', () {
      test('finds the nearest stop on a log scale', () {
        // 145 is nearer to 100 than to 200 linearly, but in stops it is
        // nearer to 200.
        expect(ManualExposureStops.nearestIndex([100, 200], 145), 1);
        expect(ManualExposureStops.nearestIndex([100, 200], 138), 0);
      });

      test('is 0 for no stops', () {
        expect(ManualExposureStops.nearestIndex([], 100), 0);
      });
    });

    group('nearestShutterIndex', () {
      test('finds the nearest shutter speed', () {
        final stops = [
          const Duration(microseconds: 8333),
          const Duration(microseconds: 16667),
          const Duration(microseconds: 33333),
        ];

        expect(
          ManualExposureStops.nearestShutterIndex(
            stops,
            const Duration(microseconds: 20000),
          ),
          1,
        );
      });
    });

    group('shutterDenominator', () {
      test('shows a duration as a fraction of a second', () {
        expect(
          ManualExposureStops.shutterDenominator(
            const Duration(microseconds: 16667),
          ),
          60,
        );
      });
    });
  });
}
