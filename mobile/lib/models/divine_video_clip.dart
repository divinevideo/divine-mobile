// ABOUTME: Data model for a recorded video segment in the Clip Manager
// ABOUTME: Supports ordering, thumbnails, crop metadata, and JSON serialization

import 'dart:async';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:divine_camera/divine_camera.dart'
    show CameraLensMetadata, DivineCameraLens;
import 'package:divine_ui/divine_ui.dart' show colorFromArgb32;
import 'package:models/models.dart'
    as model
    show AspectRatio, ClipSourceCredit, EqualizerSettings, VideoStickerRegion;
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/clip_gallery_backup.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_boomerang.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/clip_loop_alignment.dart';
import 'package:openvine/models/video_editor/clip_placeholder_fill.dart';
import 'package:openvine/models/video_editor/clip_stabilization.dart';
import 'package:openvine/models/video_editor/divine_clip_transition.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/secondary_camera_take.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:pro_image_editor/pro_image_editor.dart' show LayerMask;
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

class DivineVideoClip {
  DivineVideoClip({
    required this.id,
    required this.duration,
    required this.recordedAt,
    required this.targetAspectRatio,
    required double? originalAspectRatio,
    double? videoAspectRatio,
    this.video,
    this.stopMotionFrames,
    this.libraryTitle,
    this.thumbnailPath,
    Duration? thumbnailTimestamp,
    this.processingCompleter,
    this.lensMetadata,
    this.ghostFramePath,
    this.trimStart = Duration.zero,
    this.trimEnd = Duration.zero,
    this.sourceStartOffset = Duration.zero,
    this.splitSourceClipId,
    this.minTrimStart = Duration.zero,
    this.volume = 1,
    this.equalizer = model.EqualizerSettings.none,
    this.playbackSpeed,
    this.speedRamp,
    this.smoothSlowMotion = false,
    this.reversed = false,
    this.isPlaceholder = false,
    this.placeholderFill,
    this.isFreezeFrame = false,
    this.forwardVideoPath,
    this.reversedVideoPath,
    this.proofManifestJson,
    this.deletedAt,
    this.categoryId,
    this.archivedAt,
    this.transition,
    this.mask,
    this.maskBackgroundColor,
    this.keyframes = const [],
    this.chromaKey,
    this.chromaKeySourcePath,
    this.captureChromaKey,
    this.stabilization,
    this.loopAlignment,
    this.retainedSourcePaths = const [],
    this.boomerang,
    this.derivedFrom,
    this.recordingSha256,
    this.galleryBackup,
    this.assetRecoveryAttempts = 0,
    this.stickerRegions = const [],
    this.flashCheck,
    this.hasBakedFlashingEffects = false,
    this.bakedRemoteEffects = const {},
    this.importedSource = false,
    this.importChecked = false,
    this.secondaryCamera,
    this.captureLook,
    String? sourceAuthorPubkey,
    String? sourceEventId,
    String? sourceAddressableId,
    String? sourceRelayHint,
    List<model.ClipSourceCredit> sourceCredits = const [],
  }) : assert(
         video != null || stopMotionFrames != null,
         'A clip must have either a video file or stop-motion frames',
       ),
       sourceCredits = _normalizedSourceCredits(
         sourceCredits: sourceCredits,
         sourceAuthorPubkey: sourceAuthorPubkey,
         sourceEventId: sourceEventId,
         sourceAddressableId: sourceAddressableId,
         sourceRelayHint: sourceRelayHint,
       ),
       _thumbnailTimestamp = thumbnailTimestamp,
       _originalAspectRatio = originalAspectRatio,
       _videoAspectRatio = videoAspectRatio;

  final String id;

  /// Starts the id of a clip added from a received video DM. The rest of the
  /// id, and so of the clip's file name, is the message id.
  static const receivedDmClipIdPrefix = 'dm_clip_';

  /// Whether this clip was added from a received video DM.
  bool get isFromDirectMessage => id.startsWith(receivedDmClipIdPrefix);

  /// How the ids of clips imported before [importedSource] existed start: a
  /// published video, a classic Vine, and a clip received in a DM.
  static const _legacyImportIdPrefixes = <String>[
    'video_',
    'classic_vine_',
    receivedDmClipIdPrefix,
  ];

  /// How the ids of clips made here start: a merge, a flattened library save,
  /// a split-screen layout, and a camera recording. The renders copy their
  /// inputs' credits; all are the user's own work.
  static const _derivedIdPrefixes = <String>[
    'merged_',
    'clip_library_',
    'split_layout_',
    'clip_',
  ];

  /// Whether this clip is footage imported into the library as it was
  /// published or sent, rather than recorded or rendered here.
  ///
  /// [importedSource] says so for clips saved since it existed. A clip
  /// stored before then is told by its id, which every import path derived
  /// from its origin. A clip rendered from others never counts, whatever it
  /// carries.
  bool get isImportedClip {
    if (_derivedIdPrefixes.any(id.startsWith)) return false;
    return importedSource || _legacyImportIdPrefixes.any(id.startsWith);
  }

  /// Whether this clip is someone else's untouched footage, as the account
  /// [viewerPubkey] sees it: imported, and crediting a first author other
  /// than that account.
  ///
  /// An import crediting nobody is footage the viewer recorded coming back.
  bool isFromOthers(String? viewerPubkey) {
    final author = sourceAuthorPubkey;
    return isImportedClip &&
        author != null &&
        (viewerPubkey == null || !pubkeysEqual(author, viewerPubkey));
  }

  /// Rendered video for a normal clip, or `null` for a stop-motion clip whose
  /// source of truth is [stopMotionFrames] (an mp4 is rendered on demand at
  /// publish / gallery save).
  final EditorVideo? video;

  /// Captured stop-motion stills (source of truth) for a frames-based clip, or
  /// `null` for a normal video clip.
  final List<StopMotionClipFrame>? stopMotionFrames;

  final String? libraryTitle;
  final Duration duration;
  final DateTime recordedAt;
  final String? thumbnailPath;

  /// Video position where the thumbnail was extracted from (raw value, may be null)
  final Duration? _thumbnailTimestamp;

  /// Original aspect ratio from the recorded video (raw value, may be null)
  final double? _originalAspectRatio;

  /// Frame ratio of [video] once a bake changed it from the recording's (raw
  /// value, null while the file still has the recording's shape)
  final double? _videoAspectRatio;

  final Completer<bool>? processingCompleter;

  /// The target aspect ratio for this clip (used for deferred cropping)
  final model.AspectRatio targetAspectRatio;

  /// Camera lens metadata at the time of recording (focal length, aperture, etc.)
  final CameraLensMetadata? lensMetadata;

  /// File path to the last frame of this clip (used for ghost frame overlay).
  final String? ghostFramePath;

  /// How much has been trimmed from the start of the clip.
  final Duration trimStart;

  /// How much has been trimmed from the end of the clip.
  final Duration trimEnd;

  /// Where this clip's video file starts within the original source
  /// recording it was cut from. `Duration.zero` for clips whose file *is*
  /// the original recording; a split render sets it on the end half (its
  /// file starts at the split point) so downstream consumers — notably the
  /// timeline thumbnail raster — can stay anchored to the original
  /// recording's timeline instead of re-anchoring at the new file's zero.
  final Duration sourceStartOffset;

  /// ID of the timeline clip these split frames came from. Splitting again
  /// keeps it, but duplicating starts a separate use of the same file.
  final String? splitSourceClipId;

  /// The lowest [trimStart] this clip may be trimmed back to — its floor within
  /// the source file.
  ///
  /// `Duration.zero` for normal clips. A trim-based split (which cuts a clip
  /// into two clips that share the *same* source file rather than re-encoding
  /// two separate files) sets it on the end half to the split point, so the
  /// end half's left trim handle can't be dragged back before the split into
  /// the start half's frames.
  final Duration minTrimStart;

  /// Playback volume for this clip, between 0 (muted) and 1 (full volume).
  final double volume;

  /// How this clip's audio is raised or lowered in each frequency band.
  ///
  /// Applied by the preview player and the export ahead of [volume], never
  /// baked into [video].
  final model.EqualizerSettings equalizer;

  /// Playback speed multiplier for this clip (e.g. 0.5 = half speed, 2.0 = double speed).
  /// Null means normal speed (1.0).
  final double? playbackSpeed;

