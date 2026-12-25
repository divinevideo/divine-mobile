// ABOUTME: Tests for ProfileVideoSnapshot JSON serialization.
// ABOUTME: Pins the CacheSync payload round-trip for the Videos tab, plus
// ABOUTME: which videos a cap drops and where the next page then starts.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_shared/profile_snapshot_window.dart';
import 'package:openvine/blocs/profile_shared/profile_video_snapshot.dart';

VideoEvent _video(String id, {int createdAt = 1704067200, int? signedAt}) {
  return VideoEvent(
    id: id,
    pubkey: '0' * 64,
    createdAt: createdAt,
    content: '',
    timestamp: DateTime.fromMillisecondsSinceEpoch(
      createdAt * 1000,
      isUtc: true,
    ),
    title: 'Video $id',
    thumbnailUrl: 'https://example.com/$id.jpg',
    eventCreatedAt: signedAt,
  );
}

void main() {
  group(ProfileVideoSnapshot, () {
    test('round-trips through toJson/fromJson', () {
      final snapshot = ProfileVideoSnapshot(
        videos: [_video('a'), _video('b')],
        nextBefore: 1704067201,
        totalVideoCount: 120,
        hasMoreContent: true,
        newestListed: 1704067260,
      );

      final restored = ProfileVideoSnapshot.fromJson(snapshot.toJson());

      expect(restored.videos.map((v) => v.id).toList(), ['a', 'b']);
      expect(restored.nextBefore, 1704067201);
      expect(restored.totalVideoCount, 120);
      expect(restored.newestListed, 1704067260);
      expect(restored.hasMoreContent, isTrue);
    });

    test('does not read an offset saved by an older version as a time', () {
      final restored = ProfileVideoSnapshot.fromJson(
        '{"videos": [], "nextOffset": 100, "hasMoreContent": true}',
      );

      expect(restored.nextBefore, isNull);
      expect(restored.hasMoreContent, isTrue);
    });

    test('round-trips a null position (Nostr-fallback) and null total', () {
      const snapshot = ProfileVideoSnapshot(
        videos: [],
        nextBefore: null,
        totalVideoCount: null,
        hasMoreContent: false,
      );

      final restored = ProfileVideoSnapshot.fromJson(snapshot.toJson());

      expect(restored.videos, isEmpty);
      expect(restored.nextBefore, isNull);
      expect(restored.totalVideoCount, isNull);
      expect(restored.hasMoreContent, isFalse);
    });

    group('.capped', () {
      const max = ProfileSnapshotWindow.maxItems;

      test('returns the videos unchanged when within the window', () {
        final snapshot = ProfileVideoSnapshot.capped(
          videos: [_video('a'), _video('b')],
          nextBefore: 1704067201,
          totalVideoCount: 2,
          hasMoreContent: false,
          newestListed: 1704067200,
        );

        expect(snapshot.videos.length, 2);
        expect(snapshot.nextBefore, 1704067201);
        expect(snapshot.totalVideoCount, 2);
        expect(snapshot.newestListed, 1704067200);
        expect(snapshot.hasMoreContent, isFalse);
      });

      int minutesAgo(int minutes) => 1704067200 - minutes * 60;

      /// The ids of [videos] that [snapshot] left out.
      List<String> droppedFrom(
        List<VideoEvent> videos,
        ProfileVideoSnapshot snapshot,
      ) {
        final kept = {for (final video in snapshot.videos) video.id};
        return [
          for (final video in videos)
            if (!kept.contains(video.id)) video.id,
        ];
      }

      test('drops the videos signed first and goes on where they '
          'start', () {
        final videos = [
          for (var i = 0; i < max + 30; i++)
            _video('v$i', createdAt: minutesAgo(i)),
        ];

        final snapshot = ProfileVideoSnapshot.capped(
          videos: videos,
          nextBefore: minutesAgo(max + 29) + 1,
          totalVideoCount: 500,
          hasMoreContent: false,
          newestListed: minutesAgo(0),
        );

        expect(snapshot.videos, videos.take(max));
        // Exclusive, so the next page starts with the newest dropped video.
        expect(snapshot.nextBefore, minutesAgo(max) + 1);
        expect(snapshot.totalVideoCount, 500);
        expect(snapshot.newestListed, minutesAgo(0));
        expect(snapshot.hasMoreContent, isTrue);
      });

      test('keeps an old video that was edited lately, which the first page '
          'of the API holds', () {
        final videos = [
          for (var i = 0; i < max + 30; i++)
            _video(
              'v$i',
              createdAt: minutesAgo(i),
              signedAt: i == max + 20 ? minutesAgo(0) + 500 : null,
            ),
        ];

        final snapshot = ProfileVideoSnapshot.capped(
          videos: videos,
          nextBefore: minutesAgo(max + 29) + 1,
          totalVideoCount: null,
          hasMoreContent: true,
        );

        expect(droppedFrom(videos, snapshot), [
          for (var i = max - 1; i < max + 30; i++)
            if (i != max + 20) 'v$i',
        ]);
        expect(snapshot.videos.last.id, 'v${max + 20}');
        expect(snapshot.nextBefore, minutesAgo(max - 1) + 1);
      });

      test('keeps the position when only older videos are dropped', () {
        // The relays can hold videos the API has not paged to yet.
        final videos = [
          for (var i = 0; i < max + 5; i++)
            _video('v$i', createdAt: minutesAgo(i)),
        ];

        final snapshot = ProfileVideoSnapshot.capped(
          videos: videos,
          nextBefore: minutesAgo(49) + 1,
          totalVideoCount: null,
          hasMoreContent: true,
        );

        expect(snapshot.videos, videos.take(max));
        expect(snapshot.nextBefore, minutesAgo(49) + 1);
      });

      test('preserves a null position when truncating (Nostr-fallback)', () {
        final videos = List.generate(max + 5, (i) => _video('v$i'));

        final snapshot = ProfileVideoSnapshot.capped(
          videos: videos,
          nextBefore: null,
          totalVideoCount: null,
          hasMoreContent: false,
        );

        expect(snapshot.videos.length, max);
        expect(snapshot.nextBefore, isNull);
        expect(snapshot.hasMoreContent, isTrue);
      });
    });
  });
}
