// ABOUTME: Tests slow motion in the recorder: the control's steps, what it
// ABOUTME: excludes, its restore after lens and mode changes, and take time.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_state.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/services/video_recorder/camera/camera_base_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import 'helpers/start_observing_recorder.dart';

class _MockCameraService extends Mock
    implements CameraService, DualCameraCapture, SlowMotionCapture {}

class _MockClipManager extends Mock implements ClipManagerNotifier {
  @override
  int get sessionGeneration => 0;

  @override
  bool isSessionCurrent(int expected) => expected == 0;
}

class _MockVideoEditor extends Mock implements VideoEditorNotifier {}

class _FakeWakelockPlatform extends WakelockPlusPlatformInterface {
  @override
  Future<void> toggle({required bool enable}) async {}

  @override
  Future<bool> get enabled async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('VideoRecorderBloc slow motion', () {
    late _MockCameraService camera;
    late _MockClipManager clipManager;
    late _MockVideoEditor videoEditor;
    late SharedPreferences prefs;
    late WakelockPlusPlatformInterface previousWakelock;
    late List<int> rates;
    late int? slowRate;
    late bool dualEnabled;
    late DivineCameraLens lens;

    setUpAll(() {
      registerFallbackValue(DivineVideoStabilizationMode.off);
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      camera = _MockCameraService();
      clipManager = _MockClipManager();
      videoEditor = _MockVideoEditor();
      previousWakelock = wakelockPlusPlatformInstance;
      wakelockPlusPlatformInstance = _FakeWakelockPlatform();
      rates = const [60, 120];
      slowRate = null;
      dualEnabled = false;
      lens = DivineCameraLens.back;
    });

    tearDown(() {
      wakelockPlusPlatformInstance = previousWakelock;
    });

    /// The camera a recorder opens on: the back camera records slow motion
    /// at 60 and 120 fps, and both cameras can run at once. Each group stubs
    /// it in its own setUp.
    void stubCamera() {
      when(() => camera.canRecord).thenReturn(true);
      when(() => camera.isInitialized).thenReturn(true);
      when(() => camera.currentLens).thenAnswer((_) => lens);
      when(() => camera.minZoomLevel).thenReturn(1);
      when(() => camera.maxZoomLevel).thenReturn(5);
      when(() => camera.cameraAspectRatio).thenReturn(9 / 16);
      when(() => camera.hasFlash).thenReturn(true);
      when(() => camera.canSwitchCamera).thenReturn(true);
      when(() => camera.textureId).thenReturn(1);
      when(
        () => camera.availableVideoStabilizationModes,
      ).thenReturn(const [DivineVideoStabilizationMode.off]);
      when(() => camera.isVideoStabilizationSupported).thenReturn(false);
      when(
        () => camera.pictureSettings,
      ).thenReturn(const CameraPictureSettings());
      when(
        () => camera.pictureCapabilities,
      ).thenReturn(const CameraPictureCapabilities());
      when(
        () => camera.videoStabilizationMode,
      ).thenReturn(DivineVideoStabilizationMode.off);
      when(
        () => camera.setVideoStabilizationMode(any()),
      ).thenAnswer((_) async => true);
      when(() => camera.isDualCameraSupported).thenReturn(true);
      when(() => camera.isDualCameraEnabled).thenAnswer((_) => dualEnabled);
      when(() => camera.secondaryCamera).thenReturn(null);
      when(
        () => camera.setDualCameraEnabled(enabled: any(named: 'enabled')),
      ).thenAnswer((invocation) async {
        dualEnabled = invocation.namedArguments[#enabled] as bool;
        return true;
      });
      when(() => camera.slowMotionFrameRates).thenAnswer((_) => rates);
      when(() => camera.slowMotionFrameRate).thenAnswer((_) => slowRate);
      when(() => camera.setSlowMotionFrameRate(any())).thenAnswer((
        invocation,
      ) async {
        slowRate = invocation.positionalArguments.first as int?;
        return true;
      });
      when(camera.dispose).thenAnswer((_) async {});
    }

    VideoRecorderBloc buildBloc({
      VideoRecorderMode mode = VideoRecorderMode.capture,
      VideoRecorderState recordingState = VideoRecorderState.idle,
      VideoEditorProviderState Function()? readVideoEditorState,
      ReactionRecordingOwner? reactionRecordingOwner,
      bool isDualCameraChosen = false,
      int? chosenSlowMotionFrameRate,
    }) =>
        VideoRecorderBloc(
          readClipManager: () => clipManager,
          readVideoEditor: () => videoEditor,
          readVideoEditorState:
              readVideoEditorState ?? VideoEditorProviderState.new,
          readSharedPreferences: () => prefs,
          cameraService: camera,
          reactionRecordingOwner: reactionRecordingOwner,
        )..emit(
          VideoRecorderBlocState(
            recorderMode: mode,
            recordingState: recordingState,
            isDualCameraChosen: isDualCameraChosen,
            chosenSlowMotionFrameRate: chosenSlowMotionFrameRate,
          ),
        );

    group(VideoRecorderSlowMotionFrameRateSelected, () {
      setUp(stubCamera);

      test('records at each rate chosen, then at normal speed', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(120));
        await pumpEventQueue();
        expect(bloc.state.slowMotionFrameRate, equals(120));
        expect(bloc.state.chosenSlowMotionFrameRate, equals(120));
        expect(bloc.state.slowMotionFactor, equals(4));
        expect(bloc.state.isCameraSettingsCustomized, isTrue);

        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60));
        await pumpEventQueue();
        expect(bloc.state.slowMotionFrameRate, equals(60));
        expect(bloc.state.slowMotionFactor, equals(2));

        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(null));
        await pumpEventQueue();
        expect(bloc.state.slowMotionFrameRate, isNull);
        expect(bloc.state.chosenSlowMotionFrameRate, isNull);
        expect(bloc.state.slowMotionFactor, equals(1));
        expect(bloc.state.isSwitchingCamera, isFalse);
        verifyInOrder([
          () => camera.setSlowMotionFrameRate(120),
          () => camera.setSlowMotionFrameRate(60),
          () => camera.setSlowMotionFrameRate(null),
        ]);
      });