  /// A speed that changes while this clip plays, e.g. fast into a jump and
  /// slow on its peak. Set instead of [playbackSpeed], never with it.
  ///
  /// Its points run along the trimmed clip, from [trimStart] to the end of
  /// [trimmedDuration], so a trim keeps the shape and stretches it over what
  /// is left.
  final VideoSpeedRamp? speedRamp;

  /// Whether a slowed-down stretch of this clip blends its neighbouring
  /// frames instead of repeating them, so slow motion runs on smoothly rather
  /// than in steps. Fast movement can leave ghosts, so it is the user's
  /// choice per clip.
  ///
  /// Only matters where the clip [slowsDown]; the preview's speed body and
  /// the export blend the same way.
  final bool smoothSlowMotion;

  /// Whether some stretch of this clip plays slower than its own speed.
  bool get slowsDown {
    if (speedRamp case final ramp?) return ramp.points.any((p) => p.speed < 1);
    final speed = playbackSpeed;
    return speed != null && speed > 0 && speed < 1;
  }

  /// Whether this clip's slowed-down stretches are rendered with blended
  /// frames: [smoothSlowMotion] where the clip [slowsDown].
  bool get blendsFrames => smoothSlowMotion && slowsDown;

  /// Whether this clip plays at anything other than its own speed.
  bool get changesSpeed =>
      speedRamp != null || (playbackSpeed != null && playbackSpeed != 1.0);

  /// The constant speed that plays this clip in the time it takes:
  /// [playbackSpeed], or the average speed of [speedRamp].
  double get averagePlaybackSpeed =>
      speedRamp?.averageSpeed ?? playbackSpeed ?? 1.0;

  /// Whether this clip plays in reverse.
  final bool reversed;

  /// Whether this clip is the still that fills the slot a detached clip left
  /// behind — a solid colour or a photographed frame, rendered to video.
  ///
  /// It is an ordinary video clip in every other respect, on purpose: the
  /// timeline gives a frames-based clip a frame-first action bar, which makes
  /// no sense for a one-image backdrop. This flag exists only to keep actions
  /// that are meaningless on a still off it — detaching a placeholder would
  /// put a frozen frame on the canvas and ask for a second placeholder to fill
  /// the slot it just vacated.
  final bool isPlaceholder;

  /// What the placeholder still was rendered from — a solid colour or a
  /// photographed image — or `null` when this is not a placeholder.
  ///
  /// Kept so the backdrop stays editable: the action bar reopens the colour
  /// picker on the shade that is already there, and the sheet can show which
  /// of the two the slot currently holds. The rendered mp4 records neither —
  /// a photo and a flat colour are the same frames once encoded.
  ///
  /// `null` on a placeholder written by a draft from before this was
  /// recorded; the backdrop is still changeable then, just without the
  /// current choice pre-selected.
  final ClipPlaceholderFill? placeholderFill;

  /// Whether this clip is a frame held still for a beat — the frame under the
  /// playhead of another clip, rendered to video by `FreezeFrameRenderService`.
  ///
  /// The still is rendered longer than it plays and trimmed down to the length
  /// the user picked, so the trim handles change how long it holds without a
  /// second render. That makes [duration] a reserve rather than footage, which
  /// is why [budgetDuration] counts only the visible part. Like [isPlaceholder]
  /// it also keeps actions that are meaningless on a still off the clip.
  final bool isFreezeFrame;

  /// Cached forward file path used to restore the clip after a reverse toggle.
  final String? forwardVideoPath;

  /// Cached reversed file path so repeated reverse toggles can reuse it.
  final String? reversedVideoPath;

  /// JSON-encoded ProofMode / C2PA attestation data for this individual clip.
  final String? proofManifestJson;

  /// When this clip was soft-deleted to the trash bin, or `null` for
  /// active clips. Sourced from the Drift `clips.deleted_at` column and
  /// only populated when the clip is loaded via the trash-bin path.
  final DateTime? deletedAt;

  /// Id of the user-created library category this clip is filed under, or
  /// `null` when it is uncategorized. Sourced from the Drift
  /// `clips.category_id` column, not from the JSON payload, so the column
  /// stays the single source of truth.
  final String? categoryId;

  /// When this clip was archived out of the library's default view, or
  /// `null` while it is active. Sourced from the Drift `clips.archived_at`
  /// column.
  final DateTime? archivedAt;

  /// How this clip transitions into the **next** clip on the timeline
  /// (dissolve, fade-to-black, slide, …), or `null` for a hard cut.
  ///
  /// On the **last clip** there is no following clip, so this is the
  /// loop-restart wrap (`pro_video_editor` ≥ 2.5): it blends the last clip's
  /// tail into the first clip's head so a looping player restarts seamlessly.
  /// Drives both the live editor preview and the final rendered composition.
  final ClipTransition? transition;

  /// The shape mask the clip shows through, or `null` to show the whole
  /// frame.
  ///
  /// Measured in the exported frame, the part of the canvas the video keeps,
  /// and never baked into [video]: the preview and the export both cover what
  /// the mask hides with [maskBackgroundColor] while the clip plays, fading
  /// the cover across a dissolve, slide, push or wipe on either side (see
  /// `clipMaskWindows`).
  final LayerMask? mask;

  /// The color [mask] covers what it hides with, or `null` for black.
  ///
  /// Goes with the mask: taking the mask off takes it off too.
  final Color? maskBackgroundColor;

  /// Where the clip's picture is panned, zoomed and turned to over time,
  /// sorted by time; empty keeps it still.
  ///
  /// Each keyframe belongs to a frame of [video]: its time is that frame's
  /// timestamp in the file and its offset a share of the file's frame (see
  /// [SegmentKeyframe]). That keeps the motion on its frames through trims,
  /// splits that share the file, and speed changes, and both the preview and
  /// the export move every frame by the keyframes around its own timestamp.
  /// Never baked into [video].
  final List<SegmentKeyframe> keyframes;

  /// Green-screen settings the clip's file was last baked with, or `null` when
  /// it carries no key.
  ///
  /// The key is already burned into [video] — this is not applied again at
  /// export. It exists so re-opening the green-screen editor restores what the
  /// user set instead of starting over.
  final ClipChromaKey? chromaKey;

  /// Path of the clip's video *before* its green screen was baked in.
  ///
  /// Re-keying always renders from this file, never from the already-keyed
  /// one, so repeated edits neither stack keys nor lose a generation. Cleared
  /// whenever another operation re-renders the clip (transform, reverse) or it
  /// becomes a new logical clip (split, duplicate), since the source no longer
  /// matches what the clip is now.
  final String? chromaKeySourcePath;

  /// Chroma-key settings the clip was *recorded* with, not yet baked.
  ///
  /// Set by the recorder's color mask, which keys the viewfinder live but
  /// writes the raw camera footage. This is an intent, which is why it is
  /// not [chromaKey]: that one asserts the key is already burned into [video].
  /// It is baked in the background right after the take. If that has not
  /// happened yet, the editor bakes it when it opens. Either way it moves to
  /// [chromaKey] on success. Until then it seeds the chroma key screen for
  /// this clip.
  final ClipChromaKey? captureChromaKey;

  /// Set when [video] is a stabilized render, recording what it was rendered
  /// from so turning stabilization off restores the clip.
  ///
  /// Like [chromaKeySourcePath] it is cleared whenever another operation
  /// re-renders the clip (transform, reverse) or it becomes a new logical
  /// clip (split, duplicate): the footage stays steadied, but the record no
  /// longer describes how to undo it.
  final ClipStabilization? stabilization;

  /// Source mapping of the current baked loop correction.
  final ClipLoopAlignment? loopAlignment;

  /// Files kept by an edit so earlier clip history survives draft cleanup.
  /// These references remain owned through splits and subsequent transforms.
  final List<String> retainedSourcePaths;

  /// Set when [video] plays its footage forward and then backward, recording
  /// what it was rendered from so turning the boomerang off restores the clip.
  ///
  /// Like [stabilization] it is cleared whenever another operation re-renders
  /// the clip (transform, reverse, stabilize, green screen) or it becomes a
  /// new logical clip (split, duplicate): the footage keeps bouncing, but the
  /// record no longer describes how to undo it.
  final ClipBoomerang? boomerang;

  /// The files this clip's [video] was edited from, when it is an editor
  /// intermediate rather than media in its own right.
  ///
  /// Reversing, transforming, keying, freezing a frame and filling a
  /// placeholder render new files without a C2PA manifest of their own. An
  /// edit of the clip is signed against these sources instead, so the camera
  /// proof of the footage they came from carries through (#9893). `null`
  /// means [video] itself is the source; an empty list means the editor drew
  /// the clip from nothing, like a solid colour.
  final List<C2paEditSource>? derivedFrom;

