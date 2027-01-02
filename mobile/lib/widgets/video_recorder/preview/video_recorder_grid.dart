// ABOUTME: Viewfinder grid: thirds, halves, quarters or squares over the preview
// ABOUTME: Stays on screen during a take and is never part of the video

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/models/video_recorder/camera_grid_style.dart';

/// Draws the grid over the camera preview while the user has it on, also
/// during a take: its lines mark places to keep to while filming.
class VideoRecorderGrid extends StatelessWidget {
  /// Creates the viewfinder grid.
  const VideoRecorderGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final (:isVisible, :style) = context.select(
      (VideoRecorderBloc b) => (
        isVisible: b.state.showGridLines,
        style: b.state.activeGridStyle,
      ),
    );

    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: isVisible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeInOut,
        child: CustomPaint(painter: CameraGridPainter(style)),
      ),
    );
  }
}

/// Paints the lines of a [CameraGridStyle].
class CameraGridPainter extends CustomPainter {
  /// Creates a grid painter.
  const CameraGridPainter(this.style, {this.strokeScale = 1});

  /// Which lines to draw.
  final CameraGridStyle style;

  /// Thins the lines for a small example of the grid.
  final double strokeScale;

  /// How many squares fit along the shorter side.
  static const int _squaresPerShortSide = 8;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case .thirds:
        _drawLines(canvas, size, _split(size, 3), _strong);
      case .halves:
        _drawLines(canvas, size, _split(size, 2), _strong);
      case .quarters:
        _drawLines(canvas, size, _split(size, 4), _strong);
      case .squares:
        // The middle stands out, so the squares can be counted from it.
        _drawLines(canvas, size, _squares(size), [
          Paint()
            ..color = VineTheme.onSurfaceVariant
            ..strokeWidth = strokeScale,
        ]);
        _drawLines(canvas, size, _split(size, 2), _strong);
    }
  }

  /// A line to read at a glance while moving: a soft dark edge keeps it
  /// visible on a bright picture, as on the level.
  List<Paint> get _strong => [
    Paint()
      ..color = VineTheme.scrim30
      ..strokeWidth = 3 * strokeScale,
    Paint()
      ..color = VineTheme.whiteText
      ..strokeWidth = 1.5 * strokeScale,
  ];

  static ({List<double> xs, List<double> ys}) _split(Size size, int parts) => (
    xs: [for (var i = 1; i < parts; i++) size.width * i / parts],
    ys: [for (var i = 1; i < parts; i++) size.height * i / parts],
  );

  /// Squares counted out from the middle, where [_split] draws the line; a
  /// longer side ends in cut ones.
  static ({List<double> xs, List<double> ys}) _squares(Size size) {
    final side = size.shortestSide / _squaresPerShortSide;
    List<double> along(double length) => [
      if (side > 0)
        for (var offset = side; offset < length / 2; offset += side) ...[
          length / 2 - offset,
          length / 2 + offset,
        ],
    ];
    return (xs: along(size.width), ys: along(size.height));
  }

  static void _drawLines(
    Canvas canvas,
    Size size,
    ({List<double> xs, List<double> ys}) lines,
    List<Paint> strokes,
  ) {
    for (final stroke in strokes) {
      for (final x in lines.xs) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), stroke);
      }
      for (final y in lines.ys) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), stroke);
      }
    }
  }

  @override
  bool shouldRepaint(CameraGridPainter oldDelegate) =>
      style != oldDelegate.style || strokeScale != oldDelegate.strokeScale;
}
