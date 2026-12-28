// ABOUTME: The voice effects to swipe through in the voice-effect sheet: each
// ABOUTME: is a setting with a strength, and slowed + reverb also a speed.

import 'dart:math' as math;

import 'package:models/models.dart' show VoiceEffect, VoiceFilter;

/// A ready-made [VoiceEffect], and for a preset that also slows the sound,
/// its [playbackSpeed].
///
/// The settings are the product's tuning: far enough to be the joke, not so
/// far that the words get lost.
enum VoiceEffectPreset {
  /// The voice as recorded.
  original(VoiceEffect.none),

  /// Higher and smaller, like a chipmunk.
  highPitch(VoiceEffect(pitch: 8)),

  /// Lower and bigger, like a movie-trailer narrator.
  lowPitch(VoiceEffect(pitch: -5)),

  /// A monotone robot.
  robot(VoiceEffect(robot: VoiceEffect.maxAmount)),

  /// Repeats bouncing back from a big room.
  echo(VoiceEffect(echo: 80)),

  /// The voice in a big, live room.
  reverb(VoiceEffect(reverb: 50)),

  /// The other end of a phone call.
  telephone(VoiceEffect(filter: VoiceFilter.telephone)),

  /// An announcer through a loudspeaker.
  megaphone(VoiceEffect(filter: VoiceFilter.megaphone)),

  /// A voice heard underwater.
  underwater(VoiceEffect(filter: VoiceFilter.underwater)),

  /// The dreamy edit of a song: played slower and lower, like a tape run
  /// slow, in a big hall.
  ///
  /// The sound's speed keeps its pitch, so the pitch is lowered on its own,
  /// by the 4 semitones a tape at 0.8× drops.
  slowedReverb(VoiceEffect(pitch: -4, reverb: 60), playbackSpeed: 0.8);

  const VoiceEffectPreset(this.effect, {this.playbackSpeed});

  /// The setting this preset picks.
  final VoiceEffect effect;

  /// The speed this preset plays the sound at, or `null` for a preset that
  /// leaves the speed alone.
  final double? playbackSpeed;

  /// The robot, echo and reverb amounts move in steps of this many percent.
  static const amountStep = 5;

  /// How many steps the strength has from 0 to 1: a semitone each for a
  /// preset that moves the pitch, else [amountStep] percent.
  int get strengthSteps => switch (this) {
    highPitch || lowPitch => VoiceEffect.maxPitch,
    _ => VoiceEffect.maxAmount ~/ amountStep,
  };

  /// How strong this preset is in [effect], from 0 to 1, or `null` for a
  /// preset that is either on or off.
  double? strengthIn(VoiceEffect effect) => switch (this) {
    original || telephone || megaphone || underwater => null,
    highPitch => math.max(0, effect.pitch) / VoiceEffect.maxPitch,
    lowPitch => math.max(0, -effect.pitch) / VoiceEffect.maxPitch,
    robot => effect.robot / VoiceEffect.maxAmount,
    echo => effect.echo / VoiceEffect.maxAmount,
    reverb || slowedReverb => effect.reverb / VoiceEffect.maxAmount,
  };

  /// [effect] with this preset at [strength], from 0 to 1, and everything
  /// else in it kept. A preset without a strength leaves it as it is.
  VoiceEffect withStrength(VoiceEffect effect, double strength) {
    final steps = (strength * strengthSteps).round();
    final amount = steps * amountStep;
    return switch (this) {
      original || telephone || megaphone || underwater => effect,
      highPitch => effect.copyWith(pitch: steps),
      lowPitch => effect.copyWith(pitch: -steps),
      robot => effect.copyWith(robot: amount),
      echo => effect.copyWith(echo: amount),
      reverb || slowedReverb => effect.copyWith(reverb: amount),
    };
  }

  /// This preset at [strength], from 0 to 1, or as it comes for `null`.
  VoiceEffect effectAt(double? strength) =>
      strength == null ? effect : withStrength(effect, strength);

  /// Whether [effect] is this preset, at any strength, with nothing added.
  bool isOnly(VoiceEffect effect) => effect == effectAt(strengthIn(effect));

  /// Whether this preset still says what [effect] sounds like, once the
  /// sliders have changed it.
  ///
  /// No slider takes a filter away, or gives the speed of [slowedReverb] back.
  bool describes(VoiceEffect effect) => switch (this) {
    original => effect.isNone,
    telephone || megaphone || underwater => effect.filter == this.effect.filter,
    slowedReverb => true,
    _ => strengthIn(effect)! > 0,
  };

  /// The preset that says best what [effect] at [playbackSpeed] sounds like:
  /// the filter it plays through, else [slowedReverb] at its speed, else the
  /// strongest change it makes.
  static VoiceEffectPreset closestTo(
    VoiceEffect effect, {
    required double playbackSpeed,
  }) {
    if (effect.isNone) return original;
    if (playbackSpeed == slowedReverb.playbackSpeed &&
        effect.filter == VoiceFilter.none &&
        effect.pitch < 0 &&
        effect.reverb > 0) {
      return slowedReverb;
    }
    return switch (effect.filter) {
      VoiceFilter.telephone => telephone,
      VoiceFilter.megaphone => megaphone,
      VoiceFilter.underwater => underwater,
      VoiceFilter.none =>
        const [highPitch, lowPitch, robot, echo, reverb].reduce(
          (strongest, preset) =>
              preset.strengthIn(effect)! > strongest.strengthIn(effect)!
              ? preset
              : strongest,
        ),
    };
  }
}
