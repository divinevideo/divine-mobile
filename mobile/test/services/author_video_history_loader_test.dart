// ABOUTME: Tests the relay query that loads one author's older videos.
// ABOUTME: Covers what it asks for and when it calls a page finished.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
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
    Future<({List<Event> events, bool noRelays, bool timedOut})> relayRead() =>
        nostrClient.queryEventsDetailed(
          captureAny(),
          useCache: false,
          requireAllRelaysSettled: true,
          acceptRelayClosedWhenOthersAnswered: true,
          timeout: const Duration(seconds: 60),
          silentRelayTimeout: const Duration(seconds: 5),
        );

    void stubPage({
      List<Event> events = const [],
      bool timedOut = false,
      bool noRelays = false,
    }) => when(relayRead).thenAnswer(
      (_) async => (events: events, timedOut: timedOut, noRelays: noRelays),
    );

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
      test("asks for the author's videos, reposts and deletions "
          'up to the cursor', () async {
        stubPage();

        await loader.load(
          syntheticTestPubkey,
          until: 2000,
          onEvent: received.add,
        );

        final filters = verify(relayRead).captured.single as List<Filter>;
        expect(filters.map((filter) => filter.kinds), [
          NIP71VideoKinds.getAllVideoKinds(),
          [EventKind.genericRepost],
          [EventKind.eventDeletion],
        ]);
        expect(filters.map((filter) => filter.limit), [50, 10, 50]);
        for (final filter in filters) {
          expect(filter.authors, [syntheticTestPubkey]);
          expect(filter.until, 2000);
        }
      });

      test('hands over every event of a page the relays finished', () async {
        final event = video();
        stubPage(events: [event]);

        final finished = await loader.load(
          syntheticTestPubkey,
          onEvent: received.add,
        );

        expect(finished, isTrue);
        expect(received, [event]);
      });

      test('hands over what arrived when a relay stays silent, '
          'without calling the page finished', () async {
        final event = video();
        stubPage(events: [event], timedOut: true);

        final finished = await loader.load(
          syntheticTestPubkey,
          onEvent: received.add,
        );

        expect(finished, isFalse);
        expect(received, [event]);
      });

      test(
        'does not call a page finished that no relay was asked for',
        () async {
          stubPage(noRelays: true);

          final finished = await loader.load(
            syntheticTestPubkey,
            onEvent: received.add,
          );

          expect(finished, isFalse);
        },
      );

      test('passes on a relay error', () async {
        final error = Exception('relay refused');
        when(relayRead).thenThrow(error);

        await expectLater(
          loader.load(syntheticTestPubkey, onEvent: received.add),
          throwsA(same(error)),
        );
      });

      test('asks nothing while the client is not ready', () async {
        when(() => nostrClient.isInitialized).thenReturn(false);

        final finished = await loader.load(
          syntheticTestPubkey,
          onEvent: received.add,
        );

        expect(finished, isFalse);
        verifyNever(relayRead);
      });
    });
  });
}
