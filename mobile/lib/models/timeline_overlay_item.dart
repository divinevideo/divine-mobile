// ABOUTME: Data model for overlay items (layers, filters, sounds) on the
// ABOUTME: video editor timeline. Each item has a time position, duration,
// ABOUTME: row assignment, and trim state.

import 'dart:typed_data';
import 'dart:ui' show BlendMode;

import 'package:equatable/equatable.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/sticker_group.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoSpeedRamp;

/// Whether [layer] is a draw layer that can take part in a merge.
///
/// See [PaintLayerMergeManager.isMergeable]: a censor layer, a layer scheduled
/// to a video-timeline window ([Layer.startTime] / [Layer.endTime]), or one
/// carrying enter/leave animations, keyframes, a shape mask or a blend mode
/// cannot be baked into a single static merged layer.
bool isMergeableDrawLayer(Layer? layer) =>
    layer is PaintLayer && PaintLayerMergeManager.isMergeable(layer);

/// Whether [layer] is a sticker that can take part in a combine.
///
/// The same rule as [isMergeableDrawLayer]: a layer with its own timeline
/// window, animations, keyframes, shape mask or blend mode cannot share one
/// with other stickers, and neither can an animated sticker, which would stop
/// moving. A sticker that is already a combination can be combined again.
bool isMergeableStickerLayer(Layer? layer) =>
    layer is WidgetLayer &&
    isStickerLayerMeta(layer.exportConfigs.meta ?? layer.meta) &&
    !isAnimatedStickerMeta(layer.exportConfigs.meta ?? layer.meta) &&
    _isStatic(layer);

bool _isStatic(Layer layer) =>
    layer.startTime == null &&
    layer.endTime == null &&
    layer.animations.isEmpty &&
    !layer.hasKeyframes &&
    layer.mask == null &&
    layer.blendMode == BlendMode.srcOver;

/// The kinds of layer the timeline's multi-select can combine. Only layers
/// of the same kind combine with each other.
enum LayerMergeKind {
  /// Draw layers, combined into one `PaintLayer`.
  drawing,

  /// Sticker layers, combined into one sticker `WidgetLayer`.
  sticker,
}

/// The [LayerMergeKind] [layer] can be combined as, or `null` when it cannot
/// be combined at all.
LayerMergeKind? layerMergeKindOf(Layer? layer) {
  if (isMergeableDrawLayer(layer)) return .drawing;
  if (isMergeableStickerLayer(layer)) return .sticker;
  return null;
}

/// The [LayerMergeKind] all of [layers] can be combined as together, or
/// `null` when one of them cannot be combined or they are of different kinds.
LayerMergeKind? sharedLayerMergeKind(Iterable<Layer> layers) {
  LayerMergeKind? shared;
  for (final layer in layers) {
    final kind = layerMergeKindOf(layer);
    if (kind == null || (shared != null && kind != shared)) return null;
    shared = kind;
  }
  return shared;
}

/// The type of overlay on the timeline.
enum TimelineOverlayType {
  /// Visual overlay: text, drawing, sticker, etc.
  layer,

  /// Filter effect applied to the video.
  filter,

  /// Tune adjustment (brightness, contrast, …) applied to the video.
  tune,

  /// Audio track added on top of the original video audio.
  sound,

  /// Caption cue (burned-in caption layer or CC overlay cue).
  captions,

  /// Video effect (glitch, VHS, old film, …) that distorts the picture.
  effect,
}

/// The audio source for a sound overlay item.
enum AudioSource {
  /// The original audio track extracted from the video clips.
  original,

  /// A custom audio track added by the user.
  custom,
}

/// An overlay item positioned on the video editor timeline.
///
/// Items live in typed strips (layer / filter / sound) and can be
/// repositioned in time (horizontal) and in z-order (vertical row).
///
/// For layers, lower [row] values render in front (higher z-index).
class TimelineOverlayItem extends Equatable {
  const TimelineOverlayItem({
    required this.id,
    required this.type,
    required this.startTime,
    required this.endTime,
    this.row = 0,
    this.label = '',
    this.layer,
    this.maxDuration,
    this.sourceDuration,
    this.startOffset = Duration.zero,
    this.waveformLeftChannel,
    this.waveformRightChannel,
    this.audioSource,
    this.fadeIn = Duration.zero,
    this.fadeOut = Duration.zero,
    this.playbackSpeed = 1,
    this.speedRamp,
    this.effectType,
    this.keyframeTimes = const [],
    this.maskKeyframeTimes = const [],
    this.effectOnBeat = false,
    this.runsToVideoEnd = false,
  });

