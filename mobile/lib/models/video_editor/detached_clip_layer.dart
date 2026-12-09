// ABOUTME: Metadata identifying a WidgetLayer as a clip detached from the
// ABOUTME: timeline, so the canvas and the renderer can treat it as video

import 'dart:convert';

import 'package:collection/collection.dart' show DeepCollectionEquality;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/utils/json_tree_rewrite.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:pro_image_editor/pro_image_editor.dart';

/// Marks a [WidgetLayer]'s export meta as a clip that was detached from the
/// timeline.
///
/// Stickers use the same `meta` channel, so the two are told apart by this key
/// rather than by widget type: after a draft round-trip the widget is rebuilt
/// from `meta` alone, and by then the original widget is long gone.
const String detachedClipLayerKind = 'divine.detachedClip';

/// Key under which [detachedClipLayerKind] is written.
const String detachedClipLayerKindKey = 'kind';

/// Key under which the serialized [DivineVideoClip] is written.
const String detachedClipLayerClipKey = 'clip';

/// Key under which the clip's playback length is written, in microseconds.
const String detachedClipLayerDurationKey = 'playbackDurationUs';

/// Key under which the id of the layer carrying the clip is written.
///
/// The canvas widget is handed nothing but this map, so without it there is no
/// way back to the layer — and it needs the layer's time window to know when to
/// play and where in the clip to be.
const String detachedClipLayerIdKey = 'layerId';

/// Key under which the layer's start inside the clip is written, in
/// microseconds of playback time.
///
/// Zero for a freshly detached clip and for a duplicate, which shows the same
/// stretch of footage. Splitting is what makes it non-zero: the tail half
/// starts where the head stopped, and without this it would rewind to the
/// clip's first frame at its own start.
const String detachedClipLayerSourceOffsetKey = 'sourceOffsetUs';

/// Key under which the layer's green-screen settings are written, as
/// [ClipChromaKey.toJson]. Absent when the layer carries no key.
///
/// Unlike a timeline clip's key, this one is never baked into a file. The
/// export composites a detached clip as a `VideoLayer` over the finished
/// track, and a key on that layer makes the removed area genuinely see-through
/// — which a single H.264 track cannot do, and which is the reason to detach a
/// green-screen clip in the first place. So the settings stay live: the canvas
/// applies them through the preview shader and the export through the
/// composition, and both read the same values from here.
const String detachedClipLayerChromaKeyKey = 'chromaKey';

/// Key under which the layer's opacity is written, from 0 (invisible) to 1.
/// Absent when the layer is fully opaque, which is what every layer written
/// before opacity existed means.
///
/// Like the green screen, a setting rather than a re-render: the export hands
/// it to the clip's `VideoLayer`, which fades the clip over whatever is
/// underneath, and the canvas fades its preview by the same amount.
const String detachedClipLayerOpacityKey = 'opacity';

/// Key under which the id of the placeholder clip that took the detached
/// clip's slot is written. Absent when the gap was closed instead.
///
/// Putting the clip back needs it: the slot is only a clip with a generated
/// id, and nothing else ties it to the layer that left it.
const String detachedClipLayerPlaceholderIdKey = 'placeholderClipId';

/// Key under which the green screen the clip had baked into its file when it
/// was detached is written, as [DetachedClipBakedChromaKey.toJson]. Absent
/// when the clip carried no baked key or kept it in its file, and once a crop
/// replaced the footage it was baked from — see
/// [DetachedClipLayerData.withClip].
const String detachedClipLayerBakedChromaKeyKey = 'bakedChromaKey';

/// The key [DetachedClipBakedChromaKey.signsAsEdit] is serialized under,
/// which an imported draft drops.
const String detachedClipBakedChromaKeySignsAsEditKey = 'signsAsEdit';

/// Key under which the timeline clip the layer follows is written, as
/// [DetachedClipAnchor.toJson]. Absent for a layer that keeps its own place.
const String detachedClipLayerAnchorKey = 'followsClip';

/// The timeline clip a layer moves with, and the time window following it
/// last gave the layer.
///
/// A dual-camera take's picture-in-picture belongs to the clip it was filmed
/// with: when that clip moves along the timeline, is trimmed or plays at
/// another speed, the layer follows, so the two cameras stay together. A
/// layer the creator moved or trimmed on its own no longer sits in [start] to
/// [end], and is left where it was put.
class DetachedClipAnchor {
  const DetachedClipAnchor({
    required this.clipId,
    required this.start,
    required this.end,
  });

