import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loop_alignment_repository/loop_alignment_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/last_editor_tool/last_editor_tool_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_availability/loop_availability_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/blocs/video_editor/tune_editor/video_editor_tune_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/video_editor_tool.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_actions_sheet.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_loop_repair_listener.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

import '../../../../helpers/video_editor/loop_repair.dart';

class _LastTool extends MockCubit<VideoEditorTool>
    implements LastEditorToolCubit {}

class _Editor extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_Editor';
}

class _Main extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

class _Draw extends MockBloc<VideoEditorDrawEvent, VideoEditorDrawState>
    implements VideoEditorDrawBloc {}

class _Tune extends MockBloc<VideoEditorTuneEvent, VideoEditorTuneState>
    implements VideoEditorTuneBloc {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      LoopRepairInput(clips: const [], revision: 'fallback'),
    );
    registerFallbackValue(const VideoEditorAuditionEnded());
    registerFallbackValue(VideoEditorTool.audio);
    registerFallbackValue(const LoopRepairResult(status: .noMatch));
  });
  group('LoopRepairResultListener interactions', () {
    for (final (brightness, foreign, longRecording) in [
      for (final brightness in Brightness.values)
        for (final foreign in [false, true])
          for (final longRecording in [false, true])
            (brightness, foreign, longRecording),
    ]) {
      testWidgets(
        'one history edit releases audio anchors, waits for player and offers Undo in $brightness (foreign preview: $foreign, long recording: $longRecording)',
        (tester) async {
          final clip = DivineVideoClip(
            id: 'a',
            video: EditorVideo.file('/documents/a.mp4'),
            duration: longRecording
                ? const Duration(milliseconds: 8140)
                : const Duration(seconds: 4),
            trimStart: longRecording
                ? Duration.zero
                : const Duration(seconds: 1),
            trimEnd: longRecording ? Duration.zero : const Duration(seconds: 1),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );
          final clipBloc = ClipEditorBloc(
            onFinalClipInvalidated: () {},
            saveClipToLibrary: ({required clip}) async => false,
          );
          final initialized = clipBloc.stream.firstWhere(
            (s) => s.clips.isNotEmpty,
          );
          clipBloc.add(ClipEditorInitialized([clip]));
          await tester.pump();
          await initialized;
          final main = _Main();
          final draw = _Draw();
          final tune = _Tune();
          when(() => draw.state).thenReturn(const VideoEditorDrawState());
          when(() => tune.state).thenReturn(
            VideoEditorTuneState(
              adjustments: VideoEditorConstants.tuneAdjustments,
            ),
          );
          final playerStates =
              StreamController<VideoEditorMainState>.broadcast();
          whenListen(
            main,
            playerStates.stream,
            initialState: const VideoEditorMainState(isPlayerReady: true),
          );
          final overlays = TimelineOverlayBloc();
          final lastTool = _LastTool();
          when(() => lastTool.toolPicked(any())).thenAnswer((_) async {});
          final editor = _Editor();
          final stateManager = StateManager(
            onStateHistoryChange: () {},
            activeBackgroundImage: null,
          );
          final sound = model.AudioEvent(
            id: 'sound',
            pubkey: 'bundled',
            createdAt: 0,
            url: 'asset://sounds/test.mp3',
            duration: 4,
            startOffset: const Duration(seconds: 1),
            endTime: const Duration(seconds: 2),
            anchorClipId: 'a',
          );
          stateManager.activeMeta = {
            VideoEditorConstants.audioStateHistoryKey: [sound.toJson()],
          };
          when(() => editor.mounted).thenReturn(true);
          when(() => editor.activeLayers).thenReturn([]);
          when(() => editor.stateManager).thenReturn(stateManager);
          when(
            () => editor.setState(any()),
          ).thenAnswer(
            (c) => (c.positionalArguments.single as VoidCallback)(),
          );
          final histories = <Map<String, dynamic>>[];
          when(
            () => editor.addHistory(
              layers: any(named: 'layers'),
              filters: any(named: 'filters'),
              meta: any(named: 'meta'),
              newLayer: any(named: 'newLayer'),
              transformConfigs: any(named: 'transformConfigs'),
              tuneAdjustments: any(named: 'tuneAdjustments'),
              blur: any(named: 'blur'),
              heroScreenshotRequired: any(named: 'heroScreenshotRequired'),
              blockCaptureScreenshot: any(named: 'blockCaptureScreenshot'),
            ),
          ).thenAnswer((call) {
            histories.add(
              Map<String, dynamic>.from(call.namedArguments[#meta] as Map),
            );
          });
          final repository = MockLoopAlignmentRepository();
          final gate = Completer<LoopRepairResult>();
          when(
            () => repository.repair(
              any(),
              taskId: any(named: 'taskId'),
              onProgress: any(named: 'onProgress'),
            ),
          ).thenAnswer((_) => gate.future);
          when(() => repository.cancel(any())).thenAnswer((_) async {});
          when(() => repository.discard(any())).thenAnswer((_) async {});
          when(
            () => repository.outlook(any(), taskId: any(named: 'taskId')),
          ).thenAnswer((_) async => LoopRepairOutlook.possible);
          final cubit = LoopSuggestionCubit(repository: repository);
          addTearDown(() async {
            await tester.pumpWidget(const SizedBox.shrink());
            final closing = Future.wait([
              cubit.close(),
              clipBloc.close(),
              overlays.close(),
              playerStates.close(),
            ]);
            // Bloc shutdown crosses the test and teardown zones in several stages.
            var closed = false;
            unawaited(closing.then((_) => closed = true));
            for (var i = 0; i < 20 && !closed; i++) {
              await tester.pump();
            }
            expect(
              closed,
              isTrue,
              reason: 'Editor blocs must finish shutdown',
            );
            await closing;
          });
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: VideoEditorScope(
                  editorKey: GlobalKey<ProImageEditorState>(),
                  editorOverride: editor,
                  removeAreaKey: GlobalKey(),
                  originalClipAspectRatio: 9 / 16,
                  bodySizeNotifier: ValueNotifier(const Size(400, 600)),
                  zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
                  playTimeNotifier: ValueNotifier(Duration.zero),
                  playheadAdvancingNotifier: ValueNotifier(false),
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
                      BlocProvider<ClipEditorBloc>.value(value: clipBloc),
                      BlocProvider<VideoEditorMainBloc>.value(value: main),
                      BlocProvider<TimelineOverlayBloc>.value(
                        value: overlays,
                      ),
                      BlocProvider.value(value: cubit),
                      BlocProvider(
                        create: (_) =>
                            LoopAvailabilityCubit(repository: repository),
                      ),
                      BlocProvider<VideoEditorDrawBloc>.value(value: draw),
                      BlocProvider<VideoEditorTuneBloc>.value(value: tune),
                      BlocProvider<LastEditorToolCubit>.value(value: lastTool),
                      // The actions sheet hands the filter bloc on to its route.
                      BlocProvider<VideoEditorFilterBloc>(
                        create: (_) => VideoEditorFilterBloc(),
                      ),
                    ],
                    child: LoopRepairResultListener(
                      child: Builder(
                        builder: (context) => Column(
                          children: [
                            TextButton(
                              onPressed: () => alignEditorLoop(context),
                              child: const Text('Align loop'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  VideoEditorMainActionsSheet.show(context),
                              child: const Text('More edit'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('More edit'));
          await tester.pumpAndSettle();
          await tester.tap(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.label ==
                      lookupAppLocalizations(const Locale('en'))
                          .videoEditorLoopSemanticLabel,
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          final input =
              verify(
                    () => repository.repair(
                      captureAny(),
                      taskId: any(named: 'taskId'),
                      onProgress: any(named: 'onProgress'),
                    ),
                  ).captured.single
                  as LoopRepairInput;
          expect(input.capability, LoopRepairCapability.supported);
          expect(
            input.clips.single.sourceEnd,
            longRecording
                ? const Duration(milliseconds: 6300)
                : const Duration(seconds: 3),
          );
          final exportClip = longRecording
              ? clip.copyWith(trimEnd: const Duration(milliseconds: 1840))
              : clip;
          gate.complete(repairedLoopResult([exportClip]));
          await tester.pumpAndSettle();
          expect(histories, hasLength(1));
          expect(
            clipBloc.state.totalDuration,
            longRecording
                ? const Duration(milliseconds: 6300)
                : const Duration(seconds: 2),
          );
          expect(
            clip.duration,
            longRecording
                ? const Duration(milliseconds: 8140)
                : const Duration(seconds: 4),
          );
          final audio =
              (histories.single[VideoEditorConstants.audioStateHistoryKey]
                          as List)
                      .single
                  as Map;
          expect(audio['anchorClipId'], isNull);
          expect(audio['startOffsetMs'], 1000);
          expect(audio['startTimeMs'], isNull);
          expect(audio['endTimeMs'], 2000);
          expect(find.text('Loop smoothed'), findsOneWidget);
          expect(find.text('Keep'), findsNothing);
          verifyNever(
            () => main.add(any(that: isA<VideoEditorAuditionStarted>())),
          );
          playerStates.add(const VideoEditorMainState());
          await tester.pump();
          playerStates.add(const VideoEditorMainState(isPlayerReady: true));
          await tester.pump();
          final recorded = verify(
            () => main.add(captureAny(that: isA<VideoEditorAuditionStarted>())),
          );
          recorded.called(1);
          final started =
              recorded.captured.single as VideoEditorAuditionStarted;
          expect(started.owner, isNotNull);
          await tester.pumpAndSettle();
          expect(find.byType(DivineSnackbarContainer), findsOneWidget);
          expect(find.text('Undo'), findsOneWidget);
          // Align loop still answers while its own seam preview is playing.
          playerStates.add(
            VideoEditorMainState(
              isPlayerReady: true,
              audition: (start: started.start, end: started.end),
              auditionOwner: started.owner,
            ),
          );
          await tester.pump();
          if (foreign) {
            final screenContext = tester.element(find.text('Align loop'));
            unawaited(
              showModalBottomSheet<void>(
                context: screenContext,
                builder: (_) => const SizedBox(height: 100),
              ),
            );
            // Another feature can own the exact same playback range.
            playerStates.add(
              VideoEditorMainState(
                isPlayerReady: true,
                audition: (start: started.start, end: started.end),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Loop smoothed'), findsNothing);
            verifyNever(
              () => main.add(any(that: isA<VideoEditorAuditionEnded>())),
            );
            Navigator.of(screenContext).pop();
            await tester.pumpAndSettle();
            return;
          }
          await tester.tap(find.text('Align loop'));
          await tester.pumpAndSettle();
          expect(
            find.text(
              lookupAppLocalizations(
                const Locale('en'),
              ).videoEditorLoopAlreadySmooth,
            ),
            findsOneWidget,
          );
          verifyNever(
            () => repository.repair(
              any(),
              taskId: any(named: 'taskId'),
              onProgress: any(named: 'onProgress'),
            ),
          );
          expect(find.text('Loop smoothed'), findsNothing);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  });

  group('LoopRepairResultListener snackbar lifecycle', () {
    Future<
      ({
        _Editor editor,
        _Main main,
        StreamController<VideoEditorMainState> playerStates,
        ClipEditorBloc clipBloc,
        Completer<LoopRepairResult> gate,
        MockLoopAlignmentRepository repository,
        DivineVideoClip clip,
        GlobalKey<ScaffoldMessengerState> messengerKey,
      })
    >
    pumpEditor(
      WidgetTester tester, {
      bool accessibleNavigation = false,
      LoopRepairOutlook outlook = .possible,
      Widget Function(BuildContext context, Widget editorBody)? wrapHome,
    }) async {
      final clip = DivineVideoClip(
        id: 'a',
        video: EditorVideo.file('/documents/a.mp4'),
        duration: const Duration(seconds: 4),
        trimStart: const Duration(seconds: 1),
        trimEnd: const Duration(seconds: 1),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );
      final clipBloc = ClipEditorBloc(
        onFinalClipInvalidated: () {},
        saveClipToLibrary: ({required clip}) async => false,
      );
      final initialized = clipBloc.stream.firstWhere((s) => s.clips.isNotEmpty);
      clipBloc.add(ClipEditorInitialized([clip]));
      await tester.pump();
      await initialized;
      final main = _Main();
      final draw = _Draw();
      final tune = _Tune();
      when(() => draw.state).thenReturn(const VideoEditorDrawState());
      when(() => tune.state).thenReturn(
        VideoEditorTuneState(adjustments: VideoEditorConstants.tuneAdjustments),
      );
      final playerStates = StreamController<VideoEditorMainState>.broadcast();
      whenListen(
        main,
        playerStates.stream,
        initialState: const VideoEditorMainState(isPlayerReady: true),
      );
      final overlays = TimelineOverlayBloc();
      final lastTool = _LastTool();
      when(() => lastTool.toolPicked(any())).thenAnswer((_) async {});
      final editor = _Editor();
      final stateManager = StateManager(
        onStateHistoryChange: () {},
        activeBackgroundImage: null,
      );
      when(() => editor.mounted).thenReturn(true);
      when(() => editor.activeLayers).thenReturn([]);
      when(() => editor.stateManager).thenReturn(stateManager);
      when(() => editor.setState(any())).thenAnswer(
        (c) => (c.positionalArguments.single as VoidCallback)(),
      );
      when(
        () => editor.addHistory(
          layers: any(named: 'layers'),
          filters: any(named: 'filters'),
          meta: any(named: 'meta'),
          newLayer: any(named: 'newLayer'),
          transformConfigs: any(named: 'transformConfigs'),
          tuneAdjustments: any(named: 'tuneAdjustments'),
          blur: any(named: 'blur'),
          heroScreenshotRequired: any(named: 'heroScreenshotRequired'),
          blockCaptureScreenshot: any(named: 'blockCaptureScreenshot'),
        ),
      ).thenAnswer((_) {});
      final repository = MockLoopAlignmentRepository();
      final gate = Completer<LoopRepairResult>();
      when(
        () => repository.repair(
          any(),
          taskId: any(named: 'taskId'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((_) => gate.future);
      when(() => repository.cancel(any())).thenAnswer((_) async {});
      when(() => repository.discard(any())).thenAnswer((_) async {});
      when(
        () => repository.outlook(any(), taskId: any(named: 'taskId')),
      ).thenAnswer((_) async => outlook);
      final cubit = LoopSuggestionCubit(repository: repository);
      final messengerKey = GlobalKey<ScaffoldMessengerState>();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        final closing = Future.wait([
          cubit.close(),
          clipBloc.close(),
          overlays.close(),
          playerStates.close(),
        ]);
        var closed = false;
        unawaited(closing.then((_) => closed = true));
        for (var i = 0; i < 20 && !closed; i++) {
          await tester.pump();
        }
        expect(closed, isTrue, reason: 'Editor blocs must finish shutdown');
        await closing;
      });
      final editorBody = VideoEditorScope(
        editorKey: GlobalKey<ProImageEditorState>(),
        editorOverride: editor,
        removeAreaKey: GlobalKey(),
        originalClipAspectRatio: 9 / 16,
        bodySizeNotifier: ValueNotifier(const Size(400, 600)),
        zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
        playTimeNotifier: ValueNotifier(Duration.zero),
        playheadAdvancingNotifier: ValueNotifier(false),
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
            BlocProvider<ClipEditorBloc>.value(value: clipBloc),
            BlocProvider<VideoEditorMainBloc>.value(value: main),
            BlocProvider<TimelineOverlayBloc>.value(value: overlays),
            BlocProvider.value(value: cubit),
            BlocProvider(
              create: (_) => LoopAvailabilityCubit(repository: repository),
            ),
            BlocProvider<LastEditorToolCubit>.value(value: lastTool),
            BlocProvider<VideoEditorDrawBloc>.value(value: draw),
            BlocProvider<VideoEditorTuneBloc>.value(value: tune),
            // The actions sheet hands the filter bloc on to its route.
            BlocProvider<VideoEditorFilterBloc>(
              create: (_) => VideoEditorFilterBloc(),
            ),
          ],
          child: LoopRepairResultListener(
            child: Builder(
              builder: (context) => Column(
                children: [
                  TextButton(
                    onPressed: () => alignEditorLoop(context),
                    child: const Text('Align loop'),
                  ),
                  TextButton(
                    onPressed: () => VideoEditorMainActionsSheet.show(context),
                    child: const Text('More edit'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: messengerKey,
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              accessibleNavigation: accessibleNavigation,
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) =>
                wrapHome?.call(context, editorBody) ??
                Scaffold(body: editorBody),
          ),
        ),
      );
      return (
        editor: editor,
        main: main,
        playerStates: playerStates,
        clipBloc: clipBloc,
        gate: gate,
        repository: repository,
        clip: clip,
        messengerKey: messengerKey,
      );
    }

    Future<void> triggerSmooth(
      WidgetTester tester,
      Completer<LoopRepairResult> gate,
      DivineVideoClip clip,
    ) async {
      await tester.tap(find.text('Align loop'));
      await tester.pump();
      gate.complete(repairedLoopResult([clip]));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'uses DivineSnackbarContainer and auto-dismisses after its duration',
      (tester) async {
        final (
          :editor,
          :main,
          :playerStates,
          :clipBloc,
          :gate,
          :repository,
          :clip,
          :messengerKey,
        ) = await pumpEditor(
          tester,
        );
        await triggerSmooth(tester, gate, clip);

        expect(find.byType(DivineSnackbarContainer), findsOneWidget);
        expect(find.text('Loop smoothed'), findsOneWidget);
        final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(snackBar.action, isNull);
        expect(snackBar.persist, isFalse);

        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('Loop smoothed'), findsNothing);
      },
    );

    testWidgets('dismiss button clears the snackbar without undoing', (
      tester,
    ) async {
      final (
        :editor,
        :main,
        :playerStates,
        :clipBloc,
        :gate,
        :repository,
        :clip,
        :messengerKey,
      ) = await pumpEditor(
        tester,
      );
      await triggerSmooth(tester, gate, clip);

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.bySemanticsLabel(l10n.commonClose));
      await tester.pumpAndSettle();

      expect(find.text('Loop smoothed'), findsNothing);
      verifyNever(editor.undoAction);
    });

    testWidgets('subsequent clip edits dismiss the Undo snackbar', (
      tester,
    ) async {
      final (
        :editor,
        :main,
        :playerStates,
        :clipBloc,
        :gate,
        :repository,
        :clip,
        :messengerKey,
      ) = await pumpEditor(
        tester,
      );
      await triggerSmooth(tester, gate, clip);
      expect(find.text('Loop smoothed'), findsOneWidget);

      clipBloc.add(
        ClipEditorInitialized([
          clip.copyWith(trimEnd: const Duration(milliseconds: 500)),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Loop smoothed'), findsNothing);
    });

    testWidgets(
      'Undo ends the active seam preview, dismisses the snackbar, and undoes once',
      (tester) async {
        final (
          :editor,
          :main,
          :playerStates,
          :clipBloc,
          :gate,
          :repository,
          :clip,
          :messengerKey,
        ) = await pumpEditor(
          tester,
        );
        await triggerSmooth(tester, gate, clip);

        playerStates.add(const VideoEditorMainState());
        await tester.pump();
        playerStates.add(const VideoEditorMainState(isPlayerReady: true));
        await tester.pump();
        final started =
            verify(
                  () => main.add(
                    captureAny(that: isA<VideoEditorAuditionStarted>()),
                  ),
                ).captured.single
                as VideoEditorAuditionStarted;

        await tester.tap(find.text('Undo'));
        await tester.pump();
        // A rapid second tap while exiting must be a no-op.
        if (find.text('Undo').evaluate().isNotEmpty) {
          await tester.tap(find.text('Undo'), warnIfMissed: false);
          await tester.pump();
        }
        await tester.pumpAndSettle();

        expect(find.text('Loop smoothed'), findsNothing);
        verify(editor.undoAction).called(1);
        verify(
          () => main.add(VideoEditorAuditionEnded(owner: started.owner)),
        ).called(1);
      },
    );

    testWidgets(
      'Undo tapped before entrance completes undoes once and closes immediately',
      (tester) async {
        final (
          :editor,
          :main,
          :playerStates,
          :clipBloc,
          :gate,
          :repository,
          :clip,
          :messengerKey,
        ) = await pumpEditor(
          tester,
          accessibleNavigation: true,
        );

        await tester.tap(find.text('Align loop'));
        await tester.pump();
        gate.complete(repairedLoopResult([clip]));
        // Pump without settling so entrance (< 250ms) has not fired onVisible,
        // while accessibleNavigation renders the banner immediately.
        await tester.pump();
        await tester.pump();
        expect(find.text('Undo'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pump();

        expect(find.text('Loop smoothed'), findsNothing);
        verify(editor.undoAction).called(1);
      },
    );

    testWidgets(
      'Undo is ignored if a clip edit invalidates the snackbar before entrance completes',
      (tester) async {
        final (
          :editor,
          :main,
          :playerStates,
          :clipBloc,
          :gate,
          :repository,
          :clip,
          :messengerKey,
        ) = await pumpEditor(
          tester,
          accessibleNavigation: true,
        );

        await tester.tap(find.text('Align loop'));
        await tester.pump();
        gate.complete(repairedLoopResult([clip]));
        await tester.pump();
        await tester.pump();
        expect(find.text('Undo'), findsOneWidget);

        clipBloc.add(
          ClipEditorInitialized([
            clip.copyWith(trimEnd: const Duration(milliseconds: 500)),
          ]),
        );
        await tester.pump();

        if (find.text('Undo').evaluate().isNotEmpty) {
          await tester.tap(find.text('Undo'));
          await tester.pump();
        }
        await tester.pumpAndSettle();

        expect(find.text('Loop smoothed'), findsNothing);
        verifyNever(editor.undoAction);
      },
    );

    testWidgets('dismisses the snackbar when navigating to the next screen', (
      tester,
    ) async {
      final (
        :editor,
        :main,
        :playerStates,
        :clipBloc,
        :gate,
        :repository,
        :clip,
        :messengerKey,
      ) = await pumpEditor(
        tester,
      );
      await triggerSmooth(tester, gate, clip);
      expect(find.text('Loop smoothed'), findsOneWidget);

      final navigator = Navigator.of(tester.element(find.text('Align loop')));
      navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Publish screen')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Publish screen'), findsOneWidget);
      expect(find.text('Loop smoothed'), findsNothing);
    });

    testWidgets(
      'dismisses the snackbar when the editor is disposed under accessibleNavigation',
      (tester) async {
        final showEditor = ValueNotifier<bool>(true);
        addTearDown(showEditor.dispose);
        final (
          :editor,
          :main,
          :playerStates,
          :clipBloc,
          :gate,
          :repository,
          :clip,
          :messengerKey,
        ) = await pumpEditor(
          tester,
          accessibleNavigation: true,
          wrapHome: (context, editorBody) => ValueListenableBuilder<bool>(
            valueListenable: showEditor,
            builder: (_, active, _) => Scaffold(
              body: active ? editorBody : const Text('Profile screen'),
            ),
          ),
        );
        await triggerSmooth(tester, gate, clip);
        expect(find.text('Loop smoothed'), findsOneWidget);

        showEditor.value = false;
        await tester.pumpAndSettle();

        expect(find.text('Profile screen'), findsOneWidget);
        expect(find.text('Loop smoothed'), findsNothing);
      },
    );

    testWidgets(
      'leaves an unrelated front snackbar alone when queued behind it and does not linger after navigation',
      (tester) async {
        final (
          :editor,
          :main,
          :playerStates,
          :clipBloc,
          :gate,
          :repository,
          :clip,
          :messengerKey,
        ) = await pumpEditor(
          tester,
        );

        messengerKey.currentState!.showSnackBar(
          DivineSnackbarContainer.snackBar(
            'Other notice',
            duration: const Duration(seconds: 2),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Other notice'), findsOneWidget);

        await triggerSmooth(tester, gate, clip);
        // Queued behind 'Other notice'.
        expect(find.text('Other notice'), findsOneWidget);
        expect(find.text('Loop smoothed'), findsNothing);

        final navigator = Navigator.of(tester.element(find.text('Align loop')));
        navigator.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Publish screen')),
          ),
        );
        await tester.pumpAndSettle();

        // Unrelated front snackbar is still untouched while visible.
        expect(find.text('Other notice'), findsOneWidget);

        // Once the front snackbar expires, the stale loop-repair snackbar
        // closes itself instead of lingering on the Publish screen.
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Other notice'), findsNothing);
        expect(find.text('Loop smoothed'), findsNothing);
      },
    );

    group('for a loop that cannot be aligned', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      void verifyRepairs(MockLoopAlignmentRepository repository, int count) =>
          verify(
            () => repository.repair(
              any(),
              taskId: any(named: 'taskId'),
              onProgress: any(named: 'onProgress'),
            ),
          ).called(count);

      testWidgets('dims the tool and explains it over the open sheet', (
        tester,
      ) async {
        final editor = await pumpEditor(tester, outlook: .noMatch);

        await tester.tap(find.text('More edit'));
        await tester.pumpAndSettle();

        final tool = find.descendant(
          of: find.byType(VideoEditorMainActionsSheet),
          matching: find.bySemanticsLabel(l10n.videoEditorLoopSemanticLabel),
        );
        expect(
          tester.getSemantics(tool),
          isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
        );

        await tester.tap(tool);
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorLoopUnavailableTitle), findsOneWidget);
        expect(find.text(l10n.videoEditorLoopUnavailableBody), findsOneWidget);
        expect(
          find.text(l10n.videoEditorLoopUnavailableNoMatch),
          findsOneWidget,
        );

        await tester.tap(find.text(l10n.commonClose));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorLoopUnavailableTitle), findsNothing);
        expect(find.byType(VideoEditorMainActionsSheet), findsOneWidget);
        verifyNever(
          () => editor.repository.repair(
            any(),
            taskId: any(named: 'taskId'),
            onProgress: any(named: 'onProgress'),
          ),
        );
      });

      testWidgets('remembers a repair that found nothing', (tester) async {
        final editor = await pumpEditor(tester);

        await tester.tap(find.text('Align loop'));
        await tester.pump();
        editor.gate.complete(const LoopRepairResult(status: .noMatch));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoEditorLoopUnavailableNoMatch),
          findsOneWidget,
        );
        expect(find.byType(DivineSnackbarContainer), findsNothing);

        await tester.tap(find.text(l10n.commonClose));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Align loop'));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoEditorLoopUnavailableNoMatch),
          findsOneWidget,
        );
        verifyRepairs(editor.repository, 1);
      });

      testWidgets('calls a repaired loop smooth until it is undone', (
        tester,
      ) async {
        final editor = await pumpEditor(tester);
        await tester.tap(find.text('Align loop'));
        await tester.pump();
        editor.gate.complete(repairedLoopResult([editor.clip]));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Align loop'));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorLoopAlreadySmooth), findsOneWidget);
        expect(find.text(l10n.videoEditorLoopUnavailableTitle), findsNothing);
        verifyRepairs(editor.repository, 1);

        await tester.tap(find.text(l10n.commonClose));
        await tester.pumpAndSettle();
        editor.clipBloc.add(ClipEditorInitialized([editor.clip]));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Align loop'));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorLoopAlreadySmooth), findsNothing);
      });

      testWidgets('looks again once a clip changed', (tester) async {
        final editor = await pumpEditor(tester, outlook: .noMatch);
        await tester.tap(find.text('Align loop'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.commonClose));
        await tester.pumpAndSettle();

        when(
          () => editor.repository.outlook(any(), taskId: any(named: 'taskId')),
        ).thenAnswer((_) async => LoopRepairOutlook.possible);
        editor.clipBloc.add(
          ClipEditorInitialized([
            editor.clip.copyWith(trimEnd: const Duration(milliseconds: 500)),
          ]),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Align loop'));
        await tester.pump();

        verifyRepairs(editor.repository, 1);
        editor.gate.complete(const LoopRepairResult(status: .noMatch));
        await tester.pumpAndSettle();
      });
    });
  });
}
