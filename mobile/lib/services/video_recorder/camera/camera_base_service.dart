// ABOUTME: Base service for camera operations across different platforms
// ABOUTME: Provides unified API for camera control, recording, and preview

import 'package:divine_camera/divine_camera.dart'
    show
        CameraAudioInput,
        CameraLensMetadata,
        CameraPictureCapabilities,
        CameraPictureSettings,
        DeviceGravity,
        DivineCameraLens,
        DivineVideoQuality,
        DivineVideoStabilizationMode,
        PhotoCaptureResult,
        RemoteRecordTrigger,
        SecondaryCameraState,
        VideoRecordingResult;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/models/video_recorder/camera_initialization_error.dart';
import 'package:openvine/models/video_recorder/video_recorder_flash_mode.dart';
import 'package:openvine/services/video_recorder/camera/camera_linux_service.dart';
import 'package:openvine/services/video_recorder/camera/camera_mobile_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

/// Base service for camera operations across different platforms.
/// Provides a unified API for camera control, recording, and preview.
abstract class CameraService {
  /// Protected constructor for subclasses
  CameraService({
    required this.onUpdateState,
    required this.onAutoStopped,
    this.onScreenFlashChanged,
  });

  /// Factory constructor that returns the appropriate camera service
  /// implementation based on the current platform.
  factory CameraService.create({
    required void Function({bool? forceCameraRebuild}) onUpdateState,
    required void Function(EditorVideo? video) onAutoStopped,
    ValueChanged<bool>? onScreenFlashChanged,
  }) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) {
      return CameraLinuxService(
        onUpdateState: onUpdateState,
        onAutoStopped: onAutoStopped,
      );
    }
    return CameraMobileService(
      onUpdateState: onUpdateState,
      onAutoStopped: onAutoStopped,
      onScreenFlashChanged: onScreenFlashChanged,
    );
  }

  /// Callback to trigger UI updates when camera state changes.
  final void Function({bool? forceCameraRebuild}) onUpdateState;

  /// Called when the camera stops recording on its own — the max duration
  /// was reached, or (iOS only) the camera was interrupted. `video` is null
  /// when nothing was captured; the recording has ended either way.
  final void Function(EditorVideo? video) onAutoStopped;

  /// Called when the front-camera screen flash turns on or off. It is on for
  /// torch mode, and for auto mode while a recording started in the dark.
  final ValueChanged<bool>? onScreenFlashChanged;

  /// Initializes the camera and prepares it for use.
  ///
  /// [videoQuality] specifies the video recording quality (default: FHD/1080p).
  /// [initialLens] specifies which camera lens to initialize with
  /// (default: front).
  /// [enableAutoLensSwitch] enables automatic lens switching based on zoom
  /// level (default: false).
  /// [preferUnprocessedAudio] captures the microphone without the platform's
  /// speech-tuned noise suppression, so instruments survive at their real
  /// level (default: false). iOS and Android; see [RecordingOutputControl]
  /// for changing it while the camera is open.
  /// [videoStabilizationMode] is applied by the first capture-session
  /// configuration; a mode the opened lens cannot take falls back to off.
  /// [mirrorFrontCameraOutput] saves front camera clips and stills mirrored,
  /// the way the preview shows them (default: false); see
  /// [RecordingOutputControl] too.
  ///
  /// Mobile implementations rethrow platform initialization failures after
  /// updating [initializationError]. Callers must handle those exceptions.
  ///
  /// Completes without a camera and without an [initializationError] when the
  /// start was given up: [dispose], a newer start or another recorder took the
  /// camera while it was starting.
  Future<void> initialize({
    DivineVideoQuality videoQuality = DivineVideoQuality.fhd,
    DivineCameraLens initialLens = DivineCameraLens.front,
    bool enableAutoLensSwitch = false,
    bool preferUnprocessedAudio = false,
    DivineVideoStabilizationMode videoStabilizationMode =
        DivineVideoStabilizationMode.off,
    bool mirrorFrontCameraOutput = false,
  });

  /// Releases camera resources and cleans up.
  Future<void> dispose();

  /// Sets the flash mode. Returns true if successful.
  Future<bool> setFlashMode(DivineFlashMode mode);

  /// Sets the focus point in normalized coordinates (0.0-1.0).
  Future<bool> setFocusPoint(Offset offset);

  /// Sets the exposure point in normalized coordinates (0.0-1.0).
  Future<bool> setExposurePoint(Offset offset);

  /// Sets the zoom level.
  ///
  /// Returns the zoom level the camera actually applied, or null on
  /// failure. The applied zoom can differ from [value] when the OS
  /// restricts the available zoom range at runtime (iOS clamps such
  /// requests silently), or when the Android lens in use cannot show it;
  /// [minZoomLevel] / [maxZoomLevel] reflect the refreshed range after the
  /// call.
  Future<double?> setZoomLevel(double value);

  /// Switches between front and back camera. Returns true if successful.
  Future<bool> switchCamera();

  /// Sets the video stabilization mode. Returns true if applied.
  Future<bool> setVideoStabilizationMode(DivineVideoStabilizationMode mode);

  /// Applies exposure compensation, the exposure, focus and white balance
  /// locks, and the white balance mode. The camera clamps what it cannot do,
  /// so read the applied values from [pictureSettings]. Returns true if
  /// applied.
  Future<bool> setPictureSettings(CameraPictureSettings settings);

  /// Reads [pictureSettings] and [pictureCapabilities] from the camera in use
  /// again: a zoom that changes lens can bind another camera unreported.
  Future<void> refreshPictureSettings();

  /// Switches to a specific camera lens. Returns true if successful.
  Future<bool> setLens(DivineCameraLens lens);

  /// Starts video recording.
  /// [outputDirectory] specifies where to save the video.
  Future<bool> startRecording({Duration? maxDuration, String? outputDirectory});

  /// Stops video recording.
  Future<EditorVideo?> stopRecording();

  /// Captures a single still photo (e.g. for stop-motion).
  ///
  /// [outputDirectory] specifies where to save the photo. Returns the
  /// captured photo, or null if the camera is not ready or capture failed.
  Future<PhotoCaptureResult?> capturePhoto({String? outputDirectory});

  /// Handles app lifecycle changes (pause, resume, etc.).
  Future<void> handleAppLifecycleState(AppLifecycleState state);

  /// Releases the microphone until [resumeAudioCapture] or the next
  /// recording, leaving the preview running.
  ///
  /// Call it before the countdown beeps play out of the speaker: on iOS the
  /// mic is kept open between recordings, and the input level it settles on
  /// during the beeps takes seconds to recover, so a clip started right
  /// after them begins quiet and grows louder (#4539).
  Future<void> suspendAudioCapture();

  /// Reopens the microphone released by [suspendAudioCapture].
  ///
  /// Starting a recording reopens it as well, so a missed resume only moves
  /// the reopen onto the record tap.
  Future<void> resumeAudioCapture();

  /// The aspect ratio of the camera sensor.
  double get cameraAspectRatio;

  /// Minimum zoom level supported by the camera.
  double get minZoomLevel;

  /// Maximum zoom level supported by the camera.
  double get maxZoomLevel;

  /// Whether the camera is initialized and ready to use.
  bool get isInitialized;

  /// Whether the camera supports manual focus point selection.
  bool get isFocusPointSupported;

  /// Whether the camera is ready to record (initialized).
  bool get canRecord;

  /// Whether the device has multiple cameras to switch between.
  bool get canSwitchCamera;

  /// Whether a camera switch is currently in progress.
  /// Used to block recording triggers during the switch.
  bool get isSwitchingCamera;

  /// The Flutter texture id backing the live preview, or null when no camera
  /// is active. Changes when a lens switch rebinds the preview onto a fresh
  /// texture; the UI keys the preview on it so the new camera's frames are
  /// picked up.
  int? get textureId;

  /// Whether the device can active the camera-flash.
  bool get hasFlash;

  /// The current active camera lens.
  DivineCameraLens get currentLens;

  /// List of available camera lenses on this device.
  List<DivineCameraLens> get availableLenses;

  /// The currently requested video stabilization mode.
  DivineVideoStabilizationMode get videoStabilizationMode;

  /// The stabilization modes supported by the active camera/lens.
  List<DivineVideoStabilizationMode> get availableVideoStabilizationModes;

  /// Whether the active camera supports video stabilization beyond off.
  bool get isVideoStabilizationSupported;

  /// The exposure, lock and white balance values the camera applies.
  ///
  /// A tap to focus releases the focus and exposure locks, and a flip
  /// between front and back puts every value back to auto.
  CameraPictureSettings get pictureSettings;

  /// Which picture settings the active camera supports.
  CameraPictureCapabilities get pictureCapabilities;

  /// Metadata for the currently active camera lens.
  /// Returns null if metadata is not available.
  CameraLensMetadata? get currentLensMetadata;

  /// Why initialization failed, or null if it succeeded.
  ///
  /// A reason code rather than a message: `state_management.md` forbids error
  /// strings in state, and this value is carried into `VideoRecorderBlocState`
  /// and localized by the UI.
  CameraInitializationError? get initializationError;

  /// Enables or disables remote record control via volume buttons.
  ///
  /// When enabled, volume button presses will trigger the
  /// [setOnRemoteRecordTrigger] callback instead of changing the system volume.
  /// This allows users to start/stop recording using physical volume buttons
  /// or Bluetooth accessories like clickers or earbuds.
  ///
  /// Returns `true` if successfully enabled/disabled.
  Future<bool> setRemoteRecordControlEnabled({required bool enabled});

  /// Enables or disables volume key interception.
  ///
  /// When disabled, volume buttons will change system volume instead of
  /// triggering recording. Bluetooth media buttons are NOT affected.
  /// Use this when a sound is selected and the user needs to adjust volume.
  ///
  /// Returns `true` if successfully set.
  Future<bool> setVolumeKeysEnabled({required bool enabled});

  /// Callback for when a remote record trigger is detected.
  ///
  /// This is called when the user presses a volume button or Bluetooth
  /// remote while remote record control is enabled.
  void setOnRemoteRecordTrigger(void Function(RemoteRecordTrigger)? callback);
}

