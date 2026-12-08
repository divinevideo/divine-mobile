import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flash_detector/src/flash_detection_result.dart';
import 'package:flash_detector/src/flash_thresholds.dart';

/// Checks the frames of a video, in order, for flashing that exceeds the
/// WCAG 2.3.1 general flash or red flash threshold.
///
/// Each frame is RGB, three bytes a pixel, gamma-encoded like sRGB, as the
/// video is displayed. Hand in every frame: a flicker that alternates frame
/// by frame vanishes when frames are skipped. Frames can be small, about 128
/// pixels across for a phone video: the spots below are a share of the
/// frame's width, so a larger frame is averaged into the same spots and only
/// costs more to read.
///
/// The pixels are averaged in linear light in square spots
/// [FlashThresholds.spotWidthShare] of the frame wide, so fine detail that
/// shakes with the camera does not count as flashing. A spot changes once
/// its relative luminance moves by [FlashThresholds.minLuminanceChange] from
/// the last turning point against its previous change's direction, with the
/// darker side below [FlashThresholds.maxDarkerLuminance]. Red changes count
/// the same way on `(R - G - B) * 320` of the linear color, with a saturated
/// red on the redder side.
///
/// WCAG counts the area of flashes that happen together, so changes count
/// per square standing for a 10 degree visual field: the field changes when
/// more than [FlashThresholds.maxFlashingFieldShare] of its spots change the
/// same way within [FlashThresholds.changeSpread] of each other, after the
/// field's previous change and against its direction. Spots changing at
/// different moments, as a moving picture does, never add up. The video
/// exceeds the threshold at the first frame where a field has made more
/// than [FlashThresholds.maxFlashesPerSecond] flashes, pairs of changes,
/// within the last second.
///
/// A video that plays in a loop is checked as it loops, as WCAG asks for
/// short clips: [closeLoop] plays its opening second again after the last
/// frame.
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
/// detector.closeLoop();
/// ```
class FlashDetector {
  /// Creates a [FlashDetector] that holds frames to [thresholds].
  FlashDetector({this.thresholds = const FlashThresholds()});

  /// The limits the frames are held to.
  final FlashThresholds thresholds;

  final _times = <int>[];

  // The spots of the frames in the video's first second, which follow the
  // last frame when it loops; their times are the first of [_times].
  final _opening =
      <({Float32List luminance, Float32List red, Uint8List saturatedRed})>[];
  int? _frameCount;
  _Frames? _frames;
  late final _SpotChanges _generalSpots;
  late final _SpotChanges _redSpots;
  late final _FieldChanges _generalFields;
  late final _FieldChanges _redFields;
  FlashKind? _kind;
  Duration? _flaggedAt;

  /// What the frames handed in so far show. Once a threshold is exceeded,
  /// [FlashDetectionResult.kind] and [FlashDetectionResult.flaggedAt] no
  /// longer change, so a caller can stop reading frames.
  FlashDetectionResult get result => FlashDetectionResult(
    kind: _kind,
    flaggedAt: _flaggedAt,
    frameCount: _frameCount ?? _times.length,
  );

  /// Checks the next frame: [rgb] holds [width] × [height] pixels, three
  /// bytes each, and [time] is its presentation time, later than the
  /// previous frame's.
  ///
  /// Throws an [ArgumentError] when the frame differs in size from the first
  /// one, holds too few bytes, or does not come after the previous frame, and
  /// a [StateError] after [closeLoop].
  void addFrame({
    required Uint8List rgb,
    required int width,
    required int height,
    required Duration time,
  }) {
    if (_frameCount != null) throw StateError('The loop is closed');
    final frames = _frames ??= _start(width, height);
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
    if (_kind != null) {
      _times.add(micros);
      return;
    }
    frames.read(rgb);
    if (_times.isEmpty || micros - _times.first < _second) {
      _opening.add((
        luminance: Float32List.fromList(frames.luminance),
        red: Float32List.fromList(frames.red),
        saturatedRed: Uint8List.fromList(frames.saturatedRed),
      ));
    }
    _follow(
      luminance: frames.luminance,
      red: frames.red,
      saturatedRed: frames.saturatedRed,
      micros: micros,
    );
  }

