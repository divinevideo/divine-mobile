// ABOUTME: Tests the band energies of a sound and the visualizer levels they
// ABOUTME: become.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/audio_band_energies.dart';

const _sampleRate = 44100;

/// [seconds] of a sine at [frequency] hertz and [amplitude], silent before
/// [from] seconds.
Float32List _tone(
  double frequency, {
  double seconds = 1,
  double amplitude = 0.5,
  double from = 0,
}) {
  final samples = Float32List((seconds * _sampleRate).round());
  for (var i = (from * _sampleRate).round(); i < samples.length; i++) {
    samples[i] =
        amplitude * math.sin(2 * math.pi * frequency * i / _sampleRate);
  }
  return samples;
}

/// The band that holds most of [row]'s energy in [energies].
int _loudestBand(Float32List energies, int row) {
  var loudest = 0;
  for (var band = 1; band < audioBandCount; band++) {
    if (energies[row * audioBandCount + band] >
        energies[row * audioBandCount + loudest]) {
      loudest = band;
    }
  }
  return loudest;
}

void main() {
  group('bandEnergies', () {
    test('measures $audioBandFrameRate rows a second', () {
      final energies = bandEnergies(_tone(440), sampleRate: _sampleRate);

      expect(energies.length, audioBandFrameRate * audioBandCount);
    });

    test('puts a tone in the band of its pitch', () {
      // The bands climb from 40 Hz by an eighth of an octave and a bit:
      // 1 kHz falls into band 25, 60 Hz into band 3. A low band is narrower
      // than the 21.5 Hz the analysis tells apart, so a low tone spreads
      // over its neighbour too.
      final high = bandEnergies(_tone(1000), sampleRate: _sampleRate);
      final low = bandEnergies(_tone(60), sampleRate: _sampleRate);

      expect(_loudestBand(high, 30), 25);
      expect(_loudestBand(low, 30), anyOf(3, 4));
    });

    test('uses the same bands at any sample rate', () {
      Float32List toneAt(int rate) => Float32List.fromList([
        for (var i = 0; i < rate; i++)
          0.5 * math.sin(2 * math.pi * 1000 * i / rate),
      ]);
      final low = bandEnergies(toneAt(16000), sampleRate: 16000);
      final high = bandEnergies(toneAt(48000), sampleRate: 48000);

      expect(_loudestBand(low, 30), 25);
      expect(_loudestBand(high, 30), 25);
      // Above the 8 kHz a 16 kHz file holds, its bands stay silent.
      expect(low[30 * audioBandCount + audioBandCount - 1], 0);
    });

    test('measures a tone as loud at any sample rate', () {
      double energyAt(int rate) {
        final energies = bandEnergies(
          Float32List.fromList([
            for (var i = 0; i < rate; i++)
              0.5 * math.sin(2 * math.pi * 1000 * i / rate),
          ]),
          sampleRate: rate,
        );
        var sum = 0.0;
        for (var band = 0; band < audioBandCount; band++) {
          sum += energies[30 * audioBandCount + band];
        }
        return sum;
      }

      final low = energyAt(16000);
      expect(energyAt(48000), closeTo(low, low * 0.02));
      expect(energyAt(44100), closeTo(low, low * 0.02));
    });

    test('keeps a tone out of the bands far from its pitch', () {
      final energies = bandEnergies(_tone(1000), sampleRate: _sampleRate);
      const row = 30;

      expect(
        energies[row * audioBandCount + 5],
        lessThan(energies[row * audioBandCount + 25] * 1e-4),
      );
    });

    test('adds up the energies of sounds that play at once', () {
      final a = _tone(200);
      final b = _tone(3000);
      final mixed = Float32List.fromList([
        for (var i = 0; i < a.length; i++) a[i] + b[i],
      ]);
      final energyA = bandEnergies(a, sampleRate: _sampleRate);
      final energyB = bandEnergies(b, sampleRate: _sampleRate);
      final energyMixed = bandEnergies(mixed, sampleRate: _sampleRate);

      var sumApart = 0.0;
      var sumMixed = 0.0;
      for (var i = 30 * audioBandCount; i < 31 * audioBandCount; i++) {
        sumApart += energyA[i] + energyB[i];
        sumMixed += energyMixed[i];
      }
      expect(sumMixed, closeTo(sumApart, sumApart * 0.01));
    });

    test('is silent for silence and empty for no sound', () {
      final energies = bandEnergies(
        Float32List(_sampleRate),
        sampleRate: _sampleRate,
      );

      expect(energies.every((energy) => energy == 0), isTrue);
      expect(bandEnergies(Float32List(0), sampleRate: _sampleRate), isEmpty);
    });

    test('follows the sound over time', () {
      final energies = bandEnergies(
        _tone(1000, from: 0.5),
        sampleRate: _sampleRate,
      );

      expect(energies[10 * audioBandCount + 25], 0);
      expect(energies[45 * audioBandCount + 25], greaterThan(0));
    });
  });

  group('audioVisualizerLevels', () {
    test('lifts the loudest moment to the top', () {
      final levels = audioVisualizerLevels(
        bandEnergies(_tone(1000), sampleRate: _sampleRate),
        bandCount: audioBandCount,
      );

      expect(levels.reduce(math.max), 1);
      expect(levels[30 * audioBandCount + 25], 1);
      // Far from the tone the bands stay at the bottom.
      expect(levels[30 * audioBandCount + 2], 0);
    });

    test('measures against the loudest of the first rows when told to', () {
      // The second half is 12 dB louder.
      final energies = Float32List(90 * audioBandCount);
      for (var row = 0; row < 90; row++) {
        energies[row * audioBandCount] = row < 30
            ? math.pow(10, -1.2).toDouble()
            : 1;
      }

      final all = audioVisualizerLevels(energies, bandCount: audioBandCount);
      final within = audioVisualizerLevels(
        energies,
        bandCount: audioBandCount,
        loudestWithin: 30,
      );

      expect(all[29 * audioBandCount], lessThan(1));
      expect(within[29 * audioBandCount], 1);
      expect(within[89 * audioBandCount], 1);
    });

    test('merges neighbouring bands', () {
      final levels = audioVisualizerLevels(
        bandEnergies(_tone(1000), sampleRate: _sampleRate),
        bandCount: 24,
      );

      expect(levels.length, audioBandFrameRate * 24);
      // Bands 24 and 25 of 48 become band 12 of 24.
      expect(levels[30 * 24 + 12], 1);
    });

    test('draws bands merged from one or two bands alike', () {
      // 32 bands take one band of 48 and two in turn. With the same energy in
      // every band, only the lift towards the highs may tell them apart.
      final energies = Float32List(audioBandCount)
        ..fillRange(0, audioBandCount, 1);
      final levels = audioVisualizerLevels(energies, bandCount: 32);

      for (var band = 1; band < 32; band++) {
        expect(levels[band], greaterThanOrEqualTo(levels[band - 1]));
      }
    });

    test('moves a quiet sound as much as a loud one', () {
      final loud = audioVisualizerLevels(
        bandEnergies(_tone(1000), sampleRate: _sampleRate),
        bandCount: 8,
      );
      final quiet = audioVisualizerLevels(
        bandEnergies(_tone(1000, amplitude: 0.01), sampleRate: _sampleRate),
        bandCount: 8,
      );

      for (var i = 0; i < loud.length; i++) {
        expect(quiet[i], closeTo(loud[i], 1e-3));
      }
    });

    test('rises at once and falls slowly when the sound stops', () {
      // A tone for half a second, then silence.
      final samples = _tone(1000)..fillRange(_sampleRate ~/ 2, _sampleRate, 0);
      final levels = audioVisualizerLevels(
        bandEnergies(samples, sampleRate: _sampleRate),
        bandCount: 1,
      );

      // The first row looks at half a window of silence before the start.
      expect(levels[10], 1);
      // Well after the tone ended, the level has fallen by a twentieth a
      // row and no faster.
      expect(levels[40], closeTo(levels[39] - 3 / audioBandFrameRate, 1e-6));
      expect(levels[59], 0);
    });

    test('falls faster the livelier it reacts', () {
      // A tone for half a second, then silence.
      final energies = bandEnergies(
        _tone(1000)..fillRange(_sampleRate ~/ 2, _sampleRate, 0),
        sampleRate: _sampleRate,
      );
      double levelAt(double reaction) => audioVisualizerLevels(
        energies,
        bandCount: 1,
        reaction: reaction,
      )[40];

      expect(levelAt(0), greaterThan(levelAt(0.5)));
      expect(levelAt(0.5), greaterThan(levelAt(1)));
    });

    test('rises over a few frames when calm', () {
      final levels = audioVisualizerLevels(
        bandEnergies(_tone(1000), sampleRate: _sampleRate),
        bandCount: 1,
        reaction: 0,
      );

      // Eight levels a second, from silence.
      expect(levels[2], closeTo(3 * 8 / audioBandFrameRate, 1e-6));
      expect(levels[30], 1);
    });

    test('leaves silence at the bottom', () {
      final levels = audioVisualizerLevels(
        Float32List(10 * audioBandCount),
        bandCount: 4,
      );

      expect(levels.length, 40);
      expect(levels.every((level) => level == 0), isTrue);
    });
  });

  group('audioTimelineLevels', () {
    /// Rows of band energies whose first band alone holds [energies].
    Float32List rows(List<double> energies) {
      final list = Float32List(energies.length * audioBandCount);
      for (final (row, energy) in energies.indexed) {
        list[row * audioBandCount] = energy;
      }
      return list;
    }

    // 24 bars over 2.4 seconds: a bar is a tenth of a second, six rows.
    const bars = 24;
    const barRows = 6;

    /// The bars of [levels] at [row].
    List<double> barsAt(Float32List levels, int row) =>
        levels.sublist(row * bars, (row + 1) * bars);

    test('sends a sound from right to left past the middle', () {
      // Silence but for a tenth of a second around row 150.
      final levels = audioTimelineLevels(
        rows([
          for (var row = 0; row < 300; row++)
            if (row >= 147 && row < 153) 1 else 0,
        ]),
        barCount: bars,
      );
      int loudestBarAt(int row) {
        final at = barsAt(levels, row);
        return at.indexOf(at.reduce(math.max));
      }

      // Bar 12 is the first right of the middle: half a bar ahead.
      expect(loudestBarAt(150 - barRows ~/ 2), 12);
      expect(loudestBarAt(150 + barRows ~/ 2), 11);
      expect(loudestBarAt(150 - barRows ~/ 2 - 5 * barRows), 17);
      expect(loudestBarAt(150 + barRows ~/ 2 + 5 * barRows), 6);
      // More than half the span away it is out of sight.
      expect(barsAt(levels, 60).every((level) => level == 0), isTrue);
      expect(barsAt(levels, 240).every((level) => level == 0), isTrue);
    });

    test('measures each bar against the loudest', () {
      // The second half holds a 32nd of the energy, which the default
      // reaction raises to 0.4.
      final levels = audioTimelineLevels(
        rows([
          for (var row = 0; row < 600; row++)
            if (row < 300) 1 else 1 / 32,
        ]),
        barCount: bars,
      );

      expect(barsAt(levels, 150), everyElement(closeTo(1, 1e-6)));
      expect(barsAt(levels, 450), everyElement(closeTo(0.25, 1e-6)));
    });

    test('swings further the livelier it reacts', () {
      final energies = rows([
        for (var row = 0; row < 600; row++)
          if (row < 300) 1 else 0.1,
      ]);
      double quietBar(double reaction) => barsAt(
        audioTimelineLevels(energies, barCount: bars, reaction: reaction),
        450,
      ).first;

      expect(quietBar(0), greaterThan(quietBar(0.5)));
      expect(quietBar(0.5), greaterThan(quietBar(1)));
      expect(quietBar(1), greaterThan(0));
    });

    test('adds up what every band holds', () {
      final oneBand = Float32List(200 * audioBandCount);
      final spread = Float32List(200 * audioBandCount);
      for (var row = 0; row < 200; row++) {
        final energy = row.isEven ? 1.0 : 0.25;
        oneBand[row * audioBandCount + 7] = energy;
        spread.fillRange(
          row * audioBandCount,
          (row + 1) * audioBandCount,
          energy / audioBandCount,
        );
      }

      final expected = audioTimelineLevels(oneBand, barCount: bars);
      final levels = audioTimelineLevels(spread, barCount: bars);
      expect(expected.any((level) => level > 0.5), isTrue);
      for (var i = 0; i < levels.length; i++) {
        expect(levels[i], closeTo(expected[i], 1e-4));
      }
    });

    test('draws the rows before a cut as an export that ends there', () {
      // Louder after the cut, and close enough to it to come into sight.
      final whole = rows([
        for (var row = 0; row < 400; row++)
          if (row < 200) 0.2 + 0.1 * math.sin(row / 7) else 1,
      ]);
      final exported = audioTimelineLevels(
        whole.sublist(0, 200 * audioBandCount),
        barCount: bars,
      );

      final previewed = audioTimelineLevels(
        whole,
        barCount: bars,
        loudestWithin: 200,
      );
      final uncut = audioTimelineLevels(whole, barCount: bars);

      expect(previewed.sublist(0, exported.length), exported);
      expect(uncut.sublist(0, exported.length), isNot(exported));
      // The bars right of the middle run out where the export ends.
      expect(barsAt(exported, 199).last, 0);
      expect(barsAt(previewed, 300), everyElement(1));
    });

    test('is silent for silence and empty for no sound', () {
      final silent = audioTimelineLevels(rows(List.filled(60, 0)), barCount: 8);

      expect(silent, hasLength(60 * 8));
      expect(silent, everyElement(0));
      expect(audioTimelineLevels(Float32List(0), barCount: 8), isEmpty);
    });
  });

  group('audioLoudnessLevels', () {
    /// Rows of band energies, each with [energies]' energy in [band] alone.
    Float32List rows(List<double> energies, {int band = 0}) {
      final list = Float32List(energies.length * audioBandCount);
      for (final (row, energy) in energies.indexed) {
        list[row * audioBandCount + band] = energy;
      }
      return list;
    }

    /// [energy] for [count] rows.
    List<double> held(double energy, int count) => List.filled(count, energy);

    test('measures each row in decibels against the loudest row', () {
      // 12 dB below the loudest row is half way down a 24 dB range.
      final levels = audioLoudnessLevels(
        rows([...held(1, 30), ...held(math.pow(10, -1.2).toDouble(), 60)]),
      );

      expect(levels.length, 90);
      expect(levels[29], 1);
      expect(levels[89], closeTo(0.5, 1e-5));
    });

    test('measures against the loudest of the first rows when told to, '
        'or of every row when none of those sounds', () {
      // The stretch past the first 30 rows is 12 dB louder.
      final quietFirst = rows([
        ...held(math.pow(10, -1.2).toDouble(), 30),
        ...held(1, 60),
      ]);
      final silentFirst = rows([...held(0, 30), ...held(1, 60)]);

      expect(audioLoudnessLevels(quietFirst)[29], closeTo(0.5, 1e-5));
      final within = audioLoudnessLevels(quietFirst, loudestWithin: 30);
      expect(within[29], 1);
      expect(within[89], 1);
      expect(
        audioLoudnessLevels(silentFirst, loudestWithin: 30)[89],
        closeTo(1, 1e-6),
      );
    });

    test('climbs within a tenth of a second and sinks over 0.4 s', () {
      final levels = audioLoudnessLevels(
        rows([...held(0, 10), ...held(1, 30), ...held(0, 40)]),
      );

      expect(levels[9], 0);
      expect(levels[10], closeTo(1 / 6, 1e-6));
      expect(levels[15], closeTo(1, 1e-6));
      expect(levels[40], closeTo(1 - 2.5 / audioBandFrameRate, 1e-6));
      expect(levels[51], closeTo(0.5, 1e-5));
      expect(levels[64], closeTo(0, 1e-5));
    });

    /// [rate] hits a second for 10 s, each at the loudest and the rows
    /// between them at [level]: 0 silent, 1 as loud as a hit.
    Float32List drumming(double rate, double level) => rows([
      for (var row = 0; row < 10 * audioBandFrameRate; row++)
        if ((row * rate / audioBandFrameRate) % 1 < 0.5)
          1
        else
          math.pow(10, (level - 1) * 2.4).toDouble(),
    ]);

    /// The rows [levels] start to move on, with 1 where they start to rise
    /// and -1 where they start to fall.
    List<(int, int)> movesOf(Float32List levels) {
      final moves = <(int, int)>[];
      var direction = 0;
      for (var row = 1; row < levels.length; row++) {
        final step = (levels[row] - levels[row - 1]).sign.toInt();
        if (step != 0 && step != direction) {
          moves.add((row, step));
          direction = step;
        }
      }
      return moves;
    }

    test('dips once every half second, not after every hit', () {
      // Six hits a second, 60 % loud between them: the level may sink only
      // a fifth in the rows between two hits, and turned back after every
      // one before.
      final moves = movesOf(audioLoudnessLevels(drumming(6, 0.6)));

      expect(moves.take(6), [
        (5, -1),
        (10, 1),
        (35, -1),
        (40, 1),
        (65, -1),
        (70, 1),
      ]);
    });

    test('starts to rise and to fall at most twice a second', () {
      for (final (rate, level) in [(6.0, 0.6), (8.0, 0.7), (12.0, 0.9)]) {
        final moves = movesOf(audioLoudnessLevels(drumming(rate, level)));

        expect(
          moves.where((move) => move.$2 == 1).length,
          greaterThanOrEqualTo(19),
          reason: 'still pulses with $rate hits a second at $level',
        );
        for (final (start, _) in moves) {
          final second = [
            for (final (row, step) in moves)
              if (row >= start && row < start + audioBandFrameRate) step,
          ];
          expect(
            second.where((step) => step == 1).length,
            lessThanOrEqualTo(2),
            reason: 'rises in the second from row $start, $rate hits a second',
          );
          expect(
            second.where((step) => step == -1).length,
            lessThanOrEqualTo(2),
            reason: 'falls in the second from row $start, $rate hits a second',
          );
        }
      }
    });

    test('follows only the bands it is given', () {
      final energies = rows(held(1, 5), band: 40);

      expect(
        audioLoudnessLevels(energies, toBand: 15).every((l) => l == 0),
        isTrue,
      );
      expect(audioLoudnessLevels(energies, fromBand: 37), everyElement(1));
    });

    test('is silent throughout for silence', () {
      final levels = audioLoudnessLevels(Float32List(10 * audioBandCount));

      expect(levels.length, 10);
      expect(levels.every((level) => level == 0), isTrue);
    });
  });

  group('audioBandFrequency', () {
    test('names the middle of the band bandEnergies puts that tone in', () {
      // The lowest bands are narrower than an FFT bin, so a tone there
      // spreads into a neighbour.
      for (var band = 6; band < audioBandCount; band++) {
        final energies = bandEnergies(
          _tone(audioBandFrequency(band)),
          sampleRate: _sampleRate,
        );

        expect(_loudestBand(energies, 30), equals(band), reason: 'band $band');
      }
    });
  });
}
