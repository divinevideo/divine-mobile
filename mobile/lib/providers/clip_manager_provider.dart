// ABOUTME: Riverpod provider for Clip Manager state management
// ABOUTME: Manages recorded video clips with modern Notifier pattern

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:divine_camera/divine_camera.dart'
    show CameraLensMetadata, VideoRecordingResult;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart' show Offset;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/series_video_edit.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/secondary_camera_take.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/editor_background_work.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/recording_gallery_backup_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/file_cleanup_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/video_editor/captured_chroma_key_baker.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:path/path.dart' as p;
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:unified_logger/unified_logger.dart';

final clipManagerProvider =
    NotifierProvider<ClipManagerNotifier, ClipManagerState>(
      ClipManagerNotifier.new,
    );

/// Bakes chroma-key takes in the background.
///
/// One for the app, so the recorder that shot a take and the editor that opens
/// it share a single queue — and a single hold while the camera records.
final capturedChromaKeyBakerProvider = Provider<CapturedChromaKeyBaker>(
  (ref) => CapturedChromaKeyBaker(),
);

/// Manages recorded video clips for the video editor.
///
/// Handles clip recording, organization, and state management including:
/// - Recording timer and duration tracking
/// - Clip addition, deletion, and reordering
/// - Thumbnail and metadata updates
/// - Draft and library persistence
class ClipManagerNotifier extends Notifier<ClipManagerState> {
  int _clipCounter = 0;
  Timer? _recordingDurationTimer;
  final Stopwatch _recordStopwatch = clock.stopwatch();

  /// How many times slower the take being recorded plays back: it counts
  /// in that slowed time, which is what it adds to the timeline.
  int _recordTimeScale = 1;

  /// The take's length on the timeline so far.
  Duration get _scaledRecordingElapsed =>
      _recordStopwatch.elapsed * _recordTimeScale;
  final List<DivineVideoClip> _clips = [];
  int _sessionGeneration = 0;
  Timer? _pendingDeletionTimer;
  final Map<String, Future<void>> _clipEnrichment = {};

  /// A recorder and editor can share a render of the same take. The source
  /// and account matter because a later project can reuse a library clip ID.
  final Map<
    ({String id, String? path, ClipChromaKey? key, String? owner}),
    Future<DivineVideoClip>
  >
  _capturedChromaKeyBakes = {};

  /// Nullable rather than `late`, which would throw a
  /// `LateInitializationError` in two ways. Riverpod reuses this notifier
  /// instance when the provider is invalidated and calls [build] again, so the
  /// field is assigned twice — which rules out `late final`. And a test
  /// subclass that replaces [build] without calling `super.build()` never
  /// assigns it at all, which rules out bare `late`; that stub shape is
  /// already in the suite, so [_editorBackgroundWork] resolves lazily too.
  EditorBackgroundWork? _backgroundWork;

  EditorBackgroundWork get _editorBackgroundWork {
    final existing = _backgroundWork;
    if (existing != null) return existing;
    final backgroundWork = ref.read(editorBackgroundWorkProvider);
    _backgroundWork = backgroundWork;
    return backgroundWork;
  }

  /// Undo window before a scheduled deletion is committed to library
  /// trash for good. The Undo snackbar uses the same duration, so Undo is
  /// honored for as long as it is shown.
  static const pendingDeletionWindow = Duration(seconds: 5);

  /// Returns an unmodifiable view of all clips.
  List<DivineVideoClip> get clips => List.unmodifiable(_clips);

  /// The elapsed capture time, including after stopping the timer, in the
  /// slowed time of a slow-motion take.
  Duration get recordingElapsed => _scaledRecordingElapsed;

  /// Ownership stamp for work that must not change a later capture session.
  int get sessionGeneration => _sessionGeneration;

  bool isSessionCurrent(int generation) =>
      generation == _sessionGeneration && ref.mounted;

  /// Drops abandoned capture takes from the working timeline immediately.
  /// Their library copies stay intact; recovery follows the remaining timeline.
  List<DivineVideoClip> abandonExtraction(
    Set<String> clipIds, {
    required int generation,
  }) {
    if (!isSessionCurrent(generation)) return [];
    final removed = _clips.where((clip) => clipIds.contains(clip.id)).toList();
    if (removed.isEmpty) return [];
    _sessionGeneration++;
    _clips.removeWhere((clip) => clipIds.contains(clip.id));
    state = state.copyWith(
      clips: List.unmodifiable(_clips),
      clearMergeOutputPath: true,
      clearSelection: clipIds.contains(state.selectedClipId),
      clearPreview: clipIds.contains(state.previewingClipId),
    );
    // Reconcile the recovery draft now, not after an enrichment that might
    // never finish. Flushing also cancels the old session's debounce; autosave
    // serializes behind any write already in flight and deletes empty drafts.
    _triggerAutosave();
    runProviderDetached(
      ref
          .read(videoEditorProvider.notifier)
          .flushPendingAutosave()
          .then<void>((_) {}),
      'persist the timeline after abandoning reaction takes',
      logName: 'ClipManagerNotifier',
    );
    return removed;
  }

  /// Tracks metadata and library work without blocking the next recording.
  ///
  /// Work tracked for a clip that still has work pending joins it, so a
  /// waiter waits for both.
  void trackClipEnrichment(String clipId, Future<void> enrichment) {
    final earlier = _clipEnrichment[clipId];
    final joined = earlier == null
        ? enrichment
        : Future.wait([earlier, enrichment]).then((_) {});
    late final Future<void> pending;
    pending = joined.whenComplete(() {
      if (identical(_clipEnrichment[clipId], pending)) {
        unawaited(_clipEnrichment.remove(clipId));
      }
    });
    _clipEnrichment[clipId] = pending;
    unawaited(pending);
  }

  /// Waits for recorded takes to finish processing, then moves them out of
  /// the timeline without deleting their saved library copies.
  Future<List<DivineVideoClip>> extractClips(
    Set<String> clipIds, {
    Future<void> Function(List<DivineVideoClip>)? retain,
  }) async {
    final generation = _sessionGeneration;
    final takes = clips.where((clip) => clipIds.contains(clip.id)).toList();
    for (final take in takes) {
      await take.processingCompleter?.future;
      await _clipEnrichment[take.id];
    }
    // A departed camera can finish after another project reimports the same
    // library id. It must not remove that project's copy or touch a disposed
    // notifier when the original take's enrichment settles.
    if (generation != _sessionGeneration || !ref.mounted) return [];
    final finished = [
      for (final take in takes) getClipById(take.id) ?? take,
    ];
    if (retain != null) {
      await retain(finished);
      if (!isSessionCurrent(generation)) return [];
    }
    replaceClips([
      for (final clip in clips)
        if (!clipIds.contains(clip.id)) clip,
    ]);
    return finished;
  }

  /// Waits until every dual-camera take on the clips has its thumbnail and
  /// proof. Both land on the take after it was recorded, and an editor layer
  /// made from the take before then would keep neither.
  Future<void> waitForSecondaryCameraTakes() async {
    await Future.wait([
      for (final clip in _clips)
        if (clip.secondaryCamera case final take?)
          ?_clipEnrichment[take.clip.id],
    ]);
  }

  /// The recording duration limit for the current session.
  Duration get durationLimit => state.durationLimit;

