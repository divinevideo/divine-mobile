// ABOUTME: Measures how loud a sound is in each of its frequency bands over
// ABOUTME: time, and turns that into the levels an audio visualizer draws.

import 'dart:math' as math;
import 'dart:typed_data';

/// Rows of band energies a second: one per frame of a 60 fps display.
const int audioBandFrameRate = 60;

/// How many frequency bands [bandEnergies] measures. A visualizer with fewer
/// bands merges neighbouring ones, see [audioVisualizerLevels].
const int audioBandCount = 48;

/// How many rows of band energies cover a video ending at [end],
/// [audioBandFrameRate] a second; a part of a row counts as one.
int audioBandRowsUntil(Duration end) =>
    math.max(0, (end.inMicroseconds * audioBandFrameRate / 1e6).ceil());

/// The lowest frequency the bands start at, in hertz: below it a phone
/// speaker plays almost nothing.
const double _lowestFrequency = 40;

/// The highest frequency the bands reach, in hertz. The bands are the same
/// whatever a file's sample rate, so the energies of files of different rates
/// add up band by band; bands above what a file holds stay silent.
const double _highestFrequency = 16000;

/// How long the stretch of sound is that each row looks at: about 45 ms, long
/// enough to tell low notes apart and short enough to follow a drum.
const double _windowSeconds = 0.045;

/// How far below the loudest moment of the video, in decibels, a band counts
/// as silent in [audioVisualizerLevels], for the calmest and the liveliest
/// reaction: a narrower range lets the bars swing further between quiet and
/// loud.
const double _calmLevelRange = 54;
const double _livelyLevelRange = 30;

/// How much louder the bands get per octave in [audioVisualizerLevels], in
/// decibels: music carries far less energy in its highs than in its bass, and
/// without the lift the right half of a visualizer would hardly move.
const double _tiltPerOctave = 2;

/// How far a level may fall in a second in [audioVisualizerLevels], for the
/// calmest and the liveliest reaction. In the middle a bar drops from the top
/// to nothing in a third of a second instead of flickering with every dip of
/// the sound.
const double _calmFallPerSecond = 1.5;
const double _livelyFallPerSecond = 6;

/// How far a level may rise in a second in [audioVisualizerLevels] at the
/// calmest reaction, and halfway to the middle. From the middle on a bar
/// rises at once.
const double _calmRisePerSecond = 8;
const double _halfCalmRisePerSecond = 64;

/// The energy of each of [audioBandCount] frequency bands in [samples], mono
/// audio from -1 to 1 at [sampleRate] samples a second, [audioBandFrameRate]
/// rows a second: row `row` measures the sound around `row /
/// audioBandFrameRate` seconds. The energy of `band` in `row` is at `row *
/// audioBandCount + band`.
///
/// The bands are spaced evenly in pitch, each a fraction of an octave wide,
/// from [_lowestFrequency] up. An energy is the summed power of the band, not
/// a level, so the energies of several sounds playing at once add up. It is
/// scaled by the window, so a sound measures the same at any sample rate.
Float32List bandEnergies(Float32List samples, {required int sampleRate}) {
  if (sampleRate <= 0 || samples.isEmpty) return Float32List(0);
  final size = _windowSize(sampleRate);
  final window = Float64List(size);
  var windowPower = 0.0;
  for (var i = 0; i < size; i++) {
    window[i] = 0.5 - 0.5 * math.cos(2 * math.pi * i / (size - 1));
    windowPower += window[i] * window[i];
  }
  // By Parseval the power of a window's FFT grows with the window's length
  // times its summed squares, and the window is longer at higher rates.
  final scale = 1 / (size * windowPower);
  final bins = _bandBins(size, sampleRate);
  final rows = (samples.length * audioBandFrameRate / sampleRate).ceil().clamp(
    1,
    1 << 30,
  );
  final energies = Float32List(rows * audioBandCount);
  final real = Float64List(size);
  final imaginary = Float64List(size);
  final power = Float64List(size ~/ 2 + 1);

  for (var row = 0; row < rows; row++) {
    final center = (row * sampleRate / audioBandFrameRate).round();
    final start = center - size ~/ 2;
    for (var i = 0; i < size; i++) {
      final at = start + i;
      real[i] = at >= 0 && at < samples.length ? samples[at] * window[i] : 0;
      imaginary[i] = 0;
    }
    _fft(real, imaginary);
    for (var bin = 0; bin < power.length; bin++) {
      power[bin] =
          (real[bin] * real[bin] + imaginary[bin] * imaginary[bin]) * scale;
    }
    for (var band = 0; band < audioBandCount; band++) {
      var sum = 0.0;
      for (final (bin, share) in bins[band]) {
        sum += power[bin] * share;
      }
      energies[row * audioBandCount + band] = sum;
    }
  }
  return energies;
}

