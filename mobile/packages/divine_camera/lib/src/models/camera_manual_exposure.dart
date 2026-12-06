// ABOUTME: ISO and shutter speed the camera holds in place of auto exposure
// ABOUTME: An unset value takes what the camera metered when manual began

import 'package:equatable/equatable.dart';

/// The ISO and exposure duration (shutter speed) the camera holds while
/// exposure is manual.
///
/// A value left null takes what auto exposure metered at the moment manual
/// exposure turned on; the camera reports the value it took in
/// `CameraState.pictureSettings`. The platform clamps both values to the
/// active camera's range (`CameraPictureCapabilities.minIso` and the like),
/// and never exposes longer than a frame at 30 fps.
///
/// A rebind to a camera with narrower ranges reports what that camera runs,
/// and keeps the values set for a camera that reaches them. Setting the
/// reported values back unchanged, as any other picture change does, keeps
/// them too.
class CameraManualExposure extends Equatable {
  /// Creates a manual exposure.
  const CameraManualExposure({this.iso, this.exposureDuration});

  /// Creates a manual exposure from a platform channel map.
  factory CameraManualExposure.fromMap(Map<dynamic, dynamic> map) {
    final durationUs = map['exposureDurationUs'] as num?;
    return CameraManualExposure(
      iso: (map['iso'] as num?)?.toDouble(),
      exposureDuration: durationUs == null
          ? null
          : Duration(microseconds: durationUs.round()),
    );
  }

  /// The sensor sensitivity, or null for the metered one.
  final double? iso;

  /// How long each frame is exposed, or null for the metered duration.
  final Duration? exposureDuration;

  /// Creates a copy with the given values replaced.
  CameraManualExposure copyWith({double? iso, Duration? exposureDuration}) {
    return CameraManualExposure(
      iso: iso ?? this.iso,
      exposureDuration: exposureDuration ?? this.exposureDuration,
    );
  }

  /// Converts this exposure to a platform channel map.
  Map<String, dynamic> toMap() {
    return {
      'iso': iso,
      'exposureDurationUs': exposureDuration?.inMicroseconds,
    };
  }

  @override
  String toString() =>
      'CameraManualExposure(iso: $iso, exposureDuration: $exposureDuration)';

  @override
  List<Object?> get props => [iso, exposureDuration];
}
