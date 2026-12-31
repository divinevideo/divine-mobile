// ABOUTME: Covers d=notify list read/publish, mutation serialization, and
// ABOUTME: that an unreadable list is never used as a base for a publish.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    when(() => defaultRelayUrl).thenReturn('wss://relay.divine.example');
  }
}

const ownerPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const creatorA =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const creatorB =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const creatorC =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

const silentRelay = 'wss://silent.example';

const seriesA = '30005:$creatorA:cooking-at-home';
const seriesB = '30005:$creatorB:road-trip';

Event _notifyEvent(
  List<String> pubkeys, {
  int createdAt = 1710000000,
  List<String> series = const [],
}) => Event(
  ownerPubkey,
  Nip51PeopleListCodec.kind,
  [
    ['d', Nip51PeopleListCodec.notifyDTag],
    ['title', 'Notify'],
    for (final p in pubkeys) ['p', p],
    for (final a in series) ['a', a],
  ],
  '',
  createdAt: createdAt,
);

/// Series coordinates carried on the event handed to `publishEvent`.
List<String> _publishedSeries(Event event) => event.tags
    .where((t) => t.length >= 2 && t[0] == 'a')
    .map((t) => t[1])
    .toList();

/// Shapes a `readCurrentVersion` answer: [events] holds at most the one
/// current version, and a timed-out or relay-less read fails.
CurrentVersionRead _readResult(
  List<Event> events, {
  bool timedOut = false,
  bool noRelays = false,
}) {
  if (timedOut || noRelays) return CurrentVersionFailed(noRelay: noRelays);
  return events.isEmpty
      ? const CurrentVersionAbsent()
      : CurrentVersionFound(events.single);
}

/// Member pubkeys carried on the event handed to `publishEvent`.
List<String> _publishedMembers(Event event) => event.tags
    .where((t) => t.length >= 2 && t[0] == 'p')
    .map((t) => t[1])
    .toList();

