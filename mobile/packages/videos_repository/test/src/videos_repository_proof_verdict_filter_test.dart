// ABOUTME: Pins that a relay copy is judged by the verdict its bulk statistics
// ABOUTME: carry: accepted when verified, hidden when rejected or unanswered.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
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

class _MockVideoLocalStorage extends Mock implements VideoLocalStorage {}

const _pubkey =
    'd95aa8fc0eff8e488952495b8064991d27fb96ed8652f12cdedc5a4e8b5ae540';
final String _acceptedId = '1' * 64;
final String _rejectedId = '2' * 64;

const _rejection = ProofVerificationSummary(status: 'invalid', version: 1);
const _verified = ProofVerificationSummary(
  status: 'verified',
  level: 'verified_mobile',
  version: 1,
);

String _address(String id) => '34236:$_pubkey:$id';

/// A relay video whose tags claim a proof.
Event _relayVideo(
  String id, {
  required int createdAt,
  String? fileHash,
}) => Event.fromJson({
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
    if (fileHash != null) ['x', fileHash],
  ],
});

/// A newer revision [id] of the relay video at [dTag], playing [file].
Event _relayEdit(
  String id, {
  required String dTag,
  required String file,
  required int createdAt,
}) => Event.fromJson({
  'id': id,
  'pubkey': _pubkey,
  'created_at': createdAt,
  'kind': EventKind.videoVertical,
  'content': '',
  'sig': 'a' * 128,
  'tags': [
    ['d', dTag],
    ['url', 'https://media.divine.video/$file.mp4'],
    ['verification', 'verified_mobile'],
  ],
});

/// A distinct event id for the [n]th generated row.
String _rowId(int n) => n.toRadixString(16).padLeft(64, '0');