/// The levels an audio visualizer of [bandCount] bands draws for [energies],
/// band energies from [bandEnergies] (or several of them added up), row
/// after row: from 0 (silent) to 1 (the loudest moment), in the same rows.
///
/// Neighbouring bands are merged into [bandCount] bands, each at the mean
/// energy of the bands it covers: a [bandCount] that does not divide
/// [audioBandCount] merges one band into some and two into others, and a
/// sum would draw every other bar 3 dB taller. A level follows the loudness
/// in decibels, measured against the loudest band of the loudest row, so a
/// quiet video moves as much as a loud one. With [loudestWithin], that row is
/// looked for among the first [loudestWithin] rows only, unless none of them
/// sounds: a louder row past them is at the top.
///
/// [reaction] runs from 0 (calm) to 1 (lively): the livelier, the further a
/// bar swings between quiet and loud and the faster it falls; below the
/// middle it also rises gently. At 0.5 it covers 42 dB, falls three levels a
/// second and rises at once.
Float32List audioVisualizerLevels(
  Float32List energies, {
  required int bandCount,
  double reaction = 0.5,
  int? loudestWithin,
}) {
  final lively = reaction.clamp(0.0, 1.0);
  final levelRange =
      _calmLevelRange + (_livelyLevelRange - _calmLevelRange) * lively;
  final fall =
      _calmFallPerSecond *
      math.pow(_livelyFallPerSecond / _calmFallPerSecond, lively) /
      audioBandFrameRate;
  final rise = lively >= 0.5
      ? double.infinity
      : _calmRisePerSecond *
            math.pow(_halfCalmRisePerSecond / _calmRisePerSecond, lively * 2) /
            audioBandFrameRate;
  final rows = energies.length ~/ audioBandCount;
  final levels = Float32List(rows * bandCount);
  if (rows == 0 || bandCount <= 0) return levels;

  final decibels = Float64List(rows * bandCount);
  final referenceRows = loudestWithin ?? rows;
  var loudest = double.negativeInfinity;
  var loudestAnywhere = double.negativeInfinity;
  for (var row = 0; row < rows; row++) {
    for (var band = 0; band < bandCount; band++) {
      final from = band * audioBandCount ~/ bandCount;
      final to = math.max(from + 1, (band + 1) * audioBandCount ~/ bandCount);
      var sum = 0.0;
      for (var fine = from; fine < to; fine++) {
        sum += energies[row * audioBandCount + fine];
      }
      // The octave of the band's middle above the lowest band.
      final octave = (from + to) / 2 / audioBandCount * _octaves;
      final value = sum > 0
          ? 10 * math.log(sum / (to - from)) / math.ln10 +
                _tiltPerOctave * octave
          : double.negativeInfinity;
      decibels[row * bandCount + band] = value;
      if (value > loudestAnywhere) loudestAnywhere = value;
      if (row < referenceRows && value > loudest) loudest = value;
    }
  }
  if (loudest == double.negativeInfinity) loudest = loudestAnywhere;
  if (loudest == double.negativeInfinity) return levels;

  for (var band = 0; band < bandCount; band++) {
    var previous = 0.0;
    for (var row = 0; row < rows; row++) {
      final value = decibels[row * bandCount + band];
      final level = ((value - loudest + levelRange) / levelRange).clamp(
        0.0,
        1.0,
      );
      previous = level.clamp(previous - fall, previous + rise);
      levels[row * bandCount + band] = previous;
    }
  }
  return levels;
}

