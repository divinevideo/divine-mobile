// ABOUTME: Moves the editor's top buttons and dock off the edges of the screen
// ABOUTME: while its video flies in from the recorder or to the post details.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight_host.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_landing.dart';

/// Builds a control at an edge of the screen with how far it is off it: `0`,
/// or up to `1` while the video flies into the editor or out of it.
class VideoEditorEdgeSlideBuilder extends StatelessWidget {
  const VideoEditorEdgeSlideBuilder({
    required this.builder,
    required this.child,
    super.key,
  });

  final Widget Function(BuildContext context, double away, Widget? child)
  builder;

  /// Passed on to [builder], for what does not change on the way.
  final Widget child;

  @override
  Widget build(BuildContext context) => RecorderEditorArrivalBuilder(
    builder: (context, arrival, child) => EditorMetadataDepartureBuilder(
      builder: (context, departure, child) =>
          builder(context, math.max(1 - arrival, departure), child),
      child: child,
    ),
    child: child,
  );
}
