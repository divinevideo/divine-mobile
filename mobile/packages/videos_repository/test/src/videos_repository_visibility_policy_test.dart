// ABOUTME: Pins that a video gets the same answer whether a relay or the API
// ABOUTME: returned it, and which rules a read leaves to the list showing it.

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

final String _videoId = '1' * 64;
final String _author = 'a' * 64;
final String _blockedAuthor = 'd' * 64;
final String _reposter = 'e' * 64;
final String _rootId = '2' * 64;

final DateTime _now = DateTime.utc(2026, 12, 25, 12);
final int _nowSeconds = _now.millisecondsSinceEpoch ~/ 1000;

const _dTag = 'video';
const _urlTag = ['url', 'https://media.example.com/video.mp4'];
final List<List<String>> _replyTags = [
  _urlTag,
  ['E', _rootId],
  ['e', _rootId],
];

Map<String, dynamic> _json({
  required List<List<String>> tags,
  String? pubkey,
}) => {
  'id': _videoId,
  'pubkey': pubkey ?? _author,
  'created_at': _nowSeconds - 60,
  'kind': EventKind.videoVertical,
  'content': 'a video',
  'sig': 'f' * 128,
  'tags': [
    ['d', _dTag],
    ...tags,
  ],
};

VideoStats _row(Map<String, dynamic> event) => VideoStats.fromJson({
  'event': event,
  'stats': const {
    'reactions': 0,
    'comments': 0,
    'reposts': 0,
    'engagement_score': 0,
  },
});

/// Every rule that depends on the viewer, decided by one tag each.
VideoVisibilityPolicy _policy({Set<String> unavailable = const {}}) =>
    VideoVisibilityPolicy(
      isAuthorBlocked: (pubkey) => pubkey == _blockedAuthor,
      isReposterBlocked: (pubkey) => pubkey == _reposter,
      isUnavailable: unavailable.contains,
      isSourceHidden: (video) => video.hashtags.contains('elsewhere'),
      resolveLabels: (video) => (
        hide: video.contentWarningLabels.contains('nudity'),
        warnLabels: [
          if (video.contentWarningLabels.contains('violence')) 'violence',
        ],
      ),
      isShapeHidden: (video) => video.hashtags.contains('portrait'),
    );