/// How many seconds of the sound the bars of [audioTimelineLevels] show: long
/// enough for a few words, short enough that the bars visibly travel.
const double _timelineSeconds = 2.4;

/// What the energy of a bar in [audioTimelineLevels] is raised to, against the
/// loudest, for the calmest and the liveliest reaction. At a half a bar is as
/// high as the sound's amplitude, where loud syllables stand out from quiet
/// ones; below it the quiet ones come up. In decibels, as
/// [audioVisualizerLevels] measures, speech would draw every syllable about
/// as high.
const double _calmTimelineExponent = 0.25;
const double _livelyTimelineExponent = 0.55;

/// The levels of [barCount] bars that show how loud the whole sound of
/// [energies], band energies from [bandEnergies] (or several of them added
/// up), is around each row, row after row: from 0 (silent) to 1 (the loudest
/// moment), in the same rows.
///
/// The bars are moments of the sound side by side, [_timelineSeconds] of them,
/// with the row's own moment in the middle, so the sound travels from right
/// to left through them. Each bar is the mean loudness of its share of that
/// time, against the loudest such share of the video. Before the first row
/// and after the last one it is silent.
///
/// With [loudestWithin], the rows before it are drawn as if the sound ended
/// there, as it does in an export that stops there: the loudest share is
/// looked for among them, unless none of them sounds, and what comes after
/// them does not show. The rows past them show the whole sound.
///
/// [reaction] runs from 0 (calm) to 1 (lively): the livelier, the further a
/// bar swings between quiet and loud.
Float32List audioTimelineLevels(
  Float32List energies, {
  required int barCount,
  double reaction = 0.5,
  int? loudestWithin,
}) {
  final rows = energies.length ~/ audioBandCount;
  final levels = Float32List(math.max(0, rows * barCount));
  if (levels.isEmpty) return levels;

  // The energy of all rows before each row, so the mean of any stretch of
  // rows is one subtraction.
  final before = Float64List(rows + 1);
  for (var row = 0; row < rows; row++) {
    var sum = 0.0;
    for (var band = 0; band < audioBandCount; band++) {
      sum += energies[row * audioBandCount + band];
    }
    before[row + 1] = before[row] + sum;
  }
  // The energy up to [position], in rows, of a sound that ends at row [end].
  // A row stands for the half row on either side of it.
  double energyUntil(double position, int end) {
    final at = (position + 0.5).clamp(0.0, end.toDouble());
    final row = at.floor();
    return row == end
        ? before[end]
        : before[row] + (at - row) * (before[row + 1] - before[row]);
  }

  final barRows = _timelineSeconds * audioBandFrameRate / barCount;
  double energyAround(double position, int end) =>
      (energyUntil(position + barRows / 2, end) -
          energyUntil(position - barRows / 2, end)) /
      barRows;

  final cut = (loudestWithin ?? rows).clamp(0, rows);
  double loudestUntil(int end) {
    var loudest = 0.0;
    for (var row = 0; row < end; row++) {
      loudest = math.max(loudest, energyAround(row.toDouble(), end));
    }
    return loudest;
  }

  var loudest = loudestUntil(cut);
  if (loudest <= 0) loudest = loudestUntil(rows);
  if (loudest <= 0) return levels;

  final exponent =
      _calmTimelineExponent +
      (_livelyTimelineExponent - _calmTimelineExponent) *
          reaction.clamp(0.0, 1.0);
  for (var row = 0; row < rows; row++) {
    final end = row < cut ? cut : rows;
    for (var bar = 0; bar < barCount; bar++) {
      final energy = energyAround(
        row + (bar + 0.5 - barCount / 2) * barRows,
        end,
      );
      if (energy <= 0) continue;
      levels[row * barCount + bar] = math.min(
        1,
        math.pow(energy / loudest, exponent).toDouble(),
      );
    }
  }
  return levels;
}

