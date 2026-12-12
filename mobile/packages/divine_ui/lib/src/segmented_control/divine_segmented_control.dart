import 'package:divine_ui/src/theme/vine_theme.dart';
import 'package:material_ui/material_ui.dart';

/// One option of a [DivineSegmentedControl].
@immutable
class DivineSegment<T> {
  /// Creates a segment that stands for [value] and shows [label].
  const DivineSegment({
    required this.value,
    required this.label,
    this.semanticLabel,
  });

  /// The value the control reports when this segment is chosen.
  final T value;

  /// The text shown on the segment.
  final String label;

  /// What screen readers announce instead of [label], for a label that only
  /// reads well on screen, such as "0.25×" for "Quarter speed".
  final String? semanticLabel;
}

/// The size of a [DivineSegmentedControl].
enum DivineSegmentedControlSize {
  /// 44px tall, with segments that share the full width. Use for a choice
  /// that is the main control of its row.
  base,

  /// 32px tall, each segment only as wide as its label. Use beside a
  /// heading, such as an Auto/Manual switch.
  small,
}

/// A row of mutually exclusive options, the chosen one tinted and outlined.
///
/// Every segment keeps a 48px tall tap target: the small control extends it
/// invisibly above and below its track.
///
/// Example usage:
/// ```dart
/// DivineSegmentedControl<bool>(
///   semanticLabel: 'Exposure',
///   segments: const [
///     DivineSegment(value: false, label: 'Auto'),
///     DivineSegment(value: true, label: 'Manual'),
///   ],
///   selected: isManual,
///   onChanged: setManual,
///   size: .small,
/// )
/// ```
class DivineSegmentedControl<T> extends StatelessWidget {
  /// Creates a Divine design system segmented control.
  const DivineSegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.size = DivineSegmentedControlSize.base,
    this.semanticLabel,
    super.key,
  }) : assert(segments.length >= 2, 'A choice needs at least two segments');

  /// The options, in the order they are shown.
  final List<DivineSegment<T>> segments;

  /// The value of the chosen segment.
  final T selected;

  /// Called with the value of a segment tapped while it is not chosen, or
  /// null to disable the control.
  final ValueChanged<T>? onChanged;

  /// The size of the control.
  final DivineSegmentedControlSize size;

  /// What screen readers announce for the control as a whole.
  final String? semanticLabel;

  /// The height every segment can be tapped over.
  static const minTapHeight = 48.0;

  /// The gap between the track and the chosen segment.
  static const trackPadding = 3.0;

  /// How long the chosen segment's tint takes to move.
  static const animationDuration = Duration(milliseconds: 150);

  /// Opacity applied to the whole control when [onChanged] is null.
  static const disabledOpacity = 0.5;

  double get _trackHeight => switch (size) {
    DivineSegmentedControlSize.base => 44,
    DivineSegmentedControlSize.small => 32,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final isExpanded = size == DivineSegmentedControlSize.base;
    // The track sits centered in the tap height; the segments reach above
    // and below it so each keeps a full tap target.
    final inset = (minTapHeight - _trackHeight) / 2;
    final radius = _trackHeight * 0.3;
    final segmentWidgets = [
      for (final segment in segments)
        _Segment<T>(
          segment: segment,
          isSelected: segment.value == selected,
          onTap: onChanged == null || segment.value == selected
              ? null
              : () => onChanged!(segment.value),
          isEnabled: onChanged != null,
          isExpanded: isExpanded,
          pillHeight: _trackHeight - trackPadding * 2,
          radius: radius - trackPadding,
          verticalReach: inset + trackPadding,
          labelStyle: (color) => switch (size) {
            DivineSegmentedControlSize.base => VineTheme.titleMediumFont(
              color: color,
            ),
            DivineSegmentedControlSize.small => VineTheme.labelMediumFont(
              color: color,
            ),
          },
        ),
    ];

    return Opacity(
      opacity: onChanged == null ? disabledOpacity : 1,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: semanticLabel,
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: inset),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.controlFill,
                    border: Border.all(color: colors.controlOutline),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: trackPadding),
              child: Row(
                mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  for (final segment in segmentWidgets)
                    if (isExpanded) Expanded(child: segment) else segment,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.segment,
    required this.isSelected,
    required this.onTap,
    required this.isEnabled,
    required this.isExpanded,
    required this.pillHeight,
    required this.radius,
    required this.verticalReach,
    required this.labelStyle,
  });

  final DivineSegment<T> segment;
  final bool isSelected;
  final VoidCallback? onTap;
  final bool isEnabled;
  final bool isExpanded;
  final double pillHeight;
  final double radius;

  /// How far the tap area reaches above and below the chosen-segment pill.
  final double verticalReach;

  /// The label's style in the given color, sized for the control.
  final TextStyle Function(Color color) labelStyle;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      enabled: isEnabled,
      label: segment.semanticLabel ?? segment.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: verticalReach),
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : DivineSegmentedControl.animationDuration,
            constraints: BoxConstraints(minHeight: pillHeight),
            padding: EdgeInsets.symmetric(
              horizontal: isExpanded ? 8 : 12,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? colors.controlSelectedFill
                  : VineTheme.transparent,
              border: Border.all(
                color: isSelected ? colors.accentBrand : VineTheme.transparent,
              ),
              borderRadius: BorderRadius.circular(radius),
            ),
            // Only as tall as the label, and for a small control only as
            // wide, wherever the control is placed.
            child: Center(
              widthFactor: isExpanded ? null : 1,
              heightFactor: 1,
              child: Text(
                segment.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: labelStyle(
                  isSelected ? colors.accentBrand : colors.primaryText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
