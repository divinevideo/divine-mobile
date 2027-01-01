// ABOUTME: Pins that the canvas closes its player for a render a screen over
// ABOUTME: the editor runs, and opens it with the clip that render made

import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model show AspectRatio;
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
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/widgets/video_editor/main_editor/editor_preview_decoders.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/divine_video_player_channel.dart';
import '../../../helpers/fake_effect_catalog.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/video_editor/loop_repair.dart';
import '../../../helpers/video_editor/pro_video_editor_streams.dart';

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

class _MockTimelineOverlayBloc
    extends MockBloc<TimelineOverlayEvent, TimelineOverlayState>
    implements TimelineOverlayBloc {}

/// Seeds the editor with [clips] instead of the recorder's session.
class _SeededClipManagerNotifier extends ClipManagerNotifier {
  _SeededClipManagerNotifier(this._clips);

  final List<DivineVideoClip> _clips;

  @override
  ClipManagerState build() => ClipManagerState(clips: _clips);
}

void main() {
  group(EditorPreviewDecoders, () {
    late Directory tempDir;
    late SharedPreferences prefs;
    late VideoEditorMainBloc mainBloc;
    late StreamController<ClipEditorState> edits;
    late EditorPreviewDecoders decoders;
    late ValueNotifier<bool> previewReleased;

    /// The ids of the players that are open.
    late Set<int> openPlayers;

    /// Every `setClips`, whichever player it went to.
    late List<Map<Object?, Object?>> loads;

    /// Holds back the platform's answer to closing a player. Set from a test
    /// body: a future made in `setUp` never completes on a test's own clock.
    Completer<void>? closing;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      tempDir = Directory.systemTemp.createTempSync('canvas_decoders');
      edits = StreamController<ClipEditorState>.broadcast();
      decoders = EditorPreviewDecoders();
      previewReleased = ValueNotifier(false);
      openPlayers = {};
      loads = [];
      closing = null;
      DivineVideoPlayerController.resetIdCounterForTesting();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('divine_video_player'),
            (call) async {
              final id = switch (call.arguments) {
                {'id': final int id} => id,
                _ => null,
              };
              if (call.method == 'create') {
                openPlayers.add(id!);
                return {'textureId': 1};
              }
              if (call.method == 'dispose') {
                await closing?.future;
                openPlayers.remove(id);
              }
              return null;
            },
          );
      installMockProVideoEditorStreams();
    });

    tearDown(() async {
      await edits.close();
      previewReleased.dispose();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('divine_video_player'),
            null,
          );
      tempDir.deleteSync(recursive: true);
    });

    DivineVideoClip clipNamed(String id) => DivineVideoClip(
      id: id,
      video: EditorVideo.file(
        File('${tempDir.path}/$id.mp4')..writeAsBytesSync(const [0]),
      ),
      duration: const Duration(seconds: 3),
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
    );

    List<String> loadedFiles() => [
      for (final clip in loads.last['clips']! as List<Object?>)
        ((clip! as Map<Object?, Object?>)['uri']! as String).split('/').last,
    ];

    Future<void> settle(WidgetTester tester) async {
      // A player opens and closes across several awaited channel calls, and a
      // cancelled stream subscription resumes only on the real event loop.
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() async {});
        await tester.pump();
      }
    }

    /// Mounts the canvas over [clip] and lets its player come up.
    Future<void> pumpCanvas(WidgetTester tester, DivineVideoClip clip) async {
      for (var id = 0; id < 3; id++) {
        installMockDivineVideoPlayer(
          playerId: id,
          onMethodCall: (call) async {
            if (call.method == 'setClips') {
              loads.add(call.arguments as Map<Object?, Object?>);
            }
            return null;
          },
        );
      }
      mainBloc = VideoEditorMainBloc();
      final effectsCubit = VideoEditorEffectsCubit();
      final tuneBloc = VideoEditorTuneBloc();
      final clipBloc = _MockClipEditorBloc();
      final overlayBloc = _MockTimelineOverlayBloc();
      whenListen(
        clipBloc,
        edits.stream,
        initialState: ClipEditorState(clips: [clip]),
      );
      whenListen(
        overlayBloc,
        const Stream<TimelineOverlayState>.empty(),
        initialState: const TimelineOverlayState(),
      );
      final bodySizeNotifier = ValueNotifier(const Size(360, 640));
      final zoomMatrixNotifier = ValueNotifier(Matrix4.identity());
      final playTimeNotifier = ValueNotifier(Duration.zero);
      final playheadAdvancingNotifier = ValueNotifier<bool>(false);
      addTearDown(() async {
        await mainBloc.close();
        await effectsCubit.close();
        await tuneBloc.close();
        bodySizeNotifier.dispose();
        zoomMatrixNotifier.dispose();
        playTimeNotifier.dispose();
        playheadAdvancingNotifier.dispose();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...getStandardTestOverrides(mockSharedPreferences: prefs),
            clipManagerProvider.overrideWith(
              () => _SeededClipManagerNotifier([clip]),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
                BlocProvider<ClipEditorBloc>.value(value: clipBloc),
                BlocProvider<TimelineOverlayBloc>.value(value: overlayBloc),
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
                editorKey: GlobalKey(),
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
                previewReleasedNotifier: previewReleased,
                previewDecoders: decoders,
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
      await settle(tester);
    }

    group('release', () {
      testWidgets('completes once the preview player is closed', (
        tester,
      ) async {
        await pumpCanvas(tester, clipNamed('clip'));
        expect(openPlayers, hasLength(1));

        closing = Completer<void>();
        var released = false;
        unawaited(decoders.release().then((_) => released = true));
        await settle(tester);
        expect(released, isFalse);

        closing!.complete();
        await settle(tester);

        expect(released, isTrue);
        expect(openPlayers, isEmpty);
        // The detached clips let go of theirs on this.
        expect(previewReleased.value, isTrue);

        await unmount(tester);
      });

      testWidgets('keeps the preview closed through edits under the screen', (
        tester,
      ) async {
        final clip = clipNamed('clip');
        await pumpCanvas(tester, clip);
        unawaited(decoders.release());
        await settle(tester);
        loads.clear();

        // A take recorded for a cell passes through the editor's clips.
        edits.add(ClipEditorState(clips: [clip, clipNamed('take')]));
        await settle(tester);

        expect(openPlayers, isEmpty);
        expect(loads, isEmpty);

        await unmount(tester);
      });

      test('has nothing to do without a canvas', () {
        expect(decoders.release(), completes);
        expect(decoders.reopen(), completes);
      });
    });

    group('reopen', () {
      testWidgets('opens the preview at the playhead with the clip that was '
          'added meanwhile', (tester) async {
        final clip = clipNamed('clip');
        await pumpCanvas(tester, clip);
        mainBloc.add(
          const VideoEditorPositionChanged(Duration(milliseconds: 1200)),
        );
        await settle(tester);
        unawaited(decoders.release());
        await settle(tester);
        edits.add(ClipEditorState(clips: [clip, clipNamed('layout')]));
        await settle(tester);

        unawaited(decoders.reopen());
        await settle(tester);

        expect(openPlayers, hasLength(1));
        expect(previewReleased.value, isFalse);
        expect(loadedFiles(), ['clip.mp4', 'layout.mp4']);
        expect(loads.last['startPositionMs'], 1200);
        expect(mainBloc.state.isPlayerReady, isTrue);

        await unmount(tester);
      });

      testWidgets('leaves a preview alone that was never closed', (
        tester,
      ) async {
        await pumpCanvas(tester, clipNamed('clip'));
        final player = Set.of(openPlayers);
        loads.clear();

        unawaited(decoders.reopen());
        await settle(tester);

        expect(player, hasLength(1));
        expect(openPlayers, player);
        expect(loads, isEmpty);

        await unmount(tester);
      });

      testWidgets('can be followed by another release', (tester) async {
        await pumpCanvas(tester, clipNamed('clip'));
        for (var i = 0; i < 2; i++) {
          unawaited(decoders.release());
          await settle(tester);
          expect(openPlayers, isEmpty);

          unawaited(decoders.reopen());
          await settle(tester);
          expect(openPlayers, hasLength(1));
        }

        await unmount(tester);
      });
    });
  });
}
