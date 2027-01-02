part of 'video_recorder_bloc.dart';

/// Lifecycle of the stop-motion "collect captured stills into one clip" step.
enum StopMotionStatus {
  /// No assembly in progress.
  idle,

  /// The assemble has claimed the captured stills.
  ///
  /// Transient by construction: the assemble is synchronous (no mp4 is encoded
  /// — the stills are the clip), so this is emitted and superseded within one
  /// handler and never survives to a build. It is not a "show a spinner" state;
  /// it exists so consecutive assembles of the same frame list are distinct
  /// emissions, since [Bloc.emit] drops a state equal to the current one and a
  /// repeated failure would otherwise never reach the UI.
  assembling,

  /// Assembly finished; the clip is in the manager and the editor can open.
  ready,

  /// Assembly failed.
  failure,
}

/// Where the chroma-key wall measurement stands.
enum ChromaKeyMeasurementStatus {
  /// Nothing is being measured, and the last measurement (if any) landed.
  idle,

  /// A still is being captured and measured.
  detecting,

  /// A hand edit or a camera flip wrote the running measurement off before it
  /// finished. Its result will be dropped. Another measurement cannot start
  /// until it finishes, or until [VideoEditorConstants.chromaKeyDetectTimeout]
  /// gives up on it, even if its still is not back yet.
  superseded,

  /// The last measurement found no screen filling the frame behind the
  /// subject. The key is left as it was so the user can set it by hand.
  failed,

  /// The last measurement did not finish within
  /// [VideoEditorConstants.chromaKeyDetectTimeout]. Says nothing about the
  /// wall — the capture or the decode stalled — so the UI asks for a retry
  /// instead of telling the user their wall is wrong.
  timedOut,
}

/// The chroma-key key a session starts from before anything is measured.
///
/// The green preset rather than a bare default, so the viewfinder shows a
/// plausible matte the moment the color mask turns on against an actual green
/// screen.
const _initialChromaKey = ClipChromaKey(key: ChromaKey.greenScreen());

/// State for [VideoRecorderBloc].
class VideoRecorderBlocState extends Equatable {
  const VideoRecorderBlocState({
    this.recorderMode = VideoRecorderMode.capture,
    this.modeBeforeUpload,
    this.isCollabPart = false,
    this.recordingState = VideoRecorderState.idle,
    this.zoomLevel = 1.0,
    this.minZoomLevel = 1.0,
    this.maxZoomLevel = 1.0,
    this.cameraSensorAspectRatio = 1.0,
    this.focusPoint = Offset.zero,
    this.canRecord = false,
    this.isCameraInitialized = false,
    this.canSwitchCamera = true,
    this.isFrontCamera = false,
    this.isSwitchingCamera = false,
    this.isFlippingCamera = false,
    this.previewTextureId,
    this.isDualCameraSupported = false,
    this.isDualCameraEnabled = false,
    this.isDualCameraChosen = false,
    this.secondaryPreviewTextureId,
    this.dualCameraPipCenter = SecondaryCameraTake.defaultPipCenter,
    this.dualCameraPipScale = 1.0,
    this.dualCameraPipRotation = 0.0,
    this.dualCameraPipAspectRatio = model.AspectRatio.vertical,
    this.slowMotionFrameRates = const [],
    this.slowMotionFrameRate,
    this.chosenSlowMotionFrameRate,
    this.hasFlash = true,
    this.isScreenFlashActive = false,
    this.countdownValue = 0,
    this.cameraRebuildCount = 0,
    this.aspectRatio = model.AspectRatio.vertical,
    this.flashMode = DivineFlashMode.off,
    this.videoStabilizationMode = DivineVideoStabilizationMode.off,
    this.availableVideoStabilizationModes = const [
      DivineVideoStabilizationMode.off,
    ],
    this.isVideoStabilizationSupported = false,
    this.timerDuration = TimerDuration.off,
    this.initializationError,
    this.ghostFrameMode = GhostFrameMode.off,
    this.showGridLines = false,
    this.isLevelSupported = false,
    this.showLevel = false,
    this.showFilters = false,
    this.isLowLightBoostEnabled = false,
    this.audioInputs = const [],
    this.selectedAudioInputId,
    this.isHoldToRecordEnabled = false,
    this.isMusicModeEnabled = false,
    this.isFrontCameraMirrored = false,
    this.isActionRailExpanded = false,
    this.isCameraSettingsOpen = false,
    this.isFocusPeaking = false,
    this.pictureSettings = const CameraPictureSettings(),
    this.pictureCapabilities = const CameraPictureCapabilities(),
    this.captureLook = const CaptureLook(),
    this.captureLookFromFilterScroll = false,
    this.isStartingRecording = false,
    this.isStoppingRecording = false,
    this.pendingStopAfterStart = false,
    this.recordingLockedForNavigation = false,
    this.editorNavigationInProgress = false,
    this.remoteRecordPauseCount = 0,
    this.libraryRevision = 0,
    this.baseZoomLevel = 1.0,
    this.snappedTo1x = false,
    this.lastRawZoom = 1.0,
    this.snapTime,
    this.showZoomIndicator = false,
    this.isPinchActive = false,
    this.stopMotionFrames = const [],
    this.stopMotionStatus = StopMotionStatus.idle,
    this.stopMotionShutterTick = 0,
    this.isIntervalCaptureRunning = false,
    this.isLiveChromaKeySupported = false,
    this.isChromaKeyEnabled = false,
    this.chromaKey = _initialChromaKey,
    this.chromaKeyMeasurementStatus = ChromaKeyMeasurementStatus.idle,
    this.unrecordedChromaKeyImagePath,
    this.stoppedTakePath,
  });

