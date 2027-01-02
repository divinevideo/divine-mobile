// ABOUTME: Base service for camera operations across different platforms
// ABOUTME: Provides unified API for camera control, recording, and preview

import 'package:divine_camera/divine_camera_platform_interface.dart';
import 'package:divine_camera/src/models/camera_audio_input.dart';
import 'package:divine_camera/src/models/camera_lens.dart';
import 'package:divine_camera/src/models/camera_picture_settings.dart';
import 'package:divine_camera/src/models/camera_state.dart';
import 'package:divine_camera/src/models/device_gravity.dart';
import 'package:divine_camera/src/models/flash_mode.dart';
import 'package:divine_camera/src/models/photo_capture_result.dart';
import 'package:divine_camera/src/models/remote_record_trigger.dart';
import 'package:divine_camera/src/models/remote_recorder_state.dart';
import 'package:divine_camera/src/models/secondary_camera_state.dart';
import 'package:divine_camera/src/models/video_quality.dart';
import 'package:divine_camera/src/models/video_recording_result.dart';
import 'package:divine_camera/src/models/video_stabilization_mode.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

// Export models for external use
export 'src/models/camera_audio_input.dart';
export 'src/models/camera_error_code.dart';
export 'src/models/camera_lens.dart';
export 'src/models/camera_lens_metadata.dart';
export 'src/models/camera_manual_exposure.dart';
export 'src/models/camera_manual_focus.dart';
export 'src/models/camera_manual_white_balance.dart';
export 'src/models/camera_picture_capabilities.dart';
export 'src/models/camera_picture_settings.dart';
export 'src/models/camera_state.dart';
export 'src/models/camera_zoom_state.dart';
export 'src/models/device_gravity.dart';
export 'src/models/flash_mode.dart';
export 'src/models/photo_capture_result.dart';
export 'src/models/remote_record_trigger.dart';
export 'src/models/remote_recorder_state.dart';
export 'src/models/secondary_camera_state.dart';
export 'src/models/video_quality.dart';
export 'src/models/video_recording_result.dart';
export 'src/models/video_stabilization_mode.dart';
export 'src/models/white_balance_mode.dart';
// Export widgets
export 'src/widgets/camera_preview_widget.dart';

/// Base service for camera operations across different platforms.
/// Provides a unified API for camera control, recording, and preview.
///
/// Use [DivineCamera.instance] to access the singleton instance:
/// ```dart
/// await DivineCamera.instance.initialize();
/// ```
class DivineCamera {
  DivineCamera._internal();

  /// The singleton instance of [DivineCamera].
  static final DivineCamera instance = DivineCamera._internal();

  /// Callback invoked when camera state changes.
  void Function(CameraState state)? onStateChanged;

  /// Callback invoked when the native layer stops a recording on its own —
  /// the max duration was reached, or (iOS and Android) the camera was lost
  /// mid-recording, e.g. the app went to the background. The result is null
  /// when nothing was captured; recording has ended either way.
  void Function(VideoRecordingResult? result)? onRecordingAutoStopped;

  /// Callback invoked when a remote record trigger is detected.
  ///
  /// This includes volume button presses or Bluetooth remote triggers
  /// when remote record control is enabled.
  void Function(RemoteRecordTrigger trigger)? onRemoteRecordTrigger;

  /// Callback invoked when the front-camera screen flash turns on or off.
  ///
  /// The screen flash maxes out the display brightness instead of firing a
  /// hardware flash. It follows the flash mode: on for torch, and for auto
  /// only while a recording started in the dark. Not reported on macOS,
  /// which lights the face with its own overlay windows.
  ValueChanged<bool>? onScreenFlashChanged;

  /// Whether remote record control is currently enabled.
  bool _remoteRecordControlEnabled = false;

  /// Whether remote record control is currently enabled.
  bool get remoteRecordControlEnabled => _remoteRecordControlEnabled;

  /// The current camera state.
  CameraState _state = const CameraState();

  /// Gets the current camera state.
  CameraState get state => _state;

