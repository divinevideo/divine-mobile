import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loop_alignment_repository/loop_alignment_repository.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/constants/video_editor_timeline_constants.dart';
import 'package:openvine/extensions/clip_keyframes.dart';
import 'package:openvine/extensions/layer_mask_keyframes.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/aspect_ratio_switch.dart';
import 'package:openvine/models/video_editor/clip_boomerang.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/clip_placeholder_fill.dart';
import 'package:openvine/models/video_editor/clip_sound_fit.dart';
import 'package:openvine/models/video_editor/clip_stabilization.dart';
import 'package:openvine/models/video_editor/clip_style.dart';
import 'package:openvine/models/video_editor/composition_duration.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart'
    show DetachedClipBakedChromaKey;
import 'package:openvine/models/video_editor/detached_clip_reattach.dart';
import 'package:openvine/models/video_editor/editor_overlay_snapshot.dart';
import 'package:openvine/models/video_editor/loop_repair_input.dart';
import 'package:openvine/models/video_editor/loop_unavailable_reason.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/audio_extraction_service.dart';
import 'package:openvine/services/video_editor/captured_chroma_key_baker.dart';
import 'package:openvine/services/video_editor/chroma_key_bake_service.dart';
import 'package:openvine/services/video_editor/clip_placeholder_render_service.dart';
import 'package:openvine/services/video_editor/clip_stabilization_service.dart';
import 'package:openvine/services/video_editor/freeze_frame_render_service.dart';
import 'package:openvine/services/video_editor/stop_motion_frame_sample_service.dart';
import 'package:openvine/services/video_editor/stop_motion_frame_transform_service.dart';
import 'package:openvine/services/video_editor/stop_motion_render_service.dart';
import 'package:openvine/services/video_editor/video_editor_boomerang_service.dart';
import 'package:openvine/services/video_editor/video_editor_clip_library_save_service.dart';
import 'package:openvine/services/video_editor/video_editor_merge_service.dart';
import 'package:openvine/services/video_editor/video_editor_reverse_service.dart';
import 'package:openvine/services/video_editor/video_editor_split_service.dart';
import 'package:openvine/services/video_editor/video_editor_transform_service.dart';
import 'package:openvine/services/video_thumbnail_service.dart'
    show ThumbnailFileResult;
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorVideo, ExportTransform, RenderCanceledException;
import 'package:unified_logger/unified_logger.dart';

part 'clip_editor_event.dart';
part 'clip_editor_state.dart';

/// Function signature matching [VideoEditorSplitService.splitClip], used as
/// an injectable seam so tests can swap in a pure-Dart fake that does not
/// touch `path_provider` or `pro_video_editor` plugins.
typedef SplitClipFn = Future<void> Function({
  required DivineVideoClip sourceClip,
  required Duration splitPosition,
  required void Function(
    DivineVideoClip startClip,
    DivineVideoClip endClip,
  )?
  onClipsCreated,
  required void Function(DivineVideoClip clip, String thumbnailPath)?
  onThumbnailExtracted,
});

/// Function signature matching [VideoEditorReverseService.reverseClip], used as
/// an injectable seam so tests can swap in a pure-Dart fake.
typedef ReverseClipFn = Future<EditorVideo> Function({
  required DivineVideoClip sourceClip,
  required String renderId,
});

/// Function signature matching
/// [VideoEditorBoomerangService.renderBoomerang], used as an injectable seam
/// so tests can swap in a pure-Dart fake.
typedef RenderBoomerangFn = Future<BoomerangRender> Function({
  required DivineVideoClip sourceClip,
  required String renderId,
});

/// Function signature matching
/// [StopMotionFrameTransformService.writeTransformedFrame], injectable so tests
/// can persist a still without touching the file system.
typedef WriteStopMotionFrameFn = Future<String> Function(Uint8List bytes);

/// Function signature matching [VideoEditorTransformService.transformClip],
/// used as an injectable seam so tests can swap in a pure-Dart fake.
typedef TransformClipFn = Future<EditorVideo> Function({
  required DivineVideoClip sourceClip,
  required ExportTransform transform,
  required String renderId,
});

/// Function signature matching [VideoEditorTransformService.aspectRatioOf],
/// used as an injectable seam so tests can state a rendered clip's shape
/// without a decoder.
typedef MeasureAspectRatioFn = Future<double?> Function(EditorVideo video);

/// Function signature matching [VideoEditorMergeService.mergeClips], used as an
/// injectable seam so tests can swap in a pure-Dart fake that does not touch
/// the render pipeline.
typedef MergeClipsFn = Future<DivineVideoClip?> Function({
  required List<DivineVideoClip> clips,
  required String renderId,
});

/// Function signature matching
/// [VideoEditorClipLibrarySaveService.flattenClipForLibrary], used as an
/// injectable seam so tests can swap in a pure-Dart fake that does not touch
/// `path_provider` or `pro_video_editor` plugins.
typedef FlattenClipForLibraryFn = Future<DivineVideoClip?> Function({
  required DivineVideoClip clip,
  required String renderId,
  EditorOverlaySnapshot? overlays,
});

/// Function signature matching
/// [VideoEditorClipLibrarySaveService.cleanupFlattenedClip], the injectable
/// seam that deletes a flattened clip's documents-dir files when the save
/// doesn't reach the library, so tests can assert cleanup without touching the
/// file system.
typedef CleanupFlattenedClipFn = Future<void> Function(
  DivineVideoClip flattened, {
  String? keepThumbnailPath,
});

/// Queues files that became unreachable when a clip's file references were
/// rewritten — a transform's pre-transform render, a bake's previous output,
/// the chroma-key metadata a bake or a transform cleared.
///
/// Queued, not deleted: the editor's undo history still points at them for the
/// rest of the session. Wired by the widget layer to
/// `VideoEditorNotifier.deferFileCleanup`, which reference-checks each path and
/// reaps it at session end.
typedef DeferFileCleanupFn = void Function(Iterable<String?> paths);

void _noopDeferFileCleanup(Iterable<String?> paths) {}

/// Function signature matching [ClipPlaceholderRenderService.render], the
/// injectable seam that turns a colour or photo into the still filling a
/// detached clip's slot, so tests can exercise detach without a renderer.
typedef RenderClipPlaceholderFn = Future<DivineVideoClip?> Function({
  required ClipPlaceholderFill fill,
  required DivineVideoClip source,
  String? taskId,
});

/// Function signature matching [FreezeFrameRenderService.render], the
/// injectable seam that turns the frame under the playhead into a still clip,
/// so tests can freeze a frame without a decoder or renderer.
typedef RenderFreezeFrameFn = Future<DivineVideoClip?> Function({
  required DivineVideoClip source,
  required Duration framePosition,
  String? taskId,
});

/// Function signature matching [StopMotionRenderService.materialize], the
/// injectable seam that renders a stop-motion set's stills into an mp4 so the
/// set can join a video composition, so tests can hand back a rendered clip
/// without the native encoder.
typedef MaterializeStopMotionClipFn = Future<DivineVideoClip?> Function(
  DivineVideoClip clip, {
  String? taskId,
});

/// Function signature matching [StopMotionFrameSampleService.sampleClip], the
/// injectable seam that samples a video clip into stills so it can join a
/// stop-motion composition, so tests can hand back frames without a decoder.
typedef SampleStopMotionFramesFn = Future<List<StopMotionClipFrame>?> Function(
  DivineVideoClip clip, {
  required int framesPerImage,
  String? taskId,
  void Function(double progress)? onProgress,
});

/// Function signature matching
/// [StopMotionFrameSampleService.cleanupSampledFrames], the injectable seam
/// that deletes sampled stills an import did not commit, so tests can assert
/// cleanup without touching the file system.
typedef CleanupSampledFramesFn = Future<void> Function(Iterable<String> paths);

/// Persists an already-flattened clip to the device's clip library, returning
/// whether it was stored.
///
/// Wired by the widget layer to `ClipManagerNotifier.saveClipToLibrary`. The
/// library lives behind a Riverpod provider this BLoC cannot reach, so the
/// dependency arrives as a callback — the same transition seam that already
/// brings the clip list in (see [ClipEditorBloc]).
typedef SaveClipToLibraryFn = Future<bool> Function({
  required DivineVideoClip clip,
});

/// Bakes the key a chroma-key take was recorded with and returns the keyed
/// take — the same clip with its file, key and poster moved on.
///
/// Wired by the widget layer to `ClipManagerNotifier.bakeCapturedChromaKey`,
/// for the same reason as [SaveClipToLibraryFn]: the recorder starts that bake
/// right after the take, so the editor has to join it rather than render the
/// take a second time, and the library copy is kept in step there.
typedef BakeCapturedChromaKeyFn = Future<DivineVideoClip> Function(
  DivineVideoClip clip,
);

/// Receives the takes a pass over recorded chroma keys keyed, as they now
/// stand in the clip list.
///
/// The widget layer writes them into the editor history as part of the
/// session's starting state rather than as an edit, so undo can never bring
/// the raw take back.
typedef CapturedChromaKeysBakedFn = void Function(List<DivineVideoClip> keyed);

/// Receives the clip that replaces the clips [from] in the timeline, before
/// the clip list changes. Returns false to keep the clips and drop the merge.
///
/// Wired by the widget layer to `VideoEditorNotifier.keepSeriesProgressOfMerge`:
/// how much of a series is posted lives behind a provider the BLoC cannot
/// reach, and it is tracked by clip ID, which a merge replaces.
typedef ClipsMergedFn = bool Function(
  DivineVideoClip merged,
  List<DivineVideoClip> from,
);

/// BLoC for managing video clip editor state.
///
/// Owns a local copy of the clip list so that all mutations (add, remove,
/// trim, split) happen in-memory without touching the Riverpod
/// `clipManagerProvider`. The widget layer mirrors the clip list back to
/// the provider from editor history.
///
/// **Transition seam**: This BLoC receives its initial clip list from the
/// Riverpod `clipManagerProvider` via [ClipEditorInitialized] dispatched in
/// the widget layer. This is an intentional migration boundary — the target
/// architecture replaces the Riverpod provider with a `VideoEditorRepository`
/// injected directly into this BLoC.
class ClipEditorBloc extends Bloc<ClipEditorEvent, ClipEditorState> {
  ClipEditorBloc({
    required this.onFinalClipInvalidated,
    required SaveClipToLibraryFn saveClipToLibrary,
    AudioExtractionService? audioExtractionService,
    SplitClipFn? splitClip,
    ReverseClipFn? reverseClip,
    RenderBoomerangFn? renderBoomerang,
    StabilizeClipFn? stabilizeClip,
    TransformClipFn? transformClip,
    MeasureAspectRatioFn? measureAspectRatio,
    WriteStopMotionFrameFn? writeStopMotionFrame,
    ChromaKeyBakeFn? bakeChromaKey,
    MergeClipsFn? mergeClips,
    FlattenClipForLibraryFn? flattenClipForLibrary,
    CleanupFlattenedClipFn? cleanupFlattenedClip,
    DeferFileCleanupFn? deferFileCleanup,
    RenderClipPlaceholderFn? renderClipPlaceholder,
    RenderFreezeFrameFn? renderFreezeFrame,
    MaterializeStopMotionClipFn? materializeStopMotionClip,
    SampleStopMotionFramesFn? sampleStopMotionFrames,
    CleanupSampledFramesFn? cleanupSampledFrames,
    BakeCapturedChromaKeyFn? bakeCapturedChromaKey,
    CapturedChromaKeysBakedFn? onCapturedChromaKeysBaked,
    ClipsMergedFn? onClipsMerged,
    ExtractPosterFn? extractPoster,
  }) : _audioExtractionService =
           audioExtractionService ?? AudioExtractionService(),
       _splitClip = splitClip ?? VideoEditorSplitService.splitClip,
       _reverseClip = reverseClip ?? VideoEditorReverseService.reverseClip,
       _renderBoomerang =
           renderBoomerang ?? VideoEditorBoomerangService.renderBoomerang,
       _stabilizeClip = stabilizeClip ?? ClipStabilizationService.stabilizeClip,
       _transformClip =
           transformClip ?? VideoEditorTransformService.transformClip,
       _measureAspectRatio =
           measureAspectRatio ?? VideoEditorTransformService.aspectRatioOf,
       _writeStopMotionFrame =
           writeStopMotionFrame ??
           StopMotionFrameTransformService.writeTransformedFrame,
       _bakeChromaKey = bakeChromaKey ?? ChromaKeyBakeService.bakeClip,
       _mergeClips = mergeClips ?? VideoEditorMergeService.mergeClips,
       _flattenClipForLibrary =
           flattenClipForLibrary ??
           VideoEditorClipLibrarySaveService.flattenClipForLibrary,
       _cleanupFlattenedClip =
           cleanupFlattenedClip ??
           VideoEditorClipLibrarySaveService.cleanupFlattenedClip,
       _deferFileCleanup = deferFileCleanup ?? _noopDeferFileCleanup,
       _renderClipPlaceholder =
           renderClipPlaceholder ?? ClipPlaceholderRenderService.render,
       _renderFreezeFrame =
           renderFreezeFrame ?? FreezeFrameRenderService.render,
       _materializeStopMotionClip =
           materializeStopMotionClip ?? StopMotionRenderService.materialize,
       _sampleStopMotionFrames =
           sampleStopMotionFrames ?? StopMotionFrameSampleService.sampleClip,
       _cleanupSampledFrames =
           cleanupSampledFrames ??
           StopMotionFrameSampleService.cleanupSampledFrames,
       _saveClipToLibrary = saveClipToLibrary,
       _bakeCapturedChromaKey = bakeCapturedChromaKey,
       _onCapturedChromaKeysBaked = onCapturedChromaKeysBaked,
       _onClipsMerged = onClipsMerged,
       _extractPoster = extractPoster ?? extractPosterFromFile,
       super(const ClipEditorState()) {
    // Clip data
    on<ClipEditorInitialized>(_onInitialized);
    on<ClipEditorMaxOutputDurationChanged>(
      (event, emit) => emit(
        state.copyWith(
          maxOutputDuration: event.maxOutputDuration,
          savesOnly: event.savesOnly,
        ),
      ),
    );
    on<ClipEditorSeriesCutsEdited>(
      (event, emit) => emit(
        state.copyWith(
          seriesCuts: event.cuts,
          seriesCutsRevision: state.seriesCutsRevision + 1,
        ),
      ),
    );
    on<ClipEditorSeriesCutsChanged>(
      (event, emit) => emit(state.copyWith(seriesCuts: event.cuts)),
    );
    on<ClipEditorClipRemoved>(_onClipRemoved);
    on<ClipEditorClipInserted>(_onClipInserted);
    on<ClipEditorClipUpdated>(_onClipUpdated);
    on<ClipEditorLoopRepairPendingChanged>(
      (event, emit) => emit(state.copyWith(isRepairingLoop: event.pending)),
    );
    on<ClipEditorLoopRepairApplied>(_onLoopRepairApplied);
    on<ClipEditorClipThumbnailUpdated>(_onClipThumbnailUpdated);

    // Clip selection
    on<ClipEditorClipSelected>(_onClipSelected);
    on<ClipEditorFrameSelected>(_onFrameSelected);

    // Multi-select
    on<ClipEditorMultiSelectStarted>(_onMultiSelectStarted);
    on<ClipEditorMultiSelectClipToggled>(_onMultiSelectClipToggled);
    on<ClipEditorMultiSelectCancelled>(_onMultiSelectCancelled);
    on<ClipEditorFrameMultiSelectStarted>(_onFrameMultiSelectStarted);
    on<ClipEditorFrameMultiSelectToggled>(_onFrameMultiSelectToggled);
    on<ClipEditorFrameMultiSelectionSet>(_onFrameMultiSelectionSet);
    on<ClipEditorSelectedClipsRemoved>(_onSelectedClipsRemoved);
    on<ClipEditorSelectedClipsMergeRequested>(
      _onSelectedClipsMergeRequested,
      transformer: droppable(),
    );
    on<ClipEditorSelectedClipsBoomerangRequested>(
      _onSelectedClipsBoomerangRequested,
      transformer: droppable(),
    );

    // Editing mode
    on<ClipEditorEditingStarted>(_onEditingStarted);
    on<ClipEditorEditingStopped>(_onEditingStopped);
    on<ClipEditorEditingToggled>(_onEditingToggled);
    on<ClipEditorSplitPositionChanged>(_onSplitPositionChanged);

    // Split
    on<ClipEditorOriginalClipReplaced>(_onOriginalClipReplaced);
    // sequential (not droppable) so a split requested on a different clip while
    // one is rendering is queued and runs, rather than being silently dropped.
    on<ClipEditorSplitRequested>(_onSplitRequested, transformer: sequential());

    // Trim
    on<ClipEditorTrimUpdated>(_onTrimUpdated, transformer: restartable());
    on<ClipEditorTrimDragStarted>(_onTrimDragStarted);
    on<ClipEditorTrimDragEnded>(_onTrimDragEnded);

    // Sound fit
    on<ClipEditorSoundFitRequested>(_onSoundFitRequested);
    on<ClipEditorSoundLockReleased>(_onSoundLockReleased);
    on<ClipEditorLockedSoundChanged>(_onLockedSoundChanged);

    // Audio extraction
    // sequential (not droppable) so an extraction requested on a different clip
    // while one is running is queued and runs, rather than being dropped.
    on<ClipEditorAudioExtractionRequested>(
      _onAudioExtractionRequested,
      transformer: sequential(),
    );

    // Reverse
    on<ClipEditorClipReverseRequested>(
      _onClipReverseRequested,
      transformer: droppable(),
    );

    // Boomerang
    on<ClipEditorClipBoomerangRequested>(
      _onClipBoomerangRequested,
      transformer: droppable(),
    );

    // Stabilize
    on<ClipEditorClipStabilizeRequested>(
      _onClipStabilizeRequested,
      transformer: droppable(),
    );

    // Transform (crop / rotate / flip)
    on<ClipEditorStopMotionFrameTransformed>(
      _onStopMotionFrameTransformed,
      transformer: sequential(),
    );
    on<ClipEditorClipTransformRequested>(
      _onClipTransformRequested,
      transformer: droppable(),
    );
    on<ClipEditorDetachedClipTransformRequested>(
      _onDetachedClipTransformRequested,
      transformer: droppable(),
    );

    // Burn a green screen into the clip's file
    on<ClipEditorChromaKeyRequested>(
      _onChromaKeyRequested,
      transformer: droppable(),
    );
    on<ClipEditorChromaKeyRemoved>(
      _onChromaKeyRemoved,
      transformer: sequential(),
    );
    // sequential (not droppable) so clips that join while a pass runs — a
    // library import landing mid-bake — get a pass of their own.
    on<ClipEditorCapturedChromaKeysBakeRequested>(
      _onCapturedChromaKeysBakeRequested,
      transformer: sequential(),
    );

    // Paste a copied style. droppable: a paste that renders a color mask
    // covers the action bars, so a second one meanwhile is a stray duplicate.
    on<ClipEditorStylePasteRequested>(
      _onStylePasteRequested,
      transformer: droppable(),
    );

    // Lift a clip off the timeline and onto the canvas
    // sequential (not droppable) so detaching a second clip while the first
    // one's placeholder renders is queued rather than silently dropped.
    on<ClipEditorClipDetachRequested>(
      _onClipDetachRequested,
      transformer: sequential(),
    );

    // Put a detached clip back. sequential for the same reason: a second
    // layer sent back while the first is measured is queued, not dropped.
    on<ClipEditorDetachedClipReattachRequested>(
      _onDetachedClipReattachRequested,
      transformer: sequential(),
    );

    // Swap the backdrop a placeholder holds for a freshly rendered one.
    // sequential for the same reason as the detach above: two changes in a row
    // are queued rather than the second silently dropped.
    on<ClipEditorPlaceholderFillRequested>(
      _onPlaceholderFillRequested,
      transformer: sequential(),
    );

    // Put the clip a split-screen layout was rendered into on the timeline.
    // Synchronous: every render already ran on the layout screen.
    on<ClipEditorSplitScreenLayoutInserted>(_onSplitScreenLayoutInserted);

    // Hold the frame under the playhead still. sequential for the same reason
    // as the detach above: a second freeze is queued, not silently dropped.
    on<ClipEditorFreezeFrameRequested>(
      _onFreezeFrameRequested,
      transformer: sequential(),
    );

    // Save a single clip to the persistent clip library
    on<ClipEditorSaveClipToLibraryRequested>(
      _onSaveClipToLibraryRequested,
      transformer: droppable(),
    );

    // Add picked library clips to the composition. The picker is modal, so a
    // second request can only arrive once the first has landed; droppable
    // keeps a stray duplicate from rendering the same sets twice.
    on<ClipEditorLibraryClipsImportRequested>(
      _onLibraryClipsImportRequested,
      transformer: droppable(),
    );

    // Volume
    on<ClipEditorClipVolumeChanged>(
      _onClipVolumeChanged,
      transformer: sequential(),
    );
    on<ClipEditorAllClipsVolumeChanged>(
      _onAllClipsVolumeChanged,
      transformer: sequential(),
    );
  }

