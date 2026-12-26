// ABOUTME: Unit tests for the newest-first order of the viewer's own lists
// ABOUTME: and for leaving out the series the shelf shows.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/widgets/profile/profile_list_order.dart';

final String _owner = 'a' * 64;

CuratedList _video(
  String id,
  DateTime createdAt, {
  bool series = false,
  bool withEpisode = false,
  bool isPublic = true,
}) => CuratedList(
  id: id,
  name: id,
  pubkey: series ? _owner : null,
  videoEventIds: withEpisode ? ['34236:$_owner:$id-ep-1'] : const [],
  isPublic: isPublic,
  createdAt: createdAt,
  updatedAt: createdAt,
  preservedTags: [
    if (series) ['series', 'true'],
  ],
);

UserList _people(String id, DateTime createdAt) => UserList(
  id: id,
  name: id,
  pubkeys: const [],
  createdAt: createdAt,
  updatedAt: createdAt,
);

void main() {
  group('newestPeopleLists', () {
    test('puts the newest list first', () {
      final lists = newestPeopleLists([
        _people('middle', DateTime(2026, 2)),
        _people('oldest', DateTime(2026)),
        _people('newest', DateTime(2026, 3)),
      ]);

      expect(lists.map((list) => list.id), ['newest', 'middle', 'oldest']);
    });

    test('keeps source order for equal timestamps', () {
      final at = DateTime(2026, 5);
      // Up to 32 items List.sort insertion-sorts, which keeps equal items in
      // order anyway.
      final ids = [for (var i = 0; i < 40; i++) 'p$i'];

      expect(
        newestPeopleLists([for (final id in ids) _people(id, at)]).map(
          (list) => list.id,
        ),
        ids,
      );
    });
  });

  group('newestVideoListsOffShelf', () {
    test('puts the newest list first', () {
      final lists = newestVideoListsOffShelf([
        _video('oldest', DateTime(2026)),
        _video('newest', DateTime(2026, 4)),
      ]);

      expect(lists.map((list) => list.id), ['newest', 'oldest']);
    });

    test('keeps source order for equal timestamps', () {
      final at = DateTime(2026, 5);
      // Up to 32 items List.sort insertion-sorts, which keeps equal items in
      // order anyway.
      final ids = [for (var i = 0; i < 40; i++) 'v$i'];

      expect(
        newestVideoListsOffShelf([for (final id in ids) _video(id, at)]).map(
          (list) => list.id,
        ),
        ids,
      );
    });

    group('seriesOnShelf', () {
      final at = DateTime(2026, 7);
      final videoLists = [
        _video('plain', at),
        _video('story', at, series: true, withEpisode: true),
      ];

      test('keeps series by default', () {
        expect(newestVideoListsOffShelf(videoLists).map((list) => list.id), [
          'plain',
          'story',
        ]);
      });

      test('leaves out the series the shelf shows and keeps every other', () {
        final lists = newestVideoListsOffShelf(
          [
            ...videoLists,
            _video('new-story', at, series: true, withEpisode: true),
          ],
          seriesOnShelf: {'story'},
        );

        expect(lists.map((list) => list.id), ['plain', 'new-story']);
      });

      test('keeps a list no longer marked a series while the shelf still '
          'shows it', () {
        final lists = newestVideoListsOffShelf(
          [_video('plain', at)],
          seriesOnShelf: {'plain'},
        );

        expect(lists.map((list) => list.id), ['plain']);
      });
    });
  });
}