  /// Id of the timeline clip the layer follows.
  final String clipId;

  /// Where following last started the layer on the timeline.
  final Duration start;

  /// Where following last ended the layer on the timeline.
  final Duration end;

  Map<String, dynamic> toJson() => {
    'clipId': clipId,
    'startUs': start.inMicroseconds,
    'endUs': end.inMicroseconds,
  };

  /// Reads an anchor written by [toJson], or returns `null` for anything
  /// else: a layer whose anchor cannot be read just keeps its place.
  static DetachedClipAnchor? fromJson(Object? json) {
    if (json is! Map) return null;
    final clipId = json['clipId'];
    final start = json['startUs'];
    final end = json['endUs'];
    if (clipId is! String || start is! int || end is! int) return null;
    return DetachedClipAnchor(
      clipId: clipId,
      start: Duration(microseconds: start),
      end: Duration(microseconds: end),
    );
  }
}

/// The green screen a timeline clip had baked into its file when it was
/// detached, kept so putting the clip back can restore it.
///
/// Detaching takes a baked key off the file: the layer plays the footage the
/// key was applied to and applies the same key live. A transparent key then
/// shows the track where the bake left black, a colour or image fill still
/// shows the fill, and a later change to the key starts from the clean
/// footage instead of keying a fill already blended into the edges. A
/// timeline clip can only carry a key baked in, so the way back swaps the
/// baked file in again instead of rendering it a second time.
class DetachedClipBakedChromaKey {
  const DetachedClipBakedChromaKey({
    required this.videoPath,
    required this.sourcePath,
    required this.chromaKey,
    this.thumbnailPath,
    this.signsAsEdit = false,
  });

  /// The clip's file with the key baked in.
  final String videoPath;

  /// The footage the key was baked from, which is the file the layer plays.
  ///
  /// The baked file only matches the layer while the layer still plays this
  /// file; a crop on the canvas renders a new one.
  final String sourcePath;

  /// The settings the key was baked with.
  final ClipChromaKey chromaKey;

  /// The poster the keyed clip showed, which a key baked right after the take
  /// moved onto the keyed footage.
  final String? thumbnailPath;

  /// Whether the clip signed the baked file as an edit of [sourcePath] and
  /// the key's backdrop, so putting it back can sign it that way again.
  ///
  /// Only this device can know that. A received draft drops the flag, and a
  /// received clip then signs the baked file as footage of its own.
  final bool signsAsEdit;

  /// Every file putting the clip back needs, including the footage the layer
  /// plays.
  Iterable<String?> get ownedFilePaths => [
    videoPath,
    sourcePath,
    thumbnailPath,
    chromaKey.backgroundImagePath,
  ];

  /// Serializes the record with file paths as basenames, like
  /// [DivineVideoClip.toJson], so it survives an iOS container-path change.
  Map<String, dynamic> toJson() => {
    'video': p.basename(videoPath),
    'source': p.basename(sourcePath),
    'chromaKey': chromaKey.toJson(),
    if (thumbnailPath case final path?) 'thumbnail': p.basename(path),
    if (signsAsEdit) detachedClipBakedChromaKeySignsAsEditKey: true,
  };

  /// Rebuilds the record from [json], re-anchoring its file paths under
  /// [documentsPath], or returns `null` when it cannot be read.
  ///
  /// An unreadable record only costs the way back its key, so it is dropped
  /// rather than taking the layer down with it.
  static DetachedClipBakedChromaKey? fromJson(
    Object? json,
    String documentsPath, {
    bool useOriginalPath = false,
  }) {
    if (json is! Map) return null;
    final video = json['video'];
    final source = json['source'];
    final key = json['chromaKey'];
    final thumbnail = json['thumbnail'];
    if (video is! String || source is! String || key is! Map) return null;
    try {
      return DetachedClipBakedChromaKey(
        videoPath: resolvePath(
          video,
          documentsPath,
          useOriginalPath: useOriginalPath,
        )!,
        sourcePath: resolvePath(
          source,
          documentsPath,
          useOriginalPath: useOriginalPath,
        )!,
        chromaKey: ClipChromaKey.fromJson(
          Map<String, dynamic>.from(key),
          documentsPath,
          useOriginalPath: useOriginalPath,
        ),
        thumbnailPath: resolvePath(
          thumbnail is String ? thumbnail : null,
          documentsPath,
          useOriginalPath: useOriginalPath,
        ),
        signsAsEdit: json[detachedClipBakedChromaKeySignsAsEditKey] == true,
      );
    } catch (_) {
      // A malformed key payload is dropped for the reason given above.
      return null;
    }
  }
}

