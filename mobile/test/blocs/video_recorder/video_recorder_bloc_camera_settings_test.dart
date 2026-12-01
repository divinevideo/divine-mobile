// ABOUTME: Tests the recorder's camera settings page state: opening and
// ABOUTME: closing it, applying picture settings and the locks a tap releases.

import 'package:divine_camera/divine_camera.dart'
    show
        CameraPictureCapabilities,
        CameraPictureSettings,
        DivineCameraLens,
        DivineVideoStabilizationMode,
        DivineWhiteBalanceMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_recorder/video_recorder_state.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/services/video_recorder/camera/camera_base_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockCameraService extends Mock implements CameraService {}

class _MockClipManager extends Mock implements ClipManagerNotifier {}

class _MockVideoEditor extends Mock implements VideoEditorNotifier {}

class _MockSharedPreferences extends Mock implements SharedPreferences {}

const _capabilities = CameraPictureCapabilities(
  minExposureOffset: -2,
  maxExposureOffset: 2,
  exposureOffsetStep: 0.5,
  isExposureLockSupported: true,
  isFocusLockSupported: true,
  isWhiteBalanceLockSupported: true,
  availableWhiteBalanceModes: [
    DivineWhiteBalanceMode.auto,
    DivineWhiteBalanceMode.daylight,
  ],
);

