// ABOUTME: Bottom sheet for setting how long the selected sound or effect
// ABOUTME: fades in and out; returns the chosen FadeSelection via context.pop.

import 'package:divine_ui/divine_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';

/// A fade in and fade out, as picked in [VideoEditorFadeSheet].
typedef FadeSelection = ({Duration fadeIn, Duration fadeOut});

/// Lets the creator pick how long a sound or an effect fades in and out.
///
/// One slider spans the item's [length] on the timeline: its left handle
/// marks where the fade in ends and its right handle where the fade out
/// starts, in [VideoEditorConstants.fadeStep] steps. The handles cannot pass
/// each other, so the two fades together never outlast the item.
///
/// Pops the new [FadeSelection] when the creator confirms a change, and
/// `null` when they cancel or confirm the fades the sheet opened with.
class VideoEditorFadeSheet extends StatefulWidget {
  const VideoEditorFadeSheet({
    required this.length,
    this.initialFadeIn = Duration.zero,
    this.initialFadeOut = Duration.zero,
    super.key,
  });

  /// How long the sound or effect lasts on the timeline.
  final Duration length;

  final Duration initialFadeIn;
  final Duration initialFadeOut;

  @override
  State<VideoEditorFadeSheet> createState() => _VideoEditorFadeSheetState();
}

class _VideoEditorFadeSheetState extends State<VideoEditorFadeSheet> {
  late final Duration _length;
  late final FadeSelection _initial;
  late final ValueNotifier<FadeSelection> _fade;

  @override
  void initState() {
    super.initState();
    _length = _snap(widget.length);
    final fadeIn = _fitInto(_length, _snap(widget.initialFadeIn));
    _initial = (
      fadeIn: fadeIn,
      fadeOut: _fitInto(_length - fadeIn, _snap(widget.initialFadeOut)),
    );
    _fade = ValueNotifier(_initial);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  /// Rounds [value] down to a whole slider step.
  Duration _snap(Duration value) {
    final step = VideoEditorConstants.fadeStep.inMilliseconds;
    return Duration(milliseconds: value.inMilliseconds ~/ step * step);
  }

  /// The slider position [seconds] from the start, on a whole step.
  Duration _positionOf(double seconds) {
    final step = VideoEditorConstants.fadeStep.inMilliseconds;
    return Duration(milliseconds: (seconds * 1000 / step).round() * step);
  }

  void _onChanged(RangeValues values) {
    final fadeEnd = _positionOf(values.start);
    final fadeOutStart = _positionOf(values.end);
    _fade.value = (
      fadeIn: _fitInto(_length, fadeEnd),
      fadeOut: _fitInto(_length - fadeEnd, _length - fadeOutStart),
    );
  }

  void _onDone() {
    final fade = _fade.value;
    context.pop<FadeSelection>(fade == _initial ? null : fade);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            children: [
              DivineIconButton(
                icon: DivineIconName.x,
                type: DivineIconButtonType.secondary,
                size: DivineIconButtonSize.small,
                semanticLabel: l10n.commonCancel,
                onPressed: () => context.pop<FadeSelection>(),
              ),
              Flexible(
                child: Text(
                  l10n.videoEditorFadeSheetTitle,
                  style: VineTheme.titleMediumFont(
                    color: context.vineColors.primaryText,
                  ),
                ),
              ),
              DivineIconButton(
                icon: DivineIconName.check,
                size: DivineIconButtonSize.small,
                semanticLabel: l10n.videoEditorDoneLabel,
                onPressed: _onDone,
              ),
            ],
          ),
        ),
        Divider(
          height: 2,
          thickness: 2,
          color: context.vineColors.surfaceContainer,
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: ValueListenableBuilder<FadeSelection>(
            valueListenable: _fade,
            builder: (_, fade, _) => _FadeControl(
              length: _length,
              fade: fade,
              onChanged: _onChanged,
              onFadeChanged: (fade) => _fade.value = fade,
            ),
          ),
        ),
      ],
    );
  }
}