  /// SHA-256 of [video] as this app recorded it, set only on the app's own
  /// recordings.
  ///
  /// Marks a recording whose capture signing may be retried later, for
  /// example after it failed offline. A file that no longer matches has been
  /// changed since and is never signed as a capture. It is carried in
  /// [signingSources], so clips edited from this one keep it.
  final String? recordingSha256;

  /// Where the gallery backup of the recording this library entry was
  /// recorded as stands, when backing up new recordings is on (#10067).
  ///
  /// Owned by the library entry: only `ClipLibraryService.setGalleryBackup`
  /// changes it, and a save of an older copy keeps what the entry holds.
  final ClipGalleryBackup? galleryBackup;

  /// How often the library tried to rebuild this clip's missing thumbnail or
  /// ghost frame from its video; `ClipLibraryService.recoverMissingAssets`
  /// stops at `ClipLibraryConstants.maxAssetRecoveryAttempts`.
  final int assetRecoveryAttempts;

  /// Where a viewer can tap the stickers on this clip once it is published;
  /// set only on a final render, from the layers it was rendered with.
  final List<model.VideoStickerRegion> stickerRegions;

  /// Whether [video] flashes beyond WCAG 2.3.1, as measured after the render;
  /// set only on a final render. Null until it is measured, and dropped with
  /// a new [video], so a changed file is measured again.
  final ClipFlashCheck? flashCheck;

  /// Whether flashing effects (see `isFlashingVideoEffect` and
  /// `isFlashingCustomVideoEffect`) are burned into [video]: set when a save
  /// to the clip library, a merge or a layout render bakes them in, and on a
  /// final render that shows a flash transition. Renders,
  /// merges, layouts and library saves made from this clip carry it on, and
  /// so do renders and library saves that hold it in a detached video layer.
  ///
  /// Until a video made from it holds a current [flashCheck], the Flashing
  /// Lights warning follows this as it follows a flashing effect on the
  /// timeline, so a baked effect never posts without a warning only because
  /// the check failed. It outlives a new [video], which is still made from
  /// the same frames.
  final bool hasBakedFlashingEffects;

  /// The ids of the looks (#12572) and shader effects (#12856) that are not in
  /// the app and that a finished video was rendered with. When Divine withdraws
  /// one of them, the editor renders the video again; one that was already made
  /// without it stays.
  final Set<String> bakedRemoteEffects;

  /// The second camera's recording of a dual-camera take.
  ///
  /// It stays on this clip for good: each editor session, and a post made
  /// without one, turns it into a picture-in-picture layer over this clip
  /// unless the history records that layer as placed, and the layer follows
  /// this clip on the timeline. A take, not a look: a split or duplicate is
  /// another clip and drops it.
  final SecondaryCameraTake? secondaryCamera;

  /// The look set on the camera when this clip was recorded, its filter and
  /// its contrast, saturation and sharpness, or `null` when none was set or
  /// the mode offers none.
  ///
  /// Never baked into [video]: each editor session, and a post made without
  /// one, turns it into a filter and an Adjust set over this clip unless the
  /// history records the clip's look as placed, so it stays editable and
  /// both follow the clip on the timeline. Like [secondaryCamera] it belongs
  /// to this take: a split or duplicate is another clip and drops it. What is
  /// already placed keeps covering both halves of a split, and grows over a
  /// duplicate.
  final CaptureLook? captureLook;

  /// The key [toJson] writes [captureLook] under.
  static const captureLookJsonKey = 'captureLook';

  /// The files to name as this clip's sources when an edit of it is signed:
  /// [derivedFrom], or else the clip's own video file.
  ///
  /// `null` when the clip has no file to name yet, such as a stop-motion clip
  /// before its stills are rendered; an edit containing it cannot be signed.
  List<C2paEditSource>? get signingSources {
    if (derivedFrom case final sources?) return sources;
    final path = video?.file?.path;
    return path == null
        ? null
        : [C2paEditSource(path: path, recordingSha256: recordingSha256)];
  }

  /// The sources of the footage this clip's chroma key was applied to, or of
  /// the clip itself when it carries no key.
  ///
  /// This is what the clip is made from once its key is removed, and what a
  /// new key is applied to: re-keying renders from the pre-key footage again,
  /// so the old backdrop is no longer part of the clip.
  List<C2paEditSource>? get unkeyedSources {
    final key = chromaKey;
    final source = chromaKeySourcePath;
    if (key == null || source == null) return signingSources;
    final sources = derivedFrom;
    if (sources == null) return [C2paEditSource(path: source)];
    // A key lists its backdrop after the footage (see [sourcesWithChromaKey]).
    // Only that entry goes: footage that is also its own backdrop stays.
    final footage = [...sources];
    for (final backdrop in key.backdropSources) {
      final index = footage.lastIndexOf(backdrop);
      if (index >= 0) footage.removeAt(index);
    }
    return footage;
  }

  /// What this clip is made from once [key] is baked into it: the unkeyed
  /// footage plus [key]'s backdrop, or `null` when that footage cannot be
  /// named.
  List<C2paEditSource>? sourcesWithChromaKey(ClipChromaKey key) {
    final footage = unkeyedSources;
    if (footage == null) return null;
    return [...footage, ...key.backdropSources];
  }

  /// Whether this clip was recorded with the recorder's color mask and still
  /// waits for its key to be baked.
  bool get hasPendingCaptureChromaKey =>
      captureChromaKey != null && chromaKey == null && video != null;

  /// This clip with the bake of its recorded key, [keyed], swapped in: the
  /// keyed file, the key, the raw take as its source, and the keyed poster.
  /// Everything else on this copy, such as trims or edits, stays, except a
  /// boomerang record: the key is baked onto the bounced footage, and turning
  /// the boomerang off would put the unkeyed take back.
  DivineVideoClip withCapturedChromaKeyBake(DivineVideoClip keyed) => copyWith(
    video: keyed.video,
    chromaKey: keyed.chromaKey,
    chromaKeySourcePath: keyed.chromaKeySourcePath,
    clearCaptureChromaKey: true,
    clearForwardVideoPath: true,
    clearReversedVideoPath: true,
    clearBoomerang: true,
    derivedFrom: keyed.derivedFrom,
    thumbnailPath: keyed.thumbnailPath,
    thumbnailTimestamp: keyed.thumbnailTimestamp,
  );

  /// Whether this clip was imported as published or sent: a published
  /// video, a classic Vine, or a clip received in a DM. Edits of the clip keep
  /// it; renders that combine clips into a new one do not. See
  /// [isImportedClip] for clips stored before it existed.
  final bool importedSource;

  /// Whether this clip passed the camera proof check, when it was imported
  /// from a published video or later, when an earlier import was used. It is
  /// what lets an archived Vine and an edited clip through, whose files name
  /// no C2PA manifest.
  ///
  /// An import with neither this nor a proof naming a manifest is checked
  /// when it is used.
  final bool importChecked;

  /// All factual source credits carried by this clip.
  ///
  /// A clip imported from a published video has one; a clip merged from
  /// several imported clips has one per distinct source. The legacy scalar
  /// getters below are a back-compat view of the first credit.
  final List<model.ClipSourceCredit> sourceCredits;

  /// The source credits of [clips], each source once, in clip order.
  ///
  /// What a clip made from [clips] credits, whether rendered (a merge, a
  /// split-screen layout) or assembled from their stills (a stop-motion
  /// frames clip), and what a timeline of them publishes.
  static List<model.ClipSourceCredit> combinedSourceCredits(
    Iterable<DivineVideoClip> clips,
  ) {
    final seen = <String>{};
    return [
      for (final clip in clips)
        for (final credit in clip.sourceCredits)
          if (seen.add(credit.identityKey)) credit,
    ];
  }

  model.ClipSourceCredit? get _firstSourceCredit =>
      sourceCredits.isEmpty ? null : sourceCredits.first;

  /// Original video author's pubkey when this local clip was imported from an
  /// existing published video.
  String? get sourceAuthorPubkey => _firstSourceCredit?.authorPubkey;

  /// Original source event id for imported clips.
  String? get sourceEventId => _firstSourceCredit?.eventId;

  /// Addressable kind 34236 coordinate for the source video when available.
  String? get sourceAddressableId => _firstSourceCredit?.addressableId;

  /// Relay hint for fetching the source video or author attribution.
  String? get sourceRelayHint => _firstSourceCredit?.relayUrl;

