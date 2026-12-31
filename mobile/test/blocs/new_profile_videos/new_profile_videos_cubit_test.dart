import 'dart:async';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart' show AppDatabase, AuthorVideoWatch;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event, Filter;
import 'package:openvine/blocs/new_profile_videos/new_profile_videos_cubit.dart';
import 'package:openvine/repositories/new_profile_videos_repository.dart';
import 'package:openvine/repositories/profile_playback_history.dart';
import 'package:openvine/repositories/profile_visits_repository.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _History extends Mock implements ProfilePlaybackHistory {}

class _Videos extends Mock implements VideosRepository {}

class _Api extends Mock implements FunnelcakeApiClient {}

class _Relays extends Mock implements NostrClient {}

final String _person = testPubkeyFromSeed(2);
final String _other = testPubkeyFromSeed(3);
final String _viewer = testPubkeyFromSeed(1);

VideoEvent _video(int time, {String? author, String? id, String? tag}) =>
    VideoEvent(
      id: id ?? 'video-$time',
      pubkey: author ?? _person,
      createdAt: time,
      content: '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(time * 1000),
      addressableDTag: tag,
    );

void main() {
  late _History history;
  late _Videos videos;
  late NewProfileVideosRepository repository;
  late List<AuthorVideoWatch> rows;
  final first = _video(2);
  final second = _video(3);

  NewProfileVideosCubit observe({String? author, VideoEvent? playing}) {
    final cubit = NewProfileVideosCubit(
      repository: repository,
      profilePubkey: author ?? _person,
      playingVideo: playing == null
          ? null
          : (id: playing.id, key: playing.feedDedupKey),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  void stub(Stream<List<VideoEvent>> answers) {
    when(
      () => videos.watchVideosByAuthors(
        onDiscardedRevision: any(named: 'onDiscardedRevision'),
        publishedAfter: 1,
        authorPubkeys: [_person],
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => answers);
  }

  AuthorVideoWatch watched(String author, String key) => AuthorVideoWatch(
    ownerPubkey: _viewer,
    authorPubkey: author,
    videoKey: key,
    watchedAt: 1000,
  );

  setUp(() {
    history = _History();
    videos = _Videos();
    rows = [watched(_person, 'initial')];
    when(() => history.ownerPubkey).thenReturn(_viewer);
    when(() => history.playbacks(any())).thenAnswer((_) async => rows);
    when(() => history.recordPlayback(any(), any())).thenAnswer((call) async {
      rows.add(
        watched(
          call.positionalArguments.first as String,
          call.positionalArguments.last as String,
        ),
      );
    });
    repository = NewProfileVideosRepository(
      history: history,
      videos: () => videos.watchVideosByAuthors,
    );
    addTearDown(repository.close);
  });

  group('watch', () {
    test(
      'excludes an edit of the playing publication before playback',
      () async {
        final original = _video(2, tag: 'playing');
        final edited = original.copyWith(
          id: 'another-event',
          eventCreatedAt: 4,
        );
        stub(Stream.value([edited, second]));
        final card = observe(playing: original);
        await pumpEventQueue();
        expect(card.state.videos, [second]);
      },
    );

    test(
      'avatar and card share reads and react to partial and complete playback',
      () async {
        stub(Stream.value([second, first, _video(1), _video(0)]));
        final avatar = observe();
        final card = observe(playing: first);
        await pumpEventQueue();
        expect(avatar.state.videos, [second, first]);
        expect(card.state.videos, [second]);
        await repository.recordPlayback(first);
        await pumpEventQueue();
        expect(avatar.state.videos, [second]);
        await repository.recordPlayback(second);
        await pumpEventQueue();
        expect(avatar.state.videos, isEmpty);
        expect(card.state.videos, isEmpty);
        verify(
          () => videos.watchVideosByAuthors(
            onDiscardedRevision: any(named: 'onDiscardedRevision'),
            publishedAfter: 1,
            authorPubkeys: [_person],
            limit: any(named: 'limit'),
          ),
        ).called(1);
      },
    );

    test(
      'a visit alone cannot trigger network reads, first playback can',
      () async {
        rows.clear();
        final avatar = observe();
        await pumpEventQueue();
        verifyZeroInteractions(videos);
        stub(Stream.value([second, first]));
        await repository.recordPlayback(first);
        await pumpEventQueue();
        expect(avatar.state.videos, [second]);
      },
    );

    test('never reads the signed-in account or signed-out history', () async {
      observe(author: _viewer);
      when(() => history.ownerPubkey).thenReturn(null);
      observe();
      await pumpEventQueue();
      verifyNever(() => history.playbacks(any()));
      verifyZeroInteractions(videos);
    });

    test(
      'batches authors, isolating results, and replays cached answers',
      () async {
        rows.add(watched(_other, 'initial'));
        final otherVideo = _video(4, author: _other);
        when(
          () => videos.watchVideosByAuthors(
            onDiscardedRevision: any(named: 'onDiscardedRevision'),
            publishedAfter: 1,
            authorPubkeys: [_person, _other],
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) => Stream.value([otherVideo, first]));
        final a = observe();
        final b = observe(author: _other);
        await pumpEventQueue();
        expect(a.state.videos, [first]);
        expect(b.state.videos, [otherVideo]);
        final again = observe();
        await pumpEventQueue();
        expect(again.state.videos, [first]);
        verify(() => history.playbacks(any())).called(1);
      },
    );

    test(
      'a superseded page still commits the other completed author',
      () async {
        rows = [
          AuthorVideoWatch(
            ownerPubkey: _viewer,
            authorPubkey: _person,
            videoKey: 'initial',
            watchedAt: 5000,
          ),
          watched(_other, 'initial'),
        ];
        final late = StreamController<List<VideoEvent>>();
        addTearDown(late.close);
        final post = _video(110);
        final full = [
          post,
          for (var i = 101; i >= 3; i--) _video(i, author: _other),
        ];
        var initial = true;
        when(
          () => videos.watchVideosByAuthors(
            onDiscardedRevision: any(named: 'onDiscardedRevision'),
            authorPubkeys: [_person, _other],
            limit: 100,
            publishedAfter: 1,
          ),
        ).thenAnswer((_) => Stream.value(initial ? [_video(109)] : full));
        when(
          () => videos.watchVideosByAuthors(
            onDiscardedRevision: any(named: 'onDiscardedRevision'),
            authorPubkeys: [_other],
            limit: 100,
            publishedAfter: 1,
            until: 3,
          ),
        ).thenAnswer((_) => late.stream);
        when(
          () => videos.watchVideosByAuthors(
            onDiscardedRevision: any(named: 'onDiscardedRevision'),
            authorPubkeys: [_other],
            limit: 100,
            publishedAfter: 1,
          ),
        ).thenAnswer((_) => Stream.value([]));
        final a = observe();
        final b = observe(author: _other);
        await pumpEventQueue();
        initial = false;
        a.refresh();
        b.refresh();
        await pumpEventQueue();
        expect(late.hasListener, isTrue);
        b.refresh();
        await pumpEventQueue();
        late.add([]);
        await pumpEventQueue();
        expect(a.state.videos, [post]);
        expect(b.state.videos, isEmpty);
      },
    );

    test(
      'paginates past 100 newer watched publications with an inclusive cursor',
      () async {
        final page = List.generate(100, (i) => _video(102 - i));
        rows.addAll(page.map((v) => watched(_person, v.feedDedupKey)));
        stub(Stream.value(page));
        when(
          () => videos.watchVideosByAuthors(
            onDiscardedRevision: any(named: 'onDiscardedRevision'),
            publishedAfter: 1,
            authorPubkeys: [_person],
            limit: 100,
            until: 3,
          ),
        ).thenAnswer((_) => Stream.value([page.last, first]));
        final card = observe();
        await pumpEventQueue();
        expect(card.state.videos, [first]);
      },
    );

    test('a page hidden by filters continues at the raw boundary', () async {
      stub(Stream.error(const AuthorPageLimitException(90)));
      when(
        () => videos.watchVideosByAuthors(
          onDiscardedRevision: any(named: 'onDiscardedRevision'),
          authorPubkeys: [_person],
          limit: 100,
          publishedAfter: 1,
          until: 90,
        ),
      ).thenAnswer((_) => Stream.value([first]));
      final avatar = observe();
      await pumpEventQueue();
      expect(avatar.state.videos, [first]);
    });

    test('bounds each refresh and resumes older pending posts', () async {
      final reads = <int?>[];
      when(
        () => videos.watchVideosByAuthors(
          authorPubkeys: [_person],
          limit: 100,
          publishedAfter: 1,
          until: any(named: 'until'),
          onDiscardedRevision: any(named: 'onDiscardedRevision'),
        ),
      ).thenAnswer((call) {
        final until = call.namedArguments[#until] as int?;
        reads.add(until);
        final top = until ?? 402;
        return Stream.value([
          for (var i = top; i > top - 100 && i >= 2; i--) _video(i),
        ]);
      });
      final avatar = observe();
      await pumpEventQueue();
      expect(reads, [null, 303, 204]);
      expect(avatar.state.videos.first.createdAt, 402);
      expect(avatar.state.videos.last.createdAt, 105);
      avatar.refresh();
      await pumpEventQueue();
      expect(reads, hasLength(lessThanOrEqualTo(6)));
      expect(avatar.state.videos, hasLength(401));
      expect(avatar.state.videos.last, first);
    });

    test(
      'follows a full API page even if the parallel relay times out',
      () async {
        final page = List.generate(100, (i) => _video(102 - i));
        rows.addAll(page.map((v) => watched(_person, v.feedDedupKey)));
        Stream<List<VideoEvent>> partial() async* {
          yield page;
          throw TimeoutException('relay timeout');
        }

        stub(partial());
        when(
          () => videos.watchVideosByAuthors(
            onDiscardedRevision: any(named: 'onDiscardedRevision'),
            publishedAfter: 1,
            authorPubkeys: [_person],
            limit: 100,
            until: 3,
          ),
        ).thenAnswer((_) => Stream.value([page.last, first]));
        final card = observe();
        await pumpEventQueue();
        expect(card.state.videos, [first]);
      },
    );

    test(
      'an older API page cannot roll back a relay edit in overflow',
      () async {
        final page = List.generate(100, (i) => _video(102 - i));
        rows.addAll(page.map((v) => watched(_person, v.feedDedupKey)));
        final original = _video(2, tag: 'original');
        final edit = original.copyWith(id: 'edit', eventCreatedAt: 103);
        stub(Stream.value([...page, edit]));
        when(
          () => videos.watchVideosByAuthors(
            onDiscardedRevision: any(named: 'onDiscardedRevision'),
            publishedAfter: 1,
            authorPubkeys: [_person],
            limit: 100,
            until: 3,
          ),
        ).thenAnswer((_) => Stream.value([page.last, original]));
        final card = observe();
        await pumpEventQueue();
        expect(card.state.videos.single.id, edit.id);
      },
    );

    test(
      'learns a relay-only address without duplicating the API post',
      () async {
        const expires = 4102444800;
        final api = first.copyWith(title: 'Indexed');
        final addressed = first.copyWith(
          addressableDTag: 'post',
          expirationTimestamp: expires,
        );
        stub(
          Stream.fromIterable([
            [api],
            [addressed],
          ]),
        );
        final avatar = observe();
        await pumpEventQueue();
        final post = (await repository.watch(_person).first).single;
        expect(post.title, 'Indexed');
        expect(post.feedDedupKey, addressed.feedDedupKey);
        expect(post.expirationTimestamp, expires);

        stub(Stream.value([api]));
        avatar.refresh();
        await pumpEventQueue();
        final refreshed = (await repository.watch(_person).first).single;
        expect(refreshed.feedDedupKey, addressed.feedDedupKey);
        await repository.recordPlayback(api);
        await pumpEventQueue();
        expect(avatar.state.videos, isEmpty);
        expect(rows.map((r) => r.videoKey), contains(addressed.feedDedupKey));
      },
    );

    test(
      'an open card receives newly learned tags for the same event',
      () async {
        const expires = 4102444800;
        final addressed = first.copyWith(addressableDTag: 'post');
        stub(
          Stream.fromIterable([
            [first],
            [addressed],
            [addressed.copyWith(expirationTimestamp: expires)],
          ]),
        );
        final card = observe();
        await pumpEventQueue();
        expect(card.state.videos.single.feedDedupKey, addressed.feedDedupKey);
        expect(card.state.videos.single.expirationTimestamp, expires);
      },
    );

    test(
      'a merged page retires an ID-only copy superseded by an edit',
      () async {
        final edit = second.copyWith(addressableDTag: 'post');
        stub(
          Stream.fromIterable([
            [edit, first],
            [edit],
          ]),
        );
        final avatar = observe();
        await pumpEventQueue();
        expect(avatar.state.videos, [edit]);
      },
    );

    test('an event-ID watch hides the addressed copy and its edits', () async {
      when(() => history.recordPlaybackAliases(any())).thenAnswer((_) async {});
      rows.add(watched(_person, first.id));
      final addressed = first.copyWith(addressableDTag: 'post');
      stub(Stream.value([addressed]));
      final avatar = observe();
      await pumpEventQueue();
      expect(avatar.state.videos, isEmpty);
      stub(Stream.value([second.copyWith(addressableDTag: 'post')]));
      avatar.refresh();
      await pumpEventQueue();
      expect(avatar.state.videos, isEmpty);
    });

    test(
      'addressed playback removes an ID-only copy even after reopening',
      () async {
        stub(Stream.value([first]));
        final avatar = observe();
        await pumpEventQueue();
        expect(avatar.state.videos, [first]);

        await repository.recordPlayback(
          first.copyWith(addressableDTag: 'post'),
        );
        await pumpEventQueue();
        expect(avatar.state.videos, isEmpty);
        final reopened = NewProfileVideosRepository(
          history: history,
          videos: () => videos.watchVideosByAuthors,
        );
        addTearDown(reopened.close);
        stub(Stream.value([first]));
        expect(await reopened.watch(_person).first, isEmpty);
      },
    );

    test(
      'a learned address keeps its original watch after reopening',
      () async {
        final database = AppDatabase.test(NativeDatabase.memory());
        addTearDown(database.close);
        var now = DateTime.fromMillisecondsSinceEpoch(1200);
        final stored = ProfileVisitsRepository(
          database: database,
          ownerPubkey: _viewer,
          now: () => now,
        );
        await stored.recordPlayback(_person, first.id);
        now = DateTime.fromMillisecondsSinceEpoch(4500);
        NewProfileVideosRepository open() => NewProfileVideosRepository(
          history: stored,
          videos: () => videos.watchVideosByAuthors,
        );
        final original = open();
        final addressed = first.copyWith(addressableDTag: 'publication');
        stub(Stream.value([addressed]));
        expect(await original.watch(_person).first, isEmpty);
        await original.close();

        final reopened = open();
        addTearDown(reopened.close);
        stub(Stream.value([second.copyWith(addressableDTag: 'publication')]));
        expect(await reopened.watch(_person).first, isEmpty);
        final saved = await stored.playbacks([_person]);
        final alias = saved.singleWhere(
          (row) => row.videoKey == addressed.feedDedupKey,
        );
        expect(alias.watchedAt, 1200);
        expect(alias.ownerPubkey, _viewer);
      },
    );

    test('an edit of a watched publication stays watched', () async {
      final original = _video(2, tag: 'original');
      rows.add(watched(_person, original.feedDedupKey));
      stub(Stream.value([_video(5, id: 'revision', tag: 'original')]));
      final card = observe();
      await pumpEventQueue();
      expect(card.state.videos, isEmpty);
    });
  });
  group('merged author pages', () {
    final api = _Api();
    final relays = _Relays();
    final source = VideosRepository(
      nostrClient: relays,
      funnelcakeApiClient: api,
    );
    String id(int index) => index.toRadixString(16).padLeft(64, '0');
    VideoStats post(int index, String tag) => VideoStats(
      id: id(index),
      pubkey: _person,
      createdAt: DateTime.fromMillisecondsSinceEpoch(index * 1000),
      eventCreatedAt: index,
      kind: 34236,
      dTag: tag,
      title: 'Post',
      thumbnail: '',
      videoUrl: 'https://example.com/$index.mp4',
      reactions: 0,
      comments: 0,
      reposts: 0,
      engagementScore: 0,
    );
    final original = post(3, '');
    final edit = post(4, 'publication');
    final older = post(2, 'older');
    final signed = Event.fromJson({
      'id': original.id,
      'pubkey': _person,
      'created_at': 3,
      'kind': 34236,
      'tags': [
        ['url', original.videoUrl],
        ['d', 'publication'],
      ],
      'content': '',
    });
    void respond(
      List<VideoStats> posts,
      List<Event> events, {
      bool timeout = false,
      List<VideoStats>? next,
    }) {
      when(() => api.isAvailable).thenReturn(true);
      when(
        () => api.getVideosByAuthors(
          authors: [_person],
          sort: 'published',
          before: any(named: 'before'),
          offset: any(named: 'offset'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((call) async {
        final firstPage = call.namedArguments[#before] == null;
        final videos = firstPage ? posts : next ?? <VideoStats>[];
        return RecentVideosResponse(
          videos: videos,
          serverItemCount: videos.length,
          hasMore: firstPage && next != null,
        );
      });
      when(
        () => relays.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: true,
        ),
      ).thenAnswer(
        (_) async => (events: events, timedOut: timeout, noRelays: false),
      );
    }

    NewProfileVideosRepository open() {
      final pending = NewProfileVideosRepository(
        history: history,
        videos: () => source.watchVideosByAuthors,
      );
      addTearDown(pending.close);
      return pending;
    }

    List<VideoEvent> observePosts(NewProfileVideosRepository pending) {
      final posts = <VideoEvent>[];
      final subscription = pending
          .watch(_person)
          .listen(
            (videos) {
              posts
                ..clear()
                ..addAll(videos);
            },
            onError: (Object error) {
              expect(error, isA<RelayReadUnavailableException>());
            },
          );
      addTearDown(subscription.cancel);
      return posts;
    }

    test('an older page cannot clear a cached post when the API failed '
        'and filtered relay pages reached their budget', () async {
      final cached = post(900, 'cached');
      final filtered = VideosRepository(
        nostrClient: relays,
        funnelcakeApiClient: api,
        deletedFilter: (video) => video.id != cached.id,
      );
      final pending = NewProfileVideosRepository(
        history: history,
        videos: () => filtered.watchVideosByAuthors,
      );
      addTearDown(pending.close);
      respond([cached], []);
      final posts = <VideoEvent>[];
      final errors = <Object>[];
      final subscription = pending
          .watch(_person)
          .listen(
            (snapshot) => posts
              ..clear()
              ..addAll(snapshot),
            onError: errors.add,
          );
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      expect(posts.single.id, cached.id);

      const failure = FunnelcakeException('unavailable');
      var olderReads = 0;
      when(
        () => api.getVideosByAuthors(
          authors: [_person],
          sort: 'published',
          before: any(named: 'before'),
          offset: any(named: 'offset'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((call) async {
        if (call.namedArguments[#before] == null) throw failure;
        olderReads++;
        return const RecentVideosResponse(videos: [], serverItemCount: 0);
      });
      when(
        () => relays.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: true,
        ),
      ).thenAnswer((call) async {
        final filter = (call.positionalArguments.single as List<Filter>).single;
        final top = filter.until ?? 400;
        return (
          events: [
            for (var i = top; i > top - 100 && i >= 100; i--)
              Event.fromJson({
                ...signed.toJson(),
                'id': id(i),
                'created_at': i,
              }),
          ],
          timedOut: false,
          noRelays: false,
        );
      });
      for (var attempt = 1; attempt <= 2; attempt++) {
        pending.refresh(_person);
        await pumpEventQueue();
        expect(olderReads, attempt);
        expect(posts.map((v) => v.id), [cached.id]);
        expect(errors.last, same(failure));
      }
      respond([], []);
      pending.refresh(_person);
      await pumpEventQueue();
      expect(posts, isEmpty);
    });

    test(
      'surfaces an older visible API post after a filtered API page and '
      'empty relay timeout while reporting partial failure',
      () async {
        final older = post(400, 'older-visible');
        final filtered = VideosRepository(
          nostrClient: relays,
          funnelcakeApiClient: api,
          deletedFilter: (video) => video.id != older.id,
        );
        final pending = NewProfileVideosRepository(
          history: history,
          videos: () => filtered.watchVideosByAuthors,
        );
        addTearDown(pending.close);

        when(() => api.isAvailable).thenReturn(true);
        when(
          () => api.getVideosByAuthors(
            authors: [_person],
            sort: 'published',
            before: any(named: 'before'),
            offset: any(named: 'offset'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((call) async {
          final before = call.namedArguments[#before] as int?;
          final offset = call.namedArguments[#offset]! as int;
          if (before == null) {
            final hidden = post(500 - offset, 'hidden-$offset');
            return RecentVideosResponse(
              videos: [hidden],
              serverItemCount: 1,
              hasMore: true,
            );
          }
          return RecentVideosResponse(
            videos: [older],
            serverItemCount: 1,
          );
        });
        when(
          () => relays.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: true,
          ),
        ).thenAnswer(
          (_) async => (
            events: const <Event>[],
            timedOut: true,
            noRelays: false,
          ),
        );

        final posts = <VideoEvent>[];
        final errors = <Object>[];
        final subscription = pending
            .watch(_person)
            .listen(
              (snapshot) => posts
                ..clear()
                ..addAll(snapshot),
              onError: errors.add,
            );
        addTearDown(subscription.cancel);
        await pumpEventQueue();

        expect(posts.map((v) => v.id), [older.id]);
        expect(errors, contains(isA<RelayReadUnavailableException>()));
      },
    );

    test(
      'learns the address of a watched revision superseded during merge',
      () async {
        rows.add(watched(_person, original.id));
        when(() => history.recordPlaybackAliases(any()))
            .thenAnswer((call) async {
              final aliases =
                  call.positionalArguments.single
                      as Map<String, Map<String, String>>;
              rows.add(watched(_person, aliases[_person]![original.id]!));
            });
        respond([edit, original], [signed]);
        final pending = open();
        final posts = observePosts(pending);
        await pumpEventQueue();
        expect(posts, isEmpty);
        expect(
          rows.map((row) => row.videoKey),
          contains(edit.toVideoEvent().feedDedupKey),
        );
        respond([edit], []);
        expect(await open().watch(_person).first, isEmpty);
      },
    );

    test(
      'pages from the full API snapshot when a relay merge shortens it',
      () async {
        respond(
          [
            for (var i = 102; i >= 5; i--) post(i, 'post-$i'),
            edit,
            original,
          ],
          [signed],
          next: [original, older],
        );
        final posts = observePosts(open());
        await pumpEventQueue();
        expect(posts.map((v) => v.id), contains(older.id));
        expect(posts, hasLength(100));
      },
    );

    test(
      'the next page identifies an edit already shown on the card',
      () async {
        final playing = post(1, 'publication');
        final latest = post(103, 'publication');
        when(() => api.getBulkVideoStats([latest.id])).thenAnswer(
          (_) async => const BulkVideoStatsResponse(stats: {}),
        );
        respond(
          [for (var i = 102; i >= 3; i--) post(i, 'post-$i')],
          [],
          next: [playing],
        );
        when(
          () =>
              relays.queryEventsDetailed(any(), requireAllRelaysSettled: true),
        ).thenAnswer((call) async {
          final filter =
              (call.positionalArguments.single as List<Filter>).single;
          return (
            events: [
              if (filter.until == null)
                Event.fromJson({
                  ...signed.toJson(),
                  'id': latest.id,
                  'created_at': 103,
                }),
            ],
            timedOut: false,
            noRelays: false,
          );
        });
        final pending = open();
        final posts = observePosts(pending);
        final card = NewProfileVideosCubit(
          repository: pending,
          profilePubkey: _person,
          playingVideo: (id: playing.id, key: playing.id),
        );
        addTearDown(card.close);
        await pumpEventQueue();
        expect(posts.first.id, latest.id);
        expect(card.state.videos, hasLength(100));
        expect(card.state.videos.map((v) => v.id), isNot(contains(latest.id)));
        verifyNever(() => history.recordPlaybackAliases(any()));
        verifyNever(() => history.recordPlayback(any(), any()));
      },
    );

    for (final (relayOriginal, relayEdit) in [
      (true, false),
      (false, false),
      (false, true),
    ]) {
      for (final persisted in [true, false]) {
        test(
          'identifies an original before first playback '
          '(relay original: $relayOriginal, relay edit: $relayEdit, '
          'watched: $persisted)',
          () async {
            rows = [
              watched(
                _person,
                persisted ? original.id : 'initial',
              ).copyWith(watchedAt: 3500),
            ];
            final aliases = <String, String>{};
            when(() => history.recordPlaybackAliases(any())).thenAnswer(
              (call) async {
                final saved =
                    call.positionalArguments.single
                        as Map<String, Map<String, String>>;
                aliases.addAll(saved[_person]!);
              },
            );
            final other = post(5, 'other');
            if (relayEdit) {
              when(() => api.getBulkVideoStats([edit.id])).thenAnswer(
                (_) async => const BulkVideoStatsResponse(stats: {}),
              );
            }
            respond(
              [
                other,
                if (!relayEdit) edit,
                if (!relayOriginal) post(3, 'publication'),
                older,
              ],
              [
                if (relayOriginal) signed,
                if (relayEdit)
                  Event.fromJson({
                    ...signed.toJson(),
                    'id': edit.id,
                    'created_at': 4,
                  }),
              ],
            );
            final pending = open();
            final posts = observePosts(pending);
            final card = NewProfileVideosCubit(
              repository: pending,
              profilePubkey: _person,
              playingVideo: (id: original.id, key: original.id),
            );
            addTearDown(card.close);
            await pumpEventQueue();

            expect(posts.map((v) => v.id), [other.id, if (!persisted) edit.id]);
            expect(card.state.videos.map((v) => v.id), [other.id]);
            expect(aliases, {
              if (persisted) original.id: edit.toVideoEvent().feedDedupKey,
            });
          },
        );
      }
    }

    for (final indexed in [true, false]) {
      test(
        'only the playing card hides an edit when the relay identifies '
        'the original (indexed: $indexed)',
        () async {
          respond([edit, if (indexed) original, older], [signed]);
          final pending = open();
          final posts = observePosts(pending);
          final card = NewProfileVideosCubit(
            repository: pending,
            profilePubkey: _person,
            playingVideo: (id: original.id, key: original.id),
          );
          addTearDown(card.close);
          await pumpEventQueue();

          expect(posts.map((v) => v.id), [edit.id, older.id]);
          expect(card.state.videos.map((v) => v.id), [older.id]);
          expect(rows.map((row) => row.videoKey), ['initial']);
        },
      );

      test(
        'a partial refresh retires a cached expired post (indexed: $indexed)',
        () async {
          respond([original, older], []);
          final pending = open();
          final posts = observePosts(pending);
          await pumpEventQueue();
          expect(posts.map((v) => v.id), [original.id, older.id]);
          final expired = Event.fromJson(signed.toJson())
            ..tags.add(['expiration', '5']);
          respond([if (indexed) original], [expired], timeout: true);
          pending.refresh(_person);
          await pumpEventQueue();
          expect(posts.map((v) => v.id), [older.id]);
        },
      );
    }
  });
  group('refresh', () {
    test('discards a stale read when the relays connect', () async {
      final early = StreamController<List<VideoEvent>>();
      addTearDown(early.close);
      stub(early.stream);
      final card = observe();
      await pumpEventQueue();
      stub(
        Stream.fromIterable([
          [first],
          [second, first],
        ]),
      );
      card.refresh();
      await pumpEventQueue();
      early.add([]);
      await pumpEventQueue();
      expect(card.state.videos, [second, first]);
    });

    test('a month-long deadline uses web-safe timers and expires on time', () {
      fakeAsync((time) {
        const month = Duration(days: 31);
        final expires = clock.now().add(month).millisecondsSinceEpoch ~/ 1000;
        final post = first.copyWith(expirationTimestamp: expires);
        stub(Stream.value([post]));
        NewProfileVideosCubit open() => NewProfileVideosCubit(
          repository: repository,
          profilePubkey: _person,
        );
        final avatar = open();
        time.flushMicrotasks();
        expect(avatar.state.videos, [post]);
        // Leave the entry cached without listeners, so no feed refresh
        // can clear it independently of the expiry timer.
        unawaited(avatar.close());
        time.flushMicrotasks();
        Duration delay() =>
            time.pendingTimers.singleWhere((t) => !t.isPeriodic).duration;
        expect(delay().inMilliseconds, lessThanOrEqualTo(0x7fffffff));
        time.elapse(const Duration(days: 25));
        expect(delay(), lessThanOrEqualTo(const Duration(days: 7)));
        time.elapse(const Duration(days: 6));
        expect(time.nonPeriodicTimerCount, 0);
        stub(Stream.error(Exception('offline')));
        final reopened = open();
        time.flushMicrotasks();
        expect(reopened.state.videos, isEmpty);
        unawaited(reopened.close());
        time.flushMicrotasks();
      });
    });

    test('expires pending posts while offline, including on reopen', () {
      fakeAsync((time) {
        final expires = clock.now().millisecondsSinceEpoch ~/ 1000 + 2;
        final post = first.copyWith(expirationTimestamp: expires);
        // The API answers first, then the relay supplies NIP-40 for the
        // same revision. The cache must learn its deadline from that update.
        stub(
          Stream.fromIterable([
            [first],
            [post],
          ]),
        );
        NewProfileVideosCubit open() => NewProfileVideosCubit(
          repository: repository,
          profilePubkey: _person,
        );
        final avatar = open();
        time.flushMicrotasks();
        expect(avatar.state.videos, [post]);
        stub(Stream.error(Exception('offline')));
        avatar.refresh();
        time.elapse(const Duration(seconds: 3));
        final reopened = open();
        time.flushMicrotasks();
        expect(avatar.state.videos, isEmpty);
        expect(reopened.state.videos, isEmpty);
        unawaited(avatar.close());
        unawaited(reopened.close());
        time.flushMicrotasks();
      });
    });

    for (final lateAnswer in [false, true]) {
      test('an API-only refresh cannot revive a post '
          '(answer after expiration: $lateAnswer)', () {
        fakeAsync((time) {
          final expires = clock.now().millisecondsSinceEpoch ~/ 1000 + 2;
          final expiring = first.copyWith(expirationTimestamp: expires);
          stub(
            Stream.fromIterable([
              [first],
              [expiring],
            ]),
          );
          final avatar = NewProfileVideosCubit(
            repository: repository,
            profilePubkey: _person,
          );
          time.flushMicrotasks();
          expect(avatar.state.videos, [first]);

          final refresh = StreamController<List<VideoEvent>>();
          stub(refresh.stream);
          avatar.refresh();
          time.flushMicrotasks();
          if (lateAnswer) {
            time.elapse(const Duration(seconds: 3));
            expect(avatar.state.videos, isEmpty);
          }
          refresh.add([first]);
          unawaited(refresh.close());
          time.flushMicrotasks();
          if (!lateAnswer) time.elapse(const Duration(seconds: 3));
          expect(avatar.state.videos, isEmpty);
          unawaited(avatar.close());
          time.flushMicrotasks();
        });
      });
    }

    test(
      'a failed initial load retains only the reconciled snapshot',
      () async {
        final edit = second.copyWith(addressableDTag: 'post');
        Stream<List<VideoEvent>> partial() async* {
          yield [edit, first];
          yield [edit];
          throw Exception('offline');
        }

        stub(partial());
        final avatar = observe();
        await pumpEventQueue();
        expect(avatar.state.videos, [edit]);
      },
    );

    test(
      'a partial error cannot restore an ID-only row retired by the merge',
      () async {
        final edit = second.copyWith(addressableDTag: 'post');
        final older = _video(4);
        stub(Stream.value([older]));
        final avatar = observe();
        await pumpEventQueue();
        expect(avatar.state.videos, [older]);

        final page = StreamController<List<VideoEvent>>();
        stub(page.stream);
        avatar.refresh();
        await pumpEventQueue();
        page.add([edit, first]);
        await pumpEventQueue();
        expect(avatar.state.videos, [older, edit, first]);
        page.add([edit]);
        await pumpEventQueue();
        expect(avatar.state.videos, [older, edit]);
        page.addError(Exception('offline'));
        await page.close();
        await pumpEventQueue();
        expect(avatar.state.videos, [older, edit]);
      },
    );

    test('a stalled later page cannot delay first-page expiration', () {
      fakeAsync((time) {
        final expires = clock.now().millisecondsSinceEpoch ~/ 1000 + 2;
        final expiring = first.copyWith(expirationTimestamp: expires);
        final watchedPosts = List.generate(99, (i) => _video(101 - i));
        rows.addAll(watchedPosts.map((v) => watched(_person, v.feedDedupKey)));
        stub(
          Stream.fromIterable([
            [...watchedPosts, first],
            [...watchedPosts, expiring],
          ]),
        );
        final next = StreamController<List<VideoEvent>>();
        when(
          () => videos.watchVideosByAuthors(
            onDiscardedRevision: any(named: 'onDiscardedRevision'),
            publishedAfter: 1,
            authorPubkeys: [_person],
            limit: 100,
            until: 2,
          ),
        ).thenAnswer((_) => next.stream);
        final avatar = NewProfileVideosCubit(
          repository: repository,
          profilePubkey: _person,
        );
        time.flushMicrotasks();
        expect(next.hasListener, isTrue);
        expect(avatar.state.videos, [first]);
        time.elapse(const Duration(seconds: 3));
        expect(avatar.state.videos, isEmpty);
        unawaited(next.close());
        unawaited(avatar.close());
        time.flushMicrotasks();
      });
    });

    test(
      'a timeout after usable data does not refetch on every mount',
      () async {
        Stream<List<VideoEvent>> partial() async* {
          yield [first];
          throw TimeoutException('relay timeout');
        }

        stub(partial());
        for (var i = 0; i < 5; i++) {
          final avatar = observe();
          await pumpEventQueue();
          expect(avatar.state.videos, [first]);
          await avatar.close();
        }
        verify(() => history.playbacks(any())).called(1);
      },
    );

    test('a partial refresh keeps both pages and retries on reopen', () async {
      stub(Stream.value([first]));
      final avatar = observe();
      await pumpEventQueue();
      Stream<List<VideoEvent>> partial() async* {
        yield [second];
        throw Exception('offline');
      }

      stub(partial());
      avatar.refresh();
      await pumpEventQueue();
      expect(avatar.state.videos, [second, first]);
      final retry = observe();
      await pumpEventQueue();
      expect(retry.state.videos, [second, first]);
      verify(() => history.playbacks(any())).called(2);
      stub(Stream.value([second]));
      final card = withClock(
        Clock.fixed(clock.now().add(const Duration(minutes: 2))),
        observe,
      );
      await pumpEventQueue();
      expect(card.state.videos, [second]);
      expect(avatar.state.videos, [second]);
    });

    test(
      'a stalled API refresh keeps pending posts and retries on reopen',
      () async {
        stub(Stream.value([first]));
        final avatar = observe();
        await pumpEventQueue();
        expect(avatar.state.videos, [first]);

        final api = _Api();
        final relays = _Relays();
        when(() => api.isAvailable).thenReturn(true);
        when(
          () => api.getVideosByAuthors(
            authors: [_person],
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sort: 'published',
          ),
        ).thenAnswer(
          (call) async => RecentVideosResponse(
            videos: const [],
            serverItemCount: 1,
            nextCursor: 'stalled',
            hasMore: (call.namedArguments[#offset]! as int) < 2,
          ),
        );
        when(
          () => relays.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: true,
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: false, noRelays: false),
        );
        final source = VideosRepository(
          nostrClient: relays,
          funnelcakeApiClient: api,
        );
        stub(
          source.watchVideosByAuthors(
            authorPubkeys: [_person],
            publishedAfter: 1,
          ),
        );
        avatar.refresh();
        await pumpEventQueue();
        expect(avatar.state.videos, [first]);

        stub(Stream.value([second]));
        final cached = observe();
        await pumpEventQueue();
        expect(cached.state.videos, [first]);
        final reopened = withClock(
          Clock.fixed(clock.now().add(const Duration(minutes: 2))),
          observe,
        );
        await pumpEventQueue();
        expect(reopened.state.videos, [second]);
        expect(avatar.state.videos, [second]);
      },
    );

    test('keeps the previous answer through a failed refresh', () async {
      stub(Stream.value([first]));
      final card = observe();
      await pumpEventQueue();
      stub(Stream.error(Exception('offline')));
      card.refresh();
      await pumpEventQueue();
      expect(card.state.videos, [first]);
      final reopened = observe();
      await pumpEventQueue();
      expect(reopened.state.videos, card.state.videos);
    });
  });
}
