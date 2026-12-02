// ABOUTME: Which picture settings the active camera supports
// ABOUTME: Exposure compensation range, available locks and white balance modes

import 'package:divine_camera/src/models/white_balance_mode.dart';
import 'package:equatable/equatable.dart';

/// What the active camera can do with the picture settings: its exposure
/// compensation range, which locks it can hold, and its white balance modes.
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
    );
  }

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
      isLowLightBoostSupported;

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
      'isLowLightBoostSupported: $isLowLightBoostSupported)';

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
  ];
}
