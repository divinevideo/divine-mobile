// ABOUTME: Widget tests for TimelineEditingToolsBar.
// ABOUTME: Covers the split, the markers and the series cut of a 60s take.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/last_editor_tool/last_editor_tool_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_availability/loop_availability_cubit.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/video_editor_tool.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_dock.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_editing_tools_bar.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show ProImageEditorState;
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../../../helpers/video_editor/loop_repair.dart';

class _MockOverlayBloc
    extends MockBloc<TimelineOverlayEvent, TimelineOverlayState>
    implements TimelineOverlayBloc {}

class _MockLastEditorToolCubit extends MockCubit<VideoEditorTool>
    implements LastEditorToolCubit {}

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

final _clip = DivineVideoClip(
  id: 'a',
  video: EditorVideo.file('video.mp4'),
  duration: const Duration(seconds: 15),
  recordedAt: DateTime(2025),
  targetAspectRatio: model.AspectRatio.vertical,
  originalAspectRatio: 9 / 16,
);

void main() {
  setUpAll(() {
    registerFallbackValue(const TimelineMarkerRemoved(Duration.zero));
  });

  group(TimelineEditingToolsBar, () {
    group('single video', () {
      late _MockClipEditorBloc clipBloc;
      late _MockOverlayBloc overlayBloc;
      late _MockLastEditorToolCubit lastToolCubit;
      late List<String> opened;
      late ValueNotifier<Duration> playhead;
      final l10n = lookupAppLocalizations(const Locale('en'));

      setUp(() {
        clipBloc = _MockClipEditorBloc();
        overlayBloc = _MockOverlayBloc();
        when(() => overlayBloc.state).thenReturn(const TimelineOverlayState());
        lastToolCubit = _MockLastEditorToolCubit();
        when(() => lastToolCubit.state).thenReturn(VideoEditorTool.audio);
        opened = [];
        playhead = ValueNotifier(Duration.zero);
      });

      tearDown(() => playhead.dispose());

      Future<void> pumpBar(WidgetTester tester, ClipEditorState state) async {
        when(() => clipBloc.state).thenReturn(state);
        await tester.pumpWidget(
          _app(
            clipBloc: clipBloc,
            overlayBloc: overlayBloc,
            lastToolCubit: lastToolCubit,
            playhead: playhead,
            opened: opened,
          ),
        );
      }

      bool canSplit(WidgetTester tester) =>
          tester
              .widget<VideoEditorDockButton>(
                find.widgetWithText(
                  VideoEditorDockButton,
                  l10n.videoEditorSplitLabel,
                ),
              )
              .onTap !=
          null;

      testWidgets('splits the clip under the playhead there', (tester) async {
        final trimmed = _clip.copyWith(id: 'b', trimStart: _ms(2000));
        playhead.value = _ms(18000);
        await pumpBar(tester, ClipEditorState(clips: [_clip, trimmed]));

        await tester.tap(find.text(l10n.videoEditorSplitLabel));

        // 15 s belong to the first clip, 3 s are in the trimmed second one.
        verify(
          () => clipBloc.add(
            ClipEditorSplitRequested(
              clipId: 'b',
              splitPosition: _ms(3000),
            ),
          ),
        ).called(1);
      });

      testWidgets('is off where a half would be too short', (tester) async {
        await pumpBar(tester, ClipEditorState(clips: [_clip]));
        expect(canSplit(tester), isFalse);

        playhead.value = _ms(5000);
        await tester.pump();

        expect(canSplit(tester), isTrue);
      });

      testWidgets('is off over a held frame and while a split runs', (
        tester,
      ) async {
        playhead.value = _ms(5000);
        await pumpBar(
          tester,
          ClipEditorState(clips: [_clip.copyWith(isFreezeFrame: true)]),
        );
        expect(canSplit(tester), isFalse);

        await tester.pumpWidget(const SizedBox());
        await pumpBar(
          tester,
          ClipEditorState(clips: [_clip], isSplitting: true),
        );
        expect(canSplit(tester), isFalse);
      });

      testWidgets('leaves split and markers out of a stop-motion video', (
        tester,
      ) async {
        await pumpBar(
          tester,
          ClipEditorState(
            clips: [
              DivineVideoClip(
                id: 'stills',
                duration: _ms(100),
                recordedAt: DateTime(2025),
                targetAspectRatio: model.AspectRatio.vertical,
                originalAspectRatio: 9 / 16,
                stopMotionFrames: [
                  StopMotionClipFrame(path: 'a.jpg', duration: _ms(100)),
                ],
              ),
            ],
          ),
        );

        expect(find.text(l10n.videoEditorAddTitle), findsOneWidget);
        expect(find.text(l10n.videoEditorSplitLabel), findsNothing);
        expect(find.text(l10n.videoEditorMarkerLabel), findsNothing);
      });

      group('marker', () {
        Finder button({required bool isOnMarker}) => find.bySemanticsLabel(
          isOnMarker
              ? l10n.videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel
              : l10n.videoEditorAddTimelineMarkerSemanticLabel,
        );

        testWidgets('is set at the playhead', (tester) async {
          playhead.value = _ms(4000);
          await pumpBar(tester, ClipEditorState(clips: [_clip]));

          await tester.tap(button(isOnMarker: false));

          verify(
            () => overlayBloc.add(
              TimelineMarkerAdded(
                position: _ms(4000),
                totalDuration: _ms(15000),
              ),
            ),
          ).called(1);
        });

        testWidgets('is removed while the playhead sits on it', (tester) async {
          when(() => overlayBloc.state).thenReturn(
            TimelineOverlayState(timelineMarkers: [_ms(4000)]),
          );
          await pumpBar(tester, ClipEditorState(clips: [_clip]));
          expect(button(isOnMarker: true), findsNothing);

          // Close enough to count as on it.
          playhead.value = _ms(4030);
          await tester.pump();
          await tester.tap(button(isOnMarker: true));

          verify(
            () => overlayBloc.add(TimelineMarkerRemoved(_ms(4030))),
          ).called(1);
        });

        testWidgets('is off without a clip', (tester) async {
          await pumpBar(tester, const ClipEditorState());

          await tester.tap(button(isOnMarker: false));

          verifyNever(() => overlayBloc.add(any()));
        });
      });

      group('last tool', () {
        testWidgets('opens again from the last place', (tester) async {
          when(
            () => lastToolCubit.state,
          ).thenReturn(VideoEditorTool.stickers);
          await pumpBar(tester, ClipEditorState(clips: [_clip]));
          expect(find.text(l10n.videoEditorAudioLabel), findsNothing);

          await tester.tap(find.text(l10n.videoEditorStickers));

          expect(opened, ['stickers']);
        });

        testWidgets('gives way to audio where it is not offered', (
          tester,
        ) async {
          when(() => lastToolCubit.state).thenReturn(VideoEditorTool.layout);
          await pumpBar(tester, ClipEditorState(clips: [_clip]));

          await tester.tap(find.text(l10n.videoEditorAudioLabel));

          expect(opened, ['audio']);
        });

        testWidgets('says why a loop cannot be aligned now', (
          tester,
        ) async {
          when(
            () => lastToolCubit.state,
          ).thenReturn(VideoEditorTool.alignLoop);
          await pumpBar(
            tester,
            ClipEditorState(clips: [_clip], isReversing: true),
          );

          final button = find.bySemanticsLabel(
            l10n.videoEditorLoopSemanticLabel,
          );
          expect(
            tester.getSemantics(button),
            isSemantics(
              isButton: true,
              hasEnabledState: true,
              isEnabled: false,
            ),
          );

          await tester.tap(button);
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.videoEditorLoopUnavailableBusy),
            findsOneWidget,
          );
        });
      });
    });

    group('series cut', () {
      late _MockClipEditorBloc clipBloc;
      late _MockOverlayBloc overlayBloc;
      late _MockLastEditorToolCubit lastToolCubit;
      late ValueNotifier<Duration> playhead;
      final l10n = lookupAppLocalizations(const Locale('en'));

      setUp(() {
        clipBloc = _MockClipEditorBloc();
        overlayBloc = _MockOverlayBloc();
        when(() => overlayBloc.state).thenReturn(const TimelineOverlayState());
        lastToolCubit = _MockLastEditorToolCubit();
        when(() => lastToolCubit.state).thenReturn(VideoEditorTool.audio);
        playhead = ValueNotifier(Duration.zero);
      });

      tearDown(() => playhead.dispose());

      Future<void> pumpBar(
        WidgetTester tester, {
        required Duration at,
        Duration maxOutputDuration = VideoEditorConstants.seriesMaxDuration,
        List<Duration> seriesCuts = const [],
      }) async {
        playhead.value = at;
        when(() => clipBloc.state).thenReturn(
          ClipEditorState(
            clips: [_clip],
            maxOutputDuration: maxOutputDuration,
            seriesCuts: seriesCuts,
          ),
        );
        await tester.pumpWidget(
          _app(
            clipBloc: clipBloc,
            overlayBloc: overlayBloc,
            lastToolCubit: lastToolCubit,
            playhead: playhead,
            opened: [],
          ),
        );
      }

      VideoEditorDockButton buttonLabelled(WidgetTester tester, String label) =>
          tester.widget<VideoEditorDockButton>(
            find.widgetWithText(VideoEditorDockButton, label),
          );

      testWidgets('is not offered on a single video', (tester) async {
        await pumpBar(
          tester,
          maxOutputDuration: VideoEditorConstants.maxDuration,
          at: const Duration(seconds: 3),
        );

        expect(find.text(l10n.videoEditorSeriesAddCut), findsNothing);
        expect(find.text(l10n.videoEditorSplitLabel), findsOneWidget);
      });

      testWidgets('cuts the series at the playhead', (tester) async {
        await pumpBar(tester, at: const Duration(seconds: 3));

        await tester.tap(find.text(l10n.videoEditorSeriesAddCut));

        verify(
          () => clipBloc.add(
            ClipEditorSeriesCutsEdited([_ms(3000), _ms(6000), _ms(12000)]),
          ),
        ).called(1);
      });

      testWidgets('removes the cut the playhead sits on', (tester) async {
        await pumpBar(
          tester,
          seriesCuts: [_ms(3000), _ms(6000)],
          at: _ms(3050),
        );

        await tester.tap(find.text(l10n.videoEditorSeriesRemoveCut));

        // 6 s to 12 s and on to the end are cut as before.
        verify(
          () => clipBloc.add(
            ClipEditorSeriesCutsEdited([_ms(6000), _ms(12000)]),
          ),
        ).called(1);
      });

      testWidgets('keeps a cut whose parts would not fit in one post', (
        tester,
      ) async {
        await pumpBar(tester, at: _ms(6000));

        expect(
          buttonLabelled(tester, l10n.videoEditorSeriesRemoveCut).onTap,
          isNull,
        );
      });

      testWidgets('follows the playhead', (tester) async {
        await pumpBar(tester, at: const Duration(seconds: 3));
        expect(find.text(l10n.videoEditorSeriesAddCut), findsOneWidget);

        playhead.value = _ms(12000);
        await tester.pump();

        expect(find.text(l10n.videoEditorSeriesRemoveCut), findsOneWidget);
      });
    });
  });
}

