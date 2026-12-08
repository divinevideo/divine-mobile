import 'package:flash_detector/src/flash_detector.dart';

/// The limits [FlashDetector] holds a video to.
///
/// The defaults are WCAG 2.3.1's general flash and red flash thresholds,
/// with the 10 degree visual field worked out for a phone held upright at
/// about 30 cm with the video filling its width.
class FlashThresholds {
  /// Creates [FlashThresholds]; the defaults follow WCAG 2.3.1.
  const FlashThresholds({
    this.minLuminanceChange = 0.1,
    this.maxDarkerLuminance = 0.8,
    this.minRedChange = 20,
    this.minRedShare = 0.8,
    this.maxFlashesPerSecond = 3,
    this.timingTolerance = const Duration(milliseconds: 20),
    this.fieldWidthShare = 0.75,
    this.maxFlashingFieldShare = 0.25,
  }) : assert(maxFlashesPerSecond > 0, 'A flash rate must be positive');

  /// How far the relative luminance (0 to 1) must move between a brighter
  /// and a darker picture for the move to count as half a general flash.
  final double minLuminanceChange;

  /// The darker of the two pictures must stay below this relative
  /// luminance: a flicker between two bright pictures is no general flash.
  final double maxDarkerLuminance;

  /// How far `(R - G - B) * 320` of the linear red, green and blue must move
  /// for the move to count as half a red flash, negative values counting as
  /// 0.
  final double minRedChange;

  /// The redder of the two pictures must be a saturated red: red at least
  /// this share of `R + G + B`.
  final double minRedShare;

  /// A spot flashes hazardously when it flashes more often than this within
  /// one second. A flash is a pair of opposing changes, so the spot needs
  /// `2 * maxFlashesPerSecond + 1` changes in under a second.
  final int maxFlashesPerSecond;

  /// Room for frame times that are a little off: changes count as within a
  /// second only when they are less than one second minus this apart, so a
  /// flicker of exactly [maxFlashesPerSecond] a second is not flagged.
  final Duration timingTolerance;

  /// The side of the square standing for a 10 degree visual field, as a
  /// share of the frame's width. At about 30 cm a 10 degree field is close
  /// to 5 cm across, three quarters of an upright phone's screen.
  final double fieldWidthShare;

  /// The video fails once hazardous flashing covers more than this share of
  /// any 10 degree visual field at once.
  final double maxFlashingFieldShare;

  /// The number of opposing changes within a second that make a spot flash
  /// more than [maxFlashesPerSecond] times.
  int get hazardousChangeCount => 2 * maxFlashesPerSecond + 1;
}
