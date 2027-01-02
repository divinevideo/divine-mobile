import 'dart:ui' show Tristate;

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_camera/divine_camera.dart'
    show
        CameraAudioInput,
        CameraManualExposure,
        CameraManualFocus,
        CameraManualWhiteBalance,
        CameraPictureCapabilities,
        CameraPictureSettings,
        DivineAudioInputType,
        DivineWhiteBalanceMode;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_camera_settings.dart';
import 'package:permissions_service/permissions_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/scroll.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

class _MockPermissionsService extends Mock implements PermissionsService {}

const _previewLabel = 'Camera preview';

const _allCapabilities = CameraPictureCapabilities(
  minExposureOffset: -2,
  maxExposureOffset: 2,
  exposureOffsetStep: 0.5,
  isExposureLockSupported: true,
  isFocusLockSupported: true,
  isWhiteBalanceLockSupported: true,
  availableWhiteBalanceModes: [
    DivineWhiteBalanceMode.auto,
    DivineWhiteBalanceMode.daylight,
    DivineWhiteBalanceMode.cloudy,
  ],
);

/// A camera that can also run exposure, focus and white balance by hand.
const _manualCapabilities = CameraPictureCapabilities(
  minExposureOffset: -2,
  maxExposureOffset: 2,
  exposureOffsetStep: 0.5,
  isExposureLockSupported: true,
  isFocusLockSupported: true,
  isWhiteBalanceLockSupported: true,
  isLowLightBoostSupported: true,
  availableWhiteBalanceModes: [
    DivineWhiteBalanceMode.auto,
    DivineWhiteBalanceMode.daylight,
    DivineWhiteBalanceMode.cloudy,
  ],
  isManualExposureSupported: true,
  minIso: 50,
  maxIso: 3200,
  minExposureDuration: Duration(microseconds: 100),
  maxExposureDuration: Duration(microseconds: 33333),
  isManualFocusSupported: true,
  isManualWhiteBalanceSupported: true,
);