  /// The running switches, during which the preview shows an old picture that
  /// must not be metered.
  ///
  /// Kept beside [CameraState.isSwitchingCamera], which a resume replaces with
  /// the platform's state. That lets slow motion be set up again while a lens
  /// switch still waits for its first frame, so the two are held apart. A newer
  /// lens switch takes the place of an older one, because the platform only
  /// answers the newest.
  final _runningSwitches = <_SwitchKind, Object>{};

  Object _startSwitch(_SwitchKind kind) {
    final running = _runningSwitches[kind] = Object();
    _state = _state.copyWith(isSwitchingCamera: true);
    _notifyStateChanged();
    return running;
  }

  void _endSwitch(_SwitchKind kind, Object running) {
    if (identical(_runningSwitches[kind], running)) {
      _runningSwitches.remove(kind);
    }
    _state = _state.copyWith(isSwitchingCamera: false);
    _notifyStateChanged();
  }

  /// Whether the front camera video output should be mirrored.
  /// When `true`, recorded video appears as mirror image (like preview).
  /// When `false`, recorded video shows real-world orientation.
  bool _mirrorFrontCameraOutput = false;

  /// Gets whether the front camera video output is mirrored.
  bool get mirrorFrontCameraOutput => _mirrorFrontCameraOutput;

  /// The platform interface instance.
  DivineCameraPlatform get _platform => DivineCameraPlatform.instance;

  /// Handles auto-stop event from platform.
  void _handleAutoStop(VideoRecordingResult? result) {
    _state = _state.copyWith(isRecording: false);
    _notifyStateChanged();
    onRecordingAutoStopped?.call(result);
  }

  /// Handles remote record trigger event from platform.
  void _handleRemoteRecordTrigger(RemoteRecordTrigger trigger) {
    onRemoteRecordTrigger?.call(trigger);
  }

  /// Handles a screen flash change from platform.
  void _handleScreenFlashChanged(bool isActive) {
    onScreenFlashChanged?.call(isActive);
  }

  /// Returns the platform version.
  Future<String?> getPlatformVersion() {
    return _platform.getPlatformVersion();
  }

  /// Initializes the camera and prepares it for use.
  ///
  /// [lens] specifies which camera to use (front or back).
  /// [videoQuality] specifies the video recording quality (default: FHD/1080p).
  /// [enableScreenFlash] enables using screen brightness as flash for
  /// front camera (default: true).
  /// [mirrorFrontCameraOutput] controls whether the front camera video output
  /// is horizontally mirrored.
  /// When `true`, the recorded video appears
  /// as a mirror image (like the preview).
  /// When `false`, the video shows the real-world orientation (non-mirrored).
  /// The preview is always mirrored.
  /// [preferUnprocessedAudio] captures the microphone without the
  /// speech-tuned noise suppression the platform applies by default, so
  /// instruments and music survive at their real level. iOS and Android
  /// act on it; every other platform ignores it.
  /// [videoStabilizationMode] is applied by the first session configuration
  /// instead of a second reconfigure after start (a full CameraX rebind on
  /// Android). A mode the opened lens does not support falls back to off.
  ///
  /// Returns the initialized camera state.
  Future<CameraState> initialize({
    DivineCameraLens lens = DivineCameraLens.back,
    DivineVideoQuality videoQuality = DivineVideoQuality.fhd,
    bool enableScreenFlash = true,
    bool mirrorFrontCameraOutput = false,
    bool enableAutoLensSwitch = true,
    bool preferUnprocessedAudio = false,
    DivineVideoStabilizationMode videoStabilizationMode =
        DivineVideoStabilizationMode.off,
  }) async {
    // Register auto-stop callback with platform
    _platform.onRecordingAutoStopped = _handleAutoStop;

    // Register remote record trigger callback with platform
    _platform.onRemoteRecordTrigger = _handleRemoteRecordTrigger;

    _platform.onScreenFlashChanged = _handleScreenFlashChanged;

    // Store the mirror setting for preview widget
    _mirrorFrontCameraOutput = mirrorFrontCameraOutput;

    _runningSwitches.clear();
    _state = await _platform.initializeCamera(
      lens: lens,
      videoQuality: videoQuality,
      enableScreenFlash: enableScreenFlash,
      mirrorFrontCameraOutput: mirrorFrontCameraOutput,
      enableAutoLensSwitch: enableAutoLensSwitch,
      preferUnprocessedAudio: preferUnprocessedAudio,
      videoStabilizationMode: videoStabilizationMode,
    );
    _notifyStateChanged();
    return _state;
  }

