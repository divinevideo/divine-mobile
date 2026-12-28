// ABOUTME: The voice effects to swipe through in the voice-effect sheet, each
// ABOUTME: a sticker over the waveform of the sound, with what it does below.

import 'dart:typed_data';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_editor/voice_effect/voice_effect_bloc.dart';
import 'package:openvine/blocs/video_editor/voice_effect/voice_effect_preset.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/stereo_waveform_painter.dart';
import 'package:openvine/widgets/video_editor/video_editor_style_carousel.dart';

/// Every voice effect to swipe through. The one that comes to the middle is
/// picked, and heard once the carousel rests on it.
class VideoEditorVoiceEffectCarousel extends StatelessWidget {
  /// Creates the carousel. The cards draw the waveform of [timelineItem].
  const VideoEditorVoiceEffectCarousel({this.timelineItem, super.key});

  /// The sound on the timeline, or `null` to draw no waveform.
  final TimelineOverlayItem? timelineItem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (:preset, :isApplying) = context.select(
      (VoiceEffectBloc bloc) => (
        preset: bloc.state.preset,
        isApplying: bloc.state.isApplying,
      ),
    );
    return VideoEditorStyleCarousel<VoiceEffectPreset>(
      styles: VoiceEffectPreset.values,
      picked: preset,
      onPicked: isApplying
          ? null
          : (preset) => context.read<VoiceEffectBloc>().add(
              VoiceEffectSettingsChanged(preset: preset, audition: false),
            ),
      onSettled: () => context.read<VoiceEffectBloc>().add(
        const VoiceEffectSettingsChanged(),
      ),
      semanticLabel: l10n.videoEditorVoiceEffectSheetTitle,
      nameOf: (preset) => preset.nameIn(l10n),
      descriptionOf: (preset) => preset._descriptionIn(l10n),
      styleBuilder: (context, preset, {required isPicked}) => _EffectCard(
        preset: preset,
        isPicked: isPicked,
        timelineItem: timelineItem,
      ),
    );
  }
}

/// How a voice effect is named and drawn.
extension VoiceEffectPresetLook on VoiceEffectPreset {
  /// What the effect is called.
  String nameIn(AppLocalizations l10n) => switch (this) {
    .original => l10n.videoEditorVoiceEffectOriginal,
    .highPitch => l10n.videoEditorVoiceEffectHighPitch,
    .lowPitch => l10n.videoEditorVoiceEffectLowPitch,
    .robot => l10n.videoEditorVoiceEffectRobot,
    .echo => l10n.videoEditorVoiceEffectEcho,
    .reverb => l10n.videoEditorVoiceEffectReverb,
    .telephone => l10n.videoEditorVoiceEffectTelephone,
    .megaphone => l10n.videoEditorVoiceEffectMegaphone,
    .underwater => l10n.videoEditorVoiceEffectUnderwater,
    .slowedReverb => l10n.videoEditorVoiceEffectSlowedReverb,
  };

  String _descriptionIn(AppLocalizations l10n) => switch (this) {
    .original => l10n.videoEditorVoiceEffectOriginalDescription,
    .highPitch => l10n.videoEditorVoiceEffectHighPitchDescription,
    .lowPitch => l10n.videoEditorVoiceEffectLowPitchDescription,
    .robot => l10n.videoEditorVoiceEffectRobotDescription,
    .echo => l10n.videoEditorVoiceEffectEchoDescription,
    .reverb => l10n.videoEditorVoiceEffectReverbDescription,
    .telephone => l10n.videoEditorVoiceEffectTelephoneDescription,
    .megaphone => l10n.videoEditorVoiceEffectMegaphoneDescription,
    .underwater => l10n.videoEditorVoiceEffectUnderwaterDescription,
    .slowedReverb => l10n.videoEditorVoiceEffectSlowedReverbDescription,
  };

  DivineStickerName get _sticker => switch (this) {
    .original => .oldFashionMic,
    .highPitch => .balloonDog,
    .lowPitch => .speakers,
    .robot => .discoHelmet,
    .echo => .radar,
    .reverb => .discoBall,
    .telephone => .rotaryPhone,
    .megaphone => .policeSiren,
    .underwater => .wavePool,
    .slowedReverb => .cassetteTape,
  };