void main() {
  setUpAll(() => registerFallbackValue(<Filter>[]));

  group('visibility policy', () {
    late _MockNostrClient nostr;
    late _MockFunnelcakeApiClient api;

    setUp(() {
      nostr = _MockNostrClient();
      api = _MockFunnelcakeApiClient();
      when(() => api.isAvailable).thenReturn(true);
    });

    VideosRepository build({
      Set<String> unavailable = const {},
      DeletedVideoFilter? deletedFilter,
      NewerVideoRevisionLookup? newerRevisionOf,
      void Function(List<VideoEvent> videos)? onVisibleVideos,
    }) => VideosRepository(
      nostrClient: nostr,
      funnelcakeApiClient: api,
      visibilityPolicy: _policy(unavailable: unavailable),
      deletedFilter: deletedFilter,
      newerRevisionOf: newerRevisionOf,
      onVisibleVideos: onVisibleVideos,
      now: () => _now,
    );

    Future<VideoEvent?> readFromRelay(
      VideosRepository repository,
      Map<String, dynamic> event,
    ) async => (await repository.visibleVideosFromEvents([
      Event.fromJson(event),
    ])).firstOrNull;

    Future<VideoEvent?> readFromApi(
      VideosRepository repository,
      Map<String, dynamic> event,
    ) async {
      when(
        () => api.getVideosByHashtagPage(hashtag: any(named: 'hashtag')),
      ).thenAnswer((_) async => (videos: [_row(event)], nextCursor: null));
      final page = await repository.getHashtagFeedVideos(hashtag: 'any');
      expect(page.succeeded, isTrue);
      return page.videos.singleOrNull;
    }

    group('relay and API reads', () {
      final hidden = <String, Map<String, dynamic>>{
        'by a blocked author': _json(tags: [_urlTag], pubkey: _blockedAuthor),
        'kept in its thread': _json(tags: _replyTags),
        'without media': _json(tags: const []),
        'served over plain HTTP': _json(
          tags: [
            ['url', 'http://media.example.com/video.mp4'],
          ],
        ),
        'that expires now': _json(
          tags: [
            _urlTag,
            ['expiration', '$_nowSeconds'],
          ],
        ),
        'from a source the viewer turned off': _json(
          tags: [
            _urlTag,
            ['t', 'elsewhere'],
          ],
        ),
        'with a label the viewer hides': _json(
          tags: [
            _urlTag,
            ['content-warning', 'nudity'],
          ],
        ),
        'in a shape the viewer turned off': _json(
          tags: [
            _urlTag,
            ['t', 'portrait'],
          ],
        ),
      };
      for (final MapEntry(key: name, value: event) in hidden.entries) {
        test('both hide a video $name', () async {
          final repository = build();

          expect(await readFromRelay(repository, event), isNull);
          expect(await readFromApi(repository, event), isNull);
        });
      }

      final shown = <String, (Map<String, dynamic>, List<String>)>{
        'no rule hides': (_json(tags: [_urlTag]), const []),
        'with a label the viewer is warned about': (
          _json(
            tags: [
              _urlTag,
              ['content-warning', 'violence'],
            ],
          ),
          ['violence'],
        ),
        'that is a reply also shared to feeds': (
          _json(
            tags: [
              ..._replyTags,
              [videoReplyVisibilityTagName, videoReplyVisibilityFeedValue],
            ],
          ),
          const [],
        ),
        'that expires a second from now': (
          _json(
            tags: [
              _urlTag,
              ['expiration', '${_nowSeconds + 1}'],
            ],
          ),
          const [],
        ),
      };
      for (final MapEntry(key: name, value: (event, warnLabels))
          in shown.entries) {
        test('both show a video $name', () async {
          final repository = build();

          final fromRelay = await readFromRelay(repository, event);
          final fromApi = await readFromApi(repository, event);

          expect(fromRelay?.id, equals(_videoId));
          expect(fromApi?.id, equals(_videoId));
          expect(fromRelay?.warnLabels, equals(warnLabels));
          expect(fromApi?.warnLabels, equals(warnLabels));
        });
      }

      test('both keep a video this device found unavailable', () async {
        final repository = build(unavailable: {_videoId});
        final event = _json(tags: [_urlTag]);

        expect((await readFromRelay(repository, event))?.id, equals(_videoId));
        expect((await readFromApi(repository, event))?.id, equals(_videoId));
      });

      test('a relay read drops a blocked author before parsing', () async {
        final parsed = <String>[];
        final repository = build(
          deletedFilter: (video) {
            parsed.add(video.pubkey);
            return false;
          },
        );

        expect(
          await readFromRelay(
            repository,
            _json(tags: [_urlTag], pubkey: _blockedAuthor),
          ),
          isNull,
        );
        expect(
          await readFromRelay(repository, _json(tags: [_urlTag])),
          isNotNull,
        );
        expect(parsed, equals([_author]));
      });
    });

    group('applyContentPreferences', () {
      VideoEvent video([List<List<String>> tags = const [_urlTag]]) =>
          _row(_json(tags: tags)).toVideoEvent();

      test('drops a video that expired after it was loaded', () {
        final expired = video([
          _urlTag,
          ['expiration', '$_nowSeconds'],
        ]);
        final current = video([
          _urlTag,
          ['expiration', '${_nowSeconds + 1}'],
        ]);

        expect(build().applyContentPreferences([expired]), isEmpty);
        expect(build().applyContentPreferences([current]), equals([current]));
      });

      test('drops a video this device found unavailable, unless asked', () {
        final repository = build(unavailable: {_videoId});

        expect(repository.applyContentPreferences([video()]), isEmpty);
        expect(
          repository.applyContentPreferences([
            video(),
          ], includeUnavailable: true),
          hasLength(1),
        );
      });

      test('drops a reply kept in its thread, unless asked', () {
        final reply = video(_replyTags);

        expect(build().applyContentPreferences([reply]), isEmpty);
        expect(
          build().applyContentPreferences([reply], includeReplyOnly: true),
          equals([reply]),
        );
      });

      test('drops a video a blocked account reposted', () {
        final reposted = video().copyWith(reposterPubkey: _reposter);

        expect(build().applyContentPreferences([reposted]), isEmpty);
      });

      test('reports the videos it lets through', () {
        final reported = <List<VideoEvent>>[];
        final repository = build(onVisibleVideos: reported.add);
        final shown = video();
        final hidden = video([
          _urlTag,
          ['t', 'elsewhere'],
        ]);

        repository.applyContentPreferences([shown, hidden]);

        expect(
          reported,
          equals([
            [shown],
          ]),
        );
      });

      test('drops a deleted video whatever the caller includes', () {
        final repository = build(deletedFilter: (_) => true);

        expect(
          repository.applyContentPreferences(
            [video()],
            includeFeedShape: false,
            includeReplyOnly: true,
            includeUnavailable: true,
          ),
          isEmpty,
        );
      });

      group('of a video with a newer revision', () {
        List<VideoEvent> shown(
          VideoEvent old,
          VideoEvent newer, {
          bool includeReplyOnly = false,
        }) => build(newerRevisionOf: (_) => newer).applyContentPreferences([
          old,
        ], includeReplyOnly: includeReplyOnly);

        test('keeps it while the viewer may see the newer one', () {
          final old = video();

          expect(shown(old, video().copyWith(id: 'newer')), equals([old]));
        });

        test("gives it the newer one's warning", () {
          final newer = video([
            _urlTag,
            ['content-warning', 'violence'],
          ]).copyWith(id: 'newer');

          final kept = shown(video(), newer).single;

          expect(kept.id, isNot(newer.id));
          expect(kept.warnLabels, equals(['violence']));
        });

        test("leaves the newer one's warning out when the caller adds it, but "
            'still drops it once the newer one is hidden', () {
          List<VideoEvent> shownWith(String warning) =>
              build(
                newerRevisionOf: (_) => video([
                  _urlTag,
                  ['content-warning', warning],
                ]).copyWith(id: 'newer'),
              ).applyContentPreferences([
                video(),
              ], includeReplacementWarnings: false);

          expect(shownWith('violence').single.warnLabels, isEmpty);
          expect(shownWith('nudity'), isEmpty);
        });

        test('drops it once the newer one is hidden', () {
          final newer = video([
            _urlTag,
            ['content-warning', 'nudity'],
          ]);

          expect(shown(video(), newer), isEmpty);
        });

        test('keeps it when the hidden newer one was deleted', () {
          final old = video();
          final newer = video([
            _urlTag,
            ['content-warning', 'nudity'],
          ]).copyWith(id: 'newer');
          final repository = build(
            deletedFilter: (video) => video.id == newer.id,
            newerRevisionOf: (_) => newer,
          );

          expect(repository.applyContentPreferences([old]), equals([old]));
        });

        test('judges the newer one by the rules of the page', () {
          final old = video();
          final reply = video(_replyTags);

          expect(shown(old, reply), isEmpty);
          expect(shown(old, reply, includeReplyOnly: true), equals([old]));
        });

        test('judges the newer one with what the server knows of the file', () {
          final old = video().copyWith(isVerifiedArchive: true);
          final repository = VideosRepository(
            nostrClient: nostr,
            visibilityPolicy: VideoVisibilityPolicy(
              isSourceHidden: (video) => !video.isVerifiedArchive,
            ),
            newerRevisionOf: (_) => video(),
          );

          expect(repository.applyContentPreferences([old]), equals([old]));
        });

        for (final (name, isShown, change)
            in <
              (
                String,
                bool,
                ({VideoEvent old, VideoEvent newer}) Function(VideoEvent),
              )
            >[
              (
                'keeps the file and the Vine tag',
                true,
                (vine) => (old: vine, newer: vine),
              ),
              (
                'keeps the file address and leaves out its digest',
                true,
                (vine) => (old: vine.copyWith(sha256: 'a' * 64), newer: vine),
              ),
              (
                'has a digest the older one cannot confirm',
                false,
                (vine) => (old: vine, newer: vine.copyWith(sha256: 'a' * 64)),
              ),
              (
                'has another file',
                false,
                (vine) => (
                  old: vine,
                  newer: vine.copyWith(
                    videoUrl: 'https://media.divine.video/other.mp4',
                  ),
                ),
              ),
              (
                'drops the Vine tag',
                false,
                (vine) => (old: vine, newer: vine.copyWith(rawTags: const {})),
              ),
              (
                'adds the Vine tag',
                false,
                (vine) => (old: vine.copyWith(rawTags: const {}), newer: vine),
              ),
            ]) {
          test('${isShown ? 'keeps' : 'drops'} a video whose archive check '
              'could not be made when the newer one $name', () {
            final (:old, :newer) = change(
              video().copyWith(
                rawTags: {'platform': 'vine'},
                isArchiveVerificationUnknown: false,
              ),
            );
            final unchecked = old.copyWith(
              id: 'old',
              isArchiveVerificationUnknown: true,
            );
            final repository = VideosRepository(
              nostrClient: nostr,
              visibilityPolicy: VideoVisibilityPolicy(
                isSourceHidden: (video) =>
                    video.id != 'old' && !video.countsAsArchiveVine,
              ),
              newerRevisionOf: (_) => newer.copyWith(id: 'newer'),
            );

            expect(
              repository.applyContentPreferences([unchecked]),
              equals([if (isShown) unchecked]),
            );
          });
        }
      });
    });

    group('applyHomeFeedPreferences', () {
      test('drops a video this device found unavailable', () async {
        when(() => nostr.publicKey).thenReturn(_reposter);
        final video = _row(_json(tags: [_urlTag])).toVideoEvent();

        expect(
          await build().applyHomeFeedPreferences([video]),
          equals([video]),
        );
        expect(
          await build(
            unavailable: {_videoId},
          ).applyHomeFeedPreferences([video]),
          isEmpty,
        );
      });
    });

    group('getVideosForList', () {
      for (final fromApi in [false, true]) {
        final source = fromApi ? 'the API' : 'a relay';

        test('reports only what a setting hides, read from $source', () async {
          Future<List<String>> reported(Map<String, dynamic> event) async {
            when(
              () => api.getVideosByIds(any()),
            ).thenAnswer((_) async => [if (fromApi) _row(event)]);
            when(
              () => nostr.queryEvents(any()),
            ).thenAnswer((_) async => [if (!fromApi) Event.fromJson(event)]);
            final ids = <String>[];
            final videos = await build().getVideosForList(
              [_videoId],
              onContentFiltered: ids.add,
            );
            expect(videos, isEmpty);
            return ids;
          }

          final labelled = _json(
            tags: [
              _urlTag,
              ['content-warning', 'nudity'],
            ],
          );
          final blocked = _json(tags: [_urlTag], pubkey: _blockedAuthor);
          final expired = _json(
            tags: [
              _urlTag,
              ['expiration', '$_nowSeconds'],
            ],
          );

          expect(await reported(labelled), equals([_videoId]));
          expect(await reported(blocked), isEmpty);
          expect(await reported(expired), isEmpty);
        });
      }
    });

    group('checks of one video', () {
      final shown = _row(_json(tags: [_urlTag])).toVideoEvent();
      final blocked = _row(
        _json(tags: [_urlTag], pubkey: _blockedAuthor),
      ).toVideoEvent();
      final hostedElsewhere = _row(
        _json(
          tags: [
            _urlTag,
            ['t', 'elsewhere'],
          ],
        ),
      ).toVideoEvent();

      test('isBlocked answers for blocks alone', () {
        final repository = build();

        expect(repository.isBlocked(blocked), isTrue);
        expect(repository.isBlocked(hostedElsewhere), isFalse);
        expect(repository.isBlocked(shown), isFalse);
      });

      test('isBlockedOrSourceHidden also answers for the source', () {
        final repository = build();

        expect(repository.isBlockedOrSourceHidden(blocked), isTrue);
        expect(repository.isBlockedOrSourceHidden(hostedElsewhere), isTrue);
        expect(repository.isBlockedOrSourceHidden(shown), isFalse);
      });
    });

    group('getVideosByAddressableIds', () {
      test('answers from the API with a reply kept in its thread', () async {
        final address = '${EventKind.videoVertical}:$_author:$_dTag';
        when(() => nostr.queryEvents(any())).thenAnswer((_) async => []);
        when(() => api.getVideosByAuthor(pubkey: _author)).thenAnswer(
          (_) async => VideosByAuthorResponse(
            videos: [_row(_json(tags: _replyTags))],
          ),
        );
        when(() => api.getBulkVideoStats(any())).thenAnswer(
          (_) async => const BulkVideoStatsResponse(stats: {}),
        );

        final videos = await build().getVideosByAddressableIds([address]);

        expect(videos.map((video) => video.id), equals([_videoId]));
      });
    });
  });
}