  /// Recorder mode from the camera.
  final VideoRecorderMode recorderMode;

  /// The recording mode the Upload or Together tab was entered from, or null
  /// outside them.
  ///
  /// The session's clips belong to that mode: returning to it keeps them,
  /// moving on to any other recording mode discards them.
  final VideoRecorderMode? modeBeforeUpload;

  /// Whether the recorder films someone's part of a collaborative room.
  ///
  /// The part is capped at the post length like a Classic take, and is cut
  /// to the shape of the person's layout cell afterwards.
  final bool isCollabPart;

  /// Whether a take may not run past the post length.
  bool get hasRecordingLimit => recorderMode.hasRecordingLimit || isCollabPart;

  /// Camera focus point in normalized coordinates (0.0-1.0).
  final Offset focusPoint;

  /// Whether recording is allowed.
  final bool canRecord;

  /// Whether the camera is initialized.
  final bool isCameraInitialized;

  /// Whether camera switching is available.
  final bool canSwitchCamera;

  /// Whether the active lens is front-facing.
  ///
  /// Drives the stop-motion onion-skin overlay: the live preview is mirrored
  /// for the front camera, so the ghost of the last still is flipped to match
  /// it (see [VideoRecorderGhostFrame]).
  final bool isFrontCamera;

  /// Whether a front/back lens switch is currently in progress.
  ///
  /// True from the moment the switch is dispatched until the native camera
  /// has rebound. The preview freezes on its last frame during this window;
  /// the UI overlays a brief blur over that frozen frame to soften the cut.
  final bool isSwitchingCamera;

  /// Whether the switch under way is a flip to the other lens.
  ///
  /// [isSwitchingCamera] also covers rebinds that keep the lens, such as
  /// turning dual camera on or off; this is true only from the moment a flip
  /// is dispatched until the other lens has rebound.
  final bool isFlippingCamera;

  /// Flutter texture id backing the live preview, or null before the camera
  /// is ready. A lens switch rebinds the incoming camera onto a fresh texture,
  /// so this changes on switch; the preview is keyed on it to pick up the new
  /// camera's frames.
  final int? previewTextureId;

  /// Whether this device can record with its front and back camera at once.
  final bool isDualCameraSupported;

  /// Whether dual-camera capture is on: every take records both cameras, and
  /// the viewfinder shows the second one in a small window.
  final bool isDualCameraEnabled;

  /// Whether the creator turned dual-camera capture on in this recorder.
  ///
  /// A recorder opens with one camera. Leaving it for the editor or the
  /// library disposes the camera and the next one opens with one camera too,
  /// so this choice brings dual capture back where the mode offers it.
  final bool isDualCameraChosen;

  /// Flutter texture id of the second camera's preview while dual-camera
  /// capture is on. The small window is keyed on it, so a swap remounts it on
  /// the other camera's texture.
  final int? secondaryPreviewTextureId;

  /// Where the second camera's window sits in the viewfinder: its center as
  /// fractions of the picture the take keeps. The editor places the
  /// picture-in-picture layer there.
  final Offset dualCameraPipCenter;

  /// How much the creator pinched the second camera's window larger or
  /// smaller; see [SecondaryCameraTake.pipScale].
  final double dualCameraPipScale;

  /// How far the creator turned the second camera's window, in radians
  /// clockwise; see [SecondaryCameraTake.pipRotation].
  final double dualCameraPipRotation;

  /// The second camera's window shape, portrait or square; see
  /// [SecondaryCameraTake.pipAspectRatio].
  final model.AspectRatio dualCameraPipAspectRatio;

  /// The frame rates the active camera can record slow motion at, lowest
  /// first, or empty when it cannot.
  final List<int> slowMotionFrameRates;

  /// The frame rate the camera records slow motion at, or null while it
  /// records at normal speed.
  final int? slowMotionFrameRate;

  /// The slow-motion frame rate the creator chose in this recorder, or null.
  ///
  /// Like [isDualCameraChosen], it brings slow motion back when the camera
  /// reopens, and only where the mode offers it.
  final int? chosenSlowMotionFrameRate;

  /// Whether the camera has flash capability.
  final bool hasFlash;

  /// Whether the front-camera screen flash has the display at full
  /// brightness right now, as reported by the native camera. While it is on,
  /// the recorder paints the area around the preview white to light the
  /// face.
  final bool isScreenFlashActive;

  /// Current zoom level (user-facing, e.g. 0.5× ultra-wide, 1.0× wide).
  final double zoomLevel;

  /// Minimum zoom level supported by the active camera.
  ///
  /// With auto lens switching this is < 1.0 on devices with an ultra-wide
  /// lens (e.g. 0.5×); otherwise it equals 1.0.
  final double minZoomLevel;

  /// Maximum zoom level supported by the active camera.
  final double maxZoomLevel;

  /// Aspect ratio of the camera sensor.
  final double cameraSensorAspectRatio;

