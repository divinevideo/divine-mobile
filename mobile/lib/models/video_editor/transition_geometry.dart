// ABOUTME: Pure geometry for clip transitions — how much of each adjacent clip
// ABOUTME: a transition consumes, the no-overlap clamp, and the rendered output
// ABOUTME: timeline. Shared by the render pipeline, seam preview, picker and the
// ABOUTME: timeline header so all of them agree on the same budget.

import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/animation_curve_easing.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show AnimationCurve, ClipTransition, ClipTransitionType;
import 'package:unified_logger/unified_logger.dart';

const _logName = 'TransitionGeometry';

bool _isDip(ClipTransitionType type) => type.isDip;

/// Whether a transition shortens the timeline. Overlaps (every type but the
/// fades to black and white) blend both clips at once, so the blend duration
/// is removed from the total. Dips (fadeToBlack/White) fade out then in
/// without overlapping, so the duration is unchanged.
bool _shortensTimeline(ClipTransitionType type) => type.isOverlap;

/// The shortest time between two flash transitions on the exported video, as
/// it loops.
///
/// Three flashes in one second is the most WCAG 2.3.1 allows. A flashing video
/// effect flashes up to twice a second on its own clock, so flash transitions
/// keep to one a second and leave it the other two; on the beat,
/// `videoEffectsOnOutput` drops the beats that would still crowd a second.
const minimumFlashTransitionGap = Duration(seconds: 1);

/// Whether a transition of [type] plays both clips at once, which is what
/// shortens the timeline (see [TransitionTimelineMap]).
bool transitionOverlapsClips(ClipTransitionType type) =>
    _shortensTimeline(type);

/// Per-side playback duration a [transition] consumes at the boundary between
/// clips of playback durations [a] and [b].
///
/// An overlap blends both clips at once and consumes
/// 2× its duration per side; a dip (fadeToBlack/White) fades out then in,
/// consuming half its duration per side. Clamped to the shorter clip so a
/// transition can never overrun a clip.
Duration transitionConsumedPerSide(
  Duration a,
  Duration b,
  ClipTransition transition,
) {
  final shorter = a < b ? a : b;
  final requested = _isDip(transition.type)
      ? Duration(microseconds: transition.duration.inMicroseconds ~/ 2)
      : transition.duration * 2;
  return requested < shorter ? requested : shorter;
}

/// Inverse of [transitionConsumedPerSide]: the longest transition duration of
/// [type] whose per-side consumption fits in [consumed]. Returns
/// [Duration.zero] when there is no room.
Duration transitionDurationForConsumed(
  Duration consumed,
  ClipTransitionType type,
) {
  if (consumed <= Duration.zero) return Duration.zero;
  return _isDip(type)
      ? consumed * 2
      : Duration(microseconds: consumed.inMicroseconds ~/ 2);
}

/// Maps each clip id to its outgoing transition, clamped so that **no clip is
/// consumed by transitions on both sides at once**. A clip's head (consumed by
/// the incoming boundary) plus its tail (consumed by the outgoing boundary)
/// can never exceed its playback length — the native compositor cannot render
/// two fully-overlapping dips of different colors, so overlap is prevented
/// rather than blended.
///
/// When the requested transitions would over-consume a shared clip, both
/// boundaries touching it are scaled down proportionally to their demand, so
/// each keeps a fair share and the clip is split between them (e.g. two 2s
/// dips on a 1s middle clip each render as 1s, the first half fading one way
/// and the second half the other). A single transition on a clip is never
/// reduced.
///
/// The **last clip's transition is the loop-restart wrap** (`pro_video_editor`
/// ≥ 2.5): it blends the last clip's tail into the first clip's head so a
/// looping player restarts seamlessly. It is clamped against the room left on
/// the last clip's tail and the first clip's head after their own internal
/// transitions — and, on a single clip that is both first and last, so its head
/// and tail together leave a middle body.
///
/// A flash transition (a flash or a light leak) within
/// [minimumFlashTransitionGap] of an earlier one on the exported video, or of
/// the first one as the video loops, becomes a dissolve of the same length, so
/// the timeline stays as it is.
///
/// The video ends and loops at [maxOutputDuration] when it runs longer: one
/// video's [VideoEditorConstants.maxDuration], or a 60s recording's minute.
///
/// Returns `null` for any boundary (internal or wrap) with no room. Keyed by
/// clip id rather than index so it stays correct even if the render pipeline
/// reorders clips.
Map<String, ClipTransition?> clampTransitions(
  List<DivineVideoClip> clips, {
  Duration maxOutputDuration = VideoEditorConstants.maxDuration,
}) => _clampAndSpace(clips, maxOutputDuration).transitions;

