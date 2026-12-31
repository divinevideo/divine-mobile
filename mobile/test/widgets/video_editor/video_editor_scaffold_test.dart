// ABOUTME: Widget tests for VideoEditorScaffold.
// ABOUTME: Verifies loading UI and editing-tools visibility rules.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:models/models.dart' hide AspectRatio;
import 'package:openvine/blocs/video_editor/animated_stickers/animated_stickers_cubit.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/effect_shortcuts/effect_shortcuts_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/filter_favorites/filter_favorites_cubit.dart';
import 'package:openvine/blocs/video_editor/last_editor_tool/last_editor_tool_cubit.dart';
import 'package:openvine/blocs/video_editor/layer_tracking/layer_tracking_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_availability/loop_availability_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/style_clipboard/style_clipboard_cubit.dart';
import 'package:openvine/blocs/video_editor/text_wrap_hint/text_wrap_hint_cubit.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/blocs/video_editor/tune_editor/video_editor_tune_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/editor_view_repository.dart';
import 'package:openvine/repositories/effect_shortcuts_repository.dart';
import 'package:openvine/repositories/filter_favorites_repository.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/branded_loading_scaffold.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight_host.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_flying_picture.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_landing.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/video_editor/captions_editor/captions_editor_layout.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_censor_tools.dart';
import 'package:openvine/widgets/video_editor/effects_editor/open_effects_editor.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/filter_editor/video_editor_filter_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_inset.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_finish_listener.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_glass.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_overlay_actions.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_remove_area.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/mask_editor/video_editor_mask_editor_view.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/strips/video_editor_timeline_clip_strip.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline.dart';
import 'package:openvine/widgets/video_editor/tune_editor/video_editor_tune_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/tune_editor/video_editor_tune_curve_panel.dart';
import 'package:openvine/widgets/video_editor/video_editor_scaffold.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    hide VideoEditorRemoveArea;
import 'package:pro_video_editor/pro_video_editor.dart'
    show ChromaKey, EditorVideo;
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/editor_metadata_flight.dart';
import '../../helpers/fake_effect_catalog.dart';
import '../../helpers/video_editor/loop_repair.dart';

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

class _MockStateManager extends Mock implements StateManager {}

class _MockLoopSuggestionCubit extends MockCubit<LoopSuggestionState>
    implements LoopSuggestionCubit {}

class _FakeLayer extends Fake implements Layer {}

