// ABOUTME: Pins that a filtered video is reported as hidden, not as missing.
// ABOUTME: Collapsing both to null renders "not found" for a playable video.

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/test_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockVideoLocalStorage extends Mock implements VideoLocalStorage {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  // A live client reports false; an unstubbed mock getter would return null.
  @override
  bool isDisposed = false;
}

const _pubkey =
    'd95aa8fc0eff8e488952495b8064991d27fb96ed8652f12cdedc5a4e8b5ae540';
const _dTag =
    '7465a9b8a671506e748391248e6ce7538608f0d430458daa5a0b38aa3a01c180';
const _eventId =
    '72440ed755f6a4ccabf91adaa28e90a3940fdabd2537110ad945f8d41b2e22e1';

/// Mirrors the real event behind #7892: media on a non-Divine host.
Event _offHostVideo() => Event.fromJson({
  'id': _eventId,
  'pubkey': _pubkey,
  'created_at': 1765250795,
  'kind': 34236,
  'content': '',
  'sig': 'a' * 128,
  'tags': [
    ['d', _dTag],
    [
      'imeta',
      'url https://separately-robust-roughy.edgecompute.app/$_dTag',
      'm video/mp4',
    ],
    ['title', 'unsteady shot of the water'],
  ],
});

void main() {
  setUpAll(() => registerFallbackValue(<Filter>[]));

  group('lookupVideoForRouteId', () {
    late _MockNostrClient nostr;
    late _MockFunnelcakeApiClient funnelcake;

    setUp(() {
      nostr = _MockNostrClient();
      funnelcake = _MockFunnelcakeApiClient();
      when(() => funnelcake.isAvailable).thenReturn(false);
      when(() => nostr.queryEvents(any())).thenAnswer((_) async => []);
    });

    VideosRepository build({VideoContentFilter? contentFilter}) =>
        VideosRepository(
          nostrClient: nostr,
          funnelcakeApiClient: funnelcake,
          visibilityPolicy: testVisibilityPolicy(
            hides: contentFilter,
          ),
        );

    test('reports a content-filtered video as hidden, not missing', () async {
      when(
        () => nostr.queryEvents(any()),
      ).thenAnswer((_) async => [_offHostVideo()]);
      when(
        () => funnelcake.getBulkVideoStats(any()),
      ).thenThrow(const FunnelcakeException('no stats'));

      // Stands in for the app's "only show Divine-hosted videos" filter.
      final repo = build(
        contentFilter: (video) =>
            !Uri.parse(video.videoUrl ?? '').host.endsWith('.divine.video'),
      );

      final result = await repo.lookupVideoForRouteId('34236:$_pubkey:$_dTag');

      expect(result, isA<VideoRouteHiddenByFilter>());
      expect((result as VideoRouteHiddenByFilter).video.id, equals(_eventId));
    });

    test('reports a route as missing, not hidden, when only another '
        "author's same-d-tag video is filtered", () async {
      const otherPubkey =
          'e95aa8fc0eff8e488952495b8064991d27fb96ed8652f12cdedc5a4e8b5ae540';
      const otherEventId =
          'b2440ed755f6a4ccabf91adaa28e90a3940fdabd2537110ad945f8d41b2e22e1';
      final othersVideo = Event.fromJson({
        ..._offHostVideo().toJson(),
        'id': otherEventId,
        'pubkey': otherPubkey,
      });
      when(() => funnelcake.isAvailable).thenReturn(true);
      when(
        () => funnelcake.getVideoEvent(_dTag),
      ).thenAnswer((_) async => othersVideo);

      // Hides every video, so only the author check can keep the other
      // author's video out of the hidden-by-filter result.
      final repo = build(contentFilter: (_) => true);

      final result = await repo.lookupVideoForRouteId('34236:$_pubkey:$_dTag');

      expect(result, isA<VideoRouteMissing>());
    });

    test('reports a route held to an author as missing, not hidden, when '
        "only another author's cached video squats on its id", () async {
      const otherPubkey =
          'e95aa8fc0eff8e488952495b8064991d27fb96ed8652f12cdedc5a4e8b5ae540';
      const otherEventId =
          'b2440ed755f6a4ccabf91adaa28e90a3940fdabd2537110ad945f8d41b2e22e1';
      final squatter = Event.fromJson({
        ..._offHostVideo().toJson(),
        'id': otherEventId,
        'pubkey': otherPubkey,
        'tags': [
          ['d', _eventId],
          ['url', 'https://example.com/squat.mp4'],
        ],
      });
      final storage = _MockVideoLocalStorage();
      when(() => storage.getEventsByIds(any())).thenAnswer((_) async => []);
      when(
        () => storage.getEventsByDTag(_eventId),
      ).thenAnswer((_) async => [squatter]);

      // Hides every video, so only the author check can keep the squatter
      // out of the hidden-by-filter result.
      final repo = VideosRepository(
        nostrClient: nostr,
        funnelcakeApiClient: funnelcake,
        localStorage: storage,
        visibilityPolicy: testVisibilityPolicy(
          hides: (_) => true,
        ),
      );

      final result = await repo.lookupVideoForRouteId(
        _eventId,
        expectedAuthor: _pubkey,
      );

      expect(result, isA<VideoRouteMissing>());
      verify(() => storage.getEventsByDTag(_eventId)).called(1);
    });

    test(
      'goes on to the relays past a cached revision the settings hide',
      () async {
        const newerId =
            'c2440ed755f6a4ccabf91adaa28e90a3940fdabd2537110ad945f8d41b2e22e1';
        final onDivine = Event.fromJson({
          ..._offHostVideo().toJson(),
          'id': newerId,
          'created_at': 1765250900,
          'tags': [
            ['d', _dTag],
            ['url', 'https://media.divine.video/$_dTag.mp4'],
          ],
        });
        final storage = _MockVideoLocalStorage();
        when(() => storage.getEventsByIds(any())).thenAnswer((_) async => []);
        when(
          () => storage.getEventsByDTag(_dTag),
        ).thenAnswer((_) async => [_offHostVideo()]);
        when(
          () => nostr.queryEvents(any()),
        ).thenAnswer((_) async => [onDivine]);
        when(
          () => funnelcake.getBulkVideoStats(any()),
        ).thenThrow(const FunnelcakeException('no stats'));
        final repo = VideosRepository(
          nostrClient: nostr,
          funnelcakeApiClient: funnelcake,
          localStorage: storage,
          // Stands in for the app's "only show Divine-hosted videos" filter.
          visibilityPolicy: testVisibilityPolicy(
            hides: (video) =>
                !Uri.parse(video.videoUrl ?? '').host.endsWith('.divine.video'),
          ),
        );

        final result = await repo.lookupVideoForRouteId(
          '34236:$_pubkey:$_dTag',
        );

        expect(
          result,
          isA<VideoRouteFound>().having(
            (found) => found.video.id,
            'id',
            newerId,
          ),
        );
      },
    );

    test(
      'asks for a retry when a newer revision waits on a verdict past a '
      'cached one the settings hide',
      () async {
        const newerId =
            'c2440ed755f6a4ccabf91adaa28e90a3940fdabd2537110ad945f8d41b2e22e1';
        final onDivine = Event.fromJson({
          ..._offHostVideo().toJson(),
          'id': newerId,
          'created_at': 1765250900,
          'tags': [
            ['d', _dTag],
            ['url', 'https://media.divine.video/$_dTag.mp4'],
          ],
        });
        final storage = _MockVideoLocalStorage();
        when(() => storage.getEventsByIds(any())).thenAnswer((_) async => []);
        when(
          () => storage.getEventsByDTag(_dTag),
        ).thenAnswer((_) async => [_offHostVideo()]);
        when(
          () => nostr.queryEvents(any()),
        ).thenAnswer((_) async => [onDivine]);
        when(
          () => funnelcake.getBulkVideoStats(any()),
        ).thenThrow(const FunnelcakeException('no stats'));
        final repo = VideosRepository(
          nostrClient: nostr,
          funnelcakeApiClient: funnelcake,
          localStorage: storage,
          visibilityPolicy: testVisibilityPolicy(
            hides: (video) =>
                !Uri.parse(video.videoUrl ?? '').host.endsWith('.divine.video'),
            // Stands in for "verified only".
            hidesSource: (video) => !video.hasAcceptedProof,
          ),
        );

        await expectLater(
          repo.lookupVideoForRouteId('34236:$_pubkey:$_dTag'),
          throwsA(isA<ProofVerdictUnavailableException>()),
        );
      },
    );

    group('by a bare d tag', () {
      const otherPubkey =
          'e95aa8fc0eff8e488952495b8064991d27fb96ed8652f12cdedc5a4e8b5ae540';

      Event atDTag(String id, {required String author, required int at}) =>
          Event.fromJson({
            'id': id,
            'pubkey': author,
            'created_at': at,
            'kind': 34236,
            'content': '',
            'sig': 'a' * 128,
            'tags': [
              ['d', _dTag],
              ['url', 'https://media.divine.video/$id.mp4'],
            ],
          });

      final hiddenNewer = atDTag('1' * 64, author: _pubkey, at: 2000);
      final shownOlder = atDTag('2' * 64, author: otherPubkey, at: 1000);
      final ownOlder = atDTag('3' * 64, author: _pubkey, at: 1000);

      VideosRepository buildHidingNewer({VideoLocalStorage? storage}) =>
          VideosRepository(
            nostrClient: nostr,
            funnelcakeApiClient: funnelcake,
            localStorage: storage,
            visibilityPolicy: testVisibilityPolicy(
              hides: (video) => video.id == hiddenNewer.id,
            ),
          );

      void answerDTagQuery(List<Event> events) => when(
        () => nostr.queryEvents(
          any(
            that: predicate<List<Filter>>(
              (filters) => filters.single.d?.contains(_dTag) ?? false,
            ),
          ),
        ),
      ).thenAnswer((_) async => events);

      test(
        "opens another author's older video when the newest is hidden",
        () async {
          answerDTagQuery([shownOlder, hiddenNewer]);

          final result = await buildHidingNewer().lookupVideoForRouteId(_dTag);

          expect(result, isA<VideoRouteFound>());
          expect((result as VideoRouteFound).video.id, equals(shownOlder.id));
        },
      );

      test('does not open an older revision of the hidden video', () async {
        answerDTagQuery([ownOlder, hiddenNewer]);

        final result = await buildHidingNewer().lookupVideoForRouteId(_dTag);

        expect(result, isA<VideoRouteHiddenByFilter>());
        expect(
          (result as VideoRouteHiddenByFilter).video.id,
          equals(hiddenNewer.id),
        );
      });

      test("opens another author's older cached video when the newest is "
          'hidden', () async {
        final storage = _MockVideoLocalStorage();
        when(() => storage.getEventsByIds(any())).thenAnswer((_) async => []);
        when(
          () => storage.getEventsByDTag(_dTag),
        ).thenAnswer((_) async => [shownOlder, hiddenNewer]);

        final result = await buildHidingNewer(
          storage: storage,
        ).lookupVideoForRouteId(_dTag);

        expect(result, isA<VideoRouteFound>());
        expect((result as VideoRouteFound).video.id, equals(shownOlder.id));
        verifyNever(() => nostr.queryEvents(any()));
      });
    });

    test('reports a genuinely absent video as missing', () async {
      final repo = build();

      final result = await repo.lookupVideoForRouteId('34236:$_pubkey:$_dTag');

      expect(result, isA<VideoRouteMissing>());
    });

    test('reports an allowed video as found', () async {
      when(
        () => nostr.queryEvents(any()),
      ).thenAnswer((_) async => [_offHostVideo()]);
      when(
        () => funnelcake.getBulkVideoStats(any()),
      ).thenThrow(const FunnelcakeException('no stats'));

      final repo = build();

      final result = await repo.lookupVideoForRouteId('34236:$_pubkey:$_dTag');

      expect(result, isA<VideoRouteFound>());
    });

    test(
      'fetchVideoWithStatsForRouteId still returns null when hidden',
      () async {
        when(
          () => nostr.queryEvents(any()),
        ).thenAnswer((_) async => [_offHostVideo()]);
        when(
          () => funnelcake.getBulkVideoStats(any()),
        ).thenThrow(const FunnelcakeException('no stats'));

        final repo = build(contentFilter: (_) => true);

        // Existing callers keep their contract.
        expect(
          await repo.fetchVideoWithStatsForRouteId('34236:$_pubkey:$_dTag'),
          isNull,
        );
      },
    );
  });
}
