// ABOUTME: Tests ProfileFeedCubit on an author's list that changes on the
// ABOUTME: server between two pages or two visits: every listed video has to
// ABOUTME: show. Runs on the real repository and API client over a fake server.

import 'dart:convert';

import 'package:cache_sync/cache_sync.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/repositories/profile_pins_repository.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockProfilePinsRepository extends Mock
    implements ProfilePinsRepository {}

class _InMemoryCacheDao implements CacheDao {
  final Map<String, String> _store = {};

  @override
  Future<CacheEntry?> readEntry(String key) async {
    final payload = _store[key];
    return payload == null
        ? null
        : CacheEntry(payload: payload, isStale: false);
  }

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async => _store[key] = payload;

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<void> deletePrefix(String prefix) async =>
      _store.removeWhere((key, _) => key.startsWith(prefix));

  @override
  Future<int> totalPayloadBytes() async => 0;

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

const String _author = syntheticTestPubkey;

/// When `v0`, the newest video a server starts with, was signed.
const _newest = 1700000000;

int _signedAt(int index) => _newest - index * 60;

/// Answers for the author's videos as the API does: a page of the ones signed
/// before the asked time, newest first and by id within a second.
class _Server {
  /// Lists [count] videos, `v0` being the newest.
  _Server(int count) {
    for (var i = 0; i < count; i++) {
      add('v$i', signedAt: _signedAt(i));
    }
  }

  final List<Map<String, Object?>> _rows = [];

  /// The `before` of every page asked for.
  final List<int?> askedBefore = [];

  bool isDown = false;

  /// Whether pages come with the number of videos in the whole list.
  bool sendsTotal = false;

  List<String> get listed => [for (final row in _rows) row['id']! as String];

  void add(String id, {required int signedAt}) {
    _rows
      ..add({
        'id': id,
        'd_tag': id,
        'pubkey': _author,
        'kind': 34236,
        'created_at': signedAt,
        'published_at': signedAt,
        'video_url': 'https://media.example/$id.mp4',
      })
      ..sort((a, b) {
        final byTime = (b['created_at']! as int).compareTo(
          a['created_at']! as int,
        );
        return byTime != 0
            ? byTime
            : (a['id']! as String).compareTo(b['id']! as String);
      });
  }

  void delete(String id) => _rows.removeWhere((row) => row['id'] == id);

  void removeVideoUrl(String id) =>
      _rows.firstWhere((row) => row['id'] == id)['video_url'] = '';

  Future<http.Response> answer(http.Request request) async {
    if (isDown) return http.Response('', 503);
    if (request.url.path == '/api/videos/stats/bulk') {
      return http.Response('{"stats":{}}', 200);
    }
    if (request.url.path != '/api/users/$_author/videos') {
      return http.Response('{}', 404);
    }
    final query = request.url.queryParameters;
    final before = int.tryParse(query['before'] ?? '');
    askedBefore.add(before);
    return http.Response(
      jsonEncode(
        _rows
            .where(
              (row) => before == null || (row['created_at']! as int) < before,
            )
            .skip(int.parse(query['offset'] ?? '0'))
            .take(int.parse(query['limit']!))
            .toList(),
      ),
      200,
      headers: {
        'content-type': 'application/json',
        if (sendsTotal) 'x-total-count': '${_rows.length}',
      },
    );
  }
}

/// The Videos tab of the author's profile, opened and scrolled by a viewer.
class _VideosTab {
  _VideosTab(this.server) {
    when(() => videoEventService.authorVideos(any())).thenAnswer(
      (_) => [...fromRelays],
    );
    when(
      () => videoEventService.filterVideoList(any(), includeFeedShape: false),
    ).thenAnswer((i) => i.positionalArguments[0] as List<VideoEvent>);
    when(
      () => videoEventService.isVideoEventKnownDeleted(any()),
    ).thenReturn(false);
    when(
      () => videoEventService.subscribeToUserVideos(any()),
    ).thenAnswer((_) async {});
    when(
      () => videoEventService.unsubscribeFromUserVideos(any()),
    ).thenAnswer((_) async {});
    when(
      () => videoEventService.queryHistoricalUserVideos(
        any(),
        until: any(named: 'until'),
      ),
    ).thenAnswer((_) async => true);
    when(
      () => videoEventService.addVideoUpdateListener(any()),
    ).thenReturn(() {});
    when(() => blocklist.shouldFilterFromFeeds(any())).thenReturn(false);
    when(() => pins.readCached(any())).thenAnswer((_) async => null);
    when(() => pins.fetch(any())).thenAnswer((_) async => const []);
    when(() => pins.releaseDeleted(any())).thenAnswer((_) async => null);
  }

  final _Server server;
  final videoEventService = _MockVideoEventService();
  final blocklist = _MockContentBlocklistRepository();
  final pins = _MockProfilePinsRepository();

  /// What the relays have sent of the author's videos.
  final List<VideoEvent> fromRelays = [];

