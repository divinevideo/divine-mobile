part of 'video_recorder_bloc.dart';

/// Base event type for [VideoRecorderBloc].
sealed class VideoRecorderEvent extends Equatable {
  const VideoRecorderEvent();

  @override
  List<Object?> get props => [];
}

/// Initializes the camera. Restores last-used recorder mode and lens
/// from preferences.
final class VideoRecorderInitializeRequested extends VideoRecorderEvent {
  const VideoRecorderInitializeRequested({
    this.videoQuality = VideoEditorConstants.quality,
    this.fromEditor = false,
    this.recorderMode,
    this.autoStartRecording = false,
    this.collabPart = false,
  });

  final DivineVideoQuality videoQuality;

  /// Whether the recorder was opened as an overlay from the video editor.
  ///
  /// When `true`, the persisted recorder mode is NOT restored on init, so
  /// reopening the camera from the editor cannot wipe in-memory editor state
  /// (title, description, clips) via a stale `classic`/`upload` mode.
  final bool fromEditor;

  /// Mode to open in instead of the persisted last-used one.
  ///
  /// Persisted as the new last-used mode before the camera starts, so a
  /// re-initialization later in the session (returning from the editor or
  /// the library) restores this mode rather than the previous session's —
  /// which would clear the clips recorded in it. Ignored when [fromEditor]
  /// is `true`: the editor reopens the camera in the session's current mode.
  final VideoRecorderMode? recorderMode;

  /// Starts recording as soon as the camera is ready.
  ///
  /// Dispatches [VideoRecorderRecordingStartRequested] at the end of a
  /// successful initialization; a camera that fails to initialize never
  /// starts recording. Used by the bottom-nav hold-to-record shortcut.
  final bool autoStartRecording;

  /// Films someone's part of a collaborative room: opens in capture mode
  /// without touching the persisted last-used mode, and caps the part at the
  /// post length.
  final bool collabPart;

  @override
  List<Object?> get props => [
    videoQuality,
    fromEditor,
    recorderMode,
    autoStartRecording,
    collabPart,
  ];
}

/// Forwarded from `WidgetsBindingObserver.didChangeAppLifecycleState`.
final class VideoRecorderAppLifecycleChanged extends VideoRecorderEvent {
  const VideoRecorderAppLifecycleChanged(
    this.state, {
    this.isTabTransition = false,
  }) : isTipsSheetTransition = false;

  /// Holds the preview paused across actual OS foreground transitions.
  const VideoRecorderAppLifecycleChanged.tipsSheet({required bool isOpen})
    : state = isOpen ? AppLifecycleState.paused : AppLifecycleState.resumed,
      isTabTransition = false,
      isTipsSheetTransition = true;

  final AppLifecycleState state;
  final bool isTabTransition;
  final bool isTipsSheetTransition;

  @override
  List<Object?> get props => [state, isTabTransition, isTipsSheetTransition];
}

/// Temporarily pauses remote record control (volume buttons / Bluetooth).
///
/// Call while a sheet covers the preview, such as the sound picker, the color
/// mask settings or the autosave offer, so a press cannot start a take behind
/// it and the sound picker's previews get the MediaSession back. Sheets shown
/// with `showWithRemoteRecordPaused` send this and its resume themselves.
/// Each pause needs a matching resume; overlapping sheets keep control paused
/// until the last one closes.
final class VideoRecorderRemoteRecordPaused extends VideoRecorderEvent {
  const VideoRecorderRemoteRecordPaused();
}

/// Resumes remote record control after [VideoRecorderRemoteRecordPaused].
final class VideoRecorderRemoteRecordResumed extends VideoRecorderEvent {
  const VideoRecorderRemoteRecordResumed();
}

/// The recorded clips or the selected sound changed outside the recorder's
/// own start and stop (a clip was added, deleted or restored, or a sound was
/// picked or removed), so remote controls mirroring the clip budget and the
/// shutter need the new state.
final class VideoRecorderRemoteStateRefreshRequested
    extends VideoRecorderEvent {
  const VideoRecorderRemoteStateRefreshRequested();
}

