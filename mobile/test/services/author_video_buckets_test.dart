// ABOUTME: Tests per-author video bucket memoization and invalidation.
// ABOUTME: Guards profile feed reads against repeated sort/allocation churn.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/services/author_video_buckets.dart';

const _authorA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _authorB =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

VideoEvent _video(
  String id, {
  required String pubkey,
  required int createdAt,
  int? eventCreatedAt,
  String? vineId,
  int? nostrLikeCount,
}) => VideoEvent(
  id: id,
  pubkey: pubkey,
  createdAt: createdAt,
  eventCreatedAt: eventCreatedAt,
  content: 'content $id',
  timestamp: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
  title: 'Video $id',
  videoUrl: 'https://example.com/$id.mp4',
  vineId: vineId ?? id,
  nostrLikeCount: nostrLikeCount,
);

void main() {
  group('AuthorVideoBuckets', () {
    test('memoizes a sorted immutable view until the bucket changes', () {
      final buckets = AuthorVideoBuckets()
        ..seed(_authorA, [
          _video('old', pubkey: _authorA, createdAt: 100),
          _video('newer-b', pubkey: _authorA, createdAt: 200),
          _video('newer-a', pubkey: _authorA, createdAt: 200),
        ]);

      final first = buckets.videosFor(_authorA);
      final second = buckets.videosFor(_authorA);

      expect(identical(first, second), isTrue);
      expect(first.map((video) => video.id), ['newer-b', 'newer-a', 'old']);
      expect(
        () => first.add(_video('x', pubkey: _authorA, createdAt: 300)),
        throwsUnsupportedError,
      );
    });

    test('changing another author does not invalidate this author', () {
      final buckets = AuthorVideoBuckets()
        ..seed(_authorA, [_video('a', pubkey: _authorA, createdAt: 100)]);
      final before = buckets.videosFor(_authorA);

      buckets.addOrUpdateByVine(
        _video('b', pubkey: _authorB, createdAt: 200),
        authorPubkey: _authorB,
      );

      expect(identical(buckets.videosFor(_authorA), before), isTrue);
    });

    test('add, replace, stable update, and removal invalidate the author', () {
      final buckets = AuthorVideoBuckets()
        ..seed(_authorA, [_video('a', pubkey: _authorA, createdAt: 100)]);

      final initial = buckets.videosFor(_authorA);
      buckets.addOrUpdateByVine(
        _video('b', pubkey: _authorA, createdAt: 200),
        authorPubkey: _authorA,
      );
      final afterAdd = buckets.videosFor(_authorA);
      expect(identical(afterAdd, initial), isFalse);
      expect(afterAdd.map((video) => video.id), ['b', 'a']);

      buckets.replaceById(
        _authorA,
        'a',
        _video('a', pubkey: _authorA, createdAt: 100, nostrLikeCount: 7),
      );
      final afterReplace = buckets.videosFor(_authorA);
      expect(identical(afterReplace, afterAdd), isFalse);
      expect(afterReplace.last.nostrLikeCount, 7);

      buckets.replaceByStableId(
        _authorA,
        _video('a-new-id', pubkey: _authorA, createdAt: 300, vineId: 'a'),
        merge: (_, updated) => updated,
      );
      final afterStableUpdate = buckets.videosFor(_authorA);
      expect(identical(afterStableUpdate, afterReplace), isFalse);
      expect(afterStableUpdate.map((video) => video.id), ['a-new-id', 'b']);

      buckets.removeWhere((video) => video.id == 'b');
      final afterRemove = buckets.videosFor(_authorA);
      expect(identical(afterRemove, afterStableUpdate), isFalse);
      expect(afterRemove.map((video) => video.id), ['a-new-id']);
    });

    group('removeOlderByVine', () {
      test('drops the older revision and keeps the other videos', () {
        final others = [
          _video('other-tag', pubkey: _authorA, createdAt: 103),
          _video(
            'other-kind',
            pubkey: _authorA,
            createdAt: 102,
            vineId: 'vine',
          ).copyWith(eventKind: 34235),
          // A bucket also holds what its author reposted.
          _video(
            'other-author',
            pubkey: _authorB,
            createdAt: 101,
            vineId: 'vine',
          ),
        ];
        final buckets = AuthorVideoBuckets()
          ..seed(_authorA, [
            _video('old', pubkey: _authorA, createdAt: 100, vineId: 'vine'),
            ...others,
          ]);
        expect(buckets.videosFor(_authorA), hasLength(4));

        buckets.removeOlderByVine(
          _video('new', pubkey: _authorA, createdAt: 200, vineId: 'vine'),
        );

        expect(buckets.videosFor(_authorA), others);
      });

      test('keeps a revision that is newer than the hidden one', () {
        final newest = _video(
          'newest',
          pubkey: _authorA,
          createdAt: 300,
          vineId: 'vine',
        );
        final buckets = AuthorVideoBuckets()..seed(_authorA, [newest]);

        buckets.removeOlderByVine(
          _video('hidden', pubkey: _authorA, createdAt: 200, vineId: 'vine'),
        );

        expect(buckets.videosFor(_authorA), [newest]);
      });

      test('lets the lower event id win when the timestamps are equal', () {
        VideoEvent revision(String id) =>
            _video(id, pubkey: _authorA, createdAt: 100, vineId: 'vine');
        final shown = revision('b');
        final buckets = AuthorVideoBuckets()..seed(_authorA, [shown]);

        expect(buckets.removeOlderByVine(revision('c')), isFalse);
        expect(buckets.videosFor(_authorA), [shown]);

        expect(buckets.removeOlderByVine(revision('a')), isTrue);
        expect(buckets.videosFor(_authorA), isEmpty);
      });

      test('leaves an author without a bucket without one', () {
        final buckets = AuthorVideoBuckets();

        final removed = buckets.removeOlderByVine(
          _video('a', pubkey: _authorA, createdAt: 100),
        );

        expect(removed, isFalse);
        expect(buckets.contains(_authorA), isFalse);
      });
    });

    group('replaceByStableId', () {
      // A normal (34235) and a short (34236) video are different addresses
      // even when they share a d tag, so neither may merge into the other.
      test('leaves a video of another kind at the same d tag alone', () {
        final short = _video('short', pubkey: _authorA, createdAt: 100);
        final buckets = AuthorVideoBuckets()..seed(_authorA, [short]);

        final replaced = buckets.replaceByStableId(
          _authorA,
          _video(
            'normal',
            pubkey: _authorA,
            createdAt: 200,
            vineId: 'short',
          ).copyWith(eventKind: 34235),
          merge: (_, updated) => updated,
        );

        expect(replaced, isFalse);
        expect(buckets.videosFor(_authorA), [short]);
      });

      test('replaces a video of the same kind at the same d tag', () {
        final buckets = AuthorVideoBuckets()
          ..seed(_authorA, [_video('short', pubkey: _authorA, createdAt: 100)]);
        final edited = _video(
          'short-edited',
          pubkey: _authorA,
          createdAt: 200,
          vineId: 'short',
        );

        final replaced = buckets.replaceByStableId(
          _authorA,
          edited,
          merge: (_, updated) => updated,
        );

        expect(replaced, isTrue);
        expect(buckets.videosFor(_authorA), [edited]);
      });
    });

    group('addOrUpdateByVine', () {
      // An edit re-emits the original published_at, which createdAt prefers,
      // so only the signed created_at orders the revisions.
      VideoEvent original() => _video(
        'original',
        pubkey: _authorA,
        createdAt: 100,
        eventCreatedAt: 100,
        vineId: 'clip',
      );
      VideoEvent edited() => _video(
        'edited',
        pubkey: _authorA,
        createdAt: 100,
        eventCreatedAt: 200,
        vineId: 'clip',
      );

      test('replaces the cached revision with a later edit', () {
        final buckets = AuthorVideoBuckets()..seed(_authorA, [original()]);

        buckets.addOrUpdateByVine(
          edited(),
          authorPubkey: _authorA,
        );

        expect(buckets.videosFor(_authorA).map((video) => video.id), [
          'edited',
        ]);
      });

      test('keeps a later edit when an earlier revision arrives', () {
        final buckets = AuthorVideoBuckets()..seed(_authorA, [edited()]);

        buckets.addOrUpdateByVine(
          original(),
          authorPubkey: _authorA,
        );

        expect(buckets.videosFor(_authorA).map((video) => video.id), [
          'edited',
        ]);
      });
    });
  });
}
