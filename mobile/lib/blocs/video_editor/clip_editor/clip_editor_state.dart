part of 'clip_editor_bloc.dart';

/// State for the clip editor screen.
///
/// Manages clip selection, editing mode, and local clip mutations.
///
/// Clip mutations happen locally in this state. The widget layer
/// mirrors the clip list back to the Riverpod provider from editor
/// history.
class ClipEditorState extends Equatable {
  const ClipEditorState({
    this.clips = const [],
    this.maxOutputDuration = VideoEditorConstants.maxDuration,
    this.savesOnly = false,
    this.seriesCuts = const [],
    this.seriesCutsRevision = 0,
    this.currentClipIndex = 0,
    this.splitPosition = Duration.zero,
    this.isEditing = false,
    this.isTrimDragging = false,
    this.clipsVolumeRevision = 0,
    this.lastSplit,
    this.trimPosition,
    this.trimmingClipId,
    this.isExtractingAudio = false,
    this.extractingAudioClipId,
    this.extractedAudioClipIds = const {},
    this.lastAudioExtraction,
    this.isSplitting = false,
    this.splittingClipId,
    this.lastSplitFailure,
    this.isReversing = false,
    this.reversingClipId,
    this.lastReverseResult,
    this.isStabilizing = false,
    this.isRepairingLoop = false,
    this.lastLoopRepair,
    this.stabilizingClipId,
    this.stabilizeRenderId,
    this.stabilizeProgress,
    this.lastStabilizeResult,
    this.isBoomeranging = false,
    this.boomerangingClipId,
    this.boomerangRenderId,
    this.lastBoomerangResult,
    this.isTransforming = false,
    this.transformingClipId,
    this.lastTransformResult,
    this.isChromaKeying = false,
    this.chromaKeyingClipId,
    this.chromaKeyingRenderId,
    this.lastChromaKeyResult,
    this.isBakingCapturedChromaKeys = false,
    this.capturedChromaKeyRenderId,
    this.lastCapturedChromaKeyBakeResult,
    this.isPastingClipStyle = false,
    this.clipStylePasteRenderId,
    this.lastClipStylePasteResult,
    this.isMultiSelectMode = false,
    this.selectedClipIds = const {},
    this.isMerging = false,
    this.mergingRenderId,
    this.lastMergeResult,
    this.lastClipsRemovedResult,
    this.isSavingClipToLibrary = false,
    this.savingClipToLibraryClipId,
    this.lastClipLibrarySave,
    this.selectedFrameIndex,
    this.selectedFrameIndexes = const {},
    this.isDetaching = false,
    this.detachingClipId,
    this.detachingRenderId,
    this.lastDetachResult,
    this.lastDetachedClipTransformResult,
    this.lastDetachedClipReattachResult,
    this.isRefillingPlaceholder = false,
    this.refillingPlaceholderClipId,
    this.refillingPlaceholderRenderId,
    this.lastPlaceholderFillResult,
    this.isFreezingFrame = false,
    this.freezingFrameClipId,
    this.freezingFrameRenderId,
    this.lastFreezeFrameResult,
    this.lastSplitScreenLayoutResult,
    this.isImportingLibraryClips = false,
    this.libraryImportRenderId,
    this.libraryImportProgress,
    this.lastLibraryImportResult,
    this.soundLock,
    this.soundLockTrimBase,
    this.lastSoundFitResult,
  });

  /// Local copy of clips managed by this editor session.
  final List<DivineVideoClip> clips;

  /// Where the export of this session stops: one video's
  /// [VideoEditorConstants.maxDuration], a 60s recording's minute, which is
  /// posted as a series of parts, or the length of a published series that is
  /// made into one video.
  final Duration maxOutputDuration;

  /// Whether the session's video is only saved or shared, never posted; see
  /// `ClipManagerState.savesOnly`.
  final bool savesOnly;

  /// Whether the session's video is posted as a series of parts.
  bool get postsAsSeries =>
      !savesOnly && maxOutputDuration > VideoEditorConstants.maxDuration;

  /// Where the user cut this session's series into parts, as positions in
  /// the rendered video; empty cuts it every
  /// [VideoEditorConstants.seriesPartDuration]. See `videoSeriesPartWindows`.
  final List<Duration> seriesCuts;

  /// Goes up each time the user edits [seriesCuts], so the widget layer
  /// writes the edit into the undo history, and only then.
  final int seriesCutsRevision;

  /// Index of the currently active/selected clip (0-based).
  final int currentClipIndex;

  /// Position where a clip split operation will occur.
  final Duration splitPosition;

  /// Whether the editor is in editing mode (e.g., trimming, adjusting).
  final bool isEditing;

  /// Whether a trim handle is currently being dragged.
  final bool isTrimDragging;

  /// Incremented each time a clip's playback volume changes.
  ///
  /// `DivineVideoClip` equality is identity-based, so a volume-only update
  /// on a clip would produce a distinct `clips` list (via `copyWith`) and
  /// Equatable would detect it. However, the canvas `BlocListener` that
  /// fires for clip list changes also rebuilds the composite player — which
  /// is correct but expensive. This counter lets a lightweight, dedicated
  /// volume-history listener fire without touching that heavier path.
  final int clipsVolumeRevision;

  /// Last completed split operation. Consumed by the timeline strip
  /// to seed the new clips' thumbnail notifiers from the source clip
  /// — avoiding a flash of placeholder/wrong-range thumbnails.
  ///
  /// Identity-compared (not value-compared) so each split delivers a
  /// fresh signal even when fields happen to repeat.
  final ClipSplitEvent? lastSplit;

  /// The live position of the trim handle being dragged, measured on the
  /// untrimmed timeline of [trimmingClipId].
  ///
  /// Set while a trim gesture is active; `null` when no trim is in progress.
  final Duration? trimPosition;

  /// The ID of the clip currently being trimmed.
  ///
  /// Non-`null` while a trim gesture is active. Allows the preview
  /// player to switch to a single-clip view of the trimmed clip so
  /// [trimPosition] (which is relative to that clip's untrimmed
  /// timeline) seeks to the correct frame.
  final String? trimmingClipId;

  /// Whether an audio extraction operation is currently running.
  final bool isExtractingAudio;

  /// The ID of the clip whose audio is currently being extracted.
  ///
  /// Non-`null` while [isExtractingAudio] is `true`. Lets the controls
  /// disable audio-dependent actions (Speed) only for the affected clip, so
  /// switching to and operating on a different clip stays unblocked.
  final String? extractingAudioClipId;

  /// IDs of clips whose audio has been extracted (and muted) this session.
  ///
  /// Used to dedupe a queued re-extraction: with the `sequential()`
  /// transformer a second Extract tap on a clip queues behind the first, and
  /// without this guard the second run would re-mute the already-muted clip
  /// and emit a second [ClipAudioExtractionSuccess], adding a duplicate audio
  /// track. A manual un-mute (volume > 0) lifts the guard, so a deliberate
  /// re-extraction still works.
  final Set<String> extractedAudioClipIds;

  /// Whether a split operation is currently in progress.
  final bool isSplitting;

  /// The ID of the clip currently being split.
  ///
  /// Non-`null` while [isSplitting] is `true`. Lets the controls disable
  /// Split only for the affected clip, leaving other clips unblocked.
  final String? splittingClipId;

  /// One-shot signal emitted when a split operation fails.
  ///
  /// Identity-compared so the [BlocListener] in the scaffold fires exactly
  /// once per failure even if the same error type repeats.
  final ClipSplitFailure? lastSplitFailure;

  /// Last completed audio extraction result. Consumed by the widget layer
  /// to write history (on success) or show an error snackbar (on failure).
  ///
  /// Identity-compared (not value-compared) so each extraction delivers a
  /// fresh signal even when fields happen to repeat.
  final ClipAudioExtractionResult? lastAudioExtraction;