/// A clip lifted out of the timeline and turned into a freely placeable layer
/// on the editor canvas.
///
/// The whole [DivineVideoClip] travels in the layer's meta rather than just an
/// id: once detached, the clip is no longer in [ClipEditorState.clips], so
/// there is nothing left to look the id up in. Carrying the clip also keeps
/// trim, volume and speed with it, which both the canvas preview and the
/// export composition need.
class DetachedClipLayerData {
  const DetachedClipLayerData({
    required this.clip,
    required this.layerId,
    this.sourceOffset = Duration.zero,
    this.chromaKey,
    this.opacity = 1,
    this.placeholderClipId,
    this.bakedChromaKey,
  });

  /// The detached clip.
  final DivineVideoClip clip;

  /// Id of the layer this clip was placed on.
  final String layerId;

  /// Where this layer starts inside the clip, in playback time.
  final Duration sourceOffset;

  /// The green screen applied to this layer live, or `null` for none.
  ///
  /// Separate from [DivineVideoClip.chromaKey] on purpose: that one records a
  /// key already burned into the clip's file, while this one is applied on top
  /// of whatever the file holds — see [detachedClipLayerChromaKeyKey].
  final ClipChromaKey? chromaKey;

  /// How opaque the layer is, from 0 to 1 — see [detachedClipLayerOpacityKey].
  final double opacity;

  /// Id of the placeholder clip holding the slot this clip left, or `null`
  /// when the gap was closed — see [detachedClipLayerPlaceholderIdKey].
  final String? placeholderClipId;

  /// The key the clip had baked into its file before it was detached, which
  /// the layer started out applying live as [chromaKey]; `null` when it had
  /// none, kept it, or a crop replaced the footage it was baked from.
  final DetachedClipBakedChromaKey? bakedChromaKey;

  /// Serializes to the map stored in `WidgetLayer.exportConfigs.meta`.
  ///
  /// Paths inside are basenames — [DivineVideoClip.toJson]'s contract — so the
  /// map survives an iOS container-path change like every other persisted clip.
  Map<String, dynamic> toMeta() => {
    detachedClipLayerKindKey: detachedClipLayerKind,
    detachedClipLayerClipKey: clip.toJson(),
    detachedClipLayerDurationKey: clip.playbackDuration.inMicroseconds,
    detachedClipLayerIdKey: layerId,
    detachedClipLayerSourceOffsetKey: sourceOffset.inMicroseconds,
    if (chromaKey case final key?) detachedClipLayerChromaKeyKey: key.toJson(),
    if (opacity < 1) detachedClipLayerOpacityKey: opacity,
    detachedClipLayerPlaceholderIdKey: ?placeholderClipId,
    if (bakedChromaKey case final baked?)
      detachedClipLayerBakedChromaKeyKey: baked.toJson(),
  };

  /// Whether [meta] describes a detached clip rather than a sticker.
  static bool isDetachedClipMeta(Map<String, dynamic>? meta) =>
      meta != null && meta[detachedClipLayerKindKey] == detachedClipLayerKind;

  /// Rebuilds the data from [meta], resolving clip file paths against
  /// [documentsPath].
  ///
  /// Returns `null` when [meta] is not a detached clip or its clip payload is
  /// unreadable. A corrupt layer resolving to `null` renders as nothing rather
  /// than taking down the whole editor import, which is the same tolerance
  /// [videoEditorStickerWidgetLoader] applies to a sticker with no meta.
  static DetachedClipLayerData? fromMeta(
    Map<String, dynamic>? meta,
    String documentsPath, {
    bool useOriginalPath = false,
  }) {
    if (!isDetachedClipMeta(meta)) return null;
    final raw = meta![detachedClipLayerClipKey];
    if (raw is! Map) return null;
    try {
      return DetachedClipLayerData(
        clip: DivineVideoClip.fromJson(
          Map<String, dynamic>.from(raw),
          documentsPath,
          useOriginalPath: useOriginalPath,
        ),
        layerId: meta[detachedClipLayerIdKey] as String? ?? '',
        sourceOffset: sourceOffsetOf(meta) ?? Duration.zero,
        chromaKey: chromaKeyOf(
          meta,
          documentsPath,
          useOriginalPath: useOriginalPath,
        ),
        opacity: opacityOf(meta),
        placeholderClipId: placeholderClipIdOf(meta),
        bakedChromaKey: DetachedClipBakedChromaKey.fromJson(
          meta[detachedClipLayerBakedChromaKeyKey],
          documentsPath,
          useOriginalPath: useOriginalPath,
        ),
      );
    } on FormatException {
      return null;
    }
  }