  double get durationInSeconds => duration.inMilliseconds / 1000.0;

  /// Whether this is a frames-based stop-motion clip (no rendered mp4 yet).
  ///
  /// Video-first: once [materialize] has rendered the stills into an mp4 the
  /// clip is a normal video clip, even if it still carries [stopMotionFrames]
  /// (e.g. a draft persisted before frames were cleared). A clip with a
  /// [video] is never "still-based".
  bool get isStopMotion => video == null && stopMotionFrames != null;

  /// Whether this clip can play forward and then backward: footage, not a
  /// still standing in for a detached clip or holding a frame, which would
  /// look the same either way.
  bool get canBoomerang => video != null && !isPlaceholder && !isFreezeFrame;

  /// The rendered [video], asserting it exists.
  ///
  /// Use at call sites that only ever handle normal video clips (e.g. the
  /// video editor pipeline, which stop-motion clips never enter).
  ///
  /// Throws [StateError] if this is a stop-motion clip whose mp4 has not been
  /// rendered yet — that signals a frames-clip leaked into a video-only path.
  EditorVideo get requireVideo {
    final video = this.video;
    if (video == null) {
      throw StateError(
        'requireVideo on a stop-motion clip ($id) without a rendered video',
      );
    }
    return video;
  }

  /// Effective duration after trimming (clamped to zero).
  Duration get trimmedDuration {
    final result = duration - trimStart - trimEnd;
    return result.isNegative ? Duration.zero : result;
  }

  /// The span of source recording time this clip contributes to the total
  /// recording budget.
  ///
  /// Equal to [duration] for a normal clip. A trim-based split's end half keeps
  /// the full source [duration] but shares its file with the start half, so the
  /// region before the split ([minTrimStart]) is already counted by the start
  /// half — subtract it here so summing clips doesn't double-count the split
  /// region against the recording cap.
  ///
  /// A freeze frame counts only what plays: see [isFreezeFrame].
  Duration get budgetDuration {
    if (isFreezeFrame) return trimmedDuration;
    final result = duration - minTrimStart;
    return result.isNegative ? Duration.zero : result;
  }

  /// Effective duration in seconds after trimming.
  double get trimmedDurationInSeconds =>
      trimmedDuration.inMilliseconds / 1000.0;

  /// Wall-clock duration this clip occupies in the final composition,
  /// i.e. [trimmedDuration] played at [playbackSpeed] or along [speedRamp].
  ///
  /// A 10 s clip at 2× speed occupies 5 s of playback time.
  Duration get playbackDuration =>
      sourceOffsetToPlaybackOffset(trimmedDuration);

  /// Where the frame [sourceOffset] after [trimStart] plays, measured on the
  /// timeline from the clip's start.
  ///
  /// Under a [speedRamp] how long a stretch of source plays depends on where
  /// it sits, so this is the conversion to use for a position inside the clip.
  /// An offset outside the trimmed clip plays at the speed of the ramp's
  /// nearest end.
  Duration sourceOffsetToPlaybackOffset(Duration sourceOffset) {
    final ramp = speedRamp;
    if (ramp == null) return sourceDurationToPlaybackDuration(sourceOffset);
    final trimmed = trimmedDuration;
    if (sourceOffset.isNegative) {
      return _atSpeed(sourceOffset, 1 / ramp.points.first.speed);
    }
    if (sourceOffset > trimmed) {
      return playbackDuration +
          _atSpeed(sourceOffset - trimmed, 1 / ramp.points.last.speed);
    }
    return ramp.sourceToOutput(sourceOffset, sourceDuration: trimmed);
  }

  /// Which frame, counted from [trimStart], plays [playbackOffset] after the
  /// clip's start on the timeline; the inverse of
  /// [sourceOffsetToPlaybackOffset].
  Duration playbackOffsetToSourceOffset(Duration playbackOffset) {
    final ramp = speedRamp;
    if (ramp == null) return playbackDurationToSourceDuration(playbackOffset);
    final trimmed = trimmedDuration;
    final played = playbackDuration;
    if (playbackOffset.isNegative) {
      return _atSpeed(playbackOffset, ramp.points.first.speed);
    }
    if (playbackOffset > played) {
      return trimmed +
          _atSpeed(playbackOffset - played, ramp.points.last.speed);
    }
    return ramp.outputToSource(playbackOffset, sourceDuration: trimmed);
  }

  /// The source time the first [playbackSpan] of the clip shows, e.g. the
  /// head a transition into this clip takes.
  Duration headSourceSpan(Duration playbackSpan) =>
      playbackOffsetToSourceOffset(playbackSpan);

  /// The source time the last [playbackSpan] of the clip shows, e.g. the tail
  /// a transition out of this clip takes.
  Duration tailSourceSpan(Duration playbackSpan) =>
      trimmedDuration -
      playbackOffsetToSourceOffset(playbackDuration - playbackSpan);

  /// How long the first [sourceSpan] of the trimmed clip plays.
  Duration headPlaybackSpan(Duration sourceSpan) =>
      sourceOffsetToPlaybackOffset(sourceSpan);

  /// How long the last [sourceSpan] of the trimmed clip plays.
  Duration tailPlaybackSpan(Duration sourceSpan) =>
      playbackDuration -
      sourceOffsetToPlaybackOffset(trimmedDuration - sourceSpan);

  /// The [speedRamp] of the part of the trimmed clip from [startOffset] to
  /// [endOffset] of source, both counted from [trimStart]: the ramp a clip cut
  /// down to that part keeps, so each frame plays at about its old speed.
  /// Null without a speed ramp.
  VideoSpeedRamp? speedRampBetween(Duration startOffset, Duration endOffset) {
    final ramp = speedRamp;
    final trimmed = trimmedDuration.inMicroseconds;
    if (ramp == null || trimmed <= 0) return ramp;
    final start = (startOffset.inMicroseconds / trimmed).clamp(0.0, 1.0);
    final end = (endOffset.inMicroseconds / trimmed).clamp(0.0, 1.0);
    if (end <= start) return ramp;
    return ramp.cropped(start, end);
  }

  static Duration _atSpeed(Duration duration, double factor) =>
      Duration(microseconds: (duration.inMicroseconds * factor).round());

  /// Converts a duration measured in this clip's source media time into the
  /// wall-clock duration it occupies after [playbackSpeed] is applied.
  ///
  /// A constant-speed conversion: under a [speedRamp] it uses the ramp's
  /// average speed, which is right for the whole clip only. Convert a position
  /// inside the clip with [sourceOffsetToPlaybackOffset] instead.
  Duration sourceDurationToPlaybackDuration(Duration sourceDuration) {
    final speed = speedRamp?.averageSpeed ?? playbackSpeed ?? 1.0;
    if (speed <= 0 || speed == 1.0) return sourceDuration;
    return Duration(
      microseconds: (sourceDuration.inMicroseconds / speed).round(),
    );
  }

  /// Inverse of [sourceDurationToPlaybackDuration]: converts a wall-clock
  /// (playback) duration into the span of this clip's source media it covers
  /// once [playbackSpeed] is applied.
  ///
  /// A 1 s wall-clock span on a 2× clip maps to 2 s of source media. Like its
  /// inverse, a constant-speed conversion; see [playbackOffsetToSourceOffset].
  Duration playbackDurationToSourceDuration(Duration playbackDuration) {
    final speed = speedRamp?.averageSpeed ?? playbackSpeed ?? 1.0;
    if (speed <= 0 || speed == 1.0) return playbackDuration;
    return Duration(
      microseconds: (playbackDuration.inMicroseconds * speed).round(),
    );
  }

  /// [playbackDuration] expressed as fractional seconds.
  double get playbackDurationInSeconds =>
      playbackDuration.inMilliseconds / 1000.0;
  bool get isProcessing =>
      processingCompleter != null && !processingCompleter!.isCompleted;