  /// Unique identifier.
  final String id;

  /// Determines which strip this item belongs to.
  final TimelineOverlayType type;

  /// Where the item starts on the timeline.
  final Duration startTime;

  /// Where the item ends on the timeline.
  final Duration endTime;

  /// Row index within the strip. For layers, lower row = higher z-index
  /// (rendered in front).
  final int row;

  /// Human-readable label (e.g. "Blur", "Beat Drop", "Hello World").
  final String label;

  /// The original layer data.
  final Layer? layer;

  /// Maximum allowed duration for this item.
  ///
  /// When set (e.g. for sound items), trimming cannot extend
  /// the item beyond this duration — the item moves instead. Timeline time:
  /// for a sound at a [playbackSpeed] other than 1, the remaining audio
  /// after [startOffset] divided by that speed.
  final Duration? maxDuration;

  /// Full duration of the underlying audio source for sound items.
  ///
  /// `null` for non-sound items or when the source duration is unknown.
  /// Distinct from [maxDuration] (which is the remaining audio *after*
  /// [startOffset]); the waveform painter needs the full-source basis to map
  /// samples to time when [startOffset] is non-zero.
  final Duration? sourceDuration;

  /// Offset into the audio source where the visible segment begins.
  ///
  /// Advancing this — e.g. by left-trimming a sound item — scrolls the
  /// waveform so the trimmed-away head leaves the view, rather than the tail
  /// being clipped. [Duration.zero] for non-sound items.
  final Duration startOffset;

  /// Left audio waveform amplitude samples for sound items.
  final Float32List? waveformLeftChannel;

  /// Right audio waveform amplitude samples for sound items.
  final Float32List? waveformRightChannel;

  /// The audio source for sound overlay items.
  ///
  /// `null` for non-sound items.
  final AudioSource? audioSource;

  /// How long a sound item fades in from silence, or an effect item from
  /// nothing. [Duration.zero] for other items and for sounds and effects that
  /// start at full strength.
  final Duration fadeIn;

  /// How long a sound item fades out to silence, or an effect item to
  /// nothing. [Duration.zero] for other items and for sounds and effects that
  /// stop at full strength.
  final Duration fadeOut;

  /// How many seconds of its audio source a sound item plays per second of
  /// the timeline. [sourceDuration] and [startOffset] are audio-source time;
  /// [startTime], [endTime], [maxDuration] and the fades are timeline time.
  /// `1` for non-sound items.
  final double playbackSpeed;

  /// The speed curve a sound item plays along over its whole window, instead
  /// of [playbackSpeed]; `null` at a constant speed and for non-sound items.
  final VideoSpeedRamp? speedRamp;

  /// The constant speed that plays a sound item's window in the same time.
  double get averageSpeed => speedRamp?.averageSpeed ?? playbackSpeed;

  /// The look of an effect item, which its tile names in the user's language.
  ///
  /// `null` for non-effect items.
  final EditorEffectType? effectType;

  /// When a layer item's keyframes sit, measured from [startTime] and in
  /// order. Empty for any other item and a layer without keyframes.
  ///
  /// A snapshot rather than a read of [layer]: the editor changes a layer's
  /// keyframes in place while it is dragged on the canvas, and only a copy
  /// taken when the item is built tells the timeline that they changed. Times
  /// before 0 or past [duration] belong to keyframes outside the layer's own
  /// range, which still shape its motion but are not shown.
  final List<Duration> keyframeTimes;

  /// When the keyframes of a layer or effect item's shape mask sit, measured
  /// from [startTime] and in order, like [keyframeTimes]. Empty for any other
  /// item and one whose mask has none.
  final List<Duration> maskKeyframeTimes;

  /// Whether an effect item fires on the beat of the music, which its tile
  /// says next to the effect's name.
  final bool effectOnBeat;

