// ABOUTME: Widget tests for VideoEditorMainOverlayActions toolbar.
// ABOUTME: Tests button rendering, music sub-editor hiding, and close/done.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/text_wrap_hint/text_wrap_hint_cubit.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/sticker_emoji_font.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight_host.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_landing.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_finish_listener.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_glass.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_glass_icon_button.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_overlay_actions.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_toolbar.dart';
import 'package:openvine/widgets/video_feed_item/center_playback_control.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

import '../../../helpers/go_router.dart';
import '../../../helpers/video_editor/loop_repair.dart';

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

final _clip = DivineVideoClip(
  id: 'clip',
  video: EditorVideo.file('/clip.mp4'),
  duration: const Duration(seconds: 5),
  recordedAt: DateTime(2026),
  targetAspectRatio: model.AspectRatio.vertical,
  originalAspectRatio: 9 / 16,
);

class _MockDivineVideoDraft extends Mock implements DivineVideoDraft {}

class _MockEditor extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockEditor';
}

class _FakeVideoEditorNotifier extends VideoEditorNotifier {
  _FakeVideoEditorNotifier({
    required this.initialState,
    required this.activeDraft,
    this.saveAsDraftResult = DraftSaveOutcome.saved,
  });

  final VideoEditorProviderState initialState;
  final DivineVideoDraft activeDraft;
  final DraftSaveOutcome saveAsDraftResult;

  int saveAsDraftCalls = 0;

  @override
  VideoEditorProviderState build() => initialState;

  @override
  DivineVideoDraft getActiveDraft({
    bool isAutosave = false,
    bool forPublish = false,
    String? draftId,
  }) => activeDraft;

  @override
  Future<DraftSaveOutcome> saveAsDraft({
    bool enforceCreateNewDraft = false,
  }) async {
    saveAsDraftCalls++;
    return saveAsDraftResult;
  }
}

class _FakeVideoPublishNotifier extends VideoPublishNotifier {
  int clearAllCalls = 0;
  final keepAutosavedDraftValues = <bool>[];

  @override
  VideoPublishProviderState build() => const VideoPublishProviderState();