  /// Whether this clip's source media currently exists on disk: the video
  /// file, or — for a frames-only stop-motion clip — every captured still.
  ///
  /// A clip can outlive its media: when a clip is removed, [FileCleanupService]
  /// deletes its source file as soon as no clip/draft row references it — but
  /// the editor's undo history (and any draft that persisted that history) can
  /// still resurrect the clip. Handing a clip whose file is gone to the native
  /// preview player makes the whole composition fail with `COMPOSITION_ERROR`
  /// and freezes the editor, so restore/undo paths use this to drop orphaned
  /// clips. See `restoreDraft` and `VideoEditorCanvas._syncMainCapabilities`.
  bool get hasResolvableVideoFile {
    // Video-first: a materialized stop-motion clip carries a rendered mp4 (and
    // may still carry its now-transient stills). Resolve against the mp4 so a
    // clip whose throwaway stills were cleaned up isn't wrongly dropped as
    // orphaned once it has a playable video.
    final path = video?.file?.path;
    if (path != null) return File(path).existsSync();

    // Frames-only stop-motion clips have no video by design; their stills are
    // the source of truth. Without this branch every history sync would treat
    // the clip as orphaned and step the editor history backwards, silently
    // undoing frame edits.
    final frames = stopMotionFrames;
    if (frames != null) {
      return frames.isNotEmpty &&
          frames.every((frame) => File(frame.path).existsSync());
    }
    return false;
  }

  /// Every local file this clip holds a reference to.
  ///
  /// The canonical answer to "which files does this clip own", so the cleanup
  /// paths that diff one clip against another — the editor's superseded-file
  /// queue, the autosave orphan diff, the clip/library deletes — agree on the
  /// set instead of each keeping its own list and drifting apart.
  ///
  /// Mirrored on the persistence side by `ClipsDao._jsonFilePathKeys`, which
  /// answers the same question against a serialized clip; a field added here
  /// needs its JSON key added there or the reference check stops protecting it.
  ///
  /// Yields nulls and duplicates: a clip's video is commonly also one of its
  /// reverse caches. Callers filter.
  Iterable<String?> get ownedFilePaths sync* {
    yield video?.file?.path;
    // Cached reverse renders: a transform or a de-key clears both, which
    // orphans whichever of them is not also the clip's current video.
    yield forwardVideoPath;
    yield reversedVideoPath;
    final frames = stopMotionFrames;
    if (frames != null) {
      yield* frames.map((frame) => frame.path);
      // A still is signed against these, so they live as long as it does.
      for (final frame in frames) {
        yield* (frame.derivedFrom ?? const <C2paEditSource>[]).map(
          (source) => source.path,
        );
      }
    }
    yield thumbnailPath;
    yield ghostFramePath;
    yield chromaKeySourcePath;
    // The unstabilized footage, kept to turn stabilization off again.
    yield stabilization?.rawSourcePath;
    yield loopAlignment?.sourcePath;
    yield* retainedSourcePaths;
    yield* (loopAlignment?.sourceDerivedFrom ?? const <C2paEditSource>[]).map(
      (source) => source.path,
    );
    yield* (stabilization?.sourceDerivedFrom ?? const <C2paEditSource>[]).map(
      (source) => source.path,
    );
    // The footage before the bounce, kept to turn the boomerang off again.
    yield boomerang?.sourcePath;
    yield* (boomerang?.sourceDerivedFrom ?? const <C2paEditSource>[]).map(
      (source) => source.path,
    );
    yield chromaKey?.backgroundImagePath;
    yield captureChromaKey?.backgroundImagePath;
    // An edit is signed against these, so they live as long as the clip.
    yield* (derivedFrom ?? const <C2paEditSource>[]).map(
      (source) => source.path,
    );
    // The second camera's file, which stays on its take for good.
    yield* secondaryCamera?.ownedFilePaths ?? const <String?>[];
  }

  /// The picture that stands for this take in the clip library, the drafts
  /// and the recorder's library button: for a dual-camera take, its frame
  /// with the second camera's window over it, as the viewfinder showed it.
  String? get galleryThumbnailPath =>
      secondaryCamera?.compositeThumbnailPath ?? thumbnailPath;

  /// Whether this clip was recorded with a front-facing camera.
  bool get isFrontCameraLens =>
      DivineCameraLens.isFrontCameraLens(lensMetadata?.lensType);

  /// Returns the thumbnail timestamp, or a fallback of 210ms or half the
  /// video duration (whichever is smaller) if not set.
  Duration get thumbnailTimestamp {
    if (_thumbnailTimestamp != null) return _thumbnailTimestamp;
    final halfDuration = Duration(milliseconds: duration.inMilliseconds ~/ 2);
    const fallback = Duration(milliseconds: 210);
    return halfDuration < fallback ? halfDuration : fallback;
  }

  /// Returns the original aspect ratio, or 9/16 as fallback if not set.
  ///
  /// Non-positive and non-finite stored values fall back too: this now divides
  /// a layout box in `computeSurfaceSize`, where a 0 gives an infinite
  /// constraint and a NaN gives a NaN one, both of which are layout assertions
  /// rather than a wrong shape.
  double get originalAspectRatio =>
      _usableRatio(_originalAspectRatio) ?? 9 / 16;

  /// Aspect ratio of the frames in [video].
  ///
  /// A crop / rotate transform bakes a new file whose shape no longer matches
  /// the recording, so the preview must fit *this* ratio rather than
  /// [originalAspectRatio]. A timeline clip's transform leaves that one alone:
  /// the first clip's value is the editor canvas's coordinate system for the
  /// whole session (and every draft saved from it), so layers authored against
  /// it would shift if a transform rewrote it. A detached clip is not on the
  /// canvas, so its transform does rewrite it instead of setting this field.
  double get videoAspectRatio =>
      _usableRatio(_videoAspectRatio) ?? originalAspectRatio;

  /// A ratio only counts when it can divide a box: finite and above zero.
  ///
  /// Both fields are persisted and one of them is measured off a file, so a
  /// bad value survives in a draft rather than being recomputed.
  static double? _usableRatio(double? ratio) =>
      (ratio != null && ratio.isFinite && ratio > 0) ? ratio : null;

