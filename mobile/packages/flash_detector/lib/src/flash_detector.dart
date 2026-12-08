import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flash_detector/src/flash_detection_result.dart';
import 'package:flash_detector/src/flash_thresholds.dart';

/// Checks the frames of a video, in order, for flashing that exceeds the
/// WCAG 2.3.1 general flash or red flash threshold.
///
/// Each frame is RGB, three bytes a pixel, gamma-encoded like sRGB, as the
/// video is displayed. Hand in every frame: a flicker that alternates frame
/// by frame vanishes when frames are skipped. Frames should be small, about
/// 128 pixels across for a phone video: a pixel then covers about a tenth of
/// a degree of the viewer's sight, so the fine patterns WCAG exempts, such as
/// a flickering checkerboard of tiny squares, are averaged away before they
/// get here.
///
/// Each pixel is followed on its own. A change counts once the relative
/// luminance moves by [FlashThresholds.minLuminanceChange] from the last
/// turning point against the previous change's direction, with the darker
/// side below [FlashThresholds.maxDarkerLuminance]. Red changes count the
/// same way on `(R - G - B) * 320` of the linear color, with a saturated red
/// on the redder side. A pixel flashes hazardously while it has made more
/// than [FlashThresholds.maxFlashesPerSecond] flashes, pairs of changes,
/// within the last second. The video exceeds the threshold at the first
/// frame where hazardous pixels cover more than
/// [FlashThresholds.maxFlashingFieldShare] of a square standing for a 10
/// degree visual field.
///
/// ```dart
/// final detector = FlashDetector();
/// for (final frame in frames) {
///   detector.addFrame(
///     rgb: frame.bytes,
///     width: frame.width,
///     height: frame.height,
///     time: frame.time,
///   );
///   if (detector.result.exceedsThreshold) break;
/// }
/// ```
class FlashDetector {
  /// Creates a [FlashDetector] that holds frames to [thresholds].
  FlashDetector({this.thresholds = const FlashThresholds()})
    : _general = _ChangeTracker(
        minChange: thresholds.minLuminanceChange,
        maxLower: thresholds.maxDarkerLuminance,
        changeCount: thresholds.hazardousChangeCount,
      ),
      _red = _ChangeTracker(
        minChange: thresholds.minRedChange,
        maxLower: double.infinity,
        changeCount: thresholds.hazardousChangeCount,
      );

  /// The limits the frames are held to.
  final FlashThresholds thresholds;

  final _ChangeTracker _general;
  final _ChangeTracker _red;
  final _times = <int>[];
  _Frames? _frames;
  FlashKind? _kind;
  Duration? _flaggedAt;

  /// What the frames handed in so far show. Once a threshold is exceeded the
  /// result no longer changes, so a caller can stop reading frames.
  FlashDetectionResult get result => FlashDetectionResult(
    kind: _kind,
    flaggedAt: _flaggedAt,
    frameCount: _times.length,
  );

  /// Checks the next frame: [rgb] holds [width] × [height] pixels, three
  /// bytes each, and [time] is its presentation time, later than the
  /// previous frame's.
  ///
  /// Throws an [ArgumentError] when the frame differs in size from the first
  /// one, holds too few bytes, or does not come after the previous frame.
  void addFrame({
    required Uint8List rgb,
    required int width,
    required int height,
    required Duration time,
  }) {
    final frames = _frames ??= _Frames(width, height, thresholds);
    if (width != frames.width || height != frames.height) {
      throw ArgumentError(
        'Frame of $width x $height differs from the first frame of '
        '${frames.width} x ${frames.height}',
      );
    }
    if (rgb.length < width * height * 3) {
      throw ArgumentError(
        'Frame of $width x $height carries only ${rgb.length} bytes',
      );
    }
    final micros = time.inMicroseconds;
    if (_times.isNotEmpty && micros <= _times.last) {
      throw ArgumentError('Frame at $time does not follow the previous one');
    }
    final frame = _times.length;
    _times.add(micros);
    if (_kind != null) return;

    frames.read(rgb);
    // Changes after this time are less than a second (minus the tolerance)
    // before the current frame.
    final since =
        micros -
        const Duration(seconds: 1).inMicroseconds +
        thresholds.timingTolerance.inMicroseconds;
    final general = _general.update(
      values: frames.luminance,
      marks: null,
      frame: frame,
      times: _times,
      since: since,
    );
    final red = _red.update(
      values: frames.red,
      marks: frames.saturatedRed,
      frame: frame,
      times: _times,
      since: since,
    );
    if (general && frames.exceedsField(_general.hazardous)) {
      _kind = FlashKind.general;
    } else if (red && frames.exceedsField(_red.hazardous)) {
      _kind = FlashKind.red;
    } else {
      return;
    }
    _flaggedAt = time;
  }
}

/// The size of the frames, their pixels in the forms the checks need, and
/// the 10 degree visual field.
class _Frames {
  _Frames(this.width, this.height, FlashThresholds thresholds)
    : luminance = Float32List(width * height),
      red = Float32List(width * height),
      saturatedRed = Uint8List(width * height),
      _minRedShare = thresholds.minRedShare,
      _sums = Int32List((width + 1) * (height + 1)) {
    final side = math.max(1, (width * thresholds.fieldWidthShare).round());
    _fieldWidth = math.min(side, width);
    _fieldHeight = math.min(side, height);
    _maxFlashing =
        (_fieldWidth * _fieldHeight * thresholds.maxFlashingFieldShare).floor();
  }

  final int width;
  final int height;

  /// Relative luminance of each pixel, 0 to 1.
  final Float32List luminance;

  /// `(R - G - B) * 320` of each pixel's linear color, at least 0.
  final Float32List red;

