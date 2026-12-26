// ABOUTME: A split-screen layout by its name, and as a tile to pick it from
// ABOUTME: in the collaborative room

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';

/// Sizes of a row of [SplitScreenPresetTile]s.
abstract final class SplitScreenPresetPicker {
  /// Height of a tile, and so of the row.
  static const double tileHeight = 56;
}

/// A tile drawing [preset]'s cells, the picked one outlined in the accent.
///
/// Shown in the collaborative room, where the author picks the layout everyone
/// films in.
class SplitScreenPresetTile extends StatelessWidget {
  const SplitScreenPresetTile({
    required this.preset,
    required this.frameAspectRatio,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final SplitScreenLayoutPreset preset;
  final double frameAspectRatio;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      button: true,
      selected: isSelected,
      label: splitScreenPresetLabel(context, preset),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: SplitScreenPresetPicker.tileHeight,
          padding: const .all(8),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: .circular(16),
            border: .all(
              width: 2,
              color: isSelected ? colors.accentBrand : colors.outlineMuted,
            ),
          ),
          child: Center(
            child: AspectRatio(
              aspectRatio: frameAspectRatio,
              child: CustomPaint(
                painter: _PresetPainter(
                  cells: preset.cells(
                    aspectRatio: frameAspectRatio,
                    gap: _iconGap,
                  ),
                  color: isSelected
                      ? colors.accentBrand
                      : colors.onSurfaceMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Wide enough that the cells read as separate at icon size.
  static const double _iconGap = 0.08;
}

/// What [preset] is called.
String splitScreenPresetLabel(
  BuildContext context,
  SplitScreenLayoutPreset preset,
) => switch (preset) {
  .sideBySide => context.l10n.videoEditorLayoutPresetSideBySide,
  .stacked => context.l10n.videoEditorLayoutPresetStacked,
  .slantedSideBySide => context.l10n.videoEditorLayoutPresetSlantedSideBySide,
  .slantedStacked => context.l10n.videoEditorLayoutPresetSlantedStacked,
  .threeColumns => context.l10n.videoEditorLayoutPresetThreeColumns,
  .threeStacked => context.l10n.videoEditorLayoutPresetThreeStacked,
  .slantedThreeStacked =>
    context.l10n.videoEditorLayoutPresetSlantedThreeStacked,
  .oneOverTwo => context.l10n.videoEditorLayoutPresetOneOverTwo,
  .twoOverOne => context.l10n.videoEditorLayoutPresetTwoOverOne,
  .oneBesideTwo => context.l10n.videoEditorLayoutPresetOneBesideTwo,
  .twoBesideOne => context.l10n.videoEditorLayoutPresetTwoBesideOne,
  .grid => context.l10n.videoEditorLayoutPresetGrid,
  .fourColumns => context.l10n.videoEditorLayoutPresetFourColumns,
  .fourStacked => context.l10n.videoEditorLayoutPresetFourStacked,
  .oneOverThree => context.l10n.videoEditorLayoutPresetOneOverThree,
  .threeOverOne => context.l10n.videoEditorLayoutPresetThreeOverOne,
  .oneBesideThree => context.l10n.videoEditorLayoutPresetOneBesideThree,
  .threeBesideOne => context.l10n.videoEditorLayoutPresetThreeBesideOne,
  .pictureInPictureTopLeft =>
    context.l10n.videoEditorLayoutPresetPictureInPictureTopLeft,
  .pictureInPictureTopRight =>
    context.l10n.videoEditorLayoutPresetPictureInPictureTopRight,
  .pictureInPictureBottomLeft =>
    context.l10n.videoEditorLayoutPresetPictureInPictureBottomLeft,
  .pictureInPictureBottomRight =>
    context.l10n.videoEditorLayoutPresetPictureInPictureBottomRight,
  .circleTopLeft => context.l10n.videoEditorLayoutPresetCircleTopLeft,
  .circleTopRight => context.l10n.videoEditorLayoutPresetCircleTopRight,
  .circleBottomLeft => context.l10n.videoEditorLayoutPresetCircleBottomLeft,
  .circleBottomRight => context.l10n.videoEditorLayoutPresetCircleBottomRight,
  .twoCircles => context.l10n.videoEditorLayoutPresetTwoCircles,
  .threeCircles => context.l10n.videoEditorLayoutPresetThreeCircles,
};

class _PresetPainter extends CustomPainter {
  const _PresetPainter({required this.cells, required this.color});

  final List<SplitScreenCellGeometry> cells;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color;
    // The picture-in-picture window sits on its big cell, so it is cut out of
    // it to stay visible at icon size. A round window already has its ring
    // cut out of the cell under it.
    final outline = Paint()
      ..color = VineTheme.transparent
      ..blendMode = BlendMode.clear;
    canvas.saveLayer(Offset.zero & size, Paint());
    for (final (index, (:rect, :shape)) in cells.indexed) {
      final inTile = Rect.fromLTWH(
        rect.left * size.width,
        rect.top * size.height,
        rect.width * size.width,
        rect.height * size.height,
      );
      if (!shape.isRectangle) {
        canvas.drawPath(shape.pathIn(inTile), fill);
        continue;
      }
      if (index > 0 && cells.first.rect.overlaps(rect)) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(inTile.inflate(1.5), const .circular(3)),
          outline,
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(inTile, const .circular(2)),
        fill,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PresetPainter oldDelegate) =>
      oldDelegate.color != color || !listEquals(oldDelegate.cells, cells);
}