  /// Whether [meta] is a detached clip carrying a live green screen.
  ///
  /// Reads the map alone, so the timeline's action bar can highlight the
  /// action without resolving a documents path.
  static bool hasChromaKey(Map<String, dynamic>? meta) =>
      isDetachedClipMeta(meta) && meta![detachedClipLayerChromaKeyKey] is Map;

  /// The live green screen [meta] carries, with its background image path
  /// resolved against [documentsPath], or `null` when there is none.
  ///
  /// A key that cannot be read is treated as no key: the layer then plays
  /// unkeyed rather than taking the whole layer down with it, the same
  /// tolerance [fromMeta] applies to the clip payload.
  static ClipChromaKey? chromaKeyOf(
    Map<String, dynamic>? meta,
    String documentsPath, {
    bool useOriginalPath = false,
  }) {
    if (!isDetachedClipMeta(meta)) return null;
    final raw = meta![detachedClipLayerChromaKeyKey];
    if (raw is! Map) return null;
    try {
      return ClipChromaKey.fromJson(
        Map<String, dynamic>.from(raw),
        documentsPath,
        useOriginalPath: useOriginalPath,
      );
    } catch (_) {
      // A malformed key payload (a wrong type, an out-of-range tolerance) is
      // dropped rather than rethrown, for the reason given above.
      return null;
    }
  }

  /// [meta] with its live green screen replaced by [chromaKey], or removed
  /// when that is `null`.
  ///
  /// Edits the map rather than rebuilding through [fromMeta], so the clip
  /// payload travels across untouched and no documents path is needed.
  static Map<String, dynamic>? withChromaKey(
    Map<String, dynamic>? meta,
    ClipChromaKey? chromaKey,
  ) {
    if (!isDetachedClipMeta(meta)) return null;
    final copy = {...meta!}..remove(detachedClipLayerChromaKeyKey);
    if (chromaKey != null) {
      copy[detachedClipLayerChromaKeyKey] = chromaKey.toJson();
    }
    return copy;
  }

  /// How opaque the layer [meta] describes is, from 0 to 1.
  ///
  /// Reads the map alone, so the canvas can fade the layer in the frame it is
  /// mounted in. Anything that is not a number reads as fully opaque — the
  /// value layers had before opacity existed — and anything outside 0 to 1 is
  /// clamped, since the export rejects it.
  static double opacityOf(Map<String, dynamic>? meta) {
    if (!isDetachedClipMeta(meta)) return 1;
    final raw = meta![detachedClipLayerOpacityKey];
    if (raw is! num || raw.isNaN) return 1;
    return raw.clamp(0, 1).toDouble();
  }

  /// [meta] with its opacity set to [opacity], which is clamped to 0 to 1.
  ///
  /// A fully opaque layer drops the key rather than storing 1, so the meta
  /// reads exactly like a layer that was never faded.
  static Map<String, dynamic>? withOpacity(
    Map<String, dynamic>? meta,
    double opacity,
  ) {
    if (!isDetachedClipMeta(meta)) return null;
    final value = opacity.clamp(0.0, 1.0);
    final copy = {...meta!}..remove(detachedClipLayerOpacityKey);
    if (value < 1) copy[detachedClipLayerOpacityKey] = value;
    return copy;
  }

  /// The timeline clip the layer [meta] describes follows, or `null` for a
  /// layer that keeps its own place.
  static DetachedClipAnchor? anchorOf(Map<String, dynamic>? meta) {
    if (!isDetachedClipMeta(meta)) return null;
    return DetachedClipAnchor.fromJson(meta![detachedClipLayerAnchorKey]);
  }

  /// [meta] following [anchor], or keeping its own place when that is
  /// `null`.
  static Map<String, dynamic>? withAnchor(
    Map<String, dynamic>? meta,
    DetachedClipAnchor? anchor,
  ) {
    if (!isDetachedClipMeta(meta)) return null;
    final copy = {...meta!}..remove(detachedClipLayerAnchorKey);
    if (anchor != null) copy[detachedClipLayerAnchorKey] = anchor.toJson();
    return copy;
  }

