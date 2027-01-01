// ABOUTME: Tests what the recorder reports about a camera start, with the real
// ABOUTME: CameraMobileService, whose own updates race the start's result.

import 'dart:async';

import 'package:divine_camera/divine_camera.dart';
import 'package:divine_camera/divine_camera_platform_interface.dart';
import 'package:flutter/foundation.dart' show ValueChanged;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_recorder/camera_initialization_error.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/services/video_recorder/camera/camera_mobile_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockClipManager extends Mock implements ClipManagerNotifier {}

class _MockVideoEditor extends Mock implements VideoEditorNotifier {}

class _MockSharedPreferences extends Mock implements SharedPreferences {}

class _FakeCameraPlatform extends DivineCameraPlatform {
  /// What [initializeCamera] throws, or `null` for a camera that opens.
  Object? failure;

  /// When set, [initializeCamera] waits for it, as for a slow camera.
  Completer<void>? opening;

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
    await opening?.future;
    // ignore: only_throw_errors, a test sets the error a platform raises
    if (failure case final failure?) throw failure;
    return const CameraState(isInitialized: true, textureId: 1);
  }

  @override
  Future<void> disposeCamera() async {}

  @override
  Future<bool> setRemoteRecordControlEnabled({required bool enabled}) async =>
      true;

  @override
  Future<bool> setVolumeKeysEnabled({required bool enabled}) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('VideoRecorderBloc camera start', () {
    final initialPlatform = DivineCameraPlatform.instance;
    late _FakeCameraPlatform platform;
    late _MockClipManager clipManager;
    late _MockSharedPreferences prefs;

    setUp(() async {
      platform = _FakeCameraPlatform();
      DivineCameraPlatform.instance = platform;
      await DivineCamera.instance.dispose();

      clipManager = _MockClipManager();
      when(() => clipManager.clips).thenReturn(const []);
      prefs = _MockSharedPreferences();
      when(() => prefs.getBool(any())).thenReturn(null);
      when(() => prefs.getString(any())).thenReturn(null);
      when(() => prefs.setString(any(), any())).thenAnswer((_) async => true);
    });

    tearDown(() async {
      await DivineCamera.instance.dispose();
      DivineCameraPlatform.instance = initialPlatform;
    });

    VideoRecorderBloc buildBloc() {
      final bloc = VideoRecorderBloc(
        readClipManager: () => clipManager,
        readVideoEditor: _MockVideoEditor.new,
        readVideoEditorState: VideoEditorProviderState.new,
        readSharedPreferences: () => prefs,
        cameraServiceFactory:
            ({
              required onUpdateState,
              required onAutoStopped,
              onScreenFlashChanged,
            }) => CameraMobileService(
              onUpdateState: onUpdateState,
              onAutoStopped: onAutoStopped,
              onScreenFlashChanged: onScreenFlashChanged,
            ),
      );
      addTearDown(bloc.close);
      return bloc;
    }

    for (final (code, error) in [
      ('INIT_ERROR', CameraInitializationError.failed),
      (
        DivineCameraErrorCode.noAllowedCamera,
        CameraInitializationError.noAllowedCamera,
      ),
    ]) {
      test(
        'keeps saying why the camera did not start: ${error.name}',
        () async {
          platform.failure = PlatformException(code: code);
          final bloc = buildBloc()
            ..add(const VideoRecorderInitializeRequested());
          await pumpEventQueue();

          expect(bloc.state.isCameraInitialized, isFalse);
          expect(bloc.state.initializationError, error);
        },
      );
    }

    test('drops the message when the next start begins', () async {
      platform.failure = PlatformException(code: 'INIT_ERROR');
      final bloc = buildBloc()..add(const VideoRecorderInitializeRequested());
      await pumpEventQueue();
      expect(bloc.state.initializationError, isNotNull);

      platform
        ..failure = null
        ..opening = Completer<void>();
      bloc.add(const VideoRecorderInitializeRequested());
      await pumpEventQueue();
      expect(bloc.state.isCameraInitialized, isFalse);
      expect(bloc.state.initializationError, isNull);

      platform.opening!.complete();
      await pumpEventQueue();
      expect(bloc.state.isCameraInitialized, isTrue);
      expect(bloc.state.initializationError, isNull);
    });

    test(
      'a start given up by leaving the recorder is not a failed one',
      () async {
        platform.opening = Completer<void>();
        final bloc = buildBloc();
        final errors = <CameraInitializationError?>[];
        final states = bloc.stream.listen(
          (state) => errors.add(state.initializationError),
        );
        addTearDown(states.cancel);

        bloc.add(const VideoRecorderInitializeRequested());
        await pumpEventQueue();
        final released = Completer<void>();
        bloc
          ..add(const VideoRecorderRecordingLockedForNavigation())
          ..add(VideoRecorderCameraPausedForNavigation(completion: released));
        await pumpEventQueue();
        platform.opening!.complete();
        await released.future;
        await pumpEventQueue();

        expect(bloc.state.recordingLockedForNavigation, isTrue);
        expect(bloc.state.isCameraInitialized, isFalse);
        expect(errors, everyElement(isNull));
      },
    );
  });
}
