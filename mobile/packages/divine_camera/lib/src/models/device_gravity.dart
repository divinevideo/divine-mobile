// ABOUTME: Direction of gravity relative to the screen, from the motion sensors
// ABOUTME: Drives the viewfinder level: roll is the tilt, z how flat it lies

import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// The direction of gravity in the screen's coordinates, as a unit vector.
///
/// The axes follow the screen as the user sees it: x points right, y points
/// up and z out of the screen toward the user. A phone held upright reads
/// `(0, -1, 0)`; lying face up on a table it reads `(0, 0, -1)`.
///
/// iOS reads it from Core Motion's device motion, Android from the gravity
/// sensor (or the accelerometer where a phone has no gyroscope). Both map it
/// onto the current interface orientation, so it stays in screen terms on a
/// tablet whose natural orientation is landscape.
class DeviceGravity extends Equatable {
  /// Creates a gravity reading.
  const DeviceGravity({required this.x, required this.y, required this.z});

  /// Reads a gravity reading from the `[x, y, z]` list the platform sends.
  factory DeviceGravity.fromList(List<dynamic> values) {
    return DeviceGravity(
      x: (values[0] as num).toDouble(),
      y: (values[1] as num).toDouble(),
      z: (values[2] as num).toDouble(),
    );
  }

  /// Gravity along the screen's horizontal axis, positive to the right.
  final double x;

  /// Gravity along the screen's vertical axis, positive upward.
  final double y;

  /// Gravity along the axis out of the screen, positive toward the user.
  final double z;

  /// How far the phone is turned away from upright, in radians, clockwise
  /// as the user looks at the screen: 0 upright, π/2 turned onto its left
  /// side so the top points right, ±π upside down.
  double get roll => math.atan2(x, -y);

  /// How flat the phone lies: 0 upright, 1 face up or face down. Past about
  /// 0.9 [roll] stops meaning anything, since gravity no longer runs along
  /// the screen.
  double get flatness => z.abs().clamp(0.0, 1.0);

  @override
  String toString() => 'DeviceGravity(x: $x, y: $y, z: $z)';

  @override
  List<Object?> get props => [x, y, z];
}
