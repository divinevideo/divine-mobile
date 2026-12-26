// ABOUTME: Finds the beats of a sound from its samples, where something in it
// ABOUTME: hits, and how fast it beats, for effects and snapping music loops.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Loudness values a second: one every 5 ms.
const int _frameRate = 200;

/// Frames in the stretches before and after a moment whose loudness
/// [_rises] compares: 50 ms, longer than a crackle and shorter than the gap
/// between two fast drum hits.
const int _riseFrames = _frameRate * 50 ~/ 1000;

/// How far below the loudest moment of a sound, in decibels, its rises stop
/// counting: quieter stretches rise from this floor instead.
const double _quietestLevel = 40;

/// The smallest rise that fires, in decibels of the weighted bands. The
/// drums of a song mastered loud rise by 3 to 5, a spoken word by 13 or more.
const double _weakestHit = 3;

/// How strong a hit has to be, against the strongest one around it (see
/// [_neighbourhood]): a hit right after a much louder one fades into it to
/// the ear, while a run of even hits all count.
const double _relativeHit = 0.5;

/// How far around a hit [_relativeHit] compares it.
const Duration _neighbourhood = Duration(milliseconds: 750);

/// Frames within which a hit is the strongest rise: 40 ms.
const int _hitReach = _frameRate * 40 ~/ 1000;

/// The shortest gap between two hits; of two closer ones, the stronger
/// stays. A bang often strikes twice.
const Duration _shortestGap = Duration(milliseconds: 150);

/// The beats in [samples], mono audio from -1 to 1 at [sampleRate] samples a
/// second, as times from its start: where the music hits.
///
/// Empty when nothing in the sound hits, such as silence or a flat tone.
///
/// A hit is where the sound gets clearly louder in its bass, mids or highs,
/// and stays louder for a moment: a drum, a word or a bang rises far more
/// than a crackle over in a few milliseconds. Measuring the bands apart finds
/// a kick even in a song mastered so loud that its overall level hardly
/// moves. Of the hits, those much weaker than one right around them fade
/// into it to the ear and fire nothing.
List<Duration> detectBeats(Float32List samples, {required int sampleRate}) =>
    analyzeOnsets(samples, sampleRate: sampleRate).hits;

/// Where [samples], mono audio from -1 to 1 at [sampleRate] samples a second,
/// hits, as [detectBeats] finds it, together with how sharply it gets louder
/// at every moment, which [TempoEvidence] reads the beat from.
OnsetAnalysis analyzeOnsets(Float32List samples, {required int sampleRate}) {
  if (sampleRate < _frameRate * 4) return OnsetAnalysis.none;
  final rises = _rises(samples, sampleRate);
  if (rises == null) return OnsetAnalysis.none;
  // A frame is a whole number of samples, so at 44.1 kHz it lasts 220 samples,
  // 4.99 ms: timing frames as 5 ms would drift the beats late.
  final hop = sampleRate ~/ _frameRate;
  return OnsetAnalysis(
    hits: [
      for (final hit in _hits(rises))
        Duration(
          microseconds:
              hit * hop * Duration.microsecondsPerSecond ~/ sampleRate,
        ),
    ],
    strength: rises,
    frameSeconds: hop / sampleRate,
  );
}

/// Where a stretch of sound hits, and how sharply it gets louder at every
/// moment of it.
class OnsetAnalysis {
  /// Creates the analysis of a stretch of sound.
  const OnsetAnalysis({
    required this.hits,
    required this.strength,
    required this.frameSeconds,
  });

  /// The analysis of a sound that never hits: silence, or too few samples.
  static final none = OnsetAnalysis(
    hits: const [],
    strength: Float32List(0),
    frameSeconds: 1 / _frameRate,
  );

  /// Where the sound hits, as [detectBeats] returns them.
  final List<Duration> hits;

  /// How much louder, in weighted decibels, the sound gets at each frame,
  /// one every [frameSeconds] from its start; zero where it does not.
  final Float32List strength;

  /// How long one frame of [strength] lasts: a whole number of samples, so
  /// about 5 ms.
  final double frameSeconds;
}

/// The slowest steady beat [estimateTempo] looks for, in beats a minute.
const double _slowestBeatsPerMinute = 60;

/// The fastest steady beat [estimateTempo] looks for, in beats a minute: a
/// faster pulse is read as half as fast, which is how it is counted.
const double _fastestBeatsPerMinute = 200;

