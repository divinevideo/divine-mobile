// ABOUTME: A dark pill over the preview that says what a canvas tool of the
// ABOUTME: video editor waits for, such as placing a point.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The instruction shown over the preview while a tool waits for a gesture on
/// it.
class VideoEditorHintPill extends StatelessWidget {
  /// Creates a pill that shows [text].
  const VideoEditorHintPill({required this.text, super.key});

  /// What to do on the preview.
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