  /// Keys of [DivineVideoClip.toJson] that say which stretch of its file a
  /// clip plays and how fast.
  static const _clipTimingKeys = [
    'trimStartMs',
    'trimStartUs',
    'trimEndMs',
    'trimEndUs',
    'playbackSpeed',
    'speedRamp',
  ];

  /// [meta] with its clip playing the stretch [timing] plays, at its speed.
  ///
  /// Only the trims and the speed are taken from [timing]; the rest of the
  /// serialized clip, such as the file a crop rendered, stays as it was.
  static Map<String, dynamic>? withClipTiming(
    Map<String, dynamic>? meta,
    DivineVideoClip timing,
  ) {
    if (!isDetachedClipMeta(meta)) return null;
    final clip = meta![detachedClipLayerClipKey];
    if (clip is! Map) return null;
    final source = timing.toJson();
    final patched = Map<String, dynamic>.from(clip);
    for (final key in _clipTimingKeys) {
      if (source[key] case final value?) {
        patched[key] = value;
      } else {
        patched.remove(key);
      }
    }
    return {
      ...meta,
      detachedClipLayerClipKey: patched,
      detachedClipLayerDurationKey: timing.playbackDuration.inMicroseconds,
    };
  }

  /// Key under which [DivineVideoClip.toJson] writes the clip's volume.
  static const String _clipVolumeKey = 'volume';

  /// How loud the clip on the layer [meta] describes plays, from 0 (muted) to
  /// [VideoEditorConstants.volumeMax].
  ///
  /// The volume is the detached clip's own, carried in its serialized clip,
  /// which is what the canvas player and the export both play it at. Reads the
  /// map alone, so the action bar can show a muted clip without resolving a
  /// documents path. Anything that is not a number reads as full volume, the
  /// clip default.
  static double volumeOf(Map<String, dynamic>? meta) {
    if (!isDetachedClipMeta(meta)) return 1;
    final clip = meta![detachedClipLayerClipKey];
    if (clip is! Map) return 1;
    final raw = clip[_clipVolumeKey];
    if (raw is! num || raw.isNaN) return 1;
    return raw.clamp(0, VideoEditorConstants.volumeMax).toDouble();
  }

  /// [meta] with its clip's volume set to [volume], clamped to 0 to
  /// [VideoEditorConstants.volumeMax].
  ///
  /// Edits the serialized clip in place of rebuilding it, so the payload
  /// travels across untouched and no documents path is needed.
  static Map<String, dynamic>? withVolume(
    Map<String, dynamic>? meta,
    double volume,
  ) {
    if (!isDetachedClipMeta(meta)) return null;
    final clip = meta![detachedClipLayerClipKey];
    if (clip is! Map) return null;
    return {
      ...meta,
      detachedClipLayerClipKey: {
        ...Map<String, dynamic>.from(clip),
        _clipVolumeKey: volume.clamp(0.0, VideoEditorConstants.volumeMax),
      },
    };
  }

  /// [meta] carrying [clip] in place of the clip it had.
  ///
  /// For a re-render that swaps the footage — a crop — but leaves the layer
  /// itself alone: its id, where it starts inside the clip and its green
  /// screen all stay as they were. Rebuilding the meta from the clip alone
  /// would silently reset a split tail to the clip's first frame and drop the
  /// key the user set.
  ///
  /// The baked key the clip was detached with goes, though: it was baked from
  /// the footage this replaces, so putting the clip back could not use it.
  static Map<String, dynamic>? withClip(
    Map<String, dynamic>? meta,
    DivineVideoClip clip,
  ) {
    if (!isDetachedClipMeta(meta)) return null;
    return {
      ...meta!,
      detachedClipLayerClipKey: clip.toJson(),
      detachedClipLayerDurationKey: clip.playbackDuration.inMicroseconds,
    }..remove(detachedClipLayerBakedChromaKeyKey);
  }

  /// How long the clip plays, read straight from [meta].
  ///
  /// A detached clip is off the timeline and has no trim handles any more, so
  /// its length is fixed the moment it is detached — which is why the value is
  /// written into the meta rather than recomputed. Reading it needs no
  /// documents path, so the timeline can cap the layer's bar at the clip's real
  /// length without resolving files.
  ///
  /// Returns `null` when [meta] is not a detached clip or predates the key.
  static Duration? playbackDurationOf(Map<String, dynamic>? meta) {
    if (!isDetachedClipMeta(meta)) return null;
    final raw = meta![detachedClipLayerDurationKey];
    return raw is int && raw > 0 ? Duration(microseconds: raw) : null;
  }

