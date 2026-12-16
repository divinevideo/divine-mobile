import 'package:divine_ui/src/icon/divine_icon.dart';
import 'package:divine_ui/src/loading/divine_progress_indicator.dart';
import 'package:divine_ui/src/theme/vine_theme.dart';
import 'package:material_ui/material_ui.dart';

/// One option of a [DivineSegmentedControl].
@immutable
class DivineSegment<T> {
  /// Creates a segment that stands for [value] and shows [label].
  const DivineSegment({
    required this.value,
    required this.label,
    this.icon,
    this.semanticLabel,
  });

  /// The value the control reports when this segment is chosen.
  final T value;

  /// The text shown on the segment.
  final String label;

  /// Shown in place of [label], which is then only announced.
  ///
  /// Say in words beside the control what is chosen: an icon alone leaves
  /// people guessing.
  final DivineIconName? icon;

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

/// How a [DivineSegmentedControl] marks the chosen segment.
enum DivineSegmentedControlStyle {
  /// A tint and an outline, on a faint track.
  tinted,

  /// A solid brand-green pill on a fully rounded track. For a control on a
  /// card, where a faint track would get lost.
  filled,
}

/// A row of mutually exclusive options, the chosen one tinted and outlined, or
/// filled with [DivineSegmentedControlStyle.filled].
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
    this.style = DivineSegmentedControlStyle.tinted,
    this.isLoading = false,
    this.semanticLabel,
    super.key,
  }) : assert(segments.length >= 2, 'A choice needs at least two segments'),
       assert(
         !isLoading || onChanged == null,
         'Hold the control with a null onChanged while it is loading',
       );

  /// The options, in the order they are shown.
  final List<DivineSegment<T>> segments;

  /// The value of the chosen segment.
  final T selected;

  /// Called with the value of a segment tapped while it is not chosen, or
  /// null to disable the control.
  final ValueChanged<T>? onChanged;

  /// The size of the control. The [DivineSegmentedControlStyle.filled] style
  /// is always 48px tall with large labels, so there it only decides whether
  /// the control fills its row.
  final DivineSegmentedControlSize size;

  /// How the chosen segment is marked.
  final DivineSegmentedControlStyle style;

  /// Whether the chosen segment is still being saved: it shows a spinner in
  /// place of its label. Requires a null [onChanged], so the control holds.
  final bool isLoading;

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

  bool get _isFilled => style == DivineSegmentedControlStyle.filled;

  double get _trackHeight => switch (size) {
    DivineSegmentedControlSize.base => _isFilled ? 48 : 44,
    DivineSegmentedControlSize.small => _isFilled ? 48 : 32,
  };

  double get _padding => _isFilled ? 4 : trackPadding;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final isExpanded = size == DivineSegmentedControlSize.base;
    // The track sits centered in the tap height; the segments reach above
    // and below it so each keeps a full tap target.
    final inset = (minTapHeight - _trackHeight) / 2;
    final radius = _trackHeight * (_isFilled ? 0.5 : 0.3);
    final segmentWidgets = [
      for (final segment in segments)
        _Segment<T>(
          segment: segment,
          isSelected: segment.value == selected,
          onTap: onChanged == null || segment.value == selected
              ? null
              : () => onChanged!(segment.value),
          isEnabled: onChanged != null,
          isLoading: isLoading && segment.value == selected,
          isExpanded: isExpanded,
          isFilled: _isFilled,
          pillHeight: _trackHeight - _padding * 2,
          radius: radius - _padding,
          verticalReach: inset + _padding,
          labelStyle: (color) => switch ((style, size)) {
            (DivineSegmentedControlStyle.filled, _) => VineTheme.labelLargeFont(
              color: color,
            ),
            (_, DivineSegmentedControlSize.base) => VineTheme.titleMediumFont(
              color: color,
            ),
            (_, DivineSegmentedControlSize.small) => VineTheme.labelMediumFont(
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
                    color: _isFilled ? colors.containerLow : colors.controlFill,
                    border: Border.all(
                      color: _isFilled
                          ? colors.outlineMuted
                          : colors.controlOutline,
                    ),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: _padding),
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
    required this.isLoading,
    required this.isExpanded,
    required this.isFilled,
    required this.pillHeight,
    required this.radius,
    required this.verticalReach,
    required this.labelStyle,
  });

  final DivineSegment<T> segment;
  final bool isSelected;
  final VoidCallback? onTap;
  final bool isEnabled;
  final bool isLoading;
  final bool isExpanded;
  final bool isFilled;
  final double pillHeight;
  final double radius;

  /// How far the tap area reaches above and below the chosen-segment pill.
  final double verticalReach;

  /// The label's style in the given color, sized for the control.
  final TextStyle Function(Color color) labelStyle;

  static const _iconSize = 20.0;
  static const _spinnerSize = 16.0;

  /// On both sides of an icon, so its segment is a full tap target wide.
  static const double _iconPadding =
      (DivineSegmentedControl.minTapHeight - _iconSize) / 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final icon = segment.icon;
    final (selectedFill, selectedOutline, foreground) = switch ((
      isFilled,
      isSelected,
    )) {
      (true, true) => (
        VineTheme.vineGreen,
        VineTheme.transparent,
        VineTheme.onPrimaryButton,
      ),
      (true, false) => (
        VineTheme.transparent,
        VineTheme.transparent,
        colors.onSurfaceVariant,
      ),
      (false, true) => (
        colors.controlSelectedFill,
        colors.accentBrand,
        colors.accentBrand,
      ),
      (false, false) => (
        VineTheme.transparent,
        VineTheme.transparent,
        colors.primaryText,
      ),
    };
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      enabled: isEnabled,
      label: segment.semanticLabel ?? segment.label,
      onTap: onTap,
      excludeSemantics: true,
      // Taps above and below the pill count too; the ink stays on the pill, so
      // a press never paints outside the track.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: verticalReach),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(radius),
              onTap: onTap,
              child: AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : DivineSegmentedControl.animationDuration,
                constraints: BoxConstraints(minHeight: pillHeight),
                padding: EdgeInsets.symmetric(
                  // The outline takes one pixel of each side.
                  horizontal: icon != null && !isExpanded
                      ? _iconPadding - 1
                      : isExpanded
                      ? 8
                      : 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: selectedFill,
                  border: Border.all(color: selectedOutline),
                  borderRadius: BorderRadius.circular(radius),
                ),
                // Only as tall as the label, and for a small control only as
                // wide, wherever the control is placed.
                child: Center(
                  widthFactor: isExpanded ? null : 1,
                  heightFactor: 1,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Kept in the layout so a control that hugs its labels
                      // does not change width while it saves.
                      Visibility.maintain(
                        visible: !isLoading,
                        child: icon != null
                            ? DivineIcon(
                                icon: icon,
                                size: _iconSize,
                                color: foreground,
                              )
                            : _SegmentLabel(
                                segment.label,
                                style: labelStyle(foreground),
                                shrinkToFit: isFilled && isExpanded,
                              ),
                      ),
                      if (isLoading)
                        SizedBox.square(
                          dimension: _spinnerSize,
                          child: DivineCircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              foreground,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(
    this.label, {
    required this.style,
    required this.shrinkToFit,
  });

  final String label;
  final TextStyle style;

  /// Whether a label too wide for its share of the track gets smaller rather
  /// than cut off.
  final bool shrinkToFit;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: style,
    );
    return shrinkToFit ? FittedBox(fit: BoxFit.scaleDown, child: text) : text;
  }
}