  /// Whether a reverse render operation is currently running.
  final bool isReversing;

  /// Clip ID used as the render-progress stream key while reversing.
  final String? reversingClipId;

  /// Last completed reverse-render result.
  ///
  /// Consumed by the widget layer to persist clip history after a successful
  /// reverse render.
  final ClipReverseResult? lastReverseResult;

  /// Whether a clip is being stabilized, or its stabilization undone.
  final bool isStabilizing;

  final bool isRepairingLoop;
  final ClipLoopRepairResult? lastLoopRepair;

  /// The clip being stabilized while [isStabilizing].
  final String? stabilizingClipId;

  /// The render task the progress overlay follows while [isStabilizing] and
  /// [stabilizeProgress] has nothing to report.
  final String? stabilizeRenderId;

  /// How far the running stabilization is, 0..1, or `null` while the step it
  /// is on reports none.
  final double? stabilizeProgress;

  /// Last completed stabilization result.
  ///
  /// Consumed by the widget layer to reload the clip after a success and to
  /// report a failure.
  final ClipStabilizeResult? lastStabilizeResult;

  /// Whether a boomerang is rendering, for one clip or for the clips selected
  /// in multi-select.
  final bool isBoomeranging;

  /// The clip whose boomerang renders while [isBoomeranging], or `null` while
  /// a selection of clips bounces as one.
  final String? boomerangingClipId;

  /// The render task the progress overlay follows while [isBoomeranging].
  /// A selection moves it from the merge of the clips on to their boomerang.
  final String? boomerangRenderId;

  /// Last completed boomerang result.
  ///
  /// Consumed by the widget layer to commit the clip list to editor history
  /// (on success) or to report why nothing changed.
  final ClipBoomerangResult? lastBoomerangResult;

  /// Whether a transform (crop/rotate/flip) render operation is running.
  final bool isTransforming;

  /// Render id used as the render-progress stream key while transforming.
  ///
  /// Namespaced from the clip id (`<clipId>_transform`) so it can't collide
  /// with a concurrent reverse render keyed on the same clip id.
  final String? transformingClipId;

  /// Last completed transform-render result.
  ///
  /// Consumed by the widget layer to surface failures. Success is handled by
  /// the canvas player-sync listener that reacts to the swapped clip file.
  final ClipTransformResult? lastTransformResult;

  /// Whether a green screen is currently being baked into a clip's file.
  final bool isChromaKeying;

  /// Id of the clip whose green screen is baking, or `null`.
  ///
  /// Lets a clip's own editor tell "my bake is running" from "some other
  /// clip's bake is running" without reaching for the service that named it.
  final String? chromaKeyingClipId;

  /// Render id of the bake in flight, or `null`.
  ///
  /// The UI subscribes to the renderer's progress stream under this id.
  final String? chromaKeyingRenderId;

  /// Outcome of the last chroma-key bake. Compared by identity so the same
  /// outcome twice in a row still surfaces.
  final ChromaKeyResult? lastChromaKeyResult;

  /// Whether clips recorded with the color mask are having the key they were
  /// recorded with baked in.
  ///
  /// Kept apart from [isChromaKeying], which belongs to the chroma-key
  /// screen of one clip and its own blocking overlay: this runs over the whole
  /// editor as it opens, before anyone has picked a clip.
  final bool isBakingCapturedChromaKeys;

  /// Render id of the recorded clip currently being baked, or `null`. Moves
  /// on clip by clip, so the progress follows the render actually running.
  final String? capturedChromaKeyRenderId;

  /// Outcome of the last pass over recorded chroma-key clips. Compared by
  /// identity so the same outcome twice in a row still surfaces.
  final CapturedChromaKeyBakeResult? lastCapturedChromaKeyBakeResult;

  /// Whether a pasted style is being put on clips.
  ///
  /// Only takes a while when it carries a color mask, which is rendered into
  /// each target in turn.
  final bool isPastingClipStyle;

  /// Render id of the color mask a paste is baking, or `null`. Moves on clip
  /// by clip, so the progress follows the render actually running.
  final String? clipStylePasteRenderId;

  /// Outcome of the last style paste. Compared by identity so the same
  /// outcome twice in a row still surfaces.
  final ClipStylePasteResult? lastClipStylePasteResult;

  /// Whether the timeline is in multi-select mode — tapping a clip toggles its
  /// membership in [selectedClipIds] instead of entering single-clip editing.
  final bool isMultiSelectMode;

  /// IDs of the clips currently selected in multi-select mode. Keyed by id so
  /// the selection survives reorder and re-render.
  final Set<String> selectedClipIds;

  /// Whether a merge (concat) render operation is currently running.
  final bool isMerging;

  /// Render id used as the render-progress stream key while merging.
  final String? mergingRenderId;

  /// Last completed merge-render result.
  ///
  /// Consumed by the widget layer to commit the merged clip list to editor
  /// history (on success) or surface a failure snackbar.
  final ClipMergeResult? lastMergeResult;

  /// One-shot signal emitted after a multi-select removal.
  ///
  /// The BLoC owns the clip-list mutation; the widget layer consumes this to
  /// rebase timeline markers and commit the new clip list to editor history.
  final ClipsRemovedResult? lastClipsRemovedResult;

  /// Whether a save-to-clip-library re-encode is currently running.
  final bool isSavingClipToLibrary;

  /// Id of the clip being saved to the library.
  ///
  /// Non-`null` while [isSavingClipToLibrary] is `true`. Save is disabled on
  /// every clip while a save runs (only one heavy re-encode at a time); this
  /// id picks which clip shows the in-flight spinner versus a plain disabled
  /// button. The user can still select and edit other clips meanwhile.
  final String? savingClipToLibraryClipId;

  /// Last completed save-to-clip-library result.
  ///
  /// Consumed by the widget layer to surface a success/failure snackbar.
  final ClipLibrarySaveResult? lastClipLibrarySave;

  /// Whether a clip is currently being detached from the timeline.
  ///
  /// Only true while the placeholder still is rendering — a detach that closes
  /// the gap instead needs no render and completes within the handler.
  final bool isDetaching;

  /// Id of the clip being detached. Non-`null` while [isDetaching] is `true`,
  /// so the action bar can show the spinner on the clip it belongs to.
  final String? detachingClipId;

  /// Render id keying the placeholder encoder's progress stream, namespaced
  /// from the clip id (`<clipId>_detach`) so it cannot collide with another
  /// render on the same clip.
  final String? detachingRenderId;

  /// Last completed detach result.
  ///
  /// Consumed by the widget layer, which owns the half the BLoC cannot do:
  /// adding the clip to the canvas as a layer, and committing the new clip
  /// list plus that layer to editor history as one undoable entry.
  final ClipDetachResult? lastDetachResult;

  /// Whether a placeholder's backdrop is currently being re-rendered.
  ///
  /// Distinct from [isDetaching] even though both encode the same kind of
  /// still: this one changes a slot that is already filled, so nothing leaves
  /// the timeline and the wait is labelled differently.
  final bool isRefillingPlaceholder;

  /// Id of the placeholder clip whose backdrop is being re-rendered.
  /// Non-`null` while [isRefillingPlaceholder] is `true`.
  final String? refillingPlaceholderClipId;

  /// Render id keying the backdrop encoder's progress stream, namespaced from
  /// the clip id (`<clipId>_placeholder`) so it cannot collide with another
  /// render on the same clip.
  final String? refillingPlaceholderRenderId;

  /// Last completed backdrop change.
  ///
  /// Consumed by the widget layer to surface a failure snackbar; success needs
  /// nothing there, because the swapped clip file drives the canvas through
  /// the same player-sync listener a transform goes through.
  final ClipPlaceholderFillResult? lastPlaceholderFillResult;

  /// Whether the still for a freeze frame is currently rendering.
  final bool isFreezingFrame;

