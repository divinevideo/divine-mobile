// ABOUTME: State of the viewfinder level: where the horizon line runs on screen
// ABOUTME: and whether the camera is held straight

import 'package:equatable/equatable.dart';

/// Where the viewfinder level draws the horizon, and whether the camera is
/// held straight.
class CameraLevelState extends Equatable {
  /// Creates a level state. Without a [lineAngle] the level draws nothing.
  const CameraLevelState({
    this.lineAngle,
    this.referenceAngle = 0,
    this.isLevel = false,
  });

  /// The angle the horizon line is drawn at, in radians, clockwise on the
  /// screen: the real horizon, or exactly [referenceAngle] while [isLevel].
  ///
  /// Null while there is no reading yet, while the phone lies too flat for
  /// a horizon to mean anything, and where the sensors are missing.
  final double? lineAngle;

  /// The right angle of the screen nearest to the horizon, in radians,
  /// clockwise: 0 for a phone held upright, ±π/2 for one held sideways. The
  /// level's fixed marks run along it.
  final double referenceAngle;

  /// Whether the horizon runs within a degree of [referenceAngle].
  final bool isLevel;

  @override
  List<Object?> get props => [lineAngle, referenceAngle, isLevel];
}
