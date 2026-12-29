// ABOUTME: Widget tests for TimelineOverlayControls.
// ABOUTME: Verifies rendering for each overlay type with proper
// ABOUTME: VideoEditorScope in the tree.

import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:models/models.dart' hide AspectRatio;
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/style_clipboard/style_clipboard_cubit.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/blocs/video_editor/tune_editor/video_editor_tune_bloc.dart';
import 'package:openvine/blocs/video_editor/voice_effect/voice_effect_preset.dart';
import 'package:openvine/blocs/video_editor/voice_over/voice_over_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/audio_visualizer_look.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/clip_sound_fit.dart';
import 'package:openvine/models/video_editor/clip_speed_choice.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_center_path.dart';
import 'package:openvine/models/video_editor/filter_settings.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/layer_style.dart';
import 'package:openvine/models/video_editor/saved_title_style.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/title_style.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/saved_title_style_repository_provider.dart';
import 'package:openvine/providers/voice_effect_providers.dart';
import 'package:openvine/repositories/saved_title_style_repository.dart';
import 'package:openvine/services/video_editor/voice_effect_service.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_sheet.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_clip_speed_sheet.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_fade_sheet.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_layer_animation_sheet.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_saved_title_styles_sheet.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_action_bar.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_controls.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_overlay_controls.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_voice_effect_sheet.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ChromaKey, EditorVideo;
import 'package:pro_video_editor/pro_video_editor.dart' as pve;
import 'package:riverpod/misc.dart' show Override;
import 'package:sound_service/sound_service.dart';

import '../../../../helpers/scroll.dart';
import '../../../../mocks/mock_path_provider_platform.dart';

class _ClipManagerWithThumbnail extends ClipManagerNotifier {
  static const thumbnailPath = '/documents/late_thumbnail.jpg';

