// ABOUTME: Main screen for the video editor with layer editing capabilities.
// ABOUTME: Orchestrates BLoC providers, sticker precaching, and editor canvas.

import 'dart:async';
import 'dart:math';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_editor/animated_stickers/animated_stickers_cubit.dart';
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/blocs/video_editor/captions_editor/captions_editor_cubit.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/effect_shortcuts/effect_shortcuts_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/filter_favorites/filter_favorites_cubit.dart';
import 'package:openvine/blocs/video_editor/last_editor_tool/last_editor_tool_cubit.dart';
import 'package:openvine/blocs/video_editor/layer_tracking/layer_tracking_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_availability/loop_availability_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/social_sticker/social_sticker_cubit.dart';
import 'package:openvine/blocs/video_editor/sticker/video_editor_sticker_bloc.dart';
import 'package:openvine/blocs/video_editor/style_clipboard/style_clipboard_cubit.dart';
import 'package:openvine/blocs/video_editor/text_editor/video_editor_text_bloc.dart';
import 'package:openvine/blocs/video_editor/text_wrap_hint/text_wrap_hint_cubit.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/blocs/video_editor/tune_editor/video_editor_tune_bloc.dart';
import 'package:openvine/blocs/video_editor/voice_over/voice_over_cubit.dart';
import 'package:openvine/blocs/video_editor/voice_over/voice_over_take_placement.dart';
import 'package:openvine/blocs/video_recorder/loop_start_frame/loop_start_frame_cubit.dart';
import 'package:openvine/collab_room/call/collab_room_call_providers.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/di/loop_alignment_dependencies.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/extensions/clip_keyframes.dart';
import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/extensions/video_editor_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/features/challenges/challenge_test_build.dart';
import 'package:openvine/features/creation_analytics/creation_analytics_tracker.dart';
import 'package:openvine/features/video_sound_match/video_sound_match_cubit.dart';
import 'package:openvine/features/video_sound_match/video_sound_match_frames.dart';
import 'package:openvine/features/video_sound_match/video_sound_match_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/codec_heavy_surface_guard.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/video_editor/caption_layer_mapping.dart';
import 'package:openvine/models/video_editor/caption_style_preset.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/clip_mask_window.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/interactive_card_placement.dart';
import 'package:openvine/models/video_editor/live_equalizer.dart';
import 'package:openvine/models/video_editor/live_volume.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/models/video_editor/watermark_layer.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/observability/editor_ready_trace.dart';
import 'package:openvine/providers/add_yours_context_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/editor_view_repository_provider.dart';
import 'package:openvine/providers/effect_shortcuts_provider.dart';
import 'package:openvine/providers/filter_favorites_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/recent_stickers_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/providers/upload_media_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/repositories/sticker_repository.dart';
import 'package:openvine/router/fade_upwards_page.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/library_screen.dart';
import 'package:openvine/screens/video_editor/editor_camera_return.dart';
import 'package:openvine/screens/video_editor/video_editor_split_screen_layout_screen.dart';
import 'package:openvine/screens/video_editor/voice_over_recorder_screen.dart';
import 'package:openvine/screens/video_editor/voice_over_take_commit.dart';
import 'package:openvine/screens/video_recorder_screen.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/await_push_transition.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/editor_text_fonts.dart';
import 'package:openvine/utils/effect_catalog.dart';
import 'package:openvine/utils/emoji_picture.dart';
import 'package:openvine/utils/mounted_post_frame.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/screen_frame_trace_scope.dart';
import 'package:openvine/widgets/video_editor/audio_editor/audio_selection_bottom_sheet.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_layer_actions.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_sheet.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_live_preview.dart';
import 'package:openvine/widgets/video_editor/captions_editor/video_editor_captions_editor.dart';
import 'package:openvine/widgets/video_editor/effects_editor/open_effects_editor.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_layer_actions.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_sheet.dart';
import 'package:openvine/widgets/video_editor/main_editor/editor_preview_decoders.dart';
import 'package:openvine/widgets/video_editor/main_editor/pause_preview_while.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_clip_mask_preview.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_inputs.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_layer_actions.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_sheet.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/sticker_samples.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/supporter_sticker_picker.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker_sheet.dart';
import 'package:openvine/widgets/video_editor/text_editor/open_video_text_editor.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/utils/cancel_live_volume_preview.dart';
import 'package:openvine/widgets/video_editor/video_editor_scaffold.dart';
import 'package:openvine/widgets/video_editor/watermark/watermark_layer_view.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

/// The route the editor opens the camera recorder in.
///
/// Opens with the fade-upwards transition the recorder has everywhere else.
///
/// Opaque, unlike the editor's tool overlays: the recorder covers the whole
/// screen, and a non-opaque route kept the editor — its video textures,
/// colour filter and live icons — composited under every camera frame. A
/// transition route still paints the editor while the fade runs.
PageRouteBuilder<bool> editorRecorderRoute(Widget recorder) {
  return PageRouteBuilder<bool>(
    settings: const RouteSettings(name: 'video_recorder'),
    barrierColor: VineTheme.transparent,
    pageBuilder: (_, _, _) => recorder,
    // The camera records in portrait, even over an editor turned sideways.
    // Locked around the transition, so the page stays the recorder itself.
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return PortraitOrientationLock(
        child: fadeUpwardsTransition(
          context,
          animation,
          secondaryAnimation,
          child,
        ),
      );
    },
  );
}

/// The main video editor screen for adding layers (text, stickers, effects).
///
/// Manages the [VideoEditorMainBloc] and [VideoEditorStickerBloc] lifecycle,
/// precaches sticker images, and coordinates the editor canvas with toolbars.
class VideoEditorScreen extends ConsumerStatefulWidget {
  const VideoEditorScreen({
    super.key,
    this.draftId,
    this.fromLibrary = false,
    this.analyticsSession,
    this.openRequest,
  });

  /// Optional draft ID to load an existing draft.
  final String? draftId;

  /// Whether the editor was opened from the Library screen (its clips or
  /// drafts tab).
  final bool fromLibrary;

  /// Continues the funnel of the reaction that opened this editor.
  final CreationAnalyticsSession? analyticsSession;

  /// When the recorder asked for this editor, timed into `editor_ready`.
  final EditorOpenRequest? openRequest;

  /// Route name for this screen.
  static const routeName = 'video-editor';

  static const draftRouteName = '$routeName-draft';

  /// Path for this route.
  static const String path = RoutePaths.videoEditor;

  static const draftPathWithId = '$path/:draftId';

  /// Query parameter carrying how the editor was entered.
  static const originQueryParameter = 'from';

  /// Value of [originQueryParameter] for an entry from the Library screen.
  ///
  /// Besides the abandoned-creation analytics event when the editor closes,
  /// it only sets the `entry` of the `editor_ready` performance trace.
  static const libraryOrigin = 'library';

  @override
  ConsumerState<VideoEditorScreen> createState() => _VideoEditorScreenState();
}

