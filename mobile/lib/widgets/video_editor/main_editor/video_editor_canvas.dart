// ABOUTME: Canvas widget wrapping ProImageEditor for the video editor.
// ABOUTME: Handles layer manipulation callbacks and editor configuration.

import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart' show kReleaseMode, listEquals;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show AudioEvent, AudioSourceKind;
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/text_wrap_hint/text_wrap_hint_cubit.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/blocs/video_editor/tune_editor/video_editor_tune_bloc.dart';
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/collab_room/view/widgets/collab_room_cell_guide.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/extensions/audio_volume_curve_mapping.dart';
import 'package:openvine/extensions/effect_shape_mask.dart';
import 'package:openvine/extensions/equalizer_settings_mapping.dart';
import 'package:openvine/extensions/tune_adjustment_matrix_extensions.dart';
import 'package:openvine/extensions/video_editor_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/models/video_editor/adjust_video_effect.dart';
import 'package:openvine/models/video_editor/audio_fade.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/caption_layer_mapping.dart';
import 'package:openvine/models/video_editor/clip_history_direction.dart';
import 'package:openvine/models/video_editor/clip_snapshot_sync_op.dart';
import 'package:openvine/models/video_editor/composition_duration.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_censor_area.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/interactive_card_placement.dart';
import 'package:openvine/models/video_editor/live_equalizer.dart';
import 'package:openvine/models/video_editor/live_volume.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/observability/editor_ready_trace.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/video_editor/series_video_save_screen.dart';
import 'package:openvine/screens/video_metadata/video_metadata_screen.dart';
import 'package:openvine/services/haptic_service.dart';
import 'package:openvine/services/video_editor/interrupted_render_monitor.dart';
import 'package:openvine/services/video_editor/layer_capture_resolution.dart';
import 'package:openvine/services/video_editor/preview_composition.dart';
import 'package:openvine/services/video_editor/sound_speed_ramp_render_service.dart';
import 'package:openvine/services/video_editor/stop_motion_audio_preview.dart';
import 'package:openvine/services/video_editor/stop_motion_preview_render_service.dart';
import 'package:openvine/services/video_editor/video_editor_audio_ducking.dart';
import 'package:openvine/services/video_editor/video_editor_audio_level_resolver.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/await_push_transition.dart';
import 'package:openvine/utils/decoded_image_cache.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/editor_draw_brushes.dart';
import 'package:openvine/utils/editor_text_layer_bounds.dart';
import 'package:openvine/utils/mounted_post_frame.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:openvine/utils/video_editor_playhead.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight_host.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_landing.dart';
import 'package:openvine/widgets/video_editor/detached_clip/detached_clip_player.dart';
import 'package:openvine/widgets/video_editor/detached_clip/detached_clip_player_registry.dart';
import 'package:openvine/widgets/video_editor/draw_editor/paint_editor_stroke_width.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_preview.dart';
import 'package:openvine/widgets/video_editor/eyedropper/eyedropper_source.dart';
import 'package:openvine/widgets/video_editor/filter_editor/video_editor_filter_preview.dart';
import 'package:openvine/widgets/video_editor/main_editor/editor_preview_decoders.dart';
import 'package:openvine/widgets/video_editor/main_editor/hit_test_expander.dart';
import 'package:openvine/widgets/video_editor/main_editor/interactive_card_safe_area_guide.dart';
import 'package:openvine/widgets/video_editor/main_editor/playhead_interpolator.dart';
import 'package:openvine/widgets/video_editor/main_editor/stop_motion_playback_clock.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_inset.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_clip_mask_preview.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_clip_preview.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_cut_area_overlay.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_feed_preview_overlay.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_layer_remove_pull.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_setup_loading_indicator.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_text_wrap_hint.dart';
import 'package:openvine/widgets/video_editor/secondary_camera_layers.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_geometry.dart';
import 'package:openvine/widgets/video_editor/tune_editor/tune_set_timeline_ops.dart';
import 'package:openvine/widgets/video_editor/video_editor_widget_layer_loader.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    hide AudioTrack, VideoClip;
import 'package:pro_video_editor/pro_video_editor.dart'
    show AudioVolumeCurve, CustomVideoEffect, LayerShapeMask, VideoSpeedRamp;
import 'package:sound_service/sound_service.dart' show AudioSourceConfig;
import 'package:unified_logger/unified_logger.dart';

/// The main canvas area for the video editor.
///
/// Wraps [ProImageEditor] and configures it for video editing with custom
/// styling and callbacks that dispatch events to [VideoEditorMainBloc].
class VideoEditorCanvas extends StatelessWidget {
  /// Creates a [VideoEditorCanvas].
  const VideoEditorCanvas({super.key});

  /// The cuts of a 60s recording a history change puts back: the entry's own
  /// [entryCuts], or, when undo or redo reaches an entry from before the
  /// session's first cut edit, the default cuts. Null leaves the cuts as they
  /// are, for any other change of an entry without cuts.
  @visibleForTesting
  static List<Duration>? seriesCutsAfterHistoryChange(
    List<Duration>? entryCuts, {
    required ClipHistoryDirection direction,
  }) => entryCuts ?? (direction == ClipHistoryDirection.none ? null : const []);

  /// Overlays restored from history belong to that history's clips, not an
  /// uncommitted trim shown by the live preview. Legacy entries without clip
  /// metadata retain the existing live-duration behavior.
  @visibleForTesting
  static Duration overlayHistoryDuration({
    required List<DivineVideoClip> historyClips,
    required Duration liveDuration,
  }) => historyClips.isEmpty ? liveDuration : compositionDuration(historyClips);

  /// Pushes the post-`setClips` start position back into the
  /// [VideoEditorMainBloc] and the [ProVideoController] after a trim
  /// release.
  ///
  /// Skips the bloc dispatch when [trimEndAlreadyDispatched] is `true`
  /// — the same value was already pushed pre-await — but always
  /// updates the controller's play time so the on-screen scrubber
  /// matches the native player's seek target.
  @visibleForTesting
  static void syncPositionAfterTrimRelease({
    required VideoEditorMainBloc mainBloc,
    required ProVideoController proVideoController,
    required Duration startPosition,
    required bool trimEndAlreadyDispatched,
  }) {
    if (!trimEndAlreadyDispatched) {
      mainBloc.add(VideoEditorPositionChanged(startPosition));
    }
    proVideoController.setPlayTime(startPosition);
  }

  /// Whether [current] completed a reverse or a stabilization, either of
  /// which swaps a clip's file for a new render.
  static bool _clipFileReplaced(
    ClipEditorState previous,
    ClipEditorState current,
  ) =>
      (!identical(previous.lastReverseResult, current.lastReverseResult) &&
          current.lastReverseResult is ClipReverseSuccess) ||
      (!identical(previous.lastStabilizeResult, current.lastStabilizeResult) &&
          current.lastStabilizeResult is ClipStabilizeSuccess);

  /// Whether a clip of [current] moves differently from the same clip in
  /// [previous], or the clips changed.
  @visibleForTesting
  static bool clipMotionChanged(
    List<DivineVideoClip> previous,
    List<DivineVideoClip> current,
  ) {
    if (previous.length != current.length) return true;
    for (var i = 0; i < current.length; i++) {
      if (previous[i].id != current[i].id ||
          !listEquals(previous[i].keyframes, current[i].keyframes)) {
        return true;
      }
    }
    return false;
  }

  @visibleForTesting
  static bool shouldSyncPlayerForClipStateChange({
    required ClipEditorState previous,
    required ClipEditorState current,
  }) {
    if (previous.isTrimDragging && !current.isTrimDragging) return true;

    if (previous.isSplitting && current.isSplitting) return false;
    if (previous.isSplitting && !current.isSplitting) return true;

    // Unlike masks, clip motion is baked independently into both sides of a
    // transition seam. A committed edit must rebuild those files.
    if (previous.clips.length == current.clips.length &&
        (previous.clips.any((clip) => clip.transition != null) ||
            current.clips.any((clip) => clip.transition != null))) {
      for (var i = 0; i < current.clips.length; i++) {
        if (!listEquals(
          previous.clips[i].keyframes,
          current.clips[i].keyframes,
        )) {
          return true;
        }
      }
    }

    // A background thumbnail refresh (e.g. after a split) changes only the
    // clip's poster path, and a shape mask, its background color and clip
    // motion without a transition are drawn over the frame rather than
    // played, so skip the redundant reload.
    if (_onlyNonPlaybackFieldsChanged(previous.clips, current.clips)) {
      return false;
    }

    return !current.isTrimDragging &&
        !previous.isTrimDragging &&
        previous.clips != current.clips;
  }

  /// Syncs the canvas and [bloc] with the sub-editor pro_image_editor opened.
  ///
  /// Draw, filter and tune cannot zoom by design and their route covers only
  /// the canvas body, so a zoomed canvas would stay visible around them
  /// (#9955); their zoom is reset before they open.
  @visibleForTesting
  static void handleOpenSubEditor(
    SubEditor editorMode, {
    required ProImageEditorState? editor,
    required VideoEditorMainBloc bloc,
  }) {
    if (editorMode case .paint || .filter || .tune) {
      editor?.resetZoom();
    }
    final SubEditorType? subEditorType = switch (editorMode) {
      .paint => .draw,
      .text => .text,
      .filter => .filter,
      .tune => .tune,
      .sticker => .stickers,
      _ => null,
    };
    if (subEditorType != null) {
      bloc.add(VideoEditorMainOpenSubEditor(subEditorType));
    }
  }

  /// Plays or pauses the video for a tap on it in the start view, which has no
  /// playback controls of its own.
  ///
  /// pro_image_editor reports every tap on the canvas, also one on a text or
  /// sticker, which already opens that for editing: [isOnLayer] tells them
  /// apart.
  @visibleForTesting
  static void handleBodyTap({
    required bool isOnLayer,
    required bool isWideLandscape,
    required VideoEditorMainBloc bloc,
  }) {
    final state = bloc.state;
    if (isOnLayer ||
        isWideLandscape ||
        !state.isQuickEdit ||
        state.isSubEditorOpen ||
        state.isCanvasFullscreen ||
        state.isFinishing) {
      return;
    }
    bloc.add(const VideoEditorPlaybackToggleRequested());
  }

  /// The history pro_image_editor starts from.
  ///
  /// The editor imports it once, while it initializes, but the canvas
  /// rebuilds far more often, on every sub-editor open and close among
  /// others. Parsing the draft's history in each of those builds re-created
  /// every layer of every history step: with hundreds of layers and steps,
  /// that held the UI thread for seconds per build until the app froze
  /// (#10143). So only the build that creates the editor parses it.
  ///
  /// A mounted editor gets back the instance it started from, not null: it
  /// checks the history again once its video is ready, which can be after a
  /// rebuild.
  ///
  /// A history whose edits were all undone holds no entry and starts the
  /// editor like a new session. Importing it would leave the first entry
  /// blank, without the clips and the song a session starts with.
  @visibleForTesting
  static ImportStateHistory? resolveInitStateHistory({
    required bool isEditorMounted,
    required ImportStateHistory? current,
    required Map<String, dynamic> editorStateHistory,
  }) {
    if (isEditorMounted) return current;
    if (editorStateHistory.isEmpty) return null;
    final history = ImportStateHistory.fromMap(
      editorStateHistory,
      configs: const ImportEditorConfigs(
        widgetLoader: videoEditorWidgetLayerLoader,
      ),
    );
    return history.stateHistory.isEmpty ? null : history;
  }

  /// Whether the editor's history can be written to yet.
  ///
  /// A session that starts from a saved history imports it, and the import
  /// replaces the whole history when it ends. It can still be running when
  /// the view is ready, so anything written before it ends is lost.
  @visibleForTesting
  static bool canWriteHistory({
    required bool startsFromHistory,
    required bool isHistoryImported,
  }) => !startsFromHistory || isHistoryImported;

  /// Whether [current] differs from [previous] *only* in clip thumbnail paths,
  /// shape masks, mask background colors and keyframes, none of which the
  /// player plays.
  ///
  /// Conservative: any difference in a composition-relevant field (video,
  /// trims, duration, volume, speed, transition, …) returns `false`, so the
  /// player still reloads for real edits.
  static bool _onlyNonPlaybackFieldsChanged(
    List<DivineVideoClip> previous,
    List<DivineVideoClip> current,
  ) {
    if (identical(previous, current) || previous.length != current.length) {
      return false;
    }
    var anyDiff = false;
    for (var i = 0; i < previous.length; i++) {
      final a = previous[i];
      final b = current[i];
      if (a.id != b.id ||
          a.video != b.video ||
          a.trimStart != b.trimStart ||
          a.trimEnd != b.trimEnd ||
          a.duration != b.duration ||
          a.minTrimStart != b.minTrimStart ||
          a.volume != b.volume ||
          a.equalizer != b.equalizer ||
          a.playbackSpeed != b.playbackSpeed ||
          a.speedRamp != b.speedRamp ||
          a.smoothSlowMotion != b.smoothSlowMotion ||
          a.reversed != b.reversed ||
          a.sourceStartOffset != b.sourceStartOffset ||
          a.transition != b.transition ||
          // Transition seams are rendered at the video's shape, so a switch
          // between square and 9:16 has to render them again.
          a.targetAspectRatio != b.targetAspectRatio) {
        return false;
      }
      if (a.thumbnailPath != b.thumbnailPath ||
          a.mask != b.mask ||
          a.maskBackgroundColor != b.maskBackgroundColor ||
          !listEquals(a.keyframes, b.keyframes)) {
        anyDiff = true;
      }
    }
    return anyDiff;
  }

  /// The timeline position that keeps the playhead on the same source frame
  /// after a clip-speed change turned [previous] into [current].
  ///
  /// A speed change rescales the clip, so the unchanged [position] would show
  /// a different frame — or lie past the end of a sped-up composition, where
  /// the player parks on the last frame and restarts from zero on play
  /// (#7455). Only a speed edit is remapped: an edit that changed no speed, or
  /// that added, removed or reordered clips, keeps [position].
  @visibleForTesting
  static Duration playheadAfterClipSpeedChange({
    required List<DivineVideoClip> previous,
    required List<DivineVideoClip> current,
    required Duration position,
  }) {
    if (previous.length != current.length) return position;
    var speedChanged = false;
    for (var i = 0; i < previous.length; i++) {
      if (previous[i].id != current[i].id) return position;
      if (previous[i].playbackSpeed != current[i].playbackSpeed ||
          previous[i].speedRamp != current[i].speedRamp) {
        speedChanged = true;
      }
    }
    if (!speedChanged) return position;
    return rebaseTimelineMarkersForClipState(
          oldClips: previous,
          newClips: current,
          markers: [position],
        ).firstOrNull ??
        position;
  }

  /// Tolerance within which a player position report is treated as having
  /// converged on a pending scrub / swap target. Comfortably wider than a
  /// single frame so frame-snapped reports from an exact seek are accepted, yet
  /// far narrower than the multi-second gap back to position 0 whose reset
  /// report must be rejected.
  @visibleForTesting
  static const seekSettleTolerance = Duration(milliseconds: 120);

  /// Whether a player position [report] (in editor-timeline space) may drive
  /// the play time, given a possibly-pending [seekTarget] that a scrub or a
  /// composition swap pinned the play time to.
  ///
  /// When a transition seam finishes rendering the composition is swapped to
  /// splice in the freshly rendered seam file; while the native player loads
  /// that file it briefly reports position 0, which — if accepted — snaps the
  /// timeline playhead back to the start. Rapid back-and-forth scrubbing emits
  /// the same kind of stale, superseded report. While a target is pending and
  /// playback is paused, only a report that has converged to within
  /// [seekSettleTolerance] of the target is accepted; anything else is a stale
  /// / reset report and is dropped. Playback always accepts reports — once
  /// playing, the play time follows playback, not the pinned target.
  @visibleForTesting
  static bool shouldAcceptPlayerReport({
    required Duration report,
    required Duration? seekTarget,
    required bool isPlaying,
  }) {
    if (isPlaying || seekTarget == null) return true;
    final delta = report - seekTarget;
    return (delta.isNegative ? -delta : delta) <= seekSettleTolerance;
  }

  /// How old a report of the frame on screen may be and still place the
  /// playhead. Older, the clock it came with is the better guess.
  static const _shownFrameMaxAge = Duration(milliseconds: 500);

  /// Where the playhead of a playing [state] is at [now]: on the picture, not
  /// on the player's clock, where the player says when its frame went on
  /// screen.
  ///
  /// Android hands frames to the screen up to 50 ms ahead of the clock, and a
  /// report reaches Dart a little after it was taken. A playhead on the clock
  /// ran 50 to 70 ms behind the picture, so a layer window closed that late:
  /// at a cut between two dual-camera takes the earlier take's
  /// picture-in-picture stayed over the next take for a frame or two.
  @visibleForTesting
  static Duration playheadAnchor(
    DivineVideoPlayerState state, {
    required DateTime now,
  }) {
    final shownAt = state.shownAt;
    if (shownAt == null) return state.position;
    final since = now.difference(shownAt);
    if (since > _shownFrameMaxAge || since < -_shownFrameMaxAge) {
      return state.position;
    }
    final speed = state.playbackSpeed > 0 ? state.playbackSpeed : 1.0;
    return state.shownPosition + since * speed;
  }

  static const _compositionErrorCode = 'COMPOSITION_ERROR';
  static const _notReadyErrorCode = 'NOT_READY';
  static const _playerErrorCode = 'PLAYER_ERROR';

  /// Runs a `setClips` [load], swallowing the native unbuildable-composition
  /// rejection.
  ///
  /// iOS rejects an unbuildable composition — zero render size, no playable
  /// video track, or a missing / partially-rendered draft clip file — with a
  /// `COMPOSITION_ERROR` `PlatformException`. That is an expected domain
  /// failure for stale draft clips on reopen, not a crash. Returns `true` when
  /// the composition built and `false` when the native player rejected it with
  /// that exact error, so callers can stay on the thumbnail fallback instead of
  /// letting the rejection escape as an unhandled async error and surface as a
  /// Crashlytics non-fatal (#3410).
  ///
  /// `NOT_READY` and `PLAYER_ERROR` are also swallowed so trim-triggered reload
  /// failures can mark the player unavailable instead of leaving a broken
  /// native player reported as ready.
  ///
  /// `PLAYER_ERROR` is left log-only here because this helper lives in the UI
  /// layer; reportability decisions belong to BLoC/Cubit or service code.
  @visibleForTesting
  static Future<bool> guardClipLoad(Future<void> Function() load) async {
    try {
      await load();
      return true;
    } on PlatformException catch (e, s) {
      if (e.code != _compositionErrorCode &&
          e.code != _notReadyErrorCode &&
          e.code != _playerErrorCode) {
        rethrow;
      }
      Log.error(
        'setClips failed with ${e.code}: $e',
        name: 'VideoEditorCanvas',
        category: LogCategory.video,
        error: e,
        stackTrace: s,
      );
      return false;
    }
  }

  @visibleForTesting
  static bool shouldPublishClipLoad({
    required int generation,
    required int currentGeneration,
  }) => generation == currentGeneration;

  /// Runs [releases] together and completes once every one has settled, or
  /// after [VideoEditorConstants.decoderReleaseTimeout] at the latest.
  ///
  /// Never throws: a release that threw used to end the Done flow before it
  /// reopened the players, leaving every preview on its poster for the rest
  /// of the session. [runDetached] still logs and reports each failure. The
  /// export waits on this, so one that never settles must not hold it back.
  @visibleForTesting
  static Future<void> releaseDecodersForExport(
    List<Future<void> Function()> releases,
  ) async {
    // Once metadata covers the editor, let the images no widget holds go while
    // native decoders shut down. Those of the covered editor stay in memory.
    clearDecodedImageCache();
    const timeout = VideoEditorConstants.decoderReleaseTimeout;
    await Future.wait([
      for (final release in releases) _settled(Future.sync(release)),
    ]).timeout(
      timeout,
      onTimeout: () {
        Log.warning(
          '🎬 Decoders still releasing after ${timeout.inSeconds}s; '
          'starting the export anyway',
          name: 'VideoEditorCanvas',
          category: LogCategory.video,
        );
        return const [];
      },
    );
  }

  /// Waits out the export, then says whether the Done numbered [done] still
  /// owns the editor's return.
  ///
  /// A later Done started an export of its own and reopens the players on its
  /// own return. An earlier Done whose wait outlives it must not reopen them
  /// while that export runs, so [latestDone] is read after the wait.
  @visibleForTesting
  static Future<bool> isLatestDoneAfterRender({
    required int done,
    required int Function() latestDone,
    required Future<void> Function() waitForRenderIdle,
  }) async {
    await waitForRenderIdle();
    return done == latestDone();
  }

  static Future<void> _settled(Future<void> release) {
    runDetached(
      release,
      'release a decoder before export',
      logName: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
    // The failure is runDetached's to report; this only marks completion.
    return release.then<void>((_) {}, onError: (_) {});
  }

  /// Decides how to reconcile the clip [snapshot] read from the editor's
  /// current undo/redo history entry with the app clip state.
  ///
  /// An undo/redo can land on a state whose clips were all removed earlier in
  /// the session — [FileCleanupService] has since deleted their source files,
  /// so handing them to the native player fails the whole composition
  /// (`COMPOSITION_ERROR`) and freezes the editor. Such an *orphan-only* entry
  /// must neither sync into the app (the player would diverge from the
  /// timeline) nor be left as the resting state (app clip state and editor
  /// history would silently diverge). Instead the editor steps its own history
  /// past it: [direction] biases which way to step, falling back to the
  /// opposite direction once at a history boundary; [didReverse] records that a
  /// reversal already happened so an all-orphan history can't ping-pong
  /// forever.
  ///
  /// Returns the [ClipSnapshotSyncOp] to perform, the resolvable clips to
  /// mirror (only meaningful for [ClipSnapshotSyncOp.sync]), and whether the
  /// chosen step reverses the requested [direction].
  @visibleForTesting
  static ({
    ClipSnapshotSyncOp op,
    List<DivineVideoClip> resolvableClips,
    bool reversed,
  })
  resolveClipSnapshotSync({
    required List<DivineVideoClip> snapshot,
    required ClipHistoryDirection direction,
    required bool canUndo,
    required bool canRedo,
    required bool didReverse,
  }) {
    final resolvable = snapshot
        .where((clip) => clip.hasResolvableVideoFile)
        .toList();
    if (resolvable.isNotEmpty) {
      return (
        op: ClipSnapshotSyncOp.sync,
        resolvableClips: resolvable,
        reversed: false,
      );
    }
    if (snapshot.isEmpty) {
      return (
        op: ClipSnapshotSyncOp.skip,
        resolvableClips: resolvable,
        reversed: false,
      );
    }

    // Orphan-only entry: prefer the navigated direction, fall back to the
    // opposite direction once (at a history boundary), then give up so an
    // all-orphan history can't loop forever.
    final preferBackward = direction != ClipHistoryDirection.redo;
    if (preferBackward && canUndo) {
      return (
        op: ClipSnapshotSyncOp.stepBackward,
        resolvableClips: resolvable,
        reversed: false,
      );
    }
    if (!preferBackward && canRedo) {
      return (
        op: ClipSnapshotSyncOp.stepForward,
        resolvableClips: resolvable,
        reversed: false,
      );
    }
    if (!didReverse) {
      if (preferBackward && canRedo) {
        return (
          op: ClipSnapshotSyncOp.stepForward,
          resolvableClips: resolvable,
          reversed: true,
        );
      }
      if (!preferBackward && canUndo) {
        return (
          op: ClipSnapshotSyncOp.stepBackward,
          resolvableClips: resolvable,
          reversed: true,
        );
      }
    }
    return (
      op: ClipSnapshotSyncOp.skip,
      resolvableClips: resolvable,
      reversed: false,
    );
  }

  /// Compares two clip lists by their editable properties, deciding whether a
  /// history snapshot needs mirroring back into the app clip state.
  @visibleForTesting
  static bool clipsChanged(
    List<DivineVideoClip> current,
    List<DivineVideoClip> next,
  ) {
    if (current.length != next.length) return true;
    for (var i = 0; i < current.length; i++) {
      final a = current[i];
      final b = next[i];
      if (a.id != b.id ||
          a.video != b.video ||
          a.trimStart != b.trimStart ||
          a.trimEnd != b.trimEnd ||
          a.volume != b.volume ||
          a.equalizer != b.equalizer ||
          a.playbackSpeed != b.playbackSpeed ||
          a.speedRamp != b.speedRamp ||
          a.smoothSlowMotion != b.smoothSlowMotion ||
          a.transition != b.transition ||
          a.mask != b.mask ||
          a.maskBackgroundColor != b.maskBackgroundColor ||
          // A switch between square and 9:16 can change nothing else, and
          // without this neither it nor its undo reaches the clip manager the
          // canvas, the export and the draft read the video's shape from.
          a.targetAspectRatio != b.targetAspectRatio ||
          // Frame edits (hold changes, delete, reorder) are the whole edit
          // surface of a stop-motion clip — without this the clip manager
          // (publish render, autosave, metadata preview) and undo/redo never
          // see them.
          !listEquals(a.stopMotionFrames, b.stopMotionFrames) ||
          // Without this, motion set in the clip keyframe editor never
          // reaches the clip manager, so the export renders the clip still.
          !listEquals(a.keyframes, b.keyframes)) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final isSubEditorOpen = context.select(
      (VideoEditorMainBloc b) => b.state.isSubEditorOpen,
    );

    return PopScope(
      canPop: !isSubEditorOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          final scope = VideoEditorScope.of(context);
          scope.editor?.closeSubEditor();
          // The effects editor is app-owned, so it has no route for the back
          // gesture to pop; discard its pick the way its close button does.
          context.read<VideoEditorEffectsCubit>().cancel();
          final bloc = context.read<VideoEditorMainBloc>();
          bloc.add(const VideoEditorMainSubEditorClosed());
        }
      },
      // Const child: Flutter detects identical() widget and skips the
      // rebuild cascade (_CanvasFitter → LayoutBuilder → _VideoEditorState)
      // when only isSubEditorOpen changes.
      child: const _CanvasBody(),
    );
  }
}

