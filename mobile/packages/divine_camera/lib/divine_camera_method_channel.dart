// ABOUTME: Method channel implementation for divine_camera plugin
// ABOUTME: Handles native platform communication via Flutter method channels

import 'package:divine_camera/divine_camera_platform_interface.dart';
import 'package:divine_camera/src/models/camera_audio_input.dart';
import 'package:divine_camera/src/models/camera_lens.dart';
import 'package:divine_camera/src/models/camera_picture_settings.dart';
import 'package:divine_camera/src/models/camera_state.dart';
import 'package:divine_camera/src/models/camera_zoom_state.dart';
import 'package:divine_camera/src/models/device_gravity.dart';
import 'package:divine_camera/src/models/flash_mode.dart';
import 'package:divine_camera/src/models/photo_capture_result.dart';
import 'package:divine_camera/src/models/remote_record_trigger.dart';
import 'package:divine_camera/src/models/remote_recorder_state.dart';
import 'package:divine_camera/src/models/video_quality.dart';
import 'package:divine_camera/src/models/video_recording_result.dart';
import 'package:divine_camera/src/models/video_stabilization_mode.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:unified_logger/unified_logger.dart';

/// An implementation of [DivineCameraPlatform] that uses method channels.
class MethodChannelDivineCamera extends DivineCameraPlatform {
  /// Constructor that sets up method call handler for native callbacks.
  MethodChannelDivineCamera() {
    methodChannel.setMethodCallHandler(_handleMethodCall);
  }

  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('divine_camera');

  /// The event channel the motion sensors report gravity on.
  @visibleForTesting
  final gravityChannel = const EventChannel('divine_camera/gravity');

  /// Callback for when the native layer stops a recording on its own.
  void Function(VideoRecordingResult? result)? _onRecordingAutoStopped;

  @override
  void Function(VideoRecordingResult? result)? get onRecordingAutoStopped =>
      _onRecordingAutoStopped;

  @override
  set onRecordingAutoStopped(
    void Function(VideoRecordingResult? result)? callback,
  ) {
    _onRecordingAutoStopped = callback;
  }

  /// Callback for when a remote record trigger is detected.
  void Function(RemoteRecordTrigger trigger)? _onRemoteRecordTrigger;

  @override
  void Function(RemoteRecordTrigger trigger)? get onRemoteRecordTrigger =>
      _onRemoteRecordTrigger;

  @override
  set onRemoteRecordTrigger(
    void Function(RemoteRecordTrigger trigger)? callback,
  ) {
    _onRemoteRecordTrigger = callback;
  }

  /// Number of the recorder state last sent with
  /// [updateRemoteRecorderState].
  ///
  /// The native side hears of a new state only after the recorder has moved
  /// to it, so it can still forward a watch press made on the state before.
  /// Such a press repeats the number of the state it was made on, and one
  /// that is not this number is dropped: a Stop for one take must not stop
  /// the next.
  int _remoteStateId = 0;

  /// Callback for when the front-camera screen flash turns on or off.
  ValueChanged<bool>? _onScreenFlashChanged;

  @override
  ValueChanged<bool>? get onScreenFlashChanged => _onScreenFlashChanged;

  @override
  set onScreenFlashChanged(ValueChanged<bool>? callback) {
    _onScreenFlashChanged = callback;
  }