      test('applies the last choice made while the camera rebuilds', () async {
        final rebuild = Completer<void>();
        when(() => camera.setSlowMotionFrameRate(any())).thenAnswer((
          invocation,
        ) async {
          await rebuild.future;
          slowRate = invocation.positionalArguments.first as int?;
          return true;
        });
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60));
        await pumpEventQueue();
        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(120));
        await pumpEventQueue();
        rebuild.complete();
        await pumpEventQueue();

        verifyInOrder([
          () => camera.setSlowMotionFrameRate(60),
          () => camera.setSlowMotionFrameRate(120),
        ]);
        expect(bloc.state.slowMotionFrameRate, equals(120));
      });

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'turns dual-camera capture off before slowing the camera',
        setUp: () => dualEnabled = true,
        build: () => buildBloc(isDualCameraChosen: true),
        act: (bloc) =>
            bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60)),
        verify: (bloc) {
          verifyInOrder([
            () => camera.setDualCameraEnabled(enabled: false),
            () => camera.setSlowMotionFrameRate(60),
          ]);
          expect(bloc.state.isDualCameraChosen, isFalse);
          expect(bloc.state.isDualCameraEnabled, isFalse);
          expect(bloc.state.slowMotionFrameRate, equals(60));
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'refuses a rate the camera cannot record',
        setUp: () => rates = const [60],
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoRecorderSlowMotionFrameRateSelected(120)),
        verify: (bloc) {
          verifyNever(() => camera.setSlowMotionFrameRate(any()));
          expect(bloc.state.chosenSlowMotionFrameRate, isNull);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'refuses while audio is added',
        build: () => buildBloc(
          readVideoEditorState: () => VideoEditorProviderState(
            selectedSound: AudioEvent.fromBundledSound(
              VineSound(
                id: 'boom',
                title: 'Vine Boom',
                assetPath: 'assets/sounds/vine-boom.mp3',
                duration: const Duration(seconds: 1),
              ),
            ),
          ),
        ),
        act: (bloc) =>
            bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60)),
        verify: (bloc) {
          verifyNever(() => camera.setSlowMotionFrameRate(any()));
          expect(bloc.state.chosenSlowMotionFrameRate, isNull);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'does nothing in a mode without slow motion',
        build: () => buildBloc(mode: VideoRecorderMode.stopMotion),
        act: (bloc) =>
            bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60)),
        verify: (_) {
          verifyNever(() => camera.setSlowMotionFrameRate(any()));
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'refuses while a take is recording',
        build: () => buildBloc(recordingState: VideoRecorderState.recording),
        act: (bloc) =>
            bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60)),
        verify: (_) {
          verifyNever(() => camera.setSlowMotionFrameRate(any()));
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps normal speed for a part of a Together room',
        build: () {
          final bloc = buildBloc();
          return bloc..emit(bloc.state.copyWith(isCollabPart: true));
        },
        act: (bloc) =>
            bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60)),
        verify: (bloc) {
          verifyNever(() => camera.setSlowMotionFrameRate(any()));
          expect(bloc.state.chosenSlowMotionFrameRate, isNull);
        },
      );

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'keeps normal speed for a Library reaction',
        build: () => buildBloc(
          reactionRecordingOwner: (
            clipManager: clipManager,
            isCurrent: () => true,
            retain: (_) async {},
          ),
        ),
        act: (bloc) =>
            bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60)),
        verify: (bloc) {
          verifyNever(() => camera.setSlowMotionFrameRate(any()));
          expect(bloc.state.supportsSlowMotion, isFalse);
        },
      );

      test('shows normal speed again when the camera refuses a rate', () async {
        when(
          () => camera.setSlowMotionFrameRate(any()),
        ).thenAnswer((_) async => false);
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(120));
        await pumpEventQueue();

        verify(() => camera.setSlowMotionFrameRate(120)).called(1);
        expect(bloc.state.slowMotionFrameRates, contains(120));
        expect(bloc.state.slowMotionFrameRate, isNull);
        expect(bloc.state.chosenSlowMotionFrameRate, isNull);
      });

      test('keeps the rate in effect when a change is refused', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60));
        await pumpEventQueue();
        expect(bloc.state.chosenSlowMotionFrameRate, equals(60));
        when(
          () => camera.setSlowMotionFrameRate(any()),
        ).thenAnswer((_) async => false);

        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(120));
        await pumpEventQueue();

        verify(() => camera.setSlowMotionFrameRate(120)).called(1);
        expect(bloc.state.slowMotionFrameRate, equals(60));
        expect(bloc.state.chosenSlowMotionFrameRate, equals(60));
      });

      test('keeps the speed in effect when normal speed is refused', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60));
        await pumpEventQueue();
        expect(bloc.state.slowMotionFrameRate, equals(60));
        when(
          () => camera.setSlowMotionFrameRate(any()),
        ).thenAnswer((_) async => false);

        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(null));
        await pumpEventQueue();

        verify(() => camera.setSlowMotionFrameRate(null)).called(1);
        expect(bloc.state.slowMotionFrameRate, equals(60));
        expect(bloc.state.chosenSlowMotionFrameRate, equals(60));
      });

      test('applies a choice made while a refused rate was pending', () async {
        final rebuild = Completer<void>();
        when(() => camera.setSlowMotionFrameRate(any())).thenAnswer((
          invocation,
        ) async {
          final rate = invocation.positionalArguments.first as int?;
          if (rate == 60) {
            await rebuild.future;
            return false;
          }
          slowRate = rate;
          return true;
        });
        final bloc = buildBloc();
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60));
        await pumpEventQueue();
        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(120));
        await pumpEventQueue();
        rebuild.complete();
        await pumpEventQueue();

        verifyInOrder([
          () => camera.setSlowMotionFrameRate(60),
          () => camera.setSlowMotionFrameRate(120),
        ]);
        expect(bloc.state.slowMotionFrameRate, equals(120));
        expect(bloc.state.chosenSlowMotionFrameRate, equals(120));
      });
    });

    group(VideoRecorderCameraSettingsReset, () {
      setUp(stubCamera);

      test('returns to normal speed', () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60));
        await pumpEventQueue();

        bloc.add(const VideoRecorderCameraSettingsReset());
        await pumpEventQueue();

        verify(() => camera.setSlowMotionFrameRate(null)).called(1);
        expect(bloc.state.slowMotionFrameRate, isNull);
        expect(bloc.state.chosenSlowMotionFrameRate, isNull);
      });
    });

    group(VideoRecorderDualCameraToggled, () {
      setUp(stubCamera);

      blocTest<VideoRecorderBloc, VideoRecorderBlocState>(
        'ends slow motion before both cameras run',
        setUp: () => slowRate = 60,
        build: () => buildBloc(chosenSlowMotionFrameRate: 60),
        act: (bloc) => bloc.add(const VideoRecorderDualCameraToggled()),
        verify: (bloc) {
          verifyInOrder([
            () => camera.setSlowMotionFrameRate(null),
            () => camera.setDualCameraEnabled(enabled: true),
          ]);
          expect(bloc.state.chosenSlowMotionFrameRate, isNull);
          expect(bloc.state.slowMotionFrameRate, isNull);
          expect(bloc.state.isDualCameraEnabled, isTrue);
        },
      );
    });

    group(VideoRecorderRecorderModeSet, () {
      setUp(() {
        stubCamera();
        when(
          () => clipManager.clearAll(
            keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => videoEditor.resetForRecorderMode(
            keepAutosavedDraft: any(named: 'keepAutosavedDraft'),
          ),
        ).thenAnswer((_) async {});
      });

      test(
        'turns slow motion off in stop motion and back on in capture',
        () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderSlowMotionFrameRateSelected(60));
          await pumpEventQueue();

          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.stopMotion),
          );
          await pumpEventQueue();
          expect(bloc.state.slowMotionFrameRate, isNull);
          expect(bloc.state.supportsSlowMotion, isFalse);

          bloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
          );
          await pumpEventQueue();

          verifyInOrder([
            () => camera.setSlowMotionFrameRate(60),
            () => camera.setSlowMotionFrameRate(null),
            () => camera.setSlowMotionFrameRate(60),
          ]);
          expect(bloc.state.slowMotionFrameRate, equals(60));
        },
      );
    });

    group(VideoRecorderCameraSwitched, () {
      setUp(() {
        stubCamera();
        // The front camera here records no slow motion, and opening it
        // drops the request the way the native camera does.
        when(camera.switchCamera).thenAnswer((_) async {
          lens = lens == DivineCameraLens.back
              ? DivineCameraLens.front
              : DivineCameraLens.back;
          rates = lens == DivineCameraLens.back ? const [60, 120] : const [];
          if (!rates.contains(slowRate)) slowRate = null;
          return true;
        });
      });

      test(
        'records at normal speed on a camera without slow motion and brings '
        'the chosen speed back on one with it',
        () async {
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderSlowMotionFrameRateSelected(120));
          await pumpEventQueue();
          expect(bloc.state.slowMotionFrameRate, equals(120));

          bloc.add(const VideoRecorderCameraSwitched());
          await pumpEventQueue();
          expect(bloc.state.slowMotionFrameRate, isNull);
          expect(bloc.state.supportsSlowMotion, isFalse);
          expect(bloc.state.chosenSlowMotionFrameRate, equals(120));

          bloc.add(const VideoRecorderCameraSwitched());
          await pumpEventQueue();
          expect(bloc.state.slowMotionFrameRate, equals(120));
          expect(bloc.state.isSwitchingCamera, isFalse);
        },
      );
    });

    group(VideoRecorderRecordingStartRequested, () {
      late Completer<void> takeStarted;

      setUp(() {
        stubCamera();
        takeStarted = Completer<void>();
        when(
          () => clipManager.remainingDuration,
        ).thenReturn(const Duration(seconds: 6));
        when(
          () => camera.startRecording(maxDuration: any(named: 'maxDuration')),
        ).thenAnswer((_) async => true);
        when(
          () => clipManager.startRecording(timeScale: any(named: 'timeScale')),
        ).thenAnswer((_) => takeStarted.complete());
      });

      test('counts a slow-motion take in the time it will play', () async {
        slowRate = 120;
        final bloc = StartObservingRecorder(
          readClipManager: () => clipManager,
          readVideoEditor: () => videoEditor,
          readVideoEditorState: VideoEditorProviderState.new,
          readSharedPreferences: () => prefs,
          cameraService: camera,
        );
        addTearDown(bloc.close);
        bloc
          ..emit(bloc.state.copyWith(slowMotionFrameRate: 120))
          ..add(const VideoRecorderRecordingStartRequested());
        await takeStarted.future;

        verify(() => clipManager.startRecording(timeScale: 4)).called(1);
      });
    });
  });
}
