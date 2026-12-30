import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/widgets/video_editor/effects_editor/remote_look_listener.dart';

import '../../../helpers/fake_effect_catalog.dart';

void main() {
  group(RemoteLookListener, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final hash = 'a' * 64;
    final sunset = EditorVideoEffect.of(
      id: 'sunset-1',
      type: const EditorEffectType.custom('divine.remoteLook.sunset'),
      intensity: 1,
      remoteLook: RemoteLook(version: 1, tableHash: hash),
    );

    late VideoEditorEffectsCubit effects;
    late EffectCatalogCubit looks;

    Future<void> pump(WidgetTester tester, FakeEffectCatalog catalog) async {
      effects = VideoEditorEffectsCubit();
      looks = EffectCatalogCubit(repository: catalog);
      addTearDown(effects.close);
      addTearDown(looks.close);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: effects),
              BlocProvider.value(value: looks),
            ],
            child: const Scaffold(body: RemoteLookListener(child: SizedBox())),
          ),
        ),
      );
    }

    testWidgets('loads the table of a look on the video without a word', (
      tester,
    ) async {
      await pump(tester, FakeEffectCatalog(tables: {hash: '/looks/a.png'}));

      effects.syncApplied([sunset]);
      await tester.pumpAndSettle();

      expect(looks.state.tablePaths, {hash: '/looks/a.png'});
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('says when it does not download, and tries again on Retry', (
      tester,
    ) async {
      final catalog = FakeEffectCatalog();
      await pump(tester, catalog);
      effects.syncApplied([sunset]);
      await tester.pumpAndSettle();
      expect(find.text(l10n.videoEditorLookDownloadFailed), findsOneWidget);

      catalog.tables[hash] = '/looks/a.png';
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(looks.state.tablePaths, {hash: '/looks/a.png'});
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('says nothing about a table only the picker asked for', (
      tester,
    ) async {
      await pump(tester, FakeEffectCatalog());

      await looks.keepTable(hash);
      await tester.pumpAndSettle();

      expect(looks.state.failedTables, {hash});
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('says that a look on the video was withdrawn, whichever comes '
        'first', (tester) async {
      final blocked = EffectCatalog(
        revision: 1,
        looks: [catalogLook(state: CatalogLookState.blocked)],
      );
      for (final looksFirst in [true, false]) {
        await pump(
          tester,
          FakeEffectCatalog(stored: blocked, tables: {hash: '/looks/a.png'}),
        );

        if (looksFirst) await looks.loadStored();
        effects.syncApplied([sunset]);
        await tester.pumpAndSettle();
        if (!looksFirst) await looks.loadStored();
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorLookBlocked), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('loads no table of a withdrawn look and offers no retry for '
        'it', (tester) async {
      final catalog = FakeEffectCatalog(
        stored: EffectCatalog(
          revision: 1,
          looks: [catalogLook(state: CatalogLookState.blocked)],
        ),
      );
      await pump(tester, catalog);
      await looks.loadStored();

      effects.syncApplied([sunset]);
      await tester.pumpAndSettle();

      expect(catalog.requestedTables, isEmpty);
      expect(find.text(l10n.videoEditorLookBlocked), findsOneWidget);
      expect(find.text(l10n.videoEditorLookDownloadFailed), findsNothing);
    });

    testWidgets('loads the table of a look on the video once a newer catalog '
        'lists it again', (tester) async {
      final catalog = FakeEffectCatalog(
        stored: EffectCatalog(
          revision: 1,
          looks: [catalogLook(state: CatalogLookState.blocked)],
        ),
        published: EffectCatalog(revision: 2, looks: [catalogLook()]),
        tables: {hash: '/looks/a.png'},
      );
      await pump(tester, catalog);
      await looks.loadStored();
      effects.syncApplied([sunset]);
      await tester.pumpAndSettle();
      expect(looks.state.tablePaths, isEmpty);

      await looks.refresh();
      await tester.pumpAndSettle();

      expect(looks.state.tablePaths, {hash: '/looks/a.png'});
    });

    testWidgets('asks for a new catalog once the picker opens', (tester) async {
      final published = EffectCatalog(revision: 2, looks: [catalogLook()]);
      await pump(tester, FakeEffectCatalog(published: published));
      await tester.pumpAndSettle();
      expect(looks.state.catalog, isNull);

      effects.startEditing();
      await tester.pumpAndSettle();

      expect(looks.state.catalog, published);
    });
  });
}