/// A camera service that can record with its front and back camera at once.
///
/// Optional: a service without it has no dual-camera capture, so the recorder
/// asks with `is DualCameraCapture` instead of every implementation and test
/// fake carrying the API.
abstract interface class DualCameraCapture {
  /// Whether the device can record with its front and back camera at once.
  bool get isDualCameraSupported;

  /// Whether dual-camera capture is on.
  bool get isDualCameraEnabled;

  /// The second camera while dual-camera capture is on, null otherwise.
  SecondaryCameraState? get secondaryCamera;

  /// Turns dual-camera capture on or off. Returns true when the requested
  /// state is in effect.
  Future<bool> setDualCameraEnabled({required bool enabled});

  /// Hands over the second camera's file of the take the last stop or
  /// auto-stop returned, once. Null for a single-camera take.
  VideoRecordingResult? takeSecondaryRecording();
}

/// A camera service that can record slow motion.
///
/// Optional, like [DualCameraCapture]: a service without it records at 30
/// fps only.
abstract interface class SlowMotionCapture {
  /// The frame rates the active camera can record slow motion at, lowest
  /// first, or empty when it cannot.
  List<int> get slowMotionFrameRates;

  /// The frame rate slow motion records at, or null when it is off.
  ///
  /// A take recorded meanwhile has no sound and is saved slowed to 30 fps,
  /// so it plays `slowMotionFrameRate / 30` times slower.
  int? get slowMotionFrameRate;