class _VideoEditorScreenState extends ConsumerState<VideoEditorScreen>
    with CodecHeavySurfaceGuard {
  // The editor builds its preview decoder immediately, so release the feed's
  // decoder now rather than waiting for the entrance transition.
  @override
  bool get assertCodecSignalAfterEntranceTransition => false;

  final _editorKey = GlobalKey<ProImageEditorState>();
  final GlobalKey<State<StatefulWidget>> _removeAreaKey = GlobalKey();

  /// Marks the canvas body so a full-screen tool laid over the editor can map
  /// a touch back into layer coordinates.
  final GlobalKey _canvasBodyKey = GlobalKey();

  late final _isLoadingDraft = ValueNotifier<bool>(widget.draftId != null);

  /// Manually managed instead of using [BlocProvider.create] so we can reuse
  /// it in contexts outside the widget tree (e.g., bottom sheets opened via
  /// [VineBottomSheet.show]).
  late final VideoEditorStickerBloc _stickerBloc;

  /// Manually managed so we can dispatch [ClipEditorInitialized] after the
  /// video editor provider finishes loading (especially for drafts).
  late final ClipEditorBloc _clipEditorBloc;

  /// Hands the timeline's cuts back to the session; see
  /// [ClipEditorState.seriesCuts].
  late final StreamSubscription<List<Duration>> _seriesCutsSubscription;

  /// Manually managed so [_extractWaveform] can dispatch events without
  /// needing a child context below [MultiBlocProvider].
  late final TimelineOverlayBloc _timelineOverlayBloc;

  /// Finds the sounds that fit the clips as the editor opens, so the sound
  /// picker lists them as soon as it opens. Manually managed, like
  /// [_stickerBloc], because the picker is a bottom sheet outside this tree.
  ///
  /// Its dependencies are read once: the one search it runs happens right
  /// after opening, and the account cannot change while the editor is open.
  late final VideoSoundMatchCubit _videoSoundMatchCubit;
  late final CreationAnalyticsTracker _creationAnalyticsTracker;

  /// Times this open until the editor is usable; the canvas reports its
  /// preview through [VideoEditorScope.readyTrace].
  late final EditorReadyTrace _readyTrace;

  /// Body size notifier, updated by [_CanvasFitter].
  final _bodySizeNotifier = ValueNotifier<Size>(Size.zero);

  /// Editor zoom transform notifier (identity = not zoomed), driven by the
  /// editor's zoom matrix. The letterbox scrim applies the same transform so
  /// the bars move with the magnified frame.
  final _zoomMatrixNotifier = ValueNotifier<Matrix4>(Matrix4.identity());

  /// Fine-grained editor play time (timeline space), updated by the canvas on
  /// every playhead tick so canvas overlays track playback smoothly.
  final _playTimeNotifier = ValueNotifier<Duration>(Duration.zero);
  final _playheadAdvancingNotifier = ValueNotifier<bool>(false);

  /// The volume being dragged in the timeline, which the canvas previews.
  final _liveVolumeNotifier = ValueNotifier<LiveVolume?>(null);
  final _liveEqualizerNotifier = ValueNotifier<LiveEqualizer?>(null);

  /// The timeline clip mask being changed, which the canvas previews.
  final _liveClipMaskNotifier = ValueNotifier<LiveClipMask?>(null);
  final _liveClipKeyframesNotifier = ValueNotifier<LiveClipKeyframes?>(null);
  final _liveCaptionTrackNotifier = ValueNotifier<CaptionTrack?>(null);

  /// How tall the mask editor's panel is, which the canvas makes room for.
  final _canvasToolPanelHeightNotifier = ValueNotifier<double>(0);

  /// The box the preview frame fills, which a clip mask is measured in.
  final _clipFrameTracker = VideoEditorFrameTracker();

  /// Whether an export holds the preview decoders, set by the canvas.
  final _previewReleasedNotifier = ValueNotifier<bool>(false);

  /// Hands the canvas' preview decoders to the split-screen layout's render.
  final _previewDecoders = EditorPreviewDecoders();

  /// Whether the canvas' layers are being captured for the export, set by
  /// the canvas and the save-clip capture.
  final _layerCaptureNotifier = ValueNotifier<bool>(false);
  final _secondaryCameraPlacementNotifier = ValueNotifier<Future<void>?>(null);

  /// Track ids whose missing duration we already tried to backfill, so a
  /// failed probe isn't retried on every audio-track change.
  final Set<String> _durationHealAttempted = {};

  /// The locale the sticker catalog was last loaded for. Tracked so a locale
  /// change while the editor is open re-localizes descriptions. The active
  /// locale is only readable from a [Localizations] ancestor (available from
  /// [didChangeDependencies] onward), not from [initState].
  String? _loadedStickerLocale;

  ProImageEditorState? get _editor => _editorKey.currentState;

  DivineVideoClip? get _clip => ref.read(clipManagerProvider).firstClipOrNull;

  /// FittedBox scale factor between bodySize and renderSize.
  ///
  /// Must pass the same arguments as [VideoEditorScope.fittedBoxScale] —
  /// layers sized here are painted by the canvas at that scale.
  double get _fittedBoxScale => VideoEditorScope.calculateFittedBoxScale(
    _bodySizeNotifier.value,
    _clip?.originalAspectRatio ?? 9 / 16,
    targetAspectRatio: _clip?.targetAspectRatio.value,
  );

  /// The part of the editor canvas the export keeps, in the canvas's pixels.
  Size get _keptFrameSize {
    final originalAspectRatio = _clip?.originalAspectRatio ?? 9 / 16;
    return ExportLayerMapping.keptRect(
      VideoEditorCanvasGeometry.renderSizeFor(
        _bodySizeNotifier.value,
        originalAspectRatio,
      ),
      _clip?.targetAspectRatio.value ?? originalAspectRatio,
    ).size;
  }

  @override
  void initState() {
    super.initState();
    _readyTrace = EditorReadyTrace(
      ref.read(performanceMonitoringServiceProvider),
      entry: EditorEntry.of(
        hasDraft: widget.draftId != null,
        fromLibrary: widget.fromLibrary,
      ),
      openRequest: widget.openRequest,
    );
    _creationAnalyticsTracker = ref.read(creationAnalyticsTrackerProvider);
    if (widget.analyticsSession case final session?) {
      // The timeline is usable before the provider finishes initialization.
      _runDetached(
        _creationAnalyticsTracker.claimEditorSession(session),
        'continue reaction creation in the editor',
      );
    }
    Log.info(
      '🎬 Initialized (draftId: ${widget.draftId}, fromLibrary: ${widget.fromLibrary})',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );
    _stickerBloc = VideoEditorStickerBloc(
      stickerRepository: StickerRepository(),
      recentStickersRepository: ref.read(recentStickersRepositoryProvider),
      onPrecacheStickers: _precacheStickers,
    );
    _videoSoundMatchCubit = VideoSoundMatchCubit(
      labeler: ref.read(frameLabelerProvider),
      soundsRepository: ref.read(soundsRepositoryProvider),
      readLook: videoSoundMatchLook,
    );
    // Captured while mounted: long clip renders (reverse / transform /
    // chroma-key, ~15-20s) can finish after this State unmounts. `ref` is
    // unsafe then, but the notifier outlives the screen for the editor
    // session, so deferred cleanup and final-clip invalidation still need to
    // reach it — otherwise orphans never enter `_deferredFileCleanup`.
    final videoEditor = ref.read(videoEditorProvider.notifier);
    final clipManager = ref.read(clipManagerProvider.notifier);
    _clipEditorBloc = ClipEditorBloc(
      // The clip library sits behind a Riverpod provider the BLoC can't reach,
      // so it arrives as a callback — the same transition seam that brings the
      // clip list in. `ref` is unsafe once this State unmounts, so bail rather
      // than let a save that outlived the screen throw "Using ref when
      // unmounted"; the render is abandoned with the editor session either way.
      saveClipToLibrary: ({required clip}) async {
        if (!mounted) return false;
        return ref.read(clipManagerProvider.notifier).saveClipToLibrary(clip);
      },
      // Joins the bake the recorder started right after the take. Captured
      // while mounted, like `videoEditor` above: the bake outlives a screen
      // the user backs out of, and must still land in the clip manager.
      bakeCapturedChromaKey: clipManager.bakeCapturedChromaKey,
      onCapturedChromaKeysBaked: (keyed) {
        videoEditor.invalidateFinalRenderedClip();
        if (!mounted) return;
        runDetached(
          _adoptCapturedChromaKeyBakes(keyed),
          'write recorded chroma-key bakes into the editor history',
          logName: 'VideoEditorScreen',
          category: LogCategory.video,
        );
      },
      deferFileCleanup: videoEditor.deferFileCleanup,
      onClipsMerged: videoEditor.keepSeriesProgressOfMerge,
      onFinalClipInvalidated: () {
        // A clip render (reverse / transform) can resolve after this screen is
        // disposed — the user backed out while a long clip was still
        // re-encoding (~15-20s). `_editor` is unsafe once the State is
        // unmounted; the video-editor notifier was captured above so cleanup
        // and invalidation still run.
        videoEditor.invalidateFinalRenderedClip();
        if (!mounted) return;

        if (_editor != null) {
          // A split subdivides one clip at the same total span, so no marker
          // moves — a marker on the left half stays on the start clip, one on
          // the right stays on the end clip. Persist the current markers in
          // the same history entry as the split clips so undo/redo restores a
          // consistent timeline.
          _editor!.addHistory(
            meta: {
              ..._editor!.stateManager.activeMeta,
              VideoEditorConstants.clipsStateHistoryKey: _clipEditorBloc
                  .state
                  .clips
                  .map((e) => e.toJson())
                  .toList(),
              VideoEditorConstants.timelineMarkersStateHistoryKey:
                  _timelineOverlayBloc.state.timelineMarkers
                      .map((marker) => marker.inMilliseconds)
                      .toList(),
            },
          );
        }
      },
    );
    _timelineOverlayBloc = TimelineOverlayBloc();

    // Where the export stops: a 60s recording, or a restored draft of one,
    // edits a minute. Followed for the session, since a draft restore and a
    // trip back to the camera both set it after the editor opens.
    ref.listenManual(
      clipManagerProvider.select(
        (state) => (
          maxOutputDuration: state.maxOutputDuration,
          savesOnly: state.savesOnly,
        ),
      ),
      (_, session) => _clipEditorBloc.add(
        ClipEditorMaxOutputDurationChanged(
          session.maxOutputDuration,
          savesOnly: session.savesOnly,
        ),
      ),
      fireImmediately: true,
    );
    // Where a 60s recording is cut into its parts: a restored draft brings
    // its cuts to the timeline, and the timeline's edits go back to the
    // session, which saves them with the draft.
    ref.listenManual(
      clipManagerProvider.select((state) => state.seriesCuts),
      (_, cuts) => _clipEditorBloc.add(ClipEditorSeriesCutsChanged(cuts)),
      fireImmediately: true,
    );
    _seriesCutsSubscription = _clipEditorBloc.seriesCutsChanges.listen(
      clipManager.setSeriesCuts,
    );

    // For non-draft flows clips are already available.
    final initialClips = ref.read(clipManagerProvider).clips;
    if (initialClips.isNotEmpty) {
      _clipEditorBloc.add(ClipEditorInitialized(initialClips));
    }
    // Without a draft the canvas starts on these clips at once.
    if (!_isLoadingDraft.value) _reportClipsLoaded(initialClips);

    addPostFrameCallbackIfMounted(() {
      // A room part's editor follows the camera, which let go of the
      // microphone: the room's call comes back to talk while editing.
      _comeBackToCall();
      _runDetached(
        _initializeEditor().onError<Object>((error, stackTrace) {
          // Only a draft's canvas waits for this; it never shows now.
          if (_isLoadingDraft.value) _readyTrace.failed();
          Error.throwWithStackTrace(error, stackTrace);
        }),
        'initialize video editor',
      );
      AudioSelectionBottomSheet.preload(ref);
    });
  }

  Future<void> _initializeEditor() async {
    Log.debug(
      '🎬 Initializing video editor provider',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );

    await ref
        .read(videoEditorProvider.notifier)
        .initialize(draftId: widget.draftId);

    if (!mounted) return;
    if (widget.analyticsSession == null) {
      final clips = ref.read(clipManagerProvider).clips;
      final tracker = _creationAnalyticsTracker;
      final recorderMode =
          tracker.activeMode ??
          (isStopMotionComposition(clips)
              ? VideoRecorderMode.stopMotion
              : VideoRecorderMode.fromName(
                  ref
                      .read(sharedPreferencesProvider)
                      .getString(VideoRecorderMode.persistenceKey),
                ));
      await tracker.editorOpened(recorderMode);
    }

    Log.info(
      '🎬 Video editor initialized successfully',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );

    // A restored draft's text layers carry only the serialized Google Font
    // family name. Re-register the fonts they name before the canvas imports
    // the state history, otherwise the imported overlays fall back to the
    // default font (see #5181).
    if (mounted) {
      final editorStateHistory = ref
          .read(videoEditorProvider)
          .editorStateHistory;
      if (editorStateHistory.isNotEmpty) {
        await preloadEditorTextFonts(
          fontFamilies: textFontFamiliesInHistory(editorStateHistory),
        );
      }
    }

    if (mounted) {
      // Clips are now loaded — initialize the clip editor BLoC.
      final clips = ref.read(clipManagerProvider).clips;
      _clipEditorBloc.add(ClipEditorInitialized(clips));
      // Looked at now rather than when the sound picker opens, so its
      // suggestions are ready by then.
      _runDetached(
        _videoSoundMatchCubit.suggest(() => loadVideoSoundMatchFrames(clips)),
        'find sounds that fit the video',
      );

      _isLoadingDraft.value = false;
      _reportClipsLoaded(clips);
    }
  }

  void _reportClipsLoaded(List<DivineVideoClip> clips) {
    _readyTrace.clipsLoaded(
      clipCount: clips.length,
      stopMotion: isStopMotionComposition(clips),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final localeCode = Localizations.localeOf(context).languageCode;
    if (localeCode != _loadedStickerLocale) {
      _loadedStickerLocale = localeCode;
      _stickerBloc.add(VideoEditorStickerLoad(localeCode));
    }
  }

  /// Writes [keyed] into every editor history entry that still holds the raw
  /// take, as part of the session's starting state rather than as an edit,
  /// then persists that history like any other history change.
  Future<void> _adoptCapturedChromaKeyBakes(List<DivineVideoClip> keyed) async {
    final documentsPath = await getDocumentsPath();
    final editor = _editor;
    if (!mounted || editor == null) return;
    if (!editor.stateManager.adoptCapturedChromaKeyBakes(
      keyed,
      documentsPath,
    )) {
      return;
    }
    final exported = await editor.exportStateHistory(
      configs: const ExportEditorConfigs(
        historySpan: .currentAndBackward,
        enableMinify: false,
      ),
    );
    final history = await exported.toMap();
    if (!mounted) return;
    ref.read(videoEditorProvider.notifier).updateEditorStateHistory(history);
  }

  @override
  void dispose() {
    _readyTrace.left();
    if (widget.analyticsSession case final session?) {
      _runDetached(
        _creationAnalyticsTracker.abandonEditorSession(session),
        'record abandoned reaction editor',
      );
    } else if (widget.fromLibrary || widget.draftId != null) {
      _runDetached(
        _creationAnalyticsTracker.creationAbandoned(),
        'record abandoned creation',
      );
    }
    Log.info(
      '🎨 Disposed',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );
    _runDetached(_stickerBloc.close(), 'close sticker bloc');
    _runDetached(_videoSoundMatchCubit.close(), 'close video sound match');
    _runDetached(_seriesCutsSubscription.cancel(), 'stop syncing cuts');
    _runDetached(_clipEditorBloc.close(), 'close clip editor bloc');
    _runDetached(_timelineOverlayBloc.close(), 'close timeline overlay bloc');
    _isLoadingDraft.dispose();
    _bodySizeNotifier.dispose();
    _zoomMatrixNotifier.dispose();
    _playTimeNotifier.dispose();
    _playheadAdvancingNotifier.dispose();
    _liveVolumeNotifier.dispose();
    _liveEqualizerNotifier.dispose();
    _liveClipMaskNotifier.dispose();
    _liveClipKeyframesNotifier.dispose();
    _liveCaptionTrackNotifier.dispose();
    _canvasToolPanelHeightNotifier.dispose();
    _previewReleasedNotifier.dispose();
    _layerCaptureNotifier.dispose();
    _secondaryCameraPlacementNotifier.dispose();
    super.dispose();
  }

  bool _cancelLiveVolumePreview(LiveVolume expected) {
    if (!mounted) return false;
    return cancelLiveVolumePreview(
      expected: expected,
      notifier: _liveVolumeNotifier,
      clipState: _clipEditorBloc.state,
      overlayState: _timelineOverlayBloc.state,
    );
  }

  /// Brings a room part's call back once the camera or the voice-over
  /// recorder let go of the microphone.
  void _comeBackToCall() => _runDetached(
    comeBackCollabRoomPartCall(ref),
    'bring the collab room call back to the editor',
  );

  void _runDetached(Future<void> operation, String description) {
    runDetached(
      operation,
      description,
      logName: 'VideoEditorScreen',
      category: LogCategory.video,
    );
  }

  /// Precaches stickers for faster display.
  void _precacheStickers(List<StickerData> stickers) {
    if (!mounted) return;

    Log.debug(
      '🎨 Precaching ${stickers.length} stickers',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );

    final estimatedSize = MediaQuery.sizeOf(context) / 3;

    for (final sticker in stickers) {
      final assetPath = sticker.assetPath;
      if (sticker.networkUrl == null) {
        // Legacy SVG assets are vector and don't need raster precaching.
        if (assetPath != null && !isLegacySvgStickerAsset(assetPath)) {
          _runDetached(
            precacheStickerPickerImage(context, assetPath),
            'precache sticker',
          );
        }
        continue;
      }

      _runDetached(
        precacheImage(
          NetworkImage(sticker.networkUrl!),
          context,
          size: estimatedSize,
        ),
        'precache sticker',
      );
    }
  }

  /// Opens the camera recorder in a full-screen route over the editor.
  ///
  /// Snapshots the current clip IDs before opening so that any newly recorded
  /// clips can be rolled back if the user cancels (`result != true`).
  /// On success or cancel, [settleEditorCameraReturn] keeps the
  /// [ClipEditorBloc] in sync.
  Future<void> _openCamera({
    required ClipEditorBloc clipEditorBloc,
    required Duration playhead,
  }) async {
    await stepAsideCollabRoomPartCall(ref);
    if (!mounted) return;
    final initialClips = ref.read(clipManagerProvider).clips;
    final initialIds = initialClips.map((c) => c.id).toSet();
    // A stop-motion composition adds the new stills into its single frames clip
    // at the playhead; a normal composition just keeps the appended clip.
    final stopMotionTarget = isStopMotionComposition(initialClips)
        ? initialClips.first
        : null;

    final result = await Navigator.push<bool>(
      context,
      editorRecorderRoute(
        const VideoRecorderScreen(
          fromEditor: true,
          entryPoint: CreationEntryPoint.editor,
        ),
      ),
    );
    // A navigation back to a page below the editor disposes it before the
    // push resolves; `ref` and the clip editor bloc are gone then.
    if (!mounted) return;
    _comeBackToCall();

    await settleEditorCameraReturn(
      context,
      ref,
      recorded: result == true,
      initialIds: initialIds,
      stopMotionTarget: stopMotionTarget,
      playhead: playhead,
      clipEditorBloc: clipEditorBloc,
      editor: () => _editor,
    );
  }

  Future<void> _openClipsEditor({
    required VideoEditorMainBloc mainBloc,
    required ClipEditorBloc clipEditorBloc,
  }) async {
    // Pause playback while the library is open.
    mainBloc
      ..add(const VideoEditorMainOpenSubEditor(.clips))
      ..add(const VideoEditorExternalPauseRequested(isPaused: true));
    final currentClips = ref.read(clipManagerProvider).clips;

    // The session's kind is fixed when it starts — by the recorder mode, or
    // by the library selection that opened it — and this picker never changes
    // it. It shows the whole library either way: on import
    // (ClipEditorLibraryClipsImportRequested) a video session renders a
    // picked set into a clip, and a stop-motion session samples a picked clip
    // into stills, which is how stop-motion and camera footage end up in one
    // loop whichever way round the session started.
    final audioTitle = context.l10n.videoEditorClipAudioTitle;
    final newClips = await VineBottomSheet.show<List<DivineVideoClip>>(
      context: context,
      maxChildSize: 1,
      initialChildSize: 0.9,
      minChildSize: VineTheme.bottomSheetDismissFloor,
      buildScrollBody: (scrollController) => LibraryScreen.editorPicker(
        editorClips: currentClips,
        scrollController: scrollController,
      ),
    );
    // A navigation back to a page below the editor disposes it, closing its
    // blocs, before the sheet's future resolves.
    if (!mounted) return;

    mainBloc.add(const VideoEditorMainSubEditorClosed());

    if (newClips != null && newClips.isNotEmpty) {
      Log.info(
        '🎬 Adding ${newClips.length} new clips from library',
        name: 'VideoEditorScreen',
        category: LogCategory.video,
      );
      // The bloc grows its clip list and reports back through
      // lastLibraryImportResult; the scaffold's result listener then writes
      // the new list into editor history, which mirrors it to the clip
      // manager the same way every other timeline edit reaches it.
      clipEditorBloc.add(
        ClipEditorLibraryClipsImportRequested(newClips, audioTitle: audioTitle),
      );
    }
  }

  /// Opens the split-screen layout screen and, once it hands back the clip
  /// the layout was rendered into, gives that to the bloc to put on the
  /// timeline after the clip under the playhead.
  ///
  /// The layout screen renders the clip; nothing changes here until the user
  /// confirms, so closing it costs nothing. Its render takes the preview's
  /// decoders, so a preview it closed comes back only once that is over.
  Future<void> _openSplitScreenLayout({
    required VideoEditorMainBloc mainBloc,
    required ClipEditorBloc clipEditorBloc,
  }) async {
    final clips = clipEditorBloc.state.clips;
    if (clips.isEmpty) return;
    final playhead = mainBloc.state.currentPosition;
    final videoEditor = ref.read(videoEditorProvider.notifier);
    final clipManager = ref.read(clipManagerProvider.notifier);

    mainBloc
      ..add(const VideoEditorMainOpenSubEditor(.layout))
      ..add(const VideoEditorExternalPauseRequested(isPaused: true));
    try {
      final layoutClip = await VideoEditorSplitScreenLayoutScreen.push(
        context,
        aspectRatio: clips.first.targetAspectRatio,
        pickFromLibrary: _pickLayoutCellClips,
        recordWithCamera: _recordLayoutCellClips,
        bakeCapturedChromaKey: clipManager.bakeCapturedChromaKey,
        deferFileCleanup: videoEditor.deferFileCleanup,
        releasePreviewDecoders: _previewDecoders.release,
      );
      // The editor can be torn down while the layout screen is up; a bare add
      // would throw before the rendered clip below is handed to cleanup.
      mainBloc.addIfOpen(const VideoEditorMainSubEditorClosed());
      if (layoutClip == null) return;
      if (!mounted || clipEditorBloc.isClosed) {
        videoEditor.deferFileCleanup(layoutClip.ownedFilePaths);
        return;
      }

      Log.info(
        '🔲 Placing split-screen layout clip ${layoutClip.id} at '
        '${playhead.inMilliseconds}ms',
        name: 'VideoEditorScreen',
        category: LogCategory.video,
      );
      // The preview below opens with the clip in place: one that lands while
      // its player is being created would find none to go to.
      final placed = clipEditorBloc.stream.any(
        (state) => state.clips.any((clip) => clip.id == layoutClip.id),
      );
      clipEditorBloc.add(
        ClipEditorSplitScreenLayoutInserted(
          clip: layoutClip,
          playhead: playhead,
        ),
      );
      await placed;
    } finally {
      await _previewDecoders.reopen();
    }
  }

  /// The library, for picking clips to fill a split-screen cell.
  ///
  /// Every clip in the library can be picked, the ones already on the
  /// timeline too — a reaction next to the take it reacts to is the point of
  /// a layout. Each thumbnail shows the cell's crop, and no more clips can be
  /// picked than [maxClips], the cells the layout has room for.
  Future<List<DivineVideoClip>?> _pickLayoutCellClips(
    BuildContext context, {
    required double cellAspectRatio,
    required SplitScreenCellShape cellShape,
    required int maxClips,
  }) {
    return VineBottomSheet.show<List<DivineVideoClip>>(
      context: context,
      maxChildSize: 1,
      initialChildSize: 0.9,
      minChildSize: VineTheme.bottomSheetDismissFloor,
      buildScrollBody: (scrollController) => LibraryScreen(
        initialTabIndex: LibraryScreen.clipsTabIndex,
        selectionMode: true,
        allowsMixedClipTypes: true,
        scrollController: scrollController,
        cropGuideAspectRatio: cellAspectRatio,
        cropGuideShape: cellShape,
        maxSelectedClips: maxClips,
      ),
    );
  }

  /// The camera, for recording straight into a split-screen cell.
  ///
  /// The recorder shows the cell's crop over the viewfinder. Its takes land in
  /// the clip manager like any other; they are taken back out, because they
  /// belong in the cell rather than on the timeline, and stay in the library
  /// the recorder saved them to. The handoff waits for trimming, metadata,
  /// posters and the enriched library save, so the cell gets the finished take.
  Future<List<DivineVideoClip>?> _recordLayoutCellClips(
    BuildContext context, {
    required double cellAspectRatio,
    required SplitScreenCellShape cellShape,
    required int maxClips,
  }) async {
    await stepAsideCollabRoomPartCall(ref);
    if (!context.mounted) return null;
    final notifier = ref.read(clipManagerProvider.notifier);
    final initialIds = notifier.clips.map((c) => c.id).toSet();

    final result = await Navigator.of(context).push<bool>(
      editorRecorderRoute(
        VideoRecorderScreen(
          fromEditor: true,
          entryPoint: CreationEntryPoint.editor,
          cropGuideAspectRatio: cellAspectRatio,
          cropGuideShape: cellShape,
        ),
      ),
    );
    if (!mounted) return null;
    _comeBackToCall();

    final takes = notifier.clips
        .where((c) => !initialIds.contains(c.id))
        .toList();
    if (takes.isEmpty) return null;
    if (result != true) {
      for (final take in takes) {
        await notifier.removeClipById(take.id);
      }
      return null;
    }

    final finished = await notifier.extractClips({
      for (final take in takes) take.id,
    });
    if (!mounted) return null;
    return finished;
  }

  /// Opens the sticker picker sheet and adds the selected sticker as a layer.
  ///
  /// Adds a [WidgetLayer] to the editor canvas if a sticker is selected. An
  /// info or social sticker is set up in a sheet over the picker, which closes
  /// only once it is added.
  Future<void> _addStickers() async {
    _stickerBloc.add(const VideoEditorStickerPickerOpened());
    final soundCredits = _soundCredits;
    final challenge = _challengeSticker;

    final picked = await VineBottomSheet.show<Object>(
      context: context,
      // The search takes the title's place.
      showHeader: false,
      showHeaderDivider: false,
      maxChildSize: 1,
      initialChildSize: 1,
      minChildSize: VineTheme.bottomSheetDismissFloor,
      buildScrollBody: (scrollController) => BlocProvider.value(
        value: _stickerBloc,
        child: SupporterStickerPicker(
          scrollController: scrollController,
          originals: VideoEditorStickerSheet(
            scrollController: scrollController,
            sampleOptions: StickerSampleOptions(
              soundCredit: soundCredits.firstOrNull,
              challenge: challenge,
              reply: _replySticker,
              hasInteractiveCard: _hasInteractiveCard,
              // A protected minor messages Divine alone, so answers could never
              // reach them.
              canAskQuestion: !ref.read(isDmRestrictedProvider),
              // Protected minors are kept out of events, as out of messages.
              canPlanEvent: !ref.read(isDmRestrictedProvider),
            ),
            setUpInfoSticker: _setUpInfoSticker,
            setUpSocialSticker: (kind) => _setUpSocialSticker(
              kind,
              soundCredits: soundCredits,
              challenge: challenge,
            ),
          ),
        ),
      ),
    );

    if (picked is InfoStickerData) {
      if (mounted) _placeInfoSticker(picked);
      return;
    }
    if (picked is SocialStickerData) {
      if (mounted) _placeSocialSticker(picked);
      return;
    }
    if (picked case final StickerData sticker) {
      Log.debug(
        '🎨 Adding sticker layer: ${sticker.description.fallback}',
        name: 'VideoEditorScreen',
        category: LogCategory.video,
      );
      final layer = WidgetLayer(
        width: _newStickerWidth,
        widget: VideoEditorSticker(
          sticker: sticker,
          enableLimitCacheSize: false,
        ),
        meta: sticker.toJson(),
        exportConfigs: WidgetLayerExportConfigs(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          meta: sticker.toJson(),
        ),
      );
      _editor!.addLayer(layer, blockSelectLayer: true);
      _stickerBloc.add(VideoEditorStickerUsed(sticker));
    }
  }

  /// How the creator's locale writes a date: their language, in their
  /// region's conventions where the date data knows that pair, as an info
  /// sticker writes it.
  static DateStampLayout _dateStampLayoutOf(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final region = View.of(context).platformDispatcher.locale.countryCode;
    return DateStampLayout.forLocale(
      region == null ? language : '${language}_$region',
    );
  }

  /// Opens the info sticker sheet for a new sticker of [kind] and resolves
  /// to the sticker set up there, or `null` when the creator backed out.
  Future<InfoStickerData?> _setUpInfoSticker(InfoStickerKind kind) {
    final initial = InfoStickerData.initial(
      kind: kind,
      locale: Localizations.localeOf(context),
      use24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      regionCode: View.of(context).platformDispatcher.locale.countryCode,
    );
    return showInfoStickerSheet(
      context,
      initial: initial,
      isNew: true,
      clip: _clip,
    );
  }

  /// Adds the info sticker [data], as large as a new image sticker.
  void _placeInfoSticker(InfoStickerData data) {
    final editor = _editor;
    if (editor == null) return;
    Log.debug(
      'Adding info sticker layer: ${data.kind.name}',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );
    editor.addLayer(
      infoStickerWidgetLayer(data, width: _newStickerWidth),
      blockSelectLayer: true,
    );
  }

  /// Sets up a new social sticker of [kind] and resolves to it, or to `null`
  /// when the creator backed out.
  ///
  /// A mention starts with the people search; a sound credit starts from
  /// the first of [soundCredits], the credits for the video's sounds, and
  /// can switch to the others; a challenge points to [challenge], the one the
  /// video is recorded for.
  Future<SocialStickerData?> _setUpSocialSticker(
    SocialStickerKind kind, {
    required List<SocialStickerData> soundCredits,
    SocialStickerData? challenge,
  }) async {
    final SocialStickerData initial;
    switch (kind) {
      case SocialStickerKind.mention:
        final person = await pickMentionedPerson(
          context,
          viewerPubkey: ref.read(authServiceProvider).currentPublicKeyHex,
        );
        if (person == null || !mounted) return null;
        initial = SocialStickerData.mentionOf(person);
      case SocialStickerKind.crew:
        // The first person picked opens the sheet, where more are added.
        final person = await pickMentionedPerson(
          context,
          viewerPubkey: ref.read(authServiceProvider).currentPublicKeyHex,
          title: context.l10n.videoEditorSocialStickerCrew,
        );
        if (person == null || !mounted) return null;
        initial = SocialStickerData.crewOf([person]);
      case SocialStickerKind.hashtag ||
          SocialStickerKind.link ||
          SocialStickerKind.playlist:
        initial = SocialStickerData(kind: kind);
      case SocialStickerKind.soundCredit:
        final first = soundCredits.firstOrNull;
        if (first == null) return null;
        initial = first;
      case SocialStickerKind.challenge:
        if (challenge == null) return null;
        initial = challenge;
      case SocialStickerKind.countdown:
        initial = SocialStickerData.countdown(
          now: DateTime.now(),
          localeName: Localizations.localeOf(context).toString(),
          use24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
        );
      case SocialStickerKind.reply:
        final reply = _replySticker;
        if (reply == null) return null;
        initial = reply;
      case SocialStickerKind.poll ||
          SocialStickerKind.quiz ||
          SocialStickerKind.slider:
        initial = SocialStickerData.poll(kind);
      case SocialStickerKind.question:
        initial = SocialStickerData.interactive(
          kind,
          prompt: context.l10n.videoEditorSocialStickerQuestionSample,
        );
      case SocialStickerKind.addYours:
        initial = SocialStickerData.interactive(kind);
      case SocialStickerKind.replies:
        initial = SocialStickerData.interactive(
          kind,
          prompt: context.l10n.videoEditorSocialStickerRepliesSample,
        );
      case SocialStickerKind.rsvp:
        initial = SocialStickerData.rsvp(
          now: DateTime.now(),
          localeName: Localizations.localeOf(context).toString(),
          use24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
        );
    }
    return showSocialStickerSheet(
      context,
      initial: initial,
      isNew: true,
      otherHashtags: socialStickerOtherHashtags(
        postTags: ref.read(videoEditorProvider).tags,
        layers: _editor?.activeLayers ?? const [],
      ),
      soundChoices: soundCredits,
    );
  }

  /// Adds the social sticker [data], as large as a new image sticker or, for
  /// an interactive card, as wide as one.
  void _placeSocialSticker(SocialStickerData data) {
    final editor = _editor;
    if (editor == null) return;
    Log.debug(
      'Adding social sticker layer: ${data.kind.name}',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );
    editor.addLayer(
      socialStickerWidgetLayer(
        data,
        width: data.kind.isInteractiveCard
            ? _interactiveCardWidth
            : _newStickerWidth,
      ),
      blockSelectLayer: true,
    );
  }

  /// Whether the video has an interactive card, of which it carries one.
  bool get _hasInteractiveCard =>
      (_editor?.activeLayers ?? const <Layer>[]).any(isInteractiveCardLayer);

  /// The sticker pointing to the challenge the video is recorded for, or
  /// `null` when it is recorded for none or this build offers no challenges.
  SocialStickerData? get _challengeSticker {
    if (!challengesTestEnabled) return null;
    final definition = ref
        .read(videoEditorProvider.notifier)
        .challengeContext
        ?.definition;
    return definition == null
        ? null
        : SocialStickerData.challengeOf(definition);
  }

  /// The sticker showing what the video replies to, from the snapshot taken
  /// when the reply camera was opened, or `null` when it replies to nothing,
  /// has no snapshot, or replies to someone the creator cannot mention: whom
  /// they blocked, or who blocked or muted them.
  SocialStickerData? get _replySticker {
    final replyContext = ref.read(videoReplyContextProvider);
    final sticker = replyContext == null
        ? null
        : SocialStickerData.replyTo(replyContext);
    if (sticker == null) return null;
    final blocklist = ref.read(contentBlocklistRepositoryProvider);
    return SocialStickerCubit.canMention(blocklist, sticker.pubkey)
        ? sticker
        : null;
  }

  /// Places the sticker of what the video answers, once, when its editing
  /// starts: the reply sticker on a video recorded as a reply, or the Add
  /// yours it answers, whose chain the video then joins. The creator can
  /// move, restyle or remove it from there.
  void _placeContextStickers() {
    _placeReplySticker();
    _placeAddYoursSticker();
    _placeSeriesWatermark();
  }

  /// Places the Divine watermark on a published series made into one video,
  /// where a series saved without the editor has it. Unlike the stickers it
  /// is part of what the session starts with, so a series that was only
  /// looked at does not count as edited.
  void _placeSeriesWatermark() {
    final edit = ref.read(clipManagerProvider).seriesVideoEdit;
    final editor = _editor;
    if (edit == null || editor == null || !mounted) return;
    Log.debug(
      'Placing the watermark on the series video',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );
    editor.placeStartingLayers([
      watermarkWidgetLayer(
        WatermarkLayerData(text: edit.watermarkText),
        frameSize: _keptFrameSize,
      ),
    ]);
  }

  void _placeReplySticker() {
    final sticker = _replySticker;
    final editor = _editor;
    if (sticker == null || editor == null || !mounted) return;
    Log.debug(
      'Placing the reply sticker',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );
    editor.addLayer(
      socialStickerWidgetLayer(sticker, width: _replyStickerWidth),
      blockSelectLayer: true,
    );
  }

  /// Places the Add yours the video answers, pointing at the same chain, and
  /// names the chain's first video as what inspired it, which is how the
  /// chain counts the answer.
  void _placeAddYoursSticker() {
    final addYours = ref.read(addYoursContextProvider);
    final editor = _editor;
    if (addYours == null || editor == null || !mounted) return;
    final sticker = SocialStickerData(
      kind: SocialStickerKind.addYours,
      prompt: addYours.prompt,
      hashtag: addYours.hashtag,
      chainRoot: addYours.chainRoot,
      audience: addYours.audience,
    );
    if (!sticker.isComplete) return;
    Log.debug(
      'Placing the Add yours sticker',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );
    ref
        .read(videoEditorProvider.notifier)
        .setInspiredByVideo(
          InspiredByInfo(
            addressableId: addYours.chainRoot,
            relayUrl: AppConstants.defaultRelayUrl,
          ),
        );
    editor.addLayer(
      socialStickerWidgetLayer(sticker, width: _interactiveCardWidth),
      blockSelectLayer: true,
    );
  }

  /// The credits for the video's sounds that have a title: the recorded
  /// sound first, then the timeline's tracks.
  List<SocialStickerData> get _soundCredits =>
      SocialStickerData.soundCreditsFor([
        ?ref.read(videoEditorProvider).playedSelectedSound,
        ..._timelineOverlayBloc.state.audioTracks,
      ]);

  /// How wide a new image, info or social sticker is: a third of the screen,
  /// at most 300, converted to render coordinates.
  double get _newStickerWidth =>
      min(300, (_bodySizeNotifier.value.width / 3) / _fittedBoxScale);

  /// How wide a new interactive card starts: three fifths of the video as it
  /// shows, at most 400, so its buttons can be tapped in the player and
  /// it fits the part of the video the feed leaves clear. The video can be
  /// narrower than the canvas body, as it is beside the timeline.
  double get _interactiveCardWidth {
    final body = _bodySizeNotifier.value;
    final aspectRatio = _clip?.targetAspectRatio.value ?? 9 / 16;
    final videoWidth = min(body.width, body.height * aspectRatio);
    return min(400, (videoWidth * 3 / 5) / _fittedBoxScale);
  }

  /// How wide a reply sticker starts: two thirds of the screen, at most 400,
  /// so its comment reads without a pinch.
  double get _replyStickerWidth =>
      min(400, (_bodySizeNotifier.value.width * 2 / 3) / _fittedBoxScale);

  /// Opens the audio visualizer sheet and adds the visualizer picked there.
  ///
  /// A row of bars or a wave sits in the lower part of the video, over
  /// [VideoEditorConstants.audioVisualizerWidthFactor] of its width; a round
  /// one sits in the middle. Both are measured on the video as it shows, which
  /// can be narrower than the canvas body around it. The sheet's preview
  /// follows the sound [soundLevels] reads.
  Future<void> _addAudioVisualizer(
    VideoEditorAudioVisualizerCubit soundLevels,
  ) async {
    final data = await showAudioVisualizerSheet(
      context,
      picturePath: _clip?.thumbnailPath,
      soundLevels: soundLevels,
    );
    final editor = _editor;
    if (data == null || editor == null || !mounted) return;
    final clip = _clip;
    final geometry = VideoEditorCanvasGeometry(
      bodySize: _bodySizeNotifier.value,
      originalAspectRatio: clip?.originalAspectRatio ?? 9 / 16,
      targetAspectRatio: clip?.targetAspectRatio.value,
    );
    final video = geometry.targetSize;
    final scale = geometry.fittedBoxScale;
    final layer = audioVisualizerWidgetLayer(
      data,
      width:
          video.width *
          VideoEditorConstants.audioVisualizerWidthFactor(data.style) /
          scale,
      offset: data.style.isRound
          ? Offset.zero
          : Offset(
              0,
              video.height *
                  VideoEditorConstants.audioVisualizerLowerOffset /
                  scale,
            ),
    );
    Log.debug(
      'Adding audio visualizer layer: ${data.style.name}',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );
    editor.addLayer(layer, blockSelectLayer: true);
  }

  /// Opens the text editor screen to add or edit a text layer.
  ///
  /// If [layer] is provided, the editor is initialized with its values for
  /// editing. Otherwise, a new text layer is created.
  ///
  /// Returns the resulting [TextLayer] if the user confirms, or `null` if
  /// cancelled.
  Future<TextLayer?> _addEditTextLayer({
    required VideoEditorMainBloc mainBloc,
    required VideoEditorTextBloc textBloc,
    TextLayer? layer,
  }) async {
    Log.debug(
      '🎨 Opening text editor (editing: ${layer != null})',
      name: 'VideoEditorScreen',
      category: LogCategory.video,
    );
    final result = await openVideoTextEditor(
      context,
      mainBloc: mainBloc,
      textBloc: textBloc,
      layer: layer,
    );

    if (result == null || layer != null) return result;
    // The scale reads the clip through `ref`, which throws once the editor
    // is gone.
    if (!mounted) return null;

    return result.copyWith(scale: 1 / _fittedBoxScale);
  }

  /// Opens the captions editor. Captions are always published as CC; choosing
  /// a style there also burns them into the video.
  Future<void> _openCaptions({
    required VideoEditorMainBloc mainBloc,
    required ClipEditorBloc clipEditorBloc,
  }) async {
    final editor = _editor;
    if (editor == null) return;

    final existingTrack = editor.stateManager.captionTrack;
    final captionLayers = editor.activeLayers.where(isCaptionCueLayer).toList();
    final hasSession = existingTrack != null || captionLayers.isNotEmpty;

    final burnIn = existingTrack?.burnIn ?? captionLayers.isNotEmpty;
    final presetId =
        existingTrack?.presetId ?? CaptionStylePreset.presets.first.id;
    // Cues are authoritative on the track; only a legacy burn-in draft (cues
    // stored solely as layers) needs the layer fallback.
    final List<CaptionCue>? initialCues = hasSession
        ? (existingTrack != null && existingTrack.cues.isNotEmpty
              ? existingTrack.cues
              : captionCuesFromLayers(captionLayers))
        : null;

    // The app language drives recognition; a stored track keeps the language
    // it was transcribed with.
    final languageTag =
        existingTrack?.languageTag ??
        Localizations.localeOf(context).toLanguageTag();

    // A caption has its natural size on the canvas as it is now. The panel and
    // the keyboard shrink the canvas, and the caption shrinks with it.
    final openFrame = _keptFrameSize;
    List<Layer> buildLayers(
      CaptionTrack track,
      Map<String, String> splitOrigins,
    ) {
      final frameSize = _keptFrameSize;
      return buildCaptionLayers(
        track,
        frameSize: frameSize,
        scale: frameSize.height / openFrame.height,
        placed: editor.committedCaptionLayers,
        splitOrigins: splitOrigins,
      );
    }

    // A selected layer would keep its handles on the preview above the panel.
    editor.unselectAllLayers();
    final wasPlaying = mainBloc.state.isPlaying;
    if (wasPlaying) {
      mainBloc.add(const VideoEditorExternalPauseRequested(isPaused: true));
    }
    mainBloc.add(const VideoEditorMainOpenSubEditor(.captions));

    final preview = CaptionsLivePreview(
      editor: editor,
      liveTrack: _liveCaptionTrackNotifier,
      canvasSize: _bodySizeNotifier,
      buildLayers: buildLayers,
    );
    final clips = clipEditorBloc.state.clips;
    final totalDuration = clipEditorBloc.state.totalDuration;
    // The cubit prefers server-side transcription (higher quality), falling
    // back to on-device per sound when the request fails.
    final blossomUploadService = ref.read(blossomUploadServiceProvider);
    final result = await openCaptionsEditor(
      context,
      mainBloc: mainBloc,
      playTime: _playTimeNotifier,
      totalDuration: totalDuration,
      canDeleteTrack: hasSession,
      onChanged: preview.show,
      createCubit: () => CaptionsEditorCubit(
        burnIn: burnIn,
        presetId: presetId,
        customStyle: existingTrack?.customStyle,
        languageTag: languageTag,
        clips: clips,
        totalDuration: totalDuration,
        initialCues: initialCues,
        audioTracks: editor.stateManager.audioTracks,
        blossomUploadService: blossomUploadService,
      ),
    );
    // A navigation back to a page below the editor disposes it, closing its
    // blocs, before the captions editor's future resolves.
    if (!mounted) return;

    preview.end();
    mainBloc.add(const VideoEditorMainSubEditorClosed());
    if (wasPlaying) {
      mainBloc.add(const VideoEditorExternalPauseRequested(isPaused: false));
    }
    if (result == null) return;
    _commitCaptionsResult(result, buildLayers: buildLayers);
  }

  /// Commits a captions-editor result as one history entry (one undo step):
  /// the track (cues + burn-in flag) goes into the `captions` meta key, and
  /// when burn-in is on the cues are also materialized as marked caption
  /// layers, made by [buildLayers]. Delete removes both.
  void _commitCaptionsResult(
    CaptionsEditorResult result, {
    required CaptionLayersBuilder buildLayers,
  }) {
    final editor = _editor;
    if (editor == null) return;

    switch (result) {
      case CaptionsDeleted():
        editor.commitCaptionState(track: null);
      case CaptionsConfirmed(:final track, :final splitOrigins):
        editor.commitCaptionState(
          track: track,
          captionLayers: [
            if (track.burnIn) ...buildLayers(track, splitOrigins),
          ],
        );
    }
  }

  /// Opens the music library and adds the song picked there, in the place of
  /// [replacing] when that is given. Closing it without a pick changes
  /// nothing.
  Future<void> _openMusicLibrary({AudioEvent? replacing}) async {
    var result = await AudioSelectionBottomSheet.show(
      context,
      videoSoundMatch: _videoSoundMatchCubit,
      enableLoopLength: true,
    );
    if (!mounted || result == null) return;

    // Nostr sounds sometimes carry no duration tag, which otherwise persists a
    // zero-length timeline window (endTime=0). Probe the source once and store
    // the real duration so the track is placed and rendered correctly.
    final durationSecs = await _resolveSoundDurationSecs(result);
    if (!mounted) return;

    final editor = _editorKey.currentState;
    if (editor == null) return;

    final endTime = appendedSoundEndTime(
      sound: result,
      audioDuration: Duration(milliseconds: (durationSecs * 1000).toInt()),
      clipDuration: _clipEditorBloc.state.totalDuration,
      maxDuration: _clipEditorBloc.state.maxOutputDuration,
    );

    result = result.copyWith(
      id: '${result.id}-${DateTime.now().millisecondsSinceEpoch}',
      startTime: .zero,
      endTime: endTime,
      duration: durationSecs > 0 ? durationSecs : null,
    );
    editor.addSong(result, replacing: replacing);
  }

  /// Opens the voice-over recorder over the editor and appends the recorded
  /// takes to the editor timeline.
  ///
  /// [openVoiceOverRecorder] pauses the preview while the recorder is open and
  /// settles it again once it closes.
  ///
  /// Takes are laid back-to-back: the first starts at the beginning and each
  /// subsequent take starts where the previous one ended, or back at the
  /// beginning once the previous one reached the end, clamped to the clip
  /// length (at most [ClipEditorState.maxOutputDuration]). All takes are
  /// committed in a single history entry so one undo removes them together.
  Future<void> _openVoiceOver({required VideoEditorMainBloc mainBloc}) async {
    await stepAsideCollabRoomPartCall(ref);
    if (!mounted) return;
    final availableDuration = resolveVoiceOverAvailableDuration(
      clipDuration: _clipEditorBloc.state.totalDuration,
      maxDuration: _clipEditorBloc.state.maxOutputDuration,
    );

    // Count voice-over already on the timeline so the take numbering continues
    // (e.g. "Recording 5") instead of restarting at 1.
    final priorTakeCount = countPriorVoiceOverTakes(
      audioTracks: _timelineOverlayBloc.state.audioTracks,
      voiceOverIdPrefix: VoiceOverCubit.voiceOverIdPrefix,
    );

    final takes = await openVoiceOverRecorder(
      context,
      mainBloc: mainBloc,
      availableDuration: availableDuration,
      priorTakeCount: priorTakeCount,
      playTime: _playTimeNotifier,
    );
    // Committed (Done) takes whose files never reach the timeline belong to no
    // draft, so the deferred draft-scoped cleanup can't reclaim them. Delete
    // them on every early return below to avoid permanent orphans. (A close/
    // discard returns null here and the cubit already deleted those files.)
    if (!mounted) {
      await deleteVoiceOverTakeFiles(takes);
      return;
    }
    _comeBackToCall();
    if (takes == null || takes.isEmpty) return;

    // The recorder's per-take duration is derived from amplitude-sample counts
    // and can drift from the encoded file. Probe each file's real duration up
    // front so the committed timeline window matches the audio (mirrors the
    // music-library path).
    final takeSecs = <double>[];
    for (final take in takes) {
      takeSecs.add(await resolveRecordedTakeDurationSecs(take));
    }
    if (!mounted) {
      await deleteVoiceOverTakeFiles(takes);
      return;
    }

    final editor = _editorKey.currentState;
    if (editor == null) {
      await deleteVoiceOverTakeFiles(takes);
      return;
    }
    final placed = placeVoiceOverTakes(
      takes: takes,
      takeDurationsSecs: takeSecs,
      availableDuration: availableDuration,
      nowMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (placed.isEmpty) {
      await deleteVoiceOverTakeFiles(takes);
      return;
    }

    editor.addHistoryBehindCaptionPreview(
      () => editor.addHistory(
        meta: buildAppendedAudioMeta(
          activeMeta: editor.stateManager.activeMeta,
          existingTracks: editor.stateManager.audioTracks,
          newTracks: placed,
        ),
      ),
    );
  }

  /// Resolves the sound's duration in seconds, probing the source via
  /// [ProVideoEditor.getMetadata] when the event carries no duration tag
  /// (common for Nostr sounds). Returns the tagged duration when present, or
  /// `0` when it can't be determined.
  Future<double> _resolveSoundDurationSecs(AudioEvent sound) async {
    final tagged = sound.duration ?? 0;
    if (tagged > 0) return tagged;

    final source = _editorVideoFor(sound);
    if (source == null) return 0;
    try {
      final metadata = await ProVideoEditor.instance.getMetadata(source);
      return metadata.duration.inMilliseconds / 1000.0;
    } catch (e, s) {
      Log.error(
        'Failed to probe audio duration for ${sound.id}',
        name: 'VideoEditorScreen',
        category: LogCategory.video,
        error: e,
        stackTrace: s,
      );
      return 0;
    }
  }

  /// Backfills a real duration onto persisted audio tracks that carry none.
  ///
  /// Sounds added before [_resolveSoundDurationSecs] existed (or from Nostr
  /// events without a duration tag) persist `duration == 0`, which becomes a
  /// zero-length timeline window (`endTime == 0`) — an invisible bar. Probe the
  /// source once, recompute `endTime`, and rewrite the editor history so the
  /// repair persists. Each track is attempted at most once per session.
  Future<void> _healMissingAudioDurations(List<AudioEvent> tracks) async {
    final pending = tracks
        .where(
          (t) =>
              (t.duration ?? 0) <= 0 && !_durationHealAttempted.contains(t.id),
        )
        .toList(growable: false);
    if (pending.isEmpty) return;
    _durationHealAttempted.addAll(pending.map((t) => t.id));

    final resolved = <String, double>{};
    for (final track in pending) {
      final secs = await _resolveSoundDurationSecs(track);
      if (secs > 0) resolved[track.id] = secs;
    }
    if (!mounted || resolved.isEmpty) return;

    final editor = _editorKey.currentState;
    if (editor == null) return;

    final clipDuration = _clipEditorBloc.state.totalDuration;
    final maxDuration = _clipEditorBloc.state.maxOutputDuration;
    final healed = editor.stateManager.audioTracks.map((track) {
      final secs = resolved[track.id];
      if (secs == null) return track;
      // How long the whole sound plays on the timeline at its speed or ramp.
      final audioDuration = track.timelineSpanOf(
        Duration(milliseconds: (secs * 1000).toInt()),
      );
      final endTime = [
        audioDuration,
        clipDuration,
        maxDuration,
      ].reduce((a, b) => a < b ? a : b);
      return track.copyWith(duration: secs, endTime: endTime);
    }).toList();

    editor.addHistoryBehindCaptionPreview(
      () => editor.addHistory(
        meta: {
          ...editor.stateManager.activeMeta,
          VideoEditorConstants.audioStateHistoryKey: healed
              .map((e) => e.toJson())
              .toList(),
        },
      ),
    );
  }

  /// Extracts waveform data for an audio track and updates the timeline
  /// overlay with the samples.
  ///
  /// Always extracts the **full source file**. Windowing to
  /// `[startOffset, startOffset + span]` is [StereoWaveformPainter]'s job via
  /// its `startOffset` / `maxDuration` args (see `_SoundContent`). Extracting a
  /// pre-windowed segment here would (a) double-window against the painter's
  /// offset and (b) restyle bar heights on every left-trim, because the
  /// painter normalizes against the loudest sample in the arrays it is given.
  ///
  /// The measured duration travels with the samples: covering the whole source
  /// makes it the source duration, which is the basis the painter maps samples
  /// to time against. Sounds whose `duration` never resolved
  /// (see [_healMissingAudioDurations]) would otherwise reach the painter with
  /// no basis and draw the entire file squeezed into the visible bar.
  Future<void> _extractWaveform(AudioEvent audio) async {
    final video = _editorVideoFor(audio);
    if (video == null) return;

    try {
      final data = await ProVideoEditor.instance.getWaveform(
        WaveformConfigs(video: video),
      );
      if (!mounted) return;
      _timelineOverlayBloc.add(
        TimelineOverlayWaveformLoaded(
          itemId: audio.id,
          leftChannel: data.leftChannel,
          rightChannel: data.rightChannel,
          sourceDuration: data.duration,
        ),
      );
    } catch (e, s) {
      Log.error(
        'Failed to extract timeline waveform: $e',
        name: 'VideoEditorScreen',
        category: LogCategory.video,
        error: e,
        stackTrace: s,
      );
    }
  }

  /// Awaits the entrance transition of a screen pushed over the editor.
  ///
  /// Uses the screen's own context, which sits **above** the canvas's nested
  /// `Navigator`, so `ModalRoute.of` resolves to the go_router editor route
  /// whose `secondaryAnimation` the push actually drives. The canvas's own
  /// context resolves to that inner route instead, which the outer push never
  /// animates — so the canvas delegates here.
  Future<void> _awaitMetadataCoverTransition() => awaitPushTransition(
    context,
    timeout: VideoEditorConstants.coverTransitionTimeout,
  );

  /// Whether the first clip is a video, not a stop motion's stills.
  bool get _startsOnVideo =>
      ref.read(clipManagerProvider).firstClipOrNull?.video != null;

  @override
  Widget build(BuildContext context) {
    // Read here, not in the cubit's create, which may not depend on the
    // locale's inherited widgets.
    final dateStampLayout = _dateStampLayoutOf(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => VideoEditorMainBloc(
            startWithQuickTools: true,
            viewRepository: ref.read(editorViewRepositoryProvider),
          ),
        ),
        BlocProvider(
          // Extracted from the first build on where the clips are there
          // already, so the frame is usually in before the preview opens. A
          // draft's clips only load later.
          lazy: widget.draftId != null || !_startsOnVideo,
          create: (_) => LoopStartFrameCubit(
            clip: ref.read(clipManagerProvider).clips.first,
            // The recorder extracts it ahead of time.
            frameExtractor: switch (widget.openRequest) {
              final RecorderEditorOpening opening => opening.startFrameOf,
              _ => null,
            },
          ),
        ),
        BlocProvider.value(value: _stickerBloc),
        BlocProvider(create: (_) => VideoEditorFilterBloc()),
        BlocProvider(create: (_) => VideoEditorTuneBloc()),
        BlocProvider(
          create: (_) => VideoEditorEffectsCubit(
            dateStampLayout: dateStampLayout,
            drawEmoji: emojiPictureOf,
          ),
        ),
        // Shared persistence owner so overlapping editors serialize writes to
        // the favorite and recent effect preference keys.
        BlocProvider(
          create: (_) => EffectShortcutsCubit(
            repository: ref.read(effectShortcutsRepositoryProvider),
          ),
        ),
        BlocProvider(
          create: (_) => FilterFavoritesCubit(
            repository: ref.read(filterFavoritesRepositoryProvider),
          ),
        ),
        BlocProvider(
          create: (_) => LastEditorToolCubit(
            repository: ref.read(editorViewRepositoryProvider),
          ),
        ),
        BlocProvider(create: (_) => VideoEditorAudioVisualizerCubit()),
        BlocProvider(create: (_) => VideoEditorDrawBloc()),
        BlocProvider(create: (_) => VideoEditorTextBloc()),
        BlocProvider.value(value: _timelineOverlayBloc),
        BlocProvider.value(value: _clipEditorBloc),
        BlocProvider(create: (_) => LayerTrackingCubit()),
        BlocProvider(create: (_) => StyleClipboardCubit()),
        BlocProvider(create: (_) => TextWrapHintCubit()),
        BlocProvider(create: (_) => AnimatedStickersCubit()),
        BlocProvider(
          // Read right away: a draft's effects show their names on the timeline.
          lazy: false,
          create: (_) {
            final cubit = EffectCatalogCubit(
              repository: openVineEffectCatalog,
              shaderCheck: openVineShaderCheck,
            );
            _runDetached(cubit.loadStored(), 'read the effect catalog');
            return cubit;
          },
        ),
        BlocProvider(
          create: (_) =>
              LoopSuggestionCubit(repository: createLoopAlignmentRepository()),
        ),
        BlocProvider(
          create: (_) => LoopAvailabilityCubit(
            repository: createLoopAlignmentRepository(),
          ),
        ),
      ],
      child: BlocListener<TimelineOverlayBloc, TimelineOverlayState>(
        listenWhen: (previous, current) =>
            previous.audioTracks != current.audioTracks,
        listener: (context, state) {
          final existingWaveformIds = state.items
              .where((i) => i.waveformLeftChannel != null)
              .map((i) => i.id)
              .toSet();

          for (final audio in state.audioTracks) {
            // Full-source samples are offset-invariant; the painter scrolls
            // via startOffset. Re-extract only when this track has no samples
            // yet (new sound, or a rebuild that dropped the cache).
            if (!existingWaveformIds.contains(audio.id)) {
              _runDetached(_extractWaveform(audio), 'extract audio waveform');
            }
          }

          _runDetached(
            _healMissingAudioDurations(state.audioTracks),
            'heal missing audio durations',
          );
        },
        child: Builder(
          builder: (context) {
            final clip = ref.watch(
              clipManagerProvider.select((s) => s.firstClipOrNull),
            );
            return VideoEditorScope(
              editorKey: _editorKey,
              removeAreaKey: _removeAreaKey,
              canvasBodyKey: _canvasBodyKey,
              originalClipAspectRatio: clip?.originalAspectRatio ?? 9 / 16,
              targetClipAspectRatio: clip?.targetAspectRatio.value,
              bodySizeNotifier: _bodySizeNotifier,
              zoomMatrixNotifier: _zoomMatrixNotifier,
              playTimeNotifier: _playTimeNotifier,
              playheadAdvancingNotifier: _playheadAdvancingNotifier,
              liveVolumeNotifier: _liveVolumeNotifier,
              cancelLiveVolumePreview: _cancelLiveVolumePreview,
              liveEqualizerNotifier: _liveEqualizerNotifier,
              liveClipMaskNotifier: _liveClipMaskNotifier,
              liveClipKeyframesNotifier: _liveClipKeyframesNotifier,
              liveCaptionTrackNotifier: _liveCaptionTrackNotifier,
              canvasToolPanelHeightNotifier: _canvasToolPanelHeightNotifier,
              clipFrameTracker: _clipFrameTracker,
              previewReleasedNotifier: _previewReleasedNotifier,
              previewDecoders: _previewDecoders,
              layerCaptureNotifier: _layerCaptureNotifier,
              secondaryCameraPlacementNotifier:
                  _secondaryCameraPlacementNotifier,
              fromLibrary: widget.fromLibrary,
              readyTrace: _readyTrace,
              onOpenCamera: () => _runDetached(
                _openCamera(
                  clipEditorBloc: context.read<ClipEditorBloc>(),
                  playhead: context
                      .read<VideoEditorMainBloc>()
                      .state
                      .currentPosition,
                ),
                'open camera recorder',
              ),
              onOpenClipsEditor: () {
                final mainBloc = context.read<VideoEditorMainBloc>();
                final clipEditorBloc = context.read<ClipEditorBloc>();
                _runDetached(
                  _openClipsEditor(
                    mainBloc: mainBloc,
                    clipEditorBloc: clipEditorBloc,
                  ),
                  'open clips editor',
                );
              },
              onOpenLayout: () {
                final mainBloc = context.read<VideoEditorMainBloc>();
                final clipEditorBloc = context.read<ClipEditorBloc>();
                _runDetached(
                  _openSplitScreenLayout(
                    mainBloc: mainBloc,
                    clipEditorBloc: clipEditorBloc,
                  ),
                  'open split-screen layout',
                );
              },
              onAddStickers: () =>
                  _runDetached(_addStickers(), 'open sticker picker'),
              onFreshSessionReady: _placeContextStickers,
              onAddAudioVisualizer: () => _runDetached(
                _addAudioVisualizer(
                  context.read<VideoEditorAudioVisualizerCubit>(),
                ),
                'open audio visualizer sheet',
              ),
              onAddEditTextLayer: ([layer]) {
                final mainBloc = context.read<VideoEditorMainBloc>();
                final textBloc = context.read<VideoEditorTextBloc>();

                return _addEditTextLayer(
                  mainBloc: mainBloc,
                  textBloc: textBloc,
                  layer: layer,
                );
              },
              onOpenMusicLibrary: () => _runDetached(
                pausePreviewWhile(
                  context.read<VideoEditorMainBloc>(),
                  _openMusicLibrary,
                ),
                'open music library',
              ),
              onReplaceSong: (song) => _runDetached(
                pausePreviewWhile(
                  context.read<VideoEditorMainBloc>(),
                  () => _openMusicLibrary(replacing: song),
                ),
                'open music library to replace the song',
              ),
              onOpenVoiceOver: () {
                final mainBloc = context.read<VideoEditorMainBloc>();
                _runDetached(
                  _openVoiceOver(mainBloc: mainBloc),
                  'open voice-over recorder',
                );
              },
              onOpenCaptions: () {
                final mainBloc = context.read<VideoEditorMainBloc>();
                final clipEditorBloc = context.read<ClipEditorBloc>();
                _runDetached(
                  _openCaptions(
                    mainBloc: mainBloc,
                    clipEditorBloc: clipEditorBloc,
                  ),
                  'open captions editor',
                );
              },
              onOpenEffects: () => openEffectsEditor(
                context.read<VideoEditorMainBloc>(),
                context.read<VideoEditorEffectsCubit>(),
                reduceMotion: context.reduceMotion,
              ),
              awaitPushCoverTransition: _awaitMetadataCoverTransition,
              // Leaving the editor is always a tap on its close button. The
              // iOS back swipe starts from any edge drag — scrubbing the
              // timeline, dragging a layer — and popped a saved draft back to
              // the library mid-edit. Blocking the pop here keeps the swipe off
              // whichever overlay is showing; the toolbar forwards Android's
              // system back to the close button.
              child: PopScope(
                canPop: false,
                child: ValueListenableBuilder<bool>(
                  valueListenable: _isLoadingDraft,
                  builder: (_, isLoading, _) => ScreenFrameTraceScope(
                    screen: .editor,
                    child: VideoEditorScaffold(isLoading: isLoading),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The source [ProVideoEditor] probes [sound] from, or `null` when it has
/// none.
///
/// Goes through [AudioEvent.resolvedSource], so a sound with a voice effect
/// is probed from its processed file whatever kind of sound it is.
EditorVideo? _editorVideoFor(AudioEvent sound) {
  final source = sound.resolvedSource;
  if (source == null) return null;
  return switch (source.kind) {
    AudioSourceKind.asset => EditorVideo.asset(source.path),
    AudioSourceKind.file => EditorVideo.file(source.path),
    AudioSourceKind.network => EditorVideo.network(source.path),
  };
}