void main() {
  setUpAll(() {
    registerFallbackValue(_notifyEvent(const []));
    registerFallbackValue(<Filter>[]);
  });

  group(NotifySubscriptionsUnavailableException, () {
    test('names the owner in full, never truncated', () {
      const exception = NotifySubscriptionsUnavailableException(ownerPubkey);

      expect(exception.ownerPubkey, equals(ownerPubkey));
      expect(exception.toString(), contains(ownerPubkey));
    });
  });

  group(NotifySubscriptionsRepositoryImpl, () {
    late _MockNostrClient client;
    late NotifySubscriptionsRepositoryImpl repository;

    setUp(() {
      client = _MockNostrClient();
      repository = NotifySubscriptionsRepositoryImpl(nostrClient: client);
    });

    tearDown(() async {
      await repository.dispose();
    });

    void stubPublishSuccess() {
      when(() => client.publishEvent(any())).thenAnswer(
        (invocation) async => PublishSuccess(
          event: invocation.positionalArguments.first as Event,
        ),
      );
    }

    void stubSilentRelay() {
      when(
        () => client.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          dTag: any(named: 'dTag'),
        ),
      ).thenAnswer(
        (_) async => const CurrentVersionFailed(
          noRelay: false,
          answeredRelays: ['wss://relay.divine.example'],
          unansweredRelays: [silentRelay],
        ),
      );
    }

    void stubRead(
      List<Event> events, {
      bool timedOut = false,
      bool noRelays = false,
    }) {
      when(
        () => client.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          dTag: any(named: 'dTag'),
        ),
      ).thenAnswer(
        (_) async =>
            _readResult(events, timedOut: timedOut, noRelays: noRelays),
      );
    }

    group('readSubscriptions', () {
      test('returns an empty set when the user has no notify list', () async {
        stubRead(const []);

        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          isEmpty,
        );
      });

      test('decodes members from the notify list event', () async {
        stubRead([
          _notifyEvent([creatorA, creatorB]),
        ]);

        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          equals({creatorA, creatorB}),
        );
      });

      test('throws rather than reporting empty when the read throws', () async {
        when(
          () => client.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        ).thenThrow(StateError('relay down'));

        await expectLater(
          repository.readSubscriptions(ownerPubkey: ownerPubkey),
          throwsA(isA<NotifySubscriptionsUnavailableException>()),
        );
      });

      test('throws when the query reached no relay', () async {
        stubRead(const [], noRelays: true);

        await expectLater(
          repository.readSubscriptions(ownerPubkey: ownerPubkey),
          throwsA(isA<NotifySubscriptionsUnavailableException>()),
        );
      });

      test('names the relay that did not answer', () async {
        stubSilentRelay();

        await expectLater(
          repository.readSubscriptions(ownerPubkey: ownerPubkey),
          throwsA(
            isA<NotifySubscriptionsUnavailableException>().having(
              (exception) => exception.gap,
              'gap',
              equals(const RelaysUnanswered([silentRelay])),
            ),
          ),
        );
      });

      test("says so when it was Divine's own relay", () async {
        stubSilentRelay();
        when(() => client.defaultRelayUrl).thenReturn(silentRelay);

        await expectLater(
          repository.readSubscriptions(ownerPubkey: ownerPubkey),
          throwsA(
            isA<NotifySubscriptionsUnavailableException>().having(
              (exception) => exception.gap,
              'gap',
              equals(const DefaultRelayUnanswered()),
            ),
          ),
        );
      });

      test('throws when the query timed out', () async {
        stubRead(const [], timedOut: true);

        await expectLater(
          repository.readSubscriptions(ownerPubkey: ownerPubkey),
          throwsA(isA<NotifySubscriptionsUnavailableException>()),
        );
      });
    });

    group('unreadable list', () {
      test(
        'subscribe publishes nothing when the list could not be read',
        () async {
          stubRead(const [], noRelays: true);
          stubPublishSuccess();

          final result = await repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorA,
          );

          expect(result.status, equals(PeopleListPublishStatus.failed));
          verifyNever(() => client.publishEvent(any()));
        },
      );

      test('a refused change names the relay that did not answer', () async {
        stubSilentRelay();

        final result = await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );

        expect(result.relayGap, equals(const RelaysUnanswered([silentRelay])));
      });

      test('a failed publish names no relay', () async {
        stubRead(const []);
        when(
          () => client.publishEvent(any()),
        ).thenAnswer((_) async => const PublishNoRelays());

        final result = await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );

        expect(result.status, equals(PeopleListPublishStatus.failed));
        expect(result.relayGap, isNull);
      });

      test(
        'unsubscribe publishes nothing when the list could not be read',
        () async {
          stubRead(const [], timedOut: true);
          stubPublishSuccess();

          final result = await repository.unsubscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorA,
          );

          expect(result.status, equals(PeopleListPublishStatus.failed));
          verifyNever(() => client.publishEvent(any()));
        },
      );

      test(
        'watchSubscriptions stays silent so the UI cannot enable a bell',
        () async {
          stubRead(const [], noRelays: true);

          final emitted = <Set<String>>[];
          final subscription = repository
              .watchSubscriptions(ownerPubkey: ownerPubkey)
              .listen(emitted.add);
          addTearDown(subscription.cancel);

          await expectLater(
            repository.readSubscriptions(ownerPubkey: ownerPubkey),
            throwsA(isA<NotifySubscriptionsUnavailableException>()),
          );
          await Future<void>.delayed(Duration.zero);

          expect(
            emitted,
            isEmpty,
            reason:
                'an unverified empty set would look like "no subscriptions"',
          );
        },
      );

      test(
        're-reads on the next mount instead of caching the failure',
        () async {
          var attempts = 0;
          when(
            () => client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
            ),
          ).thenAnswer((_) async {
            attempts++;
            if (attempts == 1) return _readResult(const [], noRelays: true);
            return _readResult([
              _notifyEvent([creatorA]),
            ]);
          });

          await expectLater(
            repository.readSubscriptions(ownerPubkey: ownerPubkey),
            throwsA(isA<NotifySubscriptionsUnavailableException>()),
          );

          expect(
            await repository.readSubscriptions(ownerPubkey: ownerPubkey),
            equals({creatorA}),
          );
          expect(attempts, equals(2));
        },
      );

      test('shares one relay read across concurrent mounts', () async {
        var attempts = 0;
        when(
          () => client.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        ).thenAnswer((_) async {
          attempts++;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return _readResult([
            _notifyEvent([creatorA]),
          ]);
        });

        await Future.wait([
          repository.readSubscriptions(ownerPubkey: ownerPubkey),
          repository.readSubscriptions(ownerPubkey: ownerPubkey),
        ]);

        expect(attempts, equals(1));
      });
    });

    group('authoritative mutations', () {
      test(
        're-reads after a display snapshot and preserves new remote items',
        () async {
          stubRead([
            _notifyEvent([creatorA]),
          ]);
          await repository.readSubscriptions(ownerPubkey: ownerPubkey);
          final latest = Event(
            ownerPubkey,
            Nip51PeopleListCodec.kind,
            const [
              ['d', 'notify'],
              ['p', creatorA, 'wss://relay.example'],
              ['p', creatorC, 'wss://other.example', 'friend'],
              ['alt', 'Changed on another device'],
            ],
            'latest-private-content',
            createdAt: 1710000001,
          );
          stubRead([latest]);
          stubPublishSuccess();

          final result = await repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorB,
          );

          expect(result.submitted, isTrue);
          final published =
              verify(() => client.publishEvent(captureAny())).captured.single
                  as Event;
          expect(published.tags, const [
            ['d', 'notify'],
            ['p', creatorA, 'wss://relay.example'],
            ['p', creatorC, 'wss://other.example', 'friend'],
            ['alt', 'Changed on another device'],
            ['p', creatorB],
          ]);
          expect(published.content, 'latest-private-content');
        },
      );

      for (final noRelays in [false, true]) {
        test(
          'refuses a write from a cached snapshot when '
          'the fresh read ${noRelays ? 'reaches no relay' : 'times out'}',
          () async {
            stubRead([
              _notifyEvent([creatorA]),
            ]);
            await repository.readSubscriptions(ownerPubkey: ownerPubkey);
            stubRead(const [], noRelays: noRelays, timedOut: !noRelays);
            stubPublishSuccess();

            final result = await repository.subscribe(
              ownerPubkey: ownerPubkey,
              creatorPubkey: creatorB,
            );

            expect(result.status, PeopleListPublishStatus.failed);
            verifyNever(() => client.publishEvent(any()));
            expect(
              await repository.readSubscriptions(ownerPubkey: ownerPubkey),
              {creatorA},
            );
          },
        );
      }

      test('reads the current version from every configured relay', () async {
        stubRead([
          _notifyEvent([creatorA, creatorC]),
        ]);
        stubPublishSuccess();

        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorB,
        );

        verify(
          () => client.readCurrentVersion(
            kind: Nip51PeopleListCodec.kind,
            pubkey: ownerPubkey,
            dTag: Nip51PeopleListCodec.notifyDTag,
          ),
        ).called(1);
        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(_publishedMembers(published), [creatorA, creatorC, creatorB]);
      });

      test(
        'publishes nothing when a configured relay left the read unanswered, '
        'even though another returned the list',
        () async {
          stubRead([
            _notifyEvent([creatorA], series: [seriesB]),
          ]);
          await repository.readSubscriptions(ownerPubkey: ownerPubkey);
          // What readCurrentVersion answers when one relay returned the list
          // and another never answered, even on fresh connections.
          when(
            () => client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
            ),
          ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: false));
          stubPublishSuccess();

          final creator = await repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorB,
          );
          final series = await repository.subscribeToSeries(
            ownerPubkey: ownerPubkey,
            seriesCoordinate: seriesA,
          );

          expect(creator.status, PeopleListPublishStatus.failed);
          expect(series.status, PeopleListPublishStatus.failed);
          verifyNever(() => client.publishEvent(any()));
        },
      );

      test('refresh waits for the complete mutation before reading', () async {
        stubRead([
          _notifyEvent([creatorA]),
        ]);
        await repository.readSubscriptions(ownerPubkey: ownerPubkey);
        final publishing = Completer<void>();
        final releasePublish = Completer<void>();
        var publishInFlight = false;
        var readDuringPublish = false;
        when(
          () => client.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        ).thenAnswer((_) async {
          readDuringPublish |= publishInFlight;
          return _readResult([
            _notifyEvent([creatorA]),
          ]);
        });
        when(() => client.publishEvent(any())).thenAnswer((invocation) async {
          publishInFlight = true;
          publishing.complete();
          await releasePublish.future;
          publishInFlight = false;
          return PublishSuccess(
            event: invocation.positionalArguments.first as Event,
          );
        });
        final mutation = repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorB,
        );
        await publishing.future;
        final refresh = repository.refresh(ownerPubkey: ownerPubkey);
        await pumpEventQueue();
        final overlapped = readDuringPublish;
        releasePublish.complete();
        await mutation;
        await refresh;

        expect(overlapped, isFalse);
        expect(await repository.readSubscriptions(ownerPubkey: ownerPubkey), {
          creatorA,
          creatorB,
        });
      });
    });

    group('subscribe', () {
      test(
        'preserves source metadata, member positions, and content',
        () async {
          final source = Event(
            ownerPubkey,
            Nip51PeopleListCodec.kind,
            const [
              ['d', 'notify'],
              ['title', 'Renamed elsewhere'],
              ['p', creatorA, 'wss://relay.example', 'friend'],
              ['alt', 'Notification subscriptions'],
            ],
            'nip44-ciphertext-written-by-another-client',
            createdAt: 1710000000,
          );
          stubRead([source]);
          stubPublishSuccess();

          await repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorB,
          );

          final published =
              verify(() => client.publishEvent(captureAny())).captured.single
                  as Event;
          expect(published.tags, const [
            ['d', 'notify'],
            ['title', 'Renamed elsewhere'],
            ['p', creatorA, 'wss://relay.example', 'friend'],
            ['alt', 'Notification subscriptions'],
            ['p', creatorB],
          ]);
          expect(
            published.content,
            'nip44-ciphertext-written-by-another-client',
          );
        },
      );

      test(
        'two sequential edits retain the complete published source',
        () async {
          final source = Event(
            ownerPubkey,
            Nip51PeopleListCodec.kind,
            const [
              ['d', 'notify'],
              ['alt', 'Keep me'],
              ['p', creatorA, 'wss://relay.example'],
            ],
            'ciphertext',
            createdAt: 1710000000,
          );
          stubRead([source]);
          stubPublishSuccess();

          await repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorB,
          );
          await repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorC,
          );

          final published = verify(
            () => client.publishEvent(captureAny()),
          ).captured.cast<Event>();
          expect(published.last.tags, const [
            ['d', 'notify'],
            ['alt', 'Keep me'],
            ['p', creatorA, 'wss://relay.example'],
            ['p', creatorB],
            ['p', creatorC],
          ]);
          expect(published.last.content, 'ciphertext');
        },
      );

      test('mints the canonical tags when no source event exists', () async {
        stubRead(const []);
        stubPublishSuccess();

        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );

        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(published.tags, const [
          ['d', 'notify'],
          ['title', 'Notify'],
          ['p', creatorA],
        ]);
        expect(published.content, isEmpty);
      });

      test('publishes the full list including the new creator', () async {
        stubRead([
          _notifyEvent([creatorA]),
        ]);
        stubPublishSuccess();

        final result = await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorB,
        );

        expect(result.submitted, isTrue);
        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(_publishedMembers(published), containsAll([creatorA, creatorB]));
      });

      test('never truncates the creator pubkey', () async {
        stubRead(const []);
        stubPublishSuccess();

        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );

        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(_publishedMembers(published), equals([creatorA]));
        expect(creatorA, hasLength(64));
      });

      test('is a no-op when already subscribed', () async {
        stubRead([
          _notifyEvent([creatorA]),
        ]);

        final result = await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );

        expect(result.status, equals(PeopleListPublishStatus.noop));
        verifyNever(() => client.publishEvent(any()));
      });

      test('refuses to subscribe the owner to themselves', () async {
        stubRead(const []);

        final result = await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: ownerPubkey,
        );

        expect(result.status, equals(PeopleListPublishStatus.noop));
        verifyNever(() => client.publishEvent(any()));
      });

      test('leaves the snapshot unchanged when the publish fails', () async {
        stubRead([
          _notifyEvent([creatorA]),
        ]);
        when(
          () => client.publishEvent(any()),
        ).thenAnswer((_) async => const PublishFailed());

        final result = await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorB,
        );

        expect(result.status, equals(PeopleListPublishStatus.failed));
        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          equals({creatorA}),
          reason: 'a failed publish must not leave optimistic state behind',
        );
      });
    });

    group('unsubscribe', () {
      test('removes every matching tag while preserving the source', () async {
        final source = Event(
          ownerPubkey,
          Nip51PeopleListCodec.kind,
          const [
            ['d', 'notify'],
            ['p', creatorA, 'wss://relay.example'],
            ['alt', 'Keep me'],
            ['p', creatorA, 'wss://backup.example'],
            ['p', creatorB, 'wss://relay.example', 'friend'],
          ],
          'ciphertext',
          createdAt: 1710000000,
        );
        stubRead([source]);
        stubPublishSuccess();

        await repository.unsubscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );

        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(published.tags, const [
          ['d', 'notify'],
          ['alt', 'Keep me'],
          ['p', creatorB, 'wss://relay.example', 'friend'],
        ]);
        expect(published.content, 'ciphertext');
      });

      test('publishes the list without the creator', () async {
        stubRead([
          _notifyEvent([creatorA, creatorB]),
        ]);
        stubPublishSuccess();

        final result = await repository.unsubscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );

        expect(result.submitted, isTrue);
        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(_publishedMembers(published), equals([creatorB]));
      });

      test('publishes an empty list when the last bell is removed', () async {
        stubRead([
          _notifyEvent([creatorA]),
        ]);
        stubPublishSuccess();

        await repository.unsubscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );

        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(_publishedMembers(published), isEmpty);
        expect(
          published.tags.any((t) => t.isNotEmpty && t[0] == 'd'),
          isTrue,
          reason: 'clearing the list must still be a valid d=notify event',
        );
      });

      test('is a no-op when not subscribed, so unfollow can call it '
          'unconditionally', () async {
        stubRead(const []);

        final result = await repository.unsubscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );

        expect(result.status, equals(PeopleListPublishStatus.noop));
        verifyNever(() => client.publishEvent(any()));
      });
    });

    group('outstanding removals', () {
      test('a failed removal is reapplied by the next publish', () async {
        stubRead([
          _notifyEvent([creatorA, creatorB]),
        ]);
        when(
          () => client.publishEvent(any()),
        ).thenAnswer((_) async => const PublishFailed());

        final teardown = await repository.unsubscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
          retryLater: true,
        );
        expect(teardown.status, equals(PeopleListPublishStatus.failed));

        stubPublishSuccess();
        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorC,
        );

        final published =
            verify(() => client.publishEvent(captureAny())).captured.last
                as Event;
        expect(
          _publishedMembers(published),
          equals([creatorB, creatorC]),
          reason: 'the abandoned bell must not survive the next publish',
        );
      });

      test('reconcile republishes an outstanding removal', () async {
        stubRead([
          _notifyEvent([creatorA, creatorB]),
        ]);
        when(
          () => client.publishEvent(any()),
        ).thenAnswer((_) async => const PublishFailed());

        await repository.unsubscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
          retryLater: true,
        );

        stubPublishSuccess();
        final result = await repository.reconcile(ownerPubkey: ownerPubkey);

        expect(result.submitted, isTrue);
        final published =
            verify(() => client.publishEvent(captureAny())).captured.last
                as Event;
        expect(_publishedMembers(published), equals([creatorB]));
        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          equals({creatorB}),
        );
      });

      test('reconcile is a no-op when nothing is outstanding', () async {
        stubRead([
          _notifyEvent([creatorA]),
        ]);
        stubPublishSuccess();

        final result = await repository.reconcile(ownerPubkey: ownerPubkey);

        expect(result.status, equals(PeopleListPublishStatus.noop));
        verifyNever(() => client.publishEvent(any()));
      });

      test(
        'a removal that failed on an unreadable list is retried later',
        () async {
          var attempts = 0;
          when(
            () => client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
            ),
          ).thenAnswer((_) async {
            attempts++;
            if (attempts == 1) return _readResult(const [], noRelays: true);
            return _readResult([
              _notifyEvent([creatorA, creatorB]),
            ]);
          });
          stubPublishSuccess();

          final teardown = await repository.unsubscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorA,
            retryLater: true,
          );
          expect(teardown.status, equals(PeopleListPublishStatus.failed));
          verifyNever(() => client.publishEvent(any()));

          final result = await repository.reconcile(ownerPubkey: ownerPubkey);

          expect(result.submitted, isTrue);
          final published =
              verify(() => client.publishEvent(captureAny())).captured.last
                  as Event;
          expect(_publishedMembers(published), equals([creatorB]));
        },
      );

      test(
        'a removal nobody asked to retry stays undone after an unreadable '
        'list',
        () async {
          var attempts = 0;
          when(
            () => client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
            ),
          ).thenAnswer((_) async {
            attempts++;
            if (attempts == 1) return _readResult(const [], noRelays: true);
            return _readResult([
              _notifyEvent([creatorA, creatorB]),
            ]);
          });
          stubPublishSuccess();
          final refused = await repository.unsubscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorA,
          );
          expect(refused.status, equals(PeopleListPublishStatus.failed));

          final result = await repository.reconcile(ownerPubkey: ownerPubkey);

          expect(result.status, equals(PeopleListPublishStatus.noop));
          verifyNever(() => client.publishEvent(any()));
        },
      );

      test('a removal nobody asked to retry stays undone after a failed '
          'publish', () async {
        stubRead([
          _notifyEvent([creatorA, creatorB]),
        ]);
        when(
          () => client.publishEvent(any()),
        ).thenAnswer((_) async => const PublishFailed());
        final refused = await repository.unsubscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorA,
        );
        expect(refused.status, equals(PeopleListPublishStatus.failed));

        stubPublishSuccess();
        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorC,
        );

        final published =
            verify(() => client.publishEvent(captureAny())).captured.last
                as Event;
        expect(
          _publishedMembers(published),
          equals([creatorA, creatorB, creatorC]),
        );
      });
    });

    group('mutation serialization', () {
      test('concurrent subscribes both survive in the final list', () async {
        stubRead(const []);
        // A slow publish widens the window a naive implementation would race
        // in: both mutations would read the same empty base set.
        when(() => client.publishEvent(any())).thenAnswer((invocation) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return PublishSuccess(
            event: invocation.positionalArguments.first as Event,
          );
        });

        await Future.wait([
          repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorA,
          ),
          repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorB,
          ),
        ]);

        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          equals({creatorA, creatorB}),
        );

        final published = verify(
          () => client.publishEvent(captureAny()),
        ).captured.cast<Event>();
        expect(published, hasLength(2));
        expect(
          _publishedMembers(published.last),
          containsAll([creatorA, creatorB]),
          reason: 'the second publish must build on the first, not clobber it',
        );
      });

      test('a rapid on/off/on sequence converges to on', () async {
        stubRead(const []);
        when(() => client.publishEvent(any())).thenAnswer((invocation) async {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return PublishSuccess(
            event: invocation.positionalArguments.first as Event,
          );
        });

        await Future.wait([
          repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorA,
          ),
          repository.unsubscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorA,
          ),
          repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorA,
          ),
        ]);

        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          equals({creatorA}),
        );
        // Each toggle must observe the previous one's result. Unserialized,
        // all three read the same empty base set, so the unsubscribe collapses
        // to a no-op and only two events are published.
        expect(
          verify(() => client.publishEvent(captureAny())).captured,
          hasLength(3),
        );
      });

      test(
        'a failed mutation does not abort the ones queued behind it',
        () async {
          stubRead(const []);
          var call = 0;
          when(() => client.publishEvent(any())).thenAnswer((invocation) async {
            call++;
            if (call == 1) throw StateError('relay rejected');
            return PublishSuccess(
              event: invocation.positionalArguments.first as Event,
            );
          });

          final results = await Future.wait([
            repository.subscribe(
              ownerPubkey: ownerPubkey,
              creatorPubkey: creatorA,
            ),
            repository.subscribe(
              ownerPubkey: ownerPubkey,
              creatorPubkey: creatorB,
            ),
          ]);

          expect(results.first.status, equals(PeopleListPublishStatus.failed));
          expect(results.last.submitted, isTrue);
          expect(
            await repository.readSubscriptions(ownerPubkey: ownerPubkey),
            equals({creatorB}),
          );
        },
      );

      test('steps created_at past the previous event so replacement is not '
          'a coin flip', () async {
        final nowSeconds =
            DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
        // A list published "in the future" relative to this device's clock.
        stubRead([
          _notifyEvent([creatorA], createdAt: nowSeconds + 500),
        ]);
        stubPublishSuccess();

        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorB,
        );

        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(published.createdAt, greaterThan(nowSeconds + 500));
      });
    });

    group('refresh', () {
      test(
        'a same-second revision with a lower id replaces the snapshot',
        () async {
          stubRead([
            _notifyEvent([creatorA])
              ..id =
                  'ffffffffffffffffffffffffffffffff'
                  'ffffffffffffffffffffffffffffffff',
          ]);
          expect(
            await repository.readSubscriptions(ownerPubkey: ownerPubkey),
            equals({creatorA}),
          );

          stubRead([
            _notifyEvent([creatorB])
              ..id =
                  '00000000000000000000000000000000'
                  '00000000000000000000000000000000',
          ]);
          await repository.refresh(ownerPubkey: ownerPubkey);

          expect(
            await repository.readSubscriptions(ownerPubkey: ownerPubkey),
            equals({creatorB}),
          );
        },
      );

      test(
        'keeps its own publish over a same-second revision with a higher id',
        () async {
          final nowSeconds =
              DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
          // A future base makes the publish step to exactly base + 1, so the
          // relay revision below can share its created_at.
          stubRead([
            _notifyEvent([creatorA], createdAt: nowSeconds + 500),
          ]);
          stubPublishSuccess();
          await repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorB,
          );
          final published =
              verify(() => client.publishEvent(captureAny())).captured.single
                  as Event;
          final sameSecond =
              _notifyEvent([creatorC], createdAt: published.createdAt)
                ..id =
                    'ffffffffffffffffffffffffffffffff'
                    'ffffffffffffffffffffffffffffffff';
          expect(published.id.compareTo(sameSecond.id), lessThan(0));

          stubRead([sameSecond]);
          await repository.refresh(ownerPubkey: ownerPubkey);

          expect(
            await repository.readSubscriptions(ownerPubkey: ownerPubkey),
            equals({creatorA, creatorB}),
          );
        },
      );

      test(
        'an expired higher id cannot erase the same-second winning members',
        () async {
          final winner = _notifyEvent([creatorA], series: [seriesA])
            ..id =
                '00000000000000000000000000000000'
                '00000000000000000000000000000000';
          stubRead([winner]);
          expect(
            await repository.readSubscriptions(ownerPubkey: ownerPubkey),
            equals({creatorA}),
          );

          final expired = _notifyEvent([creatorC], series: [seriesB])
            ..tags.add(['expiration', '1710003600'])
            ..id =
                'ffffffffffffffffffffffffffffffff'
                'ffffffffffffffffffffffffffffffff';
          stubRead([expired]);
          stubPublishSuccess();
          await repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorB,
          );

          final published =
              verify(() => client.publishEvent(captureAny())).captured.single
                  as Event;
          expect(
            _publishedMembers(published),
            unorderedEquals([creatorA, creatorB]),
          );
          expect(_publishedSeries(published), [seriesA]);
        },
      );

      test('replaces a stale snapshot and emits the new set', () async {
        var events = [
          _notifyEvent([creatorA]),
        ];
        when(
          () => client.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        ).thenAnswer((_) async => _readResult(events));

        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          equals({creatorA}),
        );

        // The list changed elsewhere — another device, or another client.
        events = [
          _notifyEvent([creatorB], createdAt: 1710000900),
        ];

        final emitted = <Set<String>>[];
        final subscription = repository
            .watchSubscriptions(ownerPubkey: ownerPubkey)
            .listen(emitted.add);
        addTearDown(subscription.cancel);

        await repository.refresh(ownerPubkey: ownerPubkey);
        await Future<void>.delayed(Duration.zero);

        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          equals({creatorB}),
        );
        expect(emitted.last, equals({creatorB}));
      });

      test('keeps the last good snapshot when the re-read fails', () async {
        var reads = 0;
        when(
          () => client.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        ).thenAnswer((_) async {
          reads++;
          if (reads == 1) {
            return _readResult([
              _notifyEvent([creatorA]),
            ]);
          }
          return _readResult(const [], noRelays: true);
        });

        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          equals({creatorA}),
        );

        await repository.refresh(ownerPubkey: ownerPubkey);

        expect(
          await repository.readSubscriptions(ownerPubkey: ownerPubkey),
          equals({creatorA}),
          reason: 'a failed re-read must not clear the known subscriptions',
        );
      });
    });

    group('series subscriptions', () {
      Event published() =>
          verify(() => client.publishEvent(captureAny())).captured.single
              as Event;

      test('adds the series as an a tag and keeps every creator', () async {
        stubRead([
          _notifyEvent([creatorA], series: [seriesB]),
        ]);
        stubPublishSuccess();

        final result = await repository.subscribeToSeries(
          ownerPubkey: ownerPubkey,
          seriesCoordinate: seriesA,
        );

        expect(result.submitted, isTrue);
        final event = published();
        expect(_publishedSeries(event), equals([seriesB, seriesA]));
        expect(_publishedMembers(event), equals([creatorA]));
      });

      test('mints the list with the series when none exists', () async {
        stubRead(const []);
        stubPublishSuccess();

        await repository.subscribeToSeries(
          ownerPubkey: ownerPubkey,
          seriesCoordinate: seriesA,
        );

        final event = published();
        expect(
          event.tags.first,
          equals(['d', Nip51PeopleListCodec.notifyDTag]),
        );
        expect(_publishedSeries(event), equals([seriesA]));
        expect(_publishedMembers(event), isEmpty);
      });

      test('removes the series and keeps the rest of the list', () async {
        stubRead([
          _notifyEvent([creatorA], series: [seriesA, seriesB]),
        ]);
        stubPublishSuccess();

        final result = await repository.unsubscribeFromSeries(
          ownerPubkey: ownerPubkey,
          seriesCoordinate: seriesA,
        );

        expect(result.submitted, isTrue);
        final event = published();
        expect(_publishedSeries(event), equals([seriesB]));
        expect(_publishedMembers(event), equals([creatorA]));
      });

      test('a creator bell keeps the series already in the list', () async {
        stubRead([
          _notifyEvent([creatorA], series: [seriesA]),
        ]);
        stubPublishSuccess();

        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorB,
        );

        final event = published();
        expect(_publishedSeries(event), equals([seriesA]));
        expect(_publishedMembers(event), equals([creatorA, creatorB]));
      });

      test('is a no-op when already subscribed', () async {
        stubRead([
          _notifyEvent(const [], series: [seriesA]),
        ]);

        final result = await repository.subscribeToSeries(
          ownerPubkey: ownerPubkey,
          seriesCoordinate: seriesA,
        );

        expect(result.status, equals(PeopleListPublishStatus.noop));
        verifyNever(() => client.publishEvent(any()));
      });

      test('refuses to subscribe the owner to their own series', () async {
        stubRead(const []);

        final result = await repository.subscribeToSeries(
          ownerPubkey: ownerPubkey,
          seriesCoordinate: '30005:$ownerPubkey:my-series',
        );

        expect(result.status, equals(PeopleListPublishStatus.noop));
        verifyNever(() => client.publishEvent(any()));
      });

      test('refuses an empty coordinate', () async {
        stubRead(const []);

        final result = await repository.subscribeToSeries(
          ownerPubkey: ownerPubkey,
          seriesCoordinate: '',
        );

        expect(result.status, equals(PeopleListPublishStatus.noop));
        verifyNever(() => client.publishEvent(any()));
      });

      test('publishes nothing when the list could not be read', () async {
        stubRead(const [], timedOut: true);

        final result = await repository.subscribeToSeries(
          ownerPubkey: ownerPubkey,
          seriesCoordinate: seriesA,
        );

        expect(result.status, equals(PeopleListPublishStatus.failed));
        verifyNever(() => client.publishEvent(any()));
      });

      test('watchSeriesSubscriptions emits the loaded set then each '
          'mutation', () async {
        stubRead([
          _notifyEvent([creatorA], series: [seriesA]),
        ]);
        stubPublishSuccess();

        final emitted = <Set<String>>[];
        final subscription = repository
            .watchSeriesSubscriptions(ownerPubkey: ownerPubkey)
            .listen(emitted.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();
        expect(
          emitted,
          equals([
            {seriesA},
          ]),
        );

        await repository.subscribeToSeries(
          ownerPubkey: ownerPubkey,
          seriesCoordinate: seriesB,
        );
        await pumpEventQueue();

        expect(emitted.last, equals({seriesA, seriesB}));
      });

      test('a listener after the read starts from the loaded set', () async {
        stubRead([
          _notifyEvent(const [], series: [seriesB]),
        ]);
        await repository.readSubscriptions(ownerPubkey: ownerPubkey);

        final first = await repository
            .watchSeriesSubscriptions(ownerPubkey: ownerPubkey)
            .first;

        expect(first, equals({seriesB}));
      });
    });

    group('watchSubscriptions', () {
      test('emits the loaded set then each mutation', () async {
        stubRead([
          _notifyEvent([creatorA]),
        ]);
        stubPublishSuccess();

        final emitted = <Set<String>>[];
        final subscription = repository
            .watchSubscriptions(ownerPubkey: ownerPubkey)
            .listen(emitted.add);
        addTearDown(subscription.cancel);

        await repository.readSubscriptions(ownerPubkey: ownerPubkey);
        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorB,
        );
        await Future<void>.delayed(Duration.zero);

        expect(emitted.last, equals({creatorA, creatorB}));
        expect(
          emitted,
          contains(equals({creatorA})),
          reason: 'a late listener must see the loaded set, not only changes',
        );
      });
    });

    group('source lifecycle tags (#8832, #8831)', () {
      Event notifySource(
        List<List<String>> extra, {
        int createdAt = 1710000000,
      }) => Event(
        ownerPubkey,
        Nip51PeopleListCodec.kind,
        [
          ['d', Nip51PeopleListCodec.notifyDTag],
          ['title', 'Notify'],
          ['p', creatorA],
          ...extra,
        ],
        '',
        createdAt: createdAt,
      );

      test(
        'a relay list whose expiration has passed counts as no list',
        () async {
          stubRead([
            notifySource(const [
              ['expiration', '1710003600'],
            ]),
          ]);
          stubPublishSuccess();

          await repository.subscribe(
            ownerPubkey: ownerPubkey,
            creatorPubkey: creatorB,
          );

          final published =
              verify(() => client.publishEvent(captureAny())).captured.single
                  as Event;
          expect(_publishedMembers(published), equals([creatorB]));
          expect(published.tags.where((t) => t.first == 'expiration'), isEmpty);
          expect(published.createdAt, greaterThan(1710000000));
        },
      );

      test('keeps a pending expiration through a subscribe', () async {
        stubRead([
          notifySource(const [
            ['expiration', '4102444800'],
          ]),
        ]);
        stubPublishSuccess();

        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorB,
        );

        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(_publishedMembers(published), equals([creatorA, creatorB]));
        expect(
          published.tags,
          contains(equals(const ['expiration', '4102444800'])),
        );
      });

      test(
        'does not build on its own publish once that expiration passed',
        () async {
          final start = DateTime.utc(2027);
          final startSeconds = start.millisecondsSinceEpoch ~/ 1000;
          stubRead([
            notifySource([
              ['expiration', '${startSeconds + 600}'],
            ], createdAt: startSeconds - 60),
          ]);
          stubPublishSuccess();
          await withClock(Clock.fixed(start), () async {
            await repository.subscribe(
              ownerPubkey: ownerPubkey,
              creatorPubkey: creatorB,
            );
          });
          // Past the expiry the relays stop serving the list.
          stubRead(const []);

          await withClock(Clock.fixed(start.add(const Duration(hours: 1))), () {
            return repository.subscribe(
              ownerPubkey: ownerPubkey,
              creatorPubkey: creatorC,
            );
          });

          final published = verify(
            () => client.publishEvent(captureAny()),
          ).captured.cast<Event>();
          expect(published, hasLength(2));
          expect(_publishedMembers(published.last), equals([creatorC]));
          expect(
            published.last.tags.where((t) => t.first == 'expiration'),
            isEmpty,
          );
          expect(
            published.last.createdAt,
            greaterThan(published.first.createdAt),
          );
        },
      );

      test('a subscribe drops the source client tag', () async {
        stubRead([
          notifySource(const [
            ['client', 'Another App'],
          ]),
        ]);
        stubPublishSuccess();

        await repository.subscribe(
          ownerPubkey: ownerPubkey,
          creatorPubkey: creatorB,
        );

        final published =
            verify(() => client.publishEvent(captureAny())).captured.single
                as Event;
        expect(published.tags.where((t) => t.first == 'client'), isEmpty);
      });

      test(
        'moves from an expired cached list to a newer one in one emission',
        () async {
          final start = DateTime.utc(2026);
          final startSeconds = start.millisecondsSinceEpoch ~/ 1000;
          stubRead([
            notifySource([
              ['expiration', '${startSeconds + 600}'],
            ], createdAt: startSeconds - 60),
          ]);
          await withClock(Clock.fixed(start), () {
            return repository.refresh(ownerPubkey: ownerPubkey);
          });
          final emitted = <Set<String>>[];
          final subscription = withClock(
            Clock.fixed(start),
            () => repository
                .watchSubscriptions(ownerPubkey: ownerPubkey)
                .listen(emitted.add),
          );
          addTearDown(subscription.cancel);
          await pumpEventQueue();
          expect(
            emitted,
            equals([
              {creatorA},
            ]),
          );

          stubRead([
            _notifyEvent([creatorB], createdAt: startSeconds + 1000),
          ]);
          await withClock(Clock.fixed(start.add(const Duration(hours: 1))), () {
            return repository.refresh(ownerPubkey: ownerPubkey);
          });
          await pumpEventQueue();

          expect(
            emitted,
            equals([
              {creatorA},
              {creatorB},
            ]),
          );
        },
      );

      test('reads a cached list as empty once its expiration passes', () async {
        final start = DateTime.utc(2027);
        final startSeconds = start.millisecondsSinceEpoch ~/ 1000;
        stubRead([
          notifySource([
            ['expiration', '${startSeconds + 600}'],
          ], createdAt: startSeconds - 60),
        ]);
        final before = await withClock(
          Clock.fixed(start),
          () => repository.readSubscriptions(ownerPubkey: ownerPubkey),
        );
        expect(before, equals({creatorA}));

        final after = await withClock(
          Clock.fixed(start.add(const Duration(hours: 1))),
          () => repository.readSubscriptions(ownerPubkey: ownerPubkey),
        );

        expect(after, isEmpty);
      });

      test(
        'a creator watcher that starts after the cached list expired sees '
        'it empty',
        () async {
          final start = DateTime.utc(2027);
          final startSeconds = start.millisecondsSinceEpoch ~/ 1000;
          stubRead([
            notifySource([
              ['expiration', '${startSeconds + 600}'],
            ], createdAt: startSeconds - 60),
          ]);
          final before = await withClock(
            Clock.fixed(start),
            () => repository.readSubscriptions(ownerPubkey: ownerPubkey),
          );
          expect(before, equals({creatorA}));

          final emitted = <Set<String>>[];
          withClock(Clock.fixed(start.add(const Duration(hours: 1))), () {
            final subscription = repository
                .watchSubscriptions(ownerPubkey: ownerPubkey)
                .listen(emitted.add);
            addTearDown(subscription.cancel);
          });
          await pumpEventQueue();

          expect(emitted, equals([<String>{}]));
        },
      );

      test(
        'a series watcher that starts after the cached list expired sees '
        'it empty',
        () async {
          final start = DateTime.utc(2027);
          final startSeconds = start.millisecondsSinceEpoch ~/ 1000;
          stubRead([
            _notifyEvent(
              [creatorA],
              series: [seriesA],
              createdAt: startSeconds - 60,
            )..tags.add(['expiration', '${startSeconds + 600}']),
          ]);
          await withClock(Clock.fixed(start), () {
            return repository.refresh(ownerPubkey: ownerPubkey);
          });
          final before = <Set<String>>[];
          final earlyWatch = withClock(
            Clock.fixed(start),
            () => repository
                .watchSeriesSubscriptions(ownerPubkey: ownerPubkey)
                .listen(before.add),
          );
          await pumpEventQueue();
          await earlyWatch.cancel();
          expect(
            before,
            equals([
              {seriesA},
            ]),
          );

          final emitted = <Set<String>>[];
          withClock(Clock.fixed(start.add(const Duration(hours: 1))), () {
            final subscription = repository
                .watchSeriesSubscriptions(ownerPubkey: ownerPubkey)
                .listen(emitted.add);
            addTearDown(subscription.cancel);
          });
          await pumpEventQueue();

          expect(emitted, equals([<String>{}]));
        },
      );
    });
  });
}
