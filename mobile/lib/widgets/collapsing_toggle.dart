// ABOUTME: Start-aligned toggle between sibling views where only the chosen one
// ABOUTME: shows its label; the others shrink to their icon.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/segmented_toggle.dart';

/// One option of a [CollapsingToggle].
@immutable
class CollapsingSegment<T> {
  /// Creates a segment that stands for [value].
  const CollapsingSegment({
    required this.value,
    required this.label,
    required this.icon,
  });

  /// The value the toggle reports when this segment is tapped.
  final T value;

  /// The text shown while the segment is chosen, and always announced.
  final String label;

  /// The icon shown whether the segment is chosen or not.
  final DivineIconName icon;
}

/// A toggle that hugs its segments: the chosen one is a green pill with icon
/// and label, the others are only their icon.
///
/// On a change the pill stretches over to the new segment while its label
/// opens and the old one closes. Nothing animates under reduced motion.
class CollapsingToggle<T> extends StatelessWidget {
  /// Creates a toggle showing [segments] with the one for [selected] chosen.
  const CollapsingToggle({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  }) : assert(segments.length >= 2, 'A choice needs at least two segments');

  /// The options, in the order they are shown.
  final List<CollapsingSegment<T>> segments;

  /// The value of the chosen segment.
  final T selected;

  /// Called with the value of a tapped segment, the chosen one included.
  final ValueChanged<T> onChanged;

  /// How long the pill takes to move and the labels to open and close.
  static const transitionDuration = Duration(milliseconds: 300);

  /// The toggle's height, its outline included.
  static const double height = 48;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : transitionDuration;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border.all(
          color: colors.isLight ? colors.outline : colors.outlineMuted,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => _PillLayer(
          index: segments.indexWhere((s) => s.value == selected),
          segmentCount: segments.length,
          duration: duration,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (index, segment) in segments.indexed)
                _Segment(
                  label: segment.label,
                  icon: segment.icon,
                  isSelected: segment.value == selected,
                  isFirst: index == 0,
                  isLast: index == segments.length - 1,
                  maxLabelWidth: _Metrics.maxLabelWidth(
                    constraints.maxWidth,
                    segments.length,
                  ),
                  duration: duration,
                  onTap: () => onChanged(segment.value),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The measurements of the Figma design.
abstract class _Metrics {
  /// Width of a segment that shows only its icon.
  static const double collapsedWidth = 48;

  /// Extra space between a collapsed segment and the end of the toggle.
  static const double collapsedEdge = 8;

  /// Space between the pill and the edges of its segment.
  static const double pillInset = 4;

  static const double iconSize = 24;

  /// Space on both sides of a collapsed segment's icon.
  static const double collapsedIconInset = 12;

  /// Space before the chosen segment's icon.
  static const double expandedIconInset = 20;

  static const double iconLabelGap = 8;

  /// Space after the chosen segment's label.
  static const double labelEndInset = 24;

  /// How far the pill is from the near end of the toggle with
  /// [collapsedSegments] segments in between.
  static double pillEdge(int collapsedSegments) => collapsedSegments == 0
      ? pillInset
      : collapsedEdge + collapsedSegments * collapsedWidth + pillInset;

  /// The room a label has in a toggle that may be [maxWidth] wide.
  static double maxLabelWidth(double maxWidth, int segmentCount) => math.max(
    0,
    maxWidth -
        2 * collapsedEdge -
        (segmentCount - 1) * collapsedWidth -
        expandedIconInset -
        iconSize -
        iconLabelGap -
        labelEndInset,
  );
}

/// The green pill under the segments, which it colors: what is over the pill
/// takes the color for it and the rest the color for the toggle, so a color
/// changes just where an edge of the pill passes.
class _PillLayer extends ImplicitlyAnimatedWidget {
  const _PillLayer({
    required this.index,
    required this.segmentCount,
    required this.child,
    required super.duration,
  });

  final int index;
  final int segmentCount;
  final Widget child;

  @override
  AnimatedWidgetBaseState<_PillLayer> createState() => _PillLayerState();
}

class _PillLayerState extends AnimatedWidgetBaseState<_PillLayer> {
  _PillInsetTween? _start;
  _PillInsetTween? _end;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _start = visitor(
      _start,
      _Metrics.pillEdge(widget.index),
      (value) => _PillInsetTween(begin: value as double),
    ) as _PillInsetTween?;
    _end = visitor(
      _end,
      _Metrics.pillEdge(widget.segmentCount - 1 - widget.index),
      (value) => _PillInsetTween(begin: value as double),
    ) as _PillInsetTween?;
  }

  @override
  Widget build(BuildContext context) {
    final start = _start!.evaluate(animation);
    final end = _end!.evaluate(animation);
    final offPill = context.vineColors.accentBrand;
    const onPill = VineTheme.onPrimaryButton;
    final direction = Directionality.of(context);
    return Stack(
      children: [
        PositionedDirectional(
          start: start,
          end: end,
          top: _Metrics.pillInset,
          bottom: _Metrics.pillInset,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: VineTheme.primary,
              borderRadius: BorderRadius.all(Radius.circular(16)),
              boxShadow: VineTheme.buttonBoxShadows,
            ),
          ),
        ),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            final pillStart = start / bounds.width;
            final pillEnd = 1 - end / bounds.width;
            return LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [offPill, offPill, onPill, onPill, offPill, offPill],
              stops: [0, pillStart, pillStart, pillEnd, pillEnd, 1],
            ).createShader(bounds, textDirection: direction);
          },
          child: widget.child,
        ),
      ],
    );
  }
}

