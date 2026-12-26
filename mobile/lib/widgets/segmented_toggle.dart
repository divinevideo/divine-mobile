// ABOUTME: Full-width toggle between sibling views: a green pill slides under
// ABOUTME: the chosen label. The inbox uses it.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One option of a [SegmentedToggle].
@immutable
class ToggleSegment<T> {
  /// Creates a segment that stands for [value] and shows [label].
  const ToggleSegment({
    required this.value,
    required this.label,
    this.badgeCount = 0,
  });

  /// The value the toggle reports when this segment is tapped.
  final T value;

  /// The text shown on the segment.
  final String label;

  /// The count on the segment's badge, which shows only above zero.
  final int badgeCount;
}

/// A toggle that switches between sibling views of one screen.
///
/// Matches the Figma design: rounded container with `surfaceContainer` bg,
/// 20px radius and a 2px adaptive outline drawn around it. A single `primary` indicator pill
/// slides to the chosen segment, stretching on the way; its label uses
/// `onPrimaryButton` text, the others `onSurfaceMuted`. Nothing animates under
/// reduced motion.
class SegmentedToggle<T> extends StatelessWidget {
  /// Creates a toggle showing [segments] with the one for [selected] chosen.
  const SegmentedToggle({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  }) : assert(segments.length >= 2, 'A choice needs at least two segments');

  /// The options, in the order they are shown.
  final List<ToggleSegment<T>> segments;

  /// The value of the chosen segment.
  final T selected;

  /// Called with the value of a tapped segment, the chosen one included.
  final ValueChanged<T> onChanged;

  /// How long the pill takes to slide and the labels to change color.
  static const transitionDuration = Duration(milliseconds: 300);

  /// The toggle's height, without the outline around it.
  static const double height = 48;

  /// How far below the middle of its line Figma sets a label's baseline, in
  /// font sizes: half of Bricolage Grotesque's ascent (0.93) less its descent
  /// (0.27).
  ///
  /// A label is placed by its baseline because Flutter splits a line's extra
  /// height differently, which leaves centered text 2px low, and the engine's
  /// layout cache ignores [TextLeadingDistribution.even].
  static const double _baselineDrop = (0.93 - 0.27) / 2;

  /// Where the baseline of a label of [fontSize] goes, from the top.
  static double labelBaseline(double fontSize) =>
      height / 2 + fontSize * _baselineDrop;

  /// The size of a label, which grows with the text size of the system only as
  /// far as the toggle's height allows.
  static double labelFontSize(BuildContext context) =>
      MediaQuery.textScalerOf(context)
          .scale(
            VineTheme.titleMediumFont(
              color: context.vineColors.primaryText,
            ).fontSize!,
          )
          .clamp(0.0, 20.0);

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border.all(
          color: colors.isLight ? colors.outline : colors.outlineMuted,
          width: 2,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: _IndicatorPill(
              index: segments.indexWhere((s) => s.value == selected),
              segmentCount: segments.length,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : transitionDuration,
            ),
          ),
          Row(
            children: [
              for (final segment in segments)
                Expanded(
                  child: _ToggleButton(
                    label: segment.label,
                    isSelected: segment.value == selected,
                    onTap: () => onChanged(segment.value),
                    badgeCount: segment.badgeCount,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Single green pill that slides to the chosen segment.
///
/// The edge in front sets off first and the one behind catches up, so the pill
/// stretches on the way and is back to its width on arrival.
class _IndicatorPill extends ImplicitlyAnimatedWidget {
  const _IndicatorPill({
    required this.index,
    required this.segmentCount,
    required super.duration,
  });

  final int index;
  final int segmentCount;

  @override
  AnimatedWidgetBaseState<_IndicatorPill> createState() =>
      _IndicatorPillState();
}

class _IndicatorPillState extends AnimatedWidgetBaseState<_IndicatorPill> {
  TogglePillInsetTween? _start;
  TogglePillInsetTween? _end;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _start = visitor(
      _start,
      widget.index / widget.segmentCount,
      (value) => TogglePillInsetTween(begin: value as double),
    ) as TogglePillInsetTween?;
    _end = visitor(
      _end,
      (widget.segmentCount - widget.index - 1) / widget.segmentCount,
      (value) => TogglePillInsetTween(begin: value as double),
    ) as TogglePillInsetTween?;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            width * _start!.evaluate(animation) + 4,
            4,
            width * _end!.evaluate(animation) + 4,
            4,
          ),
          child: const TogglePill(),
        );
      },
    );
  }
}

