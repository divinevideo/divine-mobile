// ABOUTME: Tests for the catalog of text looks the style panel offers: the
// ABOUTME: effect each makes and how a saved effect maps back to its look.

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/text_look_type.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show TextLayerEffect, TextLayerEffectType;

void main() {
  group(TextLookType, () {
    const pink = Color(0xFFFF7FAF);

    group('effect', () {
      test('makes an effect that maps back to its look', () {
        for (final look in TextLookType.values) {
          final effect = look.effect(color: pink, intensity: 0.3);

          expect(TextLookType.of(effect), look);
          expect(effect.intensity, 0.3);
          expect(effect.color, pink);
        }
      });

      test('makes a built-in look the editor package draws', () {
        final neon = TextLookType.neon.effect(color: pink, intensity: 0.5);

        expect(neon.type, TextLayerEffectType.neon);
        expect(neon.customId, isNull);
      });

      test('registers the looks Divine draws before it makes one', () {
        TextLayerEffect.unregisterCustom(DivineTextLooks.wave.id);

        final wave = TextLookType.wave.effect(color: pink, intensity: 0.5);

        expect(wave.type, TextLayerEffectType.custom);
        expect(wave.custom, same(DivineTextLooks.wave));
      });
    });

    group('of', () {
      test('reads a look saved and loaded again', () {
        final saved = TextLookType.chrome
            .effect(color: pink, intensity: 0.8)
            .toMap();

        expect(
          TextLookType.of(TextLayerEffect.fromMap(saved)),
          TextLookType.chrome,
        );
      });

      test('returns null for no effect and for a look it does not offer', () {
        expect(TextLookType.of(null), isNull);
        expect(
          TextLookType.of(const TextLayerEffect.custom('newer.look')),
          isNull,
        );
      });
    });

    test('offers every look Divine draws, each once', () {
      final custom = [
        for (final look in TextLookType.values) ?look.custom,
      ];

      expect(custom, unorderedEquals(DivineTextLooks.all));
      expect(
        [for (final look in TextLookType.values) look.builtIn].nonNulls,
        unorderedEquals(
          TextLayerEffectType.values.where(
            (type) => type != TextLayerEffectType.custom,
          ),
        ),
      );
    });
  });
}
