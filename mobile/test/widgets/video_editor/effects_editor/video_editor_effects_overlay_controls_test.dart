import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/effect_shortcuts/effect_shortcuts_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/saved_effect_style.dart';
import 'package:openvine/providers/saved_effect_style_repository_provider.dart';
import 'package:openvine/repositories/effect_shortcuts_repository.dart';
import 'package:openvine/repositories/saved_effect_style_repository.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_overlay_controls.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_vertical_slider.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoEffectType;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../../../helpers/fake_effect_catalog.dart';

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

class _MockStateManager extends Mock implements StateManager {}

class _MockSavedEffectStyleRepository extends Mock
    implements SavedEffectStyleRepository {}

/// A preference store whose writes can wait, or be turned down, as a slow or
/// failing platform does.
class _SlowStore extends InMemorySharedPreferencesStore {
  _SlowStore() : super.empty();

  /// While set, every write waits for it.
  Completer<void>? gate;

  /// How many of the next writes the platform answers with false.
  int writesToTurnDown = 0;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    await gate?.future;
    if (writesToTurnDown > 0) {
      writesToTurnDown--;
      return false;
    }
    return super.setValue(valueType, key, value);
  }
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final closeLabel = l10n.videoEditorDiscardToolChangesSemanticLabel(
    l10n.videoEditorEffectsLabel,
  );
  final doneLabel = l10n.videoEditorApplyToolChangesSemanticLabel(
    l10n.videoEditorEffectsLabel,
  );

  setUpAll(() {
    registerFallbackValue(const VideoEditorMainSubEditorClosed());
  });

  group(VideoEditorEffectsOverlayControls, () {
    late _MockVideoEditorMainBloc mainBloc;
    late _MockProImageEditorState editor;
    late VideoEditorEffectsCubit cubit;
    late EffectShortcutsCubit shortcuts;

    setUp(() async {
      mainBloc = _MockVideoEditorMainBloc();
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
      editor = _MockProImageEditorState();
      final stateManager = _MockStateManager();
      when(() => editor.stateManager).thenReturn(stateManager);
      when(() => stateManager.activeMeta).thenReturn({});
      when(() => editor.addHistory(meta: any(named: 'meta'))).thenReturn(null);
      when(() => editor.setState(any())).thenAnswer((invocation) {
        (invocation.positionalArguments.single as VoidCallback)();
      });
      cubit = VideoEditorEffectsCubit(
        createId: () => 'effect-1',
        createSeed: () => 42,
      )..startEditing();
      SharedPreferences.setMockInitialValues({});
      shortcuts = EffectShortcutsCubit(
        repository: EffectShortcutsRepository(
          await SharedPreferences.getInstance(),
        ),
      );
    });

    tearDown(() async {
      await cubit.close();
      await shortcuts.close();
    });

    Widget buildWidget({
      double height = 600,
      double width = 400,
      Locale? locale,
    }) {
      return MaterialApp(
        locale: locale,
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
            playheadAdvancingNotifier: ValueNotifier<bool>(false),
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
                emptyEffectCatalogProvider(),
                BlocProvider<VideoEditorEffectsCubit>.value(value: cubit),
                BlocProvider<EffectShortcutsCubit>.value(value: shortcuts),
                BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
              ],
              child: SizedBox(
                width: width,
                height: height,
                child: const VideoEditorEffectsOverlayControls(),
              ),
            ),
          ),
        ),
      );
    }

    group('intensity slider', () {
      testWidgets('is hidden while no effect is picked', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(VideoEditorVerticalSlider), findsNothing);
      });

      testWidgets('shows the intensity of the picked effect', (tester) async {
        cubit
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.vhs))
          ..setIntensity(0.35);
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        final slider = tester.widget<VideoEditorVerticalSlider>(
          find.byType(VideoEditorVerticalSlider),
        );
        expect(slider.value, 0.35);
      });

      testWidgets('stays below the toolbar over a short preview', (
        tester,
      ) async {
        cubit.selectType(const EditorEffectType.builtIn(VideoEffectType.vhs));
        // The preview left above the effects picker on a phone.
        await tester.pumpWidget(buildWidget(height: 380));
        await tester.pumpAndSettle();

        expect(
          tester.getRect(find.byType(VideoEditorVerticalSlider)).top,
          greaterThanOrEqualTo(
            tester.getRect(find.bySemanticsLabel(doneLabel)).bottom,
          ),
        );
      });
    });

    group('picking an intro or outro', () {
      setUp(() {
        cubit.emit(
          cubit.state.copyWith(timelineEnd: const Duration(seconds: 6)),
        );
      });

      testWidgets('moves the playing video to a second before the outro', (
        tester,
      ) async {
        when(
          () => mainBloc.state,
        ).thenReturn(const VideoEditorMainState(isPlaying: true));
        await tester.pumpWidget(buildWidget());

        cubit.selectType(EditorEffectType.outroCurtain);
        await tester.pump();

        verify(
          () => mainBloc.add(
            const VideoEditorSeekRequested(Duration(seconds: 4)),
          ),
        ).called(1);
      });

      testWidgets('moves the paused video into the middle of the intro', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());

        cubit.selectType(EditorEffectType.introCircle);
        await tester.pump();

        verify(
          () => mainBloc.add(
            const VideoEditorSeekRequested(Duration(milliseconds: 500)),
          ),
        ).called(1);
      });

      testWidgets('leaves the playhead where it is for an effect over the '
          'whole video', (tester) async {
        await tester.pumpWidget(buildWidget());

        cubit.selectType(EditorEffectType.snow);
        await tester.pump();

        verifyNever(
          () => mainBloc.add(any(that: isA<VideoEditorSeekRequested>())),
        );
      });
    });

    group('adjusting an intro or outro', () {
      setUp(() {
        cubit.emit(
          cubit.state.copyWith(timelineEnd: const Duration(seconds: 6)),
        );
      });

      testWidgets('moves the playing video back to the start of the intro '
          'once its slider is let go, and not while it is dragged', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        cubit.selectType(EditorEffectType.introTv);
        await tester.pumpAndSettle();
        clearInteractions(mainBloc);
        when(
          () => mainBloc.state,
        ).thenReturn(const VideoEditorMainState(isPlaying: true));

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(VideoEditorVerticalSlider)),
        );
        await gesture.moveBy(const Offset(0, -40));
        await gesture.moveBy(const Offset(0, -40));
        await tester.pump();
        expect(
          cubit.state.intensity,
          greaterThan(IntroOutroLook.tv.startingIntensity),
        );
        verifyNever(
          () => mainBloc.add(any(that: isA<VideoEditorSeekRequested>())),
        );

        await gesture.up();
        await tester.pump();

        verify(
          () => mainBloc.add(const VideoEditorSeekRequested(Duration.zero)),
        ).called(1);
      });

      testWidgets('moves the paused video into the middle of the circle '
          'again when its shape changes', (tester) async {
        await tester.pumpWidget(buildWidget());
        cubit.selectType(EditorEffectType.introCircle);
        await tester.pumpAndSettle();
        clearInteractions(mainBloc);

        cubit.setSetting(EffectSettingKeys.iris, IrisShape.star.index);
        await tester.pump();

        verify(
          () => mainBloc.add(
            const VideoEditorSeekRequested(Duration(milliseconds: 500)),
          ),
        ).called(1);
      });

      testWidgets('leaves the playhead where it is when the slider of an '
          'effect over the whole video is let go', (tester) async {
        await tester.pumpWidget(buildWidget());
        cubit.selectType(EditorEffectType.snow);
        await tester.pumpAndSettle();

        await tester.drag(
          find.byType(VideoEditorVerticalSlider),
          const Offset(0, -80),
        );
        await tester.pump();

        verifyNever(
          () => mainBloc.add(any(that: isA<VideoEditorSeekRequested>())),
        );
      });
    });

    group('slider of an intro or outro', () {
      String? sliderLabel(WidgetTester tester) => tester
          .widget<VideoEditorVerticalSlider>(
            find.byType(VideoEditorVerticalSlider),
          )
          .semanticLabel;

      testWidgets('names the structure it changes for each look', (
        tester,
      ) async {
        final labels = {
          EditorEffectType.introFade: l10n.videoEditorEffectShapeFadeColor,
          EditorEffectType.outroCircle:
              l10n.videoEditorEffectShapeCircleSoftness,
          EditorEffectType.introCinema: l10n.videoEditorEffectShapeCinemaBars,
          EditorEffectType.outroCurtain:
              l10n.videoEditorEffectShapeCurtainFolds,
          EditorEffectType.introFocus: l10n.videoEditorEffectShapeFocusBlur,
          EditorEffectType.outroTv: l10n.videoEditorEffectShapeTvGlow,
          EditorEffectType.introCountdown:
              l10n.videoEditorEffectShapeCountdownWear,
          EditorEffectType.outroGlitch: l10n.videoEditorEffectShapeGlitchBlocks,
          EditorEffectType.introPixelate:
              l10n.videoEditorEffectShapePixelateSize,
          EditorEffectType.outroShutter:
              l10n.videoEditorEffectShapeShutterBlades,
          EditorEffectType.introBlinds: l10n.videoEditorEffectShapeBlindsSlats,
          EditorEffectType.outroEyes: l10n.videoEditorEffectShapeFocusBlur,
          EditorEffectType.introInk: l10n.videoEditorEffectShapeInkDrops,
          EditorEffectType.outroZipper: l10n.videoEditorEffectShapeZipperTeeth,
          EditorEffectType.introBurn: l10n.videoEditorEffectShapeTvGlow,
          EditorEffectType.outroFog: l10n.videoEditorEffectShapeFogDensity,
          // The wiper wipes in the intro, and it snows in the outro.
          EditorEffectType.introWiper: l10n.videoEditorEffectShapeWipes,
          EditorEffectType.outroWiper: l10n.videoEditorEffectShapeFlakeSize,
          EditorEffectType.introScratchCard:
              l10n.videoEditorEffectShapeCoinSize,
          EditorEffectType.outroBalloons:
              l10n.videoEditorEffectShapeBalloonSize,
          EditorEffectType.introClouds: l10n.videoEditorEffectShapeCloudSize,
          EditorEffectType.outroPetals: l10n.videoEditorEffectShapePetalSize,
        };
        await tester.pumpWidget(buildWidget());
        for (final MapEntry(key: type, value: label) in labels.entries) {
          cubit.selectType(type);
          await tester.pumpAndSettle();

          expect(sliderLabel(tester), label);
        }

        // Any other effect keeps the slider's own label.
        cubit.selectType(EditorEffectType.snow);
        await tester.pumpAndSettle();
        expect(sliderLabel(tester), isNull);
      });
    });

    group('settings button', () {
      final settingsLabel = l10n.videoEditorEffectSettingsOpen;

      testWidgets('shows only for an effect with settings', (tester) async {
        cubit.selectType(EditorEffectType.introFade);
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(settingsLabel), findsNothing);

        for (final type in [
          const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
          EditorEffectType.shockwave,
          EditorEffectType.plasma,
          EditorEffectType.drops,
          // Every effect that can fade can follow the sound.
          EditorEffectType.tealOrange,
        ]) {
          cubit.selectType(type);
          await tester.pumpAndSettle();
          expect(
            find.bySemanticsLabel(settingsLabel),
            findsOneWidget,
            reason: type.name,
          );
        }
      });

      testWidgets('opens the settings, and closes them again', (tester) async {
        cubit.selectType(EditorEffectType.shockwave);
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(settingsLabel));
        await tester.pumpAndSettle();
        expect(cubit.state.showsSettings, isTrue);

        await tester.tap(find.bySemanticsLabel(settingsLabel));
        await tester.pumpAndSettle();
        expect(cubit.state.showsSettings, isFalse);
      });

      testWidgets('sits on the right just above the bar under the preview, '
          'clear of the slider', (tester) async {
        cubit.selectType(EditorEffectType.plasma);
        await tester.pumpWidget(buildWidget(height: 380));
        await tester.pumpAndSettle();

        final slider = tester.getRect(find.byType(VideoEditorVerticalSlider));
        final button = tester.getRect(find.bySemanticsLabel(settingsLabel));
        final controls = tester.getRect(
          find.byType(VideoEditorEffectsOverlayControls),
        );
        expect(button.top, greaterThan(slider.bottom));
        expect(controls.bottom - button.bottom, inInclusiveRange(8, 24));
        expect(controls.right - button.right, lessThanOrEqualTo(24));
        expect(tester.takeException(), isNull);
      });
    });

    group('favorite button', () {
      final addLabel = l10n.videoEditorEffectAddToFavorites(
        l10n.videoEditorEffectVhs,
      );
      final removeLabel = l10n.videoEditorEffectRemoveFromFavorites(
        l10n.videoEditorEffectVhs,
      );

      testWidgets('is hidden while no effect is picked', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel(addLabel), findsNothing);
      });

      testWidgets('stars the picked effect, and unstars it again, with a '
          'snack bar each time', (tester) async {
        cubit.selectType(const EditorEffectType.builtIn(VideoEffectType.vhs));
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        final added = l10n.videoEditorEffectAddedToFavorites(
          l10n.videoEditorEffectVhs,
        );
        final removed = l10n.videoEditorEffectRemovedFromFavorites(
          l10n.videoEditorEffectVhs,
        );

        await tester.tap(find.bySemanticsLabel(addLabel));
        await tester.pumpAndSettle();
        expect(shortcuts.state.favorites, const [
          EditorEffectType.builtIn(VideoEffectType.vhs),
        ]);
        expect(find.bySemanticsLabel(addLabel), findsNothing);
        expect(find.text(added), findsOneWidget);

        await tester.tap(find.bySemanticsLabel(removeLabel));
        await tester.pumpAndSettle();
        expect(shortcuts.state.favorites, isEmpty);
        expect(find.bySemanticsLabel(addLabel), findsOneWidget);
        expect(find.text(removed), findsOneWidget);
        expect(find.text(added), findsNothing);
      });

      /// Puts the favourites over a [_SlowStore] for this test.
      Future<_SlowStore> useSlowStore() async {
        final store = _SlowStore();
        final original = SharedPreferencesStorePlatform.instance;
        SharedPreferences.resetStatic();
        SharedPreferencesStorePlatform.instance = store;
        addTearDown(() {
          SharedPreferences.resetStatic();
          SharedPreferencesStorePlatform.instance = original;
        });
        await shortcuts.close();
        shortcuts = EffectShortcutsCubit(
          repository: EffectShortcutsRepository(
            await SharedPreferences.getInstance(),
          ),
        );
        return store;
      }

      testWidgets('says the star did not stick, and stays off, when it is not '
          'saved', (tester) async {
        final store = await useSlowStore();
        store.writesToTurnDown = 1;
        cubit.selectType(const EditorEffectType.builtIn(VideoEffectType.vhs));
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(addLabel));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorEffectFavoriteFailed), findsOneWidget);
        expect(
          find.text(
            l10n.videoEditorEffectAddedToFavorites(l10n.videoEditorEffectVhs),
          ),
          findsNothing,
        );
        expect(shortcuts.state.favorites, isEmpty);
        expect(find.bySemanticsLabel(addLabel), findsOneWidget);
      });

      testWidgets('stars and unstars on two taps before the first is saved, '
          'and says what the last one did', (tester) async {
        final store = await useSlowStore();
        cubit.selectType(const EditorEffectType.builtIn(VideoEffectType.vhs));
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        final gate = store.gate = Completer<void>();

        await tester.tap(find.bySemanticsLabel(addLabel));
        await tester.tap(find.bySemanticsLabel(addLabel));
        gate.complete();
        await tester.pumpAndSettle();

        expect(shortcuts.state.favorites, isEmpty);
        expect(
          find.text(
            l10n.videoEditorEffectRemovedFromFavorites(
              l10n.videoEditorEffectVhs,
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            l10n.videoEditorEffectAddedToFavorites(l10n.videoEditorEffectVhs),
          ),
          findsNothing,
        );
      });

      testWidgets('is a full-size tap target on the left, across from the '
          'settings', (tester) async {
        cubit.selectType(EditorEffectType.plasma);
        await tester.pumpWidget(buildWidget(height: 380));
        await tester.pumpAndSettle();

        final star = tester.getRect(
          find.bySemanticsLabel(
            l10n.videoEditorEffectAddToFavorites(l10n.videoEditorEffectPlasma),
          ),
        );
        final settings = tester.getRect(
          find.bySemanticsLabel(l10n.videoEditorEffectSettingsOpen),
        );
        expect(star.width, greaterThanOrEqualTo(kMinInteractiveDimension));
        expect(star.height, greaterThanOrEqualTo(kMinInteractiveDimension));
        expect(star.left, lessThanOrEqualTo(24));
        expect(star.bottom, moreOrLessEquals(settings.bottom));
      });
    });

    group('styles button', () {
      final stylesLabel = l10n.videoEditorEffectStylesTitle;

      Widget buildWithStyles(SavedEffectStyleRepository repository) =>
          ProviderScope(
            overrides: [
              savedEffectStyleRepositoryProvider.overrideWithValue(repository),
            ],
            child: buildWidget(),
          );

      testWidgets("takes the star's place while no effect is picked", (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWithStyles(_MockSavedEffectStyleRepository()),
        );
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel(stylesLabel), findsOneWidget);

        cubit.selectType(const EditorEffectType.builtIn(VideoEffectType.vhs));
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel(stylesLabel), findsNothing);
      });

      testWidgets('puts a picked style on the video in place of every effect, '
          'as one history entry, and closes the editor', (tester) async {
        final stateManager = editor.stateManager;
        // One this build cannot read, which only a style takes off the video.
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.effectsStateHistoryKey: [
            {
              'id': 'effect-new',
              'custom': {'id': 'divine.fromTheFuture'},
            },
          ],
        });
        final repository = _MockSavedEffectStyleRepository();
        when(repository.getStyles).thenAnswer(
          (_) async => [
            SavedEffectStyle(
              id: 'retro',
              name: 'Retro',
              style: EffectStyle(
                effects: [
                  EditorVideoEffect.of(
                    id: 'vhs',
                    type: const EditorEffectType.builtIn(VideoEffectType.vhs),
                    intensity: 0.4,
                  ),
                ],
              ),
              createdAt: DateTime(2026, 12, 9),
            ),
          ],
        );
        await tester.pumpWidget(buildWithStyles(repository));
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(stylesLabel));
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsLabel(
            RegExp(
              '^${RegExp.escape(l10n.videoEditorCaptionsSavedStyleApplySemanticLabel('Retro'))}',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final meta =
            verify(
                  () => editor.addHistory(meta: captureAny(named: 'meta')),
                ).captured.single
                as Map<String, dynamic>;
        expect(meta[VideoEditorConstants.effectsStateHistoryKey], [
          {
            'type': 'vhs',
            'intensity': 0.4,
            'startTime': null,
            'endTime': null,
            'id': 'effect-1',
          },
        ]);
        verify(
          () => mainBloc.add(const VideoEditorMainSubEditorClosed()),
        ).called(1);
        expect(cubit.state.isEditing, isFalse);
      });
    });

    group('at a large text size', () {
      // The preview left above the effects picker on a small phone, which
      // gets shorter as the picker grows with the text.
      Future<void> pumpAt(
        WidgetTester tester, {
        required double textScale,
        required double width,
        required double height,
        Locale locale = const Locale('en'),
      }) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pumpWidget(
          buildWidget(width: width, height: height, locale: locale),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('lays the preview notice over the preview, beside the '
          'slider', (tester) async {
        cubit.selectType(const EditorEffectType.builtIn(VideoEffectType.vhs));

        await pumpAt(tester, textScale: 1.5, width: 360, height: 300);

        // flutter_test cannot preview effects, so the notice always shows.
        final notice = tester.getRect(
          find.text(l10n.videoEditorChromaKeyPreviewUnavailable),
        );
        final slider = tester.getRect(find.byType(VideoEditorVerticalSlider));
        expect(slider.top, lessThan(notice.bottom));
        expect(slider.left, greaterThanOrEqualTo(notice.right));
      });
    });

    group('toolbar', () {
      testWidgets('done commits the picked effect as one history entry and '
          'closes the editor', (tester) async {
        cubit
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.glitch))
          ..setIntensity(0.5);
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(doneLabel));
        await tester.pump();

        final meta =
            verify(
                  () => editor.addHistory(meta: captureAny(named: 'meta')),
                ).captured.single
                as Map<String, dynamic>;
        expect(meta[VideoEditorConstants.effectsStateHistoryKey], [
          {
            'type': 'glitch',
            'intensity': 0.5,
            'startTime': null,
            'endTime': null,
            'id': 'effect-1',
          },
        ]);
        verify(
          () => mainBloc.add(const VideoEditorMainSubEditorClosed()),
        ).called(1);
        expect(cubit.state.isEditing, isFalse);
      });

      testWidgets('done puts the effect it added first among the recent '
          'effects', (tester) async {
        cubit.selectType(const EditorEffectType.builtIn(VideoEffectType.crt));
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(doneLabel));
        await tester.pumpAndSettle();

        expect(shortcuts.state.recent, const [
          EditorEffectType.builtIn(VideoEffectType.crt),
        ]);
      });

      testWidgets('done explains when a Time effect replaced another', (
        tester,
      ) async {
        cubit
          ..syncApplied([
            EditorVideoEffect.of(
              id: 'echo',
              type: EditorEffectType.echo,
              intensity: 0.5,
            ),
          ])
          ..selectType(EditorEffectType.timeWarp);
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(doneLabel));
        await tester.pump();

        expect(find.text(l10n.videoEditorEffectsTimeReplaced), findsOneWidget);
      });

      testWidgets('close discards the pick without touching the history', (
        tester,
      ) async {
        cubit.selectType(
          const EditorEffectType.builtIn(VideoEffectType.pixelate),
        );
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(closeLabel));
        await tester.pump();

        verifyNever(() => editor.addHistory(meta: any(named: 'meta')));
        verify(
          () => mainBloc.add(const VideoEditorMainSubEditorClosed()),
        ).called(1);
        expect(cubit.state.isEditing, isFalse);
        expect(cubit.state.previewEffects, isEmpty);
        await tester.pumpAndSettle();
        expect(shortcuts.state.recent, isEmpty);
      });
    });
  });
}