/// Transitions keyed like [clampTransitions], and where the flash transitions
/// among them start to flash on the exported video before its loop point.
typedef _Clamped = ({
  Map<String, ClipTransition?> transitions,
  List<Duration> flashes,
});

/// [clampTransitions], with the flashes it keeps.
///
/// [logClamps] off keeps a shrunk transition out of the log, for callers that
/// evaluate many trial layouts per frame.
_Clamped _clampAndSpace(
  List<DivineVideoClip> clips,
  Duration maxOutputDuration, {
  bool logClamps = true,
}) {
  final n = clips.length;
  if (n == 0) return (transitions: const {}, flashes: const []);

  // Per-boundary requested per-side consumption. demand[i] is the internal
  // boundary between clip i and clip i+1 (clip i's outgoing transition); the
  // last clip has no internal boundary. loopDemand is the wrap boundary between
  // the last clip's tail and the first clip's head (the same clip when n == 1).
  final demand = List<Duration>.filled(n, Duration.zero);
  for (var i = 0; i < n - 1; i++) {
    final transition = clips[i].transition;
    if (transition != null) {
      demand[i] = transitionConsumedPerSide(
        clips[i].playbackDuration,
        clips[i + 1].playbackDuration,
        transition,
      );
    }
  }
  final loopTransition = clips[n - 1].transition;
  final loopDemand = loopTransition == null
      ? Duration.zero
      : transitionConsumedPerSide(
          clips[n - 1].playbackDuration,
          clips[0].playbackDuration,
          loopTransition,
        );

  // Per-clip scale so the head + tail consumption fits the clip's playback
  // length. The wrap consumes the first clip's head and the last clip's tail;
  // on a single clip it consumes both ends of that one clip. A clip touched by
  // only one transition (or none) keeps scale 1.
  final scale = List<double>.filled(n, 1);
  for (var i = 0; i < n; i++) {
    final head = i == 0 ? loopDemand : demand[i - 1];
    final tail = i == n - 1 ? loopDemand : demand[i];
    final total = head + tail;
    final playback = clips[i].playbackDuration;
    if (total > playback && total > Duration.zero) {
      scale[i] = playback.inMicroseconds / total.inMicroseconds;
    }
  }

  // Each boundary is bounded by the tighter scale of the two clips it touches,
  // so neither clip is over-consumed.
  final clamped = <String, ClipTransition?>{};
  for (var i = 0; i < n - 1; i++) {
    clamped[clips[i].id] = _clampBoundary(
      transition: clips[i].transition,
      demand: demand[i],
      scale: scale[i] < scale[i + 1] ? scale[i] : scale[i + 1],
      log: logClamps,
    );
  }
  clamped[clips[n - 1].id] = _clampBoundary(
    transition: loopTransition,
    demand: loopDemand,
    scale: scale[n - 1] < scale[0] ? scale[n - 1] : scale[0],
    log: logClamps,
  );
  return _withSpacedFlashes(clips, clamped, maxOutputDuration);
}

/// One flash transition on the exported video: the clip it follows and where
/// in its blend the flash starts.
typedef _FlashMoment = ({String clipId, Duration at});