  /// Checks the loop point, once the last frame is in: the frames keep
  /// playing from the first one for another second, over and over for a video
  /// shorter than that. Flashes at the end and at the start add up there.
  ///
  /// [FlashDetectionResult.flaggedAt] is then past the last frame, and
  /// [FlashDetectionResult.frameCount] does not count the repeated frames.
  void closeLoop() {
    if (_frameCount != null) return;
    final frameCount = _frameCount = _times.length;
    // A single frame never changes.
    if (frameCount < 2) return;
    final first = _times.first;
    final last = _times.last;
    // The last frame stays up as long as the one before it did.
    final loop = last - first + (last - _times[frameCount - 2]);
    final end = first + loop + _second;
    for (var pass = loop; first + pass < end; pass += loop) {
      for (final (i, spots) in _opening.indexed) {
        final micros = _times[i] + pass;
        if (_kind != null || micros >= end) return;
        _follow(
          luminance: spots.luminance,
          red: spots.red,
          saturatedRed: spots.saturatedRed,
          micros: micros,
        );
      }
    }
  }

  /// Follows the spots of the next frame, at [micros].
  void _follow({
    required Float32List luminance,
    required Float32List red,
    required Uint8List saturatedRed,
    required int micros,
  }) {
    final frame = _times.length;
    _times.add(micros);
    _generalSpots.update(values: luminance, marks: null, frame: frame);
    _redSpots.update(values: red, marks: saturatedRed, frame: frame);
    // Field changes after this time are less than a second (minus the
    // tolerance) before the current frame.
    final since = micros - _second + thresholds.timingTolerance.inMicroseconds;
    final together = micros - thresholds.changeSpread.inMicroseconds;
    final generalFlash = _generalFields.update(
      _generalSpots,
      frame: frame,
      times: _times,
      since: since,
      together: together,
    );
    final redFlash = _redFields.update(
      _redSpots,
      frame: frame,
      times: _times,
      since: since,
      together: together,
    );
    if (generalFlash) {
      _kind = FlashKind.general;
    } else if (redFlash) {
      _kind = FlashKind.red;
    } else {
      return;
    }
    _flaggedAt = Duration(microseconds: micros);
  }

  _Frames _start(int width, int height) {
    final frames = _Frames(width, height, thresholds);
    _generalSpots = _SpotChanges(
      count: frames.luminance.length,
      minChange: thresholds.minLuminanceChange,
      maxLower: thresholds.maxDarkerLuminance,
    );
    _redSpots = _SpotChanges(
      count: frames.red.length,
      minChange: thresholds.minRedChange,
      maxLower: double.infinity,
    );
    _generalFields = _FieldChanges(frames, thresholds.hazardousChangeCount);
    _redFields = _FieldChanges(frames, thresholds.hazardousChangeCount);
    return frames;
  }
}

/// The size of the frames, their spots in the forms the checks need, and
/// the 10 degree visual field, measured in spots.
class _Frames {
  _Frames(this.width, this.height, FlashThresholds thresholds)
    : _minRedShare = thresholds.minRedShare,
      _spot = math.max(1, (width * thresholds.spotWidthShare).round()) {
    // Spots in the last column and row are cut short when the frame is not
    // a whole number of spots across.
    columns = (width + _spot - 1) ~/ _spot;
    rows = (height + _spot - 1) ~/ _spot;
    final count = columns * rows;
    luminance = Float32List(count);
    red = Float32List(count);
    saturatedRed = Uint8List(count);
    _colorSums = Float32List(count * 3);
    _pixelShare = Float32List(count);
    for (var row = 0; row < rows; row++) {
      final spotHeight = math.min(_spot, height - row * _spot);
      for (var column = 0; column < columns; column++) {
        final spotWidth = math.min(_spot, width - column * _spot);
        _pixelShare[row * columns + column] = 1 / (spotWidth * spotHeight);
      }
    }
    _columnOf = Int32List.fromList([
      for (var x = 0; x < width; x++) x ~/ _spot,
    ]);

    final side = math.max(
      1,
      (width * thresholds.fieldWidthShare / _spot).round(),
    );
    fieldWidth = math.min(side, columns);
    fieldHeight = math.min(side, rows);
    maxChangingInField =
        (fieldWidth * fieldHeight * thresholds.maxFlashingFieldShare).floor();
  }

