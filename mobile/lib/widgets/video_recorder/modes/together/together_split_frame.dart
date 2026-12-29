// ABOUTME: A small video frame split into a layout's cells, for the Together
// ABOUTME: tab's sample videos and the pictures of its rooms

import 'package:flutter/widgets.dart';
import 'package:openvine/collab_room/collab_room_layout.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_cell_shape_widgets.dart';

/// Fills its box with [preset]'s cells, each built by [cellBuilder].
///
/// The frame stands for a video, so it stays the same in either appearance.
class TogetherSplitFrame extends StatelessWidget {
  /// Creates a frame split by [preset].
  const TogetherSplitFrame({
    required this.preset,
    required this.cellBuilder,
    this.gap = collabRoomCellGap,
    this.gapColor = collabRoomBorderColor,
    super.key,
  });

  /// The layout that splits the frame.
  final SplitScreenLayoutPreset preset;

  /// Builds what the cell at an index shows.
  final Widget Function(int index) cellBuilder;

  /// Space between two cells, as a fraction of the frame's shorter side.
  final double gap;

  /// What shows between the cells.
  final Color gapColor;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: gapColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final cells = preset.cells(aspectRatio: size.aspectRatio, gap: gap);
          return Stack(
            children: [
              for (final (index, (:rect, :shape)) in cells.indexed)
                Positioned.fromRect(
                  rect: Rect.fromLTWH(
                    rect.left * size.width,
                    rect.top * size.height,
                    rect.width * size.width,
                    rect.height * size.height,
                  ),
                  child: SplitScreenCellClip(
                    shape: shape,
                    child: cellBuilder(index),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
