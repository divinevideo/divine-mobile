// ABOUTME: Pins that a feed hides a video once its bulk statistics carry the
// ABOUTME: backend's rejection, which a relay copy passes the filter without.

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/test_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

const _pubkey =
    'd95aa8fc0eff8e488952495b8064991d27fb96ed8652f12cdedc5a4e8b5ae540';
final String _acceptedId = '1' * 64;
final String _rejectedId = '2' * 64;

const _rejection = ProofVerificationSummary(status: 'invalid', version: 1);

String _address(String id) => '34236:$_pubkey:$id';

/// A relay video whose tags claim a proof.
Event _relayVideo(String id, {required int createdAt}) => Event.fromJson({
  'id': id,
  'pubkey': _pubkey,
  'created_at': createdAt,
  'kind': EventKind.videoVertical,
  'content': '',
  'sig': 'a' * 128,
  'tags': [
    ['d', id],
    ['url', 'https://media.divine.video/$id.mp4'],
    ['verification', 'verified_mobile'],
  ],
});

void main() {
  setUpAll(() => registerFallbackValue(<Filter>[]));

  group('a content filter that needs an accepted proof', () {
    late _MockNostrClient nostr;
    late _MockFunnelcakeApiClient api;
    late VideosRepository repository;

    setUp(() {
      nostr = _MockNostrClient();
      api = _MockFunnelcakeApiClient();
      final events = [
        _relayVideo(_rejectedId, createdAt: 1704067300),
        _relayVideo(_acceptedId, createdAt: 1704067200),
      ];
      when(() => nostr.publicKey).thenReturn('');
      when(() => nostr.queryEvents(any())).thenAnswer((_) async => events);
      when(
        () => nostr.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: events, timedOut: false, noRelays: false),
      );
      when(() => api.isAvailable).thenReturn(true);
      when(() => api.getVideoEvent(any())).thenAnswer((_) async => null);
      when(() => api.getBulkVideoStats(any())).thenAnswer(
        (_) async => BulkVideoStatsResponse(
          stats: {
            for (final id in [_acceptedId, _rejectedId])
              id: BulkVideoStatsEntry(
                eventId: id,
                reactions: 0,
                comments: 0,
                reposts: 0,
                proofSummary: id == _rejectedId ? _rejection : null,
              ),
          },
        ),
      );
      repository = VideosRepository(
        nostrClient: nostr,
        funnelcakeApiClient: api,
        visibilityPolicy: testVisibilityPolicy(
          hides: (video) => !video.hasAcceptedProof,
        ),
      );
    });

    test('hides a rejected video from the Following relay fallback', () async {
      final result = await repository.getHomeFeedVideos(authors: [_pubkey]);

      expect(result.videos.map((video) => video.id), equals([_acceptedId]));
    });

    test('hides a rejected video read by event ID', () async {
      final videos = await repository.getVideosByIds([
        _rejectedId,
        _acceptedId,
      ]);

      expect(videos.map((video) => video.id), equals([_acceptedId]));
    });

    test('hides a rejected video read by address', () async {
      final videos = await repository.getVideosByAddressableIds([
        _address(_rejectedId),
        _address(_acceptedId),
      ]);

      expect(videos.map((video) => video.id), equals([_acceptedId]));
    });

    test('hides a rejected relay-only video from the members feed', () async {
      when(
        () => api.getVideosByAuthors(
          authors: any(named: 'authors'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          before: any(named: 'before'),
          sort: any(named: 'sort'),
        ),
      ).thenAnswer(
        (_) async => const RecentVideosResponse(
          videos: [],
          serverItemCount: 0,
          hasMore: false,
        ),
      );

      final videos = await repository.getVideosByAuthors(
        authorPubkeys: [_pubkey],
      );

      expect(videos.map((video) => video.id), equals([_acceptedId]));
    });

    test('reports a rejected video as hidden to a route lookup', () async {
      when(
        () => nostr.queryEvents(any()),
      ).thenAnswer(
        (_) async => [_relayVideo(_rejectedId, createdAt: 1704067300)],
      );

      final result = await repository.lookupVideoForRouteId(
        _address(_rejectedId),
      );

      // The detail screen names the setting from the video's own answer.
      expect(
        result,
        isA<VideoRouteHiddenByFilter>().having(
          (hidden) => hidden.video.proofSummary,
          'video.proofSummary',
          equals(_rejection),
        ),
      );
    });

    test('keeps paging a full New Creators page it hid a video from', () async {
      when(
        () => api.getRecentVideosPage(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          newCreatorsOnly: true,
        ),
      ).thenAnswer(
        (_) async => RecentVideosResponse(
          videos: [
            for (final id in [_rejectedId, _acceptedId])
              VideoStats.fromJson({
                'id': id,
                'pubkey': _pubkey,
                'created_at': 1704067200,
                'kind': EventKind.videoVertical,
                'd_tag': id,
                'video_url': 'https://media.divine.video/$id.mp4',
                'proof': const {'status': 'present', 'version': 1},
                'tags': const [
                  ['verification', 'verified_mobile'],
                ],
              }),
          ],
          serverItemCount: 2,
          nextCursor: 'p:next',
        ),
      );

      final result = await repository.getNewCreatorVideos(limit: 2);

      expect(result.videos.map((video) => video.id), equals([_acceptedId]));
      expect(result.hasMore, isTrue);
    });
  });
}
