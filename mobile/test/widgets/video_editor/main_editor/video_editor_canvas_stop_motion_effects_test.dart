// ABOUTME: Pins that a frames-only stop-motion composition moves onto the native
// ABOUTME: player, from an assembled video, so its Divine effects show.

import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart'
    show SynchronousFuture, defaultTargetPlatform;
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
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/services/video_editor/stop_motion_render_service.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_clip_preview.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show RenderCanceledException;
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

  /// Replaces the clips, as an edit in the stop-motion editor does.
  void seed(List<DivineVideoClip> clips) {
    state = ClipManagerState(clips: clips);
  }
}

void main() {
  group(VideoEditorCanvas, () {
    late Directory tempDir;
    late SharedPreferences prefs;
    late List<MethodCall> playerCalls;
    late int createdPlayers;
    late bool iosOnMac;
    late int failingCreates;
    late int disposedPlayers;
    late List<List<StopMotionClipFrame>> assembled;
    late VideoEditorEffectsCubit effectsCubit;
    late StreamController<ClipEditorState> clipEditorStates;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      tempDir = Directory.systemTemp.createTempSync('canvas_stop_motion');
      playerCalls = [];
      createdPlayers = 0;
      iosOnMac = false;
      failingCreates = 0;
      disposedPlayers = 0;
      assembled = [];
      DivineVideoPlayerController.resetIdCounterForTesting();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('divine_video_player'),
            (call) async {
              if (call.method == 'requiresExplicitPlayback') return iosOnMac;
              if (call.method == 'dispose') disposedPlayers++;
              if (call.method != 'create') return null;
              if (failingCreates > 0) {
                failingCreates--;
                throw PlatformException(code: 'CREATE_FAILED');
              }
              createdPlayers++;
              return {'textureId': 1};
            },
          );
      installMockProVideoEditorStreams();
      StopMotionRenderService.assemblePreviewOverride =
          ({required frames, required aspectRatio, required taskId}) async {
            // A file of its own per assembly, as the real one writes, so
            // deleting a superseded video cannot remove the new one.
            final file = File(
              '${tempDir.path}/stand_in_${assembled.length}.mp4',
            )..writeAsBytesSync(const [0]);
            assembled.add(frames);
            return file.path;
          };
    });

    tearDown(() {
      StopMotionRenderService.assemblePreviewOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('divine_video_player'),
            null,
          );
      tempDir.deleteSync(recursive: true);
    });

    /// Mounts the canvas over one frames-only stop-motion clip.
    Future<void> pumpCanvas(WidgetTester tester) async {
      // The first player, and the one a change to the stills brings back.
      for (final playerId in [0, 1]) {
        installMockDivineVideoPlayer(
          playerId: playerId,
          onMethodCall: (call) async {
            playerCalls.add(call);
            return null;
          },
        );
      }
      final frames = [
        for (var i = 0; i < 2; i++)
          StopMotionClipFrame(
            path: (File(
              '${tempDir.path}/still$i.jpg',
            )..writeAsBytesSync(const [0])).path,
            duration: const Duration(milliseconds: 100),
          ),
      ];
      final clip = DivineVideoClip(
        id: 'stills',
        duration: const Duration(milliseconds: 200),
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 3 / 4,
        stopMotionFrames: frames,
      );
      final mainBloc = VideoEditorMainBloc();
      effectsCubit = VideoEditorEffectsCubit();
      final tuneBloc = VideoEditorTuneBloc();
      final clipBloc = _MockClipEditorBloc();
      final overlayBloc = _MockTimelineOverlayBloc();
      clipEditorStates = StreamController<ClipEditorState>.broadcast();
      whenListen(
        clipBloc,
        clipEditorStates.stream,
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
        await clipEditorStates.close();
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
                originalClipAspectRatio: 3 / 4,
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
      await tester.pump();
    }

    /// Unmounts the canvas so its player and tickers are released before the
    /// binding's pending-timer check.
    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }

    /// Lets the assembly land and the native player load or go, across
    /// several awaited channel calls. A cancelled stream subscription resumes
    /// its awaiter on the real event loop, which only [WidgetTester.runAsync]
    /// lets run.
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() async {});
        await tester.pump();
      }
    }

    Future<Object> cacheThumbnail(WidgetTester tester) async {
      final key = Object();
      final image = await tester.runAsync(
        () => createTestImage(width: 4, height: 4),
      );
      imageCache.putIfAbsent(
        key,
        () => OneFrameImageStreamCompleter(
          SynchronousFuture(ImageInfo(image: image!)),
        ),
      );
      expect(imageCache.statusForKey(key).keepAlive, isTrue);
      addTearDown(() => imageCache.evict(key));
      return key;
    }

    testWidgets('releases idle images when the preview opens', (tester) async {
      final feedImage = await cacheThumbnail(tester);
      await pumpCanvas(tester);
      expect(imageCache.statusForKey(feedImage).untracked, isTrue);
      await unmount(tester);
    });

    testWidgets('drops idle thumbnails while decoders are releasing', (
      tester,
    ) async {
      final thumbnail = await cacheThumbnail(tester);
      final preview = Completer<void>();
      final release = VideoEditorCanvas.releaseDecodersForExport([
        () => preview.future,
      ]);
      final status = imageCache.statusForKey(thumbnail);
      preview.complete();
      await release;
      expect(status.untracked, isTrue);
      await tester.pump();
    });

    group('stop-motion interruptions', () {
      for (final (playing, hosted) in const [
        (false, false),
        (true, false),
        (true, true),
      ]) {
        testWidgets(
          'resumes only a playing phone preview '
          '(playing: $playing, iOS on Mac: $hosted)',
          (tester) async {
            iosOnMac = hosted;
            addTearDown(
              () => tester.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.resumed,
              ),
            );
            await pumpCanvas(tester);
            await settle(tester);
            final bloc = tester
                .element(find.byType(VideoEditorCanvas))
                .read<VideoEditorMainBloc>();
            if (playing) {
              bloc.add(const VideoEditorPlaybackToggleRequested());
              await tester.pump();
            }
            expect(bloc.state.isPlaying, playing);
            tester.binding
              ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
              ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
            await tester.pump();
            expect(bloc.state.isPlaying, isFalse);
            tester.binding
              ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
              ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
            await tester.pump();
            expect(
              bloc.state.isPlaying,
              playing &&
                  !hosted &&
                  defaultTargetPlatform != TargetPlatform.macOS,
            );
            await unmount(tester);
          },
          variant: hosted
              ? const TargetPlatformVariant({TargetPlatform.iOS})
              : const TargetPlatformVariant({
                  TargetPlatform.iOS,
                  TargetPlatform.android,
                  TargetPlatform.macOS,
                }),
        );
      }
    });

    testWidgets('resumes a stop-motion preview from where a seek just put '
        'it', (tester) async {
      await pumpCanvas(tester);
      await settle(tester);
      final bloc = tester
          .element(find.byType(VideoEditorCanvas))
          .read<VideoEditorMainBloc>();
      bloc.add(const VideoEditorExternalPauseRequested(isPaused: true));
      await tester.pump();
      expect(bloc.state.currentPosition, Duration.zero);

      bloc
        ..add(const VideoEditorSeekRequested(Duration(milliseconds: 100)))
        ..add(const VideoEditorExternalPauseRequested(isPaused: false));
      await tester.pump();

      expect(bloc.state.isPlaying, isTrue);
      expect(
        bloc.state.currentPosition,
        greaterThanOrEqualTo(const Duration(milliseconds: 100)),
      );
      await unmount(tester);
    });

    group('stop-motion effects', () {
      testWidgets('plays the stills on the stop-motion player without a '
          'Divine effect', (tester) async {
        await pumpCanvas(tester);
        await settle(tester);

        expect(createdPlayers, 0);
        expect(assembled, isEmpty);

        await unmount(tester);
      });

      testWidgets('moves onto the native player with the picked Divine effect '
          'once the stills are assembled', (tester) async {
        await pumpCanvas(tester);
        effectsCubit
          ..startEditing()
          ..selectType(EditorEffectType.deepFried);
        await settle(tester);

        expect(assembled, hasLength(1));
        expect(assembled.single, hasLength(2));
        expect(createdPlayers, 1);
        final setClips = playerCalls.lastWhere(
          (call) => call.method == 'setClips',
        );
        final clips = (setClips.arguments as Map)['clips'] as List;
        expect(clips, hasLength(1));
        expect((clips.single as Map)['uri'], '${tempDir.path}/stand_in_0.mp4');
        final setFrameEffects = playerCalls.lastWhere(
          (call) => call.method == 'setFrameEffects',
        );
        final effects = (setFrameEffects.arguments as Map)['effects'] as List;
        expect(
          effects.map((effect) => (effect as Map)['id']),
          contains(deepFriedVideoEffectId),
        );
        expect(tester.takeException(), isNull);

        await unmount(tester);
      });

      testWidgets('returns to the stills when they change, and comes back '
          'with a video of the new ones', (tester) async {
        await pumpCanvas(tester);
        effectsCubit
          ..startEditing()
          ..selectType(EditorEffectType.deepFried);
        await settle(tester);
        expect(createdPlayers, 1);

        final clipManager = ProviderScope.containerOf(
          tester.element(find.byType(VideoEditorCanvas)),
        ).read(clipManagerProvider.notifier) as _SeededClipManagerNotifier;
        final clip = clipManager.state.clips.single;
        final frames = clip.stopMotionFrames!;
        clipManager.seed([
          clip.copyWith(
            duration: const Duration(milliseconds: 100),
            stopMotionFrames: [frames.first],
          ),
        ]);
        await settle(tester);

        expect(disposedPlayers, 1);
        expect(assembled, hasLength(2));
        expect(assembled.last, [frames.first]);
        expect(createdPlayers, 2);
        expect(tester.takeException(), isNull);

        await unmount(tester);
      });

      testWidgets('returns to the stills at once when the clip editor changes '
          'them, before the clip manager follows', (tester) async {
        await pumpCanvas(tester);
        effectsCubit
          ..startEditing()
          ..selectType(EditorEffectType.deepFried);
        await settle(tester);
        expect(createdPlayers, 1);
        final loadsBefore = playerCalls
            .where((call) => call.method == 'setClips')
            .length;

        // A still edit lands in the ClipEditorBloc first; the clip manager
        // only follows with the editor history.
        final clipManager = ProviderScope.containerOf(
          tester.element(find.byType(VideoEditorCanvas)),
        ).read(clipManagerProvider.notifier) as _SeededClipManagerNotifier;
        final clip = clipManager.state.clips.single;
        final frames = clip.stopMotionFrames!;
        final transformed = File('${tempDir.path}/still0_cropped.jpg')
          ..writeAsBytesSync(const [0]);
        final edited = clip.copyWith(
          stopMotionFrames: [
            frames.first.copyWith(path: transformed.path),
            frames.last,
          ],
        );
        clipEditorStates.add(ClipEditorState(clips: [edited]));
        await settle(tester);

        expect(tester.takeException(), isNull);
        expect(
          playerCalls.where((call) => call.method == 'setClips').length,
          loadsBefore,
          reason: 'the native player has no video of the edited stills',
        );
        expect(disposedPlayers, 1);

        // The clip manager follows: the edited stills are assembled and the
        // effect comes back on a new player.
        clipManager.seed([edited]);
        await settle(tester);

        expect(assembled.last.first.path, transformed.path);
        expect(createdPlayers, 2);
        expect(tester.takeException(), isNull);

        await unmount(tester);
      });

      testWidgets('keeps playing the video of the stills an undo brings back '
          'while the edited ones are still assembling', (tester) async {
        final blocked = Completer<void>();
        StopMotionRenderService.assemblePreviewOverride =
            ({required frames, required aspectRatio, required taskId}) async {
              final index = assembled.length;
              assembled.add(frames);
              if (index == 1) await blocked.future;
              return (File(
                '${tempDir.path}/stand_in_$index.mp4',
              )..writeAsBytesSync(const [0])).path;
            };
        await pumpCanvas(tester);
        effectsCubit
          ..startEditing()
          ..selectType(EditorEffectType.deepFried);
        await settle(tester);
        expect(createdPlayers, 1);

        final clipManager = ProviderScope.containerOf(
          tester.element(find.byType(VideoEditorCanvas)),
        ).read(clipManagerProvider.notifier) as _SeededClipManagerNotifier;
        final original = clipManager.state.clips.single;
        clipManager.seed([
          original.copyWith(
            duration: const Duration(milliseconds: 100),
            stopMotionFrames: [original.stopMotionFrames!.first],
          ),
        ]);
        await settle(tester);
        expect(assembled, hasLength(2));

        // Undo before the edited stills are assembled.
        clipManager.seed([original]);
        await settle(tester);
        blocked.complete();
        await settle(tester);

        final playing = File('${tempDir.path}/stand_in_0.mp4');
        final setClips = playerCalls.lastWhere(
          (call) => call.method == 'setClips',
        );
        final clips = (setClips.arguments as Map)['clips'] as List;
        expect((clips.single as Map)['uri'], playing.path);
        expect(playing.existsSync(), isTrue);
        expect(tester.takeException(), isNull);

        await unmount(tester);
      });

      testWidgets('goes back to the stills when the native player cannot be '
          'created, and tries again with the next effect', (tester) async {
        failingCreates = 1;
        await pumpCanvas(tester);
        effectsCubit
          ..startEditing()
          ..selectType(EditorEffectType.deepFried);
        await settle(tester);
        expect(createdPlayers, 0);

        effectsCubit.selectType(EditorEffectType.echo);
        await settle(tester);

        expect(createdPlayers, 1);
        expect(tester.takeException(), isNull);

        await unmount(tester);
      });

      for (final interruption in [
        AppLifecycleState.inactive,
        AppLifecycleState.detached,
      ]) {
        testWidgets('keeps playing the stills over an interruption '
            '(${interruption.name}) when the native player could not be '
            'created', (tester) async {
          failingCreates = 1;
          addTearDown(
            () => tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.resumed,
            ),
          );
          await pumpCanvas(tester);
          effectsCubit
            ..startEditing()
            ..selectType(EditorEffectType.deepFried);
          await settle(tester);
          final bloc =
              tester
                  .element(find.byType(VideoEditorCanvas))
                  .read<VideoEditorMainBloc>()
                ..add(const VideoEditorPlaybackToggleRequested());
          await tester.pump();
          expect(bloc.state.isPlaying, isTrue);

          tester.binding.handleAppLifecycleStateChanged(interruption);
          await tester.pump();
          expect(bloc.state.isPlaying, isFalse);
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await settle(tester);

          expect(createdPlayers, 0);
          expect(bloc.state.isPlaying, isTrue);

          await unmount(tester);
        });
      }

      testWidgets('drops the videos of edited stills an opened editor asked '
          'for without an effect', (tester) async {
        final results = <Completer<String?>>[];
        StopMotionRenderService.assemblePreviewOverride =
            ({required frames, required aspectRatio, required taskId}) {
              final result = Completer<String?>();
              results.add(result);
              return result.future;
            };
        await pumpCanvas(tester);
        final clipManager = ProviderScope.containerOf(
          tester.element(find.byType(VideoEditorCanvas)),
        ).read(clipManagerProvider.notifier) as _SeededClipManagerNotifier;
        final clip = clipManager.state.clips.single;
        clipManager.seed([clip, clip.copyWith(id: 'second')]);
        await tester.pump();
        final bloc =
            tester
                .element(find.byType(VideoEditorCanvas))
                .read<VideoEditorMainBloc>()
              ..add(const VideoEditorMainOpenSubEditor(SubEditorType.effects));
        await settle(tester);
        expect(results, hasLength(1));
        bloc.add(const VideoEditorMainSubEditorClosed());
        await settle(tester);

        clipManager.seed([
          clip,
          clip.copyWith(
            id: 'second',
            stopMotionFrames: [clip.stopMotionFrames!.first],
          ),
        ]);
        await settle(tester);
        results.single.complete(null);
        await settle(tester);

        expect(results, hasLength(1));

        await unmount(tester);
      });

      testWidgets('stops waiting once every video is in and one failed', (
        tester,
      ) async {
        final results = <Completer<String?>>[];
        StopMotionRenderService.assemblePreviewOverride =
            ({required frames, required aspectRatio, required taskId}) {
              final result = Completer<String?>();
              results.add(result);
              return result.future;
            };
        await pumpCanvas(tester);
        // The editor shows its preview, spinner included, once it has encoded
        // its background on the real event loop.
        await tester.runAsync(pumpEventQueue);
        await tester.pump();
        expect(find.byType(VideoEditorClipPreview), findsOneWidget);
        final clipManager = ProviderScope.containerOf(
          tester.element(find.byType(VideoEditorCanvas)),
        ).read(clipManagerProvider.notifier) as _SeededClipManagerNotifier;
        final clip = clipManager.state.clips.single;
        clipManager.seed([
          clip,
          clip.copyWith(id: 'second'),
          clip.copyWith(id: 'third'),
        ]);
        await tester.pump();
        effectsCubit
          ..startEditing()
          ..selectType(EditorEffectType.deepFried);
        await settle(tester);
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);

        results[0].complete(null);
        await settle(tester);
        for (final index in [1, 2]) {
          final file = File('${tempDir.path}/stand_in_$index.mp4')
            ..writeAsBytesSync(const [0]);
          results[index].complete(file.path);
          await settle(tester);
          expect(find.byType(BrandedLoadingIndicator), findsNothing);
        }

        expect(results, hasLength(3));
        expect(createdPlayers, 0);

        await unmount(tester);
      });

      testWidgets('assembles nothing once the app is detached, and starts '
          'over when it comes back', (tester) async {
        final results = <Completer<String?>>[];
        StopMotionRenderService.assemblePreviewOverride =
            ({required frames, required aspectRatio, required taskId}) {
              final result = Completer<String?>();
              results.add(result);
              return result.future;
            };
        await pumpCanvas(tester);
        final clipManager = ProviderScope.containerOf(
          tester.element(find.byType(VideoEditorCanvas)),
        ).read(clipManagerProvider.notifier) as _SeededClipManagerNotifier;
        final clip = clipManager.state.clips.single;
        clipManager.seed([clip, clip.copyWith(id: 'second')]);
        await tester.pump();
        effectsCubit
          ..startEditing()
          ..selectType(EditorEffectType.deepFried);
        await settle(tester);
        expect(results, hasLength(1));

        addTearDown(
          () => tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          ),
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.detached,
        );
        // Beats found late change the effects like this too.
        effectsCubit.selectType(EditorEffectType.echo);
        await tester.pump();
        results.single.completeError(const RenderCanceledException());
        await settle(tester);
        // The queue waits this long for a native cancel that never returns.
        await tester.pump(VideoEditorConstants.decoderReleaseTimeout);
        await settle(tester);
        expect(results, hasLength(1));

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await settle(tester);
        expect(results, hasLength(2));

        results.last.completeError(const RenderCanceledException());
        await settle(tester);
        await unmount(tester);
      });

      testWidgets('deletes the assembled video when the editor closes', (
        tester,
      ) async {
        await pumpCanvas(tester);
        effectsCubit
          ..startEditing()
          ..selectType(EditorEffectType.deepFried);
        await settle(tester);
        final standIn = File('${tempDir.path}/stand_in_0.mp4');
        expect(standIn.existsSync(), isTrue);

        await unmount(tester);
        await tester.runAsync(pumpEventQueue);

        expect(standIn.existsSync(), isFalse);
      });
    });
  });
}
