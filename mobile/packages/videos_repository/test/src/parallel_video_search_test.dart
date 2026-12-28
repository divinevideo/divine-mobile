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

class _MockApiClient extends Mock implements FunnelcakeApiClient {}

class _MockLocalStorage extends Mock implements VideoLocalStorage {}

void main() {
  late _MockNostrClient nostr;
  late _MockApiClient api;
  late _MockLocalStorage local;
  late Completer<List<Event>> localResults;
  late Completer<VideoSearchResponse> apiResults;
  late StreamController<Event> relayResults;
  late VideosRepository repository;

  void setUpSearch() {
    nostr = _MockNostrClient();
    api = _MockApiClient();
    local = _MockLocalStorage();
    localResults = Completer<List<Event>>();
    apiResults = Completer<VideoSearchResponse>();
    // A fake clock never completes the root-zone future that cancelling a
    // controller without onCancel returns, and the 15-second limit waits for
    // it.
    relayResults = StreamController<Event>(onCancel: () async {});
    when(() => api.isAvailable).thenReturn(true);
    when(
      () => local.searchEvents(query: 'test-loop'),
    ).thenAnswer((_) => localResults.future);
    when(
      () => local.getEventsByHashtags(hashtags: ['test-loop'], limit: 100),
    ).thenAnswer((_) async => []);
    when(
      () => api.searchVideos(query: 'test-loop'),
    ).thenAnswer((_) => apiResults.future);
    when(
      () => nostr.searchVideos('test-loop', limit: 50),
    ).thenAnswer((_) => relayResults.stream);
    repository = VideosRepository(
      nostrClient: nostr,
      funnelcakeApiClient: api,
      localStorage: local,
    );
  }

  group('VideosRepository.searchVideos', () {
    test(
      'API results appear while local is unresolved without calling relays',
      () async {
        setUpSearch();
        final emissions = <List<VideoEvent>>[];
        final subscription = repository
            .searchVideos(query: 'test-loop')
            .listen(emissions.add);
        await pumpEventQueue();
        apiResults.complete(_response([_stats('1'), _stats('2')]));
        await pumpEventQueue();

        expect(emissions.last.map((video) => video.id), [_id('1'), _id('2')]);
        expect(localResults.isCompleted, isFalse);
        verifyNever(
          () => nostr.searchVideos(any(), limit: any(named: 'limit')),
        );
        unawaited(subscription.cancel());
        await pumpEventQueue();
      },
    );

    test(
      'local results appear while API is unresolved without calling relays',
      () async {
        setUpSearch();
        final emissions = <List<VideoEvent>>[];
        final subscription = repository
            .searchVideos(query: 'test-loop')
            .listen(emissions.add);
        await pumpEventQueue();
        localResults.complete([_event('3')]);
        await pumpEventQueue();

        expect(emissions.last.map((video) => video.id), [_id('3')]);
        expect(apiResults.isCompleted, isFalse);
        verifyNever(
          () => nostr.searchVideos(any(), limit: any(named: 'limit')),
        );
        unawaited(subscription.cancel());
        await pumpEventQueue();
      },
    );

    test(
      'late local results retain API precedence without querying relays',
      () async {
        setUpSearch();
        final emissions = <List<VideoEvent>>[];
        var done = false;
        repository
            .searchVideos(query: 'test-loop')
            .listen(
              emissions.add,
              onDone: () => done = true,
            );
        await pumpEventQueue();
        apiResults.complete(_response([_stats('2'), _stats('1')]));
        await pumpEventQueue();
        localResults.complete([_event('1'), _event('3')]);
        await pumpEventQueue();

        expect(emissions.last.map((video) => video.id), [
          _id('2'),
          _id('1'),
          _id('3'),
        ]);
        expect(emissions.last[1].title, 'API test-loop');
        expect(done, isTrue);
        verifyNever(
          () => nostr.searchVideos(any(), limit: any(named: 'limit')),
        );
      },
    );

    test(
      'an empty API answer closes immediately without falling back to relays',
      () {
        fakeAsync((async) {
          setUpSearch();
          final emissions = <List<VideoEvent>>[];
          var done = false;
          repository
              .searchVideos(query: 'test-loop')
              .listen(emissions.add, onDone: () => done = true);
          localResults.complete([]);
          apiResults.complete(_response([]));
          async.flushMicrotasks();

          expect(done, isTrue);
          expect(emissions, [isEmpty]);
          expect(async.pendingTimers, isEmpty);
          verifyNever(
            () => nostr.searchVideos(any(), limit: any(named: 'limit')),
          );
        });
      },
    );

    test('a result the API hides takes its local copy with it', () async {
      const rejection = ProofVerificationSummary(status: 'invalid', version: 1);
      setUpSearch();
      repository = VideosRepository(
        nostrClient: nostr,
        funnelcakeApiClient: api,
        localStorage: local,
        visibilityPolicy: testVisibilityPolicy(
          hides: (video) =>
              video.proofSummary?.verdict == ProofVerdict.rejected,
        ),
      );
      final emissions = <List<VideoEvent>>[];
      repository.searchVideos(query: 'test-loop').listen(emissions.add);
      await pumpEventQueue();
      localResults.complete([_event('1'), _event('2')]);
      await pumpEventQueue();
      expect(emissions.last, hasLength(2));

      apiResults.complete(_response([_stats('1', proofSummary: rejection)]));
      await pumpEventQueue();
      expect(emissions.last.map((video) => video.id), [_id('2')]);
      verifyNever(() => nostr.searchVideos(any(), limit: any(named: 'limit')));
    });

    test('local timeout does not prevent API results', () async {
      setUpSearch();
      final emissions = <List<VideoEvent>>[];
      final done = Completer<void>();
      repository
          .searchVideos(query: 'test-loop')
          .listen(emissions.add, onDone: done.complete);
      await pumpEventQueue();
      localResults.completeError(TimeoutException('cache unavailable'));
      apiResults.complete(_response([_stats('1')]));
      await done.future;

      expect(emissions.last.map((video) => video.id), [_id('1')]);
      verifyNever(() => nostr.searchVideos(any(), limit: any(named: 'limit')));
    });

    for (final remoteOutcome in ['empty', 'failed']) {
      test(
        'local timeout and $remoteOutcome remotes emit an empty result',
        () async {
          setUpSearch();
          final results = repository.searchVideos(query: 'test-loop').toList();
          localResults.completeError(TimeoutException('cache unavailable'));
          if (remoteOutcome == 'failed') {
            apiResults.completeError(TimeoutException('API unavailable'));
            await pumpEventQueue();
            relayResults.addError(TimeoutException('relay unavailable'));
            await relayResults.close();
          } else {
            apiResults.complete(_response([]));
          }
          expect(await results, [isEmpty]);
        },
      );
    }

    test(
      'a late local timeout preserves API results already published',
      () async {
        setUpSearch();
        final emissions = <List<VideoEvent>>[];
        final done = Completer<void>();
        repository
            .searchVideos(query: 'test-loop')
            .listen(
              emissions.add,
              onDone: done.complete,
            );
        apiResults.complete(_response([_stats('1')]));
        await pumpEventQueue();
        expect(emissions.last.map((video) => video.id), [_id('1')]);
        localResults.completeError(TimeoutException('cache unavailable'));
        await done.future;
        expect(emissions.last.map((video) => video.id), [_id('1')]);
      },
    );

    for (final source in ['local', 'API', 'relay']) {
      test(
        '$source programming errors reach an active consumer with their stack',
        () async {
          setUpSearch();
          final failure = StateError('invalid video invariant');
          final stack = StackTrace.fromString('synthetic video source stack');
          final failures = <Object>[];
          final stacks = <StackTrace>[];
          final done = Completer<void>();
          if (source == 'relay') {
            when(() => api.isAvailable).thenReturn(false);
          }
          repository
              .searchVideos(query: 'test-loop')
              .listen(
                (_) {},
                onError: (Object error, StackTrace stackTrace) {
                  failures.add(error);
                  stacks.add(stackTrace);
                },
                onDone: done.complete,
              );
          if (source == 'local') {
            localResults.completeError(failure, stack);
          } else {
            localResults.complete([]);
          }
          if (source == 'API') {
            apiResults.completeError(failure, stack);
          } else if (source != 'relay') {
            apiResults.complete(_response([]));
          }
          if (source == 'relay') {
            await pumpEventQueue();
            relayResults.addError(failure, stack);
            await relayResults.close();
          }
          await done.future;
          expect(failures, [same(failure)]);
          expect(stacks, [same(stack)]);
          if (source != 'relay') {
            verifyNever(
              () => nostr.searchVideos(any(), limit: any(named: 'limit')),
            );
          }
        },
      );
    }

    test(
      'relay fallback streams results as they arrive when the API fails',
      () async {
        setUpSearch();
        final emissions = <List<VideoEvent>>[];
        final subscription = repository
            .searchVideos(query: 'test-loop')
            .listen(emissions.add);
        localResults.complete([_event('3')]);
        apiResults.completeError(const FunnelcakeTimeoutException());
        await pumpEventQueue();

        relayResults.add(_event('4'));
        await pumpEventQueue();
        expect(emissions.last.map((video) => video.id), [_id('3'), _id('4')]);

        relayResults.add(_event('5'));
        await pumpEventQueue();
        expect(emissions.last.map((video) => video.id), [
          _id('3'),
          _id('4'),
          _id('5'),
        ]);
        verify(() => nostr.searchVideos('test-loop', limit: 50)).called(1);
        await subscription.cancel();
        await pumpEventQueue();
      },
    );

    test(
      'relay fallback results already shown survive a relay failure',
      () async {
        setUpSearch();
        when(() => api.isAvailable).thenReturn(false);
        final results = repository.searchVideos(query: 'test-loop').toList();
        localResults.complete([]);
        await pumpEventQueue();
        relayResults
          ..add(_event('4'))
          ..addError(Exception('relay unavailable'));
        unawaited(relayResults.close());

        expect((await results).last.map((video) => video.id), [_id('4')]);
      },
    );

    for (final (outcome, isAvailable) in [
      ('fails', true),
      ('is unavailable', false),
    ]) {
      test('relays get the full wait when the API $outcome', () {
        fakeAsync((async) {
          setUpSearch();
          when(() => api.isAvailable).thenReturn(isAvailable);
          final emissions = <List<VideoEvent>>[];
          var done = false;
          repository
              .searchVideos(query: 'test-loop')
              .listen(emissions.add, onDone: () => done = true);
          localResults.complete([]);
          if (isAvailable) {
            apiResults.completeError(const FunnelcakeTimeoutException());
          }
          async
            ..flushMicrotasks()
            ..elapse(const Duration(seconds: 14));
          relayResults.add(_event('4'));
          async.elapse(const Duration(seconds: 14));
          expect(emissions.last.map((video) => video.id), [_id('4')]);
          expect(done, isFalse);

          async.elapse(const Duration(seconds: 1));
          expect(done, isTrue);
        });
      });
    }

    test(
      'cancelling during relay fallback releases the relay subscription',
      () {
        fakeAsync((async) {
          setUpSearch();
          when(() => api.isAvailable).thenReturn(false);
          final subscription = repository
              .searchVideos(query: 'test-loop')
              .listen((_) {});
          async.flushMicrotasks();
          expect(relayResults.hasListener, isTrue);

          unawaited(subscription.cancel());
          async.flushMicrotasks();

          expect(relayResults.hasListener, isFalse);
          expect(async.pendingTimers, isEmpty);
        });
      },
    );

    test(
      'stalled API falls back to relays after 5 seconds',
      () {
        fakeAsync((async) {
          const rejection = ProofVerificationSummary(
            status: 'invalid',
            version: 1,
          );
          setUpSearch();
          repository = VideosRepository(
            nostrClient: nostr,
            funnelcakeApiClient: api,
            localStorage: local,
            visibilityPolicy: testVisibilityPolicy(
              hides: (video) =>
                  video.proofSummary?.verdict == ProofVerdict.rejected,
            ),
          );
          final emissions = <List<VideoEvent>>[];
          final apiSettled = <bool>[];
          var done = false;
          repository
              .searchVideos(
                query: 'test-loop',
                onApiSettled: ({required answered}) => apiSettled.add(answered),
              )
              .listen(emissions.add, onDone: () => done = true);
          localResults.complete([_event('3')]);
          async
            ..flushMicrotasks()
            ..elapse(const Duration(seconds: 4));

          verifyNever(
            () => nostr.searchVideos(any(), limit: any(named: 'limit')),
          );
          expect(done, isFalse);

          async.elapse(const Duration(seconds: 1));
          expect(apiSettled, [false]);
          verify(() => nostr.searchVideos('test-loop', limit: 50)).called(1);
          expect(relayResults.hasListener, isTrue);

          relayResults.add(_event('4'));
          async.flushMicrotasks();
          expect(emissions.last.map((video) => video.id), [
            _id('3'),
            _id('4'),
          ]);

          // Late API response after timeout is ignored, never overwrites
          // relay fallback results, and does not mutate hiddenApiIds.
          apiResults.complete(
            _response([
              _stats('3', proofSummary: rejection),
              _stats('9'),
            ]),
          );
          async.flushMicrotasks();
          expect(emissions.last.map((video) => video.id), [
            _id('3'),
            _id('4'),
          ]);

          // Subsequent relay emission still includes local video '3', proving
          // the late filtered API copy did not enter hiddenApiIds.
          relayResults.add(_event('5'));
          async.flushMicrotasks();
          expect(emissions.last.map((video) => video.id), [
            _id('3'),
            _id('4'),
            _id('5'),
          ]);

          // Relay fallback still gets its full 15s inactivity window.
          async.elapse(const Duration(seconds: 14));
          expect(done, isFalse);
          async.elapse(const Duration(seconds: 1));
          expect(done, isTrue);
          expect(async.pendingTimers, isEmpty);
        });
      },
    );

    test(
      'late API error after 5-second timeout does not interrupt relay fallback',
      () {
        fakeAsync((async) {
          setUpSearch();
          final emissions = <List<VideoEvent>>[];
          final errors = <Object>[];
          var done = false;
          repository
              .searchVideos(query: 'test-loop')
              .listen(
                emissions.add,
                onError: errors.add,
                onDone: () => done = true,
              );
          localResults.complete([]);
          async
            ..flushMicrotasks()
            ..elapse(const Duration(seconds: 5));

          expect(relayResults.hasListener, isTrue);

          // Late API rejection after timeout must be observed and ignored.
          apiResults.completeError(StateError('late API error'));
          relayResults.add(_event('4'));
          unawaited(relayResults.close());
          async.flushMicrotasks();

          expect(errors, isEmpty);
          expect(emissions.last.map((video) => video.id), [_id('4')]);
          expect(done, isTrue);
          expect(async.pendingTimers, isEmpty);
        });
      },
    );

    test(
      'cancelling while API is in flight clears the API timeout timer',
      () {
        fakeAsync((async) {
          setUpSearch();
          final apiSettled = <bool>[];
          final subscription = repository
              .searchVideos(
                query: 'test-loop',
                onApiSettled: ({required answered}) => apiSettled.add(answered),
              )
              .listen((_) {});
          async.flushMicrotasks();
          expect(async.pendingTimers, hasLength(1));

          unawaited(subscription.cancel());
          async.flushMicrotasks();
          expect(async.pendingTimers, isEmpty);

          async.elapse(const Duration(seconds: 10));
          expect(apiSettled, isEmpty);
          verifyNever(
            () => nostr.searchVideos(any(), limit: any(named: 'limit')),
          );
        });
      },
    );

    test(
      'onApiSettled reports answered: true when the API answers',
      () async {
        setUpSearch();
        final apiSettled = <bool>[];
        final done = Completer<void>();
        repository
            .searchVideos(
              query: 'test-loop',
              onApiSettled: ({required answered}) => apiSettled.add(answered),
            )
            .listen((_) {}, onDone: done.complete);
        localResults.complete([]);
        apiResults.complete(_response([_stats('1')]));
        await done.future;

        expect(apiSettled, [true]);
      },
    );

    test(
      'cancelling while API is in flight never starts relay fallback',
      () async {
        setUpSearch();
        final emissions = <List<VideoEvent>>[];
        final subscription = repository
            .searchVideos(query: 'test-loop')
            .listen(emissions.add);
        await pumpEventQueue();
        var cancelled = false;
        unawaited(subscription.cancel().then((_) => cancelled = true));
        await pumpEventQueue();
        expect(cancelled, isTrue);
        localResults.completeError(StateError('cache unavailable'));
        apiResults.completeError(Exception('API unavailable'));
        await pumpEventQueue();
        expect(emissions, isEmpty);
        verifyNever(
          () => nostr.searchVideos(any(), limit: any(named: 'limit')),
        );
      },
    );
  });
}

String _id(String digit) => digit * 64;

Event _event(String digit) => Event.fromJson({
  'id': _id(digit),
  'pubkey': _id('a'),
  'created_at': 1704067200,
  'kind': EventKind.videoVertical,
  'content': 'test-loop',
  'tags': [
    ['d', digit],
    ['url', 'https://example.com/$digit.mp4'],
  ],
  'sig': '',
});

VideoStats _stats(
  String digit, {
  ProofVerificationSummary? proofSummary,
}) => VideoStats(
  id: _id(digit),
  pubkey: _id('a'),
  dTag: digit,
  kind: EventKind.videoVertical,
  createdAt: DateTime.utc(2024),
  title: 'API test-loop',
  thumbnail: 'https://example.com/thumb.jpg',
  videoUrl: 'https://example.com/$digit.mp4',
  reactions: 0,
  comments: 0,
  reposts: 0,
  engagementScore: 0,
  proofSummary: proofSummary,
);

VideoSearchResponse _response(List<VideoStats> videos) => VideoSearchResponse(
  videos: videos,
  totalCount: videos.length,
);