/// A Funnelcake row whose tags claim a proof; only [verified] carries the
/// backend's `verified` answer, the others its `present`.
VideoStats _restRow(String id, {bool verified = false, int? checkedAt}) =>
    VideoStats.fromJson({
      'id': id,
      'pubkey': _pubkey,
      'created_at': 1704067200,
      'kind': EventKind.videoVertical,
      'd_tag': id,
      'video_url': 'https://media.divine.video/$id.mp4',
      'proof': verified
          ? {
              'status': 'verified',
              'level': 'verified_mobile',
              'version': 1,
              'checked_at': ?checkedAt,
            }
          : const {'status': 'present', 'version': 1},
      'tags': const [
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
                proofSummary: id == _rejectedId ? _rejection : _verified,
              ),
          },
        ),
      );
      repository = VideosRepository(
        nostrClient: nostr,
        funnelcakeApiClient: api,
        visibilityPolicy: VideoVisibilityPolicy(
          isSourceHidden: (video) => !video.hasAcceptedProof,
          hiddenSourceReason: (_) => FeedHiddenReason.camera,
        ),
      );
    });

    test('For You keeps the reason when Popular has no fallback', () async {
      when(
        () => api.getRecommendations(
          pubkey: _pubkey,
          seed: any(named: 'seed'),
          seedVideoId: any(named: 'seedVideoId'),
          limit: any(named: 'limit'),
          sessionTopics: any(named: 'sessionTopics'),
          preferredLanguages: any(named: 'preferredLanguages'),
          viewerCountry: any(named: 'viewerCountry'),
        ),
      ).thenAnswer(
        (_) async => RecommendationsResponse(
          videos: [_restRow(_rejectedId)],
          source: 'personalized',
        ),
      );
      when(
        () => api.getWatchingVideos(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((_) async => []);
      final result = await repository.getRecommendedVideos(userPubkey: _pubkey);
      expect(result.videos, isEmpty);
      expect(result.hiddenReasons, {FeedHiddenReason.camera});
    });

    test('a non-proof rule hides the relay page before hydration', () async {
      final repo = VideosRepository(
        nostrClient: nostr,
        visibilityPolicy: VideoVisibilityPolicy(isShapeHidden: (_) => true),
      );
      final result = await repo.getHomeFeedVideos(authors: [_pubkey]);
      expect(result.videos, isEmpty);
      expect(result.hiddenReasons, {FeedHiddenReason.shape});
    });

    test('a deleted video is unavailable before viewer preferences apply', () {
      final repo = VideosRepository(
        nostrClient: nostr,
        deletedFilter: (_) => true,
        visibilityPolicy: VideoVisibilityPolicy(isShapeHidden: (_) => true),
      );
      final reasons = <FeedHiddenReason>{};
      expect(
        repo.applyContentPreferences([
          _restRow(_acceptedId).toVideoEvent(),
        ], onHidden: reasons.add),
        isEmpty,
      );
      expect(reasons, {FeedHiddenReason.unavailable});
    });

    test('reports only observed causes for a previously loaded window', () {
      final repo = VideosRepository(
        nostrClient: nostr,
        visibilityPolicy: VideoVisibilityPolicy(
          isUnavailable: (id) => id == _acceptedId,
          isSourceHidden: (_) => true,
          hiddenSourceReason: (_) => FeedHiddenReason.hosting,
        ),
      );
      final reasons = <FeedHiddenReason>{};
      final videos = repo.applyContentPreferences([
        _restRow(_acceptedId).toVideoEvent(),
        _restRow(_rejectedId).toVideoEvent(),
      ], onHidden: reasons.add);
      expect(videos, isEmpty);
      expect(reasons, {FeedHiddenReason.hosting, FeedHiddenReason.unavailable});
      expect(
        repo.hiddenReasonFor(
          _restRow(_acceptedId).toVideoEvent(),
          VideoVisibilityRule.expired,
        ),
        FeedHiddenReason.unavailable,
      );
    });

    test('hides a rejected video from the Following relay fallback', () async {
      final result = await repository.getHomeFeedVideos(authors: [_pubkey]);

      expect(result.videos.map((video) => video.id), equals([_acceptedId]));
    });

    group('the Following relay fallback blames no filter', () {
      test('when the relays ran out of time', () async {
        var timedOut = false;
        when(() => nostr.queryEventsDetailed(any())).thenAnswer(
          (_) async => (
            events: [_relayVideo(_rejectedId, createdAt: 1704067300)],
            timedOut: timedOut,
            noRelays: false,
          ),
        );
        Future<HomeFeedResult> read() =>
            repository.getHomeFeedVideos(authors: [_pubkey]);
        expect((await read()).hiddenReasons, {FeedHiddenReason.camera});

        timedOut = true;
        final result = await read();

        expect(result.videos, isEmpty);
        expect(result.hiddenReasons, isEmpty);
        expect(result.hasMore, isTrue);
      });

      test('when the backend could not be asked about a video', () async {
        final repo = VideosRepository(
          nostrClient: nostr,
          funnelcakeApiClient: api,
          visibilityPolicy: VideoVisibilityPolicy(
            isSourceHidden: (video) => !video.hasAcceptedProof,
            isShapeHidden: (video) => video.id == _rejectedId,
          ),
        );
        Future<HomeFeedResult> read() =>
            repo.getHomeFeedVideos(authors: [_pubkey]);
        expect((await read()).videos.single.id, _acceptedId);

        when(() => api.isDisposed).thenReturn(false);
        when(
          () => api.getBulkVideoStats(any()),
        ).thenThrow(Exception('bulk stats unavailable'));
        final result = await read();

        expect(result.videos, isEmpty);
        expect(result.hiddenReasons, isEmpty);
      });
    });

    test('hides a rejected video read by event ID', () async {
      final videos = await repository.getVideosByIds([
        _rejectedId,
        _acceptedId,
      ]);

      expect(videos.map((video) => video.id), equals([_acceptedId]));
    });

    test('hides a rejected video read by address', () async {
      when(
        () => api.getVideosByAuthor(pubkey: _pubkey),
      ).thenAnswer((_) async => const VideosByAuthorResponse(videos: []));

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

    group('reports a video the backend could not be asked about', () {
      setUp(() {
        when(() => api.isDisposed).thenReturn(false);
        when(
          () => api.getBulkVideoStats(any()),
        ).thenThrow(Exception('bulk stats unavailable'));
      });

      test('to a read of handed-over events', () async {
        final unanswered = <String>[];

        final videos = await repository.visibleVideosFromEvents(
          [_relayVideo(_acceptedId, createdAt: 1704067200)],
          onUnanswered: (video) => unanswered.add(video.id),
        );

        expect(videos, isEmpty);
        expect(unanswered, equals([_acceptedId]));
      });

      test('to a relay read by address', () async {
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async => QueryResult(
            events: [_relayVideo(_acceptedId, createdAt: 1704067200)],
            endedBy: QueryEnd.complete,
          ),
        );
        final unanswered = <String>[];

        final read = await repository.getVideosFromRelaysByAddressableIds(
          [_address(_acceptedId)],
          onUnanswered: (video) => unanswered.add(video.id),
        );

        expect(read.videos, isEmpty);
        expect(unanswered, equals([_acceptedId]));
      });

      test('to a read by address', () async {
        when(
          () => api.getVideosByAuthor(pubkey: _pubkey),
        ).thenAnswer((_) async => const VideosByAuthorResponse(videos: []));
        final unanswered = <String>[];

        final videos = await repository.getVideosByAddressableIds(
          [_address(_acceptedId)],
          onUnanswered: (video) => unanswered.add(video.id),
        );

        expect(videos, isEmpty);
        expect(unanswered, equals([_acceptedId]));
      });
    });

    group('read by address', () {
      QueryResult completeRead(List<Event> events) => QueryResult(
        events: events,
        endedBy: QueryEnd.complete,
        answeredNetworkRelayCount: 1,
      );

      test('asks Funnelcake for an archived Vine whose relay copy carries no '
          'mark', () async {
        final vineId = '7' * 64;
        when(() => api.isDisposed).thenReturn(false);
        when(() => api.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(stats: {}),
        );
        when(() => api.getVideosByAuthor(pubkey: _pubkey)).thenAnswer(
          (_) async => VideosByAuthorResponse(
            videos: [
              VideoStats.fromJson({
                'id': vineId,
                'pubkey': _pubkey,
                'created_at': 1704067200,
                'kind': EventKind.videoVertical,
                'd_tag': vineId,
                'video_url': 'https://media.divine.video/$vineId.mp4',
                'verified_archive': true,
              }),
            ],
          ),
        );
        final archiveAware = VideosRepository(
          nostrClient: nostr,
          funnelcakeApiClient: api,
          visibilityPolicy: testVisibilityPolicy(
            hidesSource: (video) =>
                !video.hasAcceptedProof && !video.countsAsArchiveVine,
          ),
        );
        when(() => nostr.queryEvents(any())).thenAnswer(
          (_) async => [_relayVideo(vineId, createdAt: 1704067200)],
        );

        final videos = await archiveAware.getVideosByAddressableIds([
          _address(vineId),
        ]);

        expect(videos.map((video) => video.id), equals([vineId]));
        expect(videos.single.isVerifiedArchive, isTrue);
      });

      test('keeps the answer that hid an archived Vine relay copy on its '
          'marked row', () async {
        final vineId = '7' * 64;
        when(() => api.isDisposed).thenReturn(false);
        var statsCalls = 0;
        when(() => api.getBulkVideoStats(any())).thenAnswer((_) async {
          if (++statsCalls > 1) throw Exception('bulk stats unavailable');
          return BulkVideoStatsResponse(
            stats: {
              vineId: BulkVideoStatsEntry(
                eventId: vineId,
                reactions: 0,
                comments: 0,
                reposts: 0,
                proofSummary: _rejection,
              ),
            },
          );
        });
        when(() => api.getVideosByAuthor(pubkey: _pubkey)).thenAnswer(
          (_) async => VideosByAuthorResponse(
            videos: [
              VideoStats.fromJson({
                'id': vineId,
                'pubkey': _pubkey,
                'created_at': 1704067200,
                'kind': EventKind.videoVertical,
                'd_tag': vineId,
                'video_url': 'https://media.divine.video/$vineId.mp4',
                'verified_archive': true,
              }),
            ],
          ),
        );
        final archiveAware = VideosRepository(
          nostrClient: nostr,
          funnelcakeApiClient: api,
          visibilityPolicy: testVisibilityPolicy(
            hidesSource: (video) =>
                !video.hasAcceptedProof && !video.countsAsArchiveVine,
          ),
        );
        when(() => nostr.queryEvents(any())).thenAnswer(
          (_) async => [_relayVideo(vineId, createdAt: 1704067200)],
        );

        final videos = await archiveAware.getVideosByAddressableIds([
          _address(vineId),
        ]);

        expect(statsCalls, equals(2));
        expect(videos.map((video) => video.id), equals([vineId]));
        expect(videos.single.isVerifiedArchive, isTrue);
        expect(videos.single.proofSummary, equals(_rejection));
      });

      test('does not fill an address with an older revision than the relay '
          'copy it hid', () async {
        when(() => api.isDisposed).thenReturn(false);
        when(() => nostr.queryEvents(any())).thenAnswer(
          (_) async => [
            _relayEdit(
              _rejectedId,
              dTag: _acceptedId,
              file: 'edited',
              createdAt: 1704067300,
            ),
          ],
        );
        when(() => api.getVideosByAuthor(pubkey: _pubkey)).thenAnswer(
          (_) async => VideosByAuthorResponse(
            videos: [_restRow(_acceptedId, verified: true)],
          ),
        );

        final videos = await repository.getVideosByAddressableIds([
          _address(_acceptedId),
        ]);

        expect(videos, isEmpty);
      });

      test(
        'keeps the rejection that hid a relay copy for its Funnelcake row',
        () async {
          when(() => api.isDisposed).thenReturn(false);
          var statsCalls = 0;
          when(() => api.getBulkVideoStats(any())).thenAnswer((_) async {
            if (++statsCalls > 1) throw Exception('bulk stats unavailable');
            return BulkVideoStatsResponse(
              stats: {
                _rejectedId: BulkVideoStatsEntry(
                  eventId: _rejectedId,
                  reactions: 0,
                  comments: 0,
                  reposts: 0,
                  proofSummary: _rejection,
                ),
              },
            );
          });
          when(() => api.getVideosByAuthor(pubkey: _pubkey)).thenAnswer(
            (_) async => VideosByAuthorResponse(
              videos: [_restRow(_rejectedId, verified: true)],
            ),
          );

          final videos = await repository.getVideosByAddressableIds([
            _address(_rejectedId),
          ]);

          expect(statsCalls, equals(1));
          expect(videos, isEmpty);
        },
      );

      test('does not report a video Funnelcake answers for after its verdict '
          'could not be fetched', () async {
        when(() => api.isDisposed).thenReturn(false);
        when(
          () => api.getBulkVideoStats(any()),
        ).thenThrow(Exception('bulk stats unavailable'));
        when(() => api.getVideosByAuthor(pubkey: _pubkey)).thenAnswer(
          (_) async => VideosByAuthorResponse(
            videos: [_restRow(_acceptedId, verified: true)],
          ),
        );
        final unanswered = <String>[];

        final videos = await repository.getVideosByAddressableIds(
          [_address(_acceptedId)],
          onUnanswered: (video) => unanswered.add(video.id),
        );

        expect(videos.map((video) => video.id), equals([_acceptedId]));
        expect(unanswered, isEmpty);
      });

      test('is incomplete when a verdict could not be fetched', () async {
        when(() => api.isDisposed).thenReturn(false);
        when(
          () => api.getBulkVideoStats(any()),
        ).thenThrow(Exception('bulk stats unavailable'));
        when(
          () => api.getVideosByAuthor(pubkey: _pubkey),
        ).thenAnswer((_) async => const VideosByAuthorResponse(videos: []));
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async =>
              completeRead([_relayVideo(_acceptedId, createdAt: 1704067200)]),
        );

        final resolved = await repository.resolveVideosByAddressableIds([
          _address(_acceptedId),
        ]);

        expect(resolved.videos, isEmpty);
        expect(resolved.complete, isFalse);
      });

      test('is complete when the backend answered every verdict', () async {
        when(() => api.isDisposed).thenReturn(false);
        when(
          () => api.getVideosByAuthor(pubkey: _pubkey),
        ).thenAnswer((_) async => const VideosByAuthorResponse(videos: []));
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async =>
              completeRead([_relayVideo(_rejectedId, createdAt: 1704067300)]),
        );

        final resolved = await repository.resolveVideosByAddressableIds([
          _address(_rejectedId),
        ]);

        expect(resolved.videos, isEmpty);
        expect(resolved.complete, isTrue);
      });
    });

    group('local search', () {
      Event titled(String id, String title) => Event.fromJson({
        ..._relayVideo(id, createdAt: 1704067200).toJson(),
        'tags': [
          ['d', id],
          ['url', 'https://media.divine.video/$id.mp4'],
          ['title', title],
        ],
      });

      test('asks only about matches, and gives up on a backend that does '
          'not answer', () {
        fakeAsync((async) {
          final storage = _MockVideoLocalStorage();
          when(
            () => storage.searchEvents(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => [
              titled(_acceptedId, 'cats'),
              titled(_rejectedId, 'x'),
            ],
          );
          when(
            () => storage.getEventsByHashtags(
              hashtags: any(named: 'hashtags'),
              limit: any(named: 'limit'),
            ),
          ).thenAnswer((_) async => []);
          when(() => api.isDisposed).thenReturn(false);
          final asked = <List<String>>[];
          when(() => api.getBulkVideoStats(any())).thenAnswer((call) {
            asked.add(call.positionalArguments.first as List<String>);
            return Completer<BulkVideoStatsResponse>().future;
          });
          List<VideoEvent>? found;

          unawaited(
            VideosRepository(
              nostrClient: nostr,
              funnelcakeApiClient: api,
              localStorage: storage,
              visibilityPolicy: testVisibilityPolicy(
                hidesSource: (video) => !video.hasAcceptedProof,
              ),
            ).searchVideosLocally(query: 'cats').then((v) => found = v),
          );
          async.elapse(const Duration(seconds: 4));

          expect(
            asked,
            equals([
              [_acceptedId],
            ]),
          );
          expect(found, isEmpty);
        });
      });
    });

    group('members feed relay merge', () {
      final editId = '5' * 64;
      final relayOnlyId = '6' * 64;

      void serve({
        required List<Event> relay,
        Map<String, ProofVerificationSummary>? verdicts,
      }) {
        when(() => api.isDisposed).thenReturn(false);
        when(
          () => api.getVideosByAuthors(
            authors: any(named: 'authors'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            before: any(named: 'before'),
            sort: any(named: 'sort'),
          ),
        ).thenAnswer(
          (_) async => RecentVideosResponse(
            videos: [_restRow(_acceptedId, verified: true)],
            serverItemCount: 1,
            hasMore: false,
          ),
        );
        when(
          () => nostr.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async => (events: relay, timedOut: false, noRelays: false),
        );
        when(() => api.getBulkVideoStats(any())).thenAnswer((call) async {
          if (verdicts == null) throw Exception('bulk stats unavailable');
          final ids = call.positionalArguments.first as List<String>;
          return BulkVideoStatsResponse(
            stats: {
              for (final id in ids)
                if (verdicts[id] case final verdict?)
                  id: BulkVideoStatsEntry(
                    eventId: id,
                    reactions: 0,
                    comments: 0,
                    reposts: 0,
                    proofSummary: verdict,
                  ),
            },
          );
        });
      }

      Future<List<String>> shown() async => [
        for (final video in await repository.getVideosByAuthors(
          authorPubkeys: [_pubkey],
        ))
          video.id,
      ];

      test('leaves out a relay-only video the backend could not be asked '
          'about beside an edit it replaced', () async {
        serve(
          relay: [
            // The same file keeps the API row's verdict.
            _relayEdit(
              editId,
              dTag: _acceptedId,
              file: _acceptedId,
              createdAt: 1704067300,
            ),
            _relayVideo(relayOnlyId, createdAt: 1704067250),
          ],
        );

        expect(await shown(), equals([editId]));
      });

      test('replaces a verified row with an edit of another file the backend '
          'verifies', () async {
        serve(
          relay: [
            _relayEdit(
              editId,
              dTag: _acceptedId,
              file: 'other',
              createdAt: 1704067300,
            ),
          ],
          verdicts: {editId: _verified},
        );

        expect(await shown(), equals([editId]));
      });

      test('keeps the verified row when the backend rejects an edit of '
          'another file', () async {
        serve(
          relay: [
            _relayEdit(
              editId,
              dTag: _acceptedId,
              file: 'other',
              createdAt: 1704067300,
            ),
          ],
          verdicts: {editId: _rejection},
        );

        expect(await shown(), equals([_acceptedId]));
      });

      group('with two edits of other files', () {
        final olderEditId = '8' * 64;
        List<Event> twoEdits() => [
          _relayEdit(
            editId,
            dTag: _acceptedId,
            file: 'newer',
            createdAt: 1704067300,
          ),
          _relayEdit(
            olderEditId,
            dTag: _acceptedId,
            file: 'older',
            createdAt: 1704067250,
          ),
        ];

        test('shows the newer when the backend verifies both', () async {
          serve(
            relay: twoEdits(),
            verdicts: {editId: _verified, olderEditId: _verified},
          );

          expect(await shown(), equals([editId]));
        });

        test('shows the older when the backend rejects the newer', () async {
          serve(
            relay: twoEdits(),
            verdicts: {editId: _rejection, olderEditId: _verified},
          );

          expect(await shown(), equals([olderEditId]));
        });
      });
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

    test('keeps a relay copy hidden when the backend has no answer', () async {
      when(
        () => api.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));

      final videos = await repository.getVideosByIds([_acceptedId]);

      expect(videos, isEmpty);
    });

    test('withholds a private list video it cannot ask about', () async {
      final withheld = <String>[];

      final lists = await repository
          .watchVideosForList(
            [_acceptedId],
            relayOnly: true,
            onContentFiltered: withheld.add,
          )
          .toList();

      expect(lists.last, isEmpty);
      expect(withheld, equals([_acceptedId]));
      verifyNever(() => api.getBulkVideoStats(any()));
    });

    test('hands a route its video once the verdict accepts it', () async {
      when(() => nostr.queryEvents(any())).thenAnswer(
        (_) async => [_relayVideo(_acceptedId, createdAt: 1704067200)],
      );

      final withStats = repository.fetchVideoWithStatsForRouteId(
        _address(_acceptedId),
      );
      final playable = repository.pendingPlayableRoute(_address(_acceptedId));

      expect((await withStats)?.id, equals(_acceptedId));
      expect((await playable)?.proofSummary, equals(_verified));
    });

    test(
      'keeps the reason for an empty Latest page local to that read',
      () async {
        var first = true;
        when(
          () => api.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
          ),
        ).thenAnswer((_) async {
          final rows = first ? [_restRow(_rejectedId)] : <VideoStats>[];
          first = false;
          return RecentVideosResponse(
            videos: rows,
            serverItemCount: rows.length,
            hasMore: false,
          );
        });

        final hidden = await repository.getNewVideos();
        expect(hidden.videos, isEmpty);
        expect(hidden.hiddenReasons, {FeedHiddenReason.camera});
        expect((await repository.getNewVideos()).hiddenReasons, isEmpty);
      },
    );

    test('ends Following after pages the filter hid entirely', () async {
      var requests = 0;
      when(
        () => api.getHomeFeed(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer((_) async {
        requests++;
        return HomeFeedResponse(
          videos: [_restRow(_rowId(requests))],
          nextCursor: 1704067200 - requests,
          hasMore: true,
        );
      });

      final result = await repository.getHomeFeedVideos(
        authors: [_pubkey],
        userPubkey: _pubkey,
      );

      expect(requests, equals(maxSeenOnlyFeedPages));
      expect(result.hiddenReasons, {FeedHiddenReason.camera});
      expect(result.videos, isEmpty);
      expect(result.hasMore, isFalse);
    });

    test('keeps a newer verified answer over an older bulk one', () async {
      when(() => api.getBulkVideoStats(any())).thenAnswer(
        (_) async => BulkVideoStatsResponse(
          stats: {
            _acceptedId: BulkVideoStatsEntry(
              eventId: _acceptedId,
              reactions: 0,
              comments: 0,
              reposts: 0,
              proofSummary: ProofVerificationSummary(
                status: 'present',
                version: 1,
                checkedAt: DateTime.utc(2024),
              ),
            ),
          },
        ),
      );
      when(
        () => api.getHomeFeed(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          before: any(named: 'before'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResponse(
          videos: [
            _restRow(_acceptedId, verified: true, checkedAt: 1735689600),
          ],
        ),
      );

      final result = await repository.getHomeFeedVideos(
        authors: [_pubkey],
        userPubkey: _pubkey,
      );

      expect(
        result.videos.map((video) => video.proofSummary?.status),
        equals(['verified']),
      );
    });

    test('hides a New Creators video a later bulk answer rejects', () async {
      when(() => api.getBulkVideoStats(any())).thenAnswer(
        (_) async => BulkVideoStatsResponse(
          stats: {
            _acceptedId: BulkVideoStatsEntry(
              eventId: _acceptedId,
              reactions: 0,
              comments: 0,
              reposts: 0,
              proofSummary: ProofVerificationSummary(
                status: 'invalid',
                version: 1,
                checkedAt: DateTime.utc(2026),
              ),
            ),
          },
        ),
      );
      when(
        () => api.getRecentVideosPage(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          newCreatorsOnly: true,
        ),
      ).thenAnswer(
        (_) async => RecentVideosResponse(
          videos: [
            _restRow(_acceptedId, verified: true, checkedAt: 1735689600),
          ],
          serverItemCount: 1,
          hasMore: false,
        ),
      );

      final result = await repository.getNewCreatorVideos();

      expect(result.videos, isEmpty);
    });

    group('New', () {
      void stubRecentApi(List<VideoStats> rows) {
        when(
          () => api.getRecentVideosPage(
            limit: any(named: 'limit'),
            before: any(named: 'before'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer(
          (_) async => RecentVideosResponse(
            videos: rows,
            serverItemCount: rows.length,
            hasMore: false,
          ),
        );
      }

      void stubRelayRefresh(List<Event> events) {
        when(
          () => nostr.readEvents(
            any(),
            useCache: false,
            preserveAllPageEvents: true,
          ),
        ).thenAnswer(
          (_) async => QueryResult(
            events: events,
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
          ),
        );
      }

      test(
        'keeps a verified API row on refresh when the relay has it too',
        () async {
          when(() => api.getBulkVideoStats(any())).thenAnswer(
            (_) async => const BulkVideoStatsResponse(stats: {}),
          );
          stubRecentApi([_restRow(_acceptedId, verified: true)]);
          stubRelayRefresh([_relayVideo(_acceptedId, createdAt: 1704067200)]);

          final result = await repository.getNewVideos(skipCache: true);

          expect(result.videos.map((video) => video.id), equals([_acceptedId]));
        },
      );

      test('keeps a verified API row on refresh behind an edit the backend '
          'could not be asked about', () async {
        when(() => api.isDisposed).thenReturn(false);
        when(
          () => api.getBulkVideoStats(any()),
        ).thenThrow(Exception('bulk stats unavailable'));
        stubRecentApi([_restRow(_acceptedId, verified: true)]);
        stubRelayRefresh([
          _relayEdit(
            '5' * 64,
            dTag: _acceptedId,
            file: 'other',
            createdAt: 1704067300,
          ),
        ]);

        final result = await repository.getNewVideos(skipCache: true);

        expect(result.videos.map((video) => video.id), equals([_acceptedId]));
      });

      test('shows a relay video on refresh once its verdict accepts it', () {
        stubRecentApi(const []);
        stubRelayRefresh([
          _relayVideo(_rejectedId, createdAt: 1704067300),
          _relayVideo(_acceptedId, createdAt: 1704067200),
        ]);

        expect(
          repository
              .getNewVideos(skipCache: true)
              .then((result) => result.videos.map((video) => video.id)),
          completion(equals([_acceptedId])),
        );
      });

      void failRecentApi() => when(
        () => api.getRecentVideosPage(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
          cursor: any(named: 'cursor'),
        ),
      ).thenThrow(const FunnelcakeException('recent feed unavailable'));

      test('stops the relay fallback after pages it hid entirely and hands '
          'back the cursor', () async {
        failRecentApi();
        when(() => api.isDisposed).thenReturn(false);
        when(() => api.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(stats: {}),
        );
        var requests = 0;
        when(
          () => nostr.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((invocation) async {
          requests++;
          final filter =
              (invocation.positionalArguments.first as List<Filter>).single;
          final top = filter.until ?? 1704067200;
          return QueryResult(
            events: [
              for (var n = 0; n < filter.limit!; n++)
                _relayVideo(_rowId(requests * 100 + n), createdAt: top - n),
            ],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            confirmedExhaustive: true,
          );
        });

        final result = await repository.getNewVideos(limit: 2);

        expect(requests, equals(maxSeenOnlyFeedPages));
        expect(result.hiddenReasons, {FeedHiddenReason.camera});
        expect(result.videos, isEmpty);
        expect(result.hasMore, isTrue);
        expect(result.paginationCursor, isNotNull);
      });

      test('fails a relay fallback first page it could not ask about, so a '
          'refresh keeps its list', () async {
        failRecentApi();
        when(() => api.isDisposed).thenReturn(false);
        when(
          () => api.getBulkVideoStats(any()),
        ).thenThrow(Exception('bulk stats unavailable'));
        var requests = 0;
        when(
          () => nostr.readEvents(any(), preserveAllPageEvents: true),
        ).thenAnswer((_) async {
          requests++;
          return QueryResult(
            events: [_relayVideo(_acceptedId, createdAt: 1704067200)],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            confirmedExhaustive: true,
          );
        });

        await expectLater(
          repository.getNewVideos(limit: 2),
          throwsA(isA<ProofVerdictUnavailableException>()),
        );
        expect(requests, equals(1));
      });
    });

    group('Popular', () {
      void stubPopular(List<VideoStats> Function(int request) page) {
        var requests = 0;
        when(
          () => api.getV2PopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            before: any(named: 'before'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) async {
          requests++;
          return V2PopularVideosResponse(
            videos: page(requests),
            nextCursor: 'p:$requests',
            hasMore: true,
          );
        });
      }

      test('ends after pages the filter hid entirely', () async {
        var requests = 0;
        stubPopular((request) {
          requests = request;
          return [_restRow(_rowId(request))];
        });

        final page = await repository.getPopularVideosPage(
          variant: PopularVideosVariant.native,
          limit: 2,
          skipCache: true,
        );

        expect(requests, equals(maxSeenOnlyFeedPages));
        expect(page.hiddenReasons, {FeedHiddenReason.camera});
        expect(page.videos, isEmpty);
        expect(page.hasMore, isFalse);
      });

      test('hands over what it found, with the cursor to resume', () async {
        var requests = 0;
        stubPopular((request) {
          requests = request;
          return [_restRow(_rowId(request), verified: request == 1)];
        });

        final page = await repository.getPopularVideosPage(
          variant: PopularVideosVariant.native,
          limit: 2,
          skipCache: true,
        );

        expect(requests, equals(maxSeenOnlyFeedPages + 1));
        expect(page.videos.map((video) => video.id), equals([_rowId(1)]));
        expect(page.hasMore, isTrue);
        expect(page.nextCursor, equals('p:${maxSeenOnlyFeedPages + 1}'));
      });
    });

    test('tops up a New Creators page it hid a video from', () async {
      final nextId = '3' * 64;
      when(
        () => api.getRecentVideosPage(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          newCreatorsOnly: true,
        ),
      ).thenAnswer((invocation) async {
        final cursor = invocation.namedArguments[#cursor] as String?;
        return RecentVideosResponse(
          videos: cursor == null
              ? [_restRow(_rejectedId), _restRow(_acceptedId, verified: true)]
              : [_restRow(nextId, verified: true)],
          serverItemCount: cursor == null ? 2 : 1,
          nextCursor: cursor == null ? 'p:2' : 'p:3',
          hasMore: cursor == null,
        );
      });

      final result = await repository.getNewCreatorVideos(limit: 2);

      expect(
        result.videos.map((video) => video.id),
        equals([_acceptedId, nextId]),
      );
    });

    test('ends New Creators after pages the filter hid entirely', () async {
      var requests = 0;
      when(
        () => api.getRecentVideosPage(
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          newCreatorsOnly: true,
        ),
      ).thenAnswer((_) async {
        requests++;
        return RecentVideosResponse(
          videos: [
            _restRow(_rowId(requests)),
            _restRow(_rowId(requests + 1000)),
          ],
          serverItemCount: 2,
          nextCursor: 'p:$requests',
          hasMore: true,
        );
      });

      final result = await repository.getNewCreatorVideos(limit: 2);

      expect(requests, equals(maxSeenOnlyFeedPages));
      expect(result.hiddenReasons, {FeedHiddenReason.camera});
      expect(result.videos, isEmpty);
      expect(result.hasMore, isFalse);
    });
  });

  group('a video hidden for want of a proof verdict', () {
    late _MockNostrClient nostr;
    late _MockFunnelcakeApiClient api;
    late VideosRepository repository;
    final handedOver = [
      _relayVideo(_rejectedId, createdAt: 1704067300),
      _relayVideo(_acceptedId, createdAt: 1704067200),
    ];

    setUp(() {
      nostr = _MockNostrClient();
      api = _MockFunnelcakeApiClient();
      when(() => nostr.publicKey).thenReturn('');
      when(() => api.isAvailable).thenReturn(true);
      when(() => api.isDisposed).thenReturn(false);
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
                proofSummary: id == _rejectedId ? _rejection : _verified,
              ),
          },
        ),
      );
      repository = VideosRepository(
        nostrClient: nostr,
        funnelcakeApiClient: api,
        visibilityPolicy: testVisibilityPolicy(
          hidesSource: (video) => !video.hasAcceptedProof,
        ),
      );
    });

    test('is shown from events handed over once accepted', () async {
      final videos = await repository.visibleVideosFromEvents(handedOver);

      expect(videos.map((video) => video.id), equals([_acceptedId]));
    });

    test('is shown from a file-hash read once accepted', () async {
      final hash = 'f' * 64;
      final events = [
        _relayVideo(_rejectedId, createdAt: 1704067300, fileHash: hash),
        _relayVideo(_acceptedId, createdAt: 1704067200, fileHash: hash),
      ];
      when(
        () => nostr.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: events, timedOut: false, noRelays: false),
      );

      final videos = await repository.getVideosByFileHash(hash);

      expect(videos.map((video) => video.id), equals([_acceptedId]));
    });

    test('is shown from a relay-only address read once accepted', () async {
      when(() => nostr.readEvents(any())).thenAnswer(
        (_) async => QueryResult(
          events: handedOver,
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );

      final read = await repository.getVideosFromRelaysByAddressableIds([
        _address(_rejectedId),
        _address(_acceptedId),
      ]);

      expect(read.videos.map((video) => video.id), equals([_acceptedId]));
    });

    test('is not asked about when the preferences show it anyway', () async {
      final open = VideosRepository(
        nostrClient: nostr,
        funnelcakeApiClient: api,
      );

      final videos = await open.visibleVideosFromEvents(handedOver);

      expect(videos, hasLength(2));
      verifyNever(() => api.getBulkVideoStats(any()));
    });

    test('stays hidden when the backend is unavailable', () async {
      when(() => api.isAvailable).thenReturn(false);

      final videos = await repository.visibleVideosFromEvents(handedOver);

      expect(videos, isEmpty);
      verifyNever(() => api.getBulkVideoStats(any()));
    });

    test('fails a route lookup the backend could not answer', () async {
      when(() => nostr.queryEvents(any())).thenAnswer(
        (_) async => [_relayVideo(_acceptedId, createdAt: 1704067200)],
      );
      when(
        () => api.getBulkVideoStats(any()),
      ).thenAnswer((_) async => throw Exception('stats down'));

      await expectLater(
        repository.lookupVideoForRouteId(_address(_acceptedId)),
        throwsA(
          isA<ProofVerdictUnavailableException>().having(
            (error) => error.toString(),
            'message a log prints',
            contains('proof verdict'),
          ),
        ),
      );
    });

    test('stays hidden from a New refresh its verdict misses', () async {
      final apiRowId = _rowId(9);
      final pendingVerdict = Completer<BulkVideoStatsResponse>();
      when(() => api.getBulkVideoStats(any())).thenAnswer((invocation) {
        final ids = invocation.positionalArguments.first as List<String>;
        if (ids.contains(_acceptedId)) return pendingVerdict.future;
        return Future.value(const BulkVideoStatsResponse(stats: {}));
      });
      when(
        () => api.getRecentVideosPage(
          limit: any(named: 'limit'),
          before: any(named: 'before'),
          cursor: any(named: 'cursor'),
        ),
      ).thenAnswer(
        (_) async => RecentVideosResponse(
          videos: [_restRow(apiRowId, verified: true)],
          serverItemCount: 1,
          hasMore: false,
        ),
      );
      when(
        () => nostr.readEvents(
          any(),
          useCache: false,
          preserveAllPageEvents: true,
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [_relayVideo(_acceptedId, createdAt: 1704067300)],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );
      final refreshing = VideosRepository(
        nostrClient: nostr,
        funnelcakeApiClient: api,
        visibilityPolicy: testVisibilityPolicy(
          hidesSource: (video) => !video.hasAcceptedProof,
        ),
        recentRelayRefreshTimeout: const Duration(milliseconds: 50),
      );

      final result = await refreshing.getNewVideos(skipCache: true);

      expect(result.videos.map((video) => video.id), equals([apiRowId]));
      verify(
        () => api.getBulkVideoStats(any(that: contains(_acceptedId))),
      ).called(1);
    });

    test('keeps Following open after pages it could not ask about', () async {
      when(
        () => api.getBulkVideoStats(any()),
      ).thenAnswer((_) async => throw Exception('stats down'));
      var requests = 0;
      when(
        () => nostr.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer((invocation) async {
        requests++;
        final filter =
            (invocation.positionalArguments.first as List<Filter>).single;
        final top = (filter.until ?? 1704067200) - 1;
        return (
          events: [
            for (var n = 0; n < filter.limit!; n++)
              _relayVideo(_rowId(requests * 100 + n), createdAt: top - n),
          ],
          timedOut: false,
          noRelays: false,
        );
      });

      final result = await repository.getHomeFeedVideos(
        authors: [_pubkey],
        limit: 2,
        hideSeen: false,
      );

      expect(requests, equals(maxSeenOnlyFeedPages));
      expect(result.videos, isEmpty);
      expect(result.hasMore, isTrue);
    });
  });
}