/// How far below the loudest moment of the video, in decibels, a sound counts
/// as silent in [audioLoudnessLevels]: narrow, so an effect that follows it
/// swings clearly between the quiet and the loud parts.
const double _loudnessRange = 24;

/// How far a level may rise and fall in a second in [audioLoudnessLevels]: it
/// climbs from nothing to the top in a tenth of a second and sinks back in
/// 0.4 s, so a full swing takes half a second at least.
const double _loudnessRisePerSecond = 10;
const double _loudnessFallPerSecond = 2.5;

/// How soon, in seconds, a level in [audioLoudnessLevels] may start to rise
/// again after it last started to rise, and fall again after it last started
/// to fall: as long as a full swing up and back down. A small swing can turn
/// back sooner than a full one; without the wait, drumming makes the level
/// wobble several times a second. With it, an effect that follows the sound
/// pulses at most twice a second, however small the swing, so it moves with
/// the music rather than jittering.
const double _loudnessPulseSeconds =
    1 / _loudnessRisePerSecond + 1 / _loudnessFallPerSecond;

/// How loud the bands [fromBand] up to [toBand] (not included) of
/// [energies], band energies from [bandEnergies] (or several of them added
/// up), are row after row: one level a row, from 0 (silent) to 1 (the
/// loudest row).
///
/// A level follows the summed energy of the bands in decibels, measured
/// against the loudest row of those bands, so a quiet bass line swings as far
/// as a loud one. With [loudestWithin], that row is looked for among the first
/// [loudestWithin] rows only, unless none of them sounds: a louder row past
/// them is at the top. It rises and falls no faster and turns back no more often
/// than an effect may pulse, holding still at a peak or a dip until it may;
/// see [_loudnessRisePerSecond] and [_loudnessPulseSeconds]. A sound silent
/// throughout is 0 everywhere.
Float32List audioLoudnessLevels(
  Float32List energies, {
  int fromBand = 0,
  int toBand = audioBandCount,
  int? loudestWithin,
}) {
  final rows = energies.length ~/ audioBandCount;
  final levels = Float32List(rows);
  final from = fromBand.clamp(0, audioBandCount);
  final to = toBand.clamp(from, audioBandCount);
  if (rows == 0 || from == to) return levels;

  final decibels = Float64List(rows);
  final referenceRows = loudestWithin ?? rows;
  var loudest = double.negativeInfinity;
  var loudestAnywhere = double.negativeInfinity;
  for (var row = 0; row < rows; row++) {
    var sum = 0.0;
    for (var band = from; band < to; band++) {
      sum += energies[row * audioBandCount + band];
    }
    final value = sum > 0
        ? 10 * math.log(sum) / math.ln10
        : double.negativeInfinity;
    decibels[row] = value;
    if (value > loudestAnywhere) loudestAnywhere = value;
    if (row < referenceRows && value > loudest) loudest = value;
  }
  if (loudest == double.negativeInfinity) loudest = loudestAnywhere;
  if (loudest == double.negativeInfinity) return levels;

  const rise = _loudnessRisePerSecond / audioBandFrameRate;
  const fall = _loudnessFallPerSecond / audioBandFrameRate;
  double levelOf(int row) =>
      ((decibels[row] - loudest + _loudnessRange) / _loudnessRange).clamp(
        0.0,
        1.0,
      );
  final pulseRows = (_loudnessPulseSeconds * audioBandFrameRate).round();
  var previous = levelOf(0);
  // Which way the level moves, and the rows its current move and the one
  // before began on. Turning back starts a move the same way as the one
  // before, so the level holds still until that one began a pulse ago.
  var direction = 0.0;
  var moveStart = -pulseRows;
  var previousMoveStart = -pulseRows;
  for (var row = 0; row < rows; row++) {
    var level = levelOf(row).clamp(previous - fall, previous + rise);
    final step = (level - previous).sign;
    if (step != 0 && step != direction) {
      if (row - previousMoveStart < pulseRows) {
        level = previous;
      } else {
        direction = step;
        previousMoveStart = moveStart;
        moveStart = row;
      }
    }
    previous = level;
    levels[row] = level;
  }
  return levels;
}

