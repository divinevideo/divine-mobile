// ABOUTME: Widget tests for VideoEditorMainActionsSheet.
// ABOUTME: Verifies action rendering and callback behavior.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loop_alignment_repository/loop_alignment_repository.dart'
    show LoopRepairOutlook;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/last_editor_tool/last_editor_tool_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_availability/loop_availability_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/blocs/video_editor/tune_editor/video_editor_tune_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/video_editor_tool.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_actions_sheet.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

import '../../../helpers/text_lines.dart';
import '../../../helpers/video_editor_tool_icons.dart';

class _MockLastEditorToolCubit extends MockCubit<VideoEditorTool>
    implements LastEditorToolCubit {}

class _MockLoopAvailabilityCubit extends MockCubit<LoopAvailabilityState>
    implements LoopAvailabilityCubit {}

LoopAvailabilityCubit _loopAvailability(LoopAvailabilityState state) {
  final cubit = _MockLoopAvailabilityCubit();
  when(() => cubit.state).thenReturn(state);
  return cubit;
}

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

class _MockTimelineOverlayBloc
    extends MockBloc<TimelineOverlayEvent, TimelineOverlayState>
    implements TimelineOverlayBloc {}

class _MockVideoEditorTuneBloc
    extends MockBloc<VideoEditorTuneEvent, VideoEditorTuneState>
    implements VideoEditorTuneBloc {}

