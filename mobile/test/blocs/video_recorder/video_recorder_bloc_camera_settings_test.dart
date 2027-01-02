// ABOUTME: Tests the recorder's camera settings page state: opening and
// ABOUTME: closing it, picture settings, the look and the locks a tap releases.

import 'dart:async';

import 'package:divine_camera/divine_camera.dart'
    show
        CameraAudioInput,
        CameraPictureCapabilities,
        CameraPictureSettings,
        DeviceGravity,
        DivineAudioInputType,
        DivineCameraLens,
        DivineVideoStabilizationMode,
        DivineWhiteBalanceMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_recorder/camera_grid_style.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_state.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/services/video_recorder/camera/camera_base_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockCameraService extends Mock implements CameraService {}

class _MockLevelCameraService extends Mock
    implements CameraService, CameraLevelSensor {}

class _MockLowLightCameraService extends Mock
    implements CameraService, LowLightBoostControl {}

class _MockMicrophoneCameraService extends Mock
    implements CameraService, AudioInputSelection {}

const _builtIn = CameraAudioInput(
  id: 'builtIn',
  name: '',
  type: DivineAudioInputType.builtIn,
);

const _usb = CameraAudioInput(
  id: 'usb',
  name: 'Wireless GO',
  type: DivineAudioInputType.usb,
);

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
    late _MockSharedPreferences prefs;

    setUp(() {
      camera = _MockCameraService();
      prefs = _MockSharedPreferences();
      when(() => camera.dispose()).thenAnswer((_) async {});
      when(() => prefs.setBool(any(), any())).thenAnswer((_) async => true);
      when(() => prefs.setString(any(), any())).thenAnswer((_) async => true);
    });

    VideoRecorderBloc buildBloc(
      VideoRecorderBlocState state, {
      CameraService? cameraService,
    }) => VideoRecorderBloc(
      readClipManager: _MockClipManager.new,
      readVideoEditor: _MockVideoEditor.new,
      readVideoEditorState: VideoEditorProviderState.new,
      readSharedPreferences: () => prefs,
      cameraService: cameraService ?? camera,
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

      test('opens the page when only the level is supported', () async {
        stubRefresh(const CameraPictureCapabilities());
        final bloc = buildBloc(
          const VideoRecorderBlocState(isLevelSupported: true),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsOpened());
        await pumpEventQueue();

        expect(bloc.state.isCameraSettingsOpen, isTrue);
      });

      test('opens for the look alone where an editor follows', () async {
        stubRefresh(const CameraPictureCapabilities());
        final bloc = buildBloc(const VideoRecorderBlocState());
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsOpened());
        await pumpEventQueue();

        expect(bloc.state.isCameraSettingsOpen, isTrue);
      });

      test('stays closed when the camera supports no setting', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
          ),
        );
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

      test('ends the focus highlight', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            pictureCapabilities: _capabilities,
            isCameraSettingsOpen: true,
            isFocusPeaking: true,
          ),
        );
        addTearDown(bloc.close);
        expect(bloc.state.isFocusPeakingVisible, isTrue);

        bloc.add(const VideoRecorderCameraSettingsClosed());
        await pumpEventQueue();

        expect(bloc.state.isFocusPeaking, isFalse);
      });
    });

    group(VideoRecorderFocusPeakingChanged, () {
      test(
        'highlights the sharp edges while the focus slider is held',
        () async {
          final bloc = buildBloc(
            const VideoRecorderBlocState(
              pictureCapabilities: _capabilities,
              isCameraSettingsOpen: true,
            ),
          );
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderFocusPeakingChanged(isVisible: true));
          await pumpEventQueue();

          expect(bloc.state.isFocusPeakingVisible, isTrue);

          bloc.add(const VideoRecorderFocusPeakingChanged(isVisible: false));
          await pumpEventQueue();

          expect(bloc.state.isFocusPeakingVisible, isFalse);
        },
      );

      test('a take that closes the page mid-drag hides the highlight, and '
          'opening the page again ends it', () async {
        when(() => camera.refreshPictureSettings()).thenAnswer((_) async {});
        when(
          () => camera.pictureSettings,
        ).thenReturn(const CameraPictureSettings());
        when(() => camera.pictureCapabilities).thenReturn(_capabilities);
        // A take closed the page without the slider's release.
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            pictureCapabilities: _capabilities,
            isFocusPeaking: true,
          ),
        );
        addTearDown(bloc.close);
        expect(bloc.state.isFocusPeakingVisible, isFalse);

        bloc.add(const VideoRecorderCameraSettingsOpened());
        await pumpEventQueue();

        expect(bloc.state.isCameraSettingsOpen, isTrue);
        expect(bloc.state.isFocusPeakingVisible, isFalse);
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

    group(VideoRecorderLevelChanged, () {
      test('turns the level on and remembers it', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(isLevelSupported: true),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderLevelChanged(enabled: true));
        await pumpEventQueue();

        expect(bloc.state.showLevel, isTrue);
        expect(bloc.state.isLevelVisible, isTrue);
        verify(
          () => prefs.setBool(VideoRecorderBloc.levelEnabledPrefsKey, true),
        ).called(1);
      });
    });

    group('filter settings during a take', () {
      const look = CaptureLook(filter: 'Clarendon', contrast: 0.1);
      const initial = VideoRecorderBlocState(
        showFilters: true,
        captureLook: look,
      );

      test(
        'reset sends the low-light change before a take can start',
        () async {
          final saved = Completer<bool>();
          final lowLightCamera = _MockLowLightCameraService();
          when(lowLightCamera.dispose).thenAnswer((_) async {});
          when(() => lowLightCamera.pictureCapabilities)
              .thenReturn(_capabilities);
          when(
            () => prefs.setBool(VideoRecorderBloc.lowLightBoostPrefsKey, false),
          ).thenAnswer((_) => saved.future);
          final bloc = buildBloc(
            initial.copyWith(isLowLightBoostEnabled: true),
            cameraService: lowLightCamera,
          );
          addTearDown(bloc.close);
          final recordingWhenApplied = <bool>[];
          when(() => lowLightCamera.setLowLightBoostEnabled(enabled: false))
              .thenAnswer((_) async {
                recordingWhenApplied.add(bloc.state.isRecording);
                return true;
              });

          bloc.add(const VideoRecorderCameraSettingsReset());
          await pumpEventQueue();
          expect(bloc.state.isLowLightBoostEnabled, isFalse);
          bloc.emit(
            bloc.state.copyWith(recordingState: VideoRecorderState.recording),
          );
          saved.complete(true);
          await pumpEventQueue();

          expect(recordingWhenApplied, [false]);
          expect(bloc.state.activeCaptureLook, look);
        },
      );

      for (final event in const [
        VideoRecorderShowFiltersChanged(enabled: false),
        VideoRecorderCameraSettingsReset(),
      ]) {
        for (final state in [
          initial.copyWith(recordingState: VideoRecorderState.recording),
          initial.copyWith(isStoppingRecording: true),
        ]) {
          test(
            'ignores ${event.runtimeType} while ${state.isRecording ? "recording" : "stopping"}',
            () async {
              final bloc = buildBloc(state);
              addTearDown(bloc.close);

              bloc.add(event);
              await pumpEventQueue();

              expect(bloc.state.activeCaptureLook, look);
              expect(bloc.state.showFilters, isTrue);
              verifyNever(
                () => prefs.setBool(
                  VideoRecorderBloc.filtersEnabledPrefsKey,
                  any(),
                ),
              );
            },
          );
        }
      }

      test(
        'a take starting while reset saves filters keeps its picture settings',
        () async {
          final saved = Completer<bool>();
          when(
            () =>
                prefs.setBool(VideoRecorderBloc.filtersEnabledPrefsKey, false),
          ).thenAnswer((_) => saved.future);
          when(() => camera.setPictureSettings(any()))
              .thenAnswer((_) async => true);
          when(() => camera.pictureSettings)
              .thenReturn(const CameraPictureSettings());
          final bloc = buildBloc(initial.copyWith(pictureSettings: _locked));
          addTearDown(bloc.close);
          bloc.add(const VideoRecorderCameraSettingsReset());
          await pumpEventQueue();
          expect(bloc.state.showFilters, isFalse);
          expect(bloc.state.pictureSettings, _locked);
          bloc.emit(
            bloc.state.copyWith(recordingState: VideoRecorderState.recording),
          );
          saved.complete(true);
          await pumpEventQueue();
          expect(bloc.state.pictureSettings, _locked);
          verifyNever(() => camera.setPictureSettings(any()));
        },
      );

      test(
        'a take starting while reset saves the level keeps its look',
        () async {
          final saved = Completer<bool>();
          when(
            () => prefs.setBool(VideoRecorderBloc.levelEnabledPrefsKey, false),
          ).thenAnswer((_) => saved.future);
          final bloc = buildBloc(initial.copyWith(showLevel: true));
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderCameraSettingsReset());
          await pumpEventQueue();
          expect(bloc.state.showLevel, isFalse);
          bloc.emit(
            bloc.state.copyWith(recordingState: VideoRecorderState.recording),
          );
          expect(bloc.state.activeCaptureLook, look);

          saved.complete(true);
          await pumpEventQueue();
          expect(bloc.state.activeCaptureLook, look);
          expect(bloc.state.showFilters, isTrue);
          verifyNever(
            () =>
                prefs.setBool(VideoRecorderBloc.filtersEnabledPrefsKey, any()),
          );
        },
      );
    });

    group(VideoRecorderShowFiltersChanged, () {
      test('turns the filters on and remembers it', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(showGridLines: true),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderShowFiltersChanged(enabled: true));
        await pumpEventQueue();

        expect(bloc.state.offersFilters, isTrue);
        expect(bloc.state.isCameraSettingsCustomized, isTrue);
        verify(
          () => prefs.setBool(VideoRecorderBloc.filtersEnabledPrefsKey, true),
        ).called(1);
      });

      test('turning them off takes the filter off the look', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            showFilters: true,
            captureLook: CaptureLook(filter: 'Clarendon', contrast: 0.1),
          ),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderShowFiltersChanged(enabled: false));
        await pumpEventQueue();

        expect(bloc.state.showFilters, isFalse);
        expect(bloc.state.captureLook, const CaptureLook(contrast: 0.1));
        verify(
          () => prefs.setBool(VideoRecorderBloc.filtersEnabledPrefsKey, false),
        ).called(1);
      });

      test('offers no filters in a mode no editor follows', () {
        const state = VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.classic,
          showGridLines: true,
          showFilters: true,
        );

        expect(state.offersFilters, isFalse);
        expect(state.isCameraSettingsCustomized, isFalse);
      });
    });

    group(VideoRecorderGridStyleSelected, () {
      test('draws the chosen lines and remembers them', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(showGridLines: true),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderGridStyleSelected(CameraGridStyle.halves));
        await pumpEventQueue();

        expect(bloc.state.activeGridStyle, CameraGridStyle.halves);
        expect(bloc.state.isCameraSettingsCustomized, isTrue);
        verify(
          () => prefs.setString(VideoRecorderBloc.gridStylePrefsKey, 'halves'),
        ).called(1);
      });

      test('a mode no editor follows keeps to thirds', () {
        const state = VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.classic,
          showGridLines: true,
          gridStyle: CameraGridStyle.halves,
        );

        expect(state.activeGridStyle, CameraGridStyle.thirds);
        expect(state.isCameraSettingsCustomized, isFalse);
      });
    });

    group(VideoRecorderCameraSettingsReset, () {
      test('turns the level off and the picture back to auto', () async {
        when(
          () => camera.setPictureSettings(const CameraPictureSettings()),
        ).thenAnswer((_) async => true);
        when(
          () => camera.pictureSettings,
        ).thenReturn(const CameraPictureSettings());
        when(() => camera.pictureCapabilities).thenReturn(_capabilities);
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            isLevelSupported: true,
            showLevel: true,
            isLowLightBoostEnabled: true,
            pictureSettings: _locked,
            pictureCapabilities: _capabilities,
            captureLook: CaptureLook(contrast: 0.2),
          ),
        );
        addTearDown(bloc.close);
        expect(bloc.state.isCameraSettingsCustomized, isTrue);

        bloc.add(const VideoRecorderCameraSettingsReset());
        await pumpEventQueue();

        expect(bloc.state.showLevel, isFalse);
        expect(bloc.state.isLowLightBoostEnabled, isFalse);
        expect(bloc.state.pictureSettings, const CameraPictureSettings());
        expect(bloc.state.captureLook, const CaptureLook());
        expect(bloc.state.isCameraSettingsCustomized, isFalse);
        verify(
          () => prefs.setBool(VideoRecorderBloc.levelEnabledPrefsKey, false),
        ).called(1);
        verify(
          () => prefs.setBool(VideoRecorderBloc.lowLightBoostPrefsKey, false),
        ).called(1);
      });

      test('turns the grid back on and remembers it', () async {
        when(
          () => camera.setPictureSettings(const CameraPictureSettings()),
        ).thenAnswer((_) async => true);
        when(
          () => camera.pictureSettings,
        ).thenReturn(const CameraPictureSettings());
        when(() => camera.pictureCapabilities).thenReturn(_capabilities);
        final bloc = buildBloc(
          const VideoRecorderBlocState(pictureCapabilities: _capabilities),
        );
        addTearDown(bloc.close);
        expect(bloc.state.showGridLines, isFalse);
        expect(bloc.state.isCameraSettingsCustomized, isTrue);

        bloc.add(const VideoRecorderCameraSettingsReset());
        await pumpEventQueue();

        expect(bloc.state.showGridLines, isTrue);
        expect(bloc.state.isCameraSettingsCustomized, isFalse);
        verify(() => prefs.setBool('camera_grid_lines_enabled', true)).called(
          1,
        );
      });

      test('puts the grid back to thirds and remembers it', () async {
        when(
          () => camera.setPictureSettings(const CameraPictureSettings()),
        ).thenAnswer((_) async => true);
        when(
          () => camera.pictureSettings,
        ).thenReturn(const CameraPictureSettings());
        when(() => camera.pictureCapabilities).thenReturn(_capabilities);
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            pictureCapabilities: _capabilities,
            showGridLines: true,
            gridStyle: CameraGridStyle.halves,
          ),
        );
        addTearDown(bloc.close);
        expect(bloc.state.isCameraSettingsCustomized, isTrue);

        bloc.add(const VideoRecorderCameraSettingsReset());
        await pumpEventQueue();

        expect(bloc.state.gridStyle, CameraGridStyle.thirds);
        expect(bloc.state.isCameraSettingsCustomized, isFalse);
        verify(
          () => prefs.setString(VideoRecorderBloc.gridStylePrefsKey, 'thirds'),
        ).called(1);
      });

      test('turns the filters off with the look', () async {
        when(
          () => camera.setPictureSettings(const CameraPictureSettings()),
        ).thenAnswer((_) async => true);
        when(
          () => camera.pictureSettings,
        ).thenReturn(const CameraPictureSettings());
        when(() => camera.pictureCapabilities).thenReturn(_capabilities);
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            showFilters: true,
            pictureCapabilities: _capabilities,
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsReset());
        await pumpEventQueue();

        expect(bloc.state.showFilters, isFalse);
        expect(bloc.state.captureLook, const CaptureLook());
        expect(bloc.state.isCameraSettingsCustomized, isFalse);
        verify(
          () => prefs.setBool(VideoRecorderBloc.filtersEnabledPrefsKey, false),
        ).called(1);
      });

      test('keeps the look in a mode that does not show it', () async {
        when(
          () => camera.setPictureSettings(const CameraPictureSettings()),
        ).thenAnswer((_) async => true);
        when(
          () => camera.pictureSettings,
        ).thenReturn(const CameraPictureSettings());
        when(() => camera.pictureCapabilities).thenReturn(_capabilities);
        const look = CaptureLook(contrast: 0.2);
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            pictureSettings: _locked,
            pictureCapabilities: _capabilities,
            captureLook: look,
          ),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsReset());
        await pumpEventQueue();

        // Back in capture mode, the look is as it was set.
        expect(bloc.state.pictureSettings, const CameraPictureSettings());
        expect(bloc.state.captureLook, look);
      });
    });

    group(VideoRecorderCaptureLookChanged, () {
      const look = CaptureLook(contrast: 0.1, saturation: -0.2);

      for (final state in const [
        VideoRecorderBlocState(recordingState: VideoRecorderState.recording),
        VideoRecorderBlocState(isStoppingRecording: true),
      ]) {
        test(
          'ignores a queued filter change while ${state.isStoppingRecording ? "stopping" : "recording"}',
          () async {
            final bloc = buildBloc(
              state.copyWith(showFilters: true, captureLook: look),
            );
            addTearDown(bloc.close);

            bloc.add(
              VideoRecorderCaptureLookChanged(look.withFilter('Clarendon')),
            );
            await pumpEventQueue();

            expect(bloc.state.captureLook, look);
          },
        );
      }

      test('a stale adjustment cannot restore a disabled filter', () async {
        final bloc = buildBloc(
          VideoRecorderBlocState(
            showFilters: true,
            captureLook: look.withFilter('Clarendon'),
          ),
        );
        addTearDown(bloc.close);
        expect(bloc.state.captureLook.filter, 'Clarendon');
        const adjusted = CaptureLook(filter: 'Clarendon', contrast: 0.2);
        bloc
          ..add(const VideoRecorderShowFiltersChanged(enabled: false))
          ..add(const VideoRecorderCaptureLookChanged(adjusted));
        await pumpEventQueue();
        expect(bloc.state.showFilters, isFalse);
        expect(bloc.state.captureLook.filter, isNull);
        expect(bloc.state.activeCaptureLook, adjusted.withFilter(null));
      });

      test('sets the look the next takes carry', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(showGridLines: true),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCaptureLookChanged(look));
        await pumpEventQueue();

        expect(bloc.state.activeCaptureLook, look);
        expect(bloc.state.isCameraSettingsCustomized, isTrue);
      });

      test('keeps the look for a mode no editor follows', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            showGridLines: true,
          ),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCaptureLookChanged(look));
        await pumpEventQueue();

        expect(bloc.state.captureLook, look);
        expect(bloc.state.activeCaptureLook, isNull);
        expect(
          bloc.state.isCameraSettingsCustomized,
          isFalse,
          reason: 'the page does not show the look here',
        );
      });
    });

    group(VideoRecorderCaptureFilterStepped, () {
      const look = CaptureLook(filter: 'Clarendon', contrast: 0.1);

      test('steps to the next and back to the previous filter', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(showFilters: true, captureLook: look),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCaptureFilterStepped(1));
        await pumpEventQueue();

        expect(bloc.state.captureLook, look.withFilterStep(1));
        expect(bloc.state.captureLook.filter, isNot('Clarendon'));
        expect(bloc.state.captureLook.contrast, 0.1);

        bloc.add(const VideoRecorderCaptureFilterStepped(-1));
        await pumpEventQueue();

        expect(bloc.state.captureLook, look);
      });

      test('does nothing in a mode no editor follows', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            showFilters: true,
            captureLook: look,
          ),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCaptureFilterStepped(1));
        await pumpEventQueue();

        expect(bloc.state.captureLook, look);
      });

      test('does nothing while the filters are off', () async {
        final bloc = buildBloc(const VideoRecorderBlocState(captureLook: look));
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCaptureFilterStepped(1));
        await pumpEventQueue();

        expect(bloc.state.captureLook, look);
      });

      test('does nothing while a take is recording', () async {
        // The take gets the look it ends with, so it cannot change mid-take.
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            recordingState: VideoRecorderState.recording,
            showFilters: true,
            captureLook: look,
          ),
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCaptureFilterStepped(1));
        await pumpEventQueue();

        expect(bloc.state.captureLook, look);
      });
    });

    group(VideoRecorderLowLightBoostChanged, () {
      test('remembers the boost and hands it to the camera', () async {
        final lowLightCamera = _MockLowLightCameraService();
        when(lowLightCamera.dispose).thenAnswer((_) async {});
        when(
          () => lowLightCamera.setLowLightBoostEnabled(enabled: true),
        ).thenAnswer((_) async => true);
        when(() => lowLightCamera.pictureCapabilities).thenReturn(
          const CameraPictureCapabilities(isLowLightBoostSupported: true),
        );
        final bloc = buildBloc(
          const VideoRecorderBlocState(showGridLines: true),
          cameraService: lowLightCamera,
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderLowLightBoostChanged(enabled: true));
        await pumpEventQueue();

        expect(bloc.state.isLowLightBoostEnabled, isTrue);
        expect(bloc.state.isCameraSettingsCustomized, isTrue);
        verify(
          () => prefs.setBool(VideoRecorderBloc.lowLightBoostPrefsKey, true),
        ).called(1);
        verify(
          () => lowLightCamera.setLowLightBoostEnabled(enabled: true),
        ).called(1);
      });
    });

    group('microphone', () {
      late _MockMicrophoneCameraService micCamera;

      setUp(() {
        micCamera = _MockMicrophoneCameraService();
        when(micCamera.dispose).thenAnswer((_) async {});
        when(micCamera.refreshPictureSettings).thenAnswer((_) async {});
        when(() => micCamera.pictureSettings).thenReturn(_locked);
        when(() => micCamera.pictureCapabilities).thenReturn(_capabilities);
        when(
          () => micCamera.setAudioInput(any()),
        ).thenAnswer((_) async => true);
      });

      test('opening the page lists the connected microphones', () async {
        when(
          micCamera.getAudioInputs,
        ).thenAnswer((_) async => const [_builtIn, _usb]);
        final bloc = buildBloc(
          const VideoRecorderBlocState(pictureCapabilities: _capabilities),
          cameraService: micCamera,
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsOpened());
        await pumpEventQueue();

        expect(bloc.state.audioInputs, const [_builtIn, _usb]);
      });

      test(
        'a chosen microphone that was unplugged goes back to automatic',
        () async {
          when(
            micCamera.getAudioInputs,
          ).thenAnswer((_) async => const [_builtIn]);
          final bloc = buildBloc(
            const VideoRecorderBlocState(
              pictureCapabilities: _capabilities,
              selectedAudioInputId: 'usb',
            ),
            cameraService: micCamera,
          );
          addTearDown(bloc.close);

          bloc.add(const VideoRecorderCameraSettingsOpened());
          await pumpEventQueue();

          expect(bloc.state.selectedAudioInputId, isNull);
          verify(() => micCamera.setAudioInput(null)).called(1);
        },
      );

      test('choosing a microphone hands it to the camera', () async {
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            showGridLines: true,
            audioInputs: [_builtIn, _usb],
          ),
          cameraService: micCamera,
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderAudioInputSelected('usb'));
        await pumpEventQueue();

        expect(bloc.state.selectedAudioInputId, 'usb');
        expect(bloc.state.isCameraSettingsCustomized, isTrue);
        verify(() => micCamera.setAudioInput('usb')).called(1);
      });

      test(
        'a microphone the camera rejects goes back to the previous choice',
        () async {
          when(
            () => micCamera.setAudioInput('usb'),
          ).thenAnswer((_) async => false);
          final bloc = buildBloc(
            const VideoRecorderBlocState(
              audioInputs: [_builtIn, _usb],
              selectedAudioInputId: 'builtIn',
            ),
            cameraService: micCamera,
          );
          addTearDown(bloc.close);
          expect(bloc.state.selectedAudioInputId, 'builtIn');

          bloc.add(const VideoRecorderAudioInputSelected('usb'));
          await pumpEventQueue();

          expect(bloc.state.selectedAudioInputId, 'builtIn');

          bloc.add(const VideoRecorderAudioInputSelected('usb'));
          await pumpEventQueue();

          verify(() => micCamera.setAudioInput('usb')).called(2);
        },
      );

      test(
        'a rejected choice does not undo the choice tapped after it',
        () async {
          final usbReply = Completer<bool>();
          when(
            () => micCamera.setAudioInput('usb'),
          ).thenAnswer((_) => usbReply.future);
          when(
            () => micCamera.setAudioInput('builtIn'),
          ).thenAnswer((_) async => true);
          final bloc = buildBloc(
            const VideoRecorderBlocState(audioInputs: [_builtIn, _usb]),
            cameraService: micCamera,
          );
          addTearDown(bloc.close);

          bloc
            ..add(const VideoRecorderAudioInputSelected('usb'))
            ..add(const VideoRecorderAudioInputSelected('builtIn'));
          await pumpEventQueue();
          expect(bloc.state.selectedAudioInputId, 'usb');
          verifyNever(() => micCamera.setAudioInput('builtIn'));

          usbReply.complete(false);
          await pumpEventQueue();

          expect(bloc.state.selectedAudioInputId, 'builtIn');
          verify(() => micCamera.setAudioInput('builtIn')).called(1);
        },
      );

      test(
        'two rejected choices leave the camera pick selected',
        () async {
          final usbReply = Completer<bool>();
          final builtInReply = Completer<bool>();
          when(
            () => micCamera.setAudioInput('usb'),
          ).thenAnswer((_) => usbReply.future);
          when(
            () => micCamera.setAudioInput('builtIn'),
          ).thenAnswer((_) => builtInReply.future);
          final bloc = buildBloc(
            const VideoRecorderBlocState(audioInputs: [_builtIn, _usb]),
            cameraService: micCamera,
          );
          addTearDown(bloc.close);

          bloc
            ..add(const VideoRecorderAudioInputSelected('usb'))
            ..add(const VideoRecorderAudioInputSelected('builtIn'));
          await pumpEventQueue();
          usbReply.complete(false);
          await pumpEventQueue();
          builtInReply.complete(false);
          await pumpEventQueue();

          expect(bloc.state.selectedAudioInputId, isNull);

          when(
            () => micCamera.setAudioInput('usb'),
          ).thenAnswer((_) async => false);
          bloc.add(const VideoRecorderAudioInputSelected('usb'));
          await pumpEventQueue();

          verify(() => micCamera.setAudioInput('usb')).called(2);
        },
      );

      test(
        'reset lands after microphone choices tapped before it',
        () async {
          final usbReply = Completer<bool>();
          when(
            () => micCamera.setAudioInput('usb'),
          ).thenAnswer((_) => usbReply.future);
          when(
            () => micCamera.setPictureSettings(any()),
          ).thenAnswer((_) async => true);
          final bloc = buildBloc(
            const VideoRecorderBlocState(audioInputs: [_builtIn, _usb]),
            cameraService: micCamera,
          );
          addTearDown(bloc.close);

          bloc
            ..add(const VideoRecorderAudioInputSelected('usb'))
            ..add(const VideoRecorderAudioInputSelected('builtIn'))
            ..add(const VideoRecorderCameraSettingsReset());
          await pumpEventQueue();
          usbReply.complete(true);
          await pumpEventQueue();

          expect(bloc.state.selectedAudioInputId, isNull);
          verifyInOrder([
            () => micCamera.setAudioInput('usb'),
            () => micCamera.setAudioInput('builtIn'),
            () => micCamera.setAudioInput(null),
          ]);
        },
      );

      test('a queued reset keeps the microphone once a take starts', () async {
        final usbReply = Completer<bool>();
        when(
          () => micCamera.setAudioInput('usb'),
        ).thenAnswer((_) => usbReply.future);
        final bloc = buildBloc(
          const VideoRecorderBlocState(audioInputs: [_builtIn, _usb]),
          cameraService: micCamera,
        );
        addTearDown(bloc.close);

        bloc
          ..add(const VideoRecorderAudioInputSelected('usb'))
          ..add(const VideoRecorderCameraSettingsReset());
        await pumpEventQueue();
        expect(bloc.state.selectedAudioInputId, 'usb');
        verify(() => micCamera.setAudioInput('usb')).called(1);
        verifyNever(() => micCamera.setAudioInput(null));

        bloc.emit(
          bloc.state.copyWith(recordingState: VideoRecorderState.recording),
        );
        usbReply.complete(true);
        await pumpEventQueue();

        expect(bloc.state.selectedAudioInputId, 'usb');
        verifyNever(() => micCamera.setAudioInput(null));
      });

      test('reset lets the camera pick the microphone again', () async {
        when(
          () => micCamera.setPictureSettings(any()),
        ).thenAnswer((_) async => true);
        final bloc = buildBloc(
          const VideoRecorderBlocState(
            audioInputs: [_builtIn, _usb],
            selectedAudioInputId: 'usb',
          ),
          cameraService: micCamera,
        );
        addTearDown(bloc.close);

        bloc.add(const VideoRecorderCameraSettingsReset());
        await pumpEventQueue();

        expect(bloc.state.selectedAudioInputId, isNull);
        verify(() => micCamera.setAudioInput(null)).called(1);
      });
    });

    group('gravityUpdates', () {
      test('forwards the readings of a camera that has a level', () async {
        final levelCamera = _MockLevelCameraService();
        final readings = StreamController<DeviceGravity>();
        addTearDown(readings.close);
        when(() => levelCamera.isLevelSupported).thenReturn(true);
        when(() => levelCamera.gravityUpdates)
            .thenAnswer((_) => readings.stream);
        when(levelCamera.dispose).thenAnswer((_) async {});
        final bloc = buildBloc(
          const VideoRecorderBlocState(),
          cameraService: levelCamera,
        );
        addTearDown(bloc.close);

        final first = bloc.gravityUpdates.first;
        readings.add(const DeviceGravity(x: 0, y: -1, z: 0));

        expect(await first, const DeviceGravity(x: 0, y: -1, z: 0));
      });

      test('is empty for a camera without a level', () async {
        final bloc = buildBloc(const VideoRecorderBlocState());
        addTearDown(bloc.close);

        expect(await bloc.gravityUpdates.isEmpty, isTrue);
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