/// Where the flash transitions in [transitions] (keyed like
/// [clampTransitions]) flash on the exported video, in order, and how long
/// that video is: its playback minus every overlap blend, the loop-restart
/// wrap's included.
///
/// An internal blend ends at its boundary on the output, and the flash starts
/// [_flashAt] into it. A loop-restart wrap moves the head of the first clip
/// into the blend that ends the video, so everything before that blend starts
/// the wrap's length earlier than on the editor timeline.
({List<_FlashMoment> moments, Duration outputDuration}) _flashMoments(
  List<DivineVideoClip> clips,
  Map<String, ClipTransition?> transitions,
) {
  if (clips.isEmpty) return (moments: const [], outputDuration: Duration.zero);
  final wrap = transitions[clips.last.id];
  final wrapBlend = wrap != null && _shortensTimeline(wrap.type)
      ? wrap.duration
      : Duration.zero;
  final moments = <_FlashMoment>[];
  var boundary = Duration.zero;
  var removed = wrapBlend;
  for (var i = 0; i < clips.length - 1; i++) {
    boundary += clips[i].playbackDuration;
    final transition = transitions[clips[i].id];
    if (transition == null || !_shortensTimeline(transition.type)) continue;
    if (transition.type.flashes) {
      moments.add((
        clipId: clips[i].id,
        at: boundary - removed - transition.duration + _flashAt(transition),
      ));
    }
    removed += transition.duration;
  }
  final outputDuration = boundary + clips.last.playbackDuration - removed;
  if (wrap != null && wrap.type.flashes) {
    moments.add((
      clipId: clips.last.id,
      at: outputDuration - wrap.duration + _flashAt(wrap),
    ));
  }
  return (moments: moments, outputDuration: outputDuration);
}

/// How strongly a frame has turned white where a flash starts, for a flashing
/// video effect and a flash transition alike, so the flashes of both are
/// counted from the same moment. A light leak transition is counted from where
/// its light reaches this share of its peak.
const flashOnsetStrength = 0.25;

/// How far into its blend [transition]'s flash starts: where its curve has
/// eased the progress far enough for the flash to reach [flashOnsetStrength].
///
/// The renderers brighten a flash by `(1 - |2p - 1|)^4` of eased progress
/// `p`, and a light leak's light by `sin²(πp)`, so both peak where the curve
/// reaches one half, the midpoint only on a curve symmetric about it, and
/// start before that.
Duration _flashAt(ClipTransition transition) =>
    transition.duration *
    _flashOnsetShares[(transition.type, transition.curve)]!;

/// The eased progress at which a flashing transition of [type] reaches
/// [flashOnsetStrength].
double _flashOnsetProgress(ClipTransitionType type) => switch (type) {
  ClipTransitionType.lightLeak =>
    math.asin(math.sqrt(flashOnsetStrength)) / math.pi,
  _ => math.pow(flashOnsetStrength, 1 / 4) / 2,
};

/// Where each flashing type's flash starts on each curve, as a share of the
/// blend.
final Map<(ClipTransitionType, AnimationCurve), double> _flashOnsetShares = {
  for (final type in ClipTransitionType.values.where((type) => type.flashes))
    for (final curve in AnimationCurve.values)
      (type, curve): _firstShareReaching(curve, _flashOnsetProgress(type)),
};

/// The first share of a transition at which [curve] has eased its progress to
/// [target]. A bounce or elastic curve can get there more than once.
double _firstShareReaching(AnimationCurve curve, double target) {
  const steps = 1024;
  var below = 0.0;
  for (var step = 1; step <= steps; step++) {
    var above = step / steps;
    if (curve.ease(above) < target) {
      below = above;
      continue;
    }
    for (var i = 0; i < 40; i++) {
      final middle = (below + above) / 2;
      if (curve.ease(middle) < target) {
        below = middle;
      } else {
        above = middle;
      }
    }
    return above;
  }
  return 1;
}