  DivineVideoClip copyWith({
    String? id,
    EditorVideo? video,
    List<StopMotionClipFrame>? stopMotionFrames,
    bool clearStopMotionFrames = false,
    String? libraryTitle,
    bool clearLibraryTitle = false,
    Duration? duration,
    DateTime? recordedAt,
    String? thumbnailPath,
    Duration? thumbnailTimestamp,
    double? originalAspectRatio,
    double? videoAspectRatio,
    model.AspectRatio? targetAspectRatio,
    Completer<bool>? processingCompleter,
    CameraLensMetadata? lensMetadata,
    String? ghostFramePath,
    Duration? trimStart,
    Duration? trimEnd,
    Duration? sourceStartOffset,
    String? splitSourceClipId,
    Duration? minTrimStart,
    double? volume,
    model.EqualizerSettings? equalizer,
    double? playbackSpeed,
    bool clearPlaybackSpeed = false,
    VideoSpeedRamp? speedRamp,
    bool clearSpeedRamp = false,
    bool? smoothSlowMotion,
    bool? reversed,
    bool? isPlaceholder,
    ClipPlaceholderFill? placeholderFill,
    bool? isFreezeFrame,
    String? forwardVideoPath,
    bool clearForwardVideoPath = false,
    String? reversedVideoPath,
    bool clearReversedVideoPath = false,
    String? proofManifestJson,
    bool clearProofManifestJson = false,
    DateTime? deletedAt,
    String? categoryId,
    DateTime? archivedAt,
    ClipTransition? transition,
    bool clearTransition = false,
    LayerMask? mask,
    bool clearMask = false,
    Color? maskBackgroundColor,
    bool clearMaskBackgroundColor = false,
    List<SegmentKeyframe>? keyframes,
    ClipChromaKey? chromaKey,
    String? chromaKeySourcePath,
    bool clearChromaKey = false,
    ClipChromaKey? captureChromaKey,
    bool clearCaptureChromaKey = false,
    ClipStabilization? stabilization,
    ClipLoopAlignment? loopAlignment,
    List<String>? retainedSourcePaths,
    bool clearLoopAlignment = false,
    bool clearStabilization = false,
    ClipBoomerang? boomerang,
    bool clearBoomerang = false,
    List<C2paEditSource>? derivedFrom,
    bool clearDerivedFrom = false,
    String? recordingSha256,
    bool clearRecordingSha256 = false,
    ClipGalleryBackup? galleryBackup,
    bool clearGalleryBackup = false,
    int? assetRecoveryAttempts,
    List<model.VideoStickerRegion>? stickerRegions,
    ClipFlashCheck? flashCheck,
    bool clearFlashCheck = false,
    bool? hasBakedFlashingEffects,
    Set<String>? bakedRemoteEffects,
    // Provenance is copied as a whole list: the scalar source fields are a
    // read-only view of its first entry, so setting one here could only mean
    // "replace the whole list with a single credit" — which silently drops the
    // rest of a merged clip's credits.
    List<model.ClipSourceCredit>? sourceCredits,
    bool clearSourceCredits = false,
    bool? importedSource,
    bool? importChecked,
    SecondaryCameraTake? secondaryCamera,
    CaptureLook? captureLook,
  }) {
    final isNewLogicalClip = id != null && id != this.id;
    final nextSourceCredits = clearSourceCredits
        ? const <model.ClipSourceCredit>[]
        : (sourceCredits ?? this.sourceCredits);

    return DivineVideoClip(
      id: id ?? this.id,
      video: video ?? this.video,
      stopMotionFrames: clearStopMotionFrames
          ? null
          : (stopMotionFrames ?? this.stopMotionFrames),
      libraryTitle: clearLibraryTitle
          ? null
          : (libraryTitle ?? this.libraryTitle),
      duration: duration ?? this.duration,
      recordedAt: recordedAt ?? this.recordedAt,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      thumbnailTimestamp: thumbnailTimestamp ?? _thumbnailTimestamp,
      originalAspectRatio: originalAspectRatio ?? _originalAspectRatio,
      videoAspectRatio: videoAspectRatio ?? _videoAspectRatio,
      targetAspectRatio: targetAspectRatio ?? this.targetAspectRatio,
      processingCompleter: processingCompleter ?? this.processingCompleter,
      lensMetadata: lensMetadata ?? this.lensMetadata,
      ghostFramePath: ghostFramePath ?? this.ghostFramePath,
      trimStart: trimStart ?? this.trimStart,
      trimEnd: trimEnd ?? this.trimEnd,
      sourceStartOffset: sourceStartOffset ?? this.sourceStartOffset,
      splitSourceClipId:
          splitSourceClipId ??
          (isNewLogicalClip ? null : this.splitSourceClipId),
      minTrimStart: minTrimStart ?? this.minTrimStart,
      volume: volume ?? this.volume,
      equalizer: equalizer ?? this.equalizer,
      playbackSpeed: clearPlaybackSpeed
          ? null
          : (playbackSpeed ?? this.playbackSpeed),
      speedRamp: clearSpeedRamp ? null : (speedRamp ?? this.speedRamp),
      smoothSlowMotion: smoothSlowMotion ?? this.smoothSlowMotion,
      reversed: reversed ?? this.reversed,
      isPlaceholder: isPlaceholder ?? this.isPlaceholder,
      placeholderFill: placeholderFill ?? this.placeholderFill,
      isFreezeFrame: isFreezeFrame ?? this.isFreezeFrame,
      forwardVideoPath: isNewLogicalClip
          ? null
          : clearForwardVideoPath
          ? null
          : (forwardVideoPath ?? this.forwardVideoPath),
      reversedVideoPath: isNewLogicalClip
          ? null
          : clearReversedVideoPath
          ? null
          : (reversedVideoPath ?? this.reversedVideoPath),
      proofManifestJson: clearProofManifestJson
          ? null
          : (proofManifestJson ?? this.proofManifestJson),
      deletedAt: deletedAt ?? this.deletedAt,
      categoryId: categoryId ?? this.categoryId,
      archivedAt: archivedAt ?? this.archivedAt,
      transition: clearTransition ? null : (transition ?? this.transition),
      // Kept by a split or duplicate: both parts keep the look of the clip.
      mask: clearMask ? null : (mask ?? this.mask),
      maskBackgroundColor: clearMask || clearMaskBackgroundColor
          ? null
          : (maskBackgroundColor ?? this.maskBackgroundColor),
      // Kept by a split or duplicate too: they share the frames it is set on.
      keyframes: keyframes ?? this.keyframes,
      chromaKey: isNewLogicalClip || clearChromaKey
          ? null
          : (chromaKey ?? this.chromaKey),
      chromaKeySourcePath: isNewLogicalClip || clearChromaKey
          ? null
          : (chromaKeySourcePath ?? this.chromaKeySourcePath),
      // Unlike the baked key this survives a split or duplicate: it describes
      // how the footage was shot, not a particular file, so both halves of a
      // chroma-key take still want it applied.
      captureChromaKey: clearCaptureChromaKey
          ? null
          : (captureChromaKey ?? this.captureChromaKey),
      retainedSourcePaths: retainedSourcePaths ?? this.retainedSourcePaths,
      loopAlignment: isNewLogicalClip || clearLoopAlignment
          ? null
          : (loopAlignment ?? this.loopAlignment),
      stabilization: isNewLogicalClip || clearStabilization
          ? null
          : (stabilization ?? this.stabilization),
      boomerang: isNewLogicalClip || clearBoomerang
          ? null
          : (boomerang ?? this.boomerang),
      derivedFrom: clearDerivedFrom ? null : (derivedFrom ?? this.derivedFrom),
      recordingSha256: clearRecordingSha256
          ? null
          : (recordingSha256 ?? this.recordingSha256),
      // The backup belongs to the take the library entry was recorded as. A
      // split, duplicate or import of it is another clip with no backup of
      // its own.
      galleryBackup: isNewLogicalClip || clearGalleryBackup
          ? null
          : (galleryBackup ?? this.galleryBackup),
      // A split or duplicate has assets of its own to recover.
      assetRecoveryAttempts: isNewLogicalClip
          ? 0
          : (assetRecoveryAttempts ?? this.assetRecoveryAttempts),
      stickerRegions: stickerRegions ?? this.stickerRegions,
      // A check describes the file it measured: a new video has none yet.
      flashCheck: clearFlashCheck || (video != null && flashCheck == null)
          ? null
          : (flashCheck ?? this.flashCheck),
      hasBakedFlashingEffects:
          hasBakedFlashingEffects ?? this.hasBakedFlashingEffects,
      bakedRemoteEffects: bakedRemoteEffects ?? this.bakedRemoteEffects,
      importedSource: importedSource ?? this.importedSource,
      importChecked: importChecked ?? this.importChecked,
      secondaryCamera: isNewLogicalClip
          ? null
          : (secondaryCamera ?? this.secondaryCamera),
      captureLook: isNewLogicalClip ? null : (captureLook ?? this.captureLook),
      sourceCredits: nextSourceCredits,
    );
  }

