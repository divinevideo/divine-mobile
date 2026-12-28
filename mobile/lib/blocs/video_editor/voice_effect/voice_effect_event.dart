part of 'voice_effect_bloc.dart';

/// Events of the [VoiceEffectBloc].
sealed class VoiceEffectEvent extends Equatable {
  const VoiceEffectEvent();

  @override
  List<Object?> get props => [];
}

/// The creator changed the setting, or the sheet opened (no fields) and the
/// current one should be heard.
///
/// A [preset] picks its setting and its speed — a preset without a speed of
/// its own the speed [VoiceEffectState.speedWithoutPreset]. A [strength], from
/// 0 to 1, sets how strong the preset is: the one picked with it, else the one
/// picked before, with everything added to it kept. Either way [effect] is
/// ignored. Any other field left `null` keeps its value, and so does the
/// speed.
///
/// With [audition] set the new setting is rendered and looped. A swipe through
/// the presets and a slider send their moves without it and only where they
/// come to rest with it, so the sound is not rendered for every step.
final class VoiceEffectSettingsChanged extends VoiceEffectEvent {
  const VoiceEffectSettingsChanged({
    this.preset,
    this.strength,
    this.effect,
    this.noiseReduction,
    this.audition = true,
  });

  final VoiceEffectPreset? preset;
  final double? strength;
  final VoiceEffect? effect;
  final bool? noiseReduction;
  final bool audition;

  @override
  List<Object?> get props => [
    preset,
    strength,
    effect,
    noiseReduction,
    audition,
  ];
}

/// The creator confirmed the setting: bake it into the sound.
final class VoiceEffectApplyRequested extends VoiceEffectEvent {
  const VoiceEffectApplyRequested();
}