/// The tempo [estimateTempo] leans towards when a sound fits two tempos an
/// octave apart: 120 beats a minute, the most common in popular music.
const double _likeliestBeatsPerMinute = 120;

/// How far, in octaves, the lean towards [_likeliestBeatsPerMinute] reaches.
const double _tempoLeanOctaves = 1;

/// How many beats on [TempoEvidence] compares each moment with: the beat a
/// whole bar on is a sharper measure of its length than the next one.
const int _beatsCompared = 4;

/// How alike, from 0 to 1, the sound has to be one beat on for its beat to
/// count as steady: drums reach 0.4 and more, talk and noise stay near 0.
const double _steadyConfidence = 0.2;

/// How much like itself a sound is at each distance in time, summed over
/// the stretches of it analysed so far: what [estimateTempo] reads the beat
/// from.
///
/// The sums of stretches of one sound add up, so a long sound can be read a
/// piece at a time and its beat estimated from all of them.
class TempoEvidence {
  TempoEvidence._({
    required this.frameSeconds,
    required Float64List products,
    required Float64List pairs,
    required double energy,
    required int frames,
  }) : _products = products,
       _pairs = pairs,
       _energy = energy,
       _frames = frames;

  /// The evidence in [strength], an [OnsetAnalysis.strength] whose frames
  /// last [frameSeconds].
  factory TempoEvidence.of(
    Float32List strength, {
    required double frameSeconds,
  }) {
    final lags = _longestLag(frameSeconds) + 1;
    final products = Float64List(lags);
    final pairs = Float64List(lags);
    final frames = strength.length;
    if (frames == 0) {
      return TempoEvidence._(
        frameSeconds: frameSeconds,
        products: products,
        pairs: pairs,
        energy: 0,
        frames: 0,
      );
    }
    var mean = 0.0;
    for (final value in strength) {
      mean += value;
    }
    mean /= frames;
    final centred = Float64List(frames);
    var energy = 0.0;
    for (var i = 0; i < frames; i++) {
      final value = strength[i] - mean;
      centred[i] = value;
      energy += value * value;
    }
    for (var lag = 0; lag < lags && lag < frames; lag++) {
      var sum = 0.0;
      for (var i = 0; i + lag < frames; i++) {
        sum += centred[i] * centred[i + lag];
      }
      products[lag] = sum;
      pairs[lag] = (frames - lag).toDouble();
    }
    return TempoEvidence._(
      frameSeconds: frameSeconds,
      products: products,
      pairs: pairs,
      energy: energy,
      frames: frames,
    );
  }

  /// How long one frame lasts, the unit of the distances compared.
  final double frameSeconds;

  final Float64List _products;
  final Float64List _pairs;
  final double _energy;
  final int _frames;

  /// The evidence of this stretch and [other], a stretch of the same sound.
  TempoEvidence operator +(TempoEvidence other) {
    if (other._frames == 0) return this;
    if (_frames == 0) return other;
    final lags = math.min(_products.length, other._products.length);
    final products = Float64List(lags);
    final pairs = Float64List(lags);
    for (var i = 0; i < lags; i++) {
      products[i] = _products[i] + other._products[i];
      pairs[i] = _pairs[i] + other._pairs[i];
    }
    return TempoEvidence._(
      frameSeconds: frameSeconds,
      products: products,
      pairs: pairs,
      energy: _energy + other._energy,
      frames: _frames + other._frames,
    );
  }

  /// How alike, from -1 to 1, the sound is to itself [lag] frames on.
  double _correlation(int lag) {
    if (_energy <= 0 || lag >= _pairs.length || _pairs[lag] == 0) return 0;
    return (_products[lag] / _pairs[lag]) / (_energy / _frames);
  }

  static int _longestLag(double frameSeconds) =>
      (_beatsCompared * 60 / _slowestBeatsPerMinute / frameSeconds).ceil() + 2;
}

/// How fast a sound beats: one beat every [beat].
class BeatTempo extends Equatable {
  /// Creates a tempo of one beat every [beat], estimated with [confidence].
  const BeatTempo({required this.beat, required this.confidence});

  /// How long one beat lasts.
  final Duration beat;

  /// How alike, from 0 to 1, the sound is one beat on: how sure the estimate
  /// is.
  final double confidence;

  /// The beats a minute.
  double get beatsPerMinute =>
      60 * Duration.microsecondsPerSecond / beat.inMicroseconds;

  /// Whether the sound beats steadily enough to snap to its beat.
  bool get isSteady => confidence >= _steadyConfidence;

