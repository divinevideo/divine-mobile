// ABOUTME: Tests which measured bands each part of the sound covers, and how
// ABOUTME: loud each part is over the exported video.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/effect_sound_band.dart';
import 'package:openvine/utils/audio_band_energies.dart';

void main() {
  group(EffectSoundBand, () {
    group('bands', () {
      test('splits the sound at 250 Hz and 4 kHz', () {
        for (var band = 0; band < audioBandCount; band++) {
          final hertz = audioBandFrequency(band);
          final part = hertz < 250
              ? EffectSoundBand.bass
              : hertz < 4000
              ? EffectSoundBand.mids
              : EffectSoundBand.highs;
          expect(band, inInclusiveRange(part.firstBand, part.endBand - 1));
        }
      });

      test('covers every band with the whole sound', () {
        expect(EffectSoundBand.whole.firstBand, 0);
        expect(EffectSoundBand.whole.endBand, audioBandCount);
      });
    });

    group('of', () {
      test('reads the band a param stores', () {
        for (final band in EffectSoundBand.values) {
          expect(EffectSoundBand.of(band.param), band);
          expect(EffectSoundBand.of(band.param.toDouble()), band);
        }
      });

      test('reads none from a missing or unknown param', () {
        expect(EffectSoundBand.of(null), isNull);
        expect(EffectSoundBand.of(0), isNull);
        expect(EffectSoundBand.of('bass'), isNull);
      });
    });
  });

  group(EffectSoundLevels, () {
    /// Rows of band energies with [energies]' energy in the lowest band.
    Float32List bass(List<double> energies) {
      final list = Float32List(energies.length * audioBandCount);
      for (final (row, energy) in energies.indexed) {
        list[row * audioBandCount] = energy;
      }
      return list;
    }

    test('maybeOf has no levels before the sound is read', () {
      final energies = bass([1]);

      expect(EffectSoundLevels.maybeOf(null), isNull);
      expect(
        EffectSoundLevels.maybeOf(energies),
        same(EffectSoundLevels.of(energies)),
      );
    });

    test('keeps one set of levels per list of energies', () {
      final energies = bass([1, 1]);

      expect(
        EffectSoundLevels.of(energies),
        same(EffectSoundLevels.of(energies)),
      );
      expect(
        EffectSoundLevels.of(energies),
        isNot(same(EffectSoundLevels.of(bass([1, 1])))),
      );
    });

    test("are the export's before where it stops when told how many rows "
        'that is, and measured against all of them otherwise', () {
      final exported = audioBandRowsUntil(VideoEditorConstants.maxDuration);
      final quiet = [for (var row = 0; row < exported; row++) 0.1];
      final exportLevels = EffectSoundLevels.of(
        bass(quiet),
      ).levelsOf(EffectSoundBand.bass);

      final previewed = EffectSoundLevels.of(
        bass([...quiet, 1, 1, 1]),
        loudestWithin: exported,
      );
      final whole = EffectSoundLevels.of(bass([...quiet, 1, 1, 1]));

      expect(
        previewed.levelsOf(EffectSoundBand.bass).sublist(0, exported),
        exportLevels,
      );
      expect(
        whole.levelsOf(EffectSoundBand.bass).sublist(0, exported),
        isNot(exportLevels),
      );
    });

    group('at', () {
      // Silent, then loud: the level climbs a sixth a row.
      final levels = EffectSoundLevels.of(bass([0, 1, 1, 1, 1, 1, 1, 1]));

      test('runs in a straight line between two rows', () {
        expect(
          levels.at(EffectSoundBand.bass, EffectSoundLevels.step ~/ 2),
          closeTo(1 / 12, 1e-3),
        );
        expect(
          levels.at(EffectSoundBand.whole, EffectSoundLevels.step * 3),
          closeTo(0.5, 1e-3),
        );
      });

      test('holds the last row past the end', () {
        expect(levels.at(EffectSoundBand.bass, const Duration(minutes: 1)), 1);
        expect(levels.at(EffectSoundBand.bass, -EffectSoundLevels.step), 0);
      });

      test('is silent in a part nothing plays in', () {
        expect(
          levels.at(EffectSoundBand.highs, EffectSoundLevels.step * 7),
          0,
        );
      });

      test('is silent without any rows', () {
        expect(
          EffectSoundLevels.of(Float32List(0)).at(
            EffectSoundBand.whole,
            Duration.zero,
          ),
          0,
        );
      });
    });
  });
}
