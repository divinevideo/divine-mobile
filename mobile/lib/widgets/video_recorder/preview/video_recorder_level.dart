// ABOUTME: Viewfinder level: a horizon line over the camera preview
// ABOUTME: Turns into one green line when the camera is held straight

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/camera_level/camera_level_cubit.dart';
import 'package:openvine/blocs/camera_level/camera_level_state.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';

/// Draws the level over the camera preview while the user has it on and the
/// camera runs.
///
/// The motion sensors run only while this is on screen: the level reads them
/// through a [CameraLevelCubit] that lives as long as the level shows.
class VideoRecorderLevel extends StatelessWidget {
  /// Creates the viewfinder level.
  const VideoRecorderLevel({super.key});

  @override
  Widget build(BuildContext context) {
    final isVisible = context.select(
      (VideoRecorderBloc b) =>
          b.state.isLevelVisible && b.state.isCameraInitialized,
    );
    if (!isVisible) return const SizedBox.shrink();
    return BlocProvider(
      create: (context) => CameraLevelCubit(
        gravityUpdates: context.read<VideoRecorderBloc>().gravityUpdates,
      ),
      child: const _LevelView(),
    );
  }
}

class _LevelView extends StatelessWidget {
  const _LevelView();

  @override
  Widget build(BuildContext context) {
    // A visual aid only, like the grid: it takes no taps and has nothing
    // for a screen reader to say.
    return IgnorePointer(
      child: ExcludeSemantics(
        child: BlocBuilder<CameraLevelCubit, CameraLevelState>(
          builder: (context, state) {
            final lineAngle = state.lineAngle;
            if (lineAngle == null) return const SizedBox.shrink();
            return CustomPaint(
              size: Size.infinite,
              painter: LevelPainter(
                lineAngle: lineAngle,
                referenceAngle: state.referenceAngle,
                isLevel: state.isLevel,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Paints the level: a line along the horizon through the middle of the
/// preview, and two short marks either side of it along the nearest right
/// angle of the screen. When the camera is level the line closes the gaps
/// and the whole level turns green.
@visibleForTesting
class LevelPainter extends CustomPainter {
  /// Creates a level painter.
  const LevelPainter({
    required this.lineAngle,
    required this.referenceAngle,
    required this.isLevel,
  });

  /// The horizon's angle on the screen, in radians, clockwise.
  final double lineAngle;

  /// The angle the fixed marks run along, in radians, clockwise.
  final double referenceAngle;

  /// Whether the camera is level.
  final bool isLevel;

  /// Half the length of the horizon line, as a share of the shorter side.
  static const double _lineHalfLength = 0.16;

  /// The gap between the line's ends and the marks, as a share of the
  /// shorter side.
  static const double _markGap = 0.04;

  /// The length of each mark, as a share of the shorter side.
  static const double _markLength = 0.08;

  @override
  void paint(Canvas canvas, Size size) {
    final shortestSide = size.shortestSide;
    final center = size.center(Offset.zero);
    final lineHalf = shortestSide * _lineHalfLength;
    final markStart = lineHalf + shortestSide * _markGap;
    final markEnd = markStart + shortestSide * _markLength;
    final color = isLevel ? VineTheme.vineGreen : VineTheme.whiteText;

    // Over a bright sky a thin white line disappears; a soft dark edge
    // keeps it readable on any picture.
    final shadow = Paint()
      ..color = VineTheme.scrim30
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    void drawAlong(double angle, double from, double to) {
      final direction = Offset(math.cos(angle), math.sin(angle));
      final start = center + direction * from;
      final end = center + direction * to;
      canvas
        ..drawLine(start, end, shadow)
        ..drawLine(start, end, stroke);
    }

    final horizon = isLevel ? markStart : lineHalf;
    drawAlong(lineAngle, -horizon, horizon);
    drawAlong(referenceAngle, markStart, markEnd);
    drawAlong(referenceAngle, -markEnd, -markStart);
  }

  @override
  bool shouldRepaint(LevelPainter oldDelegate) =>
      lineAngle != oldDelegate.lineAngle ||
      referenceAngle != oldDelegate.referenceAngle ||
      isLevel != oldDelegate.isLevel;
}