  @override
  List<Object?> get props => [beat, confidence];
}

/// The beat of the sound [evidence] was gathered from, or `null` when it
/// has none at all, such as silence or a single bang, or the stretch is too
/// short to hold [_beatsCompared] of them.
///
/// The beat is the distance at which the sound is most like itself, between
/// [_slowestBeatsPerMinute] and [_fastestBeatsPerMinute] and leaning towards
/// [_likeliestBeatsPerMinute] when two tempos an octave apart fit. Its
/// length is then read again a bar on, where an error a beat long would be
/// four times as large, so a loop many beats long still closes on the beat.
/// Whether the beat is steady enough to use is [BeatTempo.isSteady].
BeatTempo? estimateTempo(TempoEvidence evidence) {
  final frameSeconds = evidence.frameSeconds;
  final shortest = math.max(
    1,
    (60 / _fastestBeatsPerMinute / frameSeconds).floor(),
  );
  final longest = (60 / _slowestBeatsPerMinute / frameSeconds).ceil();
  if (evidence._energy <= 0 || evidence._pairs.length <= longest + 1) {
    return null;
  }

  var best = -1;
  var bestScore = 0.0;
  for (var lag = shortest; lag <= longest; lag++) {
    final r = evidence._correlation(lag);
    if (r <= 0 ||
        r < evidence._correlation(lag - 1) ||
        r < evidence._correlation(lag + 1)) {
      continue;
    }
    final octaves =
        math.log(60 / (lag * frameSeconds) / _likeliestBeatsPerMinute) /
        math.ln2 /
        _tempoLeanOctaves;
    final score = r * math.exp(-0.5 * octaves * octaves);
    if (score > bestScore) {
      bestScore = score;
      best = lag;
    }
  }
  // A stretch shorter than _beatsCompared beats is no tempo yet.
  if (best < 0 || evidence._frames < best * _beatsCompared) return null;

  final confidence = evidence._correlation(best);
  var frames = _peakNear(evidence, best);
  for (final beats in [2, _beatsCompared]) {
    final near = (frames * beats).round();
    if (near + 2 >= evidence._pairs.length) break;
    var peak = near;
    for (var lag = near - 2; lag <= near + 2; lag++) {
      if (evidence._correlation(lag) > evidence._correlation(peak)) peak = lag;
    }
    // A bar on, a sound that drifts or changes its beat no longer lines up:
    // keep the shorter reading rather than one from a weak echo.
    if (evidence._correlation(peak) < confidence / 2) break;
    frames = _peakNear(evidence, peak) / beats;
  }
  return BeatTempo(
    beat: Duration(
      microseconds: (frames * frameSeconds * Duration.microsecondsPerSecond)
          .round(),
    ),
    confidence: confidence,
  );
}

/// Where between whole frames the peak of [evidence] at [lag] lies: the top
/// of the parabola through it and its neighbours.
double _peakNear(TempoEvidence evidence, int lag) {
  final before = evidence._correlation(lag - 1);
  final at = evidence._correlation(lag);
  final after = evidence._correlation(lag + 1);
  final curve = before - 2 * at + after;
  if (curve >= 0) return lag.toDouble();
  return lag + 0.5 * (before - after) / curve;
}

/// The frames of the hits in [rises]: the strongest rise within
/// [_hitReach], [_weakestHit] or more, at least [_relativeHit] of the
/// strongest within [_neighbourhood], and [_shortestGap] from any stronger
/// hit.
List<int> _hits(List<double> rises) {
  final around = _neighbourhood.inMilliseconds * _frameRate ~/ 1000;
  final candidates = <int>[];
  for (var i = 0; i < rises.length; i++) {
    if (rises[i] < _weakestHit || !_isPeak(rises, i, _hitReach)) continue;
    var strongest = 0.0;
    final to = math.min(rises.length - 1, i + around);
    for (var j = math.max(0, i - around); j <= to; j++) {
      strongest = math.max(strongest, rises[j]);
    }
    if (rises[i] >= _relativeHit * strongest) candidates.add(i);
  }

  final gap = _shortestGap.inMilliseconds * _frameRate ~/ 1000;
  final hits = <int>[];
  for (final candidate
      in candidates..sort((a, b) => rises[b].compareTo(rises[a]))) {
    if (hits.every((hit) => (hit - candidate).abs() >= gap)) {
      hits.add(candidate);
    }
  }
  return hits..sort();
}