  /// Id of the clip a frame is being frozen from. Non-`null` while
  /// [isFreezingFrame] is `true`, so the action bar can show the spinner on
  /// the clip it belongs to.
  final String? freezingFrameClipId;

  /// Render id keying the freeze encoder's progress stream, namespaced from
  /// the clip id (`<clipId>_freeze`) so it cannot collide with another render
  /// on the same clip.
  final String? freezingFrameRenderId;

  /// Last completed freeze frame.
  ///
  /// Consumed by the widget layer, which commits a success to editor history
  /// and surfaces a failure snackbar.
  final ClipFreezeFrameResult? lastFreezeFrameResult;

  /// Last split-screen layout clip placed on the timeline.
  ///
  /// Consumed by the widget layer, which commits it to editor history.
  final ClipSplitScreenLayoutResult? lastSplitScreenLayoutResult;

  /// Whether library clips are being converted so they can join the timeline.
  ///
  /// Only true while a stop-motion set picked into a video composition is
  /// assembled into an mp4, or a video clip picked into a stop-motion
  /// composition is sampled into stills. Sets merging into a stop-motion
  /// composition, and plain video clips joining a video one, complete within
  /// the handler.
  final bool isImportingLibraryClips;

  /// Render id of the clip being converted, or `null`. Moves on to each clip
  /// in turn when several were picked, so the overlay follows whichever
  /// conversion is actually running. A set assembling into an mp4 reports
  /// under this id on the plugin's progress stream.
  final String? libraryImportRenderId;

  /// Share of a clip's sampling into stills done so far (0.0 to 1.0), or
  /// `null` when the running conversion reports on the plugin's progress
  /// stream instead. The decoder hands progress back with each frame rather
  /// than under the render id, so the bloc carries it for the overlay.
  final double? libraryImportProgress;

  /// Last completed library import.
  ///
  /// Consumed by the widget layer to commit the grown clip list to editor
  /// history (on success) or surface a failure snackbar.
  final ClipLibraryImportResult? lastLibraryImportResult;

  /// The sound the video's length is locked to, or `null` when it is not.
  ///
  /// Kept while the lock pauses, so an undo that brings the fitted clips and
  /// the sound back resumes it; see [isLockedToSound].
  final ClipSoundLock? soundLock;

  /// The clips as they were when a trim drag started on a video locked to a
  /// sound, or `null` outside such a drag.
  ///
  /// Every update of the drag spreads its change against this snapshot, so
  /// where the other clips land depends on where the handle is, not on the
  /// path it took.
  final List<DivineVideoClip>? soundLockTrimBase;

  /// Last fit of the clips to a sound.
  ///
  /// Consumed by the widget layer, which commits a fit to editor history and
  /// tells the user what happened.
  final ClipSoundFitResult? lastSoundFitResult;

  /// Last completed transform render of a clip that already left the timeline.
  ///
  /// Separate from [lastTransformResult] because the two land in different
  /// places: a timeline clip's new file is swapped into [clips] here, while a
  /// detached clip lives in a canvas layer this BLoC cannot reach — so the
  /// result carries the clip out to the widget layer, which writes it back
  /// onto the layer and into editor history.
  final DetachedClipTransformResult? lastDetachedClipTransformResult;

  /// Last detached clip put back onto the timeline.
  ///
  /// Consumed by the widget layer, which removes the layer the clip came off
  /// and commits that together with [clips] as one history entry.
  final DetachedClipReattachResult? lastDetachedClipReattachResult;

  /// Index of the currently selected still in a frames-only stop-motion clip,
  /// or `null` when no frame is selected (or the composition is not
  /// stop-motion). Drives the per-frame action bar and tile highlight.
  final int? selectedFrameIndex;

  /// Indexes of the stills selected while [isMultiSelectMode] is active on a
  /// stop-motion composition — the frame counterpart of [selectedClipIds].
  /// Always empty outside frame multi-select.
  final Set<int> selectedFrameIndexes;

  /// Total wall-clock duration of all clips (respecting trim and playback speed).
  Duration get totalDuration => compositionDuration(clips);

  /// Whether a trim of one clip is spread across the others so the video
  /// keeps ending with its sound.
  ///
  /// The lock pauses, without being released, while the video and its sound
  /// no longer end together: after an undo, a clip added or removed, a speed
  /// change, or the sound trimmed or deleted. It resumes once they do again.
  bool get isLockedToSound {
    final lock = soundLock;
    if (lock == null || !lock.soundEndsWithLock) return false;
    return canFitClipsToSound(clips) && clipsFitSoundEnd(clips, lock.duration);
  }

  /// What the action bar of [sound] offers for fitting the clips to it:
  /// releasing the lock when the video is locked to it, fitting when the
  /// video runs as long as the sound or longer, and nothing otherwise.
  SoundFitOffer soundFitOfferFor(AudioEvent sound) {
    if (soundLock?.soundId == sound.id && isLockedToSound) {
      return SoundFitOffer.locked;
    }
    final end = soundFitEndOf(sound);
    if (end == null ||
        !isSoundFitTarget(sound) ||
        !canFitClipsToSound(clips) ||
        end < soundFitTolerance) {
      return SoundFitOffer.none;
    }
    return soundFitOutputDuration(clips) - end >= -soundFitTolerance
        ? SoundFitOffer.fit
        : SoundFitOffer.none;
  }

  /// Whether the clips selected in multi-select can bounce as one boomerang:
  /// neighbours on the timeline, since the way back has to retrace exactly
  /// the way there.
  ///
  /// One clip on its own toggles as the clip toolbar does, so it has to be
  /// footage rather than a still and must not wait for its recorded green
  /// screen to bake. Several are merged first, and the merge bakes such a key
  /// before it renders.
  bool get canBoomerangSelection {
    final indexes = [
      for (var i = 0; i < clips.length; i++)
        if (selectedClipIds.contains(clips[i].id)) i,
    ];
    if (indexes.isEmpty || indexes.last - indexes.first + 1 != indexes.length) {
      return false;
    }
    if (indexes.length > 1) return true;
    final clip = clips[indexes.single];
    return clip.canBoomerang && !clip.hasPendingCaptureChromaKey;
  }

  /// Why the loop cannot be aligned whatever its pictures show, or `null` for
  /// a video as long as one post with no other edit running.
  LoopUnavailableReason? get loopUnavailableReason {
    if (hasPendingClipOperation) return .busy;
    if (clips.isEmpty) return .unsupported;
    if (maxOutputDuration > VideoEditorConstants.maxDuration &&
        totalDuration > VideoEditorConstants.maxDuration) {
      return .tooLong;
    }
    return null;
  }

  /// Whether [clip] can be split at [position], measured from its trimmed
  /// start. A still has nothing to split, and neither half may be too short.
  bool canSplit(DivineVideoClip clip, Duration position) =>
      !isSplitting &&
      !clip.isPlaceholder &&
      !clip.isFreezeFrame &&
      VideoEditorSplitService.isValidSplitPosition(clip, position);

  /// Whether an asynchronous clip operation may still publish a composition.
  /// A temporary loop trim must not enter that operation's saved snapshot.
  bool get hasPendingClipOperation =>
      isRepairingLoop || hasPendingMediaOperation;

  /// Other native edits must not race a loop replacement.
  bool get hasPendingMediaOperation =>
      isExtractingAudio ||
      isSplitting ||
      isReversing ||
      isStabilizing ||
      isBoomeranging ||
      isTransforming ||
      isChromaKeying ||
      isBakingCapturedChromaKeys ||
      isPastingClipStyle ||
      isMerging ||
      isSavingClipToLibrary ||
      isDetaching ||
      isRefillingPlaceholder ||
      isFreezingFrame ||
      isImportingLibraryClips;