  /// Releases camera resources and cleans up.
  ///
  /// This also clears any registered listeners.
  Future<void> dispose() async {
    await _platform.disposeCamera();
    _runningSwitches.clear();
    _state = const CameraState();
    _notifyStateChanged();

    // Clear listeners to prevent memory leaks
    onStateChanged = null;
    onRecordingAutoStopped = null;
    onRemoteRecordTrigger = null;
    onScreenFlashChanged = null;
    _platform.onRecordingAutoStopped = null;
    _platform.onRemoteRecordTrigger = null;
    _platform.onScreenFlashChanged = null;
    _remoteRecordControlEnabled = false;
  }

  /// Sets the flash mode.
  ///
  /// [mode] the flash mode to set.
  /// Returns true if successful.
  Future<bool> setFlashMode(DivineCameraFlashMode mode) async {
    final success = await _platform.setFlashMode(mode);
    if (success) {
      _state = _state.copyWith(flashMode: mode);
      _notifyStateChanged();
    }
    return success;
  }

  /// Sets the focus point.
  ///
  /// [offset] is a point in the displayed (upright) preview's normalized
  /// coordinates (0.0-1.0), i.e. where the user tapped. It is mapped onto the
  /// raw sensor axes here so a rotated preview focuses the right spot; see
  /// [_sensorOrientedPoint].
  /// Exposure is metered at the same point. A camera without autofocus, as
  /// many iPhone front cameras are, meters only its exposure there.
  /// Returns true if successful, and false when the camera can do neither or
  /// is switching: the point belongs to a preview that is going away.
  ///
  /// A tap on the preview overrides a held focus and exposure, so a
  /// successful call releases the lock and the manual value of each one the
  /// camera metered at the point.
  Future<bool> setFocusPoint(Offset offset) async {
    final metersFocus = _state.isFocusPointSupported;
    final metersExposure = _state.isExposurePointSupported;
    if (!metersFocus && !metersExposure) return false;
    if (_runningSwitches.isNotEmpty) return false;
    final success = await _platform.setFocusPoint(_sensorOrientedPoint(offset));
    if (success) {
      _releaseLocks(focus: metersFocus, exposure: metersExposure);
    }
    return success;
  }

  /// Sets the exposure point.
  ///
  /// [offset] is a point in the displayed (upright) preview's normalized
  /// coordinates (0.0-1.0); it is mapped onto the raw sensor axes here the same
  /// way as [setFocusPoint].
  /// Returns true if successful.
  ///
  /// A successful call releases the exposure lock and puts manual exposure
  /// back on auto, like [setFocusPoint].
  Future<bool> setExposurePoint(Offset offset) async {
    if (!_state.isExposurePointSupported) return false;
    if (_runningSwitches.isNotEmpty) return false;
    final success = await _platform.setExposurePoint(
      _sensorOrientedPoint(offset),
    );
    if (success) {
      _releaseLocks(focus: false, exposure: true);
    }
    return success;
  }

  /// Mirrors the locks and manual values the platform dropped when a
  /// metering point was set.
  void _releaseLocks({required bool focus, required bool exposure}) {
    final settings = _state.pictureSettings;
    final released = settings.copyWith(
      isFocusLocked: focus ? false : null,
      isExposureLocked: exposure ? false : null,
      clearManualFocus: focus,
      clearManualExposure: exposure,
    );
    if (released == settings) return;
    _state = _state.copyWith(pictureSettings: released);
    _notifyStateChanged();
  }

  /// Maps a point normalized against the displayed (upright) preview back into
  /// the raw sensor texture's coordinate space by undoing the clockwise
  /// [CameraState.previewRotationDegrees] the UI applies to render the preview
  /// upright (the Android ImageReader path). Native metering maps normalized
  /// coords onto the un-rotated sensor, so without this a non-center tap on a
  /// 90/270 preview would meter the wrong point. Returns the point unchanged
  /// when no rotation applies (the common 0° / SurfaceTexture cases).
  Offset _sensorOrientedPoint(Offset point) {
    final quarterTurns = (_state.previewRotationDegrees ~/ 90) % 4;
    return switch (quarterTurns) {
      1 => Offset(point.dy, 1.0 - point.dx),
      2 => Offset(1.0 - point.dx, 1.0 - point.dy),
      3 => Offset(1.0 - point.dy, point.dx),
      _ => point,
    };
  }

