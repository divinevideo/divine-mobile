// ABOUTME: Widget tests for the DM composer's attach sheet: one tile per
// ABOUTME: offered source, and the sheet resolving to the tile tapped.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_attach_sheet.dart';

import '../../../../helpers/test_provider_overrides.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(DmAttachSheet, () {
    late DmAttachSource? picked;

    Future<void> openSheet(
      WidgetTester tester, {
      List<DmAttachSource> sources = DmAttachSource.values,
    }) async {
      picked = null;
      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () async {
                    picked = await DmAttachSheet.show(
                      context,
                      sources: sources,
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    group('renders', () {
      testWidgets('a named tile for each source, above the reuse notice', (
        tester,
      ) async {
        await openSheet(tester);

        expect(find.text(l10n.videoEditorCameraLabel), findsOneWidget);
        expect(find.text(l10n.dmAttachGallery), findsOneWidget);
        expect(find.text(l10n.libraryTabClips), findsOneWidget);
        expect(find.text(l10n.libraryTabDrafts), findsOneWidget);
        expect(find.text(l10n.dmAttachReuseNotice), findsOneWidget);
      });

      testWidgets('describes each tile in full to screen readers', (
        tester,
      ) async {
        await openSheet(tester);

        expect(find.bySemanticsLabel(l10n.dmAttachRecordVideo), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.dmAttachVideoFromGallery),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(l10n.dmAttachClipFromLibrary),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(l10n.dmAttachDraftFromLibrary),
          findsOneWidget,
        );
      });

      testWidgets('offers only the sources it is given', (tester) async {
        await openSheet(tester, sources: const [DmAttachSource.gallery]);

        expect(find.bySemanticsIdentifier('dm_attach_gallery'), findsOneWidget);
        expect(find.bySemanticsIdentifier('dm_attach_camera'), findsNothing);
        expect(
          find.bySemanticsIdentifier('dm_attach_clipLibrary'),
          findsNothing,
        );
        expect(find.bySemanticsIdentifier('dm_attach_draft'), findsNothing);
      });
    });

    group('interactions', () {
      for (final source in DmAttachSource.values) {
        testWidgets('tapping ${source.name} closes the sheet with it', (
          tester,
        ) async {
          await openSheet(tester);

          await tester.tap(
            find.bySemanticsIdentifier('dm_attach_${source.name}'),
          );
          await tester.pumpAndSettle();

          expect(picked, equals(source));
          expect(find.text(l10n.dmAttachReuseNotice), findsNothing);
        });
      }
    });
  });
}
