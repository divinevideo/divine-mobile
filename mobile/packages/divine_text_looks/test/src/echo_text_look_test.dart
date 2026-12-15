import 'dart:ui';

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group(EchoTextLook, () {
    const look = DivineTextLooks.echo;
    const pink = Color(0xFFFF7FAF);

    List<Shadow> shadows({double intensity = 0.5}) => look.shadowsAt(
      TextLayerEffect.custom(look.id, color: pink, intensity: intensity),
      40,
      0,
    );

    group('shadowsAt', () {
      test('trails three copies that fade with distance', () {
        final copies = shadows();
        final alphas = <double>[for (final copy in copies) copy.color.a];
        final distances = <double>[
          for (final copy in copies) copy.offset.distance,
        ];
        final faintFirst = [...alphas]..sort();
        final farFirst = [...distances]..sort((a, b) => b.compareTo(a));

        expect(copies, hasLength(3));
        // The furthest copy is painted first, under the others.
        expect(alphas, orderedEquals(faintFirst));
        expect(distances, orderedEquals(farFirst));
        // Each copy is fainter than the one nearer the text, and even the
        // nearest is fainter than the letters.
        expect(alphas.toSet(), hasLength(3));
        expect(alphas.last, lessThan(pink.a));
        expect(copies.first.offset.dx, greaterThan(0));
        expect(copies.first.offset.dy, greaterThan(0));
      });

      test('spreads further at a higher strength', () {
        expect(
          shadows(intensity: 1).first.offset.distance,
          greaterThan(shadows(intensity: 0).first.offset.distance),
        );
      });
    });
  });
}
