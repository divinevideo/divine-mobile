import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flash_detector/src/flash_classifier.dart';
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
/// red on the redder side. A spot whose new picture sat close by in the
/// previous frame, within [FlashThresholds.motionSearchShare], moved rather
/// than flashed: it starts over from its new value instead of changing. A
/// plain spot, or a pattern that matches shifted either way as one inverting
/// in place does, cannot tell motion from a flash and still changes.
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
/// With a [classifier], crossing a threshold is not enough: the classifier
/// looks at the second that ends at that frame and must judge it flashing
/// light above [minFlashScore]. A second it judges a changing picture, such
/// as stop-motion or a camera swinging past a window, is passed over and the
/// check goes on. It judges the first two frames of each run of frames
/// above a threshold, a run starting after half a second below them. Within
/// a run it judges one frame again once the changes behind the crossing all
/// came after the last frame it judged, and that second must score above
/// [minRejudgeScore]: each look at a changing picture is another chance for
/// it to look like light. It judges up to [maxClassifications] times a
/// video. Flashing faster than the classifier's
/// [FlashClassifier.framesPerSecond] can show is flagged without it.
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
  /// Creates a [FlashDetector] that holds frames to [thresholds], confirmed
  /// by [classifier] when there is one.
  FlashDetector({
    this.thresholds = const FlashThresholds(),
    this.classifier,
    this.minFlashScore = 0.7,
    this.minRejudgeScore = 0.9,
    this.maxClassifications = 12,
  });

  /// The limits the frames are held to.
  final FlashThresholds thresholds;

  /// Judges whether a second that crosses a threshold flashes, or null to
  /// flag every second that does.
  final FlashClassifier? classifier;

  /// The [classifier]'s score a second must exceed to count as flashing.
  final double minFlashScore;

  /// The [classifier]'s score a second judged again within a run, after it
  /// dismissed the run's first frames, must exceed to count as flashing.
  final double minRejudgeScore;

  /// How many seconds the [classifier] judges at most in a video. Once they
  /// are spent, a crossing is no longer judged and flags the video only when
  /// its flashing is too fast for the classifier's frames to show.
  final int maxClassifications;

  // The [classifier]'s frames of about the last second, with their times.
  final _recent = <({int micros, Uint8List frame})>[];
  var _classifications = 0;
  var _dismissed = 0;
  // The last frame above a threshold and the last one judged, how many
  // frames were judged since the run started or was judged again, and
  // whether it was.
  int? _lastCrossing;
  late int _lastJudged;
  var _judgedInRun = 0;
  var _judgingAgain = false;

  final _times = <int>[];

  // The spots of the frames in the video's first second, which follow the
  // last frame when it loops; their times are the first of [_times].
  final _opening =
      <
        ({
          Float32List luminance,
          Float32List red,
          Uint8List saturatedRed,
          Uint8List moved,
          Uint8List? frame,
        })
      >[];
  int? _frameCount;
  _Frames? _frames;
  late final _SpotChanges _generalSpots;
  late final _SpotChanges _redSpots;
  late final _FieldChanges _generalFields;
  late final _FieldChanges _redFields;
  late final int _fastSpan = _fastSpanOf(thresholds.hazardousChangeCount);
  FlashKind? _kind;
  Duration? _flaggedAt;

  /// What the frames handed in so far show. Once a threshold is exceeded,
  /// [FlashDetectionResult.kind] and [FlashDetectionResult.flaggedAt] no
  /// longer change, so a caller can stop reading frames.
  FlashDetectionResult get result => FlashDetectionResult(
    kind: _kind,
    flaggedAt: _flaggedAt,
    frameCount: _frameCount ?? _times.length,
    dismissedCount: _dismissed,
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
        moved: Uint8List.fromList(frames.moved),
        frame: frames.small,
      ));
    }
    _follow(
      luminance: frames.luminance,
      red: frames.red,
      saturatedRed: frames.saturatedRed,
      moved: frames.moved,
      frame: frames.small,
      micros: micros,
    );
  }

  /// Checks the loop point, once the last frame is in: the frames keep
  /// playing from the first one for another second, over and over for a video
  /// shorter than that. Flashes at the end and at the start add up there.
  ///
  /// The cut back to the first frame counts as it is: the first frame has no
  /// previous one to have moved from.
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
          moved: spots.moved,
          frame: spots.frame,
          micros: micros,
        );
      }
    }
  }

  /// Follows the spots of the next frame, at [micros], and keeps the
  /// [classifier]'s [frame].
  void _follow({
    required Float32List luminance,
    required Float32List red,
    required Uint8List saturatedRed,
    required Uint8List moved,
    required Uint8List? frame,
    required int micros,
  }) {
    if (frame != null) _keep(frame, micros);
    final index = _times.length;
    _times.add(micros);
    _generalSpots.update(
      values: luminance,
      marks: null,
      moved: moved,
      frame: index,
    );
    _redSpots.update(
      values: red,
      marks: saturatedRed,
      moved: moved,
      frame: index,
    );
    // Field changes after this time are less than a second (minus the
    // tolerance) before the current frame.
    final since = micros - _second + thresholds.timingTolerance.inMicroseconds;
    final together = micros - thresholds.changeSpread.inMicroseconds;
    final generalFlash = _generalFields.update(
      _generalSpots,
      frame: index,
      times: _times,
      since: since,
      together: together,
      fastSpan: _fastSpan,
    );
    final redFlash = _redFields.update(
      _redSpots,
      frame: index,
      times: _times,
      since: since,
      together: together,
      fastSpan: _fastSpan,
    );
    if (!generalFlash && !redFlash) return;
    final tooFast = _generalFields.fast || _redFields.fast;
    if (!tooFast &&
        !_confirmed(
          micros,
          changedSince: math.max(
            _generalFields.freshest,
            _redFields.freshest,
          ),
        )) {
      return;
    }
    _kind = generalFlash ? FlashKind.general : FlashKind.red;
    _flaggedAt = Duration(microseconds: micros);
  }

  /// Keeps [frame], shown from [micros], and the frames of the second before.
  void _keep(Uint8List frame, int micros) {
    _recent.add((micros: micros, frame: frame));
    // The oldest frame still needed is the last one shown a second before.
    while (_recent.length > 1 && _recent[1].micros <= micros - _second) {
      _recent.removeAt(0);
    }
  }

  /// Whether the [classifier], if any, judges the second that ends at
  /// [micros] flashing, at a frame above a threshold whose crossing rests on
  /// changes made from [changedSince] on. A frame it does not judge, as
  /// described on [FlashDetector], does not flash.
  bool _confirmed(int micros, {required int changedSince}) {
    final classifier = this.classifier;
    if (classifier == null) return true;
    final lastCrossing = _lastCrossing;
    _lastCrossing = micros;
    if (lastCrossing == null || micros - lastCrossing > _runPause) {
      _judgedInRun = 0;
      _judgingAgain = false;
    }
    if (_judgedInRun >= (_judgingAgain ? 1 : _judgedPerRun)) {
      // The last second judged showed some of these changes already.
      if (changedSince <= _lastJudged) return false;
      _judgedInRun = 0;
      _judgingAgain = true;
    }
    if (_classifications >= maxClassifications) return false;
    _classifications++;
    _judgedInRun++;
    _lastJudged = micros;
    final needed = _judgingAgain ? minRejudgeScore : minFlashScore;
    final score = classifier.score(_secondEnding(micros), above: needed);
    if (score > needed) return true;
    _dismissed++;
    return false;
  }

  /// The [classifier]'s frames of the second that ends at [micros]: at each
  /// of its moments, the nearest frame, which is the first one before the
  /// video started.
  List<Uint8List> _secondEnding(int micros) {
    const count = FlashClassifier.frameCount;
    const rate = FlashClassifier.framesPerSecond;
    return [
      for (var i = 0; i < count; i++)
        _shownAt(micros - ((count - 1 - i) * _second / rate).round()),
    ];
  }

  /// The kept frame nearest to [micros], as a video resampled to
  /// [FlashClassifier.framesPerSecond] shows it.
  Uint8List _shownAt(int micros) {
    var shown = _recent.first;
    for (final kept in _recent.skip(1)) {
      if ((kept.micros - micros).abs() >= (shown.micros - micros).abs()) {
        break;
      }
      shown = kept;
    }
    return shown.frame;
  }

  _Frames _start(int width, int height) {
    final frames = _Frames(
      width,
      height,
      thresholds,
      small: classifier != null,
    );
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
  _Frames(
    this.width,
    this.height,
    FlashThresholds thresholds, {
    required bool small,
  }) : _smallColumns = small ? _Shares(width) : null,
       _smallRows = small ? _Shares(height) : null,
       _minRedShare = thresholds.minRedShare,
       _maxMismatch = thresholds.maxMotionMismatch,
       _minContrast = thresholds.minLuminanceChange,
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
    moved = Uint8List(count);
    _previousLuminance = Float32List(count);

    // Motion is looked for on cells half a spot wide, so a spot's picture
    // can be found at an offset of half a spot.
    _cell = math.max(1, _spot ~/ 2);
    _cellColumns = (width + _cell - 1) ~/ _cell;
    _cellRows = (height + _cell - 1) ~/ _cell;
    _cells = Float32List(_cellColumns * _cellRows);
    _previousCells = Float32List(_cellColumns * _cellRows);
    _cellShare = Float32List(_cellColumns * _cellRows);
    for (var row = 0; row < _cellRows; row++) {
      final cellHeight = math.min(_cell, height - row * _cell);
      for (var column = 0; column < _cellColumns; column++) {
        final cellWidth = math.min(_cell, width - column * _cell);
        _cellShare[row * _cellColumns + column] = 1 / (cellWidth * cellHeight);
      }
    }
    _cellColumnOf = Int32List.fromList([
      for (var x = 0; x < width; x++) x ~/ _cell,
    ]);
    final reach = (width * thresholds.motionSearchShare / _cell).round();
    // Nearer offsets first: a match ends the search.
    _offsets =
        [
          for (var dy = -reach; dy <= reach; dy++)
            for (var dx = -reach; dx <= reach; dx++)
              if (dx != 0 || dy != 0) (dx, dy),
        ]..sort(
          (a, b) => (a.$1 * a.$1 + a.$2 * a.$2) - (b.$1 * b.$1 + b.$2 * b.$2),
        );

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

  /// 1 where the spot's picture moved there from close by since the
  /// previous frame.
  late final Uint8List moved;

  /// The frame squeezed into [FlashClassifier.frameSize] pixels square for
  /// a [FlashClassifier], a new list for every frame; null when the frames
  /// are read without one.
  Uint8List? small;

  // The frame's columns and rows each pixel of [small] covers.
  final _Shares? _smallColumns;
  final _Shares? _smallRows;

  final double _minRedShare;
  final double _maxMismatch;
  final double _minContrast;
  final int _spot;
  late final Float32List _colorSums;
  late final Float32List _pixelShare;
  late final Int32List _columnOf;
  late final Float32List _previousLuminance;
  var _hasPrevious = false;

  late final int _cell;
  late final int _cellColumns;
  late final int _cellRows;
  late Float32List _cells;
  late Float32List _previousCells;
  late final Float32List _cellShare;
  late final Int32List _cellColumnOf;
  late final List<(int, int)> _offsets;

  /// Fills [luminance], [red], [saturatedRed] and [moved] from the frame
  /// [rgb].
  void read(Uint8List rgb) {
    _colorSums.fillRange(0, _colorSums.length, 0);
    _cells.fillRange(0, _cells.length, 0);
    for (var y = 0, o = 0; y < height; y++) {
      final rowStart = (y ~/ _spot) * columns;
      final cellRowStart = (y ~/ _cell) * _cellColumns;
      for (var x = 0; x < width; x++, o += 3) {
        final sum = (rowStart + _columnOf[x]) * 3;
        final r = _linear[rgb[o]];
        final g = _linear[rgb[o + 1]];
        final b = _linear[rgb[o + 2]];
        _colorSums[sum] += r;
        _colorSums[sum + 1] += g;
        _colorSums[sum + 2] += b;
        _cells[cellRowStart + _cellColumnOf[x]] +=
            0.2126 * r + 0.7152 * g + 0.0722 * b;
      }
    }
    for (var i = 0; i < _cells.length; i++) {
      _cells[i] *= _cellShare[i];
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

    small = _shrink(rgb);
    _findMotion();
    final cells = _previousCells;
    _previousCells = _cells;
    _cells = cells;
    _previousLuminance.setAll(0, luminance);
    _hasPrevious = true;
  }

  /// [rgb] averaged over the areas [_smallColumns] and [_smallRows] map to
  /// [small]'s pixels, in the gamma-encoded values as video scalers do.
  Uint8List? _shrink(Uint8List rgb) {
    final columns = _smallColumns;
    final rows = _smallRows;
    if (columns == null || rows == null) return null;
    const size = FlashClassifier.frameSize;
    final across = Float32List(height * size * 3);
    for (var y = 0, to = 0; y < height; y++) {
      final row = y * width * 3;
      for (var column = 0; column < size; column++, to += 3) {
        for (
          var i = columns.starts[column];
          i < columns.starts[column + 1];
          i++
        ) {
          final share = columns.shares[i];
          final from = row + columns.pixels[i] * 3;
          across[to] += share * rgb[from];
          across[to + 1] += share * rgb[from + 1];
          across[to + 2] += share * rgb[from + 2];
        }
      }
    }
    final shrunk = Uint8List(size * size * 3);
    for (var row = 0, to = 0; row < size; row++) {
      for (var i = 0; i < size * 3; i++, to++) {
        var sum = 0.0;
        for (var k = rows.starts[row]; k < rows.starts[row + 1]; k++) {
          sum += rows.shares[k] * across[rows.pixels[k] * size * 3 + i];
        }
        shrunk[to] = sum.round();
      }
    }
    return shrunk;
  }

  /// Marks in [moved] the spots whose picture sat close by in the previous
  /// frame: a shifted part of it around the spot matches the new one within
  /// [FlashThresholds.maxMotionMismatch], and twice as well as unshifted.
  ///
  /// A spot without contrast around it, such as one a flash has just left
  /// dark, matches any patch as plain, so it is not marked. Nor is one that
  /// also matches the part shifted the opposite way: the picture may as well
  /// have inverted in place, as a stripe or checkerboard pattern does when
  /// it flashes.
  void _findMotion() {
    moved.fillRange(0, moved.length, 0);
    if (!_hasPrevious) return;
    for (var row = 0; row < rows; row++) {
      // The spot's cells and one more all around, within the frame.
      final top = math.max(0, row * _spot ~/ _cell - 1);
      final bottom = math.min(
        _cellRows - 1,
        ((row + 1) * _spot - 1) ~/ _cell + 1,
      );
      for (var column = 0; column < columns; column++) {
        final p = row * columns + column;
        // A spot that hardly changed has nothing to explain.
        if ((luminance[p] - _previousLuminance[p]).abs() < _maxMismatch) {
          continue;
        }
        final left = math.max(0, column * _spot ~/ _cell - 1);
        final right = math.min(
          _cellColumns - 1,
          ((column + 1) * _spot - 1) ~/ _cell + 1,
        );
        if (!_hasContrast(left, top, right, bottom)) continue;
        final unshifted = _mismatch(
          left,
          top,
          right,
          bottom,
          0,
          0,
          limit: double.infinity,
        );
        final limit = math.min(_maxMismatch, unshifted / 2);
        for (final (dx, dy) in _offsets) {
          if (!_fits(left, top, right, bottom, dx, dy)) continue;
          if (_mismatch(left, top, right, bottom, dx, dy, limit: limit) <
              limit) {
            if (!_fits(left, top, right, bottom, -dx, -dy) ||
                _mismatch(left, top, right, bottom, -dx, -dy, limit: limit) >=
                    limit) {
              moved[p] = 1;
            }
            break;
          }
        }
      }
    }
  }

  /// Whether the cells from [left], [top] to [right], [bottom] differ by at
  /// least a luminance change.
  bool _hasContrast(int left, int top, int right, int bottom) {
    var low = double.infinity;
    var high = double.negativeInfinity;
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final cell = _cells[y * _cellColumns + x];
        if (cell < low) low = cell;
        if (cell > high) high = cell;
      }
    }
    return high - low >= _minContrast;
  }

  /// Whether the cells from [left], [top] to [right], [bottom] shifted by
  /// [dx], [dy] stay within the frame.
  bool _fits(int left, int top, int right, int bottom, int dx, int dy) =>
      left + dx >= 0 &&
      right + dx < _cellColumns &&
      top + dy >= 0 &&
      bottom + dy < _cellRows;

  /// The mean difference between the cells from [left], [top] to [right],
  /// [bottom] and the previous frame's cells [dx], [dy] away. Stops at a row
  /// that brings it to [limit], since the rows below can only add to it.
  double _mismatch(
    int left,
    int top,
    int right,
    int bottom,
    int dx,
    int dy, {
    required double limit,
  }) {
    final count = (right - left + 1) * (bottom - top + 1);
    var total = 0.0;
    for (var y = top; y <= bottom; y++) {
      final row = y * _cellColumns;
      final shiftedRow = (y + dy) * _cellColumns + dx;
      for (var x = left; x <= right; x++) {
        total += (_cells[row + x] - _previousCells[shiftedRow + x]).abs();
      }
      if (total / count >= limit) break;
    }
    return total / count;
  }
}