/// Where an exported video [outputDuration] long ends and starts over: capped
/// at [maxOutputDuration], where the export stops.
Duration _loopPoint(Duration outputDuration, Duration maxOutputDuration) =>
    outputDuration < maxOutputDuration ? outputDuration : maxOutputDuration;

/// [transitions] with every flash transition that the looping export would
/// show within [minimumFlashTransitionGap] of another turned into a dissolve,
/// keeping the earliest, and where the kept ones start to flash. One that
/// falls past the loop point never shows and stays as it is.
_Clamped _withSpacedFlashes(
  List<DivineVideoClip> clips,
  Map<String, ClipTransition?> transitions,
  Duration maxOutputDuration,
) {
  final (:moments, :outputDuration) = _flashMoments(clips, transitions);
  if (moments.isEmpty) return (transitions: transitions, flashes: const []);
  final loopPoint = _loopPoint(outputDuration, maxOutputDuration);
  final kept = <Duration>[];
  final dissolved = <String>{};
  for (final moment in moments) {
    if (moment.at >= loopPoint) continue;
    // A flash also repeats a loop later, so it must clear the first kept
    // flash of the next pass, and itself on a video under the gap.
    final clearsPrevious =
        kept.isEmpty || moment.at - kept.last >= minimumFlashTransitionGap;
    final clearsNextPass =
        (kept.isEmpty ? moment.at : kept.first) + loopPoint - moment.at >=
        minimumFlashTransitionGap;
    if (clearsPrevious && clearsNextPass) {
      kept.add(moment.at);
    } else {
      dissolved.add(moment.clipId);
    }
  }
  // No log here: this runs from build methods and selectors many times a
  // frame, and each seam render logs the type it draws.
  if (dissolved.isEmpty) return (transitions: transitions, flashes: kept);
  return (
    transitions: {
      for (final entry in transitions.entries)
        entry.key: dissolved.contains(entry.key)
            ? entry.value?.copyWith(type: ClipTransitionType.dissolve)
            : entry.value,
    },
    flashes: kept,
  );
}

/// Clamps [transition]'s duration to the room its boundary keeps after [scale]
/// is applied to the requested per-side [demand], logging when it shrinks
/// and [log] is set. Returns `null` when the boundary has no transition or no
/// room.
ClipTransition? _clampBoundary({
  required ClipTransition? transition,
  required Duration demand,
  required double scale,
  required bool log,
}) {
  if (transition == null || demand <= Duration.zero) return null;
  final finalConsumed = Duration(
    microseconds: (demand.inMicroseconds * scale).round(),
  );
  if (finalConsumed <= Duration.zero) return null;
  final clampedDuration = transitionDurationForConsumed(
    finalConsumed,
    transition.type,
  );
  if (clampedDuration < transition.duration) {
    if (log) {
      Log.debug(
        '✂️ Clamping transition ${transition.duration.inMilliseconds}ms '
        'to ${clampedDuration.inMilliseconds}ms (avoids overlap on a '
        'shared clip)',
        name: _logName,
        category: .video,
      );
    }
    return transition.copyWith(duration: clampedDuration);
  }
  return transition;
}

