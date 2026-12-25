import 'package:divine_ui/src/theme/vine_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A custom slider matching the Divine design system.
///
/// Wraps a Material [Slider] with a themed track (pill-shaped, uniform
/// height) and a tall rectangular thumb indicator. The active portion uses
/// the primary color and the inactive portion follows the `disabled` color
/// of the active appearance mode.
class DivineSlider extends StatelessWidget {
  /// Creates a [DivineSlider].
  ///
  /// [value] must be between [min] and [max].
  const DivineSlider({
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.trackHeight = 8,
    this.thumbWidth = 4,
    this.thumbHeight = 32,
    this.activeColor = VineTheme.primary,
    this.inactiveColor,
    this.thumbColor,
    this.semanticLabel,
    this.semanticValue,
    this.allowedInteraction,
    this.origin,
    this.showDivisionMarks = true,
    super.key,
  }) : assert(min <= max, 'min must be <= max'),
       assert(
         origin == null || (origin >= min && origin <= max),
         'origin must be between min and max',
       ),
       assert(divisions == null || divisions > 0, 'divisions must be > 0'),
       assert(trackHeight >= 0, 'trackHeight must be >= 0'),
       assert(thumbWidth > 0, 'thumbWidth must be > 0'),
       assert(thumbHeight > 0, 'thumbHeight must be > 0');

  /// The current value of the slider.
  final double value;

  /// Called when the user changes the slider value.
  final ValueChanged<double>? onChanged;

  /// Called with the final value when the user stops dragging (finger up).
  ///
  /// Use this to commit an expensive side effect once, instead of on every
  /// [onChanged] tick during the drag.
  final ValueChanged<double>? onChangeEnd;

  /// The minimum value. Defaults to `0`.
  final double min;

  /// The maximum value. Defaults to `1`.
  final double max;

  /// Height of the track in logical pixels. Defaults to `8`.
  final double trackHeight;

  /// Width of the thumb indicator. Defaults to `4`.
  final double thumbWidth;

  /// Height of the thumb indicator. Defaults to `32`.
  final double thumbHeight;

  /// Color of the filled (active) track portion.
  final Color activeColor;

  /// Number of discrete divisions. When set, the slider snaps to
  /// equally-spaced division points. Defaults to `null` (continuous).
  final int? divisions;

  /// Color of the unfilled (inactive) track portion.
  ///
  /// Defaults to the `disabled` color of the active appearance mode.
  final Color? inactiveColor;

  /// Color of the thumb indicator.
  ///
  /// Defaults to the `onSurface` color of the active appearance mode. Pass
  /// [VineTheme.onSurface] explicitly for sliders that sit on a scrim over
  /// media, where the thumb must stay light in both modes.
  final Color? thumbColor;

  /// Optional accessibility label describing what the slider controls (e.g.
  /// "Volume"). Passed to the Material [Slider.label] so it lands on the
  /// slider's own semantics node (a [Slider] marks itself a semantics
  /// boundary, so a wrapping `Semantics(label:)` would not label that node).
  /// Screen readers announce it alongside the value. It renders no visible
  /// value bubble because the theme sets [ShowValueIndicator.never].
  final String? semanticLabel;

  /// What screen readers announce as the value, from the slider's value.
  ///
  /// Defaults to the share of the range as a percentage, which suits a
  /// strength; pass this for a value that is a count or has a unit.
  final String Function(double value)? semanticValue;

  /// Which touches move the value. Defaults to the Material default: a tap
  /// anywhere on the track moves the value there as the finger goes down,
  /// and a slide moves it on.
  ///
  /// Pass [SliderInteraction.slideOnly] where a touch may turn out to be a
  /// long press or a scroll that begins on the slider: the value then moves
  /// only with a slide.
  final SliderInteraction? allowedInteraction;

  /// The value the filled part of the track starts from. Defaults to [min].
  ///
  /// Pass the neutral value of a slider that runs both ways, such as 0 on a
  /// −1…1 range: the track then fills from there to the thumb, stays empty
  /// while the value is neutral, and marks where the neutral value lies.
  final double? origin;

  /// Whether a dot marks each of the [divisions] on the track. Turn it off
  /// for a slider whose steps are too many to read as separate stops.
  final bool showDivisionMarks;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final origin = this.origin;
    final originFraction = origin == null || max == min
        ? 0.0
        : (origin - min) / (max - min);
    return SliderTheme(
      data: SliderThemeData(
        padding: EdgeInsets.zero,
        activeTrackColor: activeColor,
        inactiveTrackColor: inactiveColor ?? colors.disabled,
        trackHeight: trackHeight,
        trackShape: DivineSliderTrackShape(
          trackHeight: trackHeight,
          originFraction: originFraction,
          originMarkColor: colors.mutedText,
        ),
        tickMarkShape: showDivisionMarks
            ? null
            : SliderTickMarkShape.noTickMark,
        thumbColor: thumbColor ?? colors.onSurface,
        thumbShape: DivineSliderThumbShape(
          width: thumbWidth,
          height: thumbHeight,
        ),
        overlayShape: SliderComponentShape.noOverlay,
        showValueIndicator: ShowValueIndicator.never,
      ),
      child: Slider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        divisions: divisions,
        // Lands on the slider's own semantics boundary node; renders no
        // visible bubble under ShowValueIndicator.never.
        label: semanticLabel,
        semanticFormatterCallback: semanticValue,
        allowedInteraction: allowedInteraction,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      ),
    );
  }
}