class _CanvasBody extends StatelessWidget {
  const _CanvasBody();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: .only(top: VideoEditorCanvasInset.of(context)),
      child: _CanvasFitter(
        builder: (bodySize, renderSize) =>
            _VideoEditor(renderSize: renderSize, bodySize: bodySize),
      ),
    );
  }
}

class _VideoEditor extends ConsumerStatefulWidget {
  const _VideoEditor({required this.renderSize, required this.bodySize});

  final Size renderSize;
  final Size bodySize;

  @override
  ConsumerState<_VideoEditor> createState() => _VideoEditorState();
}

class _VideoEditorState extends ConsumerState<_VideoEditor>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final StreamSubscription<bool> _hostForegroundSubscription;
  bool _stopMotionInterrupted = false;

  /// Whether the app was detached since it was last resumed, which cancels the
  /// assemblies of [_stopMotionPreviews].
  bool _wasDetached = false;

  /// How many [_heroTag]s have been handed out.
  static int _heroTagCount = 0;

  /// The tag of the editor's background [Hero], unique to this canvas.
  ///
  /// On the package default, every editor shares one tag, so closing an
  /// editor that was pushed over another flew the hero back to the one
  /// below. Flutter builds a flight in the navigator's overlay, which has
  /// neither the [VideoEditorScope] nor the blocs the preview reads, so the
  /// build threw. The crop-rotate editors avoid the same flight with
  /// `transformEditorHeroTag`.
  final String _heroTag = 'divine-video-editor-hero-${_heroTagCount++}';

  late final ProVideoController _proVideoController;

  /// The scope's fine-grained play-time notifier, cached from
  /// [didChangeDependencies]. Published alongside every [_setLayerPlayTime] so
  /// canvas overlays (the CC pill) track playback at the layer cadence.
  ValueNotifier<Duration>? _playTimeNotifier;
  ValueNotifier<bool>? _playheadAdvancingNotifier;

  /// Told how the editor's first clip load went; see [_reportClipLoad].
  EditorReadyTrace? _readyTrace;

  final _isPlayerReadyNotifier = ValueNotifier<bool>(false);

  /// Claimed by [_beginClipLoad] so a superseded `setClips` cannot publish its
  /// stale readiness in [_endClipLoad].
  int _clipLoadGeneration = 0;

  /// Whether the latest clip load failed, which leaves the player with nothing
  /// to play until the clips are loaded again.
  bool _hasClipLoadFailed = false;

  /// Whether playback starts once the clip load in progress succeeds. Asked for
  /// by [_reloadFailedPlayerAndPlay], and handed on to a newer load when an
  /// edit supersedes that one.
  bool _playsAfterClipLoad = false;
  DivineVideoPlayerController? _videoPlayer;
  StreamSubscription<DivineVideoPlayerState>? _videoPlayerSubscription;

  /// Completed by [_handleDone] once the preview decoder has been released, so
  /// [_handleEditorComplete] can hold the export encoder back until then — the
  /// two must never contend for the device's scarce hardware codecs (see
  /// #5522). pro_image_editor invokes `onDone` before `onCompleteWithParameters`,
  /// so this is always created (in [_handleDone]) before it is awaited.
  Completer<void>? _decoderReleaseGate;
  bool _isMetadataRouteActive = false;

  EditorPreviewDecoders? _previewDecoders;

  /// The release a screen over the editor asked for through
  /// [_previewDecoders], until it gives the decoders back.
  Future<void>? _decoderLoan;

  /// Bumped by every Done, so only the latest one reopens the players.
  int _doneGeneration = 0;

  /// Closes the [InterruptedRenderMonitor] marker of the layer capture that
  /// pro_image_editor runs between [_handleDone] and [_handleEditorComplete].
  void Function()? _closeLayerCaptureMarker;

  bool _isInitialized = false;
  bool _isImportingHistory = false;

  /// Whether the editor has imported the history the session started from.
  /// The import replaces the whole history when it ends, and it can still be
  /// running when the view is ready, so anything written into the history
  /// before then is lost.
  bool _isHistoryImported = false;

  /// The latest run of [_placeSecondaryCameraTakes]. Runs go one after the
  /// other: two that overlap would both see a take unplaced and both place it.
  Future<void>? _secondaryCameraPlacement;

  /// See [VideoEditorCanvas.resolveInitStateHistory].
  ImportStateHistory? _initStateHistory;

  bool get _isLayerBeingTransformed => _selectedLayer != null;

  /// Runs [keepInteractiveCardInPlace] once the frame that may have moved
  /// the video's interactive card is laid out. The history saved for this step was exported before that frame,
  /// and a draft posted from the library renders from it, so a correction is
  /// saved too.
  void _keepInteractiveCardInPlace(
    VideoEditorScope scope,
    VideoEditorMainBloc bloc,
  ) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final editor = scope.editor;
      if (!mounted || editor == null || _isLayerBeingTransformed) return;
      keepInteractiveCardInPlace(
        editor,
        // The entry's own shape: the clip manager takes a switch between
        // square and 9:16, and its undo, only after this frame.
        targetAspectRatio:
            (editor.stateManager.compositionAspectRatio ??
                    ref
                        .read(clipManagerProvider)
                        .firstClipOrNull
                        ?.targetAspectRatio)
                ?.value,
        onChanged: () => _runDetached(
          _onStateHistoryChange(scope, bloc),
          'persist interactive card placement',
        ),
      );
    });
  }

  Layer? _selectedLayer;

  /// Tracks whether pointer was over remove area in the previous frame.
  /// Used to deduplicate haptic feedback so it only fires once on entry.
  bool _wasOverRemoveArea = false;

  /// Whether the current press started on a layer, or on the video while a
  /// layer was selected, which the tap then deselects.
  bool _isPressOnLayer = false;

  /// Tracks last playback state to detect changes.
  bool _lastIsPlaying = false;

  /// Steps the layer-overlay play time and the timeline one video frame at a
  /// time between the native player's coarse reports; each report re-anchors
  /// it in [_onPlayerStateChanged]. It runs only while playing and never
  /// while a seek / trim / drag owns the play time — see [_onPlayheadTick].
  late final _playheadInterpolator = PlayheadInterpolator(
    vsync: this,
    onTick: _onPlayheadTick,
    onAdvancingChanged: _setPlayheadAdvancing,
    // The zone's clock is the system clock in production; under a widget
    // test it is the binding's fake time, so pumped frames drive the ticks.
    createStopwatch: clock.stopwatch,
  );

  /// Whether the timeline position follows the interpolator's ticks rather
  /// than the native player's reports; decided per report in
  /// [_onPlayerStateChanged].
  ///
  /// While playing, the ticks carry the playhead: one per video frame, so
  /// the timeline moves with the picture, and in the frame that already
  /// redraws the layers. A report pushed into the bloc as well would cost a
  /// frame of its own, and on a loop of a few frames it would drop the
  /// playhead onto an arbitrary point of the loop between two ticks.
  bool _ticksDriveTimeline = false;

  void _onPlayheadTick(Duration playerPosition) {
    final timelinePosition = _composition.playerToTimeline(playerPosition);
    _setLayerPlayTime(timelinePosition);
    if (!_ticksDriveTimeline || timelinePosition == _lastReportedPosition) {
      return;
    }
    _lastReportedPosition = timelinePosition;
    context.read<VideoEditorMainBloc>().add(
      VideoEditorPositionChanged(timelinePosition),
    );
  }

  /// Drives playback of a frames-only stop-motion clip, which has no native
  /// player (`_videoPlayer` stays null). Advances the bloc's currentPosition —
  /// and, through it, the timeline playhead — while playing, so the same
  /// play/pause + scrub controls that drive video also drive stop-motion.
  late final _stopMotionClock = StopMotionPlaybackClock(
    vsync: this,
    totalDuration: () => _stopMotionTotalDuration,
    onAdvancingChanged: _setPlayheadAdvancing,
    onPlayTime: _setLayerPlayTime,
    onAudioSync: _syncStopMotionAudioTo,
    onAudioPause: _pauseStopMotionAudio,
    onPositionChanged: (position) => context.read<VideoEditorMainBloc>().add(
      VideoEditorPositionChanged(position),
    ),
    onPlayingChanged: _onStopMotionPlayingChanged,
  );

  /// Plays timeline sounds against the stop-motion clock. A frames-only
  /// composition has no native video player, so `setAudioTracks` (the normal
  /// audio path) has nothing to attach to — this engine follows
  /// [_stopMotionClock] instead. Created lazily by [_syncStopMotionAudio].
  StopMotionAudioPreview? _stopMotionAudio;

  /// Assembles the videos the native player plays in place of a frames-only
  /// stop-motion composition while an effect only that player draws is on.
  late final _stopMotionPreviews = StopMotionPreviewRenderService(
    onSettled: _onStopMotionPreviewSettled,
  );

  /// Whether a frames-only stop-motion composition plays on the native player,
  /// from the videos [_stopMotionPreviews] assembled, instead of on
  /// [_stopMotionClock]. Set from the moment the switch starts.
  bool _playsStopMotionNatively = false;

  /// Whether the preview shows the native player's picture of a stop-motion
  /// composition: from its first frame on, so the switch never shows the
  /// thumbnail placeholder.
  final _showsNativeStopMotion = ValueNotifier<bool>(false);

  /// Whether the preview shows an effect only the native player draws, so a
  /// stop-motion composition has to play there; see
  /// [_syncStopMotionPlayback].
  bool _stopMotionNeedsNativePlayer = false;

  /// Whether a picked effect waits for its stop-motion video to be assembled,
  /// which the preview covers with a spinner.
  final _awaitsStopMotionVideo = ValueNotifier<bool>(false);

  /// Plans the dips of the sounds that duck under the voice-over, the same
  /// ones the export bakes in.
  final VideoEditorAudioDucking _audioDucking = VideoEditorAudioDucking();

  /// Bakes the window of a sound with a speed ramp into a file the player
  /// plays at 1×, as the export stretches it.
  final SoundSpeedRampRenderService _soundRampRenders =
      SoundSpeedRampRenderService();

  /// Ramp renders the audio resyncs after, so several syncs asking for one
  /// render resync once.
  final _pendingSoundRampRenders = <Future<String?>>{};

  /// Bumped by every audio sync, so a sync that waited on the voice-over
  /// measurement does not put back tracks a newer sync already replaced.
  int _audioSyncGeneration = 0;

  /// Last position dispatched to BLoC — avoids flooding with duplicates.
  Duration _lastReportedPosition = Duration.zero;

  /// Last duration dispatched to BLoC — avoids flooding with duplicates.
  Duration _lastReportedDuration = Duration.zero;

  /// Whether the last [VideoEditorDurationChanged] classified the loop as
  /// short. Tracked apart from [_lastReportedDuration]: a rendered seam
  /// shortens the composite without moving the editor duration it maps to.
  bool _lastReportedShortLoop = false;

  /// Whether a native seekTo is currently in flight.
  bool _isSeeking = false;

  /// The most recent seek position received while a seek was in progress.
  /// Processed as a trailing seek once the current seek completes.
  Duration? _pendingSeekPosition;

  /// The play time of [_pendingSeekPosition], applied once that seek lands.
  Duration? _pendingSeekPlayTime;

  /// Monotonically increasing seek generation. Bumped on every composition
  /// swap so in-flight seeks from the previous composition are discarded.
  int _seekEpoch = 0;

  /// Editor-timeline position the play time is currently pinned to by a scrub
  /// seek or a composition swap. While set (and playback is paused) any player
  /// position report that deviates from it is dropped — the short-lived
  /// position 0 the native player emits while loading a freshly rendered
  /// transition seam file in [_swapComposition] (which can arrive hundreds of
  /// ms after the swap completes), and out-of-order reports from a superseded
  /// scrub seek. Without it such a report drives the play time and snaps the
  /// timeline playhead back to position 0 (or a previously scrubbed spot).
  ///
  /// The pin is intentionally *not* released on the first converged report —
  /// that report arrives well before the delayed reset report, so clearing
  /// early would let the reset report through. It is released only when
  /// playback resumes (it then owns the play time) or when a new scrub / swap
  /// re-pins it (see [VideoEditorCanvas.shouldAcceptPlayerReport]).
  Duration? _pendingSeekTarget;

  /// Cached documents directory path — resolved once in [initState].
  late final Future<String> _documentsPath;

  bool _isTrimmingLayer = false;
  bool _isTrimmingClip = false;
  bool _isDraggingLayer = false;

  /// One-shot guard set by the reverse-success [BlocListener] before it
  /// imperatively rebuilds the player with the reversed clip list. The next
  /// [ClipEditorState] clip-snapshot diff would otherwise re-trigger the
  /// generic clip-sync path and overwrite the just-applied reversed source.
  /// Consumed (cleared) by the clip-snapshot listener on its next pass.
  bool _skipNextClipSnapshotSync = false;

  /// Set while stepping the editor history past an orphan-only undo/redo state
  /// (see [VideoEditorCanvas.resolveClipSnapshotSync]). Permits reversing the
  /// step direction exactly once at a history boundary so the search can't
  /// ping-pong forever when every neighbour is also orphaned. Cleared once a
  /// state with resolvable media (or a genuinely clip-less entry) is reached.
  bool _orphanStepDidReverse = false;

  /// Guards against duplicate [ProImageEditorState.addHistory] calls when both
  /// [ClipEditorState.clipsVolumeRevision] and
  /// [TimelineOverlayState.audioTracksRevision] change in the same frame
  /// (e.g. mute-all toggle). When both revision counters fire, only one
  /// combined undo point is written instead of two separate ones.
  bool _isVolumeSavePending = false;

  /// Most recent live-preview seek target captured while a layer trim
  /// handle is being dragged. Used at gesture end to sync the
  /// VideoEditorMainBloc's currentPosition (and thus the UI timeline
  /// scrubber) to the release point in a single dispatch — doing it
  /// inside the seek loop would let the scrubber jump mid-drag.
  Duration? _lastLayerTrimPosition;

  /// Same as [_lastLayerTrimPosition] but for layer item drag
  /// (move-along-timeline) gestures. Captures the dragged item's
  /// startTime during the drag and is dispatched once on release.
  Duration? _lastLayerDragPosition;

  /// Most recent in-progress clip trim. Captured while the gesture is
  /// active so that, once it ends and the multi-clip composite is
  /// restored, we can seek to the composite-timeline position that
  /// matches where the user released the trim handle.
  String? _lastTrimClipId;
  Duration? _lastTrimPositionInClip;

  bool get _isPlayerInitialized => _videoPlayer?.isInitialized == true;

  void _runDetached(Future<void> operation, String description) {
    runDetached(
      operation,
      description,
      logName: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
  }

  @override
  void initState() {
    super.initState();
    // The screen already asks background feeds to release their players.
    // Drop the feed and camera's idle decoded images before loading our own.
    clearDecodedImageCache();
    WidgetsBinding.instance.addObserver(this);
    _hostForegroundSubscription = DivineVideoPlayerController
        .hostForegroundChanges
        .listen((focused) {
          if (!focused && mounted && _usesStopMotionClock) {
            _stopMotionClock.pause();
          }
        });
    Log.info(
      '🎬 Canvas initialized',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
    _initializeController();
    _documentsPath = getDocumentsPath();

    // Initialize the player with the current clips.
    if (_clipPaths.isNotEmpty) {
      _runDetached(
        _initializePlayer(ref.read(clipManagerProvider).clips),
        'initialize video player',
      );
    }

    // A stop-motion composition never runs _initializePlayer (no mp4), so its
    // audio engine needs its own initial sync for sounds restored from a
    // draft. Post-frame: _isStopMotionComposition reads providers/blocs.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_usesStopMotionClock) return;
      _runDetached(_syncAudioTracks(), 'sync restored audio tracks');
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = VideoEditorScope.of(context);
    _playTimeNotifier = scope.playTimeNotifier;
    _playheadAdvancingNotifier = scope.playheadAdvancingNotifier;
    _readyTrace = scope.readyTrace;
    final liveVolume = scope.liveVolumeNotifier;
    if (!identical(liveVolume, _liveVolumeNotifier)) {
      _liveVolumeNotifier?.removeListener(_onLiveVolumeChanged);
      _liveVolumeNotifier = liveVolume?..addListener(_onLiveVolumeChanged);
    }
    final previewDecoders = scope.previewDecoders;
    if (!identical(previewDecoders, _previewDecoders)) {
      _previewDecoders?.detach();
      _previewDecoders = previewDecoders
        ?..attach(onRelease: _lendDecoders, onReopen: _takeDecodersBack);
    }
    final liveEqualizer = scope.liveEqualizerNotifier;
    if (!identical(liveEqualizer, _liveEqualizerNotifier)) {
      _liveEqualizerNotifier?.removeListener(_onLiveEqualizerChanged);
      _liveEqualizerNotifier = liveEqualizer
        ?..addListener(_onLiveEqualizerChanged);
    }
  }

  /// The equalizer being changed in the equalizer sheet; see
  /// [_onLiveEqualizerChanged].
  ValueNotifier<LiveEqualizer?>? _liveEqualizerNotifier;

  /// The newest changed equalizer not yet handed to the player.
  LiveEqualizer? _queuedLiveEqualizer;

  bool _isApplyingLiveEqualizer = false;

  /// Plays an equalizer while it is still being changed, without reloading
  /// the clips or tracks: the editor only takes it on confirm, which reloads
  /// them as usual.
  ///
  /// A slider moves faster than the player answers, so a call waits for the
  /// one before it and only the newest equalizer is sent.
  void _onLiveEqualizerChanged() {
    final live = _liveEqualizerNotifier?.value;
    if (live == null) return;
    _queuedLiveEqualizer = live;
    if (_isApplyingLiveEqualizer) return;
    _runDetached(_drainLiveEqualizer(), 'apply live equalizer');
  }

  Future<void> _drainLiveEqualizer() async {
    _isApplyingLiveEqualizer = true;
    try {
      for (
        var live = _queuedLiveEqualizer;
        live != null;
        live = _queuedLiveEqualizer
      ) {
        _queuedLiveEqualizer = null;
        await _applyLiveEqualizer(live);
      }
    } finally {
      _isApplyingLiveEqualizer = false;
    }
  }

  Future<void> _applyLiveEqualizer(LiveEqualizer live) async {
    final player = _videoPlayer;
    if (player == null || !_isPlayerInitialized || _usesStopMotionClock) {
      return;
    }
    final equalizer = live.settings.toPlayerEqualizer();
    if (live.clipId case final clipId?) {
      final equalizers = _composition.clipEqualizersWith(clipId, equalizer);
      if (equalizers != null) await player.setClipEqualizers(equalizers);
      return;
    }
    final index = _loadedAudioTrackIds.indexOf(live.trackId!);
    if (index >= 0) await player.setAudioTrackEqualizer(index, equalizer);
  }

  /// The volume being dragged in the timeline; see [_onLiveVolumeChanged].
  ValueNotifier<LiveVolume?>? _liveVolumeNotifier;

  /// The newest dragged volume not yet handed to the player.
  LiveVolume? _queuedLiveVolume;

  bool _isApplyingLiveVolume = false;

  /// The track ids of the last [_syncAudioTracks], in the player's order.
  List<String> _loadedAudioTrackIds = const [];

  /// Plays a volume while it is still dragged, without reloading the clips or
  /// tracks: the editor only takes it on release, which reloads them as usual.
  ///
  /// A drag moves faster than the player answers, so a call waits for the
  /// one before it and only the newest volume is sent.
  void _onLiveVolumeChanged() {
    final live = _liveVolumeNotifier?.value;
    // A detached clip plays on its own player, which its layer drives.
    if (live == null || live.layerId != null) return;
    _queuedLiveVolume = live;
    if (_isApplyingLiveVolume) return;
    _runDetached(_drainLiveVolume(), 'apply live volume');
  }

  Future<void> _drainLiveVolume() async {
    _isApplyingLiveVolume = true;
    try {
      for (
        var live = _queuedLiveVolume;
        live != null;
        live = _queuedLiveVolume
      ) {
        _queuedLiveVolume = null;
        await _applyLiveVolume(live);
      }
    } finally {
      _isApplyingLiveVolume = false;
    }
  }

  Future<void> _applyLiveVolume(LiveVolume live) async {
    final player = _videoPlayer;
    if (player == null || !_isPlayerInitialized || _usesStopMotionClock) {
      return;
    }
    if (live.clipId case final clipId?) {
      final volumes = _composition.clipVolumesWith(clipId, live.volume);
      if (volumes != null) await player.setClipVolumes(volumes);
      return;
    }
    // A voice-over preview plays every track muted.
    if (_isVoiceOverPreview) return;
    final index = _loadedAudioTrackIds.indexOf(live.trackId!);
    if (index >= 0) await player.setAudioTrackVolume(index, live.volume);
  }

  /// The composition the preview player plays (rendered seams and speed
  /// bodies spliced in) plus the player↔editor position mapping.
  late final _composition = PreviewComposition(
    // Preview-only trims live in the clip bloc until Keep commits history.
    readClips: () => context.read<ClipEditorBloc>().state.clips,
    runDetached: _runDetached,
    onSeamRendered: _resyncPlayerClips,
    onSpeedClipRendered: _resyncSpeedClipsWhenIdle,
    stopMotionStandIn: (clip) => _stopMotionPreviews.standInFor(clip),
  );

  /// Detached clips play a ramped clip from the same speed body as the
  /// timeline, rendered by this composition.
  late final _detachedSpeedBodies = DetachedClipSpeedBodies(
    (clip) async => (await _composition.speedRenders.render(clip))?.path,
  );

  /// Set when a finished speed render's composition swap was deferred because
  /// the player was playing; applied on the next pause (see
  /// [_onPlayerStateChanged]). A `setClips` reload mid-playback is inherently
  /// disruptive (Android setMediaItems + prepare, iOS AVQueuePlayer reload) and
  /// restarts the current clip instead of advancing, so the swap must wait for
  /// an idle player.
  bool _speedResyncPendingWhilePlaying = false;

  /// The clips a clip-sync reload replaces, captured where the listener still
  /// sees them (its `listenWhen`), so a speed change can remap the playhead.
  List<DivineVideoClip>? _clipsBeforeSync;

  /// Where the clip-sync reload moved the playhead for a clip-speed change,
  /// kept for the speed listener that reloads the same edit right after. That
  /// listener may still read the pre-remap position from the bloc, and must
  /// not remap a position that already was.
  ({Duration from, Duration to})? _speedRemap;

  /// Remaps the playhead for a clip-speed change in [clips] and records it in
  /// [_speedRemap]. Returns `null` when no speed changed or the playhead stays.
  Duration? _remapPlayheadForSpeedChange(
    List<DivineVideoClip> clips,
    Duration position,
  ) {
    final previous = _clipsBeforeSync;
    _clipsBeforeSync = null;
    if (previous == null) return null;
    final remapped = VideoEditorCanvas.playheadAfterClipSpeedChange(
      previous: previous,
      current: clips,
      position: position,
    );
    if (remapped == position) return null;
    Log.info(
      '🎬 Clip speed changed: playhead '
      '${position.inMilliseconds}ms → ${remapped.inMilliseconds}ms',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
    _speedRemap = (from: position, to: remapped);
    return remapped;
  }

  /// Returns [position] with a pending [_speedRemap] applied, consuming it.
  Duration _takeSpeedRemap(Duration position) {
    final remap = _speedRemap;
    _speedRemap = null;
    return remap != null && remap.from == position ? remap.to : position;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_hostForegroundSubscription.cancel());
    Log.info(
      '🎬 Canvas disposed',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
    InterruptedRenderMonitor.noteEditorPhase('editorClosed');
    _settleLayerCaptureTracking();
    _playheadInterpolator.dispose();
    _stopMotionClock.dispose();
    final stopMotionAudio = _stopMotionAudio;
    if (stopMotionAudio != null) {
      _runDetached(stopMotionAudio.dispose(), 'dispose stop-motion audio');
    }
    _stopMotionAudio = null;
    final playerSubscription = _videoPlayerSubscription;
    if (playerSubscription != null) {
      _runDetached(playerSubscription.cancel(), 'cancel player subscription');
    }
    final player = _videoPlayer;
    if (player != null) {
      _runDetached(player.dispose(), 'dispose video player');
    }
    // Null it so a release/init still awaiting bails instead of double-disposing
    // or writing to the disposed notifier below.
    _videoPlayer = null;
    _previewDecoders?.detach();
    _liveVolumeNotifier?.removeListener(_onLiveVolumeChanged);
    _liveEqualizerNotifier?.removeListener(_onLiveEqualizerChanged);
    _isPlayerReadyNotifier.dispose();
    _composition.dispose();
    _stopMotionPreviews.dispose();
    _showsNativeStopMotion.dispose();
    _awaitsStopMotionVideo.dispose();
    _soundRampRenders.clear();
    super.dispose();
  }

  /// The file [sound]'s window is baked into along its speed ramp, or `null`
  /// without a ramp or until the file is rendered; the audio resyncs onto it
  /// once it lands. Meanwhile the sound plays at the ramp's average speed.
  String? _rampedSoundFile(AudioEvent sound) {
    if (sound.speedRamp == null) return null;
    final rendered = _soundRampRenders.cached(sound);
    if (rendered != null) return rendered;
    final render = _soundRampRenders.render(sound);
    if (_pendingSoundRampRenders.add(render)) {
      _runDetached(_resyncAudioOnto(render), 'render ramped sound');
    }
    return null;
  }

  Future<void> _resyncAudioOnto(Future<String?> render) async {
    try {
      if (await render == null || !mounted) return;
      await _syncAudioTracks();
    } finally {
      _pendingSoundRampRenders.remove(render);
    }
  }

  /// Swaps the composition onto a finished speed render — but only while the
  /// player is idle. A `setClips` reload mid-playback restarts the current clip
  /// instead of advancing to the next, so if playback is running the swap is
  /// deferred to the next pause ([_onPlayerStateChanged]); the preview keeps
  /// playing the live-retimed clip until then.
  void _resyncSpeedClipsWhenIdle() {
    if (_videoPlayer?.state.isPlaying ?? false) {
      _speedResyncPendingWhilePlaying = true;
      return;
    }
    _resyncPlayerClips();
  }

  /// Reloads the player with the current clips, splicing in rendered seams,
  /// preserving the current playback position.
  void _resyncPlayerClips() {
    if (!_isPlayerInitialized) return;
    final clips = context.read<ClipEditorBloc>().state.clips;
    if (clips.isEmpty) return;
    final currentPosition = context
        .read<VideoEditorMainBloc>()
        .state
        .currentPosition;
    _runDetached(
      _swapComposition(clips, timelineStartPosition: currentPosition),
      'resync player clips',
    );
  }

  /// Reloads the player composition while suppressing the stale position
  /// reports the outgoing composition emits mid-swap. Without this guard those
  /// reports — positions in the *old* composite — get mapped through the *new*
  /// seam timeline and yank the playhead to a wrong spot (e.g. 3s jumps to 5s
  /// right after a transition seam finishes rendering).
  ///
  /// Mirrors the reverse / trim-release swap guard: bumps [_seekEpoch] to
  /// discard in-flight seeks from the previous composition, holds [_isSeeking]
  /// across the reload so [_onPlayerStateChanged] skips emission, then pins
  /// [_lastReportedPosition] to the restored position before releasing
  /// ownership (only if no newer swap took over).
  ///
  /// [_isSeeking] only covers reports emitted *during* the reload. Loading the
  /// freshly rendered seam file makes the native player emit a reset report
  /// (position 0) hundreds of ms *after* the reload completes; pinning
  /// [_pendingSeekTarget] keeps that delayed report from snapping the playhead
  /// back to the start while playback stays paused.
  Future<void> _swapComposition(
    List<DivineVideoClip> clips, {
    required Duration timelineStartPosition,
  }) async {
    _seekEpoch++;
    _pendingSeekPosition = null;
    _pendingSeekPlayTime = null;
    _isSeeking = true;
    final ownerEpoch = _seekEpoch;
    try {
      final loaded = await _setClipsSafely(_videoPlayer, [
        ..._composition.buildPlayerClips(clips),
      ], startPosition: _composition.timelineToPlayer(timelineStartPosition));
      if (!loaded) return;
      // Only pin the restored position if no newer swap took over during the
      // await — matching the epoch-guarded [_isSeeking] release below. Without
      // this a stale swap would write its old composite position over the one a
      // newer swap (e.g. a trim-start) already set.
      if (!mounted || _seekEpoch != ownerEpoch) return;
      // A seek requested during the reload is newer than the restored
      // position; [_onSeekRequested] queued it with its play time.
      if (_pendingSeekPosition != null) {
        while (_pendingSeekPosition != null &&
            mounted &&
            _seekEpoch == ownerEpoch) {
          final pending = _pendingSeekPosition!;
          final pendingPlayTime = _pendingSeekPlayTime ?? pending;
          _pendingSeekPosition = null;
          _pendingSeekPlayTime = null;
          await _videoPlayer?.seekTo(_composition.timelineToPlayer(pending));
          if (!mounted || _seekEpoch != ownerEpoch) return;
          _setLayerPlayTime(pendingPlayTime);
        }
        return;
      }
      _lastReportedPosition = timelineStartPosition;
      _pendingSeekTarget = timelineStartPosition;
      _setLayerPlayTime(timelineStartPosition);
    } finally {
      if (_seekEpoch == ownerEpoch) _isSeeking = false;
    }
  }

  /// Extracts playable file paths from the current clip state.
  List<String> get _clipPaths => ref
      .read(clipManagerProvider)
      .clips
      .map((c) => c.video?.file?.path)
      .whereType<String>()
      .toList();

  void _setPlayerReady(bool isReady, {bool hasLoadFailed = false}) {
    if (!mounted) return;
    _hasClipLoadFailed = hasLoadFailed;
    _isPlayerReadyNotifier.value = isReady;
    context.read<VideoEditorMainBloc>().add(
      VideoEditorPlayerReady(isReady: isReady, hasLoadFailed: hasLoadFailed),
    );
  }

  /// Marks the player unusable and claims the clip-load generation this reload
  /// owns.
  ///
  /// The native side answers a superseded `setClips` with `CANCELLED`, which
  /// [DivineVideoPlayerController.setClips] resolves as success — so without a
  /// generation the *older* load reports ready while the newer one is still
  /// buffering, re-opening the exact window this gating closes.
  int _beginClipLoad() {
    _setPlayerReady(false);
    return ++_clipLoadGeneration;
  }

  /// Publishes the outcome of the clip load that claimed [generation], unless a
  /// newer load has superseded it.
  void _endClipLoad(int generation, {required bool isReady}) {
    if (!VideoEditorCanvas.shouldPublishClipLoad(
      generation: generation,
      currentGeneration: _clipLoadGeneration,
    )) {
      return;
    }
    _setPlayerReady(isReady, hasLoadFailed: !isReady);
    _reportClipLoad(isReady: isReady);
    final plays = isReady && _playsAfterClipLoad;
    _playsAfterClipLoad = false;
    if (plays) _playReloadedClips();
  }

  /// Tells the editor's readiness trace how a clip load ended, until that
  /// trace has ended.
  ///
  /// The preview is usable once the load succeeded and the player has shown
  /// its first frame; until then the poster covers it.
  void _reportClipLoad({required bool isReady}) {
    final trace = _readyTrace;
    if (!mounted || trace == null || !trace.isPending) return;
    if (!isReady) {
      trace.failed();
      return;
    }
    trace.previewLoaded();
    final player = _videoPlayer;
    if (player == null) return;
    _runDetached(
      _reportFirstFrame(trace, player),
      'report the preview first frame',
    );
  }

  Future<void> _reportFirstFrame(
    EditorReadyTrace trace,
    DivineVideoPlayerController player,
  ) async {
    final rendered = await player.firstFrameRendered;
    if (!rendered || !mounted || !identical(_videoPlayer, player)) return;
    trace.previewFirstFrame();
  }

  bool _canUseVideoPlayerForUserAction(String action) {
    if (!_isPlayerReadyNotifier.value) {
      Log.debug(
        'Ignoring $action: player is not ready',
        name: 'VideoEditorCanvas',
        category: LogCategory.video,
      );
      return false;
    }
    if (!_isPlayerInitialized) {
      Log.debug(
        'Ignoring $action: player is not initialized',
        name: 'VideoEditorCanvas',
        category: LogCategory.video,
      );
      return false;
    }
    return true;
  }

  bool get _mayStartPlayback =>
      ref.read(playbackEligibleProvider) &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isDetached = state == AppLifecycleState.detached;
    _stopMotionPreviews.setDetached(detached: isDetached);
    if (isDetached) _wasDetached = true;
    if (state == AppLifecycleState.resumed && _wasDetached) {
      _wasDetached = false;
      // Assembles again what the detach cancelled. With every video there, a
      // player that failed to load them would only be tried again.
      if (!_stopMotionPreviews.hasStandIns(
        ref.read(clipManagerProvider).clips,
      )) {
        _syncStopMotionPlayback(hasFrameEffects: _stopMotionNeedsNativePlayer);
      }
    }
    if (!_usesStopMotionClock) return;
    if (state == AppLifecycleState.resumed) {
      if (_stopMotionInterrupted) {
        _runDetached(
          _resumeInterruptedStopMotion(),
          'resume interrupted stop-motion preview',
        );
      }
    } else if (_stopMotionClock.isPlaying) {
      // Inactive, hidden and paused can arrive in sequence. Only the first
      // pause owns a resume, and only if the preview was actually playing.
      _stopMotionClock.pause();
      _stopMotionInterrupted = true;
    }
  }

  Future<void> _resumeInterruptedStopMotion() async {
    // An iOS build can be running on a Mac. The frames-only editor has no
    // native player to distinguish those hosts for us.
    final explicit = await ref.read(explicitPlaybackRequiredProvider.future);
    if (!mounted || !_stopMotionInterrupted || !_mayStartPlayback) return;
    _stopMotionInterrupted = false;
    if (explicit || !_usesStopMotionClock) return;
    final editor = context.read<VideoEditorMainBloc>().state;
    if (!editor.isExternalPauseRequested) {
      _stopMotionClock.play(from: editor.currentPosition);
    }
  }

  /// Handles playback restart requests from BLoC.
  void _onPlaybackRestartRequested() {
    if (!_mayStartPlayback) return;
    if (_usesStopMotionClock) {
      _stopMotionClock.play(from: Duration.zero);
      return;
    }
    if (!_canUseVideoPlayerForUserAction('playback restart')) return;

    // Stop the interpolator on the user action so it can't advance the play
    // time from the stale anchor before the next native report re-anchors it;
    // the report with isPlaying == true restarts it.
    _playheadInterpolator.stop();
    // Restart jumps to the start, so re-pin the play time to zero: a stale
    // pre-restart report is rejected while the player seeks, and a position-0
    // report (the restart target) is accepted. _onPlayerStateChanged releases
    // the pin once playback is actually reported.
    _pendingSeekTarget = Duration.zero;
    _runDetached(_restartPlayback(), 'restart playback');
  }

  Future<void> _restartPlayback() async {
    final player = _videoPlayer;
    if (player == null) return;
    await player.seekTo(Duration.zero);
    if (!identical(_videoPlayer, player)) return;
    await player.play();
  }

  /// Forgets what the press was on once pro_image_editor has reported the tap,
  /// which it does after the next frame too.
  void _onPressEnded(PointerEvent _) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isPressOnLayer = false;
    });
  }

  /// Handles playback toggle requests from BLoC.
  void _onPlaybackToggleRequested() {
    if (!_mayStartPlayback) return;
    if (_usesStopMotionClock) {
      _toggleStopMotionPlayback();
      return;
    }
    if (_hasPlayerFailed) {
      _runDetached(_reloadFailedPlayerAndPlay(), 'reload the failed player');
      return;
    }
    if (!_canUseVideoPlayerForUserAction('playback toggle')) return;

    final isPlaying = _videoPlayer?.state.isPlaying ?? false;
    if (isPlaying) {
      // Stop the interpolator on pause so it doesn't keep advancing the play
      // time for up to one report interval before the next report stops it.
      _playheadInterpolator.stop();
      final player = _videoPlayer;
      if (player != null) {
        _runDetached(player.pause(), 'pause playback');
      }
    } else {
      // Keep any scrub / swap pin until the player actually reports isPlaying
      // (released in _onPlayerStateChanged). Clearing it here, before the first
      // isPlaying report, would reopen the window where a delayed reset report
      // (seekTarget == null) is accepted and snaps the playhead to the start.
      final player = _videoPlayer;
      if (player != null) {
        _runDetached(player.play(), 'resume playback');
      }
    }
  }

  /// Whether the player cannot play until its clips are loaded again: it broke
  /// down after loading them, or could not load them at all.
  ///
  /// A load in progress is neither, even while the player still reports the
  /// error that load is about to clear.
  bool get _hasPlayerFailed =>
      _hasClipLoadFailed ||
      (_isPlayerReadyNotifier.value && (_videoPlayer?.state.hasError ?? false));

  /// Loads the clips into the failed player again where the playhead stands,
  /// and plays.
  ///
  /// `play()` alone does nothing on a player in its error state, so without
  /// this Play stayed dead until an edit happened to reload the clips (#12709).
  ///
  /// The player itself is kept, as an edit keeps it: an edit made during this
  /// reload still finds a player to go to, and the preview keeps its texture.
  Future<void> _reloadFailedPlayerAndPlay() async {
    final clips = context.read<ClipEditorBloc>().state.clips;
    if (clips.isEmpty) return;
    final player = _videoPlayer;
    // A scrub on the failed player moved the playhead, but no report took its
    // position to the bloc.
    final position =
        _pendingSeekTarget ??
        context.read<VideoEditorMainBloc>().state.currentPosition;
    Log.info(
      'Play found a failed player (${player?.state.errorCode}): '
      'reloading its clips',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );

    // A seek the failed player never answered must not hold the reloaded one.
    _seekEpoch++;
    _pendingSeekPosition = null;
    _pendingSeekPlayTime = null;
    _isSeeking = false;
    _pendingSeekTarget = position;
    // From here on the player counts as loading rather than failed, so a
    // second quick tap on Play is ignored.
    final generation = _beginClipLoad();
    _playsAfterClipLoad = true;

    if (player == null || !player.isInitialized) {
      // The native player was never created, so there is none to load into.
      await _initializePlayer(clips, startPosition: position);
      return;
    }

    _isSeeking = true;
    final ownerEpoch = _seekEpoch;
    var holdsSeek = true;
    void releaseSeek() {
      if (!holdsSeek) return;
      holdsSeek = false;
      if (_seekEpoch == ownerEpoch) _isSeeking = false;
    }

    try {
      late final bool loaded;
      try {
        loaded = await _setClipsSafely(player, [
          ..._composition.buildPlayerClips(clips),
        ], startPosition: _composition.timelineToPlayer(position));
      } catch (_) {
        _endClipLoad(generation, isReady: false);
        rethrow;
      }
      if (!mounted || !identical(_videoPlayer, player)) return;
      if (loaded &&
          _videoPlayerSubscription == null &&
          VideoEditorCanvas.shouldPublishClipLoad(
            generation: generation,
            currentGeneration: _clipLoadGeneration,
          )) {
        // Its first load failed, which ended the setup there.
        await _finishPlayerSetup(
          player,
          clips,
          generation: generation,
          onBeforeReady: releaseSeek,
        );
      } else {
        releaseSeek();
        _endClipLoad(generation, isReady: loaded);
      }
    } finally {
      releaseSeek();
    }
  }

  /// Plays what [_reloadFailedPlayerAndPlay] asked for, unless something paused
  /// the editor while the clips were loading.
  void _playReloadedClips() {
    if (!mounted || !_mayStartPlayback) return;
    if (context.read<VideoEditorMainBloc>().state.isExternalPauseRequested) {
      return;
    }
    final player = _videoPlayer;
    if (player != null) _runDetached(player.play(), 'play reloaded clips');
  }

  /// Handles external pause requests from BLoC.
  void _onExternalPauseChanged({required bool isPaused}) {
    if (!isPaused && !_mayStartPlayback) return;
    if (_usesStopMotionClock) {
      if (isPaused) {
        _stopMotionClock.pause();
      } else {
        // A seek asked for just before this has moved the play time, but its
        // position is still on the way to the bloc.
        _stopMotionClock.play(
          from:
              _playTimeNotifier?.value ??
              context.read<VideoEditorMainBloc>().state.currentPosition,
        );
      }
      return;
    }
    if (!_canUseVideoPlayerForUserAction('external pause change')) return;

    if (isPaused) {
      // Stop the interpolator on pause so it doesn't keep advancing the play
      // time for up to one report interval before the next report stops it.
      _playheadInterpolator.stop();
      final player = _videoPlayer;
      if (player != null) {
        _runDetached(player.pause(), 'pause playback externally');
      }
    } else {
      // Keep any scrub / swap pin until the player reports isPlaying; see
      // _onPlaybackToggleRequested for why clearing it here would reopen the
      // delayed-reset-report window.
      final player = _videoPlayer;
      if (player != null) {
        _runDetached(player.play(), 'resume playback externally');
      }
    }
  }

  /// Whether the voice-over recorder is open over the editor.
  bool get _isVoiceOverPreview =>
      context.read<VideoEditorMainBloc>().state.isVoiceOverPreview;

  /// The volume a timeline sound plays at in the preview: its own, or silence
  /// while the voice-over recorder is open.
  ///
  /// Takes [isVoiceOverPreview] rather than reading it from the bloc, so a
  /// caller that awaits mid-loop cannot read a disposed context.
  double _previewVolume(double volume, {required bool isVoiceOverPreview}) =>
      isVoiceOverPreview ? 0 : volume;

  /// Silences the preview while the voice-over recorder is open and restores
  /// it afterwards.
  ///
  /// The recorder plays the preview beneath its translucent route so the take
  /// can be timed against the picture; anything the editor played out of the
  /// speaker would be captured straight back by the microphone. Clip audio is
  /// muted on the player itself, and the overlay tracks are re-synced at zero
  /// volume — a stop-motion composition carries its sounds on the widget-driven
  /// engine, which the same re-sync covers.
  void _onVoiceOverPreviewChanged({required bool isActive}) {
    if (!_usesStopMotionClock) {
      final player = _videoPlayer;
      if (player != null) {
        _runDetached(
          player.setVolume(isActive ? 0 : 1),
          'update voice-over preview volume',
        );
      }
    }
    _runDetached(_syncAudioTracks(), 'sync voice-over preview audio');
  }

  // -- Frames-only stop-motion playhead --------------------------------------

  /// Whether the current composition is a frames-only stop-motion clip. Such a
  /// clip has no mp4, so [_clipPaths] is empty and the native [_videoPlayer] is
  /// never created — playback is driven by [_stopMotionClock] against the bloc
  /// instead.
  bool get _isStopMotionComposition =>
      isStopMotionComposition(ref.read(clipManagerProvider).clips);

  /// Whether playback runs on [_stopMotionClock]: a frames-only stop-motion
  /// composition, unless it plays on the native player for an effect only
  /// that player draws (see [_syncStopMotionPlayback]).
  bool get _usesStopMotionClock =>
      _isStopMotionComposition && !_playsStopMotionNatively;

  /// Wall-clock length of the stop-motion loop (sum of clip playback
  /// durations), read from the [ClipEditorBloc] the timeline also scales to.
  Duration get _stopMotionTotalDuration =>
      context.read<ClipEditorBloc>().state.totalDuration;

  void _toggleStopMotionPlayback() {
    if (!_mayStartPlayback) return;
    if (context.read<VideoEditorMainBloc>().state.isPlaying) {
      _stopMotionClock.pause();
    } else {
      _stopMotionClock.play(
        from: context.read<VideoEditorMainBloc>().state.currentPosition,
      );
    }
  }

  void _syncStopMotionAudioTo(
    Duration position, {
    required bool isPlaying,
    required bool isSeek,
  }) {
    final audio = _stopMotionAudio;
    if (audio == null) return;
    _runDetached(
      audio.syncTo(position, isPlaying: isPlaying, isSeek: isSeek),
      'sync stop-motion audio',
    );
  }

  void _pauseStopMotionAudio() {
    final audio = _stopMotionAudio;
    if (audio != null) {
      _runDetached(audio.pauseAll(), 'pause stop-motion audio');
    }
  }

  /// Mirrors the stop-motion clock into the bloc. A pause of an already-paused
  /// clock (external pause, empty loop on tick) emits nothing.
  void _onStopMotionPlayingChanged(bool isPlaying) {
    // A subsequent play or pause supersedes an outstanding lifecycle resume.
    _stopMotionInterrupted = false;
    final bloc = context.read<VideoEditorMainBloc>();
    if (!isPlaying && !bloc.state.isPlaying) return;
    bloc.add(VideoEditorPlaybackChanged(isPlaying: isPlaying));
  }

  // -- Stop-motion on the native player ---------------------------------------

  /// Moves a frames-only stop-motion composition onto the native player while
  /// [hasFrameEffects].
  ///
  /// Divine's own effects and the Adjust editor's highlights, shadows,
  /// vibrance and sharpening are drawn only by the native player, so on
  /// [_stopMotionClock] the preview never showed them; only the export did.
  /// The native player plays the stills from videos [_stopMotionPreviews]
  /// assembles in the background, and the switch waits for them behind a
  /// spinner unless [showsWait] is off. Once there, the composition stays
  /// until its stills change, even with the effects removed, so picking
  /// through effects does not rebuild the player on every tap.
  void _syncStopMotionPlayback({
    required bool hasFrameEffects,
    bool showsWait = true,
  }) {
    _stopMotionNeedsNativePlayer = hasFrameEffects;
    final clips = ref.read(clipManagerProvider).clips;
    if (!hasFrameEffects ||
        _playsStopMotionNatively ||
        !isStopMotionComposition(clips)) {
      if (!_playsStopMotionNatively) _awaitsStopMotionVideo.value = false;
      return;
    }
    // Before the check below: it also cancels an assembly of stills the
    // composition has left, which would replace the video about to play.
    _stopMotionPreviews.ensureRendered(clips);
    if (_stopMotionPreviews.hasStandIns(clips)) {
      _runDetached(
        _enterNativeStopMotionPlayback(),
        'play stop-motion on the native player',
      );
      return;
    }
    if (_stopMotionPreviews.pendingRenders.value == 0 ||
        _stopMotionPreviews.hasFailed(clips)) {
      // Without one of the videos the native player cannot take over.
      _awaitsStopMotionVideo.value = false;
    } else if (showsWait) {
      _awaitsStopMotionVideo.value = true;
    }
  }

  /// Switches to the native player once the videos a picked effect waits for
  /// are assembled; a failed assembly leaves the preview on the stills.
  void _onStopMotionPreviewSettled({required bool rendered}) {
    if (!mounted) return;
    if (!rendered) {
      _awaitsStopMotionVideo.value = false;
      Log.warning(
        'Stop-motion preview video failed; effects show only in the export',
        name: 'VideoEditorCanvas',
        category: LogCategory.video,
      );
      return;
    }
    _syncStopMotionPlayback(hasFrameEffects: _stopMotionNeedsNativePlayer);
  }

  /// Plays the stop-motion composition on a native player from its assembled
  /// videos, where [_stopMotionClock] left off, and shows that player's
  /// picture once its first frame is in.
  Future<void> _enterNativeStopMotionPlayback() async {
    if (_playsStopMotionNatively ||
        _isMetadataRouteActive ||
        _decoderLoan != null) {
      _awaitsStopMotionVideo.value = false;
      return;
    }
    final bloc = context.read<VideoEditorMainBloc>();
    final wasPlaying = bloc.state.isPlaying;
    final position = bloc.state.currentPosition;
    _playsStopMotionNatively = true;
    try {
      _stopMotionClock.pause();
      // The native player carries the sounds now; a stop-motion sync still in
      // flight must not bring the stop-motion engine back.
      _audioSyncGeneration++;
      final stopMotionAudio = _stopMotionAudio;
      _stopMotionAudio = null;
      await stopMotionAudio?.dispose();
      if (!mounted || !_playsStopMotionNatively) return;
      Log.info(
        '🎞️ Stop-motion moves to the native player for its effects',
        name: 'VideoEditorCanvas',
        category: LogCategory.video,
      );
      try {
        await _initializePlayer(
          ref.read(clipManagerProvider).clips,
          startPosition: position,
        );
      } catch (_) {
        // No player to play on: back to the stills, as when the videos do
        // not load below, rather than left on neither clock.
        if (mounted) await _leaveNativeStopMotionPlayback();
        rethrow;
      }
    } finally {
      // The stills stay on screen until the player's first frame, so nothing
      // is left to wait for.
      if (mounted) _awaitsStopMotionVideo.value = false;
    }
    final player = _videoPlayer;
    if (!mounted || !_playsStopMotionNatively || player == null) return;
    if (!_isPlayerReadyNotifier.value) {
      // The videos would not load: back to the stills, without the effects.
      await _leaveNativeStopMotionPlayback();
      return;
    }
    if (wasPlaying) await player.play();
    if (!await player.firstFrameRendered) return;
    if (!mounted || !identical(_videoPlayer, player)) return;
    _showsNativeStopMotion.value = true;
  }

  /// Returns the stop-motion composition to [_stopMotionClock] and its audio
  /// engine, where the native player left off.
  Future<void> _leaveNativeStopMotionPlayback() async {
    if (!_playsStopMotionNatively) return;
    final bloc = context.read<VideoEditorMainBloc>();
    final wasPlaying = bloc.state.isPlaying;
    final position = bloc.state.currentPosition;
    _playsStopMotionNatively = false;
    _showsNativeStopMotion.value = false;
    await _releasePlayer();
    if (!mounted || _playsStopMotionNatively) return;
    _stopMotionClock.seek(position);
    await _syncStopMotionAudio();
    if (!mounted || _playsStopMotionNatively) return;
    if (wasPlaying && _mayStartPlayback) _stopMotionClock.play(from: position);
  }

  /// Follows a change to the stills of the stop-motion composition: the
  /// native player's videos no longer show them, so the composition goes
  /// back to [_stopMotionClock] until new ones are assembled, which happens
  /// at once while an effect needs them.
  void _onStopMotionFramesChanged() {
    final clips = ref.read(clipManagerProvider).clips;
    final isStopMotion = isStopMotionComposition(clips);
    if (_playsStopMotionNatively && !isStopMotion) {
      // Footage joined the stills: the player is the composition's own now,
      // which the clip-path listener reloads.
      _playsStopMotionNatively = false;
      _showsNativeStopMotion.value = false;
      return;
    }
    if (_playsStopMotionNatively && !_stopMotionPreviews.hasStandIns(clips)) {
      _runDetached(
        _leaveNativeStopMotionPlayback(),
        'return stop-motion to its stills',
      );
    }
    // Those of an editor that opened without an effect being picked too.
    _stopMotionPreviews.cancelOutdated(isStopMotion ? clips : const []);
    if (isStopMotion) {
      // Editing stills shows them at once; their effects follow when the
      // new videos land, without covering the edit with a spinner.
      _syncStopMotionPlayback(
        hasFrameEffects: _stopMotionNeedsNativePlayer,
        showsWait: false,
      );
    }
  }

  /// Starts assembling the stop-motion composition's videos as soon as an
  /// editor opens whose effects need them, so a picked effect rarely waits.
  void _prepareStopMotionVideos() {
    final clips = ref.read(clipManagerProvider).clips;
    if (!isStopMotionComposition(clips)) return;
    _stopMotionPreviews.ensureRendered(clips);
  }

  /// Coalesces volume-history writes from clip and audio revision changes.
  ///
  /// Both the [ClipEditorBloc] (clipsVolumeRevision) and
  /// [TimelineOverlayBloc] (audioTracksRevision) BlocListeners call this
  /// helper. If both revision counters fire in the same frame — as happens
  /// during a mute-all toggle — the [addPostFrameCallback] runs only once,
  /// writing a single combined undo point that covers clips + audio rather
  /// than two separate entries.
  void _scheduleVolumeHistoryWrite() {
    if (_isVolumeSavePending) return;
    _isVolumeSavePending = true;
    addPostFrameCallbackIfMounted(() {
      _isVolumeSavePending = false;
      VideoEditorScope.of(context).editor?.setVolumeState(
        clips: context.read<ClipEditorBloc>().state.clips,
        audioTracks: context.read<TimelineOverlayBloc>().state.audioTracks,
      );
    });
  }

  /// Returns the composite-timeline position of the most recent
  /// in-progress clip trim (and clears the captured values), so that
  /// after a trim drag ends and the multi-clip composite is restored,
  /// playback stays on the frame the user released. Returns `null`
  /// when no trim was in progress, the trimmed clip is no longer in
  /// the list, or the captured position falls outside the clip's
  /// trimmed range.
  Duration? _consumeTrimEndStartPosition(List<DivineVideoClip> clips) {
    final clipId = _lastTrimClipId;
    final positionInClip = _lastTrimPositionInClip;
    _lastTrimClipId = null;
    _lastTrimPositionInClip = null;
    if (clipId == null || positionInClip == null) return null;

    return clipSourcePositionToTimelinePosition(
      clips,
      clipId: clipId,
      sourcePosition: positionInClip,
    );
  }

  /// Handles seek requests from BLoC (e.g. timeline scrubbing).
  ///
  /// Uses a leading + trailing pattern with async backpressure:
  /// - The first request (leading) is executed immediately via await.
  /// - While the native seekTo is in flight, intermediate requests are
  ///   dropped; only the latest position is kept.
  /// - Once the seek completes, the last received position is fired as
  ///   a trailing seek so the video always lands on the final frame.
  ///
  /// This relies on both Android and iOS returning from seekTo only
  /// after the frame is actually decoded and rendered.
  Future<void> _onSeekRequested(
    Duration position, {
    Duration? playTimePosition,
  }) async {
    if (_usesStopMotionClock) {
      _stopMotionClock.seek(position);
      return;
    }
    if (!_isPlayerReadyNotifier.value || !_isPlayerInitialized) return;

    // A scrub owns the play time now; stop the playback interpolator so it
    // can't overwrite the seek target before the next player report stops it.
    _playheadInterpolator.stop();
    final playTime = playTimePosition ?? position;
    // Pin the play time to this scrub so late reports from a superseded seek
    // are dropped until the player converges here (see [_onPlayerStateChanged]
    // / [VideoEditorCanvas.shouldAcceptPlayerReport]).
    _pendingSeekTarget = playTime;

    if (_isSeeking) {
      _pendingSeekPosition = position;
      _pendingSeekPlayTime = playTime;
      return;
    }

    _isSeeking = true;
    final epoch = _seekEpoch;
    try {
      await _videoPlayer?.seekTo(_composition.timelineToPlayer(position));
      if (_seekEpoch != epoch) {
        _pendingSeekPosition = null;
        _pendingSeekPlayTime = null;
        return;
      }
      // The layers move once the player shows the frame, not with the finger:
      // ahead of it, a scrub across a cut between two dual-camera takes put
      // the next take's picture-in-picture over the last frame of the one
      // before, showing the same camera twice.
      if (mounted) _setLayerPlayTime(playTime);

      // Process trailing seek if one arrived while we were busy.
      while (_pendingSeekPosition != null && mounted) {
        final pending = _pendingSeekPosition!;
        final pendingPlayTime = _pendingSeekPlayTime ?? pending;
        _pendingSeekPosition = null;
        _pendingSeekPlayTime = null;
        if (_seekEpoch != epoch) {
          _pendingSeekPosition = null;
          _pendingSeekPlayTime = null;
          break;
        }
        await _videoPlayer?.seekTo(_composition.timelineToPlayer(pending));
        if (_seekEpoch != epoch || !mounted) break;
        _setLayerPlayTime(pendingPlayTime);
      }
    } finally {
      // Only reset under the current epoch; a composition swap takes over ownership.
      if (_seekEpoch == epoch) {
        _isSeeking = false;
      }
    }
  }

  /// Dispatches playback state changes to the BLoC.
  ///
  /// Reports play/pause state, current position, and duration so the
  /// timeline can stay in sync with the real player.
  /// Only dispatches when values actually change to avoid flooding.
  void _onPlayerStateChanged(DivineVideoPlayerState playerState) {
    final bloc = context.read<VideoEditorMainBloc>();

    final isPlaying = playerState.isPlaying;
    if (isPlaying != _lastIsPlaying) {
      _lastIsPlaying = isPlaying;
      bloc.add(VideoEditorPlaybackChanged(isPlaying: isPlaying));
      // Playback just stopped: apply any speed-render swap deferred while
      // playing, now that the reload can happen without restarting a clip.
      if (!isPlaying && _speedResyncPendingWhilePlaying) {
        _speedResyncPendingWhilePlaying = false;
        _resyncPlayerClips();
      }
    }

    // Once playback resumes it owns the play time, so release any scrub / swap
    // pin. While paused the pin is kept (not cleared on the first converged
    // report) so a reset report arriving hundreds of ms after a seam swap
    // finishes loading is still rejected instead of snapping the playhead back
    // to the start.
    if (isPlaying) _pendingSeekTarget = null;

    // The frame on screen, not the clock: paused, they can be a frame apart,
    // and the playhead puts the layers and detached clips on that frame.
    final timelinePosition = _composition.playerToTimeline(
      playerState.shownPosition,
    );

    // Drop the delayed reset report a composition swap emits while loading the
    // new seam file (and late reports from a superseded scrub seek) so the
    // playhead doesn't snap back to the start.
    final reportAccepted = VideoEditorCanvas.shouldAcceptPlayerReport(
      report: timelinePosition,
      seekTarget: _pendingSeekTarget,
      isPlaying: isPlaying,
    );

    // The play time may only be driven by playback while no seek / trim / drag
    // gesture owns it (those paths call setPlayTime directly).
    final canDrivePlayTime =
        !_isTrimmingLayer &&
        !_isTrimmingClip &&
        !_isDraggingLayer &&
        !_isSeeking &&
        _pendingSeekPosition == null &&
        reportAccepted;

    // A short loop wraps the interpolator's ticks at its end, and makes the
    // timeline jump rather than glide to a position it is given while paused.
    // The native player reports in composite space. A rendered transition can
    // make that loop shorter than the editor timeline, so classify it from the
    // reported player duration and carry the result to the timeline below.
    // An unprepared player reports no duration yet; that is not a short loop.
    final shortLoop =
        playerState.duration > Duration.zero &&
        isShortLoop(playerState.duration);
    final timelineDuration = _composition.playerToTimeline(
      playerState.duration,
    );
    if (timelineDuration != _lastReportedDuration ||
        shortLoop != _lastReportedShortLoop) {
      _lastReportedDuration = timelineDuration;
      _lastReportedShortLoop = shortLoop;
      bloc.add(
        VideoEditorDurationChanged(timelineDuration, isShortLoop: shortLoop),
      );
    }
    // While playing, the ticks drive the timeline. A report re-anchors them
    // below, or stops them while the picture holds still; either way it stays
    // off the timeline (see [_ticksDriveTimeline]).
    _ticksDriveTimeline = isPlaying && canDrivePlayTime;

    if (canDrivePlayTime &&
        timelinePosition != _lastReportedPosition &&
        !_ticksDriveTimeline) {
      _lastReportedPosition = timelinePosition;
      bloc.add(VideoEditorPositionChanged(timelinePosition));
      _setLayerPlayTime(timelinePosition);
    }

    // Step the layer overlay frame by frame between the coarse native reports
    // while playing; re-anchor on every report to correct drift. Stop the
    // moment playback ends or a gesture takes over the play time. It starts
    // with the picture, not with the playing report: a clip with sound holds
    // its first frame until the audio runs, and a detached clip started on
    // the report ran that far ahead of it.
    if (playerState.isPictureAdvancing && canDrivePlayTime) {
      _playheadInterpolator.anchor(
        position: VideoEditorCanvas.playheadAnchor(
          playerState,
          now: clock.now(),
        ),
        speed: playerState.playbackSpeed,
        maxDuration: playerState.duration,
        // A short loop wraps in less time than a report takes to arrive, so
        // parking at the end until one does would be most of the loop.
        wrap: shortLoop,
      );
    } else {
      _playheadInterpolator.stop();
    }
  }

  /// Publishes whether the playhead is being advanced by playback.
  ///
  /// Both clocks report through here — the composition player's interpolator
  /// and the stop-motion clock — so anything following the playhead (a
  /// detached clip's companion player) stops the moment the editor does,
  /// instead of inferring a pause from ticks going quiet.
  void _setPlayheadAdvancing(bool advancing) {
    // Captured in didChangeDependencies, not read here: this runs from ticker
    // and teardown paths, and an inherited-widget lookup outside build takes a
    // dependency (and asserts once the element is defunct).
    _playheadAdvancingNotifier?.value = advancing;
  }

  /// Drives the burned-in layers' play time and publishes the same timeline
  /// position to the scope, so canvas overlays (the CC caption pill) move in
  /// the same step as the layers.
  void _setLayerPlayTime(Duration timelinePosition) {
    _proVideoController.setPlayTime(timelinePosition);
    _playTimeNotifier?.value = timelinePosition;
  }

  /// Called when clip paths change. Updates the player with the new clips
  /// or pauses when no clips are available.
  void _onClipPathsChanged(List<String> clipPaths) {
    if (!_isPlayerInitialized) return;

    if (clipPaths.isEmpty) {
      final player = _videoPlayer;
      if (player != null) {
        _runDetached(player.pause(), 'pause empty composition');
      }
      _beginClipLoad();
      context.read<VideoEditorMainBloc>().add(
        const VideoEditorPlaybackChanged(isPlaying: false),
      );
      return;
    }

    final clips = ref.read(clipManagerProvider).clips;
    final currentPosition = context
        .read<VideoEditorMainBloc>()
        .state
        .currentPosition;
    // Pin so a reset report from loading the (seam-aware) composition doesn't
    // snap the playhead back while paused.
    _pendingSeekTarget = currentPosition;
    final generation = _beginClipLoad();
    _runDetached(
      _setClipsForGeneration(generation, _videoPlayer, [
        ..._composition.buildPlayerClips(clips),
      ], startPosition: _composition.timelineToPlayer(currentPosition)),
      'reload changed clip paths',
    );
    _composition.ensureSeamsRendered(clips);
    _composition.ensureSpeedClipsRendered(clips);
  }

  /// Creates the [ProVideoController] (only once, not tied to a file).
  void _initializeController() {
    _proVideoController =
        ProVideoController(
          videoPlayer: ListenableBuilder(
            listenable: Listenable.merge([
              _isPlayerReadyNotifier,
              _showsNativeStopMotion,
            ]),
            builder: (_, _) {
              return Consumer(
                builder: (context, ref, _) {
                  final clip = ref.watch(
                    clipManagerProvider.select((s) => s.firstClipOrNull),
                  );
                  if (clip == null) return const SizedBox.shrink();

                  return Stack(
                    fit: StackFit.passthrough,
                    children: [
                      VideoEditorClipPreview(
                        clip: clip,
                        // Without a texture yet, DivineVideoPlayer falls back
                        // to a platform view: an empty black one that flashed
                        // whenever the editor opened.
                        controller: _isPlayerInitialized ? _videoPlayer : null,
                        playsStopMotionAsVideo: _showsNativeStopMotion.value,
                        bodySize: widget.bodySize,
                        renderSize: widget.renderSize,
                        playTime: VideoEditorScope.of(context).playTimeNotifier,
                        isSeamAt: _composition.isSeamAt,
                        // The mask cover goes over the effects, as the
                        // export draws it over the effected track.
                        frameBuilder: (frame) => VideoEditorClipMaskPreview(
                          child: VideoEditorEffectsPreview(child: frame),
                        ),
                      ),
                      // A transition seam, or the video a stop-motion
                      // composition needs for a picked effect, on its way.
                      Positioned.fill(
                        child: ListenableBuilder(
                          listenable: Listenable.merge([
                            _composition.pendingSeamRenders,
                            _awaitsStopMotionVideo,
                          ]),
                          builder: (_, _) => AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child:
                                _composition.pendingSeamRenders.value == 0 &&
                                    !_awaitsStopMotionVideo.value
                                ? const SizedBox.shrink()
                                : const ColoredBox(
                                    color: Color.fromARGB(140, 0, 0, 0),
                                    child: Center(
                                      child: BrandedLoadingIndicator(size: 44),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          initialResolution: widget.renderSize,
          // These values are not used since we provide a custom-UI.
          fileSize: 0,
          videoDuration: .zero,
        )..initialize(
          callbacksAudioFunction: () => const AudioEditorCallbacks(),
          callbacksFunction: VideoEditorCallbacks.new,
          configsFunction: () => const VideoEditorConfigs(),
        );
  }

  /// Loads [clips] into [player], returning whether the composition built.
  ///
  /// Thin instance wrapper over [VideoEditorCanvas.guardClipLoad] so callers
  /// don't repeat the null-player guard; see that method for the failure
  /// contract.
  ///
  /// The frame effects are handed over again after every successful load:
  /// their windows are mapped from the editor timeline onto the player's,
  /// which a rendered seam or speed body moves.
  Future<bool> _setClipsSafely(
    DivineVideoPlayerController? player,
    List<VideoClip> clips, {
    Duration? startPosition,
  }) async {
    final loaded = await VideoEditorCanvas.guardClipLoad(
      () =>
          player?.setClips(clips, startPosition: startPosition) ??
          Future<void>.value(),
    );
    if (loaded) _syncFrameEffects();
    return loaded;
  }

  Future<bool> _setClipsForGeneration(
    int generation,
    DivineVideoPlayerController? player,
    List<VideoClip> clips, {
    Duration? startPosition,
    List<DivineVideoClip>? editorClips,
    VoidCallback? onBeforeReady,
  }) async {
    late final bool loaded;
    try {
      loaded = await _setClipsSafely(
        player,
        clips,
        startPosition: startPosition,
      );
    } catch (_) {
      _endClipLoad(generation, isReady: false);
      rethrow;
    }
    final isCurrent =
        loaded &&
        player != null &&
        mounted &&
        identical(_videoPlayer, player) &&
        VideoEditorCanvas.shouldPublishClipLoad(
          generation: generation,
          currentGeneration: _clipLoadGeneration,
        );
    if (mounted && isCurrent && _videoPlayerSubscription == null) {
      // An edit succeeded after the player's first load failed, which cut
      // setup short before looping, state listening, or audio sync ran.
      await _finishPlayerSetup(
        player,
        editorClips ?? context.read<ClipEditorBloc>().state.clips,
        generation: generation,
        onBeforeReady: onBeforeReady,
      );
    } else {
      if (isCurrent) onBeforeReady?.call();
      _endClipLoad(generation, isReady: loaded);
    }
    return loaded;
  }

  /// Initializes (or reinitializes) the native video player with [clips].
  Future<void> _initializePlayer(
    List<DivineVideoClip> clips, {
    Duration? startPosition,
  }) async {
    // Let go of the old player before disposing it, as [_releasePlayer] does.
    // A disposed controller still reports `isInitialized`, so while its
    // dispose is awaited an audio sync or a clip reload would otherwise find
    // it here and call into it.
    final previousPlayer = _videoPlayer;
    final previousSubscription = _videoPlayerSubscription;
    _videoPlayer = null;
    _videoPlayerSubscription = null;
    await previousSubscription?.cancel();
    await previousPlayer?.dispose();
    final generation = _beginClipLoad();

    // The clip list is named, not just counted: when the preview shows footage
    // the timeline no longer contains — a clip detached onto the canvas, say —
    // the question is always *which* files the player was handed, and a bare
    // count cannot answer it.
    Log.debug(
      '🎬 Initializing video player with ${clips.length} clip(s): '
      '${clips.map((c) => '${c.id}->'
          '${(c.video?.file?.path ?? '?').split('/').last}').join(', ')}',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );

    // Hold the controller locally and re-check identity after every await: a
    // fast Done-tap (release) or a newer init can replace/null `_videoPlayer`
    // mid-flight. Whoever supersedes us owns disposing this controller, so we
    // just abandon it rather than resurrecting a released player.
    final player = DivineVideoPlayerController(
      allowAutomaticPlayback: true,
      useTexture: true,
      // The SurfaceProducer, even beside detached clips. Their players run on
      // the legacy SurfaceTexture, so this is the only player on the
      // producer's ImageReader pool and no detached clip's frames can surface
      // in it. On the legacy surface this player went black wherever two
      // clips of different formats meet, a front and a back camera take for
      // instance: near the cut the decoder is rebuilt for the next clip, and
      // a scrub there rebuilt it on every seek.
      debugLabel: 'editor_canvas',
    );
    _videoPlayer = player;

    try {
      await player.initialize();
    } catch (_) {
      _endClipLoad(generation, isReady: false);
      rethrow;
    }
    if (!mounted || !identical(_videoPlayer, player)) return;
    late final bool loaded;
    try {
      loaded = await _setClipsSafely(
        player,
        [..._composition.buildPlayerClips(clips)],
        startPosition: startPosition != null && startPosition > Duration.zero
            ? _composition.timelineToPlayer(startPosition)
            : null,
      );
    } catch (_) {
      _endClipLoad(generation, isReady: false);
      rethrow;
    }
    if (!mounted || !identical(_videoPlayer, player)) return;
    // Composition failed to build (stale/corrupt draft clip): leave the canvas
    // on its thumbnail fallback rather than marking a broken player ready.
    if (!loaded) {
      _endClipLoad(generation, isReady: false);
      return;
    }

    if (clips.isEmpty) return;
    await _finishPlayerSetup(player, clips, generation: generation);
  }

  /// Readies [player] once its first [clips] have loaded, and follows it from
  /// then on.
  Future<void> _finishPlayerSetup(
    DivineVideoPlayerController player,
    List<DivineVideoClip> clips, {
    required int generation,
    VoidCallback? onBeforeReady,
  }) async {
    bool isCurrent() =>
        mounted &&
        identical(_videoPlayer, player) &&
        VideoEditorCanvas.shouldPublishClipLoad(
          generation: generation,
          currentGeneration: _clipLoadGeneration,
        );

    if (!isCurrent()) return;
    try {
      await player.setLooping(looping: true);
      if (!isCurrent()) return;
      // A player rebuilt under the voice-over recorder must come up silent too.
      if (_isVoiceOverPreview) {
        await player.setVolume(0);
        if (!isCurrent()) return;
      }
    } catch (_) {
      _endClipLoad(generation, isReady: false);
      rethrow;
    }

    _composition.ensureSeamsRendered(clips);
    _composition.ensureSpeedClipsRendered(clips);

    // Attach the state listener before publishing readiness or starting
    // playback so no immediate report is missed.
    _videoPlayerSubscription ??= player.stateStream.listen(
      _onPlayerStateChanged,
    );

    // Release any caller-held seek guard before marking the player ready so a
    // seek arriving while audio tracks sync does not queue behind a guard that
    // never drains it.
    onBeforeReady?.call();

    _endClipLoad(generation, isReady: true);
    InterruptedRenderMonitor.noteEditorPhase('playerReady');

    // Initialize audio if selected
    await _syncAudioTracks();
    Log.info(
      '🎬 Video player ready',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
  }

  /// Tears down the native preview player so a codec-heavy export can claim the
  /// device's scarce hardware codecs.
  ///
  /// The exporter encodes via `ProVideoEditor` (MediaCodec / AVFoundation); on
  /// codec-limited devices a still-alive — even paused — preview decoder
  /// contends with it (the encoder `RENDER_ERROR` class #5522 released the
  /// background feed for, one layer up). `_videoPlayer` is nulled before the
  /// dispose so the canvas drops to its thumbnail placeholder, and the player
  /// is rebuilt via [_initializePlayer] when the editor regains focus.
  Future<void> _releasePlayer() async {
    _playsAfterClipLoad = false;
    final player = _videoPlayer;
    if (player == null) return;
    // Claim ownership immediately so a concurrent init / dispose sees null and
    // bails instead of racing us on the same controller.
    _videoPlayer = null;
    await _videoPlayerSubscription?.cancel();
    _videoPlayerSubscription = null;
    // The wait before this can outlive the widget (dispose() disposes the
    // notifier/ticker); only touch them while still mounted.
    if (mounted) {
      _playheadInterpolator.stop();
    }
    // Also invalidates any in-flight load, so a `setClips` that resolves after
    // the release cannot re-enable the play button for a disposed player.
    _beginClipLoad();
    await player.dispose();
  }

  /// Tears down every detached clip's player along with the preview player.
  ///
  /// The export composites each detached clip with a decoder of its own on top
  /// of the timeline track's. Every player left open holds one more, and on
  /// Android the export then fails to start a decoder once the device runs out:
  /// 12 detached clips failed this way on a Galaxy S26 (#10141). Setting
  /// [released] makes each layer let go of its player synchronously, so the
  /// pool finds all of them idle and can tear them down at once rather than
  /// after its grace window.
  Future<void> _releaseDetachedClipPlayers(
    ValueNotifier<bool>? released,
  ) async {
    if (released == null || !mounted) return;
    released.value = true;
    await detachedClipPlayers.disposeIdle();
  }

  /// Closes every preview for a screen over the editor that renders on its
  /// own, until [_takeDecodersBack].
  Future<void> _lendDecoders() => _decoderLoan ??= _releaseForRender();

  Future<void> _releaseForRender() {
    Log.info(
      '🎬 Releasing the preview for a render over the editor',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
    _composition.suspendRenders();
    _stopMotionPreviews.suspendRenders();
    final previewReleased = VideoEditorScope.of(
      context,
    ).previewReleasedNotifier;
    return VideoEditorCanvas.releaseDecodersForExport([
      _releasePlayer,
      () => _releaseDetachedClipPlayers(previewReleased),
    ]);
  }

  Future<void> _takeDecodersBack() async {
    final loan = _decoderLoan;
    if (loan == null) return;
    await loan;
    _decoderLoan = null;
    if (!mounted) return;
    // The bloc's clips: the clip manager follows an edit a little later, and
    // the player has to open with the clip the screen just added.
    await _reopenPlayers(
      context.read<ClipEditorBloc>().state.clips,
      startPosition: context.read<VideoEditorMainBloc>().state.currentPosition,
      previewReleased: VideoEditorScope.of(context).previewReleasedNotifier,
    );
  }

  /// Opens the previews again that an export or a render had closed.
  ///
  /// Returns whether the composition plays on the native player.
  Future<bool> _reopenPlayers(
    List<DivineVideoClip> clips, {
    required Duration startPosition,
    required ValueNotifier<bool>? previewReleased,
  }) async {
    // Opens the detached clips' players again, alongside the preview player.
    previewReleased?.value = false;
    // Like the players, the preview renders wait for the render to finish;
    // [_initializePlayer] asks for them again.
    _composition.resumeRenders();
    _stopMotionPreviews.resumeRenders();
    if (_usesStopMotionClock) {
      // An assembly the render cancelled starts again.
      _syncStopMotionPlayback(hasFrameEffects: _stopMotionNeedsNativePlayer);
      return false;
    }
    // A stop-motion composition on the native player comes back to it, from
    // the videos it already played.
    if (_clipPaths.isEmpty && !_playsStopMotionNatively) return false;
    await _initializePlayer(clips, startPosition: startPosition);
    return true;
  }

  /// Where the exported video ends, and every sound with it.
  Duration _renderedAudioEnd() {
    final state = context.read<ClipEditorBloc>().state;
    return renderedAudioEnd(
      state.clips,
      maxOutputDuration: state.maxOutputDuration,
    );
  }

  /// Schedules the timeline sounds on the stop-motion audio engine, mirroring
  /// the native `setAudioTracks` mapping: each sound's window comes from its
  /// timeline item, and the source is clipped to the sound's own start offset
  /// plus the window length.
  Future<void> _syncStopMotionAudio() async {
    final generation = ++_audioSyncGeneration;
    final overlayState = context.read<TimelineOverlayBloc>().state;
    _soundRampRenders.retain(overlayState.audioTracks);
    final isVoiceOverPreview = _isVoiceOverPreview;
    final audioById = {for (final e in overlayState.audioTracks) e.id: e};
    // Recording a voice-over mutes every sound, so the dips do not matter and
    // the mute must not wait on measuring the takes.
    final duckingCurves = isVoiceOverPreview
        ? const <String, AudioVolumeCurve>{}
        : await _duckingCurvesFor(
            overlayState,
            audioById,
            videoDuration: _renderedAudioEnd(),
          );
    if (!mounted || generation != _audioSyncGeneration) return;

    final tracks = <StopMotionAudioPreviewTrack>[];
    for (final item in overlayState.items) {
      if (item.type != TimelineOverlayType.sound) continue;
      final sound = audioById[item.id];
      if (sound == null) continue;

      final trackStart = sound.startOffset;
      final trackEnd =
          trackStart + sound.sourceSpanOf(item.endTime - item.startTime);
      // Imported, extracted and voice-effect tracks all play a local path,
      // which only the file loader takes — the network loader rejects it. A
      // clip sampled into stills brings its own sound as an extracted track.
      final resolved = sound.resolvedSource;
      if (resolved == null) continue;
      final rampFile = _rampedSoundFile(sound);
      final source = switch (resolved.kind) {
        _ when rampFile != null => AudioSourceConfig.file(
          rampFile,
          start: Duration.zero,
          end: item.endTime - item.startTime,
        ),
        AudioSourceKind.asset => AudioSourceConfig.asset(
          resolved.path,
          start: trackStart,
          end: trackEnd,
        ),
        AudioSourceKind.file => AudioSourceConfig.file(
          resolved.path,
          start: trackStart,
          end: trackEnd,
        ),
        AudioSourceKind.network => AudioSourceConfig.network(
          resolved.path,
          start: trackStart,
          end: trackEnd,
        ),
      };

      tracks.add(
        StopMotionAudioPreviewTrack(
          id: item.id,
          source: source,
          volume: _previewVolume(
            sound.volume,
            isVoiceOverPreview: isVoiceOverPreview,
          ),
          windowStart: item.startTime,
          windowEnd: item.endTime,
          fadeIn: sound.fadeInDuration,
          fadeOut: sound.fadeOutDuration,
          speed: rampFile != null ? 1 : sound.averageSpeed,
          volumeCurve: duckingCurves[item.id],
        ),
      );
    }

    final preview = _stopMotionAudio ??= StopMotionAudioPreview();
    await preview.setTracks(tracks);
    Log.info(
      '🎵 Stop-motion audio synced: ${tracks.length} track(s)',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
  }

  /// Where each Adjust bar of [state] sits on the timeline.
  static List<(String, Duration, Duration)> _tuneWindows(
    TimelineOverlayState state,
  ) => [
    for (final item in state.items)
      if (item.type == TimelineOverlayType.tune)
        (item.id, item.startTime, item.endTime),
  ];

  /// Hands the effects Divine renders itself to the native player, which
  /// draws them on the preview (#9708), with their windows, and the beats of
  /// an effect on the beat, moved onto the player's timeline.
  ///
  /// The effects that read earlier frames come first, the looks after the
  /// other effects, and the Adjust sets' highlights, shadows, vibrance and
  /// sharpening last, as in the export (see `customVideoEffectsInRenderOrder`
  /// and `adjustVideoEffectsOf`); while the Adjust editor is open its sliders
  /// stand in for them.
  ///
  /// A look or shader effect that is not in the app shows once its file is
  /// here (see `RemoteLookListener`).
  ///
  /// An effect limited to a shape brings it along (see [_frameEffectMaskPieces]).
  /// Unlike in the export, the effects run through every clip, also past
  /// where the export stops (see `TransitionTimelineMap.throughAllClips`).
  void _syncFrameEffects() {
    if (!mounted) return;
    final state = context.read<VideoEditorEffectsCubit>().state;
    final isTuning =
        context.read<VideoEditorMainBloc>().state.openSubEditor ==
        SubEditorType.tune;
    final catalog = context.read<EffectCatalogCubit>().state;
    final ordered = customVideoEffectsInRenderOrder(state.previewCustomEffects);
    final blocked = catalog.blockedAmong(ordered);
    final effects = [
      ...withShaderFiles(
        withLookTables(
          ordered,
          tablePaths: catalog.tablePaths,
          blocked: blocked,
        ),
        paths: catalog.shaderPaths,
        blocked: blocked,
      ),
      ...previewAdjustVideoEffects(
        applied:
            VideoEditorScope.of(
              context,
            ).editor?.stateManager.activeTuneAdjustments ??
            const [],
        session: isTuning
            ? context.read<VideoEditorTuneBloc>().state.values
            : null,
      ),
    ];
    // Only the native player draws these; a frames-only stop-motion
    // composition moves there while any is on.
    _syncStopMotionPlayback(hasFrameEffects: effects.isNotEmpty);
    final player = _videoPlayer;
    if (player == null) return;
    final clipState = context.read<ClipEditorBloc>().state;
    final clips = clipState.clips;
    final timelineMap = TransitionTimelineMap.fromClips(
      clips,
      maxOutputDuration: clipState.maxOutputDuration,
    ).throughAllClips;
    final soundLevels = context
        .read<VideoEditorAudioVisualizerCubit>()
        .state
        .effectSoundLevels;
    int? onPlayer(Duration? time) => time == null
        ? null
        : _composition.timelineToPlayer(time).inMicroseconds;
    unawaited(
      player
          .setFrameEffects([
            for (final effect in effects)
              if (customVideoEffectRenderParams(
                    effect,
                    timelineMap,
                    state.beats,
                    toPlayer: _composition.timelineToPlayer,
                    fromPlayer: _composition.playerToTimeline,
                    soundLevels: soundLevels,
                  )
                  case final params?)
                {
                  'id': effect.id,
                  'params': params,
                  'startUs': onPlayer(effect.startTime),
                  'endUs': onPlayer(effect.endTime),
                  if (_frameEffectMaskPieces(effect, clips) case final pieces?)
                    'shapeMasks': [
                      for (final piece in pieces)
                        {
                          'fromUs': piece.from.inMicroseconds,
                          'shapeMask': piece.mask.toMap(),
                        },
                    ],
                },
          ])
          .catchError(
            (Object e, StackTrace s) => Log.warning(
              'Failed to set preview frame effects: $e',
              name: 'VideoEditorCanvas',
              category: LogCategory.video,
            ),
          ),
    );
  }

  /// The shape [effect] is limited to as the native player draws it, in
  /// pieces that each hold from `from` on the player's timeline, or `null`
  /// when it covers the whole frame.
  ///
  /// The player draws effects on the file under the playhead, before the
  /// canvas crops it to the composition's shape and moves it by the clip's
  /// keyframes, so each clip gets the mask moved into its own frame and back
  /// by its motion (see [previewEffectMaskPieces]); its keyframes count from
  /// where the effect starts on the player's timeline.
  List<({Duration from, LayerShapeMask mask})>? _frameEffectMaskPieces(
    CustomVideoEffect effect,
    List<DivineVideoClip> clips,
  ) {
    final mask = effect.shapeMask;
    if (mask == null || clips.isEmpty) return null;
    final start = effect.startTime ?? Duration.zero;
    return previewEffectMaskPieces(
      mask,
      start: start,
      end: effect.endTime,
      playerStart: effect.startTime == null
          ? Duration.zero
          : _composition.timelineToPlayer(start),
      clips: clips,
      seams: _composition.seamWindows,
      toPlayer: _composition.timelineToPlayer,
    );
  }

  /// The dips of every sound in [overlay] that ducks under the voice-over,
  /// by sound id, with each sound placed where its timeline item is.
  Future<Map<String, AudioVolumeCurve>> _duckingCurvesFor(
    TimelineOverlayState overlay,
    Map<String, AudioEvent> audioById, {
    required Duration videoDuration,
  }) => _audioDucking.curvesFor([
    for (final item in overlay.items)
      if (item.type == TimelineOverlayType.sound)
        if (audioById[item.id] case final sound?)
          sound.copyWith(startTime: item.startTime, endTime: item.endTime),
  ], videoDuration: videoDuration);

  /// Syncs native audio overlay tracks from the [TimelineOverlayBloc]
  /// sound items.
  ///
  /// Reads timeline positions (`startTime` / `endTime`) from the BLoC
  /// state and combines them with the source `AudioEvent` from its
  /// `audioTracks` (URL, asset path or local file path, start offset).
  Future<void> _syncAudioTracks() async {
    // Frames-only composition: no native player exists to carry the tracks —
    // schedule them on the stop-motion audio engine instead.
    if (_usesStopMotionClock) {
      await _syncStopMotionAudio();
      return;
    }
    if (!_isPlayerInitialized) return;
    final generation = ++_audioSyncGeneration;
    final player = _videoPlayer!;
    // Whether this sync is still the latest for the player it started on. A
    // sync waits on the voice-over measurement and on asset extraction, and
    // a newer one (an undo right after a move) or a released player must win.
    bool isCurrent() =>
        mounted &&
        generation == _audioSyncGeneration &&
        identical(_videoPlayer, player);

    final overlayState = context.read<TimelineOverlayBloc>().state;
    // Every ramped window the timeline plays stays rendered, however many.
    _soundRampRenders.retain(overlayState.audioTracks);
    // Captured before the loop can await: the track builders below await the
    // native side, and reading the bloc from a disposed context afterwards
    // would throw.
    final isVoiceOverPreview = _isVoiceOverPreview;
    final audioEvents = overlayState.audioTracks;
    final outputEnd = _renderedAudioEnd();

    final soundItems = overlayState.items
        .where((item) => item.type == TimelineOverlayType.sound)
        .toList();

    if (soundItems.isEmpty || audioEvents.isEmpty) {
      _loadedAudioTrackIds = const [];
      await player.removeAllAudioTracks();
      Log.info(
        '🎵 Audio cleared',
        name: 'VideoEditorCanvas',
        category: LogCategory.video,
      );
      return;
    }

    // Index audio events by ID for fast lookup.
    final audioById = {for (final e in audioEvents) e.id: e};
    // Recording a voice-over mutes every sound, so the dips do not matter and
    // the mute must not wait on measuring the takes.
    final duckingCurves = isVoiceOverPreview
        ? const <String, AudioVolumeCurve>{}
        : await _duckingCurvesFor(
            overlayState,
            audioById,
            videoDuration: outputEnd,
          );
    if (!isCurrent()) return;

    final tracks = <AudioTrack>[];
    final trackIds = <String>[];
    for (final item in soundItems) {
      final sound = audioById[item.id];
      if (sound == null || sound.url == null) continue;

      // A fade out ends where the export's does; see [fadedSoundEnd].
      final videoEndTime = fadedSoundEnd(
        startTime: item.startTime,
        endTime: item.endTime,
        fadeOut: sound.fadeOutDuration,
        outputEnd: outputEnd,
      );

      final rampFile = _rampedSoundFile(sound);
      try {
        final AudioTrack track;
        if (rampFile != null) {
          // The ramp is baked in from the window's start.
          track = AudioTrack.file(
            rampFile,
            volume: _previewVolume(
              sound.volume,
              isVoiceOverPreview: isVoiceOverPreview,
            ),
            videoStartTime: item.startTime,
            videoEndTime: videoEndTime,
            fadeInDuration: sound.fadeInDuration,
            fadeOutDuration: sound.fadeOutDuration,
            equalizer: sound.equalizer.toPlayerEqualizer(),
            volumeCurve:
                duckingCurves[item.id]?.toPlayerVolumeCurve() ?? const [],
          );
        } else if (sound.isBundled && sound.assetPath != null) {
          track = await AudioTrack.asset(
            sound.assetPath!,
            volume: _previewVolume(
              sound.volume,
              isVoiceOverPreview: isVoiceOverPreview,
            ),
            videoStartTime: item.startTime,
            videoEndTime: videoEndTime,
            trackStart: sound.startOffset,
            fadeInDuration: sound.fadeInDuration,
            fadeOutDuration: sound.fadeOutDuration,
            equalizer: sound.equalizer.toPlayerEqualizer(),
            playbackSpeed: sound.averageSpeed,
            volumeCurve:
                duckingCurves[item.id]?.toPlayerVolumeCurve() ?? const [],
          );
        } else if (sound.isLocalImport && sound.localFilePath != null) {
          track = AudioTrack.file(
            sound.localFilePath!,
            volume: _previewVolume(
              sound.volume,
              isVoiceOverPreview: isVoiceOverPreview,
            ),
            videoStartTime: item.startTime,
            videoEndTime: videoEndTime,
            trackStart: sound.startOffset,
            fadeInDuration: sound.fadeInDuration,
            fadeOutDuration: sound.fadeOutDuration,
            equalizer: sound.equalizer.toPlayerEqualizer(),
            playbackSpeed: sound.averageSpeed,
            volumeCurve:
                duckingCurves[item.id]?.toPlayerVolumeCurve() ?? const [],
          );
        } else {
          track = AudioTrack.network(
            sound.url!,
            volume: _previewVolume(
              sound.volume,
              isVoiceOverPreview: isVoiceOverPreview,
            ),
            videoStartTime: item.startTime,
            videoEndTime: videoEndTime,
            trackStart: sound.startOffset,
            fadeInDuration: sound.fadeInDuration,
            fadeOutDuration: sound.fadeOutDuration,
            equalizer: sound.equalizer.toPlayerEqualizer(),
            playbackSpeed: sound.averageSpeed,
            volumeCurve:
                duckingCurves[item.id]?.toPlayerVolumeCurve() ?? const [],
          );
        }
        tracks.add(track);
        trackIds.add(item.id);
      } catch (e, stackTrace) {
        Log.error(
          '🎵 Failed to build audio track ${item.id}: $e',
          name: 'VideoEditorCanvas',
          category: LogCategory.video,
          error: e,
          stackTrace: stackTrace,
        );
      }
    }

    if (!isCurrent()) return;
    if (tracks.isEmpty) {
      _loadedAudioTrackIds = const [];
      await player.removeAllAudioTracks();
      return;
    }

    try {
      _loadedAudioTrackIds = const [];
      await player.setAudioTracks(tracks);
      _loadedAudioTrackIds = trackIds;
    } catch (e, stackTrace) {
      Log.error(
        '🎵 Failed to load audio: $e',
        name: 'VideoEditorCanvas',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return;
    }

    Log.info(
      '🎵 Audio synced: ${tracks.length} track(s)',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
  }

  /// The [song] the clips were recorded against, as the track the timeline
  /// starts with.
  ///
  /// Spans from zero up to the song's own length, capped where the export
  /// stops. The editor re-clamps it to the real video duration once that is
  /// measured.
  AudioEvent _recordedSongTrack(AudioEvent song) {
    final maxMs = ref
        .read(clipManagerProvider)
        .maxOutputDuration
        .inMilliseconds;
    final duration = song.duration;
    final songMs = duration != null ? (duration * 1000).round() : maxMs;
    return song.copyWith(
      id: '${song.id}-${DateTime.now().millisecondsSinceEpoch}',
      startTime: Duration.zero,
      endTime: Duration(milliseconds: min(songMs, maxMs)),
    );
  }

  /// Puts the song the clips were recorded against back on the timeline of a
  /// session that starts from a saved history.
  ///
  /// The song is on the timeline from the session's first entry on, which the
  /// editor leaves out of the history it exports. The export still plays the
  /// song wherever the edit stores no sounds, so without this it would be in
  /// the video but could not be seen, heard or deleted.
  ///
  /// A draft also keeps a song that was added in the editor as its selected
  /// sound. That one is in the history already.
  void _restoreRecordedSong(VideoEditorScope scope) {
    final song = ref.read(videoEditorProvider).selectedSound;
    final stateManager = scope.editor?.stateManager;
    if (song == null ||
        stateManager == null ||
        stateManager.everHeldAudioTrack(song.id)) {
      return;
    }
    stateManager.addStartingAudioTrack(_recordedSongTrack(song));
  }

  /// Mirrors the main editor's capabilities, overlay items and clip snapshot
  /// into the BLoCs / providers after an editor change.
  ///
  /// [direction] tells the orphan-only reconciliation which way an undo/redo
  /// navigated (see [VideoEditorCanvas.resolveClipSnapshotSync]); it defaults
  /// to [ClipHistoryDirection.none] for non-navigation calls.
  ///
  /// [allowOrphanStep] gates whether this pass may step the editor history
  /// past an orphan-only entry. The directional `onUndo`/`onRedo` callbacks
  /// and the post-import sync own the step. The generic `onStateHistoryChange`
  /// reconcile must pass `false`: `undoAction()`/`redoAction()` fire
  /// `onStateHistoryChange` (with no direction) *before* `onUndo`/`onRedo`, so
  /// every navigation schedules this method twice. If the directionless pass
  /// also stepped, its backward bias would preempt a forward (redo) recovery
  /// and both passes would race the shared [_orphanStepDidReverse] flag.
  void _syncMainCapabilities(
    VideoEditorScope scope,
    VideoEditorMainBloc bloc, {
    ClipHistoryDirection direction = ClipHistoryDirection.none,
    bool allowOrphanStep = true,
  }) {
    final editor = scope.editor;
    if (editor == null) return;

    // The frame can land after the editor is torn down; the guard bails before
    // touching context or providers so we never read State.context post-unmount.
    addPostFrameCallbackIfMounted(() {
      _runDetached(
        _syncMainCapabilitiesAfterFrame(
          bloc,
          editor,
          direction: direction,
          allowOrphanStep: allowOrphanStep,
        ),
        'sync editor capabilities',
      );
    });
  }

  Future<void> _syncMainCapabilitiesAfterFrame(
    VideoEditorMainBloc bloc,
    ProImageEditorState editor, {
    required ClipHistoryDirection direction,
    required bool allowOrphanStep,
  }) async {
    if (!mounted) return;

    bloc.add(
      VideoEditorMainCapabilitiesChanged(
        canUndo: editor.canUndo,
        canRedo: editor.canRedo,
        layers: editor.activeLayers,
      ),
    );

    final documentsPath = cachedDocumentsPath ?? await _documentsPath;
    if (!mounted) return;
    final snapshot = editor.stateManager.clipSnapshots(documentsPath);
    final clipState = context.read<ClipEditorBloc>().state;
    final videoDuration = VideoEditorCanvas.overlayHistoryDuration(
      historyClips: snapshot,
      liveDuration: clipState.totalDuration,
    );

    context.read<TimelineOverlayBloc>().add(
      TimelineOverlayItemsUpdate(
        layers: editor.activeLayers,
        filters: editor.stateManager.activeFilters,
        tuneAdjustments: editor.stateManager.activeTuneAdjustments,
        totalVideoDuration: videoDuration,
        audioTracks: editor.stateManager.audioTracks,
        timelineMarkers: editor.stateManager.timelineMarkers,
        captionTrack: editor.stateManager.captionTrack,
        effects: editor.stateManager.videoEffectEntries,
        maxOutputDuration: clipState.maxOutputDuration,
      ),
    );

    // Undo and redo put a 60s recording's cuts back.
    final seriesCuts = VideoEditorCanvas.seriesCutsAfterHistoryChange(
      editor.stateManager.seriesCuts,
      direction: direction,
    );
    if (seriesCuts != null) {
      context.read<ClipEditorBloc>().add(
        ClipEditorSeriesCutsChanged(seriesCuts),
      );
    }

    context.read<VideoEditorEffectsCubit>()
      ..syncBeatSource(
        sounds: editor.stateManager.audioTracks,
        clips: clipState.clips,
        maxOutputDuration: clipState.maxOutputDuration,
      )
      ..syncApplied(editor.stateManager.videoEffectEntries);
    // An Adjust set with highlights, shadows, vibrance or sharpening the
    // history added, changed or removed; the player ignores an unchanged list.
    _syncFrameEffects();

    // A detached clip's file is stored by name, so its sound is found through
    // the documents path, which is known from the first sync on.
    final detachedClips = DetachedClipSound.inLayers(
      editor.activeLayers,
      documentsPath: documentsPath,
    );
    context.read<VideoEditorAudioVisualizerCubit>()
      ..syncSources(
        sounds: editor.stateManager.audioTracks,
        clips: clipState.clips,
        maxOutputDuration: clipState.maxOutputDuration,
        detachedClips: detachedClips,
      )
      ..setActive(
        // A sound credit's equalizer follows the sound as a visualizer does.
        isActive: editor.activeLayers.any(
          (layer) =>
              AudioVisualizerLayerData.isAudioVisualizerLayer(layer) ||
              (SocialStickerData.of(layer)?.listensToSound ?? false),
        ),
      );

    // Reconcile the editor's current history entry with the app clip state.
    // Undo/redo can resurrect a clip removed earlier in the session — its
    // media was already deleted by FileCleanupService, and handing that dead
    // path to the player fails the whole composition (COMPOSITION_ERROR) and
    // freezes the editor. Orphaned clips are filtered out, and an entry whose
    // clips are *all* orphaned is stepped over (rather than left to diverge
    // from, or empty the, native player).
    if (!mounted || _isImportingHistory) return;

    final decision = VideoEditorCanvas.resolveClipSnapshotSync(
      snapshot: snapshot,
      direction: direction,
      canUndo: editor.canUndo,
      canRedo: editor.canRedo,
      didReverse: _orphanStepDidReverse,
    );

    if (!allowOrphanStep) {
      // Generic history-change reconcile: it fires alongside the directional
      // onUndo/onRedo on every navigation, so it neither steps nor touches
      // the walk's reverse-once flag — the directional pass (scheduled in the
      // same frame) owns resolving an orphan-only entry. We only mirror a
      // resolvable entry; an orphan-only or empty one is left to that pass.
      if (decision.op != ClipSnapshotSyncOp.sync) return;
    } else {
      switch (decision.op) {
        case ClipSnapshotSyncOp.skip:
          _orphanStepDidReverse = false;
          return;
        case ClipSnapshotSyncOp.stepBackward:
          _orphanStepDidReverse = _orphanStepDidReverse || decision.reversed;
          editor.undoAction();
          return;
        case ClipSnapshotSyncOp.stepForward:
          _orphanStepDidReverse = _orphanStepDidReverse || decision.reversed;
          editor.redoAction();
          return;
        case ClipSnapshotSyncOp.sync:
          _orphanStepDidReverse = false;
      }
    }

    final clips = decision.resolvableClips;

    if (_skipNextClipSnapshotSync) {
      _skipNextClipSnapshotSync = false;
      return;
    }

    // A split (and any split still queued behind it) drives the clip list
    // optimistically in ClipEditorBloc, one step ahead of the editor
    // history. This snapshot reflects the *previous* split's committed
    // state; mirroring it back now would overwrite the just-applied split —
    // a queued split then silently vanishes and never appears. Skip while a
    // split is in flight; the reconcile that runs once isSplitting clears
    // mirrors the settled clip list to both the clip manager and the bloc.
    if (context.read<ClipEditorBloc>().state.isSplitting) return;

    // Only update if clips actually changed to avoid unnecessary rebuilds
    // and autosave triggers. DivineVideoClip uses reference equality, so
    // we compare the editable properties explicitly.
    final currentClips = ref.read(clipManagerProvider).clips;
    if (VideoEditorCanvas.clipsChanged(currentClips, clips)) {
      ref.read(clipManagerProvider.notifier).replaceClips(clips);
    }
    if (VideoEditorCanvas.clipsChanged(
      context.read<ClipEditorBloc>().state.clips,
      clips,
    )) {
      // Undo/redo restores the clip snapshot after the initial capabilities
      // sync. Publish its beat source too, before the preview sees those clips.
      final maxOutputDuration = context
          .read<ClipEditorBloc>()
          .state
          .maxOutputDuration;
      context.read<VideoEditorEffectsCubit>().syncBeatSource(
        sounds: editor.stateManager.audioTracks,
        clips: clips,
        maxOutputDuration: maxOutputDuration,
      );
      context.read<VideoEditorAudioVisualizerCubit>().syncSources(
        sounds: editor.stateManager.audioTracks,
        clips: clips,
        maxOutputDuration: maxOutputDuration,
        detachedClips: detachedClips,
      );
      context.read<ClipEditorBloc>().add(ClipEditorInitialized(clips));
    }
  }

  /// Places the picture-in-picture layers of the dual-camera takes on the
  /// clips that this session's history does not hold yet.
  ///
  /// Waits for the takes' thumbnails and proofs first: they land on a take
  /// after it was recorded, the editor often opens before that, and a layer
  /// made earlier would keep neither.
  ///
  /// The layers join the session's starting state rather than arriving as an
  /// edit: undo never removes them, and leaving an untouched session does not
  /// ask to save a draft. A session that saves no edit saves no layer either;
  /// its takes are still on their clips, so the next session, or a post
  /// straight from the library, places them again.
  ///
  /// Runs when the session opens and again whenever a take joins it, from the
  /// camera or the clip picker; see [_secondaryCameraPlacement].
  Future<void> _placeSecondaryCameraTakes(
    VideoEditorScope scope,
    VideoEditorMainBloc bloc,
  ) {
    final previous = _secondaryCameraPlacement;
    final placement = _secondaryCameraPlacement = () async {
      try {
        await previous;
      } catch (_) {
        // Logged by the run that failed; this one places what is left.
      }
      await _placeUnplacedSecondaryCameraTakes(scope, bloc);
    }();
    // Done waits for it; see VideoEditorScope.secondaryCameraPlacementNotifier.
    scope.secondaryCameraPlacementNotifier?.value = placement;
    return placement;
  }

  Future<void> _placeUnplacedSecondaryCameraTakes(
    VideoEditorScope scope,
    VideoEditorMainBloc bloc,
  ) async {
    await ref.read(clipManagerProvider.notifier).waitForSecondaryCameraTakes();
    final editor = scope.editor;
    if (!mounted || editor == null) return;

    final placements = secondaryCameraTakeLayers(
      clips: ref.read(clipManagerProvider).clips,
      canvasRenderSize: scope.canvasRenderSize,
      now: DateTime.now(),
      placedTakeIds: editor.stateManager.placedSecondaryCameraTakeIds,
    );
    if (placements.isEmpty) return;

    editor.placeSecondaryCameraLayers(
      [for (final placement in placements) placement.layer],
      [for (final placement in placements) placement.takeId],
    );
    Log.info(
      '🎥 Placed ${placements.length} second-camera take(s) as '
      'picture-in-picture layers',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
    // Placing fired a history change, whose save runs detached; this one is
    // awaited so Done can wait for the layers to be saved.
    await _onStateHistoryChange(scope, bloc);
  }

  /// Places the filters and Adjust sets of the looks clips were recorded with
  /// in each history entry that holds the clips and has not placed them yet;
  /// see `VideoEditorHistoryExtensions.placeCaptureLooks`.
  ///
  /// Runs when the session opens and on every history change, so a take
  /// that joins mid-session, from the camera or the clip picker, gets its
  /// look once the entry that adds it has landed, and only there: undo takes
  /// the take away with its look, and a take the camera drops again never
  /// gets one. A session that saves no edit saves no look either: the looks
  /// stay on their clips, so the next session, or a post straight from the
  /// library, places them again.
  ///
  /// [liveClips] are the clips on the timeline as the session opens; see
  /// `VideoEditorHistoryExtensions.placeCaptureLooks`.
  ///
  /// Returns whether it placed any. Placing fires a history change of its
  /// own, which saves the history.
  bool _placeCaptureLooks(
    VideoEditorScope scope,
    String documentsPath, {
    List<DivineVideoClip> liveClips = const [],
  }) {
    final editor = scope.editor;
    if (!mounted ||
        editor == null ||
        !VideoEditorCanvas.canWriteHistory(
          // The session's own start, not today's draft, which autosave fills
          // in as soon as anything is edited.
          startsFromHistory: _initStateHistory != null,
          isHistoryImported: _isHistoryImported,
        )) {
      return false;
    }
    final placed = editor.placeCaptureLooks(
      documentsPath,
      liveClips: liveClips,
    );
    if (placed.isEmpty) return false;
    Log.info(
      '🎨 Placed the recorded looks of ${placed.length} clip(s) as filters '
      'and Adjust sets',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
    return true;
  }

  /// [_placeCaptureLooks] as the session opens, once the documents path is
  /// known.
  Future<void> _placeCaptureLooksOnOpen(VideoEditorScope scope) async {
    final documentsPath = cachedDocumentsPath ?? await _documentsPath;
    if (!mounted) return;
    _placeCaptureLooks(
      scope,
      documentsPath,
      liveClips: ref.read(clipManagerProvider).clips,
    );
  }

  /// Syncs the draw capabilities from the paint editor to the bloc.
  void _syncDrawCapabilities(VideoEditorScope scope, VideoEditorDrawBloc bloc) {
    final paintEditor = scope.paintEditor;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      bloc.add(
        VideoEditorDrawCapabilitiesChanged(
          canUndo: paintEditor?.canUndo ?? false,
          canRedo: paintEditor?.canRedo ?? false,
        ),
      );
    });
  }

  /// Seeds the tune editor's live preview with the edited set's values via its
  /// public `onChanged` API. The editor seeds itself neutral because set
  /// members carry unique per-instance ids rather than preset ids.
  void _seedTuneEditorPreview(VideoEditorScope scope, String? setId) {
    if (setId == null) return;
    final tuneEditor = scope.tuneEditor;
    final active = scope.editor?.stateManager.activeTuneAdjustments;
    if (tuneEditor == null || active == null) return;
    seedTuneEditorPreview(tuneEditor: tuneEditor, active: active, setId: setId);
  }

  /// Handles state history changes and exports the history to the provider.
  Future<void> _onStateHistoryChange(
    VideoEditorScope scope,
    VideoEditorMainBloc bloc,
  ) async {
    if (_isImportingHistory || !_isInitialized) return;

    // A take that joined with a look gets its set once the entry that adds
    // it has landed. Placing it fires a history change of its own, which
    // does the rest.
    final documentsPath = cachedDocumentsPath ?? await _documentsPath;
    if (!mounted || _placeCaptureLooks(scope, documentsPath)) return;

    final loopCubit = context.read<LoopSuggestionCubit>();
    if (loopCubit.state.request != null) {
      final overlay = context.read<TimelineOverlayBloc>().state;
      final clipState = context.read<ClipEditorBloc>().state;
      loopCubit.compositionChanged(
        scope.requireEditor
            .loopRepairInput(
              clipState.clips,
              audioTracks: overlay.audioTracks,
              timelineMarkers: overlay.timelineMarkers,
              maxOutputDuration: clipState.maxOutputDuration,
            )
            .revision,
      );
    }
    context.read<TextWrapHintCubit>().layersChanged();

    // Directionless: the directional onUndo/onRedo pass owns stepping past an
    // orphan-only entry (this callback fires first, before onUndo/onRedo).
    _syncMainCapabilities(scope, bloc, allowOrphanStep: false);
    final result = await scope.requireEditor.exportStateHistory(
      configs: const ExportEditorConfigs(
        historySpan: .currentAndBackward,
        // We don't minify the state history so it remains readable for
        // ProofMode.
        enableMinify: false,
      ),
    );
    final history = await result.toMap();

    // A session without edits exports no entry. Storing that over a history
    // that holds none changes nothing a draft keeps, but would still delete
    // the rendered video and autosave, rewriting a draft that was only
    // opened (#5956).
    if (!editorHistoryHasEntries(history) &&
        !editorHistoryHasEntries(
          ref.read(videoEditorProvider).editorStateHistory,
        )) {
      return;
    }
    ref.read(videoEditorProvider.notifier).updateEditorStateHistory(history);
  }

  /// Handles the completion of the image editor with parameters.
  ///
  /// Precaches the generated image overlay and triggers video rendering.
  Future<void> _handleEditorComplete(CompleteParameters parameters) async {
    _settleLayerCaptureTracking();
    // The layers are captured; the canvas counts its countdowns down again.
    VideoEditorScope.of(context).layerCaptureNotifier?.value = false;
    Log.info(
      '🎬 Editor complete - starting render (image size: ${parameters.image.length} bytes)',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
    final notifier = ref.read(videoEditorProvider.notifier);
    if (parameters.layers.isNotEmpty && parameters.image.isNotEmpty) {
      try {
        // We only precache the image for the preview on the metadata screen,
        // which is not relevant for rendering.
        await precacheImage(MemoryImage(parameters.image), context);
      } catch (e) {
        Log.warning(
          '🎬 Precache failed, continuing anyway: $e',
          name: 'VideoEditorCanvas',
          category: LogCategory.video,
        );
      }
    }
    notifier.updateEditorEditingParameters(
      parameters.copyWith(
        capturedLayers: withCensorLayers(
          parameters.layers,
          parameters.capturedLayers,
        ),
      ),
    );
    // Hold the export encoder back until [_handleDone] has released the preview
    // decoder (after the metadata screen covers the editor), so the two never
    // contend for the device's scarce hardware codecs (see #5522). The gate is
    // created by [_handleDone], which always runs first.
    await (_decoderReleaseGate?.future ?? Future<void>.value());
    if (!_isMetadataRouteActive) {
      notifier.setProcessing(false);
      return;
    }
    _runDetached(notifier.startRenderVideo(), 'start final render');
  }

  /// Handles the done action from the main editor.
  ///
  /// Navigates to the metadata screen and, once it has finished covering the
  /// editor ([awaitPushTransition]), releases the preview decoder off-screen and
  /// opens [_decoderReleaseGate] so [_handleEditorComplete] only then starts the
  /// export encoder — the two must never contend (see #5522). Rebuilds the
  /// player at the same position on return, resuming playback only if it was
  /// playing before. Mirrors `openVideoEditorFromRecorder`; audio sync handled
  /// by listener.
  Future<void> _handleDone() async {
    Log.info(
      '🎬 Done pressed - navigating to metadata screen',
      name: 'VideoEditorCanvas',
      category: LogCategory.video,
    );
    final done = ++_doneGeneration;
    // A collaborative room's part goes back to its room, not to a post.
    final part = ref.read(collabRoomPartProvider);
    final partRoomId = part != null && part.isActive ? part.roomId : null;
    // A published series edited as one video is saved, not posted.
    final savesOnly = ref.read(clipManagerProvider).savesOnly;
    // Taken first, while the video still shows.
    final host = EditorMetadataFlightHost.maybeOf(context);
    final flight = partRoomId == null && !savesOnly ? host?.takeOff() : null;
    // A stop-motion composition has no native player — its playback is
    // [_stopMotionClock], whose playing state lives in the bloc. Read before
    // _stopMotionClock.pause() below clears it.
    final wasPlaying = _usesStopMotionClock
        ? context.read<VideoEditorMainBloc>().state.isPlaying
        : (_videoPlayer?.state.isPlaying ?? false);
    final resumePosition = context
        .read<VideoEditorMainBloc>()
        .state
        .currentPosition;
    // The stop-motion clock (and its audio engine) is widget-driven, not part
    // of the native player teardown below — without this the sounds keep
    // playing under the metadata screen.
    if (_usesStopMotionClock) _stopMotionClock.pause();
    ref.read(videoEditorProvider.notifier).setProcessing(true);
    // Seams and speed bodies only serve the preview; still encoding, they hold
    // the export back on platforms that run one encode at a time (#10142).
    // So do the videos a stop-motion composition plays for its effects.
    _composition.suspendRenders();
    _stopMotionPreviews.suspendRenders();
    final scope = VideoEditorScope.of(context);
    // Until the capture is in, the layers show what goes into the frames: a
    // countdown its date rather than the time left it counts down on the
    // canvas. The capture waits for the frame that draws it.
    final layerCapture = scope.layerCaptureNotifier?..value = true;
    _trackLayerCapture();

    // Delegate the cover-transition wait to the screen: its context sits above
    // this canvas's nested `Navigator`, so the editor route's secondaryAnimation
    // is actually driven by the push (the canvas context resolves to the inner
    // route, which the outer push never animates). Falls back to the canvas
    // context — timeout-bounded — when the scope didn't provide it.
    final awaitCover = scope.awaitPushCoverTransition;
    final previewReleased = scope.previewReleasedNotifier;
    final gate = _decoderReleaseGate = Completer<void>();
    _isMetadataRouteActive = true;
    final navigation = context.push(
      partRoomId != null
          ? RoutePaths.collabRoomPartFor(partRoomId)
          : savesOnly
          ? SeriesVideoSaveScreen.path
          : VideoMetadataScreen.pathForDraft(
              isStopMotion: _isStopMotionComposition,
            ),
      extra: flight,
    );
    try {
      await (flight?.covered.timeout(
            VideoEditorConstants.coverTransitionTimeout,
            onTimeout: () {},
          ) ??
          awaitCover?.call() ??
          awaitPushTransition(
            context,
            timeout: VideoEditorConstants.coverTransitionTimeout,
          ));
      await VideoEditorCanvas.releaseDecodersForExport([
        _releasePlayer,
        () => _releaseDetachedClipPlayers(previewReleased),
      ]);
    } finally {
      // Always open the gate so the render can never wedge, even if the release
      // throws.
      if (!gate.isCompleted) gate.complete();
    }

    try {
      await navigation;
    } finally {
      _isMetadataRouteActive = false;
      // A capture that failed never reaches [_handleEditorComplete].
      _settleLayerCaptureTracking();
      if (mounted) layerCapture?.value = false;
    }
    if (!mounted) return;
    try {
      await _resumeAfterMetadata(
        done: done,
        wasPlaying: wasPlaying,
        resumePosition: resumePosition,
        previewReleased: previewReleased,
      );
    } finally {
      if (flight != null) {
        _runDetached(host!.handBack(flight), 'show the video again');
      }
    }
  }

  /// Rebuilds the preview at [resumePosition] once the editor is back from the
  /// metadata screen, and lets it play on if it [wasPlaying].
  Future<void> _resumeAfterMetadata({
    required int done,
    required bool wasPlaying,
    required Duration resumePosition,
    required ValueNotifier<bool>? previewReleased,
  }) async {
    // Stop-motion has no player to rebuild (_clipPaths is empty, which the
    // guard below would take as "nothing to resume"); restarting
    // [_stopMotionClock] is the whole resume, apart from the detached clips.
    if (_usesStopMotionClock && wasPlaying && _mayStartPlayback) {
      _stopMotionClock.play(from: resumePosition);
    }
    final isLatestDone = await VideoEditorCanvas.isLatestDoneAfterRender(
      done: done,
      latestDone: () => _doneGeneration,
      waitForRenderIdle: ref
          .read(videoEditorProvider.notifier)
          .waitForRenderIdle,
    );
    // A later Done started another export, which needs the decoders now; its
    // own return reopens the players.
    if (!mounted || !isLatestDone) return;
    final isOnPlayer = await _reopenPlayers(
      ref.read(clipManagerProvider).clips,
      startPosition: resumePosition,
      previewReleased: previewReleased,
    );
    if (!isOnPlayer) return;
    if (mounted && wasPlaying) {
      await _videoPlayer?.play();
    }
    // Until then the canvas shows the clip's first frame.
    await _videoPlayer?.firstFrameRendered.timeout(
      VideoEditorConstants.previewFirstFrameTimeout,
      onTimeout: () => false,
    );
  }

  /// Keeps an [InterruptedRenderMonitor] marker open while pro_image_editor
  /// captures the layers after Done.
  ///
  /// The capture rasterizes every layer at export resolution before any render
  /// starts, so a process killed there is outside every tracked render and
  /// left no trace at all (#10071). The marker reports it on the next launch.
  void _trackLayerCapture() {
    final editor = VideoEditorScope.of(context).editor;
    final layers = editor?.activeLayers;
    if (editor == null || layers == null || layers.isEmpty) return;
    final body = editor.sizesManager.bodySize;
    final pixelRatio = editor.configs.imageGeneration.customPixelRatio;
    _settleLayerCaptureTracking();
    _closeLayerCaptureMarker = InterruptedRenderMonitor.begin(
      taskId: 'editor_layer_capture',
      kind: 'editor_layer_capture',
      details: {
        'layers': layers.length,
        'textLayers': layers.whereType<TextLayer>().length,
        'paintLayers': layers.whereType<PaintLayer>().length,
        'widgetLayers': layers.whereType<WidgetLayer>().length,
        'detachedClips': layers
            .where(DetachedClipLayerData.isDetachedClipLayer)
            .length,
        'maxScale': layers
            .map((layer) => layer.scale)
            .reduce(max)
            .toStringAsFixed(2),
        'body': '${body.width.round()}x${body.height.round()}',
        'pixelRatio': pixelRatio?.toStringAsFixed(2) ?? 'device',
      },
    );
  }

  void _settleLayerCaptureTracking() {
    _closeLayerCaptureMarker?.call();
    _closeLayerCaptureMarker = null;
  }

  @override
  Widget build(BuildContext context) {
    final scope = VideoEditorScope.of(context);

    // BLOCs
    final bloc = context.read<VideoEditorMainBloc>();
    final drawBloc = context.read<VideoEditorDrawBloc>();

    // Riverpod
    final clip = ref.watch(
      clipManagerProvider.select((s) => s.firstClipOrNull),
    );
    if (clip == null) return const SizedBox.shrink();

    final editorStateHistory = ref.read(
      videoEditorProvider.select((s) => s.editorStateHistory),
    );
    _initStateHistory = VideoEditorCanvas.resolveInitStateHistory(
      isEditorMounted: scope.editorKey.currentState != null,
      current: _initStateHistory,
      editorStateHistory: editorStateHistory,
    );
    final targetAspectRatio = clip.targetAspectRatio;

    // A dual-camera take that joins the composition mid-session, from the
    // camera or the clip picker, gets its window like those the session
    // opened with. Until the session can write its history, its own first
    // placement picks the take up.
    ref.listen<List<String>>(
      clipManagerProvider.select(
        (s) => [for (final c in s.clips) ?c.secondaryCamera?.clip.id],
      ),
      (previous, takeIds) {
        final joined = takeIds.where((id) => !(previous ?? []).contains(id));
        if (joined.isEmpty ||
            !_isInitialized ||
            !VideoEditorCanvas.canWriteHistory(
              // The session's own start, not today's draft, which autosave
              // fills in as soon as anything is edited.
              startsFromHistory: _initStateHistory != null,
              isHistoryImported: _isHistoryImported,
            )) {
          return;
        }
        _runDetached(
          _placeSecondaryCameraTakes(scope, bloc),
          'place joined dual-camera takes',
        );
      },
    );

    // Reinitialize the player when clip paths change.
    // Uses a custom equality check because List uses reference equality by
    // default, which would cause the listener to fire on every provider
    // rebuild even when the paths haven't actually changed.
    ref.listen<List<String>>(
      clipManagerProvider.select(
        (s) => s.clips
            .map((c) => c.video?.file?.path)
            .whereType<String>()
            .toList(),
      ),
      (previous, clipPaths) {
        if (listEquals(previous, clipPaths)) return;

        // If only the order changed (reorder), the BlocListener below
        // calls setClips with startPosition — no full reinit needed.
        final prevSorted = previous != null
            ? ([...previous]..sort())
            : <String>[];
        final currSorted = [...clipPaths]..sort();
        if (listEquals(prevSorted, currSorted)) return;

        _onClipPathsChanged(clipPaths);
      },
    );

    // A stop-motion composition on the native player plays videos of its
    // stills, which an edit to them outdates.
    ref.listen<List<String?>>(
      clipManagerProvider.select(
        (s) => s.clips.map(StopMotionPreviewRenderService.keyOf).toList(),
      ),
      (previous, current) {
        if (listEquals(previous, current)) return;
        _onStopMotionFramesChanged();
      },
    );

    // Update native player clip boundaries when trim times change.
    ref.listen<List<(Duration, Duration)>>(
      clipManagerProvider.select(
        (s) => s.clips.map((c) => (c.trimStart, c.trimEnd)).toList(),
      ),
      (previous, current) {
        if (listEquals(previous, current)) return;

        final clips = ref.read(clipManagerProvider).clips;
        // Skip when there are no clips left (e.g. clearAll during
        // teardown). Sending `setClips([])` to the native player
        // builds a composition with `renderSize == .zero` on iOS,
        // which crashes `AVPlayerItem.setVideoComposition:`.
        if (clips.isEmpty || !_isPlayerInitialized) return;
        final currentPosition = context
            .read<VideoEditorMainBloc>()
            .state
            .currentPosition;

        // Pin so a reset report from loading the seam-aware composition
        // doesn't snap the playhead back while paused.
        _pendingSeekTarget = currentPosition;
        final generation = _beginClipLoad();
        _runDetached(
          _setClipsForGeneration(generation, _videoPlayer, [
            ..._composition.buildPlayerClips(clips),
          ], startPosition: _composition.timelineToPlayer(currentPosition)),
          'reload trimmed clips',
        );
        _composition.ensureSeamsRendered(clips);
        _composition.ensureSpeedClipsRendered(clips);
      },
    );

    // Update native player speeds when any clip's playback speed or speed
    // ramp changes, and swap in a blended or plain speed body when smooth
    // slow motion is switched. VideoSpeedRamp overrides `==`, so the record
    // comparison detects a reshaped curve.
    ref.listen<List<(double?, VideoSpeedRamp?, bool)>>(
      clipManagerProvider.select(
        (s) => s.clips
            .map((c) => (c.playbackSpeed, c.speedRamp, c.blendsFrames))
            .toList(),
      ),
      (previous, current) {
        if (listEquals(previous, current)) return;

        final clips = ref.read(clipManagerProvider).clips;
        if (clips.isEmpty || !_isPlayerInitialized) return;
        // The clip-sync reload for the same edit has remapped the playhead
        // onto the same source frame; the bloc may not have processed it yet.
        final currentPosition = _takeSpeedRemap(
          context.read<VideoEditorMainBloc>().state.currentPosition,
        );

        // Pin so a reset report from loading the seam-aware composition
        // doesn't snap the playhead back while paused.
        _pendingSeekTarget = currentPosition;
        final generation = _beginClipLoad();
        _runDetached(
          _setClipsForGeneration(generation, _videoPlayer, [
            ..._composition.buildPlayerClips(clips),
          ], startPosition: _composition.timelineToPlayer(currentPosition)),
          'reload speed-adjusted clips',
        );
        _composition.ensureSeamsRendered(clips);
        _composition.ensureSpeedClipsRendered(clips);
      },
    );

    // Rebuild the native composition when any clip's transition changes so the
    // preview reflects the chosen dissolve/fade/slide. ClipTransition overrides
    // `==`, so the Object? element comparison detects real changes.
    ref.listen<List<Object?>>(
      clipManagerProvider.select(
        (s) => s.clips.map((c) => c.transition).toList(),
      ),
      (previous, current) {
        if (listEquals(previous, current)) return;

        final clips = ref.read(clipManagerProvider).clips;
        if (clips.isEmpty || !_isPlayerInitialized) return;
        final currentPosition = context
            .read<VideoEditorMainBloc>()
            .state
            .currentPosition;

        _runDetached(
          _swapComposition(clips, timelineStartPosition: currentPosition),
          'reload transition-adjusted clips',
        );
        _composition.ensureSeamsRendered(clips);
        _composition.ensureSpeedClipsRendered(clips);
      },
    );

    // Listen for playback control requests from BLoC
    final editor = MultiBlocListener(
      listeners: [
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (previous, current) =>
              previous.isEditingClipMotion != current.isEditingClipMotion,
          listener: (context, state) {
            _composition.setClipMotionEditing(
              isEditing: state.isEditingClipMotion,
            );
            // Only transitions differ between the two compositions; without
            // one, a reload would just drop the editor's own seek.
            final clips = context.read<ClipEditorBloc>().state.clips;
            if (clips.any((clip) => clip.transition != null)) {
              _resyncPlayerClips();
            }
          },
        ),
        // A text selected in the timeline keeps the toolbar's wrap hint up.
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) =>
              previous.selectedItemId != current.selectedItemId,
          listener: (context, state) {
            final selectedId = state.selectedItemId;
            final selected = selectedId == null
                ? null
                : scope.editor?.activeLayers
                      .where((layer) => layer.id == selectedId)
                      .firstOrNull;
            context.read<TextWrapHintCubit>().layerSelected(
              textWrapHintLayerIdOf(selected),
            );
          },
        ),
        BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
          listenWhen: (previous, current) =>
              !listEquals(
                previous.previewCustomEffects,
                current.previewCustomEffects,
              ) ||
              !listEquals(previous.beats, current.beats),
          listener: (context, state) => _syncFrameEffects(),
        ),
        // An effect that is not in the app shows as soon as its file is here.
        BlocListener<EffectCatalogCubit, EffectCatalogState>(
          listenWhen: (previous, current) =>
              context
                  .read<VideoEditorEffectsCubit>()
                  .state
                  .previewCustomEffects
                  .any(
                    (effect) =>
                        isRemoteLookId(effect.id) ||
                        isRemoteShaderId(effect.id),
                  ) &&
              (previous.tablePaths != current.tablePaths ||
                  previous.shaderPaths != current.shaderPaths ||
                  previous.catalog != current.catalog),
          listener: (context, state) => _syncFrameEffects(),
        ),
        // An effect that follows the sound needs it read.
        BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
          listenWhen: (previous, current) =>
              previous.needsSoundLevels != current.needsSoundLevels,
          listener: (context, state) => context
              .read<VideoEditorAudioVisualizerCubit>()
              .setNeededByEffects(isNeeded: state.needsSoundLevels),
        ),
        // The Divine effects that follow the sound grow and shrink with it on
        // the native player.
        BlocListener<
          VideoEditorAudioVisualizerCubit,
          VideoEditorAudioVisualizerState
        >(
          listenWhen: (previous, current) =>
              previous.effectSoundLevels != current.effectSoundLevels &&
              context
                  .read<VideoEditorEffectsCubit>()
                  .state
                  .previewCustomEffects
                  .any((effect) => customVideoEffectSoundBand(effect) != null),
          listener: (context, state) => _syncFrameEffects(),
        ),
        // A shape mask is drawn on the clip under the playhead before its
        // keyframes move it, so it is moved back by them (see
        // _frameEffectMaskPieces); motion without a transition does not
        // reload the player, which would hand the effects over again.
        BlocListener<ClipEditorBloc, ClipEditorState>(
          listenWhen: (previous, current) =>
              VideoEditorCanvas.clipMotionChanged(
                previous.clips,
                current.clips,
              ) &&
              context
                  .read<VideoEditorEffectsCubit>()
                  .state
                  .previewCustomEffects
                  .any((effect) => effect.shapeMask != null),
          listener: (context, state) => _syncFrameEffects(),
        ),
        // A stop-motion composition plays these editors' effects on the
        // native player, from videos assembled ahead of the first pick.
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (previous, current) =>
              previous.openSubEditor != current.openSubEditor &&
              (current.openSubEditor == SubEditorType.effects ||
                  current.openSubEditor == SubEditorType.tune),
          listener: (context, state) => _prepareStopMotionVideos(),
        ),
        // The Adjust editor previews its highlights, shadows, vibrance and
        // sharpening sliders on the native player while it is open.
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (previous, current) =>
              (previous.openSubEditor == SubEditorType.tune) !=
              (current.openSubEditor == SubEditorType.tune),
          listener: (context, state) => _syncFrameEffects(),
        ),
        // Only these kinds reach the player; the others are colour matrices.
        BlocListener<VideoEditorTuneBloc, VideoEditorTuneState>(
          listenWhen: (previous, current) => adjustVideoEffectKinds.any(
            (kind) => previous.values[kind] != current.values[kind],
          ),
          listener: (context, state) => _syncFrameEffects(),
        ),
        // Moving or trimming an Adjust bar retimes its set without a history
        // entry, so the player's windows follow the bars instead.
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) =>
              !identical(previous.items, current.items) &&
              !listEquals(_tuneWindows(previous), _tuneWindows(current)),
          listener: (context, state) => _syncFrameEffects(),
        ),
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) {
            _isTrimmingLayer = previous.trimmingItemId != null;
            return previous.trimPosition != current.trimPosition &&
                _isTrimmingLayer;
          },
          listener: (context, state) {
            // trimPosition is null on the release emit — skip to preserve
            // _lastLayerTrimPosition for the end-listener below.
            final position = state.trimPosition;
            if (position == null) return;
            _lastLayerTrimPosition = position;
            _runDetached(_onSeekRequested(position), 'seek layer trim');
          },
        ),
        // Sync scrubber once at gesture end (not mid-drag) to avoid
        // premature scrubber jumps while the seek is still in flight.
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) =>
              previous.trimmingItemId != null && current.trimmingItemId == null,
          listener: (context, _) {
            final position = _lastLayerTrimPosition;
            _lastLayerTrimPosition = null;
            if (position == null) return;
            _lastReportedPosition = position;
            context.read<VideoEditorMainBloc>().add(
              VideoEditorPositionChanged(position),
            );
          },
        ),
        // Live seek while a layer item is dragged: follow its startTime.
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) {
            _isDraggingLayer = current.draggingItemId != null;
            return previous.dragPosition != current.dragPosition &&
                current.dragPosition != null;
          },
          listener: (context, state) {
            final position = state.dragPosition;
            if (position == null) return;
            _lastLayerDragPosition = position;
            _runDetached(_onSeekRequested(position), 'seek dragged layer');
          },
        ),
        // Sync scrubber once at drag end (not mid-drag).
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) =>
              previous.draggingItemId != null && current.draggingItemId == null,
          listener: (context, _) {
            final position = _lastLayerDragPosition;
            _lastLayerDragPosition = null;
            if (position == null) return;
            _lastReportedPosition = position;
            context.read<VideoEditorMainBloc>().add(
              VideoEditorPositionChanged(position),
            );
          },
        ),
        BlocListener<ClipEditorBloc, ClipEditorState>(
          // Swap to single-clip (untrimmed) view on trim start so
          // trimPosition seeks the correct frame.
          listenWhen: (previous, current) =>
              previous.trimmingClipId != current.trimmingClipId,
          listener: (context, state) {
            _isTrimmingClip = state.trimmingClipId != null;
            if (state.trimmingClipId == null || !_isPlayerInitialized) return;
            final clip = state.clips.firstWhere(
              (c) => c.id == state.trimmingClipId,
            );
            final path = clip.video?.file?.path;
            if (path == null) return;
            // Composition swap: invalidate in-flight seeks and release _isSeeking.
            _seekEpoch++;
            _pendingSeekPosition = null;
            _pendingSeekPlayTime = null;
            _isSeeking = false;
            _runDetached(
              _setClipsSafely(_videoPlayer, [
                VideoClip(
                  uri: path,
                  end: clip.duration,
                  volume: clip.volume,
                  equalizer: clip.equalizer.toPlayerEqualizer(),
                  playbackSpeed: clip.averagePlaybackSpeed,
                ),
              ]),
              'show clip trim preview',
            );
          },
        ),
        BlocListener<ClipEditorBloc, ClipEditorState>(
          // Live preview seek while a clip trim handle is dragged.
          listenWhen: (previous, current) =>
              current.trimmingClipId != null &&
              previous.trimPosition != current.trimPosition &&
              current.trimPosition != null,
          listener: (context, state) {
            final clipId = state.trimmingClipId;
            final sourcePosition = state.trimPosition;
            if (clipId == null || sourcePosition == null) return;

            _lastTrimClipId = clipId;
            _lastTrimPositionInClip = sourcePosition;
            final playTimePosition = clipSourcePositionToTimelinePosition(
              state.clips,
              clipId: clipId,
              sourcePosition: sourcePosition,
            );
            _runDetached(
              _onSeekRequested(
                sourcePosition,
                playTimePosition: playTimePosition,
              ),
              'seek clip trim',
            );
          },
        ),
        // Re-export state history when an overlay item drag or trim
        // ends so the updated positions are persisted for ProofMode.
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) =>
              (previous.draggingItemId != null &&
                  current.draggingItemId == null) ||
              (previous.trimmingItemId != null &&
                  current.trimmingItemId == null),
          listener: (context, state) {
            _runDetached(
              _onStateHistoryChange(scope, bloc),
              'persist overlay history',
            );
          },
        ),
        // Sync native audio tracks when audio sources change
        // (sound added/removed/volume-changed) or a sound item is
        // dragged/trimmed.
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) {
            // Audio sources changed (add / remove / replace).
            if (previous.audioTracks != current.audioTracks) return true;

            // Audio track volume changed (user action).
            //
            // AudioEvent equality is identity-based (excludes volume), so
            // Equatable cannot detect a volume-only change via the
            // audioTracks list. audioTracksRevision is incremented by
            // user-driven audio volume change events to make the state
            // distinct and force the listener to fire here.
            if (previous.audioTracksRevision != current.audioTracksRevision) {
              return true;
            }

            // Audio track volume restored by undo/redo.
            //
            // audioTracksPlayerRevision is incremented in _onUpdateItems
            // when volumes differ from the current state (undo/redo path).
            // It is intentionally separate from audioTracksRevision so the
            // write-to-history listener does NOT fire and create a spurious
            // history entry.
            if (previous.audioTracksPlayerRevision !=
                current.audioTracksPlayerRevision) {
              return true;
            }

            // Sound item drag/trim ended.
            final dragEnded =
                previous.draggingItemId != null &&
                current.draggingItemId == null;
            final trimEnded =
                previous.trimmingItemId != null &&
                current.trimmingItemId == null;
            if (!dragEnded && !trimEnded) return false;

            final changedId =
                previous.draggingItemId ?? previous.trimmingItemId;
            final item = current.items
                .where((i) => i.id == changedId)
                .firstOrNull;
            return item?.type == TimelineOverlayType.sound;
          },
          listener: (context, state) {
            _runDetached(_syncAudioTracks(), 'sync changed audio tracks');
          },
        ),
        // Persist audio track volume changes to the ProImageEditor undo
        // history. Both this listener and the clipsVolumeRevision listener
        // below call _scheduleVolumeHistoryWrite, which coalesces concurrent
        // revision bumps (e.g. mute-all toggle) into a single combined undo
        // point instead of two separate entries.
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) =>
              previous.audioTracksRevision != current.audioTracksRevision,
          listener: (context, state) {
            _scheduleVolumeHistoryWrite();
          },
        ),
        BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
          listenWhen: (previous, current) =>
              previous.timelineMarkersRevision !=
              current.timelineMarkersRevision,
          listener: (context, state) {
            scope.requireEditor.setTimelineMarkers(state.timelineMarkers);
          },
        ),
        // Moving, adding or removing a cut of a 60s recording is an undo
        // step of its own.
        BlocListener<ClipEditorBloc, ClipEditorState>(
          listenWhen: (previous, current) =>
              previous.seriesCutsRevision != current.seriesCutsRevision,
          listener: (context, state) {
            scope.requireEditor.setSeriesCuts(state.seriesCuts);
          },
        ),
        // A reverse or a stabilization swaps the clip's file for a new one
        // with new trims, so the player loads the clips again.
        BlocListener<ClipEditorBloc, ClipEditorState>(
          listenWhen: VideoEditorCanvas._clipFileReplaced,
          listener: (context, state) async {
            if (state.clips.isEmpty || !_isPlayerInitialized) return;

            _skipNextClipSnapshotSync = true;
            ref.read(clipManagerProvider.notifier).replaceClips(state.clips);

            final currentPosition = context
                .read<VideoEditorMainBloc>()
                .state
                .currentPosition;

            _seekEpoch++;
            _pendingSeekPosition = null;
            _pendingSeekPlayTime = null;
            final generation = _beginClipLoad();
            _isSeeking = true;
            final ownerEpoch = _seekEpoch;
            var holdsSeek = true;
            void releaseSeek() {
              if (!holdsSeek) return;
              holdsSeek = false;
              if (_seekEpoch == ownerEpoch) {
                _isSeeking = false;
              }
            }

            try {
              await _setClipsForGeneration(
                generation,
                _videoPlayer,
                [..._composition.buildPlayerClips(state.clips)],
                startPosition: _composition.timelineToPlayer(currentPosition),
                editorClips: state.clips,
                onBeforeReady: () {
                  if (mounted && _seekEpoch == ownerEpoch) {
                    _lastReportedPosition = currentPosition;
                    _pendingSeekTarget = currentPosition;
                    _setLayerPlayTime(currentPosition);
                  }
                  releaseSeek();
                },
              );
            } finally {
              releaseSeek();
            }
          },
        ),
        // Update native player clip boundaries when trim handle is
        // released or for non-trim clip changes (reorder, add, remove).
        // Reverse completion is handled by the dedicated listener above.
        BlocListener<ClipEditorBloc, ClipEditorState>(
          listenWhen: (previous, current) {
            // Reverse and stabilize completion are handled by the dedicated
            // listener above.
            if (VideoEditorCanvas._clipFileReplaced(previous, current)) {
              return false;
            }
            final shouldSync =
                VideoEditorCanvas.shouldSyncPlayerForClipStateChange(
                  previous: previous,
                  current: current,
                );
            if (shouldSync) _clipsBeforeSync = previous.clips;
            return shouldSync;
          },
          listener: (context, state) async {
            // See note on the trim-times listener above: skip empty
            // clip lists to avoid crashing the iOS native player.
            if (state.clips.isEmpty || !_isPlayerInitialized) return;

            // A still edit lands here before the clip manager follows. The
            // native player's videos no longer show these stills, and a
            // reload would hand it a composition without them, so the
            // preview goes back to the stills now.
            if (_playsStopMotionNatively &&
                !_stopMotionPreviews.hasStandIns(state.clips)) {
              _runDetached(
                _leaveNativeStopMotionPlayback(),
                'return stop-motion to its edited stills',
              );
              return;
            }

            // Seek to the trim handle's release point when restoring the
            // composite, or keep a sped-up / slowed-down clip on its frame.
            final trimEndPosition = _consumeTrimEndStartPosition(state.clips);
            final speedRemapPosition = trimEndPosition == null
                ? _remapPlayheadForSpeedChange(
                    state.clips,
                    bloc.state.currentPosition,
                  )
                : null;
            final startPosition =
                trimEndPosition ??
                speedRemapPosition ??
                bloc.state.currentPosition;
            // Sync so subsequent re-emits read the post-seek position.
            if (trimEndPosition != null) {
              bloc.add(VideoEditorPositionChanged(trimEndPosition));
            }
            if (speedRemapPosition != null) {
              bloc.add(VideoEditorPositionChanged(speedRemapPosition));
              _setLayerPlayTime(speedRemapPosition);
            }

            // Composition swap back — invalidate in-flight single-clip seeks.
            _composition.ensureSeamsRendered(state.clips);
            _seekEpoch++;
            _pendingSeekPosition = null;
            _pendingSeekPlayTime = null;
            final generation = _beginClipLoad();
            // Claim _isSeeking under the new epoch; try/finally ensures
            // release even if setClips throws.
            _isSeeking = true;
            final ownerEpoch = _seekEpoch;
            var holdsSeek = true;
            void releaseSeek() {
              if (!holdsSeek) return;
              holdsSeek = false;
              if (_seekEpoch == ownerEpoch) {
                _isSeeking = false;
              }
            }

            try {
              await _setClipsForGeneration(
                generation,
                _videoPlayer,
                [..._composition.buildPlayerClips(state.clips)],
                startPosition: _composition.timelineToPlayer(startPosition),
                editorClips: state.clips,
                onBeforeReady: () {
                  if (mounted && _seekEpoch == ownerEpoch) {
                    _lastReportedPosition = startPosition;
                    _pendingSeekTarget = startPosition;
                    VideoEditorCanvas.syncPositionAfterTrimRelease(
                      mainBloc: bloc,
                      proVideoController: _proVideoController,
                      startPosition: startPosition,
                      trimEndAlreadyDispatched: trimEndPosition != null,
                    );
                  }
                  releaseSeek();
                },
              );
            } finally {
              releaseSeek();
            }
          },
        ),
        // Persist clip volume changes to the ProImageEditor undo history.
        // Both this listener and the audioTracksRevision listener above
        // call _scheduleVolumeHistoryWrite, which coalesces concurrent
        // revision bumps (e.g. mute-all toggle) into a single combined undo
        // point instead of two separate entries.
        BlocListener<ClipEditorBloc, ClipEditorState>(
          listenWhen: (previous, current) =>
              previous.clipsVolumeRevision != current.clipsVolumeRevision,
          listener: (context, state) {
            _scheduleVolumeHistoryWrite();
          },
        ),
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (previous, current) =>
              previous.isExternalPauseRequested !=
              current.isExternalPauseRequested,
          listener: (context, state) {
            _onExternalPauseChanged(isPaused: state.isExternalPauseRequested);
          },
        ),
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (previous, current) =>
              previous.isVoiceOverPreview != current.isVoiceOverPreview,
          listener: (context, state) {
            _onVoiceOverPreviewChanged(isActive: state.isVoiceOverPreview);
          },
        ),
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (previous, current) =>
              previous.playbackRestartCounter != current.playbackRestartCounter,
          listener: (context, state) {
            _onPlaybackRestartRequested();
          },
        ),
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (previous, current) =>
              previous.playbackToggleCounter != current.playbackToggleCounter,
          listener: (context, state) {
            _onPlaybackToggleRequested();
          },
        ),
        BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
          listenWhen: (previous, current) =>
              previous.seekCounter != current.seekCounter,
          listener: (context, state) {
            _runDetached(_onSeekRequested(state.seekPosition), 'seek timeline');
          },
        ),
      ],
      // The interactive affordances live in our own overlays, which are
      // scaffold siblings of this canvas, so excluding this subtree costs a
      // screen reader nothing it cannot reach elsewhere. Two things inside it
      // are labelled, and both have an equivalent outside:
      //
      //  - Sticker layers. addLayer puts our own VideoEditorSticker in here
      //    (video_editor_screen.dart), and it carries a Semantics label; the
      //    stickerWidgetLoader rebuilds it on draft reopen. The timeline strip
      //    announces the same description, pinned by
      //    video_editor_timeline_positioned_item_test.dart.
      //  - The package's own Tooltip-labelled layer buttons, on desktop web
      //    only: layerInteraction.selectable defaults to `auto`, which resolves
      //    to `isDesktop`, so they never build on iOS or Android. Where they do,
      //    the timeline controls carry the same delete action.
      //
      // Re-check that before enabling videoEditor.showControls, returning a real
      // widget from any appBar / bottomBar slot, pinning selectable to enabled,
      // or putting a labelled widget in bodyItems or a layer — each can add a
      // control here with no equivalent outside. No test can catch it for you:
      // mounting the editor needs a live video pipeline.
      child: ExcludeSemantics(
        child: ProImageEditor.video(
          _proVideoController,
          key: scope.editorKey,
          configs: ProImageEditorConfigs(
            heroTag: _heroTag,
            layerInteraction: LayerInteractionConfigs(
              widgets: LayerInteractionWidgets(
                layerBuilder: (_, layer, child) =>
                    VideoEditorLayerRemovePull(layer: layer, child: child),
              ),
            ),
            theme: Theme.of(context),
            stateHistory: StateHistoryConfigs(
              initStateHistory: _initStateHistory,
            ),
            imageGeneration: ImageGenerationConfigs(
              outputFormat: .png,
              enableBackgroundGeneration: false,
              enableUseOriginalBytes: false,
              // Disabled in debug mode: combined RAM usage from the editor
              // and MediaKit (background) causes crashes on hot-reload.
              // Release builds are unaffected.
              enableIsolateGeneration: kReleaseMode,
              processorConfigs: const ProcessorConfigs(
                numberOfBackgroundProcessors: 3,
                processorMode: .limit,
                initializationDelay:
                    VideoEditorConstants.isolatesInitialisationDelay,
              ),
              customPixelRatio: max(
                1,
                max(
                  VideoEditorConstants.quality.resolution.height /
                      widget.renderSize.height,
                  VideoEditorConstants.quality.resolution.width /
                      widget.renderSize.width,
                ),
              ),
              layerCapturePixelRatio: capturePixelRatioForLayer,
            ),
            mainEditor: MainEditorConfigs(
              enableZoom: true,
              interactiveViewerClipBehavior: .none,
              safeArea: const EditorSafeArea.none(),
              style: MainEditorStyle(
                uiOverlayStyle: VideoEditorConstants.uiOverlayStyleFor(
                  context.vineColors,
                ),
                background: context.vineColors.surfaceContainerHigh,
              ),
              captureLayersOnDone: true,
              captureImageOnDone: false,
              // A drawing is one vector layer per stroke, and Impeller keeps
              // nothing between frames, so every repaint re-strokes all of
              // them — during playback that is every frame. With hundreds of
              // strokes that is the whole frame budget (#8032). Static paint
              // layers are drawn from a cached composite instead; a layer
              // selected, dragged or scaled on the canvas renders live.
              // Retiming a layer on the timeline keeps it cached: its time
              // window is not part of the cache key.
              enablePaintLayerRasterCache: true,
              widgets: MainEditorWidgets(
                appBar: (_, _) => null,
                bottomBar: (_, _, key) => null,
                removeLayerArea: (key, _, _, _) => SizedBox.shrink(key: key),
                bodyItems: (editor, rebuildStream) {
                  return [
                    ReactiveWidget(
                      builder: (context) => const _PastExportEndDim(),
                      stream: rebuildStream,
                    ),
                    ReactiveWidget(
                      builder: (context) => VideoEditorFeedPreviewOverlay(
                        targetAspectRatio: targetAspectRatio.value,
                        isFeedPreviewVisible: editor.isLayerBeingTransformed,
                      ),
                      stream: rebuildStream,
                    ),
                    ReactiveWidget(
                      builder: (context) => CollabRoomCellGuide(
                        frameAspectRatio: targetAspectRatio.value,
                      ),
                      stream: rebuildStream,
                    ),
                    ReactiveWidget(
                      builder: (context) {
                        final selected = editor.selectedLayer;
                        return InteractiveCardSafeAreaGuide(
                          isVisible:
                              editor.isLayerBeingTransformed &&
                              selected != null &&
                              isInteractiveCardLayer(selected),
                          targetAspectRatio: targetAspectRatio.value,
                          fittedBoxScale: scope.fittedBoxScale,
                        );
                      },
                      stream: rebuildStream,
                    ),
                  ];
                },
              ),
            ),
            textEditor: TextEditorConfigs(
              // Scaling a text layer up or moving it towards an edge wraps its
              // lines at the edges of the visible video instead of pushing
              // them off the canvas. The draft re-render passes the same
              // bounds, since they are not stored in the layers.
              layerBounds: (bodySize) => editorTextLayerBounds(
                bodySize,
                targetAspectRatio: targetAspectRatio.value,
              ),
            ),
            paintEditor: PaintEditorConfigs(
              // Everything drawn in one visit comes back as one drawing, to
              // move, time and animate as a whole; Separate on the timeline
              // breaks it into its strokes again.
              mergeNewLayersOnDone: true,
              eraserSize:
                  DrawToolType.eraser.config.strokeWidth /
                  scope.fittedBoxScale /
                  2,
              censorConfigs: videoEditorCensorConfigs(),
              customPathBuilders: EditorDrawBrushes.pathBuilders,
              freeStyleCustomModes: EditorDrawBrushes.freeStyleModes,
              safeArea: const EditorSafeArea.none(),
              enableEdit: false,
              style: PaintEditorStyle(
                background: context.vineColors.surfaceContainerHigh,
              ),
              widgets: PaintEditorWidgets(
                appBar: (_, _) => null,
                bottomBar: (_, _) => null,
                colorPicker: (_, _, _, _) => null,
              ),
            ),
            filterEditor: FilterEditorConfigs(
              safeArea: const EditorSafeArea.none(),
              enableMultiSelection: false,
              style: FilterEditorStyle(
                background: context.vineColors.surfaceContainerHigh,
              ),
              widgets: FilterEditorWidgets(
                appBar: (_, _) => null,
                bottomBar: (_, _) => null,
              ),
            ),
            tuneEditor: TuneEditorConfigs(
              safeArea: const EditorSafeArea.none(),
              tuneAdjustmentOptions: VideoEditorConstants.tuneAdjustments,
              style: TuneEditorStyle(
                background: context.vineColors.surfaceContainerHigh,
              ),
              widgets: TuneEditorWidgets(
                appBar: (_, _) => null,
                bottomBar: (_, _) => null,
              ),
            ),
            helperLines: HelperLineConfigs(
              // Lets a layer go again. Without it a slow drag past another
              // layer snaps back to the same line over and over.
              enableSmartAlignment: true,
              canSnapAt: (position) => !scope.isOverRemoveArea(position),
              style: HelperLineStyle(
                // 1.25 is the pro_image_editor default; we divide by fittedBoxScale
                // to compensate for the FittedBox transformation.
                strokeWidth: 1.25 / scope.fittedBoxScale,
                horizontalColor: VideoEditorConstants.primaryColor,
                verticalColor: VideoEditorConstants.primaryColor,
                rotateColor: VideoEditorConstants.primaryColor,
                layerAlignColor: VideoEditorConstants.primaryColor,
              ),
            ),
            dialogConfigs: DialogConfigs(
              widgets: DialogWidgets(
                loadingDialog: (message, configs) => const SizedBox.shrink(),
              ),
            ),
            videoEditor: VideoEditorConfigs(
              showControls: false,
              // A gesture on a keyframed layer changes the keyframe the
              // timeline shows under the playhead.
              layerTimeline: const LayerTimelineConfigs(
                keyframeTolerance: VideoEditorConstants.keyframeTolerance,
              ),
              widgets: VideoEditorWidgets(
                videoSetupLoadingIndicator: VideoEditorSetupLoadingIndicator(
                  renderSize: widget.renderSize,
                  bodySize: widget.bodySize,
                  targetAspectRatio: targetAspectRatio,
                  // A new session shows its takes the way they were recorded;
                  // one with a history has filters of its own. The picture
                  // flying in from the recorder shows the recorded look either
                  // way, so it stays until the video takes over.
                  look:
                      _initStateHistory == null ||
                          RecorderEditorFlightScope.maybeOf(context) != null
                      ? clip.captureLook
                      : null,
                ),
              ),
            ),
          ),
          callbacks: ProImageEditorCallbacks(
            onCompleteWithParameters: _handleEditorComplete,
            mainEditorCallbacks: MainEditorCallbacks(
              onEditorZoomMatrix4Change: (matrix) =>
                  scope.zoomMatrixNotifier.value = matrix,
              onAfterViewInit: () {
                _isInitialized = true;

                if (_initStateHistory == null) {
                  final clips = ref.read(clipManagerProvider).clips;
                  final recordedSong = ref
                      .read(videoEditorProvider)
                      .selectedSound;

                  final firstEntry = scope.requireEditor.stateHistory.first;
                  scope.requireEditor.stateManager.replaceHistory(
                    firstEntry.copyWith(
                      meta: {
                        ...scope.requireEditor.stateManager.activeMeta,
                        VideoEditorConstants.clipsStateHistoryKey: clips
                            .map((e) => e.toJson())
                            .toList(),
                        // The clips were recorded against this song, so it
                        // is on the timeline from the start. Without edits
                        // that also holds for a restored draft: a song added
                        // in the editor is an edit.
                        if (recordedSong != null)
                          VideoEditorConstants.audioStateHistoryKey: [
                            _recordedSongTrack(recordedSong).toJson(),
                          ],
                      },
                    ),
                    index: 0,
                  );
                }

                // Otherwise onImportHistoryEnd lifts them.
                if (VideoEditorCanvas.canWriteHistory(
                  startsFromHistory: _initStateHistory != null,
                  isHistoryImported: _isHistoryImported,
                )) {
                  _runDetached(
                    _placeCaptureLooksOnOpen(scope),
                    'place recorded looks',
                  );
                  _runDetached(
                    _placeSecondaryCameraTakes(scope, bloc),
                    'place dual-camera takes',
                  );
                }

                _syncMainCapabilities(scope, bloc);

                // Chroma-key takes arrive as raw footage carrying the key
                // they were recorded with. Bake only now: the bake is written
                // into the history as part of the starting state, which needs
                // the seeded entry above.
                context.read<ClipEditorBloc>().add(
                  const ClipEditorCapturedChromaKeysBakeRequested(),
                );

                // After the seeded first entry, so what is placed now is an
                // edit the creator can undo.
                if (editorStateHistory.isEmpty) {
                  scope.onFreshSessionReady?.call();
                }
              },
              onDone: _handleDone,
              onLayerTapDown: (_) => _isPressOnLayer = true,
              onTap: () => VideoEditorCanvas.handleBodyTap(
                isOnLayer: _isPressOnLayer,
                isWideLandscape: context.adaptiveLayout.isWideLandscape,
                bloc: bloc,
              ),
              onImportHistoryStart: (state, import) {
                Log.debug(
                  '🎬 Importing history started',
                  name: 'VideoEditorCanvas',
                  category: LogCategory.video,
                );
                _isImportingHistory = true;
                InterruptedRenderMonitor.noteEditorPhase('historyImportStart');
              },
              onImportHistoryEnd: (state, import) {
                Log.debug(
                  '🎬 Importing history completed',
                  name: 'VideoEditorCanvas',
                  category: LogCategory.video,
                );
                _isImportingHistory = false;
                _isHistoryImported = true;
                InterruptedRenderMonitor.noteEditorPhase('historyImported');
                _restoreRecordedSong(scope);
                // Before the view is ready, onAfterViewInit lifts them.
                if (_isInitialized) {
                  _runDetached(
                    _placeCaptureLooksOnOpen(scope),
                    'place recorded looks',
                  );
                  _runDetached(
                    _placeSecondaryCameraTakes(scope, bloc),
                    'place dual-camera takes',
                  );
                }
                _syncMainCapabilities(scope, bloc);
              },
              onStateHistoryChange: (_, _) {
                _keepInteractiveCardInPlace(scope, bloc);
                _runDetached(
                  _onStateHistoryChange(scope, bloc),
                  'persist editor history',
                );
              },
              onOpenSubEditor: (editorMode) {
                Log.debug(
                  '🎬 Opening sub-editor: $editorMode',
                  name: 'VideoEditorCanvas',
                  category: LogCategory.video,
                );
                VideoEditorCanvas.handleOpenSubEditor(
                  editorMode,
                  editor: scope.editor,
                  bloc: bloc,
                );
              },
              onStartCloseSubEditor: (_) {
                Log.debug(
                  '🎬 Closing sub-editor',
                  name: 'VideoEditorCanvas',
                  category: LogCategory.video,
                );
                bloc.add(const VideoEditorMainSubEditorClosed());
              },
              onScaleStart: (_) {
                Log.debug(
                  '🎬 Layer interaction started',
                  name: 'VideoEditorCanvas',
                  category: LogCategory.video,
                );
                _selectedLayer = scope.editor?.selectedLayer;
                // A drag on the video itself moves nothing.
                if (!_isLayerBeingTransformed) return;
                bloc.add(const VideoEditorLayerInteractionStarted());
              },
              onScaleUpdate: (details) {
                if (!_isLayerBeingTransformed) return;
                final isOverRemoveArea = scope.isOverRemoveArea(
                  details.focalPoint,
                );

                // Trigger haptic feedback when entering the remove area
                if (isOverRemoveArea && !_wasOverRemoveArea) {
                  _runDetached(
                    HapticService.destructiveZoneFeedback(),
                    'signal destructive layer target',
                  );
                }
                _wasOverRemoveArea = isOverRemoveArea;

                bloc.add(
                  VideoEditorLayerOverRemoveAreaChanged(
                    isOver: isOverRemoveArea,
                  ),
                );
              },
              onScaleEnd: (_) {
                if (_isLayerBeingTransformed) {
                  final removed = _selectedLayer;
                  if (bloc.state.isLayerOverRemoveArea && removed != null) {
                    Log.debug(
                      '🎬 Layer removed via drag',
                      name: 'VideoEditorCanvas',
                      category: LogCategory.video,
                    );
                    scope.editor?.removeDroppedLayer(removed);
                  }
                  _runDetached(
                    _onStateHistoryChange(scope, bloc),
                    'persist removed layer history',
                  );
                  // A text the user is sizing may now wrap at the video
                  // edges; the toolbar offers to let it run past them.
                  context.read<TextWrapHintCubit>().layerTransformed(
                    bloc.state.isLayerOverRemoveArea
                        ? null
                        : textWrapHintLayerIdOf(removed),
                  );
                  _selectedLayer = null;
                }

                _wasOverRemoveArea = false;
                bloc.add(const VideoEditorLayerInteractionEnded());
                _keepInteractiveCardInPlace(scope, bloc);
              },
              onAddLayer: (layer) {
                Log.debug(
                  '🎬 Layer added: ${layer.runtimeType}',
                  name: 'VideoEditorCanvas',
                  category: LogCategory.video,
                );
                _syncMainCapabilities(scope, bloc);
                _keepInteractiveCardInPlace(scope, bloc);
              },
              onRemoveLayer: (layer) {
                Log.debug(
                  '🎬 Layer removed: ${layer.runtimeType}',
                  name: 'VideoEditorCanvas',
                  category: LogCategory.video,
                );
                _syncMainCapabilities(scope, bloc);
              },
              onRedo: () => _syncMainCapabilities(
                scope,
                bloc,
                direction: ClipHistoryDirection.redo,
              ),
              onUndo: () => _syncMainCapabilities(
                scope,
                bloc,
                direction: ClipHistoryDirection.undo,
              ),
              onCreateTextLayer: scope.onAddEditTextLayer,
              // Burned-in caption layers are edited through the captions editor,
              // not the text editor: tapping one on the canvas must not reopen
              // it as a plain text layer.
              onEditTextLayer: (layer) async => isCaptionCueLayer(layer)
                  ? null
                  : scope.onAddEditTextLayer(layer),
              helperLines: HelperLinesCallbacks(
                onLineHit: () => _runDetached(
                  HapticService.snapFeedback(),
                  'signal layer alignment',
                ),
              ),
            ),
            paintEditorCallbacks: PaintEditorCallbacks(
              onInit: () {
                drawBloc.add(
                  VideoEditorDrawReset(
                    playhead: scope.playTimeNotifier.value,
                    timeline: DrawFrameTimeline.fromClips(
                      context.read<ClipEditorBloc>().state.clips,
                      maxOutputDuration: context
                          .read<ClipEditorBloc>()
                          .state
                          .maxOutputDuration,
                    ),
                  ),
                );

                final paintEditor = scope.paintEditor;
                final drawState = context.read<VideoEditorDrawBloc>().state;
                final toolConfig = drawState.selectedTool.config;
                // Sync editor with current BLoC state - use tool config for
                // opacity/mode to ensure consistency with tool switch
                paintEditor
                  ?..setColor(drawState.selectedColor)
                  ..setToolStrokeWidth(
                    drawState.selectedTool,
                    drawState.strokeWidth,
                    fittedBoxScale: scope.fittedBoxScale,
                  )
                  ..setOpacity(toolConfig.opacity)
                  ..setMode(toolConfig.mode);
                if (drawState.selectedTool.isCensor) {
                  paintEditor?.setCensorStrength(
                    censorStrengthOf(
                      toolConfig.mode,
                      drawState.censorIntensity,
                    ),
                  );
                }
              },
              onDrawingDone: () => _syncDrawCapabilities(scope, drawBloc),
              onRedo: () => _syncDrawCapabilities(scope, drawBloc),
              onUndo: () => _syncDrawCapabilities(scope, drawBloc),
            ),
            filterEditorCallbacks: FilterEditorCallbacks(
              onAfterViewInit: () => syncVideoEditorFilterPreview(
                scope,
                context.read<VideoEditorFilterBloc>().state,
              ),
            ),
            tuneEditorCallbacks: TuneEditorCallbacks(
              // A new session starts neutral; an edit session seeds the bottom-bar
              // sliders from the set being edited. See TuneSet.sessionSeed and
              // VideoEditorTuneOverlayControls._commit.
              onInit: () {
                final tuneBloc = context.read<VideoEditorTuneBloc>();
                tuneBloc.add(
                  VideoEditorTuneEditorInitialized(
                    TuneSet.sessionSeed(
                      scope.editor?.stateManager.activeTuneAdjustments ??
                          const [],
                      tuneBloc.state.editingSetId,
                    ),
                  ),
                );
              },
              // The editor seeds its own preview neutral (set members carry unique
              // ids, not preset ids), so seed the live preview from the edited set
              // once the view is up.
              onAfterViewInit: () => _seedTuneEditorPreview(
                scope,
                context.read<VideoEditorTuneBloc>().state.editingSetId,
              ),
            ),
          ),
        ),
      ),
    );

    return RepositoryProvider<DetachedClipSpeedBodies>.value(
      value: _detachedSpeedBodies,
      child: Listener(
        onPointerDown: (_) {
          // The layers get the press before this does.
          if (scope.editor?.hasSelectedLayers ?? false) _isPressOnLayer = true;
        },
        onPointerUp: _onPressEnded,
        onPointerCancel: _onPressEnded,
        child: editor,
      ),
    );
  }
}

