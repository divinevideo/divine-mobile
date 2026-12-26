// ABOUTME: Tests for VideosRepository.loadAuthorCatalog — every video of one
// ABOUTME: author, read page by page for a search over a profile.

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

class _MockLocalStorage extends Mock implements VideoLocalStorage {}

const _author =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _other =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _newest = 1704067200;

/// The author's video number [index], the newest being 0.
VideoStats _stats(
  int index, {
  String pubkey = _author,
  String? title,
  Map<String, String> rawTags = const {},
}) => VideoStats(
  id: 'id-$index',
  pubkey: pubkey,
  createdAt: DateTime.fromMillisecondsSinceEpoch(
    (_newest - index) * 1000,
  ),
  kind: EventKind.videoVertical,
  dTag: 'd-$index',
  title: title ?? 'Video $index',
  thumbnail: 'https://example.com/$index.jpg',
  videoUrl: 'https://example.com/$index.mp4',
  reactions: 0,
  comments: 0,
  reposts: 0,
  engagementScore: 0,
  rawTags: rawTags,
);

/// The tags of a reply its creator kept out of feeds.
const Map<String, String> _threadOnlyTags = {'E': _other, 'e': _other};

Event _event(
  String dTag, {
  required int createdAt,
  String title = 'Stored',
  Map<String, String> tags = const {},
}) => Event(
  _author,
  EventKind.videoVertical,
  [
    ['d', dTag],
    ['title', title],
    ['imeta', 'url https://example.com/$dTag.mp4', 'm video/mp4'],
    for (final MapEntry(:key, :value) in tags.entries) [key, value],
  ],
  '',
  createdAt: createdAt,
);

