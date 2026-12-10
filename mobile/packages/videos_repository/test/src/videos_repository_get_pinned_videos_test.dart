// ABOUTME: Tests for VideosRepository.getPinnedVideos — a creator's pinned
// ABOUTME: profile videos from the API; null hands the pins to the relays.

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  // A live client reports false; an unstubbed mock getter would return null.
  @override
  bool isDisposed = false;
}

const _author = 'author-pubkey';

VideoStats _stats({required String id, String pubkey = _author}) {
  return VideoStats(
    id: id,
    pubkey: pubkey,
    createdAt: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
    kind: EventKind.videoVertical,
    dTag: 'd-$id',
    title: 'Pinned',
    thumbnail: 'https://example.com/t.jpg',
    videoUrl: 'https://example.com/v.mp4',
    reactions: 0,
    comments: 0,
    reposts: 0,
    engagementScore: 0,
  );
}

void main() {
  setUpAll(() => registerFallbackValue(<String>[]));

  group('VideosRepository.getPinnedVideos', () {
    late _MockFunnelcakeApiClient funnelcake;
    late VideosRepository repository;

    void stubPinned(PinnedVideosResponse response) {
      when(
        () => funnelcake.getPinnedVideosByAuthor(pubkey: _author),
      ).thenAnswer((_) async => response);
    }

    setUp(() {
      funnelcake = _MockFunnelcakeApiClient();
      repository = VideosRepository(
        nostrClient: _MockNostrClient(),
        funnelcakeApiClient: funnelcake,
      );
      when(() => funnelcake.isAvailable).thenReturn(true);
      when(() => funnelcake.getVideoViewStats(any())).thenAnswer(
        (_) async => const VideoViewStats(views: 0),
      );
    });

    group('when the API answers', () {
      setUp(() {
        when(() => funnelcake.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(
            stats: {
              'second': BulkVideoStatsEntry(
                eventId: 'second',
                reactions: 4,
                comments: 0,
                reposts: 0,
                views: 21,
                uniqueViewers: 9,
                loops: 3,
              ),
            },
          ),
        );
      });

      test('returns the pins and their hydrated videos in pin order', () async {
        stubPinned(
          PinnedVideosResponse(
            coordinates: const [
              '34236:$_author:d-second',
              '34236:$_author:d-gone',
              '34236:$_author:d-first',
            ],
            videos: [
              _stats(id: 'second'),
              _stats(id: 'first'),
            ],
          ),
        );

        final pinned = await repository.getPinnedVideos(_author);

        expect(pinned!.coordinates, [
          '34236:$_author:d-second',
          '34236:$_author:d-gone',
          '34236:$_author:d-first',
        ]);
        expect(pinned.videos.map((video) => video.id), ['second', 'first']);
        expect(pinned.videos.first.rawTags['views'], '21');
      });

      test('drops a video another author published', () async {
        stubPinned(
          PinnedVideosResponse(
            coordinates: const ['34236:$_author:d-own'],
            videos: [
              _stats(id: 'own'),
              _stats(id: 'other', pubkey: 'other-pubkey'),
            ],
          ),
        );

        final pinned = await repository.getPinnedVideos(_author);

        expect(pinned!.videos.map((video) => video.id), ['own']);
      });
    });

    group('falls back to the relays', () {
      test('when the API is not configured', () async {
        final withoutApi = VideosRepository(nostrClient: _MockNostrClient());
        when(() => funnelcake.isAvailable).thenReturn(false);

        expect(await withoutApi.getPinnedVideos(_author), isNull);
        expect(await repository.getPinnedVideos(_author), isNull);
        verifyNever(
          () =>
              funnelcake.getPinnedVideosByAuthor(pubkey: any(named: 'pubkey')),
        );
      });

      test('when the request fails', () async {
        when(
          () => funnelcake.getPinnedVideosByAuthor(pubkey: _author),
        ).thenThrow(const FunnelcakeTimeoutException('pinned-videos'));

        expect(await repository.getPinnedVideos(_author), isNull);
      });

      test('when hydrating the pinned videos fails', () async {
        stubPinned(
          PinnedVideosResponse(
            coordinates: const ['34236:$_author:d-own'],
            videos: [_stats(id: 'own')],
          ),
        );
        when(
          () => funnelcake.getBulkVideoStats(any()),
        ).thenThrow(const FunnelcakeException('bulk stats unavailable'));

        expect(await repository.getPinnedVideos(_author), isNull);
      });
    });
  });
}