  /// Seconds left on the running countdown: before a take starts, or before
  /// the next still while [isIntervalCaptureRunning]. `0` when none runs.
  final int countdownValue;

  /// Count of camera rebuilds for forcing UI updates.
  final int cameraRebuildCount;

  /// Current recording aspect ratio.
  final model.AspectRatio aspectRatio;

  /// Current flash mode.
  ///
  /// Starts off, as every camera sync sets it, so the flash control does not
  /// animate a change nobody made when the recorder opens.
  final DivineFlashMode flashMode;

  /// Current video stabilization mode.
  final DivineVideoStabilizationMode videoStabilizationMode;

  /// Stabilization modes supported by the active camera/lens.
  /// Always contains at least [DivineVideoStabilizationMode.off].
  final List<DivineVideoStabilizationMode> availableVideoStabilizationModes;

  /// Whether the active camera supports video stabilization beyond off.
  final bool isVideoStabilizationSupported;

  /// The timer setting: the delay before a take starts, or in stop-motion the
  /// interval between hands-free stills.
  final TimerDuration timerDuration;

  /// Current recording state.
  final VideoRecorderState recordingState;

  /// Why camera initialization failed, or null if it has not. Stays until the
  /// next start begins.
  ///
  /// A reason code, not a message — the UI localizes it. See
  /// [CameraInitializationError].
  final CameraInitializationError? initializationError;

  /// Which frame, if any, is laid semi-transparently over the camera preview
  /// (the ghost frame).
  final GhostFrameMode ghostFrameMode;

  /// Whether to show the rule-of-thirds grid overlay on the camera preview.
  final bool showGridLines;

  /// Whether the device has the motion sensors the viewfinder level reads.
  final bool isLevelSupported;

  /// Whether the user turned the viewfinder level on. Persisted per device;
  /// the level shows only where [isLevelSupported] is true as well.
  final bool showLevel;

  /// Whether the user turned the filters on: a strip of them over the
  /// shutter, and a swipe across the viewfinder, pick the look's filter.
  /// Persisted per device; only the modes that [offersCaptureLook] show
  /// them, see [offersFilters].
  final bool showFilters;

  /// Whether the user turned the low-light boost on. Persisted per device;
  /// it works only on a camera whose [pictureCapabilities] support it.
  final bool isLowLightBoostEnabled;

  /// The microphones connected when the camera settings page last opened.
  final List<CameraAudioInput> audioInputs;

  /// The [CameraAudioInput.id] of the microphone the user chose, or null to
  /// let the camera pick. Kept until the recorder closes, and dropped when
  /// the microphone is no longer connected.
  final String? selectedAudioInputId;

  /// Whether the shutter records only while it is held. Persisted per
  /// device, and ignored where [offersHoldToRecord] is false.
  final bool isHoldToRecordEnabled;

  /// Whether the microphone is recorded without the platform's speech-tuned
  /// noise suppression. Persisted per device, and without effect where
  /// [offersMusicMode] is false. Off by default: the processing keeps
  /// talking clips clean, but flattens instruments (#7796).
  final bool isMusicModeEnabled;

  /// Whether front camera footage is saved mirrored, as the viewfinder shows
  /// it. Persisted per device. Off by default: a mirrored clip shows any
  /// text in the shot backwards.
  final bool isFrontCameraMirrored;

  /// Whether the capture rail lists every control with its name, rather than
  /// only flash, lens and aspect ratio.
  ///
  /// Folds back when a take or a stop-motion interval starts or dual-camera
  /// capture is turned on or off, and a recorder opened anew starts folded.
  final bool isActionRailExpanded;

  /// Whether the camera settings page covers the recorder.
  ///
  /// Closes when a take, a stop-motion still or a stop-motion interval
  /// starts, so the remote shutter never shoots behind it.
  final bool isCameraSettingsOpen;

  /// Whether the manual focus slider on the camera settings page is being
  /// dragged, so the viewfinder highlights the sharp edges; see
  /// [isFocusPeakingVisible].
  final bool isFocusPeaking;

  /// The picture settings the page shows: a change shows at once, then the
  /// values the camera accepted replace it. While the camera is released
  /// (the editor or the library is open) they are the values the next open
  /// applies again.
  final CameraPictureSettings pictureSettings;

  /// Which picture settings the active camera supports.
  final CameraPictureCapabilities pictureCapabilities;

  /// The filter, contrast, saturation and sharpness the next takes carry: the
  /// filter is picked on the filter strip or by a swipe across the
  /// viewfinder, the rest on the camera settings page.
  ///
  /// Kept until the recorder closes, across camera flips, lens changes and
  /// trips to the editor or the library, since it lives here rather than on
  /// the camera. Only the modes that [offersCaptureLook] act on it: see
  /// [activeCaptureLook].
  final CaptureLook captureLook;

  /// Whether the scrolling filter strip produced the last look change.
  final bool captureLookFromFilterScroll;

  /// True while [VideoRecorderRecordingStartRequested] is in-flight (between
  /// pressing record and the camera reporting the first keyframe).
  final bool isStartingRecording;

  /// True while [VideoRecorderRecordingStopRequested] is finalizing.
  final bool isStoppingRecording;

