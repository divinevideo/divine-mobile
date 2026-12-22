// ABOUTME: Tests for the chroma-key backdrop clip picker: it hands back the
// ABOUTME: file a library clip plays, following bakes that land while open.

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/video_clip_import_provider.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/video_clip_import_service.dart';
import 'package:openvine/widgets/video_editor/chroma_key/chroma_key_clip_picker_sheet.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:shared_preferences/shared_preferences.dart';

class _MockClipLibraryService extends Mock implements ClipLibraryService {}

class _MockVideoClipImportService extends Mock
    implements VideoClipImportService {}

/// A clip manager whose library revision moves the way a bake landing in the
/// library moves it.
class _BakingClipManager extends ClipManagerNotifier {
  @override
  ClipManagerState build() => ClipManagerState();

  void landBake() =>
      state = state.copyWith(libraryRevision: state.libraryRevision + 1);
}

void main() {
  group('showChromaKeyClipPicker', () {
    late Directory tmp;
    late _MockClipLibraryService library;
    late SharedPreferences prefs;

    setUp(() async {
      tmp = Directory.systemTemp.createTempSync('chroma_key_clip_picker');
      library = _MockClipLibraryService();
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    tearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });

    DivineVideoClip take(String path) => DivineVideoClip(
      id: 'take',
      video: EditorVideo.file(path),
      duration: const Duration(seconds: 2),
      recordedAt: DateTime(2024),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
    );

    testWidgets('hands back the keyed file of a take baked while it is open', (
      tester,
    ) async {
      final raw = File('${tmp.path}/raw.mp4')..writeAsStringSync('raw');
      final keyed = File('${tmp.path}/keyed.mp4')..writeAsStringSync('keyed');
      var baked = false;
      when(
        () => library.getAllClips(),
      ).thenAnswer((_) async => [take(baked ? keyed.path : raw.path)]);
      when(() => library.recoverMissingAssets(any())).thenAnswer(
        (invocation) async =>
            invocation.positionalArguments.first as List<DivineVideoClip>,
      );
      when(() => library.getCategories()).thenAnswer((_) async => []);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipLibraryServiceProvider.overrideWithValue(library),
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(_BakingClipManager.new),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: SizedBox.expand()),
          ),
        ),
      );

      final host = tester.element(find.byType(Scaffold));
      String? picked;
      unawaited(
        showChromaKeyClipPicker(host).then((path) => picked = path),
      );
      await tester.pumpAndSettle();

      // The take's keyed file lands while the picker is showing its raw one.
      baked = true;
      (ProviderScope.containerOf(
        host,
      ).read(clipManagerProvider.notifier) as _BakingClipManager).landBake();
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(GridView),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pumpAndSettle();

      expect(picked, keyed.path);
    });

    testWidgets('does not hand back an import without a camera proof', (
      tester,
    ) async {
      final file = File('${tmp.path}/import.mp4')..writeAsStringSync('video');
      final imported = take(file.path).copyWith(id: 'video_earlier');
      final importService = _MockVideoClipImportService();
      when(() => importService.checkImportedClip(imported)).thenAnswer(
        (_) async => const VideoClipImportFailure(
          VideoClipImportFailureReason.noCameraProof,
        ),
      );
      when(() => library.getAllClips()).thenAnswer((_) async => [imported]);
      when(
        () => library.recoverMissingAssets(any()),
      ).thenAnswer((_) async => [imported]);
      when(() => library.getCategories()).thenAnswer((_) async => []);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipLibraryServiceProvider.overrideWithValue(library),
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(_BakingClipManager.new),
            videoClipImportServiceProvider.overrideWithValue(importService),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: SizedBox.expand()),
          ),
        ),
      );
      var closed = false;
      unawaited(
        showChromaKeyClipPicker(
          tester.element(find.byType(Scaffold)),
        ).then((_) => closed = true),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(GridView),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.libraryClipNoCameraProof), findsOneWidget);
      expect(closed, isFalse);
    });

    group('while an import is being checked', () {
      const screen = Key('screen under the picker');
      late Completer<VideoClipImportResult> check;
      late DivineVideoClip imported;

      /// Opens the picker above a pushed screen and picks [imported].
      Future<void> pickImport(WidgetTester tester) async {
        final file = File('${tmp.path}/import.mp4')..writeAsStringSync('video');
        imported = take(file.path).copyWith(id: 'video_earlier');
        check = Completer();
        final importService = _MockVideoClipImportService();
        when(
          () => importService.checkImportedClip(imported),
        ).thenAnswer((_) => check.future);
        when(() => library.getAllClips()).thenAnswer((_) async => [imported]);
        when(
          () => library.recoverMissingAssets(any()),
        ).thenAnswer((_) async => [imported]);
        when(() => library.getCategories()).thenAnswer((_) async => []);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clipLibraryServiceProvider.overrideWithValue(library),
              sharedPreferencesProvider.overrideWithValue(prefs),
              clipManagerProvider.overrideWith(_BakingClipManager.new),
              videoClipImportServiceProvider.overrideWithValue(importService),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: SizedBox.expand()),
            ),
          ),
        );
        Navigator.of(tester.element(find.byType(Scaffold))).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                const Scaffold(key: screen, body: SizedBox.expand()),
          ),
        );
        await tester.pumpAndSettle();
        unawaited(showChromaKeyClipPicker(tester.element(find.byKey(screen))));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(GridView),
            matching: find.byType(InkWell),
          ),
        );
        await tester.pump();
      }

      testWidgets('says above the sheet that it could not be told', (
        tester,
      ) async {
        await pickImport(tester);

        check.complete(
          const VideoClipImportFailure(
            VideoClipImportFailureReason.downloadFailed,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.text(l10n.dmClipCheckUnavailable).hitTestable(),
          findsOneWidget,
        );
        expect(find.byType(GridView), findsOneWidget);
      });

      testWidgets('leaves the screen below open when the user goes back', (
        tester,
      ) async {
        await pickImport(tester);

        Navigator.of(tester.element(find.byKey(screen))).pop();
        await tester.pump();
        check.complete(VideoClipImportSuccess(imported));
        await tester.pumpAndSettle();

        expect(find.byKey(screen), findsOneWidget);
      });
    });
  });
}