  Map<String, dynamic> toJson() {
    // Store only filenames (relative paths) for iOS compatibility
    // iOS changes the container path on app updates, so absolute paths break
    final videoPath = video?.file?.path;
    return {
      'id': id,
      'filePath': videoPath != null ? p.basename(videoPath) : null,
      if (stopMotionFrames != null)
        'stopMotionFrames': [
          for (final frame in stopMotionFrames!) frame.toJson(),
        ],
      if (libraryTitle != null) 'libraryTitle': libraryTitle,
      'durationMs': duration.inMilliseconds,
      ..._subMillisecondJson('durationUs', duration),
      'recordedAt': recordedAt.toIso8601String(),
      'thumbnailPath': thumbnailPath != null
          ? p.basename(thumbnailPath!)
          : null,
      'thumbnailTimestampMs': _thumbnailTimestamp?.inMilliseconds,
      'originalAspectRatio': _originalAspectRatio,
      if (_videoAspectRatio != null) 'videoAspectRatio': _videoAspectRatio,
      'targetAspectRatio': targetAspectRatio.name,
      'lensMetadata': lensMetadata?.toMap(),
      'ghostFramePath': ghostFramePath != null
          ? p.basename(ghostFramePath!)
          : null,
      'trimStartMs': trimStart.inMilliseconds,
      ..._subMillisecondJson('trimStartUs', trimStart),
      'trimEndMs': trimEnd.inMilliseconds,
      ..._subMillisecondJson('trimEndUs', trimEnd),
      if (sourceStartOffset > Duration.zero)
        'sourceStartOffsetMs': sourceStartOffset.inMilliseconds,
      if (splitSourceClipId != null) 'splitSourceClipId': splitSourceClipId,
      if (minTrimStart > Duration.zero)
        'minTrimStartMs': minTrimStart.inMilliseconds,
      'volume': volume,
      if (!equalizer.isNone) 'equalizer': equalizer.toJson(),
      if (playbackSpeed != null) 'playbackSpeed': playbackSpeed,
      if (speedRamp case final ramp?) 'speedRamp': ramp.toMap(),
      if (smoothSlowMotion) 'smoothSlowMotion': true,
      if (reversed) 'reversed': true,
      if (isPlaceholder) 'isPlaceholder': true,
      if (placeholderFill case final fill?) 'placeholderFill': fill.toJson(),
      if (isFreezeFrame) 'isFreezeFrame': true,
      if (forwardVideoPath != null)
        'forwardVideoPath': p.basename(forwardVideoPath!),
      if (reversedVideoPath != null)
        'reversedVideoPath': p.basename(reversedVideoPath!),
      if (proofManifestJson != null) 'proofManifestJson': proofManifestJson,
      if (transition != null) 'transition': transition!.toMap(),
      if (mask case final mask?) 'mask': mask.toMap(),
      if (maskBackgroundColor case final color?)
        'maskBackgroundColor': color.toARGB32(),
      if (keyframes.isNotEmpty)
        'keyframes': [for (final keyframe in keyframes) keyframe.toMap()],
      if (chromaKey != null) 'chromaKey': chromaKey!.toJson(),
      if (chromaKeySourcePath != null)
        'chromaKeySourcePath': p.basename(chromaKeySourcePath!),
      if (captureChromaKey != null)
        'captureChromaKey': captureChromaKey!.toJson(),
      if (stabilization case final record?) 'stabilization': record.toJson(),
      if (loopAlignment case final record?) 'loopAlignment': record.toJson(),
      if (retainedSourcePaths.isNotEmpty)
        'retainedSourcePaths': retainedSourcePaths.map(p.basename).toList(),
      if (boomerang case final record?) 'boomerang': record.toJson(),
      if (derivedFrom case final sources?)
        'derivedFrom': [for (final source in sources) source.toJson()],
      if (recordingSha256 != null) 'recordingSha256': recordingSha256,
      if (galleryBackup case final backup?) 'galleryBackup': backup.toJson(),
      if (assetRecoveryAttempts > 0)
        'assetRecoveryAttempts': assetRecoveryAttempts,
      if (stickerRegions.isNotEmpty)
        'stickerRegions': [for (final region in stickerRegions) region.toTag()],
      if (flashCheck case final check?) 'flashCheck': check.toJson(),
      if (hasBakedFlashingEffects) 'hasBakedFlashingEffects': true,
      if (bakedRemoteEffects.isNotEmpty)
        'bakedRemoteEffects': [...bakedRemoteEffects],
      if (importedSource) 'importedSource': true,
      if (importChecked) 'importChecked': true,
      if (secondaryCamera case final take?) 'secondaryCamera': take.toJson(),
      if (captureLook case final look?) captureLookJsonKey: look.toJson(),
      if (sourceAuthorPubkey != null) 'sourceAuthorPubkey': sourceAuthorPubkey,
      if (sourceEventId != null) 'sourceEventId': sourceEventId,
      if (sourceAddressableId != null)
        'sourceAddressableId': sourceAddressableId,
      if (sourceRelayHint != null) 'sourceRelayHint': sourceRelayHint,
      if (sourceCredits.isNotEmpty)
        'sourceCredits': sourceCredits
            .map((credit) => credit.toJson())
            .toList(),
    };
  }