  /// Creates a copy with the given fields replaced.
  ClipEditorState copyWith({
    List<DivineVideoClip>? clips,
    Duration? maxOutputDuration,
    bool? savesOnly,
    List<Duration>? seriesCuts,
    int? seriesCutsRevision,
    int? currentClipIndex,
    Duration? splitPosition,
    bool? isEditing,
    bool? isTrimDragging,
    int? clipsVolumeRevision,
    ClipSplitEvent? lastSplit,
    bool clearLastSplit = false,
    Duration? trimPosition,
    bool clearTrimPosition = false,
    String? trimmingClipId,
    bool clearTrimmingClipId = false,
    bool? isExtractingAudio,
    String? extractingAudioClipId,
    bool clearExtractingAudioClipId = false,
    Set<String>? extractedAudioClipIds,
    ClipAudioExtractionResult? lastAudioExtraction,
    bool? isSplitting,
    String? splittingClipId,
    bool clearSplittingClipId = false,
    ClipSplitFailure? lastSplitFailure,
    bool? isReversing,
    String? reversingClipId,
    bool clearReversingClipId = false,
    ClipReverseResult? lastReverseResult,
    bool? isBoomeranging,
    String? boomerangingClipId,
    String? boomerangRenderId,
    bool clearBoomerangingClipId = false,
    ClipBoomerangResult? lastBoomerangResult,
    bool? isStabilizing,
    bool? isRepairingLoop,
    ClipLoopRepairResult? lastLoopRepair,
    String? stabilizingClipId,
    bool clearStabilizingClipId = false,
    String? stabilizeRenderId,
    double? stabilizeProgress,
    bool clearStabilizeProgress = false,
    ClipStabilizeResult? lastStabilizeResult,
    bool? isTransforming,
    String? transformingClipId,
    bool? isChromaKeying,
    String? chromaKeyingClipId,
    String? chromaKeyingRenderId,
    bool clearChromaKeyingClipId = false,
    ChromaKeyResult? lastChromaKeyResult,
    bool? isBakingCapturedChromaKeys,
    String? capturedChromaKeyRenderId,
    bool clearCapturedChromaKeyRenderId = false,
    CapturedChromaKeyBakeResult? lastCapturedChromaKeyBakeResult,
    bool? isPastingClipStyle,
    String? clipStylePasteRenderId,
    bool clearClipStylePasteRenderId = false,
    ClipStylePasteResult? lastClipStylePasteResult,
    bool clearTransformingClipId = false,
    ClipTransformResult? lastTransformResult,
    bool? isMultiSelectMode,
    Set<String>? selectedClipIds,
    bool? isMerging,
    String? mergingRenderId,
    bool clearMergingRenderId = false,
    ClipMergeResult? lastMergeResult,
    ClipsRemovedResult? lastClipsRemovedResult,
    bool? isSavingClipToLibrary,
    String? savingClipToLibraryClipId,
    bool clearSavingClipToLibraryClipId = false,
    ClipLibrarySaveResult? lastClipLibrarySave,
    bool? isDetaching,
    String? detachingClipId,
    String? detachingRenderId,
    bool clearDetachingClipId = false,
    ClipDetachResult? lastDetachResult,
    DetachedClipTransformResult? lastDetachedClipTransformResult,
    DetachedClipReattachResult? lastDetachedClipReattachResult,
    bool? isRefillingPlaceholder,
    String? refillingPlaceholderClipId,
    String? refillingPlaceholderRenderId,
    bool clearRefillingPlaceholderClipId = false,
    ClipPlaceholderFillResult? lastPlaceholderFillResult,
    bool? isFreezingFrame,
    String? freezingFrameClipId,
    String? freezingFrameRenderId,
    bool clearFreezingFrameClipId = false,
    ClipFreezeFrameResult? lastFreezeFrameResult,
    ClipSplitScreenLayoutResult? lastSplitScreenLayoutResult,
    int? selectedFrameIndex,
    bool clearSelectedFrameIndex = false,
    Set<int>? selectedFrameIndexes,
    bool? isImportingLibraryClips,
    String? libraryImportRenderId,
    bool clearLibraryImportRenderId = false,
    double? libraryImportProgress,
    bool clearLibraryImportProgress = false,
    ClipLibraryImportResult? lastLibraryImportResult,
    ClipSoundLock? soundLock,
    bool clearSoundLock = false,
    List<DivineVideoClip>? soundLockTrimBase,
    bool clearSoundLockTrimBase = false,
    ClipSoundFitResult? lastSoundFitResult,
  }) {
    return ClipEditorState(
      clips: clips ?? this.clips,
      maxOutputDuration: maxOutputDuration ?? this.maxOutputDuration,
      savesOnly: savesOnly ?? this.savesOnly,
      seriesCuts: seriesCuts ?? this.seriesCuts,
      seriesCutsRevision: seriesCutsRevision ?? this.seriesCutsRevision,
      currentClipIndex: currentClipIndex ?? this.currentClipIndex,
      splitPosition: splitPosition ?? this.splitPosition,
      isEditing: isEditing ?? this.isEditing,
      isTrimDragging: isTrimDragging ?? this.isTrimDragging,
      clipsVolumeRevision: clipsVolumeRevision ?? this.clipsVolumeRevision,
      lastSplit: clearLastSplit ? null : (lastSplit ?? this.lastSplit),
      trimPosition: clearTrimPosition
          ? null
          : (trimPosition ?? this.trimPosition),
      trimmingClipId: clearTrimmingClipId
          ? null
          : (trimmingClipId ?? this.trimmingClipId),
      isExtractingAudio: isExtractingAudio ?? this.isExtractingAudio,
      extractingAudioClipId: clearExtractingAudioClipId
          ? null
          : (extractingAudioClipId ?? this.extractingAudioClipId),
      extractedAudioClipIds:
          extractedAudioClipIds ?? this.extractedAudioClipIds,
      lastAudioExtraction: lastAudioExtraction ?? this.lastAudioExtraction,
      isSplitting: isSplitting ?? this.isSplitting,
      splittingClipId: clearSplittingClipId
          ? null
          : (splittingClipId ?? this.splittingClipId),
      lastSplitFailure: lastSplitFailure ?? this.lastSplitFailure,
      isReversing: isReversing ?? this.isReversing,
      reversingClipId: clearReversingClipId
          ? null
          : (reversingClipId ?? this.reversingClipId),
      lastReverseResult: lastReverseResult ?? this.lastReverseResult,
      isStabilizing: isStabilizing ?? this.isStabilizing,
      isRepairingLoop: isRepairingLoop ?? this.isRepairingLoop,
      lastLoopRepair: lastLoopRepair ?? this.lastLoopRepair,
      stabilizingClipId: clearStabilizingClipId
          ? null
          : (stabilizingClipId ?? this.stabilizingClipId),
      stabilizeRenderId: clearStabilizingClipId
          ? null
          : (stabilizeRenderId ?? this.stabilizeRenderId),
      stabilizeProgress: clearStabilizeProgress
          ? null
          : (stabilizeProgress ?? this.stabilizeProgress),
      lastStabilizeResult: lastStabilizeResult ?? this.lastStabilizeResult,
      isBoomeranging: isBoomeranging ?? this.isBoomeranging,
      boomerangingClipId: clearBoomerangingClipId
          ? null
          : (boomerangingClipId ?? this.boomerangingClipId),
      boomerangRenderId: clearBoomerangingClipId
          ? null
          : (boomerangRenderId ?? this.boomerangRenderId),
      lastBoomerangResult: lastBoomerangResult ?? this.lastBoomerangResult,
      isTransforming: isTransforming ?? this.isTransforming,
      transformingClipId: clearTransformingClipId
          ? null
          : (transformingClipId ?? this.transformingClipId),
      lastTransformResult: lastTransformResult ?? this.lastTransformResult,
      isChromaKeying: isChromaKeying ?? this.isChromaKeying,
      chromaKeyingClipId: clearChromaKeyingClipId
          ? null
          : (chromaKeyingClipId ?? this.chromaKeyingClipId),
      chromaKeyingRenderId: clearChromaKeyingClipId
          ? null
          : (chromaKeyingRenderId ?? this.chromaKeyingRenderId),
      lastChromaKeyResult: lastChromaKeyResult ?? this.lastChromaKeyResult,
      isBakingCapturedChromaKeys:
          isBakingCapturedChromaKeys ?? this.isBakingCapturedChromaKeys,
      capturedChromaKeyRenderId: clearCapturedChromaKeyRenderId
          ? null
          : (capturedChromaKeyRenderId ?? this.capturedChromaKeyRenderId),
      lastCapturedChromaKeyBakeResult:
          lastCapturedChromaKeyBakeResult ??
          this.lastCapturedChromaKeyBakeResult,
      isPastingClipStyle: isPastingClipStyle ?? this.isPastingClipStyle,
      clipStylePasteRenderId: clearClipStylePasteRenderId
          ? null
          : (clipStylePasteRenderId ?? this.clipStylePasteRenderId),
      lastClipStylePasteResult:
          lastClipStylePasteResult ?? this.lastClipStylePasteResult,
      isMultiSelectMode: isMultiSelectMode ?? this.isMultiSelectMode,
      selectedClipIds: selectedClipIds ?? this.selectedClipIds,
      isMerging: isMerging ?? this.isMerging,
      mergingRenderId: clearMergingRenderId
          ? null
          : (mergingRenderId ?? this.mergingRenderId),
      lastMergeResult: lastMergeResult ?? this.lastMergeResult,
      lastClipsRemovedResult:
          lastClipsRemovedResult ?? this.lastClipsRemovedResult,
      isSavingClipToLibrary:
          isSavingClipToLibrary ?? this.isSavingClipToLibrary,
      savingClipToLibraryClipId: clearSavingClipToLibraryClipId
          ? null
          : (savingClipToLibraryClipId ?? this.savingClipToLibraryClipId),
      lastClipLibrarySave: lastClipLibrarySave ?? this.lastClipLibrarySave,
      selectedFrameIndex: clearSelectedFrameIndex
          ? null
          : (selectedFrameIndex ?? this.selectedFrameIndex),
      selectedFrameIndexes: selectedFrameIndexes ?? this.selectedFrameIndexes,
      isDetaching: isDetaching ?? this.isDetaching,
      detachingClipId: clearDetachingClipId
          ? null
          : (detachingClipId ?? this.detachingClipId),
      detachingRenderId: clearDetachingClipId
          ? null
          : (detachingRenderId ?? this.detachingRenderId),
      lastDetachResult: lastDetachResult ?? this.lastDetachResult,
      lastDetachedClipTransformResult:
          lastDetachedClipTransformResult ??
          this.lastDetachedClipTransformResult,
      lastDetachedClipReattachResult:
          lastDetachedClipReattachResult ?? this.lastDetachedClipReattachResult,
      isRefillingPlaceholder:
          isRefillingPlaceholder ?? this.isRefillingPlaceholder,
      refillingPlaceholderClipId: clearRefillingPlaceholderClipId
          ? null
          : (refillingPlaceholderClipId ?? this.refillingPlaceholderClipId),
      refillingPlaceholderRenderId: clearRefillingPlaceholderClipId
          ? null
          : (refillingPlaceholderRenderId ?? this.refillingPlaceholderRenderId),
      lastPlaceholderFillResult:
          lastPlaceholderFillResult ?? this.lastPlaceholderFillResult,
      isFreezingFrame: isFreezingFrame ?? this.isFreezingFrame,
      freezingFrameClipId: clearFreezingFrameClipId
          ? null
          : (freezingFrameClipId ?? this.freezingFrameClipId),
      freezingFrameRenderId: clearFreezingFrameClipId
          ? null
          : (freezingFrameRenderId ?? this.freezingFrameRenderId),
      lastFreezeFrameResult:
          lastFreezeFrameResult ?? this.lastFreezeFrameResult,
      lastSplitScreenLayoutResult:
          lastSplitScreenLayoutResult ?? this.lastSplitScreenLayoutResult,
      isImportingLibraryClips:
          isImportingLibraryClips ?? this.isImportingLibraryClips,
      libraryImportRenderId: clearLibraryImportRenderId
          ? null
          : (libraryImportRenderId ?? this.libraryImportRenderId),
      libraryImportProgress: clearLibraryImportProgress
          ? null
          : (libraryImportProgress ?? this.libraryImportProgress),
      lastLibraryImportResult:
          lastLibraryImportResult ?? this.lastLibraryImportResult,
      soundLock: clearSoundLock ? null : (soundLock ?? this.soundLock),
      soundLockTrimBase: clearSoundLockTrimBase
          ? null
          : (soundLockTrimBase ?? this.soundLockTrimBase),
      lastSoundFitResult: lastSoundFitResult ?? this.lastSoundFitResult,
    );
  }

