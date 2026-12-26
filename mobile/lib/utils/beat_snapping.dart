// ABOUTME: Snaps the start of a music loop onto the beats of its sound and
// ABOUTME: its length onto whole beats, so the loop closes on the beat.

import 'dart:math' as math;

/// How far from a hit the start of a loop snaps onto it: a little less than
/// the shortest gap between two hits, so between sparse hits the start still
/// moves freely.
const Duration loopStartSnapReach = Duration(milliseconds: 120);

/// The hit of [onsets], in order, nearest to [position] and no further than
/// [reach] from it, or `null` when there is none that close.
Duration? nearestOnset(
  List<Duration> onsets,
  Duration position, {
  Duration reach = loopStartSnapReach,
}) {
  if (onsets.isEmpty) return null;
  var low = 0;
  var high = onsets.length;
  while (low < high) {
    final middle = (low + high) >> 1;
    if (onsets[middle] < position) {
      low = middle + 1;
    } else {
      high = middle;
    }
  }
  Duration? nearest;
  for (final index in [low - 1, low]) {
    if (index < 0 || index >= onsets.length) continue;
    final onset = onsets[index];
    if ((onset - position).abs() > reach) continue;
    if (nearest == null ||
        (onset - position).abs() < (nearest - position).abs()) {
      nearest = onset;
    }
  }
  return nearest;
}

/// The loop length nearest to [length] that is a whole number of [beat]s,
/// [shortest] or longer and [longest] or shorter, so a loop starting on a
/// beat ends on one.
///
/// When not even one beat fits between [shortest] and [longest], [length]
/// itself comes back, kept between them.
Duration snapLoopLength(
  Duration length, {
  required Duration beat,
  required Duration shortest,
  required Duration longest,
}) {
  final kept = _clamp(length, shortest, longest);
  if (beat <= Duration.zero) return kept;
  final fewest = (shortest.inMicroseconds / beat.inMicroseconds).ceil().clamp(
    1,
    1 << 30,
  );
  final most = longest.inMicroseconds ~/ beat.inMicroseconds;
  if (most < fewest) return kept;
  final beats = (length.inMicroseconds / beat.inMicroseconds).round().clamp(
    fewest,
    most,
  );
  return beat * beats;
}

/// How many [beat]s long a loop of [length] is, or `null` when it is not a
/// whole number of them.
int? beatsIn(Duration length, Duration beat) {
  if (beat <= Duration.zero || length <= Duration.zero) return null;
  final beats = (length.inMicroseconds / beat.inMicroseconds).round();
  if (beats < 1) return null;
  // One millisecond either way: the lengths come back from seconds as
  // doubles.
  final off = (length - beat * beats).abs();
  return off <= const Duration(milliseconds: 1) ? beats : null;
}

/// Where the beats of a sound [length] long fall, one every [beat], placed on
/// its [onsets] in order.
///
/// The first beat goes where the hits most often fall within a beat, so hits
/// between the beats, such as hi-hats, do not move the grid. Each next beat
/// sits on the hit nearest one [beat] on, if one lies within a sixth of a
/// beat, so the grid follows a sound whose tempo drifts; where no hit is that
/// near, as in a break or a stretch not read yet, it goes one beat on.
List<Duration> beatGrid(
  List<Duration> onsets, {
  required Duration beat,
  required Duration length,
}) {
  final period = beat.inMicroseconds;
  final end = length.inMicroseconds;
  if (period <= 0 || end <= 0) return const [];
  final reach = period ~/ 6;
  final beats = <Duration>[];
  var next = 0;
  var expected = onsets.isEmpty ? 0 : _likeliestPhase(onsets, period);
  while (expected <= end) {
    while (next < onsets.length &&
        onsets[next].inMicroseconds < expected - reach) {
      next++;
    }
    var at = expected;
    var nearest = reach + 1;
    for (
      var i = next;
      i < onsets.length && onsets[i].inMicroseconds <= expected + reach;
      i++
    ) {
      final off = (onsets[i].inMicroseconds - expected).abs();
      if (off < nearest) {
        nearest = off;
        at = onsets[i].inMicroseconds;
      }
    }
    if (at >= 0 && at <= end) beats.add(Duration(microseconds: at));
    expected = at + period;
  }
  return beats;
}

/// How far into a beat [period] microseconds long the most [onsets] fall,
/// counted in 5 ms steps and weighed with their neighbours 20 ms either way,
/// so hits a little early or late still count for the same beat.
int _likeliestPhase(List<Duration> onsets, int period) {
  const step = 5000;
  const spread = 4;
  final bins = math.max(1, period ~/ step);
  final counts = List<int>.filled(bins, 0);
  for (final onset in onsets) {
    counts[(onset.inMicroseconds % period) * bins ~/ period]++;
  }
  var best = 0;
  var bestScore = -1;
  for (var bin = 0; bin < bins; bin++) {
    var score = 0;
    for (var off = -spread; off <= spread; off++) {
      score += counts[(bin + off) % bins] * (spread + 1 - off.abs());
    }
    if (score > bestScore) {
      bestScore = score;
      best = bin;
    }
  }
  return (best * period + period ~/ 2) ~/ bins;
}

Duration _clamp(Duration value, Duration lowest, Duration highest) {
  if (value < lowest) return lowest;
  if (value > highest) return highest;
  return value;
}
