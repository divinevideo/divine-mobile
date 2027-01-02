import 'dart:ui' show Tristate;

import 'package:bloc_test/bloc_test.dart';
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
import 'package:openvine/models/video_recorder/ghost_frame_mode.dart';
import 'package:openvine/models/video_recorder/video_recorder_state.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/widgets/video_recorder/modes/classic/video_recorder_classic_actions_bottom.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(VideoRecorderClassicActionsBottom, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockVideoRecorderBloc recorderBloc;

    setUp(() {
      recorderBloc = _MockVideoRecorderBloc();
      when(() => recorderBloc.isClosed).thenReturn(false);
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          isCameraInitialized: true,
          canRecord: true,
        ),
      );
    });

    Widget buildWidget({
      VideoRecorderState recordingState = VideoRecorderState.idle,
      bool isStartingRecording = false,
      bool isStoppingRecording = false,
      GhostFrameMode ghostFrameMode = GhostFrameMode.off,
      bool showGridLines = false,
      bool isFrontCamera = false,
      bool canSwitchCamera = true,
      bool isSwitchingCamera = false,
      bool isFlippingCamera = false,
    }) {
      when(() => recorderBloc.state).thenReturn(
        VideoRecorderBlocState(
          recordingState: recordingState,
          isStartingRecording: isStartingRecording,
          isStoppingRecording: isStoppingRecording,
          isCameraInitialized: true,
          canRecord: true,
          ghostFrameMode: ghostFrameMode,
          showGridLines: showGridLines,
          isFrontCamera: isFrontCamera,
          canSwitchCamera: canSwitchCamera,
          isSwitchingCamera: isSwitchingCamera,
          isFlippingCamera: isFlippingCamera,
        ),
      );
      return ProviderScope(
        overrides: [
          clipManagerProvider.overrideWith(_TestClipManagerNotifier.new),
        ],
        child: BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoRecorderClassicActionsBottom()),
          ),
        ),
      );
    }

    bool slashOf(WidgetTester tester, DivineIconName icon) => tester
        .widget<DivineIconButton>(
          find.byWidgetPredicate(
            (w) => w is DivineIconButton && w.icon == icon,
          ),
        )
        .slashed!;

    group('renders', () {
      testWidgets('renders $VideoRecorderClassicActionsBottom', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(VideoRecorderClassicActionsBottom), findsOneWidget);
      });

      testWidgets('renders four action buttons', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(DivineIconButton), findsNWidgets(4));
      });
    });

    group('interactions', () {
      testWidgets('the gear opens the camera settings', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.videoRecorderOpenCameraSettingsLabel),
        );
        await tester.pump();

        verify(
          () => recorderBloc.add(const VideoRecorderCameraSettingsOpened()),
        ).called(1);
      });
    });

    group('visibility', () {
      testWidgets('is fully opaque when not recording', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        final opacity = tester.widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byType(Row),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        );
        expect(opacity.opacity, equals(1));
      });

      testWidgets('fades out when recording', (tester) async {
        await tester.pumpWidget(
          buildWidget(recordingState: VideoRecorderState.recording),
        );
        await tester.pumpAndSettle();

        final opacity = tester.widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byType(Row),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        );
        expect(opacity.opacity, equals(0));
      });
    });

    group('semantics', () {
      testWidgets('announces which camera is active', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildWidget(isFrontCamera: true));
        await tester.pumpAndSettle();

        final node = tester.getSemantics(
          find.bySemanticsLabel(l10n.videoRecorderSwitchCameraLabel),
        );
        expect(node.value, equals(l10n.videoRecorderCameraValueFront));

        handle.dispose();
      });

      testWidgets('announces the grid overlay as toggled when on', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildWidget(showGridLines: true));
        await tester.pumpAndSettle();

        final node = tester.getSemantics(
          find.bySemanticsLabel(l10n.videoRecorderToggleGridLabel),
        );
        expect(node.flagsCollection.isToggled, Tristate.isTrue);

        handle.dispose();
      });

      testWidgets('strikes the grid and ghost through while they are off', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(slashOf(tester, DivineIconName.gridNine), isTrue);
        expect(slashOf(tester, DivineIconName.ghost), isTrue);
      });

      testWidgets('shows the grid and ghost without a slash while on', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            showGridLines: true,
            ghostFrameMode: GhostFrameMode.lastTake,
          ),
        );
        await tester.pumpAndSettle();

        expect(slashOf(tester, DivineIconName.gridNine), isFalse);
        expect(slashOf(tester, DivineIconName.ghost), isFalse);
      });

      DivineIconButton flipButton(WidgetTester tester) =>
          tester.widget<DivineIconButton>(
            find.byWidgetPredicate(
              (w) =>
                  w is DivineIconButton &&
                  w.icon == DivineIconName.arrowsCounterClockwise,
            ),
          );

      testWidgets('spins the flip arrows counter-clockwise while flipping', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(isSwitchingCamera: true, isFlippingCamera: true),
        );
        await tester.pumpAndSettle();

        expect(flipButton(tester).spin, isTrue);
        expect(flipButton(tester).spinTurns, isNegative);
      });

      testWidgets('keeps the flip arrows still for a rebind on the same lens', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(isSwitchingCamera: true));
        await tester.pumpAndSettle();

        expect(flipButton(tester).spin, isFalse);
      });

      testWidgets('announces the ghost frame as untoggled when off', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        final node = tester.getSemantics(
          find.bySemanticsLabel(l10n.videoRecorderRailGhostFrameLabel),
        );
        expect(node.flagsCollection.isToggled, Tristate.isFalse);
        expect(node.value, l10n.videoRecorderGhostFrameOff);

        handle.dispose();
      });

      // The Maestro classic flow drives this row by identifier
      // (e2e/maestro/tests/classicModeControls.yaml). Dropping one is
      // invisible to every other test here — the labels and toggled flags
      // above would still be correct — and only surfaces on a manual E2E run,
      // since that lane is not part of CI.
      testWidgets('exposes an E2E identifier on every action', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        for (final identifier in const [
          SemanticIds.cameraSwitchCameraButton,
          SemanticIds.cameraGridButton,
          SemanticIds.cameraGhostFrameButton,
        ]) {
          expect(
            find.bySemanticsIdentifier(identifier),
            findsOneWidget,
            reason: 'missing E2E anchor: $identifier',
          );
        }

        handle.dispose();
      });
    });

    group('interactions', () {
      testWidgets('switches the camera when the flip button is tapped', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.byType(DivineIconButton).first);
        await tester.pump();

        verify(
          () => recorderBloc.add(const VideoRecorderCameraSwitched()),
        ).called(1);
      });

      // The row only fades out while recording, and a fully transparent
      // button still takes taps. A flip mid-take ends it without a clip.
      testWidgets('ignores taps on the hidden actions while recording', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(recordingState: VideoRecorderState.recording),
        );
        await tester.pumpAndSettle();

        for (var i = 0; i < 3; i++) {
          await tester.tap(
            find.byType(DivineIconButton).at(i),
            warnIfMissed: false,
          );
          await tester.pump();
        }

        verifyNever(
          () => recorderBloc.add(const VideoRecorderCameraSwitched()),
        );
        verifyNever(
          () => recorderBloc.add(const VideoRecorderGridLinesToggled()),
        );
        expect(find.text(l10n.videoRecorderGhostFrameLoopStart), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
      });

      // Before the native start, and while an auto-stopped clip is finalized
      // after the recorder already reads idle, the row is still visible but
      // the recorder refuses a flip.
      for (final (phase, starting, stopping) in [
        ('starting', true, false),
        ('being finalized', false, true),
      ]) {
        testWidgets('disables the flip button while a take is $phase', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              isStartingRecording: starting,
              isStoppingRecording: stopping,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.byType(DivineIconButton).first,
            warnIfMissed: false,
          );
          await tester.pump();

          verifyNever(
            () => recorderBloc.add(const VideoRecorderCameraSwitched()),
          );
        });
      }

      testWidgets('disables the flip button when the camera cannot switch', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(canSwitchCamera: false));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byType(DivineIconButton).first,
          warnIfMissed: false,
        );
        await tester.pump();

        verifyNever(
          () => recorderBloc.add(const VideoRecorderCameraSwitched()),
        );
      });

      testWidgets('opens the ghost menu and sets the frame picked', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is DivineIconButton && w.icon == DivineIconName.ghost,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.videoRecorderGhostFrameLastTake));
        await tester.pumpAndSettle();

        verify(
          () => recorderBloc.add(
            const VideoRecorderGhostFrameModeSet(GhostFrameMode.lastTake),
          ),
        ).called(1);
        expect(find.byType(SnackBar), findsNothing);
      });
    });
  });
}

class _TestClipManagerNotifier extends ClipManagerNotifier {
  @override
  ClipManagerState build() {
    return ClipManagerState();
  }
}