/// The middle of [band] of the [audioBandCount] bands [bandEnergies]
/// measures, in hertz: halfway in pitch between its edges.
double audioBandFrequency(int band) => _bandEdge(band + 0.5);

/// The frequency [position] bands up from [_lowestFrequency], in hertz: the
/// bands are spaced evenly in pitch, so band `b` runs from `_bandEdge(b)` to
/// `_bandEdge(b + 1)`.
double _bandEdge(double position) =>
    _lowestFrequency *
    math.pow(_highestFrequency / _lowestFrequency, position / audioBandCount);

/// How many octaves the bands span.
final double _octaves =
    math.log(_highestFrequency / _lowestFrequency) / math.ln2;

/// The window length for [sampleRate]: the power of two nearest to
/// [_windowSeconds], as the FFT needs.
int _windowSize(int sampleRate) {
  final ideal = sampleRate * _windowSeconds;
  var size = 64;
  while (size * 2 <= ideal * 1.5) {
    size *= 2;
  }
  return size;
}

/// For every band, the FFT bins it covers and how much of each: a bin
/// stands for the frequencies within half a bin of its own, and counts by the
/// share of that range inside the band. A band narrower than a bin, as the
/// lowest ones are, so takes a matching part of the bin around it instead of
/// all of it or none.
List<List<(int, double)>> _bandBins(int size, int sampleRate) {
  final binWidth = sampleRate / size;
  final lastBin = size ~/ 2;
  return [
    for (var band = 0; band < audioBandCount; band++)
      _binsBetween(
        _bandEdge(band.toDouble()),
        _bandEdge(band + 1.0),
        binWidth,
        lastBin,
      ),
  ];
}

/// The bins of [binWidth] hertz that cover [low] to [high] hertz, each with
/// the share of it inside that range; see [_bandBins].
List<(int, double)> _binsBetween(
  double low,
  double high,
  double binWidth,
  int lastBin,
) {
  final first = (low / binWidth + 0.5).floor().clamp(0, lastBin);
  final last = (high / binWidth + 0.5).floor().clamp(0, lastBin);
  return [
    for (var bin = first; bin <= last; bin++)
      if (math.min(high, (bin + 0.5) * binWidth) -
              math.max(low, (bin - 0.5) * binWidth) >
          0)
        (
          bin,
          (math.min(high, (bin + 0.5) * binWidth) -
                  math.max(low, (bin - 0.5) * binWidth)) /
              binWidth,
        ),
  ];
}

/// An in-place radix-2 FFT of the complex signal [real] + i [imaginary],
/// whose length is a power of two.
void _fft(Float64List real, Float64List imaginary) {
  final n = real.length;
  for (var i = 1, j = 0; i < n; i++) {
    var bit = n >> 1;
    for (; j & bit != 0; bit >>= 1) {
      j ^= bit;
    }
    j ^= bit;
    if (i < j) {
      final r = real[i];
      real[i] = real[j];
      real[j] = r;
      final m = imaginary[i];
      imaginary[i] = imaginary[j];
      imaginary[j] = m;
    }
  }
  for (var length = 2; length <= n; length <<= 1) {
    final angle = -2 * math.pi / length;
    final stepReal = math.cos(angle);
    final stepImaginary = math.sin(angle);
    for (var start = 0; start < n; start += length) {
      var twiddleReal = 1.0;
      var twiddleImaginary = 0.0;
      for (var k = 0; k < length ~/ 2; k++) {
        final a = start + k;
        final b = a + length ~/ 2;
        final br = real[b] * twiddleReal - imaginary[b] * twiddleImaginary;
        final bi = real[b] * twiddleImaginary + imaginary[b] * twiddleReal;
        real[b] = real[a] - br;
        imaginary[b] = imaginary[a] - bi;
        real[a] += br;
        imaginary[a] += bi;
        final nextReal =
            twiddleReal * stepReal - twiddleImaginary * stepImaginary;
        twiddleImaginary =
            twiddleReal * stepImaginary + twiddleImaginary * stepReal;
        twiddleReal = nextReal;
      }
    }
  }
}
