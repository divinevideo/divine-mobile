// ABOUTME: Tests the relay query that loads one author's older videos.
// ABOUTME: Covers what it asks for and when it calls a page finished.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show QueryEnd, QueryResult, ReadScope;
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/services/author_video_history_loader.dart';

import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

void main() {
  group(AuthorVideoHistoryLoader, () {
    late _MockNostrClient nostrClient;
    late List<Event> received;
    late AuthorVideoHistoryLoader loader;

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Duration.zero);
    });

    setUp(() {
      nostrClient = _MockNostrClient();
      received = [];
      when(() => nostrClient.isInitialized).thenReturn(true);
      loader = AuthorVideoHistoryLoader(nostrClient);
    });

    // Complete only when every relay has to answer, and silent relays are
    // given up on before the page's cap.
    Future<QueryResult> relayRead() => nostrClient.readEvents(
      captureAny(),
      useCache: false,
      requireAllRelaysSettled: true,
      timeout: const Duration(seconds: 60),
      silentRelayTimeout: const Duration(seconds: 5),
    );

    void stubPage({
      List<Event> events = const [],
      QueryEnd endedBy = QueryEnd.complete,
      int answered = 1,
      int unsent = 0,
      int unanswered = 0,
      Map<String, String> refusals = const {},
    }) => when(relayRead).thenAnswer(
      (_) async => QueryResult(
        events: events,
        endedBy: endedBy,
        answeredNetworkRelayCount: answered,
        unsentNetworkRelayCount: unsent,
        unansweredRelayCount: unanswered,
        closedRelayReasons: refusals,
      ),
    );

    Future<bool> load() =>
        loader.load(syntheticTestPubkey, onEvent: received.add);

    Event video() => Event(
      syntheticTestPubkey,
      NIP71VideoKinds.addressableShortVideo,
      const [
        ['d', 'older-vine'],
      ],
      '',
      createdAt: 1000,
    );

    group('load', () {
      test("asks for the author's deletions, then their videos and reposts, "
          'up to the cursor', () async {
        stubPage();

        await loader.load(
          syntheticTestPubkey,
          until: 2000,
          onEvent: received.add,
        );

        final filters = verify(relayRead).captured.single as List<Filter>;
        expect(filters.map((filter) => filter.kinds), [
          [EventKind.eventDeletion],
          NIP71VideoKinds.getAllVideoKinds(),
          [EventKind.genericRepost],
        ]);
        expect(filters.map((filter) => filter.limit), [50, 50, 10]);
        for (final filter in filters) {
          expect(filter.authors, [syntheticTestPubkey]);
          expect(filter.until, 2000);
        }
      });

      test('hands over every event of a page the relays finished', () async {
        final event = video();
        stubPage(events: [event]);

        expect(await load(), isTrue);
        expect(received, [event]);
      });

      test('hands over what arrived when a relay stays silent, '
          'without calling the page finished', () async {
        final event = video();
        stubPage(
          events: [event],
          endedBy: QueryEnd.deadline,
          unanswered: 1,
        );

        expect(await load(), isFalse);
        expect(received, [event]);
      });

      test('does not call a page finished while a relay is unreachable, '
          'since it may hold older videos', () async {
        stubPage(unsent: 1);

        expect(await load(), isFalse);
      });

      test('calls a page finished that a relay refused for good '
          'while another answered', () async {
        stubPage(
          endedBy: QueryEnd.relayClosed,
          refusals: {'wss://paid.example': 'restricted'},
        );

        expect(await load(), isTrue);
      });

      test('does not call a page finished that a relay refused '
          'for now', () async {
        stubPage(
          endedBy: QueryEnd.relayClosed,
          refusals: {'wss://busy.example': 'error'},
        );

        expect(await load(), isFalse);
      });

      test('lets the events start reads of their own after the page was '
          'ended early', () async {
        final page = ReadScope();
        when(relayRead).thenAnswer((_) async {
          page.end();
          return QueryResult(events: [video()], endedBy: QueryEnd.deadline);
        });

        final readsAllowed = <bool>[];
        await page.run(
          () => loader.load(
            syntheticTestPubkey,
            onEvent: (_) =>
                readsAllowed.add(!(ReadScope.current?.isEnded ?? false)),
          ),
        );

        expect(readsAllowed, [true]);
      });

      test('does not call a page finished that no relay answered', () async {
        stubPage(answered: 0);

        expect(await load(), isFalse);
      });

      test('passes on a relay error', () async {
        final error = Exception('relay refused');
        when(relayRead).thenThrow(error);

        await expectLater(load(), throwsA(same(error)));
      });

      test('asks nothing while the client is not ready', () async {
        when(() => nostrClient.isInitialized).thenReturn(false);

        expect(await load(), isFalse);
        verifyNever(relayRead);
      });
    });
  });
}
