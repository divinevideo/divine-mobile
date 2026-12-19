// ABOUTME: What the flash check measured in a final render: whether it
// ABOUTME: flashes beyond WCAG 2.3.1 and so needs a flashing lights warning.

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter/foundation.dart';

/// Whether a final render flashes beyond the WCAG 2.3.1 general flash or red
/// flash threshold, as `FlashCheckService` measured it in the exported file.
///
/// Kept on the render it describes, so a new render starts without one and
/// is measured again.
@immutable
class ClipFlashCheck {
  /// Creates a [ClipFlashCheck]; [kind] is null for a video that stays
  /// within both thresholds.
  const ClipFlashCheck({
    this.kind,
    this.passedOver = false,
    this.version = currentVersion,
  });

  /// The version of the check this app runs. Raise it when the check
  /// changes, so a render measured by an older one is measured again before
  /// it is posted.
  ///
  /// Version 2 no longer counts a changing picture as flashing: a moving one
  /// is followed, and a classifier must judge the flashing to be light.
  /// Version 3 judges with a classifier trained on more stop-motion,
  /// animation and inserted white, black and negative frames, which must be
  /// surer before it counts a second as flashing.
  static const currentVersion = 3;

  /// The threshold the video exceeds, or null when it stays within both.
  final FlashKind? kind;

  /// Whether the video crossed a threshold somewhere the classifier judged a
  /// changing picture rather than flashing light.
  final bool passedOver;

  /// The version of the check that measured it.
  final int version;

  /// Whether the video flashes beyond a threshold and needs a flashing
  /// lights warning.
  bool get flashes => kind != null;

  /// Whether the check this app runs now measured it.
  bool get isCurrent => version == currentVersion;

  /// Serializes the check for the draft.
  Map<String, dynamic> toJson() => {
    'version': version,
    if (kind case final kind?) 'kind': kind.name,
    if (passedOver) 'passedOver': true,
  };

  /// Reads a check written by [toJson], or null for anything else, so a
  /// render without a readable check is measured again.
  static ClipFlashCheck? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final version = raw['version'];
    if (version is! int) return null;
    final passedOver = raw['passedOver'] == true;
    final name = raw['kind'];
    if (name == null) {
      return ClipFlashCheck(passedOver: passedOver, version: version);
    }
    final kind = FlashKind.values.where((k) => k.name == name).firstOrNull;
    if (kind == null) return null;
    return ClipFlashCheck(kind: kind, passedOver: passedOver, version: version);
  }

  @override
  bool operator ==(Object other) =>
      other is ClipFlashCheck &&
      other.kind == kind &&
      other.passedOver == passedOver &&
      other.version == version;

  @override
  int get hashCode => Object.hash(kind, passedOver, version);

  @override
  String toString() =>
      'ClipFlashCheck(kind: ${kind?.name}, passedOver: $passedOver, '
      'v$version)';
}