  /// True when a stop was requested while [isStartingRecording] was true.
  ///
  /// [_onRecordingStartRequested] checks this flag after the native
  /// [CameraService.startRecording] call completes and, if set, dispatches a
  /// proper [VideoRecorderRecordingStopRequested] so that a very brief
  /// press-and-release in hold-to-record mode always produces a short clip
  /// rather than an indefinite recording (#hold-to-record-brief-press).
  final bool pendingStopAfterStart;

  /// True while the camera is released for a navigation push (editor, metadata,
  /// library) and cleared on the next re-initialization.
  ///
  /// Gates recording start/toggle so a volume / Bluetooth trigger that races
  /// the navigation can't begin a recording on a camera that is being torn
  /// down — which would otherwise strand the recorder, since an in-flight
  /// native start hung behind the disposed camera permanently occupies the
  /// `sequential()` start bucket. Held in the state stream (not a private
  /// field) per `state_management.md`, alongside the other recording-lifecycle
  /// flags.
  final bool recordingLockedForNavigation;

  /// True from the moment the recorder is asked to open the editor (or the
  /// metadata screen, in modes without one) until the route it pushed returns,
  /// or until the attempt stops before pushing one.
  ///
  /// Read by `openVideoEditorFromRecorder` to drop a second request: the way to
  /// the editor awaits auth and analytics before it pushes, and a second tap on
  /// "next" in that window would push a second editor over the first.
  final bool editorNavigationInProgress;

  /// How many sheets over the preview, such as the sound picker or the
  /// autosave offer, currently hold remote record control paused.
  ///
  /// A count rather than a flag because the sheets can overlap: the autosave
  /// offer waits on an asynchronous lookup and can open over another sheet,
  /// and closing it must not resume control under the one still open.
  final int remoteRecordPauseCount;

  /// Incremented when the persisted clip library changes under the open
  /// recorder by something other than its own takes, such as discarding the
  /// autosaved session, so a view previewing the library reads it again.
  final int libraryRevision;

  /// True while any sheet over the preview has paused remote record control.
  ///
  /// Kept apart from whether remote control is on: those sheets can open
  /// while the camera is still starting, before setup turns remote control
  /// on, and setup must keep it paused then, or a volume or Bluetooth press
  /// would start a take behind the sheet.
  bool get isRemoteRecordPaused => remoteRecordPauseCount > 0;

  /// Zoom level captured at the start of the current pinch gesture.
  ///
  /// Used to compute relative zoom from pinch scale.
  final double baseZoomLevel;

  /// Whether the zoom is currently locked at 1.0x via the snap detent.
  final bool snappedTo1x;

  /// Last pinch target computed by the scale update handler, clamped to the
  /// camera range but before damping and the 1x snap — feeds the detent's
  /// crossing detector.
  final double lastRawZoom;

  /// Time the snap-to-1x detent engaged. Used to enforce the snap
  /// hold duration before releasing back to free-scrubbing.
  final DateTime? snapTime;

  /// Whether the Android-style zoom ruler should be visible.
  ///
  /// Driven by pinch activity: set true while zooming and for a short
  /// hold afterwards, then cleared by the auto-hide timer so the ruler
  /// only shows up while the user is actively changing the zoom.
  final bool showZoomIndicator;

  /// True while a scale gesture is in progress on the camera preview.
  ///
  /// The zoom ruler stops accepting pointers while this is set, so the
  /// second finger of a pinch landing on the ruler strip falls through
  /// to the preview and completes the pinch instead of being swallowed
  /// by the ruler's drag scrubber.
  final bool isPinchActive;

  /// Captured stop-motion frame file paths, in capture order.
  ///
  /// Each shutter tap in stop-motion mode appends one still here; they are
  /// encoded into a single video only at publish, so capture stays instant.
  final List<String> stopMotionFrames;

  /// Lifecycle of the stop-motion assemble step.
  final StopMotionStatus stopMotionStatus;

  /// Number of captured stop-motion frames.
  int get stopMotionFrameCount => stopMotionFrames.length;

  /// Incremented the instant a stop-motion shutter fires — before the native
  /// photo capture resolves — so shutter feedback (blink) is immediate rather
  /// than delayed by the capture write (~400ms).
  final int stopMotionShutterTick;

  /// Whether stop-motion is capturing stills on its own, one every
  /// [timerDuration], until the shutter is tapped again.
  ///
  /// Each still is taken once [countdownValue] runs out, and the countdown
  /// starts over once that still has landed, so the scene can be adjusted
  /// while it runs.
  final bool isIntervalCaptureRunning;

  /// Whether the renderer can key the viewfinder live, which the color mask
  /// needs: at capture there is no unkeyed preview to fall back to.
  final bool isLiveChromaKeySupported;

  /// Whether the user turned the color mask on.
  ///
  /// Only modes that [VideoRecorderMode.supportsChromaKey] act on it, so it is
  /// kept across a switch to another mode and back. See [isChromaKeyActive].
  final bool isChromaKeyEnabled;

  /// The key the color-masked viewfinder previews, and that every clip
  /// recorded while [isChromaKeyActive] carries as its
  /// [DivineVideoClip.captureChromaKey].
  ///
  /// Kept across mode switches, the mask being turned off, and camera
  /// re-syncs, so turning it back on, or flipping the camera, finds the wall
  /// and backdrop as they were set.
  final ClipChromaKey chromaKey;

