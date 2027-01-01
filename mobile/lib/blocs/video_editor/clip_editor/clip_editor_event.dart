part of 'clip_editor_bloc.dart';

/// Base class for all clip editor events.
sealed class ClipEditorEvent extends Equatable {
  const ClipEditorEvent();

  @override
  List<Object?> get props => [];
}

// === CLIP DATA ===

/// Initialize the local clip list from an external source.
///
/// Dispatched when the editor screen opens, with the clips from the Riverpod
/// provider, and again whenever the widget layer re-syncs the list, such as
/// after undo/redo or a reorder.
class ClipEditorInitialized extends ClipEditorEvent {
  const ClipEditorInitialized(this.clips);

  final List<DivineVideoClip> clips;

  @override
  List<Object?> get props => [clips];
}

/// The session's export now stops at [maxOutputDuration]: a 60s recording
/// edits a minute, posted as a series of parts.
class ClipEditorMaxOutputDurationChanged extends ClipEditorEvent {
  const ClipEditorMaxOutputDurationChanged(
    this.maxOutputDuration, {
    this.savesOnly = false,
  });

  final Duration maxOutputDuration;

  /// See [ClipEditorState.savesOnly].
  final bool savesOnly;

  @override
  List<Object?> get props => [maxOutputDuration, savesOnly];
}

/// The series of this session is now cut into parts at [cuts], positions
/// in the rendered video. Sent when a restored draft brings its cuts and
/// when undo or redo puts earlier ones back; see [ClipEditorSeriesCutsEdited]
/// for the user's own edits.
class ClipEditorSeriesCutsChanged extends ClipEditorEvent {
  const ClipEditorSeriesCutsChanged(this.cuts);

  final List<Duration> cuts;

  @override
  List<Object?> get props => [cuts];
}

/// The user moved, added or removed a cut, leaving the series cut at
/// [cuts]. Unlike [ClipEditorSeriesCutsChanged] this is an edit, which goes
/// into the editor's undo history.
class ClipEditorSeriesCutsEdited extends ClipEditorEvent {
  const ClipEditorSeriesCutsEdited(this.cuts);

  final List<Duration> cuts;

  @override
  List<Object?> get props => [cuts];
}

/// Remove a clip by its ID.
class ClipEditorClipRemoved extends ClipEditorEvent {
  const ClipEditorClipRemoved(this.clipId);

  final String clipId;

  @override
  List<Object?> get props => [clipId];
}

/// Insert a clip at a specific index.
class ClipEditorClipInserted extends ClipEditorEvent {
  const ClipEditorClipInserted({required this.index, required this.clip});

  final int index;
  final DivineVideoClip clip;

  @override
  List<Object?> get props => [index, clip];
}

/// Replace a clip with updated data (e.g. after a speed change).
class ClipEditorClipUpdated extends ClipEditorEvent {
  const ClipEditorClipUpdated({required this.clipId, required this.clip});

  final String clipId;
  final DivineVideoClip clip;

  @override
  List<Object?> get props => [clipId, clip];
}

/// Refreshes a clip's representative thumbnail once a background extraction
/// lands. Dispatched (not emitted from a captured handler) because the split's
/// thumbnail decode completes after the split handler has already finished, so
/// its emitter is done.
class ClipEditorClipThumbnailUpdated extends ClipEditorEvent {
  const ClipEditorClipThumbnailUpdated({
    required this.clipId,
    required this.thumbnailPath,
  });

  final String clipId;
  final String thumbnailPath;

  @override
  List<Object?> get props => [clipId, thumbnailPath];
}

// === CLIP SELECTION ===

