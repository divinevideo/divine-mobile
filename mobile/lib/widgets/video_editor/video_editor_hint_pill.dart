// ABOUTME: A line of instruction over the video, for a tool that works by
// ABOUTME: touching the canvas.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';

/// Tells what to do on the canvas, readable over any footage.
///
/// Wrap it in an [IgnorePointer], so it never blocks the canvas it lies on.
class VideoEditorHintPill extends StatelessWidget {
  /// Creates a [VideoEditorHintPill].
  const VideoEditorHintPill({required this.text, super.key});

  /// The instruction.
  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VineTheme.scrim65,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 16, vertical: 10),
        child: Text(
          text,
          textAlign: .center,
          style: VineTheme.labelMediumFont(color: VineTheme.whiteText),
        ),
      ),
    );
  }
}