/// The selected indicator shared by both toggle layouts.
class TogglePill extends StatelessWidget {
  const TogglePill({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VineTheme.primary,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        boxShadow: VineTheme.buttonBoxShadowsFor(context.vineColors),
      ),
    );
  }
}

/// What a tap or the keyboard presses to choose an option of a toggle.
///
/// Only keyboard focus paints anything: the pill setting off is the response
/// to a tap.
class ToggleTapTarget extends StatelessWidget {
  const ToggleTapTarget({required this.onTap, required this.child, super.key});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        // The corner of both toggles.
        borderRadius: BorderRadius.circular(20),
        focusColor: context.vineColors.primaryText.withValues(alpha: 0.24),
        splashFactory: NoSplash.splashFactory,
        highlightColor: VineTheme.transparent,
        hoverColor: VineTheme.transparent,
        child: child,
      ),
    );
  }
}

/// Moves the front edge of a [TogglePill] faster than the trailing edge.
class TogglePillInsetTween extends Tween<double> {
  TogglePillInsetTween({required super.begin});

  @override
  double lerp(double t) {
    // The front edge moves closer to its own end of the toggle.
    final curve = end! < begin! ? Curves.easeOutCubic : Curves.easeInOut;
    return super.lerp(curve.transform(t));
  }
}

/// Turns a label from unselected, 0, to selected, 1, and back.
///
/// Each way it changes color just as an edge of the pill passes over it, so it
/// never sits on the green, or off it, in the color for the other.
class _LabelTween extends Tween<double> {
  _LabelTween({required super.end});

  static const Curve _pillArrives = Interval(0.14, 0.32);
  static const Curve _pillLeaves = Interval(0.4, 0.58);

  @override
  double lerp(double t) =>
      super.lerp((end! > begin! ? _pillArrives : _pillLeaves).transform(t));
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final int badgeCount;

  /// Figma's `fg/on-surface-muted` is white at 55%; the dark palette's
  /// [VineThemeColors.onSurfaceMuted] is at 50%.
  static Color _unselectedColor(VineThemeColors colors) => colors.isLight
      ? colors.onSurfaceMuted
      : colors.onSurfaceMuted.withValues(alpha: 0.55);

  @override
  Widget build(BuildContext context) {
    final fontSize = SegmentedToggle.labelFontSize(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : SegmentedToggle.transitionDuration;

    return Semantics(
      button: true,
      selected: isSelected,
      child: ToggleTapTarget(
        onTap: onTap,
        child: SizedBox(
          height: SegmentedToggle.height,
          child: Align(
            alignment: Alignment.topCenter,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Baseline(
                  baseline: SegmentedToggle.labelBaseline(fontSize),
                  baselineType: TextBaseline.alphabetic,
                  child: TweenAnimationBuilder<double>(
                    duration: duration,
                    tween: _LabelTween(end: isSelected ? 1 : 0),
                    builder: (context, selection, _) => Text(
                      label,
                      style: VineTheme.titleMediumFont(
                        color: Color.lerp(
                          _unselectedColor(context.vineColors),
                          VineTheme.onPrimaryButton,
                          selection,
                        ),
                      ).copyWith(fontSize: fontSize),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: TextScaler.noScaling,
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  PositionedDirectional(
                    top: 8,
                    end: -24,
                    child: _NotificationBadge(count: badgeCount),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationBadge extends StatelessWidget {
  const _NotificationBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: const BoxDecoration(
        color: VineTheme.error,
        borderRadius: BorderRadius.all(Radius.circular(1000)),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: VineTheme.labelSmallFont(color: context.vineColors.primaryText),
      ),
    );
  }
}
