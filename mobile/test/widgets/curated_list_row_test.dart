// ABOUTME: Tests for CuratedListRow: which image covers a list, and that the
// ABOUTME: episode chosen to cover a series goes through the viewer's settings.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/widgets/curated_list_row.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

final String _creator = testPubkeyFromSeed(1);
const _imageUrl = 'https://example.com/saved.jpg';
const _thumbnailUrl = 'https://example.com/resolved.jpg';

CuratedList _series({String? chosen, List<String> thumbnails = const []}) =>
    CuratedList(
      id: 'story',
      name: 'Story',
      videoEventIds: ['34236:$_creator:one', '34236:$_creator:two'],
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      imageUrl: _imageUrl,
      thumbnailEventId: chosen,
      thumbnailUrls: thumbnails,
      preservedTags: const [
        ['series', 'true'],
      ],
    );

void main() {
  group(CuratedListRow, () {
    setUp(() => debugImageCacheOverride = createMockMediaCacheManager());
    tearDown(() => debugImageCacheOverride = null);

    Future<String?> coverOf(WidgetTester tester, CuratedList list) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(
            body: CuratedListRow(list: list, onTap: () {}),
          ),
        ),
      );
      await tester.pump();
      final image = find.byType(VineCachedImage);
      return image.evaluate().isEmpty
          ? null
          : tester.widget<VineCachedImage>(image.first).imageUrl;
    }

    testWidgets('is covered by its own image before a thumbnail', (
      tester,
    ) async {
      expect(
        await coverOf(tester, _series(thumbnails: [_thumbnailUrl])),
        equals(_imageUrl),
      );
    });

    testWidgets('is covered by the thumbnail of a chosen episode', (
      tester,
    ) async {
      final list = _series(
        chosen: '34236:$_creator:two',
        thumbnails: [_thumbnailUrl],
      ).copyWith(pubkey: _creator);

      expect(await coverOf(tester, list), equals(_thumbnailUrl));
    });

    testWidgets('keeps the saved image of a chosen episode off screen while '
        'its thumbnail is withheld', (tester) async {
      final list = _series(
        chosen: '34236:$_creator:two',
      ).copyWith(pubkey: _creator);

      expect(await coverOf(tester, list), isNull);
    });
  });
}