  /// Turns slow motion on at [frameRate], or off when it is null. Returns
  /// true when the requested state is in effect.
  Future<bool> setSlowMotionFrameRate(int? frameRate);
}

/// A camera service that reads the device's motion sensors for the
/// viewfinder level.
///
/// Optional, like [DualCameraCapture]: a service without it shows no level.
abstract interface class CameraLevelSensor {
  /// Whether the device has the motion sensors [gravityUpdates] reads.
  bool get isLevelSupported;

  /// The direction of gravity relative to the screen, about 30 times a
  /// second while listened to.
  Stream<DeviceGravity> get gravityUpdates;
}

/// A camera service whose cameras can brighten dark scenes on their own.
///
/// Optional, like [DualCameraCapture]. Which camera can boost shows in
/// [CameraPictureCapabilities.isLowLightBoostSupported].
abstract interface class LowLightBoostControl {
  /// Turns the low-light boost on or off. The camera keeps the choice for
  /// every later lens, and a lens that cannot boost ignores it. Returns
  /// true when the camera took the choice.
  Future<bool> setLowLightBoostEnabled({required bool enabled});
}

/// A camera service that can record from a microphone the user chose.
///
/// Optional, like [DualCameraCapture]: a service without it records from
/// the microphone the platform picks.
abstract interface class AudioInputSelection {
  /// The microphones connected right now that the camera can record from.
  Future<List<CameraAudioInput>> getAudioInputs();

  /// Records from the microphone with [id] from [getAudioInputs], or lets
  /// the platform pick again with `null`. The camera keeps the choice until
  /// it is initialized again. Returns true when the camera took it.
  Future<bool> setAudioInput(String? id);
}

/// A camera service that can change how it records while it is open, rather
/// than only through [CameraService.initialize].
///
/// Optional, like [DualCameraCapture]. Both calls return true when the
/// camera took the choice.
abstract interface class RecordingOutputControl {
  /// Captures the microphone without the platform's speech-tuned processing,
  /// or with it again. A running take keeps what it started with.
  Future<bool> setPreferUnprocessedAudio({required bool enabled});

  /// Mirrors what the front camera records, or stops mirroring it. May
  /// rebuild the capture session, which freezes the preview meanwhile.
  /// Refused while a take runs or the camera switches.
  Future<bool> setMirrorFrontCameraOutput({required bool enabled});
}
