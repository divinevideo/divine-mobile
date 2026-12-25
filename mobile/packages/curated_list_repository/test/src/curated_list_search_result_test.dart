import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:models/models.dart';
import 'package:test/test.dart';

void main() {
  group(CuratedListDiscoveryPage, () {
    final list = CuratedListSearchResult(
      CuratedList(
        id: 'dance',
        name: 'Dance',
        videoEventIds: const [],
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    );

    test('has more when it names a next page', () {
      expect(
        CuratedListDiscoveryPage(lists: [list], nextCursor: 'n').hasMore,
        isTrue,
      );
      expect(CuratedListDiscoveryPage(lists: [list]).hasMore, isFalse);
    });

    test('equals a page with the same lists and cursor', () {
      expect(
        CuratedListDiscoveryPage(lists: [list], nextCursor: 'n'),
        equals(CuratedListDiscoveryPage(lists: [list], nextCursor: 'n')),
      );
      expect(
        CuratedListDiscoveryPage(lists: [list], nextCursor: 'n'),
        isNot(equals(CuratedListDiscoveryPage(lists: [list]))),
      );
    });
  });
}
