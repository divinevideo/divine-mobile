// ABOUTME: Lens position the camera holds in place of autofocus
// ABOUTME: Runs from the nearest distance (0) to the farthest (1)

import 'package:equatable/equatable.dart';

/// The lens position the camera holds while focus is manual.
///
/// The position runs from the nearest distance the lens can focus at (0) to
/// the farthest, infinity (1). It is relative: many Android cameras report an
/// uncalibrated focus distance, so no position maps to a known distance.
class CameraManualFocus extends Equatable {
  /// Creates a manual focus.
  const CameraManualFocus({this.position});

  /// Creates a manual focus from a platform channel map.
  factory CameraManualFocus.fromMap(Map<dynamic, dynamic> map) {
    return CameraManualFocus(
      position: (map['position'] as num?)?.toDouble(),
    );
  }

  /// The lens position from near (0) to far (1), or null for where autofocus
  /// had the lens when manual focus turned on.
  final double? position;

  /// Converts this focus to a platform channel map.
  Map<String, dynamic> toMap() => {'position': position};

  @override
  String toString() => 'CameraManualFocus(position: $position)';

  @override
  List<Object?> get props => [position];
}
