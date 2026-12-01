// ABOUTME: Bottom sheet for setting how long the selected sound or effect
// ABOUTME: fades in and out; returns the chosen FadeSelection via context.pop.

import 'package:divine_ui/divine_ui.dart';
import 'package:go_router/go_router.dart';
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
  late final ValueNotifier<FadeSelection> _fade;

  @override
  void initState() {
    super.initState();
    _length = _snap(widget.length);
    final fadeIn = _fitInto(_length, _snap(widget.initialFadeIn));
    _fade = ValueNotifier((
      fadeIn: fadeIn,
      fadeOut: _fitInto(_length - fadeIn, _snap(widget.initialFadeOut)),
    ));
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

  /// [fade] shortened to at most [room], and never below zero.
  Duration _fitInto(Duration room, Duration fade) {
    if (fade.isNegative) return Duration.zero;
    return fade > room ? room : fade;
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
                onPressed: () => context.pop<FadeSelection>(_fade.value),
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
            ),
          ),
        ),
      ],
    );
  }
}

/// Both fades' labels and values over the slider that sets them.
class _FadeControl extends StatelessWidget {
  const _FadeControl({
    required this.length,
    required this.fade,
    required this.onChanged,
  });

  final Duration length;
  final FadeSelection fade;
  final ValueChanged<RangeValues> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final steps =
        length.inMilliseconds ~/ VideoEditorConstants.fadeStep.inMilliseconds;
    final seconds = length.inMilliseconds / 1000;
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
              value: _secondsLabel(fade.fadeIn),
              alignment: CrossAxisAlignment.start,
            ),
            _FadeValue(
              label: l10n.videoEditorFadeOutLabel,
              value: _secondsLabel(fade.fadeOut),
              alignment: CrossAxisAlignment.end,
            ),
          ],
        ),
        DivineRangeSlider(
          values: RangeValues(
            fade.fadeIn.inMilliseconds / 1000,
            seconds - fade.fadeOut.inMilliseconds / 1000,
          ),
          max: seconds,
          divisions: steps > 0 ? steps : null,
          onChanged: steps > 0 ? onChanged : null,
        ),
      ],
    );
  }

  static String _secondsLabel(Duration value) =>
      '${(value.inMilliseconds / 1000).toStringAsFixed(1)}s';
}

/// One fade's name and how long it lasts.
class _FadeValue extends StatelessWidget {
  const _FadeValue({
    required this.label,
    required this.value,
    required this.alignment,
  });

  final String label;
  final String value;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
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
            value,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}