class _CanvasFitter extends ConsumerWidget {
  const _CanvasFitter({required this.builder});

  final Widget Function(Size bodySize, Size renderSize) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clip = ref.watch(
      clipManagerProvider.select((s) => s.firstClipOrNull),
    );
    if (clip == null) return const SizedBox.shrink();
    final scope = VideoEditorScope.of(context);

    return LayoutBuilder(
      builder: (_, constraints) {
        final bodySize = constraints.biggest;

        // The one model of the canvas mapping. Layer compensation reads the
        // same geometry through VideoEditorScope.calculateFittedBoxScale.
        final geometry = VideoEditorCanvasGeometry(
          bodySize: bodySize,
          originalAspectRatio: clip.originalAspectRatio,
          targetAspectRatio: clip.targetAspectRatio.value,
        );

        // Notify parent about body size
        scope.bodySizeNotifier.value = bodySize;

        // [VideoEditorCanvasFit] owns the aspect-ratio mapping: cover-fit
        // the render surface into the visible target area, centered in
        // [bodySize].
        //
        // [HitTestExpander] wraps it so that taps in the scrim /
        // letterbox zone (outside the target area) are clamped to the
        // nearest point inside it and re-dispatched into the chain.
        // Without this, `Center.hitTestChildren` drops every pointer event
        // that falls outside its child rect, so the editor's top-level
        // GestureDetector never opens an arena and [onScaleStart] /
        // [onScaleUpdate] never fire.
        return KeyedSubtree(
          // Marks this box — the canvas body — so a tool laid over the editor
          // can map a touch back into layer coordinates.
          key: scope.canvasBodyKey,
          // What a color sheet's eyedropper picks from anywhere in the
          // editor: the video, its layers and drawings, not the controls
          // drawn over them.
          child: EyedropperSourceRegion(
            child: VideoEditorCutAreaOverlay(
              child: HitTestExpander(
                visibleSize: geometry.targetSize,
                child: RecorderEditorLandingTarget(
                  geometry: geometry,
                  child: EditorMetadataCanvasTarget(
                    geometry: geometry,
                    child: VideoEditorCanvasFit(
                      geometry: geometry,
                      child: Navigator(
                        clipBehavior: Clip.none,
                        onGenerateRoute: (_) => PageRouteBuilder(
                          pageBuilder: (_, _, _) =>
                              builder(bodySize, geometry.renderSize),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Dims the preview while the playhead is past where the export stops, which
/// [ClipEditorState.maxOutputDuration] says.
class _PastExportEndDim extends StatelessWidget {
  const _PastExportEndDim();

  @override
  Widget build(BuildContext context) {
    final maxOutputDuration = context.select(
      (ClipEditorBloc b) => b.state.maxOutputDuration,
    );
    final isOver = context.select(
      (VideoEditorMainBloc b) =>
          b.state.currentPosition.inMilliseconds >
              maxOutputDuration.inMilliseconds &&
          !b.state.isReordering &&
          !b.state.isSubEditorOpen,
    );
    if (!isOver) return const SizedBox.shrink();
    return IgnorePointer(
      child: ColoredBox(
        color: context.vineColors.background.withAlpha(128),
        child: const SizedBox.expand(),
      ),
    );
  }
}
