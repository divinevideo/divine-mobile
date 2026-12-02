// ABOUTME: Tinted, optionally frosted backdrop for chrome over video:
// ABOUTME: the playback toggles pill and the closed-caption pill.

import 'dart:ui';

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Tinted backdrop for chrome drawn over video, blurred unless [blur] is off.
///
/// Every blurred surface uses the same [blurSigma]. The tint defaults to
/// scrim-30 in dark mode and the light media-chrome surface in light mode;
/// [color] overrides it.
class MediaChromeBackdrop extends StatelessWidget {
  /// Creates a backdrop clipped to [borderRadius] behind [child].
  const MediaChromeBackdrop({
    required this.borderRadius,
    required this.child,
    this.color,
    this.blur = true,
    this.border,
    this.boxShadow,
    super.key,
  });

  /// Gaussian blur sigma applied to whatever sits behind the backdrop.
  static const blurSigma = 4.0;

  /// Corner radius of the clip and the tint.
  final BorderRadius borderRadius;

  /// Tint painted behind [child], in place of the theme's media chrome.
  final Color? color;

  /// Whether to blur what sits behind the tint by [blurSigma].
  final bool blur;

  /// Optional outline painted on top of the tint.
  final BoxBorder? border;

  /// Optional shadow painted with the tint.
  final List<BoxShadow>? boxShadow;

  /// Content drawn on the backdrop.
  final Widget child;

  /// Default tint when no [color] is given.
  static Color backgroundOf(BuildContext context) =>
      _isLightOf(context) ? context.vineColors.mediaChrome : VineTheme.scrim30;

  /// Ink for icons and text drawn on the default tint.
  static Color foregroundOf(BuildContext context) => _isLightOf(context)
      ? context.vineColors.mediaChromeForeground
      : VineTheme.onSurface;

  static bool _isLightOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;

  @override
  Widget build(BuildContext context) {
    final tint = DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? backgroundOf(context),
        borderRadius: borderRadius,
        border: border,
        boxShadow: boxShadow,
      ),
      child: child,
    );
    return ClipRRect(
      borderRadius: borderRadius,
      child: blur
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
              child: tint,
            )
          : tint,
    );
  }
}