  /// Cancels any active focus/metering lock and returns to continuous
  /// auto-focus mode.
  ///
  /// Call this to reset focus behavior after a tap-to-focus.
  /// For example, when recording ends or camera switches.
  /// Returns true if successful.
  ///
  /// A successful call also releases the focus and exposure locks and puts
  /// manual focus and exposure back on auto.
  Future<bool> cancelFocusAndMetering() async {
    final success = await _platform.cancelFocusAndMetering();
    if (success) {
      _releaseLocks(focus: true, exposure: true);
    }
    return success;
  }

  /// Sets the zoom level.
  ///
  /// [level] the zoom level to set.
  ///
  /// Returns the zoom level the camera actually applied, or `null` when
  /// the platform failed to apply it. The applied zoom can differ from
  /// [level]. On iOS virtual multi-camera devices the system restricts
  /// the available zoom range at runtime and silently clamps out-of-range
  /// assignments, so the platform reads the factor back after setting it.
  /// On Android, a zoom the back lens in use cannot show, such as another
  /// lens's zoom during a recording, comes back as the nearest one it does.
  /// The live range reported alongside it replaces [minZoomLevel] /
  /// [maxZoomLevel], keeping [state] honest in both directions (it heals
  /// once a runtime restriction lifts).
  Future<double?> setZoomLevel(double level) async {
    final clampedLevel = level.clamp(_state.minZoomLevel, _state.maxZoomLevel);
    final zoom = await _platform.setZoomLevel(clampedLevel);
    if (zoom == null) return null;
    _state = _state.copyWith(
      zoomLevel: zoom.zoomLevel,
      minZoomLevel: zoom.minZoomLevel,
      maxZoomLevel: zoom.maxZoomLevel,
    );
    _notifyStateChanged();
    return zoom.zoomLevel;
  }

  /// Switches between front and back camera.
  ///
  /// Returns true if successful. Returns false while a switch is already in
  /// flight: the native side now completes a switch on the incoming camera's
  /// first frame, so a re-entrant call would clobber that pending completion
  /// and target the wrong lens.
  Future<bool> switchCamera() async {
    if (!_state.canSwitchCamera || _state.isSwitchingCamera) return false;
    final newLens = _state.lens.opposite;

    // Set switching state to keep last frame visible
    final running = _startSwitch(.camera);

    // Reset the flag in `finally` so a thrown platform switch (e.g. a CameraX
    // bind failure) doesn't leave `isSwitchingCamera` stuck true — which would
    // both freeze the preview and, via the re-entrancy guard above, block every
    // later switch for the session.
    try {
      _state = await _platform.switchCamera(newLens);
      return true;
    } finally {
      _endSwitch(.camera, running);
    }
  }

  /// Sets the video stabilization mode.
  ///
  /// The selected mode stabilizes the recorded file. On iOS 17+ the live
  /// preview is stabilized independently through a preview-optimized output so
  /// it stays smooth at record start, so the preview and the recording may use
  /// different stabilization internally. On platforms without stabilization
  /// support (macOS, Linux) this is a no-op that returns false.
  ///
  /// [mode] the stabilization mode to apply.
  /// Returns true if the requested mode was applied. Returns false while a
  /// lens switch is in flight: on Android the mode change rebinds through the
  /// same native switch path, so it would clobber the switch's pending
  /// first-frame completion and hold the frozen preview until its timeout.
  Future<bool> setVideoStabilizationMode(
    DivineVideoStabilizationMode mode,
  ) async {
    if (_state.isSwitchingCamera) return false;
    final success = await _platform.setVideoStabilizationMode(mode);
    if (success) {
      _state = _state.copyWith(videoStabilizationMode: mode);
      _notifyStateChanged();
    }
    return success;
  }

