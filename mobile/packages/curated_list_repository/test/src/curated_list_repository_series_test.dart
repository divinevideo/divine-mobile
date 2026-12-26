// ABOUTME: Tests reading one series by its address: the relay read, the
// ABOUTME: one-minute cache, and the fresh read before an episode is denied.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cache_sync/cache_sync.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event, NIP44V2;
import 'package:test/test.dart';

import '../../../cache_sync/test/fake_cache_dao.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

/// Holds every write until [releaseWrites] completes, as a slow disk would.
class _HeldWritesCacheDao extends FakeCacheDao {
  _HeldWritesCacheDao({super.now});

  final writeStarted = Completer<void>();
  final releaseWrites = Completer<void>();

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {
    if (!writeStarted.isCompleted) writeStarted.complete();
    await releaseWrites.future;
    await super.write(key: key, payload: payload, ttl: ttl);
  }
}

void main() {
  group('CuratedListRepository.fetchSeriesContaining', () {
    final author = 'a' * 64;
    final someoneElse = 'd' * 64;
    final seriesCoordinate = '30005:$author:our-story';
    final episode1 = '34236:$author:episode-1';
    final episode2 = '34236:$author:episode-2';
    final episode3 = '34236:$author:episode-3';

    late _MockNostrClient nostrClient;
    late DateTime now;

    Event seriesEvent({
      List<String>? episodes,
      bool marked = true,
      String? pubkey,
      String dTag = 'our-story',
      int createdAt = 1778120000,
    }) => Event(
      pubkey ?? author,
      30005,
      [
        ['d', dTag],
        ['title', 'Our Story'],
        if (marked) ['series', 'true'],
        for (final episode in episodes ?? [episode1, episode2]) ['a', episode],
      ],
      '',
      createdAt: createdAt,
    );

    /// Answers relay reads with [answers] in turn, repeating the last one,
    /// and returns how many reads there have been.
    int Function() answerRelays(List<List<Event>> answers) {
      var reads = 0;
      when(
        () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
      ).thenAnswer(
        (_) async => answers[math.min(reads++, answers.length - 1)],
      );
      return () => reads;
    }

    CuratedListRepository createRepository() => CuratedListRepository(
      nostrClient: nostrClient,
      funnelcakeApiClient: _MockFunnelcakeApiClient(),
    );

    Future<CuratedList?> fetch(
      CuratedListRepository repository,
      String episode, {
      String? series,
    }) => repository.fetchSeriesContaining(
      seriesCoordinate: series ?? seriesCoordinate,
      episodeCoordinate: episode,
    );

    setUp(() async {
      registerFallbackValue(Duration.zero);
      nostrClient = _MockNostrClient();
      now = DateTime.utc(2026, 11, 26, 12);
      await CacheSync.init(dao: FakeCacheDao(now: () => now));
    });

    test('returns the series that holds the episode', () async {
      answerRelays([
        [seriesEvent()],
      ]);

      final series = await fetch(createRepository(), episode2);

      expect(series?.name, equals('Our Story'));
      expect(series?.seriesEpisodes, equals([episode1, episode2]));
    });

    test('asks the relays for that one list', () async {
      answerRelays([
        [seriesEvent()],
      ]);

      await fetch(createRepository(), episode1);

      final [List<Filter> filters] = verify(
        () => nostrClient.queryEvents(
          captureAny(),
          timeout: any(named: 'timeout'),
        ),
      ).captured.cast<List<Filter>>();
      final filter = filters.single;
      expect(filter.kinds, equals([30005]));
      expect(filter.authors, equals([author]));
      expect(filter.d, equals(['our-story']));
    });

    test('reads the series once for the episodes of a feed', () async {
      final reads = answerRelays([
        [seriesEvent()],
      ]);
      final repository = createRepository();

      final together = await Future.wait([
        fetch(repository, episode1),
        fetch(repository, episode2),
      ]);
      final later = await fetch(repository, episode1);

      expect(together, everyElement(isNotNull));
      expect(later, isNotNull);
      expect(reads(), equals(1));
    });

    test('keeps the series in the cache, not in the repository', () async {
      final reads = answerRelays([
        [seriesEvent()],
      ]);

      await fetch(createRepository(), episode1);
      final series = await fetch(createRepository(), episode2);

      expect(series, isNotNull);
      expect(reads(), equals(1));
    });

    test(
      'reads the series again once its cached copy is a minute old',
      () async {
        final reads = answerRelays([
          [seriesEvent()],
        ]);
        final repository = createRepository();

        await fetch(repository, episode1);
        now = now.add(const Duration(seconds: 59));
        await fetch(repository, episode1);
        expect(reads(), equals(1));

        now = now.add(const Duration(seconds: 2));
        await fetch(repository, episode1);
        expect(reads(), equals(2));
      },
    );

    test(
      'reads the series again before saying an episode is not in it',
      () async {
        final reads = answerRelays([
          [seriesEvent()],
          [
            seriesEvent(
              episodes: [episode1, episode2, episode3],
              createdAt: 1778120100,
            ),
          ],
        ]);
        final repository = createRepository();

        await fetch(repository, episode1);
        final series = await fetch(repository, episode3);
        await fetch(repository, episode3);

        expect(series?.seriesEpisodes, contains(episode3));
        expect(reads(), equals(2));
      },
    );

    test('returns null when a fresh read does not hold the episode', () async {
      answerRelays([
        [seriesEvent()],
      ]);

      expect(await fetch(createRepository(), episode3), isNull);
    });

    for (final marked in [true, false]) {
      test(
        'reads a revision that rules out membership (series: $marked)',
        () async {
          answerRelays([
            [seriesEvent()],
            [
              seriesEvent(
                marked: marked,
                episodes: marked ? [episode1] : [episode1, episode2],
                createdAt: 1778120100,
              ),
            ],
          ]);
          final repository = createRepository();
          expect(await fetch(repository, episode2), isNotNull);
          await repository.forgetSeries(seriesCoordinate);

          final revision = await repository.fetchSeriesRevision(
            seriesCoordinate: seriesCoordinate,
            episodeCoordinate: episode2,
          );

          expect(revision?.isSeries, marked);
          expect(
            revision?.seriesEpisodes,
            marked ? [episode1] : [episode1, episode2],
          );
          expect(await fetch(repository, episode2), isNull);
        },
      );
    }

    test('forgets a cached series its creator no longer marks', () async {
      final reads = answerRelays([
        [seriesEvent()],
        [seriesEvent(marked: false, createdAt: 1778120100)],
      ]);
      final repository = createRepository();

      await fetch(repository, episode1);
      expect(await fetch(repository, episode3), isNull);
      expect(await fetch(repository, episode1), isNull);
      expect(reads(), equals(3));
    });

    test('returns a private revision without caching it', () async {
      final dao = FakeCacheDao(now: () => now);
      await CacheSync.init(dao: dao);
      final sealedItems = base64Encode([
        2,
        ...List<int>.filled(32, 0),
        ...NIP44V2.pad('private items'),
        ...List<int>.filled(32, 0),
      ]);
      answerRelays([
        [
          Event(
            author,
            30005,
            [
              ['d', 'our-story'],
              ['title', 'Our Story'],
              ['series', 'true'],
            ],
            sealedItems,
            createdAt: 1778120000,
          ),
        ],
      ]);

      final revision = await createRepository().fetchSeriesRevision(
        seriesCoordinate: seriesCoordinate,
        episodeCoordinate: episode1,
      );

      expect(revision?.isSeries, isTrue);
      expect(revision?.isPublic, isFalse);
      expect(dao.length, isZero);
    });

    test('returns null for a list not marked as a series', () async {
      final reads = answerRelays([
        [seriesEvent(marked: false)],
      ]);
      final repository = createRepository();

      expect(await fetch(repository, episode1), isNull);
      expect(await fetch(repository, episode1), isNull);
      expect(reads(), equals(2));
    });

    test('takes the newest revision of the series', () async {
      answerRelays([
        [
          seriesEvent(),
          seriesEvent(
            episodes: [episode1, episode2, episode3],
            createdAt: 1778120100,
          ),
        ],
      ]);

      final series = await fetch(createRepository(), episode3);

      expect(series?.seriesEpisodes, hasLength(3));
    });

    test('ignores another list of the creator the relays return', () async {
      answerRelays([
        [seriesEvent(dTag: 'their-other-story')],
      ]);

      expect(await fetch(createRepository(), episode1), isNull);
    });

    test('ignores a list by someone else the relays return', () async {
      final theirEpisode = '34236:$someoneElse:episode-1';
      answerRelays([
        [
          seriesEvent(pubkey: someoneElse, episodes: [theirEpisode]),
        ],
      ]);

      expect(await fetch(createRepository(), theirEpisode), isNull);
    });

    for (final malformed in [
      '30000:$author:our-story',
      '30005:${'A' * 64}:our-story',
      '30005:$author:',
      'our-story',
    ]) {
      test('returns null for the malformed address $malformed', () async {
        final reads = answerRelays([
          [seriesEvent()],
        ]);

        expect(
          await fetch(createRepository(), episode1, series: malformed),
          isNull,
        );
        expect(reads(), equals(0));
      });
    }

    test('returns null when the relays cannot be read, and retries', () async {
      var reads = 0;
      when(
        () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
      ).thenAnswer((_) async {
        if (reads++ == 0) throw TimeoutException('relays');
        return [seriesEvent()];
      });
      final repository = createRepository();

      expect(await fetch(repository, episode1), isNull);
      expect(await fetch(repository, episode1), isNotNull);
    });

    group('after forgetSeries', () {
      test('reads a series again that its cached copy holds', () async {
        final reads = answerRelays([
          [seriesEvent()],
          [
            seriesEvent(
              episodes: [episode1, episode2, episode3],
              createdAt: 1778120100,
            ),
          ],
        ]);
        final repository = createRepository();
        await fetch(repository, episode1);

        await repository.forgetSeries(seriesCoordinate);
        final series = await fetch(repository, episode1);

        expect(series?.seriesEpisodes, equals([episode1, episode2, episode3]));
        expect(reads(), equals(2));
      });

      test('starts a new read instead of joining one in flight', () async {
        final answers = <Completer<List<Event>>>[];
        when(
          () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
        ).thenAnswer((_) {
          final answer = Completer<List<Event>>();
          answers.add(answer);
          return answer.future;
        });
        final repository = createRepository();

        final before = fetch(repository, episode1);
        await pumpEventQueue();
        await repository.forgetSeries(seriesCoordinate);
        final after = fetch(repository, episode3);
        await pumpEventQueue();

        expect(answers, hasLength(2));
        answers[0].complete([seriesEvent()]);
        answers[1].complete([
          seriesEvent(
            episodes: [episode1, episode2, episode3],
            createdAt: 1778120100,
          ),
        ]);
        expect(await before, isNotNull);
        expect(await after, isNotNull);
      });

      test('does not cache what a read in flight returns', () async {
        final firstAnswer = Completer<List<Event>>();
        var reads = 0;
        when(
          () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
        ).thenAnswer((_) async {
          if (reads++ == 0) return firstAnswer.future;
          return [
            seriesEvent(
              episodes: [episode1, episode2, episode3],
              createdAt: 1778120100,
            ),
          ];
        });
        final repository = createRepository();

        final inFlight = fetch(repository, episode1);
        await pumpEventQueue();
        await repository.forgetSeries(seriesCoordinate);
        firstAnswer.complete([seriesEvent()]);
        expect((await inFlight)?.seriesEpisodes, equals([episode1, episode2]));

        final series = await fetch(repository, episode1);

        expect(series?.seriesEpisodes, equals([episode1, episode2, episode3]));
        expect(reads, equals(2));
      });

      test('drops a copy whose write was already under way', () async {
        final dao = _HeldWritesCacheDao(now: () => now);
        await CacheSync.init(dao: dao);
        final reads = answerRelays([
          [seriesEvent()],
          [
            seriesEvent(
              episodes: [episode1, episode2, episode3],
              createdAt: 1778120100,
            ),
          ],
        ]);
        final repository = createRepository();

        final earlier = fetch(repository, episode1);
        await dao.writeStarted.future;
        final forgetting = repository.forgetSeries(seriesCoordinate);
        await pumpEventQueue();
        dao.releaseWrites.complete();
        expect((await earlier)?.seriesEpisodes, equals([episode1, episode2]));
        await forgetting;

        final series = await fetch(repository, episode1);

        expect(series?.seriesEpisodes, equals([episode1, episode2, episode3]));
        expect(reads(), equals(2));
      });

      test('drops a pending write from a disposed repository', () async {
        final dao = _HeldWritesCacheDao(now: () => now);
        await CacheSync.init(dao: dao);
        final reads = answerRelays([
          [seriesEvent()],
          [
            seriesEvent(
              episodes: [episode1, episode2, episode3],
              createdAt: 1778120100,
            ),
          ],
        ]);
        final previous = createRepository();
        final earlier = fetch(previous, episode1);
        await dao.writeStarted.future;
        await previous.dispose();

        final replacement = createRepository();
        final forgetting = replacement.forgetSeries(seriesCoordinate);
        await pumpEventQueue();
        dao.releaseWrites.complete();
        expect((await earlier)?.seriesEpisodes, [episode1, episode2]);
        await forgetting;

        expect(
          (await fetch(replacement, episode1))?.seriesEpisodes,
          [episode1, episode2, episode3],
        );
        expect(reads(), 2);
      });

      test(
        'another repository can invalidate an in-flight relay read',
        () async {
          final firstAnswer = Completer<List<Event>>();
          final firstReadStarted = Completer<void>();
          var reads = 0;
          when(
            () =>
                nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
          ).thenAnswer((_) async {
            if (reads++ == 0) {
              firstReadStarted.complete();
              return firstAnswer.future;
            }
            return [
              seriesEvent(
                episodes: [episode1, episode2, episode3],
                createdAt: 1778120100,
              ),
            ];
          });
          final repository = createRepository();
          final before = fetch(repository, episode1);
          await firstReadStarted.future;

          await createRepository().forgetSeries(seriesCoordinate);
          final after = fetch(repository, episode1);
          await pumpEventQueue();
          firstAnswer.complete([seriesEvent()]);

          expect((await before)?.seriesEpisodes, [episode1, episode2]);
          expect((await after)?.seriesEpisodes, [episode1, episode2, episode3]);
          expect(
            (await fetch(repository, episode1))?.seriesEpisodes,
            [episode1, episode2, episode3],
          );
          expect(reads, 2);
        },
      );

      test('completes when the cache cannot drop the copy', () async {
        await CacheSync.init(dao: ThrowingCacheDao(throwOnDelete: true));

        await expectLater(
          createRepository().forgetSeries(seriesCoordinate),
          completes,
        );
      });
    });

    group('when the cache fails', () {
      test('answers from relays when it cannot read or write', () async {
        await CacheSync.init(
          dao: ThrowingCacheDao(throwOnRead: true, throwOnWrite: true),
        );
        answerRelays([
          [seriesEvent()],
        ]);

        expect(await fetch(createRepository(), episode1), isNotNull);
      });

      test('reads relays when a stale copy cannot be removed', () async {
        final cached = CuratedListConverter.fromEvent(seriesEvent())!;
        await CacheSync.init(
          dao: ThrowingCacheDao(
            readPayload: jsonEncode(cached.toJson()),
            throwOnDelete: true,
          ),
        );
        final reads = answerRelays([
          [
            seriesEvent(episodes: [episode1, episode2, episode3]),
          ],
        ]);

        expect(await fetch(createRepository(), episode3), isNotNull);
        expect(reads(), equals(1));
      });
    });
  });
}