class _MockVideoEditorDrawBloc
    extends MockBloc<VideoEditorDrawEvent, VideoEditorDrawState>
    implements VideoEditorDrawBloc {}

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  setUpAll(() {
    registerFallbackValue(const VideoEditorTuneSessionStarted());
    registerFallbackValue(VideoEditorTool.audio);
  });

  group(VideoEditorMainActionsSheet, () {
    late _MockLastEditorToolCubit lastToolCubit;
    late _MockClipEditorBloc clipBloc;
    late _MockTimelineOverlayBloc timelineOverlayBloc;
    late _MockVideoEditorTuneBloc tuneBloc;
    late _MockVideoEditorDrawBloc drawBloc;

    setUp(() {
      lastToolCubit = _MockLastEditorToolCubit();
      clipBloc = _MockClipEditorBloc();
      timelineOverlayBloc = _MockTimelineOverlayBloc();
      tuneBloc = _MockVideoEditorTuneBloc();
      drawBloc = _MockVideoEditorDrawBloc();

      when(
        () => lastToolCubit.toolPicked(any()),
      ).thenAnswer((_) async {});
      when(() => clipBloc.state).thenReturn(const ClipEditorState());
      when(
        () => timelineOverlayBloc.state,
      ).thenReturn(const TimelineOverlayState());
      when(() => drawBloc.state).thenReturn(const VideoEditorDrawState());
      when(() => tuneBloc.state).thenReturn(
        VideoEditorTuneState(
          adjustments: VideoEditorConstants.tuneAdjustments,
        ),
      );
    });

    testWidgets('renders all action labels', (tester) async {
      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
        ),
      );

      expect(find.text(l10n.videoEditorLoopLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorCameraLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorLibraryLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorAudioLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorVoiceOverLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorTextLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDrawLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorCensorLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorFilterLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorStickers), findsOneWidget);
      // Set from the dock itself.
      expect(find.text(l10n.videoEditorMarkerLabel), findsNothing);
    });

    testWidgets('gives every tool an icon of its own', (tester) async {
      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onAddAudioVisualizer: () {},
          onOpenLayout: () {},
        ),
      );

      final icons = [
        for (final icon in tester.widgetList<DivineIcon>(
          find.byType(DivineIcon, skipOffstage: false),
        ))
          icon.icon,
      ];
      expect(icons, hasLength(15));
      expect(icons.toSet(), hasLength(icons.length));
      expect(icons.toSet().intersection(iconsWithAnotherMeaning), isEmpty);
    });

    for (final locale in const [Locale('en'), Locale('de')]) {
      testWidgets(
        'drawer fits every $locale label in two lines at enlarged text scale',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 1.4;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpWidget(
            _buildShowHost(
              lastToolCubit: lastToolCubit,
              clipBloc: clipBloc,
              timelineOverlayBloc: timelineOverlayBloc,
              tuneBloc: tuneBloc,
              drawBloc: drawBloc,
              locale: locale,
            ),
          );
          await tester.tap(find.byKey(const Key('open-sheet')));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.text(lookupAppLocalizations(locale).videoEditorLoopLabel),
            findsOneWidget,
          );
          // A label that needs a third line is clipped, not overflowed.
          final clipped = tester
              .renderObjectList<RenderParagraph>(
                find.descendant(
                  of: find.byType(VideoEditorMainActionsSheet),
                  matching: find.byType(RichText),
                ),
              )
              .where((paragraph) => paragraph.didExceedMaxLines)
              .map((paragraph) => paragraph.text.toPlainText());
          expect(clipped, isEmpty);
        },
      );
    }

    for (final textScale in const [1.0, 3.12]) {
      testWidgets('keeps every word of the de labels whole on a small phone '
          'at text scale $textScale', (tester) async {
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          _buildShowHost(
            lastToolCubit: lastToolCubit,
            clipBloc: clipBloc,
            timelineOverlayBloc: timelineOverlayBloc,
            tuneBloc: tuneBloc,
            drawBloc: drawBloc,
            locale: const Locale('de'),
          ),
        );
        await tester.tap(find.byKey(const Key('open-sheet')));
        await tester.pumpAndSettle();

        expect(
          wordsSplitAcrossLines(
            tester,
            find.descendant(
              of: find.byType(VideoEditorMainActionsSheet),
              matching: find.byType(RichText),
            ),
          ),
          isEmpty,
        );
      });
    }

    testWidgets('keeps four columns for the English labels on a small phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _buildShowHost(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          tuneBloc: tuneBloc,
          drawBloc: drawBloc,
          locale: const Locale('en'),
        ),
      );
      await tester.tap(find.byKey(const Key('open-sheet')));
      await tester.pumpAndSettle();

      final grid = tester.widget<GridView>(
        find.descendant(
          of: find.byType(VideoEditorMainActionsSheet),
          matching: find.byType(GridView),
        ),
      );
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, equals(4));
    });

    testWidgets(
      'keeps a two-line de label inside its row when the grid widens columns',
      (tester) async {
        // A Galaxy S26 at its default display size: 411 dp wide, so the grid
        // hands each of its four columns 76.86 dp, past the 72 dp tile.
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 420 / 160;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final de = lookupAppLocalizations(const Locale('de'));
        await tester.pumpWidget(
          _buildShowHost(
            lastToolCubit: lastToolCubit,
            clipBloc: clipBloc,
            timelineOverlayBloc: timelineOverlayBloc,
            tuneBloc: tuneBloc,
            drawBloc: drawBloc,
            locale: const Locale('de'),
          ),
        );
        await tester.tap(find.byKey(const Key('open-sheet')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final loopTile = find.ancestor(
          of: find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon && widget.icon == DivineIconName.alignLoop,
          ),
          matching: find.byType(AspectRatio),
        );
        expect(tester.getSize(loopTile), equals(const Size.square(72)));
        final loopLabel = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(de.videoEditorLoopLabel),
            matching: find.byType(RichText),
          ),
        );
        expect(loopLabel.didExceedMaxLines, isFalse);
      },
    );

    testWidgets(
      'offers Align loop with the other editing tools for long clips',
      (
        tester,
      ) async {
        when(() => clipBloc.state).thenReturn(
          ClipEditorState(
            clips: [
              DivineVideoClip(
                id: 'recording',
                video: EditorVideo.file('/documents/recording.mp4'),
                duration: const Duration(milliseconds: 8140),
                recordedAt: DateTime(2026),
                targetAspectRatio: model.AspectRatio.vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
          ),
        );
        await tester.pumpWidget(
          _buildShowHost(
            lastToolCubit: lastToolCubit,
            clipBloc: clipBloc,
            timelineOverlayBloc: timelineOverlayBloc,
            tuneBloc: tuneBloc,
            drawBloc: drawBloc,
          ),
        );

        await tester.tap(find.byKey(const Key('open-sheet')));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorLoopLabel), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.videoEditorLoopSemanticLabel),
          findsOneWidget,
        );
      },
    );

    testWidgets('Align loop in the drawer invokes its editor callback', (
      tester,
    ) async {
      var aligned = false;
      when(() => clipBloc.state).thenReturn(
        ClipEditorState(
          clips: [
            DivineVideoClip(
              id: 'sample-clip',
              stopMotionFrames: const [
                StopMotionClipFrame(
                  path: '/frames/sample.jpg',
                  duration: Duration(seconds: 6),
                ),
              ],
              duration: const Duration(seconds: 6),
              recordedAt: DateTime(2026),
              targetAspectRatio: model.AspectRatio.square,
              originalAspectRatio: 1,
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onAlignLoop: () => aligned = true,
        ),
      );
      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorLoopSemanticLabel),
      );
      expect(aligned, isTrue);
    });

    testWidgets(
      'Align loop does nothing once the bar that opened the drawer is gone',
      (tester) async {
        when(() => clipBloc.state).thenReturn(
          ClipEditorState(
            clips: [
              DivineVideoClip(
                id: 'sample-clip',
                stopMotionFrames: const [
                  StopMotionClipFrame(
                    path: '/frames/sample.jpg',
                    duration: Duration(seconds: 6),
                  ),
                ],
                duration: const Duration(seconds: 6),
                recordedAt: DateTime(2026),
                targetAspectRatio: model.AspectRatio.square,
                originalAspectRatio: 1,
              ),
            ],
          ),
        );
        final openerVisible = ValueNotifier(true);
        addTearDown(openerVisible.dispose);
        await tester.pumpWidget(
          _buildShowHost(
            lastToolCubit: lastToolCubit,
            clipBloc: clipBloc,
            timelineOverlayBloc: timelineOverlayBloc,
            tuneBloc: tuneBloc,
            drawBloc: drawBloc,
            openerVisible: openerVisible,
          ),
        );
        await tester.tap(find.byKey(const Key('open-sheet')));
        await tester.pumpAndSettle();

        openerVisible.value = false;
        await tester.pump();
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorLoopSemanticLabel),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.bySemanticsLabel(l10n.videoEditorLoopSemanticLabel),
          findsNothing,
        );
      },
    );

    testWidgets('offers Align loop last', (tester) async {
      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onAddAudioVisualizer: () {},
          onOpenLayout: () {},
        ),
      );

      final last = tester.widgetList<DivineIcon>(find.byType(DivineIcon)).last;
      expect(last.icon, equals(DivineIconName.alignLoop));
    });

    group('Align loop', () {
      final clip = DivineVideoClip(
        id: 'recording',
        video: EditorVideo.file('/documents/recording.mp4'),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );
      Finder tool() => find.bySemanticsLabel(l10n.videoEditorLoopSemanticLabel);

      for (final (description, state, availability, title, reason) in [
        (
          'the end does not match the start',
          ClipEditorState(clips: [clip]),
          const LoopAvailabilityState(outlook: LoopRepairOutlook.noMatch),
          l10n.videoEditorLoopUnavailableTitle,
          l10n.videoEditorLoopUnavailableNoMatch,
        ),
        (
          'the video loops smoothly already',
          ClipEditorState(clips: [clip]),
          const LoopAvailabilityState(outlook: LoopRepairOutlook.alreadySmooth),
          l10n.videoEditorLoopAlreadySmooth,
          l10n.videoEditorLoopUnavailableBody,
        ),
        (
          'the edit is not supported',
          ClipEditorState(clips: [clip]),
          const LoopAvailabilityState(outlook: LoopRepairOutlook.unsupported),
          l10n.videoEditorLoopUnavailableTitle,
          l10n.videoEditorLoopUnavailableUnsupported,
        ),
        (
          'another clip operation runs',
          ClipEditorState(clips: [clip], isStabilizing: true),
          const LoopAvailabilityState(),
          l10n.videoEditorLoopUnavailableTitle,
          l10n.videoEditorLoopUnavailableBusy,
        ),
        (
          'the video is longer than a post',
          ClipEditorState(
            clips: [clip.copyWith(duration: const Duration(seconds: 20))],
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ),
          const LoopAvailabilityState(),
          l10n.videoEditorLoopUnavailableTitle,
          l10n.videoEditorLoopUnavailableTooLong('6.3'),
        ),
      ]) {
        testWidgets('is dimmed and says so when $description', (tester) async {
          var aligned = false;
          when(() => clipBloc.state).thenReturn(state);
          await tester.pumpWidget(
            _buildWidget(
              lastToolCubit: lastToolCubit,
              clipBloc: clipBloc,
              timelineOverlayBloc: timelineOverlayBloc,
              loopAvailability: availability,
              onAlignLoop: () => aligned = true,
            ),
          );
          expect(
            tester.getSemantics(tool()),
            isSemantics(
              isButton: true,
              hasEnabledState: true,
              isEnabled: false,
            ),
          );

          await tester.tap(tool());
          await tester.pumpAndSettle();

          expect(find.text(title), findsOneWidget);
          expect(find.text(reason), findsOneWidget);
          expect(aligned, isFalse);
          verifyNever(() => lastToolCubit.toolPicked(any()));
        });
      }

      testWidgets('can be used when it may help', (tester) async {
        when(() => clipBloc.state).thenReturn(ClipEditorState(clips: [clip]));
        await tester.pumpWidget(
          _buildWidget(
            lastToolCubit: lastToolCubit,
            clipBloc: clipBloc,
            timelineOverlayBloc: timelineOverlayBloc,
            loopAvailability: const LoopAvailabilityState(
              outlook: LoopRepairOutlook.possible,
            ),
          ),
        );

        expect(
          tester.getSemantics(tool()),
          isSemantics(isButton: true, hasEnabledState: true, isEnabled: true),
        );
      });

      testWidgets('is dimmed during the check, and a tap then waits for it', (
        tester,
      ) async {
        var aligned = false;
        when(() => clipBloc.state).thenReturn(ClipEditorState(clips: [clip]));
        await tester.pumpWidget(
          _buildWidget(
            lastToolCubit: lastToolCubit,
            clipBloc: clipBloc,
            timelineOverlayBloc: timelineOverlayBloc,
            loopAvailability: const LoopAvailabilityState(taskId: 'running'),
            onAlignLoop: () => aligned = true,
          ),
        );
        expect(
          tester.getSemantics(tool()),
          isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
        );

        await tester.tap(tool());

        expect(aligned, isTrue);
      });
    });

    testWidgets('Align loop is disabled without clips', (tester) async {
      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
        ),
      );
      final node = tester.getSemantics(
        find.bySemanticsLabel(l10n.videoEditorLoopSemanticLabel),
      );
      expect(
        node,
        isSemantics(
          label: l10n.videoEditorLoopSemanticLabel,
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
    });

    testWidgets('tap on Clips triggers onOpenClipsEditor', (tester) async {
      var openedClips = false;

      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onOpenClipsEditor: () => openedClips = true,
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorOpenLibrarySemanticLabel),
      );
      await tester.pumpAndSettle();

      expect(openedClips, isTrue);
    });

    testWidgets('tap on Audio triggers onOpenMusicLibrary', (tester) async {
      var openedMusic = false;

      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onOpenMusicLibrary: () => openedMusic = true,
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorOpenAudioSemanticLabel),
      );
      await tester.pumpAndSettle();

      expect(openedMusic, isTrue);
    });

    testWidgets('tap on Voice over triggers onOpenVoiceOver', (tester) async {
      var openedVoiceOver = false;

      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onOpenVoiceOver: () => openedVoiceOver = true,
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorOpenVoiceOverSemanticLabel),
      );
      await tester.pumpAndSettle();

      expect(openedVoiceOver, isTrue);
    });

    testWidgets('tap on Captions triggers onOpenCaptions', (tester) async {
      var openedCaptions = false;

      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onOpenCaptions: () => openedCaptions = true,
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorOpenCaptionsSemanticLabel),
      );
      await tester.pumpAndSettle();

      expect(openedCaptions, isTrue);
    });

    testWidgets('tap on Effects triggers onOpenEffects', (tester) async {
      var openedEffects = false;

      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onOpenEffects: () => openedEffects = true,
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorOpenEffectsSemanticLabel),
      );
      await tester.pumpAndSettle();

      expect(openedEffects, isTrue);
    });

    testWidgets('tap on Stickers triggers onAddStickers', (tester) async {
      var addedStickers = false;

      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onAddStickers: () => addedStickers = true,
        ),
      );

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorOpenStickerSemanticLabel),
      );
      await tester.pumpAndSettle();

      expect(addedStickers, isTrue);
    });

    testWidgets('tap on Visualizer triggers onAddAudioVisualizer', (
      tester,
    ) async {
      var addedVisualizer = false;

      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          onAddAudioVisualizer: () => addedVisualizer = true,
        ),
      );

      expect(find.text(l10n.videoEditorAudioVisualizerLabel), findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoEditorOpenAudioVisualizerSemanticLabel,
        ),
      );
      await tester.pumpAndSettle();

      expect(addedVisualizer, isTrue);
    });

    testWidgets('hides the visualizer action where the editor offers none', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildWidget(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
        ),
      );

      expect(find.text(l10n.videoEditorAudioVisualizerLabel), findsNothing);
    });

    testWidgets('remembers the picked tool for the dock', (tester) async {
      await tester.pumpWidget(
        _buildShowHost(
          lastToolCubit: lastToolCubit,
          clipBloc: clipBloc,
          timelineOverlayBloc: timelineOverlayBloc,
          tuneBloc: tuneBloc,
          drawBloc: drawBloc,
        ),
      );
      await tester.tap(find.byKey(const Key('open-sheet')));
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsLabel(l10n.videoEditorOpenStickerSemanticLabel),
      );
      await tester.pumpAndSettle();

      verify(
        () => lastToolCubit.toolPicked(VideoEditorTool.stickers),
      ).called(1);
    });

    // Regression: the sheet opens on a separate route, so `show` must
    // re-provide every bloc its actions read. When the tune bloc was left out,
    // tapping Adjust threw a ProviderNotFoundException instead of starting a
    // tune session.
    testWidgets(
      'tap on Adjust in the shown sheet starts a tune session',
      (tester) async {
        await tester.pumpWidget(
          _buildShowHost(
            lastToolCubit: lastToolCubit,
            clipBloc: clipBloc,
            timelineOverlayBloc: timelineOverlayBloc,
            tuneBloc: tuneBloc,
            drawBloc: drawBloc,
          ),
        );

        await tester.tap(find.byKey(const Key('open-sheet')));
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorOpenTuneSemanticLabel),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        verify(
          () => tuneBloc.add(any(that: isA<VideoEditorTuneSessionStarted>())),
        ).called(1);
      },
    );

    testWidgets(
      'tap on Filter in the shown sheet starts a filter session and opens '
      'the filter editor',
      (tester) async {
        final filterBloc = VideoEditorFilterBloc();
        addTearDown(filterBloc.close);
        final editor = _MockProImageEditorState();
        await tester.pumpWidget(
          _buildShowHost(
            lastToolCubit: lastToolCubit,
            clipBloc: clipBloc,
            timelineOverlayBloc: timelineOverlayBloc,
            tuneBloc: tuneBloc,
            drawBloc: drawBloc,
            filterBloc: filterBloc,
            editor: editor,
          ),
        );

        await tester.tap(find.byKey(const Key('open-sheet')));
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorOpenFilterSemanticLabel),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        verify(editor.openFilterEditor).called(1);
      },
    );

    testWidgets(
      'tap on Blur in the shown sheet opens the draw editor to hide an area',
      (tester) async {
        await tester.pumpWidget(
          _buildShowHost(
            lastToolCubit: lastToolCubit,
            clipBloc: clipBloc,
            timelineOverlayBloc: timelineOverlayBloc,
            tuneBloc: tuneBloc,
            drawBloc: drawBloc,
          ),
        );

        await tester.tap(find.byKey(const Key('open-sheet')));
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorOpenBlurSemanticLabel),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        verify(
          () => drawBloc.add(const VideoEditorDrawOpened(censor: true)),
        ).called(1);
      },
    );
  });
}

