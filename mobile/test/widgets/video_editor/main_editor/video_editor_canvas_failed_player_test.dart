// ABOUTME: Pins that Play brings a failed preview player back: it loads the
// ABOUTME: clips again where the playhead stands, then plays (#12709). Also
// ABOUTME: pins what the preview shows until a player exists.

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
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_clip_preview.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_thumbnail.dart';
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

/// One mocked native player: what it was asked to do, and what it reports.
class _NativePlayer extends MockStreamHandler {
  final calls = <MethodCall>[];

  /// Answers `setClips`; a thrown error is a load that failed.
  Future<void> Function() load = () async {};

  /// Answers `removeAllAudioTracks`, letting tests pause `_syncAudioTracks`.
  Future<void> Function() clearAudioTracks = () async {};
  MockStreamHandlerEventSink? _sink;

  Iterable<String> get methods => calls.map((call) => call.method);

  Future<Object?> onMethodCall(MethodCall call) async {
    calls.add(call);
    if (call.method == 'setClips') await load();
    if (call.method == 'removeAllAudioTracks') await clearAudioTracks();
    return null;
  }

  @override
  void onListen(Object? arguments, MockStreamHandlerEventSink events) {
    _sink = events;
  }

  @override
  void onCancel(Object? arguments) {
    _sink = null;
  }

  /// The arguments of the latest `setClips`.
  Map<Object?, Object?> get loaded =>
      calls.lastWhere((call) => call.method == 'setClips').arguments
          as Map<Object?, Object?>;

  Object? get loadedVolume =>
      ((loaded['clips']! as List<Object?>).single!
          as Map<Object?, Object?>)['volume'];

  void report(String status, {int positionMs = 0}) {
    _sink!.success(<Object?, Object?>{
      'status': status,
      'positionMs': positionMs,
      'durationMs': 3000,
      'bufferedPositionMs': 3000,
      'clipCount': 1,
      'isLooping': true,
      'isFirstFrameRendered': true,
      'videoWidth': 1080,
      'videoHeight': 1920,
      if (status == 'error') 'errorMessage': 'Source error',
    });
  }
}

Future<void> _failToLoad() async =>
    throw PlatformException(code: 'PLAYER_ERROR');

