import 'package:bloc_test/bloc_test.dart';
import 'package:divine_camera/divine_camera.dart'
    show
        CameraPictureCapabilities,
        CameraPictureSettings,
        DivineWhiteBalanceMode;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_camera_settings.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final l10n = lookupAppLocalizations(const Locale('en'));

  setUpAll(() {
    registerFallbackValue(const VideoRecorderCameraSettingsClosed());
  });

  group(VideoRecorderCameraSettingsLayer, () {
    late _MockVideoRecorderBloc recorderBloc;

    setUp(() {
      recorderBloc = _MockVideoRecorderBloc();
    });

    Widget buildWidget({
      bool isOpen = true,
      CameraPictureSettings settings = const CameraPictureSettings(),
      CameraPictureCapabilities capabilities = _allCapabilities,
    }) {
      when(() => recorderBloc.state).thenReturn(
        VideoRecorderBlocState(
          isCameraSettingsOpen: isOpen,
          pictureSettings: settings,
          pictureCapabilities: capabilities,
        ),
      );
      return BlocProvider<VideoRecorderBloc>.value(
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
                const Positioned.fill(
                  child: VideoRecorderCameraSettingsLayer(),
                ),
              ],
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
          l10n.videoRecorderCameraSettingsLightLabel,
          l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel,
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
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
        expect(find.byType(DivineSlider), findsNothing);
        expect(
          find.text(l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel),
          findsNothing,
        );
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

        expect(find.text(l10n.videoRecorderWhiteBalanceCloudy), findsOneWidget);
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

        await tester.tap(
          find.text(l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel),
        );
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
        expect(find.text(l10n.videoRecorderWhiteBalanceAuto), findsOneWidget);

        await tester.tap(
          find.text(l10n.videoRecorderCameraSettingsWhiteBalanceLockLabel),
        );
        await tester.pump();

        expect(appliedSettings(), [
          const CameraPictureSettings(isWhiteBalanceLocked: true),
        ]);
      });

      testWidgets('reset puts every value back to auto', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            settings: const CameraPictureSettings(isFocusLocked: true),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text(l10n.videoRecorderCameraSettingsResetLabel),
          100,
        );
        await tester.pump();
        await tester.tap(find.text(l10n.videoRecorderCameraSettingsResetLabel));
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
    });
  });
}
