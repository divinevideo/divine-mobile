// ABOUTME: Tests for the effect styles sheet: the save / apply / rename / delete
// ABOUTME: / reorder flows, the loading states and the ready-made styles.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/saved_effect_styles/saved_effect_styles_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/ready_made_effect_style.dart';
import 'package:openvine/models/video_editor/saved_effect_style.dart';
import 'package:openvine/providers/saved_effect_style_repository_provider.dart';
import 'package:openvine/repositories/saved_effect_style_repository.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_saved_effect_styles_sheet.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/saved_style_name_prompt.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoEffectType;

class _MockSavedEffectStyleRepository extends Mock
    implements SavedEffectStyleRepository {}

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

  group(SavedEffectStylesSheetView, () {
    late _MockSavedEffectStyleRepository repository;
    late SavedEffectStylesCubit cubit;

    setUpAll(() {
      registerFallbackValue(current);
    });

    setUp(() {
      repository = _MockSavedEffectStyleRepository();
      cubit = SavedEffectStylesCubit(repository: repository);
    });

    tearDown(() => cubit.close());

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
                      builder: (_) =>
                          BlocProvider<SavedEffectStylesCubit>.value(
                            value: cubitOverride ?? cubit,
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

    group('renders', () {
      testWidgets('every ready-made style before anything is saved', (
        tester,
      ) async {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();

        await pumpView(tester, currentStyle: const EffectStyle(effects: []));

        final context = tester.element(find.byType(SavedEffectStylesSheetView));
        final names = {
          for (final style in ReadyMadeEffectStyle.values)
            readyMadeEffectStyleName(context, style),
        };
        expect(names, hasLength(ReadyMadeEffectStyle.values.length));
        for (final name in names) {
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
          expect(paragraph.didExceedMaxLines, isFalse, reason: name);
        }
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

    group('interactions', () {
      testWidgets('tapping a ready-made style pops it as the result', (
        tester,
      ) async {
        when(() => repository.getStyles()).thenAnswer((_) async => []);
        await cubit.load();
        final result = await pumpView(tester);

        await tester.tap(
          readyMadeTile(l10n.videoEditorEffectStyleNeonRain),
        );
        await tester.pumpAndSettle();

        expect(result(), equals(ReadyMadeEffectStyle.neonRain.style));
        expect(find.byType(SavedEffectStylesSheetView), findsNothing);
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
    testWidgets('loads the saved styles through the repository provider', (
      tester,
    ) async {
      final repository = _MockSavedEffectStyleRepository();
      when(repository.getStyles).thenAnswer((_) async => [saved('a', 'Retro')]);
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            savedEffectStyleRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SavedEffectStylesSheetPage(currentStyle: current),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      verify(repository.getStyles).called(1);
      expect(find.text('Retro'), findsOneWidget);
    });
  });
}