/// Whether [values] peaks at [index] within [reach] frames; the first of
/// equal ones wins, so a flat top counts once.
bool _isPeak(List<double> values, int index, int reach) {
  final to = math.min(values.length - 1, index + reach);
  for (var j = math.max(0, index - reach); j <= to; j++) {
    if (values[j] > values[index] ||
        (values[j] == values[index] && j < index)) {
      return false;
    }
  }
  return true;
}

/// How much louder, in decibels, the sound gets at each of [_frameRate]
/// frames a second: the bands' rises from the [_riseFrames] before a frame
/// to the [_riseFrames] from it on, weighted; `null` for a silent sound.
Float32List? _rises(Float32List samples, int sampleRate) {
  final hop = sampleRate ~/ _frameRate;
  final frames = samples.length ~/ hop;
  if (frames == 0) return null;
  // The kick drum hits hardest, so the bass weighs most.
  final bands = [
    (filters: [_Biquad.lowPass(150, sampleRate)], weight: 1.0),
    (
      filters: [
        _Biquad.highPass(150, sampleRate),
        _Biquad.lowPass(2000, sampleRate),
      ],
      weight: 0.5,
    ),
    (filters: [_Biquad.highPass(2000, sampleRate)], weight: 0.3),
  ];

  // Each band's energy summed up to each frame, for the mean of any stretch.
  final energies = <List<double>>[];
  var loudest = 0.0;
  for (final band in bands) {
    final summed = List<double>.filled(frames + 1, 0);
    for (var frame = 0; frame < frames; frame++) {
      var sum = 0.0;
      for (var i = frame * hop; i < (frame + 1) * hop; i++) {
        var value = samples[i];
        for (final filter in band.filters) {
          value = filter.process(value);
        }
        sum += value * value;
      }
      summed[frame + 1] = summed[frame] + sum / hop;
    }
    energies.add(summed);
    for (var frame = 0; frame <= frames; frame++) {
      final from = math.max(0, frame - _riseFrames);
      final mean = (summed[frame] - summed[from]) / _riseFrames;
      if (mean > loudest) loudest = mean;
    }
  }
  // Quieter than about -50 dBFS throughout.
  if (loudest < 1e-5) return null;

  // Every band rises from the same floor, below the loudest moment of the
  // loudest band: a quiet band, or a quiet stretch, rises little however
  // suddenly it moves.
  final floor = loudest * math.pow(10, -_quietestLevel / 10);
  final rises = Float32List(frames);
  for (var b = 0; b < bands.length; b++) {
    final summed = energies[b];
    double level(int from, int to) {
      final start = math.max(0, from);
      final end = math.min(frames, to);
      final mean = (summed[end] - summed[start]) / (end - start);
      return 10 * math.log(floor + mean) / math.ln10;
    }

    for (var frame = 1; frame < frames; frame++) {
      final before = level(frame - _riseFrames, frame);
      final after = level(frame, frame + _riseFrames);
      rises[frame] += bands[b].weight * math.max(0, after - before);
    }
  }
  return rises;
}

class _Biquad {
  _Biquad._(this._b0, this._b1, this._b2, this._a1, this._a2);

  factory _Biquad.lowPass(double frequency, int sampleRate) {
    final (cos, alpha) = _shape(frequency, sampleRate);
    final a0 = 1 + alpha;
    return _Biquad._(
      (1 - cos) / 2 / a0,
      (1 - cos) / a0,
      (1 - cos) / 2 / a0,
      -2 * cos / a0,
      (1 - alpha) / a0,
    );
  }

  factory _Biquad.highPass(double frequency, int sampleRate) {
    final (cos, alpha) = _shape(frequency, sampleRate);
    final a0 = 1 + alpha;
    return _Biquad._(
      (1 + cos) / 2 / a0,
      -(1 + cos) / a0,
      (1 + cos) / 2 / a0,
      -2 * cos / a0,
      (1 - alpha) / a0,
    );
  }

  static (double, double) _shape(double frequency, int sampleRate) {
    final w0 = 2 * math.pi * frequency / sampleRate;
    return (math.cos(w0), math.sin(w0) / (2 * math.sqrt1_2));
  }

  final double _b0;
  final double _b1;
  final double _b2;
  final double _a1;
  final double _a2;
  double _x1 = 0;
  double _x2 = 0;
  double _y1 = 0;
  double _y2 = 0;

  double process(double x) {
    final y = _b0 * x + _b1 * _x1 + _b2 * _x2 - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }
}
