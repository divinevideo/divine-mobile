import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/handheld_sway.dart';

void main() {
  group(HandheldSway, () {
    group('at', () {
      test('moves and rolls the picture as the native sways do', () {
        // Worked out independently of all three; the Kotlin and Swift tests
        // pin the same numbers, so the tile sways as the renderers do.
        final sway = HandheldSway(loopSeconds: 6.3);
        final at = sway.at(1.234567);

        expect(at.x, closeTo(0.0015288649057218378, 1e-12));
        expect(at.y, closeTo(-0.01025036732397785, 1e-12));
        expect(at.roll, closeTo(0.019858391371625754, 1e-12));

        final other = HandheldSway(loopSeconds: 2, speed: 1.5, roll: 0.5);
        final otherAt = other.at(0.7);

        expect(otherAt.x, closeTo(-0.014400219954924565, 1e-12));
        expect(otherAt.y, closeTo(0.024472138325193925, 1e-12));
        expect(otherAt.roll, closeTo(0.010043468997558883, 1e-12));
      });

      test('ends each loop where it began, and moves in between', () {
        for (final loopSeconds in [1.5, 3.0, 6.3]) {
          final sway = HandheldSway(loopSeconds: loopSeconds);
          final start = sway.at(0);
          final end = sway.at(loopSeconds);

          expect(end.x, closeTo(start.x, 1e-12));
          expect(end.y, closeTo(start.y, 1e-12));
          expect(end.roll, closeTo(start.roll, 1e-12));
          expect(
            (sway.at(loopSeconds / 2).x - start.x).abs(),
            greaterThan(1e-4),
          );
        }
      });

      test('sways as far on a short video as on a long one', () {
        for (final loopSeconds in [1.0, 2.3, 6.3]) {
          for (final speed in [0.25, 1.0]) {
            final sway = HandheldSway(loopSeconds: loopSeconds, speed: speed);
            var x = 0.0;
            var roll = 0.0;
            for (var ms = 0; ms < loopSeconds * 1000; ms += 5) {
              final at = sway.at(ms / 1000);
              if (at.x.abs() > x) x = at.x.abs();
              if (at.roll.abs() > roll) roll = at.roll.abs();
            }

            final reason = '$loopSeconds s at speed $speed';
            expect(x, greaterThan(0.97 * HandheldSway.reachX), reason: reason);
            expect(
              roll,
              greaterThan(0.97 * HandheldSway.rollRadians),
              reason: reason,
            );
          }
        }
      });

      test('rolls as far as its roll setting, and not at all at 0', () {
        final normal = HandheldSway(loopSeconds: 6.3);
        final still = HandheldSway(loopSeconds: 6.3, roll: 0);

        expect(still.at(1).roll, 0);
        expect(still.bound.roll, 0);
        expect(still.at(1).x, normal.at(1).x);
        expect(
          HandheldSway(loopSeconds: 6.3, roll: 2).at(1).roll,
          closeTo(2 * normal.at(1).roll, 1e-12),
        );
      });

      test('loops over the longest video when its loop is unknown', () {
        final unknown = HandheldSway(loopSeconds: 0);

        expect(unknown.loopSeconds, HandheldSway.defaultLoopSeconds);
        expect(
          unknown.at(1.234567),
          HandheldSway(loopSeconds: HandheldSway.defaultLoopSeconds)
              .at(1.234567),
        );
      });
    });

    group('bound', () {
      test('is how far the sway reaches, with a little room', () {
        final sway = HandheldSway(loopSeconds: 6.3);

        expect(sway.bound.x, closeTo(0.0303, 1e-12));
        expect(sway.bound.y, closeTo(0.02525, 1e-12));
        expect(sway.bound.roll, closeTo(0.035255650890285456, 1e-12));
      });

      test('holds every moment of the loop, and is not much wider', () {
        final sway = HandheldSway(loopSeconds: 4, speed: 2, roll: 2);
        var x = 0.0;
        var y = 0.0;
        var roll = 0.0;
        for (var ms = 0; ms < 4000; ms++) {
          final at = sway.at(ms / 1000);
          if (at.x.abs() > x) x = at.x.abs();
          if (at.y.abs() > y) y = at.y.abs();
          if (at.roll.abs() > roll) roll = at.roll.abs();
        }

        expect(x, inInclusiveRange(0.97 * sway.bound.x, sway.bound.x));
        expect(y, inInclusiveRange(0.97 * sway.bound.y, sway.bound.y));
        expect(
          roll,
          inInclusiveRange(0.97 * sway.bound.roll, sway.bound.roll),
        );
      });
    });
  });
}
