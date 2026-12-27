// ABOUTME: Bottom sheet for giving a timeline sound a voice effect and noise
// ABOUTME: reduction, looping each setting; pops the processed track or null.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show AudioEvent, VoiceEffect;
import 'package:openvine/blocs/video_editor/voice_effect/voice_effect_bloc.dart';
import 'package:openvine/blocs/video_editor/voice_effect/voice_effect_preset.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/providers/voice_effect_providers.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_voice_effect_carousel.dart';
import 'package:openvine/widgets/video_editor/video_editor_slider_row.dart';

/// Lets the creator hear and pick a voice effect and noise reduction for the
/// timeline sound [track] — a voice-over, music or any other track.
///
/// Every setting loops while the sheet is open, so it is heard before it is
/// kept. The sound is processed when the creator confirms, while the sheet
/// stays open; it then pops the processed [AudioEvent], or `null` when the
/// pick matches what the track already plays or the sheet is dismissed.
class VideoEditorVoiceEffectSheet extends ConsumerWidget {
  /// Creates the sheet for [track].
  const VideoEditorVoiceEffectSheet({
    required this.track,
    this.timelineItem,
    super.key,
  });

  /// Opens the sheet with cancellation controlled by its saving state.
  static Future<AudioEvent?> show({
    required BuildContext context,
    required AudioEvent track,
    TimelineOverlayItem? timelineItem,
  }) => VineBottomSheet.show<AudioEvent>(
    context: context,
    // The sheet builds its own header, whose check button bakes the pick.
    showHeader: false,
    expanded: false,
    scrollable: false,
    isScrollControlled: true,
    // Modal drag dismissal bypasses PopScope, unlike back and barrier taps.
    enableDrag: false,
    body: VideoEditorVoiceEffectSheet(track: track, timelineItem: timelineItem),
  );

  /// The sound as it is on the timeline.
  final AudioEvent track;

  /// [track] as the timeline shows it, whose waveform the effects are drawn
  /// over.
  final TimelineOverlayItem? timelineItem;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BlocProvider(
      create: (_) => VoiceEffectBloc(
        track: track,
        service: ref.read(voiceEffectServiceProvider),
        player: ref.read(voiceEffectAuditionPlayerFactoryProvider)(),
      )..add(const VoiceEffectSettingsChanged()),
      child: VideoEditorVoiceEffectView(timelineItem: timelineItem),
    );
  }
}

/// An effect picked in the carousel, at the strength it was given there.
typedef _PickedEffect = ({VoiceEffectPreset preset, double? strength});

/// UI of [VideoEditorVoiceEffectSheet], testable with a mock bloc.
///
/// It shows the effects to swipe through, or in their place the sliders that
/// fine-tune the picked one.
class VideoEditorVoiceEffectView extends StatefulWidget {
  /// Creates the view.
  @visibleForTesting
  const VideoEditorVoiceEffectView({this.timelineItem, super.key});

  /// See [VideoEditorVoiceEffectSheet.timelineItem].
  final TimelineOverlayItem? timelineItem;

  @override
  State<VideoEditorVoiceEffectView> createState() =>
      _VideoEditorVoiceEffectViewState();
}