  /// Applies exposure compensation, the exposure, focus and white balance
  /// locks, the white balance mode, and the manual exposure, focus and white
  /// balance.
  ///
  /// The platform clamps what the active camera cannot do
  /// ([CameraState.pictureCapabilities]), and fills in a manual value left
  /// unset with what the camera metered, so read the applied values from
  /// [CameraState.pictureSettings] afterwards. They are
  /// re-applied after every bind and reset when the camera flips between
  /// front and back. A camera that has just opened or changed lens meters its
  /// scene first, and the locks take hold once it has settled. On platforms
  /// without these controls (macOS, Linux) this returns false.
  ///
  /// Returns true when the platform applied the settings.
  Future<bool> setPictureSettings(CameraPictureSettings settings) async {
    final applied = await _platform.setPictureSettings(settings);
    if (applied == null) return false;
    _state = _state.copyWith(
      pictureSettings: applied.pictureSettings,
      pictureCapabilities: applied.pictureCapabilities,
    );
    _notifyStateChanged();
    return true;
  }

  /// Turns the low-light boost on or off. See
  /// `CameraPictureCapabilities.isLowLightBoostSupported` for which cameras
  /// have one; the choice is kept for every later camera until the next
  /// [initialize].
  ///
  /// Returns true when the camera took the choice.
  Future<bool> setLowLightBoostEnabled({required bool enabled}) async {
    final applied = await _platform.setLowLightBoostEnabled(enabled: enabled);
    if (applied == null) return false;
    _state = _state.copyWith(pictureCapabilities: applied.pictureCapabilities);
    _notifyStateChanged();
    return true;
  }

  /// Lists the microphones connected right now that the camera can record
  /// from. Empty where the platform cannot choose one (macOS), and before
  /// [initialize].
  Future<List<CameraAudioInput>> getAudioInputs() async {
    if (!_state.isInitialized) return const [];
    return _platform.getAudioInputs();
  }

  /// Records from the microphone with [id] from [getAudioInputs], or lets
  /// the platform pick one again with `null`. The choice lasts until the
  /// next [initialize]; while the chosen microphone is not connected, the
  /// platform picks one itself.
  ///
  /// Returns true when the camera took the choice.
  Future<bool> setAudioInput(String? id) async {
    if (!_state.isInitialized) return false;
    return _platform.setAudioInput(id);
  }

  /// Captures the microphone without the platform's speech-tuned processing,
  /// or with it again, like `preferUnprocessedAudio` of [initialize]. A take
  /// in progress keeps the processing it started with.
  ///
  /// Returns true when the camera took the choice. False on macOS, which has
  /// no such processing, and before [initialize].
  Future<bool> setPreferUnprocessedAudio({required bool enabled}) async {
    if (!_state.isInitialized) return false;
    return _platform.setPreferUnprocessedAudio(enabled: enabled);
  }

  /// Mirrors what the front camera records, or stops mirroring it, like
  /// `mirrorFrontCameraOutput` of [initialize].
  ///
  /// Android rebuilds the session of a running front camera for it, so the
  /// preview holds its last frame meanwhile, like during a lens switch.
  ///
  /// Returns true when the choice is in effect. Returns false before
  /// [initialize], while recording and while a lens switch is in flight.
  Future<bool> setMirrorFrontCameraOutput({required bool enabled}) async {
    if (!_state.canRecord || _state.isSwitchingCamera) return false;
    if (enabled == _mirrorFrontCameraOutput) return true;
    final running = _startSwitch(.camera);

    // Reset the flag in `finally` for the same reason as [switchCamera]: a
    // thrown rebuild must not strand `isSwitchingCamera` true.
    try {
      _state = await _platform.setMirrorFrontCameraOutput(enabled: enabled);
      _mirrorFrontCameraOutput = enabled;
      return true;
    } finally {
      _endSwitch(.camera, running);
    }
  }

  /// Reads the picture settings and capabilities of the camera in use again.
  ///
  /// A zoom that changes lens on Android binds another camera without
  /// reporting it, so [CameraState.pictureCapabilities] can still describe
  /// the previous one; read them again before showing them.
  Future<void> refreshPictureSettings() async {
    if (!_state.isInitialized) return;
    final current = await _platform.getCameraState();
    _state = _state.copyWith(
      pictureSettings: current.pictureSettings,
      pictureCapabilities: current.pictureCapabilities,
    );
    _notifyStateChanged();
  }

