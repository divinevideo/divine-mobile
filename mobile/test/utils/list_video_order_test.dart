// ABOUTME: Tests putting a curated list's resolved videos back into the
// ABOUTME: list's own order, by event id and by author and d-tag, and
// ABOUTME: picking out and numbering a series' episodes.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/utils/list_video_order.dart';

import '../helpers/test_pubkeys.dart';

final String _author = testPubkeyFromSeed(1);
final String _other = testPubkeyFromSeed(2);
final String _eventId = 'e' * 64;

VideoEvent _video({
  required String id,
  String? pubkey,
  String? dTag,
  String? vineId,
  int? eventKind,
}) => VideoEvent(
  id: id,
  pubkey: pubkey ?? _author,
  createdAt: 1778120000,
  content: '',
  timestamp: DateTime.utc(2026, 11, 26),
  videoUrl: 'https://example.com/$id.mp4',
  vineId: vineId,
  eventKind: eventKind,
  rawTags: dTag == null ? const {} : {'d': dTag},
);

List<String> _ids(List<VideoEvent> videos) => [
  for (final video in videos) video.id,
];

void main() {
  group(ListVideoOrder, () {
    group('videosByEpisode', () {
      test('prefers an exact episode over a fallback in either order', () {
        final legacy = _video(id: 'legacy', eventKind: 34235, dTag: 'day:1');
        final exact = _video(id: 'exact', eventKind: 34236, dTag: 'day:1');
        final episode = '34236:$_author:day:1';

        for (final videos in [
          [legacy, exact],
          [exact, legacy],
        ]) {
          expect(ListVideoOrder.videosByEpisode(videos)[episode], same(exact));
        }
      });
    });

    group('sort', () {
      test('puts videos in the order the list names them', () {
        final order = ListVideoOrder([
          '34236:$_author:part-1',
          _eventId,
          '34236:$_author:part-3',
        ]);

        final sorted = order.sort([
          _video(id: 'third', dTag: 'part-3'),
          _video(id: _eventId),
          _video(id: 'first', dTag: 'part-1'),
        ]);

        expect(_ids(sorted), equals(['first', _eventId, 'third']));
      });

      test('places a late video at its list position, not at the end', () {
        final order = ListVideoOrder([
          '34236:$_author:part-1',
          '34236:$_author:part-2',
          '34236:$_author:part-3',
        ]);
        final cached = [
          _video(id: 'first', dTag: 'part-1'),
          _video(id: 'third', dTag: 'part-3'),
        ];

        final sorted = order.sort([
          ...cached,
          _video(id: 'second', dTag: 'part-2'),
        ]);

        expect(_ids(sorted), equals(['first', 'second', 'third']));
      });

      test('keeps a video no reference names after the rest', () {
        final order = ListVideoOrder(['34236:$_author:part-1']);

        final sorted = order.sort([
          _video(id: 'stray', dTag: 'elsewhere'),
          _video(id: 'first', dTag: 'part-1'),
          _video(id: 'stray-2', dTag: 'also-elsewhere'),
        ]);

        expect(_ids(sorted), equals(['first', 'stray', 'stray-2']));
      });

      test('matches an event id in any case', () {
        final order = ListVideoOrder([
          '34236:$_author:part-1',
          _eventId.toUpperCase(),
        ]);

        final sorted = order.sort([
          _video(id: _eventId),
          _video(id: 'first', dTag: 'part-1'),
        ]);

        expect(_ids(sorted), equals(['first', _eventId]));
      });

      test('does not take another author video at the same d-tag', () {
        final order = ListVideoOrder([
          '34236:$_author:part-2',
          '34236:$_author:part-1',
        ]);

        final sorted = order.sort([
          _video(id: 'theirs', pubkey: _other, dTag: 'part-1'),
          _video(id: 'second', dTag: 'part-2'),
        ]);

        expect(_ids(sorted), equals(['second', 'theirs']));
      });

      test('distinguishes video kinds with the same author and d-tag', () {
        final order = ListVideoOrder([
          '34236:$_author:shared',
          '34235:$_author:shared',
        ]);
        final sorted = order.sort([
          _video(id: 'normal', dTag: 'shared', eventKind: 34235),
          _video(id: 'short', dTag: 'shared', eventKind: 34236),
        ]);

        expect(_ids(sorted), equals(['short', 'normal']));
      });
    });

    group('positionOf', () {
      test('places a video by the d-tag the cache matched it on', () {
        final order = ListVideoOrder([
          '34236:$_author:first',
          '34236:$_author:legacy-vine',
        ]);

        expect(
          order.positionOf(_video(id: 'old', vineId: 'legacy-vine')),
          equals(1),
        );
      });

      test('keeps the first position of a video the list names twice', () {
        final order = ListVideoOrder([
          '34236:$_author:part-1',
          '34236:$_author:part-2',
          '34236:$_author:part-1',
        ]);

        expect(
          order.positionOf(_video(id: 'first', dTag: 'part-1')),
          equals(0),
        );
      });

      test('reads a d-tag that holds a colon whole', () {
        final order = ListVideoOrder(['34236:$_author:part:one']);

        expect(
          order.positionOf(_video(id: 'first', dTag: 'part:one')),
          equals(0),
        );
      });

      for (final malformed in [
        '34236:$_author',
        '34236::part-1',
        '34236:$_author:',
        'invalid:$_author:part-1',
      ]) {
        test('names nothing with the malformed address $malformed', () {
          final order = ListVideoOrder([malformed]);

          expect(
            ListVideoOrder.indexOfReference(malformed, [
              _video(id: 'first', dTag: 'part-1'),
            ]),
            equals(-1),
          );
          expect(
            order.positionOf(_video(id: 'first', dTag: 'part-1')),
            isNull,
          );
        });
      }
    });

    group('positionOfReference', () {
      test('finds an event id and a coordinate the list names', () {
        final order = ListVideoOrder([
          _eventId,
          '34236:$_author:part-1',
        ]);

        expect(order.positionOfReference(_eventId.toUpperCase()), equals(0));
        expect(
          order.positionOfReference('34236:${_author.toUpperCase()}:part-1'),
          equals(1),
        );
      });

      test('names no position for a reference the list lacks', () {
        final order = ListVideoOrder(['34236:$_author:part-1']);

        expect(order.positionOfReference('34236:$_other:part-1'), isNull);
        expect(order.positionOfReference('invalid:$_author:part-1'), isNull);
      });
    });

    group('series episodes', () {
      // Another creator's video and a video named by event id sit between
      // the author's own episodes.
      final series = CuratedList(
        id: 'road-trip',
        name: 'Road trip',
        pubkey: _author,
        videoEventIds: [
          '34236:$_author:part-1',
          '34236:$_other:guest',
          _eventId,
          '34236:$_author:part-2',
        ],
        createdAt: DateTime.utc(2026, 11, 30),
        updatedAt: DateTime.utc(2026, 11, 30),
        preservedTags: const [
          ['series', 'true'],
        ],
      );
      final part1 = _video(id: 'part-1-event', dTag: 'part-1');
      final guest = _video(id: 'guest-event', pubkey: _other, dTag: 'guest');
      final byEventId = _video(id: _eventId, dTag: 'by-event-id');
      final part2 = _video(id: 'part-2-event', dTag: 'part-2');

      group('episodeNumberOf', () {
        test("numbers the author's own videos in list order", () {
          expect(ListVideoOrder.episodeNumberOf(series, part1), equals(1));
          expect(ListVideoOrder.episodeNumberOf(series, part2), equals(2));
        });

        test('numbers an episode whose d-tag is cached as its vine id', () {
          final cached = _video(id: 'cached-event', vineId: 'part-2');

          expect(ListVideoOrder.episodeNumberOf(series, cached), equals(2));
        });

        test('numbers nothing that is not an episode', () {
          expect(ListVideoOrder.episodeNumberOf(series, guest), isNull);
          expect(ListVideoOrder.episodeNumberOf(series, byEventId), isNull);
        });
      });

      group('episodeReferencesOf', () {
        test('keeps only the episodes, in the order given', () {
          final references = ListVideoOrder.episodeReferencesOf(series, [
            '34236:$_author:part-2',
            '34236:$_other:guest',
            _eventId,
            '34235:$_author:part-1',
            '34236:$_author:part-1',
          ]);

          expect(
            references,
            equals(['34236:$_author:part-2', '34236:$_author:part-1']),
          );
        });

        test('keeps nothing when no reference is an episode', () {
          expect(
            ListVideoOrder.episodeReferencesOf(series, [
              '34236:$_other:guest',
              _eventId,
            ]),
            isEmpty,
          );
        });
      });
    });
  });
}