/// The bar in the editor that notes which tools it [opened].
Widget _app({
  required ClipEditorBloc clipBloc,
  required TimelineOverlayBloc overlayBloc,
  required LastEditorToolCubit lastToolCubit,
  required ValueNotifier<Duration> playhead,
  required List<String> opened,
}) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: VideoEditorScope(
      editorKey: GlobalKey<ProImageEditorState>(),
      removeAreaKey: GlobalKey(),
      onOpenCamera: () => opened.add('camera'),
      onAddStickers: () => opened.add('stickers'),
      onOpenClipsEditor: () => opened.add('library'),
      onAddEditTextLayer: ([layer]) async => null,
      onOpenMusicLibrary: () => opened.add('audio'),
      onOpenVoiceOver: () => opened.add('voiceOver'),
      onOpenCaptions: () => opened.add('captions'),
      onOpenEffects: () => opened.add('effects'),
      originalClipAspectRatio: 9 / 16,
      bodySizeNotifier: ValueNotifier(const Size(400, 800)),
      zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
      playTimeNotifier: ValueNotifier(Duration.zero),
      playheadAdvancingNotifier: ValueNotifier(false),
      fromLibrary: false,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<ClipEditorBloc>.value(value: clipBloc),
          BlocProvider<TimelineOverlayBloc>.value(value: overlayBloc),
          BlocProvider<LastEditorToolCubit>.value(value: lastToolCubit),
          BlocProvider(
            create: (_) =>
                LoopAvailabilityCubit(repository: noMatchLoopRepository()),
          ),
        ],
        child: Align(
          alignment: Alignment.bottomCenter,
          child: TimelineEditingToolsBar(playheadPosition: playhead),
        ),
      ),
    ),
  ),
);
