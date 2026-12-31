// ABOUTME: Dock at the foot of the editor, the same in the start view and over
// ABOUTME: the timeline: a row of tools and next to it one button of its own.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_glass.dart';

/// A dock with [tools] and beside them [side].
///
/// It stays in place while its buttons fade over to those of another view.
class VideoEditorDock extends StatelessWidget {
  const VideoEditorDock({
    required this.tools,
    required this.side,
    this.isOnTracks = false,
    super.key,
  });

  /// The tools, as buttons that share the width.
  final Widget tools;

  /// The button on a surface of its own, or `null` for none.
  final Widget? side;

  /// Whether the dock floats over the timeline's tracks instead of a video.
  ///
  /// It is opaque there, as a track of any color can lie beneath it, and
  /// follows the appearance as the tracks do.
  final bool isOnTracks;

  static const height = 64.0;

  /// Space around the dock.
  static const margin = 12.0;

  /// Height of the dock with the space around it.
  static const double extent = height + 2 * margin;

  /// How far the dock and its [margin] reach into the space the system keeps
  /// for a swipe, where a tap still belongs to the app.
  static const _swipeAreaOverlap = 24.0;

  /// A taller space at the foot holds Android's navigation buttons instead.
  static const _maxSwipeArea = 40.0;

  /// How far the dock and its [margin] come down toward those buttons.
  static const _buttonsOverlap = 8.0;

  /// Space to keep free below the dock and its [margin].
  static double bottomInsetOf(BuildContext context) {
    final system = MediaQuery.viewPaddingOf(context).bottom;
    return system > _maxSwipeArea
        ? system - _buttonsOverlap
        : math.max(0, system - _swipeAreaOverlap);
  }

  static const _maxWidth = 420.0;
  static const _sideWidth = 78.0;
  static const _maxTextScale = 1.25;

  /// Lifts the dock off the dark tracks without tinting it.
  static final Color _darkTracksSurface = Color.lerp(
    VineTheme.backgroundColor,
    VineTheme.whiteText,
    0.11,
  )!;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final isLight = isOnTracks && colors.isLight;
    final tracksSurface = colors.isLight
        ? colors.surfaceContainerHigh
        : _darkTracksSurface;
    final tracksBorder = colors.isLight
        ? colors.outline
        : VineTheme.whiteText.withValues(alpha: 0.1);

    return Padding(
      padding: const .all(margin),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTextScale,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: _maxWidth,
            maxHeight: height,
          ),
          child: IconTheme(
            data: IconThemeData(
              color: isLight ? colors.onSurface : VineTheme.whiteText,
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: isOnTracks ? 1 : 0),
              duration: _DockSwitcher.duration.autoReduceMotion(context),
              builder: (context, onTracks, _) {
                final color = Color.lerp(
                  VideoEditorGlass.defaultColor,
                  tracksSurface,
                  onTracks,
                )!;
                final borderColor = Color.lerp(
                  VideoEditorGlass.defaultBorderColor,
                  tracksBorder,
                  onTracks,
                );
                return Row(
                  spacing: 8,
                  crossAxisAlignment: .stretch,
                  children: [
                    Expanded(
                      child: VideoEditorGlass(
                        color: color,
                        borderColor: borderColor,
                        child: Padding(
                          padding: const .symmetric(horizontal: 8),
                          child: _DockSwitcher(child: tools),
                        ),
                      ),
                    ),
                    if (side case final side?)
                      SizedBox(
                        width: _sideWidth,
                        child: VideoEditorGlass(
                          color: color,
                          borderColor: borderColor,
                          child: _DockSwitcher(child: side),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades from one set of buttons to the next, each in the ink it came with.
class _DockSwitcher extends StatelessWidget {
  const _DockSwitcher({required this.child});

  static const duration = Duration(milliseconds: 240);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration.autoReduceMotion(context),
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: .expand,
        children: [...previousChildren, ?currentChild],
      ),
      child: IconTheme(
        key: ValueKey((child.runtimeType, child.key)),
        data: IconTheme.of(context),
        child: child,
      ),
    );
  }
}

/// A button of a [VideoEditorDock], an icon above its label.
class VideoEditorDockButton extends StatelessWidget {
  const VideoEditorDockButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDimmed = false,
    this.semanticLabel,
    super.key,
  });

  static const _disabledOpacity = 0.32;

  /// How long the button takes to dim and to light up again.
  static const _enableDuration = Duration(milliseconds: 120);

  final String label;

  /// Read out instead of [label], for one that says too little on its own.
  final String? semanticLabel;
  final DivineIconName icon;

  /// Called on a tap; `null` disables the button.
  final VoidCallback? onTap;

  /// Whether the button looks disabled although [onTap] is set, such as to say
  /// on a tap why it is.
  final bool isDimmed;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color!;
    final isEnabled = onTap != null && !isDimmed;
    return Semantics(
      label: semanticLabel ?? label,
      button: true,
      enabled: isEnabled,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: AnimatedOpacity(
          opacity: isEnabled ? 1 : _disabledOpacity,
          duration: _enableDuration.autoReduceMotion(context),
          child: Column(
            mainAxisAlignment: .center,
            spacing: 4,
            children: [
              DivineIcon(icon: icon, color: color),
              Flexible(
                child: Padding(
                  padding: const .symmetric(horizontal: 4),
                  child: _DockLabel(label, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A name under its icon, on two lines when one is too narrow for it.
///
/// A name that is still too wide shrinks instead of breaking inside a word.
class _DockLabel extends StatelessWidget {
  const _DockLabel(this.label, {required this.color});

  /// Two lines sit closer together, so that they fit the dock.
  static const _twoLineHeight = 1.1;

  /// Keeps the lower line off the round end of the dock.
  static const _twoLineInset = 2.0;

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = VineTheme.labelSmallFont(color: color);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final isTooWide = painter.width > constraints.maxWidth;
        painter.dispose();
        final lines = isTooWide ? _onTwoLines(label) : label;
        final isBroken = lines != label;
        return Padding(
          padding: .symmetric(horizontal: isBroken ? _twoLineInset : 0),
          child: FittedBox(
            fit: .scaleDown,
            child: Text(
              lines,
              textAlign: .center,
              style: isBroken ? style.copyWith(height: _twoLineHeight) : style,
            ),
          ),
        );
      },
    );
  }

  /// [label] broken at the space nearest its middle, if it has one.
  static String _onTwoLines(String label) {
    final middle = label.length / 2;
    int? nearest;
    for (final space in ' '.allMatches(label)) {
      if (nearest == null ||
          (space.start - middle).abs() < (nearest - middle).abs()) {
        nearest = space.start;
      }
    }
    if (nearest == null) return label;
    return '${label.substring(0, nearest)}\n${label.substring(nearest + 1)}';
  }
}