  /// Switches to a specific camera lens.
  ///
  /// [lens] the lens to switch to.
  /// Returns true if successful. Returns false while a switch is already in
  /// flight, for the same reason as [switchCamera].
  Future<bool> setLens(DivineCameraLens lens) async {
    if (lens == _state.lens) return true;
    if (!_state.availableLenses.contains(lens) || _state.isSwitchingCamera) {
      return false;
    }

    // Set switching state to keep last frame visible
    final running = _startSwitch(.camera);

    // Reset the flag in `finally` for the same reason as [switchCamera]: a
    // thrown switch must not strand `isSwitchingCamera` true.
    try {
      _state = await _platform.switchCamera(lens);
      return true;
    } finally {
      _endSwitch(.camera, running);
    }
  }

  /// Turns dual-camera capture on or off.
  ///
  /// While on, the front and the back camera run at once. [lens] keeps
  /// filling the main preview and recording with sound; the opposite camera
  /// feeds [secondaryCamera] and records a second, silent file of every take,
  /// returned as [VideoRecordingResult.secondary]. [switchCamera] swaps the
  /// two cameras' roles.
  ///
  /// The session is rebuilt, so the preview holds its last frame meanwhile,
  /// like during a lens switch.
  ///
  /// Returns true when the requested state is in effect. Returns false on a
  /// device without [isDualCameraSupported], while recording, and while a
  /// lens switch is in flight.
  Future<bool> setDualCameraEnabled({required bool enabled}) async {
    if (enabled == _state.isDualCameraEnabled) return true;
    if (!_state.isDualCameraSupported ||
        _state.isRecording ||
        _state.isSwitchingCamera) {
      return false;
    }

    final running = _startSwitch(.camera);

    // Reset the flag in `finally` for the same reason as [switchCamera]: a
    // thrown rebuild must not strand `isSwitchingCamera` true.
    try {
      _state = await _platform.setDualCameraEnabled(enabled: enabled);
      return _state.isDualCameraEnabled == enabled;
    } finally {
      _endSwitch(.camera, running);
    }
  }

  /// Turns slow motion on at [frameRate], or off when it is null.
  ///
  /// While on, every take records at [frameRate] without sound and is saved
  /// slowed to 30 fps, so 60 plays at half speed and 120 at a quarter.
  /// [VideoRecordingResult.duration] is the slowed length, and so is the
  /// `maxDuration` of [startRecording].
  ///
  /// The session is rebuilt, so the preview holds its last frame meanwhile,
  /// like during a lens switch.
  ///
  /// Returns true when the requested state is in effect. Returns false for a
  /// rate missing from [slowMotionFrameRates], while dual-camera capture is
  /// on, while recording, and while a lens switch is in flight.
  Future<bool> setSlowMotionFrameRate(int? frameRate) async {
    if (frameRate == _state.slowMotionFrameRate) return true;
    if (_state.isRecording ||
        _state.isSwitchingCamera ||
        (frameRate != null &&
            (_state.isDualCameraEnabled ||
                !_state.slowMotionFrameRates.contains(frameRate)))) {
      return false;
    }

    final running = _startSwitch(.slowMotion);

    // Reset the flag in `finally` for the same reason as [switchCamera]: a
    // thrown rebuild must not strand `isSwitchingCamera` true.
    try {
      _state = await _platform.setSlowMotionFrameRate(frameRate);
      return _state.slowMotionFrameRate == frameRate;
    } finally {
      _endSwitch(.slowMotion, running);
    }
  }

  /// Starts video recording.
  ///
  /// [maxDuration] optionally limits the recording duration.
  /// When the duration is reached, recording stops automatically.
  /// [useCache] if true, saves video to cache directory (temporary),
  /// otherwise saves to documents directory (permanent). Defaults to true.
  /// [outputDirectory] specifies where to save the video.
  ///
  /// Returns true if recording successfully started (first keyframe recorded),
  /// false if recording failed to start or was stopped before first keyframe.
  Future<bool> startRecording({
    Duration? maxDuration,
    bool useCache = true,
    String? outputDirectory,
  }) async {
    if (!_state.canRecord) return false;
    final result = await _platform.startRecording(
      maxDuration: maxDuration,
      useCache: useCache,
      outputDirectory: outputDirectory,
    );
    if (result) {
      _state = _state.copyWith(isRecording: true);
      _notifyStateChanged();
    }
    return result;
  }