/// ISO 400 at 1/60 s.
const _manualExposure = CameraManualExposure(
  iso: 400,
  exposureDuration: Duration(microseconds: 16667),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final l10n = lookupAppLocalizations(const Locale('en'));

  setUpAll(() {
    registerFallbackValue(const VideoRecorderCameraSettingsClosed());
  });

  group(VideoRecorderCameraSettingsLayer, () {
    late _MockVideoRecorderBloc recorderBloc;
    late SharedPreferences sharedPreferences;

    setUp(() async {
      recorderBloc = _MockVideoRecorderBloc();
      SharedPreferences.setMockInitialValues({});
      sharedPreferences = await SharedPreferences.getInstance();
    });

    Widget buildWidget({
      bool isOpen = true,
      CameraPictureSettings settings = const CameraPictureSettings(),
      CameraPictureCapabilities capabilities = _allCapabilities,
      bool showGridLines = true,
      bool isLevelSupported = false,
      bool showLevel = false,
      List<CameraAudioInput> audioInputs = const [],
      String? selectedAudioInputId,
      CaptureLook captureLook = const CaptureLook(),
      VideoRecorderMode recorderMode = VideoRecorderMode.capture,
      List<int> slowMotionFrameRates = const [],
      int? chosenSlowMotionFrameRate,
      bool hasSound = false,
    }) {
      when(() => recorderBloc.state).thenReturn(
        VideoRecorderBlocState(
          recorderMode: recorderMode,
          slowMotionFrameRates: slowMotionFrameRates,
          chosenSlowMotionFrameRate: chosenSlowMotionFrameRate,
          captureLook: captureLook,
          isCameraSettingsOpen: isOpen,
          pictureSettings: settings,
          pictureCapabilities: capabilities,
          showGridLines: showGridLines,
          isLevelSupported: isLevelSupported,
          showLevel: showLevel,
          audioInputs: audioInputs,
          selectedAudioInputId: selectedAudioInputId,
        ),
      );
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          permissionsServiceProvider.overrideWithValue(
            _MockPermissionsService(),
          ),
        ],
        child: BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  // The camera preview: outside the hidden chrome, tappable.
                  Semantics(
                    label: _previewLabel,
                    button: true,
                    child: const SizedBox.expand(),
                  ),
                  const HiddenWhileCameraSettingsOpen(child: Text('Record')),
                  Positioned.fill(
                    child: VideoRecorderCameraSettingsLayer(hasSound: hasSound),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    double opacityOf(WidgetTester tester, Finder finder) => tester
        .widget<AnimatedOpacity>(
          find.ancestor(of: finder, matching: find.byType(AnimatedOpacity)),
        )
        .opacity;

    List<CameraPictureSettings> appliedSettings() =>
        verify(
              () => recorderBloc.add(captureAny()),
            ).captured
            .whereType<VideoRecorderPictureSettingsChanged>()
            .map((e) => e.settings)
            .toList();

    List<CaptureLook> appliedLooks() =>
        verify(
              () => recorderBloc.add(captureAny()),
            ).captured
            .whereType<VideoRecorderCaptureLookChanged>()
            .map((e) => e.look)
            .toList();

    Finder sliderWith(String identifier) => find.descendant(
      of: find.bySemanticsIdentifier(identifier),
      matching: find.byType(DivineSlider),
    );

    /// The Auto or Manual segment of the switch beside a section's heading.
    Finder modeSegment(String section, {required bool manual}) =>
        find.descendant(
          of: find.byWidgetPredicate(
            (widget) =>
                widget is DivineSegmentedControl<bool> &&
                widget.semanticLabel == section,
          ),
          matching: find.text(
            manual
                ? l10n.videoRecorderCameraSettingsModeManual
                : l10n.videoRecorderCameraSettingsModeAuto,
          ),
        );

    final modeSwitches = find.byType(DivineSegmentedControl<bool>);

    bool isPresetChosen(WidgetTester tester, String name) => tester
        .widget<DivineChoiceChip>(find.widgetWithText(DivineChoiceChip, name))
        .isSelected;

    group('renders', () {
      testWidgets('shows no page while closed', (tester) async {
        await tester.pumpWidget(buildWidget(isOpen: false));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoRecorderCameraSettingsTitle),
          findsNothing,
        );
        expect(find.bySemanticsLabel(_previewLabel), findsOneWidget);
      });

      testWidgets('keeps the camera preview from a screen reader', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel(_previewLabel), findsNothing);
        expect(
          find.bySemanticsLabel(l10n.videoRecorderCameraSettingsTitle),
          findsWidgets,
        );
      });

      testWidgets('lists every control the camera supports', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        for (final text in [
          l10n.videoRecorderCameraSettingsBrightnessLabel,
          l10n.videoRecorderCameraSettingsExposureLockLabel,
          l10n.videoRecorderCameraSettingsFocusLockLabel,
          l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel,
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expect(
          find.bySemanticsIdentifier(
            SemanticIds.cameraSettingsWhiteBalancePresets,
          ),
          findsOneWidget,
        );
        // One chip for each preset the lens offers.
        expect(find.byType(DivineChoiceChip), findsNWidgets(3));
      });

      testWidgets('leaves out what the camera cannot do', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: const CameraPictureCapabilities(
              isFocusLockSupported: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoRecorderCameraSettingsFocusLockLabel),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.cameraSettingsExposureSlider),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier(
            SemanticIds.cameraSettingsWhiteBalancePresets,
          ),
          findsNothing,
        );
        expect(
          find.text(l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel),
          findsNothing,
        );
        expect(modeSwitches, findsNothing);
      });

      testWidgets('offers manual controls where the camera has them', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(capabilities: _manualCapabilities));
        await tester.pumpAndSettle();

        // The list builds lazily, so each switch is checked once in view.
        for (final section in [
          l10n.videoRecorderCameraSettingsExposureSection,
          l10n.videoRecorderCameraSettingsFocusSection,
          l10n.videoRecorderCameraSettingsWhiteBalanceSection,
        ]) {
          final manual = modeSegment(section, manual: true);
          await scrollUntilTappable(tester, manual, 100);
          expect(manual, findsOneWidget, reason: section);
        }
      });

      testWidgets('names the manual segment for a screen reader', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(capabilities: _manualCapabilities));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel(
            l10n.videoRecorderCameraSettingsManualExposureLabel,
          ),
          findsOneWidget,
        );
      });

      testWidgets('manual exposure replaces brightness, lock and boost with '
          'ISO and shutter speed', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: _manualCapabilities,
            settings: const CameraPictureSettings(
              manualExposure: _manualExposure,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          sliderWith(SemanticIds.cameraSettingsIsoSlider),
          findsOneWidget,
        );
        expect(
          sliderWith(SemanticIds.cameraSettingsShutterSlider),
          findsOneWidget,
        );
        expect(find.text('400'), findsOneWidget);
        expect(find.text('1/60'), findsOneWidget);
        expect(
          find.text(l10n.videoRecorderCameraSettingsManualExposureHint),
          findsOneWidget,
        );
        for (final text in [
          l10n.videoRecorderCameraSettingsBrightnessLabel,
          l10n.videoRecorderCameraSettingsExposureLockLabel,
          l10n.videoRecorderCameraSettingsLowLightLabel,
        ]) {
          expect(find.text(text), findsNothing, reason: text);
        }
      });

      testWidgets('manual focus replaces the lock with a near-to-far '
          'slider', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: _manualCapabilities,
            settings: const CameraPictureSettings(
              manualFocus: CameraManualFocus(position: 0.3),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final slider = sliderWith(SemanticIds.cameraSettingsFocusSlider);
        await scrollUntilTappable(tester, slider, 100);

        expect(slider, findsOneWidget);
        expect(
          find.text(l10n.videoRecorderCameraSettingsFocusNear),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoRecorderCameraSettingsFocusFar),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoRecorderCameraSettingsFocusLockLabel),
          findsNothing,
        );
      });

      testWidgets('manual white balance replaces the presets with color '
          'temperature and tint', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: _manualCapabilities,
            settings: const CameraPictureSettings(
              manualWhiteBalance: CameraManualWhiteBalance(
                temperature: 5500,
                tint: -10,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final tint = sliderWith(SemanticIds.cameraSettingsTintSlider);
        await scrollUntilTappable(tester, tint, 100);

        expect(
          find.text(l10n.videoRecorderCameraSettingsTemperatureValue('5500')),
          findsOneWidget,
        );
        expect(find.text('−10'), findsOneWidget);
        expect(find.byType(DivineChoiceChip), findsNothing);
        expect(
          find.text(l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel),
          findsNothing,
        );
      });

      for (final mode in [
        VideoRecorderMode.capture,
        VideoRecorderMode.sixtySeconds,
        VideoRecorderMode.stopMotion,
      ]) {
        testWidgets('offers the grid in ${mode.name} mode', (tester) async {
          await tester.pumpWidget(buildWidget(recorderMode: mode));
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.videoRecorderCameraSettingsGridLabel),
            findsOneWidget,
          );
        });
      }

      testWidgets('leaves the grid out of a mode without one', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            recorderMode: VideoRecorderMode.together,
            isLevelSupported: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoRecorderCameraSettingsGridLabel),
          findsNothing,
        );
        expect(
          find.text(l10n.videoRecorderCameraSettingsLevelLabel),
          findsOneWidget,
        );
      });

      // The Maestro flows find the switch by this identifier and read its
      // state from the same node.
      for (final isOn in [true, false]) {
        testWidgets('announces the grid as ${isOn ? 'on' : 'off'}', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          await tester.pumpWidget(buildWidget(showGridLines: isOn));
          await tester.pumpAndSettle();

          final data = tester
              .getSemantics(
                find.bySemanticsIdentifier(
                  SemanticIds.cameraSettingsGridSwitch,
                ),
              )
              .getSemanticsData();
          expect(data.identifier, SemanticIds.cameraSettingsGridSwitch);
          expect(
            data.label,
            contains(l10n.videoRecorderCameraSettingsGridLabel),
          );
          expect(
            data.flagsCollection.isToggled,
            isOn ? Tristate.isTrue : Tristate.isFalse,
          );

          handle.dispose();
        });
      }

      testWidgets('offers the level where the device can show it', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(isLevelSupported: true));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoRecorderCameraSettingsLevelLabel),
          findsOneWidget,
        );
      });

      testWidgets('leaves out the level without motion sensors', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoRecorderCameraSettingsLevelLabel),
          findsNothing,
        );
      });

      testWidgets('offers the low-light boost where the camera has it', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: const CameraPictureCapabilities(
              isLowLightBoostSupported: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            l10n.videoRecorderCameraSettingsExposureSection.toUpperCase(),
          ),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoRecorderCameraSettingsLowLightLabel),
          findsOneWidget,
        );
      });

      testWidgets('lists the connected microphones by name and kind', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            audioInputs: const [
              CameraAudioInput(
                id: 'builtIn',
                name: '',
                type: DivineAudioInputType.builtIn,
              ),
              CameraAudioInput(
                id: 'bluetooth',
                name: 'Buds',
                type: DivineAudioInputType.bluetooth,
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await scrollUntilTappable(tester, find.text('Buds'), 100);

        for (final text in [
          l10n.videoRecorderCameraSettingsMicrophoneAutomatic,
          l10n.videoRecorderMicrophoneBuiltIn,
          'Buds',
          l10n.videoRecorderMicrophoneBluetoothHint,
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
      });

      group('recording choices', () {
        Future<void> pumpToEnd(WidgetTester tester, Widget page) async {
          // Tall enough to build the whole list at once.
          tester.view.physicalSize = const Size(800, 4000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(page);
          await tester.pumpAndSettle();
        }

        testWidgets('shows all four on a phone', (tester) async {
          await pumpToEnd(tester, buildWidget());

          for (final title in [
            l10n.contentPreferencesMusicMode,
            l10n.generalSettingsHoldToRecord,
            l10n.settingsMirrorFrontCamera,
            l10n.settingsBackUpRecordings,
          ]) {
            expect(find.text(title), findsOneWidget, reason: title);
          }
        });

        testWidgets('leaves hold to record and music mode out of stop '
            'motion', (tester) async {
          await pumpToEnd(
            tester,
            buildWidget(recorderMode: VideoRecorderMode.stopMotion),
          );

          expect(find.text(l10n.generalSettingsHoldToRecord), findsNothing);
          expect(find.text(l10n.contentPreferencesMusicMode), findsNothing);
          expect(find.text(l10n.settingsMirrorFrontCamera), findsOneWidget);
        });

        testWidgets('offers only hold to record on a Mac', (tester) async {
          debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
          try {
            await pumpToEnd(tester, buildWidget());

            expect(find.text(l10n.generalSettingsHoldToRecord), findsOneWidget);
            for (final title in [
              l10n.contentPreferencesMusicMode,
              l10n.settingsMirrorFrontCamera,
              l10n.settingsBackUpRecordings,
            ]) {
              expect(find.text(title), findsNothing, reason: title);
            }
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        });

        testWidgets('each switch asks the recorder for its choice', (
          tester,
        ) async {
          await pumpToEnd(tester, buildWidget());

          for (final (title, event) in [
            (
              l10n.contentPreferencesMusicMode,
              const VideoRecorderMusicModeChanged(enabled: true),
            ),
            (
              l10n.generalSettingsHoldToRecord,
              const VideoRecorderHoldToRecordChanged(enabled: true),
            ),
            (
              l10n.settingsMirrorFrontCamera,
              const VideoRecorderFrontCameraMirrorChanged(enabled: true),
            ),
          ]) {
            await tester.tap(find.text(title));
            await tester.pump();
            verify(() => recorderBloc.add(event)).called(1);
          }
        });
      });

      testWidgets('names the white balance preset in use', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            settings: const CameraPictureSettings(
              whiteBalanceMode: DivineWhiteBalanceMode.cloudy,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          isPresetChosen(tester, l10n.videoRecorderWhiteBalanceCloudy),
          isTrue,
        );
        expect(
          isPresetChosen(tester, l10n.videoRecorderWhiteBalanceAuto),
          isFalse,
        );
      });

      testWidgets('offers the look in a mode that opens the editor', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        await scrollUntilTappable(
          tester,
          sliderWith(SemanticIds.cameraSettingsSharpnessSlider),
          100,
        );

        for (final text in [
          l10n.videoRecorderCameraSettingsLookSection.toUpperCase(),
          l10n.videoEditorTuneContrast,
          l10n.videoEditorTuneSaturation,
          l10n.videoEditorTuneSharpen,
          l10n.videoRecorderCameraSettingsSharpenHint,
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
      });

      testWidgets('leaves out the look where no editor follows', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(recorderMode: VideoRecorderMode.classic),
        );
        await tester.pumpAndSettle();
        // The list builds lazily, so the Look rows would be off screen.
        await scrollUntilTappable(
          tester,
          find.text(l10n.videoRecorderCameraSettingsPictureFootnote),
          100,
        );

        expect(
          find.text(l10n.videoRecorderCameraSettingsLookSection.toUpperCase()),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.cameraSettingsContrastSlider),
          findsNothing,
        );
      });

      testWidgets('offers the filters in a mode that opens the editor', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        final filters = find.text(l10n.videoRecorderCameraSettingsFiltersLabel);
        await scrollUntilTappable(tester, filters, 100);

        expect(filters, findsOneWidget);
        expect(
          find.text(l10n.videoRecorderCameraSettingsFilterHint),
          findsOneWidget,
        );
      });

      testWidgets('leaves out the filters where no editor follows', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(recorderMode: VideoRecorderMode.classic),
        );
        await tester.pumpAndSettle();
        await scrollUntilTappable(
          tester,
          find.text(l10n.videoRecorderCameraSettingsPictureFootnote),
          100,
        );

        expect(
          find.text(l10n.videoRecorderCameraSettingsFiltersLabel),
          findsNothing,
        );
      });

      testWidgets('shows the look on the Adjust scale, signed', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            captureLook: const CaptureLook(contrast: 0.1, saturation: -0.25),
          ),
        );
        await tester.pumpAndSettle();
        await scrollUntilTappable(
          tester,
          sliderWith(SemanticIds.cameraSettingsSharpnessSlider),
          100,
        );

        expect(find.text('+20'), findsOneWidget);
        expect(find.text('−50'), findsOneWidget);
      });

      testWidgets('hides the recorder controls while open', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(opacityOf(tester, find.text('Record')), 0);
      });
    });

    group('interactions', () {
      testWidgets('the exposure lock switch locks the exposure', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(
          find.text(l10n.videoRecorderCameraSettingsExposureLockLabel),
        );
        await tester.pump();

        expect(appliedSettings(), [
          const CameraPictureSettings(isExposureLocked: true),
        ]);
      });

      testWidgets('the white balance lock does nothing on a preset', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            settings: const CameraPictureSettings(
              whiteBalanceMode: DivineWhiteBalanceMode.daylight,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final lock = find.text(
          l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel,
        );
        await scrollUntilTappable(tester, lock, 100);
        await tester.tap(lock);
        await tester.pump();

        verifyNever(() => recorderBloc.add(any()));
        expect(
          find.text(
            l10n.videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint,
          ),
          findsOneWidget,
        );
      });

      testWidgets('on a lens without the held preset, locking holds auto', (
        tester,
      ) async {
        // A zoom changed to a lens that lacks the incandescent preset.
        await tester.pumpWidget(
          buildWidget(
            settings: const CameraPictureSettings(
              whiteBalanceMode: DivineWhiteBalanceMode.incandescent,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          isPresetChosen(tester, l10n.videoRecorderWhiteBalanceAuto),
          isTrue,
        );

        final lock = find.text(
          l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel,
        );
        await scrollUntilTappable(tester, lock, 100);
        await tester.tap(lock);
        await tester.pump();

        expect(appliedSettings(), [
          const CameraPictureSettings(isWhiteBalanceLocked: true),
        ]);
      });

      testWidgets('the grid switch toggles the grid', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.videoRecorderCameraSettingsGridLabel));
        await tester.pump();

        verify(
          () => recorderBloc.add(const VideoRecorderGridLinesToggled()),
        ).called(1);
      });

      testWidgets('reset is offered once the grid is off', (tester) async {
        await tester.pumpWidget(buildWidget(showGridLines: false));
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.videoRecorderCameraSettingsResetLabel),
        );
        await tester.pump();

        verify(
          () => recorderBloc.add(const VideoRecorderCameraSettingsReset()),
        ).called(1);
      });

      testWidgets('the level switch turns the level on', (tester) async {
        await tester.pumpWidget(buildWidget(isLevelSupported: true));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.videoRecorderCameraSettingsLevelLabel));
        await tester.pump();

        verify(
          () =>
              recorderBloc.add(const VideoRecorderLevelChanged(enabled: true)),
        ).called(1);
      });

      testWidgets('the filters switch turns the filters on', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        final filters = find.text(l10n.videoRecorderCameraSettingsFiltersLabel);
        await scrollUntilTappable(tester, filters, 100);

        await tester.tap(filters);
        await tester.pump();

        verify(
          () => recorderBloc.add(
            const VideoRecorderShowFiltersChanged(enabled: true),
          ),
        ).called(1);
      });

      testWidgets('the low-light switch turns the boost on', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: const CameraPictureCapabilities(
              isLowLightBoostSupported: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.text(l10n.videoRecorderCameraSettingsLowLightLabel),
        );
        await tester.pump();

        verify(
          () => recorderBloc.add(
            const VideoRecorderLowLightBoostChanged(enabled: true),
          ),
        ).called(1);
      });

      testWidgets('tapping a microphone chooses it', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            audioInputs: const [
              CameraAudioInput(
                id: 'usb',
                name: 'Wireless GO',
                type: DivineAudioInputType.usb,
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await scrollUntilTappable(tester, find.text('Wireless GO'), 100);

        await tester.tap(find.text('Wireless GO'));
        await tester.pump();

        verify(
          () => recorderBloc.add(const VideoRecorderAudioInputSelected('usb')),
        ).called(1);
      });

      testWidgets('reset puts every value back to its default', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(isLevelSupported: true, showLevel: true),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.videoRecorderCameraSettingsResetLabel),
        );
        await tester.pump();

        verify(
          () => recorderBloc.add(const VideoRecorderCameraSettingsReset()),
        ).called(1);
      });

      testWidgets('reset does nothing while every value is the default', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.videoRecorderCameraSettingsResetLabel),
          warnIfMissed: false,
        );
        await tester.pump();

        verifyNever(
          () => recorderBloc.add(const VideoRecorderCameraSettingsReset()),
        );
      });

      testWidgets('tapping a preset sets it and releases the auto lock', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            settings: const CameraPictureSettings(isWhiteBalanceLocked: true),
          ),
        );
        await tester.pumpAndSettle();

        final daylight = find.text(l10n.videoRecorderWhiteBalanceDaylight);
        await scrollUntilTappable(tester, daylight, 100);
        await tester.tap(daylight);
        await tester.pump();

        expect(appliedSettings(), [
          const CameraPictureSettings(
            whiteBalanceMode: DivineWhiteBalanceMode.daylight,
          ),
        ]);
      });

      testWidgets('tapping the preset in use changes nothing', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        final auto = find.text(l10n.videoRecorderWhiteBalanceAuto);
        await scrollUntilTappable(tester, auto, 100);
        await tester.tap(auto);
        await tester.pump();

        verifyNever(() => recorderBloc.add(any()));
      });

      testWidgets('manual exposure starts from the metered values and keeps '
          'the brightness for later', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: _manualCapabilities,
            settings: const CameraPictureSettings(
              exposureOffset: 1,
              isExposureLocked: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          modeSegment(
            l10n.videoRecorderCameraSettingsExposureSection,
            manual: true,
          ),
        );
        await tester.pump();

        expect(appliedSettings(), [
          const CameraPictureSettings(
            exposureOffset: 1,
            manualExposure: CameraManualExposure(),
          ),
        ]);
      });

      testWidgets('manual white balance keeps the preset for later', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: _manualCapabilities,
            settings: const CameraPictureSettings(
              whiteBalanceMode: DivineWhiteBalanceMode.daylight,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final manual = modeSegment(
          l10n.videoRecorderCameraSettingsWhiteBalanceSection,
          manual: true,
        );
        await scrollUntilTappable(tester, manual, 100);

        await tester.tap(manual);
        await tester.pump();

        expect(appliedSettings(), [
          const CameraPictureSettings(
            whiteBalanceMode: DivineWhiteBalanceMode.daylight,
            manualWhiteBalance: CameraManualWhiteBalance(),
          ),
        ]);
      });

      testWidgets('turning manual focus off hands focus back to the camera', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: _manualCapabilities,
            settings: const CameraPictureSettings(
              manualFocus: CameraManualFocus(position: 0.3),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final auto = modeSegment(
          l10n.videoRecorderCameraSettingsFocusSection,
          manual: false,
        );
        await scrollUntilTappable(tester, auto, 100);

        await tester.tap(auto);
        await tester.pump();

        expect(appliedSettings(), [const CameraPictureSettings()]);
      });

      testWidgets('the close button closes the page', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(l10n.commonClose));
        await tester.pump();

        verify(
          () => recorderBloc.add(const VideoRecorderCameraSettingsClosed()),
        ).called(1);
      });

      testWidgets('system back closes the page', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.binding.handlePopRoute();
        await tester.pump();

        verify(
          () => recorderBloc.add(const VideoRecorderCameraSettingsClosed()),
        ).called(1);
      });
    });

    group('slow motion', () {
      final picker = find.byType(DivineSegmentedControl<int?>);

      int? chosenRate(WidgetTester tester) =>
          tester.widget<DivineSegmentedControl<int?>>(picker).selected;

      testWidgets('lists normal speed and every rate the camera offers', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(slowMotionFrameRates: const [60, 120, 240]),
        );
        await tester.pumpAndSettle();

        for (final text in [
          l10n.videoRecorderCameraSettingsSlowMotionSection.toUpperCase(),
          '1×',
          '0.5×',
          '0.25×',
          '0.125×',
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        // Each speed is announced by its name, not its factor.
        for (final name in [
          l10n.videoRecorderCameraSettingsSlowMotionNormal,
          l10n.videoRecorderCameraSettingsSlowMotionHalf,
          l10n.videoRecorderCameraSettingsSlowMotionQuarter,
          l10n.videoRecorderCameraSettingsSlowMotionEighth,
        ]) {
          expect(find.bySemanticsLabel(name), findsOneWidget, reason: name);
        }
        expect(chosenRate(tester), isNull);
        expect(
          find.text(l10n.videoRecorderCameraSettingsSlowMotionNormal),
          findsOneWidget,
          reason: 'the chosen speed is named under the picker',
        );
      });

      testWidgets('leaves the section out on a camera without slow motion', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(
          find.text(
            l10n.videoRecorderCameraSettingsSlowMotionSection.toUpperCase(),
          ),
          findsNothing,
        );
      });

      testWidgets('marks the chosen speed', (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            buildWidget(
              slowMotionFrameRates: const [60, 120],
              chosenSlowMotionFrameRate: 120,
            ),
          );
          await tester.pumpAndSettle();

          final expectedDescription =
              '${l10n.videoRecorderCameraSettingsSlowMotionQuarter} · '
              '${l10n.videoRecorderCameraSettingsSlowMotionRateHint('0.25×', '120')}';
          expect(chosenRate(tester), 120);
          expect(find.text(expectedDescription), findsOneWidget);
          expect(
            tester.getSemantics(find.text(expectedDescription)).label,
            contains(expectedDescription),
            reason:
                'slow-motion fps and no-sound hint stay reachable to '
                'screen readers',
          );
        } finally {
          semantics.dispose();
        }
      });

      testWidgets(
        'marks normal speed on a lens that cannot record the chosen rate',
        (tester) async {
          await tester.pumpWidget(
            buildWidget(
              slowMotionFrameRates: const [60],
              chosenSlowMotionFrameRate: 120,
            ),
          );
          await tester.pumpAndSettle();

          expect(chosenRate(tester), isNull);
          expect(find.text('0.25×'), findsNothing);
        },
      );

      testWidgets('tap chooses the speed', (tester) async {
        await tester.pumpWidget(
          buildWidget(slowMotionFrameRates: const [60, 120]),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('0.5×'));

        verify(
          () => recorderBloc.add(
            const VideoRecorderSlowMotionFrameRateSelected(60),
          ),
        ).called(1);
      });

      testWidgets('says why it is unavailable while audio is added', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(slowMotionFrameRates: const [60, 120], hasSound: true),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoRecorderCameraSettingsSlowMotionSoundHint),
          findsOneWidget,
        );
        expect(picker, findsNothing);
      });
    });

    group('preview', () {
      testWidgets('dragging a slider leaves only that slider over the '
          'camera', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        final brightness = find.text(
          l10n.videoRecorderCameraSettingsBrightnessLabel,
        );
        final lock = find.text(
          l10n.videoRecorderCameraSettingsExposureLockLabel,
        );

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(DivineSlider).first),
        );
        await gesture.moveBy(const Offset(80, 0));
        await tester.pumpAndSettle();

        expect(opacityOf(tester, brightness), 1);
        expect(opacityOf(tester, lock), 0);
        expect(
          appliedSettings().last.exposureOffset,
          greaterThan(0),
          reason: 'dragging right brightens the picture',
        );

        await gesture.up();
        await tester.pumpAndSettle();

        expect(opacityOf(tester, lock), 1);
      });

      testWidgets('dragging contrast previews it alone over the camera', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        final contrast = sliderWith(SemanticIds.cameraSettingsContrastSlider);
        await scrollUntilTappable(tester, contrast, 100);
        // The row right below, so it is built too.
        final saturation = sliderWith(
          SemanticIds.cameraSettingsSaturationSlider,
        );

        final gesture = await tester.startGesture(tester.getCenter(contrast));
        await gesture.moveBy(const Offset(80, 0));
        await tester.pumpAndSettle();

        expect(opacityOf(tester, contrast), 1);
        expect(opacityOf(tester, saturation), 0);
        expect(
          appliedLooks().last.contrast,
          greaterThan(0),
          reason: 'dragging right adds contrast',
        );

        await gesture.up();
        await tester.pumpAndSettle();

        expect(opacityOf(tester, saturation), 1);
      });

      testWidgets('dragging sharpness keeps the page in place', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        final sharpness = sliderWith(
          SemanticIds.cameraSettingsSharpnessSlider,
        );
        await scrollUntilTappable(tester, sharpness, 100);
        final contrast = sliderWith(SemanticIds.cameraSettingsContrastSlider);

        final gesture = await tester.startGesture(
          tester.getCenter(sharpness),
        );
        await gesture.moveBy(const Offset(80, 0));
        await tester.pumpAndSettle();

        expect(
          opacityOf(tester, contrast),
          1,
          reason: 'the viewfinder cannot show sharpness',
        );
        expect(appliedLooks().last.sharpness, greaterThan(0));

        await gesture.up();
        await tester.pumpAndSettle();
      });

      testWidgets('dragging ISO to the right raises it and keeps the shutter '
          'speed', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: _manualCapabilities,
            settings: const CameraPictureSettings(
              manualExposure: _manualExposure,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final iso = sliderWith(SemanticIds.cameraSettingsIsoSlider);
        final shutter = sliderWith(SemanticIds.cameraSettingsShutterSlider);

        // From the left, in two steps, so the slider reports a value
        // before and after.
        final gesture = await tester.startGesture(
          tester.getRect(iso).centerLeft + const Offset(40, 0),
        );
        await gesture.moveBy(const Offset(40, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(160, 0));
        await tester.pumpAndSettle();

        expect(opacityOf(tester, shutter), 0);
        final applied = [
          for (final settings in appliedSettings()) settings.manualExposure!,
        ];
        expect(applied.last.iso, greaterThan(applied.first.iso!));
        expect(
          applied.map((exposure) => exposure.exposureDuration),
          everyElement(_manualExposure.exposureDuration),
        );

        await gesture.up();
        await tester.pumpAndSettle();
      });

      testWidgets('dragging the shutter speed to the right exposes longer', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: _manualCapabilities,
            settings: const CameraPictureSettings(
              manualExposure: _manualExposure,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final shutter = sliderWith(SemanticIds.cameraSettingsShutterSlider);

        // From the left, in two steps, so the slider reports a value
        // before and after.
        final gesture = await tester.startGesture(
          tester.getRect(shutter).centerLeft + const Offset(40, 0),
        );
        await gesture.moveBy(const Offset(40, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(160, 0));
        await tester.pumpAndSettle();

        final applied = [
          for (final settings in appliedSettings()) settings.manualExposure!,
        ];
        expect(
          applied.last.exposureDuration,
          greaterThan(applied.first.exposureDuration!),
          reason: 'right brightens the picture, as on the ISO slider',
        );
        expect(applied.map((exposure) => exposure.iso), everyElement(400));

        await gesture.up();
        await tester.pumpAndSettle();
      });

      testWidgets('dragging manual focus highlights the sharp edges until '
          'released', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            capabilities: _manualCapabilities,
            settings: const CameraPictureSettings(
              manualFocus: CameraManualFocus(position: 0.5),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final focus = sliderWith(SemanticIds.cameraSettingsFocusSlider);
        await scrollUntilTappable(tester, focus, 100);
        final whiteBalance = find.text(
          l10n.videoRecorderCameraSettingsWhiteBalanceSection.toUpperCase(),
        );

        // From the left, in two steps, so the slider reports a value
        // before and after.
        final gesture = await tester.startGesture(
          tester.getRect(focus).centerLeft + const Offset(40, 0),
        );
        await gesture.moveBy(const Offset(40, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(160, 0));
        await tester.pumpAndSettle();

        expect(opacityOf(tester, whiteBalance), 0);
        // Before the settings are read, which marks every call verified.
        verify(
          () => recorderBloc.add(
            const VideoRecorderFocusPeakingChanged(isVisible: true),
          ),
        ).called(1);
        final applied = appliedSettings();
        expect(
          applied.last.manualFocus!.position,
          greaterThan(applied.first.manualFocus!.position!),
          reason: 'dragging right focuses farther away',
        );

        await gesture.up();
        await tester.pumpAndSettle();

        verify(
          () => recorderBloc.add(
            const VideoRecorderFocusPeakingChanged(isVisible: false),
          ),
        ).called(1);
      });

      testWidgets(
        'wraps section headers and mode switches cleanly at narrow widths '
        'and large text scales',
        (tester) async {
          tester.view.physicalSize = const Size(320, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 800),
                textScaler: TextScaler.linear(2.5),
              ),
              child: buildWidget(capabilities: _manualCapabilities),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        },
      );
    });
  });
}
