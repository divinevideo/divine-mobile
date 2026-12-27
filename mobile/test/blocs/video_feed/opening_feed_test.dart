// ABOUTME: Exercises new-account assignment and the bounded opening mix.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_feed/opening_feed.dart';

const _now = 1800000000;

String _key(int value) => value.toRadixString(16).padLeft(64, '0');

VideoEvent _clip(
  int id, {
  bool archive = true,
  int? creator,
  int views = 0,
  int age = 0,
  List<String> tags = const [],
  List<String> labels = const [],
}) => VideoEvent(
  id: _key(id),
  pubkey: _key(creator ?? id + 1000),
  content: '',
  createdAt: _now - age,
  timestamp: DateTime.fromMillisecondsSinceEpoch((_now - age) * 1000),
  isVerifiedArchive: archive,
  originalLoops: archive ? 9000 : null,
  rawTags: {'views': views.toString()},
  hashtags: tags,
  moderationLabels: labels,
);

void main() {
  group('New account opening', () {
    test('assignment ignores server bucket and fails closed', () {
      expect(openingTreatment(_key(1), 5), isTrue);
      expect(openingTreatment('ff${'0' * 62}', 5), isTrue);
      expect(openingTreatment('00ff${'0' * 60}', 5), isFalse);
      expect(openingTreatment(null, 5), isNull);
      expect(openingTreatment(_key(1), 0), isNull);
      expect(openingTreatment(_key(1), 101), isNull);
    });

    test('uncategorized newcomers can earn a slot without growing a page', () {
      final page = [
        for (var i = 1; i <= 12; i++) _clip(i),
        _clip(13, archive: false, views: 100),
        _clip(14, archive: false, age: -1),
        _clip(15, archive: false, labels: ['spam']),
        _clip(16, archive: false, age: 604801),
        _clip(17, archive: false, creator: 1001),
        _clip(18, archive: false),
        _clip(19, archive: false, views: 99),
        _clip(20, archive: false),
      ];
      final mixed = openingFeed(
        page,
        nowSeconds: _now,
        reduced: (author) => author == _key(1018),
      );
      expect(mixed[3].id, _key(19));
      expect(mixed[8].id, _key(20));
      expect(mixed, unorderedEquals(page));
      expect(page[3].id, _key(4));
      expect(
        openingFeed([page.first], nowSeconds: _now, reduced: (_) => false),
        [
          page.first,
        ],
      );
    });

    test('early exposure and follow-up share the same budget', () {
      final page = [
        for (var i = 1; i <= 12; i++) _clip(i),
        _clip(13, archive: false, views: 12).copyWith(nostrLikeCount: 2),
        _clip(14, archive: false),
        _clip(15, archive: false),
      ];
      final result = openingFeed(page, nowSeconds: _now, reduced: (_) => false);
      expect(result[3].id, _key(14));
      expect(result[8].id, _key(13));
      expect(result, unorderedEquals(page));
    });

    test('recent feedback changes only the upcoming queue', () {
      final page = [
        _clip(1, tags: ['Cats']),
        _clip(2),
        _clip(3, tags: ['cats']),
        _clip(4),
        _clip(5, tags: ['cats']),
      ];
      List<VideoEvent> rerank(ClassicFeedSignal signal) => openingFeed(
        page,
        nowSeconds: _now,
        reduced: (_) => false,
        first: 2,
        feedback: ClassicFeedInteraction(
          videoId: page.first.id,
          signal: signal,
        ),
      );
      expect(rerank(ClassicFeedSignal.skip).take(3), [
        page[0],
        page[1],
        page[3],
      ]);
      expect(rerank(ClassicFeedSignal.replay).take(3), page.take(3));
      expect(rerank(ClassicFeedSignal.completed), unorderedEquals(page));
    });
  });
}
