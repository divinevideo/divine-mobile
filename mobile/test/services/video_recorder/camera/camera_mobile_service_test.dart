import 'dart:async';
import 'dart:io';

import 'package:divine_camera/divine_camera.dart';
import 'package:divine_camera/divine_camera_platform_interface.dart';
import 'package:flutter/foundation.dart' show ValueChanged;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_recorder/camera_initialization_error.dart';
import 'package:openvine/services/video_recorder/camera/camera_mobile_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _FakeCameraPlatform extends DivineCameraPlatform {
  bool shouldFail = true;

  /// What [initializeCamera] throws while [shouldFail] is set.
  Object failure = StateError('camera unavailable');

  /// When false, the opened camera reports a single usable lens.
  bool hasBothCameras = false;

  /// When set, the audio-capture calls throw instead of recording.
  bool failAudioCapture = false;

  /// When set, [initializeCamera] waits for it, as for a slow camera.
  Completer<void>? opening;

  final List<String> audioCaptureCalls = [];

  /// The stabilization mode the last [initializeCamera] asked for.
  DivineVideoStabilizationMode? lastStabilizationMode;

  /// Whether the last [initializeCamera] asked for mirrored front output.
  bool? lastMirrorFrontCameraOutput;

  /// Whether the opened camera reports dual-camera support.
  bool dualCameraSupported = false;

  /// When set, [setDualCameraEnabled] throws.
  bool failDualCamera = false;

  /// The slow-motion frame rates the opened camera reports.
  List<int> slowMotionFrameRates = const [];

  /// When set, [setSlowMotionFrameRate] throws.
  bool failSlowMotion = false;

  /// Whether the opened camera can meter at a point.
  bool metersPoints = false;

  /// What [setFocusPoint] and [setExposurePoint] return.
  bool acceptsMeteringPoint = true;

  /// What [stopRecording] returns.
  VideoRecordingResult? stopResult;

  @override
  void Function(VideoRecordingResult? result)? onRecordingAutoStopped;

  @override
  void Function(RemoteRecordTrigger trigger)? onRemoteRecordTrigger;

  @override
  ValueChanged<bool>? onScreenFlashChanged;

  @override
  Future<CameraState> initializeCamera({
    DivineCameraLens lens = DivineCameraLens.back,
    DivineVideoQuality videoQuality = DivineVideoQuality.fhd,
    bool enableScreenFlash = true,
    bool mirrorFrontCameraOutput = true,
    bool enableAutoLensSwitch = false,
    bool preferUnprocessedAudio = false,
    DivineVideoStabilizationMode videoStabilizationMode =
        DivineVideoStabilizationMode.off,
  }) async {
    lastStabilizationMode = videoStabilizationMode;
    lastMirrorFrontCameraOutput = mirrorFrontCameraOutput;
    await opening?.future;
    // ignore: only_throw_errors, a test sets the error a platform raises
    if (shouldFail) throw failure;
    return CameraState(
      isInitialized: true,
      textureId: 1,
      hasFrontCamera: hasBothCameras,
      hasBackCamera: hasBothCameras,
      isExposurePointSupported: metersPoints,
      isDualCameraSupported: dualCameraSupported,
      slowMotionFrameRates: slowMotionFrameRates,
    );
  }

  @override
  Future<bool> setFocusPoint(Offset offset) async => acceptsMeteringPoint;

  @override
  Future<bool> setExposurePoint(Offset offset) async => acceptsMeteringPoint;

  @override
  Future<CameraState> setSlowMotionFrameRate(int? frameRate) async {
    if (failSlowMotion) throw StateError('session rebuild failed');
    return CameraState(
      isInitialized: true,
      textureId: 1,
      slowMotionFrameRates: slowMotionFrameRates,
      slowMotionFrameRate: frameRate,
    );
  }

  /// When set, changing the audio processing and the mirroring throw.
  bool failRecordingOutput = false;

  @override
  Future<bool> setPreferUnprocessedAudio({required bool enabled}) async {
    if (failRecordingOutput) throw StateError('audio session failed');
    return true;
  }

  @override
  Future<CameraState> setMirrorFrontCameraOutput({
    required bool enabled,
  }) async {
    if (failRecordingOutput) throw StateError('session rebuild failed');
    return const CameraState(isInitialized: true, textureId: 1);
  }

  @override
  Future<CameraState> setDualCameraEnabled({required bool enabled}) async {
    if (failDualCamera) throw StateError('session rebuild failed');
    return CameraState(
      isInitialized: true,
      textureId: 1,
      isDualCameraSupported: dualCameraSupported,
      secondaryCamera: enabled
          ? const SecondaryCameraState(lens: DivineCameraLens.front)
          : null,
    );
  }

  @override
  Future<bool> startRecording({
    Duration? maxDuration,
    bool useCache = true,
    String? outputDirectory,
  }) async => true;

  @override
  Future<VideoRecordingResult?> stopRecording() async => stopResult;

  @override
  Future<CameraState> switchCamera(DivineCameraLens lens) async {
    return CameraState(
      isInitialized: true,
      textureId: 1,
      lens: lens,
      hasFrontCamera: true,
      hasBackCamera: true,
    );
  }

  @override
  Future<void> disposeCamera() async {}

  @override
  Future<void> suspendAudioCapture() async {
    if (failAudioCapture) throw StateError('no audio session');
    audioCaptureCalls.add('suspend');
  }

  @override
  Future<void> resumeAudioCapture() async {
    if (failAudioCapture) throw StateError('no audio session');
    audioCaptureCalls.add('resume');
  }
}