/// Moves one edge of the pill: quickly when it is the edge in front, held back
/// when it is the one behind.
class _PillInsetTween extends Tween<double> {
  _PillInsetTween({required super.begin});

  static const Curve _front = Curves.easeOutCubic;
  static const Curve _behind = Curves.easeInOut;

  @override
  double lerp(double t) {
    // The edge in front is the one getting closer to its end of the toggle.
    final isInFront = end! < begin!;
    return super.lerp((isInFront ? _front : _behind).transform(t));
  }
}

/// One option: its icon, and its label as far as it is open.
///
/// Painted in white: [_PillLayer] gives it its color.
class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.isFirst,
    required this.isLast,
    required this.maxLabelWidth,
    required this.duration,
    required this.onTap,
  });

  final String label;
  final DivineIconName icon;
  final bool isSelected;
  final bool isFirst;
  final bool isLast;
  final double maxLabelWidth;
  final Duration duration;
  final VoidCallback onTap;

  /// How far open a label starts to show, and by when a closing one is gone, so
  /// that it does not linger outside the pill.
  static const double _labelHiddenUntil = 0.6;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          focusColor: context.vineColors.primaryText.withValues(alpha: 0.24),
          child: ExcludeSemantics(
            child: SizedBox(
              height: CollapsingToggle.height,
              child: TweenAnimationBuilder<double>(
                duration: duration,
                curve: Curves.easeInOut,
                tween: Tween(end: isSelected ? 1 : 0),
                child: _SegmentLabel(label: label, maxWidth: maxLabelWidth),
                builder: (context, open, label) {
                  final closed = 1 - open;
                  final edge = _Metrics.collapsedEdge * closed;
                  final iconInset =
                      _Metrics.collapsedIconInset * closed +
                      _Metrics.expandedIconInset * open;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: iconInset + (isFirst ? edge : 0)),
                      MediaQuery.withNoTextScaling(
                        child: DivineIcon(
                          icon: icon,
                          color: VineTheme.whiteText,
                        ),
                      ),
                      if (open > 0)
                        ClipRect(
                          child: Align(
                            alignment: AlignmentDirectional.topStart,
                            widthFactor: open,
                            child: Opacity(
                              opacity: const Interval(
                                _labelHiddenUntil,
                                1,
                              ).transform(open),
                              child: label,
                            ),
                          ),
                        ),
                      SizedBox(
                        width:
                            _Metrics.collapsedIconInset * closed +
                            (isLast ? edge : 0),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel({required this.label, required this.maxWidth});

  final String label;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final style = VineTheme.titleMediumFont(color: VineTheme.whiteText);
    final fontSize = SegmentedToggle.labelFontSize(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: _Metrics.iconLabelGap,
        end: _Metrics.labelEndInset,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Baseline(
          baseline: SegmentedToggle.labelBaseline(fontSize),
          baselineType: TextBaseline.alphabetic,
          child: Text(
            label,
            style: style.copyWith(fontSize: fontSize),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            textScaler: TextScaler.noScaling,
          ),
        ),
      ),
    );
  }
}