  @override
  List<Object?> get props => [
    clips,
    maxOutputDuration,
    savesOnly,
    seriesCuts,
    seriesCutsRevision,
    currentClipIndex,
    splitPosition,
    isEditing,
    isTrimDragging,
    clipsVolumeRevision,
    // Identity-only: each ClipSplitEvent is a fresh instance per split.
    identityHashCode(lastSplit),
    trimPosition,
    trimmingClipId,
    isExtractingAudio,
    extractingAudioClipId,
    extractedAudioClipIds,
    // Identity-only: each ClipAudioExtractionResult is a fresh instance.
    identityHashCode(lastAudioExtraction),
    isSplitting,
    splittingClipId,
    // Identity-only: each ClipSplitFailure is a fresh instance per failure.
    identityHashCode(lastSplitFailure),
    isReversing,
    reversingClipId,
    identityHashCode(lastReverseResult),
    isStabilizing,
    isRepairingLoop,
    identityHashCode(lastLoopRepair),
    stabilizingClipId,
    stabilizeRenderId,
    stabilizeProgress,
    // Identity-only: each ClipStabilizeResult is a fresh instance.
    identityHashCode(lastStabilizeResult),
    isBoomeranging,
    boomerangingClipId,
    boomerangRenderId,
    // Identity-only: each ClipBoomerangResult is a fresh instance.
    identityHashCode(lastBoomerangResult),
    isTransforming,
    transformingClipId,
    identityHashCode(lastTransformResult),
    isChromaKeying,
    chromaKeyingClipId,
    chromaKeyingRenderId,
    identityHashCode(lastChromaKeyResult),
    isBakingCapturedChromaKeys,
    capturedChromaKeyRenderId,
    // Identity-only: each CapturedChromaKeyBakeResult is a fresh instance.
    identityHashCode(lastCapturedChromaKeyBakeResult),
    isPastingClipStyle,
    clipStylePasteRenderId,
    // Identity-only: each ClipStylePasteResult is a fresh instance.
    identityHashCode(lastClipStylePasteResult),
    isMultiSelectMode,
    selectedClipIds,
    isMerging,
    mergingRenderId,
    // Identity-only: each ClipMergeResult is a fresh instance per merge.
    identityHashCode(lastMergeResult),
    // Identity-only: each ClipsRemovedResult is a fresh instance per removal.
    identityHashCode(lastClipsRemovedResult),
    isSavingClipToLibrary,
    savingClipToLibraryClipId,
    // Identity-only: each ClipLibrarySaveResult is a fresh instance per save.
    identityHashCode(lastClipLibrarySave),
    selectedFrameIndex,
    selectedFrameIndexes,
    isDetaching,
    detachingClipId,
    detachingRenderId,
    // Identity-only: each ClipDetachResult is a fresh instance per detach.
    identityHashCode(lastDetachResult),
    // Identity-only, for the same reason.
    identityHashCode(lastDetachedClipTransformResult),
    identityHashCode(lastDetachedClipReattachResult),
    isRefillingPlaceholder,
    refillingPlaceholderClipId,
    refillingPlaceholderRenderId,
    // Identity-only: each ClipPlaceholderFillResult is a fresh instance.
    identityHashCode(lastPlaceholderFillResult),
    isFreezingFrame,
    freezingFrameClipId,
    freezingFrameRenderId,
    // Identity-only: each ClipFreezeFrameResult is a fresh instance.
    identityHashCode(lastFreezeFrameResult),
    // Identity-only: each ClipSplitScreenLayoutResult is a fresh instance.
    identityHashCode(lastSplitScreenLayoutResult),
    isImportingLibraryClips,
    libraryImportRenderId,
    libraryImportProgress,
    // Identity-only: each ClipLibraryImportResult is a fresh instance.
    identityHashCode(lastLibraryImportResult),
    soundLock,
    soundLockTrimBase,
    // Identity-only: each ClipSoundFitResult is a fresh instance.
    identityHashCode(lastSoundFitResult),
  ];
}

