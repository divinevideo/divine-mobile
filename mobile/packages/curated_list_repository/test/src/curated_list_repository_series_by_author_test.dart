// ABOUTME: Tests reading every public series a creator has published, for
// ABOUTME: the series shelf on their profile.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event;
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

void main() {
  group('CuratedListRepository.fetchPublicSeriesBy', () {
    final author = 'a' * 64;
    final someoneElse = 'd' * 64;

    late _MockNostrClient nostrClient;

    Event listEvent(
      String dTag, {
      bool series = true,
      List<String>? episodes,
      String? pubkey,
      int createdAt = 1778120000,
    }) {
      final owner = pubkey ?? author;
      return Event(
        owner,
        30005,
        [
          ['d', dTag],
          ['title', 'Title of $dTag'],
          if (series) ['series', 'true'],
          for (final episode
              in episodes ?? ['34236:$owner:$dTag-1', '34236:$owner:$dTag-2'])
            ['a', episode],
        ],
        '',
        createdAt: createdAt,
      );
    }

    void answerRelays(List<Event> events, {int answeredRelays = 1}) {
      when(
        () => nostrClient.readEvents(
          any(),
          useCache: false,
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: events,
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: answeredRelays,
        ),
      );
    }

    CuratedListRepository createRepository({
      BlockedCuratedListFilter? blockFilter,
    }) => CuratedListRepository(
      nostrClient: nostrClient,
      funnelcakeApiClient: _MockFunnelcakeApiClient(),
      blockFilter: blockFilter,
    );

    setUp(() {
      registerFallbackValue(Duration.zero);
      nostrClient = _MockNostrClient();
    });

    test('asks the relays for the lists the creator published', () async {
      answerRelays(const []);

      await createRepository().fetchPublicSeriesBy(author);

      final [List<Filter> filters] = verify(
        () => nostrClient.readEvents(
          captureAny(),
          useCache: false,
          timeout: any(named: 'timeout'),
        ),
      ).captured.cast<List<Filter>>();
      final filter = filters.single;
      expect(filter.kinds, equals([30005]));
      expect(filter.authors, equals([author]));
    });

    test('returns the series, the most recently changed first', () async {
      answerRelays([
        listEvent('older', createdAt: 1778000000),
        listEvent('newer', createdAt: 1778200000),
      ]);

      final series = await createRepository().fetchPublicSeriesBy(author);

      expect(series.map((list) => list.id), equals(['newer', 'older']));
      expect(
        series.first.seriesEpisodes,
        equals(['34236:$author:newer-1', '34236:$author:newer-2']),
      );
    });

    for (final relayOrder in [
      ['first', 'second'],
      ['second', 'first'],
    ]) {
      test('orders series changed at the same second by id, from relays '
          'that sent ${relayOrder.join(' then ')}', () async {
        answerRelays([for (final dTag in relayOrder) listEvent(dTag)]);

        final series = await createRepository().fetchPublicSeriesBy(author);

        expect(series.map((list) => list.id), equals(['first', 'second']));
      });
    }

    test('leaves out lists that are not series', () async {
      answerRelays([
        listEvent('story'),
        listEvent('favourites', series: false),
      ]);

      final series = await createRepository().fetchPublicSeriesBy(author);

      expect(series.map((list) => list.id), equals(['story']));
    });

    test('leaves out a series with no episodes yet', () async {
      answerRelays([
        listEvent('story'),
        listEvent('empty', episodes: const []),
        // Names only another creator's video, which is never an episode.
        listEvent('borrowed', episodes: ['34236:$someoneElse:clip']),
      ]);

      final series = await createRepository().fetchPublicSeriesBy(author);

      expect(series.map((list) => list.id), equals(['story']));
    });

    test('reads a series from its newest revision', () async {
      answerRelays([
        listEvent('story', createdAt: 1778200000, series: false),
        listEvent('story', createdAt: 1778000000),
      ]);

      final series = await createRepository().fetchPublicSeriesBy(author);

      expect(series, isEmpty);
    });

    test("leaves out another author's lists a relay returned", () async {
      answerRelays([
        listEvent('story'),
        listEvent('theirs', pubkey: someoneElse),
      ]);

      final series = await createRepository().fetchPublicSeriesBy(author);

      expect(series.map((list) => list.pubkey), equals([author]));
    });

    test('is empty when the creator is blocked', () async {
      answerRelays([listEvent('story')]);

      final series = await createRepository(
        blockFilter: (pubkey) => pubkey == author,
      ).fetchPublicSeriesBy(author);

      expect(series, isEmpty);
    });

    test('is empty when a relay answered with no lists', () async {
      answerRelays(const []);

      final series = await createRepository().fetchPublicSeriesBy(author);

      expect(series, isEmpty);
    });

    test('throws when no relay answered', () async {
      answerRelays(const [], answeredRelays: 0);

      await expectLater(
        createRepository().fetchPublicSeriesBy(author),
        throwsA(isA<PublicCuratedListReadUnavailableException>()),
      );
    });
  });
}
