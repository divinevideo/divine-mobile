// ABOUTME: Color temperature and tint the camera holds in place of auto WB
// ABOUTME: Kelvin and tint ranges the platform accepts, iOS only

import 'package:equatable/equatable.dart';

/// The color temperature and tint the camera holds while white balance is
/// manual. Only iOS supports it.
///
/// A value left null takes what auto white balance had at the moment manual
/// white balance turned on; the camera reports the value it took in
/// `CameraState.pictureSettings`.
class CameraManualWhiteBalance extends Equatable {
  /// Creates a manual white balance.
  const CameraManualWhiteBalance({this.temperature, this.tint});

  /// Creates a manual white balance from a platform channel map.
  factory CameraManualWhiteBalance.fromMap(Map<dynamic, dynamic> map) {
    return CameraManualWhiteBalance(
      temperature: (map['temperature'] as num?)?.toDouble(),
      tint: (map['tint'] as num?)?.toDouble(),
    );
  }

  /// The warmest light the camera balances for, in Kelvin.
  static const double minTemperature = 2500;

  /// The coldest light the camera balances for, in Kelvin.
  static const double maxTemperature = 8000;

  /// The most magenta tint, iOS's lower bound.
  static const double minTint = -150;

  /// The most green tint, iOS's upper bound.
  static const double maxTint = 150;

  /// The color temperature of the light, in Kelvin, or null for the one auto
  /// white balance measured.
  final double? temperature;

  /// The tint from magenta (negative) to green (positive), or null for the
  /// one auto white balance measured.
  final double? tint;

  /// Creates a copy with the given values replaced.
  CameraManualWhiteBalance copyWith({double? temperature, double? tint}) {
    return CameraManualWhiteBalance(
      temperature: temperature ?? this.temperature,
      tint: tint ?? this.tint,
    );
  }

  /// Converts this white balance to a platform channel map.
  Map<String, dynamic> toMap() => {'temperature': temperature, 'tint': tint};

  @override
  String toString() =>
      'CameraManualWhiteBalance(temperature: $temperature, tint: $tint)';

  @override
  List<Object?> get props => [temperature, tint];
}
