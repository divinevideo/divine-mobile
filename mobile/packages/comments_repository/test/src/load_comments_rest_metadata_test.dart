// ABOUTME: Tests that CommentsRepository.loadComments carries REST author
// ABOUTME: identity and server-counted votes onto Comment models.

import 'package:comments_repository/comments_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

const _videoId =
    'a1b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234';
const _authorPubkey =
    'b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234';
const _comment1Id =
    'c3d4e5f6789012345678901234567890abcdef123456789012345678901234ab';
const _comment2Id =
    'd4e5f6789012345678901234567890abcdef123456789012345678901234abcd';

void main() {
  group('CommentsRepository.loadComments REST metadata', () {
    late _MockNostrClient nostrClient;
    late _MockFunnelcakeApiClient funnelcakeClient;
    late CommentsRepository repository;

    setUp(() {
      nostrClient = _MockNostrClient();
      funnelcakeClient = _MockFunnelcakeApiClient();
      when(() => funnelcakeClient.isAvailable).thenReturn(true);
      repository = CommentsRepository(
        nostrClient: nostrClient,
        funnelcakeApiClient: funnelcakeClient,
      );
    });

    test(
      'maps REST authorName, authorAvatar, upvotes, and downvotes onto Comment',
      () async {
        when(
          () => funnelcakeClient.getVideoComments(
            videoId: _videoId,
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            cacheBustToken: any(named: 'cacheBustToken'),
          ),
        ).thenAnswer(
          (_) async => const VideoCommentsResponse(
            total: 2,
            comments: [
              VideoComment(
                id: _comment1Id,
                pubkey: _authorPubkey,
                createdAt: 1700000010,
                kind: 1111,
                content: 'With metadata',
                sig: 'sig1',
                tags: [
                  ['E', _videoId],
                  ['e', _videoId],
                ],
                authorName: 'Alice',
                authorAvatar: 'https://example.com/alice.jpg',
                upvotes: 9,
                downvotes: 1,
              ),
              VideoComment(
                id: _comment2Id,
                pubkey: _authorPubkey,
                createdAt: 1700000000,
                kind: 1111,
                content: 'Without optional metadata',
                sig: 'sig2',
                tags: [
                  ['E', _videoId],
                  ['e', _videoId],
                ],
              ),
            ],
          ),
        );

        final thread = await repository.loadComments(
          rootEventId: _videoId,
          rootEventKind: 34236,
        );

        final withMeta = thread.commentCache[_comment1Id]!;
        expect(withMeta.authorName, equals('Alice'));
        expect(withMeta.authorAvatar, equals('https://example.com/alice.jpg'));
        expect(withMeta.upvotes, equals(9));
        expect(withMeta.downvotes, equals(1));

        final withoutMeta = thread.commentCache[_comment2Id]!;
        expect(withoutMeta.authorName, isNull);
        expect(withoutMeta.authorAvatar, isNull);
        expect(withoutMeta.upvotes, isNull);
        expect(withoutMeta.downvotes, isNull);
      },
    );
  });
}
