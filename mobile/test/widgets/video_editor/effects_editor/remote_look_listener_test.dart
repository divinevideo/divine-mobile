import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_editor/effects_editor/remote_look_listener.dart';

import '../../../helpers/fake_effect_catalog.dart';

/// Remembers the looks whose finished video was to be discarded.
class _FakeVideoEditorNotifier extends VideoEditorNotifier {
  Set<String> blocked = const {};

  @override
  VideoEditorProviderState build() => VideoEditorProviderState();

  @override
  void discardVideoWithBlockedLooks(Set<String> blocked) =>
      this.blocked = blocked;
}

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
    late _FakeVideoEditorNotifier videoEditor;

    Future<void> pump(WidgetTester tester, FakeEffectCatalog catalog) async {
      effects = VideoEditorEffectsCubit();
      looks = EffectCatalogCubit(repository: catalog);
      videoEditor = _FakeVideoEditorNotifier();
      addTearDown(effects.close);
      addTearDown(looks.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [videoEditorProvider.overrideWith(() => videoEditor)],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: [
                BlocProvider.value(value: effects),
                BlocProvider.value(value: looks),
              ],
              child: const Scaffold(
                body: RemoteLookListener(child: SizedBox()),
              ),
            ),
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
      expect(videoEditor.blocked, isEmpty);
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

    testWidgets('says that a look on the video was withdrawn and discards the '
        'video made with it, whichever comes first', (tester) async {
      final blocked = EffectCatalog(
        revision: 1,
        looks: [catalogLook(state: CatalogEntryState.blocked)],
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
        expect(videoEditor.blocked, {'divine.remoteLook.sunset'});
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('says so as well when only an export learns of it', (
      tester,
    ) async {
      final catalog = FakeEffectCatalog(
        stored: EffectCatalog(revision: 1, looks: [catalogLook()]),
        tables: {hash: '/looks/a.png'},
      );
      await pump(tester, catalog);
      await looks.loadStored();
      effects.syncApplied([sunset]);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      catalog.published = EffectCatalog(
        revision: 2,
        looks: [catalogLook(state: CatalogEntryState.blocked)],
      );
      await catalog.currentCatalog();
      await tester.pumpAndSettle();

      expect(find.text(l10n.videoEditorLookBlocked), findsOneWidget);
      expect(videoEditor.blocked, {'divine.remoteLook.sunset'});
    });

    testWidgets('loads no table of a withdrawn look and offers no retry for '
        'it', (tester) async {
      final catalog = FakeEffectCatalog(
        stored: EffectCatalog(
          revision: 1,
          looks: [catalogLook(state: CatalogEntryState.blocked)],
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
          looks: [catalogLook(state: CatalogEntryState.blocked)],
        ),
        tables: {hash: '/looks/a.png'},
      );
      await pump(tester, catalog);
      await looks.loadStored();
      effects.syncApplied([sunset]);
      await tester.pumpAndSettle();
      expect(looks.state.tablePaths, isEmpty);

      catalog.published = EffectCatalog(revision: 2, looks: [catalogLook()]);
      await looks.refresh();
      await tester.pumpAndSettle();

      expect(looks.state.tablePaths, {hash: '/looks/a.png'});
    });

    testWidgets('asks for a new catalog once a draft opens with a look', (
      tester,
    ) async {
      await pump(
        tester,
        FakeEffectCatalog(
          stored: EffectCatalog(revision: 1, looks: [catalogLook()]),
          published: EffectCatalog(
            revision: 2,
            looks: [catalogLook(state: CatalogEntryState.blocked)],
          ),
          tables: {hash: '/looks/a.png'},
        ),
      );
      await looks.loadStored();

      effects.syncApplied([sunset]);
      await tester.pumpAndSettle();

      expect(find.text(l10n.videoEditorLookBlocked), findsOneWidget);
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
