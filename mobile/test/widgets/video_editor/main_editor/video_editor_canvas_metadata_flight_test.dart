// ABOUTME: Pins what leaving the editor for the post details gives them: the
// ABOUTME: picture of its video, which the editor takes back on return. A
// ABOUTME: series edited as one video goes to its save page instead.

import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
import 'package:openvine/models/series_video_edit.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/router/editor_metadata_page.dart';
import 'package:openvine/screens/video_editor/series_video_save_screen.dart';
import 'package:openvine/screens/video_metadata/video_metadata_screen.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_arrival.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight_host.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_clip_preview.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show ProImageEditor;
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
  _SeededClipManagerNotifier(this._clips, {SeriesVideoEdit? seriesVideoEdit})
    : _seriesVideoEdit = seriesVideoEdit;

  final List<DivineVideoClip> _clips;

  /// Makes the session a published series edited as one video.
  final SeriesVideoEdit? _seriesVideoEdit;

  @override
  ClipManagerState build() =>
      ClipManagerState(clips: _clips, seriesVideoEdit: _seriesVideoEdit);
}

/// One editor session's blocs and notifiers, as `VideoEditorScreen` owns them.
class _EditorSession {
  _EditorSession(List<DivineVideoClip> clips) {
    whenListen(
      clipBloc,
      const Stream<ClipEditorState>.empty(),
      initialState: ClipEditorState(clips: clips),
    );
    whenListen(
      overlayBloc,
      const Stream<TimelineOverlayState>.empty(),
      initialState: const TimelineOverlayState(),
    );
  }

  final mainBloc = VideoEditorMainBloc();
  final effectsCubit = VideoEditorEffectsCubit();
  final tuneBloc = VideoEditorTuneBloc();
  final clipBloc = _MockClipEditorBloc();
  final overlayBloc = _MockTimelineOverlayBloc();
  final bodySizeNotifier = ValueNotifier<Size>(const Size(360, 640));
  final zoomMatrixNotifier = ValueNotifier<Matrix4>(Matrix4.identity());
  final playTimeNotifier = ValueNotifier<Duration>(Duration.zero);
  final playheadAdvancingNotifier = ValueNotifier<bool>(false);

  Future<void> dispose() async {
    await mainBloc.close();
    await effectsCubit.close();
    await tuneBloc.close();
    bodySizeNotifier.dispose();
    zoomMatrixNotifier.dispose();
    playTimeNotifier.dispose();
    playheadAdvancingNotifier.dispose();
  }
}

/// An editor route's body: the blocs and the scope the screen puts above the
/// canvas.
class _EditorBody extends StatelessWidget {
  const _EditorBody(this.session);

