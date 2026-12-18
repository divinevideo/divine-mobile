import 'package:flash_detector/src/flash_detector.dart';

/// The limits [FlashDetector] holds a video to.
///
/// The defaults are WCAG 2.3.1's general flash and red flash thresholds,
/// with the 10 degree visual field worked out for a phone held upright at
/// about 30 cm with the video filling its width. [spotWidthShare],
/// [changeSpread], [motionSearchShare] and [maxMotionMismatch] are this
/// detector's own choices for filmed video.
class FlashThresholds {
  /// Creates [FlashThresholds]; see the class for where the defaults come
  /// from.
  const FlashThresholds({
    this.minLuminanceChange = 0.1,
    this.maxDarkerLuminance = 0.8,
    this.minRedChange = 20,
    this.minRedShare = 0.8,
    this.maxFlashesPerSecond = 3,
    this.timingTolerance = const Duration(milliseconds: 20),
    this.spotWidthShare = 1 / 16,
    this.fieldWidthShare = 0.75,
    this.maxFlashingFieldShare = 0.25,
    this.changeSpread = const Duration(milliseconds: 50),
    this.motionSearchShare = 1 / 8,
    this.maxMotionMismatch = 0.03,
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

  /// A field flashes hazardously when it flashes more often than this within
  /// one second. A flash is a pair of opposing changes, so the field needs
  /// `2 * maxFlashesPerSecond + 1` changes in under a second.
  final int maxFlashesPerSecond;

  /// Room for frame times that are a little off: changes count as within a
  /// second only when they are less than one second minus this apart, so a
  /// flicker of exactly [maxFlashesPerSecond] a second is not flagged.
  final Duration timingTolerance;

  /// The side of the square spots whose pixels are averaged before they are
  /// followed, as a share of the frame's width: about 0.8 degree at 30 cm.
  ///
  /// Fine detail moving with the hand that holds the camera, such as text
  /// on a screen or a fence, makes single pixels jump between bright and
  /// dark while the area as a whole stays as bright as it was. Averaging
  /// spots keeps that from counting as flashing; a flash, which brightens
  /// the whole area at once, keeps its full change. A balanced pattern
  /// coarser than WCAG's 0.1 degree exemption but finer than a spot, such
  /// as a small checkerboard inverting, is averaged away too.
  final double spotWidthShare;

  /// The side of the square standing for a 10 degree visual field, as a
  /// share of the frame's width. At about 30 cm a 10 degree field is close
  /// to 5 cm across, three quarters of an upright phone's screen.
  final double fieldWidthShare;

  /// A 10 degree visual field changes once more than this share of it
  /// changes the same way at once. WCAG counts the area of flashes that
  /// happen together, so parts changing at different moments do not add up.
  final double maxFlashingFieldShare;

  /// How far apart the parts of one change may be and still count as
  /// changing together: a light seldom brightens every part of the picture
  /// past the threshold in the same frame.
  final Duration changeSpread;

  /// How far a spot's picture is looked for in the previous frame, as a
  /// share of the frame's width, before a change of the spot counts.
  ///
  /// A shaking camera or a quick move can brighten or darken an area as a
  /// whole, for example where a bright screen slides out of it. When the
  /// spot's new picture sat this close by in the previous frame, the picture
  /// moved rather than flashed, and the spot starts over from its new value.
  /// A flash changes the picture in place, so no shift of the previous frame
  /// matches it. 0 turns the search off.
  final double motionSearchShare;

  /// How closely a shifted part of the previous frame must match a spot's
  /// new picture for the spot to count as moved: the mean difference in
  /// relative luminance (0 to 1) around the spot, which must also be under
  /// half the difference without the shift.
  final double maxMotionMismatch;

  /// The number of opposing changes within a second that make a field flash
  /// more than [maxFlashesPerSecond] times.
  int get hazardousChangeCount => 2 * maxFlashesPerSecond + 1;
}