/// The persisted clip library changed under the open recorder by something
/// other than its own takes, such as discarding the autosaved session, which
/// deletes the clips only that session held.
final class VideoRecorderLibraryChanged extends VideoRecorderEvent {
  const VideoRecorderLibraryChanged();
}

/// Cycles flash mode `off → torch → auto → off`.
final class VideoRecorderFlashToggled extends VideoRecorderEvent {
  const VideoRecorderFlashToggled();
}

/// Toggles aspect ratio between square (1:1) and vertical (9:16).
final class VideoRecorderAspectRatioToggled extends VideoRecorderEvent {
  const VideoRecorderAspectRatioToggled();
}

/// Sets aspect ratio directly.
final class VideoRecorderAspectRatioSet extends VideoRecorderEvent {
  const VideoRecorderAspectRatioSet(this.ratio);

  final model.AspectRatio ratio;

  @override
  List<Object?> get props => [ratio];
}

/// Switches between front and back camera.
///
/// Ignored while a take is starting, running or being finalized, because the
/// rebind would end it.
final class VideoRecorderCameraSwitched extends VideoRecorderEvent {
  const VideoRecorderCameraSwitched();
}

/// Sets the video stabilization mode.
///
/// Ignored while a take is starting, running or being finalized, because on
/// Android the rebind would end it.
final class VideoRecorderStabilizationModeSet extends VideoRecorderEvent {
  const VideoRecorderStabilizationModeSet(this.mode);

  final DivineVideoStabilizationMode mode;

  @override
  List<Object?> get props => [mode];
}

/// Switches to a specific camera lens.
///
/// Ignored while a take is starting, running or being finalized, because the
/// rebind would end it.
final class VideoRecorderLensSet extends VideoRecorderEvent {
  const VideoRecorderLensSet(this.lens);

  final DivineCameraLens lens;

  @override
  List<Object?> get props => [lens];
}

/// Sets camera zoom level (ignored outside the camera's min/max).
final class VideoRecorderZoomLevelSet extends VideoRecorderEvent {
  const VideoRecorderZoomLevelSet(this.value);

  final double value;

  @override
  List<Object?> get props => [value];
}

/// Sets camera focus point (normalized 0..1 coordinates). The point is
/// auto-hidden ~800ms later.
final class VideoRecorderFocusPointSet extends VideoRecorderEvent {
  const VideoRecorderFocusPointSet(this.value);

  final Offset value;

  @override
  List<Object?> get props => [value];
}

/// Sets camera exposure point (normalized 0..1 coordinates).
final class VideoRecorderExposurePointSet extends VideoRecorderEvent {
  const VideoRecorderExposurePointSet(this.value);

  final Offset value;

  @override
  List<Object?> get props => [value];
}

/// Record-button tap. Dispatches start or stop depending on current
/// recording state.
final class VideoRecorderRecordingToggleRequested extends VideoRecorderEvent {
  const VideoRecorderRecordingToggleRequested();
}

/// Starts recording, including the optional countdown timer.
///
/// Registered with `transformer: sequential()` so start requests are
/// handled FIFO, one at a time.
final class VideoRecorderRecordingStartRequested extends VideoRecorderEvent {
  const VideoRecorderRecordingStartRequested();
}

/// Stops recording and processes the resulting clip (metadata,
/// thumbnail, ghost frame). When [result] is supplied, the camera
/// auto-stopped (e.g. recording limit reached, or the capture session
/// was interrupted and native salvaged what it could) and the recording
/// itself is already finalized. Without one, the camera service is asked
/// for the file: after a Stop tap, or after an auto-stop that captured
/// nothing, in which case the service reports no file.
///
/// Registered with `transformer: sequential()` — see
/// [VideoRecorderRecordingStartRequested].
final class VideoRecorderRecordingStopRequested extends VideoRecorderEvent {
  const VideoRecorderRecordingStopRequested()
    : result = null,
      _teardown = null,
      _isAutoStop = false;

  const VideoRecorderRecordingStopRequested._forTeardown(this._teardown)
    : result = null,
      _isAutoStop = false;

