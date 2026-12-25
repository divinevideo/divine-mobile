import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group(DivineTextLooks, () {
    tearDown(() {
      for (final look in DivineTextLooks.all) {
        TextLayerEffect.unregisterCustom(look.id);
      }
    });

    group('register', () {
      test('lets the editor package draw every look by its id', () {
        for (final look in DivineTextLooks.all) {
          expect(TextLayerEffect.custom(look.id).custom, isNull);
        }

        DivineTextLooks.register();

        for (final look in DivineTextLooks.all) {
          final effect = TextLayerEffect.custom(look.id);
          expect(effect.type, TextLayerEffectType.custom);
          expect(effect.custom, same(look));
        }
      });
    });

    group('all', () {
      test('gives every look its own id', () {
        final ids = [for (final look in DivineTextLooks.all) look.id];

        expect(ids.toSet(), hasLength(ids.length));
        expect(ids, everyElement(startsWith('divine.')));
      });
    });
  });
}
