// ABOUTME: Tests the relay query that loads one author's older videos.
// ABOUTME: Covers what it asks for, when it ends, and that it stops listening.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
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
    late StreamController<Event> relays;
    late List<Event> received;
    late AuthorVideoHistoryLoader loader;

    setUpAll(() => registerFallbackValue(<Filter>[]));

    setUp(() {
      nostrClient = _MockNostrClient();
      // An async onCancel makes cancel() answer on the fake clock.
      relays = StreamController<Event>(onCancel: () async {});
      received = [];
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(
        () => nostrClient.subscribe(any()),
      ).thenAnswer((_) => relays.stream);
      loader = AuthorVideoHistoryLoader(nostrClient);
    });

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
        unawaited(relays.close());

        await loader.load(
          syntheticTestPubkey,
          until: 2000,
          onEvent: received.add,
        );

        final filters =
            verify(() => nostrClient.subscribe(captureAny())).captured.single
                as List<Filter>;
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

      test('hands over every event and ends when the relays close', () async {
        final event = video();
        relays.add(event);
        unawaited(relays.close());

        final asked = await loader.load(
          syntheticTestPubkey,
          onEvent: received.add,
        );

        expect(asked, isTrue);
        expect(received, [event]);
      });

      test('ends after five seconds when the relays stay open', () {
        fakeAsync((async) {
          bool? asked;
          unawaited(
            loader
                .load(syntheticTestPubkey, onEvent: received.add)
                .then((value) => asked = value),
          );
          async.elapse(const Duration(milliseconds: 4999));
          expect(asked, isNull);
          expect(relays.hasListener, isTrue);

          async.elapse(const Duration(milliseconds: 1));
          expect(asked, isTrue);
          expect(relays.hasListener, isFalse);
        });
      });

      test('passes on a relay error and stops listening', () async {
        final error = Exception('relay refused');
        relays.addError(error);

        await expectLater(
          loader.load(syntheticTestPubkey, onEvent: received.add),
          throwsA(same(error)),
        );

        expect(relays.hasListener, isFalse);
      });

      test('asks nothing while the client is not ready', () async {
        when(() => nostrClient.isInitialized).thenReturn(false);

        final asked = await loader.load(
          syntheticTestPubkey,
          onEvent: received.add,
        );

        expect(asked, isFalse);
        verifyNever(() => nostrClient.subscribe(any()));
      });
    });
  });
}