  final _EditorSession session;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        emptyEffectCatalogProvider(),
        BlocProvider<VideoEditorMainBloc>.value(value: session.mainBloc),
        BlocProvider<ClipEditorBloc>.value(value: session.clipBloc),
        BlocProvider<TimelineOverlayBloc>.value(value: session.overlayBloc),
        BlocProvider(create: (_) => VideoEditorDrawBloc()),
        BlocProvider(create: (_) => VideoEditorFilterBloc()),
        BlocProvider<VideoEditorEffectsCubit>.value(
          value: session.effectsCubit,
        ),
        BlocProvider<VideoEditorTuneBloc>.value(value: session.tuneBloc),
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
        bodySizeNotifier: session.bodySizeNotifier,
        zoomMatrixNotifier: session.zoomMatrixNotifier,
        playTimeNotifier: session.playTimeNotifier,
        playheadAdvancingNotifier: session.playheadAdvancingNotifier,
        fromLibrary: false,
        child: const Scaffold(
          body: EditorMetadataFlightHost(
            child: Stack(
              fit: StackFit.expand,
              children: [
                EditorMetadataFlightRegion(child: VideoEditorCanvas()),
                EditorMetadataFlyingPicture(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stands in for the post details, with a cover for the video to land on.
class _Details extends StatelessWidget {
  const _Details();

  @override
  Widget build(BuildContext context) => const Center(
    child: EditorMetadataCoverTarget(child: SizedBox(width: 90, height: 160)),
  );
}

/// Stands in for the page a series edited as one video is saved on.
class _SeriesSave extends StatelessWidget {
  const _SeriesSave();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

/// Alternates real async turns with frames until [count] previews are built.
///
/// pro_image_editor builds its video body only after decoding a transparent
/// background image, which finishes on the real event loop rather than the
/// test's fake one, so the wait is bounded in real time.
Future<void> _settleUntilPreviews(
  WidgetTester tester,
  Finder previews,
  int count,
) async {
  final waited = Stopwatch()..start();
  while (previews.evaluate().length < count &&
      waited.elapsed < const Duration(seconds: 10)) {
    await tester.runAsync(pumpEventQueue);
    await tester.pump();
  }
}

void main() {
  group(VideoEditorCanvas, () {
    late Directory tempDir;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      tempDir = Directory.systemTemp.createTempSync('canvas_metadata_flight');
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

    testWidgets('hands the post details the picture of the video and shows '
        'the video again once they are closed', (tester) async {
      final clip = DivineVideoClip(
        id: 'clip',
        video: EditorVideo.file(
          File('${tempDir.path}/clip.mp4')..writeAsBytesSync(const [0]),
        ),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );
      // The editor releases its player for the export and creates another one
      // on return.
      installMockDivineVideoPlayer();
      installMockDivineVideoPlayer(playerId: 1);
      final session = _EditorSession([clip]);
      addTearDown(session.dispose);
      EditorMetadataFlight? flight;
      final router = GoRouter(
        initialLocation: '/editor',
        routes: [
          GoRoute(path: '/editor', builder: (_, _) => _EditorBody(session)),
          GoRoute(
            path: VideoMetadataScreen.path,
            pageBuilder: (_, state) => editorMetadataPage(
              state: state,
              flight: flight = state.extra! as EditorMetadataFlight,
              child: const _Details(),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...getStandardTestOverrides(mockSharedPreferences: prefs),
            clipManagerProvider.overrideWith(
              () => _SeededClipManagerNotifier([clip]),
            ),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      final previews = find.byType(VideoEditorClipPreview, skipOffstage: false);
      await _settleUntilPreviews(tester, previews, 1);
      expect(previews, findsOneWidget);
      final picture = find.descendant(
        of: find.byType(EditorMetadataFlyingPicture),
        matching: find.byType(CustomPaint),
      );

      tester
          .widget<ProImageEditor>(find.byType(ProImageEditor))
          .callbacks
          .mainEditorCallbacks!
          .onDone!();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.byType(_Details), findsOneWidget);
      expect(flight?.isSeeThrough.value, isFalse);
      expect(flight?.frame, equals(flight?.coverFrame));

      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      expect(picture, findsOneWidget);

      final waited = Stopwatch()..start();
      while (picture.evaluate().isNotEmpty &&
          waited.elapsed < const Duration(seconds: 10)) {
        await tester.runAsync(pumpEventQueue);
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(_Details), findsNothing);
      expect(picture, findsNothing);
      expect(tester.takeException(), isNull);

      // Unmounts the canvas so its player and tickers are released before the
      // binding's pending-timer check.
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('sends a published series edited as one video to its save '
        'page, never to the post details', (tester) async {
      final clip = DivineVideoClip(
        id: 'clip',
        video: EditorVideo.file(
          File('${tempDir.path}/clip.mp4')..writeAsBytesSync(const [0]),
        ),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
        importedSource: true,
      );
      installMockDivineVideoPlayer();
      installMockDivineVideoPlayer(playerId: 1);
      final session = _EditorSession([clip]);
      addTearDown(session.dispose);
      Object? saveExtra = 'not pushed';
      final router = GoRouter(
        initialLocation: '/editor',
        routes: [
          GoRoute(path: '/editor', builder: (_, _) => _EditorBody(session)),
          GoRoute(
            path: SeriesVideoSaveScreen.path,
            builder: (_, state) {
              saveExtra = state.extra;
              return const _SeriesSave();
            },
          ),
          GoRoute(
            path: VideoMetadataScreen.path,
            builder: (_, _) => const _Details(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...getStandardTestOverrides(mockSharedPreferences: prefs),
            clipManagerProvider.overrideWith(
              () => _SeededClipManagerNotifier(
                [clip],
                seriesVideoEdit: const SeriesVideoEdit(watermarkText: 'Ana'),
              ),
            ),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      final previews = find.byType(VideoEditorClipPreview, skipOffstage: false);
      await _settleUntilPreviews(tester, previews, 1);
      expect(previews, findsOneWidget);

      tester
          .widget<ProImageEditor>(find.byType(ProImageEditor))
          .callbacks
          .mainEditorCallbacks!
          .onDone!();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(find.byType(_SeriesSave), findsOneWidget);
      expect(find.byType(_Details), findsNothing);
      // The picture flies to the post details only; nothing waits for it here.
      expect(saveExtra, isNull);
      expect(tester.takeException(), isNull);

      // Unmounts the canvas, then lets the timer it started for the push run
      // out before the binding's pending-timer check.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
