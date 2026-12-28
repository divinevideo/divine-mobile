// ABOUTME: Widget tests for VideoEditorCaptionPreviewOverlay — the CC pill that
// ABOUTME: follows the per-frame play time without rebuilding every frame.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/widgets/caption_pill.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_inset.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_caption_preview_overlay.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

class _MockTimelineOverlayBloc
    extends MockBloc<TimelineOverlayEvent, TimelineOverlayState>
    implements TimelineOverlayBloc {}

TimelineOverlayItem _cue(String id, String label, int startMs, int endMs) =>
    TimelineOverlayItem(
      id: id,
      type: TimelineOverlayType.captions,
      startTime: Duration(milliseconds: startMs),
      endTime: Duration(milliseconds: endMs),
      label: label,
    );

void main() {
  group(VideoEditorCaptionPreviewOverlay, () {
    late _MockVideoEditorMainBloc mainBloc;
    late _MockTimelineOverlayBloc overlayBloc;
    late StreamController<VideoEditorMainState> mainStateChanges;
    late ValueNotifier<Duration> playTime;
    late ValueNotifier<CaptionTrack?> liveTrack;

    setUp(() {
      mainBloc = _MockVideoEditorMainBloc();
      overlayBloc = _MockTimelineOverlayBloc();
      mainStateChanges = StreamController<VideoEditorMainState>.broadcast();
      playTime = ValueNotifier(Duration.zero);
      liveTrack = ValueNotifier(null);
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
      when(
        () => mainBloc.stream,
      ).thenAnswer((_) => mainStateChanges.stream);
      when(() => overlayBloc.state).thenReturn(
        TimelineOverlayState(
          items: [
            _cue('first', 'Hello there', 0, 1000),
            _cue('second', 'Second line', 1500, 2500),
          ],
        ),
      );
      when(
        () => overlayBloc.stream,
      ).thenAnswer((_) => const Stream<TimelineOverlayState>.empty());
    });

    tearDown(() async {
      await mainStateChanges.close();
      playTime.dispose();
      liveTrack.dispose();
    });

    Widget buildWidget({
      Size? previewSize,
      double textScale = 1,
      double? canvasInset,
    }) => MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: VideoEditorScope(
        editorKey: GlobalKey<ProImageEditorState>(),
        removeAreaKey: GlobalKey(),
        originalClipAspectRatio: 9 / 16,
        bodySizeNotifier: ValueNotifier(const Size(400, 600)),
        zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
        playTimeNotifier: playTime,
        playheadAdvancingNotifier: ValueNotifier<bool>(false),
        liveCaptionTrackNotifier: liveTrack,
        fromLibrary: false,
        onOpenCamera: () {},
        onOpenClipsEditor: () {},
        onAddStickers: () {},
        onOpenMusicLibrary: () {},
        onOpenVoiceOver: () {},
        onOpenCaptions: () {},
        onOpenEffects: () {},
        onAddEditTextLayer: ([layer]) async => null,
        child: MultiBlocProvider(
          providers: [
            BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
            BlocProvider<TimelineOverlayBloc>.value(value: overlayBloc),
          ],
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox.fromSize(
              size: previewSize,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (canvasInset == null)
                    const VideoEditorCaptionPreviewOverlay()
                  else
                    VideoEditorCanvasInset(
                      top: canvasInset,
                      child: const VideoEditorCaptionPreviewOverlay(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    group('renders', () {
      // The preview above the timeline is about this short on an iPhone SE
      // at the largest text size.
      testWidgets('keeps a long cue inside a short preview at the largest '
          'text size', (tester) async {
        when(() => overlayBloc.state).thenReturn(
          TimelineOverlayState(
            items: [
              _cue(
                'long',
                'A caption long enough to wrap onto a few lines',
                0,
                1000,
              ),
            ],
          ),
        );
        playTime.value = const Duration(milliseconds: 200);
        await tester.pumpWidget(
          buildWidget(previewSize: const Size(375, 160), textScale: 3.12),
        );

        expect(tester.takeException(), isNull);
        final pill = tester.getRect(find.byType(CaptionPill));
        expect(pill.top, greaterThanOrEqualTo(0));
        expect(pill.bottom, lessThanOrEqualTo(160));
      });

      testWidgets('keeps the cue inside a video narrower than the canvas', (
        tester,
      ) async {
        const canvas = Size(390, 360);
        await tester.pumpWidget(buildWidget(previewSize: canvas));

        final video = Rect.fromCenter(
          center: tester.getRect(find.byType(Stack).last).center,
          width: canvas.height * 9 / 16,
          height: canvas.height,
        );
        final pill = tester.getRect(find.byType(CaptionPill));
        expect(pill.left, greaterThanOrEqualTo(video.left));
        expect(pill.right, lessThanOrEqualTo(video.right));
      });

      testWidgets('keeps the cue on a video that reaches up behind the status '
          'bar', (tester) async {
        const statusBar = 40.0;
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(800, 600);
        tester.view.viewPadding = const FakeViewPadding(top: statusBar);
        addTearDown(tester.view.reset);
        const previewSize = Size(270, 600);
        await tester.pumpWidget(buildWidget(previewSize: previewSize));
        final belowStatusBar = tester.getRect(find.byType(CaptionPill));

        await tester.pumpWidget(
          buildWidget(previewSize: previewSize, canvasInset: 0),
        );

        // The video, centered in the canvas, moved up by half the inset.
        expect(
          tester.getRect(find.byType(CaptionPill)),
          rectMoreOrLessEquals(belowStatusBar.translate(0, -statusBar / 2)),
        );
      });

      testWidgets('the cue active at the play time', (tester) async {
        playTime.value = const Duration(milliseconds: 200);
        await tester.pumpWidget(buildWidget());

        expect(find.text('Hello there'), findsOneWidget);

        playTime.value = const Duration(milliseconds: 1600);
        await tester.pump();

        expect(find.text('Hello there'), findsNothing);
        expect(find.text('Second line'), findsOneWidget);

        playTime.value = const Duration(milliseconds: 1200);
        await tester.pump();

        expect(find.byType(CaptionPill), findsNothing);
      });

      testWidgets('the cue at the bloc position before the play time has been '
          'driven', (tester) async {
        when(() => mainBloc.state).thenReturn(
          const VideoEditorMainState(
            currentPosition: Duration(milliseconds: 2000),
          ),
        );

        await tester.pumpWidget(buildWidget());

        expect(find.text('Second line'), findsOneWidget);
      });

      testWidgets('updates the fallback cue when the bloc position changes '
          'while play time is zero', (tester) async {
        when(() => mainBloc.state).thenReturn(
          const VideoEditorMainState(
            currentPosition: Duration(milliseconds: 2000),
          ),
        );

        await tester.pumpWidget(buildWidget());
        expect(find.text('Second line'), findsOneWidget);

        const correctedState = VideoEditorMainState();
        when(() => mainBloc.state).thenReturn(correctedState);
        mainStateChanges.add(correctedState);
        await tester.pump();

        expect(find.text('Second line'), findsNothing);
        expect(find.text('Hello there'), findsOneWidget);
      });
    });

    group('while captions are edited', () {
      CaptionTrack track({bool burnIn = false}) => CaptionTrack(
        presetId: 'classic',
        languageTag: 'en-US',
        burnIn: burnIn,
        cues: const [
          CaptionCue(
            id: 'first',
            text: 'Changed',
            start: Duration.zero,
            end: Duration(seconds: 1),
          ),
        ],
      );

      testWidgets('shows them instead of the committed ones', (tester) async {
        await tester.pumpWidget(buildWidget());

        liveTrack.value = track();
        await tester.pump();

        expect(find.text('Changed'), findsOneWidget);
        expect(find.text('Hello there'), findsNothing);

        liveTrack.value = null;
        await tester.pump();

        expect(find.text('Hello there'), findsOneWidget);
      });

      testWidgets('shows no pill over burned-in ones', (tester) async {
        await tester.pumpWidget(buildWidget());
        expect(find.byType(CaptionPill), findsOneWidget);

        liveTrack.value = track(burnIn: true);
        await tester.pump();

        expect(find.byType(CaptionPill), findsNothing);
      });
    });

    group('play time ticks', () {
      testWidgets('inside the same cue schedule no rebuild', (tester) async {
        playTime.value = const Duration(milliseconds: 100);
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        expect(find.text('Hello there'), findsOneWidget);
        expect(tester.binding.hasScheduledFrame, isFalse);

        playTime.value = const Duration(milliseconds: 116);

        // A per-frame tick that leaves the cue unchanged must not dirty the
        // pill — during playback that was a rebuild and relayout every frame.
        expect(tester.binding.hasScheduledFrame, isFalse);

        playTime.value = const Duration(milliseconds: 1600);

        expect(tester.binding.hasScheduledFrame, isTrue);
      });
    });
  });
}