/// One-shot signal describing a split operation that just occurred.
///
/// The timeline strip uses this to seed the newly-created clips'
/// thumbnail notifiers from the source clip's already-loaded
/// thumbnails.
class ClipSplitEvent {
  ClipSplitEvent({
    required this.sourceClipId,
    required this.startClipId,
    required this.endClipId,
    required this.absoluteSplitPosition,
    required this.sourceDuration,
    this.sourceTrimStart = Duration.zero,
    this.sourceTrimEnd = Duration.zero,
  });

  final String sourceClipId;
  final String startClipId;
  final String endClipId;
  final Duration absoluteSplitPosition;
  final Duration sourceDuration;
  final Duration sourceTrimStart;
  final Duration sourceTrimEnd;
}

// === AUDIO EXTRACTION RESULT ===

/// One-shot signal describing the outcome of an audio extraction operation.
///
/// Emitted into [ClipEditorState.lastAudioExtraction] after each extraction
/// attempt. Identity-compared so the [BlocListener] in the widget fires
/// exactly once per attempt.
sealed class ClipAudioExtractionResult {}

/// Extraction completed; widget should write history with the created
/// [audioEvent] and the updated (muted) clip already in [ClipEditorState.clips].
final class ClipAudioExtractionSuccess extends ClipAudioExtractionResult {
  ClipAudioExtractionSuccess({required this.audioEvent});

  final AudioEvent audioEvent;
}

/// Extraction was attempted but the clip has no locally available file.
final class ClipAudioExtractionNoLocalFile extends ClipAudioExtractionResult {}

/// Extraction completed but the source clip was removed from the timeline,
/// or its source changed, while the async extraction was in flight. The
/// widget should silently ignore this — there is no clip to attach the result
/// to and no user action that warrants a snackbar.
final class ClipAudioExtractionDiscarded extends ClipAudioExtractionResult {}

/// Extraction failed; widget should show a snackbar.
final class ClipAudioExtractionFailure extends ClipAudioExtractionResult {}

// === SPLIT FAILURE SIGNAL ===

/// One-shot signal emitted into [ClipEditorState.lastSplitFailure] when a
/// split operation fails. The scaffold listener uses this to show
/// an error snackbar to the user.
///
/// Identity-compared so each failure produces a distinct notification even
/// when the same error type repeats consecutively.
final class ClipSplitFailure {}

// === REVERSE RESULT ===

/// One-shot signal describing the outcome of a reverse-render operation.
sealed class ClipReverseResult {}

/// Reverse render succeeded; widget should persist the updated clip state.
final class ClipReverseSuccess extends ClipReverseResult {}

/// Reverse render was attempted but the clip has no locally available file.
final class ClipReverseNoLocalFile extends ClipReverseResult {}

/// Reverse render completed but the source clip was removed in-flight.
final class ClipReverseDiscarded extends ClipReverseResult {}

/// Reverse render failed.
final class ClipReverseFailure extends ClipReverseResult {}

// === BOOMERANG RESULT ===

/// One-shot signal describing the outcome of a boomerang toggle.
sealed class ClipBoomerangResult {}

/// The clip [clipId] became a boomerang ([bounced] true) or got back the
/// clip it was made from (false). [ClipEditorState.clips] already holds it.
///
/// [previousClips] is the list as it was immediately before, so the widget
/// layer can move markers and sounds after it by however much the timeline
/// grew or shrank.
final class ClipBoomerangSuccess extends ClipBoomerangResult {
  ClipBoomerangSuccess({
    required this.previousClips,
    required this.clipId,
    required this.bounced,
  });

  final List<DivineVideoClip> previousClips;
  final String clipId;
  final bool bounced;
}

/// The footage would play longer than [ClipEditorState.maxOutputDuration] as
/// a boomerang, so nothing was rendered: the export would cut the way back
/// off. [maxSourceDuration] is the longest footage that still fits.
final class ClipBoomerangTooLong extends ClipBoomerangResult {
  ClipBoomerangTooLong({required this.maxSourceDuration});

  final Duration maxSourceDuration;
}

/// The clip has no locally available file to bounce.
final class ClipBoomerangNoLocalFile extends ClipBoomerangResult {}

/// Turning the boomerang off found the footage it was made from gone, so the
/// clip keeps bouncing. Retrying cannot bring the file back.
final class ClipBoomerangOriginalMissing extends ClipBoomerangResult {}

/// The render finished but the clip, or a selected clip, was removed or
/// changed in the meantime.
final class ClipBoomerangDiscarded extends ClipBoomerangResult {}

/// Rendering the boomerang failed; the timeline is untouched.
final class ClipBoomerangFailure extends ClipBoomerangResult {}

// === STABILIZE RESULT ===

/// One-shot signal describing the outcome of a stabilization toggle.
sealed class ClipStabilizeResult {}

/// The clip was stabilized ([stabilized] true) or restored (false); the
/// widget should reload it and persist the clip state.
final class ClipStabilizeSuccess extends ClipStabilizeResult {
  ClipStabilizeSuccess({required this.stabilized});

  final bool stabilized;
}

/// The clip has no locally available file to stabilize.
final class ClipStabilizeNoLocalFile extends ClipStabilizeResult {}

/// The render finished but the clip was removed in the meantime.
final class ClipStabilizeDiscarded extends ClipStabilizeResult {}

/// Turning stabilization off found the unstabilized footage gone, so the clip
/// keeps its stabilized video. Retrying cannot bring the file back.
final class ClipStabilizeOriginalMissing extends ClipStabilizeResult {}

/// Stabilizing ([stabilizing] true), or restoring the unstabilized footage
/// (false), failed.
final class ClipStabilizeFailure extends ClipStabilizeResult {
  ClipStabilizeFailure({required this.stabilizing});

  final bool stabilizing;
}

// === CHROMA KEY RESULT ===

/// One-shot signal describing the outcome of a green-screen operation.
sealed class ChromaKeyResult {}

/// The clip's file was re-rendered with the key burned in.
final class ChromaKeySuccess extends ChromaKeyResult {}

/// The clip disappeared while the bake ran, so the result was dropped.
final class ChromaKeyDiscarded extends ChromaKeyResult {}

/// The bake failed; the clip keeps its original video.
final class ChromaKeyFailure extends ChromaKeyResult {}

/// Dropping a baked key failed, so the clip keeps the keyed video.
///
/// Distinct from [ChromaKeyFailure] because the two need opposite copy: this
/// one is "we couldn't take it off", not "we couldn't put it on".
final class ChromaKeyRemoveFailure extends ChromaKeyResult {}

/// One-shot signal describing a pass over clips recorded with the color
/// mask.
sealed class CapturedChromaKeyBakeResult {}

/// Every recorded clip that was waiting now has its key baked in.
final class CapturedChromaKeyBakeSuccess extends CapturedChromaKeyBakeResult {}