void main() {
  group(CameraMobileService, () {
    final initialPlatform = DivineCameraPlatform.instance;
    late _FakeCameraPlatform platform;
    late List<bool?> rebuildRequests;
    late CameraMobileService service;

    setUp(() async {
      platform = _FakeCameraPlatform();
      DivineCameraPlatform.instance = platform;
      await DivineCamera.instance.dispose();
      rebuildRequests = [];
      service = CameraMobileService(
        onUpdateState: ({forceCameraRebuild}) {
          rebuildRequests.add(forceCameraRebuild);
        },
        onAutoStopped: (_) {},
      );
    });

    tearDown(() async {
      await service.dispose();
      await DivineCamera.instance.dispose();
      DivineCameraPlatform.instance = initialPlatform;
    });

    test('rethrows initialization failures after updating state', () async {
      await expectLater(service.initialize(), throwsStateError);

      expect(service.isInitialized, isFalse);
      expect(
        service.initializationError,
        CameraInitializationError.failed,
      );
      expect(rebuildRequests, [isTrue]);
    });

    // Leaving the recorder again right after coming back to it. The camera
    // starts to the end before it can be released, and what it reports then
    // must not be the last the recorder hears.
    test('reports a camera released while it was still starting', () async {
      final reports = <bool>[];
      late final CameraMobileService starting;
      starting = CameraMobileService(
        onUpdateState: ({forceCameraRebuild}) =>
            reports.add(starting.isInitialized),
        onAutoStopped: (_) {},
      );
      platform
        ..shouldFail = false
        ..opening = Completer<void>();
      final started = starting.initialize();
      await pumpEventQueue();

      final released = starting.dispose();
      platform.opening!.complete();
      await started;
      await released;

      expect(reports, equals([false, true, false]));
    });

    test('tells a Mac without an allowed camera from a failed one', () async {
      platform.failure = PlatformException(
        code: DivineCameraErrorCode.noAllowedCamera,
      );
      await expectLater(
        service.initialize(),
        throwsA(isA<PlatformException>()),
      );
      expect(
        service.initializationError,
        CameraInitializationError.noAllowedCamera,
      );

      platform.failure = PlatformException(code: 'INIT_ERROR');
      await expectLater(
        service.initialize(),
        throwsA(isA<PlatformException>()),
      );
      expect(
        service.initializationError,
        CameraInitializationError.failed,
      );
    });

    test('clears a previous failure when initialization is retried', () async {
      await expectLater(service.initialize(), throwsStateError);
      platform.shouldFail = false;

      await service.initialize();

      expect(service.isInitialized, isTrue);
      expect(service.initializationError, isNull);
      expect(rebuildRequests, [isTrue, isTrue]);
    });

    test('opens the camera with the requested stabilization mode', () async {
      platform.shouldFail = false;

      await service.initialize(
        videoStabilizationMode: DivineVideoStabilizationMode.standard,
      );

      expect(
        platform.lastStabilizationMode,
        DivineVideoStabilizationMode.standard,
      );
    });

    test(
      'opens the camera with the requested front camera mirroring',
      () async {
        platform.shouldFail = false;

        await service.initialize(mirrorFrontCameraOutput: true);

        expect(platform.lastMirrorFrontCameraOutput, isTrue);
      },
    );

    group('camera handoff', () {
      test('tells the recorder it took the camera from', () async {
        platform.shouldFail = false;
        await service.initialize();
        rebuildRequests.clear();
        final replacement = CameraMobileService(
          onUpdateState: ({forceCameraRebuild}) {},
          onAutoStopped: (_) {},
        );

        await replacement.initialize();

        // The displaced recorder learns it lost the camera, so it opens it
        // again when it comes back instead of showing a dead preview.
        expect(service.isInitialized, isFalse);
        expect(rebuildRequests, hasLength(1));
        await replacement.dispose();
      });

      test('outgoing disposal leaves the replacement running', () async {
        platform.shouldFail = false;
        await service.initialize();
        final replacement = CameraMobileService(
          onUpdateState: ({forceCameraRebuild}) {},
          onAutoStopped: (_) {},
        );
        await replacement.initialize();
        expect(DivineCamera.instance.isInitialized, isTrue);

        await service.dispose();

        expect(replacement.isInitialized, isTrue);
        expect(DivineCamera.instance.isInitialized, isTrue);
        await replacement.dispose();
      });

      test('replacement waits before outgoing teardown starts', () async {
        platform
          ..shouldFail = false
          ..stopResult = const VideoRecordingResult(
            filePath: '/clips/take.mp4',
          );
        await service.initialize();
        service.holdCaptureForRetention();
        expect(await DivineCamera.instance.startRecording(), isTrue);
        final replacement = CameraMobileService(
          onUpdateState: ({forceCameraRebuild}) {},
          onAutoStopped: (_) {},
        );
        final initialized = replacement.initialize();
        await pumpEventQueue();

        expect(service.isInitialized, isTrue);
        expect(replacement.isInitialized, isFalse);
        await service.finishCaptureTeardown(() async {
          final take = await service.stopRecording();
          expect(take?.file?.path, '/clips/take.mp4');
          service.releaseRetainedCapture();
          await pumpEventQueue();
          expect(replacement.isInitialized, isFalse);
          await service.dispose();
        });
        await initialized;

        expect(replacement.isInitialized, isTrue);
        await replacement.dispose();
      });

      test('finishing a take releases a replacement camera', () async {
        platform.shouldFail = false;
        await service.initialize();
        service.holdCaptureForRetention();
        final replacement = CameraMobileService(
          onUpdateState: ({forceCameraRebuild}) {},
          onAutoStopped: (_) {},
        );
        final initialized = replacement.initialize();
        await pumpEventQueue();
        expect(replacement.isInitialized, isFalse);

        service.releaseRetainedCapture();
        await initialized;

        expect(replacement.isInitialized, isTrue);
        await service.dispose();
        await replacement.dispose();
      });

      test('replacement waits for an outgoing take and disposal', () async {
        platform.shouldFail = false;
        await service.initialize();
        final settleTake = Completer<void>();
        final teardown = service.finishCaptureTeardown(() async {
          await settleTake.future;
          await service.dispose();
        });
        final replacement = CameraMobileService(
          onUpdateState: ({forceCameraRebuild}) {},
          onAutoStopped: (_) {},
        );
        final initialized = replacement.initialize();
        await pumpEventQueue();
        expect(replacement.isInitialized, isFalse);
        expect(service.isInitialized, isTrue);

        settleTake.complete();
        await teardown;
        await initialized;

        expect(service.isInitialized, isFalse);
        expect(replacement.isInitialized, isTrue);
        expect(DivineCamera.instance.isInitialized, isTrue);
        await replacement.dispose();
      });

      test('disposing a waiting route cancels its camera open', () async {
        platform.shouldFail = false;
        await service.initialize();
        final settleTake = Completer<void>();
        final teardown = service.finishCaptureTeardown(() async {
          await settleTake.future;
          await service.dispose();
        });
        final replacement = CameraMobileService(
          onUpdateState: ({forceCameraRebuild}) {},
          onAutoStopped: (_) {},
        );
        final initialized = replacement.initialize();
        await pumpEventQueue();
        expect(service.isInitialized, isTrue);

        try {
          await replacement.dispose();
          expect(DivineCamera.instance.isInitialized, isTrue);
        } finally {
          settleTake.complete();
        }
        await teardown;
        await initialized;

        expect(replacement.isInitialized, isFalse);
        expect(DivineCamera.instance.isInitialized, isFalse);
      });
    });

    group('audio capture suspension', () {
      test('forwards suspend and resume once initialized', () async {
        platform.shouldFail = false;
        await service.initialize();

        await service.suspendAudioCapture();
        await service.resumeAudioCapture();

        expect(platform.audioCaptureCalls, ['suspend', 'resume']);
      });

      test('does not reach the platform before initialize', () async {
        await service.suspendAudioCapture();
        await service.resumeAudioCapture();

        expect(platform.audioCaptureCalls, isEmpty);
      });

      test('swallows a platform failure so the countdown still runs', () async {
        // A failed suspend only keeps today's audio path; a failed resume
        // leaves the reopen to the record tap. Neither may abort the start.
        platform.shouldFail = false;
        await service.initialize();
        platform.failAudioCapture = true;

        await expectLater(service.suspendAudioCapture(), completes);
        await expectLater(service.resumeAudioCapture(), completes);
      });
    });

    group('switchCamera', () {
      setUp(() {
        platform.shouldFail = false;
      });

      test(
        'reports a failed switch without a rebuild on a single camera',
        () async {
          await service.initialize();
          rebuildRequests.clear();

          expect(await service.switchCamera(), isFalse);
          expect(rebuildRequests, isEmpty);
        },
      );

      test('rebuilds the camera after a successful switch', () async {
        platform.hasBothCameras = true;
        await service.initialize();
        rebuildRequests.clear();

        expect(await service.switchCamera(), isTrue);
        expect(rebuildRequests, [isTrue]);
      });
    });

    group('onAutoStopped', () {
      late List<EditorVideo?> autoStopped;

      setUp(() async {
        autoStopped = [];
        platform.shouldFail = false;
        service = CameraMobileService(
          onUpdateState: ({forceCameraRebuild}) {},
          onAutoStopped: autoStopped.add,
        );
        await service.initialize();
      });

      test('forwards a native stop that captured nothing as null', () {
        platform.onRecordingAutoStopped!(null);

        expect(autoStopped, [isNull]);
      });

      test('forwards a native stop with a video as that file', () {
        platform.onRecordingAutoStopped!(
          const VideoRecordingResult(filePath: '/clips/auto.mp4'),
        );

        expect(autoStopped, hasLength(1));
        expect(autoStopped.single?.file?.path, '/clips/auto.mp4');
      });
    });

    // The recorder shows the focus ring on success, so a tap the camera did
    // not take must not report one.
    group('metering point', () {
      const point = Offset(0.2, 0.4);

      setUp(() {
        platform
          ..shouldFail = false
          ..metersPoints = true;
      });

      test('reports a point the camera meters at', () async {
        await service.initialize();

        expect(await service.setFocusPoint(point), isTrue);
        expect(await service.setExposurePoint(point), isTrue);
      });

      test('reports a point the camera refused', () async {
        await service.initialize();
        platform.acceptsMeteringPoint = false;

        expect(await service.setFocusPoint(point), isFalse);
        expect(await service.setExposurePoint(point), isFalse);
      });

      test('reports a camera that cannot meter at a point', () async {
        platform.metersPoints = false;
        await service.initialize();

        expect(await service.setFocusPoint(point), isFalse);
        expect(await service.setExposurePoint(point), isFalse);
      });
    });

    group('dual camera', () {
      setUp(() {
        platform
          ..shouldFail = false
          ..dualCameraSupported = true;
      });

      test('reports no dual camera before initialize', () {
        expect(service.isDualCameraSupported, isFalse);
        expect(service.isDualCameraEnabled, isFalse);
        expect(service.secondaryCamera, isNull);
      });

      test('turns dual-camera capture on and rebuilds the preview', () async {
        await service.initialize();
        rebuildRequests.clear();

        expect(await service.setDualCameraEnabled(enabled: true), isTrue);

        expect(service.isDualCameraSupported, isTrue);
        expect(service.isDualCameraEnabled, isTrue);
        expect(service.secondaryCamera?.lens, DivineCameraLens.front);
        expect(rebuildRequests, [isTrue]);
      });

      test('refuses before initialize', () async {
        expect(await service.setDualCameraEnabled(enabled: true), isFalse);
      });

      test('reports a failed rebuild as not applied', () async {
        await service.initialize();
        platform.failDualCamera = true;
        rebuildRequests.clear();

        expect(await service.setDualCameraEnabled(enabled: true), isFalse);
        expect(rebuildRequests, [isTrue]);
      });
    });

    group('slow motion', () {
      setUp(() {
        platform
          ..shouldFail = false
          ..slowMotionFrameRates = const [60, 120];
      });

      test('reports no slow motion before initialize', () {
        expect(service.slowMotionFrameRates, isEmpty);
        expect(service.slowMotionFrameRate, isNull);
      });

      test('slows the camera and rebuilds the preview', () async {
        await service.initialize();
        rebuildRequests.clear();

        expect(await service.setSlowMotionFrameRate(120), isTrue);

        expect(service.slowMotionFrameRates, [60, 120]);
        expect(service.slowMotionFrameRate, 120);
        expect(rebuildRequests, [isTrue]);
      });

      test('refuses before initialize', () async {
        expect(await service.setSlowMotionFrameRate(60), isFalse);
      });

      test('reports a failed rebuild as not applied', () async {
        await service.initialize();
        platform.failSlowMotion = true;
        rebuildRequests.clear();

        expect(await service.setSlowMotionFrameRate(60), isFalse);
        expect(service.slowMotionFrameRate, isNull);
        expect(rebuildRequests, [isTrue]);
      });
    });

    group('recording output', () {
      setUp(() => platform.shouldFail = false);

      test('hands both choices to the open camera', () async {
        await service.initialize();

        expect(await service.setPreferUnprocessedAudio(enabled: true), isTrue);
        expect(await service.setMirrorFrontCameraOutput(enabled: true), isTrue);
        expect(DivineCamera.instance.mirrorFrontCameraOutput, isTrue);
      });

      test('holds the shutter back while the mirroring changes', () async {
        await service.initialize();

        final change = service.setMirrorFrontCameraOutput(enabled: true);
        expect(service.isSwitchingCamera, isTrue);
        await change;

        expect(service.isSwitchingCamera, isFalse);
      });

      test('refuses both before initialize', () async {
        expect(await service.setPreferUnprocessedAudio(enabled: true), isFalse);
        expect(
          await service.setMirrorFrontCameraOutput(enabled: true),
          isFalse,
        );
      });

      test('reports a failed change as not applied', () async {
        await service.initialize();
        platform.failRecordingOutput = true;

        expect(await service.setPreferUnprocessedAudio(enabled: true), isFalse);
        expect(
          await service.setMirrorFrontCameraOutput(enabled: true),
          isFalse,
        );
        expect(service.isSwitchingCamera, isFalse);
      });
    });

    group('takeSecondaryRecording', () {
      late Directory dir;

      setUp(() async {
        dir = await Directory.systemTemp.createTemp('second_camera_test');
        platform.shouldFail = false;
        await service.initialize();
      });

      tearDown(() async {
        if (dir.existsSync()) await dir.delete(recursive: true);
      });

      test('hands over the second file of a stopped take once', () async {
        const second = VideoRecordingResult(filePath: '/clips/second.mp4');
        platform.stopResult = const VideoRecordingResult(
          filePath: '/clips/main.mp4',
          secondary: second,
        );
        await DivineCamera.instance.startRecording();

        final video = await service.stopRecording();

        expect(video?.file?.path, '/clips/main.mp4');
        expect(service.takeSecondaryRecording(), equals(second));
        expect(service.takeSecondaryRecording(), isNull);
      });

      test('hands over the second file of an auto-stopped take', () {
        const second = VideoRecordingResult(filePath: '/clips/auto2.mp4');
        platform.onRecordingAutoStopped!(
          const VideoRecordingResult(
            filePath: '/clips/auto.mp4',
            secondary: second,
          ),
        );

        expect(service.takeSecondaryRecording(), equals(second));
      });

      test('deletes a second file nobody took before the next take', () {
        final stale = File('${dir.path}/stale.mp4')..writeAsStringSync('x');
        platform.onRecordingAutoStopped!(
          VideoRecordingResult(
            filePath: '/clips/a.mp4',
            secondary: VideoRecordingResult(filePath: stale.path),
          ),
        );
        platform.onRecordingAutoStopped!(
          const VideoRecordingResult(filePath: '/clips/b.mp4'),
        );

        expect(stale.existsSync(), isFalse);
        expect(service.takeSecondaryRecording(), isNull);
      });
    });

    group('remote record trigger', () {
      test('stays connected when the camera is opened again', () async {
        var presses = 0;
        platform.shouldFail = false;
        await service.initialize();
        service.setOnRemoteRecordTrigger((_) => presses++);

        // Leaving the recorder disposes the camera, which drops every native
        // callback; a volume key or Bluetooth shutter must still record after
        // the camera comes back.
        await service.dispose();
        await service.initialize();
        platform.onRemoteRecordTrigger!(RemoteRecordTrigger.volumeUp);

        expect(presses, 1);
      });
    });

    group('onScreenFlashChanged', () {
      test('forwards native screen flash changes', () async {
        final changes = <bool>[];
        platform.shouldFail = false;
        service = CameraMobileService(
          onUpdateState: ({forceCameraRebuild}) {},
          onAutoStopped: (_) {},
          onScreenFlashChanged: changes.add,
        );
        await service.initialize();

        platform.onScreenFlashChanged!(true);
        platform.onScreenFlashChanged!(false);

        expect(changes, [isTrue, isFalse]);
      });
    });
  });
}