/// Wraps [child] in the app + localization shell every test here needs.
Widget _app({required Widget child, Locale? locale}) => MaterialApp(
  locale: locale,
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

/// Builds a [VideoEditorScope] with test defaults, overriding only the
/// callbacks a given test asserts on.
VideoEditorScope _scope({
  Widget? child,
  ProImageEditorState? editor,
  VoidCallback? onOpenClipsEditor,
  VoidCallback? onOpenMusicLibrary,
  VoidCallback? onOpenVoiceOver,
  VoidCallback? onOpenCaptions,
  VoidCallback? onOpenEffects,
  VoidCallback? onAddStickers,
  VoidCallback? onAddAudioVisualizer,
  VoidCallback? onOpenLayout,
}) => VideoEditorScope(
  editorKey: GlobalKey<ProImageEditorState>(),
  editorOverride: editor,
  removeAreaKey: GlobalKey(),
  onOpenCamera: () {},
  onAddStickers: onAddStickers ?? () {},
  onOpenClipsEditor: onOpenClipsEditor ?? () {},
  onAddEditTextLayer: ([layer]) async => null,
  onOpenMusicLibrary: onOpenMusicLibrary ?? () {},
  onOpenVoiceOver: onOpenVoiceOver ?? () {},
  onOpenCaptions: onOpenCaptions ?? () {},
  onOpenEffects: onOpenEffects ?? () {},
  onAddAudioVisualizer: onAddAudioVisualizer,
  onOpenLayout: onOpenLayout,
  originalClipAspectRatio: 9 / 16,
  bodySizeNotifier: ValueNotifier(const Size(400, 800)),
  zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
  playTimeNotifier: ValueNotifier(Duration.zero),
  playheadAdvancingNotifier: ValueNotifier<bool>(false),
  fromLibrary: false,
  child: child ?? const SizedBox.shrink(),
);

/// Hosts a button that opens the real sheet via
/// [VideoEditorMainActionsSheet.show], so the sheet's own `MultiBlocProvider`
/// (not the host's) is what resolves the blocs each action reads.
Widget _buildShowHost({
  required _MockLastEditorToolCubit lastToolCubit,
  required _MockClipEditorBloc clipBloc,
  required _MockTimelineOverlayBloc timelineOverlayBloc,
  required _MockVideoEditorTuneBloc tuneBloc,
  required _MockVideoEditorDrawBloc drawBloc,
  VideoEditorFilterBloc? filterBloc,
  ProImageEditorState? editor,
  ValueListenable<bool>? openerVisible,
  Locale? locale,
}) => _app(
  locale: locale,
  child: MultiBlocProvider(
    providers: [
      BlocProvider<LastEditorToolCubit>.value(value: lastToolCubit),
      BlocProvider<ClipEditorBloc>.value(value: clipBloc),
      BlocProvider<TimelineOverlayBloc>.value(value: timelineOverlayBloc),
      BlocProvider<VideoEditorTuneBloc>.value(value: tuneBloc),
      BlocProvider<VideoEditorDrawBloc>.value(value: drawBloc),
      BlocProvider<VideoEditorMainBloc>(create: (_) => VideoEditorMainBloc()),
      BlocProvider<LoopAvailabilityCubit>.value(
        value: _loopAvailability(const LoopAvailabilityState()),
      ),
      if (filterBloc != null)
        BlocProvider<VideoEditorFilterBloc>.value(value: filterBloc)
      else
        BlocProvider<VideoEditorFilterBloc>(
          create: (_) => VideoEditorFilterBloc(),
        ),
    ],
    child: _scope(
      editor: editor,
      child: openerVisible == null
          ? const _SheetOpener()
          : ValueListenableBuilder(
              valueListenable: openerVisible,
              builder: (_, visible, _) =>
                  visible ? const _SheetOpener() : const SizedBox.shrink(),
            ),
    ),
  ),
);

class _SheetOpener extends StatelessWidget {
  const _SheetOpener();

  @override
  Widget build(BuildContext context) => ElevatedButton(
    key: const Key('open-sheet'),
    onPressed: () => VideoEditorMainActionsSheet.show(context),
    child: const Text('open'),
  );
}

/// Renders the sheet directly under a host-provided bloc list, for asserting
/// individual action callbacks without driving the `show` route. The sheet
/// reads its scope from the constructor, so no `VideoEditorScope` ancestor is
/// needed here (unlike [_buildShowHost], where `show` reads it via context).
Widget _buildWidget({
  required _MockLastEditorToolCubit lastToolCubit,
  required _MockClipEditorBloc clipBloc,
  required _MockTimelineOverlayBloc timelineOverlayBloc,
  VoidCallback? onOpenClipsEditor,
  VoidCallback? onOpenMusicLibrary,
  VoidCallback? onOpenVoiceOver,
  VoidCallback? onOpenCaptions,
  VoidCallback? onOpenEffects,
  VoidCallback? onAddStickers,
  VoidCallback? onAddAudioVisualizer,
  VoidCallback? onOpenLayout,
  VoidCallback? onAlignLoop,
  LoopAvailabilityState loopAvailability = const LoopAvailabilityState(),
}) => _app(
  child: MultiBlocProvider(
    providers: [
      BlocProvider<LastEditorToolCubit>.value(value: lastToolCubit),
      BlocProvider<ClipEditorBloc>.value(value: clipBloc),
      BlocProvider<TimelineOverlayBloc>.value(value: timelineOverlayBloc),
      BlocProvider<LoopAvailabilityCubit>.value(
        value: _loopAvailability(loopAvailability),
      ),
    ],
    child: VideoEditorMainActionsSheet(
      onAlignLoop: onAlignLoop ?? () {},
      scope: _scope(
        onOpenClipsEditor: onOpenClipsEditor,
        onOpenMusicLibrary: onOpenMusicLibrary,
        onOpenVoiceOver: onOpenVoiceOver,
        onOpenCaptions: onOpenCaptions,
        onOpenEffects: onOpenEffects,
        onAddStickers: onAddStickers,
        onAddAudioVisualizer: onAddAudioVisualizer,
        onOpenLayout: onOpenLayout,
      ),
    ),
  ),
);