/// The per-side playback room the loop-restart wrap may consume at the seam
/// between the last clip's tail and the first clip's head, after those clips'
/// own internal transitions have taken their share.
///
/// On a single clip the wrap carves its head and tail from the *same* clip, so
/// the two sides split the clip and each may use at most half its playback.
/// With multiple clips it is the tighter of the last clip's remaining tail and
/// the first clip's remaining head. Feeds the loop picker's duration ceiling,
/// mirroring the internal picker's room calculation.
Duration loopTransitionRoomPerSide(List<DivineVideoClip> clips) {
  final n = clips.length;
  if (n == 0) return Duration.zero;
  final first = clips[0];
  final last = clips[n - 1];
  if (n == 1) {
    return Duration(microseconds: first.playbackDuration.inMicroseconds ~/ 2);
  }

  // The last clip's head is consumed by its incoming internal transition,
  // leaving the rest of its tail for the wrap.
  var tailRoom = last.playbackDuration;
  final incoming = clips[n - 2].transition;
  if (incoming != null) {
    tailRoom -= transitionConsumedPerSide(
      clips[n - 2].playbackDuration,
      last.playbackDuration,
      incoming,
    );
  }

  // The first clip's tail is consumed by its outgoing internal transition,
  // leaving the rest of its head for the wrap.
  var headRoom = first.playbackDuration;
  final outgoing = first.transition;
  if (outgoing != null) {
    headRoom -= transitionConsumedPerSide(
      first.playbackDuration,
      clips[1].playbackDuration,
      outgoing,
    );
  }

  final room = tailRoom < headRoom ? tailRoom : headRoom;
  return room.isNegative ? Duration.zero : room;
}

/// Display geometry of the loop-restart wrap — the single source of truth the
/// timeline strip, the preview player plan and the [SeamTimeline] mapping all
/// share, so they agree on the same axis.
///
/// A loop wrap moves content: the first clip's head and the last clip's tail
/// live inside the rendered blend seam at the loop point instead of at their
/// original positions.
///
/// For an overlap wrap (dissolve/slide/push/wipe), the export moves only
/// `1×blend` from the first clip's head to the loop point while the cached
/// preview seam is encoded with a solo lead-in (`1×blend`) and lead-out
/// (`1×blend`) around the blend. The preview trims the unblended lead-out off
/// the end of the wrap seam and starts the first clip at [headConsumed]
/// (`1×blend`), while the last clip gives up [tailConsumed] (`2×blend`) and the
/// appended seam plays [seamDuration] (`2×blend`, lead-in + blend). That keeps
/// every clip boundary, layer, and frame-by-frame drawing aligned 1:1 with the
/// export.
///
/// For a dip wrap (fadeToBlack/White), both sides consume half the dip duration
/// and the seam plays the full `2×` consumed span (dips don't shorten).
class LoopWrapDisplay {
  const LoopWrapDisplay._({
    required this.headConsumed,
    required this.tailConsumed,
    required this.seamDuration,
  });

  /// No wrap: nothing consumed, no seam region.
  static const none = LoopWrapDisplay._(
    headConsumed: Duration.zero,
    tailConsumed: Duration.zero,
    seamDuration: Duration.zero,
  );

  factory LoopWrapDisplay.fromClips(List<DivineVideoClip> clips) {
    if (clips.isEmpty) return none;
    return LoopWrapDisplay.fromClamped(
      clips,
      clampTransitions(clips)[clips.last.id],
    );
  }

  /// Like [LoopWrapDisplay.fromClips], but takes the already-clamped [wrap]
  /// (`clampTransitions(clips)[clips.last.id]`) so callers that hold the
  /// clamped map don't run [clampTransitions] a second time.
  factory LoopWrapDisplay.fromClamped(
    List<DivineVideoClip> clips,
    ClipTransition? wrap,
  ) {
    if (clips.isEmpty || wrap == null) return none;
    final consumed = transitionConsumedPerSide(
      clips.last.playbackDuration,
      clips.first.playbackDuration,
      wrap,
    );
    if (consumed <= Duration.zero) return none;
    if (_isDip(wrap.type)) {
      return LoopWrapDisplay._(
        headConsumed: consumed,
        tailConsumed: consumed,
        seamDuration: consumed * 2,
      );
    }
    final blend = Duration(microseconds: consumed.inMicroseconds ~/ 2);
    return LoopWrapDisplay._(
      headConsumed: blend,
      tailConsumed: consumed,
      seamDuration: consumed,
    );
  }

