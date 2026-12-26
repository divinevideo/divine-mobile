// ABOUTME: One captured still in a stop-motion clip (image path + hold time)
// ABOUTME: Source-of-truth frame for a frames-based DivineVideoClip

import 'package:flutter/foundation.dart' show listEquals;
import 'package:meta/meta.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;

/// A single captured still in a stop-motion clip, together with how long it is
/// held during playback.
///
/// Deliberately distinct from `pro_video_editor`'s `StopMotionFrame` (which
/// wraps an editor layer image): this is the persisted, source-of-truth frame
/// for a frames-based [DivineVideoClip]. Per-frame [duration] can vary; the
/// global "frames per image" control is a *default* that only rewrites frames
/// whose hold has not been set individually — see [holdOverridden].
@immutable
class StopMotionClipFrame {
  const StopMotionClipFrame({
    required this.path,
    required this.duration,
    this.holdOverridden = false,
    this.derivedFrom,
  });

  /// Absolute path to the captured JPEG still.
  final String path;

  /// How long this frame is held during playback.
  final Duration duration;

  /// Whether the user set this frame's hold individually. When `true`, the
  /// global frames-per-image control leaves it untouched; when `false`, the
  /// frame follows the global default.
  final bool holdOverridden;

  /// The files this still was made from, when it is not a photo the camera
  /// took: the video it was taken out of, or the still a crop, turn or flip
  /// was applied to.
  ///
  /// The still is signed as an edit of these before it leaves the app, so
  /// they live as long as it does. `null` means [path] is a photo the camera
  /// took.
  final List<C2paEditSource>? derivedFrom;

  /// What a still made from this one is derived from: [derivedFrom], or
  /// else this still as a photo.
  List<C2paEditSource> get signingSources =>
      derivedFrom ?? [C2paEditSource(path: path, kind: C2paSourceKind.image)];

  StopMotionClipFrame copyWith({
    String? path,
    Duration? duration,
    bool? holdOverridden,
    List<C2paEditSource>? derivedFrom,
  }) => StopMotionClipFrame(
    path: path ?? this.path,
    duration: duration ?? this.duration,
    holdOverridden: holdOverridden ?? this.holdOverridden,
    derivedFrom: derivedFrom ?? this.derivedFrom,
  );

  /// Serializes to JSON, storing only the basename for iOS path stability
  /// (mirrors [DivineVideoClip.toJson]).
  ///
  /// The hold is stored in microseconds: frame holds are fractions of the
  /// output frame grid (2 frames @ 30fps = 66667µs) and a millisecond
  /// round-trip would silently shift them off the grid — and make history
  /// snapshots compare unequal to the live clip state on every sync.
  Map<String, dynamic> toJson() => {
    'path': p.basename(path),
    'durationUs': duration.inMicroseconds,
    'holdOverridden': holdOverridden,
    if (derivedFrom case final sources?)
      'derivedFrom': [for (final source in sources) source.toJson()],
  };

  /// Restores a frame, resolving [path] against [documentsPath] the same way
  /// [DivineVideoClip.fromJson] resolves clip file paths.
  factory StopMotionClipFrame.fromJson(
    Map<String, dynamic> json,
    String documentsPath, {
    bool useOriginalPath = false,
  }) {
    // Validate up front and throw a typed [FormatException] — the same contract
    // as [DivineVideoClip.fromJson] — so the loader can skip a single corrupt
    // frame row instead of a raw `TypeError` aborting the whole library/draft
    // load with a cryptic `Null is not a subtype of String`.
    final rawPath = json['path'] as String?;
    final durationUs = json['durationUs'] as int?;
    final durationMs = json['durationMs'] as int?;
    if (rawPath == null || (durationUs == null && durationMs == null)) {
      throw const FormatException(
        'StopMotionClipFrame JSON is missing a required field '
        '(path and a duration [durationUs or durationMs]); cannot '
        'reconstruct the frame.',
      );
    }
    return StopMotionClipFrame(
      path: resolvePath(
        rawPath,
        documentsPath,
        useOriginalPath: useOriginalPath,
      )!,
      duration: durationUs != null
          // Fallback: clips persisted before the microsecond key existed.
          ? Duration(microseconds: durationUs)
          : Duration(milliseconds: durationMs!),
      // Absent for clips saved before per-frame holds existed → follows global.
      holdOverridden: json['holdOverridden'] as bool? ?? false,
      derivedFrom: C2paEditSource.listFromJson(
        json['derivedFrom'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is StopMotionClipFrame &&
      other.path == path &&
      other.duration == duration &&
      other.holdOverridden == holdOverridden &&
      listEquals(other.derivedFrom, derivedFrom);

  @override
  int get hashCode => Object.hash(
    path,
    duration,
    holdOverridden,
    derivedFrom == null ? null : Object.hashAll(derivedFrom!),
  );

  @override
  String toString() =>
      'StopMotionClipFrame(path: $path, duration: $duration, '
      'holdOverridden: $holdOverridden)';
}