/// [fade] shortened to at most [room], and never below zero.
Duration _fitInto(Duration room, Duration fade) {
  if (fade.isNegative) return Duration.zero;
  return fade > room ? room : fade;
}

/// Both fades' labels and values over the slider that sets them.
class _FadeControl extends StatelessWidget {
  const _FadeControl({
    required this.length,
    required this.fade,
    required this.onChanged,
    required this.onFadeChanged,
  });

  final Duration length;
  final FadeSelection fade;
  final ValueChanged<RangeValues> onChanged;

  /// Called when a screen reader steps one fade up or down.
  final ValueChanged<FadeSelection> onFadeChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final steps =
        length.inMilliseconds ~/ VideoEditorConstants.fadeStep.inMilliseconds;
    final enabled = steps > 0;
    const step = VideoEditorConstants.fadeStep;
    final fadeInRoom = length - fade.fadeOut;
    final fadeOutRoom = length - fade.fadeIn;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 16,
          children: [
            _FadeValue(
              label: l10n.videoEditorFadeInLabel,
              value: fade.fadeIn,
              increased: _fitInto(fadeInRoom, fade.fadeIn + step),
              decreased: _fitInto(fadeInRoom, fade.fadeIn - step),
              alignment: CrossAxisAlignment.start,
              onChanged: enabled
                  ? (value) => onFadeChanged((
                      fadeIn: value,
                      fadeOut: fade.fadeOut,
                    ))
                  : null,
            ),
            _FadeValue(
              label: l10n.videoEditorFadeOutLabel,
              value: fade.fadeOut,
              increased: _fitInto(fadeOutRoom, fade.fadeOut + step),
              decreased: _fitInto(fadeOutRoom, fade.fadeOut - step),
              alignment: CrossAxisAlignment.end,
              onChanged: enabled
                  ? (value) => onFadeChanged((
                      fadeIn: fade.fadeIn,
                      fadeOut: value,
                    ))
                  : null,
            ),
          ],
        ),
        // The values above are the screen reader's sliders: RangeSlider
        // names its handles only by percentage, and its right handle marks
        // where the fade out starts, not how long it lasts.
        ExcludeSemantics(
          child: DivineRangeSlider(
            values: RangeValues(
              fade.fadeIn.inMilliseconds / 1000,
              (length - fade.fadeOut).inMilliseconds / 1000,
            ),
            max: length.inMilliseconds / 1000,
            divisions: enabled ? steps : null,
            onChanged: enabled ? onChanged : null,
          ),
        ),
      ],
    );
  }
}

/// One fade's name and how long it lasts, which a screen reader adjusts as a
/// slider.
class _FadeValue extends StatelessWidget {
  const _FadeValue({
    required this.label,
    required this.value,
    required this.increased,
    required this.decreased,
    required this.alignment,
    required this.onChanged,
  });

  final String label;
  final Duration value;

  /// The fade one step longer, as far as the other fade leaves room.
  final Duration increased;

  /// The fade one step shorter, down to none.
  final Duration decreased;

  final CrossAxisAlignment alignment;
  final ValueChanged<Duration>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onChanged = this.onChanged;
    final seconds = _secondsLabel(l10n, value);
    return Semantics(
      slider: true,
      label: label,
      value: seconds,
      increasedValue: _secondsLabel(l10n, increased),
      decreasedValue: _secondsLabel(l10n, decreased),
      onIncrease: onChanged != null && increased != value
          ? () => onChanged(increased)
          : null,
      onDecrease: onChanged != null && decreased != value
          ? () => onChanged(decreased)
          : null,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: alignment,
        spacing: 2,
        children: [
          Text(
            label,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.primaryText,
            ),
          ),
          Text(
            seconds,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }

  static String _secondsLabel(AppLocalizations l10n, Duration value) =>
      l10n.videoEditorEffectSeconds(
        NumberFormat('0.0', l10n.localeName).format(
          value.inMilliseconds / 1000,
        ),
      );
}
