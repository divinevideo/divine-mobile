import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(EarthquakeTextLook, () {
    const look = DivineTextLooks.earthquake;
    const effect = TextLayerEffect.custom('divine.earthquake', intensity: 1);

    group('forceAt', () {
      test('swells, dies down and rests', () {
        expect(look.forceAt(0), 0);
        expect(look.forceAt(19), closeTo(1, 0.01));
        expect(look.forceAt(30), inExclusiveRange(0, 1));
        expect(look.forceAt(look.frameCount - 1), 0);
      });
    });

    group('throwAt', () {
      test('throws every letter its own way, but not too far', () {
        final throws = [
          for (var i = 0; i < 8; i++) look.throwAt(effect, 40, 19, i),
        ];

        expect({for (final t in throws) t.offset}, hasLength(8));
        for (final (:offset, :angle) in throws) {
          final most = EarthquakeTextLook.throwOf(effect, 40);
          expect(offset.dx.abs(), lessThanOrEqualTo(most));
          expect(offset.dy.abs(), lessThanOrEqualTo(most));
          expect(
            angle.abs(),
            lessThanOrEqualTo(EarthquakeTextLook.tilt(effect)),
          );
        }
      });
    });

    group('paintContent', () {
      testWidgets('leaves the text alone once the ground rests', (
        tester,
      ) async {
        final start = await renderLook(tester, look, frame: 0);
        final shaking = await renderLook(tester, look, frame: 19);
        final rest = await renderLook(tester, look, frame: 45);

        expect(rest.differenceTo(start), 0);
        expect(shaking.differenceTo(start), greaterThan(500));
      });

      testWidgets('throws up dust', (tester) async {
        bool isDust(Color c) => c.a > 0.4 && c.r - c.b > 0.15;
        final start = await renderLook(tester, look, frame: 0);
        final shaking = await renderLook(tester, look, frame: 19);

        expect(start.count(isDust), 0);
        expect(shaking.count(isDust), greaterThan(20));
      });
    });
  });
}