  final void Function() onFinalClipInvalidated;
  final AudioExtractionService _audioExtractionService;
  final SplitClipFn _splitClip;
  final ReverseClipFn _reverseClip;
  final RenderBoomerangFn _renderBoomerang;
  final StabilizeClipFn _stabilizeClip;
  final TransformClipFn _transformClip;
  final MeasureAspectRatioFn _measureAspectRatio;
  final WriteStopMotionFrameFn _writeStopMotionFrame;
  final ChromaKeyBakeFn _bakeChromaKey;
  final MergeClipsFn _mergeClips;
  final FlattenClipForLibraryFn _flattenClipForLibrary;
  final CleanupFlattenedClipFn _cleanupFlattenedClip;
  final DeferFileCleanupFn _deferFileCleanup;
  final SaveClipToLibraryFn _saveClipToLibrary;

  /// `null` when nothing is wired to bake chroma-key takes, which leaves them
  /// raw — see [BakeCapturedChromaKeyFn].
  final BakeCapturedChromaKeyFn? _bakeCapturedChromaKey;
  final CapturedChromaKeysBakedFn? _onCapturedChromaKeysBaked;

  /// Told of each merge; see [ClipsMergedFn].
  final ClipsMergedFn? _onClipsMerged;
  final ExtractPosterFn _extractPoster;
  final RenderClipPlaceholderFn _renderClipPlaceholder;
  final RenderFreezeFrameFn _renderFreezeFrame;
  final MaterializeStopMotionClipFn _materializeStopMotionClip;
  final SampleStopMotionFramesFn _sampleStopMotionFrames;
  final CleanupSampledFramesFn _cleanupSampledFrames;

  // === CLIP DATA ===

  /// Changes to the cut positions to sync back to the recording session.
  ///
  /// A duration change can emit the initial empty cuts before restored cuts
  /// arrive. Treat that initial value as already seen or it overwrites the
  /// session, which echoes it back as a new change. A later undo to empty
  /// still needs to reach the session.
  Stream<List<Duration>> get seriesCutsChanges {
    final initial = state.seriesCuts;
    const equality = ListEquality<Duration>();
    return stream
        .map((state) => state.seriesCuts)
        .distinct(equality.equals)
        .skipWhile((cuts) => equality.equals(cuts, initial));
  }

