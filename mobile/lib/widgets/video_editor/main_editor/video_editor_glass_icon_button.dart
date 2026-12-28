// ABOUTME: Small icon button on the frosted glass of the main editor's dock.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_glass.dart';

/// A small [DivineIconButton] on [VideoEditorGlass], which gives it the color
/// of the dock. It keeps the corners of the buttons beside it.
class VideoEditorGlassIconButton extends StatelessWidget {
  const VideoEditorGlassIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.semanticIdentifier,
    super.key,
  });

  /// The icon, the space around it and the corners of a small button.
  static const _iconSize = 24.0;
  static const _padding = 8.0;
  static const _borderRadius = BorderRadius.all(Radius.circular(16));

  final DivineIconName icon;
  final String semanticLabel;
  final String? semanticIdentifier;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: .center,
    children: [
      VideoEditorGlass(
        borderRadius: _borderRadius,
        child: SizedBox.square(
          dimension: DivineIcon.scaleSize(context, _iconSize) + 2 * _padding,
        ),
      ),
      DivineIconButton(
        icon: icon,
        semanticLabel: semanticLabel,
        semanticIdentifier: semanticIdentifier,
        size: .small,
        type: .ghostOverMedia,
        backgroundColor: VineTheme.transparent,
        foregroundColor: VineTheme.whiteText,
        onPressed: onPressed,
      ),
    ],
  );
}
