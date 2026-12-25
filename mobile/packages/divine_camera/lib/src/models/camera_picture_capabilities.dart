// ABOUTME: Which picture settings the active camera supports
// ABOUTME: Exposure compensation, locks, white balance modes, manual ranges

import 'package:divine_camera/src/models/white_balance_mode.dart';
import 'package:equatable/equatable.dart';

/// What the active camera can do with the picture settings: its exposure
/// compensation range, which locks it can hold, its white balance modes, and
/// which manual controls it has with their ranges.
///
/// Every value describes the camera that is bound right now, so it changes
/// with a lens switch. The defaults describe a camera with none of these
/// controls (macOS, Linux).
class CameraPictureCapabilities extends Equatable {
  /// Creates picture capabilities.
  const CameraPictureCapabilities({
    this.minExposureOffset = 0,
    this.maxExposureOffset = 0,
    this.exposureOffsetStep = 0,
    this.isExposureLockSupported = false,
    this.isFocusLockSupported = false,
    this.isWhiteBalanceLockSupported = false,
    this.availableWhiteBalanceModes = const [DivineWhiteBalanceMode.auto],
    this.isLowLightBoostSupported = false,
    this.isManualExposureSupported = false,
    this.minIso = 0,
    this.maxIso = 0,
    this.minExposureDuration = Duration.zero,
    this.maxExposureDuration = Duration.zero,
    this.isManualFocusSupported = false,
    this.isManualWhiteBalanceSupported = false,
  });

  /// Reads picture capabilities from a platform camera-state map, which
  /// carries them as top-level keys.
  factory CameraPictureCapabilities.fromMap(Map<dynamic, dynamic> map) {
    return CameraPictureCapabilities(
      minExposureOffset: (map['minExposureOffset'] as num?)?.toDouble() ?? 0,
      maxExposureOffset: (map['maxExposureOffset'] as num?)?.toDouble() ?? 0,
      exposureOffsetStep: (map['exposureOffsetStep'] as num?)?.toDouble() ?? 0,
      isExposureLockSupported: map['isExposureLockSupported'] as bool? ?? false,
      isFocusLockSupported: map['isFocusLockSupported'] as bool? ?? false,
      isWhiteBalanceLockSupported:
          map['isWhiteBalanceLockSupported'] as bool? ?? false,
      availableWhiteBalanceModes: map['availableWhiteBalanceModes'] != null
          ? DivineWhiteBalanceMode.fromNativeStringList(
              map['availableWhiteBalanceModes'] as List<dynamic>,
            )
          : const [DivineWhiteBalanceMode.auto],
      isLowLightBoostSupported:
          map['isLowLightBoostSupported'] as bool? ?? false,
      isManualExposureSupported:
          map['isManualExposureSupported'] as bool? ?? false,
      minIso: (map['minIso'] as num?)?.toDouble() ?? 0,
      maxIso: (map['maxIso'] as num?)?.toDouble() ?? 0,
      minExposureDuration: _durationFromMicroseconds(
        map['minExposureDurationUs'],
      ),
      maxExposureDuration: _durationFromMicroseconds(
        map['maxExposureDurationUs'],
      ),
      isManualFocusSupported: map['isManualFocusSupported'] as bool? ?? false,
      isManualWhiteBalanceSupported:
          map['isManualWhiteBalanceSupported'] as bool? ?? false,
    );
  }

  static Duration _durationFromMicroseconds(Object? value) =>
      Duration(microseconds: (value as num?)?.round() ?? 0);

  /// The lowest exposure compensation the camera accepts, in EV.
  final double minExposureOffset;

  /// The highest exposure compensation the camera accepts, in EV.
  final double maxExposureOffset;

  /// The step the exposure compensation moves in, in EV: the camera's own
  /// step on Android, and a tenth of a stop on iOS, whose bias is continuous.
  /// 0 when exposure compensation is not supported.
  final double exposureOffsetStep;

  /// Whether the camera can hold its auto exposure.
  final bool isExposureLockSupported;

  /// Whether the camera can hold its focus distance. Fixed-focus cameras
  /// cannot.
  final bool isFocusLockSupported;

  /// Whether the camera can hold its auto white balance.
  final bool isWhiteBalanceLockSupported;

  /// The white balance modes the camera supports. Always starts with
  /// [DivineWhiteBalanceMode.auto].
  final List<DivineWhiteBalanceMode> availableWhiteBalanceModes;