  @override
  ClipManagerState build() => ClipManagerState(
    clips: [
      DivineVideoClip(
        id: 'clip-1',
        video: EditorVideo.file('/documents/clip-1.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
        thumbnailPath: thumbnailPath,
      ),
    ],
  );
}

class _MockTimelineOverlayBloc
    extends MockBloc<TimelineOverlayEvent, TimelineOverlayState>
    implements TimelineOverlayBloc {}

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

class _MockStateManager extends Mock implements StateManager {}

class _MockSavedTitleStyleRepository extends Mock
    implements SavedTitleStyleRepository {}

class _MockVoiceEffectService extends Mock implements VoiceEffectService {}

class _MockAudioClipPlayer extends Mock implements AudioClipPlayer {}

/// The editor provides the clip editor above the whole timeline; a sound's
/// controls read it to offer fitting the clips to the sound.
_MockClipEditorBloc _idleClipBloc() {
  final bloc = _MockClipEditorBloc();
  when(() => bloc.stream)
      .thenAnswer((_) => const Stream<ClipEditorState>.empty());
  when(() => bloc.state).thenReturn(const ClipEditorState());
  return bloc;
}

void main() {
  group(TimelineOverlayControls, () {
    late _MockTimelineOverlayBloc overlayBloc;
    late StyleClipboardCubit clipboard;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUpAll(() {
      registerFallbackValue(VoiceEffect.none);
      registerFallbackValue(const TimelineOverlayItemSelected(null));
      registerFallbackValue(const ClipEditorEditingStopped());
      registerFallbackValue(const VideoEditorSeekRequested(Duration.zero));
      registerFallbackValue(const AudioSourceConfig.file(''));
      registerFallbackValue(Duration.zero);
    });

    setUp(() {
      overlayBloc = _MockTimelineOverlayBloc();
      clipboard = StyleClipboardCubit();
      when(
        () => overlayBloc.stream,
      ).thenAnswer((_) => const Stream<TimelineOverlayState>.empty());
      when(() => overlayBloc.state).thenReturn(const TimelineOverlayState());
    });

    tearDown(() => clipboard.close());

    Widget buildWithEditor(
      TimelineOverlayItem item,
      _MockProImageEditorState mockEditor,
      _MockVideoEditorMainBloc mainBloc, {
      _MockClipEditorBloc? clipBloc,
      VideoEditorEffectsCubit? effectsCubit,
      VideoEditorFilterBloc? filterBloc,
      List<Override> overrides = const [],
      bool routed = false,
      ValueNotifier<Duration>? playTime,
    }) {
      final scaffold = Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
            BlocProvider<TimelineOverlayBloc>.value(value: overlayBloc),
            BlocProvider<ClipEditorBloc>.value(
              value: clipBloc ?? _idleClipBloc(),
            ),
            if (effectsCubit != null)
              BlocProvider<VideoEditorEffectsCubit>.value(value: effectsCubit),
            if (filterBloc != null)
              BlocProvider<VideoEditorFilterBloc>.value(value: filterBloc),
            BlocProvider(create: (_) => VideoEditorAudioVisualizerCubit()),
            BlocProvider.value(value: clipboard),
          ],
          child: VideoEditorScope(
            editorKey: GlobalKey(),
            removeAreaKey: GlobalKey(),
            originalClipAspectRatio: 9 / 16,
            bodySizeNotifier: ValueNotifier(const Size(400, 600)),
            zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
            playTimeNotifier: playTime ?? ValueNotifier(Duration.zero),
            playheadAdvancingNotifier: ValueNotifier<bool>(false),
            fromLibrary: false,
            onOpenCamera: () {},
            onOpenClipsEditor: () {},
            onAddStickers: () {},
            onAddEditTextLayer: ([layer]) async => null,
            onOpenMusicLibrary: () {},
            onOpenVoiceOver: () {},
            onOpenCaptions: () {},
            onOpenEffects: () {},
            editorOverride: mockEditor,
            child: TimelineOverlayControls(item: item),
          ),
        ),
      );
      return ProviderScope(
        overrides: overrides,
        // A sheet that closes itself through go_router needs one in the tree.
        child: routed
            ? MaterialApp.router(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: GoRouter(
                  routes: [
                    GoRoute(path: '/', builder: (_, _) => scaffold),
                  ],
                ),
              )
            : MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: scaffold,
              ),
      );
    }

    Widget build(TimelineOverlayItem item, {ClipEditorBloc? clipBloc}) {
      // The editor screen provides the main bloc above the whole timeline;
      // the layer bar reads the playhead from it.
      final mainBloc = _MockVideoEditorMainBloc();
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
      return ProviderScope(
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorScope(
              editorKey: GlobalKey(),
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
              onAddEditTextLayer: ([layer]) async => null,
              onOpenMusicLibrary: () {},
              onOpenVoiceOver: () {},
              onOpenCaptions: () {},
              onOpenEffects: () {},
              child: MultiBlocProvider(
                providers: [
                  BlocProvider<TimelineOverlayBloc>.value(value: overlayBloc),
                  BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
                  BlocProvider<ClipEditorBloc>.value(
                    value: clipBloc ?? _idleClipBloc(),
                  ),
                  BlocProvider.value(value: clipboard),
                ],
                child: TimelineOverlayControls(item: item),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('renders $VideoEditorTimelineControls for layer', (
      tester,
    ) async {
      const item = TimelineOverlayItem(
        id: 'layer-1',
        type: TimelineOverlayType.layer,
        startTime: Duration.zero,
        endTime: Duration(seconds: 3),
      );

      await tester.pumpWidget(build(item));

      expect(find.byType(VideoEditorTimelineControls), findsOneWidget);
      expect(find.text(l10n.videoEditorDeleteLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDuplicateLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorSplitLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDoneLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorEditLabel), findsNothing);
    });

    testWidgets('offers duplicate, split, crop and the way back for a detached '
        'clip', (
      tester,
    ) async {
      const item = TimelineOverlayItem(
        id: 'detached-layer',
        type: TimelineOverlayType.layer,
        startTime: Duration.zero,
        endTime: Duration(seconds: 3),
      );
      const meta = <String, dynamic>{
        detachedClipLayerKindKey: detachedClipLayerKind,
      };
      final layer = WidgetLayer(
        id: item.id,
        widget: const SizedBox.shrink(),
        meta: meta,
        exportConfigs: const WidgetLayerExportConfigs(
          id: 'detached-layer',
          meta: meta,
        ),
      );
      final editor = _MockProImageEditorState();
      final mainBloc = _MockVideoEditorMainBloc();
      when(() => editor.activeLayers).thenReturn([layer]);
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

      await tester.pumpWidget(buildWithEditor(item, editor, mainBloc));

      expect(find.text(l10n.videoEditorDuplicateLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorSplitLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorTransformLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorChromaKeyLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorOpacityLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorKeyframesLabel), findsOneWidget);
      // Keyframes move it, so a track can too.
      expect(find.text(l10n.videoEditorTrackLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorReattachLabel), findsOneWidget);
      // A detached clip is composited as a VideoLayer, which carries no
      // animations field — offering the action would animate it in the editor
      // and drop it silently from the file.
      expect(find.text(l10n.videoEditorLayerAnimationLabel), findsNothing);
    });

    testWidgets('offers no animation for a hidden area', (tester) async {
      const item = TimelineOverlayItem(
        id: 'censor-layer',
        type: TimelineOverlayType.layer,
        startTime: Duration.zero,
        endTime: Duration(seconds: 3),
      );
      final layer = PaintLayer(
        id: item.id,
        rawSize: const Size(40, 20),
        opacity: 1,
        item: PaintedModel(
          mode: PaintMode.blur,
          offsets: const [Offset.zero, Offset(40, 20)],
          erasedOffsets: const [],
          color: const Color(0xFFFFFFFF),
          strokeWidth: 1,
          opacity: 1,
        ),
      );
      final editor = _MockProImageEditorState();
      final mainBloc = _MockVideoEditorMainBloc();
      when(() => editor.activeLayers).thenReturn([layer]);
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

      await tester.pumpWidget(buildWithEditor(item, editor, mainBloc));

      // It hides what is beneath it the moment it shows; sliding or fading
      // in would show that for a moment first, and a see-through one would
      // show it all along.
      expect(find.text(l10n.videoEditorDuplicateLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorLayerAnimationLabel), findsNothing);
      expect(find.text(l10n.videoEditorOpacityLabel), findsNothing);
      // A drifting hidden area would uncover what it hides.
      expect(find.text(l10n.videoEditorKeyframesLabel), findsNothing);
      expect(find.text(l10n.videoEditorTrackLabel), findsNothing);
    });

    group('sticker cards', () {
      WidgetLayer cardLayer(String id, Map<String, dynamic> meta) =>
          WidgetLayer(
            id: id,
            widget: const SizedBox.shrink(),
            meta: meta,
            exportConfigs: WidgetLayerExportConfigs(id: id, meta: meta),
          );

      final cards = {
        'social': cardLayer(
          'social-card',
          const SocialStickerData(
            kind: SocialStickerKind.hashtag,
            hashtag: 'summer',
          ).toMeta(),
        ),
        'info': cardLayer(
          'info-card',
          const InfoStickerData(
            kind: InfoStickerKind.weather,
            localeName: 'en',
          ).toMeta(),
        ),
      };

      for (final MapEntry(key: name, value: layer) in cards.entries) {
        testWidgets('offers no split, mask, opacity, blend or style for an '
            '$name sticker', (tester) async {
          final item = TimelineOverlayItem(
            id: layer.id,
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: const Duration(seconds: 3),
            layer: layer,
          );
          final editor = _MockProImageEditorState();
          final mainBloc = _MockVideoEditorMainBloc();
          when(() => editor.activeLayers).thenReturn([
            layer,
            cardLayer('other-card', layer.meta!),
          ]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          await tester.pumpWidget(buildWithEditor(item, editor, mainBloc));

          expect(find.text(l10n.videoEditorDeleteLabel), findsOneWidget);
          expect(find.text(l10n.videoEditorSplitLabel), findsNothing);
          expect(find.text(l10n.videoEditorShapeMaskLabel), findsNothing);
          expect(find.text(l10n.videoEditorOpacityLabel), findsNothing);
          expect(find.text(l10n.videoEditorBlendLabel), findsNothing);
          expect(
            find.bySemanticsLabel(
              l10n.videoEditorCopyLayerStyleSemanticLabel,
            ),
            findsNothing,
          );
          expect(
            find.bySemanticsLabel(
              l10n.videoEditorPasteLayerStyleSemanticLabel,
            ),
            findsNothing,
          );
        });
      }
    });

    group('audio visualizer', () {
      const item = TimelineOverlayItem(
        id: 'visualizer-layer',
        type: TimelineOverlayType.layer,
        startTime: Duration.zero,
        endTime: Duration(seconds: 3),
      );

      WidgetLayer visualizerLayer() {
        final meta = const AudioVisualizerLayerData().toMeta();
        return WidgetLayer(
          id: item.id,
          width: 100,
          widget: const SizedBox.shrink(),
          meta: meta,
          exportConfigs: WidgetLayerExportConfigs(id: item.id, meta: meta),
        );
      }

      setUpAll(() => registerFallbackValue(visualizerLayer()));

      testWidgets('offers Edit, and the sheet changes its look', (
        tester,
      ) async {
        final editor = _MockProImageEditorState();
        final mainBloc = _MockVideoEditorMainBloc();
        final layer = visualizerLayer();
        when(() => editor.activeLayers).thenReturn([layer]);
        when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
        await tester.pumpWidget(buildWithEditor(item, editor, mainBloc));

        await tester.tap(find.text(l10n.videoEditorEditLabel));
        // The sheet's preview loops while it is open, so it never settles.
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        // Back past the first style: the blob is the last one.
        await tester.fling(find.byType(PageView), const Offset(200, 0), 1000);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(
          find.descendant(
            of: find.byType(AudioVisualizerSheet),
            matching: find.bySemanticsLabel(l10n.videoEditorDoneLabel),
          ),
        );
        await tester.pumpAndSettle();

        final replaced =
            verify(
                  () => editor.replaceLayer(
                    index: 0,
                    layer: captureAny(named: 'layer'),
                  ),
                ).captured.single
                as WidgetLayer;
        expect(
          AudioVisualizerLayerData.of(replaced)?.style,
          AudioVisualizerLook.blob,
        );
        // A blob takes less of the width than a row of bars.
        expect(
          replaced.width,
          closeTo(
            100 *
                VideoEditorConstants.audioVisualizerWidthFactor(
                  AudioVisualizerLook.blob,
                ) /
                VideoEditorConstants.audioVisualizerWidthFactor(
                  AudioVisualizerLook.bars,
                ),
            1e-9,
          ),
        );
      });

      testWidgets('shows the thumbnail that reached only the clip manager '
          'behind the styles', (tester) async {
        final editor = _MockProImageEditorState();
        final mainBloc = _MockVideoEditorMainBloc();
        when(() => editor.activeLayers).thenReturn([visualizerLayer()]);
        when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
        await tester.pumpWidget(
          buildWithEditor(
            item,
            editor,
            mainBloc,
            overrides: [
              clipManagerProvider.overrideWith(_ClipManagerWithThumbnail.new),
            ],
          ),
        );

        await tester.tap(find.text(l10n.videoEditorEditLabel));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(
          tester
              .widget<AudioVisualizerSheet>(find.byType(AudioVisualizerSheet))
              .picturePath,
          _ClipManagerWithThumbnail.thumbnailPath,
        );
      });
    });

    testWidgets('offers saved styles for a text layer only', (tester) async {
      const item = TimelineOverlayItem(
        id: 'layer-1',
        type: TimelineOverlayType.layer,
        startTime: Duration.zero,
        endTime: Duration(seconds: 3),
      );
      final editor = _MockProImageEditorState();
      final mainBloc = _MockVideoEditorMainBloc();
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

      when(
        () => editor.activeLayers,
      ).thenReturn([TextLayer(id: item.id, text: 'Episode 13')]);
      await tester.pumpWidget(buildWithEditor(item, editor, mainBloc));
      expect(find.text(l10n.videoEditorTitleStylesLabel), findsOneWidget);

      // A drawing has no font, colors or pill to save.
      when(() => editor.activeLayers).thenReturn([_buildPaintLayer(item.id)]);
      await tester.pumpWidget(buildWithEditor(item, editor, mainBloc));
      expect(find.text(l10n.videoEditorTitleStylesLabel), findsNothing);
    });

    testWidgets('keeps the clip-only actions off every other layer', (
      tester,
    ) async {
      const item = TimelineOverlayItem(
        id: 'text-layer',
        type: TimelineOverlayType.layer,
        startTime: Duration.zero,
        endTime: Duration(seconds: 3),
      );
      final editor = _MockProImageEditorState();
      final mainBloc = _MockVideoEditorMainBloc();
      when(
        () => editor.activeLayers,
      ).thenReturn([TextLayer(id: item.id, text: 'hi')]);
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

      await tester.pumpWidget(buildWithEditor(item, editor, mainBloc));

      // Only a detached clip carries footage a key can be applied to, or a
      // clip that could go back onto the timeline.
      expect(find.text(l10n.videoEditorChromaKeyLabel), findsNothing);
      expect(find.text(l10n.videoEditorReattachLabel), findsNothing);
      // Every layer can be made see-through, not only a detached clip.
      expect(find.text(l10n.videoEditorOpacityLabel), findsOneWidget);
    });

    group('keyframes', () {
      const item = TimelineOverlayItem(
        id: 'text-layer',
        type: TimelineOverlayType.layer,
        startTime: Duration.zero,
        endTime: Duration(seconds: 3),
      );

      Future<void> pumpWith(
        WidgetTester tester,
        Layer layer, {
        TimelineOverlayItem selected = item,
        ValueNotifier<Duration>? playTime,
      }) async {
        final editor = _MockProImageEditorState();
        final mainBloc = _MockVideoEditorMainBloc();
        when(() => editor.activeLayers).thenReturn([layer]);
        when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
        await tester.pumpWidget(
          buildWithEditor(selected, editor, mainBloc, playTime: playTime),
        );
      }

      TimelineActionButton keyframesButton(WidgetTester tester) =>
          tester.widget<TimelineActionButton>(
            find.ancestor(
              of: find.text(l10n.videoEditorKeyframesLabel),
              matching: find.byType(TimelineActionButton),
            ),
          );

      testWidgets('offers keyframes and highlights them once there is one', (
        tester,
      ) async {
        await pumpWith(tester, TextLayer(id: item.id, text: 'hi'));
        expect(
          keyframesButton(tester).type,
          TimelineActionButtonType.secondary,
        );

        await pumpWith(
          tester,
          TextLayer(
            id: item.id,
            text: 'hi',
            keyframes: const [
              LayerKeyframe(time: Duration.zero, offset: Offset.zero),
            ],
          ),
        );
        expect(keyframesButton(tester).type, TimelineActionButtonType.primary);
      });

      testWidgets('fills the keyframes diamond while the playhead is on one', (
        tester,
      ) async {
        final layer = TextLayer(
          id: item.id,
          text: 'hi',
          keyframes: const [
            LayerKeyframe(time: Duration(seconds: 1), offset: Offset.zero),
          ],
        );
        final keyframed = item.copyWith(
          keyframeTimes: const [Duration(seconds: 1)],
        );

        // The canvas play time, which follows a scrub at once.
        final playTime = ValueNotifier(Duration.zero);
        addTearDown(playTime.dispose);
        await pumpWith(tester, layer, selected: keyframed, playTime: playTime);
        expect(keyframesButton(tester).icon, DivineIconName.diamond);

        playTime.value = const Duration(seconds: 1);
        await tester.pump();
        expect(keyframesButton(tester).icon, DivineIconName.diamondFill);

        playTime.value = const Duration(seconds: 2);
        await tester.pump();
        expect(keyframesButton(tester).icon, DivineIconName.diamond);
      });

      testWidgets('highlights the opacity once a keyframe fades the layer', (
        tester,
      ) async {
        await pumpWith(
          tester,
          TextLayer(
            id: item.id,
            text: 'hi',
            keyframes: const [
              LayerKeyframe(time: Duration.zero, offset: Offset.zero),
              LayerKeyframe(
                time: Duration(seconds: 1),
                offset: Offset.zero,
                opacity: 0.4,
              ),
            ],
          ),
        );

        final opacity = tester.widget<TimelineActionButton>(
          find.ancestor(
            of: find.text(l10n.videoEditorOpacityLabel),
            matching: find.byType(TimelineActionButton),
          ),
        );
        expect(opacity.type, TimelineActionButtonType.primary);
      });
    });

    testWidgets('highlights the green screen once the layer carries one', (
      tester,
    ) async {
      const item = TimelineOverlayItem(
        id: 'detached-layer',
        type: TimelineOverlayType.layer,
        startTime: Duration.zero,
        endTime: Duration(seconds: 3),
      );
      TimelineActionButton chromaKeyButton() =>
          tester.widget<TimelineActionButton>(
            find.byWidgetPredicate(
              (w) =>
                  w is TimelineActionButton &&
                  w.semanticLabel == l10n.videoEditorChromaKeySemanticLabel,
            ),
          );
      WidgetLayer layerWith(Map<String, dynamic> meta) => WidgetLayer(
        id: item.id,
        widget: const SizedBox.shrink(),
        meta: meta,
        exportConfigs: WidgetLayerExportConfigs(id: item.id, meta: meta),
      );
      final editor = _MockProImageEditorState();
      final mainBloc = _MockVideoEditorMainBloc();
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

      when(() => editor.activeLayers).thenReturn([
        layerWith(const {detachedClipLayerKindKey: detachedClipLayerKind}),
      ]);
      await tester.pumpWidget(buildWithEditor(item, editor, mainBloc));
      expect(chromaKeyButton().type, TimelineActionButtonType.secondary);

      when(() => editor.activeLayers).thenReturn([
        layerWith({
          detachedClipLayerKindKey: detachedClipLayerKind,
          detachedClipLayerChromaKeyKey: const ClipChromaKey(
            key: ChromaKey.greenScreen(),
          ).toJson(),
        }),
      ]);
      await tester.pumpWidget(buildWithEditor(item, editor, mainBloc));
      // Same treatment the timeline gives a baked key: the effect is visible
      // from the action bar without opening the screen.
      expect(chromaKeyButton().type, TimelineActionButtonType.primary);
    });

    testWidgets('renders $VideoEditorTimelineControls for filter', (
      tester,
    ) async {
      const item = TimelineOverlayItem(
        id: 'filter-1',
        type: TimelineOverlayType.filter,
        startTime: Duration.zero,
        endTime: Duration(seconds: 5),
      );

      await tester.pumpWidget(build(item));

      expect(find.byType(VideoEditorTimelineControls), findsOneWidget);
      expect(find.text(l10n.videoEditorDeleteLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDuplicateLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorSplitLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDoneLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorEditLabel), findsNothing);
    });

    testWidgets('renders $VideoEditorTimelineControls for sound', (
      tester,
    ) async {
      const item = TimelineOverlayItem(
        id: 'sound-1',
        type: TimelineOverlayType.sound,
        startTime: Duration.zero,
        endTime: Duration(seconds: 10),
      );

      await tester.pumpWidget(build(item));

      expect(find.byType(VideoEditorTimelineControls), findsOneWidget);
      expect(find.text(l10n.videoEditorDeleteLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorEditLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDuplicateLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorSplitLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDoneLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorFadeLabel), findsOneWidget);
    });

    testWidgets('highlights the fade once the sound carries one', (
      tester,
    ) async {
      TimelineActionButton fadeButton() => tester.widget<TimelineActionButton>(
        find.byWidgetPredicate(
          (w) =>
              w is TimelineActionButton &&
              w.semanticLabel == l10n.videoEditorFadeSoundSemanticLabel,
        ),
      );
      const plain = TimelineOverlayItem(
        id: 'sound-1',
        type: TimelineOverlayType.sound,
        startTime: Duration.zero,
        endTime: Duration(seconds: 10),
      );

      await tester.pumpWidget(build(plain));
      expect(fadeButton().type, TimelineActionButtonType.secondary);

      await tester.pumpWidget(
        build(plain.copyWith(fadeOut: const Duration(seconds: 1))),
      );
      expect(fadeButton().type, TimelineActionButtonType.primary);
    });

    group('voice change', () {
      const recordingId = '${VoiceOverCubit.voiceOverIdPrefix}_1-100-0';
      const recording = TimelineOverlayItem(
        id: recordingId,
        type: TimelineOverlayType.sound,
        startTime: Duration.zero,
        endTime: Duration(seconds: 4),
      );

      TimelineActionButton voiceButton(WidgetTester tester) =>
          tester.widget<TimelineActionButton>(
            find.byWidgetPredicate(
              (w) =>
                  w is TimelineActionButton &&
                  w.semanticLabel == l10n.videoEditorVoiceEffectSemanticLabel,
            ),
          );

      testWidgets('is offered for every sound with audio to change', (
        tester,
      ) async {
        const music = TimelineOverlayItem(
          id: 'sound-1',
          type: TimelineOverlayType.sound,
          startTime: Duration.zero,
          endTime: Duration(seconds: 4),
        );
        const silent = TimelineOverlayItem(
          id: 'sound-2',
          type: TimelineOverlayType.sound,
          startTime: Duration.zero,
          endTime: Duration(seconds: 4),
        );
        when(() => overlayBloc.state).thenReturn(
          TimelineOverlayState(
            audioTracks: [
              AudioEvent(
                id: music.id,
                pubkey: 'pub',
                createdAt: 0,
                url: 'https://blossom.example/song',
              ),
              AudioEvent(id: silent.id, pubkey: 'pub', createdAt: 0),
              AudioEvent(
                id: recordingId,
                pubkey: 'local_import',
                createdAt: 0,
                url: '/docs/voice_over_recordings/voice_over_1.m4a',
              ),
            ],
          ),
        );

        await tester.pumpWidget(build(music));
        expect(find.text(l10n.videoEditorVoiceEffectLabel), findsOneWidget);

        await tester.pumpWidget(build(recording));
        expect(find.text(l10n.videoEditorVoiceEffectLabel), findsOneWidget);

        await tester.pumpWidget(build(silent));
        expect(find.text(l10n.videoEditorVoiceEffectLabel), findsNothing);
      });

      testWidgets('is highlighted once the recording plays with an effect', (
        tester,
      ) async {
        final take = AudioEvent(
          id: recordingId,
          pubkey: 'local_import',
          createdAt: 0,
          url: '/docs/voice_over_recordings/voice_over_1.m4a',
        );
        when(
          () => overlayBloc.state,
        ).thenReturn(TimelineOverlayState(audioTracks: [take]));
        await tester.pumpWidget(build(recording));
        expect(voiceButton(tester).type, TimelineActionButtonType.secondary);

        when(() => overlayBloc.state).thenReturn(
          TimelineOverlayState(
            audioTracks: [
              take.copyWith(voiceEffect: const VoiceEffect(echo: 80)),
            ],
          ),
        );
        await tester.pumpWidget(build(recording.copyWith(label: 'rebuilt')));
        expect(voiceButton(tester).type, TimelineActionButtonType.primary);
      });
    });

    testWidgets('offers the equalizer and highlights it once one is set', (
      tester,
    ) async {
      const item = TimelineOverlayItem(
        id: 'sound-1',
        type: TimelineOverlayType.sound,
        startTime: Duration.zero,
        endTime: Duration(seconds: 4),
      );
      TimelineActionButton equalizerButton() =>
          tester.widget<TimelineActionButton>(
            find.byWidgetPredicate(
              (w) =>
                  w is TimelineActionButton &&
                  w.semanticLabel ==
                      l10n.videoEditorEqualizerSoundSemanticLabel,
            ),
          );
      final sound = AudioEvent(id: item.id, pubkey: 'pub', createdAt: 0);
      when(
        () => overlayBloc.state,
      ).thenReturn(TimelineOverlayState(audioTracks: [sound]));

      await tester.pumpWidget(build(item));
      expect(equalizerButton().type, TimelineActionButtonType.secondary);

      when(() => overlayBloc.state).thenReturn(
        TimelineOverlayState(
          audioTracks: [
            sound.copyWith(
              equalizer: const EqualizerSettings([
                0,
                6,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
                0,
              ]),
            ),
          ],
        ),
      );
      await tester.pumpWidget(build(item.copyWith(label: 'rebuilt')));
      expect(equalizerButton().type, TimelineActionButtonType.primary);
    });

    testWidgets('offers ducking for every sound but a voice-over and '
        'highlights it once the sound ducks', (tester) async {
      const music = TimelineOverlayItem(
        id: 'sound-1',
        type: TimelineOverlayType.sound,
        startTime: Duration.zero,
        endTime: Duration(seconds: 4),
      );
      const recording = TimelineOverlayItem(
        id: '${VoiceOverCubit.voiceOverIdPrefix}_1-100-0',
        type: TimelineOverlayType.sound,
        startTime: Duration.zero,
        endTime: Duration(seconds: 4),
      );
      Finder duckingButton() => find.byWidgetPredicate(
        (w) =>
            w is TimelineActionButton &&
            w.semanticLabel == l10n.videoEditorDuckingSemanticLabel,
      );
      final sound = AudioEvent(id: music.id, pubkey: 'pub', createdAt: 0);
      final take = AudioEvent(
        id: recording.id,
        pubkey: 'local_import',
        createdAt: 0,
        url: '/docs/voice_over_recordings/voice_over_1.m4a',
      );
      when(
        () => overlayBloc.state,
      ).thenReturn(TimelineOverlayState(audioTracks: [sound, take]));

      await tester.pumpWidget(build(music));
      expect(
        tester.widget<TimelineActionButton>(duckingButton()).type,
        TimelineActionButtonType.secondary,
      );

      await tester.pumpWidget(build(recording));
      expect(duckingButton(), findsNothing);

      when(() => overlayBloc.state).thenReturn(
        TimelineOverlayState(
          audioTracks: [sound.copyWith(ducksUnderVoiceOver: true), take],
        ),
      );
      await tester.pumpWidget(build(music.copyWith(label: 'rebuilt')));
      expect(
        tester.widget<TimelineActionButton>(duckingButton()).type,
        TimelineActionButtonType.primary,
      );
    });

    group('fit clips', () {
      const item = TimelineOverlayItem(
        id: 'sound-1',
        type: TimelineOverlayType.sound,
        startTime: Duration.zero,
        endTime: Duration(seconds: 3),
      );
      final twoClips = [
        for (final id in ['a', 'b'])
          DivineVideoClip(
            id: id,
            video: EditorVideo.file('/documents/$id.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
          ),
      ];
      Finder fitButton(String semanticLabel) => find.byWidgetPredicate(
        (w) => w is TimelineActionButton && w.semanticLabel == semanticLabel,
      );

      _MockClipEditorBloc clipBlocWith(ClipEditorState state) {
        final bloc = _MockClipEditorBloc();
        when(
          () => bloc.stream,
        ).thenAnswer((_) => const Stream<ClipEditorState>.empty());
        when(() => bloc.state).thenReturn(state);
        return bloc;
      }

      void stubSound({required Duration endTime}) {
        when(() => overlayBloc.state).thenReturn(
          TimelineOverlayState(
            audioTracks: [
              AudioEvent(
                id: item.id,
                pubkey: 'pub',
                createdAt: 0,
                duration: 30,
                endTime: endTime,
              ),
            ],
          ),
        );
      }

      testWidgets('fits the clips to a sound that ends before the video', (
        tester,
      ) async {
        stubSound(endTime: const Duration(seconds: 3));
        final clipBloc = clipBlocWith(ClipEditorState(clips: twoClips));

        await tester.pumpWidget(build(item, clipBloc: clipBloc));
        final fit = fitButton(l10n.videoEditorFitClipsSemanticLabel);
        expect(
          tester.widget<TimelineActionButton>(fit).type,
          TimelineActionButtonType.secondary,
        );
        await _tapBarAction(tester, fit);

        verify(
          () => clipBloc.add(
            const ClipEditorSoundFitRequested(
              soundId: 'sound-1',
              soundEnd: Duration(seconds: 3),
            ),
          ),
        ).called(1);
      });

      testWidgets('is not offered for a sound that outlasts the video', (
        tester,
      ) async {
        stubSound(endTime: const Duration(seconds: 6));
        final clipBloc = clipBlocWith(ClipEditorState(clips: twoClips));

        await tester.pumpWidget(build(item, clipBloc: clipBloc));

        expect(find.text(l10n.videoEditorFitClipsLabel), findsNothing);
      });

      testWidgets('shows the lock and releases it with a tap', (
        tester,
      ) async {
        stubSound(endTime: const Duration(seconds: 3));
        final clipBloc = clipBlocWith(
          ClipEditorState(
            clips: fitClipsToDuration(twoClips, const Duration(seconds: 3))!,
            soundLock: const ClipSoundLock(
              soundId: 'sound-1',
              duration: Duration(seconds: 3),
              soundEnd: Duration(seconds: 3),
            ),
          ),
        );

        await tester.pumpWidget(build(item, clipBloc: clipBloc));
        final unlock = fitButton(l10n.videoEditorUnlockClipsSemanticLabel);
        expect(
          tester.widget<TimelineActionButton>(unlock).type,
          TimelineActionButtonType.primary,
        );
        await _tapBarAction(tester, unlock);
        await tester.pump();

        verify(
          () => clipBloc.add(const ClipEditorSoundLockReleased()),
        ).called(1);
        expect(
          find.text(l10n.videoEditorClipsUnlockedFromSound),
          findsOneWidget,
        );
      });
    });

    testWidgets('offers speed for a sound and highlights it once the sound '
        'plays faster or slower', (tester) async {
      const item = TimelineOverlayItem(
        id: 'sound-1',
        type: TimelineOverlayType.sound,
        startTime: Duration.zero,
        endTime: Duration(seconds: 4),
      );
      TimelineActionButton speedButton() => tester.widget<TimelineActionButton>(
        find.byWidgetPredicate(
          (w) =>
              w is TimelineActionButton &&
              w.semanticLabel == l10n.videoEditorSetSoundSpeedSemanticLabel,
        ),
      );
      final sound = AudioEvent(id: item.id, pubkey: 'pub', createdAt: 0);
      when(
        () => overlayBloc.state,
      ).thenReturn(TimelineOverlayState(audioTracks: [sound]));

      await tester.pumpWidget(build(item));
      expect(speedButton().type, TimelineActionButtonType.secondary);

      when(() => overlayBloc.state).thenReturn(
        TimelineOverlayState(audioTracks: [sound.copyWith(playbackSpeed: 2)]),
      );
      await tester.pumpWidget(build(item.copyWith(label: 'rebuilt')));
      expect(speedButton().type, TimelineActionButtonType.primary);
    });

    testWidgets('renders delete/edit/duplicate/split/done for tune', (
      tester,
    ) async {
      const item = TimelineOverlayItem(
        id: 'set-1',
        type: TimelineOverlayType.tune,
        startTime: Duration.zero,
        endTime: Duration(seconds: 5),
      );

      await tester.pumpWidget(build(item));

      expect(find.byType(VideoEditorTimelineControls), findsOneWidget);
      expect(find.text(l10n.videoEditorDeleteLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorEditLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDuplicateLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorSplitLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDoneLabel), findsOneWidget);
    });

    testWidgets('renders delete/edit/duplicate/split/done for effect', (
      tester,
    ) async {
      const item = TimelineOverlayItem(
        id: 'effect-1',
        type: TimelineOverlayType.effect,
        startTime: Duration.zero,
        endTime: Duration(seconds: 5),
        effectType: EditorEffectType.builtIn(pve.VideoEffectType.glitch),
      );

      await tester.pumpWidget(build(item));

      expect(find.text(l10n.videoEditorDeleteLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorEditLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDuplicateLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorSplitLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorDoneLabel), findsOneWidget);
    });

    testWidgets('offers neither split nor fade for an intro or outro, whose '
        'halves would each play it all again and which already reveals or '
        'covers the picture', (tester) async {
      const item = TimelineOverlayItem(
        id: 'outro',
        type: TimelineOverlayType.effect,
        startTime: Duration(seconds: 5),
        endTime: Duration(seconds: 6),
        effectType: EditorEffectType.outroCurtain,
      );

      await tester.pumpWidget(build(item));

      expect(find.text(l10n.videoEditorDuplicateLabel), findsOneWidget);
      expect(find.text(l10n.videoEditorSplitLabel), findsNothing);
      expect(
        find.bySemanticsLabel(l10n.videoEditorFadeEffectSemanticLabel),
        findsNothing,
      );
    });

    testWidgets('offers a fade for an effect that can fade', (tester) async {
      const item = TimelineOverlayItem(
        id: 'effect-1',
        type: TimelineOverlayType.effect,
        startTime: Duration.zero,
        endTime: Duration(seconds: 5),
        effectType: EditorEffectType.builtIn(pve.VideoEffectType.glitch),
      );

      await tester.pumpWidget(build(item));

      expect(
        find.bySemanticsLabel(l10n.videoEditorFadeEffectSemanticLabel),
        findsOneWidget,
      );
    });

    group('behavior', () {
      late _MockProImageEditorState mockEditor;
      late _MockStateManager mockStateManager;
      late _MockVideoEditorMainBloc mainBloc;

      setUp(() {
        mockEditor = _MockProImageEditorState();
        mockStateManager = _MockStateManager();
        mainBloc = _MockVideoEditorMainBloc();
        when(() => mainBloc.stream).thenAnswer(
          (_) => const Stream<VideoEditorMainState>.empty(),
        );
        when(() => mockEditor.stateManager).thenReturn(mockStateManager);
        when(
          () => mockEditor.addHistory(
            layers: any(named: 'layers'),
            filters: any(named: 'filters'),
            meta: any(named: 'meta'),
          ),
        ).thenAnswer((_) {});
      });

      WidgetLayer detachedLayer({
        required String id,
        Duration start = Duration.zero,
        Duration end = const Duration(seconds: 6),
      }) {
        final meta = <String, dynamic>{
          detachedClipLayerKindKey: detachedClipLayerKind,
          detachedClipLayerIdKey: id,
          detachedClipLayerDurationKey: const Duration(
            seconds: 6,
          ).inMicroseconds,
        };
        return WidgetLayer(
          id: id,
          widget: const SizedBox.shrink(),
          meta: meta,
          startTime: start,
          endTime: end,
          exportConfigs: WidgetLayerExportConfigs(id: id, meta: meta),
        );
      }

      testWidgets('loops the sound while its equalizer is open', (
        tester,
      ) async {
        const item = TimelineOverlayItem(
          id: 'sound-1',
          type: TimelineOverlayType.sound,
          startTime: Duration(seconds: 2),
          endTime: Duration(seconds: 5),
        );
        final sound = AudioEvent(id: item.id, pubkey: 'pub', createdAt: 0);
        when(() => mockStateManager.activeMeta).thenReturn({
          VideoEditorConstants.audioStateHistoryKey: [sound.toJson()],
        });
        when(
          () => overlayBloc.state,
        ).thenReturn(TimelineOverlayState(audioTracks: [sound]));
        when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

        await tester.pumpWidget(
          buildWithEditor(item, mockEditor, mainBloc, routed: true),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorEqualizerSoundSemanticLabel),
        );
        await tester.pumpAndSettle();

        verify(
          () => mainBloc.add(
            const VideoEditorAuditionStarted(
              start: Duration(seconds: 2),
              end: Duration(seconds: 5),
            ),
          ),
        ).called(1);
        verifyNever(() => mainBloc.add(const VideoEditorAuditionEnded()));

        await tester.tap(find.bySemanticsLabel(l10n.commonCancel));
        await tester.pumpAndSettle();

        verify(() => mainBloc.add(const VideoEditorAuditionEnded())).called(1);
      });

      testWidgets('duplicating a detached clip re-points its meta', (
        tester,
      ) async {
        final layer = detachedLayer(id: 'detached-1');
        when(() => mockEditor.activeLayers).thenReturn([layer]);
        when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

        const item = TimelineOverlayItem(
          id: 'detached-1',
          type: TimelineOverlayType.layer,
          startTime: Duration.zero,
          endTime: Duration(seconds: 6),
        );
        await tester.pumpWidget(
          buildWithEditor(item, mockEditor, mainBloc),
        );
        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoEditorDuplicateSelectedItemSemanticLabel,
          ),
        );
        await tester.pump();

        final written =
            verify(
                  () => mockEditor.addHistory(
                    layers: captureAny(named: 'layers'),
                  ),
                ).captured.last
                as List<Layer>;
        final copy = written.last;

        // The copy carries its own layer id in the meta too. Leaving the
        // original's there makes the preview read that layer's window off the
        // timeline while the export uses the copy's — they agree only while
        // the copy has not been moved, which is where a duplicate starts.
        expect(copy.id, isNot('detached-1'));
        expect(
          DetachedClipLayerData.layerIdOf(DetachedClipLayerData.metaOf(copy)),
          copy.id,
        );
      });

      group('sending a detached clip back', () {
        late Directory documentsDir;
        late PathProviderPlatform originalPathProvider;
        late _MockClipEditorBloc clipBloc;

        setUp(() {
          documentsDir = Directory.systemTemp.createTempSync('reattach_docs');
          originalPathProvider = PathProviderPlatform.instance;
          PathProviderPlatform.instance = MockPathProviderPlatform()
            ..setApplicationDocumentsPath(documentsDir.path);
          clipBloc = _MockClipEditorBloc();
          when(() => clipBloc.isClosed).thenReturn(false);
        });

        tearDown(() {
          PathProviderPlatform.instance = originalPathProvider;
          if (documentsDir.existsSync()) {
            documentsDir.deleteSync(recursive: true);
          }
        });

        /// A detached layer over [start] to [end], with its clip's file in the
        /// documents directory unless [fileOnDisk] is `false`.
        WidgetLayer layerFor({
          required Duration start,
          required Duration end,
          Duration sourceOffset = Duration.zero,
          String? placeholderClipId,
          bool fileOnDisk = true,
        }) {
          if (fileOnDisk) {
            File('${documentsDir.path}/clip-b.mp4').writeAsBytesSync(const [0]);
          }
          final meta = DetachedClipLayerData(
            clip: DivineVideoClip(
              id: 'clip-b',
              video: EditorVideo.file('/docs/clip-b.mp4'),
              duration: const Duration(seconds: 6),
              recordedAt: DateTime(2026),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
            layerId: 'detached-1',
            sourceOffset: sourceOffset,
            placeholderClipId: placeholderClipId,
          ).toMeta();
          return WidgetLayer(
            id: 'detached-1',
            widget: const SizedBox.shrink(),
            meta: meta,
            startTime: start,
            endTime: end,
            exportConfigs: WidgetLayerExportConfigs(
              id: 'detached-1',
              meta: meta,
            ),
          );
        }

        /// Shows [item] for [layer] and taps "Back to timeline".
        Future<void> tapBackToTimeline(
          WidgetTester tester, {
          required WidgetLayer layer,
          required TimelineOverlayItem item,
          Duration playhead = Duration.zero,
        }) async {
          when(() => mockEditor.activeLayers).thenReturn([layer]);
          when(
            () => mainBloc.state,
          ).thenReturn(VideoEditorMainState(currentPosition: playhead));
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc, clipBloc: clipBloc),
          );
          await tester.tap(
            find.bySemanticsLabel(l10n.videoEditorReattachSemanticLabel),
          );
          await tester.pump();
        }

        testWidgets('hands the clip editor what the layer shows', (
          tester,
        ) async {
          final layer = layerFor(
            start: const Duration(seconds: 1),
            end: const Duration(seconds: 3),
            sourceOffset: const Duration(seconds: 1),
            placeholderClipId: 'placeholder_1',
          );
          const item = TimelineOverlayItem(
            id: 'detached-1',
            type: TimelineOverlayType.layer,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 3),
          );

          await tapBackToTimeline(
            tester,
            layer: layer,
            item: item,
            playhead: const Duration(seconds: 5),
          );

          final event =
              verify(() => clipBloc.add(captureAny())).captured.single
                  as ClipEditorDetachedClipReattachRequested;
          expect(event.layerId, 'detached-1');
          expect(event.clip.id, 'clip-b');
          expect(event.sourceOffset, const Duration(seconds: 1));
          // The bar runs two seconds, so two seconds of the clip go back.
          expect(event.window, const Duration(seconds: 2));
          expect(event.placeholderClipId, 'placeholder_1');
          expect(event.playhead, const Duration(seconds: 5));
          verify(
            () => overlayBloc.add(const TimelineOverlayItemSelected(null)),
          ).called(1);
        });

        testWidgets('brings only what the bar still shows once the '
            'composition got shorter', (tester) async {
          // Placed over 1 s to 5 s; the composition has since shrunk to 3 s,
          // and the timeline clamps the bar (and what plays) to that, though
          // the layer itself still says 5 s.
          final layer = layerFor(
            start: const Duration(seconds: 1),
            end: const Duration(seconds: 5),
          );
          const item = TimelineOverlayItem(
            id: 'detached-1',
            type: TimelineOverlayType.layer,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 3),
          );

          await tapBackToTimeline(tester, layer: layer, item: item);

          final event =
              verify(() => clipBloc.add(captureAny())).captured.single
                  as ClipEditorDetachedClipReattachRequested;
          // Two seconds are on screen; the other two were never shown.
          expect(event.window, const Duration(seconds: 2));
        });

        testWidgets('leaves the layer alone when its clip file is gone', (
          tester,
        ) async {
          final layer = layerFor(
            start: const Duration(seconds: 1),
            end: const Duration(seconds: 3),
            fileOnDisk: false,
          );
          const item = TimelineOverlayItem(
            id: 'detached-1',
            type: TimelineOverlayType.layer,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 3),
          );

          await tapBackToTimeline(tester, layer: layer, item: item);

          // The canvas drops a clip it cannot find when it mirrors history, so
          // sending it would remove the layer and leave no clip behind.
          verifyNever(() => clipBloc.add(any()));
        });
      });

      group('separating a drawing', () {
        const item = TimelineOverlayItem(
          id: 'drawing-1',
          type: TimelineOverlayType.layer,
          startTime: Duration.zero,
          endTime: Duration(seconds: 3),
        );

        PaintLayer drawing({required int strokes}) => PaintLayer(
          id: item.id,
          rawSize: const Size(40, 40),
          opacity: 1,
          items: [
            for (var i = 0; i < strokes; i++)
              PaintedModel(
                mode: PaintMode.freeStyle,
                offsets: [Offset(i * 10, 0), Offset(i * 10 + 5, 20)],
                erasedOffsets: const [],
                color: const Color(0xFFFF0000),
                strokeWidth: 4,
                opacity: 1,
              ),
          ],
        );

        setUp(() {
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
        });

        testWidgets('is offered for a drawing of several strokes only', (
          tester,
        ) async {
          when(() => mockEditor.activeLayers).thenReturn([drawing(strokes: 1)]);
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          expect(find.text(l10n.videoEditorSeparateLabel), findsNothing);

          when(() => mockEditor.activeLayers).thenReturn([drawing(strokes: 3)]);
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          expect(find.text(l10n.videoEditorSeparateLabel), findsOneWidget);
        });

        testWidgets('splits the drawing in the editor and selects nothing', (
          tester,
        ) async {
          when(() => mockEditor.activeLayers).thenReturn([drawing(strokes: 2)]);
          when(() => mockEditor.splitSelectedLayers()).thenReturn([]);

          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          await tester.tap(
            find.bySemanticsLabel(l10n.videoEditorSeparateDrawingSemanticLabel),
          );
          await tester.pump();

          verifyInOrder([
            () => mockEditor.selectLayerById(item.id, enableMultiSelect: true),
            () => mockEditor.splitSelectedLayers(),
            () => mockEditor.clearLayerSelection(),
          ]);
          verify(
            () => overlayBloc.add(const TimelineOverlayItemSelected(null)),
          ).called(1);
        });
      });

      testWidgets('splitting a detached clip offsets the tail into the clip', (
        tester,
      ) async {
        final layer = detachedLayer(id: 'detached-1');
        when(() => mockEditor.activeLayers).thenReturn([layer]);
        when(() => mainBloc.state).thenReturn(
          const VideoEditorMainState(currentPosition: Duration(seconds: 2)),
        );

        const item = TimelineOverlayItem(
          id: 'detached-1',
          type: TimelineOverlayType.layer,
          startTime: Duration.zero,
          endTime: Duration(seconds: 6),
        );
        await tester.pumpWidget(
          buildWithEditor(item, mockEditor, mainBloc),
        );
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorSplitSelectedClipSemanticLabel),
        );
        await tester.pump();

        final written =
            verify(
                  () => mockEditor.addHistory(
                    layers: captureAny(named: 'layers'),
                  ),
                ).captured.last
                as List<Layer>;
        final tail = written.last;

        // The tail plays on from the cut. Without the offset it would rewind
        // to the clip's first frame at its own start and replay the head.
        expect(
          DetachedClipLayerData.sourceOffsetOf(
            DetachedClipLayerData.metaOf(tail),
          ),
          const Duration(seconds: 2),
        );
      });

      group('a layer with keyframes', () {
        const item = TimelineOverlayItem(
          id: 'text-1',
          type: TimelineOverlayType.layer,
          startTime: Duration.zero,
          endTime: Duration(seconds: 6),
        );

        TextLayer movingText() => TextLayer(
          id: 'text-1',
          text: 'hi',
          startTime: Duration.zero,
          endTime: const Duration(seconds: 6),
          keyframes: const [
            LayerKeyframe(time: Duration.zero, offset: Offset.zero),
            LayerKeyframe(time: Duration(seconds: 1), offset: Offset(100, 0)),
            LayerKeyframe(time: Duration(seconds: 3), offset: Offset(100, 200)),
            LayerKeyframe(time: Duration(seconds: 5), offset: Offset.zero),
          ],
        );

        List<Layer> written() =>
            verify(
                  () => mockEditor.addHistory(
                    layers: captureAny(named: 'layers'),
                  ),
                ).captured.last
                as List<Layer>;

        testWidgets('splitting keeps both parts on the path of the whole', (
          tester,
        ) async {
          final layer = movingText();
          when(() => mockEditor.activeLayers).thenReturn([layer]);
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(currentPosition: Duration(seconds: 2)),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          final [head, tail] = written();
          for (final ms in [500, 1500, 1999]) {
            final time = Duration(milliseconds: ms);
            expect(
              head.keyframePlacementAt(time),
              layer.keyframePlacementAt(time),
            );
          }
          for (final ms in [2000, 2500, 4000, 5500]) {
            final time = Duration(milliseconds: ms);
            expect(
              tail.keyframePlacementAt(time),
              layer.keyframePlacementAt(time),
            );
          }
        });

        testWidgets('duplicating moves the copy along a nudged path', (
          tester,
        ) async {
          final layer = movingText();
          when(() => mockEditor.activeLayers).thenReturn([layer]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDuplicateSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          final copy = written().last;
          // Not on top of the original, which it would otherwise hide.
          const time = Duration(seconds: 2);
          expect(
            copy.keyframePlacementAt(time)!.offset,
            layer.keyframePlacementAt(time)!.offset + const Offset(24, 24),
          );
        });
      });

      testWidgets(
        'duplicate inserts a copied layer after the selected item, offsets it, '
        'and selects it',
        (tester) async {
          final layerA = TextLayer(
            text: 'Layer A',
            id: 'layer-a',
            offset: const Offset(10, 20),
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 5),
          );
          final layerB = TextLayer(
            text: 'Layer B',
            id: 'layer-b',
            offset: const Offset(50, 60),
            startTime: const Duration(seconds: 5),
            endTime: const Duration(seconds: 9),
          );
          when(() => mockEditor.activeLayers).thenReturn([layerA, layerB]);
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(),
          );

          const item = TimelineOverlayItem(
            id: 'layer-a',
            type: TimelineOverlayType.layer,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDuplicateSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          final result = verify(
            () => mockEditor.addHistory(
              layers: captureAny(named: 'layers'),
            ),
          )..called(1);
          final layers = result.captured.single as List<Layer>;
          final inserted = layers[1] as TextLayer;

          expect(layers, hasLength(3));
          expect(inserted.id, startsWith('layer-a_copy_'));
          expect(inserted.offset, equals(const Offset(34, 44)));
          expect(layers[2].id, equals('layer-b'));

          final addEvent = verify(
            () => overlayBloc.add(captureAny()),
          ).captured.whereType<TimelineOverlayItemSelected>().last;
          expect(addEvent.itemId, startsWith('layer-a_copy_'));
        },
      );

      for (final (description, playhead, seeksToFilter) in const [
        (
          'keeps the playhead inside the filter window',
          Duration(seconds: 2),
          false,
        ),
        ('seeks into a filter ahead of the playhead', Duration.zero, true),
        ('seeks into a filter when at its end', Duration(seconds: 4), true),
      ]) {
        testWidgets('edit reopens the filter and $description', (tester) async {
          final filterBloc = VideoEditorFilterBloc();
          addTearDown(filterBloc.close);
          final playTime = ValueNotifier(playhead);
          addTearDown(playTime.dispose);
          final committed = EditedFilter(
            preset: editorFilterNamed('Crema')!,
            values: const {'temperature': -0.1},
            opacity: 0.7,
          );
          const item = TimelineOverlayItem(
            id: 'filter-a',
            type: TimelineOverlayType.filter,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 4),
          );
          final filterA = FilterState(
            id: item.id,
            name: 'Crema',
            startTime: item.startTime,
            endTime: item.endTime,
            enterDuration: const Duration(seconds: 1),
            meta: committed.toMeta(),
          );
          when(() => mockStateManager.activeFilters).thenReturn([filterA]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
          await tester.pumpWidget(
            buildWithEditor(
              item,
              mockEditor,
              mainBloc,
              filterBloc: filterBloc,
              playTime: playTime,
            ),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorEditSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          if (seeksToFilter) {
            verifyInOrder([
              () => mainBloc.add(
                const VideoEditorSeekRequested(Duration(milliseconds: 2500)),
              ),
              () => mockEditor.openFilterEditor(),
            ]);
          } else {
            verifyNever(
              () => mainBloc.add(any(that: isA<VideoEditorSeekRequested>())),
            );
            verify(() => mockEditor.openFilterEditor()).called(1);
          }
          expect(filterBloc.state.editingFilterId, item.id);
          expect(filterBloc.state.edited, committed);
        });
      }

      testWidgets(
        'offers no edit for a filter committed without its settings',
        (tester) async {
          final filterA = FilterState(id: 'filter-a', name: 'Crema');
          when(() => mockStateManager.activeFilters).thenReturn([filterA]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
          const item = TimelineOverlayItem(
            id: 'filter-a',
            type: TimelineOverlayType.filter,
            startTime: Duration.zero,
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          expect(
            find.bySemanticsLabel(
              l10n.videoEditorEditSelectedItemSemanticLabel,
            ),
            findsNothing,
          );
        },
      );

      testWidgets(
        'duplicate inserts a copy after the selected filter item and selects it',
        (tester) async {
          final filterA = FilterState(
            id: 'filter-a',
            name: 'test-filter',
            matrices: const [
              [1.0],
            ],
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 5),
          );
          when(() => mockStateManager.activeFilters).thenReturn([filterA]);
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(),
          );

          const item = TimelineOverlayItem(
            id: 'filter-a',
            type: TimelineOverlayType.filter,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDuplicateSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          final result = verify(
            () => mockEditor.addHistory(
              filters: captureAny(named: 'filters'),
            ),
          )..called(1);
          final filters = result.captured.single as List<FilterState>;
          expect(filters, hasLength(2));
          expect(filters[1].id, startsWith('filter-a_copy_'));

          final addEvent = verify(
            () => overlayBloc.add(captureAny()),
          ).captured.whereType<TimelineOverlayItemSelected>().last;
          expect(addEvent.itemId, startsWith('filter-a_copy_'));
        },
      );

      testWidgets(
        'split layer inserts the second segment after the original and selects '
        'it',
        (tester) async {
          final layerA = TextLayer(
            text: 'Layer A',
            id: 'layer-a',
            offset: const Offset(10, 20),
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 5),
          );
          final layerB = TextLayer(
            text: 'Layer B',
            id: 'layer-b',
            offset: const Offset(50, 60),
            startTime: const Duration(seconds: 5),
            endTime: const Duration(seconds: 9),
          );
          when(() => mockEditor.activeLayers).thenReturn([layerA, layerB]);
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(
              currentPosition: Duration(seconds: 3),
            ),
          );

          const item = TimelineOverlayItem(
            id: 'layer-a',
            type: TimelineOverlayType.layer,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          final result = verify(
            () => mockEditor.addHistory(
              layers: captureAny(named: 'layers'),
            ),
          )..called(1);
          final layers = result.captured.single as List<Layer>;
          final first = layers[0] as TextLayer;
          final second = layers[1] as TextLayer;

          expect(layers, hasLength(3));
          expect(first.endTime, equals(const Duration(seconds: 3)));
          expect(second.id, startsWith('layer-a_copy_'));
          expect(second.startTime, equals(const Duration(seconds: 3)));
          expect(second.endTime, equals(const Duration(seconds: 5)));
          expect(layers[2].id, equals('layer-b'));

          final addEvent = verify(
            () => overlayBloc.add(captureAny()),
          ).captured.whereType<TimelineOverlayItemSelected>().last;
          expect(addEvent.itemId, startsWith('layer-a_copy_'));
        },
      );

      testWidgets(
        'split at valid position creates two segments and selects the second',
        (tester) async {
          final filterA = FilterState(
            id: 'filter-a',
            name: 'test-filter',
            matrices: const [
              [1.0],
            ],
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 5),
          );
          when(() => mockStateManager.activeFilters).thenReturn([filterA]);
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(
              currentPosition: Duration(seconds: 3),
            ),
          );

          const item = TimelineOverlayItem(
            id: 'filter-a',
            type: TimelineOverlayType.filter,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          final result = verify(
            () => mockEditor.addHistory(
              filters: captureAny(named: 'filters'),
            ),
          )..called(1);
          final filters = result.captured.single as List<FilterState>;
          expect(filters, hasLength(2));
          expect(filters[0].endTime, equals(const Duration(seconds: 3)));
          expect(filters[1].startTime, equals(const Duration(seconds: 3)));
          expect(filters[1].endTime, equals(const Duration(seconds: 5)));

          final addEvent = verify(
            () => overlayBloc.add(captureAny()),
          ).captured.whereType<TimelineOverlayItemSelected>().last;
          expect(addEvent.itemId, isNotNull);
        },
      );

      testWidgets(
        'split at invalid position shows snackbar and does not commit history',
        (tester) async {
          final filterA = FilterState(
            id: 'filter-a',
            name: 'test-filter',
            matrices: const [
              [1.0],
            ],
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 5),
          );
          when(() => mockStateManager.activeFilters).thenReturn([filterA]);
          // currentPosition = 0, which is <= startTime(1s) → invalid
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(),
          );

          const item = TimelineOverlayItem(
            id: 'filter-a',
            type: TimelineOverlayType.filter,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          expect(
            find.text(l10n.videoEditorSplitPlayheadOutsideClip),
            findsOneWidget,
          );
          verifyNever(
            () => mockEditor.addHistory(
              layers: any(named: 'layers'),
              filters: any(named: 'filters'),
              meta: any(named: 'meta'),
            ),
          );
        },
      );

      testWidgets(
        'tune delete removes every member of the set and deselects',
        (tester) async {
          when(() => mockStateManager.activeTuneAdjustments).thenReturn([
            TuneAdjustmentMatrix(
              id: 'brightness__set-1',
              value: 0.2,
              matrix: const [],
              meta: const {
                VideoEditorConstants.tuneSetIdMetaKey: 'set-1',
                VideoEditorConstants.tuneKindMetaKey: 'brightness',
              },
            ),
            TuneAdjustmentMatrix(
              id: 'contrast__set-1',
              value: -0.1,
              matrix: const [],
              meta: const {
                VideoEditorConstants.tuneSetIdMetaKey: 'set-1',
                VideoEditorConstants.tuneKindMetaKey: 'contrast',
              },
            ),
            TuneAdjustmentMatrix(
              id: 'brightness__set-2',
              value: 0.3,
              matrix: const [],
              meta: const {
                VideoEditorConstants.tuneSetIdMetaKey: 'set-2',
                VideoEditorConstants.tuneKindMetaKey: 'brightness',
              },
            ),
          ]);
          when(
            () => mockEditor.addHistory(
              tuneAdjustments: any(named: 'tuneAdjustments'),
            ),
          ).thenAnswer((_) {});

          const item = TimelineOverlayItem(
            id: 'set-1',
            type: TimelineOverlayType.tune,
            startTime: Duration.zero,
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDeleteSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          final result = verify(
            () => mockEditor.addHistory(
              tuneAdjustments: captureAny(named: 'tuneAdjustments'),
            ),
          )..called(1);
          final tunes = result.captured.single as List<TuneAdjustmentMatrix>;
          expect(tunes.map((t) => t.id), ['brightness__set-2']);

          verify(
            () => overlayBloc.add(const TimelineOverlayItemSelected(null)),
          ).called(1);
        },
      );

      testWidgets(
        'tune duplicate copies every member into a new set and selects it',
        (tester) async {
          when(() => mockStateManager.activeTuneAdjustments).thenReturn([
            TuneAdjustmentMatrix(
              id: 'brightness__set-1',
              value: 0.2,
              matrix: const [],
              meta: const {
                VideoEditorConstants.tuneSetIdMetaKey: 'set-1',
                VideoEditorConstants.tuneKindMetaKey: 'brightness',
              },
            ),
            TuneAdjustmentMatrix(
              id: 'contrast__set-1',
              value: -0.1,
              matrix: const [],
              meta: const {
                VideoEditorConstants.tuneSetIdMetaKey: 'set-1',
                VideoEditorConstants.tuneKindMetaKey: 'contrast',
              },
            ),
          ]);
          when(
            () => mockEditor.addHistory(
              tuneAdjustments: any(named: 'tuneAdjustments'),
            ),
          ).thenAnswer((_) {});

          const item = TimelineOverlayItem(
            id: 'set-1',
            type: TimelineOverlayType.tune,
            startTime: Duration.zero,
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDuplicateSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          final result = verify(
            () => mockEditor.addHistory(
              tuneAdjustments: captureAny(named: 'tuneAdjustments'),
            ),
          )..called(1);
          final tunes = result.captured.single as List<TuneAdjustmentMatrix>;
          // Original two + two copies in a new set.
          expect(tunes, hasLength(4));
          final copySetIds = tunes
              .skip(2)
              .map(
                (t) => t.meta[VideoEditorConstants.tuneSetIdMetaKey] as String?,
              )
              .toSet();
          expect(copySetIds, hasLength(1));
          expect(copySetIds.single, isNot('set-1'));

          final selected = verify(
            () => overlayBloc.add(captureAny()),
          ).captured.whereType<TimelineOverlayItemSelected>().last;
          expect(selected.itemId, copySetIds.single);
        },
      );

      testWidgets(
        'tune split cuts every member and moves the tail into a new set',
        (tester) async {
          when(() => mockStateManager.activeTuneAdjustments).thenReturn([
            TuneAdjustmentMatrix(
              id: 'brightness__set-1',
              value: 0.2,
              matrix: const [],
              startTime: const Duration(seconds: 1),
              endTime: const Duration(seconds: 5),
              meta: const {
                VideoEditorConstants.tuneSetIdMetaKey: 'set-1',
                VideoEditorConstants.tuneKindMetaKey: 'brightness',
              },
            ),
          ]);
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(currentPosition: Duration(seconds: 3)),
          );
          when(
            () => mockEditor.addHistory(
              tuneAdjustments: any(named: 'tuneAdjustments'),
            ),
          ).thenAnswer((_) {});

          const item = TimelineOverlayItem(
            id: 'set-1',
            type: TimelineOverlayType.tune,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          final result = verify(
            () => mockEditor.addHistory(
              tuneAdjustments: captureAny(named: 'tuneAdjustments'),
            ),
          )..called(1);
          final tunes = result.captured.single as List<TuneAdjustmentMatrix>;
          expect(tunes, hasLength(2));
          // Head keeps set-1 and ends at the split.
          expect(
            tunes[0].meta[VideoEditorConstants.tuneSetIdMetaKey],
            'set-1',
          );
          expect(tunes[0].endTime, const Duration(seconds: 3));
          // Tail is a new set spanning split → original end.
          expect(
            tunes[1].meta[VideoEditorConstants.tuneSetIdMetaKey],
            isNot('set-1'),
          );
          expect(tunes[1].startTime, const Duration(seconds: 3));
          expect(tunes[1].endTime, const Duration(seconds: 5));
        },
      );

      testWidgets(
        'sound duplicate serializes updated tracks under the audio history key '
        'and selects the copy',
        (tester) async {
          final trackA = AudioEvent(
            id: 'sound-1',
            pubkey: 'pub',
            createdAt: 0,
            startOffset: const Duration(seconds: 2),
            startTime: const Duration(seconds: 3),
            endTime: const Duration(seconds: 8),
          );
          final trackB = AudioEvent(
            id: 'sound-2',
            pubkey: 'pub',
            createdAt: 1,
            startOffset: const Duration(seconds: 1),
            startTime: const Duration(seconds: 8),
            endTime: const Duration(seconds: 12),
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [
              trackA.toJson(),
              trackB.toJson(),
            ],
          });
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(),
          );

          const item = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            startTime: Duration(seconds: 3),
            endTime: Duration(seconds: 8),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDuplicateSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          final result = verify(
            () => mockEditor.addHistory(meta: captureAny(named: 'meta')),
          )..called(1);
          final meta = result.captured.single as Map<String, dynamic>;
          final tracksJson =
              meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>;
          final copied = AudioEvent.fromJson(
            tracksJson[1] as Map<String, dynamic>,
          );
          final trailing = AudioEvent.fromJson(
            tracksJson[2] as Map<String, dynamic>,
          );

          expect(tracksJson, hasLength(3));
          expect(copied.id, startsWith('sound-1_copy_'));
          expect(trailing.id, equals('sound-2'));

          final addEvent = verify(
            () => overlayBloc.add(captureAny()),
          ).captured.whereType<TimelineOverlayItemSelected>().last;
          expect(addEvent.itemId, startsWith('sound-1_copy_'));
        },
      );

      testWidgets(
        'sound split sets startOffset of second segment to '
        'originalOffset + (splitAt - startTime)',
        (tester) async {
          final track = AudioEvent(
            id: 'sound-1',
            pubkey: 'pub',
            createdAt: 0,
            startOffset: const Duration(seconds: 2),
            startTime: const Duration(seconds: 3),
            endTime: const Duration(seconds: 8),
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
          });
          // splitAt = 5s, which is within [3s, 8s)
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(
              currentPosition: Duration(seconds: 5),
            ),
          );

          const item = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            startTime: Duration(seconds: 3),
            endTime: Duration(seconds: 8),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          final result = verify(
            () => mockEditor.addHistory(meta: captureAny(named: 'meta')),
          )..called(1);
          final meta = result.captured.single as Map<String, dynamic>;
          final tracksJson =
              meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>;
          final second = AudioEvent.fromJson(
            tracksJson[1] as Map<String, dynamic>,
          );

          // second.startOffset = originalStartOffset + (splitAt - item.startTime)
          //                     = 2s + (5s - 3s) = 4s
          expect(second.startOffset, equals(const Duration(seconds: 4)));
        },
      );

      testWidgets(
        'deleting the only sound stores that the timeline has none left',
        (tester) async {
          final track = AudioEvent(
            id: 'sound-1',
            pubkey: 'pub',
            createdAt: 0,
            endTime: const Duration(seconds: 5),
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
          });

          const item = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            startTime: Duration.zero,
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDeleteSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          expect(
            storedAudioTracks(meta),
            isEmpty,
            reason: 'without a list the export plays the camera song again',
          );
        },
      );

      testWidgets(
        'sound split keeps the fade in on the head and the fade out on the '
        'tail, so the cut itself plays at full volume',
        (tester) async {
          final track = AudioEvent(
            id: 'sound-1',
            pubkey: 'pub',
            createdAt: 0,
            startTime: const Duration(seconds: 3),
            endTime: const Duration(seconds: 8),
            fadeInDuration: const Duration(milliseconds: 500),
            fadeOutDuration: const Duration(seconds: 1),
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
          });
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(
              currentPosition: Duration(seconds: 5),
            ),
          );

          const item = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            startTime: Duration(seconds: 3),
            endTime: Duration(seconds: 8),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          final tracks =
              (meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>)
                  .cast<Map<String, dynamic>>()
                  .map(AudioEvent.fromJson)
                  .toList();

          expect(
            tracks[0].fadeInDuration,
            equals(const Duration(milliseconds: 500)),
          );
          expect(tracks[0].fadeOutDuration, equals(Duration.zero));
          expect(tracks[1].fadeInDuration, equals(Duration.zero));
          expect(tracks[1].fadeOutDuration, equals(const Duration(seconds: 1)));
        },
      );

      testWidgets(
        'sound split starts the tail of a sped-up sound as much further into '
        'it as the head plays of it',
        (tester) async {
          final track = AudioEvent(
            id: 'sound-1',
            pubkey: 'pub',
            createdAt: 0,
            startOffset: const Duration(seconds: 2),
            startTime: const Duration(seconds: 3),
            endTime: const Duration(seconds: 8),
            playbackSpeed: 2,
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
          });
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(
              currentPosition: Duration(seconds: 5),
            ),
          );

          const item = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            startTime: Duration(seconds: 3),
            endTime: Duration(seconds: 8),
            playbackSpeed: 2,
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          final tracks =
              (meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>)
                  .cast<Map<String, dynamic>>()
                  .map(AudioEvent.fromJson)
                  .toList();

          // 2s + (5s - 3s) * 2 = 6s
          expect(tracks[1].startOffset, equals(const Duration(seconds: 6)));
          expect(tracks[1].playbackSpeed, equals(2));
        },
      );

      testWidgets(
        'sound split cuts the ramp of a ramped sound in two, so every moment '
        'of it keeps its speed and its place',
        (tester) async {
          // The window plays 4 s of the sound: its first 2 s at 2x in 1 s,
          // the rest at 0.5x in 4 s.
          final track =
              AudioEvent(
                id: 'sound-1',
                pubkey: 'pub',
                createdAt: 0,
                startOffset: const Duration(seconds: 2),
                endTime: const Duration(seconds: 5),
              ).withSpeedRamp(
                const pve.VideoSpeedRamp([
                  pve.VideoSpeedRampPoint(position: 0, speed: 2),
                  pve.VideoSpeedRampPoint(position: 0.5, speed: 2),
                  pve.VideoSpeedRampPoint(position: 0.5 + 1e-9, speed: 0.5),
                  pve.VideoSpeedRampPoint(position: 1, speed: 0.5),
                ]),
              );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
          });
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(
              currentPosition: Duration(seconds: 1),
            ),
          );

          const item = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            startTime: Duration.zero,
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          final tracks =
              (meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>)
                  .cast<Map<String, dynamic>>()
                  .map(AudioEvent.fromJson)
                  .toList();
          final [head, tail] = tracks;

          expect(tail.startOffset, equals(const Duration(seconds: 4)));
          expect(head.speedRamp!.averageSpeed, closeTo(2, 1e-6));
          expect(tail.speedRamp!.averageSpeed, closeTo(0.5, 1e-6));
          expect(head.playedSourceSpan, equals(const Duration(seconds: 2)));
          expect(tail.playedSourceSpan, equals(const Duration(seconds: 2)));
        },
      );

      testWidgets(
        'a curve picked in the speed sheet is written to the sound, whose '
        'window then plays the same stretch of it along the curve',
        (tester) async {
          final track = AudioEvent(
            id: 'sound-1',
            pubkey: 'pub',
            createdAt: 0,
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 3),
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
          });
          when(
            () => mainBloc.state,
          ).thenReturn(const VideoEditorMainState());
          final clipBloc = _MockClipEditorBloc();
          when(
            () => clipBloc.stream,
          ).thenAnswer((_) => const Stream<ClipEditorState>.empty());
          when(() => clipBloc.state).thenReturn(
            ClipEditorState(
              clips: [
                DivineVideoClip(
                  id: 'clip-1',
                  video: EditorVideo.file('/tmp/clip-1.mp4'),
                  duration: const Duration(seconds: 20),
                  recordedAt: DateTime(2026),
                  targetAspectRatio: model.AspectRatio.vertical,
                  originalAspectRatio: 9 / 16,
                ),
              ],
            ),
          );

          const item = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(
            buildWithEditor(
              item,
              mockEditor,
              mainBloc,
              clipBloc: clipBloc,
              routed: true,
            ),
          );

          await tester.tap(
            find.bySemanticsLabel(l10n.videoEditorSetSoundSpeedSemanticLabel),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoEditorSpeedModeCurve));
          await tester.pump();
          await tester.tap(find.text(l10n.videoEditorSpeedCurveBullet));
          await tester.pump();
          await tester.tap(
            find.descendant(
              of: find.byType(VideoEditorClipSpeedSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          final sound = AudioEvent.fromJson(
            (meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>)
                .cast<Map<String, dynamic>>()
                .single,
          );
          final bullet = ClipSpeedRampPreset.bullet.ramp;

          expect(sound.speedRamp, equals(bullet));
          expect(sound.playbackSpeed, equals(1));
          expect(sound.startTime, equals(const Duration(seconds: 1)));
          // The 2 s of the sound the window played now play along the curve.
          expect(
            (sound.endTime! - const Duration(seconds: 1)).inMilliseconds,
            closeTo(
              bullet.outputDuration(const Duration(seconds: 2)).inMilliseconds,
              1,
            ),
          );
        },
      );

      testWidgets(
        'a speed picked in the speed sheet is written to the sound, whose '
        'window then plays the same stretch of it',
        (tester) async {
          final track = AudioEvent(
            id: 'sound-1',
            pubkey: 'pub',
            createdAt: 0,
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 3),
          );
          final other = AudioEvent(id: 'sound-2', pubkey: 'pub', createdAt: 0);
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [
              track.toJson(),
              other.toJson(),
            ],
          });
          when(
            () => mainBloc.state,
          ).thenReturn(const VideoEditorMainState());
          final clipBloc = _MockClipEditorBloc();
          when(
            () => clipBloc.stream,
          ).thenAnswer((_) => const Stream<ClipEditorState>.empty());
          when(() => clipBloc.state).thenReturn(
            ClipEditorState(
              clips: [
                DivineVideoClip(
                  id: 'clip-1',
                  video: EditorVideo.file('/tmp/clip-1.mp4'),
                  duration: const Duration(seconds: 6),
                  recordedAt: DateTime(2026),
                  targetAspectRatio: model.AspectRatio.vertical,
                  originalAspectRatio: 9 / 16,
                ),
              ],
            ),
          );

          const item = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(
            buildWithEditor(
              item,
              mockEditor,
              mainBloc,
              clipBloc: clipBloc,
              routed: true,
            ),
          );

          await tester.tap(
            find.bySemanticsLabel(l10n.videoEditorSetSoundSpeedSemanticLabel),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(l10n.videoEditorSoundSpeedSheetTitle),
            findsOneWidget,
          );
          tester.widget<DivineSlider>(find.byType(DivineSlider)).onChanged!(
            0.5,
          );
          await tester.pump();
          await tester.tap(
            find.descendant(
              of: find.byType(VideoEditorClipSpeedSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          final tracks =
              (meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>)
                  .cast<Map<String, dynamic>>()
                  .map(AudioEvent.fromJson)
                  .toList();

          expect(tracks[0].playbackSpeed, equals(0.5));
          expect(tracks[0].startTime, equals(const Duration(seconds: 1)));
          expect(tracks[0].endTime, equals(const Duration(seconds: 5)));
          expect(tracks[1].playbackSpeed, equals(1));
        },
      );

      testWidgets(
        'a fade picked in the fade sheet is written to the sound in the audio '
        'history',
        (tester) async {
          final track = AudioEvent(
            id: 'sound-1',
            pubkey: 'pub',
            createdAt: 0,
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 5),
          );
          final other = AudioEvent(id: 'sound-2', pubkey: 'pub', createdAt: 0);
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [
              track.toJson(),
              other.toJson(),
            ],
          });
          when(
            () => mainBloc.state,
          ).thenReturn(const VideoEditorMainState());

          const item = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc, routed: true),
          );

          await tester.tap(
            find.bySemanticsLabel(l10n.videoEditorFadeSoundSemanticLabel),
          );
          await tester.pumpAndSettle();
          // The 4 s sound: fading in until 1.5 s, and not fading out.
          tester
              .widget<DivineRangeSlider>(find.byType(DivineRangeSlider))
              .onChanged!(const RangeValues(1.5, 4));
          await tester.pump();
          await tester.tap(
            find.descendant(
              of: find.byType(VideoEditorFadeSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          final tracks =
              (meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>)
                  .cast<Map<String, dynamic>>()
                  .map(AudioEvent.fromJson)
                  .toList();

          expect(
            tracks[0].fadeInDuration,
            equals(const Duration(milliseconds: 1500)),
          );
          expect(tracks[1].hasFade, isFalse);
        },
      );

      testWidgets(
        'a voice picked in the voice sheet puts the processed take on the '
        'timeline under a new id and keeps it selected',
        (tester) async {
          const take = '/docs/voice_over_recordings/voice_over_1.m4a';
          const robotTake =
              '/docs/voice_over_recordings/voice_over_1_p0_r100_e0.wav';
          const robot = VoiceEffect(robot: 100);
          final service = _MockVoiceEffectService();
          when(
            () => service.renderAudition(
              source: (kind: AudioSourceKind.file, path: take),
              effect: any(named: 'effect'),
              noiseReduction: false,
              start: any(named: 'start'),
              length: any(named: 'length'),
            ),
          ).thenAnswer((_) async => '/tmp/audition.wav');
          when(() => service.discardAudition(any())).thenAnswer((_) async {});
          when(service.clearAuditions).thenAnswer((_) async {});
          when(
            () => service.process(
              source: (kind: AudioSourceKind.file, path: take),
              effect: robot,
              noiseReduction: false,
            ),
          ).thenAnswer((_) async => (path: robotTake, mimeType: 'audio/wav'));
          final player = _MockAudioClipPlayer();
          when(
            () => player.completionStream,
          ).thenAnswer((_) => const Stream<void>.empty());
          when(() => player.setClip(any())).thenAnswer((_) async {});
          when(() => player.setSpeed(any())).thenAnswer((_) async {});
          when(player.play).thenAnswer((_) async {});
          when(player.stop).thenAnswer((_) async {});
          when(player.dispose).thenAnswer((_) async {});
          final track = AudioEvent(
            id: '${VoiceOverCubit.voiceOverIdPrefix}_1-100-0',
            pubkey: 'local_import',
            createdAt: 0,
            url: take,
            mimeType: 'audio/mp4',
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 4),
          );
          final other = AudioEvent(id: 'sound-2', pubkey: 'pub', createdAt: 0);
          when(
            () => overlayBloc.state,
          ).thenReturn(TimelineOverlayState(audioTracks: [track, other]));
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [
              track.toJson(),
              other.toJson(),
            ],
          });
          // Playing, so the sheet's audition has to quiet the preview.
          when(
            () => mainBloc.state,
          ).thenReturn(const VideoEditorMainState(isPlaying: true));
          when(() => mainBloc.isClosed).thenReturn(false);

          final item = TimelineOverlayItem(
            id: track.id,
            type: TimelineOverlayType.sound,
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 4),
          );
          await tester.pumpWidget(
            buildWithEditor(
              item,
              mockEditor,
              mainBloc,
              routed: true,
              overrides: [
                voiceEffectServiceProvider.overrideWithValue(service),
                voiceEffectAuditionPlayerFactoryProvider.overrideWithValue(
                  () => player,
                ),
              ],
            ),
          );

          await tester.tap(
            find.bySemanticsLabel(l10n.videoEditorVoiceEffectSemanticLabel),
          );
          await tester.pumpAndSettle();
          verify(
            () => mainBloc.add(
              const VideoEditorExternalPauseRequested(isPaused: true),
            ),
          ).called(1);
          // Robot is the third effect after the sound as it was recorded.
          for (var swipes = 0; swipes < 3; swipes++) {
            await tester.drag(
              find.descendant(
                of: find.byType(VideoEditorVoiceEffectSheet),
                matching: find.byType(PageView),
              ),
              const Offset(-300, 0),
            );
            await tester.pumpAndSettle();
          }
          expect(find.text(l10n.videoEditorVoiceEffectRobot), findsOneWidget);
          await tester.tap(
            find.descendant(
              of: find.byType(VideoEditorVoiceEffectSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          final tracks =
              (meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>)
                  .cast<Map<String, dynamic>>()
                  .map(AudioEvent.fromJson)
                  .toList();

          final processed = tracks[0];
          expect(processed.id, isNot(track.id));
          expect(processed.id, startsWith(track.id));
          expect(processed.url, robotTake);
          expect(processed.mimeType, 'audio/wav');
          expect(processed.originalUrl, take);
          expect(processed.originalMimeType, 'audio/mp4');
          expect(processed.voiceEffect, robot);
          expect(processed.startTime, const Duration(seconds: 1));
          expect(processed.endTime, const Duration(seconds: 4));
          expect(tracks[1].id, other.id);
          verify(
            () => overlayBloc.add(TimelineOverlayItemSelected(processed.id)),
          ).called(1);
          verify(
            () => mainBloc.add(
              const VideoEditorExternalPauseRequested(isPaused: false),
            ),
          ).called(1);
        },
      );

      testWidgets(
        'slowed + reverb from the voice sheet slows the sound down and '
        'stretches its window to match',
        (tester) async {
          const song = 'https://blossom.example/abc';
          const slowedCopy = '/docs/voice_effect_audio/abc_slowed.wav';
          final slowed = VoiceEffectPreset.slowedReverb.effect;
          final service = _MockVoiceEffectService();
          when(
            () => service.renderAudition(
              source: (kind: AudioSourceKind.network, path: song),
              effect: slowed,
              noiseReduction: false,
              start: any(named: 'start'),
              length: any(named: 'length'),
            ),
          ).thenAnswer((_) async => '/tmp/audition.wav');
          when(() => service.discardAudition(any())).thenAnswer((_) async {});
          when(service.clearAuditions).thenAnswer((_) async {});
          when(
            () => service.process(
              source: (kind: AudioSourceKind.network, path: song),
              effect: slowed,
              noiseReduction: false,
            ),
          ).thenAnswer((_) async => (path: slowedCopy, mimeType: 'audio/wav'));
          final player = _MockAudioClipPlayer();
          when(
            () => player.completionStream,
          ).thenAnswer((_) => const Stream<void>.empty());
          when(() => player.setClip(any())).thenAnswer((_) async {});
          when(() => player.setSpeed(any())).thenAnswer((_) async {});
          when(player.play).thenAnswer((_) async {});
          when(player.stop).thenAnswer((_) async {});
          when(player.dispose).thenAnswer((_) async {});
          final track = AudioEvent(
            id: 'sound-1',
            pubkey: 'pub',
            createdAt: 0,
            url: song,
            mimeType: 'audio/mpeg',
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 3),
          );
          when(
            () => overlayBloc.state,
          ).thenReturn(TimelineOverlayState(audioTracks: [track]));
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [track.toJson()],
          });
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
          final clipBloc = _MockClipEditorBloc();
          when(
            () => clipBloc.stream,
          ).thenAnswer((_) => const Stream<ClipEditorState>.empty());
          when(() => clipBloc.state).thenReturn(
            ClipEditorState(
              clips: [
                DivineVideoClip(
                  id: 'clip-1',
                  video: EditorVideo.file('/tmp/clip-1.mp4'),
                  duration: const Duration(seconds: 6),
                  recordedAt: DateTime(2026),
                  targetAspectRatio: model.AspectRatio.vertical,
                  originalAspectRatio: 9 / 16,
                ),
              ],
            ),
          );

          final item = TimelineOverlayItem(
            id: track.id,
            type: TimelineOverlayType.sound,
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 3),
          );
          await tester.pumpWidget(
            buildWithEditor(
              item,
              mockEditor,
              mainBloc,
              clipBloc: clipBloc,
              routed: true,
              overrides: [
                voiceEffectServiceProvider.overrideWithValue(service),
                voiceEffectAuditionPlayerFactoryProvider.overrideWithValue(
                  () => player,
                ),
              ],
            ),
          );

          await tester.tap(
            find.bySemanticsLabel(l10n.videoEditorVoiceEffectSemanticLabel),
          );
          await tester.pumpAndSettle();
          // Back from the first effect is the last one.
          await tester.drag(
            find.descendant(
              of: find.byType(VideoEditorVoiceEffectSheet),
              matching: find.byType(PageView),
            ),
            const Offset(300, 0),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(l10n.videoEditorVoiceEffectSlowedReverb),
            findsOneWidget,
          );
          await tester.tap(
            find.descendant(
              of: find.byType(VideoEditorVoiceEffectSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          final processed = AudioEvent.fromJson(
            (meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>)
                .cast<Map<String, dynamic>>()
                .single,
          );
          expect(processed.url, slowedCopy);
          expect(processed.voiceEffect, slowed);
          expect(processed.playbackSpeed, 0.8);
          // The same two seconds of the song, played at 0.8x.
          expect(processed.startTime, const Duration(seconds: 1));
          expect(processed.endTime, const Duration(milliseconds: 3500));
          verify(() => player.setSpeed(0.8)).called(1);
        },
      );

      testWidgets(
        'animate sources the total duration from ClipEditorBloc, not '
        'VideoEditorMainBloc',
        (tester) async {
          final layer = TextLayer(
            text: 'Layer A',
            id: 'layer-a',
            startTime: Duration.zero,
            endTime: const Duration(seconds: 3),
          );
          when(() => mockEditor.activeLayers).thenReturn([layer]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          final clipBloc = _MockClipEditorBloc();
          when(
            () => clipBloc.stream,
          ).thenAnswer((_) => const Stream<ClipEditorState>.empty());
          when(() => clipBloc.state).thenReturn(const ClipEditorState());

          const item = TimelineOverlayItem(
            id: 'layer-a',
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc, clipBloc: clipBloc),
          );

          // The total is only consulted when animate is tapped.
          verifyNever(() => clipBloc.state);

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorLayerAnimationButtonSemanticLabel,
            ),
          );
          // Bounded pumps rather than pumpAndSettle: the picker preview loops
          // continuously so the tree never settles.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          // The animation sheet opens with the total taken from
          // ClipEditorBloc.totalDuration. If the source were reverted to
          // VideoEditorMainBloc (the transient-zero bug this PR fixes),
          // clipBloc.state would never be read.
          verify(() => clipBloc.state).called(greaterThanOrEqualTo(1));
          expect(find.byType(LayerAnimationPickerView), findsOneWidget);
        },
      );

      testWidgets('applying a saved style restyles the selected text', (
        tester,
      ) async {
        final layer = TextLayer(
          text: 'Episode 13',
          id: 'layer-a',
          offset: const Offset(10, 20),
          startTime: const Duration(seconds: 1),
        );
        when(() => mockEditor.activeLayers).thenReturn([layer]);
        when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

        final clipBloc = _MockClipEditorBloc();
        when(
          () => clipBloc.stream,
        ).thenAnswer((_) => const Stream<ClipEditorState>.empty());
        // One six-second clip: the total the leave animation anchors to.
        when(() => clipBloc.state).thenReturn(
          ClipEditorState(
            clips: [
              DivineVideoClip(
                id: 'clip-1',
                video: EditorVideo.file('/tmp/clip-1.mp4'),
                duration: const Duration(seconds: 6),
                recordedAt: DateTime(2026),
                targetAspectRatio: model.AspectRatio.vertical,
                originalAspectRatio: 9 / 16,
              ),
            ],
          ),
        );

        const saved = TitleStyle(
          fontIndex: 0,
          color: Color(0xFFFFF140),
          background: Color(0xFF000000),
          colorMode: LayerBackgroundMode.onlyColor,
          fontScale: 1.5,
          leave: [
            pve.LayerAnimation(
              type: pve.LayerAnimationType.fade,
              phase: pve.AnimationPhase.animateOut,
              duration: Duration(milliseconds: 300),
            ),
          ],
        );
        final repository = _MockSavedTitleStyleRepository();
        when(repository.getStyles).thenAnswer(
          (_) async => [
            SavedTitleStyle(
              id: 'style-1',
              name: 'Series intro',
              style: saved,
              createdAt: DateTime(2026, 9, 18),
            ),
          ],
        );

        const item = TimelineOverlayItem(
          id: 'layer-a',
          type: TimelineOverlayType.layer,
          startTime: Duration(seconds: 1),
          endTime: Duration(seconds: 6),
        );
        await tester.pumpWidget(
          buildWithEditor(
            item,
            mockEditor,
            mainBloc,
            clipBloc: clipBloc,
            overrides: [
              savedTitleStyleRepositoryProvider.overrideWithValue(repository),
            ],
          ),
        );

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorTitleStylesButtonSemanticLabel),
        );
        // Bounded pumps rather than pumpAndSettle: the sheet's preview loops
        // continuously so the tree never settles.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SavedTitleStylesSheetView), findsOneWidget);

        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoEditorCaptionsSavedStyleApplySemanticLabel(
              'Series intro',
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final written =
            verify(
                  () => mockEditor.addHistory(
                    layers: captureAny(named: 'layers'),
                  ),
                ).captured.last
                as List<Layer>;
        final restyled = written.single as TextLayer;
        // The look and animation come from the saved style; the text, its
        // place on the canvas and its start are the layer's own.
        expect(restyled.id, 'layer-a');
        expect(restyled.text, 'Episode 13');
        expect(restyled.offset, const Offset(10, 20));
        expect(restyled.startTime, const Duration(seconds: 1));
        expect(restyled.color, const Color(0xFFFFF140));
        expect(restyled.colorMode, LayerBackgroundMode.onlyColor);
        expect(restyled.fontScale, 1.5);
        expect(restyled.divineLeaveAnimations, saved.leave);
        // The leave animation gets its window from the clip total.
        expect(restyled.endTime, const Duration(seconds: 6));
      });

      testWidgets('saved styles read the layer as the editor holds it now', (
        tester,
      ) async {
        // Same id, placement and timing, so `Layer.==` — which ignores a
        // text layer's colors — reports the two as equal and the bar is not
        // rebuilt between them. The action must still see the recolour.
        TextLayer layerWith(Color background) => TextLayer(
          text: 'Episode 13',
          id: 'layer-a',
          background: background,
          colorMode: LayerBackgroundMode.background,
          startTime: Duration.zero,
        );
        when(
          () => mockEditor.activeLayers,
        ).thenReturn([layerWith(const Color(0xFFFFFFFF))]);
        when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
        final clipBloc = _MockClipEditorBloc();
        when(
          () => clipBloc.stream,
        ).thenAnswer((_) => const Stream<ClipEditorState>.empty());
        when(() => clipBloc.state).thenReturn(const ClipEditorState());
        final repository = _MockSavedTitleStyleRepository();
        when(repository.getStyles).thenAnswer((_) async => []);

        const item = TimelineOverlayItem(
          id: 'layer-a',
          type: TimelineOverlayType.layer,
          startTime: Duration.zero,
          endTime: Duration(seconds: 3),
        );
        await tester.pumpWidget(
          buildWithEditor(
            item,
            mockEditor,
            mainBloc,
            clipBloc: clipBloc,
            overrides: [
              savedTitleStyleRepositoryProvider.overrideWithValue(repository),
            ],
          ),
        );

        // The text editor recolours the layer; nothing rebuilds the bar.
        when(
          () => mockEditor.activeLayers,
        ).thenReturn([layerWith(const Color(0xFFFF7A00))]);

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorTitleStylesButtonSemanticLabel),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final sheet = tester.widget<SavedTitleStylesSheetView>(
          find.byType(SavedTitleStylesSheetView),
        );
        expect(sheet.currentStyle.background, const Color(0xFFFF7A00));
      });

      group('effect', () {
        const glitch = EditorVideoEffect(
          id: 'effect-1',
          effect: pve.VideoEffect.glitch(
            intensity: 0.5,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 5),
          ),
        );
        const item = TimelineOverlayItem(
          id: 'effect-1',
          type: TimelineOverlayType.effect,
          startTime: Duration(seconds: 1),
          endTime: Duration(seconds: 5),
          effectType: EditorEffectType.builtIn(pve.VideoEffectType.glitch),
        );

        setUp(() {
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.effectsStateHistoryKey: [glitch.toMap()],
          });
        });

        List<EditorVideoEffect> committedEffects() {
          final meta =
              verify(
                    () =>
                        mockEditor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>;
          return videoEffectEntriesFromMeta(
            meta[VideoEditorConstants.effectsStateHistoryKey],
          );
        }

        testWidgets('offers Track only for an effect with a centre to move, '
            'set once it follows something', (tester) async {
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
          final trackLabel = find.bySemanticsLabel(
            l10n.videoEditorTrackEffectButtonSemanticLabel,
          );

          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          expect(trackLabel, findsNothing);

          final swirl = EditorVideoEffect.of(
            id: 'swirl-1',
            type: EditorEffectType.swirl,
            intensity: 0.5,
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 5),
          );
          const swirlItem = TimelineOverlayItem(
            id: 'swirl-1',
            type: TimelineOverlayType.effect,
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 5),
            effectType: EditorEffectType.swirl,
          );
          TimelineActionButton trackButton() => tester.widget(
            find.byKey(const ValueKey('track')),
          );

          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.effectsStateHistoryKey: [swirl.toMap()],
          });
          await tester.pumpWidget(
            buildWithEditor(swirlItem, mockEditor, mainBloc),
          );
          expect(trackLabel, findsOneWidget);
          expect(trackButton().type, isNot(TimelineActionButtonType.primary));

          final following = swirl.withCenterPath(
            EffectCenterPath(const [
              (time: Duration.zero, center: Offset(0.2, 0.2)),
              (time: Duration(seconds: 1), center: Offset(0.8, 0.6)),
            ]),
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.effectsStateHistoryKey: [following.toMap()],
          });
          await tester.pumpWidget(
            buildWithEditor(swirlItem, mockEditor, mainBloc),
          );
          expect(trackButton().type, TimelineActionButtonType.primary);
        });

        testWidgets('edit opens the effects editor on that effect', (
          tester,
        ) async {
          final effectsCubit = VideoEditorEffectsCubit()
            ..syncApplied(const [glitch]);
          addTearDown(effectsCubit.close);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          await tester.pumpWidget(
            buildWithEditor(
              item,
              mockEditor,
              mainBloc,
              effectsCubit: effectsCubit,
            ),
          );
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorEditSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          verify(
            () => mainBloc.add(
              const VideoEditorMainOpenSubEditor(SubEditorType.effects),
            ),
          ).called(1);
          expect(effectsCubit.state.editingId, 'effect-1');
          expect(
            effectsCubit.state.selectedType?.builtIn,
            pve.VideoEffectType.glitch,
          );
        });

        testWidgets('split cuts the effect at the playhead', (tester) async {
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(currentPosition: Duration(seconds: 3)),
          );

          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          final effects = committedEffects();
          expect(
            effects.map((e) => (e.startTime, e.endTime)),
            [
              (const Duration(seconds: 1), const Duration(seconds: 3)),
              (const Duration(seconds: 3), const Duration(seconds: 5)),
            ],
          );
          expect(effects.map((e) => e.intensity), [0.5, 0.5]);
          expect(effects.last.id, isNot('effect-1'));
        });

        TimelineActionButton shapeMaskButton(WidgetTester tester) =>
            tester.widget<TimelineActionButton>(
              find.ancestor(
                of: find.text(l10n.videoEditorShapeMaskLabel),
                matching: find.byType(TimelineActionButton),
              ),
            );

        const mask = pve.LayerShapeMask(
          shape: pve.LayerShapeMaskShape.heart,
          keyframes: [
            pve.LayerShapeMaskKeyframe(
              time: Duration(seconds: 3),
              center: Offset(0.75, 0.5),
            ),
          ],
        );

        testWidgets(
          'offers a shape mask, highlighted once the effect has one',
          (
            tester,
          ) async {
            when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

            await tester.pumpWidget(
              buildWithEditor(item, mockEditor, mainBloc),
            );
            expect(
              shapeMaskButton(tester).type,
              TimelineActionButtonType.secondary,
            );

            when(() => mockStateManager.activeMeta).thenReturn({
              VideoEditorConstants.effectsStateHistoryKey: [
                glitch.withShapeMask(mask).toMap(),
              ],
            });
            await tester.pumpWidget(
              buildWithEditor(item.copyWith(), mockEditor, mainBloc),
            );
            expect(
              shapeMaskButton(tester).type,
              TimelineActionButtonType.primary,
            );
          },
        );

        testWidgets('split keeps the shape mask moving on the same frames', (
          tester,
        ) async {
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.effectsStateHistoryKey: [
              glitch.withShapeMask(mask).toMap(),
            ],
          });
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(currentPosition: Duration(seconds: 3)),
          );

          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          // The keyframe sits at 4 s on the timeline: 3 s into the head, which
          // starts at 1 s, and 1 s into the tail, which starts at 3 s.
          expect(
            committedEffects().map(
              (e) => e.shapeMask!.keyframes.single.time,
            ),
            [const Duration(seconds: 3), const Duration(seconds: 1)],
          );
        });

        testWidgets('split keeps the fade in on the head and the fade out on '
            'the tail', (tester) async {
          final faded = glitch.withFades(
            fadeIn: const Duration(milliseconds: 500),
            fadeOut: const Duration(seconds: 1),
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.effectsStateHistoryKey: [faded.toMap()],
          });
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(currentPosition: Duration(seconds: 3)),
          );

          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();

          expect(
            committedEffects().map((e) => (e.fadeIn, e.fadeOut)),
            [
              (const Duration(milliseconds: 500), Duration.zero),
              (Duration.zero, const Duration(seconds: 1)),
            ],
          );
        });

        testWidgets('fade sets how long the effect fades in and out', (
          tester,
        ) async {
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc, routed: true),
          );
          await tester.tap(
            find.bySemanticsLabel(l10n.videoEditorFadeEffectSemanticLabel),
          );
          await tester.pumpAndSettle();
          // The 4 s window: fading in until 1.5 s, out from 3 s.
          tester
              .widget<DivineRangeSlider>(find.byType(DivineRangeSlider))
              .onChanged!(const RangeValues(1.5, 3));
          await tester.pump();
          await tester.tap(
            find.descendant(
              of: find.byType(VideoEditorFadeSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final effect = committedEffects().single;
          expect(effect.fadeIn, const Duration(milliseconds: 1500));
          expect(effect.fadeOut, const Duration(seconds: 1));
          expect(effect.intensity, 0.5);
        });

        testWidgets('fade opens on the fades a trimmed effect plays with, and '
            'leaves them stored as they are when confirmed untouched', (
          tester,
        ) async {
          // 3 s fades on each side of the 4 s window play as 2 s each.
          final faded = glitch.withFades(
            fadeIn: const Duration(seconds: 3),
            fadeOut: const Duration(seconds: 3),
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.effectsStateHistoryKey: [faded.toMap()],
          });
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc, routed: true),
          );
          await tester.tap(
            find.bySemanticsLabel(l10n.videoEditorFadeEffectSemanticLabel),
          );
          await tester.pumpAndSettle();

          expect(
            tester
                .widget<DivineRangeSlider>(find.byType(DivineRangeSlider))
                .values,
            const RangeValues(2, 2),
          );

          await tester.tap(
            find.descendant(
              of: find.byType(VideoEditorFadeSheet),
              matching: find.byWidgetPredicate(
                (w) => w is DivineIconButton && w.icon == DivineIconName.check,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VideoEditorFadeSheet), findsNothing);
          verifyNever(
            () => mockEditor.addHistory(meta: any(named: 'meta')),
          );
        });

        testWidgets('split and duplicate keep an effect on the beat on the '
            'beat', (tester) async {
          final onBeat = EditorVideoEffect(
            id: 'effect-1',
            effect: glitch.effect!,
            onBeat: true,
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.effectsStateHistoryKey: [onBeat.toMap()],
          });
          when(() => mainBloc.state).thenReturn(
            const VideoEditorMainState(currentPosition: Duration(seconds: 3)),
          );

          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorSplitSelectedClipSemanticLabel,
            ),
          );
          await tester.pump();
          final split = committedEffects();

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDuplicateSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();
          final duplicated = committedEffects();

          expect(split, hasLength(2));
          expect(split.map((e) => e.onBeat), [isTrue, isTrue]);
          expect(duplicated, hasLength(2));
          expect(duplicated.map((e) => e.onBeat), [isTrue, isTrue]);
        });

        testWidgets('duplicate leaves a Time effect alone and says why', (
          tester,
        ) async {
          final echo = EditorVideoEffect.of(
            id: 'echo-1',
            type: EditorEffectType.echo,
            intensity: 0.5,
          );
          when(() => mockStateManager.activeMeta).thenReturn({
            VideoEditorConstants.effectsStateHistoryKey: [echo.toMap()],
          });
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          await tester.pumpWidget(
            buildWithEditor(
              item.copyWith(id: 'echo-1', effectType: EditorEffectType.echo),
              mockEditor,
              mainBloc,
            ),
          );
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDuplicateSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          verifyNever(() => mockEditor.addHistory(meta: any(named: 'meta')));
          expect(
            find.text(l10n.videoEditorEffectsTimeNotDuplicated),
            findsOneWidget,
          );
        });

        for (final duplicate in [false, true]) {
          testWidgets(
            '${duplicate ? 'duplicate' : 'split'} keeps a continuous effect off the beat',
            (tester) async {
              final continuous = EditorVideoEffect(
                id: glitch.id,
                effect: glitch.effect!,
              );
              when(() => mockStateManager.activeMeta).thenReturn({
                VideoEditorConstants.effectsStateHistoryKey: [
                  continuous.toMap(),
                ],
              });
              when(() => mainBloc.state).thenReturn(
                const VideoEditorMainState(
                  currentPosition: Duration(seconds: 3),
                ),
              );
              await tester.pumpWidget(
                buildWithEditor(item, mockEditor, mainBloc),
              );
              await tester.tap(
                find.bySemanticsLabel(
                  duplicate
                      ? l10n.videoEditorDuplicateSelectedItemSemanticLabel
                      : l10n.videoEditorSplitSelectedClipSemanticLabel,
                ),
              );
              await tester.pump();
              final effects = committedEffects();
              expect(effects, hasLength(2));
              expect(effects.map((e) => e.onBeat), [false, false]);
              expect(effects.last.id, isNot(glitch.id));
            },
          );
        }

        testWidgets('delete removes the effect and clears the selection', (
          tester,
        ) async {
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorDeleteSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          expect(committedEffects(), isEmpty);
          verify(
            () => overlayBloc.add(const TimelineOverlayItemSelected(null)),
          ).called(1);
        });
      });

      testWidgets(
        'tune edit opens the tune sub-editor seeded with the set id',
        (tester) async {
          final tuneBloc = VideoEditorTuneBloc();
          addTearDown(tuneBloc.close);
          when(() => mockEditor.openTuneEditor()).thenAnswer((_) {});
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
          when(() => mockStateManager.activeTuneAdjustments).thenReturn([
            TuneAdjustmentMatrix(
              id: 'shadows__set-1',
              value: 0.4,
              matrix: const [],
              meta: const {
                VideoEditorConstants.tuneSetIdMetaKey: 'set-1',
                VideoEditorConstants.tuneKindMetaKey: 'shadows',
              },
            ),
          ]);

          const item = TimelineOverlayItem(
            id: 'set-1',
            type: TimelineOverlayType.tune,
            startTime: Duration.zero,
            endTime: Duration(seconds: 5),
          );
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: MultiBlocProvider(
                    providers: [
                      BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
                      BlocProvider<TimelineOverlayBloc>.value(
                        value: overlayBloc,
                      ),
                      BlocProvider<VideoEditorTuneBloc>.value(value: tuneBloc),
                    ],
                    child: VideoEditorScope(
                      editorKey: GlobalKey(),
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
                      onAddEditTextLayer: ([layer]) async => null,
                      onOpenMusicLibrary: () {},
                      onOpenVoiceOver: () {},
                      onOpenCaptions: () {},
                      onOpenEffects: () {},
                      editorOverride: mockEditor,
                      child: const TimelineOverlayControls(item: item),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(
            find.bySemanticsLabel(
              l10n.videoEditorEditSelectedItemSemanticLabel,
            ),
          );
          await tester.pump();

          verify(() => mockEditor.openTuneEditor()).called(1);
          expect(tuneBloc.state.editingSetId, 'set-1');
          expect(tuneBloc.state.values, {'shadows': 0.4});
        },
      );

      testWidgets(
        'multi-select entry starts layer multi-select with the tapped id',
        (tester) async {
          final drawA = _buildPaintLayer('draw-a');
          final drawB = _buildPaintLayer('draw-b');
          when(
            () => mockEditor.activeLayers,
          ).thenReturn([drawA, drawB]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          const item = TimelineOverlayItem(
            id: 'draw-a',
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          expect(find.text(l10n.videoEditorMultiSelectLabel), findsOneWidget);

          await _tapBarAction(
            tester,
            find.bySemanticsLabel(
              l10n.videoEditorSelectMultipleLayersSemanticLabel,
            ),
          );
          await tester.pump();

          verify(
            () => overlayBloc.add(
              const TimelineOverlayLayerMultiSelectStarted('draw-a'),
            ),
          ).called(1);
        },
      );

      testWidgets(
        'multi-select entry on a text layer starts a selection beside a drawing',
        (tester) async {
          final text = TextLayer(text: 'hi', id: 'text-1');
          final drawA = _buildPaintLayer('draw-a');
          when(() => mockEditor.activeLayers).thenReturn([text, drawA]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          const item = TimelineOverlayItem(
            id: 'text-1',
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          await _tapBarAction(
            tester,
            find.bySemanticsLabel(
              l10n.videoEditorSelectMultipleLayersSemanticLabel,
            ),
          );
          await tester.pump();

          verify(
            () => overlayBloc.add(
              const TimelineOverlayLayerMultiSelectStarted('text-1'),
            ),
          ).called(1);
        },
      );

      testWidgets(
        'multi-select entry on a sticker starts a sticker selection',
        (tester) async {
          final stickerA = _buildStickerLayer('sticker-a');
          final stickerB = _buildStickerLayer('sticker-b');
          final drawA = _buildPaintLayer('draw-a');
          when(
            () => mockEditor.activeLayers,
          ).thenReturn([stickerA, drawA, stickerB]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          const item = TimelineOverlayItem(
            id: 'sticker-a',
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          await _tapBarAction(
            tester,
            find.bySemanticsLabel(
              l10n.videoEditorSelectMultipleLayersSemanticLabel,
            ),
          );
          await tester.pump();

          verify(
            () => overlayBloc.add(
              const TimelineOverlayLayerMultiSelectStarted('sticker-a'),
            ),
          ).called(1);
        },
      );

      testWidgets(
        'multi-select entry is hidden for a hidden area',
        (tester) async {
          final blur = _buildCensorLayer('blur-a');
          final drawA = _buildPaintLayer('draw-a');
          final drawB = _buildPaintLayer('draw-b');
          when(() => mockEditor.activeLayers).thenReturn([blur, drawA, drawB]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          const item = TimelineOverlayItem(
            id: 'blur-a',
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          expect(find.text(l10n.videoEditorMultiSelectLabel), findsNothing);
        },
      );

      testWidgets(
        'copy style puts the layer style on the clipboard',
        (tester) async {
          final text = TextLayer(text: 'hi', id: 'text-1')..opacity = 0.5;
          when(() => mockEditor.activeLayers).thenReturn([text]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          const item = TimelineOverlayItem(
            id: 'text-1',
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));
          await _tapBarAction(
            tester,
            find.bySemanticsLabel(l10n.videoEditorCopyLayerStyleSemanticLabel),
          );
          await tester.pump();

          final copied = clipboard.state.layerStyle;
          expect(copied?.opacity, 0.5);
          expect(copied?.text, isNotNull);
          expect(find.text(l10n.videoEditorStyleCopied), findsOneWidget);
        },
      );

      testWidgets(
        'paste style restyles the selected layer as one undo step',
        (tester) async {
          final clipBloc = _MockClipEditorBloc();
          when(() => clipBloc.state).thenReturn(const ClipEditorState());
          final drawA = _buildPaintLayer('draw-a');
          final drawB = _buildPaintLayer('draw-b');
          when(() => mockEditor.activeLayers).thenReturn([drawA, drawB]);
          when(() => mockEditor.mounted).thenReturn(true);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
          clipboard.copyLayerStyle(const LayerStyle(opacity: 0.3));

          const item = TimelineOverlayItem(
            id: 'draw-b',
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(
            buildWithEditor(item, mockEditor, mainBloc, clipBloc: clipBloc),
          );
          await _tapBarAction(
            tester,
            find.bySemanticsLabel(l10n.videoEditorPasteLayerStyleSemanticLabel),
          );
          await tester.pump();

          final written =
              verify(
                    () => mockEditor.addHistory(
                      layers: captureAny(named: 'layers'),
                    ),
                  ).captured.single
                  as List<Layer>;
          expect(written.map((l) => l.opacity), [1, 0.3]);
        },
      );

      testWidgets(
        'multi-select entry is hidden when only one draw layer exists',
        (tester) async {
          final drawA = _buildPaintLayer('draw-a');
          when(() => mockEditor.activeLayers).thenReturn([drawA]);
          when(() => mainBloc.state).thenReturn(const VideoEditorMainState());

          const item = TimelineOverlayItem(
            id: 'draw-a',
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: Duration(seconds: 3),
          );
          await tester.pumpWidget(buildWithEditor(item, mockEditor, mainBloc));

          expect(find.text(l10n.videoEditorMultiSelectLabel), findsNothing);
        },
      );
    });
  });
}

WidgetLayer _buildStickerLayer(String id) {
  final meta = StickerData(
    assetPath: 'assets/stickers/$id.svg',
    description: LocalizedText.single(id),
    tags: const [],
    packData: StickerPackData.fallback,
  ).toJson();
  return WidgetLayer(
    id: id,
    widget: const SizedBox(),
    meta: meta,
    exportConfigs: WidgetLayerExportConfigs(id: id, meta: meta),
  );
}

/// Scrolls the action bar until [action] is on screen, then taps it.
Future<void> _tapBarAction(WidgetTester tester, Finder action) async {
  await scrollUntilTappable(
    tester,
    action,
    200,
    scrollable: find.descendant(
      of: find.byType(TimelineActionBar),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.tap(action);
}

PaintLayer _buildCensorLayer(String id) => PaintLayer(
  id: id,
  rawSize: const Size(10, 10),
  opacity: 1,
  item: PaintedModel(
    mode: PaintMode.blur,
    offsets: const [Offset.zero, Offset(10, 10)],
    erasedOffsets: const [],
    color: const Color(0xFF000000),
    strokeWidth: 6,
    opacity: 1,
  ),
);

PaintLayer _buildPaintLayer(String id) => PaintLayer(
  id: id,
  rawSize: const Size(10, 10),
  opacity: 1,
  item: PaintedModel(
    mode: PaintMode.freeStyle,
    offsets: const [Offset.zero, Offset(10, 10)],
    erasedOffsets: const [],
    color: const Color(0xFFFF0000),
    strokeWidth: 6,
    opacity: 1,
  ),
);