/// At least one recorded clip could not be baked and keeps its raw footage.
///
/// Its recorded settings stay on the clip, so the next pass — or the clip's
/// own chroma key screen, which opens on them — can try again.
final class CapturedChromaKeyBakeFailure extends CapturedChromaKeyBakeResult {}

/// One-shot signal describing the outcome of a style paste.
sealed class ClipStylePasteResult {}

/// The targets took the style; [ClipEditorState.clips] already holds them.
///
/// [previousClips] is the clip list as it was before the paste, so the widget
/// layer can rebase timeline markers and grow sounds across a speed change,
/// and tell an unchanged list from a changed one. [colorMaskFailures] counts
/// the targets whose color mask could not be put on or taken off; they keep
/// the one they had and take the rest of the style.
final class ClipStylePasteSuccess extends ClipStylePasteResult {
  ClipStylePasteSuccess({
    required this.previousClips,
    this.colorMaskFailures = 0,
  });

  final List<DivineVideoClip> previousClips;
  final int colorMaskFailures;
}

// === TRANSFORM RESULT ===

/// One-shot signal describing the outcome of a transform-render operation.
sealed class ClipTransformResult {}

/// Transform render succeeded; the clip file has been swapped in state.
final class ClipTransformSuccess extends ClipTransformResult {}

/// Transform render was attempted but the clip has no locally available file.
final class ClipTransformNoLocalFile extends ClipTransformResult {}

/// Transform render completed but the source clip was removed in-flight.
final class ClipTransformDiscarded extends ClipTransformResult {}

/// Transform render failed.
final class ClipTransformFailure extends ClipTransformResult {}

/// Writing the transformed stop-motion still to disk failed; the frame still
/// points at its original image.
final class ClipTransformFrameFailure extends ClipTransformResult {}

// === MERGE RESULT ===

/// One-shot signal describing the outcome of a merge-render operation.
///
/// Emitted into [ClipEditorState.lastMergeResult] after each merge attempt.
/// Identity-compared so the scaffold [BlocListener] fires exactly once per
/// attempt even when the same outcome repeats.
sealed class ClipMergeResult {}

/// Merge render succeeded; [ClipEditorState.clips] already holds the merged
/// clip in place of the selected ones. [previousClips] is the clip list as it
/// was immediately before the merge, so the widget layer can rebase timeline
/// markers from the old composition to the new one.
final class ClipMergeSuccess extends ClipMergeResult {
  ClipMergeSuccess({required this.previousClips});

  final List<DivineVideoClip> previousClips;
}

/// Merge render was attempted but cancelled or failed.
final class ClipMergeFailure extends ClipMergeResult {}

/// Merge completed but one or more selected clips were removed from the
/// timeline while the async render was in flight, so the result was discarded.
final class ClipMergeDiscarded extends ClipMergeResult {}

// === LIBRARY IMPORT RESULT ===

/// One-shot signal describing the outcome of a library import.
///
/// Emitted into [ClipEditorState.lastLibraryImportResult] after each
/// [ClipEditorLibraryClipsImportRequested]. Identity-compared so the scaffold
/// [BlocListener] fires exactly once per import even when the same outcome
/// repeats.
sealed class ClipLibraryImportResult {}

/// The picked clips are on the timeline; [ClipEditorState.clips] already
/// holds them. [previousClips] is the clip list as it was before the import,
/// so the widget layer can carry audio windows that ran to the old end onto
/// the new one. [audioTracks] are the sounds that arrived with the import —
/// one per video clip sampled into a stop-motion composition — which the
/// widget layer writes into the same history entry as the clips.
final class ClipLibraryImportSuccess extends ClipLibraryImportResult {
  ClipLibraryImportSuccess({
    required this.previousClips,
    this.audioTracks = const [],
  });

  final List<DivineVideoClip> previousClips;
  final List<AudioEvent> audioTracks;
}

/// Converting a picked clip so it could join the composition failed; the
/// timeline is unchanged.
final class ClipLibraryImportFailure extends ClipLibraryImportResult {}

/// Every picked clip was a stop-motion set whose stills are gone from the
/// device, so there was nothing to add; the timeline is unchanged.
final class ClipLibraryImportStillsMissing extends ClipLibraryImportResult {}

/// The render was cancelled from outside (editor teardown), so nothing was
/// added and nothing needs reporting.
final class ClipLibraryImportDiscarded extends ClipLibraryImportResult {}

// === CLIPS-REMOVED RESULT ===

/// One-shot signal emitted after a multi-select removal succeeds.
///
/// The BLoC has already dropped the selected clips from [ClipEditorState.clips]
/// by the time this fires; [previousClips] is the clip list as it was before the
/// removal, so the widget layer can rebase timeline markers from the old
/// composition to the new one. Identity-compared so the scaffold [BlocListener]
/// fires exactly once per removal.
final class ClipsRemovedResult {
  ClipsRemovedResult({required this.previousClips});

  final List<DivineVideoClip> previousClips;
}

// === CLIP LIBRARY SAVE RESULT ===

/// One-shot signal describing the outcome of a save-to-clip-library attempt.
///
/// Emitted into [ClipEditorState.lastClipLibrarySave] after each attempt.
/// Identity-compared so the scaffold [BlocListener] fires exactly once per
/// attempt even when the same outcome repeats.
sealed class ClipLibrarySaveResult {}

/// The clip was re-encoded and stored in the library.
final class ClipLibrarySaveSuccess extends ClipLibrarySaveResult {}

/// The re-encode or the library write failed; widget should show a snackbar.
final class ClipLibrarySaveFailure extends ClipLibrarySaveResult {}

/// The re-encode finished but the source clip had been removed from the
/// timeline meanwhile, so the result was dropped.
///
/// Silent by design: the user deleted the clip they asked to save, so neither
/// a success nor a failure snackbar would make sense.
final class ClipLibrarySaveDiscarded extends ClipLibrarySaveResult {}

// === DETACH RESULT ===

/// One-shot signal describing the outcome of detaching a clip from the
/// timeline.
///
/// Emitted into [ClipEditorState.lastDetachResult] after each attempt.
/// Identity-compared so the scaffold [BlocListener] fires exactly once per
/// attempt even when the same outcome repeats.
sealed class ClipDetachResult {}

/// The clip left the timeline. [ClipEditorState.clips] already reflects that —
/// the slot is gone, or filled by [placeholder].
///
/// [detachedClip] is the clip that came out, which the widget layer turns into
/// a canvas layer; [previousClips] is the list as it was immediately before,
/// so timeline markers can be rebased onto the new composition.
final class ClipDetachSuccess extends ClipDetachResult {
  ClipDetachSuccess({
    required this.previousClips,
    required this.detachedClip,
    this.placeholder,
    this.bakedChromaKey,
  });

  final List<DivineVideoClip> previousClips;
  final DivineVideoClip detachedClip;

  /// The still that took the clip's place, or `null` when the gap was closed.
  final DivineVideoClip? placeholder;

  /// The key taken off the clip's file, or `null` when it had none or kept it.
  ///
  /// [detachedClip] then plays the footage the key was baked from, and the
  /// layer applies [DetachedClipBakedChromaKey.chromaKey] live.
  final DetachedClipBakedChromaKey? bakedChromaKey;
}

/// The placeholder render failed, so nothing was detached — the timeline is
/// untouched and the widget layer shows a failure snackbar.
///
/// Detaching without filling the slot would silently change the composition's
/// length, which is not what the user asked for when they picked a fill.
final class ClipDetachFailure extends ClipDetachResult {}

/// The render finished but the clip had been removed from the timeline
/// meanwhile, so the result was dropped.
///
/// Silent by design: the user deleted the clip they asked to detach.
final class ClipDetachDiscarded extends ClipDetachResult {}

// === PLACEHOLDER FILL RESULT ===