  /// Wall-clock (playback) span the wrap removes from the first clip's head.
  ///
  /// For overlaps this is `1×blend` (matching the export's first clip start);
  /// for dips it is half the dip duration.
  final Duration headConsumed;

  /// Wall-clock (playback) span the wrap removes from the last clip's tail
  /// (and replays through the appended seam).
  ///
  /// For overlaps this is `2×blend` (lead-in + blend); for dips it is half the
  /// dip duration.
  final Duration tailConsumed;

  /// Playback length of the blend seam region appended at the end of the
  /// timeline (the loop point).
  final Duration seamDuration;

  bool get isActive => headConsumed > Duration.zero;

  /// The span [clip] contributes to the display axis: its playback duration
  /// minus what the wrap consumed from its head (first clip) and/or tail (last
  /// clip — the same clip on a single-clip timeline).
  Duration displayDuration(
    DivineVideoClip clip, {
    required bool isFirst,
    required bool isLast,
  }) {
    var d = clip.playbackDuration;
    if (isFirst) d -= headConsumed;
    if (isLast) d -= tailConsumed;
    return d.isNegative ? Duration.zero : d;
  }

  /// Total display-axis duration: shortened clips plus the seam region. The
  /// wrap is fully reflected (an overlap wrap shortens the total by its blend,
  /// a dip doesn't); interior overlaps keep their editor-axis length here,
  /// exactly as the strip draws them.
  Duration displayTotal(List<DivineVideoClip> clips) {
    var total = Duration.zero;
    for (var i = 0; i < clips.length; i++) {
      total += displayDuration(
        clips[i],
        isFirst: i == 0,
        isLast: i == clips.length - 1,
      );
    }
    return total + seamDuration;
  }
}

/// One overlap blend on the editor axis: the region
/// `[editorStart, editorStart + 2×blend]` (clips at full length) compresses to
/// `blend` of output. Dips are excluded — they don't shorten the timeline.
@immutable
class _Blend {
  const _Blend({required this.editorStart, required this.blend});

  final Duration editorStart;
  final Duration blend;

  @override
  bool operator ==(Object other) =>
      other is _Blend &&
      other.editorStart == editorStart &&
      other.blend == blend;

  @override
  int get hashCode => Object.hash(editorStart, blend);
}

/// Precomputed piecewise-linear map between the editor timeline (clips at full
/// length) and the rendered output timeline. Build once with
/// [TransitionTimelineMap.fromClips], then map any number of positions in
/// either direction without re-running [clampTransitions] per call — the
/// timeline ruler maps every visible tick on each scroll frame.
///
/// Each overlap boundary blends both clips for its duration, so the
/// `2×duration`-wide editor region around the boundary compresses to
/// `duration` of output; positions outside any blend map 1:1. The no-overlap
/// clamp guarantees adjacent blend regions never touch, so the mapping is
/// strictly monotonic and invertible.
///
/// Two maps built from clips that place time and flash transitions alike are
/// equal when both stop where the export stops or both run
/// [throughAllClips], so a consumer can tell a clip edit that changed nothing
/// on the output from one that did.
///
/// The loop-restart wrap (the last clip's transition) adds **no blend region**
/// of its own to the position mapping: its blend sits at the loop point, past
/// the last clip. For an overlap wrap, moving the first clip's `1×blend` head
/// to the loop point shifts every interior boundary (and its blend region)
/// earlier by that same `1×blend` on both the display axis and the export, and
/// [outputDuration] subtracts the wrap's blend.
@immutable
class TransitionTimelineMap {
  const TransitionTimelineMap._(
    this._blends, {
    required this.editorDuration,
    required this.outputDuration,
    required this.maxOutputDuration,
    required this.flashes,
    bool stopsWhereExportStops = true,
  }) : _stopsWhereExportStops = stopsWhereExportStops;

