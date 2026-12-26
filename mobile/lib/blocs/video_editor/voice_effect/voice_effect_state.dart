part of 'voice_effect_bloc.dart';

/// Where the voice-effect sheet is in its lifecycle.
enum VoiceEffectStatus {
  /// The creator is picking a setting.
  editing,

  /// The picked setting is being baked into the sound.
  applying,

  /// Rendering or baking failed; the setting is kept so the creator can try
  /// again.
  failure,

  /// Finished: [VoiceEffectState.result] holds the processed track, or
  /// `null` when nothing had to change.
  done,
}

/// Whether the picked setting can be heard.
enum VoiceEffectAudition {
  /// It is not: it is still changing, or it could not be played.
  none,

  /// It is being rendered or loaded.
  preparing,

  /// It is looping.
  playing,
}

/// State of the voice-effect sheet for one timeline sound, [track].
class VoiceEffectState extends Equatable {
  /// Creates the state.
  const VoiceEffectState({
    required this.track,
    required this.preset,
    required this.effect,
    required this.noiseReduction,
    required this.playbackSpeed,
    this.status = VoiceEffectStatus.editing,
    this.audition = VoiceEffectAudition.none,
    this.auditionPath,
    this.result,
  });

  /// The sound as it is on the timeline.
  final AudioEvent track;

  /// The picked preset. The sliders can have changed its setting since, as
  /// long as it still says what [effect] sounds like.
  final VoiceEffectPreset preset;

  /// The picked voice effect.
  final VoiceEffect effect;

  /// Whether noise reduction is picked.
  final bool noiseReduction;

  /// The speed the sound plays at with the pick: [track]'s own, unless a
  /// preset with a speed of its own is picked.
  final double playbackSpeed;

  /// Lifecycle of the sheet.
  final VoiceEffectStatus status;

  /// Whether the picked setting can be heard.
  final VoiceEffectAudition audition;

  /// The file or address looping as the audition of the setting heard last.
  final String? auditionPath;

  /// The processed track once [status] is [VoiceEffectStatus.done].
  final AudioEvent? result;

  /// Whether the picked setting is being baked into the sound.
  bool get isApplying => status == VoiceEffectStatus.applying;

  /// How strong the picked preset is, from 0 to 1, or `null` when it is
  /// either on or off.
  double? get strength => preset.strengthIn(effect);

  /// Whether the setting changes more than the picked preset at its
  /// [strength] does.
  bool get isFineTuned => !preset.isOnly(effect);

  /// The speed a preset without a speed of its own plays the sound at:
  /// [track]'s, unless [track] already plays a preset's speed, which picking
  /// another preset undoes.
  double get speedWithoutPreset {
    final current = VoiceEffectPreset.closestTo(
      track.voiceEffect,
      playbackSpeed: track.playbackSpeed,
    );
    return current.playbackSpeed == null ? track.playbackSpeed : 1;
  }

  /// Whether the sound keeps playing along [track]'s speed ramp: no preset
  /// picked a speed of its own.
  bool get keepsSpeedRamp =>
      track.speedRamp != null && playbackSpeed == track.playbackSpeed;

  /// Whether the pick differs from what [track] already plays.
  bool get hasChanges =>
      effect != track.voiceEffect ||
      noiseReduction != track.noiseReduction ||
      playbackSpeed != track.playbackSpeed;

  /// Creates a copy with the given fields replaced.
  VoiceEffectState copyWith({
    VoiceEffectPreset? preset,
    VoiceEffect? effect,
    bool? noiseReduction,
    double? playbackSpeed,
    VoiceEffectStatus? status,
    VoiceEffectAudition? audition,
    String? auditionPath,
    AudioEvent? result,
  }) {
    return VoiceEffectState(
      track: track,
      preset: preset ?? this.preset,
      effect: effect ?? this.effect,
      noiseReduction: noiseReduction ?? this.noiseReduction,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      status: status ?? this.status,
      audition: audition ?? this.audition,
      auditionPath: auditionPath ?? this.auditionPath,
      result: result ?? this.result,
    );
  }

  @override
  List<Object?> get props => [
    track,
    preset,
    effect,
    noiseReduction,
    playbackSpeed,
    status,
    audition,
    auditionPath,
    result,
  ];
}