  /// The longest video the editor renders from this session's clips; see
  /// [ClipManagerState.maxOutputDuration].
  Duration get maxOutputDuration => state.maxOutputDuration;

  /// Whether this session's clips post as a series of parts; see
  /// [ClipManagerState.postsAsSeries].
  bool get postsAsSeries => state.postsAsSeries;

  /// Sets the longest video the editor renders from this session's clips,
  /// and the recording budget with it, unless a room part sets its own.
  ///
  /// The recorder sets it from its mode, and a restored draft from the
  /// length it was made for.
  void setMaxOutputDuration(Duration maxOutputDuration) {
    if (state.maxOutputDuration == maxOutputDuration) return;
    state = state.copyWith(
      maxOutputDuration: maxOutputDuration,
      durationLimit:
          _partDurationLimit(ref.read(collabRoomPartProvider)) ??
          maxOutputDuration,
    );
  }

  /// The published series this session makes one video of; see
  /// [ClipManagerState.seriesVideoEdit].
  SeriesVideoEdit? get seriesVideoEdit => state.seriesVideoEdit;

  /// Sets the published series this session makes one video of, or `null`
  /// for a session that makes a post.
  void setSeriesVideoEdit(SeriesVideoEdit? edit) {
    if (state.seriesVideoEdit == edit) return;
    state = state.copyWith(
      seriesVideoEdit: edit,
      clearSeriesVideoEdit: edit == null,
    );
  }

  /// Where the user cut this session's series into parts; see
  /// [ClipManagerState.seriesCuts].
  List<Duration> get seriesCuts => state.seriesCuts;

  /// Sets where this session's series is cut into parts, as positions in
  /// the rendered video, and saves the draft unless [autosave] is false, as
  /// for a draft being restored.
  void setSeriesCuts(List<Duration> cuts, {bool autosave = true}) {
    if (listEquals(state.seriesCuts, cuts)) return;
    state = state.copyWith(seriesCuts: List.unmodifiable(cuts));
    if (autosave) ref.read(videoEditorProvider.notifier).triggerAutosave();
  }

  /// Calculates the remaining recording time available.
  ///
  /// Returns the difference between [ClipManagerState.durationLimit] and
  /// the sum of all clip durations.
  Duration get remainingDuration {
    return state.durationLimit - totalDuration;
  }

  /// The length a room part filmed in series may run, while one is filmed.
  static Duration? _partDurationLimit(CollabRoomPartContext? part) =>
      part != null && part.isActive ? part.partLength : null;

  /// How long the take in progress has run, or what it reached while its
  /// clip is still being finalized.
  Duration get activeRecordingDuration => state.activeRecordingDuration;

  /// Calculates the total duration of all recorded clips.
  Duration get totalDuration {
    return _clips.fold<Duration>(
      Duration.zero,
      (sum, clip) => sum + clip.budgetDuration,
    );
  }

