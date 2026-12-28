import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/repositories/editor_view_repository.dart';
import 'package:openvine/utils/sticker_emoji_font.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

part 'video_editor_main_event.dart';
part 'video_editor_main_state.dart';

/// BLoC for managing the video editor main screen state.
///
/// Handles:
/// - Undo/Redo availability
/// - Layer interaction state (scaling/rotating)
/// - Sub-editor open state and navigation
/// - Playback, seek and timeline mode state
/// - Handing the edit over to the export after Done
class VideoEditorMainBloc
    extends Bloc<VideoEditorMainEvent, VideoEditorMainState> {
  /// [startWithQuickTools] opens the start view instead of the timeline,
  /// unless [viewRepository] says that the timeline was open last time.
  VideoEditorMainBloc({
    bool startWithQuickTools = false,
    EditorViewRepository? viewRepository,
    Future<void> Function(Iterable<String> texts)? loadStickerFonts,
  }) : _loadStickerFonts = loadStickerFonts ?? loadStickerEmojiFontFor,
       _viewRepository = viewRepository,
       super(
         VideoEditorMainState(
           isQuickEdit:
               startWithQuickTools &&
               !(viewRepository?.wasTimelineOpen ?? false),
         ),
       ) {
    on<VideoEditorMainCapabilitiesChanged>(_onCapabilitiesChanged);
    on<VideoEditorLayerInteractionStarted>(_onLayerInteractionStarted);
    on<VideoEditorLayerInteractionEnded>(_onLayerInteractionEnded);
    on<VideoEditorLayerOverRemoveAreaChanged>(_onLayerOverRemoveAreaChanged);
    on<VideoEditorMainOpenSubEditor>(_onOpenSubEditor);
    on<VideoEditorMainSubEditorClosed>(_onSubEditorClosed);
    on<VideoEditorPlaybackChanged>(_onPlaybackChanged);
    on<VideoEditorPlayerReady>(_onPlayerReady);
    on<VideoEditorExternalPauseRequested>(_onExternalPauseRequested);
    on<VideoEditorPlaybackRestartRequested>(_onPlaybackRestartRequested);
    on<VideoEditorPlaybackToggleRequested>(_onPlaybackToggleRequested);
    on<VideoEditorSeekRequested>(_onSeekRequested);
    on<VideoEditorAuditionStarted>(_onAuditionStarted);
    on<VideoEditorAuditionEnded>(_onAuditionEnded);
    on<VideoEditorPositionChanged>(
      _onPositionChanged,
      transformer: restartable(),
    );
    on<VideoEditorDurationChanged>(_onDurationChanged);
    on<VideoEditorVolumeEditModeToggled>(_onVolumeEditModeToggled);
    on<VideoEditorReorderingChanged>(_onReorderingChanged);
    on<VideoEditorTimelineOpened>((event, emit) {
      emit(state.copyWith(isQuickEdit: false));
      return _saveTimelineOpen(isOpen: true);
    });
    on<VideoEditorTimelineClosed>((event, emit) {
      emit(state.copyWith(isQuickEdit: true, isVolumeEditMode: false));
      return _saveTimelineOpen(isOpen: false);
    });
    on<VideoEditorSlidePointPlacementChanged>(_onSlidePointPlacementChanged);
    on<VideoEditorTrackRegionMarkingChanged>(_onTrackRegionMarkingChanged);
    on<VideoEditorMaskEditingChanged>(_onMaskEditingChanged);
    on<VideoEditorClipMotionEditingChanged>(_onClipMotionEditingChanged);
    on<VideoEditorDetachedClipOpacityPreviewChanged>(
      _onDetachedClipOpacityPreviewChanged,
    );
    // Concurrent, so a request while one waits for its fonts sees it pending
    // and is ignored, and a cancel lands while the fonts still load.
    on<VideoEditorFinishRequested>(
      _onFinishRequested,
      transformer: concurrent(),
    );
    on<VideoEditorFinishCancelled>(_onFinishCancelled);
  }

  /// Loads the fonts the given sticker texts draw in.
  final Future<void> Function(Iterable<String> texts) _loadStickerFonts;

  final EditorViewRepository? _viewRepository;

  /// Updates undo/redo state based on editor capabilities.
  void _onCapabilitiesChanged(
    VideoEditorMainCapabilitiesChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(canUndo: event.canUndo, canRedo: event.canRedo));
  }

  void _onLayerInteractionStarted(
    VideoEditorLayerInteractionStarted event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(isLayerInteractionActive: true));
  }

  void _onLayerInteractionEnded(
    VideoEditorLayerInteractionEnded event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(
      state.copyWith(
        isLayerInteractionActive: false,
        isLayerOverRemoveArea: false,
      ),
    );
  }

  void _onLayerOverRemoveAreaChanged(
    VideoEditorLayerOverRemoveAreaChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    if (state.isLayerOverRemoveArea != event.isOver) {
      emit(state.copyWith(isLayerOverRemoveArea: event.isOver));
    }
  }

  void _onOpenSubEditor(
    VideoEditorMainOpenSubEditor event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(openSubEditor: event.type));
  }

  void _onSubEditorClosed(
    VideoEditorMainSubEditorClosed event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(clearOpenSubEditor: true));
  }

  void _onPlaybackChanged(
    VideoEditorPlaybackChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(isPlaying: event.isPlaying));
  }

  void _onPlayerReady(
    VideoEditorPlayerReady event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(
      state.copyWith(
        isPlayerReady: event.isReady,
        hasPlayerLoadFailed: event.hasLoadFailed,
      ),
    );
  }

  void _onExternalPauseRequested(
    VideoEditorExternalPauseRequested event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(isExternalPauseRequested: event.isPaused));
  }

  void _onPlaybackRestartRequested(
    VideoEditorPlaybackRestartRequested event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(
      state.copyWith(
        playbackRestartCounter: state.playbackRestartCounter + 1,
        isExternalPauseRequested: false,
      ),
    );
  }

  void _onPlaybackToggleRequested(
    VideoEditorPlaybackToggleRequested event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(
      state.copyWith(
        playbackToggleCounter: state.playbackToggleCounter + 1,
        isExternalPauseRequested: false,
      ),
    );
  }

  void _onSeekRequested(
    VideoEditorSeekRequested event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(
      state.copyWith(
        seekPosition: event.position,
        seekCounter: state.seekCounter + 1,
      ),
    );
  }

  void _onAuditionStarted(
    VideoEditorAuditionStarted event,
    Emitter<VideoEditorMainState> emit,
  ) {
    if (event.end == event.start) return;
    final audition = (start: event.start, end: event.end);
    final isInside = auditionContains(audition, state.currentPosition);
    final startsPlayback = !state.isPlaying;
    // The seek goes out before the play, so the player starts where the
    // audition does rather than sounding a moment of where it was.
    emit(
      state.copyWith(
        audition: audition,
        auditionOwner: event.owner,
        pausesAfterAudition: startsPlayback,
        isAuditionSeekPending: !isInside,
        seekPosition: isInside ? null : event.start,
        seekCounter: isInside ? null : state.seekCounter + 1,
      ),
    );
    if (!startsPlayback) return;
    emit(
      state.copyWith(
        playbackToggleCounter: state.playbackToggleCounter + 1,
        isExternalPauseRequested: false,
      ),
    );
  }

  void _onAuditionEnded(
    VideoEditorAuditionEnded event,
    Emitter<VideoEditorMainState> emit,
  ) {
    if (state.audition == null ||
        (event.owner != null && event.owner != state.auditionOwner)) {
      return;
    }
    final pauses = state.pausesAfterAudition && state.isPlaying;
    emit(
      state.copyWith(
        clearAudition: true,
        pausesAfterAudition: false,
        isAuditionSeekPending: false,
        playbackToggleCounter: pauses ? state.playbackToggleCounter + 1 : null,
      ),
    );
  }

  /// Takes the player's position and, during an audition, sends playback
  /// that has left the auditioned stretch back to its start — once per
  /// departure, as the player reports the old position until the seek lands.
  ///
  /// A seek can also be dropped: on iOS one sent as the player's loop moves
  /// on to its next lap, which an audition ending where the video ends always
  /// is. Playback then comes round from the start of the video, before the
  /// stretch, and is sent back again.
  void _onPositionChanged(
    VideoEditorPositionChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    final audition = state.audition;
    final position = event.position;
    if (audition == null) {
      emit(state.copyWith(currentPosition: position));
      return;
    }
    final isInside = auditionContains(audition, position);
    final isSeekLost =
        state.isAuditionSeekPending &&
        position < audition.start &&
        position < state.currentPosition;
    if (isInside ||
        (state.isAuditionSeekPending && !isSeekLost) ||
        !state.isPlaying) {
      emit(
        state.copyWith(
          currentPosition: position,
          isAuditionSeekPending: isInside ? false : null,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        currentPosition: position,
        isAuditionSeekPending: true,
        seekPosition: audition.start,
        seekCounter: state.seekCounter + 1,
      ),
    );
  }

  void _onDurationChanged(
    VideoEditorDurationChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(
      state.copyWith(
        totalDuration: event.duration,
        isShortLoop: event.isShortLoop,
      ),
    );
  }

  void _onVolumeEditModeToggled(
    VideoEditorVolumeEditModeToggled event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(isVolumeEditMode: !state.isVolumeEditMode));
  }

  void _onReorderingChanged(
    VideoEditorReorderingChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(isReordering: event.isReordering));
  }

  /// Remembers the view for the next editor. A failed write only forgets it.
  Future<void> _saveTimelineOpen({required bool isOpen}) async {
    try {
      await _viewRepository?.saveTimelineOpen(isOpen: isOpen);
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

  void _onSlidePointPlacementChanged(
    VideoEditorSlidePointPlacementChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(isPlacingSlidePoint: event.isPlacing));
  }

  void _onTrackRegionMarkingChanged(
    VideoEditorTrackRegionMarkingChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(isMarkingTrackRegion: event.isMarking));
  }

  /// Hands the edit over once the fonts its social stickers draw in are
  /// loaded and the layers still being placed are in: the export captures
  /// the stickers as they show, and a viewer's copy draws its emoji in the
  /// same font. A request while one is pending is ignored, and one cancelled
  /// meanwhile, or replaced by a newer one, never hands over.
  Future<void> _onFinishRequested(
    VideoEditorFinishRequested event,
    Emitter<VideoEditorMainState> emit,
  ) async {
    if (state.isFinishing) return;
    final finish = state.finishCounter + 1;
    emit(state.copyWith(isFinishing: true, finishCounter: finish));
    await _loadStickerFonts(event.stickerTexts);
    if (event.pendingLayers case final pending?) {
      try {
        await pending;
      } catch (_) {
        // The canvas logged the failure; the edit goes without that layer.
      }
    }
    if (!state.isFinishing || state.finishCounter != finish) return;
    emit(
      state.copyWith(
        isFinishing: false,
        handOverCounter: state.handOverCounter + 1,
      ),
    );
  }

  void _onFinishCancelled(
    VideoEditorFinishCancelled event,
    Emitter<VideoEditorMainState> emit,
  ) {
    if (!state.isFinishing) return;
    emit(state.copyWith(isFinishing: false));
  }

  void _onMaskEditingChanged(
    VideoEditorMaskEditingChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(isEditingMask: event.isEditing));
  }

  void _onClipMotionEditingChanged(
    VideoEditorClipMotionEditingChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    emit(state.copyWith(isEditingClipMotion: event.isEditing));
  }

  void _onDetachedClipOpacityPreviewChanged(
    VideoEditorDetachedClipOpacityPreviewChanged event,
    Emitter<VideoEditorMainState> emit,
  ) {
    final preview = event.preview;
    emit(
      preview == null
          ? state.copyWith(clearDetachedClipOpacityPreview: true)
          : state.copyWith(detachedClipOpacityPreview: preview),
    );
  }
}