  /// Where the wall measurement stands.
  final ChromaKeyMeasurementStatus chromaKeyMeasurementStatus;

  /// A backdrop image this recorder copied into the documents directory that
  /// no clip has been recorded with yet, or `null`.
  ///
  /// Nothing else can reclaim such a file: no clip, draft or library row
  /// points at it. It is deleted as soon as the backdrop moves off it or the
  /// recorder closes. Once a clip is recorded with it, the clip owns it and the
  /// usual clip cleanup takes over, so this goes back to `null`.
  final String? unrecordedChromaKeyImagePath;

  /// File of the take the last stop finished, until the next take starts.
  ///
  /// A second stop result for this file is the same take reported twice — a
  /// Stop tap and the recording limit both ending it — and is dropped, so the
  /// take is not added as two clips.
  final String? stoppedTakePath;

  /// Whether the viewfinder shows the color mask live, so the takes recorded
  /// now carry it.
  bool get isChromaKeyActive => isChromaKeyEnabled && offersChromaKey;

  /// Whether the color mask control shows.
  bool get offersChromaKey =>
      isLiveChromaKeySupported && recorderMode.supportsChromaKey;

  /// Whether the stabilization control shows and the camera stabilizes.
  ///
  /// Off under the color mask: look-ahead stabilization delays the preview
  /// behind the file, and the backdrop is composited live against that
  /// preview.
  bool get supportsVideoStabilization =>
      recorderMode.supportsVideoStabilization && !isChromaKeyActive;

  /// Whether the ghost-frame control shows and the ghost is drawn.
  ///
  /// Off under the color mask: the ghost comes from the raw take, so it would
  /// lay the bare backdrop over the keyed viewfinder.
  bool get supportsGhostFrame =>
      recorderMode.supportsGhostFrame && !isChromaKeyActive;

  /// Whether the dual-camera control shows and both cameras may record.
  ///
  /// Off under the color mask: the wall is measured and keyed on the main
  /// camera's footage alone.
  bool get supportsDualCamera =>
      recorderMode.supportsDualCamera &&
      isDualCameraSupported &&
      !isChromaKeyActive;

  /// Whether the camera settings offer slow motion and takes may be slowed.
  ///
  /// Off in a part of a Together room, whose length is set by the room.
  bool get supportsSlowMotion =>
      recorderMode.supportsSlowMotion &&
      slowMotionFrameRates.isNotEmpty &&
      !isCollabPart;

  /// The frame rate every take is saved at, slowed down or not.
  static const recordingFrameRate = 30;

  /// How many times slower a take recorded now plays: 1 at normal speed.
  int get slowMotionFactor =>
      (slowMotionFrameRate ?? recordingFrameRate) ~/ recordingFrameRate;

  /// Whether the shutter can record while held: every mode that films, but
  /// not stop motion, which takes a still per tap.
  bool get offersHoldToRecord =>
      recorderMode.recordsVideo && !recorderMode.capturesStills;

  /// Whether the mode records a sound that [isMusicModeEnabled] changes:
  /// stop motion has none.
  bool get offersMusicMode =>
      recorderMode.recordsVideo && !recorderMode.capturesStills;

  /// Whether the camera settings control shows. Every mode that films has
  /// something to set there, whatever the camera supports.
  bool get offersCameraSettings => recorderMode.recordsVideo;

  /// Whether the camera settings page offers [captureLook].
  ///
  /// Only modes that open the editor do: the look reaches a take as a filter
  /// and an Adjust set the editor can change, never as processed footage.
  bool get offersCaptureLook => recorderMode.hasVideoEditor;

  /// The look the viewfinder previews and the takes recorded now carry, or
  /// null when the mode does not offer one or it changes nothing.
  ///
  /// [captureLook] is kept across modes, so returning to a mode that offers
  /// it finds the look as it was set.
  CaptureLook? get activeCaptureLook =>
      offersCaptureLook && !captureLook.isNeutral ? captureLook : null;

  /// Whether the viewfinder highlights the sharp edges for manual focus.
  ///
  /// Only while the camera settings page is open, which a take closes, so
  /// the highlight never shows while recording; it is drawn over the
  /// viewfinder alone and never reaches the recording.
  bool get isFocusPeakingVisible => isFocusPeaking && isCameraSettingsOpen;

  /// Whether the user turned the grid off in a mode that has one. The grid is
  /// on unless they did.
  bool get isGridHidden => recorderMode.supportGridLines && !showGridLines;

  /// Whether the viewfinder draws the level.
  bool get isLevelVisible => showLevel && isLevelSupported;

  /// Whether the recorder shows the filter strip and switches the filter on
  /// a swipe across the viewfinder.
  bool get offersFilters => showFilters && offersCaptureLook;

  /// Whether any value [VideoRecorderCameraSettingsReset] resets differs
  /// from its default.
  bool get isCameraSettingsCustomized =>
      pictureSettings.isCustomized ||
      isGridHidden ||
      showLevel ||
      offersFilters ||
      isLowLightBoostEnabled ||
      selectedAudioInputId != null ||
      (offersHoldToRecord && isHoldToRecordEnabled) ||
      (offersMusicMode && isMusicModeEnabled) ||
      isFrontCameraMirrored ||
      activeCaptureLook != null ||
      chosenSlowMotionFrameRate != null;