  @override
  ClipManagerState build() {
    _backgroundWork = ref.read(editorBackgroundWorkProvider);
    ref.onDispose(() {
      _sessionGeneration++;
      _recordingDurationTimer?.cancel();
      _pendingDeletionTimer?.cancel();
      _pendingDeletionTimer = null;
      _recordStopwatch.stop();
      _clips.clear();
      Log.debug(
        '🧹 ClipManagerNotifier disposed',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    });
    // A room part filmed in series stops at the length its host set, in the
    // recorder and in the recorder the editor opens alike.
    ref.listen(
      collabRoomPartProvider.select(_partDurationLimit),
      (_, limit) => state = state.copyWith(
        durationLimit: limit ?? state.maxOutputDuration,
      ),
    );
    return ClipManagerState(
      durationLimit:
          _partDurationLimit(ref.read(collabRoomPartProvider)) ??
          VideoEditorConstants.maxDuration,
    );
  }

  /// Trigger autosave via VideoEditorProvider (debounced).
  ///
  /// Also clears the cached merge output since clips have changed.
  void _triggerAutosave() {
    final notifier = ref.read(videoEditorProvider.notifier);

    notifier.invalidateFinalRenderedClip();
    notifier.triggerAutosave();

    state = state.copyWith(clearMergeOutputPath: true);
  }

  /// Force immediate autosave without debounce.
  /// Use this before file cleanup to ensure references are updated.
  Future<void> _forceAutosave() =>
      ref.read(videoEditorProvider.notifier).autosaveChanges();

  /// Caches the merge-render output path so the video editor can skip
  /// re-rendering when the screen is re-opened with unchanged clips.
  void cacheMergeOutput(String outputPath) {
    state = state.copyWith(mergeOutputPath: outputPath);
  }

  /// Manually trigger a state refresh with current clips.
  ///
  /// Forces a rebuild of consumers without modifying clip data.
  void refreshClips() {
    state = state.copyWith(clips: List.unmodifiable(_clips));
    Log.debug(
      '🔄 Refreshed clips state',
      name: 'ClipManagerNotifier',
      category: .video,
    );
  }

  /// Start recording timer for active clip duration tracking.
  ///
  /// [timeScale] is how many times slower the take plays back, so a
  /// slow-motion take counts toward the limit as long as it will play.
  void startRecording({int timeScale = 1}) {
    _recordingDurationTimer?.cancel();
    _recordTimeScale = timeScale;
    _recordStopwatch
      ..reset()
      ..start();

    Log.debug(
      '▶️  Recording timer started',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    // Update activeRecordingDuration every 16ms (~60fps).
    // We ONLY rebuild with that logic, the progress inside of the segment-bar.
    _recordingDurationTimer = Timer.periodic(const Duration(milliseconds: 16), (
      _,
    ) {
      if (_recordStopwatch.isRunning) {
        state = state.copyWith(
          activeRecordingDuration: _scaledRecordingElapsed,
        );
      }
    });
  }

  /// Stop recording timer and freeze duration.
  void stopRecording() {
    _recordStopwatch.stop();
    _recordingDurationTimer?.cancel();

    Log.debug(
      '⏸️  Recording timer stopped at '
      '${_scaledRecordingElapsed.inMilliseconds}ms',
      name: 'ClipManagerNotifier',
      category: .video,
    );
  }

  /// Reset recording stopwatch to zero and clear the in-progress duration, so
  /// a recording that produced no clip leaves no segment in the progress bars.
  void resetRecording() {
    _recordStopwatch.reset();
    state = state.copyWith(activeRecordingDuration: .zero);
    Log.debug(
      '🔄 Recording timer reset',
      name: 'ClipManagerNotifier',
      category: .video,
    );
  }

  /// Hides the in-progress segment of a recording whose stop produced no clip,
  /// but keeps the duration the stopwatch froze at.
  ///
  /// When the recording limit stops a take just before a Stop tap does, the
  /// camera refuses the tap and hands the take over a moment later through
  /// the limit (#10194). [addClip] measures that take with the frozen
  /// duration, which [resetRecording] would have zeroed. The next
  /// [startRecording] resets it.
  void clearActiveRecordingDuration() {
    state = state.copyWith(activeRecordingDuration: .zero);
  }

  /// Add a new recorded clip to the list.
  ///
  /// If the clip duration exceeds [remainingDuration], it will be automatically
  /// trimmed to fit within the max duration limit. The trimming happens
  /// asynchronously in the background while the clip is displayed immediately.
  ///
  /// After recording (and optional trimming), a ProofMode / C2PA attestation
  /// is generated for the clip's video file. The clip is updated with the
  /// resulting [DivineVideoClip.proofManifestJson] once generation completes.
  ///
  /// Returns the created clip with unique ID.
  DivineVideoClip addClip({
    required EditorVideo video,
    required double originalAspectRatio,
    required model.AspectRatio targetAspectRatio,
    required bool limitClipDuration,
    Duration? duration,
    String? thumbnailPath,
    CameraLensMetadata? lensMetadata,
    ClipChromaKey? captureChromaKey,
    CaptureLook? captureLook,
    VideoRecordingResult? secondaryRecording,
    Offset secondaryPipCenter = SecondaryCameraTake.defaultPipCenter,
    double secondaryPipScale = 1,
    double secondaryPipRotation = 0,
    model.AspectRatio secondaryPipAspectRatio = model.AspectRatio.vertical,
  }) {
    final generation = _sessionGeneration;
    // A new recording supersedes any pending undo from a previous tap.
    if (state.pendingDeletion != null) {
      _cancelPendingDeletionTimer();
      unawaited(commitPendingDeletion());
    }

    final clipDuration = duration ?? _scaledRecordingElapsed;
    final remainingDuration = this.remainingDuration;

    // Check if clip needs to be trimmed to fit within max duration
    final isClipTooLong = limitClipDuration && clipDuration > remainingDuration;

    // Create a completer to track async trimming progress only when needed.
    // Proof generation runs independently and does not block the UI.
    final processingCompleter = isClipTooLong ? Completer<bool>() : null;

    var clip = buildRecordedClip(
      video: video,
      duration: isClipTooLong ? remainingDuration : clipDuration,
      originalAspectRatio: originalAspectRatio,
      targetAspectRatio: targetAspectRatio,
      thumbnailPath: thumbnailPath,
      processingCompleter: processingCompleter,
      lensMetadata: lensMetadata,
      captureChromaKey: captureChromaKey,
      captureLook: captureLook,
      secondaryRecording: secondaryRecording,
      secondaryPipCenter: secondaryPipCenter,
      secondaryPipScale: secondaryPipScale,
      secondaryPipRotation: secondaryPipRotation,
      secondaryPipAspectRatio: secondaryPipAspectRatio,
    );

    // Asynchronously trim the clip if it exceeds remaining duration
    if (isClipTooLong) {
      unawaited(
        VideoEditorRenderService.limitClipDuration(
          clip: clip,
          duration: remainingDuration,
          onComplete: (success) async {
            // The render outlives this notifier, and this is the only signal
            // that releases proof generation waiting on the trimmed file.
            processingCompleter!.complete(success);
            if (!isSessionCurrent(generation)) return;

            /// If the clip exists already we use the newest thumbnail
            /// from that clip.
            final existingClip = getClipById(clip.id);
            if (existingClip != null) {
              clip = clip.copyWith(
                thumbnailPath: existingClip.thumbnailPath,
                thumbnailTimestamp: existingClip.thumbnailTimestamp,
                // Its proof may have landed while the trim ran.
                secondaryCamera: existingClip.secondaryCamera,
              );
            }

            refreshClip(clip);
          },
        ),
      );
    }

    _clips.add(clip);
    Log.info(
      '📎 Added clip: ${clip.id}, duration: ${clip.durationInSeconds}s',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    if (duration == null) {
      resetRecording();
    }
    state = state.copyWith(
      clips: List.unmodifiable(_clips),
      activeRecordingDuration: .zero,
    );

    _triggerAutosave();

    // Fire-and-forget: generate proof attestation without blocking the UI.
    // This runs after trimming (if any) completes via the processingCompleter.
    _editorBackgroundWork.track(_generateClipProof(clip, generation));
    if (clip.secondaryCamera case final second?) {
      final proof = _generateSecondaryCameraProof(
        clip.id,
        second.clip,
        generation,
      );
      _editorBackgroundWork.track(proof);
      trackClipEnrichment(second.clip.id, proof);
    }

    return clip;
  }

  /// Builds a take without changing the timeline. A reaction can still store
  /// the original camera result after its project has been replaced.
  DivineVideoClip buildRecordedClip({
    required EditorVideo video,
    required Duration duration,
    required double originalAspectRatio,
    required model.AspectRatio targetAspectRatio,
    String? thumbnailPath,
    Completer<bool>? processingCompleter,
    CameraLensMetadata? lensMetadata,
    ClipChromaKey? captureChromaKey,
    CaptureLook? captureLook,
    VideoRecordingResult? secondaryRecording,
    Offset secondaryPipCenter = SecondaryCameraTake.defaultPipCenter,
    double secondaryPipScale = 1,
    double secondaryPipRotation = 0,
    model.AspectRatio secondaryPipAspectRatio = model.AspectRatio.vertical,
  }) {
    var clip = DivineVideoClip(
      id: 'clip_${DateTime.now().millisecondsSinceEpoch}_${_clipCounter++}',
      video: video,
      duration: duration,
      recordedAt: .now(),
      thumbnailPath: thumbnailPath,
      targetAspectRatio: targetAspectRatio,
      originalAspectRatio: originalAspectRatio,
      processingCompleter: processingCompleter,
      lensMetadata: lensMetadata,
      captureChromaKey: captureChromaKey,
      captureLook: captureLook,
    );
    if (secondaryRecording != null) {
      clip = clip.copyWith(
        secondaryCamera: SecondaryCameraTake(
          clip: _secondaryCameraClip(
            ownerId: clip.id,
            recording: secondaryRecording,
            mainDuration: clip.duration,
            targetAspectRatio: targetAspectRatio,
          ),
          pipCenter: secondaryPipCenter,
          pipScale: secondaryPipScale,
          pipRotation: secondaryPipRotation,
          pipAspectRatio: secondaryPipAspectRatio,
        ),
      );
    }

    return clip;
  }

  /// The second camera's recording of a dual-camera take, as a clip of its
  /// own. The whole file is kept, untrimmed except for the lead-in before
  /// the main take began, so it keeps its capture proof; the editor bounds it
  /// to its clip's window.
  DivineVideoClip _secondaryCameraClip({
    required String ownerId,
    required VideoRecordingResult recording,
    required Duration mainDuration,
    required model.AspectRatio targetAspectRatio,
  }) {
    final recorded = recording.duration ?? mainDuration;
    final leadIn = recording.startOffset;
    return DivineVideoClip(
      id: '${ownerId}_second',
      video: EditorVideo.file(recording.filePath),
      duration: recorded,
      // Android starts the second camera first; this skips to the main
      // take's first frame.
      trimStart: leadIn < recorded ? leadIn : Duration.zero,
      recordedAt: .now(),
      targetAspectRatio: targetAspectRatio,
      originalAspectRatio: _portraitAspectRatio(
        recording.width,
        recording.height,
      ),
      lensMetadata: recording.lens == null
          ? null
          : CameraLensMetadata(lensType: recording.lens!.toNativeString()),
      // Silent: the main clip carries the take's sound.
      volume: 0,
    );
  }

  /// The width-to-height ratio of a recording as the portrait-locked
  /// recorder filmed it. Android reports the encoded size, which is landscape
  /// with the turn kept as rotation metadata, so the shorter side is always
  /// the width here.
  static double _portraitAspectRatio(int? width, int? height) {
    if (width == null || height == null || width <= 0 || height <= 0) {
      return 9 / 16;
    }
    return width < height ? width / height : height / width;
  }

  /// Replaces the second camera's clip of the clip [clipId], e.g. once its
  /// thumbnail exists. A no-op when the clip or its take is gone, or holds
  /// another take by now.
  void updateSecondaryCameraClip(String clipId, DivineVideoClip secondary) {
    final index = _clips.indexWhere((c) => c.id == clipId);
    if (index == -1) return;
    final take = _clips[index].secondaryCamera;
    if (take == null || take.clip.id != secondary.id) return;
    _clips[index] = _clips[index].copyWith(
      secondaryCamera: take.copyWith(clip: secondary),
    );
    state = state.copyWith(clips: List.unmodifiable(_clips));
    _triggerAutosave();
  }

  /// Gives the dual-camera take [takeId] of the clip [clipId] its composite
  /// thumbnail, the picture galleries show for the take.
  ///
  /// Returns false, changing nothing, when the clip or that take is gone.
  bool setSecondaryCameraThumbnail(
    String clipId, {
    required String takeId,
    required String path,
  }) {
    final index = _clips.indexWhere((c) => c.id == clipId);
    if (index == -1) return false;
    final take = _clips[index].secondaryCamera;
    if (take == null || take.clip.id != takeId) return false;
    _clips[index] = _clips[index].copyWith(
      secondaryCamera: take.copyWith(compositeThumbnailPath: path),
    );
    state = state.copyWith(clips: List.unmodifiable(_clips));
    _triggerAutosave();
    return true;
  }

  /// Adds a frames-based stop-motion clip to the manager.
  ///
  /// The captured stills ([frames]) are the clip's source of truth; no mp4
  /// exists yet — the editor previews the frames via the stop-motion player and
  /// an mp4 is rendered only at publish. Trimming and proof generation are
  /// skipped (both operate on a rendered video).
  DivineVideoClip addStopMotionClip({
    required List<StopMotionClipFrame> frames,
    required double originalAspectRatio,
    required model.AspectRatio targetAspectRatio,
    required Duration duration,
    String? id,
    String? thumbnailPath,
    CameraLensMetadata? lensMetadata,
    CaptureLook? captureLook,
  }) {
    // A new clip supersedes any pending undo from a previous tap.
    if (state.pendingDeletion != null) {
      _cancelPendingDeletionTimer();
      unawaited(commitPendingDeletion());
    }

    final clip = DivineVideoClip(
      // Reuse the session id when the frames were already persisted to the
      // library during capture, so assembling updates that row instead of
      // creating a second one.
      id:
          id ??
          'clip_${DateTime.now().millisecondsSinceEpoch}_${_clipCounter++}',
      stopMotionFrames: frames,
      duration: duration,
      recordedAt: .now(),
      thumbnailPath: thumbnailPath,
      targetAspectRatio: targetAspectRatio,
      originalAspectRatio: originalAspectRatio,
      lensMetadata: lensMetadata,
      captureLook: captureLook,
    );

    _clips.add(clip);
    Log.info(
      '📎 Added stop-motion clip: ${clip.id}, ${frames.length} frame(s)',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    state = state.copyWith(
      clips: List.unmodifiable(_clips),
      activeRecordingDuration: .zero,
    );

    _triggerAutosave();

    return clip;
  }

  /// Generates a ProofMode / C2PA attestation for a single clip.
  ///
  /// Waits for any pending processing (e.g. trimming) to finish first,
  /// then generates the proof and updates the clip via [refreshClip].
  /// Failures are logged but do not block clip usage.
  Future<void> _generateClipProof(DivineVideoClip clip, int generation) =>
      _proveRecording(
        clip,
        generation: generation,
        apply: (proofManifestJson, recordingSha256) {
          // Merge with latest clip state (thumbnail may have been updated).
          // If the clip was deleted while proof generation was in progress,
          // it is not brought back.
          final current = getClipById(clip.id);
          if (current == null) return;
          refreshClip(
            current.copyWith(
              proofManifestJson: proofManifestJson,
              recordingSha256: recordingSha256,
            ),
          );
          _triggerAutosave();
        },
      );

  /// Generates the proof of the second camera's recording of the clip
  /// [ownerId] and writes it onto that take.
  ///
  /// The take is no library clip of its own and no recording of its own in
  /// the gallery: it travels on its clip, whose library entry and gallery
  /// backup carry the take.
  Future<void> _generateSecondaryCameraProof(
    String ownerId,
    DivineVideoClip secondary,
    int generation,
  ) => _proveRecording(
    secondary,
    generation: generation,
    isLibraryRecording: false,
    apply: (proofManifestJson, recordingSha256) {
      final current = getClipById(ownerId)?.secondaryCamera?.clip;
      if (current == null || current.id != secondary.id) return;
      updateSecondaryCameraClip(
        ownerId,
        current.copyWith(
          proofManifestJson: proofManifestJson,
          recordingSha256: recordingSha256,
        ),
      );
    },
  );

  /// Generates the ProofMode / C2PA attestation of [clip]'s recording and
  /// hands it to [apply] as the clip's `proofManifestJson` and
  /// `recordingSha256`. A recording with a library entry of its own
  /// ([isLibraryRecording]) then has its hash remembered there and is backed
  /// up to the gallery.
  Future<void> _proveRecording(
    DivineVideoClip clip, {
    required int generation,
    required void Function(String proofManifestJson, String? recordingSha256)
    apply,
    bool isLibraryRecording = true,
  }) async {
    try {
      // Wait for trimming to finish before proofing the final file
      await clip.processingCompleter?.future;

      final videoFile = clip.video?.file;
      if (videoFile == null) return;

      Log.debug(
        '🔐 Generating proof attestation for clip ${clip.id}',
        name: 'ClipManagerNotifier',
        category: .video,
      );

      final proofData = await NativeProofModeService.proofFile(
        File(videoFile.path),
      );

      if (!ref.mounted) return;

      if (proofData != null) {
        // Without a C2PA manifest the proof's hash is the recording's as the
        // camera wrote it. It marks the file as the app's own unaltered
        // recording, which may be signed later, for example once the device
        // is back online.
        final recordingSha256 = proofData.c2paManifestId == null
            ? proofData.videoHash
            : null;

        // A later session can reimport the same clip and take IDs. Only the
        // recording's session may update the timeline and its recovery draft.
        if (isSessionCurrent(generation)) {
          apply(jsonEncode(proofData), recordingSha256);
        }

        // The recorder saved the take to the clip library before its proof
        // came back, and the take can be picked from there long after it
        // left this working set.
        if (isLibraryRecording && recordingSha256 != null) {
          await ref
              .read(clipLibraryServiceProvider)
              .rememberRecordingHash(
                clipId: clip.id,
                fileName: p.basename(videoFile.path),
                sha256: recordingSha256,
              );
        }

        Log.info(
          '✅ Proof attestation generated for clip ${clip.id}',
          name: 'ClipManagerNotifier',
          category: .video,
        );
      } else {
        Log.warning(
          '⚠️ No proof data available for clip ${clip.id}',
          name: 'ClipManagerNotifier',
          category: .video,
        );
      }

      if (!isLibraryRecording) return;
      // The take's signing settled, so its gallery backup can start (#10067).
      // Detached: the gallery is no part of the editor's work.
      runDetached(
        ref
            .read(recordingGalleryBackupServiceProvider)
            .backUpRecording(
              clipId: clip.id,
              recordingPath: videoFile.path,
              proof: proofData,
            ),
        'back up the recording of clip ${clip.id}',
        logName: 'ClipManagerNotifier',
        category: .video,
      );
    } catch (e, stackTrace) {
      Log.error(
        '❌ Failed to generate proof for clip ${clip.id}: $e',
        name: 'ClipManagerNotifier',
        category: .video,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Insert a clip at a specific position.
  ///
  /// Adds [clip] at [index], shifting subsequent clips forward.
  /// Returns the inserted clip.
  DivineVideoClip insertClip(int index, DivineVideoClip clip) {
    _clips.insert(index, clip);
    Log.info(
      '📎 Insert clip: ${clip.id}, '
      'position: $index '
      'duration: ${clip.durationInSeconds}s',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    state = state.copyWith(clips: List.unmodifiable(_clips));

    _triggerAutosave();
    return clip;
  }

  /// Add multiple clips at once.
  ///
  /// Appends all clips to the end of the current clip list and updates state.
  void addMultipleClips(List<DivineVideoClip> clips) {
    if (clips.isEmpty) {
      Log.debug(
        '📎 No clips to add - empty list provided',
        name: 'ClipManagerNotifier',
        category: .video,
      );
      return;
    }

    final previousCount = _clips.length;
    _clips.addAll(clips);

    Log.info(
      '📎 Added ${clips.length} clips '
      '($previousCount → ${_clips.length} total)',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    state = state.copyWith(clips: List.unmodifiable(_clips));
    _triggerAutosave();
  }

  /// Replace all clips at once.
  ///
  /// Clears the current clip list and installs [clips] in a single state
  /// update so consumers never observe an intermediate empty-then-populated
  /// transition during restoration flows.
  ///
  /// Pass [autosave] as `false` when installing clips that reflect no user
  /// edit — e.g. restoring a draft for viewing. An autosave there would bump
  /// the draft's `lastModified` (reordering it to the top of the drafts list
  /// as if freshly saved) and invalidate/delete the just-restored
  /// `finalRenderedClip`, mutating a draft the user only opened to watch.
  void replaceClips(List<DivineVideoClip> clips, {bool autosave = true}) {
    final previousCount = _clips.length;
    final previousShape = _clips.firstOrNull?.targetAspectRatio;
    _clips
      ..clear()
      ..addAll(clips);

    Log.info(
      '📎 Replaced $previousCount clips with ${clips.length} clip(s)',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    state = state.copyWith(clips: List.unmodifiable(_clips));
    // The video switched between square and 9:16 (or its undo): a cover cut
    // from the old shape no longer fits it.
    final shape = _clips.firstOrNull?.targetAspectRatio;
    if (autosave &&
        previousShape != null &&
        shape != null &&
        shape != previousShape) {
      ref.read(videoEditorProvider.notifier).releaseCoverImageForNewShape();
    }
    if (autosave) _triggerAutosave();
  }

  /// Delete a clip by ID.
  ///
  /// Returns true if the clip was successfully deleted, false if not found.
  /// Also deletes associated files if not referenced elsewhere.
  Future<bool> removeClipById(String clipId) async {
    if (state.pendingDeletion != null) {
      _cancelPendingDeletionTimer();
      await commitPendingDeletion();
    }

    final index = _clips.indexWhere((c) => c.id == clipId);
    if (index == -1) {
      Log.warning(
        '⚠️ Cannot delete - clip not found: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
      return false;
    }

    ref.read(videoEditorProvider.notifier).invalidateFinalRenderedClip();

    final clip = _clips[index];
    _clips.removeAt(index);
    Log.info(
      '🗑️  Deleted clip: $clipId (${_clips.length} remaining)',
      name: 'ClipManagerNotifier',
      category: .video,
    );
    state = state.copyWith(
      clips: List.unmodifiable(_clips),
      clearMergeOutputPath: true,
    );

    // Guard against provider disposal during the async gap above: both
    // branches below reach for providers through `ref` and would throw on a
    // disposed notifier.
    if (!ref.mounted) return true;

    // Force immediate autosave so draft references are updated before cleanup.
    // The last clip is different: an empty autosave is not recoverable, so clear
    // the session instead of writing a zero-clip draft that the reaper later
    // treats as corruption.
    if (_clips.isEmpty) {
      await _clearProviders();
    } else {
      await _forceAutosave();
    }

    // Persisting above is another async gap.
    if (!ref.mounted) return true;

    // File cleanup is best-effort: the clip is already gone from state and
    // the autosave above persists that. A failure here (database init
    // hiccup, missing file, etc.) must not turn this method into a
    // rejection — callers and tests rely on the state-mutation contract,
    // not on disk effects.
    try {
      final db = ref.read(databaseProvider);
      await FileCleanupService.deleteRecordingClipFiles(
        clip,
        draftsDao: db.draftsDao,
        clipsDao: db.clipsDao,
      );
    } catch (e, stackTrace) {
      Log.error(
        '⚠️ Best-effort cleanup after deleting $clipId failed: $e',
        name: 'ClipManagerNotifier',
        category: .video,
        error: e,
        stackTrace: stackTrace,
      );
    }

    return true;
  }

  /// Reorder a single clip from oldIndex to newIndex.
  ///
  /// Moves the clip at [oldIndex] to [newIndex], shifting other clips
  /// accordingly.
  void reorderClip(int oldIndex, int newIndex) {
    if (state.pendingDeletion != null) {
      _cancelPendingDeletionTimer();
      unawaited(commitPendingDeletion());
    }

    if (oldIndex < 0 ||
        oldIndex >= _clips.length ||
        newIndex < 0 ||
        newIndex >= _clips.length) {
      Log.warning(
        '⚠️ Invalid reorder indices: $oldIndex → $newIndex '
        '(length: ${_clips.length})',
        name: 'ClipManagerNotifier',
        category: .video,
      );
      return;
    }

    if (oldIndex == newIndex) return;

    final clip = _clips.removeAt(oldIndex);
    _clips.insert(newIndex, clip);

    Log.info(
      '📎 Reordered clip ${clip.id}: $oldIndex → $newIndex',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    state = state.copyWith(clips: List.unmodifiable(_clips));
    _triggerAutosave();
  }

  /// Update thumbnail path for a clip.
  void updateThumbnail({
    required String clipId,
    required String thumbnailPath,
    required Duration thumbnailTimestamp,
  }) {
    final index = _clips.indexWhere((c) => c.id == clipId);
    if (index != -1) {
      _clips[index] = _clips[index].copyWith(
        thumbnailPath: thumbnailPath,
        thumbnailTimestamp: thumbnailTimestamp,
      );
      state = state.copyWith(clips: List.unmodifiable(_clips));
      Log.debug(
        '🖼️  Updated thumbnail for clip: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    } else {
      Log.warning(
        '⚠️ Cannot update thumbnail - clip not found: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    }
    _triggerAutosave();
  }

  /// Mutes every clip by setting its volume to zero.
  ///
  /// Used by capture mode before handing off to the editor when its takes
  /// were recorded against a sound, so the clips are silent and only that
  /// sound is audible.
  void muteAllClips() {
    if (_clips.isEmpty || _clips.every((c) => c.volume == 0)) return;
    for (var i = 0; i < _clips.length; i++) {
      _clips[i] = _clips[i].copyWith(volume: 0);
    }
    state = state.copyWith(clips: List.unmodifiable(_clips));
    Log.debug(
      '🔇 Muted all clips recorded against a sound',
      name: 'ClipManagerNotifier',
      category: .video,
    );
    _triggerAutosave();
  }

  /// Update ghost frame path for a clip.
  void updateGhostFrame({
    required String clipId,
    required String ghostFramePath,
  }) {
    final index = _clips.indexWhere((c) => c.id == clipId);
    if (index != -1) {
      _clips[index] = _clips[index].copyWith(ghostFramePath: ghostFramePath);
      state = state.copyWith(clips: List.unmodifiable(_clips));
      Log.debug(
        '👻 Updated ghost frame for clip: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    } else {
      Log.warning(
        '⚠️ Cannot update ghost frame - clip not found: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    }
  }

  /// Update duration for a clip (from metadata extraction).
  void updateClipDuration(String clipId, Duration duration) {
    final index = _clips.indexWhere((c) => c.id == clipId);
    if (index != -1) {
      _clips[index] = _clips[index].copyWith(duration: duration);
      state = state.copyWith(clips: List.unmodifiable(_clips));
      Log.debug(
        '⏱️  Updated duration for clip: $clipId → ${duration.inMilliseconds}ms',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    } else {
      Log.warning(
        '⚠️ Cannot update duration - clip not found: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    }
    _triggerAutosave();
  }

  /// Update video for a clip (e.g., after trimming or editing).
  ///
  /// Replaces the EditorVideo instance for the clip with [clipId].
  void updateClipVideo(String clipId, EditorVideo video) {
    final index = _clips.indexWhere((c) => c.id == clipId);
    if (index != -1) {
      _clips[index] = _clips[index].copyWith(video: video);
      state = state.copyWith(clips: List.unmodifiable(_clips));
      Log.debug(
        '🎬 Updated video for clip: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    } else {
      Log.warning(
        '⚠️ Cannot update video - clip not found: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    }
    _triggerAutosave();
  }

  /// Update thumbnail path for a clip.
  ///
  /// Like [updateThumbnail], but leaves the clip's thumbnail timestamp as is.
  void updateClipThumbnail(String clipId, String thumbnailPath) {
    final index = _clips.indexWhere((c) => c.id == clipId);
    if (index != -1) {
      _clips[index] = _clips[index].copyWith(thumbnailPath: thumbnailPath);
      state = state.copyWith(clips: List.unmodifiable(_clips));
      Log.debug(
        '🖼️  Updated thumbnail for clip: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    } else {
      Log.warning(
        '⚠️ Cannot update thumbnail - clip not found: $clipId',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    }
    _triggerAutosave();
  }

  /// Refresh an existing clip with new data.
  ///
  /// Replaces the entire clip instance at the matching ID position.
  void refreshClip(
    DivineVideoClip clip, {
    String? newId,
    bool createNewClipId = false,
  }) {
    final index = _clips.indexWhere((c) => c.id == clip.id);
    if (index != -1) {
      final timestamp = DateTime.now().microsecondsSinceEpoch.toString();
      final newClipId = newId ?? (createNewClipId ? timestamp : null);

      _clips[index] = clip.copyWith(id: newClipId);
      state = state.copyWith(clips: List.unmodifiable(_clips));
      Log.debug(
        '⏱️  Refreshed clip: ${clip.id}',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    } else {
      Log.warning(
        '⚠️ Cannot refresh - clip not found: ${clip.id}',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    }
    _triggerAutosave();
  }

  /// Select a clip for editing.
  ///
  /// Sets the currently selected clip ID. Pass null to deselect.
  void selectClip(String? clipId) {
    state = state.copyWith(selectedClipId: clipId);
    Log.debug(
      clipId == null ? '🔽 Deselected clip' : '🔼 Selected clip: $clipId',
      name: 'ClipManagerNotifier',
      category: .video,
    );
  }

  /// Get a clip by its ID.
  ///
  /// Returns the clip with [clipId], or null if not found.
  DivineVideoClip? getClipById(String clipId) {
    final index = _clips.indexWhere((c) => c.id == clipId);
    return index >= 0 ? _clips[index] : null;
  }

  /// Schedule a soft-delete of the most recent clip.
  ///
  /// Removes the clip from the visible tray immediately and marks it
  /// as trashed in the library (with its `draft_id` cleared, so a
  /// restore later lands in the library rather than a stale session).
  /// Hard-deletion is deferred to the trash retention window — the
  /// snackbar Undo path calls [undoPendingDeletion] to roll back.
  ///
  /// If a previous deletion is still pending, it is committed
  /// synchronously first: tapping the button again means the user has
  /// moved on from the previous undo opportunity.
  ///
  /// No-ops when the clip list is empty.
  Future<void> scheduleDeleteLastClip() async {
    if (_clips.isEmpty) {
      Log.debug(
        '⚠️ Cannot delete last clip - no clips available',
        name: 'ClipManagerNotifier',
        category: .video,
      );
      return;
    }

    // Commit any in-flight pending deletion first so we never lose
    // its draft-decoupling effect by overwriting state.pendingDeletion.
    if (state.pendingDeletion != null) {
      _cancelPendingDeletionTimer();
      await commitPendingDeletion();
    }

    final lastIndex = _clips.length - 1;
    final lastClip = _clips[lastIndex];

    Log.info(
      '🗑️  Scheduling delete of last clip: ${lastClip.id}',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    _clips.removeAt(lastIndex);
    state = state.copyWith(
      clips: List.unmodifiable(_clips),
      pendingDeletion: ClipPendingDeletion(
        clip: lastClip,
        originalIndex: lastIndex,
      ),
      clearMergeOutputPath: true,
    );

    final clipLibraryService = ref.read(clipLibraryServiceProvider);
    await clipLibraryService.softDelete(lastClip.id, clearDraftId: true);
    await _forceAutosave();
    if (!ref.mounted) return;

    _pendingDeletionTimer = Timer(pendingDeletionWindow, () {
      _pendingDeletionTimer = null;
      unawaited(commitPendingDeletion());
    });
  }

  /// Reverse the pending deletion within the undo window. Restores
  /// the clip to its original position in [clips] and brings it back
  /// out of library trash. No-ops if no deletion is pending.
  Future<void> undoPendingDeletion() async {
    final pending = state.pendingDeletion;
    if (pending == null) return;

    _cancelPendingDeletionTimer();

    Log.info(
      '↩️  Undoing scheduled delete: ${pending.clip.id}',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    final insertIndex = pending.originalIndex.clamp(0, _clips.length);
    _clips.insert(insertIndex, pending.clip);
    state = state.copyWith(
      clips: List.unmodifiable(_clips),
      clearPendingDeletion: true,
      clearMergeOutputPath: true,
    );

    final clipLibraryService = ref.read(clipLibraryServiceProvider);
    await clipLibraryService.restore(pending.clip.id);
    await _forceAutosave();
  }

  void _cancelPendingDeletionTimer() {
    _pendingDeletionTimer?.cancel();
    _pendingDeletionTimer = null;
  }

  /// Drop the pending-deletion marker. The clip stays in library trash
  /// and the 30-day retention window owns hard-deletion from here.
  ///
  /// Called internally when the user moves on from the undo opportunity
  /// (new recording, reorder, another delete), and by the recorder-exit
  /// navigation before the next step snapshots the clip list. No-ops
  /// when no deletion is pending.
  Future<void> commitPendingDeletion() async {
    final pending = state.pendingDeletion;
    if (pending == null) return;
    _cancelPendingDeletionTimer();
    state = state.copyWith(clearPendingDeletion: true);
    Log.debug(
      '✅ Committed scheduled delete: ${pending.clip.id}',
      name: 'ClipManagerNotifier',
      category: .video,
    );
  }

  /// Clear all clips without deleting files or autosave.
  void clearClips() {
    _resetCaptureSession();
    _cancelPendingDeletionTimer();
    final clipCount = _clips.length;
    _clips.clear();
    Log.debug(
      '🔄 Cleared $clipCount clips (files preserved)',
      name: 'ClipManagerNotifier',
      category: .video,
    );
    state = ClipManagerState(
      durationLimit: state.durationLimit,
      maxOutputDuration: state.maxOutputDuration,
      seriesVideoEdit: state.seriesVideoEdit,
    );
  }

  /// Remove all clips without resetting peer providers or deleting autosave.
  ///
  /// Used by higher-level teardown coordinators that own the rest of the
  /// session cleanup. The session ends with them, so the next one is a single
  /// video until the recorder's mode or a restored draft says otherwise.
  Future<void> clearSessionClips() async {
    _cancelPendingDeletionTimer();
    if (state.pendingDeletion != null) {
      await commitPendingDeletion();
    }
    _clearLocalClipState();
  }

  void _clearLocalClipState() {
    _resetCaptureSession();
    final clipCount = _clips.length;
    _clips.clear();
    Log.info(
      '🗑️  Cleared all clips (removed $clipCount clips)',
      name: 'ClipManagerNotifier',
      category: .video,
    );
    state = ClipManagerState(
      durationLimit:
          _partDurationLimit(ref.read(collabRoomPartProvider)) ??
          VideoEditorConstants.maxDuration,
    );
  }

  void _resetCaptureSession() {
    _sessionGeneration++;
    _recordingDurationTimer?.cancel();
    _recordingDurationTimer = null;
    _recordStopwatch
      ..stop()
      ..reset();
  }

  /// Remove all clips and reset state.
  ///
  /// Clears all recorded clips and resets to initial state.
  /// Also deletes the autosave draft unless [keepAutosavedDraft] is true.
  Future<void> clearAll({bool keepAutosavedDraft = false}) async {
    await clearSessionClips();
    await _clearProviders(keepAutosavedDraft: keepAutosavedDraft);
  }

  Future<void> _clearProviders({bool keepAutosavedDraft = false}) async {
    ref.read(videoPublishProvider.notifier).reset();
    await ref
        .read(videoEditorProvider.notifier)
        .reset(keepAutosavedDraft: keepAutosavedDraft);
  }

  /// Save clip(s) to library.
  ///
  /// Iterates through all clips and saves them to the persistent clip library.
  /// Continues saving remaining clips even if individual saves fail.
  Future<bool> saveClipsToLibrary() async {
    Log.info(
      '💾 Starting to save ${_clips.length} clips to library',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    try {
      // IMPORTANT: Do not change to Future.wait or parallel execution.
      // Sequential saving ensures each clip is fully persisted before the next,
      // preventing file conflicts and ensuring data integrity.
      for (final clip in _clips) {
        await saveClipToLibrary(clip);
      }

      Log.info(
        '💾 Successfully saved clips to library',
        name: 'ClipManagerNotifier',
        category: .video,
      );
      return true;
    } catch (e, stackTrace) {
      Log.error(
        '❌ Failed to save clips to library: $e',
        name: 'ClipManagerNotifier',
        category: .video,
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Save specific clip to library.
  ///
  /// Returns true if the clip was successfully saved, false otherwise.
  Future<bool> saveClipToLibrary(DivineVideoClip clip) async {
    Log.info(
      '💾 Starting to save clip to library',
      name: 'ClipManagerNotifier',
      category: .video,
    );

    try {
      final clipService = ref.read(clipLibraryServiceProvider);

      await clipService.saveClip(clip);

      Log.debug(
        '✅ Saved clip ${clip.id} to library (${clip.durationInSeconds}s)',
        name: 'ClipManagerNotifier',
        category: .video,
      );

      Log.info(
        '💾 Successfully saved clip to library',
        name: 'ClipManagerNotifier',
        category: .video,
      );
      return true;
    } catch (e, stackTrace) {
      Log.error(
        '❌ Failed to save clip ${clip.id}: $e',
        name: 'ClipManagerNotifier',
        category: .video,
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Bakes the key [clip] was recorded with and returns the keyed take — see
  /// [CapturedChromaKeyBaker.bake].
  ///
  /// A take this manager holds that is already keyed comes straight back, and
  /// a take whose bake is running joins it: the recorder asks right after the
  /// take, and the editor asks again if it opens first, so both have to land
  /// on the same render. Whoever asked, the working set and the library copy
  /// of the take move to the keyed file as soon as it lands.
  ///
  /// Throws whatever the bake throws; the take then keeps its raw footage and
  /// the key it was recorded with, so the next request tries again.
  Future<DivineVideoClip> bakeCapturedChromaKey(DivineVideoClip clip) =>
      _startCapturedChromaKeyBake(
        clip,
        generation: _sessionGeneration,
        clipLibrary: ref.read(clipLibraryServiceProvider),
      );

  Future<DivineVideoClip> _startCapturedChromaKeyBake(
    DivineVideoClip clip, {
    required int generation,
    required ClipLibraryService clipLibrary,
  }) {
    final sourcePath = clip.video?.file?.path;
    final held = isSessionCurrent(generation) && _isCurrentLibrary(clipLibrary)
        ? getClipById(clip.id)
        : null;
    if (held != null &&
        held.chromaKey != null &&
        held.chromaKey == clip.captureChromaKey &&
        held.chromaKeySourcePath == sourcePath) {
      return Future.value(held);
    }
    final source = (
      id: clip.id,
      path: sourcePath,
      key: clip.captureChromaKey,
      owner: clipLibrary.ownerPubkey,
    );
    final running = _capturedChromaKeyBakes[source];
    if (running != null) {
      return running.then((keyed) {
        _applyCapturedChromaKeyToTimeline(
          clip,
          keyed,
          generation: generation,
          clipLibrary: clipLibrary,
        );
        return keyed;
      });
    }

    final bake = _bakeCapturedChromaKey(
      clip,
      generation: generation,
      clipLibrary: clipLibrary,
    );
    _capturedChromaKeyBakes[source] = bake;
    _editorBackgroundWork.track(
      bake
          .then<void>((_) {}, onError: (Object _) {})
          .whenComplete(
            () => _capturedChromaKeyBakes.removeWhere(
              (key, running) => key == source && identical(running, bake),
            ),
          ),
    );
    return bake;
  }

  Future<DivineVideoClip> _bakeCapturedChromaKey(
    DivineVideoClip clip, {
    required int generation,
    required ClipLibraryService clipLibrary,
  }) async {
    final keyed = await ref.read(capturedChromaKeyBakerProvider).bake(clip);
    if (!ref.mounted) return keyed;

    _applyCapturedChromaKeyToTimeline(
      clip,
      keyed,
      generation: generation,
      clipLibrary: clipLibrary,
    );
    if (await applyChromaKeyBakeToLibrary(
          raw: clip,
          baked: keyed,
          clipLibrary: clipLibrary,
        ) &&
        _isCurrentLibrary(clipLibrary)) {
      state = state.copyWith(libraryRevision: state.libraryRevision + 1);
    }
    return keyed;
  }

  bool _isCurrentLibrary(ClipLibraryService library) =>
      ref.mounted &&
      ref.read(clipLibraryServiceProvider).ownerPubkey == library.ownerPubkey;

  void _applyCapturedChromaKeyToTimeline(
    DivineVideoClip clip,
    DivineVideoClip keyed, {
    required int generation,
    required ClipLibraryService clipLibrary,
  }) {
    if (!isSessionCurrent(generation) || !_isCurrentLibrary(clipLibrary)) {
      return;
    }

    // Only a take still waiting on the very footage that was keyed: one the
    // editor already swapped the bake into, or that moved on to another file,
    // is left alone.
    bool waitsOnThisBake(DivineVideoClip held) =>
        held.hasPendingCaptureChromaKey &&
        held.captureChromaKey == clip.captureChromaKey &&
        held.video?.file?.path == clip.video?.file?.path;

    final index = _clips.indexWhere((c) => c.id == clip.id);
    final pending = state.pendingDeletion;
    if (index != -1 && waitsOnThisBake(_clips[index])) {
      _clips[index] = _clips[index].withCapturedChromaKeyBake(keyed);
      state = state.copyWith(clips: List.unmodifiable(_clips));
      _triggerAutosave();
    } else if (pending != null &&
        pending.clip.id == clip.id &&
        waitsOnThisBake(pending.clip)) {
      // Deleted while it baked, but the undo window is still open: an undo
      // must bring back the keyed take the library row now points at.
      state = state.copyWith(
        pendingDeletion: ClipPendingDeletion(
          clip: pending.clip.withCapturedChromaKeyBake(keyed),
          originalIndex: pending.originalIndex,
        ),
      );
    }
  }

  /// Bakes the original recording after its raw saves settle. Once the
  /// project leaves [generation], only the original library row is eligible.
  Future<void> bakeRecordedTake(
    DivineVideoClip recorded, {
    required int generation,
    required Future<void> after,
  }) async {
    final clipLibrary = ref.read(clipLibraryServiceProvider);
    await after;
    if (!ref.mounted) return;
    DivineVideoClip? clip;
    if (isSessionCurrent(generation) && _isCurrentLibrary(clipLibrary)) {
      final pending = state.pendingDeletion?.clip;
      clip =
          getClipById(recorded.id) ??
          (pending?.id == recorded.id ? pending : null);
    }
    clip ??= await clipLibrary.getClipById(recorded.id);
    if (!ref.mounted ||
        clip == null ||
        !clip.hasPendingCaptureChromaKey ||
        clip.captureChromaKey != recorded.captureChromaKey ||
        clip.video?.file?.path != recorded.video?.file?.path) {
      return;
    }
    await _startCapturedChromaKeyBake(
      clip,
      generation: generation,
      clipLibrary: clipLibrary,
    );
  }

  /// Holds chroma-key bakes back while the camera records — see
  /// [CapturedChromaKeyBaker.hold].
  void holdCapturedChromaKeyBakes() =>
      ref.read(capturedChromaKeyBakerProvider).hold();

  /// Lets held chroma-key bakes run again.
  void releaseCapturedChromaKeyBakes() =>
      ref.read(capturedChromaKeyBakerProvider).release();

  /// Gives the library copy of [raw] the chroma key [baked] carries, so the
  /// library holds a chroma-key take the way the viewfinder showed it.
  ///
  /// Only a library row that still plays [raw]'s footage is touched: a take
  /// the user deleted from the library stays deleted, and a row that has moved
  /// on to other footage is left alone. Everything else on the row — title,
  /// category, trims — is kept; only the file, the key and the poster change.
  /// The raw take stays on disk as the row's key source, so the key can still
  /// be re-tuned from clean footage.
  ///
  /// [clipLibrary] is the library of the account the take was recorded
  /// under, pinned when its bake started. It defaults to the current one.
  ///
  /// Returns whether a library row was updated. Never throws.
  Future<bool> applyChromaKeyBakeToLibrary({
    required DivineVideoClip raw,
    required DivineVideoClip baked,
    ClipLibraryService? clipLibrary,
  }) async {
    try {
      final ClipLibraryService clipService =
          clipLibrary ?? ref.read(clipLibraryServiceProvider);
      final libraryClip = await clipService.getClipById(raw.id);
      final libraryFile = libraryClip?.video?.file?.path;
      final rawFile = raw.video?.file?.path;
      // Compared by name: paths are re-anchored per install on iOS.
      if (libraryClip == null ||
          libraryFile == null ||
          rawFile == null ||
          p.basename(libraryFile) != p.basename(rawFile)) {
        return false;
      }
      await clipService.saveClip(libraryClip.withCapturedChromaKeyBake(baked));
      return true;
    } catch (e, stackTrace) {
      Log.error(
        '❌ Failed to carry the chroma key over to library clip ${raw.id}',
        name: 'ClipManagerNotifier',
        category: .video,
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Persists the in-progress stop-motion capture session as a single library
  /// clip so the recording is preserved the instant it is shot — before the
  /// user assembles it and opens the editor.
  ///
  /// [id] is stable for the lifetime of a capture session (derived from the
  /// first frame), so repeated calls upsert the same library row as frames are
  /// added. Assembling later reuses the same [id] (see [addStopMotionClip]),
  /// updating this row rather than creating a duplicate.
  ///
  /// Returns true if the row was saved.
  Future<bool> saveStopMotionSessionToLibrary({
    required String id,
    required List<StopMotionClipFrame> frames,
    required double originalAspectRatio,
    required model.AspectRatio targetAspectRatio,
    required Duration duration,
    String? thumbnailPath,
    CameraLensMetadata? lensMetadata,
    CaptureLook? captureLook,
  }) {
    final clip = DivineVideoClip(
      id: id,
      stopMotionFrames: frames,
      duration: duration,
      recordedAt: DateTime.now(),
      thumbnailPath: thumbnailPath,
      targetAspectRatio: targetAspectRatio,
      originalAspectRatio: originalAspectRatio,
      lensMetadata: lensMetadata,
      captureLook: captureLook,
    );
    return saveClipToLibrary(clip);
  }

  /// Removes an abandoned stop-motion session's library row (its frames were
  /// all undone). Deletes the row only; the frame files are owned and cleaned
  /// up by the recorder.
  Future<void> removeStopMotionSessionFromLibrary(String id) async {
    try {
      await ref.read(clipLibraryServiceProvider).deleteClipRow(id);
    } catch (e) {
      Log.warning(
        '⚠️ Failed to remove stop-motion session $id from library: $e',
        name: 'ClipManagerNotifier',
        category: .video,
      );
    }
  }
}
