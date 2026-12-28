import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../helpers/render_look.dart';

void main() {
  group(WhirlwindTextLook, () {
    const look = DivineTextLooks.whirlwind;

    group('carriedAt', () {
      test('takes every letter away and brings it back', () {
        for (var letter = 0; letter < 20; letter++) {
          final carried = [
            for (var i = 0; i < look.frameCount; i++) look.carriedAt(i, letter),
          ];

          expect(carried.first, 0);
          expect(carried, contains(1));
          expect(carried.last, 0);
        }
      });
    });

    group('windAt', () {
      test('blows whenever a letter is not in its place', () {
        for (var i = 0; i < look.frameCount; i++) {
          if (look.carriedAt(i, 0) == 0) continue;
          expect(look.windAt(i), greaterThan(0), reason: '$i');
        }
        expect(look.windAt(0), 0);
      });
    });

    group('turnsFor', () {
      test('goes around more often the stronger it is', () {
        double turns(double intensity) => WhirlwindTextLook.turnsFor(
          TextLayerEffect.custom('divine.whirlwind', intensity: intensity),
          0,
        );

        expect(turns(1), greaterThan(turns(0)));
      });
    });

    group('paintContent', () {
      testWidgets('leaves the wind alone once the letters are gone', (
        tester,
      ) async {
        Future<RenderedLook> at(int frame) => renderLook(
          tester,
          look,
          color: const Color(0xFF00FF00),
          textColor: const Color(0xFFFF0000),
          frame: frame,
        );
        int letters(RenderedLook look) =>
            look.count((color) => color.a > 0.9 && color.r > 0.9);
        int wind(RenderedLook look) =>
            look.count((color) => color.a > 0.3 && color.g > 0.9);

        final rest = await at(0);
        final gone = await at(41);

        expect(letters(rest), greaterThan(500));
        expect(wind(rest), 0);
        expect(letters(gone), 0);
        expect(wind(gone), greaterThan(100));
      });

      testWidgets('keeps wide lines inside its reserved reach', (tester) async {
        for (final frame in [8, 12, 16, 20]) {
          final rendered = await renderLook(
            tester,
            look,
            text: 'Twenty four letters here!',
            fontSize: 24,
            frame: frame,
          );
          final drawn = rendered.drawn;
          expect(drawn.isEmpty, isFalse);
          expect(
            rendered.reserved.inflate(1).expandToInclude(drawn),
            rendered.reserved.inflate(1),
            reason: 'frame $frame: $drawn in ${rendered.reserved}',
          );
        }
      });
    });
  });
}
