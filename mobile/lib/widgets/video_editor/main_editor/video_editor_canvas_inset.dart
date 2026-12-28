// ABOUTME: Tells the editor's video how much room to keep above it, so the
// ABOUTME: start view can center it on the whole screen.

import 'package:flutter/widgets.dart';

/// How much room the video keeps above it: the status bar, unless this widget
/// lets it use the whole screen.
///
/// Only the video and what is drawn on it read this. The controls over it keep
/// clear of the status bar either way.
class VideoEditorCanvasInset extends InheritedWidget {
  const VideoEditorCanvasInset({
    required this.top,
    required super.child,
    super.key,
  });

  final double top;

  /// Whether a video centered on the whole screen lies under the status bar,
  /// as a portrait one does on a short phone.
  static bool isUnderStatusBar(BuildContext context, double? aspectRatio) {
    if (aspectRatio == null) return false;
    final screen = MediaQuery.sizeOf(context);
    final spaceAbove = (screen.height - screen.width / aspectRatio) / 2;
    return spaceAbove < MediaQuery.viewPaddingOf(context).top;
  }

  /// Watches the inset for the video in [context].
  static double of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<VideoEditorCanvasInset>()
          ?.top ??
      MediaQuery.viewPaddingOf(context).top;

  @override
  bool updateShouldNotify(VideoEditorCanvasInset oldWidget) =>
      top != oldWidget.top;
}