void main() {
  group(VideoEditorCanvas, () {
    late Directory tempDir;
    late SharedPreferences prefs;
    late VideoEditorMainBloc mainBloc;
    late DivineVideoClip clip;

    /// Edits to the clip, as the clip editor reports them.
    late StreamController<ClipEditorState> edits;

    /// Whether the platform fails to create the first player.
    late bool failsToCreate;

    /// Holds back the platform's answer to creating a player. Set from a test
    /// body: a future made in `setUp` never completes on a test's own clock.
    Completer<void>? creation;

    /// The players the canvas may build, in the order it builds them.
    late List<_NativePlayer> players;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      tempDir = Directory.systemTemp.createTempSync('canvas_failed_player');
      players = [_NativePlayer(), _NativePlayer()];
      edits = StreamController<ClipEditorState>.broadcast();
      failsToCreate = false;
      creation = null;
      DivineVideoPlayerController.resetIdCounterForTesting();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('divine_video_player'),
            (call) async {
              if (call.method != 'create') return null;
              await creation?.future;
              if (failsToCreate) throw PlatformException(code: 'CREATE');
              return {'textureId': 1};
            },
          );
      installMockProVideoEditorStreams();
    });

    tearDown(() async {
      await edits.close();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('divine_video_player'),
            null,
          );
      tempDir.deleteSync(recursive: true);
    });

    Future<void> settle(WidgetTester tester) async {
      // A player loads its clips across several awaited channel calls.
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }
    }

    /// Mounts the canvas over one video clip and lets its player come up.
    Future<void> pumpCanvas(WidgetTester tester) async {
      for (final (id, player) in players.indexed) {
        installMockDivineVideoPlayer(
          playerId: id,
          onMethodCall: player.onMethodCall,
          streamHandler: player,
        );
      }
      clip = DivineVideoClip(
        id: 'clip',
        video: EditorVideo.file(
          File('${tempDir.path}/clip.mp4')..writeAsBytesSync(const [0]),
        ),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );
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
                fromLibrary: false,
                child: const Scaffold(body: VideoEditorCanvas()),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
    }

    Future<void> tapPlay(WidgetTester tester) async {
      mainBloc.add(const VideoEditorPlaybackToggleRequested());
      await settle(tester);
    }

    /// Unmounts the canvas so its player and tickers are released before the
    /// binding's pending-timer check.
    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }

    /// Forgets what the first player was asked so far, so a test sees only
    /// what the tap on Play made of it.
    Future<void> breakPlayer(WidgetTester tester, {int positionMs = 0}) async {
      players[0].report('paused', positionMs: positionMs);
      await settle(tester);
      players[0].report('error', positionMs: positionMs);
      await settle(tester);
      players[0].calls.clear();
    }

    // Without a texture yet, DivineVideoPlayer falls back to a platform view:
    // an empty black one that flashed whenever the editor opened.
    group('a player without its texture yet', () {
      /// The editor shows its preview once it has encoded its background, which
      /// happens on the real event loop.
      Future<void> showPreview(WidgetTester tester) async {
        await tester.runAsync(pumpEventQueue);
        await tester.pump();
        expect(find.byType(VideoEditorClipPreview), findsOneWidget);
      }

      testWidgets('leaves the preview on its picture until it is created', (
        tester,
      ) async {
        creation = Completer<void>();
        await pumpCanvas(tester);
        await showPreview(tester);

        expect(find.byType(VideoEditorThumbnail), findsWidgets);
        expect(find.byType(PlatformViewLink), findsNothing);

        creation!.complete();
        await settle(tester);
        expect(find.byType(Texture), findsOneWidget);

        await unmount(tester);
      });

      testWidgets('leaves the preview on its picture when creating it fails', (
        tester,
      ) async {
        failsToCreate = true;
        await pumpCanvas(tester);
        await showPreview(tester);

        expect(find.byType(VideoEditorThumbnail), findsWidgets);
        expect(find.byType(PlatformViewLink), findsNothing);

        await unmount(tester);
      });
    });

    group('Play on a failed player', () {
      testWidgets('reloads the clips at the playhead and plays', (
        tester,
      ) async {
        await pumpCanvas(tester);
        await breakPlayer(tester, positionMs: 1200);

        await tapPlay(tester);

        expect(players[0].methods, containsAllInOrder(['setClips', 'play']));
        expect(players[0].loaded['startPositionMs'], 1200);

        await unmount(tester);
      });

      // A second player would leave the preview without a texture until it is
      // created, and an edit made meanwhile without a player to go to.
      testWidgets('keeps the player', (tester) async {
        await pumpCanvas(tester);
        await breakPlayer(tester);

        await tapPlay(tester);

        expect(players[0].methods, contains('play'));
        expect(players[1].calls, isEmpty);

        await unmount(tester);
      });

      testWidgets('starts where the failed player was scrubbed to', (
        tester,
      ) async {
        await pumpCanvas(tester);
        await breakPlayer(tester, positionMs: 1200);
        mainBloc.add(const VideoEditorSeekRequested(Duration(seconds: 2)));
        await settle(tester);

        await tapPlay(tester);

        expect(players[0].loaded['startPositionMs'], 2000);
        expect(players[0].methods, contains('play'));

        await unmount(tester);
      });

      testWidgets('plays an edit made while the clips load', (tester) async {
        await pumpCanvas(tester);
        await breakPlayer(tester);
        final reload = Completer<void>();
        players[0].load = () => reload.future;
        await tapPlay(tester);
        expect(players[0].loadedVolume, 1);

        final edited = Completer<void>();
        players[0].load = () => edited.future;
        edits.add(ClipEditorState(clips: [clip.copyWith(volume: 0.5)]));
        await settle(tester);
        reload.complete();
        await settle(tester);
        expect(players[0].loadedVolume, 0.5);
        expect(players[0].methods, isNot(contains('play')));

        edited.complete();
        await settle(tester);
        expect(players[0].methods.last, 'play');

        await unmount(tester);
      });

      testWidgets('finishes the setup its failed first load cut short', (
        tester,
      ) async {
        players[0].load = _failToLoad;
        await pumpCanvas(tester);
        expect(mainBloc.state.hasPlayerLoadFailed, isTrue);
        expect(players[0].methods, isNot(contains('setLooping')));
        players[0].load = () async {};

        await tapPlay(tester);
        expect(mainBloc.state.isPlayerReady, isTrue);
        expect(mainBloc.state.hasPlayerLoadFailed, isFalse);
        expect(players[0].methods, containsAll(['setLooping', 'play']));

        players[0].report('playing', positionMs: 100);
        await settle(tester);
        expect(mainBloc.state.isPlaying, isTrue);

        await unmount(tester);
      });

      testWidgets(
        'finishes setup only for the winning edit after a failed first load',
        (tester) async {
          players[0].load = _failToLoad;
          await pumpCanvas(tester);
          expect(mainBloc.state.hasPlayerLoadFailed, isTrue);
          expect(players[0].methods, isNot(contains('setLooping')));
          players[0].calls.clear();

          final reload = Completer<void>();
          players[0].load = () => reload.future;
          await tapPlay(tester);
          expect(players[0].loadedVolume, 1);

          final edited = Completer<void>();
          players[0].load = () => edited.future;
          edits.add(ClipEditorState(clips: [clip.copyWith(volume: 0.5)]));
          await settle(tester);

          // Native resolves a superseded setClips as success; it must not run
          // setup for the stale clip or start playback early.
          reload.complete();
          await settle(tester);
          expect(players[0].loadedVolume, 0.5);
          expect(mainBloc.state.isPlayerReady, isFalse);
          expect(players[0].methods, isNot(contains('setLooping')));
          expect(players[0].methods, isNot(contains('play')));

          edited.complete();
          await settle(tester);
          expect(mainBloc.state.isPlayerReady, isTrue);
          expect(mainBloc.state.hasPlayerLoadFailed, isFalse);
          expect(
            players[0].methods,
            containsAllInOrder(['setClips', 'setLooping', 'play']),
          );

          players[0].report('playing', positionMs: 150);
          await settle(tester);
          expect(mainBloc.state.isPlaying, isTrue);

          await unmount(tester);
        },
      );

      testWidgets(
        'does not strand a seek arriving while failed-first-load audio syncs',
        (tester) async {
          players[0].load = _failToLoad;
          await pumpCanvas(tester);
          expect(mainBloc.state.hasPlayerLoadFailed, isTrue);
          players[0].calls.clear();

          players[0].load = () async {};
          final audioSync = Completer<void>();
          players[0].clearAudioTracks = () => audioSync.future;

          await tapPlay(tester);
          expect(mainBloc.state.isPlayerReady, isTrue);
          expect(
            players[0].methods,
            containsAllInOrder(['setLooping', 'play']),
          );

          // A seek while _syncAudioTracks is still awaiting must execute
          // immediately rather than queuing behind a guard that never drains.
          mainBloc.add(const VideoEditorSeekRequested(Duration(seconds: 2)));
          await settle(tester);
          expect(players[0].methods, contains('seekTo'));

          audioSync.complete();
          await settle(tester);

          players[0].report('paused', positionMs: 2000);
          await settle(tester);
          expect(
            mainBloc.state.currentPosition,
            const Duration(seconds: 2),
          );

          await unmount(tester);
        },
      );

      testWidgets(
        'edit recovery does not snap playhead back after audio sync finishes',
        (tester) async {
          players[0].load = _failToLoad;
          await pumpCanvas(tester);
          expect(mainBloc.state.hasPlayerLoadFailed, isTrue);
          players[0].calls.clear();

          players[0].load = () async {};
          final audioSync = Completer<void>();
          players[0].clearAudioTracks = () => audioSync.future;

          edits.add(ClipEditorState(clips: [clip.copyWith(volume: 0.5)]));
          await settle(tester);
          expect(mainBloc.state.isPlayerReady, isTrue);

          // Scrub to 2s and converge before _syncAudioTracks finishes.
          mainBloc.add(const VideoEditorSeekRequested(Duration(seconds: 2)));
          await settle(tester);
          players[0].report('paused', positionMs: 2000);
          await settle(tester);
          expect(mainBloc.state.currentPosition, const Duration(seconds: 2));

          // Finishing audio sync must not overwrite the 2s playhead back to 0s.
          audioSync.complete();
          await settle(tester);
          expect(mainBloc.state.currentPosition, const Duration(seconds: 2));

          await unmount(tester);
        },
      );

      testWidgets('can be tried again when the reload fails too', (
        tester,
      ) async {
        players[0].load = _failToLoad;
        await pumpCanvas(tester);
        players[0].calls.clear();

        await tapPlay(tester);
        expect(players[0].methods, contains('setClips'));
        expect(players[0].methods, isNot(contains('play')));
        expect(mainBloc.state.hasPlayerLoadFailed, isTrue);

        players[0].load = () async {};
        await tapPlay(tester);
        expect(players[0].methods, contains('play'));

        await unmount(tester);
      });

      testWidgets('creates the player the platform failed to create', (
        tester,
      ) async {
        failsToCreate = true;
        await pumpCanvas(tester);
        expect(players[0].calls, isEmpty);
        expect(mainBloc.state.hasPlayerLoadFailed, isTrue);
        failsToCreate = false;

        await tapPlay(tester);

        expect(players[1].methods, containsAllInOrder(['setClips', 'play']));

        await unmount(tester);
      });

      testWidgets('loads the clips once for two quick taps', (tester) async {
        await pumpCanvas(tester);
        await breakPlayer(tester);
        final reload = Completer<void>();
        players[0].load = () => reload.future;

        await tapPlay(tester);
        await tapPlay(tester);
        reload.complete();
        await settle(tester);

        expect(
          players[0].methods.where((method) => method == 'setClips'),
          hasLength(1),
        );
        expect(players[0].methods, contains('play'));

        await unmount(tester);
      });

      testWidgets('stays paused when a sheet pauses it during the reload', (
        tester,
      ) async {
        await pumpCanvas(tester);
        await breakPlayer(tester);
        final reload = Completer<void>();
        players[0].load = () => reload.future;
        await tapPlay(tester);

        mainBloc.add(const VideoEditorExternalPauseRequested(isPaused: true));
        await settle(tester);
        reload.complete();
        await settle(tester);

        expect(mainBloc.state.isPlayerReady, isTrue);
        expect(players[0].methods, contains('setClips'));
        expect(players[0].methods, isNot(contains('play')));

        await unmount(tester);
      });
    });

    testWidgets('Play on a healthy player reloads nothing', (tester) async {
      await pumpCanvas(tester);
      players[0].report('paused', positionMs: 1200);
      await settle(tester);
      players[0].calls.clear();

      await tapPlay(tester);

      expect(players[0].methods, contains('play'));
      expect(players[0].methods, isNot(contains('setClips')));

      await unmount(tester);
    });
  });
}