  factory DivineVideoClip.fromJson(
    Map<String, dynamic> json,
    String documentsPath, {
    bool useOriginalPath = false,
  }) {
    final aspectRatioName =
        (json['targetAspectRatio'] ?? json['aspectRatio']) as String?;
    final thumbnailTimestampMs = json['thumbnailTimestampMs'] as int?;
    final filePath = json['filePath'] as String?;
    final stopMotionFramesJson = json['stopMotionFrames'] as List<dynamic>?;
    final stopMotionFrames = stopMotionFramesJson
        ?.map(
          (e) => StopMotionClipFrame.fromJson(
            e as Map<String, dynamic>,
            documentsPath,
            useOriginalPath: useOriginalPath,
          ),
        )
        .toList();

    // A clip's video source is either a persisted file path or, for
    // stop-motion clips, the captured [stopMotionFrames] (an mp4 is rendered
    // on demand). A clip with neither can't be reconstructed (`EditorVideo`
    // requires a non-null source). Validate the required fields up front and
    // throw a typed error so the loader can skip this single corrupt row
    // instead of a cryptic `Null is not a subtype of String` cast aborting the
    // whole library/draft load.
    final id = json['id'] as String?;
    final rawRecordedAt = (json['recordedAt'] ?? json['createdAt']) as String?;
    final durationMs = json['durationMs'] as int?;
    if (id == null ||
        (filePath == null && stopMotionFrames == null) ||
        rawRecordedAt == null ||
        durationMs == null) {
      throw const FormatException(
        'DivineVideoClip JSON is missing a required field '
        '(id, a video source [filePath or stopMotionFrames], recordedAt, or '
        'durationMs); cannot reconstruct the clip.',
      );
    }

    return DivineVideoClip(
      id: id,
      video: filePath != null
          ? EditorVideo.file(
              resolvePath(
                filePath,
                documentsPath,
                useOriginalPath: useOriginalPath,
              ),
            )
          : null,
      stopMotionFrames: stopMotionFrames,
      libraryTitle: json['libraryTitle'] as String?,
      // Frame holds are persisted in microseconds; recompute the clip duration
      // from them (rather than the ms-truncated `durationMs`) so a reloaded
      // stop-motion clip's duration matches its frames exactly on the frame
      // grid. Falls back to `durationMs` for normal video clips.
      duration: stopMotionFrames != null && stopMotionFrames.isNotEmpty
          ? stopMotionFrames.fold<Duration>(
              Duration.zero,
              (sum, frame) => sum + frame.duration,
            )
          : _durationFromJson(json, 'duration'),
      recordedAt: DateTime.parse(rawRecordedAt),
      thumbnailPath: resolvePath(
        json['thumbnailPath'] as String?,
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      thumbnailTimestamp: thumbnailTimestampMs != null
          ? Duration(milliseconds: thumbnailTimestampMs)
          : null,
      originalAspectRatio: json['originalAspectRatio'] as double?,
      videoAspectRatio: (json['videoAspectRatio'] as num?)?.toDouble(),
      targetAspectRatio: model.AspectRatio.values.firstWhere(
        (e) => e.name == aspectRatioName,
        orElse: () => model.AspectRatio.square,
      ),
      lensMetadata: json['lensMetadata'] != null
          ? CameraLensMetadata.fromMap(
              json['lensMetadata'] as Map<String, dynamic>,
            )
          : null,
      ghostFramePath: resolvePath(
        json['ghostFramePath'] as String?,
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      trimStart: _durationFromJson(json, 'trimStart'),
      trimEnd: _durationFromJson(json, 'trimEnd'),
      sourceStartOffset: Duration(
        milliseconds: (json['sourceStartOffsetMs'] as int?) ?? 0,
      ),
      splitSourceClipId: json['splitSourceClipId'] as String?,
      minTrimStart: Duration(
        milliseconds: (json['minTrimStartMs'] as int?) ?? 0,
      ),
      volume: (json['volume'] as num?)?.toDouble() ?? 1,
      equalizer: switch (json['equalizer']) {
        final Map<dynamic, dynamic> equalizer =>
          model.EqualizerSettings.fromJson(
            Map<String, dynamic>.from(equalizer),
          ),
        _ => model.EqualizerSettings.none,
      },
      playbackSpeed: (json['playbackSpeed'] as num?)?.toDouble(),
      speedRamp: switch (json['speedRamp']) {
        final Map<dynamic, dynamic> ramp => VideoSpeedRamp.fromMap(
          Map<String, dynamic>.from(ramp),
        ),
        _ => null,
      },
      smoothSlowMotion: (json['smoothSlowMotion'] as bool?) ?? false,
      reversed: (json['reversed'] as bool?) ?? false,
      isPlaceholder: (json['isPlaceholder'] as bool?) ?? false,
      placeholderFill: _placeholderFillFromJson(
        json['placeholderFill'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      isFreezeFrame: (json['isFreezeFrame'] as bool?) ?? false,
      forwardVideoPath: resolvePath(
        json['forwardVideoPath'] as String?,
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      reversedVideoPath: resolvePath(
        json['reversedVideoPath'] as String?,
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      proofManifestJson: json['proofManifestJson'] as String?,
      transition: _transitionFromJson(json['transition']),
      mask: _maskFromJson(json['mask']),
      maskBackgroundColor: switch (json['maskBackgroundColor']) {
        final int argb => colorFromArgb32(argb),
        _ => null,
      },
      keyframes: _keyframesFromJson(json['keyframes']),
      chromaKey: _chromaKeyFromJson(
        json['chromaKey'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      chromaKeySourcePath: resolvePath(
        json['chromaKeySourcePath'] as String?,
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      captureChromaKey: _chromaKeyFromJson(
        json['captureChromaKey'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      retainedSourcePaths: [
        for (final path
            in (json['retainedSourcePaths'] is List
                    ? json['retainedSourcePaths'] as List
                    : const [])
                .whereType<String>())
          if (path.isNotEmpty)
            resolvePath(path, documentsPath, useOriginalPath: useOriginalPath)!,
      ],
      loopAlignment: ClipLoopAlignment.fromJson(
        json['loopAlignment'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      stabilization: ClipStabilization.fromJson(
        json['stabilization'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      boomerang: ClipBoomerang.fromJson(
        json['boomerang'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      derivedFrom: C2paEditSource.listFromJson(
        json['derivedFrom'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      recordingSha256: json['recordingSha256'] as String?,
      stickerRegions: [
        for (final tag in (json['stickerRegions'] as List<dynamic>?) ?? [])
          ?model.VideoStickerRegion.fromTag([
            for (final value in tag as List<dynamic>) '$value',
          ]),
      ],
      galleryBackup: ClipGalleryBackup.fromJson(
        json['galleryBackup'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      assetRecoveryAttempts: json['assetRecoveryAttempts'] as int? ?? 0,
      flashCheck: ClipFlashCheck.fromJson(json['flashCheck']),
      hasBakedFlashingEffects: json['hasBakedFlashingEffects'] == true,
      bakedRemoteEffects: {
        if (json['bakedRemoteEffects'] case final List<dynamic> ids)
          ...ids.whereType<String>(),
      },
      importedSource: json['importedSource'] == true,
      importChecked: json['importChecked'] == true,
      secondaryCamera: SecondaryCameraTake.fromJson(
        json['secondaryCamera'],
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      captureLook: CaptureLook.fromJson(json[captureLookJsonKey]),
      sourceAuthorPubkey: json['sourceAuthorPubkey'] as String?,
      sourceEventId: json['sourceEventId'] as String?,
      sourceAddressableId: json['sourceAddressableId'] as String?,
      sourceRelayHint: json['sourceRelayHint'] as String?,
      sourceCredits: model.ClipSourceCredit.listFromJson(json['sourceCredits']),
    );
  }

  static List<model.ClipSourceCredit> _normalizedSourceCredits({
    required List<model.ClipSourceCredit> sourceCredits,
    String? sourceAuthorPubkey,
    String? sourceEventId,
    String? sourceAddressableId,
    String? sourceRelayHint,
  }) {
    final credits = <model.ClipSourceCredit>[
      ...sourceCredits,
      if (sourceAuthorPubkey != null && sourceAuthorPubkey.isNotEmpty)
        model.ClipSourceCredit(
          authorPubkey: sourceAuthorPubkey,
          eventId: sourceEventId,
          addressableId: sourceAddressableId,
          relayUrl: sourceRelayHint,
        )
      else if (sourceAddressableId != null && sourceAddressableId.isNotEmpty)
        model.ClipSourceCredit.fromAddressableId(
          addressableId: sourceAddressableId,
          eventId: sourceEventId,
          relayUrl: sourceRelayHint,
        ),
    ];

    final seen = <String>{};
    return List.unmodifiable([
      for (final credit in credits)
        if (credit.authorPubkey.isNotEmpty && seen.add(credit.identityKey))
          credit,
    ]);
  }

  /// [value] under [key] in microseconds, or nothing when the matching
  /// `…Ms` field already holds it exactly.
  ///
  /// Recordings and dragged trims are not whole milliseconds, and a clip read
  /// back from the `…Ms` fields alone came out up to 2 ms longer. Over a few
  /// clips that moved the composition end far enough that a sound which
  /// covered it no longer grew onto a clip added after a draft was reopened.
  static Map<String, int> _subMillisecondJson(String key, Duration value) => {
    if (value.inMicroseconds % Duration.microsecondsPerMillisecond != 0)
      key: value.inMicroseconds,
  };

  /// The `<name>Us` field of [json], falling back to `<name>Ms` for clips
  /// written before it existed or that fall on a whole millisecond.
  static Duration _durationFromJson(Map<String, dynamic> json, String name) {
    if (json['${name}Us'] case final int micros) {
      return Duration(microseconds: micros);
    }
    return Duration(milliseconds: (json['${name}Ms'] as int?) ?? 0);
  }

  /// Parses a persisted [ClipTransition], degrading to `null` (a hard cut) when
  /// the stored type/curve/direction names can't be resolved — e.g. a
  /// forward-incompatible draft written by a newer build, or partial
  /// corruption. `ClipTransition.fromMap` resolves enums via `byName`, which
  /// throws on an unknown name; since a draft deserializes every clip through
  /// `fromJson`, an unguarded throw here would abort the *whole* draft load.
  /// One of Divine's own that this version does not know goes the same way: a
  /// render that names it would fail.
  /// Mirrors the `targetAspectRatio` `orElse` fallback above.
  static ClipTransition? _transitionFromJson(Object? raw) {
    if (raw is! Map) return null;
    try {
      final transition = ClipTransition.fromMap(raw.cast<String, dynamic>());
      if (transition.type == ClipTransitionType.custom &&
          DivineClipTransition.of(transition) == null) {
        Log.warning(
          'Dropping the unknown clip transition ${transition.id}; falling back '
          'to a hard cut',
          name: 'DivineVideoClip',
        );
        return null;
      }
      return transition;
    } catch (error, stackTrace) {
      Log.error(
        'Dropping unparseable clip transition; falling back to a hard cut',
        name: 'DivineVideoClip',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// The keyframes stored under `keyframes`, sorted by time. One that does
  /// not parse is dropped with the rest, leaving the clip still: half a
  /// motion would move it somewhere nobody set.
  static List<SegmentKeyframe> _keyframesFromJson(Object? raw) {
    if (raw is! List) return const [];
    try {
      return [
        for (final keyframe in raw)
          SegmentKeyframe.fromMap((keyframe as Map).cast<String, dynamic>()),
      ]..sort((a, b) => a.time.compareTo(b.time));
    } catch (error, stackTrace) {
      Log.error(
        'Dropping unparseable clip keyframes; keeping the clip still',
        name: 'DivineVideoClip',
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  /// Parses the persisted shape mask, degrading to `null` when it can't be
  /// read. Same rationale as [_transitionFromJson]: the clip then shows its
  /// whole frame rather than taking the draft load down with it.
  static LayerMask? _maskFromJson(Object? raw) {
    if (raw is! Map) return null;
    try {
      return LayerMask.fromMap(raw.cast<String, dynamic>());
    } catch (error, stackTrace) {
      Log.error(
        'Dropping unparseable clip mask; showing the whole frame',
        name: 'DivineVideoClip',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Parses the persisted placeholder fill, degrading to `null` when the
  /// stored shape can't be read. Same rationale as [_transitionFromJson]: one
  /// unreadable field must not abort a whole draft load. The still is already
  /// rendered, so losing this costs the pre-selected colour in the picker, not
  /// the backdrop itself.
  static ClipPlaceholderFill? _placeholderFillFromJson(
    Object? raw,
    String documentsPath, {
    required bool useOriginalPath,
  }) {
    if (raw is! Map) return null;
    try {
      return ClipPlaceholderFill.fromJson(
        raw.cast<String, dynamic>(),
        documentsPath,
        useOriginalPath: useOriginalPath,
      );
    } catch (error, stackTrace) {
      Log.error(
        'Dropping unparseable placeholder fill; the rendered still is '
        'unaffected',
        name: 'DivineVideoClip',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Parses persisted green-screen settings, degrading to `null` when the
  /// stored shape can't be read. Same rationale as [_transitionFromJson]: a
  /// draft deserializes every clip through `fromJson`, so one unreadable
  /// effect must not abort the whole draft load. For [chromaKey] the key is
  /// already baked into the video, so losing it costs re-editability, not the
  /// effect itself; for [captureChromaKey] it costs the automatic bake, and the
  /// raw footage stays keyable by hand.
  static ClipChromaKey? _chromaKeyFromJson(
    Object? raw,
    String documentsPath, {
    required bool useOriginalPath,
  }) {
    if (raw is! Map) return null;
    try {
      return ClipChromaKey.fromJson(
        raw.cast<String, dynamic>(),
        documentsPath,
        useOriginalPath: useOriginalPath,
      );
    } catch (error, stackTrace) {
      Log.error(
        'Dropping unparseable clip chroma key; the baked video is unaffected',
        name: 'DivineVideoClip',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  String toString() {
    return 'RecordingClip(id: $id, duration: ${durationInSeconds}s)';
  }
}
