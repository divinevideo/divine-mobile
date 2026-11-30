// ABOUTME: Tests reading the public lists that hold a video: the names a list
// ABOUTME: can hold it by, and the second read that drops stale revisions.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event;
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

void main() {
  group('CuratedListRepository.fetchPublicListsHolding', () {
    final creator = 'a' * 64;
    final curator = 'd' * 64;
    final otherCurator = 'e' * 64;
    final address = '34236:$creator:clip';
    final eventId = 'f' * 64;
    final video = CuratedListVideo(eventId: eventId, address: address);

    late _MockNostrClient nostrClient;

    Event listEvent({
      required String pubkey,
      String dTag = 'faves',
      String title = 'Faves',
      List<List<String>>? items,
      int createdAt = 1778120000,
    }) => Event(
      pubkey,
      30005,
      [
        ['d', dTag],
        ['title', title],
        ...?items,
      ],
      '',
      createdAt: createdAt,
    );

    /// Answers the read by the video's names with [found], and the read of
    /// the lists' own coordinates with [current].
    void answerRelays({
      required List<Event> found,
      List<Event> current = const [],
    }) {
      when(
        () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
      ).thenAnswer((invocation) async {
        final filters = invocation.positionalArguments.first as List<Filter>;
        return filters.any((filter) => filter.authors != null)
            ? current
            : found;
      });
    }

    List<List<Filter>> capturedReads() => verify(
      () =>
          nostrClient.queryEvents(captureAny(), timeout: any(named: 'timeout')),
    ).captured.cast<List<Filter>>();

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

    test('asks for lists naming the video by coordinate or event id', () async {
      final horizontal = CuratedListVideo(
        eventId: eventId,
        address: '34235:$creator:clip',
      );
      answerRelays(found: const []);

      await createRepository().fetchPublicListsHolding(horizontal);

      final [filters] = capturedReads();
      expect(filters, hasLength(2));
      expect(filters.map((filter) => filter.kinds), everyElement([30005]));
      expect(
        filters.first.a,
        equals(['34235:$creator:clip', '34236:$creator:clip']),
      );
      expect(filters.last.e, equals([eventId]));
    });

    test('asks only by event id for a video with no coordinate', () async {
      answerRelays(found: const []);

      await createRepository().fetchPublicListsHolding(
        CuratedListVideo(eventId: eventId),
      );

      final [filters] = capturedReads();
      expect(filters.single.e, equals([eventId]));
      expect(filters.single.a, isNull);
    });

    test('returns a list that holds the video by its coordinate', () async {
      final list = listEvent(
        pubkey: curator,
        items: [
          ['a', address],
        ],
      );
      answerRelays(found: [list], current: [list]);

      final lists = (await createRepository().fetchPublicListsHolding(
        video,
      )).lists;

      expect(lists.map((list) => list.name), equals(['Faves']));
      expect(lists.single.pubkey, equals(curator));
    });

    test('returns a list that holds an older version by event id', () async {
      final list = listEvent(
        pubkey: curator,
        items: [
          ['e', eventId],
        ],
      );
      answerRelays(found: [list], current: [list]);

      final lists = (await createRepository().fetchPublicListsHolding(
        video,
      )).lists;

      expect(lists, hasLength(1));
    });

    test('reads every list found again by its own coordinate', () async {
      answerRelays(
        found: [
          listEvent(
            pubkey: curator,
            items: [
              ['a', address],
            ],
          ),
        ],
      );

      await createRepository().fetchPublicListsHolding(video);

      final [_, revisions] = capturedReads();
      expect(revisions.single.authors, equals([curator]));
      expect(revisions.single.d, equals(['faves']));
    });

    test(
      'drops a list whose newest revision no longer holds the video',
      () async {
        final stale = listEvent(
          pubkey: curator,
          items: [
            ['a', address],
            ['a', '34236:$creator:other'],
          ],
        );
        final newest = listEvent(
          pubkey: curator,
          items: [
            ['a', '34236:$creator:other'],
          ],
          createdAt: 1778120060,
        );
        answerRelays(found: [stale], current: [newest]);

        final lists = (await createRepository().fetchPublicListsHolding(
          video,
        )).lists;

        expect(lists, isEmpty);
      },
    );

    test(
      'keeps what the first read found when the second read fails',
      () async {
        final list = listEvent(
          pubkey: curator,
          items: [
            ['a', address],
          ],
        );
        when(
          () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
        ).thenAnswer((invocation) async {
          final filters = invocation.positionalArguments.first as List<Filter>;
          if (filters.any((filter) => filter.authors != null)) {
            throw Exception('relay closed');
          }
          return [list];
        });

        final lists = (await createRepository().fetchPublicListsHolding(
          video,
        )).lists;

        expect(lists, hasLength(1));
      },
    );

    test('ignores other lists the coordinate read matches', () async {
      final mine = listEvent(
        pubkey: curator,
        items: [
          ['a', address],
        ],
      );
      final unrelated = listEvent(
        pubkey: curator,
        dTag: 'other',
        title: 'Other',
        items: [
          ['e', eventId],
        ],
      );
      answerRelays(found: [mine], current: [mine, unrelated]);

      final lists = (await createRepository().fetchPublicListsHolding(
        video,
      )).lists;

      expect(lists.map((list) => list.name), equals(['Faves']));
    });

    test('leaves out lists by blocked authors', () async {
      final blocked = listEvent(
        pubkey: otherCurator,
        dTag: 'blocked',
        title: 'Blocked',
        items: [
          ['a', address],
        ],
      );
      final allowed = listEvent(
        pubkey: curator,
        items: [
          ['a', address],
        ],
      );
      answerRelays(found: [blocked, allowed], current: [blocked, allowed]);

      final result = await createRepository(
        blockFilter: (pubkey) => pubkey == otherCurator,
      ).fetchPublicListsHolding(video);
      final lists = result.lists;

      expect(lists.map((list) => list.name), equals(['Faves']));
    });

    test('puts the most recently updated list first', () async {
      final older = listEvent(
        pubkey: curator,
        title: 'Older',
        items: [
          ['a', address],
        ],
      );
      final newer = listEvent(
        pubkey: otherCurator,
        title: 'Newer',
        items: [
          ['a', address],
        ],
        createdAt: 1778120060,
      );
      answerRelays(found: [older, newer], current: [older, newer]);

      final lists = (await createRepository().fetchPublicListsHolding(
        video,
      )).lists;

      expect(lists.map((list) => list.name), equals(['Newer', 'Older']));
    });

    test('does not read again when no list holds the video', () async {
      answerRelays(found: const []);

      final lists = (await createRepository().fetchPublicListsHolding(
        video,
      )).lists;

      expect(lists, isEmpty);
      expect(capturedReads(), hasLength(1));
    });

    test(
      'returns no lists, not complete, when the relays cannot be read',
      () async {
        when(
          () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
        ).thenThrow(Exception('offline'));

        final result = await createRepository().fetchPublicListsHolding(video);

        expect(result.lists, isEmpty);
        expect(result.isComplete, isFalse);
      },
    );

    test('does not ask by an event id that is not hex', () async {
      answerRelays(found: const []);

      await createRepository().fetchPublicListsHolding(
        CuratedListVideo(eventId: 'clip', address: address),
      );

      final [filters] = capturedReads();
      expect(filters.single.a, isNotNull);
      expect(filters.single.e, isNull);
    });

    test(
      'asks nothing for a video with neither coordinate nor event id',
      () async {
        answerRelays(found: const []);

        final result = await createRepository().fetchPublicListsHolding(
          const CuratedListVideo(eventId: 'clip'),
        );

        expect(result.lists, isEmpty);
        expect(result.isComplete, isTrue);
        verifyNever(
          () => nostrClient.queryEvents(any(), timeout: any(named: 'timeout')),
        );
      },
    );

    group('isComplete', () {
      List<Event> listsNaming(List<String> item, int count) => [
        for (var i = 0; i < count; i++)
          listEvent(
            pubkey: curator,
            dTag: 'list-$i',
            items: [item],
            createdAt: 1778120000 + i,
          ),
      ];

      test('is true when fewer lists came back than were asked for', () async {
        final found = listsNaming(['a', address], kListsHoldingVideoLimit - 1);
        answerRelays(found: found, current: found);

        final result = await createRepository().fetchPublicListsHolding(video);

        expect(result.lists, hasLength(kListsHoldingVideoLimit - 1));
        expect(result.isComplete, isTrue);
      });

      test('is false when as many lists name the coordinate as were asked '
          'for', () async {
        final found = listsNaming(['a', address], kListsHoldingVideoLimit);
        answerRelays(found: found, current: found);

        final result = await createRepository().fetchPublicListsHolding(video);

        expect(result.lists, hasLength(kListsHoldingVideoLimit));
        expect(result.isComplete, isFalse);
      });

      test('is false when as many lists name the event id as were asked '
          'for', () async {
        final found = listsNaming(['e', eventId], kListsHoldingVideoLimit);
        answerRelays(found: found, current: found);

        final result = await createRepository().fetchPublicListsHolding(video);

        expect(result.isComplete, isFalse);
      });

      test(
        'is false when the lists that reached the limit all drop out',
        () async {
          answerRelays(
            found: listsNaming(['a', address], kListsHoldingVideoLimit),
          );

          final result = await createRepository(
            blockFilter: (pubkey) => pubkey == curator,
          ).fetchPublicListsHolding(video);

          expect(result.lists, isEmpty);
          expect(result.isComplete, isFalse);
        },
      );
    });
  });
}
