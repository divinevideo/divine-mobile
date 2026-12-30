// ABOUTME: Pins that a song the clips were recorded against is on the timeline
// ABOUTME: of a restored draft too, once, and that the clips keep their volume.

import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio, AudioEvent;
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/text_wrap_hint/text_wrap_hint_cubit.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/blocs/video_editor/tune_editor/video_editor_tune_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show ProImageEditorState;
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/divine_video_player_channel.dart';
import '../../../helpers/fake_effect_catalog.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/video_editor/loop_repair.dart';
import '../../../helpers/video_editor/pro_video_editor_streams.dart';

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

const _draftId = 'draft';

/// A song as the camera's sound picker returns it: no place on a timeline.
final _cameraSong = model.AudioEvent.fromJson(const {
  'id': 'song',
  'pubkey': 'pubkey',
  'createdAt': 0,
  'url': 'https://example.com/song.mp3',
  'title': 'Song',
  'duration': 30.0,
});

/// The editor history of a draft, as the editor exports it, with one entry
/// for each metadata in [metas] and the last one active.
Map<String, dynamic> _history(List<Map<String, dynamic>> metas) => {
  'version': '6.5.0',
  'position': metas.length - 1,
  if (metas.isNotEmpty)
    'history': [
      for (final meta in metas) {'meta': meta},
    ],
  'imgSize': {'width': 1080.0, 'height': 1920.0},
  'lastRenderedImgSize': {'width': 1080.0, 'height': 1920.0},
};