  /// The map of [clips] on a video that stops at [maxOutputDuration]: one
  /// video's [VideoEditorConstants.maxDuration], or a 60s recording's minute.
  /// Their transitions are clamped to the room they have.
  ///
  /// [logClamps] off keeps transitions shrunk to fit out of the log, for
  /// callers that build many trial maps in one gesture.
  factory TransitionTimelineMap.fromClips(
    List<DivineVideoClip> clips, {
    Duration maxOutputDuration = VideoEditorConstants.maxDuration,
    bool logClamps = true,
  }) {
    final (transitions: clamped, :flashes) = _clampAndSpace(
      clips,
      maxOutputDuration,
      logClamps: logClamps,
    );
    var editorTotal = Duration.zero;
    for (final clip in clips) {
      editorTotal += clip.playbackDuration;
    }

    // The loop-restart overlap moves the first clip's head (1×blend) to the
    // loop point, which pulls every interior clip boundary earlier by that
    // amount on both the display axis and the export.
    final wrap = clips.isNotEmpty ? clamped[clips.last.id] : null;
    final wrapOverlap = wrap != null && _shortensTimeline(wrap.type)
        ? wrap.duration
        : Duration.zero;

    final blends = <_Blend>[];
    var boundary = Duration.zero;
    var removed = wrapOverlap;
    for (var i = 0; i < clips.length - 1; i++) {
      boundary += clips[i].playbackDuration;
      if (i == 0) boundary -= wrapOverlap;
      final transition = clamped[clips[i].id];
      if (transition == null || !_shortensTimeline(transition.type)) continue;
      final blend = transition.duration;
      blends.add(_Blend(editorStart: boundary - blend, blend: blend));
      removed += blend;
    }

    return TransitionTimelineMap._(
      blends,
      editorDuration: editorTotal,
      outputDuration: editorTotal - removed,
      maxOutputDuration: maxOutputDuration,
      flashes: List.unmodifiable(flashes),
    );
  }

  /// Length of the editor timeline — clips laid out at full length.
  final Duration editorDuration;

  /// Length of the rendered output — [editorDuration] minus every overlap
  /// blend, including the loop-restart wrap's. This is what the final export
  /// lasts.
  final Duration outputDuration;

  /// Where the export stops, longer footage cut off.
  final Duration maxOutputDuration;

  /// Where the posted video ends and starts over: [outputDuration], capped
  /// where the export stops at [maxOutputDuration]; on a map
  /// [throughAllClips], where the clips end.
  Duration get loopPoint => _stopsWhereExportStops
      ? _loopPoint(outputDuration, maxOutputDuration)
      : outputDuration;

  /// Where the exported video ends and starts over, also on a map
  /// [throughAllClips]: [outputDuration], capped at
  /// [maxOutputDuration].
  Duration get exportEnd => _loopPoint(outputDuration, maxOutputDuration);

  /// This map, looping where the clips end instead of where the export stops.
  ///
  /// The editor's player plays every clip, also past
  /// [maxOutputDuration], so effects previewed on it run there
  /// too, and the creator sees them over footage they have yet to trim. Its
  /// [flashes] stay the export's: a flash transition past that cap does not
  /// count.
  TransitionTimelineMap get throughAllClips => TransitionTimelineMap._(
    _blends,
    editorDuration: editorDuration,
    outputDuration: outputDuration,
    flashes: flashes,
    maxOutputDuration: maxOutputDuration,
    stopsWhereExportStops: false,
  );

  final bool _stopsWhereExportStops;

  /// Where flash transitions start to flash on the exported video, in order,
  /// after [clampTransitions] has spaced them; one past where the export
  /// loops never shows in it and is left out, also on a map
  /// [throughAllClips]. Flashing video effects count these too, so the
  /// exported video stays within three flashes a second.
  final List<Duration> flashes;

  final List<_Blend> _blends;