  /// The camera ended the take on its own, handing over [result] when it
  /// captured anything.
  const VideoRecorderRecordingStopRequested._autoStop(this.result)
    : _teardown = null,
      _isAutoStop = true;

  final EditorVideo? result;
  final Completer<void>? _teardown;

  /// Whether the camera ended the take rather than the user. Telemetry only:
  /// a stop handles a camera's result the same way whoever asked for it.
  final bool _isAutoStop;

  @override
  List<Object?> get props => [
    result,
    if (_teardown != null) _teardown,
    if (_isAutoStop) _isAutoStop,
  ];
}

/// A long-press gesture began — captures the current zoom as the base that
/// subsequent [VideoRecorderZoomedByLongPress] drags are measured from.
///
/// Recording-start already anchors the base for hold-to-record, but a
/// long-press that lands on a recording started elsewhere (tap, volume key,
/// BLE remote) never re-runs that path, so it needs its own capture.
final class VideoRecorderLongPressZoomStarted extends VideoRecorderEvent {
  const VideoRecorderLongPressZoomStarted();
}

/// Adjusts zoom by vertical drag offset during a long-press gesture.
final class VideoRecorderZoomedByLongPress extends VideoRecorderEvent {
  const VideoRecorderZoomedByLongPress(this.offsetFromOrigin);

  final Offset offsetFromOrigin;

  @override
  List<Object?> get props => [offsetFromOrigin];
}

/// Pinch-to-zoom gesture started — captures the base zoom level.
final class VideoRecorderScaleStarted extends VideoRecorderEvent {
  const VideoRecorderScaleStarted(this.details);

  final ScaleStartDetails details;

  @override
  List<Object?> get props => [details];
}

/// Pinch-to-zoom gesture update — drives the snap-to-1x detent.
final class VideoRecorderScaleUpdated extends VideoRecorderEvent {
  const VideoRecorderScaleUpdated(this.details);

  final ScaleUpdateDetails details;

  @override
  List<Object?> get props => [details];
}

/// Scale gesture on the preview ended (all pointers lifted or the pointer
/// configuration changed) — releases the zoom ruler's pinch guard.
final class VideoRecorderScaleEnded extends VideoRecorderEvent {
  const VideoRecorderScaleEnded();
}

/// Disposes the camera service so the next route can take over the
/// AVAudioSession cleanly. The View dispatches this while navigating
/// away from the recorder, once the push transition is past the visible
/// frame. Pair with [VideoRecorderInitializeRequested] on return.
final class VideoRecorderCameraPausedForNavigation extends VideoRecorderEvent {
  const VideoRecorderCameraPausedForNavigation({this.completion});

  /// Optional completion signal for callers that must run after camera dispose.
  final Completer<void>? completion;

  @override
  List<Object?> get props => [completion];
}

/// Locks recording and detaches the remote (volume / Bluetooth) trigger the
/// moment a navigation push away from the recorder begins — while the camera is
/// still live, before [VideoRecorderCameraPausedForNavigation] disposes it.
///
/// Dispatched at the start of a navigation flow so a remote trigger that races
/// the push can't start (or leave) a recording on a camera that is about to be
/// torn down, which would otherwise strand the recorder. Cleared by
/// [VideoRecorderInitializeRequested] on return.
final class VideoRecorderRecordingLockedForNavigation
    extends VideoRecorderEvent {
  const VideoRecorderRecordingLockedForNavigation();
}

/// Marks the recorder's way to the editor (or the metadata screen, in modes
/// without one) as started, so a second request is ignored until it ends.
///
/// Dispatched when the request is made, before the auth wait and analytics it
/// runs through, because that is the window a second tap on "next" lands in.
/// Ended by [VideoRecorderEditorNavigationEnded].
final class VideoRecorderEditorNavigationStarted extends VideoRecorderEvent {
  const VideoRecorderEditorNavigationStarted();
}

/// Ends what [VideoRecorderEditorNavigationStarted] started: the pushed route
/// has returned, or the attempt stopped before pushing one.
final class VideoRecorderEditorNavigationEnded extends VideoRecorderEvent {
  const VideoRecorderEditorNavigationEnded();
}