/// Select a clip by its index in the clip list.
///
/// Updates the selected clip index, resets split position, and clears the
/// selected frame.
class ClipEditorClipSelected extends ClipEditorEvent {
  const ClipEditorClipSelected(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

/// Selects the still at [frameIndex] in a frames-only stop-motion clip, opening
/// the per-frame action bar. Enters editing mode on the (single) stop-motion
/// clip. Ignored when the composition is not stop-motion.
class ClipEditorFrameSelected extends ClipEditorEvent {
  const ClipEditorFrameSelected(this.frameIndex);

  final int frameIndex;

  @override
  List<Object?> get props => [frameIndex];
}

// === MULTI-SELECT ===

/// Enter multi-select mode, optionally pre-selecting [initialClipId].
///
/// Exits single-clip editing mode. While multi-select is active, tapping a
/// clip toggles its membership in the selection.
class ClipEditorMultiSelectStarted extends ClipEditorEvent {
  const ClipEditorMultiSelectStarted([this.initialClipId]);

  final String? initialClipId;

  @override
  List<Object?> get props => [initialClipId];
}

/// Toggle a clip's membership in the multi-select selection.
class ClipEditorMultiSelectClipToggled extends ClipEditorEvent {
  const ClipEditorMultiSelectClipToggled(this.clipId);

  final String clipId;

  @override
  List<Object?> get props => [clipId];
}

/// Exit multi-select mode and clear the selection.
class ClipEditorMultiSelectCancelled extends ClipEditorEvent {
  const ClipEditorMultiSelectCancelled();
}

/// Enter frame multi-select mode on a stop-motion composition, optionally
/// pre-selecting the still at [initialFrameIndex].
///
/// Exits single-frame editing mode. While active, tapping a still toggles its
/// membership in the selection.
class ClipEditorFrameMultiSelectStarted extends ClipEditorEvent {
  const ClipEditorFrameMultiSelectStarted([this.initialFrameIndex]);

  final int? initialFrameIndex;

  @override
  List<Object?> get props => [initialFrameIndex];
}

/// Toggle a still's membership in the frame multi-select selection.
class ClipEditorFrameMultiSelectToggled extends ClipEditorEvent {
  const ClipEditorFrameMultiSelectToggled(this.frameIndex);

  final int frameIndex;

  @override
  List<Object?> get props => [frameIndex];
}

/// Replace the frame multi-select selection wholesale.
///
/// Dispatched after a block move so the selection follows the stills to their
/// new contiguous position.
class ClipEditorFrameMultiSelectionSet extends ClipEditorEvent {
  const ClipEditorFrameMultiSelectionSet(this.frameIndexes);

  final Set<int> frameIndexes;

  @override
  List<Object?> get props => [frameIndexes];
}

/// Remove every clip currently in the multi-select selection.
///
/// No-op when the selection would empty the timeline — at least one clip must
/// always remain.
class ClipEditorSelectedClipsRemoved extends ClipEditorEvent {
  const ClipEditorSelectedClipsRemoved();
}

/// Merge every clip currently in the multi-select selection into a single
/// rendered clip placed at the earliest selected position.
class ClipEditorSelectedClipsMergeRequested extends ClipEditorEvent {
  const ClipEditorSelectedClipsMergeRequested();
}

// === EDITING MODE ===

/// Enter editing mode for the currently selected clip.
class ClipEditorEditingStarted extends ClipEditorEvent {
  const ClipEditorEditingStarted();
}

/// Exit editing mode for the currently selected clip.
class ClipEditorEditingStopped extends ClipEditorEvent {
  const ClipEditorEditingStopped();
}

/// Toggle between editing and viewing mode.
class ClipEditorEditingToggled extends ClipEditorEvent {
  const ClipEditorEditingToggled();
}

/// Seek to a specific split position within the trim range.
class ClipEditorSplitPositionChanged extends ClipEditorEvent {
  const ClipEditorSplitPositionChanged(this.position);

  final Duration position;

  @override
  List<Object?> get props => [position];
}

// === SPLIT ===

/// Atomically replace the original clip with two split halves.
///
/// Finds the clip by [sourceClipId], replaces it with [startClip],
/// and inserts [endClip] right after.
class ClipEditorOriginalClipReplaced extends ClipEditorEvent {
  const ClipEditorOriginalClipReplaced({
    required this.sourceClipId,
    required this.startClip,
    required this.endClip,
  });

  final String sourceClipId;
  final DivineVideoClip startClip;
  final DivineVideoClip endClip;

  @override
  List<Object?> get props => [sourceClipId, startClip, endClip];
}

/// Request to split a clip at a split position.
///
/// Validates the split position and stops editing mode before split.
///
/// [clipId] and [splitPosition] bind the request to a specific clip and cut
/// point. They are captured at dispatch time so a queued split (the handler is
/// `sequential`) still targets the intended clip even if the user selects a
/// different clip or moves the playhead while an earlier split is in flight.
/// When omitted, the handler falls back to the current selection and
/// [ClipEditorState.splitPosition] (used by tests and any legacy caller).
class ClipEditorSplitRequested extends ClipEditorEvent {
  const ClipEditorSplitRequested({this.clipId, this.splitPosition});

  final String? clipId;
  final Duration? splitPosition;

  @override
  List<Object?> get props => [clipId, splitPosition];
}

// === TRIM ===

/// Update the trim boundaries of a clip.
///
/// Applies updated trim values to the target clip. While the video is locked
/// to a sound ([ClipEditorState.isLockedToSound] when the drag started), the
/// other clips grow or shrink to keep its length, and the dragged handle stops
/// where they can give no more.
class ClipEditorTrimUpdated extends ClipEditorEvent {
  const ClipEditorTrimUpdated({
    required this.clipId,
    required this.isStart,
    required this.trimStart,
    required this.trimEnd,
  });

  /// ID of the clip being trimmed.
  final String clipId;

  /// Whether the start handle (left) is being dragged.
  ///
  /// `true` → left handle; `false` → right handle.
  final bool isStart;

  /// Offset from the beginning of the original clip.
  final Duration trimStart;

  /// Offset from the end of the original clip.
  final Duration trimEnd;

  @override
  List<Object?> get props => [clipId, isStart, trimStart, trimEnd];
}

/// Signals that a trim handle drag gesture has started.
class ClipEditorTrimDragStarted extends ClipEditorEvent {
  const ClipEditorTrimDragStarted();

  @override
  List<Object?> get props => [];
}

/// Signals that a trim handle drag gesture has ended.
class ClipEditorTrimDragEnded extends ClipEditorEvent {
  const ClipEditorTrimDragEnded();

  @override
  List<Object?> get props => [];
}

// === SOUND FIT ===

/// Trim the clips so the video ends where the sound [soundId] ends, at
/// [soundEnd] on the timeline, and lock the video's length to it.
///
/// Every clip gives up the same share of its length at its end, so each cut
/// stays in the video; see `fitClipsToDuration`. While the lock holds, a trim
/// of one clip is spread across the others (see [ClipEditorTrimUpdated]).
///
/// The bloc owns the clip list; the widget layer, which reads the sound, sends
/// its end and consumes [ClipSoundFitResult] to commit the change to editor
/// history.
class ClipEditorSoundFitRequested extends ClipEditorEvent {
  const ClipEditorSoundFitRequested({
    required this.soundId,
    required this.soundEnd,
  });

  final String soundId;
  final Duration soundEnd;

  @override
  List<Object?> get props => [soundId, soundEnd];
}

/// Release the lock [ClipEditorSoundFitRequested] put on the video's length.
///
/// The clips stay as they are; a trim changes only the clip it is on again.
class ClipEditorSoundLockReleased extends ClipEditorEvent {
  const ClipEditorSoundLockReleased();
}

/// The sound the video is locked to now ends at [soundEnd] on the timeline,
/// or is gone when it is `null`.
///
/// Dispatched by the widget layer, which reads the sounds, whenever the locked
/// sound changes. The lock pauses while its sound no longer ends where the
/// video does, and resumes when an undo brings it back.
class ClipEditorLockedSoundChanged extends ClipEditorEvent {
  const ClipEditorLockedSoundChanged(this.soundEnd);

  final Duration? soundEnd;

  @override
  List<Object?> get props => [soundEnd];
}

// === AUDIO EXTRACTION ===

/// Request audio extraction for the currently selected clip.
///
/// The bloc handles the async service call, mutes the clip, and emits a
/// [ClipAudioExtractionResult] one-shot signal for the widget layer to
/// write history and surface errors.
///
/// [clipTitle] is the l10n-resolved title forwarded to the created
/// [AudioEvent] so the bloc stays free of Flutter/UI dependencies.
///
/// [clipId] binds the request to a specific clip, captured at dispatch time so
/// a queued extraction (the handler is `sequential`) still targets the intended
/// clip even if the user selects a different clip while an earlier extraction
/// is running. When omitted, the handler falls back to the current selection
/// (used by tests and any legacy caller).
class ClipEditorAudioExtractionRequested extends ClipEditorEvent {
  const ClipEditorAudioExtractionRequested({
    required this.clipTitle,
    this.clipId,
  });

  final String clipTitle;
  final String? clipId;

  @override
  List<Object?> get props => [clipTitle, clipId];
}

// === REVERSE ===

/// Request reverse rendering for the clip with [clipId].
class ClipEditorClipReverseRequested extends ClipEditorEvent {
  const ClipEditorClipReverseRequested({required this.clipId});

  final String clipId;

  @override
  List<Object?> get props => [clipId];
}

// === STABILIZE ===

/// Toggle stabilization for the clip with [clipId]: steady its shake when it
/// is not stabilized, restore its unstabilized footage when it is.
class ClipEditorClipStabilizeRequested extends ClipEditorEvent {
  const ClipEditorClipStabilizeRequested({required this.clipId});

  final String clipId;

  @override
  List<Object?> get props => [clipId];
}

// === BOOMERANG ===

/// Toggle the boomerang of the clip with [clipId]: render it to play forward
/// and then backward when it is not a boomerang, restore the clip it was made
/// from when it is.
class ClipEditorClipBoomerangRequested extends ClipEditorEvent {
  const ClipEditorClipBoomerangRequested({required this.clipId});

  final String clipId;

  @override
  List<Object?> get props => [clipId];
}

/// Turn the clips selected in multi-select into one boomerang that plays all
/// of them forward and then all of them backward.
///
/// A single selected clip toggles as [ClipEditorClipBoomerangRequested] does.
/// Only a selection of neighbouring clips can bounce; see
/// [ClipEditorState.canBoomerangSelection].
class ClipEditorSelectedClipsBoomerangRequested extends ClipEditorEvent {
  const ClipEditorSelectedClipsBoomerangRequested();
}

// === TRANSFORM ===

/// Request that the clip with [clipId] be re-rendered with [transform]
/// (crop / 90°-rotation / flip) baked into a new file.
class ClipEditorClipTransformRequested extends ClipEditorEvent {
  const ClipEditorClipTransformRequested({
    required this.clipId,
    required this.transform,
  });

  final String clipId;
  final ExportTransform transform;

  @override
  List<Object?> get props => [clipId, transform];
}

/// Request that the still at [frameIndex] of the stop-motion clip [clipId] be
/// replaced by [imageBytes] — the crop / rotate / flip the image editor just
/// rasterized.
///
/// The bytes travel through the bloc rather than being written by the screen
/// that produced them: persisting them is data-layer work, and the UI reaches
/// the file system through here (see `.claude/rules/architecture.md`).
class ClipEditorStopMotionFrameTransformed extends ClipEditorEvent {
  const ClipEditorStopMotionFrameTransformed({
    required this.clipId,
    required this.frameIndex,
    required this.imageBytes,
  });

  final String clipId;
  final int frameIndex;
  final Uint8List imageBytes;

  @override
  List<Object?> get props => [clipId, frameIndex, imageBytes];
}

// === CHROMA KEY ===

/// Request that the clip with [clipId] be re-rendered with [chromaKey] (its
/// green screen and whatever replaces it) baked into a new file.
///
/// Baking on confirm rather than carrying the key on the clip keeps one source
/// of truth: afterwards the clip is ordinary footage, so preview, timeline
/// thumbnails and export all agree.
class ClipEditorChromaKeyRequested extends ClipEditorEvent {
  const ClipEditorChromaKeyRequested({
    required this.clipId,
    required this.chromaKey,
  });

  final String clipId;
  final ClipChromaKey chromaKey;

  @override
  List<Object?> get props => [clipId, chromaKey];
}

/// Request that the clip with [clipId] drop its baked green screen.
///
/// Restores the footage the key was applied to, which the clip kept — so this
/// costs no render, unlike applying one.
class ClipEditorChromaKeyRemoved extends ClipEditorEvent {
  const ClipEditorChromaKeyRemoved(this.clipId);

  final String clipId;

  @override
  List<Object?> get props => [clipId];
}

/// Bake the key into every clip recorded with the color mask that still
/// waits for it — see [DivineVideoClip.captureChromaKey].
///
/// The recorder only previews the key and writes the raw camera footage, so
/// this is where a chroma-key take becomes the composite the user saw.
/// Dispatched once the editor holds its clips, and again whenever clips join
/// it; clips without a pending key are left alone, so a repeat is cheap.
class ClipEditorCapturedChromaKeysBakeRequested extends ClipEditorEvent {
  const ClipEditorCapturedChromaKeysBakeRequested();
}

// === STYLE ===

/// Request that every clip in [clipIds] take on [style] (#10258).
///
/// A color mask that differs is baked into each target in turn, or taken off;
/// the other settings are written once those renders are done, so the whole
/// paste reaches the widget layer as one [ClipStylePasteResult] and becomes
/// one undo step.
class ClipEditorStylePasteRequested extends ClipEditorEvent {
  const ClipEditorStylePasteRequested({
    required this.clipIds,
    required this.style,
  });

  final List<String> clipIds;
  final ClipStyle style;

  @override
  List<Object?> get props => [clipIds, style];
}

// === DETACH ===

/// Lift the clip with [clipId] out of the timeline so it can be placed freely
/// on the canvas as a layer.
///
/// [replacement] decides what happens to the slot it leaves behind: `null`
/// closes the gap (every later clip moves earlier), a fill renders a still that
/// keeps the slot open for the clip now floating over it.
///
/// The bloc owns the clip-list mutation and the placeholder render; the widget
/// layer consumes [ClipDetachResult] to add the layer and commit both changes
/// to editor history as one entry.
class ClipEditorClipDetachRequested extends ClipEditorEvent {
  const ClipEditorClipDetachRequested({required this.clipId, this.replacement});

  final String clipId;
  final ClipPlaceholderFill? replacement;

  @override
  List<Object?> get props => [clipId, replacement];
}

// === SPLIT-SCREEN LAYOUT ===

/// Put [clip], the clip a split-screen layout was rendered into, on the
/// timeline after the clip under [playhead], or at the seam it is on.
///
/// The layout screen has already rendered it. The widget layer consumes
/// [ClipSplitScreenLayoutResult] to commit the insertion to editor history.
class ClipEditorSplitScreenLayoutInserted extends ClipEditorEvent {
  const ClipEditorSplitScreenLayoutInserted({
    required this.clip,
    required this.playhead,
  });

  final DivineVideoClip clip;

  /// Where the playhead was when the layout screen opened.
  final Duration playhead;

  @override
  List<Object?> get props => [clip, playhead];
}

// === FREEZE FRAME ===

/// Hold the frame of the clip with [clipId] at [position] still for a beat,
/// then let the clip continue.
///
/// [position] is the playhead's offset into the clip in source time, measured
/// from its trimmed start — the coordinate a split takes. Captured at dispatch
/// so a queued request still freezes the frame the user was looking at.
///
/// The bloc renders the still and puts it on the timeline, cutting the clip
/// there unless the playhead sits on its first or last frame; the widget layer
/// consumes [ClipFreezeFrameResult] to commit the change to editor history.
class ClipEditorFreezeFrameRequested extends ClipEditorEvent {
  const ClipEditorFreezeFrameRequested({
    required this.clipId,
    required this.position,
  });

  final String clipId;
  final Duration position;

  @override
  List<Object?> get props => [clipId, position];
}

/// Re-render the backdrop the placeholder clip with [clipId] holds, filling it
/// with [fill] instead.
///
/// Changes an existing slot rather than creating one: the clip keeps its id,
/// its length and its position, so nothing on the timeline moves and no marker
/// needs rebasing — only the still it shows is replaced. That is what lets a
/// colour be re-picked, or a colour swapped for a photo, after the detach that
/// created the slot.
class ClipEditorPlaceholderFillRequested extends ClipEditorEvent {
  const ClipEditorPlaceholderFillRequested({
    required this.clipId,
    required this.fill,
  });

  final String clipId;
  final ClipPlaceholderFill fill;

  @override
  List<Object?> get props => [clipId, fill];
}

/// Bake [transform] into [clip], which already left the timeline and now lives
/// in the canvas layer [layerId].
///
/// A detached clip is not in [ClipEditorState.clips], so it travels with the
/// event rather than being looked up — and the rendered result goes back out
/// through [DetachedClipTransformResult] instead of being swapped into the
/// clip list. Everything else matches [ClipEditorClipTransformRequested]: the
/// same render and the same progress stream.
class ClipEditorDetachedClipTransformRequested extends ClipEditorEvent {
  const ClipEditorDetachedClipTransformRequested({
    required this.layerId,
    required this.clip,
    required this.transform,
  });

  final String layerId;
  final DivineVideoClip clip;
  final ExportTransform transform;

  @override
  List<Object?> get props => [layerId, clip, transform];
}

/// Put [clip], which the canvas layer [layerId] carries, back onto the
/// timeline — the way back from [ClipEditorClipDetachRequested].
///
/// [sourceOffset] and [window] describe the stretch of the clip the layer
/// shows, and only that stretch comes back. It takes the slot of the
/// placeholder [placeholderClipId] if that is still on the timeline, and
/// otherwise joins at [playhead].
///
/// The bloc owns the clip-list change; removing the layer and writing both to
/// editor history as one entry is the widget layer's half, driven by
/// [ClipEditorState.lastDetachedClipReattachResult] — the same split a detach
/// uses, in reverse.
class ClipEditorDetachedClipReattachRequested extends ClipEditorEvent {
  const ClipEditorDetachedClipReattachRequested({
    required this.layerId,
    required this.clip,
    required this.playhead,
    this.sourceOffset = Duration.zero,
    this.window,
    this.placeholderClipId,
    this.chromaKey,
    this.bakedChromaKey,
  });

  final String layerId;
  final DivineVideoClip clip;

  /// Timeline position the clip joins at when its slot is gone.
  final Duration playhead;

  /// Where the layer starts inside the clip, in playback time.
  final Duration sourceOffset;

  /// How long the layer's bar runs, or `null` for to the clip's end.
  final Duration? window;

  /// Id of the placeholder that took the clip's slot, or `null` when the gap
  /// was closed.
  final String? placeholderClipId;

  /// The green screen the layer applies live, or `null` for none.
  final ClipChromaKey? chromaKey;

  /// The key the clip had baked into its file before it was detached, or
  /// `null` when it had none, kept it, or a crop on the canvas dropped it.
  final DetachedClipBakedChromaKey? bakedChromaKey;

  @override
  List<Object?> get props => [
    layerId,
    clip,
    playhead,
    sourceOffset,
    window,
    placeholderClipId,
    chromaKey,
    bakedChromaKey,
  ];
}

// === VOLUME ===

/// Update the volume of a clip by its ID.
///
/// [volume] is clamped to [0.0, VideoEditorConstants.volumeMax] by the
/// handler.
class ClipEditorClipVolumeChanged extends ClipEditorEvent {
  const ClipEditorClipVolumeChanged({
    required this.clipId,
    required this.volume,
  });

  final String clipId;
  final double volume;

  @override
  List<Object?> get props => [clipId, volume];
}

/// Set the same [volume] on every clip.
/// [volume] is clamped to [0.0, VideoEditorConstants.volumeMax] by the
/// handler.
class ClipEditorAllClipsVolumeChanged extends ClipEditorEvent {
  const ClipEditorAllClipsVolumeChanged({required this.volume});

  final double volume;

  @override
  List<Object?> get props => [volume];
}

// === IMPORT FROM CLIP LIBRARY ===

/// Adds clips the user picked in the library to the composition.
///
/// [clips] arrive in selection order, exactly as the library handed them
/// over; the handler drops unreadable stills and decides how each clip joins
/// the timeline. The composition's kind never changes: a video composition
/// renders a picked stop-motion set into a clip, a stop-motion composition
/// samples a picked video clip into stills at its own hold (and brings the
/// clip's sound along as a track), and a set merges into the frames clip.
///
/// [audioTitle] names the sound track a sampled clip contributes. Localized
/// by the widget layer, which is the only place that can read the copy.
class ClipEditorLibraryClipsImportRequested extends ClipEditorEvent {
  const ClipEditorLibraryClipsImportRequested(this.clips, {this.audioTitle});

  final List<DivineVideoClip> clips;
  final String? audioTitle;

  @override
  List<Object?> get props => [clips, audioTitle];
}

// === SAVE TO CLIP LIBRARY ===

/// Save the clip with [clipId] to the persistent clip library as a standalone
/// clip, so its trimmed section can be reused in an unrelated project (#5322).
///
/// The bloc re-encodes the trim window into its own file and persists it,
/// emitting a [ClipLibrarySaveResult] one-shot signal for the widget layer to
/// surface. The timeline is left untouched — this only ever adds a copy to the
/// library.
///
/// [clipId] binds the request to a specific clip, captured at dispatch time so
/// the save still targets the intended clip if the user selects another one
/// while the render is running.
///
/// [overlays] is the editor's overlay state captured at dispatch time, spanning
/// the whole composition; the handler windows it down to this clip's slice. The
/// widget layer captures it because only it can reach the editor — see
/// `ProImageEditorState.captureOverlaySnapshot`. `null` renders the bare video.
///
/// [audioTracks] are the session's sounds at dispatch time. Only a track that
/// Extract audio took from this clip is used, to give the saved clip its sound
/// back — see `VideoEditorClipLibrarySaveService.withExtractedSound`.
class ClipEditorSaveClipToLibraryRequested extends ClipEditorEvent {
  const ClipEditorSaveClipToLibraryRequested({
    required this.clipId,
    this.overlays,
    this.audioTracks = const [],
  });

  final String clipId;
  final EditorOverlaySnapshot? overlays;
  final List<AudioEvent> audioTracks;

  @override
  List<Object?> get props => [clipId, overlays, audioTracks];
}

/// Mirrors the loop operation into the shared pending-operation guard.
final class ClipEditorLoopRepairPendingChanged extends ClipEditorEvent {
  const ClipEditorLoopRepairPendingChanged(this.pending);
  final bool pending;
  @override
  List<Object?> get props => [pending];
}

/// Publishes a verified composition in one emission after checking its source.
final class ClipEditorLoopRepairApplied extends ClipEditorEvent {
  ClipEditorLoopRepairApplied({
    required List<DivineVideoClip> expectedClips,
    required this.result,
    required this.operationId,
  }) : expectedClips = List.unmodifiable(expectedClips);
  final List<DivineVideoClip> expectedClips;
  final LoopRepairResult result;
  final String operationId;
  @override
  List<Object?> get props => [expectedClips, result, operationId];
}
