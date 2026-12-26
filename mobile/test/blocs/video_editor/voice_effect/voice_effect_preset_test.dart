// ABOUTME: Tests for VoiceEffectPreset: how strong one is in a setting, and
// ABOUTME: which one a setting made with the sliders is shown as.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show VoiceEffect, VoiceFilter;
import 'package:openvine/blocs/video_editor/voice_effect/voice_effect_preset.dart';

void main() {
  group(VoiceEffectPreset, () {
    group('strength', () {
      test('reads back what it sets, from none to full', () {
        for (final preset in VoiceEffectPreset.values) {
          if (preset.strengthIn(preset.effect) == null) continue;
          for (final strength in [0.0, .5, 1.0]) {
            expect(
              preset.strengthIn(preset.withStrength(preset.effect, strength)),
              strength,
              reason: '$preset at $strength',
            );
          }
        }
      });

      test('is not negative for a lower voice slid back to none', () {
        final strength = VoiceEffectPreset.lowPitch.strengthIn(
          VoiceEffect.none,
        )!;

        // -0.0 equals 0, but is written out as "-0%".
        expect(strength.isNegative, isFalse);
      });

      test('moves the pitch in semitones and the amounts in 5 %', () {
        expect(
          VoiceEffectPreset.lowPitch.withStrength(VoiceEffect.none, .3),
          const VoiceEffect(pitch: -4),
        );
        expect(
          VoiceEffectPreset.echo.withStrength(VoiceEffect.none, .33),
          const VoiceEffect(echo: 35),
        );
      });

      test('is missing for a preset that is either on or off', () {
        for (final preset in [
          VoiceEffectPreset.original,
          VoiceEffectPreset.telephone,
          VoiceEffectPreset.megaphone,
          VoiceEffectPreset.underwater,
        ]) {
          expect(preset.strengthIn(preset.effect), isNull);
          expect(preset.withStrength(preset.effect, .2), preset.effect);
        }
      });
    });

    group('isOnly', () {
      test('is true for a preset at any strength', () {
        expect(
          VoiceEffectPreset.robot.isOnly(const VoiceEffect(robot: 20)),
          isTrue,
        );
        expect(
          VoiceEffectPreset.slowedReverb.isOnly(
            const VoiceEffect(pitch: -4, reverb: 20),
          ),
          isTrue,
        );
      });

      test('is false once something is added', () {
        expect(
          VoiceEffectPreset.robot.isOnly(
            const VoiceEffect(robot: 20, echo: 5),
          ),
          isFalse,
        );
        expect(
          VoiceEffectPreset.megaphone.isOnly(
            const VoiceEffect(filter: VoiceFilter.megaphone, echo: 20),
          ),
          isFalse,
        );
      });
    });

    group('closestTo', () {
      VoiceEffectPreset closestTo(VoiceEffect effect, {double speed = 1}) =>
          VoiceEffectPreset.closestTo(effect, playbackSpeed: speed);

      test('finds every preset from its own setting', () {
        for (final preset in VoiceEffectPreset.values) {
          expect(
            closestTo(preset.effect, speed: preset.playbackSpeed ?? 1),
            preset,
          );
        }
      });

      test('finds slowed + reverb only at its speed', () {
        final effect = VoiceEffectPreset.slowedReverb.effect;

        expect(closestTo(effect), VoiceEffectPreset.reverb);
      });

      test('finds the filter a setting plays through before its changes', () {
        expect(
          closestTo(const VoiceEffect(filter: VoiceFilter.megaphone, echo: 90)),
          VoiceEffectPreset.megaphone,
        );
      });

      test('finds the strongest change', () {
        expect(
          closestTo(const VoiceEffect(pitch: 3, robot: 20, echo: 60)),
          VoiceEffectPreset.echo,
        );
        expect(
          closestTo(const VoiceEffect(pitch: -10, robot: 20)),
          VoiceEffectPreset.lowPitch,
        );
      });
    });
  });
}