void main() {
  group(VideoEditorCanvas, () {
    late Directory tempDir;
    late SharedPreferences prefs;
    late _MockDraftStorageService storage;
    late ProviderContainer container;
    late TimelineOverlayBloc timeline;
    late GlobalKey<ProImageEditorState> editorKey;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      tempDir = Directory.systemTemp.createTempSync('canvas_camera_song');
      storage = _MockDraftStorageService();
      editorKey = GlobalKey<ProImageEditorState>();
      DivineVideoPlayerController.resetIdCounterForTesting();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('divine_video_player'),
            (call) async => call.method == 'create' ? {'textureId': 1} : null,
          );
      installMockProVideoEditorStreams();
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('divine_video_player'),
            null,
          );
      tempDir.deleteSync(recursive: true);
    });

    DivineVideoClip clip({double volume = 1}) => DivineVideoClip(
      id: 'clip',
      video: EditorVideo.file(
        File('${tempDir.path}/clip.mp4')..writeAsBytesSync(const [0]),
      ),
      thumbnailPath: (File(
        '${tempDir.path}/clip.jpg',
      )..writeAsBytesSync(const [0])).path,
      duration: const Duration(seconds: 3),
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      volume: volume,
    );

    /// Lets the editor open a saved history, which waits for the engine to draw
    /// its blank background, and the timeline take it over.
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(pumpEventQueue);
        await tester.pump();
      }
    }

    /// Restores a draft of [clips], then opens the editor on it.
    Future<void> openDraft(
      WidgetTester tester, {
      required List<DivineVideoClip> clips,
      required model.AudioEvent? selectedSound,
      required Map<String, dynamic> editorStateHistory,
    }) async {
      final draft = DivineVideoDraft.create(
        id: _draftId,
        clips: clips,
        title: '',
        description: '',
        hashtags: const {},
        selectedApproach: 'video',
        selectedSound: selectedSound,
        editorStateHistory: editorStateHistory,
      );
      when(() => storage.getDraftById(_draftId)).thenAnswer((_) async => draft);
      container = ProviderContainer(
        overrides: [
          ...getStandardTestOverrides(mockSharedPreferences: prefs),
          draftStorageServiceProvider.overrideWithValue(storage),
        ],
      );
      addTearDown(container.dispose);
      final restored = await tester.runAsync(
        () =>
            container.read(videoEditorProvider.notifier).restoreDraft(_draftId),
      );
      expect(restored, isTrue);

      installMockDivineVideoPlayer();
      final clipBloc = _MockClipEditorBloc();
      whenListen(
        clipBloc,
        const Stream<ClipEditorState>.empty(),
        initialState: ClipEditorState(clips: clips),
      );
      final mainBloc = VideoEditorMainBloc();
      final effectsCubit = VideoEditorEffectsCubit();
      final tuneBloc = VideoEditorTuneBloc();
      timeline = TimelineOverlayBloc();
      final bodySizeNotifier = ValueNotifier(const Size(360, 640));
      final zoomMatrixNotifier = ValueNotifier(Matrix4.identity());
      final playTimeNotifier = ValueNotifier(Duration.zero);
      final playheadAdvancingNotifier = ValueNotifier<bool>(false);
      addTearDown(() async {
        await mainBloc.close();
        await effectsCubit.close();
        await tuneBloc.close();
        await timeline.close();
        bodySizeNotifier.dispose();
        zoomMatrixNotifier.dispose();
        playTimeNotifier.dispose();
        playheadAdvancingNotifier.dispose();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
                BlocProvider<ClipEditorBloc>.value(value: clipBloc),
                BlocProvider<TimelineOverlayBloc>.value(value: timeline),
                BlocProvider(create: (_) => VideoEditorDrawBloc()),
                BlocProvider(create: (_) => VideoEditorFilterBloc()),
                emptyEffectCatalogProvider(),
                BlocProvider<VideoEditorEffectsCubit>.value(
                  value: effectsCubit,
                ),
                BlocProvider<VideoEditorTuneBloc>.value(value: tuneBloc),
                BlocProvider(create: (_) => VideoEditorAudioVisualizerCubit()),
                BlocProvider(create: (_) => TextWrapHintCubit()),
                BlocProvider(
                  create: (_) =>
                      LoopSuggestionCubit(repository: noMatchLoopRepository()),
                ),
              ],
              child: VideoEditorScope(
                editorKey: editorKey,
                removeAreaKey: GlobalKey(),
                onOpenCamera: () {},
                onAddStickers: () {},
                onOpenClipsEditor: () {},
                onOpenMusicLibrary: () {},
                onOpenVoiceOver: () {},
                onOpenCaptions: () {},
                onOpenEffects: () {},
                onAddEditTextLayer: ([_]) async => null,
                originalClipAspectRatio: 9 / 16,
                bodySizeNotifier: bodySizeNotifier,
                zoomMatrixNotifier: zoomMatrixNotifier,
                playTimeNotifier: playTimeNotifier,
                playheadAdvancingNotifier: playheadAdvancingNotifier,
                fromLibrary: false,
                child: const Scaffold(body: VideoEditorCanvas()),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
    }

    /// Unmounts the canvas so its player and tickers are released before the
    /// binding's pending-timer check.
    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }

    Iterable<String?> timelineSongs() =>
        timeline.state.audioTracks.map((track) => track.url);

    group('song picked in the camera', () {
      testWidgets('is on the timeline of a draft saved before its first edit', (
        tester,
      ) async {
        await openDraft(
          tester,
          clips: [clip()],
          selectedSound: _cameraSong,
          editorStateHistory: const {},
        );

        expect(timelineSongs(), [_cameraSong.url]);

        await unmount(tester);
      });

      testWidgets('is on the timeline of a draft whose edits were all undone', (
        tester,
      ) async {
        await openDraft(
          tester,
          clips: [clip()],
          selectedSound: _cameraSong,
          editorStateHistory: _history(const []),
        );

        expect(timelineSongs(), [_cameraSong.url]);

        await unmount(tester);
      });

      testWidgets('is on the timeline once in a draft with edits, and stays '
          'when they are undone', (tester) async {
        final track = _cameraSong.copyWith(
          id: 'song-1',
          endTime: const Duration(seconds: 3),
        );
        await openDraft(
          tester,
          clips: [clip()],
          selectedSound: _cameraSong,
          editorStateHistory: _history([
            {
              'audio': [track.toJson()],
            },
          ]),
        );
        expect(timeline.state.audioTracks, [track]);

        editorKey.currentState!.undoAction();
        await settle(tester);

        expect(editorKey.currentState!.canUndo, isFalse);
        expect(timelineSongs(), [_cameraSong.url]);

        await unmount(tester);
      });

      // Such a draft was edited while the editor did not show the song.
      testWidgets('is on the timeline of a draft whose edits store no sounds, '
          'and opening it saves nothing', (tester) async {
        final history = _history([
          {'markers': <int>[]},
        ]);
        await openDraft(
          tester,
          clips: [clip()],
          selectedSound: _cameraSong,
          editorStateHistory: history,
        );

        expect(timelineSongs(), [_cameraSong.url]);
        expect(
          container.read(videoEditorProvider).editorStateHistory,
          same(history),
        );

        await unmount(tester);
      });

      testWidgets('stays deleted in a draft it was deleted from', (
        tester,
      ) async {
        await openDraft(
          tester,
          clips: [clip()],
          selectedSound: _cameraSong,
          editorStateHistory: _history([
            {'audio': <Object>[]},
          ]),
        );
        // The history is open, so the empty timeline is the draft's own.
        expect(editorKey.currentState!.canUndo, isTrue);

        expect(timelineSongs(), isEmpty);

        await unmount(tester);
      });

      testWidgets('leaves the clips at the volumes they were saved with', (
        tester,
      ) async {
        await openDraft(
          tester,
          clips: [clip(volume: 0.4)],
          selectedSound: _cameraSong,
          editorStateHistory: const {},
        );
        expect(timelineSongs(), [_cameraSong.url]);

        expect(
          container.read(clipManagerProvider).clips.map((clip) => clip.volume),
          [0.4],
        );
        expect(
          container.read(videoEditorProvider).muteClipsForSelectedSound,
          isFalse,
        );

        await unmount(tester);
      });
    });

    group('song added in the editor', () {
      testWidgets('is on the timeline once, and goes when that is undone', (
        tester,
      ) async {
        final track = _cameraSong.copyWith(
          id: 'song-1',
          endTime: const Duration(seconds: 3),
        );
        await openDraft(
          tester,
          clips: [clip()],
          // Saving a draft stores the timeline's own track as its sound.
          selectedSound: track,
          editorStateHistory: _history([
            {'markers': <int>[]},
            {
              'audio': [track.toJson()],
            },
          ]),
        );
        expect(timeline.state.audioTracks, [track]);

        editorKey.currentState!.undoAction();
        await settle(tester);

        expect(editorKey.currentState!.canUndo, isTrue);
        expect(timelineSongs(), isEmpty);

        await unmount(tester);
      });
    });
  });
}