  @override
  bool operator ==(Object other) {
    if (other is! TransitionTimelineMap ||
        other.editorDuration != editorDuration ||
        other.outputDuration != outputDuration ||
        other._stopsWhereExportStops != _stopsWhereExportStops ||
        other.maxOutputDuration != maxOutputDuration ||
        other._blends.length != _blends.length ||
        !const ListEquality<Duration>().equals(other.flashes, flashes)) {
      return false;
    }
    for (var i = 0; i < _blends.length; i++) {
      if (other._blends[i] != _blends[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    editorDuration,
    outputDuration,
    _stopsWhereExportStops,
    maxOutputDuration,
    Object.hashAll(_blends),
    Object.hashAll(flashes),
  );

  /// Editor times at which the editor-to-output clock changes speed.
  ///
  /// Linear motions can be split here without changing their placement so
  /// interpolation remains linear within each affine piece of the clock.
  /// An overlap loop-restart wrap shifts interior clock boundaries earlier by
  /// `1×blend` along with the first clip's head.
  List<Duration> get clockBoundaries => {
    for (final blend in _blends) ...[
      blend.editorStart,
      blend.editorStart + blend.blend * 2,
    ],
  }.toList()..sort();

  /// Null-safe [editorToOutput]: maps [position] onto the output axis, or
  /// returns `null` when [position] is `null` (a layer/effect with no explicit
  /// time anchor — e.g. one that spans the whole video).
  Duration? editorToOutputOrNull(Duration? position) =>
      position == null ? null : editorToOutput(position);

  /// Maps an editor-axis [position] onto the output axis.
  Duration editorToOutput(Duration position) {
    var removed = Duration.zero;
    for (final b in _blends) {
      final blendEnd = b.editorStart + b.blend * 2;
      if (position >= blendEnd) {
        removed += b.blend;
      } else if (position > b.editorStart) {
        // Linear inside the 2×blend-wide region → removes half the offset.
        removed += Duration(
          microseconds: (position - b.editorStart).inMicroseconds ~/ 2,
        );
      }
    }
    final output = position - removed;
    return output.isNegative ? Duration.zero : output;
  }

  /// Inverse of [editorToOutput]: maps an output-axis [position] back to the
  /// editor axis. Inside a blend the editor advances at twice the output rate.
  Duration outputToEditor(Duration position) {
    if (position.isNegative) return Duration.zero;
    var removed = Duration.zero;
    for (final b in _blends) {
      final outBlendStart = b.editorStart - removed;
      final outBlendEnd = outBlendStart + b.blend;
      if (position >= outBlendEnd) {
        removed += b.blend;
      } else if (position > outBlendStart) {
        return b.editorStart + (position - outBlendStart) * 2;
      } else {
        return position + removed;
      }
    }
    return position + removed;
  }
}

/// The duration of the rendered output for [clips] — the sum of clip playback
/// lengths minus the blend each overlap transition removes (after the
/// no-overlap clamp), including the loop-restart wrap's. Dips don't shorten
/// the timeline, so they don't count.
///
/// This is what the final export lasts, which differs from the editor
/// timeline length (`ClipEditorState.totalDuration`, clips at full length)
/// whenever an overlap transition is used.
Duration renderedOutputDuration(List<DivineVideoClip> clips) =>
    TransitionTimelineMap.fromClips(clips).outputDuration;

/// Maps an editor-timeline [position] (clips at full length) onto the rendered
/// output timeline. Lets the header show where the playhead sits in the final
/// video, not the editor.
Duration editorToOutputPosition(
  List<DivineVideoClip> clips,
  Duration position,
) => TransitionTimelineMap.fromClips(clips).editorToOutput(position);

/// Inverse of [editorToOutputPosition]: maps an output-timeline [position] back
/// onto the editor axis. Lets the ruler place an output-time tick at the editor
/// pixel where the clips actually sit, so it stays aligned with the strip.
Duration outputToEditorPosition(
  List<DivineVideoClip> clips,
  Duration position,
) => TransitionTimelineMap.fromClips(clips).outputToEditor(position);