void main() {
  group('VideosRepository.loadAuthorCatalog', () {
    late _MockFunnelcakeApiClient funnelcake;
    late _MockLocalStorage storage;

    setUp(() {
      funnelcake = _MockFunnelcakeApiClient();
      storage = _MockLocalStorage();
    });

    VideosRepository repository({
      bool withApi = true,
      BlockedVideoFilter? blockFilter,
      VideoContentFilter? contentFilter,
    }) => VideosRepository(
      nostrClient: _MockNostrClient(),
      funnelcakeApiClient: withApi ? funnelcake : null,
      localStorage: storage,
      visibilityPolicy: testVisibilityPolicy(
        blocks: blockFilter,
        hides: contentFilter,
      ),
    );

    void stubStored(List<Event> events) => when(
      () => storage.getEventsByAuthors(
        authors: [_author],
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => events);

    void stubApi(VideosByAuthorResponse Function(int offset) page) =>
        when(
          () => funnelcake.getVideosByAuthor(
            pubkey: _author,
            limit: 100,
            offset: any(named: 'offset'),
          ),
        ).thenAnswer(
          (invocation) async => page(invocation.namedArguments[#offset] as int),
        );

    /// Serves [count] videos the way the author endpoint pages them.
    void stubCatalog(int count) => stubApi((offset) {
      final end = offset + 100 < count ? offset + 100 : count;
      final videos = [for (var i = offset; i < end; i++) _stats(i)];
      return VideosByAuthorResponse(videos: videos, rowCount: videos.length);
    });

    List<Object?> requestedOffsets() => verify(
      () => funnelcake.getVideosByAuthor(
        pubkey: _author,
        limit: 100,
        offset: captureAny(named: 'offset'),
      ),
    ).captured;

    test('reads every page, newest first, and grows with each step', () async {
      stubStored([]);
      stubCatalog(730);

      final steps = await repository().loadAuthorCatalog(_author).toList();

      expect(steps.map((step) => step.length), equals([100, 500, 730]));
      expect(steps.last.first.id, equals('id-0'));
      expect(steps.last.last.id, equals('id-729'));
      expect(
        requestedOffsets(),
        equals([0, 100, 200, 300, 400, 500, 600, 700, 800]),
      );
    });

    test('asks once for an author whose videos fit one page', () async {
      stubStored([]);
      stubCatalog(30);

      final steps = await repository().loadAuthorCatalog(_author).toList();

      expect(steps.single, hasLength(30));
      expect(requestedOffsets(), equals([0]));
    });

    test('reads on past a page some of whose rows had no media', () async {
      stubStored([]);
      stubApi(
        (offset) => offset == 0
            ? VideosByAuthorResponse(videos: [_stats(0)], rowCount: 100)
            : offset == 100
            ? VideosByAuthorResponse(videos: [_stats(100)], rowCount: 1)
            : const VideosByAuthorResponse(videos: [], rowCount: 0),
      );

      final steps = await repository().loadAuthorCatalog(_author).toList();

      expect(steps.last.map((video) => video.id), ['id-0', 'id-100']);
    });

    test("goes by the server's own has-more flag when it sends one", () async {
      stubStored([]);
      stubApi(
        (_) => VideosByAuthorResponse(videos: [_stats(0)], hasMore: false),
      );

      await repository().loadAuthorCatalog(_author).toList();

      expect(requestedOffsets(), equals([0]));
    });

    test('stops at the limit when the pages never run out', () async {
      stubStored([]);
      final page = [for (var i = 0; i < 100; i++) _stats(i)];
      stubApi((_) => VideosByAuthorResponse(videos: page));

      final steps = await repository().loadAuthorCatalog(_author).toList();

      expect(steps.last, hasLength(100));
      expect(requestedOffsets().last, equals(20000));
    });

    test('emits the stored videos first and merges the pages into them, the '
        'newer revision winning', () async {
      stubStored([
        _event('only-stored', createdAt: _newest - 50),
        _event('d-0', createdAt: _newest - 10, title: 'Before the edit'),
      ]);
      stubCatalog(1);

      final steps = await repository().loadAuthorCatalog(_author).toList();

      expect(steps.first.map((video) => video.title), [
        'Before the edit',
        'Stored',
      ]);
      expect(steps.last.map((video) => video.title), ['Video 0', 'Stored']);
    });

    test("leaves out other authors' videos the endpoint returns", () async {
      stubStored([]);
      stubApi(
        (_) => VideosByAuthorResponse(
          videos: [
            _stats(0),
            _stats(1, pubkey: _other),
          ],
        ),
      );

      final steps = await repository().loadAuthorCatalog(_author).toList();

      expect(steps.single.map((video) => video.id), ['id-0']);
    });

    test(
      'keeps replies that stay in their thread, as the profile does',
      () async {
        stubStored([
          _event('stored', createdAt: _newest - 50, tags: _threadOnlyTags),
        ]);
        stubApi(
          (_) => VideosByAuthorResponse(
            videos: [_stats(0, rawTags: _threadOnlyTags)],
          ),
        );

        final steps = await repository().loadAuthorCatalog(_author).toList();

        expect(steps.map((step) => step.map((video) => video.title)), [
          ['Stored'],
          ['Video 0', 'Stored'],
        ]);
      },
    );

    test('drops the stored copy of a video whose API copy the content filter '
        'hides', () async {
      stubStored([_event('d-0', createdAt: _newest)]);
      stubApi(
        (_) => VideosByAuthorResponse(videos: [_stats(0, title: 'Hidden')]),
      );

      final steps = await repository(
        contentFilter: (video) => video.title == 'Hidden',
      ).loadAuthorCatalog(_author).toList();

      expect(steps.first, hasLength(1));
      expect(steps.last, isEmpty);
    });

    test('shows nothing of a blocked author', () async {
      stubStored([_event('d-0', createdAt: _newest)]);
      stubCatalog(3);

      final steps = await repository(
        blockFilter: (pubkey) => pubkey == _author,
      ).loadAuthorCatalog(_author).toList();

      expect(steps.single, isEmpty);
    });

    test('ends in the error of a page that failed, after the videos read '
        'until then', () async {
      stubStored([]);
      stubApi(
        (offset) => offset == 300
            ? throw const FunnelcakeException('down')
            : VideosByAuthorResponse(
                videos: [
                  for (var i = offset; i < offset + 100; i++) _stats(i),
                ],
              ),
      );

      await expectLater(
        repository().loadAuthorCatalog(_author),
        emitsInOrder([
          hasLength(100),
          emitsError(isA<FunnelcakeException>()),
          emitsDone,
        ]),
      );
    });

    test('ends in an error without an API, after the stored videos', () async {
      stubStored([_event('d-0', createdAt: _newest)]);

      await expectLater(
        repository(withApi: false).loadAuthorCatalog(_author),
        emitsInOrder([
          hasLength(1),
          emitsError(isA<FunnelcakeNotConfiguredException>()),
          emitsDone,
        ]),
      );
    });
  });
}
