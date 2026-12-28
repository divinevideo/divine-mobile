// ABOUTME: Frosted surface of the controls over the video in the main editor.

import 'dart:ui';

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The frosted surface of the dock, of the trash that takes its place and of
/// the buttons at the top.
///
/// Dark in either appearance unless given another [color], like other controls
/// that lie over a video.
class VideoEditorGlass extends StatelessWidget {
  const VideoEditorGlass({
    required this.child,
    this.color = defaultColor,
    this.borderColor,
    this.borderRadius,
    super.key,
  });

  static const Color defaultColor = VineTheme.scrim56;
  static final Color defaultBorderColor = VineTheme.whiteText.withValues(
    alpha: 0.2,
  );
  static const _blurSigma = 20.0;

  final Color color;

  /// The thin outline, [defaultBorderColor] when `null`.
  final Color? borderColor;

  /// The corners, or fully round ends when `null`.
  final BorderRadius? borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final side = BorderSide(color: borderColor ?? defaultBorderColor);
    final shape = switch (borderRadius) {
      final radius? => RoundedRectangleBorder(borderRadius: radius, side: side),
      null => StadiumBorder(side: side),
    };
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      // One blur for all of them, shared through the editor's BackdropGroup.
      child: BackdropFilter.grouped(
        filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
        child: Material(color: color, shape: shape, child: child),
      ),
    );
  }
}
