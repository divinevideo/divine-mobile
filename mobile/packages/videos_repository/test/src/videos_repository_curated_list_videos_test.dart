import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/test_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

String _id(int value) => value.toRadixString(16).padLeft(64, '0');

VideoStats _stats(
  int value, {
  int author = 2000,
  String? dTag,
  String? videoUrl,
}) => VideoStats(
  id: _id(value),
  pubkey: _id(author),
  createdAt: DateTime.fromMillisecondsSinceEpoch(1000 * value, isUtc: true),
  kind: 34236,
  dTag: dTag ?? 'd-$value',
  title: 'Video $value',
  thumbnail: 'https://media.example/$value.jpg',
  videoUrl: videoUrl ?? 'https://media.example/$value.mp4',
  reactions: 0,
  comments: 0,
  reposts: 0,
  engagementScore: 0,
);

void main() {
  group('VideosRepository.getCuratedListVideos', () {
    late _MockNostrClient nostrClient;
    late _MockFunnelcakeApiClient apiClient;
    late VideosRepository repository;

    setUp(() {
      nostrClient = _MockNostrClient();
      apiClient = _MockFunnelcakeApiClient();
      when(() => apiClient.isAvailable).thenReturn(true);
      repository = VideosRepository(
        nostrClient: nostrClient,
        funnelcakeApiClient: apiClient,
        visibilityPolicy: testVisibilityPolicy(
          blocks: (pubkey) => pubkey == _id(9999),
        ),
      );
    });

    test(
      'paginates hydrated list items, preserves order, filters blocked, '
      'and dedups',
      () async {
        final listOwner = _id(500);
        when(
          () => apiClient.getListItemDetails(
            pubkey: listOwner,
            dTag: 'starter_list',
            kind: PublicListKind.videos,
          ),
        ).thenAnswer(
          (_) async => ListItemDetailsResponse(
            videos: [
              _stats(1),
              _stats(2, author: 9999), // blocked
            ],
            nextCursor: 'o:25',
            hasMore: true,
          ),
        );
        when(
          () => apiClient.getListItemDetails(
            pubkey: listOwner,
            dTag: 'starter_list',
            kind: PublicListKind.videos,
            cursor: 'o:25',
          ),
        ).thenAnswer(
          (_) async => ListItemDetailsResponse(
            videos: [
              _stats(1), // duplicate
              _stats(3),
            ],
          ),
        );

        final videos = await repository.getCuratedListVideos(
          pubkey: listOwner,
          dTag: 'starter_list',
        );

        expect(videos.map((v) => v.id), [_id(1), _id(3)]);
      },
    );

    test(
      'stops on repeated cursor and returns empty when API is unavailable',
      () async {
        final listOwner = _id(500);
        when(
          () => apiClient.getListItemDetails(
            pubkey: listOwner,
            dTag: 'looping',
            kind: PublicListKind.videos,
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer(
          (_) async => ListItemDetailsResponse(
            videos: [_stats(1)],
            nextCursor: 'same-cursor',
            hasMore: true,
          ),
        );

        final videos = await repository.getCuratedListVideos(
          pubkey: listOwner,
          dTag: 'looping',
        );
        expect(videos.map((v) => v.id), [_id(1)]);
        verify(
          () => apiClient.getListItemDetails(
            pubkey: listOwner,
            dTag: 'looping',
            kind: PublicListKind.videos,
            cursor: any(named: 'cursor'),
          ),
        ).called(2);

        when(() => apiClient.isAvailable).thenReturn(false);
        expect(
          await repository.getCuratedListVideos(
            pubkey: listOwner,
            dTag: 'looping',
          ),
          isEmpty,
        );
      },
    );
  });
}