/// Sets the recorder mode. Switching between recording modes clears
/// recorded clips and resets the editor, also when
/// [VideoRecorderMode.upload] sits in between; only leaving Upload for the
/// recording mode it was entered from preserves both.
final class VideoRecorderRecorderModeSet extends VideoRecorderEvent {
  const VideoRecorderRecorderModeSet(
    this.mode, {
    this.keepAutosavedDraft = false,
  });

  final VideoRecorderMode mode;

  /// When true the autosaved draft in the database is preserved.
  final bool keepAutosavedDraft;

  @override
  List<Object?> get props => [mode, keepAutosavedDraft];
}

/// Shows [mode] for a session restored with its clips, such as an autosaved
/// 60s recording, keeping the clips a [VideoRecorderRecorderModeSet] switch
/// would clear.
final class VideoRecorderSessionModeRestored extends VideoRecorderEvent {
  const VideoRecorderSessionModeRestored(this.mode);

  final VideoRecorderMode mode;

  @override
  List<Object?> get props => [mode];
}

/// Moves the timer to the next of the mode's
/// [VideoRecorderMode.timerDurations], wrapping back to off.
final class VideoRecorderTimerCycled extends VideoRecorderEvent {
  const VideoRecorderTimerCycled();
}

/// Resets recorder state to its initial values.
final class VideoRecorderResetRequested extends VideoRecorderEvent {
  const VideoRecorderResetRequested();
}

/// Picks which frame, if any, the ghost lays over the preview.
final class VideoRecorderGhostFrameModeSet extends VideoRecorderEvent {
  const VideoRecorderGhostFrameModeSet(this.mode);

  /// The frame to ghost, or [GhostFrameMode.off] for none.
  final GhostFrameMode mode;

  @override
  List<Object?> get props => [mode];
}

/// Toggles the rule-of-thirds grid overlay on the preview.
final class VideoRecorderGridLinesToggled extends VideoRecorderEvent {
  const VideoRecorderGridLinesToggled();
}

/// Unfolds the capture rail to list every control with its name, or folds it
/// back to flash, lens and aspect ratio.
final class VideoRecorderActionRailToggled extends VideoRecorderEvent {
  const VideoRecorderActionRailToggled();
}

/// Opens the camera settings page over the recorder.
final class VideoRecorderCameraSettingsOpened extends VideoRecorderEvent {
  const VideoRecorderCameraSettingsOpened();
}

/// Closes the camera settings page.
final class VideoRecorderCameraSettingsClosed extends VideoRecorderEvent {
  const VideoRecorderCameraSettingsClosed();
}

/// Applies new exposure, focus and white balance values to the camera.
///
/// Sent on every slider tick while dragging; the latest one wins.
final class VideoRecorderPictureSettingsChanged extends VideoRecorderEvent {
  const VideoRecorderPictureSettingsChanged(this.settings);

  final CameraPictureSettings settings;

  @override
  List<Object?> get props => [settings];
}

/// Sets the filter, contrast, saturation and sharpness the takes recorded
/// from now on carry into the editor; see [VideoRecorderBlocState.captureLook].
///
/// Sent on every slider tick while dragging and for each filter the strip
/// picks; the latest one wins.
final class VideoRecorderCaptureLookChanged extends VideoRecorderEvent {
  const VideoRecorderCaptureLookChanged(
    this.look, {
    this.fromFilterScroll = false,
  });

  final CaptureLook look;

  /// True when the scrolling strip already moved to this pick.
  final bool fromFilterScroll;

  @override
  List<Object?> get props => [look, fromFilterScroll];
}

/// Moves the look's filter [step] places along the filter strip's order, as a
/// swipe across the viewfinder does: 1 to the next filter, -1 to the one
/// before; see [CaptureLook.withFilterStep].
///
/// Ignored while the recorder offers no filters (see
/// [VideoRecorderBlocState.offersFilters]), and while a take or a stop-motion
/// interval runs.
final class VideoRecorderCaptureFilterStepped extends VideoRecorderEvent {
  const VideoRecorderCaptureFilterStepped(this.step);

