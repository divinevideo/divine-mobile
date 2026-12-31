import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_camera/divine_camera.dart'
    show CameraPictureCapabilities, DivineVideoStabilizationMode;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_state.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_capture_actions.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_capture_stack.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_capture_top_bar.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_filter_strip.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_camera_curtain.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_camera_preview.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_record_button.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(VideoRecorderCaptureStack, () {
    late _MockVideoRecorderBloc recorderBloc;
    late SharedPreferences testPrefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      testPrefs = await SharedPreferences.getInstance();
      recorderBloc = _MockVideoRecorderBloc();
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          isCameraInitialized: true,
          canRecord: true,
        ),
      );
    });

    Widget buildWidget({
      VideoRecorderState recordingState = VideoRecorderState.idle,
      List<DivineVideoClip>? clips,
      bool fromEditor = false,
      VideoRecorderMode recorderMode = VideoRecorderMode.capture,
      List<String> stopMotionFrames = const [],
      bool showsEveryRailControl = false,
      bool showFilters = false,
      TextDirection direction = TextDirection.ltr,
    }) {
      when(() => recorderBloc.state).thenReturn(
        VideoRecorderBlocState(
          recordingState: recordingState,
          isCameraInitialized: true,
          canRecord: true,
          recorderMode: recorderMode,
          stopMotionFrames: stopMotionFrames,
          showFilters: showFilters,
          isActionRailExpanded: showsEveryRailControl,
          isVideoStabilizationSupported: showsEveryRailControl,
          availableVideoStabilizationModes: const [
            DivineVideoStabilizationMode.off,
            DivineVideoStabilizationMode.standard,
          ],
          isLiveChromaKeySupported: showsEveryRailControl,
          isDualCameraSupported: showsEveryRailControl,
          pictureCapabilities: showsEveryRailControl
              ? const CameraPictureCapabilities(isFocusLockSupported: true)
              : const CameraPictureCapabilities(),
        ),
      );

      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(testPrefs),
          clipManagerProvider.overrideWith(
            () => _TestClipManagerNotifier(clips: clips ?? []),
          ),
        ],
        child: BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Directionality(
                textDirection: direction,
                child: VideoRecorderCaptureStack(fromEditor: fromEditor),
              ),
            ),
          ),
        ),
      );
    }

    // The real (non-dummy) undo button is the trash icon button with a live
    // onPressed; the sibling placeholder passes onPressed: null.
    final undoButtonFinder = find.byWidgetPredicate(
      (w) =>
          w is DivineIconButton &&
          w.icon == DivineIconName.trash &&
          w.onPressed != null,
    );

    group('renders', () {
      testWidgets('renders $VideoRecorderCaptureStack', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(VideoRecorderCaptureStack), findsOneWidget);
      });

      testWidgets('renders $VideoRecorderCameraPreview', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(VideoRecorderCameraPreview), findsOneWidget);
      });

      testWidgets('renders $RecordButton', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(RecordButton), findsOneWidget);
      });

      testWidgets('opens the camera around the record button', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        final curtain = find.byType(VideoRecorderCameraCurtain);
        expect(
          tester.getCenter(curtain) +
              tester.widget<VideoRecorderCameraCurtain>(curtain).shutterOffset,
          equals(tester.getCenter(find.byType(RecordButton))),
        );
      });

      testWidgets('renders $VideoRecorderCaptureTopBar', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(VideoRecorderCaptureTopBar), findsOneWidget);
      });
    });

    group('undo button', () {
      testWidgets('undo button is hidden when no clips', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        // Undo button is wrapped in AnimatedOpacity with opacity 0
        final opacities = tester
            .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
            .toList();
        expect(opacities.any((o) => o.opacity == 0), isTrue);
      });

      testWidgets('undo button is visible when clips exist and not recording', (
        tester,
      ) async {
        final clips = [
          DivineVideoClip(
            id: 'clip1',
            video: EditorVideo.file('/test/clip1.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        ];

        await tester.pumpWidget(buildWidget(clips: clips));
        await tester.pumpAndSettle();

        // AnimatedOpacity around undo button should be 1
        final opacities = tester
            .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
            .toList();
        expect(opacities.any((o) => o.opacity == 1), isTrue);
      });

      // Anchor for the Maestro capture-mode flow, which deletes the recorded
      // clip by id as its teardown (e2e/maestro/tests/captureModeDeleteClip
      // .yaml). Nothing else in this file would notice the id going missing.
      testWidgets('exposes an E2E identifier on the undo button', (
        tester,
      ) async {
        final clips = [
          DivineVideoClip(
            id: 'clip1',
            video: EditorVideo.file('/test/clip1.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        ];

        await tester.pumpWidget(buildWidget(clips: clips));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier(SemanticIds.cameraDeleteClipButton),
          findsOneWidget,
        );
      });

      testWidgets('undo button is hidden during recording even with clips', (
        tester,
      ) async {
        final clips = [
          DivineVideoClip(
            id: 'clip1',
            video: EditorVideo.file('/test/clip1.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        ];

        await tester.pumpWidget(
          buildWidget(
            recordingState: VideoRecorderState.recording,
            clips: clips,
          ),
        );
        await tester.pumpAndSettle();

        // Should have opacity 0 for the undo button
        final opacities = tester
            .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
            .toList();
        expect(opacities.any((o) => o.opacity == 0), isTrue);
      });

      testWidgets(
        'invisible undo button ignores taps in editor-hosted recorder',
        (tester) async {
          await tester.pumpWidget(
            buildWidget(
              fromEditor: true,
              recorderMode: VideoRecorderMode.stopMotion,
              stopMotionFrames: const ['/test/frame1.jpg'],
            ),
          );
          await tester.pumpAndSettle();

          // Hidden (opacity 0) but present; tap must not reach onPressed.
          await tester.tap(undoButtonFinder, warnIfMissed: false);
          await tester.pump();

          verifyNever(
            () => recorderBloc.add(const VideoRecorderStopMotionFrameUndone()),
          );
        },
      );

      testWidgets(
        'visible undo button deletes the last still when tapped',
        (tester) async {
          await tester.pumpWidget(
            buildWidget(
              recorderMode: VideoRecorderMode.stopMotion,
              stopMotionFrames: const ['/test/frame1.jpg'],
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(undoButtonFinder);
          await tester.pump();

          verify(
            () => recorderBloc.add(const VideoRecorderStopMotionFrameUndone()),
          ).called(1);
        },
      );
    });

    group('layout', () {
      testWidgets('uses SafeArea', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(SafeArea), findsWidgets);
      });

      testWidgets('uses Stack for layering', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(Stack), findsWidgets);
      });

      testWidgets('$RecordButton is horizontally centered', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        final stackRect = tester.getRect(
          find.byType(VideoRecorderCaptureStack),
        );
        final recordButtonRect = tester.getRect(find.byType(RecordButton));

        expect(recordButtonRect.center.dx, closeTo(stackRect.center.dx, 2.0));
      });

      // An iPhone SE leaves about 555px for the viewfinder; the unfolded rail
      // needs 544px, so it used to slide under the top bar's next button.
      testWidgets('keeps the unfolded rail below the top bar on a short '
          'screen', (tester) async {
        tester.view.physicalSize = const Size(375, 555);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(buildWidget(showsEveryRailControl: true));
        await tester.pumpAndSettle();

        final rail = find.descendant(
          of: find.byType(VideoRecorderCaptureActions),
          matching: find.byType(SingleChildScrollView),
        );
        final topBar = tester.getRect(find.byType(VideoRecorderCaptureTopBar));

        expect(tester.getRect(rail).top, greaterThan(topBar.bottom));
        expect(
          tester
              .state<ScrollableState>(
                find.descendant(of: rail, matching: find.byType(Scrollable)),
              )
              .position
              .maxScrollExtent,
          greaterThan(0),
          reason: 'the controls that do not fit scroll into view',
        );
      });
    });

    group('filters', () {
      testWidgets('runs the filter strip through the record button, edge to '
          'edge', (tester) async {
        tester.view.physicalSize = const Size(400, 860);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(buildWidget(showFilters: true));
        await tester.pumpAndSettle();

        final strip = tester.getRect(
          find.descendant(
            of: find.byType(VideoRecorderFilterStrip),
            matching: find.byType(ListView),
          ),
        );
        final recordButton = tester.getRect(find.byType(RecordButton));

        expect(strip.center, recordButton.center);
        expect(strip.left, 0);
        expect(strip.right, 400);
        expect(
          tester.getCenter(find.byType(VideoRecorderFilterButtonPreview)),
          recordButton.center,
        );
      });

      testWidgets('keeps the options button tappable on a short RTL screen', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(375, 456);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final clips = [
          DivineVideoClip(
            id: 'clip1',
            video: EditorVideo.file('/test/clip1.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        ];
        await tester.pumpWidget(
          buildWidget(
            clips: clips,
            showFilters: true,
            direction: TextDirection.rtl,
          ),
        );
        await tester.pumpAndSettle();

        final options = find.bySemanticsIdentifier(
          SemanticIds.cameraRailOptionsButton,
        );
        expect(options, findsOneWidget);
        await tester.tapAt(tester.getCenter(options));
        await tester.pump();
        verify(() => recorderBloc.add(const VideoRecorderActionRailToggled()))
            .called(1);
      });

      testWidgets('moves the delete button above the filter strip', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(400, 860);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final clips = [
          DivineVideoClip(
            id: 'clip1',
            video: EditorVideo.file('/test/clip1.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        ];
        await tester.pumpWidget(buildWidget(clips: clips, showFilters: true));
        await tester.pumpAndSettle();

        final deleteButton = tester.getRect(
          find.bySemanticsIdentifier(SemanticIds.cameraDeleteClipButton),
        );
        final strip = tester.getRect(
          find.descendant(
            of: find.byType(VideoRecorderFilterStrip),
            matching: find.byType(ListView),
          ),
        );

        expect(deleteButton.bottom, lessThanOrEqualTo(strip.top));
        expect(deleteButton.left, 20);
      });

      testWidgets('leaves the rail its full height', (tester) async {
        tester.view.physicalSize = const Size(375, 555);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        Rect rail() => tester.getRect(find.byType(VideoRecorderCaptureActions));

        await tester.pumpWidget(buildWidget(showsEveryRailControl: true));
        await tester.pumpAndSettle();
        final withoutFilters = rail();
        // The unfolded rail reaches down beside where the strip sits.
        expect(
          withoutFilters.bottom,
          greaterThan(555 - (24 + 96 + 12) - VideoRecorderFilterStrip.extent),
        );
        await tester.pumpWidget(
          buildWidget(showsEveryRailControl: true, showFilters: true),
        );
        await tester.pumpAndSettle();

        expect(rail(), withoutFilters);
      });

      testWidgets('shows no strip while the filters are off', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(VideoRecorderFilterStrip),
            matching: find.byType(ListView),
          ),
          findsNothing,
        );
      });
    });

    group('stop-motion assemble', () {
      testWidgets(
        'shows a DivineSnackbarContainer error when assembly fails',
        (tester) async {
          final states = StreamController<VideoRecorderBlocState>.broadcast();
          addTearDown(states.close);

          final widget = buildWidget();
          // whenListen overrides the state stub from buildWidget so the
          // BlocConsumer reacts to the emitted status transition.
          whenListen(
            recorderBloc,
            states.stream,
            initialState: const VideoRecorderBlocState(
              isCameraInitialized: true,
              canRecord: true,
            ),
          );
          await tester.pumpWidget(widget);
          await tester.pump();

          states.add(
            const VideoRecorderBlocState(
              isCameraInitialized: true,
              canRecord: true,
              stopMotionStatus: StopMotionStatus.failure,
            ),
          );
          await tester.pump();
          await tester.pump();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            find.widgetWithText(
              DivineSnackbarContainer,
              l10n.videoRecorderStopMotionAssembleFailed,
            ),
            findsOneWidget,
          );
          final container = tester.widget<DivineSnackbarContainer>(
            find.byType(DivineSnackbarContainer),
          );
          expect(container.error, isTrue);
        },
      );
    });
  });
}

class _TestClipManagerNotifier extends ClipManagerNotifier {
  _TestClipManagerNotifier({required this.clips});

  @override
  final List<DivineVideoClip> clips;

  @override
  ClipManagerState build() {
    return ClipManagerState(clips: clips);
  }
}