class _VideoEditorVoiceEffectViewState
    extends State<VideoEditorVoiceEffectView> {
  /// The effect as it was picked before the sliders opened, which a reset goes
  /// back to; `null` while the effects are shown.
  _PickedEffect? _fineTuned;

  void _openSliders() {
    final bloc = context.read<VoiceEffectBloc>();
    final state = bloc.state;
    // Replacing the carousel before it settles drops its scroll-end callback.
    // Audition the pending pick here, leaving a playing or loading clip alone.
    if (state.status == VoiceEffectStatus.editing &&
        state.audition == VoiceEffectAudition.none) {
      bloc.add(const VoiceEffectSettingsChanged());
    }
    setState(
      () => _fineTuned = (preset: state.preset, strength: state.strength),
    );
  }

  void _closeSliders() => setState(() => _fineTuned = null);

  @override
  Widget build(BuildContext context) {
    final isApplying = context.select(
      (VoiceEffectBloc bloc) => bloc.state.isApplying,
    );
    final fineTuned = _fineTuned;
    return PopScope(
      canPop: !isApplying && fineTuned == null,
      onPopInvokedWithResult: (didPop, _) {
        // Back leaves the sliders before it leaves the sheet.
        if (!didPop && !isApplying) _closeSliders();
      },
      child: MultiBlocListener(
        listeners: [
          BlocListener<VoiceEffectBloc, VoiceEffectState>(
            listenWhen: (previous, current) =>
                previous.status != current.status &&
                current.status == VoiceEffectStatus.done,
            listener: (context, state) => context.pop<AudioEvent>(state.result),
          ),
          // The failure text is red under the controls, which a screen-reader
          // user would never find; say it.
          BlocListener<VoiceEffectBloc, VoiceEffectState>(
            listenWhen: (previous, current) =>
                previous.status != current.status &&
                current.status == VoiceEffectStatus.failure,
            listener: (context, _) => SemanticsService.sendAnnouncement(
              View.of(context),
              context.l10n.videoEditorVoiceEffectFailed,
              Directionality.of(context),
            ),
          ),
        ],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Header(onBack: fineTuned == null ? null : _closeSliders),
            // Scrolls under the header rather than running off a small screen
            // at a large text size, where the buttons would be out of reach.
            Flexible(
              child: AnimatedSize(
                duration: const Duration(
                  milliseconds: 200,
                ).autoReduceMotion(context),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 8, bottom: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (fineTuned != null) ...[
                        const _EffectSliders(),
                        const SizedBox(height: 16),
                        _ResetButton(pick: fineTuned),
                      ] else ...[
                        VideoEditorVoiceEffectCarousel(
                          timelineItem: widget.timelineItem,
                        ),
                        const SizedBox(height: 16),
                        const _StrengthSlider(),
                        const SizedBox(height: 16),
                        _Options(onFineTune: _openSliders),
                      ],
                      const _FailureMessage(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  /// Goes back to the effects, or `null` while they are shown.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isApplying = context.select(
      (VoiceEffectBloc bloc) => bloc.state.isApplying,
    );
    final onBack = this.onBack;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 8,
        children: [
          if (onBack != null)
            DivineIconButton(
              icon: DivineIconName.caretLeft,
              type: DivineIconButtonType.secondary,
              size: DivineIconButtonSize.small,
              semanticLabel: l10n.commonBack,
              onPressed: isApplying ? null : onBack,
            )
          else
            DivineIconButton(
              icon: DivineIconName.x,
              type: DivineIconButtonType.secondary,
              size: DivineIconButtonSize.small,
              semanticLabel: l10n.commonCancel,
              onPressed: isApplying ? null : () => context.pop<AudioEvent>(),
            ),
          Flexible(
            child: Text(
              onBack != null
                  ? l10n.videoEditorChromaKeyFineTune
                  : l10n.videoEditorVoiceEffectSheetTitle,
              style: VineTheme.titleMediumFont(
                color: context.vineColors.primaryText,
              ),
            ),
          ),
          if (isApplying)
            Semantics(
              label: l10n.videoEditorVoiceEffectApplying,
              child: const SizedBox.square(
                dimension: 48,
                child: Center(child: BrandedLoadingIndicator(size: 24)),
              ),
            )
          else
            DivineIconButton(
              icon: DivineIconName.check,
              size: DivineIconButtonSize.small,
              semanticLabel: l10n.videoEditorDoneLabel,
              onPressed: () => context.read<VoiceEffectBloc>().add(
                const VoiceEffectApplyRequested(),
              ),
            ),
        ],
      ),
    );
  }
}

String _percent(BuildContext context, double share) =>
    NumberFormat.percentPattern(
      Localizations.localeOf(context).toString(),
    ).format(share);

/// How strong the picked effect is.
///
/// For an effect that is either on or off it fades out where it is and leaves
/// its place empty, so the buttons below stay put during a swipe.
class _StrengthSlider extends StatelessWidget {
  const _StrengthSlider();

  @override
  Widget build(BuildContext context) {
    final (:preset, :strength, :isApplying) = context.select(
      (VoiceEffectBloc bloc) => (
        preset: bloc.state.preset,
        strength: bloc.state.strength,
        isApplying: bloc.state.isApplying,
      ),
    );
    void change(double value, {required bool audition}) =>
        context.read<VoiceEffectBloc>().add(
          VoiceEffectSettingsChanged(strength: value, audition: audition),
        );
    // Each its own slider: one shared by both would slide to 0 as it leaves
    // and up from 0 as it returns.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250).autoReduceMotion(context),
      child: Visibility(
        key: ValueKey(strength != null),
        visible: strength != null,
        maintainState: true,
        maintainAnimation: true,
        maintainSize: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: VideoEditorSliderRow(
            label: context.l10n.videoEditorTextStrength,
            value: strength ?? 0,
            valueLabel: (value) => _percent(context, value),
            divisions: preset.strengthSteps,
            isAlone: true,
            onChanged: isApplying
                ? null
                : (value) => change(value, audition: false),
            onChangeEnd: isApplying
                ? null
                : (value) => change(value, audition: true),
          ),
        ),
      ),
    );
  }
}