  /// Whether the camera can brighten dark scenes on its own by exposing
  /// longer, which lowers the frame rate while it boosts. Few phones can:
  /// iOS devices that report it, and Android 15 phones whose camera has the
  /// low-light boost exposure mode. Never while two cameras run.
  final bool isLowLightBoostSupported;

  /// Whether the camera can hold an ISO and shutter speed of the user's
  /// choosing: iOS devices with a custom exposure mode, and Android cameras
  /// with the manual sensor capability, which budget phones and most front
  /// cameras lack.
  final bool isManualExposureSupported;

  /// The lowest ISO the camera accepts. 0 without manual exposure.
  final double minIso;

  /// The highest ISO the camera accepts. 0 without manual exposure.
  final double maxIso;

  /// The shortest exposure the camera accepts. Zero without manual exposure.
  final Duration minExposureDuration;

  /// The longest exposure the camera accepts: at most a frame at 30 fps,
  /// since longer would drop frames. Zero without manual exposure.
  final Duration maxExposureDuration;

  /// Whether the camera can hold the lens at a position of the user's
  /// choosing. Fixed-focus cameras cannot.
  final bool isManualFocusSupported;

  /// Whether the camera can hold a color temperature and tint of the user's
  /// choosing. Only iOS can: Android has no API for it.
  final bool isManualWhiteBalanceSupported;

  /// Whether the camera supports exposure compensation.
  bool get isExposureOffsetSupported =>
      exposureOffsetStep > 0 && maxExposureOffset > minExposureOffset;

  /// Whether the camera offers white balance presets beyond auto.
  bool get isWhiteBalancePresetSupported =>
      availableWhiteBalanceModes.length > 1;

  /// Whether the camera supports any picture setting at all.
  bool get hasAny =>
      isExposureOffsetSupported ||
      isExposureLockSupported ||
      isFocusLockSupported ||
      isWhiteBalanceLockSupported ||
      isWhiteBalancePresetSupported ||
      isLowLightBoostSupported ||
      isManualExposureSupported ||
      isManualFocusSupported ||
      isManualWhiteBalanceSupported;

  /// Converts these capabilities to the top-level keys of a camera-state map.
  Map<String, dynamic> toMap() {
    return {
      'minExposureOffset': minExposureOffset,
      'maxExposureOffset': maxExposureOffset,
      'exposureOffsetStep': exposureOffsetStep,
      'isExposureLockSupported': isExposureLockSupported,
      'isFocusLockSupported': isFocusLockSupported,
      'isWhiteBalanceLockSupported': isWhiteBalanceLockSupported,
      'availableWhiteBalanceModes': availableWhiteBalanceModes
          .map((m) => m.toNativeString())
          .toList(),
      'isLowLightBoostSupported': isLowLightBoostSupported,
      'isManualExposureSupported': isManualExposureSupported,
      'minIso': minIso,
      'maxIso': maxIso,
      'minExposureDurationUs': minExposureDuration.inMicroseconds,
      'maxExposureDurationUs': maxExposureDuration.inMicroseconds,
      'isManualFocusSupported': isManualFocusSupported,
      'isManualWhiteBalanceSupported': isManualWhiteBalanceSupported,
    };
  }

  @override
  String toString() =>
      'CameraPictureCapabilities(minExposureOffset: $minExposureOffset, '
      'maxExposureOffset: $maxExposureOffset, '
      'exposureOffsetStep: $exposureOffsetStep, '
      'isExposureLockSupported: $isExposureLockSupported, '
      'isFocusLockSupported: $isFocusLockSupported, '
      'isWhiteBalanceLockSupported: $isWhiteBalanceLockSupported, '
      'availableWhiteBalanceModes: $availableWhiteBalanceModes, '
      'isLowLightBoostSupported: $isLowLightBoostSupported, '
      'isManualExposureSupported: $isManualExposureSupported, '
      'minIso: $minIso, maxIso: $maxIso, '
      'minExposureDuration: $minExposureDuration, '
      'maxExposureDuration: $maxExposureDuration, '
      'isManualFocusSupported: $isManualFocusSupported, '
      'isManualWhiteBalanceSupported: $isManualWhiteBalanceSupported)';

  @override
  List<Object?> get props => [
    minExposureOffset,
    maxExposureOffset,
    exposureOffsetStep,
    isExposureLockSupported,
    isFocusLockSupported,
    isWhiteBalanceLockSupported,
    availableWhiteBalanceModes,
    isLowLightBoostSupported,
    isManualExposureSupported,
    minIso,
    maxIso,
    minExposureDuration,
    maxExposureDuration,
    isManualFocusSupported,
    isManualWhiteBalanceSupported,
  ];
}