  /// Where the layer starts inside the clip, or `null` when [meta] is not a
  /// detached clip. Absent (a layer written before splitting existed) reads as
  /// zero, which is what an unsplit layer means.
  static Duration? sourceOffsetOf(Map<String, dynamic>? meta) {
    if (!isDetachedClipMeta(meta)) return null;
    final raw = meta![detachedClipLayerSourceOffsetKey];
    return raw is int && raw > 0 ? Duration(microseconds: raw) : Duration.zero;
  }

  /// How much of the clip is still ahead of this layer's start.
  ///
  /// What the timeline caps the bar at: the head of a split has the whole clip
  /// behind it but only plays up to the cut, and the tail has only what is
  /// left. Stretching either past that would promise frames the file does not
  /// have there.
  static Duration? remainingPlaybackOf(Map<String, dynamic>? meta) {
    final total = playbackDurationOf(meta);
    if (total == null) return null;
    final offset = sourceOffsetOf(meta) ?? Duration.zero;
    final remaining = total - offset;
    return remaining > Duration.zero ? remaining : Duration.zero;
  }

  /// [meta] re-pointed at a new layer, for a copy of a detached clip.
  ///
  /// A copied `WidgetLayer` gets a fresh `Layer.id` but carries its meta
  /// verbatim, so without this the copy still names the *original* layer — and
  /// then reads the original's window off the timeline while the export uses
  /// its own. The two agree only while the copy sits at the same time as the
  /// original, which is exactly where a duplicate starts and why the mismatch
  /// only surfaces once it is moved.
  ///
  /// Edits the map rather than rebuilding through [fromMeta]: the clip payload
  /// is opaque here and needs no documents path to be carried across.
  static Map<String, dynamic>? rebase(
    Map<String, dynamic>? meta, {
    required String layerId,
    Duration? sourceOffset,
  }) {
    if (!isDetachedClipMeta(meta)) return null;
    return {
      ...meta!,
      detachedClipLayerIdKey: layerId,
      if (sourceOffset != null)
        detachedClipLayerSourceOffsetKey: sourceOffset.inMicroseconds,
    };
  }

  /// The id of the layer [meta] belongs to, or `null` when it predates the key.
  static String? layerIdOf(Map<String, dynamic>? meta) {
    if (!isDetachedClipMeta(meta)) return null;
    final id = meta![detachedClipLayerIdKey];
    return id is String && id.isNotEmpty ? id : null;
  }

  /// The id of the placeholder holding this clip's slot, or `null` when the
  /// gap was closed or the layer predates the key.
  static String? placeholderClipIdOf(Map<String, dynamic>? meta) {
    if (!isDetachedClipMeta(meta)) return null;
    final id = meta![detachedClipLayerPlaceholderIdKey];
    return id is String && id.isNotEmpty ? id : null;
  }

  /// Whether [layer] is a detached clip.
  static bool isDetachedClipLayer(Layer layer) =>
      layer is WidgetLayer &&
      isDetachedClipMeta(layer.exportConfigs.meta ?? layer.meta);

  /// The meta a detached-clip [layer] carries, from whichever of the two meta
  /// slots holds it.
  ///
  /// `exportConfigs.meta` is what a re-imported layer comes back with (it is
  /// the slot `WidgetLayer.fromMap` hands to the widget loader); `Layer.meta`
  /// is what the live layer was built with. Both are written on creation, so
  /// reading either works — but only checking one would miss half the
  /// lifecycle.
  static Map<String, dynamic>? metaOf(Layer layer) {
    if (layer is! WidgetLayer) return null;
    final exported = layer.exportConfigs.meta;
    if (isDetachedClipMeta(exported)) return exported;
    final own = layer.meta;
    return isDetachedClipMeta(own) ? own : null;
  }

  /// The detached video that [layer] composites into a render, or `null`
  /// when it is an ordinary layer or has no readable video. Keep metadata
  /// consumers on the same classification as the composition pass: a still
  /// used as a rescued poster does not contribute flashing video frames.
  static DetachedClipLayerData? videoOf(Layer layer, String documentsPath) {
    final data = fromMeta(metaOf(layer), documentsPath);
    return data?.clip.video == null ? null : data;
  }