  @override
  Future<void> clearAll({bool keepAutosavedDraft = false}) async {
    clearAllCalls++;
    keepAutosavedDraftValues.add(keepAutosavedDraft);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final l10n = lookupAppLocalizations(const Locale('en'));
  final closeLabel = l10n.videoEditorCloseEditorSemanticLabel;
  final doneLabel = l10n.videoEditorContinueToPostDetailsSemanticLabel;

  group(VideoEditorMainOverlayActions, () {
    late _MockVideoEditorMainBloc mockBloc;
    late ClipEditorBloc clipEditorBloc;
    late MockGoRouter mockGoRouter;
    late _FakeVideoEditorNotifier fakeVideoEditorNotifier;
    late _FakeVideoPublishNotifier fakeVideoPublishNotifier;

    setUp(() {
      mockBloc = _MockVideoEditorMainBloc();
      clipEditorBloc = ClipEditorBloc(
        onFinalClipInvalidated: () {},
        saveClipToLibrary: ({required clip}) async => false,
      );
      mockGoRouter = MockGoRouter();

      when(
        () => mockBloc.state,
      ).thenReturn(const VideoEditorMainState(isQuickEdit: true));
      when(
        () => mockBloc.stream,
      ).thenAnswer((_) => const Stream<VideoEditorMainState>.empty());
      when(() => mockGoRouter.pop<Object?>(any())).thenAnswer((_) async {});
    });

    tearDown(() => clipEditorBloc.close());

    Widget buildWidget({
      VideoEditorMainState? state,
      bool isAutosavedDraft = false,
      bool hasBeenEdited = false,
      DraftSaveOutcome saveAsDraftResult = DraftSaveOutcome.saved,
      LoopSuggestionCubit? loopCubit,
      ProImageEditorState? editor,
      VideoEditorMainBloc? mainBloc,
      TimelineOverlayBloc? overlayBloc,
      ValueNotifier<bool>? actionsVisible,
      VoidCallback? onOpenMusicLibrary,
      ValueChanged<model.AudioEvent>? onReplaceSong,
      bool largeScreenLayout = false,
    }) {
      if (state != null) {
        when(() => mockBloc.state).thenReturn(state);
      }

      final mockDraft = _MockDivineVideoDraft();
      when(() => mockDraft.hasBeenEdited).thenReturn(hasBeenEdited);

      fakeVideoEditorNotifier = _FakeVideoEditorNotifier(
        initialState: VideoEditorProviderState(
          isAutosavedDraft: isAutosavedDraft,
        ),
        activeDraft: mockDraft,
        saveAsDraftResult: saveAsDraftResult,
      );
      fakeVideoPublishNotifier = _FakeVideoPublishNotifier();

      return ProviderScope(
        overrides: [
          videoEditorProvider.overrideWith(() => fakeVideoEditorNotifier),
          videoPublishProvider.overrideWith(() => fakeVideoPublishNotifier),
        ],
        child: MockGoRouterProvider(
          goRouter: mockGoRouter,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: largeScreenLayout
                ? (context, child) => AdaptiveLayoutScope(child: child!)
                : null,
            home: Scaffold(
              body: VideoEditorScope(
                editorKey: GlobalKey(),
                editorOverride: editor,
                removeAreaKey: GlobalKey(),
                originalClipAspectRatio: 9 / 16,
                bodySizeNotifier: ValueNotifier(const Size(400, 600)),
                zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
                playTimeNotifier: ValueNotifier(Duration.zero),
                playheadAdvancingNotifier: ValueNotifier<bool>(false),
                fromLibrary: false,
                onOpenCamera: () {},
                onOpenClipsEditor: () {},
                onAddStickers: () {},
                onOpenMusicLibrary: onOpenMusicLibrary ?? () {},
                onReplaceSong: onReplaceSong,
                onOpenVoiceOver: () {},
                onOpenCaptions: () {},
                onOpenEffects: () {},
                onAddEditTextLayer: ([layer]) async => null,
                child: MultiBlocProvider(
                  providers: [
                    BlocProvider<VideoEditorMainBloc>.value(
                      value: mainBloc ?? mockBloc,
                    ),
                    BlocProvider<ClipEditorBloc>.value(value: clipEditorBloc),
                    if (overlayBloc == null)
                      BlocProvider(create: (_) => TimelineOverlayBloc())
                    else
                      BlocProvider.value(value: overlayBloc),
                    BlocProvider(create: (_) => TextWrapHintCubit()),
                    if (loopCubit == null)
                      BlocProvider(
                        create: (_) => LoopSuggestionCubit(
                          repository: noMatchLoopRepository(),
                        ),
                      )
                    else
                      BlocProvider.value(value: loopCubit),
                  ],
                  child: VideoEditorFinishListener(
                    child: actionsVisible == null
                        ? const VideoEditorMainOverlayActions()
                        : ValueListenableBuilder<bool>(
                            valueListenable: actionsVisible,
                            builder: (_, visible, _) => visible
                                ? const VideoEditorMainOverlayActions()
                                : const SizedBox.shrink(),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('slides the top buttons in from above while the editor opens '
        'out of the recorder', (tester) async {
      final arrival = AnimationController(vsync: tester);
      addTearDown(arrival.dispose);
      final flight = RecorderEditorFlight(
        opening: RecorderEditorOpening(
          firstClip: null,
          startFrame: RecorderStartFrame(),
        ),
        motion: kAlwaysCompleteAnimation,
        pictureOpacity: kAlwaysCompleteAnimation,
        arrival: arrival,
      );
      addTearDown(flight.dispose);
      await tester.pumpWidget(
        RecorderEditorFlightScope(flight: flight, child: buildWidget()),
      );
      final toolbar = find.byType(VideoEditorToolbar);
      expect(tester.getRect(toolbar).bottom, lessThanOrEqualTo(0));

      arrival.value = 1;
      await tester.pump();

      expect(tester.getRect(toolbar).top, greaterThanOrEqualTo(0));
    });

    testWidgets('takes Play off the video at once and the top buttons out '
        'above when the editor is left for the post details', (tester) async {
      final route = AnimationController(vsync: tester);
      addTearDown(route.dispose);
      final geometry = VideoEditorCanvasGeometry(
        bodySize: const Size(800, 600),
        originalAspectRatio: 9 / 16,
      );
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: EditorMetadataFlightHost(
            child: Stack(
              textDirection: TextDirection.ltr,
              fit: StackFit.expand,
              children: [
                EditorMetadataFlightRegion(
                  child: EditorMetadataCanvasTarget(
                    geometry: geometry,
                    child: const ColoredBox(color: Color(0xFF00FF00)),
                  ),
                ),
                buildWidget(
                  state: const VideoEditorMainState(
                    isQuickEdit: true,
                    isPlayerReady: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      double playOpacity() => tester
          .widgetList<Opacity>(
            find.ancestor(
              of: find.byType(CenterPlaybackControl),
              matching: find.byType(Opacity),
            ),
          )
          .fold(1, (product, fade) => product * fade.opacity);
      final toolbar = find.byType(VideoEditorToolbar);
      expect(playOpacity(), equals(1));
      expect(tester.getRect(toolbar).top, greaterThanOrEqualTo(0));

      final flight = tester
          .state<EditorMetadataFlightHostState>(
            find.byType(EditorMetadataFlightHost),
          )
          .takeOff();
      expect(flight, isNotNull);
      flight!.follow(route);
      route.value = 0.2;
      await tester.pump();
      expect(flight.departure.value, lessThan(0.6));
      expect(playOpacity(), equals(0));

      route.value = 1;
      await tester.pump();
      expect(tester.getRect(toolbar).bottom, lessThanOrEqualTo(0));
    });

    group('renders', () {
      testWidgets(
        'quick audio opens the music picker until Timeline is chosen',
        (tester) async {
          final main = VideoEditorMainBloc(startWithQuickTools: true);
          addTearDown(main.close);
          var picked = 0;
          await tester.pumpWidget(
            buildWidget(mainBloc: main, onOpenMusicLibrary: () => picked++),
          );
          await tester.tap(find.text(l10n.videoEditorAudioAddAudio));
          await tester.pump();
          expect(picked, 1);
          main.add(const VideoEditorTimelineOpened());
          await tester.pumpAndSettle();
          expect(find.text(l10n.videoEditorAudioAddAudio), findsNothing);
        },
      );

      group('quick audio', () {
        final song = model.AudioEvent(
          id: 'song',
          pubkey: 'p',
          createdAt: 1,
          url: 'asset://song.mp3',
          title: 'Feeling Good',
        );
        final voiceOver = model.AudioEvent(
          id: '${model.AudioEvent.voiceOverIdPrefix}_1',
          pubkey: 'p',
          createdAt: 1,
          url: '/voice.m4a',
          title: 'Recording 1',
        );

        Future<({int added, List<model.AudioEvent> replaced})> tapChip(
          WidgetTester tester, {
          required List<model.AudioEvent> tracks,
          required String label,
        }) async {
          var added = 0;
          final replaced = <model.AudioEvent>[];
          final overlay = TimelineOverlayBloc();
          addTearDown(overlay.close);
          overlay.add(
            TimelineOverlayItemsUpdate(
              layers: const [],
              filters: const [],
              audioTracks: tracks,
              totalVideoDuration: const Duration(seconds: 5),
            ),
          );
          await tester.pumpWidget(
            buildWidget(
              overlayBloc: overlay,
              onOpenMusicLibrary: () => added++,
              onReplaceSong: replaced.add,
            ),
          );
          await tester.pump();
          await tester.tap(find.textContaining(label));
          await tester.pump();
          return (added: added, replaced: replaced);
        }

        testWidgets('replaces the song it names', (tester) async {
          final picks = await tapChip(
            tester,
            tracks: [song, voiceOver],
            label: 'Feeling Good',
          );

          expect(picks.replaced.map((s) => s.id), equals([song.id]));
          expect(picks.added, isZero);
        });

        testWidgets('adds a song beside a voice-over', (tester) async {
          final picks = await tapChip(
            tester,
            tracks: [voiceOver],
            label: l10n.videoEditorAudioAddAudio,
          );

          expect(picks.added, equals(1));
          expect(picks.replaced, isEmpty);
        });
      });

      testWidgets('lays back, audio and help on the glass of the dock', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorMainState(
              isQuickEdit: true,
              isPlayerReady: true,
            ),
          ),
        );

        expect(
          find.descendant(
            of: find.byType(VideoEditorGlass),
            matching: find.text(l10n.videoEditorAudioAddAudio),
          ),
          findsOneWidget,
        );
        for (final label in [
          l10n.videoEditorCloseEditorSemanticLabel,
          l10n.cameraTipsOpenLabel,
        ]) {
          expect(
            find.ancestor(
              of: find.bySemanticsLabel(label),
              matching: find.byType(VideoEditorGlassIconButton),
            ),
            findsOneWidget,
          );
        }
        semantics.dispose();
      });

      testWidgets('shows Play over a paused video in the start view only', (
        tester,
      ) async {
        double opacity() => tester
            .widget<AnimatedOpacity>(
              find
                  .ancestor(
                    of: find.byType(CenterPlaybackControl),
                    matching: find.byType(AnimatedOpacity),
                  )
                  .first,
            )
            .opacity;
        const paused = VideoEditorMainState(
          isQuickEdit: true,
          isPlayerReady: true,
        );
        await tester.pumpWidget(buildWidget(state: paused));
        expect(opacity(), 1);

        for (final state in [
          paused.copyWith(isPlaying: true),
          paused.copyWith(isLayerInteractionActive: true),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(buildWidget(state: state));
          expect(opacity(), 0);
        }

        for (final state in [
          paused.copyWith(isPlayerReady: false),
          paused.copyWith(isQuickEdit: false),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(buildWidget(state: state));
          expect(find.byType(CenterPlaybackControl), findsNothing);
        }
      });

      testWidgets('offers Play after the clips failed to load', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorMainState(
              isQuickEdit: true,
              hasPlayerLoadFailed: true,
            ),
          ),
        );

        expect(find.byType(CenterPlaybackControl), findsOneWidget);
      });

      testWidgets('takes Play off the video while a text is selected', (
        tester,
      ) async {
        final overlay = TimelineOverlayBloc();
        addTearDown(overlay.close);
        final layer = TextLayer(text: 'Hi');
        overlay.add(
          TimelineOverlayItemsUpdate(
            layers: [layer],
            filters: const [],
            audioTracks: const [],
            totalVideoDuration: const Duration(seconds: 3),
          ),
        );
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorMainState(
              isQuickEdit: true,
              isPlayerReady: true,
            ),
            overlayBloc: overlay,
          ),
        );
        expect(find.byType(CenterPlaybackControl), findsOneWidget);

        overlay.add(TimelineOverlayItemSelected(layer.id));
        await tester.pump();
        await tester.pump();

        expect(find.byType(CenterPlaybackControl), findsNothing);
      });

      testWidgets('lets touches on Play through to the canvas and offers a '
          'screen reader the button', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorMainState(
              isQuickEdit: true,
              isPlayerReady: true,
            ),
          ),
        );
        expect(
          find.byType(CenterPlaybackControl).hitTestable(),
          findsNothing,
        );

        tester.semantics.tap(
          find.semantics.byLabel(l10n.videoEditorPlaySemanticLabel),
        );

        verify(
          () => mockBloc.add(const VideoEditorPlaybackToggleRequested()),
        ).called(1);
        semantics.dispose();
      });

      testWidgets('blocks continuing while a loop repair is running', (
        tester,
      ) async {
        final cubit = pendingLoopCubit();
        addTearDown(cubit.close);
        beginPendingLoop(cubit, []);
        await tester.pumpWidget(buildWidget(loopCubit: cubit));

        expect(
          tester
              .widget<VideoEditorToolbar>(find.byType(VideoEditorToolbar))
              .onDone,
          isNull,
        );

        await cubit.cancel();
        await tester.pump();
        expect(
          tester
              .widget<VideoEditorToolbar>(find.byType(VideoEditorToolbar))
              .onDone,
          isNotNull,
        );
      });

      testWidgets('renders $VideoEditorMainOverlayActions', (tester) async {
        await tester.pumpWidget(buildWidget());

        expect(find.byType(VideoEditorMainOverlayActions), findsOneWidget);
      });

      testWidgets('renders $VideoEditorToolbar', (tester) async {
        await tester.pumpWidget(buildWidget());

        expect(find.byType(VideoEditorToolbar), findsOneWidget);
      });

      testWidgets('renders Close button with caret-left icon', (tester) async {
        await tester.pumpWidget(buildWidget());

        expect(find.bySemanticsLabel(closeLabel), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is DivineIconButton && w.icon == DivineIconName.caretLeft,
          ),
          findsOneWidget,
        );
      });

      testWidgets('renders Done button with caret-right icon', (tester) async {
        await tester.pumpWidget(buildWidget());

        expect(
          find.bySemanticsLabel(doneLabel),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is DivineIcon && w.icon == DivineIconName.arrowRight,
          ),
          findsOneWidget,
        );
      });

      testWidgets('renders Tips button with question icon', (tester) async {
        await tester.pumpWidget(buildWidget());

        expect(
          find.bySemanticsLabel(l10n.cameraTipsOpenLabel),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is DivineIconButton && w.icon == DivineIconName.question,
          ),
          findsOneWidget,
        );
      });
    });

    group('music sub-editor hiding', () {
      Finder findOverlayOpacity() => find
          .descendant(
            of: find.byType(VideoEditorMainOverlayActions),
            matching: find.byType(AnimatedOpacity),
          )
          .first;

      testWidgets('is hidden when music sub-editor is open', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorMainState(
              openSubEditor: SubEditorType.music,
            ),
          ),
        );
        // Use pump instead of pumpAndSettle — CircularProgressIndicator
        // never settles.
        await tester.pump(const Duration(milliseconds: 300));

        final animatedOpacity = tester.widget<AnimatedOpacity>(
          findOverlayOpacity(),
        );
        expect(animatedOpacity.opacity, equals(0));
      });

      testWidgets('is visible when no sub-editor is open', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump(const Duration(milliseconds: 300));

        final animatedOpacity = tester.widget<AnimatedOpacity>(
          findOverlayOpacity(),
        );
        expect(animatedOpacity.opacity, equals(1));
      });

      testWidgets('is visible when non-music sub-editor is open', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorMainState(
              openSubEditor: SubEditorType.text,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final animatedOpacity = tester.widget<AnimatedOpacity>(
          findOverlayOpacity(),
        );
        expect(animatedOpacity.opacity, equals(1));
      });
    });

