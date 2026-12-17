import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/slow_zoom.dart';

void main() {
  group(SlowZoom, () {
    group('at', () {
      test('zooms as the Kotlin and Swift zooms do', () {
        // Worked out independently of all three; the Kotlin and Swift tests
        // pin the same numbers, so the tile zooms as the renderers do.
        final cases = [
          (
            zoom: const SlowZoom(),
            progress: 0.3,
            strength: 0.7,
            expected: [1.054768990745257, 0.5, 0.5],
          ),
          // A point by the corner is pulled in until the zoomed picture
          // covers the frame.
          (
            zoom: const SlowZoom(centerX: 0.1, centerY: 0.9),
            progress: 0.6,
            strength: 1.0,
            expected: [
              1.2436293619019034,
              0.4074285714285714,
              0.5925714285714285,
            ],
          ),
          (
            zoom: const SlowZoom(zoomIn: false, centerX: 0.8, centerY: 0.2),
            progress: 0.25,
            strength: 0.5,
            expected: [1.1662970479002026, 0.5703125, 0.4296875],
          ),
        ];
        for (final (:zoom, :progress, :strength, :expected) in cases) {
          final at = zoom.at(progress, strength: strength);
          expect(at.zoom, closeTo(expected[0], 1e-12));
          expect(at.x, closeTo(expected[1], 1e-12));
          expect(at.y, closeTo(expected[2], 1e-12));
        }
      });

      test('zooms in from the whole frame, or out to it', () {
        const zoomIn = SlowZoom(centerX: 0.6, centerY: 0.4);
        const zoomOut = SlowZoom(zoomIn: false, centerX: 0.6, centerY: 0.4);

        expect(zoomIn.at(0), (zoom: 1.0, x: 0.5, y: 0.5));
        final end = zoomIn.at(1);
        expect(end.zoom, closeTo(1 + SlowZoom.reach, 1e-12));
        // A point well inside the frame ends in the middle of what shows.
        expect(end.x, closeTo(0.6, 1e-12));
        expect(end.y, closeTo(0.4, 1e-12));
        expect(zoomOut.at(0), end);
        expect(zoomOut.at(1), zoomIn.at(0));
        // At no strength it leaves the picture as it is.
        expect(zoomIn.at(0.6, strength: 0), (zoom: 1.0, x: 0.5, y: 0.5));
      });

      test('eases in and out without a jolt', () {
        const zoom = SlowZoom();
        var last = zoom.at(0).zoom;
        for (var step = 1; step <= 100; step++) {
          final now = zoom.at(step / 100).zoom;
          expect(now, greaterThan(last), reason: 'step $step');
          last = now;
        }
        // It starts and ends at rest: the first and last hundredth move it
        // far less than one in the middle.
        final middle = zoom.at(0.51).zoom - zoom.at(0.5).zoom;
        expect(zoom.at(0.01).zoom - zoom.at(0).zoom, lessThan(0.05 * middle));
        expect(zoom.at(1).zoom - zoom.at(0.99).zoom, lessThan(0.05 * middle));
      });

      test('never shows an edge of the frame', () {
        const points = [0.0, 0.1, 0.35, 0.5, 0.8, 1.0];
        for (final zoomIn in [true, false]) {
          for (final x in points) {
            for (final y in points) {
              final zoom = SlowZoom(zoomIn: zoomIn, centerX: x, centerY: y);
              for (final strength in [0.2, 0.7, 1.0]) {
                for (var step = 0; step <= 100; step++) {
                  final at = zoom.at(step / 100, strength: strength);
                  final half = 0.5 / at.zoom;
                  final reason = '$zoomIn $x $y $strength $step';
                  for (final middle in [at.x, at.y]) {
                    expect(
                      middle - half,
                      greaterThanOrEqualTo(-1e-12),
                      reason: reason,
                    );
                    expect(
                      middle + half,
                      lessThanOrEqualTo(1 + 1e-12),
                      reason: reason,
                    );
                  }
                }
              }
            }
          }
        }
      });
    });

    group('progressOf', () {
      test("moves over the effect's own window and holds before and after "
          'it', () {
        expect(SlowZoom.progressOf(0, 4), 0);
        expect(SlowZoom.progressOf(2, 4), 0.5);
        expect(SlowZoom.progressOf(4, 4), 1);
        expect(SlowZoom.progressOf(-0.3, 4), 0);
        expect(SlowZoom.progressOf(5, 4), 1);
      });

      test('lasts the longest video for a window of unknown length', () {
        expect(SlowZoom.progressOf(3.15, 0), closeTo(0.5, 1e-12));
      });
    });
  });
}
