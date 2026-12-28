// ABOUTME: A slider with its name in front and its value behind, on one line,
// ABOUTME: shared by the text style panel, custom captions and censor tools.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A slider with [label] in front of it and its value behind it, on a line at
/// least 48 dp tall.
///
/// Rows stacked in one column line their sliders up: every label takes the
/// same [labelWidth], and a label longer than that wraps.
class VideoEditorSliderRow extends StatelessWidget {
  /// Creates a row for a slider at [value] between [min] and [max].
  const VideoEditorSliderRow({
    required this.label,
    required this.value,
    required this.valueLabel,
    required this.onChanged,
    this.onChangeEnd,
    this.semanticLabel,
    this.semanticValue,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.origin,
    this.isAlone = false,
    super.key,
  });

  /// The width the label in front of the slider takes.
  static const double labelWidth = 104;

  /// The most a label takes in a row that [isAlone].
  static const double _maxLabelWidth = 140;

  /// The narrowest the value behind the slider gets, so that sliders stacked
  /// in one column end at the same place.
  static const double _minValueWidth = 36;

  /// The accessibility floor for a tap target.
  static const double _minHeight = 48;

  /// The name shown in front of the slider.
  final String label;

  /// What screen readers announce for the slider instead of [label], for a
  /// label that only reads well beside the tab or section it is in.
  final String? semanticLabel;

  /// What screen readers announce for a value; `null` reads it as a
  /// percentage of the way from [min] to [max].
  final String Function(double value)? semanticValue;

  /// The value the slider is at.
  final double value;

  /// The value at the left end of the slider.
  final double min;

  /// The value at the right end of the slider.
  final double max;

  /// The number of steps the slider snaps to, or `null` for none.
  final int? divisions;

  /// The value the slider's fill starts from; `null` starts it at [min].
  final double? origin;

  /// Whether no other row has to line up with this one: its label then takes
  /// only the width it needs.
  final bool isAlone;

  /// The text shown behind the slider for a value.
  final String Function(double value) valueLabel;

  /// Called with the value the slider is moved to; `null` disables it.
  final ValueChanged<double>? onChanged;

  /// Called with the value the slider is let go at.
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Row(
        spacing: 12,
        children: [
          ConstrainedBox(
            constraints: isAlone
                ? const BoxConstraints(maxWidth: _maxLabelWidth)
                : const BoxConstraints.tightFor(width: labelWidth),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: VineTheme.labelMediumFont(color: colors.secondaryText),
              ),
            ),
          ),
          Expanded(
            child: DivineSlider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              origin: origin,
              showDivisionMarks: false,
              semanticLabel: semanticLabel ?? label,
              semanticValue: semanticValue,
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _minValueWidth),
            child: ExcludeSemantics(
              child: Text(
                valueLabel(value),
                textAlign: TextAlign.end,
                style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