  late final _repository = VideosRepository(
    nostrClient: _MockNostrClient(),
    funnelcakeApiClient: FunnelcakeApiClient(
      baseUrl: 'https://api.example',
      httpClient: MockClient(server.answer),
      retryBaseDelay: Duration.zero,
    ),
  );
  late ProfileFeedCubit cubit;

  List<String> get shown => [for (final video in cubit.state.videos) video.id];

  Future<void> open() async {
    cubit = ProfileFeedCubit(
      authorPubkey: _author,
      videosRepository: _repository,
      videoEventService: videoEventService,
      blocklistRepository: blocklist,
      profilePinsRepository: pins,
      enrichVideos: (videos) async => videos,
    );
    await pumpEventQueue(times: 200);
  }

  Future<void> loadMore() async {
    cubit.add(const ProfileFeedLoadMoreRequested());
    await pumpEventQueue(times: 200);
  }

  Future<void> scrollToEnd() async {
    for (var page = 0; page < 10 && cubit.state.hasMoreContent; page++) {
      await loadMore();
    }
    expect(cubit.state.hasMoreContent, isFalse);
  }

  Future<void> close() => cubit.close();
}

void main() {
  setUpAll(() {
    registerFallbackValue(<VideoEvent>[]);
    registerFallbackValue(<String>[]);
    registerFallbackValue((VideoEvent _) {});
    registerFallbackValue(
      VideoEvent(
        id: 'fallback',
        pubkey: _author,
        createdAt: _newest,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(_newest * 1000),
      ),
    );
  });

  group('ProfileFeedCubit on a list that changes on the server', () {
    late Duration originalPersistDebounce;

    setUp(() async {
      originalPersistDebounce = ProfileFeedCubit.snapshotPersistDebounce;
      ProfileFeedCubit.snapshotPersistDebounce = Duration.zero;
      await CacheSync.init(dao: _InMemoryCacheDao());
    });

    tearDown(() {
      ProfileFeedCubit.snapshotPersistDebounce = originalPersistDebounce;
    });

    /// Opens the profile of an author with [videos] videos and loads [pages]
    /// pages. A page holds fifty, and repeats the last video of the one before.
    Future<_VideosTab> openWith({required int videos, int pages = 1}) async {
      final tab = _VideosTab(_Server(videos));
      addTearDown(tab.close);
      await tab.open();
      for (var page = 1; page < pages; page++) {
        await tab.loadMore();
      }
      expect(tab.shown, tab.server.listed.take(pages * 49 + 1));
      return tab;
    }

    group('while scrolling', () {
      test('shows every video after one of the first page was '
          'deleted', () async {
        final tab = await openWith(videos: 51);

        tab.server.delete('v10');
        await tab.scrollToEnd();

        expect(tab.shown, containsAll(tab.server.listed));
      });

      test('shows every video after some of two pages were deleted', () async {
        final tab = await openWith(videos: 120, pages: 2);

        ['v10', 'v20', 'v70'].forEach(tab.server.delete);
        await tab.scrollToEnd();

        expect(tab.shown, containsAll(tab.server.listed));
      });

      test('goes on below a page with a video that has no URL', () async {
        final tab = _VideosTab(_Server(120)..removeVideoUrl('v20'));
        addTearDown(tab.close);

        await tab.open();
        await tab.scrollToEnd();

        expect(tab.shown, [...tab.server.listed]..remove('v20'));
      });
    });

    group('when opened again', () {
      test('shows every video after some were deleted', () async {
        final tab = await openWith(videos: 120, pages: 2);

        await tab.close();
        ['v10', 'v20', 'v30'].forEach(tab.server.delete);
        await tab.open();
        await tab.scrollToEnd();

        expect(tab.shown, tab.server.listed);
      });

      test('goes on where an earlier visit stopped', () async {
        final tab = await openWith(videos: 120, pages: 2);

        await tab.close();
        await tab.open();
        await tab.close();
        tab.server.askedBefore.clear();
        await tab.open();
        await tab.scrollToEnd();

        expect(tab.shown, tab.server.listed);
        expect(tab.server.askedBefore, [null, _signedAt(98) + 1]);
      });

      test('goes on there also after a visit that only the relays '
          'answered', () async {
        final tab = await openWith(videos: 120, pages: 2);

        await tab.close();
        tab.fromRelays.add(tab.cubit.state.videos.first);
        tab.server.isDown = true;
        await tab.open();
        await tab.close();
        tab.server
          ..isDown = false
          ..askedBefore.clear();
        await tab.open();
        await tab.scrollToEnd();

        expect(tab.shown, tab.server.listed);
        expect(tab.server.askedBefore, [null, _signedAt(98) + 1]);
      });

      test('goes on there also when each visit found new videos', () async {
        final tab = await openWith(videos: 120, pages: 2);

        for (final visit in [0, 1]) {
          await tab.close();
          for (var i = 1; i <= 30; i++) {
            final minute = visit * 30 + i;
            tab.server.add('new$minute', signedAt: _newest + 60 * minute);
          }
          tab.server.askedBefore.clear();
          await tab.open();
        }
        await tab.scrollToEnd();

        expect(tab.shown, tab.server.listed);
        expect(tab.server.askedBefore, [null, _signedAt(98) + 1]);
      });

      test('goes on there also when the first page ends with a video that has '
          'no URL', () async {
        final tab = _VideosTab(_Server(120)..removeVideoUrl('v49'));
        addTearDown(tab.close);
        // Only 49 videos show, so the app loads the second page right away.
        await tab.open();
        expect(tab.cubit.state.nextBefore, _signedAt(98) + 1);

        await tab.close();
        tab.server.askedBefore.clear();
        await tab.open();
        await tab.scrollToEnd();

        expect(tab.shown, [...tab.server.listed]..remove('v49'));
        expect(tab.server.askedBefore, [null, _signedAt(98) + 1]);
      });

      test('shows every video after more new ones than a page holds', () async {
        final tab = await openWith(videos: 120, pages: 2);

        await tab.close();
        for (var i = 0; i < 60; i++) {
          tab.server.add('new$i', signedAt: _newest + 60 * (i + 1));
        }
        await tab.open();
        await tab.scrollToEnd();

        expect(tab.shown, tab.server.listed);
      });

      test('shows every new video when a deleted one makes up for a missing '
          'one in the total', () async {
        final tab = await openWith(videos: 60);
        await tab.scrollToEnd();

        await tab.close();
        tab.server
          ..delete('v30')
          ..sendsTotal = true;
        for (var i = 0; i < 51; i++) {
          tab.server.add('new$i', signedAt: _newest + 60 * (i + 1));
        }
        await tab.open();
        await tab.scrollToEnd();

        expect(tab.shown, containsAll(tab.server.listed));
      });

      test('shows a new video that the relays missed while they sent the ones '
          'after it', () async {
        final tab = _VideosTab(_Server(120));
        addTearDown(tab.close);
        for (final i in [2, 3]) {
          tab.fromRelays.add(
            VideoEvent(
              id: 'new$i',
              pubkey: _author,
              createdAt: _newest + 60 * i,
              content: '',
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                (_newest + 60 * i) * 1000,
              ),
              videoUrl: 'https://media.example/new$i.mp4',
              addressableDTag: 'new$i',
              eventKind: 34236,
            ),
          );
        }
        await tab.open();
        await tab.loadMore();
        expect(tab.shown.take(3), ['new3', 'new2', 'v0']);

        await tab.close();
        // The first page ends with new2, and new1 comes right after it.
        for (var i = 1; i <= 51; i++) {
          tab.server.add('new$i', signedAt: _newest + 60 * i);
        }
        expect(tab.server.listed.sublist(49, 51), ['new2', 'new1']);
        await tab.open();
        await tab.scrollToEnd();

        expect(tab.shown, tab.server.listed);
      });

      test('shows a new video signed in the same second as the newest saved '
          'one', () async {
        final tab = await openWith(videos: 80);

        await tab.close();
        // The first page ends with v0, and this one comes right after it.
        tab.server.add('v0-twin', signedAt: _newest);
        for (var i = 0; i < 49; i++) {
          tab.server.add('new$i', signedAt: _newest + 60 * (i + 1));
        }
        expect(tab.server.listed.sublist(49, 51), ['v0', 'v0-twin']);
        await tab.open();
        await tab.scrollToEnd();

        expect(tab.shown, containsAll(tab.server.listed));
      });

      test('no longer shows a deleted video of the first page', () async {
        final tab = await openWith(videos: 120, pages: 2);

        await tab.close();
        tab.server.delete('v10');
        await tab.open();

        expect(tab.shown, isNot(contains('v10')));
      });

      test('shows no video after all of them were deleted', () async {
        final tab = await openWith(videos: 1);

        await tab.close();
        tab.server.delete('v0');
        await tab.open();

        expect(tab.shown, isEmpty);
        expect(tab.cubit.state.hasMoreContent, isFalse);
      });

      test('keeps the videos below the first page', () async {
        final tab = await openWith(videos: 120, pages: 2);

        await tab.close();
        await tab.open();

        expect(tab.shown, tab.server.listed.take(99));
      });

      test('keeps a pinned video that the first page leaves out', () async {
        final tab = await openWith(videos: 51);

        await tab.close();
        tab.server.delete('v10');
        final pinned = ['34236:$_author:v10'];
        when(() => tab.pins.readCached(any())).thenAnswer((_) async => pinned);
        when(() => tab.pins.fetch(any())).thenAnswer((_) async => pinned);
        await tab.open();

        expect(tab.shown.first, 'v10');
      });

      test('keeps every video when only the relays answer', () async {
        final tab = await openWith(videos: 120, pages: 2);

        await tab.close();
        tab.fromRelays.add(tab.cubit.state.videos.first);
        tab.server.isDown = true;
        await tab.open();

        expect(tab.shown, tab.server.listed.take(99));
        expect(tab.cubit.state.nextBefore, _signedAt(98) + 1);
      });
    });
  });
}