  /// Every file owned by a detached clip anywhere in serialized editor state.
  ///
  /// The whole history is walked, not only its active position: undo and redo
  /// entries are durable draft state and their media must survive cleanup too.
  static Set<String> ownedFilePathsInHistory(
    Map<String, dynamic> history,
    String documentsPath,
  ) {
    final paths = <String>{};

    void visit(Object? value) {
      if (value is Map) {
        final map = Map<String, dynamic>.from(value);
        if (isDetachedClipMeta(map)) {
          try {
            final data = fromMeta(map, documentsPath);
            if (data != null) {
              paths.addAll(
                [
                  ...data.clip.ownedFilePaths,
                  // The layer's own key can point at a backdrop photo that no
                  // clip references — it belongs to the layer, not the clip.
                  data.chromaKey?.backgroundImagePath,
                  // Kept so putting the clip back restores its baked key.
                  ...?data.bakedChromaKey?.ownedFilePaths,
                ].whereType<String>().where((path) => path.isNotEmpty),
              );
            }
          } on Object {
            // A corrupt history entry must not prevent the rest of the draft
            // from saving or its other valid assets from being protected.
          }
        }
        map.values.forEach(visit);
      } else if (value is Iterable) {
        value.forEach(visit);
      }
    }

    visit(history);
    return paths;
  }

  /// Every distinct detached clip anywhere in serialized editor state, in
  /// the order the history first names it.
  ///
  /// Walks the whole history like [ownedFilePathsInHistory]: an undone layer
  /// is still durable draft state that putting it back would show. Only
  /// identical clips are named once: two that play the same file can still
  /// differ in what they show, such as a dual-camera take's second camera.
  static List<DivineVideoClip> clipsInHistory(
    Map<String, dynamic> history,
    String documentsPath,
  ) {
    final clips = <Object, DivineVideoClip>{};

    void visit(Object? value) {
      if (value is Map) {
        final map = Map<String, dynamic>.from(value);
        if (isDetachedClipMeta(map)) {
          try {
            final clip = fromMeta(map, documentsPath)?.clip;
            if (clip != null) {
              clips.putIfAbsent(_distinctKeyOf(clip), () => clip);
            }
          } on Object {
            // A corrupt history entry renders as nothing in the editor, so it
            // names no clip here either.
          }
        }
        map.values.forEach(visit);
      } else if (value is Iterable) {
        value.forEach(visit);
      }
    }

    visit(history);
    return clips.values.toList();
  }

  /// A key equal only for identical clips, or one no other clip shares when
  /// [clip] cannot be serialized.
  static Object _distinctKeyOf(DivineVideoClip clip) {
    try {
      return jsonEncode(clip.toJson());
    } on Object {
      return Object();
    }
  }

  /// Key under which a layer's interaction policy is serialized.
  static const String _layerInteractionKey = 'interaction';

  /// Key under which the rotate permission is serialized.
  static const String _enableRotateKey = 'enableRotate';

  /// Re-enables rotation on every detached clip in serialized editor state.
  ///
  /// Detaching used to build its layer with `enableRotate: false`, because
  /// `SegmentTransform` carried no angle and a turned layer would have looked
  /// right in the editor and landed upright in the file. That is fixed, and
  /// new layers are built rotatable — but the flag is *persisted*: a draft
  /// stores each layer's full map, interaction included, once under
  /// `references`, and every history entry is rebuilt from it on import. So
  /// every draft saved under the old behaviour carries the restriction forever
  /// and its clips stay stuck no matter how many times the app is updated.
  ///
  /// So the policy is re-applied on the way in rather than trusted from the
  /// draft. Only [detachedClipLayerKind] layers are touched, and only the
  /// rotate flag: anything else a layer stored stays exactly as it was.
  ///
  /// The whole tree is walked, not just the active entry, or undo would step
  /// back onto a layer that cannot be turned again.
  ///
  /// Never mutates [history]; returns it unchanged when there is nothing to
  /// lift, which is every draft once it has been saved under this build.
  static Map<String, dynamic> withRotatableDetachedClips(
    Map<String, dynamic> history,
  ) {
    // Long-form keys only: `exportStateHistory` writes drafts with
    // `enableMinify: false`, so a minified interaction map cannot reach here.
    final rewritten = rewriteJsonMaps(history, (map) {
      if (!_isDetachedClipLayerMap(Map<String, dynamic>.from(map))) {
        return null;
      }
      final interaction = map[_layerInteractionKey];
      // An absent policy already means "everything allowed", so writing one
      // would invent a restriction rather than lift one.
      if (interaction is! Map || interaction[_enableRotateKey] == true) {
        return null;
      }
      return Map<String, dynamic>.from(map)
        ..[_layerInteractionKey] = <String, dynamic>{
          ...Map<String, dynamic>.from(interaction),
          _enableRotateKey: true,
        };
    });
    return rewritten! as Map<String, dynamic>;
  }