/// One-shot signal describing the outcome of changing the backdrop a
/// placeholder clip holds.
///
/// Emitted into [ClipEditorState.lastPlaceholderFillResult] after each
/// attempt, and identity-compared like every other one-shot result here.
sealed class ClipPlaceholderFillResult {}

/// The new backdrop was rendered and swapped onto the clip, which kept its id,
/// its length and its place on the timeline.
///
/// Nothing for the widget layer to do: the clip list is already committed to
/// editor history, and the canvas reloads off the swapped file.
final class ClipPlaceholderFillSuccess extends ClipPlaceholderFillResult {}

/// The render failed; the slot still holds the backdrop it had.
final class ClipPlaceholderFillFailure extends ClipPlaceholderFillResult {}

/// The render finished but the placeholder had been removed from the timeline
/// meanwhile, so the result was dropped.
///
/// Silent by design: the user deleted the slot they asked to refill.
final class ClipPlaceholderFillDiscarded extends ClipPlaceholderFillResult {}

// === FREEZE FRAME RESULT ===

/// One-shot signal describing the outcome of freezing a frame.
///
/// Emitted into [ClipEditorState.lastFreezeFrameResult] after each attempt,
/// and identity-compared like every other one-shot result here.
sealed class ClipFreezeFrameResult {}

/// The still is on the timeline; [ClipEditorState.clips] already holds it, and
/// the clip it came from is cut around it when the playhead sat inside it.
///
/// [previousClips] is the list as it was immediately before, so the widget
/// layer can carry sounds that ran to the old end onto the new one.
/// [freezeClipId] is the id of the still, which marks where the timeline grew.
final class ClipFreezeFrameSuccess extends ClipFreezeFrameResult {
  ClipFreezeFrameSuccess({
    required this.previousClips,
    required this.freezeClipId,
  });

  final List<DivineVideoClip> previousClips;
  final String freezeClipId;
}

/// Reading the frame or rendering the still failed; the timeline is untouched.
final class ClipFreezeFrameFailure extends ClipFreezeFrameResult {}

/// The render finished but the clip had been removed or replaced meanwhile,
/// so the still was dropped.
///
/// Silent by design: the frame the user asked for is no longer on the
/// timeline.
final class ClipFreezeFrameDiscarded extends ClipFreezeFrameResult {}

// === SPLIT-SCREEN LAYOUT RESULT ===

/// One-shot signal that the clip a split-screen layout was rendered into is
/// on the timeline.
///
/// Emitted into [ClipEditorState.lastSplitScreenLayoutResult], and
/// identity-compared like every other one-shot result here. There is no
/// failure case: the render ran on the layout screen, and placing its clip
/// cannot fail.
///
/// [previousClips] is the list as it was immediately before, so the widget
/// layer can carry sounds that ran to the old end onto the new one.
final class ClipSplitScreenLayoutResult {
  ClipSplitScreenLayoutResult({
    required this.previousClips,
    required this.clipId,
  });

  final List<DivineVideoClip> previousClips;

  /// The id of the layout's clip in the new list.
  final String clipId;
}

// === DETACHED-CLIP TRANSFORM RESULT ===

/// One-shot signal describing the outcome of cropping a detached clip.
///
/// Emitted into [ClipEditorState.lastDetachedClipTransformResult] after each
/// attempt, and identity-compared like every other one-shot result here.
sealed class DetachedClipTransformResult {}

/// The crop was baked into a new file.
///
/// [clip] is the detached clip pointing at that file, for the layer identified
/// by [layerId]; the widget layer writes both back onto the canvas.
final class DetachedClipTransformSuccess extends DetachedClipTransformResult {
  DetachedClipTransformSuccess({required this.layerId, required this.clip});

  final String layerId;
  final DivineVideoClip clip;
}

/// The render failed; the layer still carries its pre-crop file.
final class DetachedClipTransformFailure extends DetachedClipTransformResult {}

// === DETACHED-CLIP REATTACH RESULT ===

/// One-shot signal that a detached clip is back on the timeline.
///
/// Emitted into [ClipEditorState.lastDetachedClipReattachResult]. The bloc has
/// already put the clip into [ClipEditorState.clips]; the widget layer removes
/// the layer [layerId] and commits both changes as one history entry.
/// [previousClips] is the list as it was immediately before, so timeline
/// markers can be rebased onto the new composition.
///
/// There is no failure counterpart: nothing here renders, so there is nothing
/// to fail. Identity-compared like every other one-shot result.
final class DetachedClipReattachResult {
  DetachedClipReattachResult({
    required this.previousClips,
    required this.layerId,
    required this.clipId,
  });

  final List<DivineVideoClip> previousClips;
  final String layerId;

  /// Id the clip has on the timeline now, which is not the id it carried on
  /// the layer when it had to be renamed to stay unique.
  ///
  /// Together with [layerId] it tells a repeat request for the same layer from
  /// a fresh one: the layer's clip is still on the timeline for a repeat, and
  /// gone again once an undo has put the layer back on the canvas.
  final String clipId;
}

/// One-shot application signal. The listener owns the single history write.
sealed class ClipLoopRepairResult {
  const ClipLoopRepairResult(this.repair, this.operationId);
  final LoopRepairResult repair;
  final String operationId;
}

final class ClipLoopRepairSuccess extends ClipLoopRepairResult {
  const ClipLoopRepairSuccess(
    super.repair,
    super.operationId, {
    required this.before,
    required this.after,
  });
  final List<DivineVideoClip> before;
  final List<DivineVideoClip> after;
}

final class ClipLoopRepairDiscarded extends ClipLoopRepairResult {
  const ClipLoopRepairDiscarded(super.repair, super.operationId);
}

final class ClipLoopRepairFailure extends ClipLoopRepairResult {
  const ClipLoopRepairFailure(super.repair, super.operationId);
}

// === SOUND FIT ===

/// The sound a video's length is locked to: [ClipEditorSoundFitRequested]
/// trimmed the clips so the video ends at [duration], where the sound
/// [soundId] ended.
class ClipSoundLock extends Equatable {
  const ClipSoundLock({
    required this.soundId,
    required this.duration,
    required this.soundEnd,
  });

  /// Id of the sound the video was fitted to.
  final String soundId;

  /// Where the video ends while the lock holds: where the sound ended when it
  /// was fitted.
  final Duration duration;

  /// Where the sound ends now, or `null` once it is gone. Updated by
  /// [ClipEditorLockedSoundChanged].
  final Duration? soundEnd;

  /// Whether the sound still ends where the video was fitted to end.
  bool get soundEndsWithLock {
    final end = soundEnd;
    return end != null && (end - duration).abs() <= soundFitTolerance;
  }

  ClipSoundLock withSoundEnd(Duration? soundEnd) => ClipSoundLock(
    soundId: soundId,
    duration: duration,
    soundEnd: soundEnd,
  );

  @override
  List<Object?> get props => [soundId, duration, soundEnd];
}

/// One-shot outcome of a [ClipEditorSoundFitRequested].
///
/// Emitted into [ClipEditorState.lastSoundFitResult] and identity-compared
/// like every other one-shot result here.
sealed class ClipSoundFitResult {}

/// The clips are trimmed to the sound; [ClipEditorState.clips] already holds
/// them and the video is locked to it.
///
/// [previousClips] is the list as it was immediately before, so the widget
/// layer can move the timeline markers with the footage they sit on.
final class ClipSoundFitSuccess extends ClipSoundFitResult {
  ClipSoundFitSuccess({required this.previousClips});

  final List<DivineVideoClip> previousClips;
}

/// The video already ended with the sound, so nothing was trimmed; it is
/// locked to the sound now.
final class ClipSoundFitAlreadyFitting extends ClipSoundFitResult {}

/// The clips cannot fit the sound, even each at the shortest a clip may be,
/// or the video is already shorter than it. Nothing changed.
final class ClipSoundFitImpossible extends ClipSoundFitResult {}