/// Takes back what the sliders changed since they opened, down to [pick].
class _ResetButton extends StatelessWidget {
  const _ResetButton({required this.pick});

  final _PickedEffect pick;

  @override
  Widget build(BuildContext context) {
    final canReset = context.select(
      (VoiceEffectBloc bloc) =>
          !bloc.state.isApplying &&
          bloc.state.effect != pick.preset.effectAt(pick.strength),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _OptionButton(
        icon: DivineIconName.arrowCounterClockwise,
        label: context.l10n.videoEditorTransformResetLabel,
        onTap: canReset
            ? () => context.read<VoiceEffectBloc>().add(
                VoiceEffectSettingsChanged(
                  preset: pick.preset,
                  strength: pick.strength,
                ),
              )
            : null,
      ),
    );
  }
}

/// Noise reduction, and the way to the sliders.
class _Options extends StatelessWidget {
  const _Options({required this.onFineTune});

  final VoidCallback onFineTune;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (:noiseReduction, :isFineTuned, :isApplying) = context.select(
      (VoiceEffectBloc bloc) => (
        noiseReduction: bloc.state.noiseReduction,
        isFineTuned: bloc.state.isFineTuned,
        isApplying: bloc.state.isApplying,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Expanded(
              child: _OptionButton(
                icon: DivineIconName.waveform,
                label: l10n.videoEditorVoiceEffectLessNoise,
                semanticHint: l10n.videoEditorVoiceEffectNoiseReductionSubtitle,
                isOn: noiseReduction,
                isToggle: true,
                onTap: isApplying
                    ? null
                    : () => context.read<VoiceEffectBloc>().add(
                        VoiceEffectSettingsChanged(
                          noiseReduction: !noiseReduction,
                        ),
                      ),
              ),
            ),
            Expanded(
              child: _OptionButton(
                icon: DivineIconName.slidersHorizontal,
                label: l10n.videoEditorChromaKeyFineTune,
                isOn: isFineTuned,
                onTap: isApplying ? null : onFineTune,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A button that lights up while what it is for changes the sound.
class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isOn = false,
    this.isToggle = false,
    this.semanticHint,
  });

  static const double _minHeight = 48;
  static const double _disabledOpacity = 0.5;

  final DivineIconName icon;
  final String label;
  final String? semanticHint;
  final bool isOn;

  /// Whether a tap turns it on and off, rather than opening something.
  final bool isToggle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final foreground = isOn ? colors.accentBrand : colors.primaryText;
    return Semantics(
      button: true,
      enabled: onTap != null,
      toggled: isToggle ? isOn : null,
      selected: isToggle ? null : isOn,
      label: label,
      hint: semanticHint,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: onTap == null ? _disabledOpacity : 1,
          child: AnimatedContainer(
            duration: const Duration(
              milliseconds: 150,
            ).autoReduceMotion(context),
            constraints: const BoxConstraints(minHeight: _minHeight),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isOn
                  ? colors.controlSelectedFill
                  : colors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isOn ? colors.accentBrand : colors.surfaceContainer,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                DivineIcon(icon: icon, size: 20, color: foreground),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: VineTheme.labelMediumFont(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A slider per change the effect makes, for settings no preset covers.
class _EffectSliders extends StatelessWidget {
  const _EffectSliders();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final effect = context.select(
      (VoiceEffectBloc bloc) => bloc.state.effect,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _EffectSlider(
          label: l10n.videoEditorVoiceEffectPitch,
          valueLabel: (value) => value > 0 ? '+$value' : '$value',
          value: effect.pitch,
          min: VoiceEffect.minPitch,
          max: VoiceEffect.maxPitch,
          step: 1,
          toEffect: (value) => effect.copyWith(pitch: value),
        ),
        _EffectSlider.amount(
          label: l10n.videoEditorVoiceEffectRobot,
          value: effect.robot,
          toEffect: (value) => effect.copyWith(robot: value),
        ),
        _EffectSlider.amount(
          label: l10n.videoEditorVoiceEffectEcho,
          value: effect.echo,
          toEffect: (value) => effect.copyWith(echo: value),
        ),
        _EffectSlider.amount(
          label: l10n.videoEditorVoiceEffectReverb,
          value: effect.reverb,
          toEffect: (value) => effect.copyWith(reverb: value),
        ),
      ],
    );
  }
}

/// One change's label, slider and value.
///
/// Dragging updates the setting as it goes; the sound is rendered and heard
/// once the finger lifts.
class _EffectSlider extends StatelessWidget {
  const _EffectSlider({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.toEffect,
  });

  /// A slider for a change that goes from none to full, in percent.
  const _EffectSlider.amount({
    required this.label,
    required this.value,
    required this.toEffect,
  }) : valueLabel = null,
       min = 0,
       max = VoiceEffect.maxAmount,
       step = VoiceEffectPreset.amountStep;

  final String label;

  /// Writes a value out; `null` writes it as a percentage.
  final String Function(int value)? valueLabel;
  final int value;
  final int min;
  final int max;
  final int step;
  final VoiceEffect Function(int value) toEffect;

  void _change(BuildContext context, double value, {required bool audition}) {
    context.read<VoiceEffectBloc>().add(
      VoiceEffectSettingsChanged(
        effect: toEffect((value / step).round() * step),
        audition: audition,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isApplying = context.select(
      (VoiceEffectBloc bloc) => bloc.state.isApplying,
    );
    String textOf(double value) =>
        valueLabel?.call(value.round()) ?? _percent(context, value / max);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: VideoEditorSliderRow(
        label: label,
        value: value.toDouble(),
        valueLabel: textOf,
        semanticValue: textOf,
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: (max - min) ~/ step,
        origin: 0,
        onChanged: isApplying
            ? null
            : (value) => _change(context, value, audition: false),
        onChangeEnd: isApplying
            ? null
            : (value) => _change(context, value, audition: true),
      ),
    );
  }
}

class _FailureMessage extends StatelessWidget {
  const _FailureMessage();

  @override
  Widget build(BuildContext context) {
    final failed = context.select(
      (VoiceEffectBloc bloc) => bloc.state.status == VoiceEffectStatus.failure,
    );
    if (!failed) return const SizedBox.shrink();
    final color = context.vineColors.onErrorContainer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          ExcludeSemantics(
            child: DivineIcon(
              icon: DivineIconName.warning,
              size: 18,
              color: color,
            ),
          ),
          Expanded(
            child: Text(
              context.l10n.videoEditorVoiceEffectFailed,
              style: VineTheme.bodySmallFont(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