  final int step;

  @override
  List<Object?> get props => [step];
}

/// Shows or hides the focus highlight over the viewfinder while the manual
/// focus slider is dragged; see [VideoRecorderBlocState.isFocusPeakingVisible].
final class VideoRecorderFocusPeakingChanged extends VideoRecorderEvent {
  const VideoRecorderFocusPeakingChanged({required this.isVisible});

  final bool isVisible;

  @override
  List<Object?> get props => [isVisible];
}

/// Puts every value on the camera settings page back to its default: the
/// picture settings to auto, the look to none and the filters off where the
/// page shows them, the level and the low-light boost off, the microphone
/// back to the camera's pick, and hold to record, music mode and mirroring
/// off. What the page hides in the current mode keeps its value.
///
/// The gallery backup stays as it is: it decides where recordings are kept,
/// and turning it off unnoticed would leave the next ones without a copy.
final class VideoRecorderCameraSettingsReset extends VideoRecorderEvent {
  const VideoRecorderCameraSettingsReset();
}

/// Turns the viewfinder level on or off, from the camera settings page.
final class VideoRecorderLevelChanged extends VideoRecorderEvent {
  const VideoRecorderLevelChanged({required this.enabled});

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Turns the filters on or off; see [VideoRecorderBlocState.showFilters].
/// Turning them off takes the filter off the look too.
final class VideoRecorderShowFiltersChanged extends VideoRecorderEvent {
  const VideoRecorderShowFiltersChanged({required this.enabled});

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Records from the microphone with [id] from
/// [VideoRecorderBlocState.audioInputs], or lets the camera pick with null.
final class VideoRecorderAudioInputSelected extends VideoRecorderEvent {
  const VideoRecorderAudioInputSelected(this.id);

  final String? id;

  @override
  List<Object?> get props => [id];
}

/// Turns the low-light boost on or off, from the camera settings page.
final class VideoRecorderLowLightBoostChanged extends VideoRecorderEvent {
  const VideoRecorderLowLightBoostChanged({required this.enabled});

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Records only while the shutter is held, or from one tap to the next.
final class VideoRecorderHoldToRecordChanged extends VideoRecorderEvent {
  const VideoRecorderHoldToRecordChanged({required this.enabled});

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Records the microphone without the speech-tuned noise suppression, which
/// otherwise gates a sustained instrument away as noise, or with it again.
final class VideoRecorderMusicModeChanged extends VideoRecorderEvent {
  const VideoRecorderMusicModeChanged({required this.enabled});

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Saves what the front camera films mirrored, the way the viewfinder shows
/// it, or the way other people see the person filming.
final class VideoRecorderFrontCameraMirrorChanged extends VideoRecorderEvent {
  const VideoRecorderFrontCameraMirrorChanged({required this.enabled});

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Turns dual-camera capture on or off: every take records the front and the
/// back camera, and the viewfinder shows the second one in a small window.
final class VideoRecorderDualCameraToggled extends VideoRecorderEvent {
  const VideoRecorderDualCameraToggled();
}

/// Records the following takes in slow motion at [frameRate], one of the
/// camera's [VideoRecorderBlocState.slowMotionFrameRates], or at normal
/// speed when it is null. Turning it on turns dual-camera capture off, which
/// cannot run with it.
final class VideoRecorderSlowMotionFrameRateSelected
    extends VideoRecorderEvent {
  const VideoRecorderSlowMotionFrameRateSelected(this.frameRate);

  final int? frameRate;

  @override
  List<Object?> get props => [frameRate];
}

/// Places the second camera's window in the viewfinder where a drag or a
/// pinch left it, or where the viewfinder had to move it to show it whole.
final class VideoRecorderDualCameraPipChanged extends VideoRecorderEvent {
  const VideoRecorderDualCameraPipChanged({
    required this.center,
    required this.scale,
    required this.rotation,
  });

  /// The window's new center, as fractions of the width and height of the
  /// picture the take keeps.
  final Offset center;

