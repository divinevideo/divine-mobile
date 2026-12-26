// ABOUTME: Exposure, focus and white balance values applied to the camera
// ABOUTME: Sent to the platform as one set so every bind can re-apply them

import 'package:divine_camera/src/models/camera_manual_exposure.dart';
import 'package:divine_camera/src/models/camera_manual_focus.dart';
import 'package:divine_camera/src/models/camera_manual_white_balance.dart';
import 'package:divine_camera/src/models/white_balance_mode.dart';
import 'package:equatable/equatable.dart';

/// The picture values the user set on the camera: exposure compensation,
/// the exposure, focus and white balance locks, the white balance mode, and
/// the manual exposure, focus and white balance.
///
/// The platform keeps the last set it received and applies it again after
/// every bind (an automatic lens change while zooming, a stabilization
/// change), so values survive those rebinds. Flipping between the front and
/// the back camera resets them to [CameraPictureSettings.new]'s defaults.
///
/// A manual value replaces the automatic controls of its kind: with
/// [manualExposure] the camera ignores [exposureOffset] and
/// [isExposureLocked] and runs without low-light boost or auto flash; with
/// [manualFocus] it ignores [isFocusLocked]; with [manualWhiteBalance] it
/// ignores [whiteBalanceMode] and [isWhiteBalanceLocked].
class CameraPictureSettings extends Equatable {
  /// Creates picture settings. The defaults are the camera's automatic
  /// behavior.
  const CameraPictureSettings({
    this.exposureOffset = 0,
    this.isExposureLocked = false,
    this.isFocusLocked = false,
    this.isWhiteBalanceLocked = false,
    this.whiteBalanceMode = DivineWhiteBalanceMode.auto,
    this.manualExposure,
    this.manualFocus,
    this.manualWhiteBalance,
  });

  /// Creates picture settings from a platform channel map.
  factory CameraPictureSettings.fromMap(Map<dynamic, dynamic> map) {
    final manualExposure = map['manualExposure'] as Map<dynamic, dynamic>?;
    final manualFocus = map['manualFocus'] as Map<dynamic, dynamic>?;
    final manualWhiteBalance =
        map['manualWhiteBalance'] as Map<dynamic, dynamic>?;
    return CameraPictureSettings(
      exposureOffset: (map['exposureOffset'] as num?)?.toDouble() ?? 0,
      isExposureLocked: map['isExposureLocked'] as bool? ?? false,
      isFocusLocked: map['isFocusLocked'] as bool? ?? false,
      isWhiteBalanceLocked: map['isWhiteBalanceLocked'] as bool? ?? false,
      whiteBalanceMode: DivineWhiteBalanceMode.fromNativeString(
        map['whiteBalanceMode'] as String? ?? 'auto',
      ),
      manualExposure: manualExposure == null
          ? null
          : CameraManualExposure.fromMap(manualExposure),
      manualFocus: manualFocus == null
          ? null
          : CameraManualFocus.fromMap(manualFocus),
      manualWhiteBalance: manualWhiteBalance == null
          ? null
          : CameraManualWhiteBalance.fromMap(manualWhiteBalance),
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

  /// The ISO and shutter speed the camera holds, or null for auto exposure.
  final CameraManualExposure? manualExposure;

  /// The lens position the camera holds, or null for autofocus.
  final CameraManualFocus? manualFocus;

  /// The color temperature and tint the camera holds, or null for the
  /// automatic white balance and its presets.
  final CameraManualWhiteBalance? manualWhiteBalance;

  /// Whether any value differs from the camera's automatic behavior.
  bool get isCustomized => this != const CameraPictureSettings();

  /// Creates a copy of these settings with the given fields replaced.
  ///
  /// The `clear` flags put a manual value back to automatic.
  CameraPictureSettings copyWith({
    double? exposureOffset,
    bool? isExposureLocked,
    bool? isFocusLocked,
    bool? isWhiteBalanceLocked,
    DivineWhiteBalanceMode? whiteBalanceMode,
    CameraManualExposure? manualExposure,
    CameraManualFocus? manualFocus,
    CameraManualWhiteBalance? manualWhiteBalance,
    bool clearManualExposure = false,
    bool clearManualFocus = false,
    bool clearManualWhiteBalance = false,
  }) {
    return CameraPictureSettings(
      exposureOffset: exposureOffset ?? this.exposureOffset,
      isExposureLocked: isExposureLocked ?? this.isExposureLocked,
      isFocusLocked: isFocusLocked ?? this.isFocusLocked,
      isWhiteBalanceLocked: isWhiteBalanceLocked ?? this.isWhiteBalanceLocked,
      whiteBalanceMode: whiteBalanceMode ?? this.whiteBalanceMode,
      manualExposure: clearManualExposure
          ? null
          : manualExposure ?? this.manualExposure,
      manualFocus: clearManualFocus ? null : manualFocus ?? this.manualFocus,
      manualWhiteBalance: clearManualWhiteBalance
          ? null
          : manualWhiteBalance ?? this.manualWhiteBalance,
    );
  }

  /// Converts these settings to a platform channel map. A manual value that
  /// is not set is left out.
  Map<String, dynamic> toMap() {
    return {
      'exposureOffset': exposureOffset,
      'isExposureLocked': isExposureLocked,
      'isFocusLocked': isFocusLocked,
      'isWhiteBalanceLocked': isWhiteBalanceLocked,
      'whiteBalanceMode': whiteBalanceMode.toNativeString(),
      if (manualExposure case final exposure?)
        'manualExposure': exposure.toMap(),
      if (manualFocus case final focus?) 'manualFocus': focus.toMap(),
      if (manualWhiteBalance case final whiteBalance?)
        'manualWhiteBalance': whiteBalance.toMap(),
    };
  }

  @override
  String toString() =>
      'CameraPictureSettings(exposureOffset: $exposureOffset, '
      'isExposureLocked: $isExposureLocked, '
      'isFocusLocked: $isFocusLocked, '
      'isWhiteBalanceLocked: $isWhiteBalanceLocked, '
      'whiteBalanceMode: $whiteBalanceMode, '
      'manualExposure: $manualExposure, '
      'manualFocus: $manualFocus, '
      'manualWhiteBalance: $manualWhiteBalance)';

  @override
  List<Object?> get props => [
    exposureOffset,
    isExposureLocked,
    isFocusLocked,
    isWhiteBalanceLocked,
    whiteBalanceMode,
    manualExposure,
    manualFocus,
    manualWhiteBalance,
  ];
}