    group('interactions', () {
      testWidgets('delivers a pending handover while actions are unmounted', (
        tester,
      ) async {
        final editor = _MockEditor();
        final bloc = VideoEditorMainBloc();
        addTearDown(bloc.close);
        final visible = ValueNotifier(true);
        addTearDown(visible.dispose);
        final font = Completer<bool>();
        debugLoadStickerEmojiFont = () => font.future;
        addTearDown(resetStickerEmojiFontForTesting);
        final meta = const SocialStickerData(
          kind: SocialStickerKind.hashtag,
          hashtag: 'party🎉',
        ).toMeta();
        when(() => editor.activeLayers).thenReturn([
          WidgetLayer(widget: const SizedBox(), meta: meta),
        ]);
        when(() => editor.mounted).thenReturn(true);
        await tester.pumpWidget(
          buildWidget(editor: editor, mainBloc: bloc, actionsVisible: visible),
        );
        tester
            .widget<VideoEditorToolbar>(find.byType(VideoEditorToolbar))
            .onDone!();
        await tester.pump();
        expect(bloc.state.isFinishing, isTrue);

        visible.value = false;
        await tester.pump();
        expect(find.byType(VideoEditorMainOverlayActions), findsNothing);
        font.complete(true);
        await tester.pump();

        expect(bloc.state.handOverCounter, 1);
        verify(editor.doneEditing).called(1);
      });

      testWidgets('hands the edit over once for two Done calls in one task', (
        tester,
      ) async {
        final editor = _MockEditor();
        final bloc = VideoEditorMainBloc();
        addTearDown(bloc.close);
        final font = Completer<bool>();
        debugLoadStickerEmojiFont = () => font.future;
        addTearDown(resetStickerEmojiFontForTesting);
        final meta = const SocialStickerData(
          kind: SocialStickerKind.hashtag,
          hashtag: 'party🎉',
        ).toMeta();
        when(() => editor.activeLayers).thenReturn([
          WidgetLayer(widget: const SizedBox(), meta: meta),
        ]);
        when(() => editor.mounted).thenReturn(true);
        await tester.pumpWidget(buildWidget(editor: editor, mainBloc: bloc));

        final done = tester
            .widget<VideoEditorToolbar>(
              find.byType(VideoEditorToolbar),
            )
            .onDone!;
        done();
        done();
        await tester.pump();
        expect(bloc.state.isFinishing, isTrue);
        verifyNever(editor.doneEditing);

        font.complete(true);
        await tester.pump();

        verify(editor.doneEditing).called(1);
        expect(bloc.state.isFinishing, isFalse);
      });

      testWidgets('Close cancels a pending handover owned by the main bloc', (
        tester,
      ) async {
        final editor = _MockEditor();
        final bloc = VideoEditorMainBloc(startWithQuickTools: true);
        addTearDown(bloc.close);
        final font = Completer<bool>();
        debugLoadStickerEmojiFont = () => font.future;
        addTearDown(resetStickerEmojiFontForTesting);
        final meta = const SocialStickerData(
          kind: SocialStickerKind.hashtag,
          hashtag: 'party🎉',
        ).toMeta();
        when(() => editor.activeLayers).thenReturn([
          WidgetLayer(widget: const SizedBox(), meta: meta),
        ]);
        when(() => editor.mounted).thenReturn(true);
        await tester.pumpWidget(
          buildWidget(
            editor: editor,
            mainBloc: bloc,
            isAutosavedDraft: true,
            hasBeenEdited: true,
          ),
        );
        tester
            .widget<VideoEditorToolbar>(find.byType(VideoEditorToolbar))
            .onDone!();
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(closeLabel));
        await tester.pumpAndSettle();
        expect(find.text(l10n.videoEditorSaveDraftTitle), findsOneWidget);

        font.complete(true);
        await tester.pump();

        verifyNever(editor.doneEditing);
        expect(bloc.state.isFinishing, isFalse);
      });

      testWidgets('turns Done off while the edit is handed over', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(state: const VideoEditorMainState(isFinishing: true)),
        );

        expect(
          tester
              .widget<VideoEditorToolbar>(find.byType(VideoEditorToolbar))
              .onDone,
          isNull,
        );
      });

      testWidgets(
        'tapping Close when no sub-editor is open calls context.pop',
        (tester) async {
          await tester.pumpWidget(buildWidget());

          await tester.tap(find.bySemanticsLabel(closeLabel));

          verify(() => mockGoRouter.pop<Object?>(any())).called(1);
        },
      );

      testWidgets('autosaved draft without edits closes directly', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(isAutosavedDraft: true));

        await tester.tap(find.bySemanticsLabel(closeLabel));
        await tester.pumpAndSettle();

        verify(() => mockGoRouter.pop<Object?>(any())).called(1);
        expect(find.text('Save your draft?'), findsNothing);
      });

      testWidgets('autosaved draft with edits shows save/discard prompt', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(isAutosavedDraft: true, hasBeenEdited: true),
        );

        await tester.tap(find.bySemanticsLabel(closeLabel));
        await tester.pumpAndSettle();

        expect(find.text('Save your draft?'), findsOneWidget);
        expect(find.text('Save draft'), findsOneWidget);
        expect(find.text('Discard changes'), findsOneWidget);
      });

      testWidgets(
        'save draft action calls saveAsDraft, closes twice and shows success snackbar',
        (tester) async {
          await tester.pumpWidget(
            buildWidget(isAutosavedDraft: true, hasBeenEdited: true),
          );

          await tester.tap(find.bySemanticsLabel(closeLabel));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Save draft'));
          await tester.pumpAndSettle();

          expect(fakeVideoEditorNotifier.saveAsDraftCalls, equals(1));
          verify(() => mockGoRouter.pop<Object?>(any())).called(2);
          expect(find.text('Saved to library'), findsOneWidget);
          // The draft owns the session now; leaving it selected would carry
          // its clips — and their aspect ratio — into the next camera open.
          expect(fakeVideoPublishNotifier.clearAllCalls, equals(1));
          // `saveAsDraft` already awaited the autosave delete, so this clear
          // must not re-issue it: a late fixed-id delete would wipe whatever
          // session is active by the time it lands.
          expect(fakeVideoPublishNotifier.keepAutosavedDraftValues, [isTrue]);
        },
      );

      testWidgets('discard action clears publish state and closes twice', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(isAutosavedDraft: true, hasBeenEdited: true),
        );

        await tester.tap(find.bySemanticsLabel(closeLabel));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Discard changes'));
        await tester.pumpAndSettle();

        expect(fakeVideoPublishNotifier.clearAllCalls, equals(1));
        verify(() => mockGoRouter.pop<Object?>(any())).called(2);
      });

      testWidgets(
        'save draft failure keeps editor open and shows failure snackbar',
        (tester) async {
          await tester.pumpWidget(
            buildWidget(
              isAutosavedDraft: true,
              hasBeenEdited: true,
              saveAsDraftResult: DraftSaveOutcome.failed,
            ),
          );

          await tester.tap(find.bySemanticsLabel(closeLabel));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Save draft'));
          await tester.pumpAndSettle();

          expect(fakeVideoEditorNotifier.saveAsDraftCalls, equals(1));
          verify(() => mockGoRouter.pop<Object?>(any())).called(1);
          expect(find.text('Failed to save'), findsOneWidget);
          expect(find.bySemanticsLabel(closeLabel), findsOneWidget);
          // Nothing was saved, so the session is all the user has left.
          expect(fakeVideoPublishNotifier.clearAllCalls, isZero);
        },
      );

      testWidgets('save draft already in flight leaves the prompt open with no '
          'snackbar or navigation', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            isAutosavedDraft: true,
            hasBeenEdited: true,
            saveAsDraftResult: DraftSaveOutcome.alreadyInProgress,
          ),
        );

        await tester.tap(find.bySemanticsLabel(closeLabel));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save draft'));
        await tester.pumpAndSettle();

        expect(fakeVideoEditorNotifier.saveAsDraftCalls, equals(1));
        verifyNever(() => mockGoRouter.pop<Object?>(any()));
        expect(find.text('Saved to library'), findsNothing);
        expect(find.text('Failed to save'), findsNothing);
        // The prompt stays open so the in-flight save can land.
        expect(find.text('Save your draft?'), findsOneWidget);
      });
    });

    group('system back', () {
      testWidgets('a saved draft refuses the back swipe', (tester) async {
        await tester.pumpWidget(buildWidget());

        final route = ModalRoute.of(
          tester.element(find.byType(VideoEditorToolbar)),
        )!;
        // The iOS back swipe only starts on a route that would pop.
        expect(route.popDisposition, equals(RoutePopDisposition.doNotPop));
      });

      testWidgets('a saved draft still leaves through the close button flow', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        verify(() => mockGoRouter.pop<Object?>(any())).called(1);
      });

      testWidgets('leaves the editor from the timeline too', (tester) async {
        await tester.pumpWidget(
          buildWidget(state: const VideoEditorMainState()),
        );

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        verify(() => mockGoRouter.pop<Object?>(any())).called(1);
        verifyNever(() => mockBloc.add(const VideoEditorTimelineClosed()));
      });

      testWidgets('an edited autosaved draft asks before leaving', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(isAutosavedDraft: true, hasBeenEdited: true),
        );

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Save your draft?'), findsOneWidget);
        verifyNever(() => mockGoRouter.pop<Object?>(any()));
      });

      testWidgets('leaves the editor open while a sub-editor is open', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorMainState(
              openSubEditor: SubEditorType.music,
            ),
          ),
        );

        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 300));

        verifyNever(() => mockGoRouter.pop<Object?>(any()));
      });

      testWidgets('closes an open clip instead of the editor', (tester) async {
        await tester.pumpWidget(buildWidget());
        clipEditorBloc
          ..add(ClipEditorInitialized([_clip]))
          ..add(const ClipEditorEditingToggled());
        await tester.runAsync(pumpEventQueue);
        expect(clipEditorBloc.state.isEditing, isTrue);

        await tester.binding.handlePopRoute();
        await tester.runAsync(pumpEventQueue);

        expect(clipEditorBloc.state.isEditing, isFalse);
        verifyNever(() => mockGoRouter.pop<Object?>(any()));
      });

      testWidgets('leaves an open clip alone while a sub-editor takes back', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorMainState(
              openSubEditor: SubEditorType.music,
            ),
          ),
        );
        clipEditorBloc
          ..add(ClipEditorInitialized([_clip]))
          ..add(const ClipEditorEditingToggled());
        await tester.runAsync(pumpEventQueue);
        expect(clipEditorBloc.state.isEditing, isTrue);

        await tester.binding.handlePopRoute();
        await tester.runAsync(pumpEventQueue);

        expect(clipEditorBloc.state.isEditing, isTrue);
        verifyNever(() => mockGoRouter.pop<Object?>(any()));
      });
    });

    group('stop-motion minimum length gate', () {
      DivineVideoClip stopMotionClip(Duration total) => DivineVideoClip(
        id: 'sm1',
        stopMotionFrames: [
          StopMotionClipFrame(path: '/frames/f0.jpg', duration: total),
        ],
        duration: total,
        recordedAt: DateTime(2024),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );

      Finder doneButton() => find.ancestor(
        of: find.byWidgetPredicate(
          (w) => w is DivineIcon && w.icon == DivineIconName.arrowRight,
        ),
        matching: find.byType(DivineIconButton),
      );

      testWidgets('a too-short composition shows the snackbar and stays', (
        tester,
      ) async {
        clipEditorBloc.add(
          ClipEditorInitialized([
            stopMotionClip(const Duration(milliseconds: 500)),
          ]),
        );
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        await tester.tap(doneButton());
        await tester.pump();

        expect(
          find.text(l10n.videoEditorStopMotionTooShortSnackbar(1)),
          findsOneWidget,
        );
      });

      testWidgets('a long-enough composition passes without a snackbar', (
        tester,
      ) async {
        clipEditorBloc.add(
          ClipEditorInitialized([stopMotionClip(const Duration(seconds: 2))]),
        );
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        await tester.tap(doneButton());
        await tester.pump();

        expect(
          find.text(l10n.videoEditorStopMotionTooShortSnackbar(1)),
          findsNothing,
        );
      });
    });

    group('stop-motion frames chip', () {
      DivineVideoClip clipWithHolds(List<int> holds) {
        final frames = [
          for (final (i, hold) in holds.indexed)
            StopMotionClipFrame(
              path: '/frames/f$i.jpg',
              duration: StopMotionFrameOps.framesPerImageToDuration(hold),
            ),
        ];
        return DivineVideoClip(
          id: 'sm1',
          stopMotionFrames: frames,
          duration: StopMotionFrameOps.totalDuration(frames),
          recordedAt: DateTime(2024),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );
      }

      testWidgets('shows the shared global hold', (tester) async {
        clipEditorBloc.add(
          ClipEditorInitialized([
            clipWithHolds([3, 3, 3]),
          ]),
        );
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          find.text(l10n.videoEditorStopMotionFramesCount(3)),
          findsOneWidget,
        );
      });

      testWidgets('exposes at least a 48dp square tap target', (tester) async {
        clipEditorBloc.add(
          ClipEditorInitialized([
            clipWithHolds([3, 3, 3]),
          ]),
        );
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        final chipLabel = find.text(l10n.videoEditorStopMotionFramesCount(3));
        expect(chipLabel, findsOneWidget);

        // The visible pill is ~28dp tall; the tap target must still reach the
        // 48dp minimum touch size.
        final tapTarget = find
            .ancestor(of: chipLabel, matching: find.byType(GestureDetector))
            .first;
        final size = tester.getSize(tapTarget);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
        // ...but it must NOT stretch to fill the toolbar's loose height (a
        // plain Center did, dragging the whole back/done row down the editor).
        expect(size.height, lessThan(80));
      });

      testWidgets('shows the most common hold instead of the bare label when '
          'frames disagree', (tester) async {
        clipEditorBloc.add(
          ClipEditorInitialized([
            clipWithHolds([2, 2, 1, 2]),
          ]),
        );
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          find.text(l10n.videoEditorStopMotionFramesCount(2)),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoEditorStopMotionFramesPerImageLabel),
          findsNothing,
        );
      });
    });
  });
}