/// How a length in pixels is shared out over [FlashClassifier.frameSize] equal
/// parts.
class _Shares {
  factory _Shares(int length) {
    const size = FlashClassifier.frameSize;
    final part = length / size;
    final starts = Int32List(size + 1);
    final pixels = <int>[];
    final shares = <double>[];
    for (var i = 0; i < size; i++) {
      for (var p = (i * part).floor(); p < ((i + 1) * part).ceil(); p++) {
        final covered = math.min(p + 1, (i + 1) * part) - math.max(p, i * part);
        pixels.add(p);
        shares.add(covered / part);
      }
      starts[i + 1] = pixels.length;
    }
    return _Shares._(
      starts,
      Int32List.fromList(pixels),
      Float64List.fromList(shares),
    );
  }

  _Shares._(this.starts, this.pixels, this.shares);

  /// Where each part's entries start in [pixels] and [shares], and where the
  /// last part's end.
  final Int32List starts;

  /// The pixels each part covers.
  final Int32List pixels;

  /// How much of the part each of [pixels] fills.
  final Float64List shares;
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
  /// as a red change needs a saturated red on its redder side. A spot marked
  /// in [moved] starts over from its value, as though it had not changed
  /// yet.
  void update({
    required Float32List values,
    required Uint8List? marks,
    required Uint8List moved,
    required int frame,
  }) {
    for (var p = 0; p < values.length; p++) {
      final value = values[p];
      final mark = marks == null ? 1 : marks[p];
      if (frame == 0 || moved[p] == 1) {
        // Picture that moved in has no history here: it may change either
        // way next.
        direction[p] = 0;
        changedAt[p] = -1;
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

  /// Whether a field that flashes hazardously at the last [update] made its
  /// last [changeCount] changes within its `fastSpan`.
  bool fast = false;

  /// The latest time at which the oldest of the last [changeCount] changes
  /// of a field that flashes hazardously at the last [update] happened, or
  /// -1 when none does.
  int freshest = -1;

  /// Moves every field on to frame [frame] from the changes of [spots], at
  /// [times] of the frames, and returns whether a field flashes
  /// hazardously now: its last [changeCount] changes all happened at frame
  /// times after [since]. Sets [fast] when such a field made them within
  /// [fastSpan].
  ///
  /// A spot's change takes part in a field change while it happened at
  /// [together] or later and after the field's previous change.
  bool update(
    _SpotChanges spots, {
    required int frame,
    required List<int> times,
    required int since,
    required int together,
    required int fastSpan,
  }) {
    final columns = _frames.columns;
    var any = false;
    fast = false;
    freshest = -1;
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
        if (_filled[field] == changeCount) {
          final oldest = times[_changes[field * changeCount + _next[field]]];
          if (oldest > since) {
            any = true;
            if (times[_changedAt[field]] - oldest < fastSpan) fast = true;
            if (oldest > freshest) freshest = oldest;
          }
        }
      }
    }
    return any;
  }
}

const int _second = Duration.microsecondsPerSecond;

// The classifier judges this many frames of a run above a threshold, a run
// starting after this pause.
const int _judgedPerRun = 2;
const int _runPause = _second ~/ 2;

/// A field's last changes span less than this when they come faster, on
/// average, than 0.8 of the classifier's frame spacing: resampled for the
/// classifier, such flashing falls between its frames, so the classifier
/// cannot judge it.
int _fastSpanOf(int changeCount) =>
    ((changeCount - 1) * _second * 0.8 / FlashClassifier.framesPerSecond)
        .round();

/// sRGB-encoded byte to linear light, 0 to 1.
final Float32List _linear = Float32List.fromList([
  for (var i = 0; i < 256; i++) _srgbToLinear(i / 255),
]);

double _srgbToLinear(double encoded) => encoded <= 0.04045
    ? encoded / 12.92
    : math.pow((encoded + 0.055) / 1.055, 2.4).toDouble();
