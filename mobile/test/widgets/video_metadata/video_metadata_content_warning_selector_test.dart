import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:divine_ui/divine_ui.dart';
import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_content_warning_selector.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_selection_tile.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show CompleteParameters;
import 'package:pro_video_editor/pro_video_editor.dart'
    show ClipTransition, ClipTransitionType, EditorVideo, VideoEffect;

import '../../helpers/go_router.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoMetadataContentWarningSelector, () {
    late MockGoRouter mockGoRouter;

    setUp(() {
      mockGoRouter = MockGoRouter();
      when(mockGoRouter.canPop).thenReturn(true);
      when(() => mockGoRouter.pop<Object?>(any())).thenAnswer((_) async {});
      when(
        () => mockGoRouter.pop<Set<ContentLabel>>(any()),
      ).thenAnswer((_) async {});
    });

    Widget buildWidget({
      VideoEditorProviderState? state,
      _MockVideoEditorNotifier? notifier,
      List<DivineVideoClip> clips = const [],
    }) {
      return ProviderScope(
        overrides: [
          clipManagerProvider.overrideWith(() => _ClipManagerNotifier(clips)),
          videoEditorProvider.overrideWith(
            () =>
                notifier ??
                _MockVideoEditorNotifier(state ?? VideoEditorProviderState()),
          ),
        ],
        child: MockGoRouterProvider(
          goRouter: mockGoRouter,
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataContentWarningSelector()),
          ),
        ),
      );
    }

    testWidgets('renders $VideoMetadataContentWarningSelector', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(VideoMetadataContentWarningSelector), findsOneWidget);
    });

    testWidgets('renders $VideoMetadataSelectionTile', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(VideoMetadataSelectionTile), findsOneWidget);
    });

    testWidgets('shows empty value when no content warnings are selected', (
      tester,
    ) async {
      await tester.pumpWidget(buildWidget());

      expect(find.text(l10n.contentWarningNone), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is EditableText && w.controller.text.isEmpty,
        ),
        findsOneWidget,
      );
    });

    testWidgets('displays content warning label', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is DivineTextField &&
              w.labelText == l10n.videoMetadataContentWarningLabel,
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows warning name when one content warning is selected', (
      tester,
    ) async {
      final state = VideoEditorProviderState(
        contentWarnings: {ContentLabel.nudity},
      );
      await tester.pumpWidget(buildWidget(state: state));

      expect(find.text('Nudity'), findsOneWidget);
    });

    testWidgets(
      'shows comma-joined names when multiple warnings are selected',
      (tester) async {
        final state = VideoEditorProviderState(
          contentWarnings: {ContentLabel.nudity, ContentLabel.violence},
        );
        await tester.pumpWidget(buildWidget(state: state));

        // The displayed text combines both labels. Since Set iteration order
        // follows enum declaration order, "Nudity" comes before "Violence".
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is EditableText &&
                w.controller.text.contains('Nudity') &&
                w.controller.text.contains('Violence'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('opens bottom sheet when tapped', (tester) async {
      await tester.pumpWidget(buildWidget());

      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoMetadataSelectContentWarningsSemanticLabel,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.videoMetadataContentWarnings), findsOneWidget);
    });

    testWidgets('bottom sheet shows all ContentLabel options', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(buildWidget());

      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoMetadataSelectContentWarningsSemanticLabel,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nudity'), findsOneWidget);
      expect(find.text('Violence'), findsOneWidget);
      expect(find.text('Alcohol'), findsOneWidget);
    });

    testWidgets('bottom sheet header describes cancel and apply actions', (
      tester,
    ) async {
      await tester.pumpWidget(buildWidget());

      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoMetadataSelectContentWarningsSemanticLabel,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(
          l10n.videoMetadataContentWarningsPickerCancelSemanticLabel,
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          l10n.videoMetadataContentWarningsPickerConfirmSemanticLabel,
        ),
        findsOneWidget,
      );
    });

    testWidgets('tapping confirm button pops with selected labels', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(buildWidget());

      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoMetadataSelectContentWarningsSemanticLabel,
        ),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      // Tap "Nudity" in the list.
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Nudity'),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the check (confirm) icon button.
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byWidgetPredicate(
            (w) => w is DivineIconButton && w.icon == DivineIconName.check,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The bottom sheet pops via go_router with the selected labels.
      verify(() => mockGoRouter.pop<Set<ContentLabel>>(any())).called(1);
    });

    testWidgets('can clear all selected content warnings', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;

      final state = VideoEditorProviderState(
        contentWarnings: {ContentLabel.nudity},
      );
      await tester.pumpWidget(buildWidget(state: state));

      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoMetadataSelectContentWarningsSemanticLabel,
        ),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Nudity'),
        ),
      );
      await tester.pumpAndSettle();

      final confirmButton = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byWidgetPredicate(
          (w) => w is DivineIconButton && w.icon == DivineIconName.check,
        ),
      );
      expect(
        tester.widget<DivineIconButton>(confirmButton).onPressed,
        isNotNull,
      );

      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      verify(
        () => mockGoRouter.pop<Set<ContentLabel>>(<ContentLabel>{}),
      ).called(1);
    });

    testWidgets('announces each option as a checkbox with its checked state', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(buildWidget());

      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoMetadataSelectContentWarningsSemanticLabel,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text('Nudity')),
        isSemantics(
          // The label rides up from the child Text rather than being repeated
          // in `label:`, so it cannot drift from the rendered string.
          label: 'Nudity',
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: true,
        ),
      );

      await tester.tap(find.text('Nudity'));
      await tester.pump();

      expect(
        tester.getSemantics(find.text('Nudity')),
        isSemantics(label: 'Nudity', hasCheckedState: true, isChecked: true),
      );

      handle.dispose();
    });

    group('with a flashing video effect', () {
      final state = VideoEditorProviderState(
        contentWarnings: {ContentLabel.nudity},
        editorEditingParameters: CompleteParameters(
          meta: {
            VideoEditorConstants.effectsStateHistoryKey: [
              const VideoEffect.strobe().toMap(),
            ],
          },
          blur: 0,
          originalImageSize: const Size(1080, 1920),
          temporaryDecodedImageSize: const Size(1080, 1920),
          bodySize: const Size(400, 800),
          editorSize: const Size(400, 800),
          matrixFilterList: const [],
          matrixTuneAdjustmentsList: const [],
          startTime: null,
          endTime: null,
          cropWidth: null,
          cropHeight: null,
          rotateTurns: 0,
          cropX: null,
          cropY: null,
          flipX: false,
          flipY: false,
          image: Uint8List(0),
          isTransformed: false,
          layers: const [],
        ),
      );

      testWidgets('shows flashing lights next to the picks', (tester) async {
        await tester.pumpWidget(buildWidget(state: state));

        expect(
          find.byWidgetPredicate(
            (w) =>
                w is EditableText &&
                w.controller.text.contains(l10n.contentLabelFlashingLights) &&
                w.controller.text.contains(l10n.contentLabelNudity),
          ),
          findsOneWidget,
        );
      });

      testWidgets('locks flashing lights on and keeps it out of the picks', (
        tester,
      ) async {
        addTearDown(tester.view.reset);
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1;

        await tester.pumpWidget(buildWidget(state: state));
        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoMetadataSelectContentWarningsSemanticLabel,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoMetadataContentWarningRequiredByEffect),
          findsOneWidget,
        );
        final checked = find.byWidgetPredicate(
          (w) =>
              w is DivineSpriteCheckbox &&
              w.state == DivineCheckboxState.selected,
        );
        expect(checked, findsNWidgets(2));

        await tester.tap(find.text(l10n.contentLabelFlashingLights));
        await tester.pump();
        expect(checked, findsNWidgets(2));

        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byWidgetPredicate(
              (w) => w is DivineIconButton && w.icon == DivineIconName.check,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verify(
          () => mockGoRouter.pop<Set<ContentLabel>>({ContentLabel.nudity}),
        ).called(1);
      });
    });

    group('with a flash transition', () {
      final clips = [
        for (final id in ['a', 'b'])
          DivineVideoClip(
            id: id,
            video: EditorVideo.file(File('/tmp/$id.mp4')),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            transition: id == 'a'
                ? const ClipTransition(type: ClipTransitionType.flash)
                : null,
          ),
      ];

      testWidgets('shows flashing lights as the value', (tester) async {
        await tester.pumpWidget(buildWidget(clips: clips));

        expect(
          find.byWidgetPredicate(
            (w) =>
                w is EditableText &&
                w.controller.text == l10n.contentLabelFlashingLights,
          ),
          findsOneWidget,
        );
      });

      testWidgets('locks flashing lights on until the render is measured', (
        tester,
      ) async {
        addTearDown(tester.view.reset);
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1;

        await tester.pumpWidget(buildWidget(clips: clips));
        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoMetadataSelectContentWarningsSemanticLabel,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoMetadataContentWarningRequiredByEffect),
          findsOneWidget,
        );
      });
    });

    group('with a render the flash check flagged', () {
      final state = VideoEditorProviderState(
        finalRenderedClip: DivineVideoClip(
          id: 'render',
          video: EditorVideo.file(File('/tmp/render.mp4')),
          duration: const Duration(seconds: 6),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          flashCheck: const ClipFlashCheck(kind: FlashKind.general),
        ),
      );

      testWidgets('shows flashing lights as the value', (tester) async {
        await tester.pumpWidget(buildWidget(state: state));

        expect(
          find.byWidgetPredicate(
            (w) =>
                w is EditableText &&
                w.controller.text == l10n.contentLabelFlashingLights,
          ),
          findsOneWidget,
        );
      });

      testWidgets('locks flashing lights on and says the video flashes', (
        tester,
      ) async {
        addTearDown(tester.view.reset);
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1;

        await tester.pumpWidget(buildWidget(state: state));
        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoMetadataSelectContentWarningsSemanticLabel,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoMetadataContentWarningRequiredByFlashing),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoMetadataContentWarningRequiredByEffect),
          findsNothing,
        );
        final checked = find.byWidgetPredicate(
          (w) =>
              w is DivineSpriteCheckbox &&
              w.state == DivineCheckboxState.selected,
        );
        expect(checked, findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text(l10n.contentLabelFlashingLights),
          ),
        );
        await tester.pump();
        expect(checked, findsOneWidget);
      });
    });

    testWidgets('tapping an option toggles its checkbox state', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(buildWidget());

      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoMetadataSelectContentWarningsSemanticLabel,
        ),
      );
      await tester.pumpAndSettle();

      final unchecked = find.byWidgetPredicate(
        (w) =>
            w is DivineSpriteCheckbox &&
            w.state == DivineCheckboxState.unselected,
      );
      expect(unchecked, findsWidgets);

      // Tap the first label ("Nudity").
      await tester.tap(find.text('Nudity'));
      await tester.pump();

      final checked = find.byWidgetPredicate(
        (w) =>
            w is DivineSpriteCheckbox &&
            w.state == DivineCheckboxState.selected,
      );
      expect(checked, findsOneWidget);
    });

    group('when editing a published post with flashing lights (#11891)', () {
      VideoEditorProviderState publishedState({
        Set<ContentLabel> warnings = const {ContentLabel.flashingLights},
        bool hadFlashingLights = true,
        ClipFlashCheck? publishedFlashCheck,
      }) => VideoEditorProviderState(
        publishedVideoId: 'published-id',
        publishedVideoUrl: 'https://cdn.example.com/video.mp4',
        publishedHadFlashingLightsWarning: hadFlashingLights,
        publishedFlashCheck: publishedFlashCheck,
        contentWarnings: warnings,
      );

      testWidgets(
        'reruns the flash check when unticking and locks the warning if it '
        'still flashes',
        (tester) async {
          addTearDown(tester.view.reset);
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 1;

          final completer = Completer<ClipFlashCheck?>();
          final notifier = _MockVideoEditorNotifier(
            publishedState(),
            onCheckPublishedFlashes: ({isCancelled}) => completer.future,
          );

          await tester.pumpWidget(buildWidget(notifier: notifier));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoMetadataSelectContentWarningsSemanticLabel,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.text(l10n.contentLabelFlashingLights),
            ),
          );
          await tester.pump();

          // Shows checking note, spinner, and disables confirm while running.
          expect(
            find.text(l10n.videoMetadataContentWarningCheckingFlashing),
            findsOneWidget,
          );
          expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
          final confirmWhileChecking = tester.widget<DivineIconButton>(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          expect(confirmWhileChecking.onPressed, isNull);

          // Check reports flashing -> keeps warning on and locks it.
          completer.complete(const ClipFlashCheck(kind: FlashKind.general));
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.videoMetadataContentWarningRequiredByFlashing),
            findsOneWidget,
          );
          final checked = find.byWidgetPredicate(
            (w) =>
                w is DivineSpriteCheckbox &&
                w.state == DivineCheckboxState.selected,
          );
          expect(checked, findsOneWidget);

          // Tapping again does not untick it.
          await tester.tap(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.text(l10n.contentLabelFlashingLights),
            ),
          );
          await tester.pump();
          expect(checked, findsOneWidget);

          // Confirm still keeps Flashing Lights.
          await tester.tap(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          await tester.pumpAndSettle();

          verify(
            () => mockGoRouter.pop<Set<ContentLabel>>({
              ContentLabel.flashingLights,
            }),
          ).called(1);
        },
      );

      testWidgets(
        'unticks Flashing Lights when the check confirms the video does not '
        'flash',
        (tester) async {
          addTearDown(tester.view.reset);
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 1;

          var checks = 0;
          final notifier = _MockVideoEditorNotifier(
            publishedState(),
            onCheckPublishedFlashes: ({isCancelled}) async {
              checks++;
              return const ClipFlashCheck();
            },
          );

          await tester.pumpWidget(buildWidget(notifier: notifier));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoMetadataSelectContentWarningsSemanticLabel,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.text(l10n.contentLabelFlashingLights),
            ),
          );
          await tester.pumpAndSettle();

          expect(checks, 1);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is DivineSpriteCheckbox &&
                  w.state == DivineCheckboxState.selected,
            ),
            findsNothing,
          );

          await tester.tap(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          await tester.pumpAndSettle();

          verify(
            () => mockGoRouter.pop<Set<ContentLabel>>(<ContentLabel>{}),
          ).called(1);
        },
      );

      testWidgets(
        'keeps Flashing Lights on and shows why when the check fails, then '
        'allows retrying',
        (tester) async {
          addTearDown(tester.view.reset);
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 1;

          var attempt = 0;
          final notifier = _MockVideoEditorNotifier(
            publishedState(),
            onCheckPublishedFlashes: ({isCancelled}) async {
              attempt++;
              if (attempt == 1) throw StateError('offline');
              return const ClipFlashCheck();
            },
          );

          await tester.pumpWidget(buildWidget(notifier: notifier));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoMetadataSelectContentWarningsSemanticLabel,
            ),
          );
          await tester.pumpAndSettle();

          // First tap fails (offline) -> stays checked with explanation.
          await tester.tap(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.text(l10n.contentLabelFlashingLights),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.videoMetadataContentWarningCheckFailed),
            findsOneWidget,
          );
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is DivineSpriteCheckbox &&
                  w.state == DivineCheckboxState.selected,
            ),
            findsOneWidget,
          );

          // Second tap retries -> succeeds -> unticks.
          await tester.tap(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.text(l10n.contentLabelFlashingLights),
            ),
          );
          await tester.pumpAndSettle();

          expect(attempt, 2);
          expect(
            find.text(l10n.videoMetadataContentWarningCheckFailed),
            findsNothing,
          );
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is DivineSpriteCheckbox &&
                  w.state == DivineCheckboxState.selected,
            ),
            findsNothing,
          );
        },
      );

      testWidgets(
        'does not run the flash check when unticking a newly ticked warning '
        'on a published post that did not originally have one',
        (tester) async {
          addTearDown(tester.view.reset);
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 1;

          var checks = 0;
          final notifier = _MockVideoEditorNotifier(
            publishedState(warnings: const {}, hadFlashingLights: false),
            onCheckPublishedFlashes: ({isCancelled}) async {
              checks++;
              return const ClipFlashCheck(kind: FlashKind.general);
            },
          );

          await tester.pumpWidget(buildWidget(notifier: notifier));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoMetadataSelectContentWarningsSemanticLabel,
            ),
          );
          await tester.pumpAndSettle();

          final tile = find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text(l10n.contentLabelFlashingLights),
          );
          await tester.tap(tile);
          await tester.pump();
          await tester.tap(tile);
          await tester.pump();

          expect(checks, 0);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is DivineSpriteCheckbox &&
                  w.state == DivineCheckboxState.selected,
            ),
            findsNothing,
          );
        },
      );

      testWidgets(
        'does not inherit flash transitions from unrelated clip-manager clips '
        'while editing a published post',
        (tester) async {
          final unrelatedClips = [
            for (final id in ['a', 'b'])
              DivineVideoClip(
                id: id,
                video: EditorVideo.file(File('/tmp/$id.mp4')),
                duration: const Duration(seconds: 2),
                recordedAt: DateTime(2026),
                targetAspectRatio: model.AspectRatio.vertical,
                originalAspectRatio: 9 / 16,
                transition: id == 'a'
                    ? const ClipTransition(type: ClipTransitionType.flash)
                    : null,
              ),
          ];

          await tester.pumpWidget(
            buildWidget(
              state: publishedState(
                warnings: const {},
                hadFlashingLights: false,
              ),
              clips: unrelatedClips,
            ),
          );

          expect(
            find.byWidgetPredicate(
              (w) => w is EditableText && w.controller.text.isEmpty,
            ),
            findsOneWidget,
          );
        },
      );
    });
  });
}

class _MockVideoEditorNotifier extends VideoEditorNotifier {
  _MockVideoEditorNotifier(this._state, {this.onCheckPublishedFlashes});

  final VideoEditorProviderState _state;
  final Future<ClipFlashCheck?> Function({bool Function()? isCancelled})?
  onCheckPublishedFlashes;

  @override
  VideoEditorProviderState build() => _state;

  @override
  void setContentWarnings(Set<ContentLabel> labels) {
    state = state.copyWith(contentWarnings: Set.of(labels));
  }

  @override
  Future<ClipFlashCheck?> checkPublishedVideoFlashes({
    bool Function()? isCancelled,
  }) async {
    final handler = onCheckPublishedFlashes;
    if (handler == null) return null;
    final result = await handler(isCancelled: isCancelled);
    if (result != null) {
      state = state.copyWith(publishedFlashCheck: result);
    }
    return result;
  }
}

class _ClipManagerNotifier extends ClipManagerNotifier {
  _ClipManagerNotifier(this._clips);

  final List<DivineVideoClip> _clips;

  @override
  ClipManagerState build() => ClipManagerState(clips: _clips);
}