  /// Brings every detached clip's `exportConfigs.meta` in serialized editor
  /// state up to date with its `Layer.meta`.
  ///
  /// Before pro_image_editor 14.11.1 a history entry stored a widget layer as
  /// a diff that never carried `exportConfigs`, so on import every entry kept
  /// the export meta of the layer's first entry — from before a green screen,
  /// an opacity or a crop was applied. The diff did carry `Layer.meta`, and
  /// every edit writes the same map into both slots, so the newer `Layer.meta`
  /// is what the export meta should be. Without this, such a draft reopens
  /// with each detached clip back in its first state: the widget loader and
  /// [metaOf] both read the export meta.
  ///
  /// Walks the history the way `ImportStateHistory` does, merging each diff
  /// over the layer's previous state from `references` on, and writes the
  /// corrected export configs into the diff where the two slots part.
  ///
  /// Never mutates [history]; returns it unchanged when both slots agree,
  /// which is every draft saved with the fixed package.
  static Map<String, dynamic> withRestoredDetachedClipExportMeta(
    Map<String, dynamic> history,
  ) {
    // Long-form keys only, as in [withRotatableDetachedClips].
    if (history[_minifiedHistoryKey] == true) return history;
    final entries = history[_historyEntriesKey];
    if (entries is! List) return history;

    final previousState = <String, Map<String, dynamic>>{};
    final references = _asMap(history[_historyReferencesKey]);
    references?.forEach((id, layer) {
      if (_asMap(layer) case final map?) previousState[id] = map;
    });

    List<Object?>? rewrittenEntries;
    for (var i = 0; i < entries.length; i++) {
      final entry = _asMap(entries[i]);
      final layers = entry?[_historyLayersKey];
      if (entry == null || layers is! List) continue;

      List<Object?>? rewrittenLayers;
      for (var j = 0; j < layers.length; j++) {
        final diff = _asMap(layers[j]);
        final id = diff?[_layerIdKey];
        if (diff == null || id is! String) continue;

        final state = {...?previousState[id], ...diff};
        final meta = _asMap(state[_layerMetaKey]);
        final exportConfigs = _asMap(state[_exportConfigsKey]);
        final exportMeta = _asMap(exportConfigs?[_layerMetaKey]);
        if (exportConfigs != null &&
            isDetachedClipMeta(meta) &&
            isDetachedClipMeta(exportMeta) &&
            !const DeepCollectionEquality().equals(meta, exportMeta)) {
          final restored = {...exportConfigs, _layerMetaKey: meta};
          state[_exportConfigsKey] = restored;
          (rewrittenLayers ??= List<Object?>.of(layers))[j] = {
            ...diff,
            _exportConfigsKey: restored,
          };
        }
        previousState[id] = state;
      }

      if (rewrittenLayers != null) {
        (rewrittenEntries ??= List<Object?>.of(entries))[i] = {
          ...entry,
          _historyLayersKey: rewrittenLayers,
        };
      }
    }

    if (rewrittenEntries == null) return history;
    return {...history, _historyEntriesKey: rewrittenEntries};
  }

  /// The key a minified export marks itself with.
  static const String _minifiedHistoryKey = 'm';

  /// Key under which an export lists its history entries.
  static const String _historyEntriesKey = 'history';

  /// Key under which an export stores each layer's first full map.
  static const String _historyReferencesKey = 'references';

  /// Key under which a history entry lists its layers.
  static const String _historyLayersKey = 'layers';

  /// Key under which a serialized layer carries its id.
  static const String _layerIdKey = 'id';

  /// Key under which a serialized layer, and its export configs, carry meta.
  static const String _layerMetaKey = 'meta';

  /// Key under which a serialized widget layer carries its export configs.
  static const String _exportConfigsKey = 'exportConfigs';

  /// Whether [map] is a serialized *layer* carrying a detached clip — as
  /// opposed to the clip meta nested inside it, which has no interaction of
  /// its own.
  static bool _isDetachedClipLayerMap(Map<String, dynamic> map) {
    if (isDetachedClipMeta(_asMap(map['meta']))) return true;
    final exportConfigs = _asMap(map['exportConfigs']);
    return isDetachedClipMeta(_asMap(exportConfigs?['meta']));
  }

  static Map<String, dynamic>? _asMap(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;
}