  final int width;
  final int height;

  /// Spots across and down the frame.
  late final int columns;
  late final int rows;

  /// The spots across and down a 10 degree visual field.
  late final int fieldWidth;
  late final int fieldHeight;

  /// A field changes once more spots than this change together.
  late final int maxChangingInField;

  /// Relative luminance of each spot, 0 to 1.
  late final Float32List luminance;

  /// `(R - G - B) * 320` of each spot's linear color, at least 0.
  late final Float32List red;

  /// 1 where the spot is a saturated red.
  late final Uint8List saturatedRed;

  final double _minRedShare;
  final int _spot;
  late final Float32List _colorSums;
  late final Float32List _pixelShare;
  late final Int32List _columnOf;

  /// Fills [luminance], [red] and [saturatedRed] from the frame [rgb].
  void read(Uint8List rgb) {
    _colorSums.fillRange(0, _colorSums.length, 0);
    for (var y = 0, o = 0; y < height; y++) {
      final rowStart = (y ~/ _spot) * columns;
      for (var x = 0; x < width; x++, o += 3) {
        final sum = (rowStart + _columnOf[x]) * 3;
        _colorSums[sum] += _linear[rgb[o]];
        _colorSums[sum + 1] += _linear[rgb[o + 1]];
        _colorSums[sum + 2] += _linear[rgb[o + 2]];
      }
    }
    for (var i = 0; i < luminance.length; i++) {
      final share = _pixelShare[i];
      final r = _colorSums[i * 3] * share;
      final g = _colorSums[i * 3 + 1] * share;
      final b = _colorSums[i * 3 + 2] * share;
      luminance[i] = 0.2126 * r + 0.7152 * g + 0.0722 * b;
      red[i] = math.max(0, (r - g - b) * 320);
      final sum = r + g + b;
      saturatedRed[i] = sum > 0 && r >= _minRedShare * sum ? 1 : 0;
    }
  }
}

/// Follows one value per spot from frame to frame and keeps the direction
/// and frame of its last change.
class _SpotChanges {
  _SpotChanges({
    required int count,
    required this.minChange,
    required this.maxLower,
  }) : direction = Int8List(count),
       changedAt = Int32List(count)..fillRange(0, count, -1),
       _low = Float32List(count),
       _high = Float32List(count),
       _highMarked = Uint8List(count);

  /// How far a value must move from the last turning point to change.
  final double minChange;

  /// The lower end of a change must stay below this.
  final double maxLower;

  /// Per spot, the last change's direction: 1 up, -1 down, 0 none yet.
  final Int8List direction;

  /// Per spot, the frame of the last change, or -1 before the first.
  final Int32List changedAt;

  // Per spot: the lowest and highest value since the last change, and
  // whether the frame that set the highest carried a mark.
  final Float32List _low;
  final Float32List _high;
  final Uint8List _highMarked;