  /// Whether a wall measurement is running.
  bool get isMeasuringChromaKey =>
      chromaKeyMeasurementStatus == ChromaKeyMeasurementStatus.detecting;

  /// Whether a measurement's still is out, including one written off.
  bool get isChromaKeyStillOut =>
      isMeasuringChromaKey ||
      chromaKeyMeasurementStatus == ChromaKeyMeasurementStatus.superseded;

  /// The status to use when a hand edit or a flip overrides the measurement.
  /// A still that is still out is marked superseded rather than forgotten.
  ChromaKeyMeasurementStatus get chromaKeyMeasurementWrittenOff =>
      isChromaKeyStillOut
      ? ChromaKeyMeasurementStatus.superseded
      : ChromaKeyMeasurementStatus.idle;

  /// Path of the first stop-motion frame of this session, if any.
  String? get stopMotionFirstFrame => stopMotionFrames.firstOrNull;

  /// Path of the most recently captured stop-motion frame, if any.
  String? get stopMotionLastFrame => stopMotionFrames.lastOrNull;

  /// Whether currently recording.
  bool get isRecording => recordingState == VideoRecorderState.recording;

  /// Whether the shutter should show an active recording: recording, and no
  /// stop requested yet. The shutter answers the stop tap right away, while
  /// [isRecording] stays true until the file is finalized — ~1.6s later on
  /// iOS with a look-ahead stabilization mode.
  bool get showsActiveRecording => isRecording && !isStoppingRecording;

  /// Whether the shutter is the only control left: a take is recording, or
  /// stop-motion is capturing on its interval. Everything else is put away
  /// until it ends.
  bool get isShutterActive => isRecording || isIntervalCaptureRunning;

  /// Whether the camera is writing the take: past any countdown, and past the
  /// native start. [isRecording] is true for the whole countdown already.
  bool get isCapturingFootage => isRecording && !isStartingRecording;

  /// Whether a take is starting, running or still being finalized.
  ///
  /// Covers the record press, any countdown, and the native stop until it
  /// returns the file. Only once the native recording runs does a camera
  /// rebind end the take without a clip; an earlier rebind can still be in
  /// flight when the native start lands.
  bool get hasRecordingInFlight =>
      isRecording || isStartingRecording || isStoppingRecording;

  /// Whether camera is initialized and not in error state.
  bool get isInitialized =>
      isCameraInitialized && recordingState != VideoRecorderState.error;

  /// Whether in error state.
  bool get isError => recordingState == VideoRecorderState.error;