  /// 1 where the pixel is a saturated red.
  final Uint8List saturatedRed;

  final double _minRedShare;
  final Int32List _sums;
  late final int _fieldWidth;
  late final int _fieldHeight;
  late final int _maxFlashing;

  /// Fills [luminance], [red] and [saturatedRed] from the frame [rgb].
  void read(Uint8List rgb) {
    for (var i = 0, o = 0; i < luminance.length; i++, o += 3) {
      final r = _linear[rgb[o]];
      final g = _linear[rgb[o + 1]];
      final b = _linear[rgb[o + 2]];
      luminance[i] = 0.2126 * r + 0.7152 * g + 0.0722 * b;
      red[i] = math.max(0, (r - g - b) * 320);
      final sum = r + g + b;
      saturatedRed[i] = sum > 0 && r >= _minRedShare * sum ? 1 : 0;
    }
  }

  /// Whether the pixels set in [flashing] cover more than the allowed share
  /// of any square standing for a 10 degree visual field.
  bool exceedsField(Uint8List flashing) {
    var total = 0;
    for (final value in flashing) {
      total += value;
    }
    if (total <= _maxFlashing) return false;

    // Summed-area table: _sums at (x, y) counts the flashing pixels above
    // and left of it, so any window's count takes four reads.
    final stride = width + 1;
    for (var y = 0; y < height; y++) {
      var row = 0;
      for (var x = 0; x < width; x++) {
        row += flashing[y * width + x];
        _sums[(y + 1) * stride + x + 1] = _sums[y * stride + x + 1] + row;
      }
    }
    for (var top = 0; top + _fieldHeight <= height; top++) {
      final bottom = top + _fieldHeight;
      for (var left = 0; left + _fieldWidth <= width; left++) {
        final right = left + _fieldWidth;
        final count =
            _sums[bottom * stride + right] -
            _sums[top * stride + right] -
            _sums[bottom * stride + left] +
            _sums[top * stride + left];
        if (count > _maxFlashing) return true;
      }
    }
    return false;
  }
}

/// Follows one value per pixel from frame to frame and keeps the frames of
/// its last opposing changes.
class _ChangeTracker {
  _ChangeTracker({
    required this.minChange,
    required this.maxLower,
    required this.changeCount,
  });

  /// How far a value must move from the last turning point to change.
  final double minChange;

  /// The lower end of a change must stay below this.
  final double maxLower;

  /// The opposing changes within the window that make a pixel hazardous.
  final int changeCount;

  /// 1 where the pixel flashes hazardously at the current frame.
  Uint8List hazardous = Uint8List(0);

  // Per pixel: the lowest and highest value since the last change, whether
  // the frame that set the highest carried a mark, the last change's
  // direction (1 up, -1 down, 0 none yet), and a ring of the frames of the
  // last [changeCount] changes with the slot written next and how many are
  // filled.
  late Float32List _low;
  late Float32List _high;
  late Uint8List _highMarked;
  late Int8List _direction;
  late Int32List _changes;
  late Uint8List _next;
  late Uint8List _filled;

  /// Moves every pixel on to [values] of frame [frame], at [times] of the
  /// frames, and returns whether any pixel flashes hazardously now: its last
  /// [changeCount] changes all happened at frame times after [since].
  ///
  /// With [marks], a change counts only when its higher end carries a mark,
  /// as a red change needs a saturated red on its redder side.
  bool update({
    required Float32List values,
    required Uint8List? marks,
    required int frame,
    required List<int> times,
    required int since,
  }) {
    final count = values.length;
    if (frame == 0) _start(values, marks);

    var any = false;
    for (var p = 0; p < count; p++) {
      final value = values[p];
      final mark = marks == null ? 1 : marks[p];
      final low = _low[p];
      final high = _high[p];
      var changed = 0;
      if (_direction[p] != 1 &&
          value - low >= minChange &&
          low < maxLower &&
          mark == 1) {
        changed = 1;
      } else if (_direction[p] != -1 &&
          high - value >= minChange &&
          value < maxLower &&
          _highMarked[p] == 1) {
        changed = -1;
      }

      if (changed != 0) {
        _direction[p] = changed;
        _low[p] = value;
        _high[p] = value;
        _highMarked[p] = mark;
        final next = _next[p];
        _changes[p * changeCount + next] = frame;
        _next[p] = (next + 1) % changeCount;
        if (_filled[p] < changeCount) _filled[p]++;
      } else {
        if (value < low) _low[p] = value;
        if (value > high) {
          _high[p] = value;
          _highMarked[p] = mark;
        }
      }

      // Once the ring is full, the slot written next holds the oldest of
      // the last changeCount changes.
      final flashing =
          _filled[p] == changeCount &&
          times[_changes[p * changeCount + _next[p]]] > since;
      hazardous[p] = flashing ? 1 : 0;
      if (flashing) any = true;
    }
    return any;
  }

  void _start(Float32List values, Uint8List? marks) {
    final count = values.length;
    _low = Float32List.fromList(values);
    _high = Float32List.fromList(values);
    _highMarked = marks == null
        ? (Uint8List(count)..fillRange(0, count, 1))
        : Uint8List.fromList(marks);
    _direction = Int8List(count);
    _changes = Int32List(count * changeCount);
    _next = Uint8List(count);
    _filled = Uint8List(count);
    hazardous = Uint8List(count);
  }
}

/// sRGB-encoded byte to linear light, 0 to 1.
final Float32List _linear = Float32List.fromList([
  for (var i = 0; i < 256; i++) _srgbToLinear(i / 255),
]);

double _srgbToLinear(double encoded) => encoded <= 0.04045
    ? encoded / 12.92
    : math.pow((encoded + 0.055) / 1.055, 2.4).toDouble();