  /// The window's new size, as a multiple of its default size; see
  /// [SecondaryCameraTake.pipScale].
  final double scale;

  /// The window's new turn, in radians clockwise.
  final double rotation;

  @override
  List<Object?> get props => [center, scale, rotation];
}

/// Switches the second camera's window between the portrait picture and the
/// square from its middle.
final class VideoRecorderDualCameraPipShapeToggled extends VideoRecorderEvent {
  const VideoRecorderDualCameraPipShapeToggled();
}

// === Stop-motion events ===

/// Captures a single still in stop-motion mode and appends it to
/// [VideoRecorderBlocState.stopMotionFrames]. No video is rendered here —
/// frames are encoded into one video only at publish, so capture stays
/// instant.
///
/// Registered with `transformer: droppable()` so rapid taps can't fire
/// overlapping captures.
final class VideoRecorderStopMotionFrameCaptured extends VideoRecorderEvent {
  const VideoRecorderStopMotionFrameCaptured();
}

/// Removes the most recently captured stop-motion frame and deletes its file.
final class VideoRecorderStopMotionFrameUndone extends VideoRecorderEvent {
  const VideoRecorderStopMotionFrameUndone();
}

/// Adds all captured stop-motion frames to the clip manager as one
/// frames-based clip, and signals the UI (via [StopMotionStatus.ready]) to
/// open the editor.
final class VideoRecorderStopMotionAssembleRequested
    extends VideoRecorderEvent {
  const VideoRecorderStopMotionAssembleRequested({
    this.appendToComposition = false,
  });

  /// Whether stills shot over an existing stop-motion composition go onto the
  /// end of its frames clip instead of into a clip of their own.
  ///
  /// The standalone recorder sets this: the user backed out of the editor to
  /// shoot more. The editor-hosted recorder leaves it off, because the editor
  /// splices the separate clip in at its playhead itself.
  final bool appendToComposition;

  @override
  List<Object?> get props => [appendToComposition];
}

// === Chroma key ===

/// Turns the color mask on or off.
///
/// While it is on in a mode that [VideoRecorderMode.supportsChromaKey], the
/// viewfinder shows [VideoRecorderBlocState.chromaKey] live and every take
/// carries it.
final class VideoRecorderChromaKeyEnabledSet extends VideoRecorderEvent {
  const VideoRecorderChromaKeyEnabledSet({required this.enabled});

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Captures a still and measures the wall behind the subject, adopting the
/// measured screen colour and amount into
/// [VideoRecorderBlocState.chromaKey].
///
/// Registered with `transformer: droppable()` so a second tap cannot start a
/// second capture while one is in flight, until
/// [VideoEditorConstants.chromaKeyDetectTimeout] gives up on the first.
final class VideoRecorderChromaKeyMeasureRequested extends VideoRecorderEvent {
  const VideoRecorderChromaKeyMeasureRequested();
}

/// Switches the chroma-key key to [preset]'s screen colour and tolerances,
/// keeping the chosen backdrop.
final class VideoRecorderChromaKeyPresetSelected extends VideoRecorderEvent {
  const VideoRecorderChromaKeyPresetSelected(this.preset);

  final ChromaKey preset;

  @override
  List<Object?> get props => [preset];
}

/// Changes one or more of the chroma-key key's settings, keeping the
/// backdrop. Unset fields keep their value.
final class VideoRecorderChromaKeySettingsChanged extends VideoRecorderEvent {
  const VideoRecorderChromaKeySettingsChanged({
    this.color,
    this.similarity,
    this.smoothness,
    this.spill,
  });

  final Color? color;
  final double? similarity;
  final double? smoothness;
  final double? spill;

  @override
  List<Object?> get props => [color, similarity, smoothness, spill];
}

/// Keys on the camera picture around a tap: [rgba] is the patch of the live
/// preview under the finger, as straight RGBA pixels.
///
/// The key's color and amount both come from the patch, the way a measurement
/// takes them from the wall behind the subject.
final class VideoRecorderChromaKeyPatchPicked extends VideoRecorderEvent {
  const VideoRecorderChromaKeyPatchPicked(this.rgba);

