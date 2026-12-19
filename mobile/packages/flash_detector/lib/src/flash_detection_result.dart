import 'package:flash_detector/src/flash_detector.dart';

/// Which of the WCAG 2.3.1 thresholds a video's flashing exceeds.
enum FlashKind {
  /// Changes in brightness: more than three flashes a second over a large
  /// enough area.
  general,

  /// Changes to or from a saturated red: more than three red flashes a
  /// second over a large enough area.
  red,
}

/// What [FlashDetector] found in the frames it was given.
class FlashDetectionResult {
  /// Creates a [FlashDetectionResult].
  const FlashDetectionResult({
    required this.frameCount,
    this.kind,
    this.flaggedAt,
    this.dismissedCount = 0,
  });

  /// The threshold the video exceeds first, or null when it stays within
  /// both.
  final FlashKind? kind;

  /// The time of the frame at which the flashing first exceeded [kind]'s
  /// threshold, or null when it never did. Past the last frame when only the
  /// loop did, see [FlashDetector.closeLoop].
  final Duration? flaggedAt;

  /// How many frames were handed in, including any after the threshold was
  /// exceeded, which are not analysed.
  final int frameCount;

  /// How often the flashing crossed a threshold where the
  /// [FlashDetector.classifier] judged it a changing picture instead.
  final int dismissedCount;

  /// Whether the flashing exceeds a WCAG 2.3.1 threshold, so the video needs
  /// a flashing lights warning.
  bool get exceedsThreshold => kind != null;

  @override
  String toString() =>
      'FlashDetectionResult(kind: ${kind?.name}, flaggedAt: $flaggedAt, '
      'frameCount: $frameCount, dismissedCount: $dismissedCount)';
}