  /// Handles method calls from native platform.
  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onRecordingAutoStopped':
        final args = call.arguments as Map<dynamic, dynamic>?;
        if (args != null && onRecordingAutoStopped != null) {
          // No filePath: native ended the recording but captured nothing.
          final result = args['filePath'] == null
              ? null
              : VideoRecordingResult.fromMap(args);
          onRecordingAutoStopped!(result);
        }
        return null;
      case 'onRemoteRecordTrigger':
        final triggerType = _currentTriggerType(call.arguments);
        if (triggerType != null && _onRemoteRecordTrigger != null) {
          final trigger = RemoteRecordTrigger.fromNativeString(triggerType);
          _onRemoteRecordTrigger!(trigger);
        }
        return null;
      case 'onScreenFlashChanged':
        final isActive = call.arguments as bool?;
        if (isActive != null) {
          _onScreenFlashChanged?.call(isActive);
        }
        return null;
      case 'onNativeLog':
        final args = call.arguments as Map<dynamic, dynamic>?;
        if (args != null) {
          _forwardNativeLog(args);
        }
        return null;
      default:
        return null;
    }
  }

  /// The trigger an `onRemoteRecordTrigger` call carries, or `null` when it
  /// carries none or is a watch press made on a state since replaced.
  ///
  /// A volume key or Bluetooth button arrives as the trigger's name. A watch
  /// press arrives with the number of the state it was made on.
  String? _currentTriggerType(Object? arguments) {
    switch (arguments) {
      case final String triggerType:
        return triggerType;
      case {'trigger': final String triggerType, 'stateId': final int? stateId}:
        if (stateId == _remoteStateId) return triggerType;
        Log.debug(
          'Watch shutter ignored: $triggerType was pressed on state '
          '$stateId, the recorder is at $_remoteStateId',
          name: 'DivineCameraMethodChannel',
          category: LogCategory.video,
        );
        return null;
      default:
        return null;
    }
  }

  /// Forwards a curated diagnostic emitted by the native recording path into
  /// the app's [UnifiedLogger] so it is captured for bug reports.
  ///
  /// The native side only sends events that matter for diagnosing recording
  /// problems (audio-session setup, interruptions, recovery, recording
  /// start/stop, asset-writer failures) — see `DivineCameraLog` on each
  /// platform. Per-frame and verbose native logs stay on the device console.
  ///
  /// `timestampMs` is stamped natively at the call site, before the sink hops
  /// to the main queue to reach this channel. That hop is not free while the
  /// app is being backgrounded, so [UnifiedLogger]'s arrival stamp cannot
  /// stand in for it: a late line would otherwise read the same whether the
  /// native work stalled or only its forward did (#9291).
  void _forwardNativeLog(Map<dynamic, dynamic> args) {
    final rawMessage = args['message'] as String?;
    if (rawMessage == null || rawMessage.isEmpty) return;
    final level = args['level'] as String? ?? 'info';
    final name = args['name'] as String? ?? 'DivineCameraNative';
    final message = _withNativeTimestamp(rawMessage, args['timestampMs']);
    switch (level) {
      case 'error':
        Log.error(message, name: name, category: LogCategory.video);
      case 'warning':
        Log.warning(message, name: name, category: LogCategory.video);
      case 'debug':
        Log.debug(message, name: name, category: LogCategory.video);
      case 'verbose':
        Log.verbose(message, name: name, category: LogCategory.video);
      case 'info':
      default:
        Log.info(message, name: name, category: LogCategory.video);
    }
  }

  /// Prefixes [message] with the native emit time when the platform sent one.
  ///
  /// Rendered in the same UTC ISO-8601 shape as `LogEntry.timestamp` so the
  /// two read as one pair in an exported log. A platform that sends no stamp,
  /// or one this cannot render, still forwards its message unchanged: the
  /// stamp exists to make these lines trustworthy, so a malformed one costs
  /// the stamp and never the line. Both `double.nan.round()` and an epoch
  /// beyond [_maxEpochMs] throw, and an escaped throw here would take the
  /// diagnostic down with it.
  static String _withNativeTimestamp(String message, Object? timestampMs) {
    if (timestampMs is! num || !timestampMs.isFinite) return message;
    final milliseconds = timestampMs.round();
    if (milliseconds.abs() > _maxEpochMs) return message;
    final stamp = DateTime.fromMillisecondsSinceEpoch(
      milliseconds,
      isUtc: true,
    ).toIso8601String();
    return '[native $stamp] $message';
  }

  /// The widest epoch [DateTime.fromMillisecondsSinceEpoch] accepts: 100 000
  /// 000 days either side of the epoch. Anything past it throws a [RangeError].
  static const int _maxEpochMs = 8640000000000000;

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }

  @override
  Future<CameraState> initializeCamera({
    DivineCameraLens lens = DivineCameraLens.back,
    DivineVideoQuality videoQuality = DivineVideoQuality.fhd,
    bool enableScreenFlash = true,
    bool mirrorFrontCameraOutput = true,
    bool enableAutoLensSwitch = true,
    bool preferUnprocessedAudio = false,
    DivineVideoStabilizationMode videoStabilizationMode =
        DivineVideoStabilizationMode.off,
  }) async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'initializeCamera',
      {
        'lens': lens.toNativeString(),
        'videoQuality': videoQuality.value,
        'enableScreenFlash': enableScreenFlash,
        'mirrorFrontCameraOutput': mirrorFrontCameraOutput,
        'enableAutoLensSwitch': enableAutoLensSwitch,
        'preferUnprocessedAudio': preferUnprocessedAudio,
        'videoStabilizationMode': videoStabilizationMode.toNativeString(),
      },
    );
    if (result == null) {
      throw PlatformException(
        code: 'INIT_FAILED',
        message: 'Failed to initialize camera',
      );
    }
    Log.debug(
      'DivineCamera: Raw result from native: $result',
      name: 'DivineCameraMethodChannel',
      category: LogCategory.video,
    );
    Log.debug(
      'DivineCamera: aspectRatio value: ${result['aspectRatio']} '
      '(type: ${result['aspectRatio']?.runtimeType})',
      name: 'DivineCameraMethodChannel',
      category: LogCategory.video,
    );
    final state = CameraState.fromMap(result);
    Log.debug(
      'DivineCamera: Parsed state aspectRatio: ${state.aspectRatio}',
      name: 'DivineCameraMethodChannel',
      category: LogCategory.video,
    );
    return state;
  }

  @override
  Future<void> disposeCamera() async {
    await methodChannel.invokeMethod<void>('disposeCamera');
  }

  @override
  Future<bool> setFlashMode(DivineCameraFlashMode mode) async {
    final result = await methodChannel.invokeMethod<bool>('setFlashMode', {
      'mode': mode.toNativeString(),
    });
    return result ?? false;
  }

  @override
  Future<bool> setFocusPoint(Offset offset) async {
    final result = await methodChannel.invokeMethod<bool>('setFocusPoint', {
      'x': offset.dx,
      'y': offset.dy,
    });
    return result ?? false;
  }

  @override
  Future<bool> setExposurePoint(Offset offset) async {
    final result = await methodChannel.invokeMethod<bool>('setExposurePoint', {
      'x': offset.dx,
      'y': offset.dy,
    });
    return result ?? false;
  }

  @override
  Future<bool> cancelFocusAndMetering() async {
    final result = await methodChannel.invokeMethod<bool>(
      'cancelFocusAndMetering',
    );
    return result ?? false;
  }

  @override
  Future<CameraZoomState?> setZoomLevel(double level) async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'setZoomLevel',
      {'level': level},
    );
    if (result == null) return null;
    return CameraZoomState.fromMap(result);
  }

  @override
  Future<bool> setVideoStabilizationMode(
    DivineVideoStabilizationMode mode,
  ) async {
    final result = await methodChannel.invokeMethod<bool>(
      'setVideoStabilizationMode',
      {'mode': mode.toNativeString()},
    );
    return result ?? false;
  }

  @override
  Future<CameraState?> setPictureSettings(
    CameraPictureSettings settings,
  ) async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'setPictureSettings',
      settings.toMap(),
    );
    if (result == null) return null;
    return CameraState.fromMap(result);
  }

  @override
  Future<CameraState?> setLowLightBoostEnabled({required bool enabled}) async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'setLowLightBoostEnabled',
      {'enabled': enabled},
    );
    if (result == null) return null;
    return CameraState.fromMap(result);
  }

  @override
  Future<List<CameraAudioInput>> getAudioInputs() async {
    final result = await methodChannel.invokeListMethod<dynamic>(
      'getAudioInputs',
    );
    return [
      for (final entry in result ?? const <dynamic>[])
        ?CameraAudioInput.fromMap(entry as Map<dynamic, dynamic>),
    ];
  }

  @override
  Future<bool> setAudioInput(String? id) async {
    final result = await methodChannel.invokeMethod<bool>(
      'setAudioInput',
      {'id': id},
    );
    return result ?? false;
  }

  @override
  Future<CameraState> switchCamera(DivineCameraLens lens) async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'switchCamera',
      {'lens': lens.toNativeString()},
    );
    if (result == null) {
      throw PlatformException(
        code: 'SWITCH_FAILED',
        message: 'Failed to switch camera',
      );
    }
    return CameraState.fromMap(result);
  }

  @override
  Future<CameraState> setDualCameraEnabled({required bool enabled}) async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'setDualCameraEnabled',
      {'enabled': enabled},
    );
    if (result == null) {
      throw PlatformException(
        code: 'DUAL_CAMERA_FAILED',
        message: 'Failed to change dual-camera capture',
      );
    }
    return CameraState.fromMap(result);
  }

  @override
  Future<bool> setPreferUnprocessedAudio({required bool enabled}) async {
    final applied = await methodChannel.invokeMethod<bool>(
      'setPreferUnprocessedAudio',
      {'enabled': enabled},
    );
    return applied ?? false;
  }

  @override
  Future<CameraState> setMirrorFrontCameraOutput({
    required bool enabled,
  }) async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'setMirrorFrontCameraOutput',
      {'enabled': enabled},
    );
    if (result == null) {
      throw PlatformException(
        code: 'MIRROR_FAILED',
        message: 'Failed to change the front camera mirroring',
      );
    }
    return CameraState.fromMap(result);
  }

  @override
  Future<CameraState> setSlowMotionFrameRate(int? frameRate) async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'setSlowMotionFrameRate',
      {'frameRate': frameRate},
    );
    if (result == null) {
      throw PlatformException(
        code: 'SLOW_MOTION_FAILED',
        message: 'Failed to change slow motion',
      );
    }
    return CameraState.fromMap(result);
  }

  @override
  Future<bool> startRecording({
    Duration? maxDuration,
    bool useCache = true,
    String? outputDirectory,
  }) async {
    try {
      await methodChannel.invokeMethod<void>('startRecording', {
        if (maxDuration != null) 'maxDurationMs': maxDuration.inMilliseconds,
        'useCache': useCache,
        'outputDirectory': ?outputDirectory,
      });
      return true;
    } on PlatformException catch (e, stackTrace) {
      Log.error(
        'startRecording failed: ${e.code} ${e.message ?? ''}',
        name: 'DivineCameraMethodChannel',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<VideoRecordingResult?> stopRecording() async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'stopRecording',
    );
    if (result == null) return null;
    return VideoRecordingResult.fromMap(result);
  }

  @override
  Future<PhotoCaptureResult?> capturePhoto({
    String? outputDirectory,
    bool useCache = true,
  }) async {
    try {
      final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
        'capturePhoto',
        {'outputDirectory': ?outputDirectory, 'useCache': useCache},
      );
      if (result == null) return null;
      return PhotoCaptureResult.fromMap(result);
    } on PlatformException catch (e, stackTrace) {
      Log.error(
        'capturePhoto failed: ${e.code} ${e.message ?? ''}',
        name: 'DivineCameraMethodChannel',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<void> pausePreview({bool releaseAudio = true}) async {
    await methodChannel.invokeMethod<void>('pausePreview', <String, dynamic>{
      'releaseAudio': releaseAudio,
    });
  }

  @override
  Future<void> resumePreview() async {
    await methodChannel.invokeMethod<void>('resumePreview');
  }

  @override
  Future<void> suspendAudioCapture() async {
    await methodChannel.invokeMethod<void>('suspendAudioCapture');
  }

  @override
  Future<void> resumeAudioCapture() async {
    await methodChannel.invokeMethod<void>('resumeAudioCapture');
  }

  @override
  Future<CameraState> getCameraState() async {
    final result = await methodChannel.invokeMapMethod<dynamic, dynamic>(
      'getCameraState',
    );
    if (result == null) {
      throw PlatformException(
        code: 'STATE_FAILED',
        message: 'Failed to get camera state',
      );
    }
    return CameraState.fromMap(result);
  }

  @override
  Widget buildPreview(int textureId) {
    return Texture(textureId: textureId);
  }

  @override
  Future<bool> setRemoteRecordControlEnabled({required bool enabled}) async {
    final result = await methodChannel.invokeMethod<bool>(
      'setRemoteRecordControlEnabled',
      {'enabled': enabled},
    );
    return result ?? false;
  }

  @override
  Future<void> updateRemoteRecorderState(RemoteRecorderState? state) {
    // Counted before the call is sent, so a press that reaches Dart after
    // this is checked against the new state.
    final stateId = ++_remoteStateId;
    return methodChannel.invokeMethod<void>(
      'updateRemoteRecorderState',
      state == null ? null : {...state.toMap(), 'stateId': stateId},
    );
  }

  @override
  Future<bool> setVolumeKeysEnabled({required bool enabled}) async {
    final result = await methodChannel.invokeMethod<bool>(
      'setVolumeKeysEnabled',
      {'enabled': enabled},
    );
    return result ?? false;
  }

  /// One stream for every listener. An event channel carries one native
  /// subscription: each `receiveBroadcastStream` call replaces the channel's
  /// handler, and cancelling any of them stops the sensors for all. The
  /// recorder's level listens anew before its previous one is disposed
  /// (a camera rebuild rebuilds the preview), so separate streams would
  /// leave the new level without readings.
  late final Stream<DeviceGravity> _gravityUpdates = gravityChannel
      .receiveBroadcastStream()
      .map((event) => DeviceGravity.fromList(event as List<dynamic>));

  @override
  Stream<DeviceGravity> gravityUpdates() => _gravityUpdates;
}
