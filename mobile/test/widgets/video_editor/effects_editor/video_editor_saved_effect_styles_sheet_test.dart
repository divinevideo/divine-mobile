// ABOUTME: Tests for the effect styles sheet: the save / apply / rename / delete
// ABOUTME: / reorder flows, the loading states and the ready-made styles.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/saved_effect_styles/saved_effect_styles_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/ready_made_effect_style.dart';
import 'package:openvine/models/video_editor/saved_effect_style.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/saved_effect_style_repository_provider.dart';
import 'package:openvine/repositories/saved_effect_style_repository.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_saved_effect_styles_sheet.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/saved_style_name_prompt.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorVideo, VideoEffectType;

import '../../../helpers/fake_effect_catalog.dart';

class _MockSavedEffectStyleRepository extends Mock
    implements SavedEffectStyleRepository {}

class _Clips extends ClipManagerNotifier {
  _Clips(this._clips);

  final List<DivineVideoClip> _clips;

  @override
  ClipManagerState build() => ClipManagerState(clips: _clips);
}

class _MockSavedEffectStylesCubit extends MockCubit<SavedEffectStylesState>
    implements SavedEffectStylesCubit {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  EditorVideoEffect builtIn(String id, VideoEffectType type) =>
      EditorVideoEffect.of(
        id: id,
        type: EditorEffectType.builtIn(type),
        intensity: 0.5,
      );

  final current = EffectStyle(
    effects: [
      builtIn('glitch', VideoEffectType.glitch),
      builtIn('vhs', VideoEffectType.vhs),
    ],
    videoEnd: const Duration(seconds: 6),
  );
  final retro = EffectStyle(
    effects: [builtIn('vhs', VideoEffectType.vhs)],
    videoEnd: const Duration(seconds: 4),
  );

  SavedEffectStyle saved(String id, String name) => SavedEffectStyle(
    id: id,
    name: name,
    style: retro,
    createdAt: DateTime(2026, 12, 9),
  );

  DivineVideoClip clip(String id) => DivineVideoClip(
    id: id,
    video: EditorVideo.file('/no/such/$id.mp4'),
    duration: const Duration(seconds: 3),
    recordedAt: DateTime(2026, 12, 2),
    thumbnailPath: '/no/such/$id.jpg',
    targetAspectRatio: model.AspectRatio.vertical,
    originalAspectRatio: 9 / 16,
  );

  group(SavedEffectStylesSheetView, () {
    late _MockSavedEffectStyleRepository repository;
    late SavedEffectStylesCubit cubit;
    late FakeEffectCatalog published;
    late EffectCatalogCubit effectCatalog;

    setUpAll(() {
      registerFallbackValue(current);
    });

    setUp(() {
      repository = _MockSavedEffectStyleRepository();
      cubit = SavedEffectStylesCubit(repository: repository);
      published = FakeEffectCatalog();
      effectCatalog = EffectCatalogCubit(
        repository: published,
        shaderCheck: FakeShaderCheck(),
      );
    });

    tearDown(() async {
      await cubit.close();
      await effectCatalog.close();
    });

    /// Pushes the view as a route from a button, so a tapped style pops back
    /// out as the route result the way it does from the real sheet.
    Future<EffectStyle? Function()> pumpView(
      WidgetTester tester, {
      EffectStyle? currentStyle,
      SavedEffectStylesCubit? cubitOverride,
      Size size = const Size(1080, 2400),
      Locale locale = const Locale('en'),
      String? thumbnailPath,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      EffectStyle? result;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<EffectStyle>(
                    MaterialPageRoute(
                      builder: (_) => MultiBlocProvider(
                        providers: [
                          BlocProvider<SavedEffectStylesCubit>.value(
                            value: cubitOverride ?? cubit,
                          ),
                          BlocProvider.value(value: effectCatalog),
                        ],
                        child: Scaffold(
                          body: SavedEffectStylesSheetView(
                            currentStyle: currentStyle ?? current,
                            thumbnailPath: thumbnailPath,
                          ),
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return () => result;
    }

    // The row reads its apply label, then the effects it holds.
    Finder applyRow(String name) => find.bySemanticsLabel(
      RegExp(
        '^${RegExp.escape(l10n.videoEditorCaptionsSavedStyleApplySemanticLabel(name))}\n',
      ),
    );

    Finder saveButton() => find.ancestor(
      of: find.text(l10n.videoEditorEffectStylesSaveCurrent),
      matching: find.byType(DivineButton),
    );

    Finder readyMadeTile(String name) => find.bySemanticsLabel(
      l10n.videoEditorCaptionsSavedStyleApplySemanticLabel(name),
    );

    final readyMadeNames = {
      ReadyMadeEffectStyle.homeVideo: l10n.videoEditorEffectStyleHomeVideo,
      ReadyMadeEffectStyle.silentMovie: l10n.videoEditorEffectStyleSilentMovie,
      ReadyMadeEffectStyle.daydream: l10n.videoEditorEffectStyleDaydream,
      ReadyMadeEffectStyle.summerEvening:
          l10n.videoEditorEffectStyleSummerEvening,
      ReadyMadeEffectStyle.clubNight: l10n.videoEditorEffectStyleClubNight,
      ReadyMadeEffectStyle.neonRain: l10n.videoEditorEffectStyleNeonRain,
      ReadyMadeEffectStyle.hauntedNight:
          l10n.videoEditorEffectStyleHauntedNight,
      ReadyMadeEffectStyle.comicAction: l10n.videoEditorEffectStyleComicAction,
    };

    group('renders', () {
      testWidgets('every ready-made style before anything is saved', (
        tester,
      ) async {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();

        await pumpView(tester, currentStyle: const EffectStyle(effects: []));

        for (final name in readyMadeNames.values) {
          expect(readyMadeTile(name), findsOneWidget, reason: name);
          expect(find.text(name), findsOneWidget, reason: name);
        }
        // Nothing on the video that applying one would replace.
        expect(
          find.text(l10n.videoEditorEffectStylesApplyReplaces),
          findsNothing,
        );
      });

      testWidgets('the ready-made styles below the saved ones', (
        tester,
      ) async {
        when(() => repository.getStyles()).thenAnswer(
          (_) async => [saved('a', 'Retro'), saved('b', 'Neon')],
        );
        await cubit.load();

        await pumpView(tester);

        final heading = tester.getTopLeft(
          find.text(l10n.videoEditorEffectStylesReadyMade),
        );
        expect(
          tester.getBottomLeft(applyRow('Neon')).dy,
          lessThanOrEqualTo(heading.dy),
        );
        expect(
          tester
              .getTopLeft(readyMadeTile(l10n.videoEditorEffectStyleHomeVideo))
              .dy,
          greaterThan(heading.dy),
        );
      });

      testWidgets("the ready-made styles on the video's picture", (
        tester,
      ) async {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();

        await pumpView(tester, thumbnailPath: '/no/such/thumbnail.jpg');

        final previews = tester
            .widgetList<EffectStylePreview>(find.byType(EffectStylePreview))
            .toList();
        expect(
          [for (final preview in previews) preview.style],
          [for (final style in ReadyMadeEffectStyle.values) style.style],
        );
        expect(
          {for (final preview in previews) preview.path},
          {'/no/such/thumbnail.jpg'},
        );
      });

      testWidgets('no name of a ready-made style broken inside a word, on a '
          'small phone in a language with long words', (tester) async {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();

        await pumpView(
          tester,
          size: const Size(360, 1600),
          locale: const Locale('de'),
        );

        final context = tester.element(find.byType(SavedEffectStylesSheetView));
        for (final style in ReadyMadeEffectStyle.values) {
          final name = readyMadeEffectStyleName(context, style);
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(name),
              matching: find.byType(RichText),
            ),
          );
          expect(
            paragraph.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(paragraph.constraints.maxWidth),
            reason: name,
          );
        }
      });

      testWidgets('the whole name of a ready-made style that takes three lines '
          'at a larger text size', (tester) async {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();
        tester.platformDispatcher.textScaleFactorTestValue = 1.15;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await pumpView(
          tester,
          size: const Size(390, 1600),
          locale: const Locale('tr'),
        );

        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(
              lookupAppLocalizations(
                const Locale('tr'),
              ).videoEditorEffectStyleComicAction,
            ),
            matching: find.byType(RichText),
          ),
        );
        expect(
          paragraph.size.height,
          greaterThan(
            2.5 *
                paragraph.getFullHeightForCaret(const TextPosition(offset: 0)),
          ),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
      });

      testWidgets('the ready-made styles at the largest text size on a small '
          'phone', (tester) async {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await pumpView(tester, size: const Size(320, 1600));

        expect(tester.takeException(), isNull);
        expect(
          readyMadeTile(l10n.videoEditorEffectStyleHomeVideo),
          findsOneWidget,
        );
      });

      testWidgets('the empty note and what applying does', (tester) async {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();

        await pumpView(tester);

        expect(find.text(l10n.videoEditorEffectStylesEmpty), findsOneWidget);
        expect(
          find.text(l10n.videoEditorEffectStylesApplyReplaces),
          findsOneWidget,
        );
        expect(tester.widget<DivineButton>(saveButton()).onPressed, isNotNull);
      });

      testWidgets('nothing to save on a video without effects', (
        tester,
      ) async {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();

        await pumpView(tester, currentStyle: const EffectStyle(effects: []));

        expect(
          find.text(l10n.videoEditorEffectStylesNothingToSave),
          findsOneWidget,
        );
        expect(tester.widget<DivineButton>(saveButton()).onPressed, isNull);
      });

      testWidgets('each saved style with the effects it holds', (
        tester,
      ) async {
        when(
          () => repository.getStyles(),
        ).thenAnswer((_) async => [saved('a', 'Retro')]);
        await cubit.load();

        await pumpView(tester);

        expect(
          find.bySemanticsLabel(
            '${l10n.videoEditorCaptionsSavedStyleApplySemanticLabel('Retro')}'
            '\n${l10n.videoEditorEffectVhs}',
          ),
          findsOneWidget,
        );
        expect(find.text('Retro'), findsOneWidget);
        expect(find.text(l10n.videoEditorEffectVhs), findsOneWidget);
        expect(find.text(l10n.videoEditorEffectStylesEmpty), findsNothing);
      });

      testWidgets('a retry when the styles could not be read', (tester) async {
        final failing = _MockSavedEffectStylesCubit();
        when(() => failing.state).thenReturn(
          const SavedEffectStylesState(
            status: SavedEffectStylesStatus.failure,
          ),
        );
        when(failing.load).thenAnswer((_) async {});
        await pumpView(tester, cubitOverride: failing);

        expect(
          find.text(l10n.videoEditorCaptionsSavedStylesLoadFailed),
          findsOneWidget,
        );
        await tester.tap(find.text(l10n.commonRetry));
        await tester.pumpAndSettle();

        verify(failing.load).called(1);
      });
    });

    group('mixes of the effect catalog', () {
      setUp(() {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
      });

      testWidgets('show behind the ones of the app once a new catalog is here, '
          'in the language of the app', (tester) async {
        final look = catalogLook();
        final mix = catalogMix(
          effects: [('divine.fireworks', 0.8), (look.id, 0.5)],
        );
        published.published = EffectCatalog(
          revision: 2,
          looks: [look],
          mixes: [mix],
        );
        await cubit.load();
        final result = await pumpView(
          tester,
          locale: const Locale('de'),
          thumbnailPath: '/no/such/thumbnail.jpg',
        );
        expect(find.text('Neujahr'), findsNothing);

        await effectCatalog.refresh();
        await tester.pumpAndSettle();

        final previews = tester
            .widgetList<EffectStylePreview>(find.byType(EffectStylePreview))
            .toList();
        expect(previews, hasLength(ReadyMadeEffectStyle.values.length + 1));
        // Its tile needs the color table of its look.
        expect(published.requestedTables, [look.tableHash]);

        await tester.tap(find.text('Neujahr'));
        await tester.pumpAndSettle();

        expect(result(), equals(previews.last.style));
        expect(
          [
            for (final effect in result()!.effects)
              (effect.type.name, effect.intensity),
          ],
          mix.effects.map((effect) => (effect.name, effect.strength)),
        );
      });

      testWidgets('stay away when they are withdrawn or need an effect this '
          'build does not have', (tester) async {
        published.stored = EffectCatalog(
          revision: 1,
          looks: const [],
          mixes: [
            catalogMix(names: const {'en': 'Offered'}),
            catalogMix(names: const {'en': 'Withdrawn'}, state: .retired),
            catalogMix(
              names: const {'en': 'Too new'},
              effects: const [('glow', 0.6), ('divine.later', 0.5)],
            ),
          ],
        );
        await effectCatalog.loadStored();
        await cubit.load();

        await pumpView(tester);

        expect(find.text('Offered'), findsOneWidget);
        expect(find.text('Withdrawn'), findsNothing);
        expect(find.text('Too new'), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('tapping a ready-made style pops the mix of that name as '
          'the result', (tester) async {
        expect(readyMadeNames.keys, ReadyMadeEffectStyle.values);
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();

        for (final MapEntry(key: style, value: name)
            in readyMadeNames.entries) {
          final result = await pumpView(tester);

          await tester.tap(readyMadeTile(name));
          await tester.pumpAndSettle();

          expect(result(), equals(style.style), reason: name);
          expect(find.byType(SavedEffectStylesSheetView), findsNothing);
        }
      });

      testWidgets('tapping a saved style pops it as the result', (
        tester,
      ) async {
        when(
          () => repository.getStyles(),
        ).thenAnswer((_) async => [saved('a', 'Retro')]);
        await cubit.load();
        final result = await pumpView(tester);

        await tester.tap(applyRow('Retro'));
        await tester.pumpAndSettle();

        expect(result(), equals(retro));
        expect(find.byType(SavedEffectStylesSheetView), findsNothing);
      });

      testWidgets("saves the video's effects under their names", (
        tester,
      ) async {
        final suggested =
            '${l10n.videoEditorEffectGlitch}, ${l10n.videoEditorEffectVhs}';
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        when(
          () => repository.save(
            rawName: any(named: 'rawName'),
            style: any(named: 'style'),
          ),
        ).thenAnswer((_) async {
          // The list reload after the save must show the new row.
          when(
            () => repository.getStyles(),
          ).thenAnswer((_) async => [saved('new', suggested)]);
          return saved('new', suggested);
        });
        await cubit.load();
        await pumpView(tester);

        await tester.tap(saveButton());
        await tester.pumpAndSettle();

        final field = tester.widget<DivineTextField>(
          find.byKey(savedStyleNameFieldKey),
        );
        expect(field.controller?.text, equals(suggested));

        await tester.tap(
          find.text(l10n.videoEditorCaptionsSavedStyleSaveAction),
        );
        await tester.pumpAndSettle();

        verify(
          () => repository.save(rawName: suggested, style: current),
        ).called(1);
        expect(applyRow(suggested), findsOneWidget);
      });

      testWidgets('renames a saved style through its menu', (tester) async {
        when(
          () => repository.getStyles(),
        ).thenAnswer((_) async => [saved('a', 'Retro')]);
        when(
          () => repository.rename(
            id: any(named: 'id'),
            rawName: any(named: 'rawName'),
          ),
        ).thenAnswer((_) async => true);
        await cubit.load();
        await pumpView(tester);

        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoEditorCaptionsSavedStyleOptionsSemanticLabel('Retro'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(l10n.videoEditorCaptionsSavedStyleRenameAction),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(savedStyleNameFieldKey), 'Neon');
        await tester.pump();
        await tester.tap(
          find.descendant(
            of: find.byType(DivineButton),
            matching: find.text(
              l10n.videoEditorCaptionsSavedStyleRenameAction,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verify(() => repository.rename(id: 'a', rawName: 'Neon')).called(1);
      });

      testWidgets('deletes a saved style after confirming that videos using '
          'it keep their effects', (tester) async {
        when(
          () => repository.getStyles(),
        ).thenAnswer((_) async => [saved('a', 'Retro')]);
        when(() => repository.delete(any())).thenAnswer((_) async => true);
        await cubit.load();
        await pumpView(tester);

        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoEditorCaptionsSavedStyleOptionsSemanticLabel('Retro'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.commonDelete));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoEditorEffectStyleDeleteConfirmMessage),
          findsOneWidget,
        );
        await tester.tap(
          find.descendant(
            of: find.byType(DivineButton),
            matching: find.text(l10n.commonDelete),
          ),
        );
        await tester.pumpAndSettle();

        verify(() => repository.delete('a')).called(1);
      });

      testWidgets('dragging a handle reorders and persists the order', (
        tester,
      ) async {
        when(
          () => repository.getStyles(),
        ).thenAnswer((_) async => [saved('a', 'Retro'), saved('b', 'Neon')]);
        when(() => repository.reorder(any())).thenAnswer((_) async {});
        await cubit.load();
        await pumpView(tester);

        final handle = find.byType(ReorderableDragStartListener).first;
        final rowHeight =
            tester.getCenter(applyRow('Neon')).dy -
            tester.getCenter(applyRow('Retro')).dy;

        // Step the pointer the way a finger travels: the list moves its gap
        // only while the dragged row passes a neighbour's midpoint.
        final gesture = await tester.startGesture(tester.getCenter(handle));
        await tester.pump();
        for (var step = 0; step < 10; step++) {
          await gesture.moveBy(Offset(0, rowHeight * 0.15));
          await tester.pump(const Duration(milliseconds: 20));
        }
        await gesture.up();
        await tester.pumpAndSettle();

        verify(() => repository.reorder(['b', 'a'])).called(1);
      });
    });
  });

  group(SavedEffectStylesSheetPage, () {
    late _MockSavedEffectStyleRepository repository;

    setUp(() {
      repository = _MockSavedEffectStyleRepository();
      when(repository.getStyles).thenAnswer((_) async => [saved('a', 'Retro')]);
    });

    Future<void> pumpPage(
      WidgetTester tester, {
      List<DivineVideoClip> clips = const [],
      DateStampDefaults? dateStamp,
    }) async {
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            savedEffectStyleRepositoryProvider.overrideWithValue(repository),
            clipManagerProvider.overrideWith(() => _Clips(clips)),
          ],
          child: MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MultiBlocProvider(
                providers: [emptyEffectCatalogProvider()],
                child: SavedEffectStylesSheetPage(
                  currentStyle: current,
                  dateStamp: dateStamp,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('loads the saved styles through the repository provider', (
      tester,
    ) async {
      await pumpPage(tester);

      verify(repository.getStyles).called(1);
      expect(find.text('Retro'), findsOneWidget);
    });

    testWidgets("shows the ready-made styles on the first clip's picture, "
        'with the day it was recorded', (tester) async {
      const dateStamp = DateStampDefaults(
        day: 20261202,
        layout: DateStampLayout.monthDayYearSlashes,
      );

      await pumpPage(
        tester,
        clips: [clip('first'), clip('second')],
        dateStamp: dateStamp,
      );

      final previews = tester
          .widgetList<EffectStylePreview>(find.byType(EffectStylePreview))
          .toList();
      expect(previews, hasLength(ReadyMadeEffectStyle.values.length));
      expect(
        {for (final preview in previews) (preview.path, preview.dateStamp)},
        {('/no/such/first.jpg', dateStamp)},
      );
    });
  });
}