  /// Stops video recording.
  ///
  /// Returns the recorded video result, or null if recording failed.
  Future<VideoRecordingResult?> stopRecording() async {
    if (!_state.isRecording) return null;
    try {
      return await _platform.stopRecording();
    } finally {
      _state = _state.copyWith(isRecording: false);
      _notifyStateChanged();
    }
  }

  /// Captures a single still photo from the live camera feed.
  ///
  /// Intended for stop-motion capture: each call writes one JPEG frame to
  /// disk and returns its location. Audio is never involved.
  ///
  /// [useCache] if true, saves the photo to the cache directory (temporary),
  /// otherwise to the documents directory (permanent). Defaults to true.
  /// [outputDirectory] specifies where to save the photo.
  ///
  /// Returns the captured photo result, or null if the camera is not ready
  /// or capture failed. Capture is rejected while a video recording is in
  /// progress.
  Future<PhotoCaptureResult?> capturePhoto({
    String? outputDirectory,
    bool useCache = true,
  }) async {
    if (!_state.isInitialized || _state.isRecording) return null;
    return _platform.capturePhoto(
      outputDirectory: outputDirectory,
      useCache: useCache,
    );
  }

  /// Handles app lifecycle changes (pause, resume, etc.).
  Future<void> handleAppLifecycleState(AppLifecycleState appState) async {
    if (!_state.isInitialized) return;

    switch (appState) {
      case AppLifecycleState.inactive:
        // `.inactive` fires on transient foreground interruptions (Control
        // Center / notification shade / app-switcher pulls) with no real
        // background transition. Stop the preview but keep the audio session
        // so we don't churn other apps' playback on every such pull; genuine
        // background always follows with `.paused`/`.hidden`.
        await _platform.pausePreview(releaseAudio: false);
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        await _platform.pausePreview();
      case AppLifecycleState.resumed:
        await _platform.resumePreview();
        _state = await _platform.getCameraState();
        _notifyStateChanged();
    }
  }

  /// Releases the microphone until [resumeAudioCapture] or the next
  /// recording, leaving the preview running.
  ///
  /// Call it before playing sound out of the speaker ahead of a recording
  /// (the countdown beeps). iOS keeps the mic open between recordings so
  /// the record tap is instant, and the input level it settles on while
  /// the speaker plays into the mic takes seconds to recover — a clip
  /// started right after the beeps begins quiet and grows louder. Closing
  /// the mic for the beeps and reopening it afterwards starts the recording
  /// on a fresh input path. No-op while recording or before [initialize].
  Future<void> suspendAudioCapture() async {
    if (!_state.isInitialized || _state.isRecording) return;
    await _platform.suspendAudioCapture();
  }

  /// Reopens the microphone released by [suspendAudioCapture].
  ///
  /// [startRecording] reopens it as well, so skipping this only moves the
  /// reopen onto the record tap, where it delays the whole recording.
  /// No-op before [initialize].
  Future<void> resumeAudioCapture() async {
    if (!_state.isInitialized) return;
    await _platform.resumeAudioCapture();
  }

  /// Enables or disables remote record control via volume buttons.
  ///
  /// When enabled, volume button presses will trigger the
  /// [onRemoteRecordTrigger] callback instead of changing the system volume.
  /// This allows users to start/stop recording using physical volume buttons
  /// or Bluetooth accessories like clickers or earbuds.
  ///
  /// Returns `true` if successfully enabled/disabled.
  Future<bool> setRemoteRecordControlEnabled({required bool enabled}) async {
    final success = await _platform.setRemoteRecordControlEnabled(
      enabled: enabled,
    );
    if (success) {
      _remoteRecordControlEnabled = enabled;
    }
    return success;
  }

  /// Enables or disables volume key interception.
  ///
  /// When disabled, volume buttons will change system volume instead of
  /// triggering recording. Bluetooth media buttons are NOT affected and will
  /// continue to trigger recording.
  ///
  /// Use this when a sound is selected and the user needs to adjust volume
  /// for the sound preview.
  ///
  /// Returns `true` if successfully set.
  Future<bool> setVolumeKeysEnabled({required bool enabled}) async {
    return _platform.setVolumeKeysEnabled(enabled: enabled);
  }