/// Uniform-height track with pill-shaped (fully rounded) ends.
///
/// Both the active and inactive portions share the same height, unlike
/// the default [RoundedRectSliderTrackShape].
@visibleForTesting
class DivineSliderTrackShape extends SliderTrackShape {
  /// Creates a uniform track shape with the given [trackHeight].
  const DivineSliderTrackShape({
    this.trackHeight = 8,
    this.originFraction = 0,
    this.originMarkColor,
  });

  /// Height of the track.
  final double trackHeight;

  /// Where along the track the filled part starts, from 0 at the start edge
  /// to 1 at the end edge.
  final double originFraction;

  /// Color of the mark drawn at an origin between the two edges, or null to
  /// draw none.
  final Color? originMarkColor;

  /// How far the origin mark reaches above and below the track.
  static const originMarkReach = 4.0;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    Offset offset = Offset.zero,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final trackTop = offset.dy + (parentBox.size.height - trackHeight) / 2;
    return Rect.fromLTWH(
      offset.dx,
      trackTop,
      parentBox.size.width,
      trackHeight,
    );
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    required TextDirection textDirection,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final trackRadius = Radius.circular(trackHeight / 2);
    final trackTop = offset.dy + (parentBox.size.height - trackHeight) / 2;
    final trackBottom = trackTop + trackHeight;
    final trackLeft = offset.dx;
    final trackRight = offset.dx + parentBox.size.width;

    final canvas = context.canvas;
    final isLtr = textDirection == TextDirection.ltr;

    // Inactive track — full width, painted first as the background
    final inactiveRect = RRect.fromLTRBAndCorners(
      trackLeft,
      trackTop,
      trackRight,
      trackBottom,
      topLeft: trackRadius,
      bottomLeft: trackRadius,
      topRight: trackRadius,
      bottomRight: trackRadius,
    );
    canvas.drawRRect(
      inactiveRect,
      // Fallback is unreachable when used via DivineSlider (always sets
      // SliderThemeData.inactiveTrackColor), kept for standalone usage.
      Paint()
        ..color = sliderTheme.inactiveTrackColor ?? VineTheme.onSurfaceDisabled,
    );

    final width = trackRight - trackLeft;
    final originX = isLtr
        ? trackLeft + width * originFraction
        : trackRight - width * originFraction;
    final isOriginInside = originFraction > 0 && originFraction < 1;

    final markColor = originMarkColor;
    if (isOriginInside && markColor != null) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          originX - 1,
          trackTop - originMarkReach,
          originX + 1,
          trackBottom + originMarkReach,
          const Radius.circular(1),
        ),
        Paint()..color = markColor,
      );
    }

    // Active track — painted on top, covering from the origin to the thumb.
    // The end that lies on an edge of the track keeps its rounding.
    final left = originX < thumbCenter.dx ? originX : thumbCenter.dx;
    final right = originX < thumbCenter.dx ? thumbCenter.dx : originX;
    final isLeftOrigin = left == originX;
    final roundsLeft = isLeftOrigin && !isOriginInside;
    final roundsRight = !isLeftOrigin && !isOriginInside;
    final activeRect = RRect.fromLTRBAndCorners(
      left,
      trackTop,
      right,
      trackBottom,
      topLeft: roundsLeft ? trackRadius : Radius.zero,
      bottomLeft: roundsLeft ? trackRadius : Radius.zero,
      topRight: roundsRight ? trackRadius : Radius.zero,
      bottomRight: roundsRight ? trackRadius : Radius.zero,
    );
    canvas.drawRRect(
      activeRect,
      // Fallback is unreachable when used via DivineSlider (always sets
      // SliderThemeData.activeTrackColor), kept for standalone usage.
      Paint()..color = sliderTheme.activeTrackColor ?? VineTheme.primary,
    );
  }
}

/// Tall capsule-shaped thumb indicator for the Divine slider.
///
/// The short ends are fully rounded (pill shape) while the height
/// creates a tall, narrow indicator.
@visibleForTesting
class DivineSliderThumbShape extends SliderComponentShape {
  /// Creates a thumb shape with the given [width] and [height].
  const DivineSliderThumbShape({
    this.width = 4,
    this.height = 32,
  });

  /// Width of the thumb.
  final double width;

  /// Height of the thumb.
  final double height;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    return Size(width, height);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final rect = Rect.fromCenter(
      center: center,
      width: width,
      height: height,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(width / 2)),
      // Fallback is unreachable when used via DivineSlider (always sets
      // SliderThemeData.thumbColor), kept for standalone usage.
      Paint()..color = sliderTheme.thumbColor ?? VineTheme.onSurface,
    );
  }
}