  /// Creates a copy of this state with updated values.
  VideoRecorderBlocState copyWith({
    VideoRecorderMode? recorderMode,
    VideoRecorderMode? modeBeforeUpload,
    bool clearModeBeforeUpload = false,
    bool? isCollabPart,
    VideoRecorderState? recordingState,
    double? zoomLevel,
    double? minZoomLevel,
    double? maxZoomLevel,
    double? cameraSensorAspectRatio,
    Offset? focusPoint,
    bool? canRecord,
    bool? isCameraInitialized,
    bool? canSwitchCamera,
    bool? isFrontCamera,
    bool? isSwitchingCamera,
    bool? isFlippingCamera,
    int? previewTextureId,
    bool? isDualCameraSupported,
    bool? isDualCameraEnabled,
    bool? isDualCameraChosen,
    int? secondaryPreviewTextureId,
    bool clearSecondaryPreviewTextureId = false,
    Offset? dualCameraPipCenter,
    double? dualCameraPipScale,
    double? dualCameraPipRotation,
    model.AspectRatio? dualCameraPipAspectRatio,
    List<int>? slowMotionFrameRates,
    int? slowMotionFrameRate,
    bool clearSlowMotionFrameRate = false,
    int? chosenSlowMotionFrameRate,
    bool clearChosenSlowMotionFrameRate = false,
    bool? hasFlash,
    bool? isScreenFlashActive,
    int? countdownValue,
    int? cameraRebuildCount,
    model.AspectRatio? aspectRatio,
    DivineFlashMode? flashMode,
    DivineVideoStabilizationMode? videoStabilizationMode,
    List<DivineVideoStabilizationMode>? availableVideoStabilizationModes,
    bool? isVideoStabilizationSupported,
    TimerDuration? timerDuration,
    CameraInitializationError? initializationError,
    bool clearInitializationError = false,
    GhostFrameMode? ghostFrameMode,
    bool? showGridLines,
    bool? isLevelSupported,
    bool? showLevel,
    bool? showFilters,
    bool? isLowLightBoostEnabled,
    List<CameraAudioInput>? audioInputs,
    String? selectedAudioInputId,
    bool? isHoldToRecordEnabled,
    bool? isMusicModeEnabled,
    bool? isFrontCameraMirrored,
    bool clearSelectedAudioInputId = false,
    bool? isActionRailExpanded,
    bool? isCameraSettingsOpen,
    bool? isFocusPeaking,
    CameraPictureSettings? pictureSettings,
    CameraPictureCapabilities? pictureCapabilities,
    CaptureLook? captureLook,
    bool captureLookFromFilterScroll = false,
    bool? isStartingRecording,
    bool? isStoppingRecording,
    bool? pendingStopAfterStart,
    bool? recordingLockedForNavigation,
    bool? editorNavigationInProgress,
    int? remoteRecordPauseCount,
    int? libraryRevision,
    double? baseZoomLevel,
    bool? snappedTo1x,
    double? lastRawZoom,
    DateTime? snapTime,
    bool? showZoomIndicator,
    bool? isPinchActive,
    List<String>? stopMotionFrames,
    StopMotionStatus? stopMotionStatus,
    int? stopMotionShutterTick,
    bool? isIntervalCaptureRunning,
    bool? isLiveChromaKeySupported,
    bool? isChromaKeyEnabled,
    ClipChromaKey? chromaKey,
    ChromaKeyMeasurementStatus? chromaKeyMeasurementStatus,
    String? unrecordedChromaKeyImagePath,
    bool clearUnrecordedChromaKeyImagePath = false,
    String? stoppedTakePath,
    bool clearStoppedTakePath = false,
  }) {
    return VideoRecorderBlocState(
      recorderMode: recorderMode ?? this.recorderMode,
      modeBeforeUpload: clearModeBeforeUpload
          ? null
          : modeBeforeUpload ?? this.modeBeforeUpload,
      isCollabPart: isCollabPart ?? this.isCollabPart,
      recordingState: recordingState ?? this.recordingState,
      zoomLevel: zoomLevel ?? this.zoomLevel,
      minZoomLevel: minZoomLevel ?? this.minZoomLevel,
      maxZoomLevel: maxZoomLevel ?? this.maxZoomLevel,
      cameraSensorAspectRatio:
          cameraSensorAspectRatio ?? this.cameraSensorAspectRatio,
      focusPoint: focusPoint ?? this.focusPoint,
      canRecord: canRecord ?? this.canRecord,
      isCameraInitialized: isCameraInitialized ?? this.isCameraInitialized,
      canSwitchCamera: canSwitchCamera ?? this.canSwitchCamera,
      isFrontCamera: isFrontCamera ?? this.isFrontCamera,
      isSwitchingCamera: isSwitchingCamera ?? this.isSwitchingCamera,
      isFlippingCamera: isFlippingCamera ?? this.isFlippingCamera,
      previewTextureId: previewTextureId ?? this.previewTextureId,
      isDualCameraSupported:
          isDualCameraSupported ?? this.isDualCameraSupported,
      isDualCameraEnabled: isDualCameraEnabled ?? this.isDualCameraEnabled,
      isDualCameraChosen: isDualCameraChosen ?? this.isDualCameraChosen,
      secondaryPreviewTextureId: clearSecondaryPreviewTextureId
          ? null
          : (secondaryPreviewTextureId ?? this.secondaryPreviewTextureId),
      dualCameraPipCenter: dualCameraPipCenter ?? this.dualCameraPipCenter,
      dualCameraPipScale: dualCameraPipScale ?? this.dualCameraPipScale,
      dualCameraPipRotation:
          dualCameraPipRotation ?? this.dualCameraPipRotation,
      dualCameraPipAspectRatio:
          dualCameraPipAspectRatio ?? this.dualCameraPipAspectRatio,
      slowMotionFrameRates: slowMotionFrameRates ?? this.slowMotionFrameRates,
      slowMotionFrameRate: clearSlowMotionFrameRate
          ? null
          : (slowMotionFrameRate ?? this.slowMotionFrameRate),
      chosenSlowMotionFrameRate: clearChosenSlowMotionFrameRate
          ? null
          : (chosenSlowMotionFrameRate ?? this.chosenSlowMotionFrameRate),
      hasFlash: hasFlash ?? this.hasFlash,
      isScreenFlashActive: isScreenFlashActive ?? this.isScreenFlashActive,
      countdownValue: countdownValue ?? this.countdownValue,
      cameraRebuildCount: cameraRebuildCount ?? this.cameraRebuildCount,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      flashMode: flashMode ?? this.flashMode,
      videoStabilizationMode:
          videoStabilizationMode ?? this.videoStabilizationMode,
      availableVideoStabilizationModes:
          availableVideoStabilizationModes ??
          this.availableVideoStabilizationModes,
      isVideoStabilizationSupported:
          isVideoStabilizationSupported ?? this.isVideoStabilizationSupported,
      timerDuration: timerDuration ?? this.timerDuration,
      initializationError: clearInitializationError
          ? null
          : (initializationError ?? this.initializationError),
      ghostFrameMode: ghostFrameMode ?? this.ghostFrameMode,
      showGridLines: showGridLines ?? this.showGridLines,
      isLevelSupported: isLevelSupported ?? this.isLevelSupported,
      showLevel: showLevel ?? this.showLevel,
      showFilters: showFilters ?? this.showFilters,
      isLowLightBoostEnabled:
          isLowLightBoostEnabled ?? this.isLowLightBoostEnabled,
      audioInputs: audioInputs ?? this.audioInputs,
      selectedAudioInputId: clearSelectedAudioInputId
          ? null
          : selectedAudioInputId ?? this.selectedAudioInputId,
      isHoldToRecordEnabled:
          isHoldToRecordEnabled ?? this.isHoldToRecordEnabled,
      isMusicModeEnabled: isMusicModeEnabled ?? this.isMusicModeEnabled,
      isFrontCameraMirrored:
          isFrontCameraMirrored ?? this.isFrontCameraMirrored,
      isActionRailExpanded: isActionRailExpanded ?? this.isActionRailExpanded,
      isCameraSettingsOpen: isCameraSettingsOpen ?? this.isCameraSettingsOpen,
      isFocusPeaking: isFocusPeaking ?? this.isFocusPeaking,
      pictureSettings: pictureSettings ?? this.pictureSettings,
      pictureCapabilities: pictureCapabilities ?? this.pictureCapabilities,
      captureLook: captureLook ?? this.captureLook,
      captureLookFromFilterScroll: captureLook == null
          ? this.captureLookFromFilterScroll
          : captureLookFromFilterScroll,
      isStartingRecording: isStartingRecording ?? this.isStartingRecording,
      isStoppingRecording: isStoppingRecording ?? this.isStoppingRecording,
      pendingStopAfterStart:
          pendingStopAfterStart ?? this.pendingStopAfterStart,
      recordingLockedForNavigation:
          recordingLockedForNavigation ?? this.recordingLockedForNavigation,
      editorNavigationInProgress:
          editorNavigationInProgress ?? this.editorNavigationInProgress,
      remoteRecordPauseCount:
          remoteRecordPauseCount ?? this.remoteRecordPauseCount,
      libraryRevision: libraryRevision ?? this.libraryRevision,
      baseZoomLevel: baseZoomLevel ?? this.baseZoomLevel,
      snappedTo1x: snappedTo1x ?? this.snappedTo1x,
      lastRawZoom: lastRawZoom ?? this.lastRawZoom,
      snapTime: snapTime ?? this.snapTime,
      showZoomIndicator: showZoomIndicator ?? this.showZoomIndicator,
      isPinchActive: isPinchActive ?? this.isPinchActive,
      stopMotionFrames: stopMotionFrames ?? this.stopMotionFrames,
      stopMotionStatus: stopMotionStatus ?? this.stopMotionStatus,
      stopMotionShutterTick:
          stopMotionShutterTick ?? this.stopMotionShutterTick,
      isIntervalCaptureRunning:
          isIntervalCaptureRunning ?? this.isIntervalCaptureRunning,
      isLiveChromaKeySupported:
          isLiveChromaKeySupported ?? this.isLiveChromaKeySupported,
      isChromaKeyEnabled: isChromaKeyEnabled ?? this.isChromaKeyEnabled,
      chromaKey: chromaKey ?? this.chromaKey,
      chromaKeyMeasurementStatus:
          chromaKeyMeasurementStatus ?? this.chromaKeyMeasurementStatus,
      unrecordedChromaKeyImagePath: clearUnrecordedChromaKeyImagePath
          ? null
          : (unrecordedChromaKeyImagePath ?? this.unrecordedChromaKeyImagePath),
      stoppedTakePath: clearStoppedTakePath
          ? null
          : (stoppedTakePath ?? this.stoppedTakePath),
    );
  }