  /// Tells remote controls (the Apple Watch and Wear OS apps) what the
  /// recorder is doing, so they can mirror its shutter and clip budget.
  ///
  /// Pass `null` when the recorder is no longer on screen. Platforms
  /// without such a remote ignore the call.
  Future<void> updateRemoteRecorderState(RemoteRecorderState? state) {
    return _platform.updateRemoteRecorderState(state);
  }

  /// The aspect ratio of the camera sensor.
  double get cameraAspectRatio => _state.aspectRatio;

  /// Minimum zoom level supported by the camera.
  double get minZoomLevel => _state.minZoomLevel;

  /// Maximum zoom level supported by the camera.
  double get maxZoomLevel => _state.maxZoomLevel;

  /// The current zoom level.
  double get zoomLevel => _state.zoomLevel;

  /// Whether the camera is initialized and ready to use.
  bool get isInitialized => _state.isInitialized;

  /// Whether the camera supports manual focus point selection.
  bool get isFocusPointSupported => _state.isFocusPointSupported;

  /// Whether the camera supports manual exposure point selection.
  bool get isExposurePointSupported => _state.isExposurePointSupported;

  /// Whether the camera is ready to record (initialized and not recording).
  bool get canRecord => _state.canRecord;

  /// Whether the device has multiple cameras to switch between.
  bool get canSwitchCamera => _state.canSwitchCamera;

  /// Whether the device can activate the camera-flash.
  bool get hasFlash => _state.hasFlash;

  /// Whether the camera is currently recording.
  bool get isRecording => _state.isRecording;

  /// Whether the device has a front-facing camera.
  bool get hasFrontCamera => _state.hasFrontCamera;

  /// Whether the device has a back-facing camera.
  bool get hasBackCamera => _state.hasBackCamera;

  /// Whether the camera is currently switching between lenses.
  bool get isSwitchingCamera => _state.isSwitchingCamera;

  /// The texture ID for the camera preview.
  int? get textureId => _state.textureId;

  /// Whether the device can run its front and back camera at the same time.
  bool get isDualCameraSupported => _state.isDualCameraSupported;

  /// Whether dual-camera capture is on.
  bool get isDualCameraEnabled => _state.isDualCameraEnabled;

  /// The second camera while dual-camera capture is on, null otherwise.
  SecondaryCameraState? get secondaryCamera => _state.secondaryCamera;

  /// The frame rates the active camera can record slow motion at, lowest
  /// first, or empty when it cannot.
  List<int> get slowMotionFrameRates => _state.slowMotionFrameRates;

  /// The frame rate slow motion records at, or null when it is off.
  int? get slowMotionFrameRate => _state.slowMotionFrameRate;

  /// The currently active camera lens (front or back).
  DivineCameraLens get lens => _state.lens;

  /// The currently requested video stabilization mode.
  DivineVideoStabilizationMode get videoStabilizationMode =>
      _state.videoStabilizationMode;

  /// The stabilization modes supported by the active camera/lens.
  List<DivineVideoStabilizationMode> get availableVideoStabilizationModes =>
      _state.availableVideoStabilizationModes;

  /// Whether the active camera supports video stabilization beyond off.
  bool get isVideoStabilizationSupported =>
      _state.isVideoStabilizationSupported;

  /// Whether this device reports [gravityUpdates]: phones and tablets on iOS
  /// and Android, whose platform rules require the motion sensors.
  bool get isGravitySupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  /// The direction of gravity relative to the screen, for the viewfinder
  /// level, about 30 times a second.
  ///
  /// Independent of the camera: the motion sensors start with the first
  /// listener, stop with the last, and pause while the app is in the
  /// background. Empty where [isGravitySupported] is false.
  Stream<DeviceGravity> get gravityUpdates => isGravitySupported
      ? _platform.gravityUpdates()
      : const Stream<DeviceGravity>.empty();

  /// Notifies listeners of state changes.
  void _notifyStateChanged() {
    onStateChanged?.call(_state);
  }
}

/// What a switch in [DivineCamera] changes.
enum _SwitchKind { camera, slowMotion }
