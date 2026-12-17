// ABOUTME: Widget tests for the parts of ListsGallery its two users share.
// ABOUTME: Covers where a gallery page may be built.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/lists_gallery.dart';

void main() {
  group(ListsGallery, () {
    group('renders', () {
      testWidgets('a page outside a gallery names the gallery it needs', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ListsGalleryPage(
              sliverBuilder: (_, _) => const SliverToBoxAdapter(),
            ),
          ),
        );

        expect(
          tester.takeException(),
          isA<FlutterError>().having(
            (error) => error.message,
            'message',
            contains('must be inside a ListsGallery'),
          ),
        );
      });
    });
  });
}
