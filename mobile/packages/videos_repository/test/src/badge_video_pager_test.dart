import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:videos_repository/src/badge_video_pager.dart';

class _Client extends Mock implements FunnelcakeApiClient {}

VideoStats _video(int id, int createdAt) => VideoStats(
  id: id.toRadixString(16).padLeft(64, '0'),
  pubkey: 'a' * 64,
  createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000, isUtc: true),
  kind: 34236,
  dTag: 'video-$id',
  title: 'Video $id',
  thumbnail: '',
  videoUrl: 'https://example.com/$id.mp4',
  reactions: 0,
  comments: 0,
  reposts: 0,
  engagementScore: 0,
);

void main() {
  setUpAll(() => registerFallbackValue(<String>[]));

  group('BadgeVideoPager', () {
    test(
      'merges over 200 authors with stable pagination and deduplication',
      () async {
        final client = _Client();
        final calls = <(int, int)>[];
        when(
          () => client.getVideosByAuthors(
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final authors = invocation.namedArguments[#authors]! as List<String>;
          final offset = invocation.namedArguments[#offset]! as int;
          calls.add((authors.length, offset));
          final videos = switch ((authors.length, offset)) {
            (200, 0) => [_video(1, 300)],
            (200, 1) => [_video(3, 100)],
            (5, 0) => [_video(1, 300), _video(2, 200)],
            _ => <VideoStats>[],
          };
          return RecentVideosResponse(
            videos: videos,
            serverItemCount: videos.length,
            hasMore: authors.length == 200 && offset == 0,
          );
        });
        final pager = BadgeVideoPager(
          client: client,
          authors: [
            for (var i = 0; i < 205; i++) i.toRadixString(16).padLeft(64, '0'),
          ],
          transform: (stats) =>
              stats.map((video) => video.toVideoEvent()).toList(),
          before: 400,
        );

        final first = await pager.loadMore(limit: 2);
        final second = await pager.loadMore(limit: 1);

        expect(first.map((video) => video.id), [
          _video(1, 300).id,
          _video(2, 200).id,
        ]);
        expect(second.map((video) => video.id), [_video(3, 100).id]);
        expect(calls, containsAll([(200, 0), (5, 0), (200, 1)]));
        expect(pager.hasMore, isFalse);
      },
    );

    test('equal event times merge by descending full event id', () async {
      final client = _Client();
      when(
        () => client.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((invocation) async {
        final authors = invocation.namedArguments[#authors]! as List<String>;
        final videos = authors.length == 200
            ? [_video(3, 300), _video(1, 300)]
            : [_video(4, 300), _video(2, 300)];
        return RecentVideosResponse(
          videos: videos,
          serverItemCount: videos.length,
          hasMore: false,
        );
      });
      final pager = BadgeVideoPager(
        client: client,
        authors: [
          for (var i = 0; i < 201; i++) i.toRadixString(16).padLeft(64, '0'),
        ],
        transform: (stats) => stats.map((v) => v.toVideoEvent()).toList(),
      );

      final first = await pager.loadMore(limit: 2);
      final second = await pager.loadMore(limit: 2);

      expect([...first, ...second].map((video) => video.id), [
        for (final id in [4, 3, 2, 1]) _video(id, 300).id,
      ]);
      expect(pager.hasMore, isFalse);
    });

    test('absent hasMore exhausts after its buffered videos', () async {
      final client = _Client();
      when(
        () => client.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenAnswer(
        (_) async => RecentVideosResponse(
          videos: [_video(1, 300), _video(2, 200)],
          serverItemCount: 2,
        ),
      );
      final pager = BadgeVideoPager(
        client: client,
        authors: ['a' * 64],
        transform: (stats) => stats.map((v) => v.toVideoEvent()).toList(),
      );

      expect((await pager.loadMore(limit: 1)).single.id, _video(1, 300).id);
      expect(pager.hasMore, isTrue);
      expect((await pager.loadMore(limit: 1)).single.id, _video(2, 200).id);
      expect(pager.hasMore, isFalse);
      expect(await pager.loadMore(), isEmpty);
      verify(
        () => client.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).called(1);
    });

    test('serves concurrent loads in turn without skipping videos', () async {
      // Following can request a page while a refresh is still loading the
      // first one; both calls must not read the same offset.
      final client = _Client();
      final offsets = <int>[];
      when(
        () => client.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((invocation) async {
        final offset = invocation.namedArguments[#offset]! as int;
        offsets.add(offset);
        await Future<void>.delayed(Duration.zero);
        final videos = [
          for (var id = offset + 1; id <= offset + 100 && id <= 300; id++)
            _video(id, 1000 - id),
        ];
        return RecentVideosResponse(
          videos: videos,
          serverItemCount: videos.length,
          hasMore: offset + 100 < 300,
        );
      });
      final pager = BadgeVideoPager(
        client: client,
        authors: ['b' * 64],
        transform: (stats) =>
            stats.map((video) => video.toVideoEvent()).toList(),
        before: 2000,
      );

      final pages = await Future.wait([
        pager.loadMore(limit: 5),
        pager.loadMore(limit: 5),
      ]);
      final served = [...pages[0], ...pages[1]];
      while (pager.hasMore) {
        served.addAll(await pager.loadMore(limit: 50));
      }

      expect(pages[0].map((v) => v.id), [
        for (var id = 1; id <= 5; id++) _video(id, 0).id,
      ]);
      expect(pages[1].map((v) => v.id), [
        for (var id = 6; id <= 10; id++) _video(id, 0).id,
      ]);
      expect(served, hasLength(300));
      expect(offsets, [0, 100, 200]);
    });

    test('merges chunks by the event time the server sorts by', () async {
      // An edit keeps the original published_at under a new created_at. The
      // server orders each chunk by created_at, so the merge must too, or the
      // edited video holds its chunk's newer videos back.
      VideoStats stats(int id, int createdAt, {int? publishedAt}) => VideoStats(
        id: id.toRadixString(16).padLeft(64, '0'),
        pubkey: 'c' * 64,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          createdAt * 1000,
          isUtc: true,
        ),
        eventCreatedAt: createdAt,
        publishedAt: publishedAt,
        kind: 34236,
        dTag: 'video-$id',
        title: 'Video $id',
        thumbnail: '',
        videoUrl: 'https://example.com/$id.mp4',
        reactions: 0,
        comments: 0,
        reposts: 0,
        engagementScore: 0,
      );
      final client = _Client();
      when(
        () => client.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((invocation) async {
        final authors = invocation.namedArguments[#authors]! as List<String>;
        final offset = invocation.namedArguments[#offset]! as int;
        final videos = offset > 0
            ? <VideoStats>[]
            : authors.length == 200
            ? [stats(1, 9990, publishedAt: 1000), stats(2, 9980)]
            : [stats(3, 9985), stats(4, 9970)];
        return RecentVideosResponse(
          videos: videos,
          serverItemCount: videos.length,
          hasMore: false,
        );
      });
      final pager = BadgeVideoPager(
        client: client,
        authors: [
          for (var i = 0; i < 201; i++) i.toRadixString(16).padLeft(64, '0'),
        ],
        transform: (list) => list.map((video) => video.toVideoEvent()).toList(),
        before: 10000,
      );

      final page = await pager.loadMore(limit: 4);

      expect(page.map((video) => video.id), [
        stats(1, 0).id,
        stats(3, 0).id,
        stats(2, 0).id,
        stats(4, 0).id,
      ]);
    });

    test(
      'drops buffered videos that became hidden after they were fetched',
      () async {
        // Blocking someone must stop their videos on the next page, not only
        // the next fetch: the buffer holds up to 100 videos per chunk.
        final client = _Client();
        when(
          () => client.getVideosByAuthors(
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final offset = invocation.namedArguments[#offset]! as int;
          final videos = offset > 0
              ? <VideoStats>[]
              : [for (var id = 1; id <= 4; id++) _video(id, 1000 - id)];
          return RecentVideosResponse(
            videos: videos,
            serverItemCount: videos.length,
            hasMore: false,
          );
        });
        final hidden = <String>{};
        final pager = BadgeVideoPager(
          client: client,
          authors: ['a' * 64],
          transform: (list) =>
              list.map((video) => video.toVideoEvent()).toList(),
          isVisible: (video) => !hidden.contains(video.pubkey),
          before: 2000,
        );

        final first = await pager.loadMore(limit: 2);
        hidden.add('a' * 64);
        final second = await pager.loadMore(limit: 2);

        expect(first, hasLength(2));
        expect(second, isEmpty);
      },
    );

    test('keeps consumed videos when a later refill fails', () async {
      final client = _Client();
      var failRefill = true;
      when(
        () => client.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((invocation) async {
        final offset = invocation.namedArguments[#offset]! as int;
        if (offset == 1 && failRefill) {
          failRefill = false;
          throw const FunnelcakeException('refill failed');
        }
        final videos = offset == 0 ? [_video(1, 300)] : [_video(2, 200)];
        return RecentVideosResponse(
          videos: videos,
          serverItemCount: videos.length,
          hasMore: offset == 0,
        );
      });
      final pager = BadgeVideoPager(
        client: client,
        authors: ['a' * 64],
        transform: (stats) =>
            stats.map((video) => video.toVideoEvent()).toList(),
        before: 400,
      );

      final first = await pager.loadMore(limit: 2);
      final second = await pager.loadMore(limit: 2);

      expect(first.map((video) => video.id), [_video(1, 300).id]);
      expect(second.map((video) => video.id), [_video(2, 200).id]);
      expect(pager.hasMore, isFalse);
    });

    test('refills a filtered page using the server item count', () async {
      final client = _Client();
      final offsets = <int>[];
      when(
        () => client.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((invocation) async {
        final offset = invocation.namedArguments[#offset]! as int;
        offsets.add(offset);
        return RecentVideosResponse(
          videos: offset == 0 ? [_video(1, 300)] : [_video(2, 200)],
          serverItemCount: offset == 0 ? 3 : 1,
          hasMore: offset == 0,
        );
      });
      final pager = BadgeVideoPager(
        client: client,
        authors: ['a' * 64],
        transform: (stats) => stats
            .where((v) => v.id != _video(1, 0).id)
            .map((v) => v.toVideoEvent())
            .toList(),
      );
      expect((await pager.loadMore()).map((v) => v.id), [_video(2, 0).id]);
      expect(offsets, [0, 3]);
      expect(pager.hasMore, isFalse);
    });

    test(
      'empty server page exhausts a contradictory hasMore response',
      () async {
        final client = _Client();
        var calls = 0;
        when(
          () => client.getVideosByAuthors(
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async {
          if (calls++ > 0) throw StateError('empty page was requested twice');
          return const RecentVideosResponse(
            videos: [],
            serverItemCount: 0,
            hasMore: true,
          );
        });
        final pager = BadgeVideoPager(
          client: client,
          authors: ['a' * 64],
          transform: (stats) => stats.map((v) => v.toVideoEvent()).toList(),
        );
        expect(await pager.loadMore(), isEmpty);
        expect(pager.hasMore, isFalse);
        expect(calls, 1);
      },
    );

    test('a failed page does not poison the next retry', () async {
      final client = _Client();
      var calls = 0;
      when(
        () => client.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((_) async {
        if (calls++ == 0) throw const FunnelcakeException('temporary failure');
        return RecentVideosResponse(
          videos: [_video(1, 300)],
          serverItemCount: 1,
          hasMore: false,
        );
      });
      final pager = BadgeVideoPager(
        client: client,
        authors: ['a' * 64],
        transform: (stats) => stats.map((v) => v.toVideoEvent()).toList(),
      );
      await expectLater(pager.loadMore(), throwsA(isA<FunnelcakeException>()));
      expect((await pager.loadMore()).map((v) => v.id), [_video(1, 0).id]);
      expect(calls, 2);
    });

    test('reports a failure that yields no videos', () async {
      final client = _Client();
      when(
        () => client.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
        ),
      ).thenThrow(const FunnelcakeException('unavailable'));
      final pager = BadgeVideoPager(
        client: client,
        authors: ['a' * 64],
        transform: (stats) =>
            stats.map((video) => video.toVideoEvent()).toList(),
      );

      await expectLater(pager.loadMore(), throwsA(isA<FunnelcakeException>()));
      expect(pager.hasMore, isTrue);
    });

    group('hidden videos', () {
      late _Client client;

      setUp(() {
        client = _Client();
        when(
          () => client.getVideosByAuthors(
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((invocation) async {
          final offset = invocation.namedArguments[#offset]! as int;
          final videos = [_video(offset + 1, 1000 - offset)];
          return RecentVideosResponse(
            videos: videos,
            serverItemCount: 1,
            hasMore: true,
          );
        });
      });

      BadgeVideoPager pagerHiding(
        bool Function(VideoEvent) hidden, {
        Future<void> Function()? beforePage,
      }) => BadgeVideoPager(
        client: client,
        authors: ['a' * 64],
        transform: (stats) => stats.map((v) => v.toVideoEvent()).toList(),
        isVisible: (video) => !hidden(video),
        beforePage: beforePage,
        maxHiddenPerPage: 3,
      );

      test(
        'ends when the hidden budget runs out with nothing visible',
        () async {
          final pager = pagerHiding((_) => true);

          expect(await pager.loadMore(), isEmpty);
          expect(pager.hasMore, isFalse);
        },
      );

      test('returns what it found once the hidden budget runs out', () async {
        final visibleId = _video(1, 0).id;
        final pager = pagerHiding((video) => video.id != visibleId);

        final page = await pager.loadMore(limit: 2);

        expect(page.map((v) => v.id), [visibleId]);
        expect(pager.hasMore, isTrue);
      });

      group('seen videos', () {
        BadgeVideoPager pagerSeeing({required bool visible}) => BadgeVideoPager(
          client: client,
          authors: ['a' * 64],
          transform: (stats) => stats.map((v) => v.toVideoEvent()).toList(),
          isVisible: (_) => visible,
          isSeen: (_) => true,
          maxHiddenPerPage: 3,
        );

        test('are left out and reported', () async {
          final pager = pagerSeeing(visible: true);

          expect(await pager.loadMore(), isEmpty);
          expect(pager.seenVideosHidden, isTrue);
          expect(pager.hasMore, isFalse);
        });

        test('are not reported when they would be hidden anyway', () async {
          final pager = pagerSeeing(visible: false);

          expect(await pager.loadMore(), isEmpty);
          expect(pager.seenVideosHidden, isFalse);
        });
      });

      test('waits for beforePage before choosing visible videos', () async {
        var ready = false;
        final pager = pagerHiding(
          (_) => !ready,
          beforePage: () async => ready = true,
        );

        final page = await pager.loadMore(limit: 1);

        expect(page.map((v) => v.id), [_video(1, 0).id]);
      });
    });
  });
}