  @override
  List<Object?> get props => [
    recorderMode,
    modeBeforeUpload,
    isCollabPart,
    recordingState,
    zoomLevel,
    minZoomLevel,
    maxZoomLevel,
    cameraSensorAspectRatio,
    focusPoint,
    canRecord,
    isCameraInitialized,
    canSwitchCamera,
    isFrontCamera,
    isSwitchingCamera,
    isFlippingCamera,
    previewTextureId,
    isDualCameraSupported,
    isDualCameraEnabled,
    isDualCameraChosen,
    secondaryPreviewTextureId,
    dualCameraPipCenter,
    dualCameraPipScale,
    dualCameraPipRotation,
    dualCameraPipAspectRatio,
    slowMotionFrameRates,
    slowMotionFrameRate,
    chosenSlowMotionFrameRate,
    hasFlash,
    isScreenFlashActive,
    countdownValue,
    cameraRebuildCount,
    aspectRatio,
    flashMode,
    videoStabilizationMode,
    availableVideoStabilizationModes,
    isVideoStabilizationSupported,
    timerDuration,
    initializationError,
    ghostFrameMode,
    showGridLines,
    isLevelSupported,
    showLevel,
    showFilters,
    isLowLightBoostEnabled,
    audioInputs,
    selectedAudioInputId,
    isHoldToRecordEnabled,
    isMusicModeEnabled,
    isFrontCameraMirrored,
    isActionRailExpanded,
    isCameraSettingsOpen,
    isFocusPeaking,
    pictureSettings,
    pictureCapabilities,
    captureLook,
    captureLookFromFilterScroll,
    isStartingRecording,
    isStoppingRecording,
    pendingStopAfterStart,
    recordingLockedForNavigation,
    editorNavigationInProgress,
    remoteRecordPauseCount,
    libraryRevision,
    baseZoomLevel,
    snappedTo1x,
    lastRawZoom,
    snapTime,
    showZoomIndicator,
    isPinchActive,
    stopMotionFrames,
    stopMotionStatus,
    stopMotionShutterTick,
    isIntervalCaptureRunning,
    isLiveChromaKeySupported,
    isChromaKeyEnabled,
    chromaKey,
    chromaKeyMeasurementStatus,
    unrecordedChromaKeyImagePath,
    stoppedTakePath,
  ];
}