  VineAccentChip _colorsIn(VineThemeColors colors) => switch (this) {
    .original => colors.accentChipYellow,
    .highPitch || .telephone => colors.accentChipPink,
    .lowPitch || .megaphone => colors.accentChipOrange,
    .robot || .slowedReverb => colors.accentChipViolet,
    .echo => colors.accentChipGreen,
    .reverb || .underwater => colors.accentChipBlue,
  };
}

/// One effect: its sticker over the waveform, which lights up once the effect
/// is heard.
class _EffectCard extends StatelessWidget {
  const _EffectCard({
    required this.preset,
    required this.isPicked,
    required this.timelineItem,
  });

  static const double _stickerHeightFactor = 0.68;
  static const double _waveformHeightFactor = 0.56;
  static const double _silentOpacity = 0.35;

  final VoiceEffectPreset preset;
  final bool isPicked;
  final TimelineOverlayItem? timelineItem;

  @override
  Widget build(BuildContext context) {
    final audition = context.select(
      (VoiceEffectBloc bloc) => bloc.state.audition,
    );
    final colors = preset._colorsIn(context.vineColors);
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: ColoredBox(
        color: colors.container,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            alignment: .center,
            children: [
              if (timelineItem case final item?)
                AnimatedOpacity(
                  opacity: isPicked && audition == .playing
                      ? 1
                      : _silentOpacity,
                  duration: const Duration(
                    milliseconds: 200,
                  ).autoReduceMotion(context),
                  child: Padding(
                    padding: const .symmetric(horizontal: 12),
                    child: SizedBox(
                      width: .infinity,
                      height: constraints.maxHeight * _waveformHeightFactor,
                      child: _Waveform(item: item, color: colors.onContainer),
                    ),
                  ),
                ),
              DivineSticker(
                sticker: preset._sticker,
                size: constraints.maxHeight * _stickerHeightFactor,
              ),
              if (isPicked && audition == .preparing)
                const PositionedDirectional(
                  top: 12,
                  end: 12,
                  child: _PreparingIndicator(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The stretch of the sound the timeline plays, which is what loops.
class _Waveform extends StatelessWidget {
  const _Waveform({required this.item, required this.color});

  static const double _barWidth = 5;
  static const double _barSpacing = 4;

  final TimelineOverlayItem item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final played =
        item.duration * (item.speedRamp?.averageSpeed ?? item.playbackSpeed);
    // Without the length of the sound there is nothing to count the start of
    // the stretch from.
    final soundLength = item.sourceDuration;
    return CustomPaint(
      painter: StereoWaveformPainter(
        leftChannel: item.waveformLeftChannel ?? Float32List(0),
        rightChannel: item.waveformRightChannel,
        progress: 1,
        activeColor: color,
        inactiveColor: color,
        audioDuration: soundLength ?? played,
        maxDuration: played,
        startOffset: soundLength == null ? Duration.zero : item.startOffset,
        playbackSpeed: item.playbackSpeed,
        speedRamp: item.speedRamp,
        barWidth: _barWidth,
        barSpacing: _barSpacing,
      ),
    );
  }
}

/// Says that the effect is on its way, unless it is there in a moment.
class _PreparingIndicator extends StatelessWidget {
  const _PreparingIndicator();

  /// How long it waits before it fades in, so an effect that is quick to
  /// render does not make it flash.
  static const _delayAndFade = Duration(milliseconds: 600);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _delayAndFade,
      curve: const Interval(0.6, 1),
      builder: (context, opacity, child) =>
          Opacity(opacity: opacity, child: child),
      child: const DecoratedBox(
        decoration: ShapeDecoration(
          shape: CircleBorder(),
          color: VineTheme.scrim65,
        ),
        child: Padding(
          padding: .all(6),
          child: BrandedLoadingIndicator(size: 20),
        ),
      ),
    );
  }
}