  final Uint8List rgba;

  @override
  List<Object?> get props => [rgba];
}

/// Replaces what the chroma-key key puts behind the subject.
final class VideoRecorderChromaKeyBackdropSet extends VideoRecorderEvent {
  /// Leaves the keyed area unfilled.
  const VideoRecorderChromaKeyBackdropSet.transparent()
    : type = ClipChromaKeyBackgroundType.transparent,
      color = null,
      path = null;

  /// Fills the keyed area with [color].
  const VideoRecorderChromaKeyBackdropSet.color(Color this.color)
    : type = ClipChromaKeyBackgroundType.color,
      path = null;

  /// Fills the keyed area with the image at [path], which the recorder copied
  /// into the documents directory for this and owns until a clip is recorded
  /// with it.
  const VideoRecorderChromaKeyBackdropSet.image(String this.path)
    : type = ClipChromaKeyBackgroundType.image,
      color = null;

  /// Plays the library clip at [path] behind the subject.
  const VideoRecorderChromaKeyBackdropSet.video(String this.path)
    : type = ClipChromaKeyBackgroundType.video,
      color = null;

  final ClipChromaKeyBackgroundType type;
  final Color? color;
  final String? path;

  @override
  List<Object?> get props => [type, color, path];
}

// === Internal events dispatched from service callbacks ===

/// Internal event: camera service reported a state change
/// (capabilities, sensor, force rebuild). Dispatched from the
/// `CameraService.onUpdateState` callback.
final class _VideoRecorderCameraStateChanged extends VideoRecorderEvent {
  const _VideoRecorderCameraStateChanged({this.cameraRebuildCount});

  final int? cameraRebuildCount;

  @override
  List<Object?> get props => [cameraRebuildCount];
}

/// Internal event: a remote-record trigger fired (volume button /
/// Bluetooth media key). Dispatched from the
/// `CameraService.setOnRemoteRecordTrigger` callback.
final class _VideoRecorderRemoteRecordTriggered extends VideoRecorderEvent {
  const _VideoRecorderRemoteRecordTriggered(this.trigger);

  final RemoteRecordTrigger trigger;
}

/// Internal event: the camera auto-stopped recording on its own, without a
/// user Stop tap — e.g. it hit the recording limit, or the capture session
/// was interrupted (the app was backgrounded mid-recording) and the native
/// layer salvaged whatever was captured before the interruption. [video] is
/// null when nothing was captured. Dispatched from the
/// `CameraService.onAutoStopped` callback.
final class _VideoRecorderAutoStopped extends VideoRecorderEvent {
  const _VideoRecorderAutoStopped(this.video);

  final EditorVideo? video;

  @override
  List<Object?> get props => [video];
}

/// Internal event: the native front-camera screen flash turned on or off.
/// Dispatched from the `CameraService.onScreenFlashChanged` callback.
final class _VideoRecorderScreenFlashChanged extends VideoRecorderEvent {
  const _VideoRecorderScreenFlashChanged({required this.isActive});

  final bool isActive;

  @override
  List<Object?> get props => [isActive];
}

/// Internal event: the focus-point auto-hide timer fired. Resets
/// [VideoRecorderBlocState.focusPoint] back to [Offset.zero].
final class _VideoRecorderFocusPointTimerFired extends VideoRecorderEvent {
  const _VideoRecorderFocusPointTimerFired();
}

/// Internal event: the zoom-indicator auto-hide timer fired. Clears
/// [VideoRecorderBlocState.showZoomIndicator] once the pinch settles.
final class _VideoRecorderZoomIndicatorTimerFired extends VideoRecorderEvent {
  const _VideoRecorderZoomIndicatorTimerFired();
}

/// Internal event: one second of the stop-motion interval countdown passed.
/// Counts [VideoRecorderBlocState.countdownValue] down, and takes the next
/// still once it runs out.
final class _VideoRecorderIntervalCaptureTicked extends VideoRecorderEvent {
  const _VideoRecorderIntervalCaptureTicked();
}
