// ABOUTME: Reusable top toolbar for video editor sub-editors.
// ABOUTME: Provides close/done buttons with an optional center widget.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_glass_icon_button.dart';

/// Reusable top bar for video editor sub-editors.
///
/// Displays a close button on the left and a done button on the right.
/// An optional [center] widget is placed between the two buttons.
///
/// The row spaces its children out, so the buttons always sit at opposite
/// ends. The caller controls how [center] sizes itself (e.g. wrap it in
/// [Flexible] as needed).
class VideoEditorToolbar extends StatelessWidget {
  const VideoEditorToolbar({
    required this.onClose,
    required this.closeSemanticLabel,
    required this.doneSemanticLabel,
    this.onDone,
    this.closeIcon = DivineIconName.x,
    this.doneIcon = DivineIconName.check,
    this.closeType = DivineIconButtonType.ghostSecondary,
    this.isCloseOnGlass = false,
    this.center,
    this.secondaryTrailing,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 0),
    super.key,
  });

  /// Called when the close button is pressed.
  final VoidCallback onClose;

  /// Called when the done button is pressed.
  ///
  /// When null the done button is rendered in its disabled state.
  final VoidCallback? onDone;

  /// Icon shown on the close button. Defaults to [DivineIconName.x].
  final DivineIconName closeIcon;

  /// Icon shown on the done button. Defaults to [DivineIconName.check].
  final DivineIconName doneIcon;

  /// Visual style of the close button. Defaults to [DivineIconButtonType.ghostSecondary].
  final DivineIconButtonType closeType;

  /// Whether the close button lies on the main editor's glass, in place of
  /// [closeType].
  final bool isCloseOnGlass;

  /// Accessibility label for the close button.
  final String closeSemanticLabel;

  /// Accessibility label for the done button.
  final String doneSemanticLabel;

  /// Optional widget displayed between the close and done buttons.
  final Widget? center;

  /// Optional secondary action rendered immediately before the done button.
  final Widget? secondaryTrailing;

  /// Outer padding around the toolbar row.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: padding,
        child: Row(
          spacing: 12,
          mainAxisAlignment: .spaceBetween,
          children: [
            Hero(
              tag: VideoEditorConstants.heroToolbarLeadingId,
              child: isCloseOnGlass
                  ? VideoEditorGlassIconButton(
                      icon: closeIcon,
                      semanticLabel: closeSemanticLabel,
                      onPressed: onClose,
                    )
                  : DivineIconButton(
                      icon: closeIcon,
                      semanticLabel: closeSemanticLabel,
                      size: .small,
                      type: closeType,
                      onPressed: onClose,
                    ),
            ),
            ?center,
            if (secondaryTrailing != null)
              Row(
                mainAxisSize: .min,
                spacing: 8,
                children: [
                  secondaryTrailing!,
                  Hero(
                    tag: VideoEditorConstants.heroToolbarTrailingId,
                    child: DivineIconButton(
                      icon: doneIcon,
                      semanticLabel: doneSemanticLabel,
                      size: .small,
                      onPressed: onDone,
                    ),
                  ),
                ],
              )
            else
              Hero(
                tag: VideoEditorConstants.heroToolbarTrailingId,
                child: DivineIconButton(
                  icon: doneIcon,
                  semanticLabel: doneSemanticLabel,
                  size: .small,
                  onPressed: onDone,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