  void _onInitialized(
    ClipEditorInitialized event,
    Emitter<ClipEditorState> emit,
  ) {
    // While a split is in flight (including splits still queued behind it),
    // this bloc owns the clip list optimistically — the split has already
    // inserted its result, but the editor-history round-trip that drives the
    // canvas re-sync still reflects the pre-split state. Applying that stale
    // snapshot here wipes the just-applied (queued) split, which then never
    // appears. Defer: the post-split reconcile re-syncs once isSplitting
    // clears. The canvas guards its dispatch on the same condition; this is
    // the matching guard for any other re-init source.
    if (state.isSplitting) {
      Log.debug(
        '📋 Ignoring clip re-init during in-flight split '
        '(${event.clips.length} clip(s))',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return;
    }
    Log.debug(
      '📋 Initialized with ${event.clips.length} clip(s)',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );
    emit(state.copyWith(clips: List.unmodifiable(event.clips)));
  }

  void _onClipRemoved(
    ClipEditorClipRemoved event,
    Emitter<ClipEditorState> emit,
  ) {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;

    final newClips = List<DivineVideoClip>.of(state.clips)..removeAt(index);

    Log.debug(
      '🗑️ Removed clip ${event.clipId} (${newClips.length} remaining)',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    emit(state.copyWith(clips: List.unmodifiable(newClips)));
  }

  void _onClipInserted(
    ClipEditorClipInserted event,
    Emitter<ClipEditorState> emit,
  ) {
    final newClips = List<DivineVideoClip>.of(state.clips)
      ..insert(event.index.clamp(0, state.clips.length), event.clip);

    Log.debug(
      '➕ Inserted clip ${event.clip.id} at index ${event.index}',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    emit(state.copyWith(clips: List.unmodifiable(newClips)));
  }

  void _onClipUpdated(
    ClipEditorClipUpdated event,
    Emitter<ClipEditorState> emit,
  ) {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;

    final newClips = List<DivineVideoClip>.of(state.clips)
      ..[index] = event.clip;

    // A frame delete/reorder replaces the stop-motion clip with a shorter or
    // reordered frame list; clamp the selection so it never points past the end.
    final selected = state.selectedFrameIndex;
    final frames = event.clip.stopMotionFrames;
    final clampedSelection = frames == null
        ? selected
        : frames.isEmpty
        ? null
        : selected?.clamp(0, frames.length - 1);
    final prunedMultiSelection = frames != null
        ? {
            for (final index in state.selectedFrameIndexes)
              if (index < frames.length) index,
          }
        : state.selectedFrameIndexes;

    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        selectedFrameIndex: clampedSelection,
        clearSelectedFrameIndex:
            selected != null &&
            event.clip.video == null &&
            (frames == null || frames.isEmpty),
        selectedFrameIndexes: prunedMultiSelection,
      ),
    );
  }

  void _onLoopRepairApplied(
    ClipEditorLoopRepairApplied event,
    Emitter<ClipEditorState> emit,
  ) {
    if (!const ListEquality<DivineVideoClip>().equals(
          state.clips,
          event.expectedClips,
        ) ||
        state.hasPendingMediaOperation ||
        state.isTrimDragging) {
      emit(
        state.copyWith(
          isRepairingLoop: false,
          lastLoopRepair: ClipLoopRepairDiscarded(
            event.result,
            event.operationId,
          ),
        ),
      );
      return;
    }
    try {
      final before = state.clips;
      final after = LoopRepairInputMapper.applyResult(
        before,
        event.result,
        operationId: event.operationId,
        maxOutputDuration: state.maxOutputDuration,
      );
      emit(
        state.copyWith(
          clips: after,
          isRepairingLoop: false,
          lastLoopRepair: ClipLoopRepairSuccess(
            event.result,
            event.operationId,
            before: before,
            after: after,
          ),
        ),
      );
    } catch (error, stack) {
      addError(error, stack);
      emit(
        state.copyWith(
          isRepairingLoop: false,
          lastLoopRepair: ClipLoopRepairFailure(
            event.result,
            event.operationId,
          ),
        ),
      );
    }
  }

  void _onClipThumbnailUpdated(
    ClipEditorClipThumbnailUpdated event,
    Emitter<ClipEditorState> emit,
  ) {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;

    final newClips = List<DivineVideoClip>.of(state.clips)
      ..[index] = state.clips[index].copyWith(
        thumbnailPath: event.thumbnailPath,
      );

    emit(state.copyWith(clips: List.unmodifiable(newClips)));
  }

  // === CLIP SELECTION ===

  void _onClipSelected(
    ClipEditorClipSelected event,
    Emitter<ClipEditorState> emit,
  ) {
    final clips = state.clips;
    if (event.index < 0 || event.index >= clips.length) return;

    Log.debug(
      '🎯 Selected clip ${event.index}',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );
    emit(
      state.copyWith(
        currentClipIndex: event.index,
        splitPosition: Duration.zero,
        clearSelectedFrameIndex: true,
      ),
    );
  }

  void _onFrameSelected(
    ClipEditorFrameSelected event,
    Emitter<ClipEditorState> emit,
  ) {
    final clips = state.clips;
    if (!isStopMotionComposition(clips)) return;
    final frames = clips.first.stopMotionFrames;
    if (frames == null ||
        event.frameIndex < 0 ||
        event.frameIndex >= frames.length) {
      return;
    }

    emit(
      state.copyWith(
        currentClipIndex: 0,
        isEditing: true,
        selectedFrameIndex: event.frameIndex,
      ),
    );
  }

  // === MULTI-SELECT ===

  void _onMultiSelectStarted(
    ClipEditorMultiSelectStarted event,
    Emitter<ClipEditorState> emit,
  ) {
    final initialId = event.initialClipId;
    final selected = <String>{
      if (initialId != null && state.clips.any((c) => c.id == initialId))
        initialId,
    };
    emit(
      state.copyWith(
        isMultiSelectMode: true,
        isEditing: false,
        selectedClipIds: selected,
      ),
    );
  }

  void _onMultiSelectClipToggled(
    ClipEditorMultiSelectClipToggled event,
    Emitter<ClipEditorState> emit,
  ) {
    if (!state.isMultiSelectMode) return;
    if (!state.clips.any((c) => c.id == event.clipId)) return;

    final selected = Set<String>.of(state.selectedClipIds);
    if (!selected.remove(event.clipId)) {
      selected.add(event.clipId);
    }
    emit(state.copyWith(selectedClipIds: selected));
  }

  void _onMultiSelectCancelled(
    ClipEditorMultiSelectCancelled event,
    Emitter<ClipEditorState> emit,
  ) {
    emit(
      state.copyWith(
        isMultiSelectMode: false,
        selectedClipIds: const {},
        selectedFrameIndexes: const {},
      ),
    );
  }

  void _onFrameMultiSelectStarted(
    ClipEditorFrameMultiSelectStarted event,
    Emitter<ClipEditorState> emit,
  ) {
    if (!isStopMotionComposition(state.clips)) return;
    final frames = state.clips.first.stopMotionFrames ?? const [];
    final initial = event.initialFrameIndex;
    emit(
      state.copyWith(
        isMultiSelectMode: true,
        isEditing: false,
        clearSelectedFrameIndex: true,
        selectedFrameIndexes: {
          if (initial != null && initial >= 0 && initial < frames.length)
            initial,
        },
      ),
    );
  }

  void _onFrameMultiSelectToggled(
    ClipEditorFrameMultiSelectToggled event,
    Emitter<ClipEditorState> emit,
  ) {
    if (!state.isMultiSelectMode) return;
    if (!isStopMotionComposition(state.clips)) return;
    final frames = state.clips.first.stopMotionFrames ?? const [];
    if (event.frameIndex < 0 || event.frameIndex >= frames.length) return;

    final selected = Set<int>.of(state.selectedFrameIndexes);
    if (!selected.remove(event.frameIndex)) {
      selected.add(event.frameIndex);
    }
    emit(state.copyWith(selectedFrameIndexes: selected));
  }

  void _onFrameMultiSelectionSet(
    ClipEditorFrameMultiSelectionSet event,
    Emitter<ClipEditorState> emit,
  ) {
    if (!state.isMultiSelectMode) return;
    if (!isStopMotionComposition(state.clips)) return;
    final frames = state.clips.first.stopMotionFrames ?? const [];
    if (event.frameIndexes.any(
      (index) => index < 0 || index >= frames.length,
    )) {
      return;
    }
    emit(state.copyWith(selectedFrameIndexes: event.frameIndexes));
  }

  void _onSelectedClipsRemoved(
    ClipEditorSelectedClipsRemoved event,
    Emitter<ClipEditorState> emit,
  ) {
    final selected = state.selectedClipIds;
    if (selected.isEmpty) return;

    final previousClips = state.clips;
    final remaining = previousClips
        .where((c) => !selected.contains(c.id))
        .toList();
    // At least one clip must always remain in the timeline.
    if (remaining.isEmpty) return;

    Log.info(
      '🗑️ Removed ${previousClips.length - remaining.length} selected clip(s)',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    emit(
      state.copyWith(
        clips: List.unmodifiable(remaining),
        currentClipIndex: state.currentClipIndex.clamp(0, remaining.length - 1),
        isMultiSelectMode: false,
        selectedClipIds: const {},
        lastClipsRemovedResult: ClipsRemovedResult(
          previousClips: previousClips,
        ),
      ),
    );
  }

  Future<void> _onSelectedClipsMergeRequested(
    ClipEditorSelectedClipsMergeRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final selectedIds = state.selectedClipIds;
    final selectedClips = state.clips
        .where((c) => selectedIds.contains(c.id))
        .toList();
    if (selectedClips.length < 2) return;

    final renderId = 'merge_${DateTime.now().microsecondsSinceEpoch}';

    Log.info(
      '🧬 Merging ${selectedClips.length} selected clip(s)',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    emit(state.copyWith(isMerging: true, mergingRenderId: renderId));

    try {
      final merged = await _mergeClips(
        clips: await _withCapturedChromaKeysBaked(selectedClips),
        renderId: renderId,
      );

      if (merged == null) {
        // Matrix-NO: render cancel/failure is surfaced as a null output by
        // VideoEditorRenderService.renderVideo (Network/IO).
        emit(
          state.copyWith(
            isMerging: false,
            clearMergingRenderId: true,
            lastMergeResult: ClipMergeFailure(),
          ),
        );
        return;
      }

      // Reconcile against current state after the async gap. The full-screen
      // progress overlay blocks competing edits, but guard anyway so a stale
      // result never resurrects removed clips.
      final currentClips = state.clips;
      final stillPresent = selectedIds.every(
        (id) => currentClips.any((c) => c.id == id),
      );
      if (!stillPresent) {
        Log.warning(
          '⚠️ Merge result discarded: a selected clip no longer exists',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
        emit(
          state.copyWith(
            isMerging: false,
            clearMergingRenderId: true,
            isMultiSelectMode: false,
            selectedClipIds: const {},
            lastMergeResult: ClipMergeDiscarded(),
          ),
        );
        return;
      }

      if (_onClipsMerged?.call(merged, selectedClips) == false) {
        Log.warning(
          '⚠️ Merge declined: its posted footage cannot be told apart',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
        emit(
          state.copyWith(
            isMerging: false,
            clearMergingRenderId: true,
            lastMergeResult: ClipMergeFailure(),
          ),
        );
        await VideoEditorMergeService.discard(merged);
        return;
      }

      final earliestIndex = currentClips.indexWhere(
        (c) => selectedIds.contains(c.id),
      );
      final newClips =
          currentClips.where((c) => !selectedIds.contains(c.id)).toList()
            ..insert(earliestIndex, merged);

      emit(
        state.copyWith(
          clips: List.unmodifiable(newClips),
          currentClipIndex: earliestIndex,
          isMerging: false,
          clearMergingRenderId: true,
          isMultiSelectMode: false,
          selectedClipIds: const {},
          lastMergeResult: ClipMergeSuccess(previousClips: currentClips),
        ),
      );

      Log.info(
        '✅ Merged into clip ${merged.id}',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
    } catch (e, stackTrace) {
      final error = switch (e) {
        StateError() || TypeError() || RangeError() => Reportable(
          e,
          context: '_onSelectedClipsMergeRequested',
        ),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to merge clips: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(
        state.copyWith(
          isMerging: false,
          clearMergingRenderId: true,
          lastMergeResult: ClipMergeFailure(),
        ),
      );
    }
  }

  // === EDITING MODE ===

  void _onEditingStarted(
    ClipEditorEditingStarted event,
    Emitter<ClipEditorState> emit,
  ) {
    final clips = state.clips;
    if (state.currentClipIndex >= clips.length) return;

    Log.info(
      '✂️ Started editing clip ${state.currentClipIndex}',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );
    emit(
      state.copyWith(
        isEditing: true,
        splitPosition: clips[state.currentClipIndex].trimmedDuration ~/ 2,
      ),
    );
  }

  void _onEditingStopped(
    ClipEditorEditingStopped event,
    Emitter<ClipEditorState> emit,
  ) {
    Log.info(
      '✅ Stopped editing clip ${state.currentClipIndex}',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );
    emit(state.copyWith(isEditing: false, clearSelectedFrameIndex: true));
  }

  void _onEditingToggled(
    ClipEditorEditingToggled event,
    Emitter<ClipEditorState> emit,
  ) {
    if (state.isEditing) {
      _onEditingStopped(const ClipEditorEditingStopped(), emit);
    } else {
      _onEditingStarted(const ClipEditorEditingStarted(), emit);
    }
  }

  void _onSplitPositionChanged(
    ClipEditorSplitPositionChanged event,
    Emitter<ClipEditorState> emit,
  ) {
    emit(state.copyWith(splitPosition: event.position));
  }

  // === SPLIT ===

  void _onOriginalClipReplaced(
    ClipEditorOriginalClipReplaced event,
    Emitter<ClipEditorState> emit,
  ) {
    final index = state.clips.indexWhere((c) => c.id == event.sourceClipId);
    if (index == -1) return;

    final newClips = List<DivineVideoClip>.of(state.clips)
      ..[index] = event.startClip
      ..insert(index + 1, event.endClip);

    Log.debug(
      '✂️ Replaced ${event.sourceClipId} with '
      '${event.startClip.id} + ${event.endClip.id}',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    emit(state.copyWith(clips: List.unmodifiable(newClips)));
  }

  Future<void> _onSplitRequested(
    ClipEditorSplitRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final clips = state.clips;
    // Resolve the target from the event (captured at dispatch) so a queued
    // split still hits the intended clip; fall back to the current selection.
    final index = event.clipId != null
        ? clips.indexWhere((c) => c.id == event.clipId)
        : state.currentClipIndex;
    if (index < 0 || index >= clips.length) return;

    final selectedClip = clips[index];
    final splitPosition = event.splitPosition ?? state.splitPosition;

    // Validate split position before changing state
    if (!VideoEditorSplitService.isValidSplitPosition(
      selectedClip,
      splitPosition,
    )) {
      Log.warning(
        '⚠️ Invalid split position ${splitPosition.inSeconds}s - '
        'clips must be at least '
        '${VideoEditorSplitService.minClipDuration.inMilliseconds}ms',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return;
    }

    Log.info(
      '✂️ Splitting clip ${selectedClip.id} at '
      '${splitPosition.inSeconds}s',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    // Stop editing mode
    emit(
      state.copyWith(
        isEditing: false,
        isSplitting: true,
        splittingClipId: selectedClip.id,
      ),
    );

    ClipSplitFailure? splitFailure;
    String? splitStartClipId;
    String? splitEndClipId;
    try {
      // Emit directly from callbacks instead of dispatching events.
      // Cross-event-type handlers run concurrently in BLoC, which
      // caused a race where a follow-up clip update was processed before
      // the new clip ids were inserted — the index lookup failed and the
      // clips kept pointing at the original source video.
      await _splitClip(
        sourceClip: selectedClip,
        splitPosition: splitPosition,
        onClipsCreated: (startClip, endClip) {
          splitStartClipId = startClip.id;
          splitEndClipId = endClip.id;

          // The background thumbnail callback can fire after the bloc is
          // closed (user navigates away from the editor) — guard each one
          // against a done emitter.
          if (emit.isDone) return;
          final clips = state.clips;
          final index = clips.indexWhere((c) => c.id == selectedClip.id);
          if (index == -1) return;
          // Preserve the user's live selection identity across the insert. The
          // split may target a clip *before* the currently-selected one (the
          // user can switch clips while an earlier split renders), and
          // inserting the tail shifts every later index by one — re-point
          // currentClipIndex at the same clip so the selection doesn't
          // silently jump. When the selected clip *is* the split source, its
          // id is gone (replaced by startClip); keep the index unchanged so it
          // lands on startClip.
          final currentIndex = state.currentClipIndex;
          final selectedClipId =
              currentIndex >= 0 && currentIndex < clips.length
              ? clips[currentIndex].id
              : null;
          final newClips = List<DivineVideoClip>.of(clips)
            ..[index] = startClip
            ..insert(index + 1, endClip);
          final newSelectedIndex = selectedClipId == null
              ? currentIndex
              : newClips.indexWhere((c) => c.id == selectedClipId);
          emit(
            state.copyWith(
              clips: List.unmodifiable(newClips),
              currentClipIndex: newSelectedIndex >= 0
                  ? newSelectedIndex
                  : currentIndex,
              lastSplit: ClipSplitEvent(
                sourceClipId: selectedClip.id,
                startClipId: startClip.id,
                endClipId: endClip.id,
                absoluteSplitPosition: selectedClip.trimStart + splitPosition,
                sourceDuration: selectedClip.duration,
                sourceTrimStart: selectedClip.trimStart,
                sourceTrimEnd: selectedClip.trimEnd,
              ),
            ),
          );
          Log.debug(
            '✂️ Replaced ${selectedClip.id} with '
            '${startClip.id} + ${endClip.id}',
            name: 'ClipEditorBloc',
            category: LogCategory.video,
          );
        },
        onThumbnailExtracted: (clip, thumbnailPath) {
          // The thumbnail decode is fire-and-forget, so it lands after this
          // split handler completes and its emitter is done. Dispatch a fresh
          // event so the poster still updates (unless the bloc was closed).
          if (isClosed) return;
          add(
            ClipEditorClipThumbnailUpdated(
              clipId: clip.id,
              thumbnailPath: thumbnailPath,
            ),
          );
        },
      );

      // onFinalClipInvalidated reaches into the editor screen that owns this
      // bloc. The trim-based split is instant, but the same callback also
      // guards long clip renders elsewhere (reverse / transform, ~15-20s) that
      // can land after the user backs out — the screen callback must guard on
      // `mounted`; the bloc can't detect the torn-down screen from this side.
      onFinalClipInvalidated.call();

      Log.info(
        '✅ Successfully split clip into 2 segments',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
    } catch (e, stackTrace) {
      // Matrix-NO: rethrown render exceptions and file IO. ArgumentError from
      // VideoEditorSplitService is pre-validated by isValidSplitPosition at
      // line 259 above and cannot reach this catch.
      addError(e, stackTrace);
      Log.error(
        '❌ Failed to split clip: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      splitFailure = ClipSplitFailure();
    } finally {
      if (!emit.isDone) {
        final rollbackClips = splitFailure == null
            ? null
            : _clipsWithFailedSplitRolledBack(
                state.clips,
                sourceClip: selectedClip,
                startClipId: splitStartClipId,
                endClipId: splitEndClipId,
              );
        emit(
          state.copyWith(
            clips: rollbackClips,
            isSplitting: false,
            clearSplittingClipId: true,
            lastSplitFailure: splitFailure,
            clearLastSplit: splitFailure != null,
          ),
        );
      }
    }
  }

  List<DivineVideoClip>? _clipsWithFailedSplitRolledBack(
    List<DivineVideoClip> clips, {
    required DivineVideoClip sourceClip,
    required String? startClipId,
    required String? endClipId,
  }) {
    if (startClipId == null || endClipId == null) return null;

    final startIndex = clips.indexWhere((clip) => clip.id == startClipId);
    if (startIndex == -1 || startIndex + 1 >= clips.length) return null;
    if (clips[startIndex + 1].id != endClipId) return null;

    final restoredClips = List<DivineVideoClip>.of(clips)
      ..replaceRange(startIndex, startIndex + 2, [sourceClip]);
    return List.unmodifiable(restoredClips);
  }

  // === TRIM ===

  void _onTrimUpdated(
    ClipEditorTrimUpdated event,
    Emitter<ClipEditorState> emit,
  ) {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;

    final clip = state.clips[index];
    final maxTrim = clip.duration - TimelineConstants.minTrimDuration;
    // A trim-based split's end half carries a source floor so its start handle
    // can't be dragged back before the split into the start half's frames.
    // The upper bound can dip below that floor when the visible span is shorter
    // than minTrimDuration (the split guard allows a 30ms half); keep the floor
    // authoritative so the clamp can never emit a trimStart below it.
    final minStart = clip.minTrimStart;
    final maxStart = (maxTrim - clip.trimEnd) < minStart
        ? minStart
        : maxTrim - clip.trimEnd;
    var clampedStart = event.trimStart < minStart
        ? minStart
        : event.trimStart > maxStart
        ? maxStart
        : event.trimStart;
    var clampedEnd = event.trimEnd < Duration.zero
        ? Duration.zero
        : event.trimEnd > maxTrim - clampedStart
        ? maxTrim - clampedStart
        : event.trimEnd;

    // Locked to a sound, the other clips make up the change so the video
    // keeps ending with it, and the handle stops where they can give no more.
    var clips = state.clips;
    final base = state.soundLockTrimBase;
    final lock = state.soundLock;
    if (base != null && lock != null) {
      final locked = lockedTrim(
        base: base,
        current: state.clips,
        clipId: clip.id,
        isStart: event.isStart,
        length: clip.duration - clampedStart - clampedEnd,
        target: lock.duration,
      );
      if (locked != null) {
        clips = locked.clips;
        if (event.isStart) {
          clampedStart = clip.duration - clampedEnd - locked.length;
        } else {
          clampedEnd = clip.duration - clampedStart - locked.length;
        }
      }
    }

    // A trimmed start leaves a mask's motion on the frames it was set on:
    // its keyframes count from the clip's start, so they move against it.
    final mask = clip.mask?.shiftedBy(
      -clip.sourceOffsetToPlaybackOffset(clampedStart - clip.trimStart),
    );
    final newClips = List<DivineVideoClip>.of(clips);
    newClips[index] = clip.copyWith(
      trimStart: clampedStart,
      trimEnd: clampedEnd,
      mask: mask,
    );

    // Position of the dragged handle within the clip's *untrimmed*
    // timeline (0..clip.duration). The preview player is switched to
    // a single-clip view of [event.clipId] for the duration of the
    // gesture, so seeking to this position lands on the correct frame.
    final trimPosition = event.isStart
        ? clampedStart
        : clip.duration - clampedEnd;

    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        trimPosition: trimPosition,
        trimmingClipId: event.clipId,
      ),
    );
  }

  void _onTrimDragStarted(
    ClipEditorTrimDragStarted event,
    Emitter<ClipEditorState> emit,
  ) {
    final locked = state.isLockedToSound;
    emit(
      state.copyWith(
        isTrimDragging: true,
        soundLockTrimBase: locked ? state.clips : null,
        clearSoundLockTrimBase: !locked,
      ),
    );
  }

  void _onTrimDragEnded(
    ClipEditorTrimDragEnded event,
    Emitter<ClipEditorState> emit,
  ) {
    emit(
      state.copyWith(
        isTrimDragging: false,
        clearTrimPosition: true,
        clearTrimmingClipId: true,
        clearSoundLockTrimBase: true,
      ),
    );
  }

  // === SOUND FIT ===

  void _onSoundFitRequested(
    ClipEditorSoundFitRequested event,
    Emitter<ClipEditorState> emit,
  ) {
    // A split in flight owns the clip list until it lands; trimming under it
    // would be overwritten by the halves it inserts.
    if (state.isSplitting || state.isTrimDragging) return;

    final previousClips = state.clips;
    final fitted = fitClipsToDuration(previousClips, event.soundEnd);
    if (fitted == null) {
      Log.info(
        'Clips cannot fit the sound: ${previousClips.length} clip(s), '
        'video ${soundFitOutputDuration(previousClips).inMilliseconds}ms, '
        'sound ${event.soundEnd.inMilliseconds}ms',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(lastSoundFitResult: ClipSoundFitImpossible()));
      return;
    }

    final lock = ClipSoundLock(
      soundId: event.soundId,
      duration: event.soundEnd,
      soundEnd: event.soundEnd,
    );
    if (identical(fitted, previousClips)) {
      emit(
        state.copyWith(
          soundLock: lock,
          lastSoundFitResult: ClipSoundFitAlreadyFitting(),
        ),
      );
      return;
    }

    Log.info(
      'Fitted ${fitted.length} clip(s) to the sound: '
      '${soundFitOutputDuration(previousClips).inMilliseconds}ms -> '
      '${soundFitOutputDuration(fitted).inMilliseconds}ms',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );
    emit(
      state.copyWith(
        clips: List.unmodifiable(fitted),
        soundLock: lock,
        lastSoundFitResult: ClipSoundFitSuccess(previousClips: previousClips),
      ),
    );
  }

  void _onSoundLockReleased(
    ClipEditorSoundLockReleased event,
    Emitter<ClipEditorState> emit,
  ) {
    if (state.soundLock == null) return;
    emit(state.copyWith(clearSoundLock: true, clearSoundLockTrimBase: true));
  }

  void _onLockedSoundChanged(
    ClipEditorLockedSoundChanged event,
    Emitter<ClipEditorState> emit,
  ) {
    final lock = state.soundLock;
    if (lock == null || lock.soundEnd == event.soundEnd) return;
    emit(state.copyWith(soundLock: lock.withSoundEnd(event.soundEnd)));
  }

  // === VOLUME ===

  void _onClipVolumeChanged(
    ClipEditorClipVolumeChanged event,
    Emitter<ClipEditorState> emit,
  ) {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;
    final nextVolume = event.volume.clamp(0.0, VideoEditorConstants.volumeMax);
    if (state.clips[index].volume == nextVolume) return;
    final updated = List<DivineVideoClip>.of(state.clips);
    updated[index] = updated[index].copyWith(volume: nextVolume);
    emit(
      state.copyWith(
        clips: List.unmodifiable(updated),
        clipsVolumeRevision: state.clipsVolumeRevision + 1,
      ),
    );
  }

  void _onAllClipsVolumeChanged(
    ClipEditorAllClipsVolumeChanged event,
    Emitter<ClipEditorState> emit,
  ) {
    final nextVolume = event.volume.clamp(0.0, VideoEditorConstants.volumeMax);
    if (state.clips.isEmpty) return;
    if (state.clips.every((c) => c.volume == nextVolume)) return;
    final updated = state.clips
        .map((c) => c.copyWith(volume: nextVolume))
        .toList(growable: false);
    emit(
      state.copyWith(
        clips: List.unmodifiable(updated),
        clipsVolumeRevision: state.clipsVolumeRevision + 1,
      ),
    );
  }

  // === SAVE TO CLIP LIBRARY ===

  /// Re-encodes the requested clip's trim window into its own file and stores
  /// it in the clip library, leaving the timeline untouched.
  ///
  /// `droppable` rather than `sequential`: while a save runs the controls
  /// disable Save on *every* clip (not just the in-flight one), so a second
  /// event here can only come from a double-tap race in the frame before that
  /// disable renders — queuing it would silently store a duplicate copy. Only
  /// one re-encode runs at a time; the user can still select and edit other
  /// clips, they just can't launch a concurrent save.
  Future<void> _onSaveClipToLibraryRequested(
    ClipEditorSaveClipToLibraryRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;
    final clip = state.clips[index];

    // Overlay windows are authored against the editor timeline — every clip at
    // its full playback length — so this clip's slice of it starts after every
    // preceding clip's playbackDuration. Window the overlays down to that slice
    // and rebase to zero, so the standalone render draws exactly what sat over
    // this clip, at the right moments (#5322).
    var clipStart = Duration.zero;
    for (var i = 0; i < index; i++) {
      clipStart += state.clips[i].playbackDuration;
    }
    final overlays = event.overlays?.windowedTo(
      start: clipStart,
      end: clipStart + clip.playbackDuration,
    );

    // Namespaced from the clip id so it can't collide with a concurrent
    // reverse render keyed on the same clip id.
    final renderId = '${clip.id}_clip_library_save';

    Log.info(
      '💾 Saving clip ${clip.id} to the clip library',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    emit(
      state.copyWith(
        isSavingClipToLibrary: true,
        savingClipToLibraryClipId: clip.id,
      ),
    );

    // The flattened file lands in the persistent documents dir, so any path
    // that doesn't hand it to the library must delete it — nothing else ever
    // reclaims an unreferenced documents-dir file. Held outside the try so the
    // catch can clean up a file that was rendered before a later step threw.
    DivineVideoClip? flattened;
    try {
      flattened = await _flattenClipForLibrary(
        clip: VideoEditorClipLibrarySaveService.withExtractedSound(
          (await _withCapturedChromaKeysBaked([clip])).single,
          event.audioTracks,
        ),
        renderId: renderId,
        overlays: overlays,
      );

      if (flattened == null) {
        // Matrix-NO: render cancel/failure surfaces as a null output from
        // VideoEditorRenderService.renderVideo (Network/IO). No file was
        // written, so there is nothing to clean up.
        emit(
          state.copyWith(
            isSavingClipToLibrary: false,
            clearSavingClipToLibraryClipId: true,
            lastClipLibrarySave: ClipLibrarySaveFailure(),
          ),
        );
        return;
      }

      // Reconcile after the async gap: the user can delete the source clip
      // while the ~15-20s re-encode runs. Saving it anyway would resurrect a
      // clip they just discarded.
      if (state.clips.every((c) => c.id != clip.id)) {
        Log.warning(
          '⚠️ Library save discarded: clip ${clip.id} no longer exists',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
        await _cleanupFlattenedClip(
          flattened,
          keepThumbnailPath: clip.thumbnailPath,
        );
        emit(
          state.copyWith(
            isSavingClipToLibrary: false,
            clearSavingClipToLibraryClipId: true,
            lastClipLibrarySave: ClipLibrarySaveDiscarded(),
          ),
        );
        return;
      }

      final saved = await _saveClipToLibrary(clip: flattened);

      if (!saved) {
        await _cleanupFlattenedClip(
          flattened,
          keepThumbnailPath: clip.thumbnailPath,
        );
      }

      emit(
        state.copyWith(
          isSavingClipToLibrary: false,
          clearSavingClipToLibraryClipId: true,
          lastClipLibrarySave: saved
              ? ClipLibrarySaveSuccess()
              : ClipLibrarySaveFailure(),
        ),
      );

      Log.info(
        saved
            ? '✅ Saved clip ${clip.id} to the library as ${flattened.id}'
            : '❌ Library rejected clip ${flattened.id}',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
    } catch (e, stackTrace) {
      if (flattened != null) {
        await _cleanupFlattenedClip(
          flattened,
          keepThumbnailPath: clip.thumbnailPath,
        );
      }
      final error = switch (e) {
        StateError() ||
        TypeError() ||
        RangeError() => Reportable(e, context: '_onSaveClipToLibraryRequested'),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to save clip to library: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          isSavingClipToLibrary: false,
          clearSavingClipToLibraryClipId: true,
          lastClipLibrarySave: ClipLibrarySaveFailure(),
        ),
      );
    }
  }

  // === IMPORT FROM CLIP LIBRARY ===

  Future<void> _onLibraryClipsImportRequested(
    ClipEditorLibraryClipsImportRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    // Unreadable stills (deleted or zero-byte captures) are dropped before
    // anything else looks at the set: an assembly over a missing file fails
    // the whole import, and a merge would carry the ghost into the clip.
    final picked = [
      for (final clip in event.clips) ?StopMotionFrameOps.sanitizedClip(clip),
    ];
    if (picked.isEmpty) {
      // The picker has already closed, so an empty result still owes the
      // user an answer when they did pick something.
      if (event.clips.isNotEmpty) {
        emit(
          state.copyWith(
            lastLibraryImportResult: ClipLibraryImportStillsMissing(),
          ),
        );
      }
      return;
    }

    final previousClips = state.clips;

    // The composition's kind decides the shape every picked clip takes: a
    // stop-motion composition turns footage into stills, a video composition
    // turns sets into clips. Neither ever changes kind on an import.
    if (isStopMotionComposition(previousClips)) {
      await _importIntoStopMotionComposition(
        picked,
        emit,
        audioTitle: event.audioTitle,
      );
      return;
    }

    final renderId = 'library_import_${DateTime.now().microsecondsSinceEpoch}';
    // A frames-only set has no file the video timeline could play, so it is
    // assembled into an mp4 here, once, and enters as a plain video clip. The
    // editor session stays a video session; only the set changes shape.
    final imported = <DivineVideoClip>[];
    final renderedPaths = <String?>[];
    var setIndex = 0;
    try {
      for (final clip in picked) {
        if (!clip.isStopMotion) {
          imported.add(clip);
          continue;
        }
        final taskId = '$renderId-${setIndex++}';
        emit(
          state.copyWith(
            isImportingLibraryClips: true,
            libraryImportRenderId: taskId,
          ),
        );
        final materialized = await _materializeStopMotionClip(
          clip,
          taskId: taskId,
        );
        if (materialized == null) {
          // Matrix-NO: a failed assembly surfaces as a null output (IO).
          Log.warning(
            '⚠️ Library import: assembling set ${clip.id} failed',
            name: 'ClipEditorBloc',
            category: LogCategory.video,
          );
          _abandonLibraryImport(
            emit,
            renderedPaths,
            ClipLibraryImportFailure(),
          );
          return;
        }
        renderedPaths.add(materialized.video?.file?.path);
        imported.add(materialized);
      }
    } on RenderCanceledException {
      // Teardown cancels the native task under it; nothing to report.
      _abandonLibraryImport(emit, renderedPaths, ClipLibraryImportDiscarded());
      return;
    } catch (e, stackTrace) {
      final error = switch (e) {
        StateError() || TypeError() || RangeError() => Reportable(
          e,
          context: '_onLibraryClipsImportRequested',
        ),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to import library clips: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      _abandonLibraryImport(emit, renderedPaths, ClipLibraryImportFailure());
      return;
    }

    // Closed while a set was assembling: the emit below would be dropped and
    // the rendered mp4s would be orphans no clip ever references.
    if (isClosed) {
      _abandonLibraryImport(emit, renderedPaths, ClipLibraryImportDiscarded());
      return;
    }

    // The composition keeps one shape even after reordering. Reframe each
    // incoming copy from its own saved frame, keeping its source and credits.
    final ratio = state.clips.firstOrNull?.targetAspectRatio;
    final fitted = ratio == null
        ? imported
        : [
            for (final clip in imported)
              if (clip.targetAspectRatio == ratio)
                clip
              else
                ...clipsWithAspectRatio([clip], ratio),
          ];

    Log.info(
      '📚 Added ${imported.length} library clip(s), '
      '$setIndex of them assembled from stills',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );
    // Appended to the list as it stands now, not to the snapshot: the
    // progress overlay blocks edits while a set assembles, but a queued
    // volume change or thumbnail refresh can still have landed meanwhile.
    emit(
      state.copyWith(
        clips: List.unmodifiable([...state.clips, ...fitted]),
        isImportingLibraryClips: false,
        clearLibraryImportRenderId: true,
        lastLibraryImportResult: ClipLibraryImportSuccess(
          previousClips: previousClips,
        ),
      ),
    );
  }

  /// The stop-motion half of a library import.
  ///
  /// Every picked set contributes its stills as they are, every picked video
  /// clip is sampled into stills at the composition's own hold, and all of it
  /// lands on the end of the single frames clip the frame-first editor edits
  /// (see StopMotionFrameOps.mergeClips for why there is exactly one), which
  /// takes on the source credits of everything picked. A
  /// sampled clip's audio comes along as a sound track over its stills — the
  /// stills themselves are silent, and the footage's own sound is usually the
  /// point of bringing it in.
  Future<void> _importIntoStopMotionComposition(
    List<DivineVideoClip> picked,
    Emitter<ClipEditorState> emit, {
    required String? audioTitle,
  }) async {
    final previousClips = state.clips;
    final sessionFrames = [
      for (final clip in previousClips) ...?clip.stopMotionFrames,
    ];
    // Sampled at the hold the composition already runs at, so the footage
    // keeps its own pace in the same cadence as the stills around it.
    final hold = StopMotionFrameOps.globalDefaultFramesPerImage(sessionFrames);
    final renderId = 'library_import_${DateTime.now().microsecondsSinceEpoch}';

    final frames = [...sessionFrames];
    final audioTracks = <AudioEvent>[];
    final sampledPaths = <String>[];
    var cursor = _framesSpan(frames);
    var clipIndex = 0;
    try {
      for (final clip in picked) {
        final stills = clip.stopMotionFrames;
        if (clip.isStopMotion && stills != null) {
          frames.addAll(stills);
          cursor += _framesSpan(stills);
          continue;
        }
        final taskId = '$renderId-${clipIndex++}';
        emit(
          state.copyWith(
            isImportingLibraryClips: true,
            libraryImportRenderId: taskId,
            libraryImportProgress: 0,
          ),
        );
        final sampled = await _sampleStopMotionFrames(
          clip,
          framesPerImage: hold,
          taskId: taskId,
          // The decoder reports through the frames it delivers, not the
          // plugin's progress channel, so the overlay reads it from here.
          onProgress: (progress) =>
              emit(state.copyWith(libraryImportProgress: progress)),
        );
        if (sampled == null) {
          // Matrix-NO: a clip the decoder cannot read is an IO failure.
          Log.warning(
            '⚠️ Library import: sampling clip ${clip.id} produced no still',
            name: 'ClipEditorBloc',
            category: LogCategory.video,
          );
          await _abandonStopMotionImport(
            emit,
            sampledPaths: sampledPaths,
            audioTracks: audioTracks,
            result: ClipLibraryImportFailure(),
          );
          return;
        }
        sampledPaths.addAll(sampled.map((frame) => frame.path));
        final span = _framesSpan(sampled);
        final audio = await _extractSampledClipAudio(
          clip,
          startTime: cursor,
          span: span,
          title: audioTitle,
        );
        if (audio != null) audioTracks.add(audio);
        frames.addAll(sampled);
        cursor += span;
      }
    } on RenderCanceledException {
      await _abandonStopMotionImport(
        emit,
        sampledPaths: sampledPaths,
        audioTracks: audioTracks,
        result: ClipLibraryImportDiscarded(),
      );
      return;
    } catch (e, stackTrace) {
      final error = switch (e) {
        StateError() || TypeError() || RangeError() => Reportable(
          e,
          context: '_importIntoStopMotionComposition',
        ),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to import library clips into stop-motion: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      await _abandonStopMotionImport(
        emit,
        sampledPaths: sampledPaths,
        audioTracks: audioTracks,
        result: ClipLibraryImportFailure(),
      );
      return;
    }

    // Closed while a clip was sampling: the emit below would be dropped and
    // the stills would be orphans no history entry ever names.
    if (isClosed) {
      await _abandonStopMotionImport(
        emit,
        sampledPaths: sampledPaths,
        audioTracks: audioTracks,
        result: ClipLibraryImportDiscarded(),
      );
      return;
    }

    Log.info(
      '📚 Added ${picked.length} library clip(s) to the frames clip, '
      '$clipIndex of them sampled into stills',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );
    emit(
      state.copyWith(
        clips: List.unmodifiable([
          // Credits every clip whose stills landed here, or a remix sampled
          // in from someone else publishes without naming them.
          StopMotionFrameOps.clipWithFrames(
            previousClips.first,
            frames,
            mergedFrom: [...previousClips.skip(1), ...picked],
          ),
        ]),
        isImportingLibraryClips: false,
        clearLibraryImportRenderId: true,
        clearLibraryImportProgress: true,
        lastLibraryImportResult: ClipLibraryImportSuccess(
          previousClips: previousClips,
          audioTracks: audioTracks,
        ),
      ),
    );
  }

  static Duration _framesSpan(Iterable<StopMotionClipFrame> frames) =>
      frames.fold(Duration.zero, (sum, frame) => sum + frame.duration);

  /// The sound of a clip that was just sampled into stills, as a track over
  /// exactly those stills, or `null` when the clip has no sound to bring.
  ///
  /// Extracted at source pace to match the stills, which sample source time.
  /// A clip without an audio stream is an ordinary library clip, not a failed
  /// import: its stills land, silently.
  Future<AudioEvent?> _extractSampledClipAudio(
    DivineVideoClip clip, {
    required Duration startTime,
    required Duration span,
    required String? title,
  }) async {
    final videoPath = clip.video?.file?.path;
    if (videoPath == null) return null;

    final AudioExtractionResult result;
    try {
      result = await _audioExtractionService.extractAudioForDraft(
        videoPath: videoPath,
      );
    } on AudioExtractionException catch (e) {
      Log.info(
        '🎵 No audio track for sampled clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return null;
    }

    return AudioEvent(
      id:
          '${AudioEvent.localExtractedMarker}_'
          '${DateTime.now().microsecondsSinceEpoch}',
      pubkey: '',
      createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      url: result.audioFilePath,
      mimeType: result.mimeType,
      sha256: result.sha256Hash,
      fileSize: result.fileSize,
      duration: result.duration,
      title: title,
      startOffset: clip.trimStart,
      startTime: startTime,
      endTime: startTime + span,
      // The sound plays as the clip did.
      equalizer: clip.equalizer,
    );
  }

  /// Ends a stop-motion import that adds nothing: the timeline is left as it
  /// was, and the stills and sound files already produced for clips earlier
  /// in the same pick are deleted outright — no history entry names them.
  Future<void> _abandonStopMotionImport(
    Emitter<ClipEditorState> emit, {
    required List<String> sampledPaths,
    required List<AudioEvent> audioTracks,
    required ClipLibraryImportResult result,
  }) async {
    await _cleanupSampledFrames(sampledPaths);
    for (final track in audioTracks) {
      final path = track.localFilePath;
      if (path != null) await _cleanupDiscardedAudioExtraction(path);
    }
    emit(
      state.copyWith(
        isImportingLibraryClips: false,
        clearLibraryImportRenderId: true,
        clearLibraryImportProgress: true,
        lastLibraryImportResult: result,
      ),
    );
  }

  /// Ends a library import that adds nothing: the timeline is left as it
  /// was, and the mp4s already assembled for sets earlier in the same pick
  /// are queued for reclamation, since no clip will ever reference them.
  void _abandonLibraryImport(
    Emitter<ClipEditorState> emit,
    List<String?> renderedPaths,
    ClipLibraryImportResult result,
  ) {
    _deferFileCleanup(renderedPaths);
    emit(
      state.copyWith(
        isImportingLibraryClips: false,
        clearLibraryImportRenderId: true,
        lastLibraryImportResult: result,
      ),
    );
  }

  // === REVERSE ===

  Future<void> _onClipReverseRequested(
    ClipEditorClipReverseRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;

    final clip = state.clips[index];
    final videoPath = clip.requireVideo.file?.path;

    if (videoPath == null) {
      Log.warning(
        '⚠️ Reverse skipped: clip ${clip.id} has no local file',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(lastReverseResult: ClipReverseNoLocalFile()));
      return;
    }

    if (clip.reversed && clip.forwardVideoPath != null) {
      final restoredClip = clip.copyWith(
        video: EditorVideo.file(clip.forwardVideoPath),
        trimStart: clip.trimEnd,
        trimEnd: clip.trimStart,
        // Mirrored with the footage, so the slow motion stays on its moment.
        speedRamp: clip.speedRamp?.reversed,
        // The cache holds the whole file reversed; each frame keeps its motion.
        keyframes: clip.keyframesReversed(Duration.zero, clip.duration),
        reversed: false,
        // A different file is now the clip's video, so a recorded chroma-key
        // source no longer describes it. The key stays baked in; only
        // re-tuning it is lost.
        clearChromaKey: true,
        // The steadied or bouncing footage stays, but the records no longer
        // describe how to undo it.
        clearStabilization: true,
        clearBoomerang: true,
      );
      final newClips = List<DivineVideoClip>.of(state.clips)
        ..[index] = restoredClip;
      emit(
        state.copyWith(
          clips: List.unmodifiable(newClips),
          lastReverseResult: ClipReverseSuccess(),
        ),
      );
      onFinalClipInvalidated.call();
      _deferSupersededFiles(clip);
      return;
    }

    if (!clip.reversed && clip.reversedVideoPath != null) {
      final restoredClip = clip.copyWith(
        video: EditorVideo.file(clip.reversedVideoPath),
        trimStart: clip.trimEnd,
        trimEnd: clip.trimStart,
        speedRamp: clip.speedRamp?.reversed,
        keyframes: clip.keyframesReversed(Duration.zero, clip.duration),
        reversed: true,
        // See the forward branch above.
        clearChromaKey: true,
        // The steadied or bouncing footage stays, but the records no longer
        // describe how to undo it.
        clearStabilization: true,
        clearBoomerang: true,
      );
      final newClips = List<DivineVideoClip>.of(state.clips)
        ..[index] = restoredClip;
      emit(
        state.copyWith(
          clips: List.unmodifiable(newClips),
          lastReverseResult: ClipReverseSuccess(),
        ),
      );
      onFinalClipInvalidated.call();
      _deferSupersededFiles(clip);
      return;
    }

    emit(state.copyWith(isReversing: true, reversingClipId: clip.id));

    try {
      final reversedVideo = await _reverseClip(
        sourceClip: clip,
        renderId: clip.id,
      );

      // Screen dispose closes this bloc while a long reverse can still be
      // finishing. The new file is on disk either way — queue it when we can
      // no longer commit it to state.
      if (isClosed) {
        _deferOrphanedPaths([reversedVideo.file?.path]);
        return;
      }

      final currentClips = state.clips;
      final currentIndex = currentClips.indexWhere((c) => c.id == clip.id);
      if (currentIndex == -1) {
        Log.warning(
          '⚠️ Reverse result discarded: clip ${clip.id} no longer exists',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
        // The render never reached a clip, so nothing but this queue can name it.
        _deferOrphanedPaths([reversedVideo.file?.path]);
        emit(
          state.copyWith(
            isReversing: false,
            clearReversingClipId: true,
            lastReverseResult: ClipReverseDiscarded(),
          ),
        );
        return;
      }

      final currentClip = currentClips[currentIndex];

      // The reverse bakes the clip's visible window, so the result is a
      // standalone clip: its file is exactly the window reversed. Reset trims,
      // set [duration] to the window length, and clear the split floor — the
      // reversed file holds only this clip's frames, so there is no sibling to
      // guard and no capped-duration mismatch (the old trimStart/trimEnd swap
      // was only valid when duration == real file length).
      final renderedPath = reversedVideo.file?.path;
      final reversedDuration = clip.trimmedDuration;

      // The swap-based cached toggle only round-trips when the forward clip
      // spanned its whole file (trims zero); a windowed clip re-renders on
      // toggle instead. The render input (`videoPath`) holds content in the
      // clip's current direction, the output (`reversedVideo`) the opposite, so
      // map each to its matching cache slot.
      final keepCache =
          clip.trimStart == Duration.zero && clip.trimEnd == Duration.zero;
      final String? forwardVideoPath;
      final String? reversedVideoPath;
      if (!keepCache) {
        forwardVideoPath = null;
        reversedVideoPath = null;
      } else if (clip.reversed) {
        // Only the file just reversed and its render: a cached direction that
        // came with a received or restored clip was never rendered from it.
        forwardVideoPath = renderedPath;
        reversedVideoPath = videoPath;
      } else {
        forwardVideoPath = videoPath;
        reversedVideoPath = renderedPath;
      }

      final updatedClip = currentClip.copyWith(
        video: reversedVideo,
        trimStart: Duration.zero,
        trimEnd: Duration.zero,
        duration: reversedDuration,
        minTrimStart: Duration.zero,
        sourceStartOffset: Duration.zero,
        speedRamp: currentClip.speedRamp?.reversed,
        // The render reverses only the visible window.
        keyframes: currentClip.keyframesReversed(
          clip.trimStart,
          clip.trimStart + clip.trimmedDuration,
        ),
        reversed: !clip.reversed,
        forwardVideoPath: forwardVideoPath,
        reversedVideoPath: reversedVideoPath,
        clearForwardVideoPath: forwardVideoPath == null,
        clearReversedVideoPath: reversedVideoPath == null,
        // The reversed render is a new file; re-keying from the un-reversed
        // chroma source would undo the reverse.
        clearChromaKey: true,
        // The steadied or bouncing footage stays, but the records no longer
        // describe how to undo it.
        clearStabilization: true,
        clearBoomerang: true,
        // The render carries no manifest; an edit of it is signed against
        // the media it was reversed from.
        derivedFrom: clip.signingSources,
      );
      final newClips = List<DivineVideoClip>.of(currentClips)
        ..[currentIndex] = updatedClip;

      emit(
        state.copyWith(
          clips: List.unmodifiable(newClips),
          isReversing: false,
          clearReversingClipId: true,
          lastReverseResult: ClipReverseSuccess(),
        ),
      );

      onFinalClipInvalidated.call();
      _deferSupersededFiles(currentClip);
    } catch (e, stackTrace) {
      final error = switch (e) {
        StateError() ||
        TypeError() ||
        RangeError() => Reportable(e, context: '_onClipReverseRequested'),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to reverse clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(
        state.copyWith(
          isReversing: false,
          clearReversingClipId: true,
          lastReverseResult: ClipReverseFailure(),
        ),
      );
    }
  }

  // === BOOMERANG ===

  /// Toggles the boomerang of one clip.
  ///
  /// Unlike reverse, a boomerang changes how long the clip plays, so the
  /// widget layer writes the history entry itself, moving markers and sounds
  /// with it (see [ClipBoomerangSuccess]); [onFinalClipInvalidated] would
  /// write a second entry for the same change.
  Future<void> _onClipBoomerangRequested(
    ClipEditorClipBoomerangRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final clip = state.clips.firstWhereOrNull((c) => c.id == event.clipId);
    if (clip == null) return;

    final record = clip.boomerang;
    if (record != null) {
      _restoreFromBoomerang(clip, record, emit);
      return;
    }
    await _bounceClip(clip, emit);
  }

  /// Renders [clip] to play forward and then backward, and swaps the render
  /// in for it.
  Future<void> _bounceClip(
    DivineVideoClip clip,
    Emitter<ClipEditorState> emit,
  ) async {
    // The action bar offers this only on footage; a still bounces in place.
    if (!clip.canBoomerang) {
      Log.warning(
        '⚠️ Refusing to bounce clip ${clip.id}: not footage',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return;
    }
    // The action bar waits for a recorded green screen to bake: bounced
    // first, the key would land on the boomerang while its record still
    // points at the raw take.
    if (clip.hasPendingCaptureChromaKey) {
      Log.warning(
        '⚠️ Refusing to bounce clip ${clip.id}: its recorded chroma key is '
        'not baked yet',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return;
    }
    if (clip.video?.file?.path == null) {
      Log.warning(
        '⚠️ Boomerang skipped: clip ${clip.id} has no local file',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(lastBoomerangResult: ClipBoomerangNoLocalFile()));
      return;
    }
    if (_rejectTooLongBoomerang(clip.playbackDuration, emit)) return;

    final renderId = VideoEditorBoomerangService.renderIdFor(clip.id);
    emit(
      state.copyWith(
        isBoomeranging: true,
        boomerangingClipId: clip.id,
        boomerangRenderId: renderId,
      ),
    );

    BoomerangRender? render;
    try {
      render = await _renderBoomerang(sourceClip: clip, renderId: renderId);
    } catch (e, stackTrace) {
      _reportBoomerangFailure(e, stackTrace, clip.id);
    }

    // Screen dispose closes this bloc while a render can still be finishing.
    // The new file is on disk either way.
    if (isClosed) {
      _deferOrphanedPaths([render?.video.file?.path]);
      return;
    }
    if (render == null) {
      emit(
        state.copyWith(
          isBoomeranging: false,
          clearBoomerangingClipId: true,
          lastBoomerangResult: ClipBoomerangFailure(),
        ),
      );
      return;
    }

    final currentClips = state.clips;
    final index = currentClips.indexWhere((c) => c.id == clip.id);
    final current = index == -1 ? null : currentClips[index];
    // The render bounced the clip as it was when the user asked. Swapping it
    // in for a clip that has since been re-rendered or re-trimmed would undo
    // that edit.
    if (current == null ||
        current.video?.file?.path != clip.video?.file?.path ||
        current.trimStart != clip.trimStart ||
        current.trimEnd != clip.trimEnd) {
      Log.warning(
        '⚠️ Boomerang discarded: clip ${clip.id} changed during the render',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      _deferOrphanedPaths([render.video.file?.path]);
      emit(
        state.copyWith(
          isBoomeranging: false,
          clearBoomerangingClipId: true,
          lastBoomerangResult: ClipBoomerangDiscarded(),
        ),
      );
      return;
    }

    final newClips = List<DivineVideoClip>.of(currentClips)
      ..[index] = _bounced(current, render);
    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        isBoomeranging: false,
        clearBoomerangingClipId: true,
        lastBoomerangResult: ClipBoomerangSuccess(
          previousClips: currentClips,
          clipId: clip.id,
          bounced: true,
        ),
      ),
    );
    _deferSupersededFiles(current);
  }

  /// Puts back the clip [clip] was bounced from, which is a file swap.
  void _restoreFromBoomerang(
    DivineVideoClip clip,
    ClipBoomerang record,
    Emitter<ClipEditorState> emit,
  ) {
    if (!File(record.sourcePath).existsSync()) {
      Log.warning(
        '⚠️ Boomerang kept: footage ${record.sourcePath} of clip ${clip.id} '
        'is gone',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(lastBoomerangResult: ClipBoomerangOriginalMissing()));
      return;
    }

    // A speed curve set on the boomerang runs over both directions; the
    // footage gets the part that played forward. Trimming stretches a curve
    // over what is left rather than cutting it, so the forward part is still
    // its share of the whole boomerang the curve was mirrored over.
    final ramp = clip.speedRamp;
    final played = clip.duration.inMicroseconds;
    final forwardShare = played <= 0
        ? 1.0
        : record.sourceWindow.inMicroseconds / played;
    final restored = clip.copyWith(
      video: EditorVideo.file(record.sourcePath),
      duration: record.sourceDuration,
      trimStart: record.sourceTrimStart,
      trimEnd: record.sourceTrimEnd,
      minTrimStart: record.sourceMinTrimStart,
      sourceStartOffset: record.sourceStartOffset,
      speedRamp: ramp == null || forwardShare <= 0 || forwardShare >= 1
          ? ramp
          : ramp.cropped(0, forwardShare),
      keyframes: record.sourceKeyframes,
      clearBoomerang: true,
      derivedFrom: record.sourceDerivedFrom,
      clearDerivedFrom: record.sourceDerivedFrom == null,
    );

    final previousClips = state.clips;
    final newClips = [
      for (final c in previousClips)
        if (c.id == clip.id) restored else c,
    ];
    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        lastBoomerangResult: ClipBoomerangSuccess(
          previousClips: previousClips,
          clipId: clip.id,
          bounced: false,
        ),
      ),
    );
    _deferSupersededFiles(clip);
  }

  Future<void> _onSelectedClipsBoomerangRequested(
    ClipEditorSelectedClipsBoomerangRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    if (!state.canBoomerangSelection) return;
    final selectedIds = state.selectedClipIds;
    final selected = state.clips
        .where((c) => selectedIds.contains(c.id))
        .toList();

    // One clip toggles as the clip toolbar does. Turning a boomerang off
    // comes before the length check: the boomerang plays its footage twice,
    // so it can be longer than the footage a new one may be made from.
    if (selected.length == 1) {
      final clip = selected.single;
      final record = clip.boomerang;
      if (record == null &&
          _rejectTooLongBoomerang(clip.playbackDuration, emit)) {
        return;
      }
      emit(state.copyWith(isMultiSelectMode: false, selectedClipIds: const {}));
      if (record != null) {
        _restoreFromBoomerang(clip, record, emit);
      } else {
        await _bounceClip(clip, emit);
      }
      return;
    }

    final playback = selected.fold(
      Duration.zero,
      (sum, clip) => sum + clip.playbackDuration,
    );
    // Stays in multi-select so the user can pick fewer clips.
    if (_rejectTooLongBoomerang(playback, emit)) return;

    Log.info(
      '🪃 Bouncing ${selected.length} selected clip(s) as one boomerang',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    final mergeRenderId =
        'boomerang_merge_${DateTime.now().microsecondsSinceEpoch}';
    emit(
      state.copyWith(isBoomeranging: true, boomerangRenderId: mergeRenderId),
    );

    // The transition out of the selection leads into the clip after it, not
    // back into the bounce: render without it and hand it to the boomerang.
    final exit = selected.last.transition;
    final renderClips = [
      ...selected.take(selected.length - 1),
      selected.last.copyWith(clearTransition: true),
    ];

    DivineVideoClip? merged;
    BoomerangRender? render;
    try {
      merged = await _mergeClips(
        clips: await _withCapturedChromaKeysBaked(renderClips),
        renderId: mergeRenderId,
      );
      if (merged != null && !isClosed) {
        final renderId = VideoEditorBoomerangService.renderIdFor(merged.id);
        emit(state.copyWith(boomerangRenderId: renderId));
        render = await _renderBoomerang(sourceClip: merged, renderId: renderId);
      }
    } catch (e, stackTrace) {
      _reportBoomerangFailure(e, stackTrace, null);
    }

    final rendered = [...?merged?.ownedFilePaths, render?.video.file?.path];
    if (isClosed) {
      _deferOrphanedPaths(rendered);
      return;
    }
    if (merged == null || render == null) {
      _deferOrphanedPaths(rendered);
      emit(
        state.copyWith(
          isBoomeranging: false,
          clearBoomerangingClipId: true,
          lastBoomerangResult: ClipBoomerangFailure(),
        ),
      );
      return;
    }

    // Reconcile against current state after the async gap. The progress
    // overlay blocks competing edits, but guard anyway so a stale result never
    // resurrects removed clips.
    final currentClips = state.clips;
    if (!selectedIds.every((id) => currentClips.any((c) => c.id == id))) {
      Log.warning(
        '⚠️ Boomerang discarded: a selected clip no longer exists',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      _deferOrphanedPaths(rendered);
      emit(
        state.copyWith(
          isBoomeranging: false,
          clearBoomerangingClipId: true,
          isMultiSelectMode: false,
          selectedClipIds: const {},
          lastBoomerangResult: ClipBoomerangDiscarded(),
        ),
      );
      return;
    }

    final bounced = _bounced(merged.copyWith(transition: exit), render);
    final earliestIndex = currentClips.indexWhere(
      (c) => selectedIds.contains(c.id),
    );
    final newClips =
        currentClips.where((c) => !selectedIds.contains(c.id)).toList()
          ..insert(earliestIndex, bounced);

    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        currentClipIndex: earliestIndex,
        isBoomeranging: false,
        clearBoomerangingClipId: true,
        isMultiSelectMode: false,
        selectedClipIds: const {},
        lastBoomerangResult: ClipBoomerangSuccess(
          previousClips: currentClips,
          clipId: bounced.id,
          bounced: true,
        ),
      ),
    );
  }

  /// [clip] showing [render], with a record of what it was so the boomerang
  /// can be turned off again.
  ///
  /// The render holds only the part of the clip that played, so the boomerang
  /// starts untrimmed. Speed stays a setting of the clip; a speed curve is
  /// mirrored onto the way back so the slow motion lands on the same moment
  /// both ways.
  DivineVideoClip _bounced(DivineVideoClip clip, BoomerangRender render) {
    final ramp = clip.speedRamp;
    return clip.copyWith(
      video: render.video,
      duration: render.duration,
      trimStart: Duration.zero,
      trimEnd: Duration.zero,
      minTrimStart: Duration.zero,
      sourceStartOffset: Duration.zero,
      speedRamp: ramp == null
          ? null
          : ClipBoomerang.bounceSpeedRamp(
              ramp,
              forwardShare:
                  render.forwardDuration.inMicroseconds /
                  render.duration.inMicroseconds,
            ),
      boomerang: ClipBoomerang(
        sourcePath: clip.requireVideo.file!.path,
        sourceDuration: clip.duration,
        sourceTrimStart: clip.trimStart,
        sourceTrimEnd: clip.trimEnd,
        sourceMinTrimStart: clip.minTrimStart,
        sourceStartOffset: clip.sourceStartOffset,
        sourceDerivedFrom: clip.derivedFrom,
        sourceKeyframes: clip.keyframes,
      ),
      // The render bakes the motion in, forward and back.
      keyframes: const [],
      // The caches hold the footage before the bounce.
      clearForwardVideoPath: true,
      clearReversedVideoPath: true,
      // The key and the steadying stay baked in; re-tuning them from their
      // sources would drop the bounce.
      clearChromaKey: true,
      clearStabilization: true,
      // The render carries no manifest; an edit of it is signed against the
      // media it was bounced from.
      derivedFrom: clip.signingSources,
    );
  }

  /// Whether footage that plays for [playback] would outgrow the export as a
  /// boomerang, which plays it twice; reports it when it would.
  ///
  /// The export stops at [ClipEditorState.maxOutputDuration], so the way
  /// back would be cut off.
  bool _rejectTooLongBoomerang(
    Duration playback,
    Emitter<ClipEditorState> emit,
  ) {
    final maxDuration = state.maxOutputDuration;
    if (playback * 2 <= maxDuration) return false;
    emit(
      state.copyWith(
        lastBoomerangResult: ClipBoomerangTooLong(
          maxSourceDuration: maxDuration ~/ 2,
        ),
      ),
    );
    return true;
  }

  void _reportBoomerangFailure(
    Object e,
    StackTrace stackTrace,
    String? clipId,
  ) {
    final error = switch (e) {
      StateError() ||
      TypeError() ||
      RangeError() => Reportable(e, context: '_bounceClip'),
      _ => e,
    };
    addError(error, stackTrace);
    Log.error(
      clipId == null
          ? '❌ Failed to bounce the selected clips: $e'
          : '❌ Failed to bounce clip $clipId: $e',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );
  }

  // === STABILIZE ===

  Future<void> _onClipStabilizeRequested(
    ClipEditorClipStabilizeRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;
    final clip = state.clips[index];

    if (clip.video?.file?.path == null) {
      Log.warning(
        '⚠️ Stabilize skipped: clip ${clip.id} has no local file',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(lastStabilizeResult: ClipStabilizeNoLocalFile()));
      return;
    }

    final record = clip.stabilization;
    if (record != null && !File(record.rawSourcePath).existsSync()) {
      Log.warning(
        '⚠️ Unstabilize skipped: footage ${record.rawSourcePath} of clip '
        '${clip.id} is gone',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(lastStabilizeResult: ClipStabilizeOriginalMissing()));
      return;
    }

    emit(
      state.copyWith(
        isStabilizing: true,
        stabilizingClipId: clip.id,
        // Turning it off renders only the green screen again, if anything.
        stabilizeRenderId: record == null
            ? ClipStabilizationService.renderIdFor(clip.id)
            : ChromaKeyBakeService.renderIdFor(clip.id),
        clearStabilizeProgress: true,
      ),
    );

    final rendered = <String?>[];
    try {
      final updated = record == null
          ? await _stabilize(clip, emit, rendered)
          : await _unstabilize(clip, record, rendered);

      // Screen dispose closes this bloc while a long render can still be
      // finishing. The new files are on disk either way.
      if (isClosed) {
        _deferOrphanedPaths(rendered);
        return;
      }

      final currentClips = state.clips;
      final currentIndex = currentClips.indexWhere((c) => c.id == clip.id);
      if (currentIndex == -1) {
        Log.warning(
          '⚠️ Stabilize result discarded: clip ${clip.id} no longer exists',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
        _deferOrphanedPaths(rendered);
        emit(
          state.copyWith(
            isStabilizing: false,
            clearStabilizingClipId: true,
            clearStabilizeProgress: true,
            lastStabilizeResult: ClipStabilizeDiscarded(),
          ),
        );
        return;
      }

      // [updated] is built from the clip as it was when the toggle started.
      // A split's poster decode can land on it during the render, so keep
      // the thumbnail the clip has now rather than the one it had then.
      final newClips = List<DivineVideoClip>.of(currentClips)
        ..[currentIndex] = updated.copyWith(
          thumbnailPath: currentClips[currentIndex].thumbnailPath,
        );
      emit(
        state.copyWith(
          clips: List.unmodifiable(newClips),
          isStabilizing: false,
          clearStabilizingClipId: true,
          clearStabilizeProgress: true,
          lastStabilizeResult: ClipStabilizeSuccess(stabilized: record == null),
        ),
      );
      onFinalClipInvalidated.call();
      _deferSupersededFiles(currentClips[currentIndex]);
    } catch (e, stackTrace) {
      if (isClosed) {
        _deferOrphanedPaths(rendered);
        return;
      }
      final error = switch (e) {
        StateError() ||
        TypeError() ||
        RangeError() => Reportable(e, context: '_onClipStabilizeRequested'),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to toggle stabilization of clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      _deferOrphanedPaths(rendered);
      emit(
        state.copyWith(
          isStabilizing: false,
          clearStabilizingClipId: true,
          clearStabilizeProgress: true,
          lastStabilizeResult: ClipStabilizeFailure(
            stabilizing: record == null,
          ),
        ),
      );
    }
  }

  /// Renders [clip] steadied and returns the clip that shows it.
  ///
  /// Stabilization works on raw footage, so a green screen baked into [clip]
  /// is applied again on top of the steadied render. The render covers a
  /// window of the footage; the trims are re-anchored to it.
  Future<DivineVideoClip> _stabilize(
    DivineVideoClip clip,
    Emitter<ClipEditorState> emit,
    List<String?> rendered,
  ) async {
    final render = await _stabilizeClip(
      sourceClip: clip,
      renderId: ClipStabilizationService.renderIdFor(clip.id),
      onProgress: (progress) {
        if (!emit.isDone) emit(state.copyWith(stabilizeProgress: progress));
      },
    );
    final steadyPath = render.video.file?.path;
    rendered.add(steadyPath);
    final window = render.window;

    // What the raw footage is made from, so turning stabilization off can
    // name it again: the footage under the key, or the clip's own sources.
    final rawSources = clip.chromaKey == null
        ? clip.derivedFrom
        : clip.unkeyedSources;
    final steadySources = [
      ...rawSources ??
          [
            C2paEditSource(
              path: render.rawSourcePath,
              recordingSha256: clip.recordingSha256,
            ),
          ],
      ...?clip.chromaKey?.backdropSources,
    ];

    final steadied = clip.copyWith(
      video: render.video,
      duration: window.end - window.start,
      trimStart: _atLeastZero(clip.trimStart - window.start),
      trimEnd: _atLeastZero(clip.trimEnd - (clip.duration - window.end)),
      minTrimStart: Duration.zero,
      sourceStartOffset: clip.sourceStartOffset + window.start,
      keyframes: clip.keyframesFrom(window.start),
      stabilization: ClipStabilization(
        rawSourcePath: render.rawSourcePath,
        windowStart: window.start,
        sourceDuration: clip.duration,
        sourceMinTrimStart: clip.minTrimStart,
        sourceStartOffset: clip.sourceStartOffset,
        sourceDerivedFrom: rawSources,
      ),
      // The reverse caches hold unsteadied footage.
      clearForwardVideoPath: true,
      clearReversedVideoPath: true,
      // The steadied render bounces, but the boomerang record describes
      // how to undo it on unsteadied footage.
      clearBoomerang: true,
      // The render carries no manifest; an edit of it is signed against the
      // footage it was steadied from.
      derivedFrom: steadySources,
    );
    // The key bake reports progress under its own render id. Without the
    // switch the spinner holds the steadying render's last value, full, for
    // the whole bake.
    if (clip.chromaKey != null && !emit.isDone) {
      emit(
        state.copyWith(
          stabilizeRenderId: ChromaKeyBakeService.renderIdFor(clip.id),
          clearStabilizeProgress: true,
        ),
      );
    }
    return _rekey(steadied, steadyPath!, rendered);
  }

  /// Restores [clip]'s unstabilized footage from [record], which the caller
  /// has found still on disk.
  ///
  /// A green screen baked into [clip] is applied again on top of the raw
  /// footage, which costs a render; without one this is a file swap.
  Future<DivineVideoClip> _unstabilize(
    DivineVideoClip clip,
    ClipStabilization record,
    List<String?> rendered,
  ) async {
    final raw = record.rawSourcePath;
    final restored = clip.copyWith(
      video: EditorVideo.file(raw),
      duration: record.sourceDuration,
      trimStart: record.windowStart + clip.trimStart,
      trimEnd:
          _atLeastZero(
            record.sourceDuration - record.windowStart - clip.duration,
          ) +
          clip.trimEnd,
      minTrimStart: record.sourceMinTrimStart,
      sourceStartOffset: record.sourceStartOffset,
      keyframes: clip.keyframesFrom(-record.windowStart),
      clearStabilization: true,
      clearForwardVideoPath: true,
      clearReversedVideoPath: true,
      derivedFrom: clip.chromaKey == null
          ? record.sourceDerivedFrom
          : [
              ...record.sourceDerivedFrom ??
                  [
                    C2paEditSource(
                      path: raw,
                      recordingSha256: clip.recordingSha256,
                    ),
                  ],
              ...clip.chromaKey!.backdropSources,
            ],
      clearDerivedFrom:
          clip.chromaKey == null && record.sourceDerivedFrom == null,
    );
    return _rekey(restored, raw, rendered);
  }

  /// [clip] with its green screen baked again onto [footagePath], or [clip]
  /// unchanged when it has none.
  Future<DivineVideoClip> _rekey(
    DivineVideoClip clip,
    String footagePath,
    List<String?> rendered,
  ) async {
    final key = clip.chromaKey;
    if (key == null) return clip;
    final keyed = await _bakeChromaKey(
      sourceClip: clip.copyWith(
        video: EditorVideo.file(footagePath),
        chromaKeySourcePath: footagePath,
      ),
      chromaKey: key,
      renderId: ChromaKeyBakeService.renderIdFor(clip.id),
    );
    rendered.add(keyed.video.file?.path);
    return clip.copyWith(video: keyed.video, chromaKeySourcePath: keyed.source);
  }

  static Duration _atLeastZero(Duration value) =>
      value.isNegative ? Duration.zero : value;

  // === TRANSFORM ===

  Future<void> _onChromaKeyRemoved(
    ClipEditorChromaKeyRemoved event,
    Emitter<ClipEditorState> emit,
  ) async {
    final clip = state.clips.firstWhereOrNull((c) => c.id == event.clipId);
    if (clip == null) return;

    final source = clip.chromaKeySourcePath;
    if (clip.chromaKey == null || source == null) return;

    // The clip kept the footage the key was applied to, so undoing it is a
    // file swap rather than another render. Without that file there is nothing
    // to go back to — report it instead of leaving the key on screen.
    if (!File(source).existsSync()) {
      Log.warning(
        '⚠️ Cannot drop the chroma key on clip ${clip.id}: '
        'its pre-key video $source is gone',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(lastChromaKeyResult: ChromaKeyRemoveFailure()));
      return;
    }

    // A key baked right after the take also moved the poster onto the
    // composite, so take a fresh one from the footage going back in.
    final poster = await _posterOf(source, at: clip.thumbnailTimestamp);
    final index = state.clips.indexWhere(
      (c) => c.id == clip.id && c.chromaKey == clip.chromaKey,
    );
    if (index == -1) {
      // The clip moved on while the poster was taken.
      if (poster != null) _deferFileCleanup([poster.path]);
      return;
    }

    final unkeyed = state.clips[index].unkeyedSources;
    final restored = state.clips[index].copyWith(
      video: EditorVideo.file(source),
      derivedFrom: unkeyed,
      clearDerivedFrom: unkeyed == null,
      thumbnailPath: poster?.path,
      thumbnailTimestamp: poster?.timestamp,
      clearChromaKey: true,
      // A removed key stays removed: a recorded one must not bake back in on
      // the next pass over the timeline.
      clearCaptureChromaKey: true,
      // The cached reverse files were rendered from the keyed video, so they
      // no longer match the footage this clip is going back to.
      clearForwardVideoPath: true,
      clearReversedVideoPath: true,
    );
    final newClips = List<DivineVideoClip>.of(state.clips)..[index] = restored;

    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        lastChromaKeyResult: ChromaKeySuccess(),
      ),
    );

    onFinalClipInvalidated.call();
    _deferSupersededFiles(clip);
  }

  /// [clips] with any key a take was recorded with baked in, for a render that
  /// reads them directly. See [bakePendingCapturedChromaKeys].
  Future<List<DivineVideoClip>> _withCapturedChromaKeysBaked(
    List<DivineVideoClip> clips,
  ) {
    final bake = _bakeCapturedChromaKey;
    if (bake == null) return Future.value(clips);
    return bakePendingCapturedChromaKeys(clips, bake);
  }

  /// A poster frame of the video at [path] near [at], or `null` when none can
  /// be taken, in which case the clip keeps its poster.
  Future<ThumbnailFileResult?> _posterOf(
    String path, {
    required Duration at,
  }) async {
    try {
      return await _extractPoster(videoPath: path, timestamp: at);
    } catch (e) {
      Log.warning(
        '⚠️ Could not take a poster frame from $path: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return null;
    }
  }

  /// Lifts a clip off the timeline so the widget layer can place it on the
  /// canvas, and either closes the gap it leaves or fills it with a still.
  ///
  /// The clip list mutation happens here; adding the layer and writing both to
  /// editor history is the widget layer's half, driven by
  /// [ClipEditorState.lastDetachResult]. Splitting it that way keeps the bloc
  /// free of the editor, and keeps the two changes in one undo entry.
  ///
  /// A key baked into the clip's file comes off onto the layer — see
  /// [_liftBakedChromaKey].
  Future<void> _onClipDetachRequested(
    ClipEditorClipDetachRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;
    final clip = state.clips[index];

    // Closing the gap is the one case a lone clip cannot take: the composition
    // would be left with no track at all. The action bar already hides it, so
    // this is the belt-and-braces half.
    final replacement = event.replacement;
    if (replacement == null && state.clips.length <= 1) {
      Log.warning(
        '⚠️ Refusing to detach the only clip without a replacement',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return;
    }

    DivineVideoClip? placeholder;
    if (replacement != null) {
      // Namespaced off the clip id like every other render here, so the
      // progress overlay keys on this encode and not a concurrent one.
      final renderId = '${clip.id}_detach';
      emit(
        state.copyWith(
          isDetaching: true,
          detachingClipId: clip.id,
          detachingRenderId: renderId,
        ),
      );
      try {
        placeholder = await _renderClipPlaceholder(
          fill: replacement,
          source: clip,
          taskId: renderId,
        );
      } catch (e, stackTrace) {
        final error = switch (e) {
          StateError() ||
          TypeError() ||
          RangeError() => Reportable(e, context: '_onClipDetachRequested'),
          _ => e,
        };
        addError(error, stackTrace);
        Log.error(
          '❌ Failed to render the placeholder for clip ${clip.id}: $e',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
      }

      // Leaving the editor mid-render still wrote a documents-dir file; hand it
      // to the reaper rather than orphaning it.
      if (isClosed) {
        _deferOrphanedPaths(placeholder?.ownedFilePaths ?? const <String?>[]);
        return;
      }

      if (placeholder == null) {
        emit(
          state.copyWith(
            isDetaching: false,
            clearDetachingClipId: true,
            lastDetachResult: ClipDetachFailure(),
          ),
        );
        return;
      }
    }

    final renders = <String>[];
    final lifted = await _liftBakedChromaKey(clip, renders);
    if (isClosed) {
      _deferOrphanedPaths([...?placeholder?.ownedFilePaths, ...renders]);
      return;
    }

    final currentClips = state.clips;
    final currentIndex = currentClips.indexWhere((c) => c.id == clip.id);
    if (currentIndex == -1) {
      Log.warning(
        '⚠️ Detach discarded: clip ${clip.id} no longer exists',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      _deferOrphanedPaths([...?placeholder?.ownedFilePaths, ...renders]);
      emit(
        state.copyWith(
          isDetaching: false,
          clearDetachingClipId: true,
          lastDetachResult: ClipDetachDiscarded(),
        ),
      );
      return;
    }

    final newClips = List<DivineVideoClip>.of(currentClips);
    if (placeholder == null) {
      newClips.removeAt(currentIndex);
    } else {
      newClips[currentIndex] = placeholder;
    }

    // The detached clip's files are deliberately *not* reaped: the layer that
    // now carries it plays from them, and a baked file it no longer plays is
    // kept by the layer so putting the clip back can restore it.
    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        currentClipIndex: currentIndex.clamp(
          0,
          newClips.isEmpty ? 0 : newClips.length - 1,
        ),
        isEditing: false,
        isDetaching: false,
        clearDetachingClipId: true,
        lastDetachResult: ClipDetachSuccess(
          previousClips: currentClips,
          // A layer is moved by keyframes of its own, on the canvas; the
          // clip's motion stays with the timeline.
          detachedClip: (lifted?.clip ?? clip).copyWith(keyframes: const []),
          placeholder: placeholder,
          bakedChromaKey: lifted?.baked,
        ),
      ),
    );
  }

  /// [clip] with the green screen baked into its file taken off again, for a
  /// detach, or `null` when it stays baked.
  ///
  /// On the timeline a key has to be burned into the file, which flattens the
  /// removed area to black or to the chosen fill. A detached clip is drawn
  /// over the track, so the layer can play the footage the key was applied to
  /// and apply the same key live: with no fill the removed area then shows the
  /// track underneath, and a later change to the key starts from the clean
  /// footage instead of keying a fill that is already blended into the edges.
  ///
  /// A colour or image fill moves along with the key, so the layer looks as
  /// the clip did. A library clip behind the subject stays baked: a layer has
  /// no second track to play it on. Without the footage the key was baked
  /// from there is nothing to play instead, so the key stays baked too.
  ///
  /// Writes a fresh poster from that footage, added to [renders]: a key baked
  /// right after the take moved the poster onto the keyed file, and under the
  /// live key that one would flash its fill while the layer's player loads.
  Future<({DivineVideoClip clip, DetachedClipBakedChromaKey baked})?>
  _liftBakedChromaKey(DivineVideoClip clip, List<String> renders) async {
    final key = clip.chromaKey;
    final source = clip.chromaKeySourcePath;
    final video = clip.video?.file?.path;
    if (key == null || source == null || video == null) return null;
    if (key.backgroundType == ClipChromaKeyBackgroundType.video) return null;

    final unkey = await _removedColorMask(clip, renders);
    if (unkey == null) return null;
    return (
      clip: unkey(clip),
      baked: DetachedClipBakedChromaKey(
        videoPath: video,
        sourcePath: source,
        chromaKey: key,
        thumbnailPath: clip.thumbnailPath,
        signsAsEdit:
            clip.derivedFrom != null &&
            const ListEquality<C2paEditSource>().equals(
              clip.derivedFrom,
              clip.sourcesWithChromaKey(key),
            ),
      ),
    );
  }

  /// Puts the clip a split-screen layout was rendered into on the timeline,
  /// after the clip under the playhead, or at the seam the playhead is on.
  ///
  /// The layout screen did the rendering; this is only the clip-list half.
  /// Writing it to editor history is the widget layer's, driven by
  /// [ClipEditorState.lastSplitScreenLayoutResult], the same division of work
  /// as a freeze frame.
  ///
  /// The clip joins between clips rather than cutting one in two, the way a
  /// clip put back from the canvas does. Placed first, it takes on the
  /// canvas's coordinate system from the clip that was first, so every layer
  /// already on the canvas stays where it is.
  void _onSplitScreenLayoutInserted(
    ClipEditorSplitScreenLayoutInserted event,
    Emitter<ClipEditorState> emit,
  ) {
    final previousClips = state.clips;
    final index = reattachInsertIndex(previousClips, event.playhead);
    var clip = event.clip;
    if (index == 0 && previousClips.isNotEmpty) {
      clip = clip.copyWith(
        videoAspectRatio: clip.videoAspectRatio,
        originalAspectRatio: previousClips.first.originalAspectRatio,
      );
    }

    final newClips = List<DivineVideoClip>.of(previousClips)
      ..insert(index, clip);

    Log.info(
      '🔲 Placed split-screen layout clip ${clip.id} at index $index',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        currentClipIndex: index,
        isEditing: false,
        lastSplitScreenLayoutResult: ClipSplitScreenLayoutResult(
          previousClips: previousClips,
          clipId: clip.id,
        ),
      ),
    );
  }

  /// Holds the frame under the playhead still for a beat, then lets the clip
  /// continue.
  ///
  /// The still goes where the frame was: between the two halves of the clip
  /// cut at the playhead, or in front of / after the whole clip when the
  /// playhead sits on its first or last frame. It is selected afterwards, so
  /// its trim handles — which set how long the freeze holds — are right there.
  /// Committing the longer timeline to editor history is the widget layer's
  /// half, driven by [ClipEditorState.lastFreezeFrameResult].
  Future<void> _onFreezeFrameRequested(
    ClipEditorFreezeFrameRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final clip = state.clips.firstWhereOrNull((c) => c.id == event.clipId);
    if (clip == null) return;
    // The action bar offers this only on footage; a still has no other frame
    // to hold.
    if (clip.isStopMotion || clip.isPlaceholder || clip.isFreezeFrame) {
      Log.warning(
        '⚠️ Refusing to freeze a frame of clip ${clip.id}: not footage',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return;
    }

    final plan = FreezeFrameRenderService.plan(clip, event.position);
    final renderId = '${clip.id}_freeze';
    emit(
      state.copyWith(
        isFreezingFrame: true,
        freezingFrameClipId: clip.id,
        freezingFrameRenderId: renderId,
      ),
    );

    DivineVideoClip? freeze;
    try {
      freeze = await _renderFreezeFrame(
        source: clip,
        framePosition: plan.framePosition,
        taskId: renderId,
      );
    } catch (e, stackTrace) {
      final error = switch (e) {
        StateError() ||
        TypeError() ||
        RangeError() => Reportable(e, context: '_onFreezeFrameRequested'),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to freeze a frame of clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
    }

    // Leaving the editor mid-render still wrote documents-dir files; hand them
    // to the reaper rather than orphaning them.
    if (isClosed) {
      _deferOrphanedPaths(freeze?.ownedFilePaths ?? const <String?>[]);
      return;
    }

    if (freeze == null) {
      emit(
        state.copyWith(
          isFreezingFrame: false,
          clearFreezingFrameClipId: true,
          lastFreezeFrameResult: ClipFreezeFrameFailure(),
        ),
      );
      return;
    }

    final currentClips = state.clips;
    final index = currentClips.indexWhere((c) => c.id == clip.id);
    final current = index == -1 ? null : currentClips[index];
    // The frame was read from the clip as it was when the user asked. A clip
    // that has since been removed, re-rendered or re-trimmed no longer has
    // that frame where the plan put it.
    if (current == null ||
        current.video?.file?.path != clip.video?.file?.path ||
        current.trimStart != clip.trimStart ||
        current.trimEnd != clip.trimEnd) {
      Log.warning(
        '⚠️ Freeze frame discarded: clip ${clip.id} changed during the render',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      _deferOrphanedPaths(freeze.ownedFilePaths);
      emit(
        state.copyWith(
          isFreezingFrame: false,
          clearFreezingFrameClipId: true,
          lastFreezeFrameResult: ClipFreezeFrameDiscarded(),
        ),
      );
      return;
    }

    final newClips = List<DivineVideoClip>.of(currentClips);
    ClipSplitEvent? split;
    final int freezeIndex;
    switch (plan.placement) {
      case FreezeFramePlacement.before:
        freezeIndex = index;
        newClips.insert(freezeIndex, freeze);
      case FreezeFramePlacement.after:
        // The freeze now owns the boundary into the next clip (or the loop
        // back to the first), so the transition moves onto it.
        freezeIndex = index + 1;
        newClips
          ..[index] = current.copyWith(clearTransition: true)
          ..insert(
            freezeIndex,
            freeze.copyWith(transition: current.transition),
          );
      case FreezeFramePlacement.split:
        final (startClip, endClip) = VideoEditorSplitService.trimSplit(
          sourceClip: current,
          splitPosition: plan.framePosition - current.trimStart,
        );
        freezeIndex = index + 1;
        newClips
          ..[index] = startClip
          ..insert(freezeIndex, freeze)
          // The held frame is the end half's first frame, so it is also the
          // poster a split would otherwise decode for it.
          ..insert(
            freezeIndex + 1,
            endClip.copyWith(thumbnailPath: freeze.thumbnailPath),
          );
        split = ClipSplitEvent(
          sourceClipId: current.id,
          startClipId: startClip.id,
          endClipId: endClip.id,
          absoluteSplitPosition: plan.framePosition,
          sourceDuration: current.duration,
          sourceTrimStart: current.trimStart,
          sourceTrimEnd: current.trimEnd,
        );
    }

    Log.info(
      '🧊 Froze ${plan.framePosition.inMilliseconds}ms of clip ${clip.id} '
      '(${plan.placement.name}) as ${freeze.id}',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        currentClipIndex: freezeIndex,
        isEditing: true,
        lastSplit: split,
        isFreezingFrame: false,
        clearFreezingFrameClipId: true,
        lastFreezeFrameResult: ClipFreezeFrameSuccess(
          previousClips: currentClips,
          freezeClipId: freeze.id,
        ),
      ),
    );
  }

  /// Puts a clip detached onto the canvas back onto the timeline — the way
  /// back from [_onClipDetachRequested].
  ///
  /// Only what the layer showed comes back, as trim, so the footage the layer
  /// cut stays recoverable with the trim handles. The clip takes the slot its
  /// placeholder holds, if that is still on the timeline, and otherwise joins
  /// at the playhead.
  ///
  /// What the layer did on the canvas stays behind: its position, size and
  /// rotation have no timeline equivalent, and neither has its live green
  /// screen, which a timeline clip can only carry baked into its file. A key
  /// baked in before the clip was detached comes back while the layer still
  /// keys the footage it was baked from — see [_withBakedChromaKeyRestored].
  ///
  /// Removing the layer is the widget layer's half, driven by
  /// [ClipEditorState.lastDetachedClipReattachResult], so both changes land in
  /// one history entry.
  Future<void> _onDetachedClipReattachRequested(
    ClipEditorDetachedClipReattachRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    // A second tap can land before the layer has left the canvas, and its
    // request queues behind the first. By the time it runs the clip its layer
    // carried is already back, so there is nothing left to put back.
    final last = state.lastDetachedClipReattachResult;
    if (last != null &&
        last.layerId == event.layerId &&
        state.clips.any((c) => c.id == last.clipId)) {
      Log.debug(
        '↩️ Reattach ignored: the clip of layer ${event.layerId} is already '
        'back on the timeline',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return;
    }

    // A free crop on the canvas can have left the file any shape, and the
    // clip's recorded ratios are not a dependable answer for a draft that
    // went through both a timeline and a canvas crop. The preview fits the
    // clip's frames by this value, so it is read off the file.
    final video = event.clip.video;
    final measuredAspectRatio = video == null
        ? null
        : await _measureAspectRatio(video);
    if (isClosed) return;

    final currentClips = state.clips;
    var clip = detachedClipTrimmedToLayer(
      clip: _withBakedChromaKeyRestored(event),
      sourceOffset: event.sourceOffset,
      window: event.window,
    );
    // Duplicating or splitting a layer copies its clip id, so a second layer
    // of the same footage would otherwise collide with the first one back. A
    // new id makes a new clip, which — as with a timeline duplicate — keeps a
    // baked key's pixels in its file but not the key's record.
    if (currentClips.any((c) => c.id == clip.id)) {
      clip = clip.copyWith(
        id: '${clip.id}_${DateTime.now().microsecondsSinceEpoch}',
      );
    }

    final placeholderIndex = event.placeholderClipId == null
        ? -1
        : currentClips.indexWhere(
            (c) => c.isPlaceholder && c.id == event.placeholderClipId,
          );
    final index = placeholderIndex >= 0
        ? placeholderIndex
        : reattachInsertIndex(currentClips, event.playhead);

    clip = clip.copyWith(
      videoAspectRatio: measuredAspectRatio ?? clip.videoAspectRatio,
      // The first clip's ratio is the canvas coordinate system, and a canvas
      // crop rewrites a detached clip's. Inheriting the ratio the canvas
      // already has keeps every other layer where it is.
      originalAspectRatio: index == 0 && currentClips.isNotEmpty
          ? currentClips.first.originalAspectRatio
          : null,
      // The layer keeps the shape the video had when the clip left the
      // timeline, which a switch between square and 9:16 can have changed
      // since; put back first, the old one would switch the video back.
      targetAspectRatio: currentClips.firstOrNull?.targetAspectRatio,
    );

    final newClips = List<DivineVideoClip>.of(currentClips);
    if (placeholderIndex >= 0) {
      newClips[placeholderIndex] = clip;
    } else {
      newClips.insert(index, clip);
    }

    Log.debug(
      '↩️ Detached clip ${event.clip.id} back on the timeline at index $index '
      '(${placeholderIndex >= 0 ? 'placeholder slot' : 'playhead'})',
      name: 'ClipEditorBloc',
      category: LogCategory.video,
    );

    // The placeholder's files are deliberately not reaped: undo puts it back.
    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        currentClipIndex: index,
        isEditing: false,
        lastDetachedClipReattachResult: DetachedClipReattachResult(
          previousClips: currentClips,
          layerId: event.layerId,
          clipId: clip.id,
        ),
      ),
    );
  }

  /// The clip of [event] with the key it had baked in before it was detached
  /// swapped back in, or the clip as the layer plays it when that cannot be.
  ///
  /// Detaching took the key off the file and onto the layer, and the layer
  /// kept the baked file. Swapping it in again gives back the clip as it left
  /// the timeline, without a second render. That needs the layer to still
  /// play the footage the key was baked from — a crop on the canvas renders
  /// new footage — and the baked file to still be there. A layer whose key
  /// was taken off comes back without one, as it is shown; one whose key was
  /// changed gets the baked key back, the nearest a timeline clip can carry
  /// without a render.
  DivineVideoClip _withBakedChromaKeyRestored(
    ClipEditorDetachedClipReattachRequested event,
  ) {
    final clip = event.clip;
    final baked = event.bakedChromaKey;
    if (baked == null || event.chromaKey == null) return clip;
    if (clip.video?.file?.path != baked.sourcePath) return clip;
    if (!File(baked.videoPath).existsSync()) {
      Log.warning(
        '⚠️ Detached clip ${clip.id} comes back without its color mask: '
        'its masked video ${baked.videoPath} is gone',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return clip;
    }
    // A key baked on this device signs as the edit it was. One that came
    // with a received or restored clip is footage of its own file: the baked
    // file was checked on arrival, but which footage it was keyed from is only
    // the file's word, and both drop the flag.
    final sources = baked.signsAsEdit
        ? clip.sourcesWithChromaKey(baked.chromaKey)
        : null;
    return clip.copyWith(
      video: EditorVideo.file(baked.videoPath),
      chromaKey: baked.chromaKey,
      chromaKeySourcePath: baked.sourcePath,
      thumbnailPath: baked.thumbnailPath,
      derivedFrom: sources,
      clearDerivedFrom: sources == null,
      clearForwardVideoPath: true,
      clearReversedVideoPath: true,
    );
  }

  /// Re-renders the still a placeholder clip shows, so the backdrop picked
  /// during a detach can be changed afterwards.
  ///
  /// Structurally a transform, not a detach: the clip keeps its id, its length
  /// and its position, only its file is swapped. So the composition does not
  /// move, no marker needs rebasing, and the commit to editor history is the
  /// same `onFinalClipInvalidated` every other in-place re-render uses.
  Future<void> _onPlaceholderFillRequested(
    ClipEditorPlaceholderFillRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;
    final clip = state.clips[index];

    // Only a placeholder has a backdrop to change. An ordinary clip reaching
    // here would have its footage replaced by a still, which is a different
    // (and unasked-for) operation.
    if (!clip.isPlaceholder) {
      Log.warning(
        '⚠️ Refusing to refill clip ${clip.id}: not a placeholder',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return;
    }

    final renderId = '${clip.id}_placeholder';
    emit(
      state.copyWith(
        isRefillingPlaceholder: true,
        refillingPlaceholderClipId: clip.id,
        refillingPlaceholderRenderId: renderId,
      ),
    );

    DivineVideoClip? rendered;
    try {
      rendered = await _renderClipPlaceholder(
        fill: event.fill,
        source: clip,
        taskId: renderId,
      );
    } catch (e, stackTrace) {
      final error = switch (e) {
        StateError() ||
        TypeError() ||
        RangeError() => Reportable(e, context: '_onPlaceholderFillRequested'),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to render a new backdrop for clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
    }

    // Leaving the editor mid-render still wrote a documents-dir file; hand it
    // to the reaper rather than orphaning it.
    if (isClosed) {
      _deferOrphanedPaths(rendered?.ownedFilePaths ?? const <String?>[]);
      return;
    }

    if (rendered == null) {
      emit(
        state.copyWith(
          isRefillingPlaceholder: false,
          clearRefillingPlaceholderClipId: true,
          lastPlaceholderFillResult: ClipPlaceholderFillFailure(),
        ),
      );
      return;
    }

    final currentClips = state.clips;
    final currentIndex = currentClips.indexWhere((c) => c.id == clip.id);
    if (currentIndex == -1) {
      Log.warning(
        '⚠️ Backdrop discarded: clip ${clip.id} no longer exists',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      _deferOrphanedPaths(rendered.ownedFilePaths);
      emit(
        state.copyWith(
          isRefillingPlaceholder: false,
          clearRefillingPlaceholderClipId: true,
          lastPlaceholderFillResult: ClipPlaceholderFillDiscarded(),
        ),
      );
      return;
    }

    // The rendered clip is taken apart rather than swapped in whole: it
    // carries a fresh id, and the slot has to keep the one the timeline, the
    // selection and any duplicate of it already refer to.
    final superseded = currentClips[currentIndex];
    final refilled = superseded.copyWith(
      video: rendered.video,
      thumbnailPath: rendered.thumbnailPath,
      placeholderFill: event.fill,
      // The new backdrop is what the still is made from now; keeping the old
      // one would declare the wrong photo and keep its file alive.
      derivedFrom: rendered.derivedFrom,
      clearDerivedFrom: rendered.derivedFrom == null,
    );
    final newClips = List<DivineVideoClip>.of(currentClips)
      ..[currentIndex] = refilled;

    emit(
      state.copyWith(
        clips: List.unmodifiable(newClips),
        isRefillingPlaceholder: false,
        clearRefillingPlaceholderClipId: true,
        lastPlaceholderFillResult: ClipPlaceholderFillSuccess(),
      ),
    );

    onFinalClipInvalidated.call();
    // The still this one replaces — its mp4 and its source image — as long as
    // no other clip points at them; a duplicated placeholder shares both.
    _deferSupersededFiles(superseded);
  }

  Future<void> _onChromaKeyRequested(
    ClipEditorChromaKeyRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;

    final clip = state.clips[index];

    final renderId = ChromaKeyBakeService.renderIdFor(clip.id);
    emit(
      state.copyWith(
        isChromaKeying: true,
        chromaKeyingClipId: clip.id,
        chromaKeyingRenderId: renderId,
      ),
    );

    try {
      final baked = await _bakeChromaKey(
        sourceClip: clip,
        chromaKey: event.chromaKey,
        renderId: renderId,
      );

      // See reverse: leave-during-bake still wrote a documents-dir file.
      if (isClosed) {
        _deferOrphanedPaths([baked.video.file?.path]);
        return;
      }

      final currentClips = state.clips;
      final currentIndex = currentClips.indexWhere((c) => c.id == clip.id);
      if (currentIndex == -1) {
        Log.warning(
          '⚠️ Chroma-key result discarded: clip ${clip.id} no longer exists',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
        // Baked output never landed on a clip. Keep `baked.source` — that is the
        // pre-key file some other draft or the library may still play.
        _deferOrphanedPaths([baked.video.file?.path]);
        emit(
          state.copyWith(
            isChromaKeying: false,
            clearChromaKeyingClipId: true,
            lastChromaKeyResult: ChromaKeyDiscarded(),
          ),
        );
        return;
      }

      // Remember the settings and the footage they were applied to, so
      // re-opening the editor restores what the user set and re-keys from the
      // clean original instead of stacking a second key on baked pixels.
      //
      // The cached forward/reversed paths now point at stale (unkeyed) files —
      // clear them so a later reverse re-renders from the keyed video instead
      // of restoring footage that still has the screen in it.
      //
      // A key the clip was recorded with is settled by this one: left in
      // place, removing this key would put the clip back in line for an
      // automatic bake of the recorded one.
      final currentClip = currentClips[currentIndex];
      final sources = clip.sourcesWithChromaKey(event.chromaKey);
      final updatedClip = currentClip.copyWith(
        video: baked.video,
        chromaKey: event.chromaKey,
        chromaKeySourcePath: baked.source,
        clearCaptureChromaKey: true,
        clearForwardVideoPath: true,
        clearReversedVideoPath: true,
        // The key is baked onto the bounced footage; turning the boomerang
        // off would bring back the unkeyed clip and drop it.
        clearBoomerang: true,
        derivedFrom: sources,
        clearDerivedFrom: sources == null,
      );
      final newClips = List<DivineVideoClip>.of(currentClips)
        ..[currentIndex] = updatedClip;

      emit(
        state.copyWith(
          clips: List.unmodifiable(newClips),
          isChromaKeying: false,
          clearChromaKeyingClipId: true,
          lastChromaKeyResult: ChromaKeySuccess(),
        ),
      );

      onFinalClipInvalidated.call();
      _deferSupersededFiles(currentClip);
    } on ChromaKeyBackdropMissingException catch (e, stackTrace) {
      addError(e, stackTrace);
      Log.warning(
        '⚠️ Chroma-key backdrop disappeared while baking clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(
        state.copyWith(
          isChromaKeying: false,
          clearChromaKeyingClipId: true,
          lastChromaKeyResult: ChromaKeyFailure(),
        ),
      );
    } catch (e, stackTrace) {
      final error = switch (e) {
        StateError() ||
        TypeError() ||
        RangeError() => Reportable(e, context: '_onChromaKeyRequested'),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to bake the green screen into clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(
        state.copyWith(
          isChromaKeying: false,
          clearChromaKeyingClipId: true,
          lastChromaKeyResult: ChromaKeyFailure(),
        ),
      );
    }
  }

  /// Bakes the key each chroma-key take was recorded with, one clip at a
  /// time.
  ///
  /// A clip that fails keeps its raw footage and its recorded settings, and
  /// the pass moves on to the next one: one broken backdrop must not leave
  /// every other take unkeyed. Each clip is tried once per pass, so a failure
  /// cannot spin; the next pass — the editor opening again, or more clips
  /// joining — tries it again.
  Future<void> _onCapturedChromaKeysBakeRequested(
    ClipEditorCapturedChromaKeysBakeRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final bake = _bakeCapturedChromaKey;
    if (bake == null) return;
    final attempted = <String>{};
    final baked = <DivineVideoClip>[];
    var failedAny = false;

    while (true) {
      final clip = state.clips.firstWhereOrNull(
        (c) => c.hasPendingCaptureChromaKey && !attempted.contains(c.id),
      );
      if (clip == null) break;
      attempted.add(clip.id);

      emit(
        state.copyWith(
          isBakingCapturedChromaKeys: true,
          capturedChromaKeyRenderId: ChromaKeyBakeService.renderIdFor(clip.id),
        ),
      );

      try {
        final keyed = await bake(clip);
        // The keyed file is not this editor's to clean up: the clip manager
        // and the library copy of the take both point at it.
        if (isClosed) return;
        final index = state.clips.indexWhere((c) => c.id == clip.id);
        if (index == -1) continue;

        // Exactly what a confirmed chroma key screen records, so re-opening
        // the clip restores these settings and re-keys from the raw take.
        final current = state.clips[index];
        final updated = current.withCapturedChromaKeyBake(keyed);
        emit(
          state.copyWith(
            clips: List.unmodifiable(
              List<DivineVideoClip>.of(state.clips)..[index] = updated,
            ),
          ),
        );
        baked.add(updated);
        _deferSupersededFiles(current);
      } catch (e, stackTrace) {
        failedAny = true;
        addError(switch (e) {
          // A backdrop clip deleted from the library since the take is an
          // expected outcome, not a defect.
          ChromaKeyBackdropMissingException() => e,
          StateError() || TypeError() || RangeError() => Reportable(
            e,
            context: '_onCapturedChromaKeysBakeRequested',
          ),
          _ => e,
        }, stackTrace);
        Log.error(
          '❌ Failed to bake the recorded chroma key into clip ${clip.id}: '
          '$e',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
      }
    }

    if (attempted.isEmpty) return;
    emit(
      state.copyWith(
        isBakingCapturedChromaKeys: false,
        clearCapturedChromaKeyRenderId: true,
        lastCapturedChromaKeyBakeResult: failedAny
            ? CapturedChromaKeyBakeFailure()
            : CapturedChromaKeyBakeSuccess(),
      ),
    );
    if (baked.isNotEmpty) _onCapturedChromaKeysBaked?.call(baked);
  }

  // === STYLE ===

  /// Puts a copied [ClipStyle] on every target clip.
  ///
  /// Color masks go first, one clip at a time, as each is a render or a file
  /// swap; a target whose mask cannot be changed keeps the one it had and
  /// still takes the rest of the style. Everything then lands in one emit,
  /// which the widget layer writes as one undo step.
  Future<void> _onStylePasteRequested(
    ClipEditorStylePasteRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final style = event.style;
    final targets = [
      for (final clip in state.clips)
        if (event.clipIds.contains(clip.id) && canPasteClipStyle(clip)) clip,
    ];
    final needsMask = targets.where(style.needsColorMaskChange).toList();
    if (targets.every(style.isOn)) return;

    // Each mask change, as a write onto the clip it ends up on, so a change
    // to that clip during a render elsewhere is kept.
    final masks = <String, DivineVideoClip Function(DivineVideoClip)>{};
    final renders = <String>[];
    var failures = 0;
    if (needsMask.isNotEmpty) emit(state.copyWith(isPastingClipStyle: true));
    for (final clip in needsMask) {
      final mask = await _pastedColorMask(clip, style.chromaKey, emit, renders);
      // Leave-during-bake: the renders never landed on a clip.
      if (isClosed) {
        _deferOrphanedPaths(renders);
        return;
      }
      if (mask == null) {
        failures++;
      } else {
        masks[clip.id] = mask;
      }
    }

    final targetIds = {for (final clip in targets) clip.id};
    final before = state.clips;
    final after = <DivineVideoClip>[];
    final superseded = <DivineVideoClip>[];
    var changed = false;
    for (final clip in before) {
      final mask = masks[clip.id];
      if (!targetIds.contains(clip.id) ||
          (mask == null && style.hasSettingsOn(clip))) {
        after.add(clip);
        continue;
      }
      changed = true;
      if (mask != null) superseded.add(clip);
      after.add(style.applyTo(mask?.call(clip) ?? clip));
    }

    emit(
      state.copyWith(
        clips: changed ? List.unmodifiable(after) : before,
        isPastingClipStyle: false,
        clearClipStylePasteRenderId: true,
        lastClipStylePasteResult: changed || failures > 0
            ? ClipStylePasteSuccess(
                previousClips: before,
                colorMaskFailures: failures,
              )
            : null,
      ),
    );
    superseded.forEach(_deferSupersededFiles);
    // A target deleted during its render never takes the file made for it.
    _deferOrphanedPaths(renders);
  }

  /// A write that puts [chromaKey] on [clip], or takes its key off for
  /// `null`, as [ClipEditorChromaKeyRequested] and [ClipEditorChromaKeyRemoved]
  /// do; `null` when that failed.
  ///
  /// The path of every file it rendered is added to [renders].
  Future<DivineVideoClip Function(DivineVideoClip)?> _pastedColorMask(
    DivineVideoClip clip,
    ClipChromaKey? chromaKey,
    Emitter<ClipEditorState> emit,
    List<String> renders,
  ) async {
    if (chromaKey == null) return _removedColorMask(clip, renders);

    final renderId = ChromaKeyBakeService.renderIdFor(clip.id);
    emit(state.copyWith(clipStylePasteRenderId: renderId));
    try {
      final baked = await _bakeChromaKey(
        sourceClip: clip,
        chromaKey: chromaKey,
        renderId: renderId,
      );
      if (baked.video.file?.path case final path?) renders.add(path);
      final sources = clip.sourcesWithChromaKey(chromaKey);
      return (DivineVideoClip current) => current.copyWith(
        video: baked.video,
        chromaKey: chromaKey,
        chromaKeySourcePath: baked.source,
        clearCaptureChromaKey: true,
        clearForwardVideoPath: true,
        clearReversedVideoPath: true,
        // The key is baked onto the bounced footage; turning the boomerang
        // off would bring back the unkeyed clip and drop it.
        clearBoomerang: true,
        derivedFrom: sources,
        clearDerivedFrom: sources == null,
      );
    } catch (e, stackTrace) {
      addError(switch (e) {
        // A backdrop deleted from the library since it was copied is an
        // expected outcome, not a defect.
        ChromaKeyBackdropMissingException() => e,
        StateError() ||
        TypeError() ||
        RangeError() => Reportable(e, context: '_onStylePasteRequested'),
        _ => e,
      }, stackTrace);
      Log.error(
        '❌ Failed to paste the color mask onto clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return null;
    }
  }

  /// A write that takes [clip]'s color mask off, by putting back the footage
  /// it was applied to; `null` when that footage is gone.
  Future<DivineVideoClip Function(DivineVideoClip)?> _removedColorMask(
    DivineVideoClip clip,
    List<String> renders,
  ) async {
    // Only a key recorded with the take, not baked yet: nothing to swap.
    if (clip.chromaKey == null) {
      return (DivineVideoClip current) =>
          current.copyWith(clearCaptureChromaKey: true);
    }
    final source = clip.chromaKeySourcePath;
    if (source == null || !File(source).existsSync()) {
      Log.warning(
        '⚠️ Cannot take the color mask off clip ${clip.id}: '
        'its unmasked video $source is gone',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return null;
    }
    // A key baked right after the take also moved the poster onto the
    // composite, so take a fresh one from the footage going back in.
    final poster = await _posterOf(source, at: clip.thumbnailTimestamp);
    if (poster != null) renders.add(poster.path);
    final unkeyed = clip.unkeyedSources;
    return (DivineVideoClip current) => current.copyWith(
      video: EditorVideo.file(source),
      derivedFrom: unkeyed,
      clearDerivedFrom: unkeyed == null,
      thumbnailPath: poster?.path,
      thumbnailTimestamp: poster?.timestamp,
      clearChromaKey: true,
      clearCaptureChromaKey: true,
      clearForwardVideoPath: true,
      clearReversedVideoPath: true,
    );
  }

  /// Queues every file [superseded] pointed at that the clip list no longer
  /// does, so the editor session reclaims it once undo can no longer reach it.
  ///
  /// Call after the emit that replaced the clip: the current [state] is the
  /// other half of the diff.
  ///
  /// Diffed against live state rather than queued outright, because the
  /// reaper's own reference check reads the database, which lags the editor by
  /// an autosave. A file two clips share — a duplicated clip, a still
  /// duplicated inside one — would otherwise be queued while it is still on
  /// screen, and one cancelled autosave away from being deleted under it.
  void _deferSupersededFiles(DivineVideoClip superseded) =>
      _deferOrphanedPaths(superseded.ownedFilePaths);

  /// Queues whichever of [paths] no clip in the current [state] points at.
  ///
  /// See [_deferSupersededFiles] for why the live clip list filters the queue.
  void _deferOrphanedPaths(Iterable<String?> paths) {
    final live = state.clips
        .expand((clip) => clip.ownedFilePaths)
        .nonNulls
        .toSet();
    final orphans = paths.nonNulls
        .where((path) => path.isNotEmpty && !live.contains(path))
        .toList();
    if (orphans.isEmpty) return;
    try {
      _deferFileCleanup(orphans);
    } catch (e, stackTrace) {
      Log.warning(
        '⚠️ Failed to queue superseded files for cleanup: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      addError(e, stackTrace);
    }
  }

  /// Persists the crop / rotate / flip the image editor rasterized for one
  /// stop-motion still and points that still at the new file.
  ///
  /// Always a new file, never an overwrite of the source: editor undo history
  /// keeps pointing at the previous path, and duplicated stills share one file,
  /// so rewriting in place would silently transform every copy and make undo a
  /// no-op. Only the frame's path changes — its hold belongs to the slot in the
  /// sequence, not to the pixels — so the composition's length is untouched and
  /// no marker or audio window has to move.
  Future<void> _onStopMotionFrameTransformed(
    ClipEditorStopMotionFrameTransformed event,
    Emitter<ClipEditorState> emit,
  ) async {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;
    final frames = state.clips[index].stopMotionFrames;
    if (frames == null ||
        event.frameIndex < 0 ||
        event.frameIndex >= frames.length) {
      return;
    }
    // The editor hands back an empty list when its screenshot pass failed
    // (`CropRotateEditor.done` retries, then closes with `Uint8List(0)`
    // anyway). Writing that would produce a frame pointing at a broken image,
    // and dropping it silently leaves the user staring at an unchanged still
    // after a visible wait — so it surfaces as the same failure a bad write
    // does.
    if (event.imageBytes.isEmpty) {
      Log.error(
        '❌ Transform produced no image for ${event.clipId} '
        'frame ${event.frameIndex}',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(lastTransformResult: ClipTransformFrameFailure()));
      return;
    }

    // The still this transform was started from. Re-checked after the write:
    // the sequence can be edited while the bytes are on their way to disk, and
    // an index alone would then name a different still.
    final sourcePath = frames[event.frameIndex].path;

    final String path;
    try {
      path = await _writeStopMotionFrame(event.imageBytes);
    } catch (e, stackTrace) {
      // Matches `_onClipTransformRequested`: an IO failure here is expected
      // (full disk, revoked sandbox) and stays out of Crashlytics, while a
      // broken invariant is a bug worth reporting.
      final error = switch (e) {
        StateError() ||
        TypeError() ||
        RangeError() => Reportable(e, context: '_onStopMotionFrameTransformed'),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to save transformed still for ${event.clipId}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      if (!isClosed) {
        emit(state.copyWith(lastTransformResult: ClipTransformFrameFailure()));
      }
      return;
    }

    // Leave-during-write: still lands on disk and must be queued even though
    // state can no longer accept it.
    if (isClosed) {
      _deferOrphanedPaths([path]);
      return;
    }

    final currentClips = state.clips;
    final currentIndex = currentClips.indexWhere((c) => c.id == event.clipId);
    if (currentIndex == -1) {
      // Whole clip gone while the still was writing — same leak class as a
      // moved frame: the new file never became a reference anyone tracks.
      Log.warning(
        '⚠️ Transformed still discarded: clip ${event.clipId} no longer exists',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      _deferOrphanedPaths([path]);
      return;
    }
    final currentFrames = currentClips[currentIndex].stopMotionFrames;
    if (currentFrames == null ||
        event.frameIndex >= currentFrames.length ||
        currentFrames[event.frameIndex].path != sourcePath) {
      // The slot no longer holds the still the user transformed — it was
      // deleted, reordered or already repointed. Repointing it now would apply
      // the crop to whatever moved in, so the write is abandoned instead. It
      // never reached a clip, so nothing but this queue can reclaim it.
      Log.warning(
        '⚠️ Transformed still discarded: frame ${event.frameIndex} of '
        '${event.clipId} moved while the image was being written',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      _deferOrphanedPaths([path]);
      return;
    }

    final supersededClip = currentClips[currentIndex];
    final updatedClip = StopMotionFrameOps.clipWithFrames(
      supersededClip,
      StopMotionFrameOps.setFramePath(currentFrames, event.frameIndex, path),
    );
    final newClips = List<DivineVideoClip>.of(currentClips)
      ..[currentIndex] = updatedClip;

    emit(state.copyWith(clips: List.unmodifiable(newClips)));

    // Writes the new clip list into editor history, so undo restores the still
    // that was there before — the same hook every other clip render uses.
    onFinalClipInvalidated.call();
    // Queues the still this one replaced, unless a duplicate of it is still in
    // the sequence. Deleting it now would break the undo the line above just
    // wrote; the session reaps it once that history is gone.
    _deferSupersededFiles(supersededClip);
  }

  Future<void> _onClipTransformRequested(
    ClipEditorClipTransformRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final index = state.clips.indexWhere((c) => c.id == event.clipId);
    if (index == -1) return;

    final clip = state.clips[index];
    final videoPath = clip.requireVideo.file?.path;

    if (videoPath == null) {
      Log.warning(
        '⚠️ Transform skipped: clip ${clip.id} has no local file',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(lastTransformResult: ClipTransformNoLocalFile()));
      return;
    }

    // Namespace the render id so a transform never shares an id with a
    // concurrent reverse render on the same clip — both would otherwise key on
    // clip.id, letting the transform's cancel() abort the in-flight reverse.
    final renderId = '${clip.id}_transform';
    emit(state.copyWith(isTransforming: true, transformingClipId: renderId));

    try {
      final transformedVideo = await _transformClip(
        sourceClip: clip,
        transform: event.transform,
        renderId: renderId,
      );

      // Leave-during-transform: the new documents-dir render exists even when
      // this bloc was closed by screen dispose and can no longer emit.
      if (isClosed) {
        _deferOrphanedPaths([transformedVideo.file?.path]);
        return;
      }

      // The crop was locked to the composition's ratio, but the renderer
      // rounds to even pixels and orders crop / rotate itself, so the file is
      // the only dependable answer to what shape came out. The preview fits
      // the clip's frames by this value; left at the recording's ratio, a
      // square crop of a 9:16 recording plays back stretched to 9:16 (#9229).
      final videoAspectRatio =
          await _measureAspectRatio(transformedVideo) ??
          clip.targetAspectRatio.value;
      if (isClosed) {
        _deferOrphanedPaths([transformedVideo.file?.path]);
        return;
      }

      final currentClips = state.clips;
      final currentIndex = currentClips.indexWhere((c) => c.id == clip.id);
      if (currentIndex == -1) {
        Log.warning(
          '⚠️ Transform result discarded: clip ${clip.id} no longer exists',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
        // New render never swapped onto a clip — queue it the same way an
        // abandoned stop-motion still is, so session end can reclaim it.
        _deferOrphanedPaths([transformedVideo.file?.path]);
        emit(
          state.copyWith(
            isTransforming: false,
            clearTransformingClipId: true,
            lastTransformResult: ClipTransformDiscarded(),
          ),
        );
        return;
      }

      // The transform bakes a new file from the clip's *current* video, so the
      // cached forward/reversed paths now point at stale (pre-transform)
      // files — clear them so a later reverse re-renders from the transformed
      // source instead of restoring untransformed content.
      final currentClip = currentClips[currentIndex];
      final updatedClip = currentClip.copyWith(
        video: transformedVideo,
        videoAspectRatio: videoAspectRatio,
        // The motion keeps its direction on the turned or mirrored frame.
        keyframes: currentClip.keyframes.turnedAndFlipped(
          rotateTurns: event.transform.rotateTurns,
          flipX: event.transform.flipX,
          flipY: event.transform.flipY,
        ),
        clearForwardVideoPath: true,
        clearReversedVideoPath: true,
        // The transform re-renders the clip's geometry, so a recorded
        // chroma-key source no longer matches it — re-keying from that file
        // would silently drop the crop. The key stays baked into the video;
        // only the ability to re-tune it is lost.
        clearChromaKey: true,
        // The steadied or bouncing footage stays, but the records no longer
        // describe how to undo it.
        clearStabilization: true,
        clearBoomerang: true,
        derivedFrom: clip.signingSources,
      );
      final newClips = List<DivineVideoClip>.of(currentClips)
        ..[currentIndex] = updatedClip;

      emit(
        state.copyWith(
          clips: List.unmodifiable(newClips),
          isTransforming: false,
          clearTransformingClipId: true,
          lastTransformResult: ClipTransformSuccess(),
        ),
      );

      onFinalClipInvalidated.call();
      // Queues the render this one supersedes — the clip's previous video, the
      // reverse caches cleared above, the chroma-key files with them. The
      // history entry written a line earlier still points at all of them, so
      // the session deletes them at teardown rather than now.
      _deferSupersededFiles(currentClip);
    } catch (e, stackTrace) {
      final error = switch (e) {
        StateError() ||
        TypeError() ||
        RangeError() => Reportable(e, context: '_onClipTransformRequested'),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to transform clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(
        state.copyWith(
          isTransforming: false,
          clearTransformingClipId: true,
          lastTransformResult: ClipTransformFailure(),
        ),
      );
    }
  }

  /// Bakes a crop / rotation / flip into a clip that already left the timeline
  /// and now lives in a canvas layer.
  ///
  /// Deliberately not folded into [_onClipTransformRequested]: that one looks
  /// its clip up in [ClipEditorState.clips] and swaps the rendered file back
  /// in there, and a detached clip is in neither place. What the two do share
  /// is the render — same service, same progress-stream id shape — so the
  /// existing transform overlay covers this one for free.
  ///
  /// The layer write-back is the widget layer's half, driven by
  /// [ClipEditorState.lastDetachedClipTransformResult], for the same reason
  /// detaching is split that way: the BLoC has no editor to reach into.
  Future<void> _onDetachedClipTransformRequested(
    ClipEditorDetachedClipTransformRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final clip = event.clip;
    if (clip.video?.file?.path == null) {
      Log.warning(
        '⚠️ Detached transform skipped: clip ${clip.id} has no local file',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(
        state.copyWith(
          lastDetachedClipTransformResult: DetachedClipTransformFailure(),
        ),
      );
      return;
    }

    final renderId = '${clip.id}_detached_transform';
    emit(state.copyWith(isTransforming: true, transformingClipId: renderId));

    try {
      final transformedVideo = await _transformClip(
        sourceClip: clip,
        transform: event.transform,
        renderId: renderId,
      );

      // Leaving the editor mid-render still wrote a documents-dir file.
      if (isClosed) {
        _deferOrphanedPaths([transformedVideo.file?.path]);
        return;
      }

      // A detached clip is a free-floating object on the canvas rather than
      // something bound to the composition's ratio, so a crop changes its
      // shape and the layer has to be re-proportioned to match. Read off the
      // rendered file, because only the renderer knows what it produced.
      final aspectRatio = await _measureAspectRatio(transformedVideo);
      if (isClosed) return;

      emit(
        state.copyWith(
          isTransforming: false,
          clearTransformingClipId: true,
          lastDetachedClipTransformResult: DetachedClipTransformSuccess(
            layerId: event.layerId,
            clip: clip.copyWith(
              video: transformedVideo,
              originalAspectRatio: aspectRatio,
              // The cached forward/reversed renders describe the pre-crop
              // footage, and a recorded chroma-key source no longer lines up
              // with the new geometry — re-keying from it would drop the crop.
              clearForwardVideoPath: true,
              clearReversedVideoPath: true,
              clearChromaKey: true,
              // The steadied or bouncing footage stays, but the records no
              // longer describe how to undo it.
              clearStabilization: true,
              clearBoomerang: true,
              derivedFrom: clip.signingSources,
            ),
          ),
        ),
      );

      // The pre-crop file is deliberately left on disk, exactly as the detach
      // itself leaves the clip's file: the layer's undo history points at it,
      // a duplicated layer may still play it, and a saved draft records it by
      // basename. Nothing in [clips] refers to it, so the orphan sweep cannot
      // tell those apart — reaping here would break all three.
    } catch (e, stackTrace) {
      final error = switch (e) {
        StateError() || TypeError() || RangeError() => Reportable(
          e,
          context: '_onDetachedClipTransformRequested',
        ),
        _ => e,
      };
      addError(error, stackTrace);
      Log.error(
        '❌ Failed to transform detached clip ${clip.id}: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(
        state.copyWith(
          isTransforming: false,
          clearTransformingClipId: true,
          lastDetachedClipTransformResult: DetachedClipTransformFailure(),
        ),
      );
    }
  }

  // === AUDIO EXTRACTION ===

  Future<void> _onAudioExtractionRequested(
    ClipEditorAudioExtractionRequested event,
    Emitter<ClipEditorState> emit,
  ) async {
    final clips = state.clips;
    // Resolve the target from the event (captured at dispatch) so a queued
    // extraction still hits the intended clip; fall back to current selection.
    final index = event.clipId != null
        ? clips.indexWhere((c) => c.id == event.clipId)
        : state.currentClipIndex;
    if (index < 0 || index >= clips.length) return;

    final clip = clips[index];

    // Dedupe a queued re-extraction. With sequential(), a second Extract tap
    // on a clip queues behind the first; once the first mutes the clip, the
    // second would re-extract and emit another success, adding a duplicate
    // audio track. Skip when this clip's audio was already extracted and it is
    // still muted as a result; a manual un-mute (volume > 0) lifts the guard.
    if (state.extractedAudioClipIds.contains(clip.id) && clip.volume == 0) {
      Log.info(
        '🎵 Skipping duplicate audio extraction for clip ${clip.id}',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      return;
    }

    final videoPath = clip.requireVideo.file?.path;
    final extractionSpeed = _effectiveAudioExtractionSpeed(clip);
    final extractionRamp = clip.speedRamp;

    if (videoPath == null) {
      Log.warning(
        '⚠️ Audio extraction skipped: clip ${clip.id} has no local file',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
      emit(
        state.copyWith(lastAudioExtraction: ClipAudioExtractionNoLocalFile()),
      );
      return;
    }

    emit(
      state.copyWith(isExtractingAudio: true, extractingAudioClipId: clip.id),
    );

    try {
      // Draft-owned rather than temporary: this track is written into the
      // editor history the draft persists, so it has to outlive both the
      // session and the next app update.
      // A speed ramp moves the clip's sound unevenly, so its track is taken
      // from the clip rendered with the ramp rather than from the whole file
      // at one speed.
      final result = extractionRamp != null
          ? await _audioExtractionService.extractRampedAudioForDraft(
              videoPath: videoPath,
              start: clip.trimStart,
              end: clip.trimStart + clip.trimmedDuration,
              speedRamp: extractionRamp,
            )
          : await _audioExtractionService.extractAudioForDraft(
              videoPath: videoPath,
              speed: extractionSpeed,
            );

      // Reconcile against current state after the async gap.
      // Other event handlers (remove, split, insert) may have mutated
      // the clip list while extraction was running. Using the pre-await
      // snapshot would overwrite newer state or resurrect deleted clips.
      final currentClips = state.clips;
      final currentIndex = currentClips.indexWhere((c) => c.id == clip.id);
      if (currentIndex == -1) {
        // Source clip was removed while extraction was in progress —
        // discard the result to avoid resurrecting a deleted clip.
        Log.warning(
          '⚠️ Audio extraction result discarded: clip ${clip.id} '
          'no longer exists in the timeline',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
        await _cleanupDiscardedAudioExtraction(result.audioFilePath);
        emit(
          state.copyWith(
            isExtractingAudio: false,
            clearExtractingAudioClipId: true,
            lastAudioExtraction: ClipAudioExtractionDiscarded(),
          ),
        );
        return;
      }

      final currentClip = currentClips[currentIndex];
      final currentVideoPath = currentClip.requireVideo.file?.path;
      final currentExtractionSpeed = _effectiveAudioExtractionSpeed(
        currentClip,
      );
      if (currentVideoPath != videoPath ||
          currentExtractionSpeed != extractionSpeed ||
          currentClip.speedRamp != extractionRamp ||
          // A ramped track covers the trimmed window only.
          (extractionRamp != null &&
              (currentClip.trimStart != clip.trimStart ||
                  currentClip.trimEnd != clip.trimEnd))) {
        Log.warning(
          '⚠️ Audio extraction result discarded: clip ${clip.id} source '
          'changed while extraction was running',
          name: 'ClipEditorBloc',
          category: LogCategory.video,
        );
        await _cleanupDiscardedAudioExtraction(result.audioFilePath);
        emit(
          state.copyWith(
            isExtractingAudio: false,
            clearExtractingAudioClipId: true,
            lastAudioExtraction: ClipAudioExtractionDiscarded(),
          ),
        );
        return;
      }

      // Recompute absolute start from current state so clips inserted
      // or removed before this one are accounted for.
      var clipStart = Duration.zero;
      for (var i = 0; i < currentIndex; i++) {
        clipStart += currentClips[i].playbackDuration;
      }

      final audioEvent = AudioEvent(
        id:
            '${AudioEvent.localExtractedMarker}_'
            '${DateTime.now().microsecondsSinceEpoch}',
        pubkey: '',
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        url: result.audioFilePath,
        mimeType: result.mimeType,
        sha256: result.sha256Hash,
        fileSize: result.fileSize,
        duration: result.duration,
        title: event.clipTitle,
        startOffset: extractionRamp != null
            ? Duration.zero
            : currentClip.sourceDurationToPlaybackDuration(
                currentClip.trimStart,
              ),
        startTime: clipStart,
        endTime: clipStart + currentClip.playbackDuration,
        // Anchor the extracted audio to its source clip so it follows the
        // clip's trims (J-Cut) until the user manually moves it. A ramped
        // track holds only the trimmed window, rendered with the ramp, so
        // there is no footage outside it for a trim to reveal.
        anchorClipId: extractionRamp != null ? null : currentClip.id,
        // The extracted sound keeps the tone the clip played with.
        equalizer: currentClip.equalizer,
      );

      // Mute the source clip now that its audio has been extracted.
      final newClips = List<DivineVideoClip>.of(currentClips)
        ..[currentIndex] = currentClip.copyWith(volume: 0);

      Log.info(
        '🎵 Audio extracted for clip ${currentClip.id}',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );

      emit(
        state.copyWith(
          clips: List.unmodifiable(newClips),
          isExtractingAudio: false,
          clearExtractingAudioClipId: true,
          extractedAudioClipIds: {
            ...state.extractedAudioClipIds,
            currentClip.id,
          },
          lastAudioExtraction: ClipAudioExtractionSuccess(
            audioEvent: audioEvent,
          ),
        ),
      );
    } on AudioExtractionException catch (e, stackTrace) {
      Log.error(
        '❌ Audio extraction failed: ${e.message}',
        name: 'ClipEditorBloc',
        error: e,
        stackTrace: stackTrace,
        category: LogCategory.video,
      );
      // Matrix-NO: AudioExtractionException is the typed expected failure
      // (Network/IO — FFmpeg + file IO).
      addError(e, stackTrace);
      emit(
        state.copyWith(
          isExtractingAudio: false,
          clearExtractingAudioClipId: true,
          lastAudioExtraction: ClipAudioExtractionFailure(),
        ),
      );
    } catch (e, stackTrace) {
      Log.error(
        '❌ Unexpected error during audio extraction: $e',
        name: 'ClipEditorBloc',
        error: e,
        stackTrace: stackTrace,
        category: LogCategory.video,
      );
      addError(
        Reportable(e, context: '_onAudioExtractionRequested'),
        stackTrace,
      );
      emit(
        state.copyWith(
          isExtractingAudio: false,
          clearExtractingAudioClipId: true,
          lastAudioExtraction: ClipAudioExtractionFailure(),
        ),
      );
    }
  }

  double _effectiveAudioExtractionSpeed(DivineVideoClip clip) {
    final speed = clip.playbackSpeed;
    return speed != null && speed > 0 ? speed : 1.0;
  }

  Future<void> _cleanupDiscardedAudioExtraction(String audioFilePath) async {
    try {
      await _audioExtractionService.cleanupAudioFile(audioFilePath);
    } catch (e) {
      Log.warning(
        '⚠️ Failed to cleanup discarded extracted audio: $e',
        name: 'ClipEditorBloc',
        category: LogCategory.video,
      );
    }
  }
}