  /// Moves every spot on to [values] of frame [frame].
  ///
  /// With [marks], a change counts only when its higher end carries a mark,
  /// as a red change needs a saturated red on its redder side.
  void update({
    required Float32List values,
    required Uint8List? marks,
    required int frame,
  }) {
    for (var p = 0; p < values.length; p++) {
      final value = values[p];
      final mark = marks == null ? 1 : marks[p];
      if (frame == 0) {
        _low[p] = value;
        _high[p] = value;
        _highMarked[p] = mark;
        continue;
      }
      var changed = 0;
      if (direction[p] != 1 &&
          value - _low[p] >= minChange &&
          _low[p] < maxLower &&
          mark == 1) {
        changed = 1;
      } else if (direction[p] != -1 &&
          _high[p] - value >= minChange &&
          value < maxLower &&
          _highMarked[p] == 1) {
        changed = -1;
      }

      if (changed != 0) {
        direction[p] = changed;
        changedAt[p] = frame;
        _low[p] = value;
        _high[p] = value;
        _highMarked[p] = mark;
      } else {
        if (value < _low[p]) _low[p] = value;
        if (value > _high[p]) {
          _high[p] = value;
          _highMarked[p] = mark;
        }
      }
    }
  }
}

/// Follows every square standing for a 10 degree visual field, at every
/// spot position, and keeps the frames of its last opposing changes.
class _FieldChanges {
  _FieldChanges(this._frames, this.changeCount)
    : _across = _frames.columns - _frames.fieldWidth + 1,
      _down = _frames.rows - _frames.fieldHeight + 1 {
    final count = _across * _down;
    _direction = Int8List(count);
    _changedAt = Int32List(count)..fillRange(0, count, -1);
    _changes = Int32List(count * changeCount);
    _next = Uint8List(count);
    _filled = Uint8List(count);
  }

  final _Frames _frames;

  /// The opposing changes within a second that make a field hazardous.
  final int changeCount;

  final int _across;
  final int _down;

  // Per field: the last change's direction and frame, and a ring of the
  // frames of its last [changeCount] changes with the slot written next and
  // how many are filled.
  late final Int8List _direction;
  late final Int32List _changedAt;
  late final Int32List _changes;
  late final Uint8List _next;
  late final Uint8List _filled;

  /// Moves every field on to frame [frame] from the changes of [spots], at
  /// [times] of the frames, and returns whether a field flashes
  /// hazardously now: its last [changeCount] changes all happened at frame
  /// times after [since].
  ///
  /// A spot's change takes part in a field change while it happened at
  /// [together] or later and after the field's previous change.
  bool update(
    _SpotChanges spots, {
    required int frame,
    required List<int> times,
    required int since,
    required int together,
  }) {
    final columns = _frames.columns;
    var any = false;
    for (var top = 0; top < _down; top++) {
      for (var left = 0; left < _across; left++) {
        final field = top * _across + left;
        final after = _changedAt[field];
        var rising = 0;
        var falling = 0;
        for (var y = top; y < top + _frames.fieldHeight; y++) {
          for (var x = left; x < left + _frames.fieldWidth; x++) {
            final p = y * columns + x;
            final at = spots.changedAt[p];
            if (at <= after || times[at] < together) continue;
            if (spots.direction[p] == 1) {
              rising++;
            } else {
              falling++;
            }
          }
        }

        final limit = _frames.maxChangingInField;
        var changed = 0;
        if (_direction[field] != 1 && rising > limit) {
          changed = 1;
        } else if (_direction[field] != -1 && falling > limit) {
          changed = -1;
        }
        if (changed != 0) {
          _direction[field] = changed;
          _changedAt[field] = frame;
          final next = _next[field];
          _changes[field * changeCount + next] = frame;
          _next[field] = (next + 1) % changeCount;
          if (_filled[field] < changeCount) _filled[field]++;
        }

        // Once the ring is full, the slot written next holds the oldest of
        // the last changeCount changes.
        if (_filled[field] == changeCount &&
            times[_changes[field * changeCount + _next[field]]] > since) {
          any = true;
        }
      }
    }
    return any;
  }
}

const int _second = Duration.microsecondsPerSecond;

/// sRGB-encoded byte to linear light, 0 to 1.
final Float32List _linear = Float32List.fromList([
  for (var i = 0; i < 256; i++) _srgbToLinear(i / 255),
]);

double _srgbToLinear(double encoded) => encoded <= 0.04045
    ? encoded / 12.92
    : math.pow((encoded + 0.055) / 1.055, 2.4).toDouble();