DivineVideoClip _detachedClip({
  String file = 'clip-1.mp4',
  model.AspectRatio targetAspectRatio = .square,
}) => DivineVideoClip(
  id: 'clip-1',
  video: EditorVideo.file('/docs/$file'),
  duration: const Duration(seconds: 6),
  recordedAt: DateTime(2026),
  targetAspectRatio: targetAspectRatio,
  originalAspectRatio: 1,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  group(VideoEditorScaffold, () {
    late VideoEditorMainBloc mainBloc;
    late TimelineOverlayBloc overlayBloc;
    late ClipEditorBloc clipBloc;
    late VideoEditorFilterBloc filterBloc;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      mainBloc = VideoEditorMainBloc();
      overlayBloc = TimelineOverlayBloc();
      clipBloc = ClipEditorBloc(
        onFinalClipInvalidated: () {},
        saveClipToLibrary: ({required clip}) async => false,
      );
      filterBloc = VideoEditorFilterBloc();
    });

    tearDown(() async {
      await mainBloc.close();
      await overlayBloc.close();
      await clipBloc.close();
      await filterBloc.close();
    });

    // The timeline, and the Edit button on it, render once a clip exists.
    ClipEditorBloc clipBlocWithClip({
      model.AspectRatio targetAspectRatio = .square,
    }) {
      final bloc = _MockClipEditorBloc();
      final state = ClipEditorState(
        clips: [_detachedClip(targetAspectRatio: targetAspectRatio)],
      );
      when(() => bloc.state).thenReturn(state);
      whenListen(
        bloc,
        const Stream<ClipEditorState>.empty(),
        initialState: state,
      );
      return bloc;
    }

    Widget buildWidget({
      required bool isLoading,
      VideoEditorMainBloc? mainBlocOverride,
      TimelineOverlayBloc? overlayBlocOverride,
      ClipEditorBloc? clipBlocOverride,
      ProImageEditorState? editorOverride,
      VideoEditorEffectsCubit? effectsCubit,
      VideoEditorDrawBloc? drawBloc,
      VideoEditorTuneBloc? tuneBloc,
      LoopSuggestionCubit? loopSuggestionCubit,
      ValueNotifier<double>? maskPanelHeight,
      ThemeData? theme,
      bool largeScreenLayout = false,
      bool reduceMotion = false,
    }) {
      final editorKey = GlobalKey<ProImageEditorState>();
      final removeAreaKey = GlobalKey();
      final scaffold = VideoEditorScaffold(isLoading: isLoading);

      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: VideoEditorScope(
          editorKey: editorKey,
          editorOverride: editorOverride,
          removeAreaKey: removeAreaKey,
          onOpenCamera: () {},
          onAddStickers: () {},
          onOpenClipsEditor: () {},
          onAddEditTextLayer: ([layer]) async => null,
          onOpenMusicLibrary: () {},
          onOpenVoiceOver: () {},
          onOpenCaptions: () {},
          onOpenEffects: () {},
          originalClipAspectRatio: 9 / 16,
          bodySizeNotifier: ValueNotifier(const Size(400, 800)),
          zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
          playTimeNotifier: ValueNotifier(Duration.zero),
          playheadAdvancingNotifier: ValueNotifier<bool>(false),
          canvasToolPanelHeightNotifier: maskPanelHeight,
          fromLibrary: false,
          child: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => AnimatedStickersCubit()),
              BlocProvider<VideoEditorMainBloc>.value(
                value: mainBlocOverride ?? mainBloc,
              ),
              BlocProvider<TimelineOverlayBloc>.value(
                value: overlayBlocOverride ?? overlayBloc,
              ),
              BlocProvider<ClipEditorBloc>.value(
                value: clipBlocOverride ?? clipBloc,
              ),
              BlocProvider<VideoEditorFilterBloc>.value(value: filterBloc),
              BlocProvider(
                create: (_) => FilterFavoritesCubit(
                  repository: FilterFavoritesRepository(prefs),
                ),
              ),
              BlocProvider(
                create: (_) => LastEditorToolCubit(
                  repository: EditorViewRepository(prefs),
                ),
              ),
              BlocProvider<LayerTrackingCubit>(
                create: (_) => LayerTrackingCubit(),
              ),
              BlocProvider(create: (_) => StyleClipboardCubit()),
              BlocProvider(create: (_) => TextWrapHintCubit()),
              if (loopSuggestionCubit != null)
                BlocProvider<LoopSuggestionCubit>.value(
                  value: loopSuggestionCubit,
                )
              else
                BlocProvider(
                  create: (_) =>
                      LoopSuggestionCubit(repository: noMatchLoopRepository()),
                ),
              BlocProvider(
                create: (_) =>
                    LoopAvailabilityCubit(repository: noMatchLoopRepository()),
              ),
              if (drawBloc != null)
                BlocProvider<VideoEditorDrawBloc>.value(value: drawBloc),
              if (tuneBloc != null)
                BlocProvider<VideoEditorTuneBloc>.value(value: tuneBloc),
              emptyEffectCatalogProvider(),
              if (effectsCubit == null)
                BlocProvider(create: (_) => VideoEditorEffectsCubit())
              else ...[
                BlocProvider<VideoEditorEffectsCubit>.value(
                  value: effectsCubit,
                ),
                BlocProvider(
                  create: (_) => EffectShortcutsCubit(
                    repository: EffectShortcutsRepository(prefs),
                  ),
                ),
              ],
            ],
            child: MaterialApp(
              theme: theme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(disableAnimations: reduceMotion),
                  child: largeScreenLayout
                      ? AdaptiveLayoutScope(child: scaffold)
                      : scaffold,
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('shows loading scaffold when isLoading is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBlocWithClip()),
      );

      expect(find.byType(BrandedLoadingScaffold), findsOneWidget);
      expect(find.text(l10n.videoEditorAddTitle), findsOneWidget);
      // The Edit button overlays the timeline instead of taking a bar slot.
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.bottomNavigationBar, isNull);
      expect(scaffold.floatingActionButton, isNull);
      expect(
        find.bySemanticsLabel(l10n.videoEditorAddTitle),
        findsOneWidget,
      );
    });

    testWidgets('hides the dock while there are no clips', (tester) async {
      await tester.pumpWidget(buildWidget(isLoading: true));

      expect(find.byType(BrandedLoadingScaffold), findsOneWidget);
      expect(find.byType(VideoEditorMainBottomBar), findsNothing);
    });

    group('opened out of the recorder', () {
      /// The scaffold in a flight whose surroundings arrive with [arrival].
      Future<RecorderEditorFlight> pumpInFlight(
        WidgetTester tester,
        AnimationController arrival,
      ) async {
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
          RecorderEditorFlightScope(
            flight: flight,
            child: buildWidget(
              isLoading: true,
              clipBlocOverride: clipBlocWithClip(),
            ),
          ),
        );
        await tester.pump();
        return flight;
      }

      testWidgets('draws the flying picture below the dock', (tester) async {
        final arrival = AnimationController(vsync: tester);
        await pumpInFlight(tester, arrival);
        final dock = find.byType(VideoEditorMainBottomBar);
        Color? background() => tester
            .widget<Scaffold>(find.byType(Scaffold).first)
            .backgroundColor;

        // Later in the tree is drawn on top, throughout the scaffold.
        final layers = find
            .byWidgetPredicate(
              (widget) =>
                  widget is RecorderEditorFlyingPicture ||
                  widget is VideoEditorMainBottomBar,
            )
            .evaluate()
            .map((element) => element.widget.runtimeType);
        expect(layers.last, VideoEditorMainBottomBar);
        expect(layers, contains(RecorderEditorFlyingPicture));

        // The background fades in under the picture, the dock slides over it.
        expect(background()?.a, equals(0));
        expect(tester.getRect(dock).top, greaterThanOrEqualTo(600));

        arrival.value = 1;
        await tester.pump();
        expect(background()?.a, equals(1));
        expect(tester.getRect(dock).bottom, lessThanOrEqualTo(600));
      });

      testWidgets('draws it over the timeline too, but only there', (
        tester,
      ) async {
        final arrival = AnimationController(vsync: tester, value: 0.5);
        await pumpInFlight(tester, arrival);
        final overTimeline = find.descendant(
          of: find.byType(ClipRect),
          matching: find.byType(RecorderEditorFlyingPicture),
        );

        expect(find.byType(RecorderEditorFlyingPicture), findsNWidgets(2));
        expect(overTimeline, findsOneWidget);
        // Not faded along with the timeline below it.
        expect(
          find.ancestor(
            of: overTimeline,
            matching: find.descendant(
              of: find.byType(RecorderEditorFlightScope),
              matching: find.byWidgetPredicate(
                (widget) => widget is Opacity && widget.opacity < 1,
              ),
            ),
          ),
          findsNothing,
        );
      });

      testWidgets('leaves the picture to one copy once the timeline is gone', (
        tester,
      ) async {
        final arrival = AnimationController(vsync: tester);
        await pumpInFlight(tester, arrival);
        bool hasAncestor(Element copy, bool Function(Widget) test) {
          var found = false;
          copy.visitAncestorElements((ancestor) {
            found = test(ancestor.widget);
            return !found;
          });
          return found;
        }

        bool hidden(Element copy) => hasAncestor(
          copy,
          (widget) => widget is Opacity && widget.opacity == 0,
        );
        final copies = find
            .byType(RecorderEditorFlyingPicture)
            .evaluate()
            .toList();
        final overTimeline = copies
            .where((copy) => hasAncestor(copy, (widget) => widget is ClipRect))
            .toList();
        final belowTimeline = copies
            .where((copy) => !overTimeline.contains(copy))
            .toList();

        // Nothing of the timeline hides the copy below it now. Both would
        // double the picture where it fades into the clip button.
        expect(overTimeline, hasLength(1));
        expect(belowTimeline, hasLength(1));
        expect(hidden(belowTimeline.single), isFalse);
        expect(hidden(overTimeline.single), isTrue);
      });

      // The dock and the buttons at the top share one blur. Fading one of them
      // makes it the blur of the fading layer, and the dock flashes.
      testWidgets('never fades a part that shares its blur', (tester) async {
        final arrival = AnimationController(vsync: tester, value: 0.5);
        final flight = await pumpInFlight(tester, arrival);
        Iterable<double> fades() => find
            .ancestor(
              of: find.byType(VideoEditorGlass),
              matching: find.descendant(
                of: find.byType(RecorderEditorFlightScope),
                matching: find.byWidgetPredicate(
                  (widget) => widget is FadeTransition || widget is Opacity,
                ),
              ),
            )
            .evaluate()
            .map(
              (element) => switch (element.widget) {
                FadeTransition(:final opacity) => opacity.value,
                Opacity(:final opacity) => opacity,
                _ => 1,
              },
            );
        expect(find.byType(VideoEditorGlass), findsAtLeast(2));
        expect(fades(), isNotEmpty);
        expect(fades(), everyElement(equals(1)));

        flight.land();
        await tester.pump();
        await tester.pump(RecorderEditorFlight.handOverDuration ~/ 2);

        expect(fades(), everyElement(equals(1)));
      });
    });

    group('left for the post details', () {
      /// The scaffold with its video on the way along [route].
      Future<void> pumpInFlight(
        WidgetTester tester,
        AnimationController route,
      ) async {
        addTearDown(route.dispose);
        await tester.pumpWidget(
          buildWidget(isLoading: true, clipBlocOverride: clipBlocWithClip()),
        );
        await tester.pump();
        tester
            .state<EditorMetadataFlightHostState>(
              find.byType(EditorMetadataFlightHost),
            )
            .show(
              testEditorMetadataFlight(
                route: route,
                canvasFrame: const Rect.fromLTWH(300, 0, 200, 400),
              ),
            );
        await tester.pump();
      }

      testWidgets('draws the leaving video below the dock, which slides away', (
        tester,
      ) async {
        final route = AnimationController(vsync: tester);
        await pumpInFlight(tester, route);
        final dock = find.byType(VideoEditorMainBottomBar);

        final layers = find
            .byWidgetPredicate(
              (widget) =>
                  widget is EditorMetadataFlyingPicture ||
                  widget is VideoEditorMainBottomBar,
            )
            .evaluate()
            .map((element) => element.widget.runtimeType);
        expect(layers, [EditorMetadataFlyingPicture, VideoEditorMainBottomBar]);
        expect(tester.getRect(dock).bottom, lessThanOrEqualTo(600));

        route.value = 0.5;
        await tester.pump();
        expect(tester.getRect(dock).top, greaterThanOrEqualTo(600));
      });

      testWidgets('never fades a part that shares its blur', (tester) async {
        final route = AnimationController(vsync: tester);
        await pumpInFlight(tester, route);
        route.value = 0.2;
        await tester.pump();

        final fades = [
          for (final glass in find.byType(VideoEditorGlass).evaluate())
            for (final fade
                in find
                    .ancestor(
                      of: find.byElementPredicate((e) => identical(e, glass)),
                      matching: find.descendant(
                        of: find.byType(EditorMetadataFlightHost),
                        matching: find.byType(Opacity),
                      ),
                    )
                    .evaluate())
              (fade.widget as Opacity).opacity,
        ];
        expect(find.byType(VideoEditorGlass), findsAtLeast(2));
        expect(fades, everyElement(equals(1)));
      });
    });

    for (final (name, theme, ink) in [
      ('light', VineTheme.lightTheme, VineTheme.lightColors.onSurface),
      ('dark', VineTheme.theme, VineTheme.whiteText),
    ]) {
      testWidgets('the editing-tools glyph follows the palette in $name', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            clipBlocOverride: clipBlocWithClip(),
            theme: theme,
          ),
        );
        // Not pumpAndSettle: the loading scaffold animates forever. A fresh
        // tree resolves its theme on the first frame anyway.
        await tester.pump();

        final icon = tester.widget<DivineIcon>(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon && widget.icon == DivineIconName.plus,
          ),
        );

        expect(icon.color, ink);
      });
    }

    testWidgets('hides editing tools while a sub-editor is open', (
      tester,
    ) async {
      mainBloc.add(const VideoEditorMainOpenSubEditor(SubEditorType.text));

      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBlocWithClip()),
      );
      await tester.pump();

      expect(
        find.bySemanticsLabel(l10n.videoEditorAddTitle),
        findsNothing,
      );
    });

    testWidgets(
      'keeps the canvas size when a selection sends the dock away',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.padding = const FakeViewPadding(bottom: 34);
        tester.view.viewPadding = const FakeViewPadding(bottom: 34);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
        // Created inside the test, as in the voice-over test below.
        final overlayBloc = TimelineOverlayBloc();
        addTearDown(overlayBloc.close);

        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            overlayBlocOverride: overlayBloc,
            clipBlocOverride: clipBlocWithClip(),
          ),
        );
        final canvas = tester.getRect(find.byType(BrandedLoadingScaffold));
        final timelineContext = tester.element(
          find.byType(VideoEditorTimelineScaffold),
        );
        expect(find.text(l10n.videoEditorAddTitle), findsOneWidget);
        // The bars of a selection lift themselves above the inset.
        expect(MediaQuery.paddingOf(timelineContext).bottom, 34);

        overlayBloc.add(const TimelineOverlayItemSelected('overlay-1'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();

        expect(find.text(l10n.videoEditorAddTitle), findsNothing);
        expect(tester.getRect(find.byType(BrandedLoadingScaffold)), canvas);
      },
    );

    testWidgets(
      'collapses the timeline and its own controls under the voice-over '
      'recorder',
      (tester) async {
        // Created inside the test so its state stream runs in the test's own
        // zone; a bloc from setUp delivers its states on the real event loop,
        // which a pump never turns.
        final mainBloc = VideoEditorMainBloc();
        addTearDown(mainBloc.close);
        SizeTransition collapseSection() => tester.widget<SizeTransition>(
          find
              .ancestor(
                of: find.byType(VideoEditorTimelineScaffold),
                matching: find.byType(SizeTransition),
              )
              .last,
        );

        await tester.pumpWidget(
          buildWidget(isLoading: true, mainBlocOverride: mainBloc),
        );
        await tester.pump();

        expect(find.byType(VideoEditorMainOverlayActions), findsOneWidget);
        expect(find.byType(VideoEditorFinishListener), findsOneWidget);
        expect(collapseSection().sizeFactor.value, 1);

        mainBloc.add(
          const VideoEditorMainOpenSubEditor(SubEditorType.voiceOver),
        );
        // The loading scaffold spins forever, so settle the 240ms switch
        // animation by hand.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // The recorder brings its own toolbar over the preview, and the
        // section collapses whole so the video fills the screen behind it.
        expect(find.byType(VideoEditorMainOverlayActions), findsNothing);
        expect(find.byType(VideoEditorFinishListener), findsOneWidget);
        expect(collapseSection().sizeFactor.value, 0);

        mainBloc.add(const VideoEditorMainSubEditorClosed());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(VideoEditorMainOverlayActions), findsOneWidget);
        expect(collapseSection().sizeFactor.value, 1);
      },
    );

    group('start view', () {
      const statusBar = 62.0;
      const homeIndicator = 34.0;
      // Created in the test, so their events run on its clock.
      late VideoEditorMainBloc quickBloc;
      late TimelineOverlayBloc quickOverlayBloc;

      Future<void> pumpEditor(
        WidgetTester tester, {
        Size window = const Size(402, 874),
        model.AspectRatio targetAspectRatio = .vertical,
        bool largeScreenLayout = false,
      }) async {
        const padding = FakeViewPadding(
          top: statusBar,
          bottom: homeIndicator,
        );
        tester.view.physicalSize = window;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = padding;
        tester.view.viewPadding = padding;
        addTearDown(tester.view.reset);
        quickBloc = VideoEditorMainBloc(startWithQuickTools: true);
        addTearDown(quickBloc.close);
        quickOverlayBloc = TimelineOverlayBloc();
        addTearDown(quickOverlayBloc.close);
        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            mainBlocOverride: quickBloc,
            overlayBlocOverride: quickOverlayBloc,
            clipBlocOverride: clipBlocWithClip(
              targetAspectRatio: targetAspectRatio,
            ),
            largeScreenLayout: largeScreenLayout,
          ),
        );
        await tester.pump();
      }

      final dock = find.byType(VideoEditorMainBottomBar);
      final strip = find.byType(VideoEditorTimelineClipStrip);
      Finder undo() => find.bySemanticsLabel(l10n.videoEditorUndoSemanticLabel);
      Rect preview(WidgetTester tester) =>
          tester.getRect(find.byType(BrandedLoadingScaffold));

      Future<void> settle(WidgetTester tester) async {
        // The bloc's state arrives, then the animations start and run out.
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
      }

      testWidgets('opens the tracks above the dock, which swaps its tools', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpEditor(tester);
        final original = tester.state(strip);

        expect(dock.hitTestable(), findsOneWidget);
        expect(strip.hitTestable(), findsNothing);
        expect(undo(), findsNothing);

        final resting = tester.getRect(dock);
        await tester.tap(find.text(l10n.videoEditorTimelineLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.getRect(dock), resting);
        await settle(tester);

        expect(tester.getRect(dock), resting);
        expect(find.text(l10n.videoEditorLibraryLabel), findsNothing);
        expect(
          find.text(l10n.videoEditorSplitLabel).hitTestable(),
          findsOneWidget,
        );
        expect(strip.hitTestable(), findsOneWidget);
        expect(undo(), findsOneWidget);
        // The strip kept its thumbnails while it was folded away.
        expect(tester.state(strip), same(original));
        semantics.dispose();
      });

      testWidgets('brings up the timeline while a text is selected', (
        tester,
      ) async {
        await pumpEditor(tester);
        expect(dock, findsOneWidget);

        quickOverlayBloc.add(const TimelineOverlayItemSelected('overlay-1'));
        await settle(tester);

        expect(dock, findsNothing);
        expect(strip.hitTestable(), findsOneWidget);

        quickOverlayBloc.add(const TimelineOverlayItemSelected(null));
        await settle(tester);

        expect(dock.hitTestable(), findsOneWidget);
        expect(strip.hitTestable(), findsNothing);
      });

      testWidgets('returns from the timeline with Video', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpEditor(tester);
        // The button at the top leaves the editor in either view.
        final closeEditor = find.bySemanticsLabel(
          l10n.videoEditorCloseEditorSemanticLabel,
        );
        expect(closeEditor, findsOneWidget);
        quickBloc.add(const VideoEditorTimelineOpened());
        await settle(tester);
        expect(strip.hitTestable(), findsOneWidget);
        expect(closeEditor, findsOneWidget);

        await tester.tap(find.text(l10n.videoEditorVideoLabel));
        await settle(tester);

        expect(dock.hitTestable(), findsOneWidget);
        expect(strip.hitTestable(), findsNothing);
        expect(closeEditor, findsOneWidget);
        semantics.dispose();
      });

      testWidgets(
        'sends the dock out over the bottom while a text is selected',
        (
          tester,
        ) async {
          await pumpEditor(tester);
          final resting = tester.getRect(dock);

          quickOverlayBloc.add(const TimelineOverlayItemSelected('overlay-1'));
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          final leaving = tester.getRect(dock);
          expect(leaving.top, greaterThan(resting.top));
          expect(leaving.left, resting.left);
          expect(dock.hitTestable(), findsNothing);

          await settle(tester);
          expect(dock, findsNothing);

          quickOverlayBloc.add(const TimelineOverlayItemSelected(null));
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(tester.getRect(dock).top, greaterThan(resting.top));

          await settle(tester);
          expect(tester.getRect(dock), resting);
        },
      );

      testWidgets("Android's back closes the open tool, not the timeline", (
        tester,
      ) async {
        await pumpEditor(tester);
        final layer = TextLayer(text: 'Hi');
        quickOverlayBloc
          ..add(
            TimelineOverlayItemsUpdate(
              layers: [layer],
              filters: const [],
              audioTracks: const [],
              totalVideoDuration: const Duration(seconds: 6),
            ),
          )
          ..add(TimelineOverlayItemSelected(layer.id));
        quickBloc.add(const VideoEditorTimelineOpened());
        await settle(tester);

        await tester.binding.handlePopRoute();
        await settle(tester);
        expect(quickOverlayBloc.state.selectedItemId, isNull);
        expect(quickBloc.state.isQuickEdit, isFalse);
      });

      for (final aspectRatio in model.AspectRatio.values) {
        testWidgets('gives a ${aspectRatio.name} video the whole screen to '
            'center on, with the dock at the foot of it', (tester) async {
          await pumpEditor(tester, targetAspectRatio: aspectRatio);

          expect(preview(tester), const Rect.fromLTWH(0, 0, 402, 874));
          expect(
            VideoEditorCanvasInset.of(
              tester.element(find.byType(BrandedLoadingScaffold)),
            ),
            isZero,
          );
          // Its margin reaches into the space of the home indicator.
          expect(
            tester.getRect(dock).bottom,
            inExclusiveRange(874 - homeIndicator, 874),
          );
        });
      }

      testWidgets('keeps its top buttons at the top of the screen', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpEditor(tester, targetAspectRatio: .square);
        Rect close() => tester.getRect(
          find.bySemanticsLabel(l10n.videoEditorCloseEditorSemanticLabel),
        );
        final overSquare = close();
        expect(overSquare.top, inInclusiveRange(statusBar, statusBar + 24));

        await tester.pumpWidget(const SizedBox());
        await pumpEditor(tester);
        expect(close(), overSquare);
        semantics.dispose();
      });

      testWidgets('swaps the dock for the trash while a text is dragged', (
        tester,
      ) async {
        await pumpEditor(tester);
        final trash = find.byType(VideoEditorRemoveArea);
        final resting = tester.getRect(dock);
        expect(trash, findsNothing);

        quickBloc.add(const VideoEditorLayerInteractionStarted());
        await settle(tester);
        expect(dock, findsNothing);
        expect(tester.getRect(trash).center, resting.center);

        quickBloc.add(const VideoEditorLayerInteractionEnded());
        await settle(tester);
        expect(trash, findsNothing);
        expect(dock.hitTestable(), findsOneWidget);
      });

      testWidgets('keeps the video in place while a text is written', (
        tester,
      ) async {
        await pumpEditor(tester);
        final resting = preview(tester);
        expect(resting, const Rect.fromLTWH(0, 0, 402, 874));

        quickBloc.add(const VideoEditorMainOpenSubEditor(SubEditorType.text));
        await tester.pump();
        expect(quickBloc.state.openSubEditor, SubEditorType.text);
        await tester.pump(const Duration(milliseconds: 100));
        expect(preview(tester), equals(resting));

        await settle(tester);
        expect(preview(tester), equals(resting));
      });

      testWidgets('has the timeline beside the preview from the start', (
        tester,
      ) async {
        await pumpEditor(
          tester,
          window: const Size(1194, 834),
          largeScreenLayout: true,
        );

        expect(dock, findsNothing);
        expect(strip.hitTestable(), findsOneWidget);
      });
    });

    group('wide landscape', () {
      void setWindow(WidgetTester tester, Size size, {double right = 0}) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = FakeViewPadding(right: right);
        tester.view.viewPadding = FakeViewPadding(right: right);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
      }

      Rect preview(WidgetTester tester) =>
          tester.getRect(find.byType(BrandedLoadingScaffold));
      Rect timeline(WidgetTester tester) =>
          tester.getRect(find.byType(VideoEditorTimelineScaffold));

      testWidgets('puts the full-height preview first, the timeline beside '
          'it', (tester) async {
        setWindow(tester, const Size(1194, 834));
        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            clipBlocOverride: clipBlocWithClip(),
            largeScreenLayout: true,
          ),
        );

        // A 9:16 preview as tall as the window, the timeline beside it.
        const previewWidth = 834 * 9 / 16;
        expect(preview(tester).height, equals(834));
        expect(preview(tester).width, moreOrLessEquals(previewWidth));
        expect(preview(tester).left, equals(0));
        expect(timeline(tester).left, moreOrLessEquals(previewWidth));
        expect(timeline(tester).right, equals(1194));
        // The timeline fills the column instead of leaving it empty above.
        expect(timeline(tester).top, equals(12));
        expect(timeline(tester).bottom, equals(834));
      });

      testWidgets('ends the editor at a status bar column', (tester) async {
        setWindow(tester, const Size(951, 669), right: 84);
        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            clipBlocOverride: clipBlocWithClip(),
            largeScreenLayout: true,
          ),
        );

        expect(timeline(tester).right, equals(951 - 84));
      });

      testWidgets('gives the preview the whole width while the timeline '
          'steps aside', (tester) async {
        setWindow(tester, const Size(1194, 834));
        final mainBloc = VideoEditorMainBloc();
        addTearDown(mainBloc.close);
        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            mainBlocOverride: mainBloc,
            clipBlocOverride: clipBlocWithClip(),
            largeScreenLayout: true,
          ),
        );
        await tester.pump();

        mainBloc.add(
          const VideoEditorMainOpenSubEditor(SubEditorType.voiceOver),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(preview(tester).left, equals(0));
        expect(preview(tester).width, equals(1194));
      });

      testWidgets('keeps the timeline when a rotation moves it beside the '
          'preview', (tester) async {
        setWindow(tester, const Size(834, 1194));
        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            clipBlocOverride: clipBlocWithClip(),
            largeScreenLayout: true,
          ),
        );
        final before = tester.state(find.byType(VideoEditorTimelineScaffold));
        expect(
          timeline(tester).top,
          greaterThanOrEqualTo(preview(tester).bottom),
        );

        setWindow(tester, const Size(1194, 834));
        await tester.pump();

        expect(
          timeline(tester).left,
          greaterThanOrEqualTo(preview(tester).right),
        );
        expect(
          tester.state(find.byType(VideoEditorTimelineScaffold)),
          same(before),
        );
      });
    });

    testWidgets(
      'keeps the canvas above the mask editor panel while a mask is edited',
      (tester) async {
        // Created inside the test, as in the voice-over test above.
        final mainBloc = VideoEditorMainBloc();
        addTearDown(mainBloc.close);
        final panelHeight = ValueNotifier(videoEditorMaskPanelHeight(null));
        addTearDown(panelHeight.dispose);

        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            mainBlocOverride: mainBloc,
            maskPanelHeight: panelHeight,
          ),
        );
        await tester.pump();

        mainBloc.add(const VideoEditorMaskEditingChanged(isEditing: true));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // The timeline steps aside, and the canvas ends where the panel the
        // mask editor draws over this space begins, so a shape dragged down
        // can never slip under it.
        expect(find.byType(VideoEditorMainOverlayActions), findsNothing);
        final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
        double canvasBottom() =>
            tester.getRect(find.byType(BrandedLoadingScaffold)).bottom;
        expect(canvasBottom(), screen.height - panelHeight.value);

        // A rectangle brings two sliders, and the canvas makes room for them.
        panelHeight.value = videoEditorMaskPanelHeight(
          const LayerMask(shape: LayerMaskShape.rectangle),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(canvasBottom(), screen.height - panelHeight.value);

        mainBloc.add(const VideoEditorMaskEditingChanged(isEditing: false));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(VideoEditorMainOverlayActions), findsOneWidget);
      },
    );

    testWidgets(
      'pauses the video again when the effects editor closes after '
      'starting it',
      (tester) async {
        final mainBloc = VideoEditorMainBloc();
        addTearDown(mainBloc.close);
        final effectsCubit = VideoEditorEffectsCubit();
        addTearDown(effectsCubit.close);

        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            mainBlocOverride: mainBloc,
            effectsCubit: effectsCubit,
          ),
        );
        await tester.pump();

        openEffectsEditor(mainBloc, effectsCubit, reduceMotion: false);
        mainBloc.add(const VideoEditorPlaybackChanged(isPlaying: true));
        await tester.pump();
        expect(mainBloc.state.playbackToggleCounter, 1);

        mainBloc.add(const VideoEditorMainSubEditorClosed());
        await tester.pump();

        // The second toggle pauses the video the editor started.
        expect(mainBloc.state.playbackToggleCounter, 2);
      },
    );

    group('effects bar', () {
      testWidgets(
        'reaches the bottom of the screen under the navigation bar, and keeps '
        'the preview still as it starts to close',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          tester.view.padding = const FakeViewPadding(bottom: 34);
          tester.view.viewPadding = const FakeViewPadding(bottom: 34);
          addTearDown(tester.view.resetPadding);
          addTearDown(tester.view.resetViewPadding);
          // Created inside the test, as in the voice-over test above.
          final mainBloc = VideoEditorMainBloc();
          addTearDown(mainBloc.close);
          final effectsCubit = VideoEditorEffectsCubit();
          addTearDown(effectsCubit.close);
          await tester.pumpWidget(
            buildWidget(
              isLoading: true,
              mainBlocOverride: mainBloc,
              effectsCubit: effectsCubit,
            ),
          );
          await tester.pump();

          openEffectsEditor(mainBloc, effectsCubit, reduceMotion: false);
          // The loading scaffold spins forever, so settle the switch by hand.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          final bar = find.byType(VideoEditorEffectsBottomBar);
          final screen =
              tester.view.physicalSize / tester.view.devicePixelRatio;
          expect(tester.getRect(bar).bottom, screen.height);
          expect(
            tester.getSize(bar).height,
            moreOrLessEquals(
              VideoEditorEffectsBottomBar.heightOf(tester.element(bar)) + 34,
            ),
          );
          final canvas = tester.getRect(find.byType(BrandedLoadingScaffold));

          mainBloc.add(const VideoEditorMainSubEditorClosed());
          await tester.pump();

          // The bar collapses from its own height rather than snapping to
          // the shorter bars of the other tools first.
          expect(find.byType(VideoEditorEffectsBottomBar), findsNothing);
          expect(
            tester.getRect(find.byType(BrandedLoadingScaffold)),
            canvas,
          );
        },
      );
    });

    group('draw bar', () {
      for (final (censor, height) in [
        (false, VideoEditorConstants.bottomBarHeight),
        (true, VideoEditorDrawCensorTools.height),
      ]) {
        testWidgets(
          'is as tall as the ${censor ? 'censor' : 'drawing'} tools',
          (tester) async {
            // Created inside the test, as in the voice-over test above.
            final mainBloc = VideoEditorMainBloc();
            addTearDown(mainBloc.close);
            final drawBloc = VideoEditorDrawBloc();
            addTearDown(drawBloc.close);
            await tester.pumpWidget(
              buildWidget(
                isLoading: true,
                mainBlocOverride: mainBloc,
                drawBloc: drawBloc,
              ),
            );

            drawBloc.add(VideoEditorDrawOpened(censor: censor));
            mainBloc.add(const VideoEditorMainOpenSubEditor(.draw));
            // The loading scaffold spins forever, so settle the switch by
            // hand.
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 300));

            expect(
              tester.getSize(find.byType(VideoEditorDrawBottomBar)).height,
              moreOrLessEquals(height),
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    });

    group('tune bar', () {
      late VideoEditorMainBloc mainBloc;
      late VideoEditorTuneBloc tuneBloc;

      final sliderHeight = VideoEditorTuneBottomBar.heightFor(.slider);
      final curveHeight = VideoEditorTuneBottomBar.heightFor(.curve);

      Future<void> openTuneBar(
        WidgetTester tester, {
        bool reduceMotion = false,
      }) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(400, 800);
        addTearDown(tester.view.reset);
        // Created inside the test, as in the voice-over test above.
        mainBloc = VideoEditorMainBloc();
        addTearDown(mainBloc.close);
        tuneBloc = VideoEditorTuneBloc();
        addTearDown(tuneBloc.close);
        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            mainBlocOverride: mainBloc,
            tuneBloc: tuneBloc,
            reduceMotion: reduceMotion,
          ),
        );
        mainBloc.add(const VideoEditorMainOpenSubEditor(.tune));
        // The loading scaffold spins forever, so settle the switch by hand.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }

      double previewBottom(WidgetTester tester) =>
          tester.getRect(find.byType(BrandedLoadingScaffold)).bottom;

      testWidgets('moves the preview up in steps as the Curve section opens, '
          'and down again as it closes', (tester) async {
        await openTuneBar(tester);
        expect(previewBottom(tester), 800 - sliderHeight);

        tuneBloc.add(const VideoEditorTuneCurveChannelSelected(.rgb));
        await tester.pump();
        expect(previewBottom(tester), 800 - sliderHeight);
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          previewBottom(tester),
          allOf(
            lessThan(800 - sliderHeight),
            greaterThan(800 - curveHeight),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(previewBottom(tester), moreOrLessEquals(800 - curveHeight));

        tuneBloc.add(const VideoEditorTuneAdjustmentSelected(0));
        await tester.pump();
        expect(previewBottom(tester), moreOrLessEquals(800 - curveHeight));
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          previewBottom(tester),
          allOf(
            lessThan(800 - sliderHeight),
            greaterThan(800 - curveHeight),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(previewBottom(tester), moreOrLessEquals(800 - sliderHeight));
        expect(tester.takeException(), isNull);
      });

      testWidgets('keeps the chips in place while its height changes', (
        tester,
      ) async {
        await openTuneBar(tester);
        final chip = find.text(l10n.videoEditorTuneBrightness);
        final place = tester.getRect(chip);

        tuneBloc.add(const VideoEditorTuneCurveChannelSelected(.rgb));
        await tester.pump();
        expect(tester.getRect(chip), place);
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.getRect(chip), place);
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.getRect(chip), place);
        expect(find.byType(VideoEditorTuneCurvePanel), findsOneWidget);
      });

      testWidgets('opens at the height of the slider after a session that '
          'ended in the Curve section', (tester) async {
        await openTuneBar(tester);
        tuneBloc.add(const VideoEditorTuneCurveChannelSelected(.rgb));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        mainBloc.add(const VideoEditorMainSubEditorClosed());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        tuneBloc.add(const VideoEditorTuneSessionStarted());
        mainBloc.add(const VideoEditorMainOpenSubEditor(.tune));
        await tester.pump();

        expect(
          tester.getSize(find.byType(VideoEditorTuneBottomBar)).height,
          sliderHeight,
        );
        final section = find
            .ancestor(
              of: find.byType(VideoEditorTuneBottomBar),
              matching: find.byType(TweenAnimationBuilder<double>),
            )
            .first;
        expect(tester.getSize(section).height, sliderHeight);
      });

      testWidgets('jumps to its new height under reduced motion', (
        tester,
      ) async {
        await openTuneBar(tester, reduceMotion: true);

        tuneBloc.add(const VideoEditorTuneCurveChannelSelected(.rgb));
        // With nothing spinning, the first pump only delivers the state.
        await tester.pump();
        await tester.pump();

        expect(previewBottom(tester), moreOrLessEquals(800 - curveHeight));
      });
    });

    group('captions editor', () {
      // The loading scaffold spins forever, so settle the switch by hand.
      Future<void> settleSwitch(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }

      testWidgets('keeps the preview clear of its panel and takes the '
          'timeline away', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        // Created inside the test, as in the voice-over test above.
        final mainBloc = VideoEditorMainBloc();
        addTearDown(mainBloc.close);
        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            mainBlocOverride: mainBloc,
            clipBlocOverride: clipBlocWithClip(),
          ),
        );
        final preview = find.byType(BrandedLoadingScaffold);
        final before = tester.getRect(preview);

        mainBloc.add(const VideoEditorMainOpenSubEditor(.captions));
        await settleSwitch(tester);

        final panelHeight = captionsEditorPanelHeight(tester.element(preview));
        expect(
          tester.getRect(preview).bottom,
          moreOrLessEquals(844 - panelHeight),
        );
        expect(
          find.text(l10n.videoEditorAddTitle).hitTestable(),
          findsNothing,
        );

        mainBloc.add(const VideoEditorMainSubEditorClosed());
        await settleSwitch(tester);

        expect(tester.getRect(preview), before);
      });

      testWidgets('leaves its panel the timeline side in a wide window', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1194, 834);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final mainBloc = VideoEditorMainBloc();
        addTearDown(mainBloc.close);
        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            mainBlocOverride: mainBloc,
            clipBlocOverride: clipBlocWithClip(),
            largeScreenLayout: true,
          ),
        );
        final preview = find.byType(BrandedLoadingScaffold);
        final before = tester.getRect(preview);

        mainBloc.add(const VideoEditorMainOpenSubEditor(.captions));
        await settleSwitch(tester);

        expect(tester.getRect(preview), before);
      });
    });

    group('filter bar', () {
      testWidgets(
        'reaches the bottom of the screen under the navigation bar, and keeps '
        'the preview still as it starts to close',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          tester.view.padding = const FakeViewPadding(bottom: 34);
          tester.view.viewPadding = const FakeViewPadding(bottom: 34);
          addTearDown(tester.view.resetPadding);
          addTearDown(tester.view.resetViewPadding);
          // Created inside the test, as in the voice-over test above.
          final mainBloc = VideoEditorMainBloc();
          addTearDown(mainBloc.close);
          await tester.pumpWidget(
            buildWidget(isLoading: true, mainBlocOverride: mainBloc),
          );
          await tester.pump();

          mainBloc.add(
            const VideoEditorMainOpenSubEditor(SubEditorType.filter),
          );
          // The loading scaffold spins forever, so settle the switch by hand.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          final bar = find.byType(VideoEditorFilterBottomBar);
          final screen =
              tester.view.physicalSize / tester.view.devicePixelRatio;
          expect(tester.getRect(bar).bottom, screen.height);
          expect(
            tester.getSize(bar).height,
            moreOrLessEquals(
              VideoEditorFilterBottomBar.heightOf(tester.element(bar)) + 34,
            ),
          );
          final canvas = tester.getRect(find.byType(BrandedLoadingScaffold));

          mainBloc.add(const VideoEditorMainSubEditorClosed());
          await tester.pump();

          // The bar collapses from its own height rather than snapping to
          // the shorter bars of the other tools first.
          expect(find.byType(VideoEditorFilterBottomBar), findsNothing);
          expect(
            tester.getRect(find.byType(BrandedLoadingScaffold)),
            canvas,
          );
        },
      );

      testWidgets(
        'keeps the preview from making room for the keyboard a second time, '
        'which left the filter preview no height at all',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetViewInsets);
          final mainBloc = VideoEditorMainBloc();
          addTearDown(mainBloc.close);
          await tester.pumpWidget(
            buildWidget(isLoading: true, mainBlocOverride: mainBloc),
          );
          await tester.pump();
          double previewKeyboardInset() => MediaQuery.viewInsetsOf(
            tester.element(find.byType(BrandedLoadingScaffold)),
          ).bottom;
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pump();
          // Without a tool bar, the keyboard is the canvas's to answer.
          expect(previewKeyboardInset(), 300);

          mainBloc.add(
            const VideoEditorMainOpenSubEditor(SubEditorType.filter),
          );
          // The loading scaffold spins forever, so settle by hand.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(previewKeyboardInset(), 0);
        },
      );

      testWidgets(
        'rides above the keyboard its search field raises and sinks with it, '
        'but stays down for a keyboard raised elsewhere',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          tester.view.padding = const FakeViewPadding(bottom: 34);
          tester.view.viewPadding = const FakeViewPadding(bottom: 34);
          addTearDown(tester.view.resetPadding);
          addTearDown(tester.view.resetViewPadding);
          addTearDown(tester.view.resetViewInsets);
          final mainBloc = VideoEditorMainBloc();
          addTearDown(mainBloc.close);
          await tester.pumpWidget(
            buildWidget(isLoading: true, mainBlocOverride: mainBloc),
          );
          await tester.pump();
          mainBloc.add(
            const VideoEditorMainOpenSubEditor(SubEditorType.filter),
          );
          // The loading scaffold spins forever, so settle by hand.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          final bar = find.byType(VideoEditorFilterBottomBar);
          final barHeight = VideoEditorFilterBottomBar.heightOf(
            tester.element(bar),
          );
          final screenHeight =
              tester.view.physicalSize.height / tester.view.devicePixelRatio;
          Future<void> raiseKeyboard(double height) async {
            tester.view.viewInsets = FakeViewPadding(bottom: height);
            await tester.pump();
          }

          // A keyboard raised elsewhere, as by a sheet over the editor.
          await raiseKeyboard(300);
          expect(tester.getSize(bar).height, moreOrLessEquals(barHeight + 34));
          await raiseKeyboard(0);

          await tester.tap(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DivineIconButton &&
                  widget.semanticLabel == l10n.videoEditorFilterSearchHint,
            ),
          );
          await tester.pump();
          await raiseKeyboard(300);

          final field = find.byType(DivineSearchBar);
          expect(tester.getSize(bar).height, moreOrLessEquals(barHeight + 300));
          expect(tester.getRect(bar).bottom, screenHeight);
          expect(
            tester.getRect(field).bottom,
            lessThanOrEqualTo(screenHeight - 300),
          );

          // The field lets go while the keyboard is still on its way down.
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pump();
          await raiseKeyboard(150);
          expect(tester.getSize(bar).height, moreOrLessEquals(barHeight + 150));

          await raiseKeyboard(0);
          expect(tester.getSize(bar).height, moreOrLessEquals(barHeight + 34));
        },
      );

      testWidgets(
        'tells the bar the whole keyboard height when a short window cannot '
        'lift it that far, so its grid can scroll clear of the keyboard',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetViewInsets);
          final mainBloc = VideoEditorMainBloc();
          addTearDown(mainBloc.close);
          await tester.pumpWidget(
            buildWidget(isLoading: true, mainBlocOverride: mainBloc),
          );
          await tester.pump();
          mainBloc.add(
            const VideoEditorMainOpenSubEditor(SubEditorType.filter),
          );
          // The loading scaffold spins forever, so settle by hand.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          final bar = find.byType(VideoEditorFilterBottomBar);
          final barHeight = VideoEditorFilterBottomBar.heightOf(
            tester.element(bar),
          );
          final screenHeight =
              tester.view.physicalSize.height / tester.view.devicePixelRatio;
          await tester.tap(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DivineIconButton &&
                  widget.semanticLabel == l10n.videoEditorFilterSearchHint,
            ),
          );
          await tester.pump();
          // Taller than the room left above the bar.
          final keyboardHeight = screenHeight - barHeight + 100;
          tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
          await tester.pump();

          expect(tester.getSize(bar).height, moreOrLessEquals(screenHeight));
          expect(
            MediaQuery.viewPaddingOf(
              tester.element(find.byType(DivineSearchBar)),
            ).bottom,
            moreOrLessEquals(keyboardHeight),
          );
          expect(tester.takeException(), isNull);
        },
      );
    });

    testWidgets('hides editing tools while a loop repair runs', (
      tester,
    ) async {
      final loopSuggestionCubit = _MockLoopSuggestionCubit();
      whenListen(
        loopSuggestionCubit,
        const Stream<LoopSuggestionState>.empty(),
        initialState: const LoopSuggestionState(
          status: LoopSuggestionStatus.searching,
        ),
      );

      await tester.pumpWidget(
        buildWidget(
          isLoading: true,
          clipBlocOverride: clipBlocWithClip(),
          loopSuggestionCubit: loopSuggestionCubit,
        ),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.bySemanticsLabel(l10n.videoEditorAddTitle),
        findsNothing,
      );
    });

    testWidgets('hides editing tools when an overlay item is selected', (
      tester,
    ) async {
      overlayBloc.add(const TimelineOverlayItemSelected('overlay-1'));

      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBlocWithClip()),
      );
      await tester.pump();

      expect(
        find.bySemanticsLabel(l10n.videoEditorAddTitle),
        findsNothing,
      );
    });

    testWidgets('hides editing tools during draw-layer multi-select', (
      tester,
    ) async {
      overlayBloc.add(const TimelineOverlayLayerMultiSelectStarted('draw-1'));

      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBlocWithClip()),
      );
      await tester.pump();

      expect(
        find.bySemanticsLabel(l10n.videoEditorAddTitle),
        findsNothing,
      );
    });

    testWidgets(
      'shows reverse progress overlay while clip reverse is running',
      (
        tester,
      ) async {
        final clipBloc = _MockClipEditorBloc();
        const reversingState = ClipEditorState(
          isReversing: true,
          reversingClipId: 'clip-1',
        );

        when(() => clipBloc.state).thenReturn(reversingState);
        whenListen(
          clipBloc,
          const Stream<ClipEditorState>.empty(),
          initialState: reversingState,
        );

        await tester.pumpWidget(
          buildWidget(isLoading: false, clipBlocOverride: clipBloc),
        );

        expect(find.byType(PartialCircleSpinner), findsOneWidget);
      },
    );

    testWidgets(
      'hides the editing tools from screen readers while clips import',
      (tester) async {
        final clipBloc = _MockClipEditorBloc();
        final clips = [_detachedClip()];
        whenListen(
          clipBloc,
          Stream.value(
            ClipEditorState(
              clips: clips,
              isImportingLibraryClips: true,
              libraryImportRenderId: 'library_import',
              libraryImportProgress: 0.5,
            ),
          ),
          initialState: ClipEditorState(clips: clips),
        );

        await tester.pumpWidget(
          buildWidget(isLoading: true, clipBlocOverride: clipBloc),
        );
        expect(find.semantics.byLabel(l10n.videoEditorAddTitle), findsOne);

        await tester.pump();

        expect(find.semantics.byLabel(l10n.videoEditorAddTitle), findsNothing);
      },
    );

    testWidgets('lets taps reach the editing tools while nothing runs', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBlocWithClip()),
      );
      await tester.pump();

      expect(find.text(l10n.videoEditorAddTitle).hitTestable(), findsOne);
    });

    testWidgets('keeps taps off the editing tools while clips import', (
      tester,
    ) async {
      final clipBloc = _MockClipEditorBloc();
      final importing = ClipEditorState(
        clips: [_detachedClip()],
        isImportingLibraryClips: true,
        libraryImportRenderId: 'library_import',
        libraryImportProgress: 0.5,
      );
      whenListen(
        clipBloc,
        const Stream<ClipEditorState>.empty(),
        initialState: importing,
      );

      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBloc),
      );
      await tester.pump();

      expect(find.text(l10n.videoEditorAddTitle), findsOne);
      expect(find.text(l10n.videoEditorAddTitle).hitTestable(), findsNothing);
    });

    testWidgets(
      'writes history on extraction success even when handled above clip controls',
      (tester) async {
        final clipBloc = _MockClipEditorBloc();
        final mockEditor = _MockProImageEditorState();
        final mockStateManager = _MockStateManager();
        when(() => mockStateManager.activeFilters).thenReturn(const []);
        when(() => mockStateManager.activeTuneAdjustments).thenReturn(const []);
        final audioEvent = AudioEvent(
          id: 'audio-1',
          pubkey: '',
          createdAt: 1,
          url: '/tmp/audio.wav',
          mimeType: 'audio/wav',
          sha256: 'abc123',
          fileSize: 123,
          duration: 1,
          title: 'Test',
        );
        final successState = ClipEditorState(
          lastAudioExtraction: ClipAudioExtractionSuccess(
            audioEvent: audioEvent,
          ),
        );

        when(() => clipBloc.state).thenReturn(const ClipEditorState());
        whenListen(
          clipBloc,
          Stream<ClipEditorState>.fromIterable([successState]),
          initialState: const ClipEditorState(),
        );
        // The captions editor is open and previews captions that are not in
        // the history.
        final title = TextLayer(id: 'title', text: 'My title');
        var onCanvas = <Layer>[
          title,
          TextLayer(
            text: 'Not confirmed',
            meta: const {VideoEditorConstants.captionCueMetaKey: true},
          ),
        ];
        List<Layer>? saved;
        when(() => mockEditor.stateManager).thenReturn(mockStateManager);
        when(() => mockEditor.activeLayers).thenAnswer((_) => onCanvas);
        when(() => mockStateManager.historyPointer).thenReturn(0);
        when(() => mockStateManager.stateHistory).thenReturn([
          EditorStateHistory(layers: [title]),
        ]);
        when(() => mockStateManager.activeLayers = any()).thenAnswer(
          (invocation) =>
              onCanvas = invocation.positionalArguments.single as List<Layer>,
        );
        when(() => mockStateManager.activeMeta).thenReturn({
          VideoEditorConstants.timelineMarkersStateHistoryKey: [1250],
        });
        when(
          () => mockEditor.addHistory(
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
        ).thenAnswer((_) => saved = onCanvas);

        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            clipBlocOverride: clipBloc,
            editorOverride: mockEditor,
          ),
        );
        await tester.pump();

        expect(saved, [title]);
        expect(onCanvas, hasLength(2), reason: 'the preview is back');
        final captured =
            verify(
                  () => mockEditor.addHistory(meta: captureAny(named: 'meta')),
                ).captured.single
                as Map<String, dynamic>;
        expect(
          captured[VideoEditorConstants.clipsStateHistoryKey],
          equals(<Map<String, dynamic>>[]),
        );
        expect(
          captured[VideoEditorConstants.audioStateHistoryKey],
          equals([audioEvent.toJson()]),
        );
        expect(
          captured[VideoEditorConstants.timelineMarkersStateHistoryKey],
          equals([1250]),
        );
      },
    );

    testWidgets('shows a snackbar when a clip reverse render fails', (
      tester,
    ) async {
      final clipBloc = _MockClipEditorBloc();
      final failureState = ClipEditorState(
        lastReverseResult: ClipReverseFailure(),
      );

      when(() => clipBloc.state).thenReturn(const ClipEditorState());
      whenListen(
        clipBloc,
        Stream<ClipEditorState>.fromIterable([failureState]),
        initialState: const ClipEditorState(),
      );

      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBloc),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.videoEditorReverseFailed), findsOneWidget);
    });

    testWidgets(
      'shows a snackbar when a clip reverse has no local file',
      (tester) async {
        final clipBloc = _MockClipEditorBloc();
        final noFileState = ClipEditorState(
          lastReverseResult: ClipReverseNoLocalFile(),
        );

        when(() => clipBloc.state).thenReturn(const ClipEditorState());
        whenListen(
          clipBloc,
          Stream<ClipEditorState>.fromIterable([noFileState]),
          initialState: const ClipEditorState(),
        );

        await tester.pumpWidget(
          buildWidget(isLoading: true, clipBlocOverride: clipBloc),
        );
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.videoEditorReverseNoLocalFile), findsOneWidget);
      },
    );

    testWidgets(
      'ignores discarded reverse results without a snackbar',
      (tester) async {
        final clipBloc = _MockClipEditorBloc();
        final discardedState = ClipEditorState(
          lastReverseResult: ClipReverseDiscarded(),
        );

        when(() => clipBloc.state).thenReturn(const ClipEditorState());
        whenListen(
          clipBloc,
          Stream<ClipEditorState>.fromIterable([discardedState]),
          initialState: const ClipEditorState(),
        );

        await tester.pumpWidget(
          buildWidget(isLoading: true, clipBlocOverride: clipBloc),
        );
        await tester.pump();

        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets('shows a snackbar when a clip is saved to the library', (
      tester,
    ) async {
      final clipBloc = _MockClipEditorBloc();
      final successState = ClipEditorState(
        lastClipLibrarySave: ClipLibrarySaveSuccess(),
      );

      when(() => clipBloc.state).thenReturn(const ClipEditorState());
      whenListen(
        clipBloc,
        Stream<ClipEditorState>.fromIterable([successState]),
        initialState: const ClipEditorState(),
      );

      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBloc),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.videoEditorClipSavedSuccess), findsOneWidget);
    });

    testWidgets('shows a snackbar when a clip library save fails', (
      tester,
    ) async {
      final clipBloc = _MockClipEditorBloc();
      final failureState = ClipEditorState(
        lastClipLibrarySave: ClipLibrarySaveFailure(),
      );

      when(() => clipBloc.state).thenReturn(const ClipEditorState());
      whenListen(
        clipBloc,
        Stream<ClipEditorState>.fromIterable([failureState]),
        initialState: const ClipEditorState(),
      );

      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBloc),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.videoEditorClipSaveFailed), findsOneWidget);
    });

    testWidgets(
      'ignores a discarded clip library save without a snackbar',
      (tester) async {
        final clipBloc = _MockClipEditorBloc();
        final discardedState = ClipEditorState(
          lastClipLibrarySave: ClipLibrarySaveDiscarded(),
        );

        when(() => clipBloc.state).thenReturn(const ClipEditorState());
        whenListen(
          clipBloc,
          Stream<ClipEditorState>.fromIterable([discardedState]),
          initialState: const ClipEditorState(),
        );

        await tester.pumpWidget(
          buildWidget(isLoading: true, clipBlocOverride: clipBloc),
        );
        await tester.pump();

        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'ignores discarded extraction results without snackbar or history write',
      (tester) async {
        final clipBloc = _MockClipEditorBloc();
        final mockEditor = _MockProImageEditorState();
        final mockStateManager = _MockStateManager();
        when(() => mockStateManager.activeFilters).thenReturn(const []);
        when(() => mockStateManager.activeTuneAdjustments).thenReturn(const []);
        final discardedState = ClipEditorState(
          lastAudioExtraction: ClipAudioExtractionDiscarded(),
        );

        when(() => clipBloc.state).thenReturn(const ClipEditorState());
        whenListen(
          clipBloc,
          Stream<ClipEditorState>.fromIterable([discardedState]),
          initialState: const ClipEditorState(),
        );
        when(() => mockEditor.stateManager).thenReturn(mockStateManager);
        when(() => mockStateManager.activeMeta).thenReturn(const {});
        when(
          () => mockEditor.addHistory(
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

        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            clipBlocOverride: clipBloc,
            editorOverride: mockEditor,
          ),
        );
        await tester.pump();

        verifyNever(
          () => mockEditor.addHistory(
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
        );
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'shows transform progress overlay while clip transform is running',
      (tester) async {
        final clipBloc = _MockClipEditorBloc();
        const transformingState = ClipEditorState(
          isTransforming: true,
          transformingClipId: 'clip-1',
        );

        when(() => clipBloc.state).thenReturn(transformingState);
        whenListen(
          clipBloc,
          const Stream<ClipEditorState>.empty(),
          initialState: transformingState,
        );

        await tester.pumpWidget(
          buildWidget(isLoading: false, clipBlocOverride: clipBloc),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.text(l10n.videoEditorTransformProgressLabel),
          findsOneWidget,
        );
      },
    );

    testWidgets('shows a snackbar when a clip transform render fails', (
      tester,
    ) async {
      final clipBloc = _MockClipEditorBloc();
      final failureState = ClipEditorState(
        lastTransformResult: ClipTransformFailure(),
      );

      when(() => clipBloc.state).thenReturn(const ClipEditorState());
      whenListen(
        clipBloc,
        Stream<ClipEditorState>.fromIterable([failureState]),
        initialState: const ClipEditorState(),
      );

      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBloc),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.videoEditorTransformFailed), findsOneWidget);
    });

    testWidgets(
      "writes a cropped detached clip back without dropping the layer's "
      'own settings',
      (tester) async {
        registerFallbackValue(_FakeLayer());
        final clipBloc = _MockClipEditorBloc();
        final mockEditor = _MockProImageEditorState();
        // A split tail with a live green screen: both belong to the layer,
        // not to the footage the crop replaces.
        final meta = DetachedClipLayerData(
          clip: _detachedClip(),
          layerId: 'layer-1',
          sourceOffset: const Duration(seconds: 2),
          chromaKey: const ClipChromaKey(key: ChromaKey.blueScreen()),
        ).toMeta();
        final layer = WidgetLayer(
          id: 'layer-1',
          widget: const SizedBox.shrink(),
          meta: meta,
          exportConfigs: WidgetLayerExportConfigs(id: 'layer-1', meta: meta),
        );
        final result = ClipEditorState(
          lastDetachedClipTransformResult: DetachedClipTransformSuccess(
            layerId: 'layer-1',
            clip: _detachedClip(file: 'clip-1_cropped.mp4'),
          ),
        );

        when(() => clipBloc.state).thenReturn(const ClipEditorState());
        whenListen(
          clipBloc,
          Stream<ClipEditorState>.fromIterable([result]),
          initialState: const ClipEditorState(),
        );
        when(() => mockEditor.activeLayers).thenReturn([layer]);
        when(
          () => mockEditor.replaceLayer(
            index: any(named: 'index'),
            layer: any(named: 'layer'),
          ),
        ).thenAnswer((_) {});

        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            clipBlocOverride: clipBloc,
            editorOverride: mockEditor,
          ),
        );
        await tester.pump();

        final written =
            verify(
                  () => mockEditor.replaceLayer(
                    index: 0,
                    layer: captureAny(named: 'layer'),
                  ),
                ).captured.single
                as WidgetLayer;
        final restored = DetachedClipLayerData.fromMeta(
          DetachedClipLayerData.metaOf(written),
          '/docs',
        )!;
        expect(restored.clip.video?.file?.path, '/docs/clip-1_cropped.mp4');
        // Rebuilding the meta from the clip alone used to rewind the tail
        // to the clip's first frame and drop the key with it.
        expect(restored.sourceOffset, const Duration(seconds: 2));
        expect(
          restored.chromaKey?.key.color,
          const ChromaKey.blueScreen().color,
        );
      },
    );

    testWidgets(
      'keeps a detached last clip on the timeline when its slot closes',
      (tester) async {
        registerFallbackValue(_FakeLayer());
        final clipBloc = _MockClipEditorBloc();
        final mockEditor = _MockProImageEditorState();
        final mockStateManager = _MockStateManager();
        when(() => mockStateManager.activeFilters).thenReturn(const []);
        when(() => mockStateManager.activeTuneAdjustments).thenReturn(const []);
        // 4 s then 3 s; the 3 s tail is detached and its slot closed, so
        // the timeline is 4 s long afterwards.
        final head = DivineVideoClip(
          id: 'head',
          video: EditorVideo.file('/docs/head.mp4'),
          duration: const Duration(seconds: 4),
          recordedAt: DateTime(2026),
          targetAspectRatio: .square,
          originalAspectRatio: 1,
        );
        final tail = DivineVideoClip(
          id: 'tail',
          video: EditorVideo.file('/docs/tail.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime(2026),
          targetAspectRatio: .square,
          originalAspectRatio: 1,
        );
        final detached = ClipEditorState(
          clips: [head],
          lastDetachResult: ClipDetachSuccess(
            previousClips: [head, tail],
            detachedClip: tail,
          ),
        );

        when(() => clipBloc.state).thenReturn(const ClipEditorState());
        whenListen(
          clipBloc,
          Stream<ClipEditorState>.fromIterable([detached]),
          initialState: const ClipEditorState(),
        );
        when(() => mockEditor.stateManager).thenReturn(mockStateManager);
        when(() => mockEditor.activeLayers).thenReturn(const []);
        when(() => mockStateManager.activeMeta).thenReturn(const {});
        when(
          () => mockEditor.addHistory(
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

        await tester.pumpWidget(
          buildWidget(
            isLoading: true,
            clipBlocOverride: clipBloc,
            editorOverride: mockEditor,
          ),
        );
        await tester.pump();

        final layer =
            verify(
                  () => mockEditor.addHistory(
                    layers: any(named: 'layers'),
                    filters: any(named: 'filters'),
                    meta: any(named: 'meta'),
                    newLayer: captureAny(named: 'newLayer'),
                    transformConfigs: any(named: 'transformConfigs'),
                    tuneAdjustments: any(named: 'tuneAdjustments'),
                    blur: any(named: 'blur'),
                    heroScreenshotRequired: any(
                      named: 'heroScreenshotRequired',
                    ),
                    blockCaptureScreenshot: any(
                      named: 'blockCaptureScreenshot',
                    ),
                  ),
                ).captured.single
                as Layer;
        // The slot started at 4 s — the new end of the timeline — so a
        // window kept there would never be on screen. It is pulled back to
        // end on the composition's end instead.
        expect(layer.startTime, const Duration(seconds: 1));
        expect(layer.endTime, const Duration(seconds: 4));
      },
    );

    testWidgets('shows a snackbar when a clip transform has no local file', (
      tester,
    ) async {
      final clipBloc = _MockClipEditorBloc();
      final noFileState = ClipEditorState(
        lastTransformResult: ClipTransformNoLocalFile(),
      );

      when(() => clipBloc.state).thenReturn(const ClipEditorState());
      whenListen(
        clipBloc,
        Stream<ClipEditorState>.fromIterable([noFileState]),
        initialState: const ClipEditorState(),
      );

      await tester.pumpWidget(
        buildWidget(isLoading: true, clipBlocOverride: clipBloc),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.videoEditorTransformNoLocalFile), findsOneWidget);
    });
  });
}
