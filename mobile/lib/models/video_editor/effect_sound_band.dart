// ABOUTME: Which part of the video's sound an effect's strength follows, and
// ABOUTME: how loud each part is over the exported video.

import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:openvine/utils/audio_band_energies.dart';

/// The part of the video's sound an effect's strength follows (#11693): the
/// effect grows as that part gets louder and shrinks as it gets quieter.
enum EffectSoundBand {
  /// Everything that plays.
  whole(1),

  /// Up to 250 Hz: kick drums and bass lines.
  bass(2),

  /// 250 Hz to 4 kHz: voices, guitars, snares.
  mids(3),

  /// From 4 kHz: hi-hats, cymbals, sibilance.
  highs(4);

  const EffectSoundBand(this.param);

  /// What an effect's params store for this band; see
  /// `EditorVideoEffect.soundBandParam`.
  final int param;

  /// The band stored as [param], or `null` for none or anything unknown.
  static EffectSoundBand? of(Object? param) => param is num
      ? values.firstWhereOrNull((band) => band.param == param)
      : null;

  /// The first of the [audioBandCount] measured bands this one covers.
  int get firstBand => switch (this) {
    whole || bass => 0,
    mids => _midsFrom,
    highs => _highsFrom,
  };

  /// The measured band after the last one this one covers.
  int get endBand => switch (this) {
    whole || highs => audioBandCount,
    bass => _midsFrom,
    mids => _highsFrom,
  };
}

/// The first measured band whose middle lies at or above 250 Hz.
final int _midsFrom = _firstBandFrom(250);

/// The first measured band whose middle lies at or above 4 kHz.
final int _highsFrom = _firstBandFrom(4000);

int _firstBandFrom(double hertz) {
  var band = 0;
  while (band < audioBandCount && audioBandFrequency(band) < hertz) {
    band++;
  }
  return band;
}

/// How loud each [EffectSoundBand] of a video's sound is over the exported
/// video, read from its band [energies] (see `bandEnergies`): one level a
/// row, [audioBandFrameRate] rows a second, from 0 (silent) to 1 (the loudest
/// moment of that band within its first [loudestWithin] rows, or all of
/// them). See [audioLoudnessLevels].
class EffectSoundLevels {
  EffectSoundLevels._(this.energies, this.loudestWithin);

  /// The levels of [energies], kept for as long as the list lives, so every
  /// preview frame and every effect reads the levels of one band once. The
  /// first call for a list decides its [loudestWithin].
  factory EffectSoundLevels.of(Float32List energies, {int? loudestWithin}) =>
      _kept[energies] ??= EffectSoundLevels._(energies, loudestWithin);

  static final _kept = Expando<EffectSoundLevels>();

  /// [EffectSoundLevels.of] [energies], or `null` without any, as before the
  /// sound has been read.
  static EffectSoundLevels? maybeOf(
    Float32List? energies, {
    int? loudestWithin,
  }) => energies == null
      ? null
      : EffectSoundLevels.of(energies, loudestWithin: loudestWithin);

  /// How far apart two levels lie on the exported video.
  static const step = Duration(
    microseconds: Duration.microsecondsPerSecond ~/ audioBandFrameRate,
  );

  /// The band energies of everything that plays, on the exported video.
  final Float32List energies;

  /// How many of the first rows of [energies] the loudest moment is looked
  /// for in, or `null` for all of them. The editor's preview reads the sound
  /// past where the export stops and passes the rows before it, so its levels
  /// there are the export's.
  final int? loudestWithin;

  final _levels = <EffectSoundBand, Float32List>{};

  /// The levels of [band], row after row.
  Float32List levelsOf(EffectSoundBand band) =>
      _levels[band] ??= audioLoudnessLevels(
        energies,
        fromBand: band.firstBand,
        toBand: band.endBand,
        loudestWithin: loudestWithin,
      );

  /// How loud [band] is at [time] on the exported video, from 0 to 1, on a
  /// straight line between the rows around it. Past the last row it stays at
  /// the last row's level, and a sound without rows is silent.
  double at(EffectSoundBand band, Duration time) {
    final levels = levelsOf(band);
    if (levels.isEmpty) return 0;
    final position = (time.inMicroseconds * audioBandFrameRate / 1e6).clamp(
      0.0,
      levels.length - 1.0,
    );
    final row = position.floor();
    final next = row + 1 < levels.length ? row + 1 : row;
    return levels[row] + (levels[next] - levels[row]) * (position - row);
  }
}
