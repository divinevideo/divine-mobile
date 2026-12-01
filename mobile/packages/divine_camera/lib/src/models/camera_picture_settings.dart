// ABOUTME: Exposure, lock and white balance values applied to the camera
// ABOUTME: Sent to the platform as one set so every bind can re-apply them

import 'package:divine_camera/src/models/white_balance_mode.dart';
import 'package:equatable/equatable.dart';

/// The picture values the user set on the camera: exposure compensation,
/// the exposure, focus and white balance locks, and the white balance mode.
///
/// The platform keeps the last set it received and applies it again after
/// every bind (an automatic lens change while zooming, a stabilization
/// change), so values survive those rebinds. Flipping between the front and
/// the back camera resets them to [CameraPictureSettings.new]'s defaults.
class CameraPictureSettings extends Equatable {
  /// Creates picture settings. The defaults are the camera's automatic
  /// behavior.
  const CameraPictureSettings({
    this.exposureOffset = 0,
    this.isExposureLocked = false,
    this.isFocusLocked = false,
    this.isWhiteBalanceLocked = false,
    this.whiteBalanceMode = DivineWhiteBalanceMode.auto,
  });

  /// Creates picture settings from a platform channel map.
  factory CameraPictureSettings.fromMap(Map<dynamic, dynamic> map) {
    return CameraPictureSettings(
      exposureOffset: (map['exposureOffset'] as num?)?.toDouble() ?? 0,
      isExposureLocked: map['isExposureLocked'] as bool? ?? false,
      isFocusLocked: map['isFocusLocked'] as bool? ?? false,
      isWhiteBalanceLocked: map['isWhiteBalanceLocked'] as bool? ?? false,
      whiteBalanceMode: DivineWhiteBalanceMode.fromNativeString(
        map['whiteBalanceMode'] as String? ?? 'auto',
      ),
    );
  }

  /// Exposure compensation in EV stops; 0 leaves auto exposure unchanged.
  final double exposureOffset;

  /// Whether auto exposure is held at its current values.
  final bool isExposureLocked;

  /// Whether focus is held. iOS holds the lens where it is; Android focuses
  /// once at the last tapped point (or the center), then holds.
  final bool isFocusLocked;

  /// Whether auto white balance is held at its current values.
  ///
  /// Only meaningful with [DivineWhiteBalanceMode.auto]: a preset is already
  /// a fixed white balance.
  final bool isWhiteBalanceLocked;

  /// The white balance mode.
  final DivineWhiteBalanceMode whiteBalanceMode;

  /// Whether any value differs from the camera's automatic behavior.
  bool get isCustomized => this != const CameraPictureSettings();

  /// Creates a copy of these settings with the given fields replaced.
  CameraPictureSettings copyWith({
    double? exposureOffset,
    bool? isExposureLocked,
    bool? isFocusLocked,
    bool? isWhiteBalanceLocked,
    DivineWhiteBalanceMode? whiteBalanceMode,
  }) {
    return CameraPictureSettings(
      exposureOffset: exposureOffset ?? this.exposureOffset,
      isExposureLocked: isExposureLocked ?? this.isExposureLocked,
      isFocusLocked: isFocusLocked ?? this.isFocusLocked,
      isWhiteBalanceLocked: isWhiteBalanceLocked ?? this.isWhiteBalanceLocked,
      whiteBalanceMode: whiteBalanceMode ?? this.whiteBalanceMode,
    );
  }

  /// Converts these settings to a platform channel map.
  Map<String, dynamic> toMap() {
    return {
      'exposureOffset': exposureOffset,
      'isExposureLocked': isExposureLocked,
      'isFocusLocked': isFocusLocked,
      'isWhiteBalanceLocked': isWhiteBalanceLocked,
      'whiteBalanceMode': whiteBalanceMode.toNativeString(),
    };
  }

  @override
  String toString() =>
      'CameraPictureSettings(exposureOffset: $exposureOffset, '
      'isExposureLocked: $isExposureLocked, '
      'isFocusLocked: $isFocusLocked, '
      'isWhiteBalanceLocked: $isWhiteBalanceLocked, '
      'whiteBalanceMode: $whiteBalanceMode)';

  @override
  List<Object?> get props => [
    exposureOffset,
    isExposureLocked,
    isFocusLocked,
    isWhiteBalanceLocked,
    whiteBalanceMode,
  ];
}