const _locked = CameraPictureSettings(
  exposureOffset: 1,
  isExposureLocked: true,
  isFocusLocked: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(const CameraPictureSettings());
    registerFallbackValue(Offset.zero);
  });

  group('VideoRecorderBloc camera settings', () {
    late _MockCameraService camera;

    setUp(() {
      camera = _MockCameraService();
      when(() => camera.dispose()).thenAnswer((_) async {});
    });

    VideoRecorderBloc buildBloc(VideoRecorderBlocState state) =>
        VideoRecorderBloc(
          readClipManager: _MockClipManager.new,
          readVideoEditor: _MockVideoEditor.new,
          readVideoEditorState: VideoEditorProviderState.new,
          readSharedPreferences: _MockSharedPreferences.new,
          cameraService: camera,
        )..emit(state);

    group(VideoRecorderCameraSettingsOpened, () {
      void stubRefresh(CameraPictureCapabilities capabilities) {
        when(() => camera.refreshPictureSettings()).thenAnswer((_) async {});
        when(() => camera.pictureSettings).thenReturn(_locked);
        when(() => camera.pictureCapabilities).thenReturn(capabilities);
      }

      test('opens the page when the camera supports a setting', () async {
        stubRefresh(_capabilities);
        final bloc = buildBloc(
          const VideoRecorderBlocState(pictureCapabilities: _capabilities),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsOpened());
        await pumpEventQueue();

        expect(bloc.state.isCameraSettingsOpen, isTrue);
      });

      test('reads what the camera in use supports again', () async {
        // A zoom changed the lens to one without focus or white balance.
        const ultraWide = CameraPictureCapabilities(
          minExposureOffset: -2,
          maxExposureOffset: 2,
          exposureOffsetStep: 0.5,
        );
        stubRefresh(ultraWide);
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            pictureSettings: _locked,
            pictureCapabilities: _capabilities,
          ),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsOpened());
        await pumpEventQueue();

        verify(() => camera.refreshPictureSettings()).called(1);
        expect(bloc.state.pictureCapabilities, ultraWide);
        expect(bloc.state.isCameraSettingsOpen, isTrue);
      });

      test('stays closed when the camera supports no setting', () async {
        final bloc = buildBloc(const VideoRecorderBlocState());
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsOpened());
        await pumpEventQueue();

        expect(bloc.state.isCameraSettingsOpen, isFalse);
      });

      test('stays closed while a take records', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            pictureCapabilities: _capabilities,
            recordingState: VideoRecorderState.recording,
          ),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsOpened());
        await pumpEventQueue();

        expect(bloc.state.isCameraSettingsOpen, isFalse);
      });
    });

    group(VideoRecorderCameraSettingsClosed, () {
      test('closes the page', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            pictureCapabilities: _capabilities,
            isCameraSettingsOpen: true,
          ),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsClosed());
        await pumpEventQueue();

        expect(bloc.state.isCameraSettingsOpen, isFalse);
      });
    });

    group(VideoRecorderPictureSettingsChanged, () {
      test('shows the request, then what the camera accepted', () async {
        const requested = CameraPictureSettings(exposureOffset: 0.7);
        const applied = CameraPictureSettings(exposureOffset: 0.5);
        when(
          () => camera.setPictureSettings(requested),
        ).thenAnswer((_) async => true);
        when(() => camera.pictureSettings).thenReturn(applied);
        when(() => camera.pictureCapabilities).thenReturn(_capabilities);
        final bloc = buildBloc(
          const VideoRecorderBlocState(pictureCapabilities: _capabilities),
        );
        addTearDown(bloc.close);
        final shown = <CameraPictureSettings>[];
        final subscription = bloc.stream.listen(
          (state) => shown.add(state.pictureSettings),
        );
        addTearDown(subscription.cancel);

        bloc.add(const VideoRecorderPictureSettingsChanged(requested));
        await pumpEventQueue();

        expect(shown, [requested, applied]);
      });

      test('falls back to the camera values when nothing applied', () async {
        when(
          () => camera.setPictureSettings(any()),
        ).thenAnswer((_) async => false);
        when(
          () => camera.pictureSettings,
        ).thenReturn(const CameraPictureSettings());
        when(() => camera.pictureCapabilities).thenReturn(_capabilities);
        final bloc = buildBloc(
          const VideoRecorderBlocState(pictureCapabilities: _capabilities),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderPictureSettingsChanged(_locked));
        await pumpEventQueue();

        expect(bloc.state.pictureSettings, const CameraPictureSettings());
      });

      test('leaves the camera alone for unchanged settings', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(pictureSettings: _locked),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderPictureSettingsChanged(_locked));
        await pumpEventQueue();

        verifyNever(() => camera.setPictureSettings(any()));
      });
    });

    group(VideoRecorderFocusPointSet, () {
      test('shows the locks the tap released', () async {
        const released = CameraPictureSettings(exposureOffset: 1);
        when(() => camera.setFocusPoint(any())).thenAnswer((_) async => true);
        when(() => camera.pictureSettings).thenReturn(released);
        final bloc = buildBloc(
          const VideoRecorderBlocState(pictureSettings: _locked),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderFocusPointSet(Offset(0.5, 0.5)));
        await pumpEventQueue();

        expect(bloc.state.pictureSettings, released);
      });
    });

    group(VideoRecorderExposurePointSet, () {
      test('shows the exposure lock the tap released', () async {
        final released = _locked.copyWith(isExposureLocked: false);
        when(
          () => camera.setExposurePoint(any()),
        ).thenAnswer((_) async => true);
        when(() => camera.pictureSettings).thenReturn(released);
        final bloc = buildBloc(
          const VideoRecorderBlocState(pictureSettings: _locked),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderExposurePointSet(Offset(0.5, 0.5)));
        await pumpEventQueue();

        expect(bloc.state.pictureSettings, released);
      });
    });

    group('camera re-sync', () {
      test('shows the values the camera reports after a flip', () async {
        late void Function({bool? forceCameraRebuild}) reportCameraUpdate;
        when(() => camera.canRecord).thenReturn(true);
        when(() => camera.isInitialized).thenReturn(true);
        when(() => camera.isSwitchingCamera).thenReturn(false);
        when(() => camera.currentLens).thenReturn(DivineCameraLens.front);
        when(() => camera.minZoomLevel).thenReturn(1);
        when(() => camera.maxZoomLevel).thenReturn(1);
        when(() => camera.cameraAspectRatio).thenReturn(9 / 16);
        when(() => camera.hasFlash).thenReturn(false);
        when(() => camera.canSwitchCamera).thenReturn(true);
        when(() => camera.textureId).thenReturn(1);
        when(() => camera.initializationError).thenReturn(null);
        when(
          () => camera.videoStabilizationMode,
        ).thenReturn(DivineVideoStabilizationMode.off);
        when(
          () => camera.availableVideoStabilizationModes,
        ).thenReturn(const [DivineVideoStabilizationMode.off]);
        when(() => camera.isVideoStabilizationSupported).thenReturn(false);
        when(
          () => camera.pictureSettings,
        ).thenReturn(const CameraPictureSettings());
        when(() => camera.pictureCapabilities).thenReturn(_capabilities);
        final bloc =
            VideoRecorderBloc(
              readClipManager: _MockClipManager.new,
              readVideoEditor: _MockVideoEditor.new,
              readVideoEditorState: VideoEditorProviderState.new,
              readSharedPreferences: _MockSharedPreferences.new,
              cameraServiceFactory:
                  ({
                    required onUpdateState,
                    required onAutoStopped,
                    onScreenFlashChanged,
                  }) {
                    reportCameraUpdate = onUpdateState;
                    return camera;
                  },
            )..emit(
              const VideoRecorderBlocState(
                pictureSettings: _locked,
                pictureCapabilities: _capabilities,
                isCameraSettingsOpen: true,
              ),
            );
        addTearDown(bloc.close);

        reportCameraUpdate(forceCameraRebuild: true);
        await pumpEventQueue();

        expect(bloc.state.pictureSettings, const CameraPictureSettings());
        expect(bloc.state.isCameraSettingsOpen, isTrue);
      });
    });
  });
}
