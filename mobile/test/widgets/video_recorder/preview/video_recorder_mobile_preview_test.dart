import 'package:bloc_test/bloc_test.dart';
import 'package:divine_camera/divine_camera.dart';
import 'package:divine_camera/divine_camera_platform_interface.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_mobile_preview.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

/// Reports an initialized camera so [CameraPreviewWidget] renders its live
/// texture and gesture detector. Without this it falls back to `loadingWidget`,
/// which contributes no semantics at all — and then nothing in this file can
/// tell an excluded preview from an unexcluded one.
class _FakeCameraPlatform extends DivineCameraPlatform {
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
    return const CameraState(isInitialized: true, textureId: 1);
  }

  @override
  Widget buildPreview(int textureId) => Texture(textureId: textureId);

  @override
  Future<void> disposeCamera() async {}
}

void main() {
  group(VideoRecorderMobilePreview, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final initialPlatform = DivineCameraPlatform.instance;

    late _MockVideoRecorderBloc recorderBloc;

    setUpAll(() {
      registerFallbackValue(const VideoRecorderCaptureFilterStepped(0));
    });

    setUp(() async {
      recorderBloc = _MockVideoRecorderBloc();
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(),
      );
      DivineCameraPlatform.instance = _FakeCameraPlatform();
      await DivineCamera.instance.initialize();
    });

    tearDown(() async {
      // Restore both process globals: the camera singleton's state and the
      // platform instance. Either one left mutated leaks into every later
      // suite in the merged isolate.
      await DivineCamera.instance.dispose();
      DivineCameraPlatform.instance = initialPlatform;
    });

    Widget buildSubject({
      required bool enableTapToFocus,
      bool enableFilterSwipe = false,
    }) {
      return BlocProvider<VideoRecorderBloc>.value(
        value: recorderBloc,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoRecorderMobilePreview(
              enableTapToFocus: enableTapToFocus,
              enableFilterSwipe: enableFilterSwipe,
            ),
          ),
        ),
      );
    }

    /// The stops a screen reader would land on, narrowed to the tappable ones.
    Iterable<SemanticsNode> tappableStops(WidgetTester tester) {
      return tester.semantics.simulatedAccessibilityTraversal().where(
        (n) => n.getSemanticsData().hasAction(SemanticsAction.tap),
      );
    }

    testWidgets('describes the camera preview and tap-to-focus action', (
      tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(buildSubject(enableTapToFocus: true));

        expect(tester.widget<Texture>(find.byType(Texture)).textureId, 1);
        final node = tester.getSemantics(
          find.bySemanticsLabel(l10n.videoRecorderCameraPreviewLabel),
        );
        final data = node.getSemanticsData();

        expect(data.label, l10n.videoRecorderCameraPreviewLabel);
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        expect(
          node.hintOverrides?.onTapHint,
          l10n.videoRecorderCameraPreviewFocusHint,
        );

        // The preview's own gesture detector is excluded, so the labeled node
        // is the only tappable stop — the reader gets one, not two.
        expect(tappableStops(tester), hasLength(1));

        node.owner!.performAction(node.id, SemanticsAction.tap);
        verify(
          () => recorderBloc.add(
            const VideoRecorderFocusPointSet(Offset(0.5, 0.5)),
          ),
        ).called(1);
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets('is not a traversal stop when tap-to-focus is disabled', (
      tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(buildSubject(enableTapToFocus: false));

        expect(
          find.bySemanticsLabel(l10n.videoRecorderCameraPreviewLabel),
          findsNothing,
        );
        // An inert preview still builds a tappable gesture detector, so this
        // fails the moment the ExcludeSemantics around it is dropped.
        expect(tappableStops(tester), isEmpty);
      } finally {
        semanticsHandle.dispose();
      }
    });
    group('filter swipe', () {
      final preview = find.byType(CameraPreviewWidget);

      setUp(() {
        when(
          () => recorderBloc.state,
        ).thenReturn(const VideoRecorderBlocState(showFilters: true));
      });

      testWidgets('steps the filter on a sideways swipe', (tester) async {
        await tester.pumpWidget(
          buildSubject(enableTapToFocus: true, enableFilterSwipe: true),
        );

        await tester.drag(preview, const Offset(-150, 0));
        await tester.drag(preview, const Offset(150, 0));

        verify(
          () => recorderBloc.add(const VideoRecorderCaptureFilterStepped(1)),
        ).called(1);
        verify(
          () => recorderBloc.add(const VideoRecorderCaptureFilterStepped(-1)),
        ).called(1);
      });

      testWidgets('leaves the filter alone in a mode without filters', (
        tester,
      ) async {
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            showFilters: true,
          ),
        );
        await tester.pumpWidget(
          buildSubject(enableTapToFocus: true, enableFilterSwipe: true),
        );

        await tester.drag(preview, const Offset(-150, 0));

        verifyNever(
          () => recorderBloc.add(
            any(that: isA<VideoRecorderCaptureFilterStepped>()),
          ),
        );
      });

      testWidgets('leaves the filter alone while the filters are off', (
        tester,
      ) async {
        when(
          () => recorderBloc.state,
        ).thenReturn(const VideoRecorderBlocState());
        await tester.pumpWidget(
          buildSubject(enableTapToFocus: true, enableFilterSwipe: true),
        );

        await tester.drag(preview, const Offset(-150, 0));

        verifyNever(
          () => recorderBloc.add(
            any(that: isA<VideoRecorderCaptureFilterStepped>()),
          ),
        );
      });

      testWidgets('leaves the filter alone where swiping is off', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(enableTapToFocus: true));

        await tester.drag(preview, const Offset(-150, 0));

        verifyNever(
          () => recorderBloc.add(
            any(that: isA<VideoRecorderCaptureFilterStepped>()),
          ),
        );
      });

      testWidgets('offers screen readers the next and previous filter', (
        tester,
      ) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            buildSubject(enableTapToFocus: true, enableFilterSwipe: true),
          );

          final node = tester.getSemantics(
            find.bySemanticsLabel(l10n.videoRecorderCameraPreviewLabel),
          );
          // The tap hint is a custom action too, one without a label.
          final actions = {
            for (final id in node.getSemanticsData().customSemanticsActionIds!)
              ?CustomSemanticsAction.getAction(id)!.label: id,
          };
          expect(actions.keys, {
            l10n.videoRecorderNextFilterAction,
            l10n.videoRecorderPreviousFilterAction,
          });

          node.owner!.performAction(
            node.id,
            SemanticsAction.customAction,
            actions[l10n.videoRecorderNextFilterAction],
          );
          verify(
            () => recorderBloc.add(const VideoRecorderCaptureFilterStepped(1)),
          ).called(1);
        } finally {
          semanticsHandle.dispose();
        }
      });
    });
  });
}
