// ABOUTME: Tests discovering every creator's public series for Explore's
// ABOUTME: Series tab, and keeping series out of the Lists tab.

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event;
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

void main() {
  final creator = 'a' * 64;
  final guest = 'd' * 64;
  final blocked = 'e' * 64;
  final updatedAt = DateTime.fromMillisecondsSinceEpoch(
    1778120000 * 1000,
    isUtc: true,
  );

  late _MockNostrClient nostrClient;
  late _MockFunnelcakeApiClient funnelcakeApiClient;

  CuratedListRepository createRepository() => CuratedListRepository(
    nostrClient: nostrClient,
    funnelcakeApiClient: funnelcakeApiClient,
    blockFilter: (pubkey) => pubkey == blocked,
  );

  PublicListCard seriesCard(
    String dTag, {
    String? pubkey,
    bool? isSeries = true,
    int itemCount = 3,
    int kind = 30005,
    String title = 'Meet the neighbors',
    String description = 'One neighbor a day',
    List<PublicListPreview>? previews,
  }) {
    final owner = pubkey ?? creator;
    return PublicListCard(
      kind: kind,
      pubkey: owner,
      dTag: dTag,
      title: title,
      description: description,
      itemCount: itemCount,
      isSeries: isSeries,
      updatedAt: updatedAt,
      previews:
          previews ??
          [
            PublicListPreview(
              id: '$dTag-1',
              pubkey: owner,
              title: 'Moving day',
              thumbnail: 'https://cdn.example/$dTag-1.jpg',
            ),
            PublicListPreview(id: '$dTag-2', pubkey: owner),
          ],
    );
  }

  Event listEvent(
    String dTag, {
    bool series = true,
    bool isPublic = true,
    List<String>? items,
    int createdAt = 1778120000,
  }) => Event(
    creator,
    30005,
    [
      ['d', dTag],
      ['title', 'Meet the neighbors'],
      if (series) ['series', 'true'],
      if (isPublic)
        for (final item
            in items ??
                [
                  '34236:$creator:$dTag-1',
                  '34236:$guest:guest',
                  '34236:$creator:$dTag-2',
                ])
          ['a', item],
    ],
    '',
    createdAt: createdAt,
  );

  void answerIndex(List<PublicListCard> cards, {String? nextCursor}) {
    when(
      () => funnelcakeApiClient.discoverLists(
        kind: any(named: 'kind'),
        limit: any(named: 'limit'),
        cursor: any(named: 'cursor'),
        series: any(named: 'series'),
      ),
    ).thenAnswer(
      (_) async => ListSearchResponse(cards: cards, nextCursor: nextCursor),
    );
  }

  void answerRelays(List<Event> events) {
    when(
      () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
    ).thenAnswer((_) async => events);
  }

  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(PublicListKind.videos);
    registerFallbackValue(PublicListSeriesFilter.only);
    registerFallbackValue(PublicListSort.popular);
    registerFallbackValue(Duration.zero);
  });

  setUp(() {
    nostrClient = _MockNostrClient();
    funnelcakeApiClient = _MockFunnelcakeApiClient();
    when(() => funnelcakeApiClient.isAvailable).thenReturn(true);
  });

  group('CuratedListRepository.discoverSeries', () {
    test('asks the index for one page of series only', () async {
      answerIndex(const []);

      await createRepository()
          .discoverSeries(cursor: 'o:20', limit: 10)
          .toList();

      verify(
        () => funnelcakeApiClient.discoverLists(
          kind: PublicListKind.videos,
          limit: 10,
          cursor: 'o:20',
          series: PublicListSeriesFilter.only,
        ),
      ).called(1);
    });

    test('asks the index for the most popular series', () async {
      when(
        () => funnelcakeApiClient.discoverLists(
          kind: any(named: 'kind'),
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          series: any(named: 'series'),
          sort: any(named: 'sort'),
        ),
      ).thenAnswer((_) async => const ListSearchResponse(cards: []));

      await createRepository()
          .discoverSeries(
            cursor: 'o:20',
            order: SeriesDiscoveryOrder.popular,
          )
          .toList();

      verify(
        () => funnelcakeApiClient.discoverLists(
          kind: PublicListKind.videos,
          limit: kSeriesDiscoveryPageSize,
          cursor: 'o:20',
          series: PublicListSeriesFilter.only,
          sort: PublicListSort.popular,
        ),
      ).called(1);
    });

    test('emits the empty page once, without asking the relays', () async {
      answerIndex(const [], nextCursor: 'o:20');

      final pages = await createRepository().discoverSeries().toList();

      expect(pages, [
        const SeriesDiscoveryPage(series: [], nextCursor: 'o:20'),
      ]);
      expect(pages.single.hasMore, isTrue);
      verifyNever(
        () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
      );
    });

    test(
      "shows the index's series first, with their creator's previews",
      () async {
        answerIndex([
          seriesCard(
            'neighbors',
            previews: [
              PublicListPreview(
                id: 'ep1',
                pubkey: creator.toUpperCase(),
                title: 'Moving day',
                thumbnail: 'https://cdn.example/ep1.jpg',
              ),
              PublicListPreview(id: 'guest', pubkey: guest, title: 'Guest'),
              PublicListPreview(id: 'ep2', pubkey: creator),
            ],
          ),
        ]);
        when(
          () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
        ).thenAnswer((_) => Completer<List<Event>>().future);

        final page = await createRepository().discoverSeries().first;

        final series = page.series.single;
        expect(series.isComplete, isFalse);
        expect(series.list.id, 'neighbors');
        expect(series.list.pubkey, creator);
        expect(series.list.name, 'Meet the neighbors');
        expect(series.list.description, 'One neighbor a day');
        expect(series.episodeCount, 3);
        expect(series.episodes, const [
          DiscoveredSeriesEpisode(
            number: 1,
            videoId: 'ep1',
            title: 'Moving day',
            thumbnailUrl: 'https://cdn.example/ep1.jpg',
          ),
          DiscoveredSeriesEpisode(number: 2, videoId: 'ep2'),
        ]);
        expect(series.listPositionOf(series.episodes.first), isNull);
        expect(page.hasMore, isFalse);
      },
    );

    test('names a series without a title or description', () async {
      answerIndex([seriesCard('untitled', title: '', description: '')]);
      answerRelays(const []);

      final page = await createRepository().discoverSeries().first;

      expect(
        page.series.single.list.name,
        CuratedListConverter.untitledListName,
      );
      expect(page.series.single.list.description, isNull);
    });

    test('leaves out cards that are not known to be series', () async {
      answerIndex([
        seriesCard('unknown', isSeries: null),
        seriesCard('plain', isSeries: false),
        seriesCard('empty', itemCount: 0),
        seriesCard('people', kind: 30000),
        seriesCard('blocked', pubkey: blocked),
        seriesCard('kept'),
        seriesCard('kept'),
      ]);
      answerRelays(const []);

      final page = await createRepository().discoverSeries().first;

      expect(page.series.map((series) => series.list.id), ['kept']);
    });

    test(
      'completes each series from its event, then drops stale ones',
      () async {
        answerIndex([
          seriesCard('complete'),
          seriesCard('not-returned'),
          seriesCard('no-longer-series'),
          seriesCard('private'),
          seriesCard('guests-only'),
          seriesCard('older-revision'),
        ]);
        answerRelays([
          listEvent('complete'),
          listEvent('no-longer-series', series: false),
          listEvent('private', isPublic: false),
          listEvent('guests-only', items: ['34236:$guest:guest']),
          listEvent('older-revision', createdAt: 1),
        ]);

        final pages = await createRepository().discoverSeries().toList();

        expect(pages, hasLength(2));
        final completed = pages.last.series;
        expect(completed.map((series) => series.list.id), [
          'complete',
          'not-returned',
          'older-revision',
        ]);
        final complete = completed.first;
        expect(complete.isComplete, isTrue);
        expect(complete.episodeCount, 2);
        expect(complete.listPositionOf(complete.episodes[0]), 0);
        expect(complete.listPositionOf(complete.episodes[1]), 2);
        expect(
          complete.listPositionOf(
            const DiscoveredSeriesEpisode(number: 3, videoId: 'gone'),
          ),
          isNull,
        );
        expect(completed.last.isComplete, isFalse);
      },
    );

    test('keeps the summaries when the relay read fails', () async {
      answerIndex([seriesCard('neighbors')]);
      when(
        () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
      ).thenThrow(Exception('offline'));

      final pages = await createRepository().discoverSeries().toList();

      expect(pages.last.series.single.isComplete, isFalse);
    });

    test('throws when the index is not configured', () {
      when(() => funnelcakeApiClient.isAvailable).thenReturn(false);

      expect(
        createRepository().discoverSeries().toList(),
        throwsA(isA<PublicCuratedListReadUnavailableException>()),
      );
    });

    test('passes on a failed index read', () {
      when(
        () => funnelcakeApiClient.discoverLists(
          kind: any(named: 'kind'),
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
          series: any(named: 'series'),
        ),
      ).thenThrow(const FunnelcakeException('down'));

      expect(
        createRepository().discoverSeries().toList(),
        throwsA(isA<FunnelcakeException>()),
      );
    });
  });

  group('CuratedListRepository.discoverLists with excludeSeries', () {
    test(
      'asks the index to leave series out and drops any it returns',
      () async {
        answerIndex([
          seriesCard('series'),
          seriesCard('plain', isSeries: false),
          seriesCard('unknown', isSeries: null),
          seriesCard('series-on-relays', isSeries: null),
        ]);
        answerRelays([listEvent('series-on-relays')]);

        final pages = await createRepository()
            .discoverLists(limit: 50, excludeSeries: true)
            .take(2)
            .toList();

        expect(pages.first.lists.map((result) => result.list.id), [
          'plain',
          'unknown',
          'series-on-relays',
        ]);
        expect(pages.last.lists.map((result) => result.list.id), [
          'plain',
          'unknown',
        ]);
        verify(
          () => funnelcakeApiClient.discoverLists(
            kind: PublicListKind.videos,
            limit: 50,
            series: PublicListSeriesFilter.exclude,
          ),
        ).called(1);
      },
    );

    test('drops series from the relay fallback', () async {
      when(() => funnelcakeApiClient.isAvailable).thenReturn(false);
      when(
        () => nostrClient.readEvents(
          any(),
          useCache: false,
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [
            listEvent('series'),
            listEvent('plain', series: false, createdAt: 1778120001),
          ],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );

      final first = await createRepository()
          .discoverLists(limit: 50, excludeSeries: true)
          .first;

      expect(first.lists.map((result) => result.list.id), ['plain']);
    });
  });

  group(DiscoveredSeries, () {
    final list = CuratedList(
      id: 'neighbors',
      name: 'Meet the neighbors',
      pubkey: creator,
      videoEventIds: ['34236:$creator:one'],
      createdAt: updatedAt,
      updatedAt: updatedAt,
    );

    test('is equal to a series with the same list and episodes', () {
      DiscoveredSeries summary() => DiscoveredSeries(
        list: list,
        episodeCount: 1,
        episodes: const [DiscoveredSeriesEpisode(number: 1, videoId: 'x')],
      );

      expect(summary(), equals(summary()));
      expect(summary().completedWith(list), isNot(equals(summary())));
    });

    test('has no list position for an episode before it', () {
      final series = DiscoveredSeries(
        list: list,
        episodeCount: 1,
        episodes: const [],
      ).completedWith(list);

      expect(
        series.listPositionOf(
          const DiscoveredSeriesEpisode(number: 0, videoId: 'x'),
        ),
        isNull,
      );
    });
  });
}