  /// Whether a layer, filter, Adjust set or effect item has no end of its own
  /// in the editor and so runs to the end of the video, wherever that is.
  ///
  /// Its [endTime] is that end as it stood when the item was built. Moving or
  /// trimming the bar gives the editor's overlay an end of its own, so it
  /// clears this. Always `false` for sounds and captions.
  final bool runsToVideoEnd;

  /// Whether a sound or effect item fades in or out at all.
  bool get hasFade => fadeIn > Duration.zero || fadeOut > Duration.zero;

  /// Whether this is a clip detached onto the canvas, which carries a sound
  /// of its own.
  bool get isDetachedClip {
    final layer = this.layer;
    return type == TimelineOverlayType.layer &&
        layer != null &&
        DetachedClipLayerData.isDetachedClipLayer(layer);
  }

  /// How long a sound item's window lasts that plays [source] of its audio.
  Duration timelineSpanOf(Duration source) => source * (1 / averageSpeed);

  /// Start time in seconds for layout calculations.
  double get startTimeInSeconds => startTime.inMilliseconds / 1000.0;
  double get durationInSeconds => duration.inMilliseconds / 1000;

  Duration get duration => endTime - startTime;

  /// Whether the item shows at [time]: from [startTime] up to, but not at,
  /// [endTime].
  ///
  /// The editor preview and the export share this half-open rule, so a tool
  /// that needs the item on the canvas acts on a moment the posted video
  /// contains (#9786).
  bool showsAt(Duration time) => time >= startTime && time < endTime;

  /// The last moment the item still shows: [lastShownTimeResolution] before
  /// [endTime], or [startTime] for an item shorter than that.
  ///
  /// A playhead parked here keeps the item on the canvas, which one parked on
  /// [endTime] would not, as [showsAt] excludes it.
  Duration get lastShownTime {
    final last = endTime - lastShownTimeResolution;
    return last < startTime ? startTime : last;
  }

  /// The step the editor's playhead reports in, so the smallest distance it
  /// can sit before an item's [endTime].
  static const lastShownTimeResolution = Duration(milliseconds: 1);

  TimelineOverlayItem copyWith({
    String? id,
    TimelineOverlayType? type,
    Duration? startTime,
    Duration? endTime,
    int? row,
    String? label,
    Layer? layer,
    Duration? maxDuration,
    Duration? sourceDuration,
    Duration? startOffset,
    Float32List? waveformLeftChannel,
    Float32List? waveformRightChannel,
    AudioSource? audioSource,
    Duration? fadeIn,
    Duration? fadeOut,
    double? playbackSpeed,
    VideoSpeedRamp? speedRamp,
    EditorEffectType? effectType,
    List<Duration>? keyframeTimes,
    List<Duration>? maskKeyframeTimes,
    bool? effectOnBeat,
    bool? runsToVideoEnd,
  }) {
    return TimelineOverlayItem(
      id: id ?? this.id,
      type: type ?? this.type,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      row: row ?? this.row,
      label: label ?? this.label,
      layer: layer ?? this.layer,
      maxDuration: maxDuration ?? this.maxDuration,
      sourceDuration: sourceDuration ?? this.sourceDuration,
      startOffset: startOffset ?? this.startOffset,
      waveformLeftChannel: waveformLeftChannel ?? this.waveformLeftChannel,
      waveformRightChannel: waveformRightChannel ?? this.waveformRightChannel,
      audioSource: audioSource ?? this.audioSource,
      fadeIn: fadeIn ?? this.fadeIn,
      fadeOut: fadeOut ?? this.fadeOut,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      speedRamp: speedRamp ?? this.speedRamp,
      effectType: effectType ?? this.effectType,
      keyframeTimes: keyframeTimes ?? this.keyframeTimes,
      maskKeyframeTimes: maskKeyframeTimes ?? this.maskKeyframeTimes,
      effectOnBeat: effectOnBeat ?? this.effectOnBeat,
      runsToVideoEnd: runsToVideoEnd ?? this.runsToVideoEnd,
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    startTime,
    endTime,
    row,
    label,
    layer,
    maxDuration,
    sourceDuration,
    startOffset,
    waveformLeftChannel,
    waveformRightChannel,
    audioSource,
    fadeIn,
    fadeOut,
    playbackSpeed,
    speedRamp,
    effectType,
    keyframeTimes,
    maskKeyframeTimes,
    effectOnBeat,
    runsToVideoEnd,
  ];
}
