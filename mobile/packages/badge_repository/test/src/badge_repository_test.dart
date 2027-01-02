import 'dart:async';

import 'package:account_state_repository/account_state_repository.dart';
import 'package:badge_repository/badge_repository.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _SubscriptionRead = ({
  List<Event> events,
  bool timedOut,
  bool noRelays,
});

const _SubscriptionRead _emptySubscriptionRead = (
  events: <Event>[],
  timedOut: false,
  noRelays: false,
);

class _MockNostrClient extends Mock implements NostrClient {
  @override
  String get defaultRelayUrl => 'wss://relay.divine.video';

  /// What this device has saved. Nothing, unless a test puts it there.
  List<Event> saved = const [];
  Exception? savedError;
  int? savedErrorKind;

  @override
  Future<List<Event>> readCachedEvents(Filter filter) async {
    if (savedError case final error?
        when savedErrorKind == null ||
            filter.kinds?.contains(savedErrorKind) == true) {
      throw error;
    }
    final matching = saved.where(filter.checkEvent).toList()
      ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return matching.take(filter.limit ?? 100).toList(growable: false);
  }
}

class _MockFunnelcakeClient extends Mock implements FunnelcakeApiClient {}

void main() {
  group(BadgeReadIncompleteException, () {
    test('signing refusal keeps its diagnostic message in local logs', () {
      const error = BadgeSigningException('signing declined');
      expect(error.toString(), 'BadgeSigningException: signing declined');
    });

    test('incomplete reads use a diagnostic exception instead of an Error', () {
      const failure = BadgeReadIncompleteException(
        'badge definitions incomplete',
      );
      expect(failure, isA<Exception>());
      expect(failure, isNot(isA<Error>()));
      expect(failure.message, 'badge definitions incomplete');
      expect(
        failure.toString(),
        'BadgeReadIncompleteException: badge definitions incomplete',
      );
    });
  });

  group('BadgeRepository', () {
    late _MockNostrClient nostrClient;
    late String viewerPubkey;
    late SharedPreferences preferences;
    late Event? Function() lastSignedEvent;
    late BadgeRepository repository;
    late Event? signedEvent;
    late LocalNostrSigner dismissalSigner;
    late Map<String, Future<void> Function()> accountClosers;

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Filter());
      registerFallbackValue(_event(id: _eventId(999), pubkey: _pubkey(999)));
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      nostrClient = _MockNostrClient();
      viewerPubkey = _pubkey(1);
      signedEvent = null;
      accountClosers = {};
      dismissalSigner = LocalNostrSigner(_eventId(101));
      lastSignedEvent = () => signedEvent;

      when(
        () => nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer((_) async => []);
      when(
        () => nostrClient.readEvents(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
        ),
      ).thenAnswer(
        (_) async => const QueryResult(events: [], endedBy: QueryEnd.complete),
      );
      _stubPagedReads(
        nostrClient,
        (_) async =>
            const PagedQueryResult(events: [], isComplete: true, pages: 1),
      );
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: true,
          acceptRelayClosedWhenOthersAnswered: true,
        ),
      ).thenAnswer(
        (_) async => (events: <Event>[], timedOut: false, noRelays: false),
      );
      when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
        invocation,
      ) async {
        final event = invocation.positionalArguments.single as Event;
        return _acceptedPublishOutcome(event);
      });

      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
        ),
      ).thenAnswer(
        (call) async => (
          events: await nostrClient.queryEvents(
            call.positionalArguments.single as List<Filter>,
          ),
          timedOut: false,
          noRelays: false,
        ),
      );

      _stubHeldVersions(
        nostrClient,
        (filter) => nostrClient.queryEvents([filter]),
      );

      repository = BadgeRepository(
        createAccountState: AccountStateRepository.new,
        nostrClient: nostrClient,
        signer: () => dismissalSigner,
        onAccountCreated: (owner, close) => accountClosers[owner] = close,
        sharedPreferences: preferences,
        currentPubkey: () => viewerPubkey,
        signEvent:
            ({
              required kind,
              required content,
              required tags,
              createdAt,
            }) async {
              final event = _event(
                id: _eventId(900 + kind),
                pubkey: _pubkey(1),
                kind: kind,
                tags: tags,
                content: content,
                createdAt: createdAt ?? 1000,
              );
              return signedEvent = kind == EventKind.badgeDefinition
                  ? _signed(event)
                  : event;
            },
      );
    });

    test(
      'account lifecycle starts listeners, flushes durable choices and closes subscriptions',
      () async {
        final events = StreamController<Event>.broadcast();
        final statuses =
            StreamController<Map<String, RelayConnectionStatus>>.broadcast();
        when(
          () => nostrClient.subscribe(any()),
        ).thenAnswer((_) => events.stream);
        when(
          () => nostrClient.relayStatusStream,
        ).thenAnswer((_) => statuses.stream);
        await repository.startAccountState();
        expect(events.hasListener, true);
        expect(statuses.hasListener, true);
        await repository.hideAward('30009:${_pubkey(2)}:daily-diviner');
        await repository.synchronizeAccountState();
        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published, isNotEmpty);
        expect(
          published.every(
            (event) =>
                event.isSigned && event.dTagValue == 'divine:badge-dismissals',
          ),
          true,
        );
        await repository.closeAccountState();
        expect(events.hasListener, false);
        expect(statuses.hasListener, false);
        await events.close();
        await statuses.close();
      },
    );

    test('dispose closes account state listeners', () async {
      final events = StreamController<Event>.broadcast();
      final statuses =
          StreamController<Map<String, RelayConnectionStatus>>.broadcast();
      when(() => nostrClient.subscribe(any())).thenAnswer((_) => events.stream);
      when(
        () => nostrClient.relayStatusStream,
      ).thenAnswer((_) => statuses.stream);
      addTearDown(() async {
        await repository.closeAccountState();
        await events.close();
        await statuses.close();
      });
      await repository.startAccountState();
      expect(events.hasListener, isTrue);
      expect(statuses.hasListener, isTrue);
      await repository.dispose();
      expect(events.hasListener, isFalse);
      expect(statuses.hasListener, isFalse);
    });

    test(
      'local account key enumeration isolates complete compatibility inputs',
      () {
        expect(BadgeRepository.localAccountKeys(_pubkey(1)), [
          'dismissed_badge_coordinates_${_pubkey(1)}',
          'dismissed_badge_awards_${_pubkey(1)}',
        ]);
        expect(
          BadgeRepository.localAccountKeys(_pubkey(2)),
          isNot(contains('dismissed_badge_coordinates_${_pubkey(1)}')),
        );
      },
    );

    test(
      'a load awaiting awards cannot restore erased compatibility inputs',
      () async {
        final awards = Completer<List<Event>>();
        when(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((call) async {
          final filters = call.positionalArguments.single as List<Filter>;
          return filters.first.kinds?.contains(EventKind.badgeAward) == true
              ? awards.future
              : <Event>[];
        });
        final coordinate = '30009:${_pubkey(2)}:badge';
        await preferences.setStringList(
          'dismissed_badge_coordinates_${_pubkey(1)}',
          [coordinate],
        );
        final load = expectLater(
          repository.loadAwardedBadges(),
          throwsA(isA<BadgeAccountStateClosedException>()),
        );
        await pumpEventQueue();
        await repository.closeAccountState();
        for (final key in BadgeRepository.localAccountKeys(_pubkey(1))) {
          await preferences.remove(key);
        }
        awards.complete([]);
        await load;
        await preferences.reload();
        for (final key in BadgeRepository.localAccountKeys(_pubkey(1))) {
          expect(preferences.containsKey(key), isFalse);
        }
      },
    );

    group('when the account drain overtakes', () {
      test(
        'a dashboard load awaiting awards gives way without a StateError',
        () async {
          final awards = Completer<List<Event>>();
          when(
            () => nostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((call) async {
            final filters = call.positionalArguments.single as List<Filter>;
            return filters.first.kinds?.contains(EventKind.badgeAward) == true
                ? awards.future
                : <Event>[];
          });
          final coordinate = '30009:${_pubkey(2)}:badge';
          await preferences.setStringList(
            'dismissed_badge_coordinates_${_pubkey(1)}',
            [coordinate],
          );
          final load = expectLater(
            repository.loadDashboard(),
            throwsA(isA<BadgeAccountStateClosedException>()),
          );
          await pumpEventQueue();
          // Sign-out with data erasure drains the account through the write
          // barrier, then erases its keys, while the dashboard still waits.
          await accountClosers[_pubkey(1)]!();
          for (final key in BadgeRepository.localAccountKeys(_pubkey(1))) {
            await preferences.remove(key);
          }
          awards.complete([]);
          await load;
          await preferences.reload();
          for (final key in BadgeRepository.localAccountKeys(_pubkey(1))) {
            expect(preferences.containsKey(key), isFalse);
          }
          await repository.closeAccountState();
        },
      );

      test('a dismissal still saving gives way without a StateError', () async {
        final coordinate = '30009:${_pubkey(2)}:badge';
        final hiding = expectLater(
          repository.hideAward(coordinate),
          throwsA(isA<BadgeAccountStateClosedException>()),
        );
        await accountClosers[_pubkey(1)]!();
        await hiding;
        expect(
          preferences.containsKey('dismissed_badge_coordinates_${_pubkey(1)}'),
          isFalse,
        );
        await repository.closeAccountState();
      });

      test(
        'a load requested after the drain still throws a StateError',
        () async {
          await repository.loadAwardedBadges();
          await accountClosers[_pubkey(1)]!();
          await expectLater(repository.loadDashboard(), throwsStateError);
          await expectLater(
            repository.hideAward('30009:${_pubkey(2)}:badge'),
            throwsStateError,
          );
          await repository.closeAccountState();
        },
      );
    });

    test('loads decisions while awards are still pending', () async {
      final awards = Completer<List<Event>>();
      var decisionsStarted = false;
      when(
        () => nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer((call) async {
        final filters = call.positionalArguments.single as List<Filter>;
        return filters.first.kinds?.contains(EventKind.badgeAward) == true
            ? awards.future
            : <Event>[];
      });
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
        ),
      ).thenAnswer((_) async {
        decisionsStarted = true;
        return (events: <Event>[], timedOut: false, noRelays: false);
      });
      final loading = repository.loadAwardedBadges();
      await pumpEventQueue();
      final startedBeforeAwards = decisionsStarted;
      awards.complete([]);
      await loading;
      expect(startedBeforeAwards, isTrue);
    });

    test('an exhausted budget never starts a holder walk', () async {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily',
      );
      await repository.setSubscription(coordinate, subscribed: true);
      await expectLater(
        repository.loadSubscribedHolders(timeout: Duration.zero),
        throwsA(isA<TimeoutException>()),
      );
      verifyNever(
        () => nostrClient.readAllEvents(any(), timeout: any(named: 'timeout')),
      );
    });

    test(
      'expired current profiles do not start a legacy profile read',
      () async {
        final coordinate = BadgeCoordinate(
          pubkey: _pubkey(2),
          identifier: 'daily',
        );
        await repository.setSubscription(coordinate, subscribed: true);
        final started = Completer<void>();
        final profiles = Completer<PagedQueryResult>();
        final kinds = <int>[];
        _stubPagedReads(nostrClient, (invocation) {
          final filter = invocation.positionalArguments.single as Filter;
          kinds.add(filter.kinds!.single);
          if (filter.kinds!.contains(EventKind.profileBadges)) {
            started.complete();
            return profiles.future;
          }
          return Future.value(
            PagedQueryResult(
              events: filter.kinds!.contains(EventKind.badgeAward)
                  ? [
                      _awardEvent(
                        id: _eventId(751),
                        issuerPubkey: coordinate.pubkey,
                        definitionCoordinate: coordinate.value,
                        recipients: [_pubkey(10)],
                      ),
                    ]
                  : [],
              isComplete: true,
              pages: 1,
            ),
          );
        });
        final walk = repository.loadSubscribedHolders(
          timeout: const Duration(seconds: 1),
        );
        final expired = expectLater(walk, throwsA(isA<TimeoutException>()));
        await Future.any<void>([started.future, walk.then<void>((_) {})]);
        await expired;
        profiles.complete(
          const PagedQueryResult(events: [], isComplete: true, pages: 1),
        );
        await pumpEventQueue();
        expect(kinds, [
          EventKind.badgeAward,
          EventKind.eventDeletion,
          EventKind.profileBadges,
        ]);
      },
    );

    test(
      'each subscribed holder read receives only the remaining budget',
      () async {
        final coordinate = BadgeCoordinate(
          pubkey: _pubkey(2),
          identifier: 'daily',
        );
        await repository.setSubscription(coordinate, subscribed: true);
        final budgets = <Duration?>[];
        Future<PagedQueryResult> answer(Invocation invocation) async {
          budgets.add(invocation.namedArguments[#timeout] as Duration?);
          final filter = invocation.positionalArguments.single as Filter;
          return PagedQueryResult(
            events: filter.kinds!.contains(EventKind.badgeAward)
                ? [
                    _awardEvent(
                      id: _eventId(750),
                      issuerPubkey: coordinate.pubkey,
                      definitionCoordinate: coordinate.value,
                      recipients: [_pubkey(10)],
                    ),
                  ]
                : [],
            isComplete: true,
            pages: 1,
          );
        }

        _stubPagedReads(nostrClient, answer);
        when(
          () =>
              nostrClient.readAllEvents(any(), timeout: any(named: 'timeout')),
        ).thenAnswer(answer);
        await repository.loadSubscribedHolders(
          timeout: const Duration(seconds: 1),
        );
        expect(budgets, hasLength(4));
        expect(budgets, everyElement(isNotNull));
        for (final budget in budgets) {
          expect(budget, lessThanOrEqualTo(const Duration(seconds: 1)));
          expect(budget, greaterThan(Duration.zero));
        }
        for (var i = 1; i < budgets.length; i++) {
          expect(budgets[i], lessThanOrEqualTo(budgets[i - 1]!));
        }
      },
    );

    test(
      'rapid unsubscribe supersedes the observed subscription event',
      () async {
        final coordinate = BadgeCoordinate(
          pubkey: _pubkey(2),
          identifier: 'daily',
        );
        await repository.setSubscription(coordinate, subscribed: true);
        final subscribedEvent = lastSignedEvent()!;
        await repository.setSubscription(coordinate, subscribed: false);
        final unsubscribedEvent = lastSignedEvent()!;
        expect(
          unsubscribedEvent.createdAt,
          greaterThan(subscribedEvent.createdAt),
        );
        expect(
          await repository.loadSubscriptions(requireComplete: true),
          isEmpty,
        );
      },
    );

    group('subscription mutation ordering', () {
      late String account;
      late StreamController<void> sessions;
      late List<Event> publications;

      setUp(() {
        account = _pubkey(1);
        sessions = StreamController<void>.broadcast();
        publications = [];
        var revision = 0;
        repository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => account,
          sessionChanges: sessions.stream,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async {
                return _event(
                  id: _eventId(800000 + revision++),
                  pubkey: account,
                  kind: kind,
                  tags: tags,
                  createdAt: createdAt ?? 1000,
                );
              },
        );
        addTearDown(repository.dispose);
        addTearDown(sessions.close);
      });

      final first = BadgeCoordinate(pubkey: _pubkey(2), identifier: 'first');
      final second = BadgeCoordinate(pubkey: _pubkey(2), identifier: 'second');

      test('overlapping edits preserve both successful selections', () async {
        final started = Completer<void>();
        final accepted = Completer<PublishOutcome>();
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((call) {
          final event = call.positionalArguments.single as Event;
          publications.add(event);
          if (publications.length == 1) {
            started.complete();
            return accepted.future;
          }
          return Future.value(_acceptedPublishOutcome(event));
        });
        final savingFirst = repository.setSubscription(first, subscribed: true);
        await started.future;
        final savingSecond = repository.setSubscription(
          second,
          subscribed: true,
        );
        await pumpEventQueue();
        final publishedBeforeAcknowledgement = publications.length;
        accepted.complete(_acceptedPublishOutcome(publications.first));
        expect(await savingFirst, {first});
        expect(await savingSecond, {first, second});
        expect(publishedBeforeAcknowledgement, 1);
        expect(
          publications.last.createdAt,
          greaterThan(publications.first.createdAt),
        );
        expect(await repository.loadSubscriptions(requireComplete: true), {
          first,
          second,
        });
      });

      test('queued unsubscribe applies after the pending subscribe', () async {
        final started = Completer<void>();
        final accepted = Completer<PublishOutcome>();
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((call) {
          final event = call.positionalArguments.single as Event;
          publications.add(event);
          if (publications.length == 1) {
            started.complete();
            return accepted.future;
          }
          return Future.value(_acceptedPublishOutcome(event));
        });
        final subscribing = repository.setSubscription(first, subscribed: true);
        await started.future;
        final unsubscribing = repository.setSubscription(
          first,
          subscribed: false,
        );
        await pumpEventQueue();
        accepted.complete(_acceptedPublishOutcome(publications.first));
        await subscribing;
        expect(await unsubscribing, isEmpty);
        expect(
          await repository.loadSubscriptions(requireComplete: true),
          isEmpty,
        );
      });

      test('a failed edit releases the next queued edit', () async {
        final started = Completer<void>();
        final accepted = Completer<PublishOutcome>();
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((call) {
          final event = call.positionalArguments.single as Event;
          publications.add(event);
          if (publications.length == 1) {
            started.complete();
            return accepted.future;
          }
          return Future.value(_acceptedPublishOutcome(event));
        });
        final savingFirst = repository.setSubscription(first, subscribed: true);
        final rejected = expectLater(savingFirst, throwsA(isA<Exception>()));
        await started.future;
        final savingSecond = repository.setSubscription(
          second,
          subscribed: true,
        );
        accepted.completeError(Exception('relay unavailable'));
        await rejected;
        expect(await savingSecond, {second});
        expect(await repository.loadSubscriptions(requireComplete: true), {
          second,
        });
      });

      test(
        'late old-account acknowledgement cannot erase the active account cache',
        () async {
          final started = Completer<void>();
          final accepted = Completer<PublishOutcome>();
          when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((call) {
            final event = call.positionalArguments.single as Event;
            publications.add(event);
            if (event.pubkey == _pubkey(1)) {
              started.complete();
              return accepted.future;
            }
            return Future.value(_acceptedPublishOutcome(event));
          });
          final savingFirst = repository.setSubscription(
            first,
            subscribed: true,
          );
          await started.future;
          account = _pubkey(3);
          expect(await repository.setSubscription(second, subscribed: true), {
            second,
          });
          accepted.complete(_acceptedPublishOutcome(publications.first));
          await savingFirst;
          expect(await repository.loadSubscriptions(requireComplete: true), {
            second,
          });
        },
      );

      for (final boundary in ['new session', 'dispose']) {
        test('queued edits do not cross $boundary', () async {
          final started = Completer<void>();
          final accepted = Completer<PublishOutcome>();
          when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((call) {
            final event = call.positionalArguments.single as Event;
            publications.add(event);
            if (publications.length == 1) {
              started.complete();
              return accepted.future;
            }
            return Future.value(_acceptedPublishOutcome(event));
          });
          final savingFirst = repository.setSubscription(
            first,
            subscribed: true,
          );
          await started.future;
          final savingSecond = repository.setSubscription(
            second,
            subscribed: true,
          );
          final rejected = expectLater(
            savingSecond,
            throwsA(isA<BadgeReadIncompleteException>()),
          );
          if (boundary == 'dispose') {
            await repository.dispose();
          } else {
            sessions.add(null);
            await pumpEventQueue();
          }
          accepted.complete(_acceptedPublishOutcome(publications.first));
          await savingFirst;
          await rejected;
          expect(publications, hasLength(1));
          if (boundary != 'dispose') {
            expect(
              await repository.loadSubscriptions(requireComplete: true),
              isEmpty,
            );
          }
        });
      }
    });

    test('announces a saved subscription change', () async {
      // Following listens for this to reload only its own feed.
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );
      final changes = <void>[];
      final subscription = repository.subscriptionChanges.listen(changes.add);
      addTearDown(subscription.cancel);

      await repository.setSubscription(coordinate, subscribed: true);
      await pumpEventQueue();

      expect(changes, hasLength(1));
    });

    test(
      'accepted subscription completes when disposed during publication',
      () async {
        final coordinate = BadgeCoordinate(
          pubkey: _pubkey(2),
          identifier: 'daily-diviner',
        );
        final publishing = Completer<void>();
        final accepted = Completer<PublishOutcome>();
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
          invocation,
        ) {
          publishing.complete();
          return accepted.future;
        });
        final saving = repository.setSubscription(coordinate, subscribed: true);
        await publishing.future;
        await repository.dispose();
        accepted.complete(_acceptedPublishOutcome(lastSignedEvent()!));
        expect(await saving, {coordinate});
      },
    );

    group('review regression boundaries', () {
      test(
        'completed subscription reads tolerate terminal refusals after another relay answered',
        () async {
          final coordinate = BadgeCoordinate(
            pubkey: _pubkey(2),
            identifier: 'daily',
          );
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
            ),
          ).thenAnswer(
            (_) async => (events: <Event>[], timedOut: true, noRelays: false),
          );
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              acceptRelayClosedWhenOthersAnswered: true,
            ),
          ).thenAnswer(
            (_) async => (
              events: [
                _event(
                  id: _eventId(700),
                  pubkey: _pubkey(1),
                  kind: EventKind.appSpecificData,
                  tags: [
                    ['d', 'divine.badge_subscriptions'],
                    ['a', coordinate.value],
                  ],
                ),
              ],
              timedOut: false,
              noRelays: false,
            ),
          );
          expect(await repository.loadSubscriptions(requireComplete: true), {
            coordinate,
          });
        },
      );

      test(
        'subscription signing refusal is an expected exception and never publishes',
        () async {
          final unsigned = BadgeRepository(
            createAccountState: AccountStateRepository.new,
            nostrClient: nostrClient,
            signer: () => dismissalSigner,
            sharedPreferences: preferences,
            currentPubkey: () => _pubkey(1),
            signEvent:
                ({
                  required kind,
                  required content,
                  required tags,
                  createdAt,
                }) async => null,
          );
          await expectLater(
            unsigned.setSubscription(
              BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily'),
              subscribed: true,
            ),
            throwsA(isA<Exception>()),
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test(
        'timed out holder walks do not start deletion or profile reads after awards arrive',
        () {
          final coordinate = BadgeCoordinate(
            pubkey: _pubkey(2),
            identifier: 'daily',
          );
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              acceptRelayClosedWhenOthersAnswered: true,
            ),
          ).thenAnswer(
            (_) async => (
              events: [
                _event(
                  id: _eventId(701),
                  pubkey: _pubkey(1),
                  kind: EventKind.appSpecificData,
                  tags: [
                    ['d', 'divine.badge_subscriptions'],
                    ['a', coordinate.value],
                  ],
                ),
              ],
              timedOut: false,
              noRelays: false,
            ),
          );
          final started = Completer<void>();
          final awards = Completer<PagedQueryResult>();
          final filters = <Filter>[];
          _stubPagedReads(nostrClient, (invocation) {
            final filter = invocation.positionalArguments.single as Filter;
            filters.add(filter);
            if (filter.kinds!.contains(EventKind.badgeAward)) {
              started.complete();
              return awards.future;
            }
            return Future.value(
              const PagedQueryResult(events: [], isComplete: true, pages: 1),
            );
          });
          fakeAsync((async) {
            final timedRepository = BadgeRepository(
              createAccountState: AccountStateRepository.new,
              nostrClient: nostrClient,
              sharedPreferences: preferences,
              currentPubkey: () => _pubkey(1),
              signEvent:
                  ({
                    required kind,
                    required content,
                    required tags,
                    createdAt,
                  }) async => null,
              signer: () => dismissalSigner,
              stopwatchFactory: clock.stopwatch,
            );
            try {
              Object? failure;
              unawaited(
                timedRepository
                    .loadSubscribedHolders(
                      timeout: const Duration(milliseconds: 10),
                    )
                    .then(
                      (_) => fail('The pending walk must time out'),
                      onError: (Object error) {
                        failure = error;
                      },
                    ),
              );
              async.flushMicrotasks();
              expect(started.isCompleted, isTrue);
              expect(failure, isNull);
              async.elapse(const Duration(milliseconds: 10));
              expect(failure, isA<TimeoutException>());
              awards.complete(
                PagedQueryResult(
                  events: [
                    _awardEvent(
                      id: _eventId(702),
                      issuerPubkey: coordinate.pubkey,
                      definitionCoordinate: coordinate.value,
                      recipients: [_pubkey(10)],
                    ),
                  ],
                  isComplete: true,
                  pages: 1,
                ),
              );
              async.flushMicrotasks();
              expect(filters, hasLength(1));
            } finally {
              var disposed = false;
              unawaited(timedRepository.dispose().then((_) => disposed = true));
              async
                ..flushMicrotasks()
                ..elapse(Duration.zero);
              expect(disposed, isTrue);
            }
          });
        },
      );

      test(
        'accepted holder reads exclude malformed awarded pubkeys and retain legacy acceptance',
        () async {
          final coordinate = BadgeCoordinate(
            pubkey: _pubkey(2),
            identifier: 'daily',
          );
          final queriedAuthors = <String>[];
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.kinds!.contains(EventKind.badgeAward)) {
              return PagedQueryResult(
                events: [
                  _awardEvent(
                    id: _eventId(703),
                    issuerPubkey: coordinate.pubkey,
                    definitionCoordinate: coordinate.value,
                    recipients: [_pubkey(10), 'invalid-key'],
                  ),
                ],
                isComplete: true,
                pages: 1,
              );
            }
            if (filter.kinds!.contains(EventKind.profileBadges) ||
                filter.kinds!.contains(EventKind.badgeSet)) {
              queriedAuthors.addAll(filter.authors!);
            }
            if (filter.kinds!.contains(EventKind.badgeSet)) {
              return PagedQueryResult(
                events: [
                  _event(
                    id: _eventId(704),
                    pubkey: _pubkey(10),
                    kind: EventKind.badgeSet,
                    tags: [
                      ['d', 'profile_badges'],
                      ['a', coordinate.value],
                      ['e', _eventId(703)],
                    ],
                  ),
                ],
                isComplete: true,
                pages: 1,
              );
            }
            return const PagedQueryResult(
              events: [],
              isComplete: true,
              pages: 1,
            );
          });
          expect(await repository.loadAcceptedHolders(coordinate), {
            _pubkey(10),
          });
          expect(queriedAuthors, isNot(contains('invalid-key')));
        },
      );
    });

    group('subscription signing ownership', () {
      test(
        'a queued account switch cannot publish a completed subscription read',
        () async {
          var account = _pubkey(1);
          var signerCalls = 0;
          final pending = Completer<_SubscriptionRead>();
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              acceptRelayClosedWhenOthersAnswered: true,
            ),
          ).thenAnswer((_) => pending.future);
          final scoped = BadgeRepository(
            createAccountState: AccountStateRepository.new,
            nostrClient: nostrClient,
            signer: () => dismissalSigner,
            sharedPreferences: preferences,
            currentPubkey: () => account,
            signEvent:
                ({
                  required kind,
                  required content,
                  required tags,
                  createdAt,
                }) async {
                  signerCalls++;
                  return _event(
                    id: _eventId(705),
                    pubkey: account,
                    kind: kind,
                    tags: tags,
                  );
                },
          );
          addTearDown(scoped.dispose);
          final saving = scoped.setSubscription(
            BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily'),
            subscribed: true,
          );
          final rejected = expectLater(
            saving,
            throwsA(isA<BadgeReadIncompleteException>()),
          );
          // The read and signer start for A. The queued account change runs
          // before the asynchronous signer result reaches the publisher.
          final switching = pending.future.then((_) => account = _pubkey(3));
          pending.complete(_emptySubscriptionRead);
          await switching;
          await rejected;
          expect(signerCalls, 1);
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test(
        'a signer returning a different author cannot publish the snapshot',
        () async {
          final scoped = BadgeRepository(
            createAccountState: AccountStateRepository.new,
            nostrClient: nostrClient,
            signer: () => dismissalSigner,
            sharedPreferences: preferences,
            currentPubkey: () => _pubkey(1),
            signEvent:
                ({
                  required kind,
                  required content,
                  required tags,
                  createdAt,
                }) async => _event(
                  id: _eventId(706),
                  pubkey: _pubkey(3),
                  kind: kind,
                  tags: tags,
                ),
          );
          addTearDown(scoped.dispose);
          await expectLater(
            scoped.setSubscription(
              BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily'),
              subscribed: true,
            ),
            throwsA(isA<BadgeReadIncompleteException>()),
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      for (final boundary in [
        'account switch',
        'same account new session',
        'dispose',
      ]) {
        test(
          'does not begin publication after $boundary while signing',
          () async {
            var account = _pubkey(1);
            final sessions = StreamController<void>.broadcast();
            addTearDown(sessions.close);
            final signing = Completer<void>();
            final signed = Completer<Event?>();
            final scoped = BadgeRepository(
              createAccountState: AccountStateRepository.new,
              nostrClient: nostrClient,
              signer: () => dismissalSigner,
              sharedPreferences: preferences,
              currentPubkey: () => account,
              sessionChanges: sessions.stream,
              signEvent:
                  ({
                    required kind,
                    required content,
                    required tags,
                    createdAt,
                  }) {
                    signing.complete();
                    return signed.future;
                  },
            );
            final saving = scoped.setSubscription(
              BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily'),
              subscribed: true,
            );
            final rejected = expectLater(
              saving,
              throwsA(isA<BadgeReadIncompleteException>()),
            );
            await signing.future;
            switch (boundary) {
              case 'account switch':
                account = _pubkey(3);
              case 'same account new session':
                sessions.add(null);
                await pumpEventQueue();
              case 'dispose':
                await scoped.dispose();
            }
            signed.complete(
              _event(
                id: _eventId(704),
                pubkey: _pubkey(1),
                kind: EventKind.appSpecificData,
                tags: [
                  ['d', 'divine.badge_subscriptions'],
                  ['a', '30009:${_pubkey(2)}:daily'],
                ],
              ),
            );
            await rejected;
            verifyNever(() => nostrClient.publishEventAwaitOk(any()));
            if (boundary != 'dispose') await scoped.dispose();
          },
        );
      }
    });

    test('dispose closes the subscription change stream', () async {
      final done = repository.subscriptionChanges.isEmpty;

      await repository.dispose();

      expect(await done, isTrue);
    });

    test('subscriptions publish a public addressable event and sync', () async {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );

      final saved = await repository.setSubscription(
        coordinate,
        subscribed: true,
      );

      expect(saved, {coordinate});
      expect(lastSignedEvent()?.kind, EventKind.appSpecificData);
      expect(lastSignedEvent()?.tags, [
        ['d', 'divine.badge_subscriptions'],
        ['a', coordinate.value],
      ]);
      expect(await repository.loadSubscriptions(), {coordinate});

      final published = lastSignedEvent()!;
      when(
        () => nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer((_) async => [published]);
      final otherDevice = BadgeRepository(
        createAccountState: AccountStateRepository.new,
        nostrClient: nostrClient,
        signer: () => dismissalSigner,
        sharedPreferences: preferences,
        currentPubkey: () => _pubkey(1),
        signEvent:
            ({
              required kind,
              required content,
              required tags,
              createdAt,
            }) async => null,
      );
      expect(await otherDevice.loadSubscriptions(), {coordinate});
    });

    test('subscription mutation refuses a partial relay read', () async {
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: true,
          acceptRelayClosedWhenOthersAnswered: true,
        ),
      ).thenAnswer(
        (_) async => (events: <Event>[], timedOut: true, noRelays: false),
      );

      await expectLater(
        repository.setSubscription(
          BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily-diviner'),
          subscribed: true,
        ),
        throwsA(isA<BadgeReadIncompleteException>()),
      );
      verifyNever(() => nostrClient.publishEventAwaitOk(any()));
    });

    test('subscriptions prefer the newest event and can be removed', () async {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );
      final older = _event(
        id: _eventId(1),
        pubkey: _pubkey(1),
        kind: EventKind.appSpecificData,
        createdAt: 999,
        tags: [
          ['d', 'divine.badge_subscriptions'],
        ],
      );
      final newer = _event(
        id: _eventId(2),
        pubkey: _pubkey(1),
        kind: EventKind.appSpecificData,
        tags: [
          ['d', 'divine.badge_subscriptions'],
          ['a', coordinate.value],
        ],
      );
      when(
        () => nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer((_) async => [older, newer]);
      expect(await repository.loadSubscriptions(), {coordinate});

      await repository.setSubscription(coordinate, subscribed: true);
      when(
        () => nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer((_) async => [older]);
      expect(await repository.loadSubscriptions(), {coordinate});

      final sameSecondHigherId = _event(
        id: _eventId(900000),
        pubkey: _pubkey(1),
        kind: EventKind.appSpecificData,
        tags: [
          ['d', 'divine.badge_subscriptions'],
        ],
      );
      when(
        () => nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer((_) async => [sameSecondHigherId]);
      expect(await repository.loadSubscriptions(), {coordinate});

      expect(
        await repository.setSubscription(coordinate, subscribed: false),
        isEmpty,
      );
      expect(lastSignedEvent()?.tags, [
        ['d', 'divine.badge_subscriptions'],
      ]);
    });

    group('HTTP badge catalogue', () {
      late _MockFunnelcakeClient api;
      late BadgeRepository apiRepository;
      late Event daily;
      late String issuer;

      setUp(() {
        api = _MockFunnelcakeClient();
        daily = Event(
          _pubkey(2),
          EventKind.badgeDefinition,
          [
            ['d', 'daily'],
            ['name', 'Daily'],
            ['image', 'https://example.com/daily.png'],
          ],
          '',
          createdAt: 1000,
        )..sign(_eventId(102));
        issuer = daily.pubkey;
        _stubPagedReads(
          nostrClient,
          (_) async => PagedQueryResult(
            events: [
              _definitionEvent(pubkey: issuer, dTag: 'fallback', name: 'Relay'),
            ],
            isComplete: true,
            pages: 1,
          ),
        );
        apiRepository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
          signer: () => dismissalSigner,
          funnelcakeApiClient: api,
          stopwatchFactory: () => clock.stopwatch(),
        );
      });

      tearDown(() => apiRepository.dispose());

      test(
        'loads signed definitions over HTTP without querying relays',
        () async {
          when(
            () => api.getBadgeDefinitions(issuer: issuer),
          ).thenAnswer((_) async => BadgeDefinitionsResponse(badges: [daily]));
          final definitions = await apiRepository.loadDefinitionsByIssuers([
            'not-a-pubkey',
            issuer,
            issuer,
          ]);
          expect(definitions.single.name, 'Daily');
          expect(definitions.single.event.isSigned, isTrue);
          verify(() => api.getBadgeDefinitions(issuer: issuer)).called(1);
          verifyZeroInteractions(nostrClient);
        },
      );

      test('accepts an empty HTTP catalogue without querying relays', () async {
        when(
          () => api.getBadgeDefinitions(issuer: issuer),
        ).thenAnswer((_) async => const BadgeDefinitionsResponse(badges: []));
        expect(await apiRepository.loadDefinitionsByIssuers([issuer]), isEmpty);
        verifyZeroInteractions(nostrClient);
      });

      test('walks HTTP cursors and keeps the newest definition', () async {
        final newer = Event(
          issuer,
          EventKind.badgeDefinition,
          [
            ['d', 'daily'],
            ['name', 'Updated'],
          ],
          '',
          createdAt: 1001,
        )..sign(_eventId(102));
        when(() => api.getBadgeDefinitions(issuer: issuer)).thenAnswer(
          (_) async =>
              BadgeDefinitionsResponse(badges: [daily], nextCursor: 'more'),
        );
        when(
          () => api.getBadgeDefinitions(issuer: issuer, cursor: 'more'),
        ).thenAnswer((_) async => BadgeDefinitionsResponse(badges: [newer]));
        final definitions = await apiRepository.loadDefinitionsByIssuers([
          issuer,
        ]);
        expect(definitions.single.name, 'Updated');
        verifyZeroInteractions(nostrClient);
      });

      void stubFallback() {
        _stubPagedReads(
          nostrClient,
          (_) async => PagedQueryResult(
            events: [
              _definitionEvent(pubkey: issuer, dTag: 'fallback', name: 'Relay'),
            ],
            isComplete: true,
            pages: 1,
          ),
        );
      }

      testWidgets('bounds a stalled HTTP walk and stops further pages', (
        tester,
      ) async {
        final pending = Completer<BadgeDefinitionsResponse>();
        when(
          () => api.getBadgeDefinitions(issuer: issuer),
        ).thenAnswer((_) => pending.future);
        final loaded = apiRepository.loadDefinitionsByIssuers([issuer]);
        await tester.pump(const Duration(seconds: 15));
        expect((await loaded).single.name, 'Relay');
        pending.complete(
          BadgeDefinitionsResponse(badges: [daily], nextCursor: 'late'),
        );
        await tester.pump();
        verify(() => api.getBadgeDefinitions(issuer: issuer)).called(1);
        verifyNever(
          () => api.getBadgeDefinitions(issuer: issuer, cursor: 'late'),
        );
      });

      test(
        'discards HTTP pages when the budget expires before the next page',
        () {
          fakeAsync((async) {
            when(() => api.getBadgeDefinitions(issuer: issuer)).thenAnswer((_) {
              // Spend the entire walk budget before the first page resolves.
              async.elapseBlocking(const Duration(seconds: 15));
              return Future.value(
                BadgeDefinitionsResponse(badges: [daily], nextCursor: 'more'),
              );
            });
            when(
              () => api.getBadgeDefinitions(issuer: issuer, cursor: 'more'),
            ).thenAnswer(
              (_) async => BadgeDefinitionsResponse(badges: [daily]),
            );

            List<String>? identifiers;
            unawaited(
              apiRepository.loadDefinitionsByIssuers([issuer]).then((
                definitions,
              ) {
                identifiers = definitions
                    .map((definition) => definition.dTag)
                    .toList();
              }),
            );
            async.flushMicrotasks();

            expect(identifiers, ['fallback']);
            verify(() => api.getBadgeDefinitions(issuer: issuer)).called(1);
            verifyNever(
              () => api.getBadgeDefinitions(issuer: issuer, cursor: 'more'),
            );
            verify(
              () => nostrClient.readAllEvents(
                any(),
                timeout: const Duration(seconds: 10),
              ),
            ).called(1);
          });
        },
      );

      test('discards HTTP pages when a later request fails', () async {
        when(() => api.getBadgeDefinitions(issuer: issuer)).thenAnswer(
          (_) async =>
              BadgeDefinitionsResponse(badges: [daily], nextCursor: 'more'),
        );
        when(
          () => api.getBadgeDefinitions(issuer: issuer, cursor: 'more'),
        ).thenThrow(const FunnelcakeException('Second page unavailable'));
        final loaded = await apiRepository.loadDefinitionsByIssuers([issuer]);
        expect(loaded.single.dTag, 'fallback');
      });

      test('uses bounded relay fallback after HTTP fails', () async {
        when(
          () => api.getBadgeDefinitions(issuer: issuer),
        ).thenThrow(const FunnelcakeException('HTTP unavailable'));
        stubFallback();
        final definitions = await apiRepository.loadDefinitionsByIssuers([
          issuer,
        ]);
        expect(definitions.single.name, 'Relay');
        verify(
          () => nostrClient.readAllEvents(
            any(),
            timeout: const Duration(seconds: 10),
          ),
        ).called(1);
      });

      for (final invalid in [
        'wrong issuer',
        'tampered content',
        'unsigned',
        'malformed signature',
        'wrong kind',
      ]) {
        test('rejects $invalid API events before relay fallback', () async {
          final invalidEvent = Event.fromJson(daily.toJson());
          if (invalid == 'wrong issuer') {
            invalidEvent.tags = [
              ['d', 'daily'],
            ];
            final other = Event(
              _pubkey(3),
              EventKind.badgeDefinition,
              [
                ['d', 'daily'],
              ],
              '',
              createdAt: 1000,
            )..sign(_eventId(103));
            when(() => api.getBadgeDefinitions(issuer: issuer)).thenAnswer(
              (_) async => BadgeDefinitionsResponse(badges: [other]),
            );
          } else {
            if (invalid == 'tampered content') invalidEvent.content = 'forged';
            if (invalid == 'unsigned') invalidEvent.sig = '';
            if (invalid == 'malformed signature') invalidEvent.sig = 'z' * 128;
            final event = invalid == 'wrong kind'
                ? (Event(
                    issuer,
                    1,
                    [
                      ['d', 'daily'],
                    ],
                    '',
                    createdAt: 1000,
                  )..sign(_eventId(102)))
                : invalidEvent;
            when(() => api.getBadgeDefinitions(issuer: issuer)).thenAnswer(
              (_) async => BadgeDefinitionsResponse(badges: [event]),
            );
          }
          stubFallback();
          final definitions = await apiRepository.loadDefinitionsByIssuers([
            issuer,
          ]);
          expect(definitions.single.name, 'Relay');
        });
      }

      test('discards a partial HTTP walk when the cursor repeats', () async {
        when(() => api.getBadgeDefinitions(issuer: issuer)).thenAnswer(
          (_) async =>
              BadgeDefinitionsResponse(badges: [daily], nextCursor: 'same'),
        );
        when(
          () => api.getBadgeDefinitions(issuer: issuer, cursor: 'same'),
        ).thenAnswer(
          (_) async =>
              const BadgeDefinitionsResponse(badges: [], nextCursor: 'same'),
        );
        stubFallback();
        final definitions = await apiRepository.loadDefinitionsByIssuers([
          issuer,
        ]);
        expect(definitions.single.dTag, 'fallback');
      });
    });

    test('loads the latest definitions from curated issuers', () async {
      final issuer = _pubkey(2);
      final secondIssuer = _pubkey(3);
      _stubPagedReads(nostrClient, (invocation) async {
        final filter = invocation.positionalArguments.single as Filter;
        final author = filter.authors!.single;
        return PagedQueryResult(
          events: author == issuer
              ? [
                  _definitionEvent(
                    pubkey: issuer,
                    dTag: 'daily',
                    name: 'Old name',
                    id: _eventId(10),
                    createdAt: 900,
                  ),
                  _definitionEvent(
                    pubkey: issuer,
                    dTag: 'daily',
                    name: 'Daily',
                    id: _eventId(11),
                  ),
                ]
              : [
                  _definitionEvent(
                    pubkey: secondIssuer,
                    dTag: 'weekly',
                    name: 'Weekly',
                    id: _eventId(12),
                  ),
                ],
          isComplete: true,
          pages: 1,
        );
      });

      final definitions = await repository.loadDefinitionsByIssuers([
        'not-a-pubkey',
        issuer,
        issuer,
        secondIssuer,
      ]);

      expect(definitions.map((definition) => definition.name), [
        'Daily',
        'Weekly',
      ]);
      verify(
        () => nostrClient.readAllEvents(any(), timeout: any(named: 'timeout')),
      ).called(2);
    });

    test('rejects an incomplete curated definition walk', () async {
      _stubPagedReads(
        nostrClient,
        (_) async =>
            const PagedQueryResult(events: [], isComplete: false, pages: 1),
      );

      await expectLater(
        repository.loadDefinitionsByIssuers([_pubkey(2)]),
        throwsA(isA<BadgeReadIncompleteException>()),
      );
    });

    test('reads curated definitions from the public relay', () async {
      final publicRepository = BadgeRepository(
        createAccountState: AccountStateRepository.new,
        nostrClient: nostrClient,
        signer: () => dismissalSigner,
        sharedPreferences: preferences,
        currentPubkey: () => null,
        signEvent:
            ({
              required kind,
              required content,
              required tags,
              createdAt,
            }) async => null,
        definitionRelayUrl: 'wss://relay.example',
      );
      when(
        () => nostrClient.readAllEvents(
          any(),
          tempRelays: ['wss://relay.example'],
          timeout: const Duration(seconds: 10),
        ),
      ).thenAnswer(
        (_) async => PagedQueryResult(
          events: [
            _definitionEvent(pubkey: _pubkey(2), dTag: 'daily', name: 'Daily'),
          ],
          isComplete: true,
          pages: 1,
        ),
      );

      final definitions = await publicRepository.loadDefinitionsByIssuers([
        _pubkey(2),
      ]);

      expect(definitions.single.dTag, 'daily');
      verify(
        () => nostrClient.readAllEvents(
          any(),
          tempRelays: ['wss://relay.example'],
          timeout: const Duration(seconds: 10),
        ),
      ).called(1);
    });

    group('withoutHiddenPubkeys', () {
      test('drops hidden accounts and keeps the order', () {
        final filtering = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
          isHiddenPubkey: (pubkey) => pubkey == _pubkey(11),
        );

        expect(
          filtering.withoutHiddenPubkeys([
            _pubkey(12),
            _pubkey(11),
            _pubkey(10),
          ]),
          [_pubkey(12), _pubkey(10)],
        );
      });

      test('keeps every account without a hidden-account reader', () {
        expect(repository.withoutHiddenPubkeys([_pubkey(10)]), [_pubkey(10)]);
      });
    });

    group('loadSubscribedHolders', () {
      test('does not wait for the own relay list, unlike a save', () async {
        final forDisplay = <bool>[];
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: true,
            acceptRelayClosedWhenOthersAnswered: true,
          ),
        ).thenAnswer((_) async {
          forDisplay.add(NostrClient.isReadingForDisplay);
          return (events: <Event>[], timedOut: false, noRelays: false);
        });

        await repository.loadSubscribedHolders();
        await repository.setSubscription(
          BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily'),
          subscribed: true,
        );

        expect(forDisplay, equals([true, false]));
      });

      group('verified empty session', () {
        void deferRead(Completer<_SubscriptionRead> pending) {
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              acceptRelayClosedWhenOthersAnswered: true,
            ),
          ).thenAnswer((_) => pending.future);
        }

        Event subscription() => _event(
          id: _eventId(700),
          pubkey: _pubkey(1),
          kind: EventKind.appSpecificData,
          tags: [
            ['d', 'divine.badge_subscriptions'],
            ['a', '30009:${_pubkey(2)}:daily'],
          ],
        );

        test(
          'returns verified empty immediately and deduplicates revalidation',
          () async {
            await repository.loadSubscribedHolders();
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = 0;
            final first = repository.loadSubscribedHolders().then(
              (_) => completed++,
            );
            final second = repository.loadSubscribedHolders().then(
              (_) => completed++,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await Future.wait([first, second]);
            expect(completedBeforeRead, 2);
            verify(
              () => nostrClient.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: true,
                acceptRelayClosedWhenOthersAnswered: true,
              ),
            ).called(2);
          },
        );

        test('a partial read cannot seed the empty shortcut', () async {
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              acceptRelayClosedWhenOthersAnswered: true,
            ),
          ).thenAnswer(
            (_) async => (events: <Event>[], timedOut: true, noRelays: false),
          );
          await expectLater(
            repository.loadSubscribedHolders(),
            throwsA(isA<BadgeReadIncompleteException>()),
          );
          final pending = Completer<_SubscriptionRead>();
          deferRead(pending);
          var completed = false;
          final retry = repository.loadSubscribedHolders().then(
            (_) => completed = true,
          );
          await pumpEventQueue();
          final completedBeforeRead = completed;
          pending.complete(_emptySubscriptionRead);
          await retry;
          expect(completedBeforeRead, isFalse);
        });

        test(
          'background read failure revokes the shortcut without emitting a refresh',
          () async {
            final changes = <void>[];
            final listener = repository.subscriptionChanges.listen(changes.add);
            addTearDown(listener.cancel);
            await repository.loadSubscribedHolders();
            final revalidation = Completer<_SubscriptionRead>();
            deferRead(revalidation);
            var completed = false;
            final cached = repository.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeFailure = completed;
            revalidation.completeError(
              const BadgeReadIncompleteException('relay unavailable'),
            );
            await cached;
            await pumpEventQueue();
            final retryRead = Completer<_SubscriptionRead>();
            deferRead(retryRead);
            var retried = false;
            final retry = repository.loadSubscribedHolders().then(
              (_) => retried = true,
            );
            await pumpEventQueue();
            final retriedBeforeRead = retried;
            retryRead.complete(_emptySubscriptionRead);
            await retry;
            expect(completedBeforeFailure, isTrue);
            expect(retriedBeforeRead, isFalse);
            expect(changes, isEmpty);
          },
        );

        test(
          'foreground discovery after a failed recheck returns holders without a refresh',
          () async {
            final changes = <void>[];
            final listener = repository.subscriptionChanges.listen(changes.add);
            addTearDown(listener.cancel);
            await repository.loadSubscribedHolders();
            final revalidation = Completer<_SubscriptionRead>();
            deferRead(revalidation);
            await repository.loadSubscribedHolders();
            revalidation.completeError(
              const BadgeReadIncompleteException('relay unavailable'),
            );
            await pumpEventQueue();
            final coordinate = '30009:${_pubkey(2)}:daily';
            when(
              () => nostrClient.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: true,
                acceptRelayClosedWhenOthersAnswered: true,
              ),
            ).thenAnswer(
              (_) async =>
                  (events: [subscription()], timedOut: false, noRelays: false),
            );
            _stubPagedReads(nostrClient, (call) async {
              final filter = call.positionalArguments.single as Filter;
              return PagedQueryResult(
                events: switch (filter.kinds?.single) {
                  EventKind.badgeAward => [
                    _event(
                      id: _eventId(710),
                      pubkey: _pubkey(2),
                      kind: EventKind.badgeAward,
                      tags: [
                        ['a', coordinate],
                        ['p', _pubkey(3)],
                      ],
                    ),
                  ],
                  EventKind.profileBadges => [
                    _event(
                      id: _eventId(711),
                      pubkey: _pubkey(3),
                      kind: EventKind.profileBadges,
                      tags: [
                        ['a', coordinate],
                        ['e', _eventId(710)],
                      ],
                    ),
                  ],
                  _ => <Event>[],
                },
                isComplete: true,
                pages: 1,
              );
            });
            expect(await repository.loadSubscribedHolders(), {_pubkey(3)});
            await pumpEventQueue();
            expect(changes, isEmpty);
          },
        );

        test(
          'repeated slow reads notify only the first undelivered discovery',
          () async {
            final changes = <void>[];
            final listener = repository.subscriptionChanges.listen(changes.add);
            addTearDown(listener.cancel);
            final positive = (
              events: [subscription()],
              timedOut: false,
              noRelays: false,
            );
            _stubPagedReads(
              nostrClient,
              (_) async => const PagedQueryResult(
                events: [],
                isComplete: true,
                pages: 1,
              ),
            );
            for (var attempt = 0; attempt < 3; attempt++) {
              final pending = Completer<_SubscriptionRead>();
              deferRead(pending);
              await expectLater(
                repository.loadSubscribedHolders(timeout: Duration.zero),
                throwsA(isA<TimeoutException>()),
              );
              pending.complete(positive);
              await pumpEventQueue();
              expect(changes, hasLength(1));
            }
          },
        );

        test(
          'subscribed badges with zero holders are not an absence proof',
          () async {
            when(
              () => nostrClient.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: true,
                acceptRelayClosedWhenOthersAnswered: true,
              ),
            ).thenAnswer(
              (_) async =>
                  (events: [subscription()], timedOut: false, noRelays: false),
            );
            _stubPagedReads(
              nostrClient,
              (_) async => const PagedQueryResult(
                events: [],
                isComplete: true,
                pages: 1,
              ),
            );
            expect(await repository.loadSubscribedHolders(), isEmpty);
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final next = repository.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await next;
            expect(completedBeforeRead, isFalse);
          },
        );

        test(
          'newly observed subscriptions invalidate an empty proof and notify once',
          () async {
            await repository.loadSubscribedHolders();
            final changes = <void>[];
            final listener = repository.subscriptionChanges.listen(changes.add);
            addTearDown(listener.cancel);
            when(
              () => nostrClient.queryEvents(
                any(),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((_) async => [subscription()]);
            expect(await repository.loadSubscriptions(), isNotEmpty);
            expect(await repository.loadSubscriptions(), isNotEmpty);
            await pumpEventQueue();
            _stubPagedReads(
              nostrClient,
              (_) async => const PagedQueryResult(
                events: [],
                isComplete: true,
                pages: 1,
              ),
            );
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final next = repository.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await next;
            expect(completedBeforeRead, isFalse);
            expect(changes, hasLength(1));
          },
        );

        test(
          'eventless reads cannot forget a known signed subscription',
          () async {
            when(
              () => nostrClient.queryEvents(
                any(),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((_) async => [subscription()]);
            await repository.loadSubscriptions();
            _stubPagedReads(
              nostrClient,
              (_) async => const PagedQueryResult(
                events: [],
                isComplete: true,
                pages: 1,
              ),
            );
            expect(await repository.loadSubscribedHolders(), isEmpty);
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final next = repository.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await next;
            expect(completedBeforeRead, isFalse);
            verify(
              () => nostrClient.readAllEvents(
                any(),
                timeout: any(named: 'timeout'),
              ),
            ).called(2);
          },
        );

        test('local edits preserve the newest observed signed list', () async {
          when(
            () => nostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async => [subscription()]);
          await repository.loadSubscriptions();
          final added = BadgeCoordinate(
            pubkey: _pubkey(3),
            identifier: 'weekly',
          );
          final saved = await repository.setSubscription(
            added,
            subscribed: true,
          );
          expect(saved, {
            BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily'),
            added,
          });
          expect(
            lastSignedEvent()!.tags,
            contains(equals(['a', '30009:${_pubkey(2)}:daily'])),
          );
          expect(lastSignedEvent()!.tags, contains(equals(['a', added.value])));
        });

        test(
          'an older empty result cannot overwrite a newly observed subscription',
          () async {
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            final oldRead = repository.loadSubscribedHolders();
            _stubPagedReads(
              nostrClient,
              (_) async => const PagedQueryResult(
                events: [],
                isComplete: true,
                pages: 1,
              ),
            );
            when(
              () => nostrClient.queryEvents(
                any(),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((_) async => [subscription()]);
            await repository.loadSubscriptions();
            pending.complete(_emptySubscriptionRead);
            expect(await oldRead, isEmpty);
            verify(
              () => nostrClient.readAllEvents(
                any(),
                timeout: any(named: 'timeout'),
              ),
            ).called(1);
            final nextRead = Completer<_SubscriptionRead>();
            deferRead(nextRead);
            var completed = false;
            final next = repository.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            nextRead.complete(_emptySubscriptionRead);
            await next;
            expect(completedBeforeRead, isFalse);
          },
        );

        test(
          'an empty read after the caller deadline cannot seed a shortcut',
          () async {
            final late = Completer<_SubscriptionRead>();
            deferRead(late);
            await expectLater(
              repository.loadSubscribedHolders(timeout: Duration.zero),
              throwsA(isA<TimeoutException>()),
            );
            late.complete(_emptySubscriptionRead);
            await pumpEventQueue();
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final retry = repository.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await retry;
            expect(completedBeforeRead, isFalse);
          },
        );

        test(
          'local edits revoke the shortcut before publication completes',
          () async {
            await repository.loadSubscribedHolders();
            final publishing = Completer<PublishOutcome>();
            when(
              () => nostrClient.publishEventAwaitOk(any()),
            ).thenAnswer((_) => publishing.future);
            final edit = repository.setSubscription(
              BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily'),
              subscribed: true,
            );
            await pumpEventQueue();
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final load = repository.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await load;
            final nextRead = Completer<_SubscriptionRead>();
            deferRead(nextRead);
            var nextCompleted = false;
            final next = repository.loadSubscribedHolders().then(
              (_) => nextCompleted = true,
            );
            await pumpEventQueue();
            final completedDuringEdit = nextCompleted;
            nextRead.complete(_emptySubscriptionRead);
            await next;
            publishing.complete(_acceptedPublishOutcome(lastSignedEvent()!));
            await edit;
            expect(completedBeforeRead, isFalse);
            expect(completedDuringEdit, isFalse);
          },
        );

        test(
          'an old account read cannot warm or invalidate the successor',
          () async {
            var account = _pubkey(1);
            final scoped = BadgeRepository(
              createAccountState: AccountStateRepository.new,
              nostrClient: nostrClient,
              signer: () => dismissalSigner,
              sharedPreferences: preferences,
              currentPubkey: () => account,
              signEvent:
                  ({
                    required kind,
                    required content,
                    required tags,
                    createdAt,
                  }) async => null,
            );
            addTearDown(scoped.dispose);
            await scoped.loadSubscribedHolders();
            final oldPending = Completer<_SubscriptionRead>();
            deferRead(oldPending);
            final oldCached = scoped.loadSubscribedHolders();
            await pumpEventQueue();
            account = _pubkey(3);
            when(
              () => nostrClient.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: true,
                acceptRelayClosedWhenOthersAnswered: true,
              ),
            ).thenAnswer((_) async => _emptySubscriptionRead);
            await scoped.loadSubscribedHolders();
            oldPending.completeError(
              const BadgeReadIncompleteException('old account unavailable'),
            );
            await oldCached;
            await pumpEventQueue();
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final current = scoped.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await current;
            expect(completedBeforeRead, isTrue);
          },
        );

        test(
          'an old account edit cannot revoke the successor empty proof',
          () async {
            var account = _pubkey(1);
            final scoped = BadgeRepository(
              createAccountState: AccountStateRepository.new,
              nostrClient: nostrClient,
              signer: () => dismissalSigner,
              sharedPreferences: preferences,
              currentPubkey: () => account,
              signEvent:
                  ({
                    required kind,
                    required content,
                    required tags,
                    createdAt,
                  }) async => _event(
                    id: _eventId(701),
                    pubkey: account,
                    kind: kind,
                    tags: tags,
                    createdAt: createdAt ?? 1000,
                  ),
            );
            addTearDown(scoped.dispose);
            await scoped.loadSubscribedHolders();
            final publishing = Completer<PublishOutcome>();
            Event? published;
            when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
              call,
            ) {
              published = call.positionalArguments.single as Event;
              return publishing.future;
            });
            final edit = scoped.setSubscription(
              BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily'),
              subscribed: true,
            );
            await pumpEventQueue();
            account = _pubkey(3);
            await scoped.loadSubscribedHolders();
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final current = scoped.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final beforeOldEdit = completed;
            pending.complete(_emptySubscriptionRead);
            await current;
            publishing.complete(_acceptedPublishOutcome(published!));
            await edit;
            final nextRead = Completer<_SubscriptionRead>();
            deferRead(nextRead);
            var nextCompleted = false;
            final next = scoped.loadSubscribedHolders().then(
              (_) => nextCompleted = true,
            );
            await pumpEventQueue();
            final afterOldEdit = nextCompleted;
            nextRead.complete(_emptySubscriptionRead);
            await next;
            expect(beforeOldEdit, isTrue);
            expect(afterOldEdit, isTrue);
          },
        );

        test(
          'a session reset rejects an in-flight absence proof for the same account',
          () async {
            final resets = StreamController<void>.broadcast();
            addTearDown(resets.close);
            final scoped = BadgeRepository(
              createAccountState: AccountStateRepository.new,
              nostrClient: nostrClient,
              signer: () => dismissalSigner,
              sharedPreferences: preferences,
              currentPubkey: () => _pubkey(1),
              signEvent:
                  ({
                    required kind,
                    required content,
                    required tags,
                    createdAt,
                  }) async => null,
              sessionChanges: resets.stream,
            );
            addTearDown(scoped.dispose);
            final oldRead = Completer<_SubscriptionRead>();
            deferRead(oldRead);
            final rejected = expectLater(
              scoped.loadSubscribedHolders(),
              throwsA(isA<BadgeReadIncompleteException>()),
            );
            resets.add(null);
            await pumpEventQueue();
            oldRead.complete(_emptySubscriptionRead);
            await rejected;
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final current = scoped.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await current;
            expect(completedBeforeRead, isFalse);
          },
        );

        test(
          'late timed-out discovery revokes a newer eventless empty proof',
          () async {
            await repository.loadSubscribedHolders();
            final late = Completer<_SubscriptionRead>();
            deferRead(late);
            await repository.loadSubscribedHolders(timeout: Duration.zero);
            await pumpEventQueue();
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final current = repository.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await current;
            final changes = <void>[];
            final listener = repository.subscriptionChanges.listen(changes.add);
            addTearDown(listener.cancel);
            late.complete((
              events: [subscription()],
              timedOut: false,
              noRelays: false,
            ));
            await pumpEventQueue();
            _stubPagedReads(
              nostrClient,
              (_) async => const PagedQueryResult(
                events: [],
                isComplete: true,
                pages: 1,
              ),
            );
            final nextRead = Completer<_SubscriptionRead>();
            deferRead(nextRead);
            var nextCompleted = false;
            final next = repository.loadSubscribedHolders().then(
              (_) => nextCompleted = true,
            );
            await pumpEventQueue();
            final completedBeforeRevalidation = nextCompleted;
            nextRead.complete(_emptySubscriptionRead);
            await next;
            expect(completedBeforeRead, isFalse);
            expect(completedBeforeRevalidation, isFalse);
            expect(changes, hasLength(1));
            final laterRead = Completer<_SubscriptionRead>();
            deferRead(laterRead);
            var laterCompleted = false;
            final later = repository.loadSubscribedHolders().then(
              (_) => laterCompleted = true,
            );
            await pumpEventQueue();
            final completedBeforeLaterRead = laterCompleted;
            laterRead.complete(_emptySubscriptionRead);
            await later;
            expect(completedBeforeLaterRead, isFalse);
          },
        );

        for (final (emptyCreatedAt, emptyId) in [(2000, 702), (1000, 699)]) {
          test(
            'a newer signed empty list supersedes a late old subscription: $emptyCreatedAt/$emptyId',
            () async {
              await repository.loadSubscribedHolders();
              final late = Completer<_SubscriptionRead>();
              deferRead(late);
              await repository.loadSubscribedHolders(timeout: Duration.zero);
              await pumpEventQueue();
              final empty = _event(
                id: _eventId(emptyId),
                pubkey: _pubkey(1),
                kind: EventKind.appSpecificData,
                createdAt: emptyCreatedAt,
                tags: [
                  ['d', 'divine.badge_subscriptions'],
                ],
              );
              when(
                () => nostrClient.queryEventsDetailed(
                  any(),
                  requireAllRelaysSettled: true,
                  acceptRelayClosedWhenOthersAnswered: true,
                ),
              ).thenAnswer(
                (_) async =>
                    (events: [empty], timedOut: false, noRelays: false),
              );
              await repository.loadSubscribedHolders();
              final changes = <void>[];
              final listener = repository.subscriptionChanges.listen(
                changes.add,
              );
              addTearDown(listener.cancel);
              late.complete((
                events: [subscription()],
                timedOut: false,
                noRelays: false,
              ));
              await pumpEventQueue();
              final pending = Completer<_SubscriptionRead>();
              deferRead(pending);
              var completed = false;
              final next = repository.loadSubscribedHolders().then(
                (_) => completed = true,
              );
              await pumpEventQueue();
              final completedBeforeRead = completed;
              pending.complete(_emptySubscriptionRead);
              await next;
              expect(completedBeforeRead, isTrue);
              expect(changes, isEmpty);
            },
          );
        }

        test(
          'switching accounts during holder reads rejects the old holder result',
          () async {
            var account = _pubkey(1);
            final scoped = BadgeRepository(
              createAccountState: AccountStateRepository.new,
              nostrClient: nostrClient,
              signer: () => dismissalSigner,
              sharedPreferences: preferences,
              currentPubkey: () => account,
              signEvent:
                  ({
                    required kind,
                    required content,
                    required tags,
                    createdAt,
                  }) async => null,
            );
            addTearDown(scoped.dispose);
            when(
              () => nostrClient.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: true,
                acceptRelayClosedWhenOthersAnswered: true,
              ),
            ).thenAnswer(
              (_) async =>
                  (events: [subscription()], timedOut: false, noRelays: false),
            );
            final holders = Completer<PagedQueryResult>();
            when(
              () => nostrClient.readAllEvents(
                any(),
                timeout: any(named: 'timeout'),
              ),
            ).thenAnswer((_) => holders.future);
            final rejected = expectLater(
              scoped.loadSubscribedHolders(),
              throwsA(isA<BadgeReadIncompleteException>()),
            );
            await pumpEventQueue();
            account = _pubkey(3);
            holders.complete(
              const PagedQueryResult(events: [], isComplete: true, pages: 1),
            );
            await rejected;
          },
        );

        test(
          'an obsolete background failure cannot revoke a newer absence proof',
          () async {
            await repository.loadSubscribedHolders();
            final obsolete = Completer<_SubscriptionRead>();
            deferRead(obsolete);
            await repository.loadSubscribedHolders();
            when(
              () => nostrClient.queryEvents(
                any(),
                useCache: any(named: 'useCache'),
              ),
            ).thenAnswer((_) async => [subscription()]);
            await repository.loadSubscriptions();
            when(
              () => nostrClient.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: true,
                acceptRelayClosedWhenOthersAnswered: true,
              ),
            ).thenAnswer(
              (_) async => (
                events: [
                  _event(
                    id: _eventId(703),
                    pubkey: _pubkey(1),
                    kind: EventKind.appSpecificData,
                    createdAt: 2000,
                    tags: [
                      ['d', 'divine.badge_subscriptions'],
                    ],
                  ),
                ],
                timedOut: false,
                noRelays: false,
              ),
            );
            await repository.loadSubscribedHolders();
            obsolete.completeError(
              const BadgeReadIncompleteException('obsolete failure'),
            );
            await pumpEventQueue();
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            var completed = false;
            final cached = repository.loadSubscribedHolders().then(
              (_) => completed = true,
            );
            await pumpEventQueue();
            final completedBeforeRead = completed;
            pending.complete(_emptySubscriptionRead);
            await cached;
            expect(completedBeforeRead, isTrue);
          },
        );

        test(
          'disposing during revalidation observes late errors without notification',
          () async {
            await repository.loadSubscribedHolders();
            final pending = Completer<_SubscriptionRead>();
            deferRead(pending);
            final cached = repository.loadSubscribedHolders();
            await pumpEventQueue();
            await repository.dispose();
            pending.completeError(
              const BadgeReadIncompleteException('disposed read'),
            );
            await cached;
            await pumpEventQueue();
          },
        );
      });

      test('is empty without a signed-in account', () async {
        final signedOut = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => null,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );

        expect(await signedOut.loadSubscribedHolders(), isEmpty);
        verifyNever(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        );
      });

      test('fails rather than reading a timed-out subscription list as '
          'empty', () async {
        // Following falls back to direct follows on an error; an empty set
        // would instead hide the subscription without a trace.
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: true,
            acceptRelayClosedWhenOthersAnswered: true,
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: true, noRelays: false),
        );

        await expectLater(
          repository.loadSubscribedHolders(),
          throwsA(isA<BadgeReadIncompleteException>()),
        );
      });

      test(
        'bounds concurrent holder walks and stops scheduling after timeout',
        () {
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              acceptRelayClosedWhenOthersAnswered: true,
            ),
          ).thenAnswer(
            (_) async => (
              events: [
                _event(
                  id: _eventId(1),
                  pubkey: _pubkey(1),
                  kind: EventKind.appSpecificData,
                  tags: [
                    ['d', 'divine.badge_subscriptions'],
                    for (var i = 0; i < 6; i++)
                      [
                        'a',
                        BadgeCoordinate(
                          pubkey: _pubkey(2),
                          identifier: 'badge-$i',
                        ).value,
                      ],
                  ],
                ),
              ],
              timedOut: false,
              noRelays: false,
            ),
          );
          final pending = Completer<PagedQueryResult>();
          var reads = 0;
          _stubPagedReads(nostrClient, (_) {
            reads++;
            return pending.future;
          });
          fakeAsync((async) {
            final timedRepository = BadgeRepository(
              createAccountState: AccountStateRepository.new,
              nostrClient: nostrClient,
              sharedPreferences: preferences,
              currentPubkey: () => _pubkey(1),
              signEvent:
                  ({
                    required kind,
                    required content,
                    required tags,
                    createdAt,
                  }) async => null,
              signer: () => dismissalSigner,
              stopwatchFactory: clock.stopwatch,
            );
            try {
              Object? failure;
              unawaited(
                timedRepository
                    .loadSubscribedHolders(
                      timeout: const Duration(milliseconds: 10),
                    )
                    .then(
                      (_) => fail('The pending walk must time out'),
                      onError: (Object error) {
                        failure = error;
                      },
                    ),
              );
              async.flushMicrotasks();
              expect(reads, 2);
              expect(failure, isNull);
              async.elapse(const Duration(milliseconds: 10));
              expect(failure, isA<TimeoutException>());
              expect(reads, 2);
              pending.complete(
                const PagedQueryResult(events: [], isComplete: true, pages: 1),
              );
              async.flushMicrotasks();
              expect(reads, 2);
            } finally {
              var disposed = false;
              unawaited(timedRepository.dispose().then((_) => disposed = true));
              async
                ..flushMicrotasks()
                ..elapse(Duration.zero);
              expect(disposed, isTrue);
            }
          });
        },
      );

      test('unions the accepted holders of every subscribed badge', () async {
        final daily = BadgeCoordinate(
          pubkey: _pubkey(2),
          identifier: 'daily-diviner',
        );
        final weekly = BadgeCoordinate(
          pubkey: _pubkey(2),
          identifier: 'weekly-diviner',
        );
        final holderOf = {
          daily.value: [_pubkey(10), _pubkey(11)],
          weekly.value: [_pubkey(11), _pubkey(12)],
        };
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: true,
            acceptRelayClosedWhenOthersAnswered: true,
          ),
        ).thenAnswer(
          (_) async => (
            events: [
              _event(
                id: _eventId(1),
                pubkey: _pubkey(1),
                kind: EventKind.appSpecificData,
                tags: [
                  ['d', 'divine.badge_subscriptions'],
                  ['a', daily.value],
                  ['a', weekly.value],
                ],
              ),
            ],
            timedOut: false,
            noRelays: false,
          ),
        );
        _stubPagedReads(nostrClient, (invocation) async {
          final filter = invocation.positionalArguments.single as Filter;
          if (filter.kinds?.contains(EventKind.badgeAward) == true) {
            final badge = filter.a!.single;
            return PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(badge == daily.value ? 100 : 101),
                  issuerPubkey: _pubkey(2),
                  definitionCoordinate: badge,
                  recipients: holderOf[badge]!,
                ),
              ],
              isComplete: true,
              pages: 1,
            );
          }
          if (filter.kinds?.contains(EventKind.profileBadges) == true) {
            return PagedQueryResult(
              events: [
                for (final pubkey in filter.authors ?? const <String>[])
                  _profileBadgesEvent(
                    id: _eventId(
                      500 +
                          [
                            _pubkey(10),
                            _pubkey(11),
                            _pubkey(12),
                          ].indexOf(pubkey),
                    ),
                    pubkey: pubkey,
                    tags: [
                      for (final entry in holderOf.entries)
                        if (entry.value.contains(pubkey)) ...[
                          ['a', entry.key],
                          ['e', _eventId(entry.key == daily.value ? 100 : 101)],
                        ],
                    ],
                  ),
              ],
              isComplete: true,
              pages: 1,
            );
          }
          return const PagedQueryResult(events: [], isComplete: true, pages: 1);
        });

        expect(await repository.loadSubscribedHolders(), {
          _pubkey(10),
          _pubkey(11),
          _pubkey(12),
        });
      });
    });

    test(
      'accepted holders include recipients beyond a 200-event page',
      () async {
        final coordinate = BadgeCoordinate(
          pubkey: _pubkey(2),
          identifier: 'daily-diviner',
        );
        final recipients = [for (var i = 10; i < 215; i++) _pubkey(i)];
        _stubPagedReads(nostrClient, (invocation) async {
          final filter = invocation.positionalArguments.single as Filter;
          if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
            return const PagedQueryResult(
              events: [],
              isComplete: true,
              pages: 1,
            );
          }
          if (filter.kinds?.contains(EventKind.profileBadges) == true) {
            return PagedQueryResult(
              events: [
                for (final pubkey in filter.authors ?? const <String>[])
                  _profileBadgesEvent(
                    id: _eventId(500 + recipients.indexOf(pubkey)),
                    pubkey: pubkey,
                    tags: [
                      ['a', coordinate.value],
                      ['e', _eventId(100 + recipients.indexOf(pubkey))],
                    ],
                  ),
              ],
              isComplete: true,
              pages: 1,
            );
          }
          if (filter.kinds?.contains(EventKind.badgeSet) == true) {
            return const PagedQueryResult(
              events: [],
              isComplete: true,
              pages: 1,
            );
          }
          return PagedQueryResult(
            events: [
              for (var i = 0; i < recipients.length; i++)
                _awardEvent(
                  id: _eventId(i + 100),
                  issuerPubkey: coordinate.pubkey,
                  definitionCoordinate: coordinate.value,
                  recipients: [recipients[i]],
                ),
            ],
            isComplete: true,
            pages: 2,
          );
        });
        final holders = await repository.loadAcceptedHolders(coordinate);

        expect(holders, recipients.toSet());
      },
    );

    test('accepted holders ignore awards and revocations the issuer did not '
        'sign', () async {
      // The relay filters on authors, but a relay that ignores the filter
      // must not let a stranger add holders to a curated badge or revoke
      // real ones.
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );
      _stubPagedReads(nostrClient, (invocation) async {
        final filter = invocation.positionalArguments.single as Filter;
        if (filter.kinds?.contains(EventKind.badgeAward) == true) {
          return PagedQueryResult(
            events: [
              _awardEvent(
                id: _eventId(100),
                issuerPubkey: coordinate.pubkey,
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(10)],
              ),
              _awardEvent(
                id: _eventId(101),
                issuerPubkey: _pubkey(3),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(11)],
              ),
            ],
            isComplete: true,
            pages: 1,
          );
        }
        if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
          return PagedQueryResult(
            events: [
              _event(
                id: _eventId(200),
                pubkey: _pubkey(3),
                kind: EventKind.eventDeletion,
                tags: [
                  ['e', _eventId(100)],
                ],
              ),
            ],
            isComplete: true,
            pages: 1,
          );
        }
        if (filter.kinds?.contains(EventKind.profileBadges) == true) {
          return PagedQueryResult(
            events: [
              for (final pubkey in filter.authors ?? const <String>[])
                _profileBadgesEvent(
                  id: _eventId(
                    500 +
                        [_pubkey(10), _pubkey(11), _pubkey(12)].indexOf(pubkey),
                  ),
                  pubkey: pubkey,
                  tags: [
                    ['a', coordinate.value],
                    ['e', _eventId(pubkey == _pubkey(10) ? 100 : 101)],
                  ],
                ),
            ],
            isComplete: true,
            pages: 1,
          );
        }
        return const PagedQueryResult(events: [], isComplete: true, pages: 1);
      });

      expect(await repository.loadAcceptedHolders(coordinate), {_pubkey(10)});
    });

    test('Explore definitions ignore events the issuer did not sign', () async {
      _stubPagedReads(
        nostrClient,
        (_) async => PagedQueryResult(
          events: [
            _event(
              id: _eventId(300),
              pubkey: _pubkey(3),
              kind: EventKind.badgeDefinition,
              tags: [
                ['d', 'lookalike'],
                ['name', 'Lookalike'],
              ],
            ),
          ],
          isComplete: true,
          pages: 1,
        ),
      );

      expect(await repository.loadDefinitionsByIssuers([_pubkey(2)]), isEmpty);
    });

    test('accepted holders leave out accounts hidden for the viewer', () async {
      // Blocked, muted and platform-blocklisted accounts stay out of this
      // public list and its follow buttons, as they do in other user lists.
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );
      final viewer = BadgeRepository(
        createAccountState: AccountStateRepository.new,
        nostrClient: nostrClient,
        signer: () => dismissalSigner,
        sharedPreferences: preferences,
        currentPubkey: () => _pubkey(1),
        signEvent:
            ({
              required kind,
              required content,
              required tags,
              createdAt,
            }) async => null,
        isHiddenPubkey: (pubkey) => pubkey == _pubkey(11),
      );
      _stubPagedReads(nostrClient, (invocation) async {
        final filter = invocation.positionalArguments.single as Filter;
        if (filter.kinds?.contains(EventKind.badgeAward) == true) {
          return PagedQueryResult(
            events: [
              _awardEvent(
                id: _eventId(100),
                issuerPubkey: coordinate.pubkey,
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(10), _pubkey(11)],
              ),
            ],
            isComplete: true,
            pages: 1,
          );
        }
        if (filter.kinds?.contains(EventKind.profileBadges) == true) {
          return PagedQueryResult(
            events: [
              for (final pubkey in filter.authors ?? const <String>[])
                _profileBadgesEvent(
                  id: _eventId(
                    500 +
                        [_pubkey(10), _pubkey(11), _pubkey(12)].indexOf(pubkey),
                  ),
                  pubkey: pubkey,
                  tags: [
                    ['a', coordinate.value],
                    ['e', _eventId(100)],
                  ],
                ),
            ],
            isComplete: true,
            pages: 1,
          );
        }
        return const PagedQueryResult(events: [], isComplete: true, pages: 1);
      });

      expect(await viewer.loadAcceptedHolders(coordinate), {_pubkey(10)});
    });

    test('accepted holders reject an incomplete relay walk', () async {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );
      _stubPagedReads(nostrClient, (_) async {
        return const PagedQueryResult(events: [], isComplete: false, pages: 1);
      });

      await expectLater(
        repository.loadAcceptedHolders(coordinate),
        throwsA(isA<BadgeReadIncompleteException>()),
      );
    });

    test('accepted holders reject an incomplete profile read', () async {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );
      _stubPagedReads(nostrClient, (invocation) async {
        final filter = invocation.positionalArguments.single as Filter;
        if (filter.kinds?.contains(EventKind.badgeAward) == true) {
          return PagedQueryResult(
            events: [
              _awardEvent(
                id: _eventId(50),
                issuerPubkey: coordinate.pubkey,
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(3)],
              ),
            ],
            isComplete: true,
            pages: 1,
          );
        }
        return PagedQueryResult(
          events: const [],
          isComplete: filter.kinds?.contains(EventKind.profileBadges) != true,
          pages: 1,
        );
      });

      await expectLater(
        repository.loadAcceptedHolders(coordinate),
        throwsA(isA<BadgeReadIncompleteException>()),
      );
    });

    test('accepted holders reject an incomplete legacy profile read', () async {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );
      _stubPagedReads(nostrClient, (invocation) async {
        final filter = invocation.positionalArguments.single as Filter;
        if (filter.kinds?.contains(EventKind.badgeAward) == true) {
          return PagedQueryResult(
            events: [
              _awardEvent(
                id: _eventId(50),
                issuerPubkey: coordinate.pubkey,
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(3)],
              ),
            ],
            isComplete: true,
            pages: 1,
          );
        }
        return PagedQueryResult(
          events: const [],
          isComplete: filter.kinds?.contains(EventKind.badgeSet) != true,
          pages: 1,
        );
      });

      await expectLater(
        repository.loadAcceptedHolders(coordinate),
        throwsA(isA<BadgeReadIncompleteException>()),
      );
    });

    test('accepted holders reject an incomplete revocation read', () async {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );
      _stubPagedReads(nostrClient, (invocation) async {
        final filter = invocation.positionalArguments.single as Filter;
        final isDeletion =
            filter.kinds?.contains(EventKind.eventDeletion) == true;
        return PagedQueryResult(
          events: isDeletion
              ? []
              : [
                  _awardEvent(
                    id: _eventId(50),
                    issuerPubkey: coordinate.pubkey,
                    definitionCoordinate: coordinate.value,
                    recipients: [_pubkey(3)],
                  ),
                ],
          isComplete: !isDeletion,
          pages: 1,
        );
      });

      await expectLater(
        repository.loadAcceptedHolders(coordinate),
        throwsA(isA<BadgeReadIncompleteException>()),
      );
    });

    test('accepted holders exclude issuer-revoked accepted awards', () async {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'daily-diviner',
      );
      final award = _awardEvent(
        id: _eventId(50),
        issuerPubkey: coordinate.pubkey,
        definitionCoordinate: coordinate.value,
        recipients: [_pubkey(3)],
      );
      var revoked = true;
      _stubPagedReads(nostrClient, (invocation) async {
        final filter = invocation.positionalArguments.single as Filter;
        final events = switch (filter.kinds?.single) {
          EventKind.badgeAward => [award],
          EventKind.eventDeletion =>
            revoked
                ? [
                    _event(
                      id: _eventId(51),
                      pubkey: coordinate.pubkey,
                      kind: EventKind.eventDeletion,
                      tags: [
                        ['e', award.id],
                      ],
                    ),
                  ]
                : <Event>[],
          EventKind.profileBadges => [
            _profileBadgesEvent(
              id: _eventId(52),
              pubkey: _pubkey(3),
              tags: [
                ['a', coordinate.value],
                ['e', award.id],
              ],
            ),
          ],
          _ => <Event>[],
        };
        return PagedQueryResult(events: events, isComplete: true, pages: 1);
      });
      expect(await repository.loadAcceptedHolders(coordinate), isEmpty);
      revoked = false;
      expect(await repository.loadAcceptedHolders(coordinate), {_pubkey(3)});
    });

    test(
      'accepted holders exclude a recipient whose newest profile removed the badge',
      () async {
        final coordinate = BadgeCoordinate(
          pubkey: _pubkey(2),
          identifier: 'daily-diviner',
        );
        final award = _awardEvent(
          id: _eventId(50),
          issuerPubkey: coordinate.pubkey,
          definitionCoordinate: coordinate.value,
          recipients: [_pubkey(3)],
        );
        _stubPagedReads(nostrClient, (invocation) async {
          final filter = invocation.positionalArguments.single as Filter;
          return PagedQueryResult(
            events: switch (filter.kinds?.single) {
              EventKind.badgeAward => [award],
              EventKind.profileBadges => [
                _profileBadgesEvent(
                  id: _eventId(51),
                  pubkey: _pubkey(3),
                  tags: [
                    ['a', coordinate.value],
                    ['e', award.id],
                  ],
                ),
                _profileBadgesEvent(
                  id: _eventId(52),
                  pubkey: _pubkey(3),
                  createdAt: 2000,
                  tags: [],
                ),
              ],
              _ => <Event>[],
            },
            isComplete: true,
            pages: 1,
          );
        });
        expect(await repository.loadAcceptedHolders(coordinate), isEmpty);
      },
    );

    test('loadAwardedBadges marks awards accepted by profile badges', () async {
      final award = _awardEvent(
        id: _eventId(1),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
        recipients: [_pubkey(1)],
      );
      final profileBadges = _profileBadgesEvent(
        id: _eventId(2),
        pubkey: _pubkey(1),
        tags: [
          ['a', '30009:${_pubkey(2)}:daily-diviner'],
          ['e', _eventId(1)],
        ],
      );
      final definition = _definitionEvent(
        pubkey: _pubkey(2),
        dTag: 'daily-diviner',
        name: 'Diviner of the Day',
      );
      _stubQueries(nostrClient, {
        'awarded': [award],
        'profileCurrent:${_pubkey(1)}': [profileBadges],
        'definition:30009:${_pubkey(2)}:daily-diviner': [definition],
      });

      final awards = await repository.loadAwardedBadges();

      expect(awards, hasLength(1));
      expect(awards.single.awardEventId, _eventId(1));
      expect(awards.single.isAccepted, isTrue);
      expect(awards.single.definition?.name, 'Diviner of the Day');
      expect(awards.single.isHidden, isFalse);
    });

    test(
      'loadAwardedBadges marks a newer re-award accepted by coordinate',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        final olderAward = _awardEvent(
          id: _eventId(1),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
        final newerAward = _awardEvent(
          id: _eventId(2),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
          createdAt: 2000,
        );
        final profileBadges = _profileBadgesEvent(
          id: _eventId(3),
          pubkey: _pubkey(1),
          tags: [
            ['a', coordinate],
            ['e', _eventId(1)],
          ],
        );
        _stubQueries(nostrClient, {
          'awarded': [olderAward, newerAward],
          'profileCurrent:${_pubkey(1)}': [profileBadges],
        });

        final awards = await repository.loadAwardedBadges();

        expect(awards, hasLength(1));
        expect(awards.single.awardEventId, _eventId(2));
        expect(awards.single.isAccepted, isTrue);
      },
    );

    test(
      'loadAwardedBadges reads legacy profile badges compatibility',
      () async {
        final award = _awardEvent(
          id: _eventId(3),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: '30009:${_pubkey(2)}:legacy-diviner',
          recipients: [_pubkey(1)],
        );
        final legacyProfileBadges = _event(
          id: _eventId(4),
          pubkey: _pubkey(1),
          kind: EventKind.badgeSet,
          tags: [
            ['d', 'profile_badges'],
            ['a', '30009:${_pubkey(2)}:legacy-diviner'],
            ['e', _eventId(3)],
          ],
        );
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileLegacy:${_pubkey(1)}': [legacyProfileBadges],
        });

        final awards = await repository.loadAwardedBadges();

        expect(awards.single.isAccepted, isTrue);
      },
    );

    test(
      'loadAcceptedBadgesForProfile returns badge definitions for profile',
      () async {
        final award = _awardEvent(
          id: _eventId(15),
          issuerPubkey: _pubkey(3),
          definitionCoordinate: '30009:${_pubkey(3)}:daily-diviner',
          recipients: [_pubkey(2), _pubkey(4)],
        );
        final profileBadges = _profileBadgesEvent(
          id: _eventId(14),
          pubkey: _pubkey(2),
          tags: [
            ['a', '30009:${_pubkey(3)}:daily-diviner'],
            ['e', _eventId(15)],
          ],
        );
        final definition = _definitionEvent(
          pubkey: _pubkey(3),
          dTag: 'daily-diviner',
          name: 'Diviner of the Day',
          description: 'A daily badge for people who keep the network weird.',
          thumbnails: ['https://example.com/daily-diviner-thumb.png'],
        );
        _stubQueries(nostrClient, {
          'profileCurrent:${_pubkey(2)}': [profileBadges],
          'definition:30009:${_pubkey(3)}:daily-diviner': [definition],
          'ids:${_eventId(15)}': [award],
        });

        final badges = await repository.loadAcceptedBadgesForProfile(
          _pubkey(2),
        );

        expect(badges, hasLength(1));
        expect(
          badges.single.definitionCoordinate,
          '30009:${_pubkey(3)}:daily-diviner',
        );
        expect(badges.single.awardEventId, _eventId(15));
        expect(badges.single.displayName, 'Diviner of the Day');
        expect(
          badges.single.description,
          'A daily badge for people who keep the network weird.',
        );
        expect(
          badges.single.imageUrl,
          'https://example.com/daily-diviner-thumb.png',
        );
        expect(badges.single.award?.event.id, _eventId(15));
        expect(badges.single.issuerPubkey, _pubkey(3));
        expect(badges.single.recipientPubkeys, [_pubkey(2), _pubkey(4)]);
      },
    );

    test(
      'loadAcceptedBadgesForProfile keeps a badge when the award is unavailable',
      () async {
        final coordinate = '30009:${_pubkey(3)}:daily-diviner';
        final profileBadges = _profileBadgesEvent(
          id: _eventId(16),
          pubkey: _pubkey(2),
          tags: [
            ['a', coordinate],
            ['e', _eventId(17)],
          ],
        );
        final definition = _definitionEvent(
          pubkey: _pubkey(3),
          dTag: 'daily-diviner',
          name: 'Diviner of the Day',
        );
        _stubQueries(nostrClient, {
          'profileCurrent:${_pubkey(2)}': [profileBadges],
          'definition:$coordinate': [definition],
        });

        final badges = await repository.loadAcceptedBadgesForProfile(
          _pubkey(2),
        );

        expect(badges, hasLength(1));
        expect(badges.single.definitionCoordinate, coordinate);
        expect(badges.single.award, isNull);
      },
    );

    group('a profile that shows many badges', () {
      const count = 30;
      String coordinate(int index) => '30009:${_pubkey(3)}:badge-$index';
      final list = _profileBadgesEvent(
        id: _eventId(400),
        pubkey: _pubkey(2),
        tags: [
          for (var i = 0; i < count; i++) ...[
            ['a', coordinate(i)],
            ['e', _eventId(500 + i)],
          ],
        ],
      );
      Event definition(int index, {String? name, int createdAt = 1000}) =>
          _definitionEvent(
            id: _eventId(600 + index + createdAt),
            pubkey: _pubkey(3),
            dTag: 'badge-$index',
            name: name ?? 'Badge $index',
            createdAt: createdAt,
          );
      Event award(int index, {int issuer = 3}) => _awardEvent(
        id: _eventId(500 + index),
        issuerPubkey: _pubkey(issuer),
        definitionCoordinate: coordinate(index),
        recipients: [_pubkey(2)],
      );

      /// Answers like a relay, and counts the reads.
      int Function() answerFrom(List<Event> events) {
        var reads = 0;
        when(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((call) async {
          reads++;
          final filters = call.positionalArguments.single as List<Filter>;
          return events
              .where((event) => filters.any((f) => f.checkEvent(event)))
              .toList();
        });
        return () => reads;
      }

      test('reads them all together, in the order they are shown', () async {
        final reads = answerFrom([
          list,
          for (var i = count - 1; i >= 0; i--) ...[definition(i), award(i)],
        ]);

        final badges = await repository.loadAcceptedBadgesForProfile(
          _pubkey(2),
        );

        expect(badges.map((badge) => badge.displayName), [
          for (var i = 0; i < count; i++) 'Badge $i',
        ]);
        expect(badges.every((badge) => badge.award != null), isTrue);
        // Both encodings of the list, then one read each for the definitions
        // and the awards.
        expect(reads(), 4);
      });

      test('uses the newest of several versions of a badge', () async {
        answerFrom([
          list,
          definition(0, name: 'Renamed', createdAt: 2000),
          definition(0, name: 'First name'),
        ]);

        final badges = await repository.loadAcceptedBadgesForProfile(
          _pubkey(2),
        );

        expect(badges.first.displayName, 'Renamed');
      });

      test('rejects a known award for another badge or recipient', () async {
        answerFrom([
          list,
          for (var i = 0; i < count; i++) definition(i),
          _awardEvent(
            id: _eventId(500),
            issuerPubkey: _pubkey(3),
            definitionCoordinate: coordinate(1),
            recipients: [_pubkey(2)],
          ),
          _awardEvent(
            id: _eventId(501),
            issuerPubkey: _pubkey(3),
            definitionCoordinate: coordinate(1),
            recipients: [_pubkey(4)],
          ),
          award(2),
        ]);

        final badges = await repository.loadAcceptedBadgesForProfile(
          _pubkey(2),
        );

        expect(badges.map((badge) => badge.displayName), [
          for (var i = 2; i < count; i++) 'Badge $i',
        ]);
        expect(badges.first.award?.event.id, _eventId(502));
      });

      test('rejects a present but malformed award event', () async {
        final malformed = _awardEvent(
          id: _eventId(500),
          issuerPubkey: _pubkey(3),
          definitionCoordinate: coordinate(0),
          recipients: [],
        );
        answerFrom([list, definition(0), malformed]);

        final badges = await repository.loadAcceptedBadgesForProfile(
          _pubkey(2),
        );

        expect(badges.map((badge) => badge.definitionCoordinate), [
          for (var i = 1; i < count; i++) coordinate(i),
        ]);
      });

      test('leaves out only the badges their issuer did not award', () async {
        answerFrom([
          list,
          for (var i = 0; i < count; i++) ...[
            definition(i),
            award(i, issuer: i == 4 ? 5 : 3),
          ],
        ]);

        final badges = await repository.loadAcceptedBadgesForProfile(
          _pubkey(2),
        );

        expect(badges, hasLength(count - 1));
        expect(
          badges.map((badge) => badge.displayName),
          isNot(contains('Badge 4')),
        );
      });
    });

    group('watchAcceptedBadgesForProfile', () {
      void answerFromRelaysOnly(List<Event> events) =>
          when(
            () => nostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((call) async {
            final filters = call.positionalArguments.single as List<Filter>;
            return events
                .where((event) => filters.any((f) => f.checkEvent(event)))
                .toList();
          });
      final coordinate = '30009:${_pubkey(3)}:daily-diviner';
      final unsaved = '30009:${_pubkey(3)}:not-saved';
      final list = _profileBadgesEvent(
        id: _eventId(14),
        pubkey: _pubkey(2),
        tags: [
          ['a', coordinate],
          ['e', _eventId(15)],
          ['a', unsaved],
          ['e', _eventId(16)],
        ],
      );
      final definition = _definitionEvent(
        pubkey: _pubkey(3),
        dTag: 'daily-diviner',
        name: 'Diviner of the Day',
      );

      test('shows saved badges before the relays answer', () async {
        nostrClient.saved = [list, definition];
        final relay = Completer<List<Event>>();
        when(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((_) => relay.future);

        final first = await repository
            .watchAcceptedBadgesForProfile(_pubkey(2))
            .first;

        // The second one has no name or picture on this device yet.
        expect(first.map((badge) => badge.displayName), ['Diviner of the Day']);
      });

      test('then shows what the relays hold', () async {
        nostrClient.saved = [list, definition];
        _stubQueries(nostrClient, {
          'profileCurrent:${_pubkey(2)}': [list],
        });

        final answers = await repository
            .watchAcceptedBadgesForProfile(_pubkey(2))
            .toList();

        expect(answers.map((badges) => badges.length), [1, 2]);
      });

      test('keeps a saved name the relays come back without', () async {
        nostrClient.saved = [list, definition];
        // The relays hold the list but miss the definition's read.
        answerFromRelaysOnly([list]);

        final answers = await repository
            .watchAcceptedBadgesForProfile(_pubkey(2))
            .toList();

        final saved = answers.last.firstWhere(
          (badge) => badge.definitionCoordinate == coordinate,
        );
        expect(saved.definition?.name, 'Diviner of the Day');
      });

      test(
        'keeps saved award details when relays only have the list',
        () async {
          final award = _awardEvent(
            id: _eventId(15),
            issuerPubkey: _pubkey(3),
            definitionCoordinate: coordinate,
            recipients: [_pubkey(2), _pubkey(4)],
          );
          nostrClient.saved = [list, definition, award];
          answerFromRelaysOnly([list]);

          final answers = await repository
              .watchAcceptedBadgesForProfile(_pubkey(2))
              .toList();

          expect(answers.first.single.recipientPubkeys, [
            _pubkey(2),
            _pubkey(4),
          ]);
          expect(answers.last.first.recipientPubkeys, [_pubkey(2), _pubkey(4)]);
        },
      );

      test(
        'does not restore a rejected saved award on a short relay read',
        () async {
          final award = _awardEvent(
            id: _eventId(15),
            issuerPubkey: _pubkey(3),
            definitionCoordinate: coordinate,
            recipients: [_pubkey(4)],
          );
          nostrClient.saved = [list, definition, award];
          answerFromRelaysOnly([list]);

          final answers = await repository
              .watchAcceptedBadgesForProfile(_pubkey(2))
              .toList();

          expect(answers.last.single.definitionCoordinate, unsaved);
        },
      );

      test('keeps a saved name on your own profile too', () async {
        final ownList = _profileBadgesEvent(
          id: _eventId(17),
          pubkey: _pubkey(1),
          tags: [
            ['a', coordinate],
            ['e', _eventId(15)],
          ],
        );
        nostrClient.saved = [ownList, definition];
        // The relays hold the list but miss the definition's read.
        answerFromRelaysOnly([ownList]);

        final answers = await repository
            .watchAcceptedBadgesForProfile(_pubkey(1))
            .toList();

        expect(answers.last.single.definition?.name, 'Diviner of the Day');
      });

      test('waits for the relays when nothing is saved', () async {
        _stubQueries(nostrClient, {
          'profileCurrent:${_pubkey(2)}': [list],
        });

        final answers = await repository
            .watchAcceptedBadgesForProfile(_pubkey(2))
            .toList();

        expect(answers.single, hasLength(2));
      });

      test('still asks the relays when the cache cannot be read', () async {
        nostrClient.savedError = Exception('disk is full');
        _stubQueries(nostrClient, {
          'profileCurrent:${_pubkey(2)}': [list],
        });

        final answers = await repository
            .watchAcceptedBadgesForProfile(_pubkey(2))
            .toList();

        expect(answers.single, hasLength(2));
      });

      test('still asks relays when the saved definition read fails', () async {
        nostrClient
          ..saved = [list, definition]
          ..savedError = Exception('cache read failed')
          ..savedErrorKind = EventKind.badgeDefinition;
        answerFromRelaysOnly([list, definition]);

        final answers = await repository
            .watchAcceptedBadgesForProfile(_pubkey(2))
            .toList();

        expect(answers.single.first.displayName, 'Diviner of the Day');
      });

      test('shows nothing without a pubkey', () async {
        expect(await repository.watchAcceptedBadgesForProfile('').toList(), [
          isEmpty,
        ]);
      });
    });

    group('watchAcceptedBadgesForProfile with Funnelcake', () {
      late _MockFunnelcakeClient api;
      late BadgeRepository indexedRepository;

      String coordinate(String dTag) => '30009:${_pubkey(3)}:$dTag';
      UserBadge indexed(String dTag, {int awardId = 15, int awardedBy = 3}) =>
          UserBadge(
            coordinate: coordinate(dTag),
            creatorPubkey: _pubkey(3),
            awardEventId: _eventId(awardId),
            awardedBy: _pubkey(awardedBy),
            name: 'Indexed $dTag',
            description: 'About $dTag',
            thumb: 'https://example.com/$dTag.png',
          );
      Event listOf(List<String> dTags) => _profileBadgesEvent(
        id: _eventId(14),
        pubkey: _pubkey(2),
        tags: [
          for (final (index, dTag) in dTags.indexed) ...[
            ['a', coordinate(dTag)],
            ['e', _eventId(15 + index)],
          ],
        ],
      );
      Event definition(String dTag) => _definitionEvent(
        pubkey: _pubkey(3),
        dTag: dTag,
        name: 'Signed $dTag',
      );
      void answerFromRelays(List<Event> events) =>
          when(
            () => nostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((call) async {
            final filters = call.positionalArguments.single as List<Filter>;
            return events
                .where((event) => filters.any((f) => f.checkEvent(event)))
                .toList();
          });
      Future<List<List<String>>> names([int pubkey = 2]) => indexedRepository
          .watchAcceptedBadgesForProfile(_pubkey(pubkey))
          .map((badges) => [for (final badge in badges) badge.displayName])
          .toList();

      setUp(() {
        api = _MockFunnelcakeClient();
        indexedRepository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
          signer: () => dismissalSigner,
          funnelcakeApiClient: api,
        );
        addTearDown(indexedRepository.dispose);
      });

      test('a read started again starts from the badges shown', () async {
        nostrClient.saved = [
          listOf(['daily']),
          definition('daily'),
        ];
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) => Completer<List<UserBadge>>().future);
        when(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((_) => Completer<List<Event>>().future);
        final shown = [
          ProfileBadgeViewData(
            badge: Nip58ProfileBadgeRef(
              definitionCoordinate: coordinate('weekly'),
              awardEventId: _eventId(30),
            ),
          ),
        ];

        final again = await indexedRepository
            .watchAcceptedBadgesForProfile(_pubkey(2), showing: shown)
            .first;

        expect(again, shown);
      });

      test('a read started again keeps the name Funnelcake gave', () async {
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) async => [indexed('daily')]);
        answerFromRelays(const []);
        final shown =
            (await indexedRepository
                    .watchAcceptedBadgesForProfile(_pubkey(2))
                    .toList())
                .last;
        expect(shown.single.displayName, 'Indexed daily');
        // Funnelcake does not answer this time, and the relays hold the list
        // but not the badge's definition.
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) => Completer<List<UserBadge>>().future);
        answerFromRelays([
          listOf(['daily']),
        ]);

        final again = await indexedRepository
            .watchAcceptedBadgesForProfile(_pubkey(2), showing: shown)
            .take(2)
            .last;

        expect(again.single.displayName, 'Indexed daily');
      });

      test(
        "a slow relay's older list loses to a newer one saved here",
        () async {
          final newer = _profileBadgesEvent(
            id: _eventId(40),
            pubkey: _pubkey(2),
            createdAt: 2000,
            tags: [
              ['a', coordinate('daily')],
              ['e', _eventId(15)],
            ],
          );
          final older = _profileBadgesEvent(
            id: _eventId(41),
            pubkey: _pubkey(2),
            tags: [
              ['a', coordinate('weekly')],
              ['e', _eventId(16)],
            ],
          );
          nostrClient.saved = [newer, definition('daily')];
          when(() => api.getUserBadges(_pubkey(2))).thenAnswer((_) async => []);
          answerFromRelays([older, definition('weekly')]);

          final answers = await names();

          expect(answers.last, ['Signed daily']);
        },
      );

      for (final savedKind in [EventKind.profileBadges, EventKind.badgeSet]) {
        test('a newer saved removal (kind $savedKind) wins over the other '
            'profile list format on the relay', () async {
          final savedIsLegacy = savedKind == EventKind.badgeSet;
          final removal = _profileBadgesEvent(
            id: _eventId(40),
            pubkey: _pubkey(2),
            kind: savedKind,
            createdAt: 2000,
            tags: [
              if (savedIsLegacy) ['d', 'profile_badges'],
            ],
          );
          final older = _profileBadgesEvent(
            id: _eventId(41),
            pubkey: _pubkey(2),
            kind: savedIsLegacy ? EventKind.profileBadges : EventKind.badgeSet,
            tags: [
              if (!savedIsLegacy) ['d', 'profile_badges'],
              ['a', coordinate('weekly')],
              ['e', _eventId(16)],
            ],
          );
          nostrClient.saved = [removal];
          when(
            () => api.getUserBadges(_pubkey(2)),
          ).thenAnswer((_) async => [indexed('weekly', awardId: 16)]);
          answerFromRelays([older, definition('weekly')]);

          final answers = await names();

          expect(answers.last, isEmpty);
        });
      }

      test('leaves out a Funnelcake badge its coordinate does not tie to its '
          'issuer', () async {
        when(() => api.getUserBadges(_pubkey(2))).thenAnswer(
          (_) async => [
            UserBadge(
              coordinate: '30009:${_pubkey(4)}:daily',
              creatorPubkey: _pubkey(3),
              awardEventId: _eventId(15),
              awardedBy: _pubkey(3),
              name: 'Borrowed',
            ),
            indexed('weekly'),
          ],
        );
        answerFromRelays(const []);

        final answers = await names();

        expect(answers.last, ['Indexed weekly']);
      });

      test(
        'keeps its badges when no relay answers, whatever is saved',
        () async {
          // Saved from an earlier visit, before the person accepted "weekly".
          nostrClient.saved = [
            listOf(['daily']),
            definition('daily'),
          ];
          when(
            () => api.getUserBadges(_pubkey(2)),
          ).thenAnswer((_) async => [indexed('daily'), indexed('weekly')]);
          // No relay is reached; only the cache could answer.
          when(
            () => nostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((call) async {
            final useCache = call.namedArguments[#useCache] as bool? ?? true;
            return useCache
                ? [
                    listOf(['daily']),
                    definition('daily'),
                  ]
                : [];
          });

          final answers = await names();

          expect(answers.last, ['Signed daily', 'Indexed weekly']);
        },
      );

      test('keeps indexed badges when the relay award read fails', () async {
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) async => [indexed('daily')]);
        when(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((call) async {
          final filters = call.positionalArguments.single as List<Filter>;
          if (filters.any(
            (filter) => filter.kinds?.contains(EventKind.badgeAward) == true,
          )) {
            throw Exception('relay read failed');
          }
          return [
            listOf(['daily']),
            definition('daily'),
          ].where((event) => filters.any((f) => f.checkEvent(event))).toList();
        });

        final answers = await names();

        expect(answers.last, ['Indexed daily']);
      });

      test('shows its badges without waiting for the relays', () async {
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) async => [indexed('daily')]);
        when(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((_) => Completer<List<Event>>().future);

        final badge =
            (await indexedRepository
                    .watchAcceptedBadgesForProfile(_pubkey(2))
                    .first)
                .single;

        expect(badge.displayName, 'Indexed daily');
        expect(badge.description, 'About daily');
        expect(badge.imageUrl, 'https://example.com/daily.png');
        expect(badge.issuerPubkey, _pubkey(3));
        expect(badge.awardEventId, _eventId(15));
      });

      test('shows the relays first when they answer first', () async {
        final answer = Completer<List<UserBadge>>();
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) => answer.future);
        answerFromRelays([
          listOf(['daily']),
          definition('daily'),
        ]);

        final first = await indexedRepository
            .watchAcceptedBadgesForProfile(_pubkey(2))
            .first;

        expect(first.single.displayName, 'Signed daily');
      });

      test('adds what only the relays know, moving no badge', () async {
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) async => [indexed('second'), indexed('first')]);
        answerFromRelays([
          listOf(['first', 'second', 'third']),
          definition('third'),
          _awardEvent(
            id: _eventId(15),
            issuerPubkey: _pubkey(3),
            definitionCoordinate: coordinate('first'),
            recipients: [_pubkey(2), _pubkey(4)],
          ),
        ]);

        final answers = await indexedRepository
            .watchAcceptedBadgesForProfile(_pubkey(2))
            .toList();

        // The relays have no definition for the first two, so the index keeps
        // naming them.
        expect(
          [
            for (final badges in answers)
              [for (final badge in badges) badge.displayName],
          ],
          [
            ['Indexed second', 'Indexed first'],
            ['Indexed second', 'Indexed first', 'Signed third'],
          ],
        );
        expect(answers.last[1].recipientPubkeys, [_pubkey(2), _pubkey(4)]);
      });

      test('drops a badge its owner no longer shows', () async {
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) async => [indexed('daily'), indexed('removed')]);
        answerFromRelays([
          listOf(['daily']),
          definition('daily'),
        ]);

        expect((await names()).last, ['Signed daily']);
      });

      test('keeps its badges when the relays hold no list', () async {
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) async => [indexed('daily')]);

        expect((await names()).last, ['Indexed daily']);
      });

      test('keeps its badges when the relays fail', () async {
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) async => [indexed('daily')]);
        when(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((_) async => throw Exception('no relay'));

        expect((await names()).last, ['Indexed daily']);
      });

      for (final error in [
        const FunnelcakeNotConfiguredException(),
        const FunnelcakeException('down'),
      ]) {
        test('uses the relays after $error', () async {
          when(
            () => api.getUserBadges(_pubkey(2)),
          ).thenAnswer((_) async => throw error);
          answerFromRelays([
            listOf(['daily']),
            definition('daily'),
          ]);

          expect((await names()).last, ['Signed daily']);
        });
      }

      test('shows a badge awarded twice once', () async {
        when(() => api.getUserBadges(_pubkey(2))).thenAnswer(
          (_) async => [indexed('daily'), indexed('daily', awardId: 16)],
        );

        expect((await names()).last, ['Indexed daily']);
      });

      test('leaves out an award the badge creator did not sign', () async {
        when(
          () => api.getUserBadges(_pubkey(2)),
        ).thenAnswer((_) async => [indexed('daily', awardedBy: 5)]);

        expect((await names()).last, isEmpty);
      });

      test("reads the viewer's own badges from the relays only", () async {
        await names(1);

        verifyNever(() => api.getUserBadges(any()));
      });
    });

    group('profile badge replacement reads', () {
      final coordinate = '30009:${_pubkey(2)}:new-badge';
      final retainedCoordinate = '30009:${_pubkey(3)}:retained-badge';

      BadgeAwardViewData award(String value, int id) => BadgeAwardViewData(
        award: Nip58BadgeParser.parseAward(
          _awardEvent(
            id: _eventId(id),
            issuerPubkey: _pubkey(2),
            definitionCoordinate: value,
            recipients: [_pubkey(1)],
          ),
        )!,
      );

      void stubRead({List<Event> events = const []}) =>
          _stubHeldVersions(nostrClient, (_) async => events);

      void stubUnansweredRead() => when(
        () => nostrClient.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          dTag: any(named: 'dTag'),
          extraRelays: any(named: 'extraRelays'),
        ),
      ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));

      for (final remove in [false, true]) {
        test('${remove ? 'removing' : 'accepting'} keeps the fresh relay list '
            'and unknown data', () async {
          // Ordinary display reads still return an empty stale snapshot.
          final source = _signed(
            _event(
              id: _eventId(120),
              pubkey: _pubkey(1),
              kind: EventKind.profileBadges,
              content: 'opaque profile badge data',
              tags: [
                ['custom', 'keep me'],
                ['a', retainedCoordinate, 'wss://definition.example'],
                ['e', _eventId(121), 'wss://award.example', 'extra'],
                if (remove) ...[
                  ['a', coordinate],
                  ['e', _eventId(122)],
                ],
              ],
            ),
          );
          stubRead(events: [source]);

          if (remove) {
            await repository.removeAward(award(coordinate, 122));
          } else {
            await repository.acceptAward(award(coordinate, 122));
          }

          expect(lastSignedEvent(), isNotNull);
          final published = lastSignedEvent()!;
          expect(published.content, 'opaque profile badge data');
          expect(published.tags, [
            ['custom', 'keep me'],
            ['a', retainedCoordinate, 'wss://definition.example'],
            ['e', _eventId(121), 'wss://award.example', 'extra'],
            if (!remove) ...[
              ['a', coordinate],
              ['e', _eventId(122)],
            ],
          ]);
        });
      }

      for (final (format, unreadKind) in [
        ('current', EventKind.profileBadges),
        ('legacy', EventKind.badgeSet),
      ]) {
        for (final remove in [false, true]) {
          test('${remove ? 'remove' : 'accept'} refuses while a relay may hold '
              'a newer $format list', () async {
            when(
              () => nostrClient.readCurrentVersion(
                kind: unreadKind,
                pubkey: _pubkey(1),
                dTag: any(named: 'dTag'),
                extraRelays: any(named: 'extraRelays'),
              ),
            ).thenAnswer(
              (_) async => const CurrentVersionFailed(
                noRelay: false,
                answeredRelays: ['wss://relay.divine.video'],
                unansweredRelays: ['wss://refused.example'],
              ),
            );
            final target = award(coordinate, 122);

            await expectLater(
              remove
                  ? repository.removeAward(target)
                  : repository.acceptAward(target),
              throwsA(
                isA<BadgeWriteRefusedException>().having(
                  (error) => error.gap,
                  'gap',
                  const RelaysUnanswered(['wss://refused.example']),
                ),
              ),
            );

            expect(lastSignedEvent(), isNull);
            verifyNever(() => nostrClient.publishEventAwaitOk(any()));
          });
        }
      }

      test('names the relay only the second read ran out on', () async {
        const answered = ['wss://relay.divine.video'];
        when(
          () => nostrClient.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer(
          (call) async => call.namedArguments[#kind] == EventKind.profileBadges
              ? const CurrentVersionFailed(
                  noRelay: false,
                  answeredRelays: answered,
                )
              : const CurrentVersionFailed(
                  noRelay: false,
                  answeredRelays: answered,
                  unansweredRelays: ['wss://refused.example'],
                ),
        );

        await expectLater(
          repository.acceptAward(award(coordinate, 122)),
          throwsA(
            isA<BadgeWriteRefusedException>().having(
              (error) => error.gap,
              'gap',
              const RelaysUnanswered(['wss://refused.example']),
            ),
          ),
        );
      });

      test("says so when it was Divine's own relay", () async {
        when(
          () => nostrClient.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer(
          (_) async => const CurrentVersionFailed(
            noRelay: false,
            answeredRelays: ['wss://other.example'],
            unansweredRelays: ['wss://relay.divine.video'],
          ),
        );

        await expectLater(
          repository.acceptAward(award(coordinate, 122)),
          throwsA(
            isA<BadgeWriteRefusedException>().having(
              (error) => error.gap,
              'gap',
              const DefaultRelayUnanswered(),
            ),
          ),
        );
      });

      test("asks Divine's relay for both formats, in the user's list or "
          'not', () async {
        repository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signer: () => dismissalSigner,
          definitionRelayUrl: 'wss://relay.divine.video',
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => _event(
                id: _eventId(127),
                pubkey: _pubkey(1),
                kind: kind,
                content: content,
                createdAt: createdAt ?? 1000,
                tags: tags,
              ),
        );

        await repository.acceptAward(award(coordinate, 122));

        verify(
          () => nostrClient.readCurrentVersion(
            kind: EventKind.profileBadges,
            pubkey: _pubkey(1),
            extraRelays: ['wss://relay.divine.video'],
          ),
        ).called(1);
        verify(
          () => nostrClient.readCurrentVersion(
            kind: EventKind.badgeSet,
            pubkey: _pubkey(1),
            dTag: 'profile_badges',
            extraRelays: ['wss://relay.divine.video'],
          ),
        ).called(1);
      });

      test(
        'removing a badge cannot fuse unpaired tags into a new pin',
        () async {
          stubRead(
            events: [
              _signed(
                _event(
                  id: _eventId(140),
                  pubkey: _pubkey(1),
                  kind: EventKind.profileBadges,
                  tags: [
                    ['a', '30009:${_pubkey(3)}:orphan'],
                    ['a', coordinate],
                    ['e', _eventId(122)],
                    ['e', _eventId(141)],
                  ],
                ),
              ),
            ],
          );

          await repository.removeAward(award(coordinate, 122));

          final published = lastSignedEvent()!;
          expect(
            Nip58BadgeParser.parseProfileBadges(published)!.badges,
            isEmpty,
          );
          expect(published.tags, isEmpty);
        },
      );

      test('leaves client attribution to the signer', () async {
        stubRead(
          events: [
            _signed(
              _event(
                id: _eventId(157),
                pubkey: _pubkey(1),
                kind: EventKind.profileBadges,
                tags: [
                  ['client', 'Another app'],
                  ['a', retainedCoordinate],
                  ['e', _eventId(121)],
                ],
              ),
            ),
          ],
        );

        await repository.acceptAward(award(coordinate, 122));

        expect(lastSignedEvent()!.tags, [
          ['a', retainedCoordinate],
          ['e', _eventId(121)],
          ['a', coordinate],
          ['e', _eventId(122)],
        ]);
      });

      test(
        'migrates the newest legacy list while preserving its data',
        () async {
          final legacy = _signed(
            _event(
              id: _eventId(125),
              pubkey: _pubkey(1),
              kind: EventKind.badgeSet,
              createdAt: 2000,
              content: 'legacy opaque data',
              tags: [
                ['d', 'profile_badges'],
                ['custom', 'legacy metadata'],
                ['a', retainedCoordinate, 'wss://definition.example'],
                ['e', _eventId(121), 'wss://award.example'],
              ],
            ),
          );
          stubRead(
            events: [
              _signed(
                _profileBadgesEvent(
                  id: _eventId(126),
                  pubkey: _pubkey(1),
                  tags: [],
                ),
              ),
              legacy,
            ],
          );

          await repository.acceptAward(award(coordinate, 122));

          expect(lastSignedEvent()!.kind, EventKind.profileBadges);
          expect(lastSignedEvent()!.content, 'legacy opaque data');
          expect(lastSignedEvent()!.tags, [
            ['custom', 'legacy metadata'],
            ['a', retainedCoordinate, 'wss://definition.example'],
            ['e', _eventId(121), 'wss://award.example'],
            ['a', coordinate],
            ['e', _eventId(122)],
          ]);
        },
      );

      test('refuses publication when the signer changes accounts', () async {
        repository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signer: () => dismissalSigner,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => _event(
                id: _eventId(127),
                pubkey: _pubkey(4),
                kind: kind,
                content: content,
                createdAt: createdAt ?? 1000,
                tags: tags,
              ),
        );
        stubRead();

        await expectLater(
          repository.acceptAward(award(coordinate, 122)),
          throwsStateError,
        );

        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('serializes the read through relay acknowledgement', () async {
        final firstPublishStarted = Completer<void>();
        final firstPublishFinished = Completer<void>();
        var readCount = 0;
        _stubHeldVersions(nostrClient, (filter) async {
          if (filter.kinds!.contains(EventKind.profileBadges)) readCount++;
          return [];
        });
        when(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((call) async {
          final filters = call.positionalArguments.single as List<Filter>;
          if (filters.first.kinds!.contains(EventKind.profileBadges)) {
            readCount++;
          }
          return <Event>[];
        });
        final published = <Event>[];
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
          invocation,
        ) async {
          final event = invocation.positionalArguments.single as Event;
          published.add(event);
          if (published.length == 1) {
            firstPublishStarted.complete();
            await firstPublishFinished.future;
          }
          return _acceptedPublishOutcome(event);
        });

        final first = repository.acceptAward(award(coordinate, 122));
        await firstPublishStarted.future;
        final second = repository.acceptAward(award(retainedCoordinate, 123));
        // Drain the event queue so an incorrectly concurrent read can start.
        await pumpEventQueue();
        expect(readCount, 1);
        firstPublishFinished.complete();
        await Future.wait([first, second]);

        expect(readCount, 2);
        expect(published.last.tags, [
          ['a', coordinate],
          ['e', _eventId(122)],
          ['a', retainedCoordinate],
          ['e', _eventId(123)],
        ]);
      });

      test('a failed read does not strand the next change', () async {
        stubUnansweredRead();
        await expectLater(
          repository.acceptAward(award(coordinate, 122)),
          throwsA(isA<BadgeWriteRefusedException>()),
        );
        stubRead();

        await repository.acceptAward(award(retainedCoordinate, 123));

        expect(lastSignedEvent()!.tags, [
          ['a', retainedCoordinate],
          ['e', _eventId(123)],
        ]);
      });

      test('a failed read releases the edit queued behind it', () async {
        final firstRead = Completer<void>();
        var reads = 0;
        when(
          () => nostrClient.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer((call) async {
          if (call.namedArguments[#kind] != EventKind.profileBadges) {
            return const CurrentVersionAbsent();
          }
          if (++reads > 1) return const CurrentVersionAbsent();
          await firstRead.future;
          return const CurrentVersionFailed(noRelay: true);
        });

        final first = expectLater(
          repository.acceptAward(award(coordinate, 122)),
          throwsA(isA<BadgeWriteRefusedException>()),
        );
        final second = repository.acceptAward(award(retainedCoordinate, 123));
        await pumpEventQueue();
        firstRead.complete();
        await first;
        await second;

        expect(reads, 2);
        expect(lastSignedEvent()!.tags, [
          ['a', retainedCoordinate],
          ['e', _eventId(123)],
        ]);
      });

      test('queues every edit made before the first is acknowledged', () async {
        final thirdCoordinate = '30009:${_pubkey(3)}:third-badge';
        final firstPublish = Completer<void>();
        final published = <Event>[];
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
          invocation,
        ) async {
          final event = invocation.positionalArguments.single as Event;
          published.add(event);
          if (published.length == 1) await firstPublish.future;
          return _acceptedPublishOutcome(event);
        });

        final edits = [
          repository.acceptAward(award(coordinate, 122)),
          repository.acceptAward(award(retainedCoordinate, 123)),
          repository.acceptAward(award(thirdCoordinate, 124)),
        ];
        await pumpEventQueue();
        firstPublish.complete();
        await Future.wait(edits);

        expect(published, hasLength(3));
        expect(published.last.tags, [
          ['a', coordinate],
          ['e', _eventId(122)],
          ['a', retainedCoordinate],
          ['e', _eventId(123)],
          ['a', thirdCoordinate],
          ['e', _eventId(124)],
        ]);
      });

      test('an account switch while signing cannot publish', () async {
        var owner = _pubkey(1);
        repository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          sharedPreferences: preferences,
          currentPubkey: () => owner,
          signer: () => dismissalSigner,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async {
                // The signer answers for the account it was asked about, but
                // the user switched accounts while it was working.
                owner = _pubkey(4);
                return _event(
                  id: _eventId(156),
                  pubkey: _pubkey(1),
                  kind: kind,
                  tags: tags,
                  content: content,
                  createdAt: createdAt ?? 1000,
                );
              },
        );
        stubRead();

        await expectLater(
          repository.acceptAward(award(coordinate, 122)),
          throwsA(isA<BadgeWriteRefusedException>()),
        );

        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('a sign-out while signing is a refused edit', () async {
        String? owner = _pubkey(1);
        repository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          sharedPreferences: preferences,
          currentPubkey: () => owner,
          signer: () => dismissalSigner,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async {
                // The session ends while a remote signer is working, and it
                // gives up rather than signing.
                owner = null;
                return null;
              },
        );
        stubRead();

        await expectLater(
          repository.acceptAward(award(coordinate, 122)),
          throwsA(isA<BadgeWriteRefusedException>()),
        );
      });

      test(
        'an account switch during the read cannot publish its result',
        () async {
          var owner = _pubkey(1);
          repository = BadgeRepository(
            createAccountState: AccountStateRepository.new,
            nostrClient: nostrClient,
            sharedPreferences: preferences,
            currentPubkey: () => owner,
            signer: () => dismissalSigner,
            signEvent:
                ({
                  required kind,
                  required content,
                  required tags,
                  createdAt,
                }) async {
                  return signedEvent = _event(
                    id: _eventId(124),
                    pubkey: owner,
                    kind: kind,
                    tags: tags,
                    content: content,
                    createdAt: createdAt ?? 1000,
                  );
                },
          );
          final readStarted = Completer<void>();
          final readFinished = Completer<List<Event>>();
          _stubHeldVersions(nostrClient, (_) {
            if (!readStarted.isCompleted) readStarted.complete();
            return readFinished.future;
          });
          // Hold the cached display read too, so a write built on it is caught.
          when(
            () => nostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((_) async {
            if (!readStarted.isCompleted) readStarted.complete();
            return readFinished.future;
          });
          final mutation = expectLater(
            repository.acceptAward(award(coordinate, 122)),
            throwsA(isA<BadgeWriteRefusedException>()),
          );
          await readStarted.future;
          owner = _pubkey(4);
          readFinished.complete([]);
          await mutation;

          // The new account's signer is never asked to sign the old list.
          expect(lastSignedEvent(), isNull);
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );
    });

    group('profile badge replacement ordering', () {
      final firstCoordinate = '30009:${_pubkey(2)}:first';
      final remoteCoordinate = '30009:${_pubkey(2)}:remote';
      final nextCoordinate = '30009:${_pubkey(2)}:next';
      late int now;
      late List<Event> remote;
      late List<Event> attempts;

      BadgeAwardViewData award(String coordinate, int id) => BadgeAwardViewData(
        award: Nip58BadgeParser.parseAward(
          _awardEvent(
            id: _eventId(id),
            issuerPubkey: _pubkey(2),
            definitionCoordinate: coordinate,
            recipients: [_pubkey(1)],
          ),
        )!,
      );

      setUp(() {
        now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        remote = [];
        attempts = [];
        repository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signer: () => dismissalSigner,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async {
                final event = _event(
                  id: 'f' * 64,
                  pubkey: _pubkey(1),
                  kind: kind,
                  content: content,
                  tags: tags,
                  createdAt: createdAt ?? now,
                );
                attempts.add(event);
                return event;
              },
        );
        _stubHeldVersions(nostrClient, (_) async => remote);
      });

      test(
        'keeps the canonical lower-id relay winner in the same second',
        () async {
          await repository.acceptAward(award(firstCoordinate, 130));
          remote = [
            _signed(
              _profileBadgesEvent(
                id: _eventId(138),
                pubkey: _pubkey(1),
                createdAt: attempts.single.createdAt,
                tags: [
                  ['a', firstCoordinate],
                  ['e', _eventId(130)],
                  ['a', remoteCoordinate],
                  ['e', _eventId(131)],
                ],
              ),
            ),
          ];
          // The remote list must sort first on the tie for this to test it.
          expect(remote.single.id.compareTo(attempts.single.id), lessThan(0));

          await repository.acceptAward(award(nextCoordinate, 132));

          expect(attempts.last.tags, [
            ['a', firstCoordinate],
            ['e', _eventId(130)],
            ['a', remoteCoordinate],
            ['e', _eventId(131)],
            ['a', nextCoordinate],
            ['e', _eventId(132)],
          ]);
        },
      );

      test(
        'signs strictly after a relay revision within the clock budget',
        () async {
          remote = [
            _signed(
              _profileBadgesEvent(
                id: _eventId(133),
                pubkey: _pubkey(1),
                createdAt: now + 10,
                tags: [],
              ),
            ),
          ];

          await repository.acceptAward(award(nextCoordinate, 132));

          expect(attempts.single.createdAt, now + 11);
        },
      );

      test('refuses a signer that changes the reserved timestamp', () async {
        repository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signer: () => dismissalSigner,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => _event(
                id: _eventId(135),
                pubkey: _pubkey(1),
                kind: kind,
                content: content,
                tags: tags,
                createdAt: now,
              ),
        );
        remote = [
          _signed(
            _profileBadgesEvent(
              id: _eventId(136),
              pubkey: _pubkey(1),
              createdAt: now + 10,
              tags: [],
            ),
          ),
        ];

        await expectLater(
          repository.acceptAward(award(nextCoordinate, 132)),
          throwsStateError,
        );

        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('a retry is later than an unconfirmed signed attempt', () async {
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer(
          (call) async =>
              _rejectedPublishOutcome(call.positionalArguments.single as Event),
        );
        await expectLater(
          repository.acceptAward(award(firstCoordinate, 130)),
          throwsA(isA<BadgePublishException>()),
        );
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer(
          (call) async =>
              _acceptedPublishOutcome(call.positionalArguments.single as Event),
        );

        await repository.acceptAward(award(firstCoordinate, 130));

        expect(attempts.last.createdAt, greaterThan(attempts.first.createdAt));
      });

      test('backdates a list that no newer revision has to follow', () async {
        await repository.acceptAward(award(nextCoordinate, 132));

        // Allow for the clock ticking once between setUp and the write.
        expect(attempts.single.createdAt, inInclusiveRange(now - 30, now - 29));
      });

      test('signs after a source near the end of the clock window', () async {
        remote = [
          _signed(
            _profileBadgesEvent(
              id: _eventId(137),
              pubkey: _pubkey(1),
              createdAt: now + 28,
              tags: [],
            ),
          ),
        ];

        await repository.acceptAward(award(nextCoordinate, 132));

        expect(attempts.single.createdAt, now + 29);
      });

      test('refuses a source beyond the bounded future clock window', () async {
        // A few seconds past the window, so a clock tick during the test
        // cannot carry the source back inside it.
        remote = [
          _signed(
            _profileBadgesEvent(
              id: _eventId(134),
              pubkey: _pubkey(1),
              createdAt: now + 35,
              tags: [],
            ),
          ),
        ];

        await expectLater(
          repository.acceptAward(award(nextCoordinate, 132)),
          throwsA(isA<BadgeWriteRefusedException>()),
        );

        expect(attempts, isEmpty);
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('stops advancing retries once the clock window is spent', () async {
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer(
          (call) async =>
              _rejectedPublishOutcome(call.positionalArguments.single as Event),
        );

        BadgeWriteRefusedException? refusal;
        for (var attempt = 0; attempt < 200 && refusal == null; attempt++) {
          try {
            await repository.acceptAward(award(firstCoordinate, 130));
          } on BadgePublishException {
            // Rejected everywhere; the next attempt has to stamp later.
          } on BadgeWriteRefusedException catch (error) {
            refusal = error;
          }
        }

        expect(refusal, isNotNull);
        final windowEnd = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 30;
        expect(
          attempts.map((event) => event.createdAt),
          everyElement(lessThanOrEqualTo(windowEnd)),
        );
      });
    });

    test('acceptAward publishes a kind 10008 profile badges event', () async {
      final award = _awardEvent(
        id: _eventId(5),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
        recipients: [_pubkey(1)],
      );
      final existingProfileBadges = _signed(
        _profileBadgesEvent(
          id: _eventId(6),
          pubkey: _pubkey(1),
          tags: [
            ['a', '30009:${_pubkey(3)}:weekly-diviner'],
            ['e', _eventId(7)],
          ],
        ),
      );
      _stubQueries(nostrClient, {
        'profileCurrent:${_pubkey(1)}': [existingProfileBadges],
      });

      await repository.acceptAward(
        BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
      );

      final event = lastSignedEvent();
      expect(event, isNotNull);
      expect(event!.kind, EventKind.profileBadges);
      expect(event.tags, [
        ['a', '30009:${_pubkey(3)}:weekly-diviner'],
        ['e', _eventId(7)],
        ['a', '30009:${_pubkey(2)}:daily-diviner'],
        ['e', _eventId(5)],
      ]);
      verify(() => nostrClient.publishEventAwaitOk(event)).called(1);
    });

    test('removeAward publishes kind 10008 without the removed pair', () async {
      final award = _awardEvent(
        id: _eventId(8),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
        recipients: [_pubkey(1)],
      );
      final existingProfileBadges = _signed(
        _profileBadgesEvent(
          id: _eventId(9),
          pubkey: _pubkey(1),
          tags: [
            ['a', '30009:${_pubkey(2)}:daily-diviner'],
            ['e', _eventId(8)],
            ['a', '30009:${_pubkey(3)}:weekly-diviner'],
            ['e', _eventId(10)],
          ],
        ),
      );
      _stubQueries(nostrClient, {
        'profileCurrent:${_pubkey(1)}': [existingProfileBadges],
      });

      await repository.removeAward(
        BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
      );

      final event = lastSignedEvent();
      expect(event, isNotNull);
      expect(event!.kind, EventKind.profileBadges);
      expect(event.tags, [
        ['a', '30009:${_pubkey(3)}:weekly-diviner'],
        ['e', _eventId(10)],
      ]);
      verify(() => nostrClient.publishEventAwaitOk(event)).called(1);
    });

    test(
      'removeAward removes the accepted badge coordinate when ids differ',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        final newerAward = _awardEvent(
          id: _eventId(11),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
        final existingProfileBadges = _signed(
          _profileBadgesEvent(
            id: _eventId(12),
            pubkey: _pubkey(1),
            tags: [
              ['a', coordinate],
              ['e', _eventId(8)],
              ['a', '30009:${_pubkey(3)}:weekly-diviner'],
              ['e', _eventId(10)],
            ],
          ),
        );
        _stubQueries(nostrClient, {
          'profileCurrent:${_pubkey(1)}': [existingProfileBadges],
        });

        await repository.removeAward(
          BadgeAwardViewData(award: Nip58BadgeParser.parseAward(newerAward)!),
        );

        expect(lastSignedEvent()!.tags, [
          ['a', '30009:${_pubkey(3)}:weekly-diviner'],
          ['e', _eventId(10)],
        ]);
      },
    );

    group('a badge pinned without a reachable award', () {
      final coordinate = '30009:${_pubkey(3)}:unwanted';

      void stubPinOnly() {
        _stubQueries(nostrClient, {
          'awarded': const [],
          'profileCurrent:${_pubkey(1)}': [
            _signed(
              _profileBadgesEvent(
                id: _eventId(50),
                pubkey: _pubkey(1),
                createdAt: 4000,
                tags: [
                  ['a', coordinate],
                  ['e', _eventId(51)],
                ],
              ),
            ),
          ],
        });
      }

      test('is still listed so it can be taken off the profile', () async {
        stubPinOnly();

        final awards = await repository.loadAwardedBadges();

        expect(awards.single.definitionCoordinate, coordinate);
        expect(awards.single.awardEventId, _eventId(51));
        expect(awards.single.isAccepted, isTrue);
        expect(awards.single.hasAwardEvent, isFalse);
        expect(awards.single.awardedAt, 4000);
      });

      test('cannot be dismissed, only removed', () async {
        stubPinOnly();

        await repository.hideAward(coordinate);

        expect((await repository.loadAwardedBadges()).single.isHidden, isFalse);
      });

      test('removeAward unpins it', () async {
        stubPinOnly();
        final award = (await repository.loadAwardedBadges()).single;

        await repository.removeAward(award);

        expect(lastSignedEvent()!.tags, isEmpty);
      });

      test('is not listed twice when the pin names it twice', () async {
        _stubQueries(nostrClient, {
          'awarded': const [],
          'profileCurrent:${_pubkey(1)}': [
            _profileBadgesEvent(
              id: _eventId(52),
              pubkey: _pubkey(1),
              tags: [
                ['a', coordinate],
                ['e', _eventId(51)],
                ['a', coordinate],
                ['e', _eventId(53)],
              ],
            ),
          ],
        });

        expect(await repository.loadAwardedBadges(), hasLength(1));
      });

      test('gives way to the award once it is reachable again', () async {
        _stubQueries(nostrClient, {
          'awarded': [
            _awardEvent(
              id: _eventId(51),
              issuerPubkey: _pubkey(3),
              definitionCoordinate: coordinate,
              recipients: [_pubkey(1)],
            ),
          ],
          'profileCurrent:${_pubkey(1)}': [
            _profileBadgesEvent(
              id: _eventId(50),
              pubkey: _pubkey(1),
              tags: [
                ['a', coordinate],
                ['e', _eventId(51)],
              ],
            ),
          ],
        });

        final awards = await repository.loadAwardedBadges();

        expect(awards, hasLength(1));
        expect(awards.single.hasAwardEvent, isTrue);
      });

      test('lists multiple orphan pins in a stable coordinate order', () async {
        final issuer = _pubkey(3);
        final coordA = '30009:$issuer:aaa';
        final coordB = '30009:$issuer:bbb';
        _stubQueries(nostrClient, {
          'awarded': const [],
          'profileCurrent:${_pubkey(1)}': [
            _profileBadgesEvent(
              id: _eventId(54),
              pubkey: _pubkey(1),
              tags: [
                ['a', coordB],
                ['e', _eventId(55)],
                ['a', coordA],
                ['e', _eventId(56)],
              ],
            ),
          ],
        });

        final awards = await repository.loadAwardedBadges();

        expect(awards.map((award) => award.definitionCoordinate), [
          coordA,
          coordB,
        ]);
      });
    });

    test('rejection follows the account to a second device', () async {
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      final award = _awardEvent(
        id: _eventId(11),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
      );
      final relayEvents = <Event>[];
      when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
        call,
      ) async {
        final event = call.positionalArguments.single as Event;
        relayEvents.add(event);
        return _acceptedPublishOutcome(event);
      });
      when(
        () => nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
      ).thenAnswer((call) async {
        final filters = call.positionalArguments.single as List<Filter>;
        return filters.first.kinds?.contains(EventKind.badgeAward) == true
            ? [award]
            : relayEvents;
      });

      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
        ),
      ).thenAnswer(
        (_) async =>
            (events: relayEvents.toList(), timedOut: false, noRelays: false),
      );

      await repository.hideAward(coordinate);
      await repository.synchronizeAccountState();

      // A separate preferences instance models desktop with no phone storage.
      SharedPreferences.setMockInitialValues({});
      final desktop = BadgeRepository(
        createAccountState: AccountStateRepository.new,
        nostrClient: nostrClient,
        signer: () => dismissalSigner,
        sharedPreferences: await SharedPreferences.getInstance(),
        currentPubkey: () => _pubkey(1),
        signEvent:
            ({
              required kind,
              required content,
              required tags,
              createdAt,
            }) async => _event(
              id: _eventId(901 + kind),
              pubkey: _pubkey(1),
              kind: kind,
              content: content,
              createdAt: createdAt ?? 1000,
              tags: tags,
            ),
      );

      expect((await desktop.loadAwardedBadges()).single.isHidden, isTrue);
    });

    group('onAccountCreated', () {
      test(
        'forwards the exact account drain through the repository facade',
        () async {
          await repository.hideAward('30009:${_pubkey(2)}:daily-diviner');
          expect(accountClosers.keys, [_pubkey(1)]);
          await accountClosers[_pubkey(1)]!();
          await expectLater(
            repository.unhideAward('30009:${_pubkey(2)}:daily-diviner'),
            throwsStateError,
          );
          await repository.closeAccountState();
        },
      );
    });

    test('hideAward caches an account dismissal', () async {
      final award = _awardEvent(
        id: _eventId(11),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
        recipients: [_pubkey(1)],
      );
      _stubQueries(nostrClient, {
        'awarded': [award],
      });

      await repository.hideAward('30009:${_pubkey(2)}:daily-diviner');

      // Still returned, flagged rather than dropped, so it can be restored.
      final awards = await repository.loadAwardedBadges();
      expect(awards.single.isHidden, isTrue);
      expect(
        preferences.getStringList('dismissed_badge_coordinates_${_pubkey(1)}'),
        ['30009:${_pubkey(2)}:daily-diviner'],
      );
    });

    test('hideAward survives the same badge being awarded again', () async {
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      final first = _awardEvent(
        id: _eventId(11),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
      );
      final reAward = _awardEvent(
        id: _eventId(12),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
        createdAt: 2000,
      );
      _stubQueries(nostrClient, {
        'awarded': [first],
      });
      await repository.hideAward(coordinate);

      _stubQueries(nostrClient, {
        'awarded': [first, reAward],
      });

      final awards = await repository.loadAwardedBadges();
      expect(awards.single.awardEventId, _eventId(12));
      expect(awards.single.isHidden, isTrue);
    });

    test('a dismissal stored per award event migrates to its badge', () async {
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      final dismissed = _awardEvent(
        id: _eventId(13),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
      );
      final reAward = _awardEvent(
        id: _eventId(14),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
        createdAt: 2000,
      );
      await preferences.setStringList('dismissed_badge_awards_${_pubkey(1)}', [
        _eventId(13),
      ]);
      _stubQueries(nostrClient, {
        'awarded': [dismissed, reAward],
      });

      final awards = await repository.loadAwardedBadges();

      expect(awards.single.isHidden, isTrue);
      expect(
        preferences.getStringList('dismissed_badge_coordinates_${_pubkey(1)}'),
        [coordinate],
      );
      expect(
        preferences.getStringList('dismissed_badge_awards_${_pubkey(1)}'),
        isNull,
      );
    });

    test('a dismissal never hides a badge pinned to the profile', () async {
      // Reachable from data an older build left behind: reject award A,
      // the issuer re-awards the badge as B, the old per-award dismissal
      // no longer matches so the row comes back, the user accepts it. The
      // migration then maps A onto the badge — and hiding it would strand
      // the badge on the profile, since the hidden section only restores.
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      await preferences.setStringList('dismissed_badge_awards_${_pubkey(1)}', [
        _eventId(60),
      ]);
      _stubQueries(nostrClient, {
        'awarded': [
          _awardEvent(
            id: _eventId(60),
            issuerPubkey: _pubkey(2),
            definitionCoordinate: coordinate,
            recipients: [_pubkey(1)],
          ),
          _awardEvent(
            id: _eventId(61),
            issuerPubkey: _pubkey(2),
            definitionCoordinate: coordinate,
            recipients: [_pubkey(1)],
            createdAt: 2000,
          ),
        ],
        'profileCurrent:${_pubkey(1)}': [
          _profileBadgesEvent(
            id: _eventId(62),
            pubkey: _pubkey(1),
            createdAt: 3000,
            tags: [
              ['a', coordinate],
              ['e', _eventId(61)],
            ],
          ),
        ],
      });

      final awards = await repository.loadAwardedBadges();

      expect(awards.single.isAccepted, isTrue);
      expect(awards.single.isHidden, isFalse);
    });

    test(
      'the dismissal takes effect again once the badge is unpinned',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        final award = _awardEvent(
          id: _eventId(63),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileCurrent:${_pubkey(1)}': [
            _profileBadgesEvent(
              id: _eventId(64),
              pubkey: _pubkey(1),
              tags: [
                ['a', coordinate],
                ['e', _eventId(63)],
              ],
            ),
          ],
        });
        await repository.hideAward(coordinate);
        expect((await repository.loadAwardedBadges()).single.isHidden, isFalse);

        _stubQueries(nostrClient, {
          'awarded': [award],
        });

        expect((await repository.loadAwardedBadges()).single.isHidden, isTrue);
      },
    );

    test('a dismissal whose award is unavailable is kept for later', () async {
      await preferences.setStringList('dismissed_badge_awards_${_pubkey(1)}', [
        _eventId(15),
      ]);

      await repository.loadAwardedBadges();

      expect(
        preferences.getStringList('dismissed_badge_awards_${_pubkey(1)}'),
        [_eventId(15)],
      );
    });

    test('migrating one dismissal leaves the unresolved one behind', () async {
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      await preferences.setStringList('dismissed_badge_awards_${_pubkey(1)}', [
        _eventId(18),
        _eventId(19),
      ]);
      _stubQueries(nostrClient, {
        'awarded': [
          _awardEvent(
            id: _eventId(18),
            issuerPubkey: _pubkey(2),
            definitionCoordinate: coordinate,
            recipients: [_pubkey(1)],
          ),
        ],
      });

      await repository.loadAwardedBadges();

      expect(
        preferences.getStringList('dismissed_badge_coordinates_${_pubkey(1)}'),
        [coordinate],
      );
      expect(
        preferences.getStringList('dismissed_badge_awards_${_pubkey(1)}'),
        [_eventId(19)],
      );
    });

    group('a hidden issuer', () {
      late BadgeRepository blocked;

      setUp(() {
        blocked = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
          isHiddenPubkey: (pubkey) => pubkey == _pubkey(3),
        );
      });

      test('has its unaccepted awards dropped', () async {
        _stubQueries(nostrClient, {
          'awarded': [
            _awardEvent(
              id: _eventId(16),
              issuerPubkey: _pubkey(2),
              definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
              recipients: [_pubkey(1)],
            ),
            _awardEvent(
              id: _eventId(17),
              issuerPubkey: _pubkey(3),
              definitionCoordinate: '30009:${_pubkey(3)}:unwanted',
              recipients: [_pubkey(1)],
            ),
          ],
        });

        final awards = await blocked.loadAwardedBadges();

        expect(awards.single.awardEventId, _eventId(16));
      });

      test('keeps an award the user already accepted', () async {
        final coordinate = '30009:${_pubkey(3)}:unwanted';
        _stubQueries(nostrClient, {
          'awarded': [
            _awardEvent(
              id: _eventId(17),
              issuerPubkey: _pubkey(3),
              definitionCoordinate: coordinate,
              recipients: [_pubkey(1)],
            ),
          ],
          'profileCurrent:${_pubkey(1)}': [
            _profileBadgesEvent(
              id: _eventId(18),
              pubkey: _pubkey(1),
              tags: [
                ['a', coordinate],
                ['e', _eventId(17)],
              ],
            ),
          ],
        });

        final awards = await blocked.loadAwardedBadges();

        // Pinned to the profile, so it has to stay reachable to be removed.
        expect(awards.single.isAccepted, isTrue);
      });
    });

    test('loadAwardedBadges loads each unique definition once', () async {
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      final awardA = _awardEvent(
        id: _eventId(20),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
      );
      final awardB = _awardEvent(
        id: _eventId(21),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
      );
      final definition = _definitionEvent(
        pubkey: _pubkey(2),
        dTag: 'daily-diviner',
        name: 'Diviner of the Day',
      );
      final callCounts = _stubQueries(nostrClient, {
        'awarded': [awardA, awardB],
        'definition:$coordinate': [definition],
      });

      final awards = await repository.loadAwardedBadges();

      // Both awards name the same badge, so they collapse to one card; the
      // definition is still only fetched once for the pair.
      expect(awards, hasLength(1));
      expect(
        awards.map((award) => award.definition?.name),
        everyElement('Diviner of the Day'),
      );
      expect(callCounts['definition:$coordinate'], 1);
    });

    test('loadAwardedBadges keeps only the newest award per badge', () async {
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      final older = _awardEvent(
        id: _eventId(20),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
      );
      final newer = _awardEvent(
        id: _eventId(21),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
        createdAt: 2000,
      );
      _stubQueries(nostrClient, {
        'awarded': [older, newer],
      });

      final awards = await repository.loadAwardedBadges();

      // Listing both would leave a row that can never resolve: the profile
      // badge list references exactly one award per badge.
      expect(awards, hasLength(1));
      expect(awards.single.awardEventId, _eventId(21));
    });

    test(
      'loadIssuedBadges checks each unique recipient once across awards',
      () async {
        final coordinate = '30009:${_pubkey(1)}:creator-badge';
        final awardA = _awardEvent(
          id: _eventId(32),
          issuerPubkey: _pubkey(1),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(2)],
        );
        final awardB = _awardEvent(
          id: _eventId(33),
          issuerPubkey: _pubkey(1),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(2)],
        );
        final callCounts = _stubQueries(nostrClient, {
          'issued': [awardA, awardB],
        });

        final issued = await repository.loadIssuedBadges();

        // One badge, one recipient — the second award supersedes the first
        // instead of adding a row that can never resolve.
        expect(issued, hasLength(1));
        expect(issued.single.recipients, hasLength(1));
        expect(callCounts['profileCurrent:${_pubkey(2)}'], 1);
        expect(callCounts['profileLegacy:${_pubkey(2)}'], 1);
        expect(callCounts['definition:$coordinate'], 1);
      },
    );

    test(
      'loads a dashboard roster with a single batch of recipient profiles',
      () async {
        final recipients = List.generate(50, (i) => _pubkey(i + 2));
        final calls = _stubQueries(nostrClient, {
          'issued': [
            _awardEvent(
              id: _eventId(32),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: '30009:${_pubkey(1)}:community',
              recipients: recipients,
            ),
          ],
        });
        final dashboard = await repository.loadDashboard();
        expect(
          dashboard.issued.single.recipients.map((r) => r.pubkey),
          recipients,
        );
        expect(calls['profileCurrentBatch:${recipients.join(',')}'], 1);
        expect(calls['profileLegacyBatch:${recipients.join(',')}'], 1);
        expect(calls['profileCurrent:${recipients.first}'], isNull);
      },
    );

    test(
      'loadDashboard shares the own profile badges lookup between halves',
      () async {
        final awardedAward = _awardEvent(
          id: _eventId(22),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
          recipients: [_pubkey(1)],
        );
        final selfIssuedAward = _awardEvent(
          id: _eventId(23),
          issuerPubkey: _pubkey(1),
          definitionCoordinate: '30009:${_pubkey(1)}:creator-badge',
          recipients: [_pubkey(1)],
        );
        final callCounts = _stubQueries(nostrClient, {
          'awarded': [awardedAward],
          'issued': [selfIssuedAward],
        });

        final dashboard = await repository.loadDashboard();

        expect(dashboard.awarded, hasLength(1));
        expect(dashboard.issued, hasLength(1));
        expect(callCounts['profileCurrent:${_pubkey(1)}'], 1);
        expect(callCounts['profileLegacy:${_pubkey(1)}'], 1);
      },
    );

    test(
      'dashboard shares a pending own profile with a partially overlapping batch',
      () async {
        final coordinate = '30009:${_pubkey(1)}:community';
        final award = _awardEvent(
          id: _eventId(201),
          issuerPubkey: _pubkey(1),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1), _pubkey(2), _pubkey(3)],
        );
        Event profile(int n) => _profileBadgesEvent(
          id: _eventId(210 + n),
          pubkey: _pubkey(n),
          tags: [
            ['a', coordinate],
            ['e', award.id],
          ],
        );
        final counts = _stubQueries(nostrClient, {
          'awarded': [award],
          'issued': [award],
          'profileCurrent:${_pubkey(1)}': [profile(1)],
          'profileCurrentBatch:${_pubkey(2)},${_pubkey(3)}': [
            profile(2),
            profile(3),
          ],
        });
        final dashboard = await repository.loadDashboard();
        expect(dashboard.awarded.single.isAccepted, isTrue);
        expect(dashboard.issued.single.recipients.map((r) => r.isAccepted), [
          true,
          true,
          true,
        ]);
        expect(counts['profileCurrent:${_pubkey(1)}'], 1);
        expect(counts['profileLegacy:${_pubkey(1)}'], 1);
        expect(counts['profileCurrentBatch:${_pubkey(2)},${_pubkey(3)}'], 1);
        expect(counts['profileLegacyBatch:${_pubkey(2)},${_pubkey(3)}'], 1);
        expect(
          counts.keys.where((k) => k.contains('${_pubkey(1)},${_pubkey(2)}')),
          isEmpty,
        );
      },
    );

    test('loadAwardedBadges rethrows when a definition query fails', () async {
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      final award = _awardEvent(
        id: _eventId(24),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
      );
      _stubQueries(
        nostrClient,
        {
          'awarded': [award],
        },
        errorsByQueryKey: {
          'definition:$coordinate': Exception('relay unavailable'),
        },
      );

      await expectLater(repository.loadAwardedBadges(), throwsException);
    });

    test(
      'loadIssuedBadges preserves recipient order after batched acceptance reads',
      () async {
        final coordinate = '30009:${_pubkey(1)}:creator-badge';
        final award = _awardEvent(
          id: _eventId(25),
          issuerPubkey: _pubkey(1),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(2), _pubkey(3)],
        );
        final acceptance = _profileBadgesEvent(
          id: _eventId(26),
          pubkey: _pubkey(3),
          tags: [
            ['a', coordinate],
            ['e', _eventId(25)],
          ],
        );
        _stubQueries(nostrClient, {
          'issued': [award],
          'profileCurrentBatch:${_pubkey(2)},${_pubkey(3)}': [acceptance],
        });

        final issued = await repository.loadIssuedBadges();

        final recipients = issued.single.recipients;
        expect(
          [for (final recipient in recipients) recipient.pubkey],
          [_pubkey(2), _pubkey(3)],
        );
        expect(recipients[0].isAccepted, isFalse);
        expect(recipients[1].isAccepted, isTrue);
      },
    );

    test(
      'loadAwardedBadges uses newer legacy profile badges over older current',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        final award = _awardEvent(
          id: _eventId(27),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
        final olderCurrentProfileBadges = _profileBadgesEvent(
          id: _eventId(28),
          pubkey: _pubkey(1),
          tags: [
            ['a', coordinate],
            ['e', _eventId(27)],
          ],
        );
        final newerLegacyWithoutAward = _event(
          id: _eventId(29),
          pubkey: _pubkey(1),
          kind: EventKind.badgeSet,
          createdAt: 2000,
          tags: [
            ['d', 'profile_badges'],
            ['a', '30009:${_pubkey(3)}:weekly-diviner'],
            ['e', _eventId(30)],
          ],
        );
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileCurrent:${_pubkey(1)}': [olderCurrentProfileBadges],
          'profileLegacy:${_pubkey(1)}': [newerLegacyWithoutAward],
        });

        final awards = await repository.loadAwardedBadges();

        // The list is length 2: the winning list pins a different badge,
        // so this one is unaccepted, and that other pin has no award event
        // and is listed on its own.
        expect(awards, hasLength(2));
        expect(_byCoordinate(awards, coordinate).isAccepted, isFalse);
      },
    );

    test(
      'loadAwardedBadges uses newer current profile badges over older legacy',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        final award = _awardEvent(
          id: _eventId(34),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
        final newerCurrentProfileBadges = _profileBadgesEvent(
          id: _eventId(35),
          pubkey: _pubkey(1),
          createdAt: 3000,
          tags: [
            ['a', coordinate],
            ['e', _eventId(34)],
          ],
        );
        final olderLegacyWithoutAward = _event(
          id: _eventId(36),
          pubkey: _pubkey(1),
          kind: EventKind.badgeSet,
          createdAt: 2000,
          tags: [
            ['d', 'profile_badges'],
            ['a', '30009:${_pubkey(3)}:weekly-diviner'],
            ['e', _eventId(37)],
          ],
        );
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileCurrent:${_pubkey(1)}': [newerCurrentProfileBadges],
          'profileLegacy:${_pubkey(1)}': [olderLegacyWithoutAward],
        });

        final awards = await repository.loadAwardedBadges();

        expect(awards.single.isAccepted, isTrue);
      },
    );

    test(
      'loadAwardedBadges treats newer empty profile badges as authoritative',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        final award = _awardEvent(
          id: _eventId(38),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
        final newerEmptyProfileBadges = _profileBadgesEvent(
          id: _eventId(39),
          pubkey: _pubkey(1),
          createdAt: 3000,
          tags: const [],
        );
        final olderLegacyWithAward = _event(
          id: _eventId(40),
          pubkey: _pubkey(1),
          kind: EventKind.badgeSet,
          createdAt: 2000,
          tags: [
            ['d', 'profile_badges'],
            ['a', coordinate],
            ['e', _eventId(38)],
          ],
        );
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileCurrent:${_pubkey(1)}': [newerEmptyProfileBadges],
          'profileLegacy:${_pubkey(1)}': [olderLegacyWithAward],
        });

        final awards = await repository.loadAwardedBadges();

        expect(awards.single.isAccepted, isFalse);
      },
    );

    test(
      'loadAwardedBadges prefers current profile badges when timestamps tie',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        final award = _awardEvent(
          id: _eventId(41),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
        final currentProfileBadges = _profileBadgesEvent(
          id: _eventId(43),
          pubkey: _pubkey(1),
          createdAt: 3000,
          tags: [
            ['a', coordinate],
            ['e', _eventId(41)],
          ],
        );
        final legacyWithoutAward = _event(
          id: _eventId(42),
          pubkey: _pubkey(1),
          kind: EventKind.badgeSet,
          createdAt: 3000,
          tags: [
            ['d', 'profile_badges'],
            ['a', '30009:${_pubkey(3)}:weekly-diviner'],
            ['e', _eventId(44)],
          ],
        );
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileCurrent:${_pubkey(1)}': [currentProfileBadges],
          'profileLegacy:${_pubkey(1)}': [legacyWithoutAward],
        });

        final awards = await repository.loadAwardedBadges();

        expect(awards.single.isAccepted, isTrue);
      },
    );

    test(
      'loadAwardedBadges uses lowest event id when same-kind timestamps tie',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        final award = _awardEvent(
          id: _eventId(46),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
        final higherIdWithAward = _profileBadgesEvent(
          id: _eventId(48),
          pubkey: _pubkey(1),
          createdAt: 3000,
          tags: [
            ['a', coordinate],
            ['e', _eventId(46)],
          ],
        );
        final lowerIdWithoutAward = _profileBadgesEvent(
          id: _eventId(47),
          pubkey: _pubkey(1),
          createdAt: 3000,
          tags: [
            ['a', '30009:${_pubkey(3)}:weekly-diviner'],
            ['e', _eventId(49)],
          ],
        );
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileCurrent:${_pubkey(1)}': [
            higherIdWithAward,
            lowerIdWithoutAward,
          ],
        });

        final awards = await repository.loadAwardedBadges();

        // The list is length 2: the winning list pins a different badge,
        // so this one is unaccepted, and that other pin has no award event
        // and is listed on its own.
        expect(awards, hasLength(2));
        expect(_byCoordinate(awards, coordinate).isAccepted, isFalse);
      },
    );

    test(
      'loadIssuedBadges caps recipient checks at recipientCheckLimit',
      () async {
        final award = _awardEvent(
          id: _eventId(31),
          issuerPubkey: _pubkey(1),
          definitionCoordinate: '30009:${_pubkey(1)}:creator-badge',
          recipients: [_pubkey(2), _pubkey(3), _pubkey(4)],
        );
        final callCounts = _stubQueries(nostrClient, {
          'issued': [award],
        });

        final issued = await repository.loadIssuedBadges(
          recipientCheckLimit: 2,
        );

        // Everyone awarded is listed; the limit bounds the acceptance
        // lookups, so the recipient past it carries no status rather than
        // being dropped from the list.
        expect(
          [for (final recipient in issued.single.recipients) recipient.pubkey],
          [_pubkey(2), _pubkey(3), _pubkey(4)],
        );
        expect(
          [
            for (final recipient in issued.single.recipients)
              recipient.isAccepted,
          ],
          [false, false, null],
        );
        expect(callCounts['profileCurrent:${_pubkey(4)}'], isNull);
      },
    );

    test(
      'loadIssuedBadges marks recipients accepted when they publish award',
      () async {
        final issuedAward = _awardEvent(
          id: _eventId(12),
          issuerPubkey: _pubkey(1),
          definitionCoordinate: '30009:${_pubkey(1)}:creator-badge',
          recipients: [_pubkey(2)],
        );
        final recipientProfileBadges = _profileBadgesEvent(
          id: _eventId(13),
          pubkey: _pubkey(2),
          tags: [
            ['a', '30009:${_pubkey(1)}:creator-badge'],
            ['e', _eventId(12)],
          ],
        );
        _stubQueries(nostrClient, {
          'issued': [issuedAward],
          'profileCurrent:${_pubkey(2)}': [recipientProfileBadges],
        });

        final issued = await repository.loadIssuedBadges();

        expect(issued, hasLength(1));
        expect(issued.single.coordinate, '30009:${_pubkey(1)}:creator-badge');
        expect(issued.single.recipients.single.pubkey, _pubkey(2));
        expect(issued.single.recipients.single.isAccepted, isTrue);
      },
    );

    test(
      'acceptAward keeps an already-accepted award and preserves relay hints',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        final award = _awardEvent(
          id: _eventId(42),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
        final existingProfileBadges = _signed(
          _profileBadgesEvent(
            id: _eventId(43),
            pubkey: _pubkey(1),
            tags: [
              ['a', coordinate],
              ['e', _eventId(42), 'wss://relay.divine.video'],
            ],
          ),
        );
        _stubQueries(nostrClient, {
          'profileCurrent:${_pubkey(1)}': [existingProfileBadges],
        });

        await repository.acceptAward(
          BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
        );

        final event = lastSignedEvent();
        expect(event, isNotNull);
        expect(event!.tags, [
          ['a', coordinate],
          ['e', _eventId(42), 'wss://relay.divine.video'],
        ]);
      },
    );

    test('acceptAward replaces an earlier award for the same badge', () async {
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      final newer = _awardEvent(
        id: _eventId(45),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: coordinate,
        recipients: [_pubkey(1)],
        createdAt: 2000,
      );
      _stubQueries(nostrClient, {
        'profileCurrent:${_pubkey(1)}': [
          _signed(
            _profileBadgesEvent(
              id: _eventId(46),
              pubkey: _pubkey(1),
              tags: [
                ['a', coordinate],
                ['e', _eventId(44)],
              ],
            ),
          ),
        ],
      });

      await repository.acceptAward(
        BadgeAwardViewData(award: Nip58BadgeParser.parseAward(newer)!),
      );

      // One a/e pair per badge: a second pair for the same coordinate
      // renders the badge twice on the profile.
      expect(lastSignedEvent()!.tags, [
        ['a', coordinate],
        ['e', _eventId(45)],
      ]);
    });

    test(
      'loadAwardedBadges drops awards not signed by the badge issuer',
      () async {
        final coordinate = '30009:${_pubkey(2)}:daily-diviner';
        _stubQueries(nostrClient, {
          'awarded': [
            _awardEvent(
              id: _eventId(47),
              // Anyone can publish a kind 8 pointing at someone else's
              // coordinate; the p filter alone would let it through.
              issuerPubkey: _pubkey(3),
              definitionCoordinate: coordinate,
              recipients: [_pubkey(1)],
            ),
          ],
        });

        expect(await repository.loadAwardedBadges(), isEmpty);
      },
    );

    test(
      'acceptAward throws a BadgeSigningException when signing fails',
      () async {
        final failingRepository = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );
        final award = _awardEvent(
          id: _eventId(44),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
          recipients: [_pubkey(1)],
        );

        await expectLater(
          failingRepository.acceptAward(
            BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
          ),
          throwsA(isA<BadgeSigningException>()),
        );
      },
    );

    test(
      'acceptAward throws a BadgePublishException when no relay accepts',
      () async {
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
          invocation,
        ) async {
          final event = invocation.positionalArguments.single as Event;
          return _rejectedPublishOutcome(event);
        });
        final award = _awardEvent(
          id: _eventId(45),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
          recipients: [_pubkey(1)],
        );

        await expectLater(
          repository.acceptAward(
            BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
          ),
          throwsA(
            isA<BadgePublishException>()
                .having(
                  (error) => error.outcome.acceptedBy,
                  'acceptedBy',
                  isEmpty,
                )
                .having(
                  (error) => error.toString(),
                  'toString',
                  contains('Could not publish profile badges event'),
                ),
          ),
        );
        verifyNever(() => nostrClient.publishEvent(any()));
      },
    );

    test('acceptAward refuses work without a current pubkey', () async {
      // A working signer is injected so the only possible failure source is
      // the missing-pubkey guard. If that guard were removed the signer would
      // succeed and this test would fail — so it can fail for the right reason
      // rather than being satisfied by an unrelated null-signer StateError.
      final anonymousRepository = BadgeRepository(
        createAccountState: AccountStateRepository.new,
        nostrClient: nostrClient,
        signer: () => dismissalSigner,
        sharedPreferences: preferences,
        currentPubkey: () => null,
        signEvent:
            ({
              required kind,
              required content,
              required tags,
              createdAt,
            }) async => _event(
              id: _eventId(946),
              pubkey: _pubkey(1),
              kind: kind,
              tags: tags,
              content: content,
              createdAt: createdAt ?? 1000,
            ),
      );
      final award = _awardEvent(
        id: _eventId(46),
        issuerPubkey: _pubkey(2),
        definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
        recipients: [_pubkey(1)],
      );

      await expectLater(
        anonymousRepository.acceptAward(
          BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
        ),
        throwsA(
          isA<BadgeAccountUnavailableException>().having(
            (error) => error.toString(),
            'diagnostic',
            contains('Cannot load badges without a current pubkey'),
          ),
        ),
      );
    });

    test(
      'acceptAward bases new profile badges on the newest of multiple events',
      () async {
        final award = _awardEvent(
          id: _eventId(47),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
          recipients: [_pubkey(1)],
        );
        final olderProfileBadges = _signed(
          _event(
            id: _eventId(48),
            pubkey: _pubkey(1),
            kind: EventKind.profileBadges,
            createdAt: 500,
            tags: [
              ['a', '30009:${_pubkey(3)}:older-badge'],
              ['e', _eventId(49)],
            ],
          ),
        );
        final newerProfileBadges = _signed(
          _event(
            id: _eventId(50),
            pubkey: _pubkey(1),
            kind: EventKind.profileBadges,
            createdAt: 2000,
            tags: [
              ['a', '30009:${_pubkey(3)}:newer-badge'],
              ['e', _eventId(51)],
            ],
          ),
        );
        _stubQueries(nostrClient, {
          'profileCurrent:${_pubkey(1)}': [
            olderProfileBadges,
            newerProfileBadges,
          ],
        });

        await repository.acceptAward(
          BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
        );

        final event = lastSignedEvent();
        expect(event, isNotNull);
        expect(event!.tags, [
          ['a', '30009:${_pubkey(3)}:newer-badge'],
          ['e', _eventId(51)],
          ['a', '30009:${_pubkey(2)}:daily-diviner'],
          ['e', _eventId(47)],
        ]);
      },
    );

    group('loadCoordinatesAwardedTo', () {
      final ownCoordinate = '30009:${_pubkey(1)}:scene-stealer';

      test(
        'returns the badges the user awarded to that one recipient',
        () async {
          final callCounts = _stubQueries(nostrClient, {
            'issuedTo:${_pubkey(2)}': [
              _signed(
                _awardEvent(
                  id: _eventId(70),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: ownCoordinate,
                  recipients: [_pubkey(2)],
                ),
              ),
              // A relay that ignores the `p` filter.
              _signed(
                _awardEvent(
                  id: _eventId(71),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: '30009:${_pubkey(1)}:night-owl',
                  recipients: [_pubkey(3)],
                ),
              ),
              // A relay that ignores the `authors` filter.
              _signed(
                _awardEvent(
                  id: _eventId(72),
                  issuerPubkey: _pubkey(3),
                  definitionCoordinate: '30009:${_pubkey(3)}:copycat',
                  recipients: [_pubkey(2)],
                ),
              ),
              // Signed by the user for a badge someone else issued.
              _signed(
                _awardEvent(
                  id: _eventId(73),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: '30009:${_pubkey(3)}:borrowed',
                  recipients: [_pubkey(2)],
                ),
              ),
              // Claims the user as author but carries no valid signature.
              _awardEvent(
                id: _eventId(75),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: '30009:${_pubkey(1)}:forged',
                recipients: [_pubkey(2)],
              ),
              // Not a parsable award.
              _event(
                id: _eventId(74),
                pubkey: _pubkey(1),
                kind: EventKind.badgeAward,
              ),
            ],
          });

          when(
            () => nostrClient.readEvents(
              any(),
              useCache: any(named: 'useCache'),
              maxCollectedEvents: any(named: 'maxCollectedEvents'),
            ),
          ).thenAnswer(
            (call) async => QueryResult(
              events: await nostrClient.queryEvents(
                call.positionalArguments.single as List<Filter>,
              ),
              endedBy: QueryEnd.complete,
            ),
          );

          final coordinates = await repository.loadCoordinatesAwardedTo(
            _pubkey(2),
          );

          expect(coordinates, {ownCoordinate});
          expect(callCounts, {'issuedTo:${_pubkey(2)}': 1});
          verify(
            () => nostrClient.readEvents(
              any(),
              useCache: false,
              maxCollectedEvents: 100,
            ),
          ).called(1);
        },
      );

      for (final (label, result) in [
        (
          'did not finish',
          const QueryResult(events: [], endedBy: QueryEnd.settledEarly),
        ),
        (
          'missed a readable relay',
          const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            unsentNetworkRelayCount: 1,
          ),
        ),
        (
          'left a relay unanswered',
          const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            unansweredRelayCount: 1,
          ),
        ),
        (
          'may have been capped',
          const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            possiblyCapped: true,
            hasCapEvidence: true,
          ),
        ),
      ]) {
        test('throws when the read $label', () async {
          when(
            () => nostrClient.readEvents(
              any(),
              useCache: any(named: 'useCache'),
              maxCollectedEvents: any(named: 'maxCollectedEvents'),
            ),
          ).thenAnswer((_) async => result);

          await expectLater(
            repository.loadCoordinatesAwardedTo(_pubkey(2)),
            throwsA(isA<BadgeReadIncompleteException>()),
          );
        });
      }
    });

    group('loadCreatedBadges', () {
      test(
        'keeps the newest definition per identifier, newest first',
        () async {
          _stubQueries(nostrClient, {
            'created:${_pubkey(1)}': [
              _definitionEvent(
                id: _eventId(60),
                pubkey: _pubkey(1),
                dTag: 'scene-stealer',
                name: 'Scene Stealer',
              ),
              _definitionEvent(
                id: _eventId(61),
                pubkey: _pubkey(1),
                dTag: 'scene-stealer',
                name: 'Scene Stealer v2',
                createdAt: 3000,
              ),
              _definitionEvent(
                id: _eventId(62),
                pubkey: _pubkey(1),
                dTag: 'loop-of-the-week',
                name: 'Loop of the Week',
                createdAt: 2000,
              ),
              // Missing the `d` tag, so it is not a definition at all.
              _event(
                id: _eventId(63),
                pubkey: _pubkey(1),
                kind: EventKind.badgeDefinition,
                tags: const [
                  ['name', 'Nameless'],
                ],
              ),
            ],
          });

          final created = await repository.loadCreatedBadges();

          expect(created.map((badge) => badge.displayName), [
            'Scene Stealer v2',
            'Loop of the Week',
          ]);
          expect(created.first.coordinate, '30009:${_pubkey(1)}:scene-stealer');
        },
      );

      // A definition with no `name` tag falls back to the identifier, which
      // is raw event text. The headless flutter_tester does not throw on a
      // lone surrogate — only the real engine does — so this asserts the
      // value rather than a rendered badge row.
      test(
        'replaces a lone surrogate in the identifier fallback name',
        () async {
          final dTag = 'scene${String.fromCharCode(0xD83D)}stealer';
          _stubQueries(nostrClient, {
            'created:${_pubkey(1)}': [
              // No `name` tag, so displayName falls back to the identifier.
              _event(
                id: _eventId(90),
                pubkey: _pubkey(1),
                kind: EventKind.badgeDefinition,
                tags: [
                  ['d', dTag],
                ],
              ),
            ],
          });

          final created = await repository.loadCreatedBadges();

          expect(created.single.displayName, 'scene\u{FFFD}stealer');
          // The address keeps the raw identifier: sanitizing it would point
          // at a badge that does not exist.
          expect(created.single.coordinate, '30009:${_pubkey(1)}:$dTag');
        },
      );

      test('counts awards and distinct recipients per definition', () async {
        const coordinate = 'scene-stealer';
        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [
            _definitionEvent(
              id: _eventId(64),
              pubkey: _pubkey(1),
              dTag: coordinate,
              name: 'Scene Stealer',
            ),
          ],
          'issued': [
            _awardEvent(
              id: _eventId(65),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: '30009:${_pubkey(1)}:$coordinate',
              recipients: [_pubkey(2), _pubkey(3)],
            ),
            _awardEvent(
              id: _eventId(66),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: '30009:${_pubkey(1)}:$coordinate',
              recipients: [_pubkey(3)],
            ),
            // Award for a badge the user never defined.
            _awardEvent(
              id: _eventId(67),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: '30009:${_pubkey(1)}:other',
              recipients: [_pubkey(4)],
            ),
          ],
        });

        final created = await repository.loadCreatedBadges();

        expect(created.single.awardCount, 2);
        expect(created.single.recipientCount, 2);
        expect(created.single.recipientPubkeys, {_pubkey(2), _pubkey(3)});
      });

      test('reports no awards for a definition nobody received', () async {
        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [
            _definitionEvent(
              id: _eventId(68),
              pubkey: _pubkey(1),
              dTag: 'scene-stealer',
              name: 'Scene Stealer',
              imageUrl: 'https://media.divine.video/scene.png',
            ),
          ],
        });

        final created = await repository.loadCreatedBadges();

        expect(created.single.awardCount, 0);
        expect(created.single.recipientCount, 0);
        expect(created.single.recipientPubkeys, isEmpty);
        expect(created.single.imageUrl, 'https://media.divine.video/scene.png');
      });

      test('falls back to the thumbnail when there is no image', () async {
        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [
            _definitionEvent(
              id: _eventId(69),
              pubkey: _pubkey(1),
              dTag: 'scene-stealer',
              name: 'Scene Stealer',
              thumbnails: const ['https://media.divine.video/thumb.png'],
            ),
          ],
        });

        final created = await repository.loadCreatedBadges();

        expect(created.single.imageUrl, 'https://media.divine.video/thumb.png');
      });

      test('refuses work without a current pubkey', () async {
        final anonymous = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => null,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );

        await expectLater(
          anonymous.loadCreatedBadges(),
          throwsA(isA<BadgeAccountUnavailableException>()),
        );
      });
    });

    test('loadIssuedBadges lists newest badge first and names it', () async {
      _stubQueries(nostrClient, {
        'issued': [
          _awardEvent(
            id: _eventId(80),
            issuerPubkey: _pubkey(1),
            definitionCoordinate: '30009:${_pubkey(1)}:older-badge',
            recipients: [_pubkey(2)],
          ),
          _awardEvent(
            id: _eventId(81),
            issuerPubkey: _pubkey(1),
            definitionCoordinate: '30009:${_pubkey(1)}:newer-badge',
            recipients: [_pubkey(3)],
            createdAt: 5000,
          ),
        ],
        'definition:30009:${_pubkey(1)}:newer-badge': [
          _definitionEvent(
            id: _eventId(82),
            pubkey: _pubkey(1),
            dTag: 'newer-badge',
            name: 'Newer Badge',
          ),
        ],
      });

      final issued = await repository.loadIssuedBadges();

      expect(issued.map((badge) => badge.displayName), [
        'Newer Badge',
        // No definition on the relay, so the identifier stands in.
        'older-badge',
      ]);
    });

    group('accepting reflects before the relay serves the write back', () {
      final coordinate = '30009:${_pubkey(2)}:daily-diviner';
      late Event award;

      setUp(() {
        award = _awardEvent(
          id: _eventId(70),
          issuerPubkey: _pubkey(2),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        );
      });

      test('a reload right after accepting shows the badge accepted', () async {
        // The relay OKs the kind:10008 but keeps serving the previous list,
        // which is the window the dashboard used to render as "not accepted"
        // until the user pulled to refresh.
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileCurrent:${_pubkey(1)}': [
            _signed(
              _profileBadgesEvent(
                id: _eventId(71),
                pubkey: _pubkey(1),
                tags: const [],
                createdAt: 500,
              ),
            ),
          ],
        });

        await repository.acceptAward(
          BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
        );

        expect(
          (await repository.loadAwardedBadges()).single.isAccepted,
          isTrue,
        );
      });

      test('the badge page shows it accepted right after accepting', () async {
        _stubQueries(nostrClient, {
          'awardsFor:$coordinate': [award],
          'profileCurrent:${_pubkey(1)}': [
            _signed(
              _profileBadgesEvent(
                id: _eventId(71),
                pubkey: _pubkey(1),
                tags: const [],
                createdAt: 500,
              ),
            ),
          ],
        });

        await repository.acceptAward(
          BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
        );
        final detail = await repository.loadViewerDetail(
          BadgeCoordinate(pubkey: _pubkey(2), identifier: 'daily-diviner'),
        );

        expect(detail.viewerAward?.isAccepted, isTrue);
      });

      test('a genuinely newer list from another device still wins', () async {
        _stubQueries(nostrClient, {
          'awarded': [award],
        });
        await repository.acceptAward(
          BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
        );
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileCurrent:${_pubkey(1)}': [
            _profileBadgesEvent(
              id: _eventId(72),
              pubkey: _pubkey(1),
              tags: const [],
              createdAt: lastSignedEvent()!.createdAt + 1,
            ),
          ],
        });

        expect(
          (await repository.loadAwardedBadges()).single.isAccepted,
          isFalse,
        );
      });

      test('another account does not inherit the published list', () async {
        _stubQueries(nostrClient, {
          'awarded': [award],
          'profileCurrent:${_pubkey(1)}': const [],
        });
        await repository.acceptAward(
          BadgeAwardViewData(award: Nip58BadgeParser.parseAward(award)!),
        );

        final badges = await repository.loadAcceptedBadgesForProfile(
          _pubkey(2),
        );

        expect(badges, isEmpty);
      });
    });

    group('editing reflects before the relay serves the write back', () {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(1),
        identifier: 'scene-stealer',
      );

      setUp(() => _stubFullAnswers(nostrClient));

      /// The relay keeps answering with the pre-edit definition, which is the
      /// window the badge used to keep its old name in.
      void stubStaleDefinition() {
        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [
            _signed(
              _definitionEvent(
                id: _eventId(60),
                pubkey: _pubkey(1),
                dTag: 'scene-stealer',
                name: 'Old Name',
                createdAt: 500,
              ),
            ),
          ],
          'definition:${coordinate.value}': [
            _signed(
              _definitionEvent(
                id: _eventId(61),
                pubkey: _pubkey(1),
                dTag: 'scene-stealer',
                name: 'Old Name',
                createdAt: 500,
              ),
            ),
          ],
        });
      }

      Future<void> publishEdit() {
        final opened = _signed(
          _definitionEvent(
            pubkey: _pubkey(1),
            dTag: 'scene-stealer',
            name: 'Old Name',
            createdAt: 500,
          ),
        );
        _stubCurrentVersion(nostrClient, opened);
        return repository.updateDefinition(
          opened: Nip58BadgeParser.parseDefinition(opened)!,
          draft: const BadgeDefinitionDraft(
            name: 'New Name',
            imageUrl: _artworkUrl,
          ),
        );
      }

      test('the detail page shows the edited name right away', () async {
        stubStaleDefinition();
        await publishEdit();

        final detail = await repository.loadViewerDetail(coordinate);

        expect(detail.definition?.name, 'New Name');
      });

      test('the created list shows the edited name right away', () async {
        stubStaleDefinition();
        await publishEdit();

        final created = await repository.loadCreatedBadges();

        expect(created.single.displayName, 'New Name');
      });

      test('a brand-new badge appears before the relay serves it', () async {
        _stubCurrentVersion(nostrClient);
        await repository.createDefinition(
          identifier: 'scene-stealer',
          draft: const BadgeDefinitionDraft(
            name: 'New Name',
            imageUrl: _artworkUrl,
          ),
        );

        expect(await repository.loadCreatedIdentifiers(), {'scene-stealer'});
      });

      test(
        'a relay revision at the same timestamp preserves the pending local edit',
        () async {
          await publishEdit();
          final published = lastSignedEvent()!;
          _stubQueries(nostrClient, {
            'definition:${coordinate.value}': [
              _signed(
                _definitionEvent(
                  pubkey: _pubkey(1),
                  dTag: coordinate.identifier,
                  name: 'Concurrent edit',
                  createdAt: published.createdAt,
                ),
              ),
            ],
          });
          final detail = await repository.loadViewerDetail(coordinate);
          expect(detail.definition?.event.id, published.id);
        },
      );

      test(
        'a local definition that fails verification leaves the authentic relay revision available',
        () async {
          await publishEdit();
          lastSignedEvent()!.content = 'changed after signing';
          stubStaleDefinition();
          final detail = await repository.loadViewerDetail(coordinate);
          expect(detail.definition?.name, 'Old Name');
        },
      );

      test('an edit made on another device still wins', () async {
        await publishEdit();
        _stubQueries(nostrClient, {
          'definition:${coordinate.value}': [
            _signed(
              _definitionEvent(
                id: _eventId(62),
                pubkey: _pubkey(1),
                dTag: 'scene-stealer',
                name: 'Newer Elsewhere',
                createdAt: lastSignedEvent()!.createdAt + 1,
              ),
            ),
          ],
        });

        final detail = await repository.loadViewerDetail(coordinate);

        expect(detail.definition?.name, 'Newer Elsewhere');
      });

      test('a deleted badge is not served back out of memory', () async {
        await publishEdit();

        await repository.deleteBadge(coordinate);

        expect(await repository.loadCreatedIdentifiers(), isEmpty);
      });

      test('a refused deletion leaves the badge in place', () async {
        await publishEdit();
        // The relay refuses a deletion for a badge it has only just accepted,
        // which is exactly when it is not serving the definition back yet.
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
          invocation,
        ) async {
          return _rejectedPublishOutcome(
            invocation.positionalArguments.single as Event,
          );
        });

        await expectLater(
          repository.deleteBadge(coordinate),
          throwsA(isA<BadgePublishException>()),
        );

        expect(await repository.loadCreatedIdentifiers(), {'scene-stealer'});
      });
    });

    group('unhideAward', () {
      test('puts a dismissed award back on the awarded list', () async {
        _stubQueries(nostrClient, {
          'awarded': [
            _awardEvent(
              id: _eventId(84),
              issuerPubkey: _pubkey(2),
              definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
              recipients: [_pubkey(1)],
            ),
          ],
        });
        await repository.hideAward('30009:${_pubkey(2)}:daily-diviner');

        await repository.unhideAward('30009:${_pubkey(2)}:daily-diviner');

        expect((await repository.loadAwardedBadges()).single.isHidden, isFalse);
        expect(
          preferences.getStringList(
            'dismissed_badge_coordinates_${_pubkey(1)}',
          ),
          isEmpty,
        );
      });

      test('does nothing for a badge that was never dismissed', () async {
        await repository.unhideAward('30009:${_pubkey(2)}:weekly-diviner');

        expect(
          preferences.getStringList(
            'dismissed_badge_coordinates_${_pubkey(1)}',
          ),
          isNull,
        );
      });

      test('refuses work without a current pubkey', () async {
        final anonymous = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => null,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );

        await expectLater(
          anonymous.unhideAward('30009:${_pubkey(2)}:daily-diviner'),
          throwsA(isA<BadgeAccountUnavailableException>()),
        );
      });
    });

    test('loadDashboard keeps dismissed awards out of awarded', () async {
      _stubQueries(nostrClient, {
        'awarded': [
          _awardEvent(
            id: _eventId(87),
            issuerPubkey: _pubkey(2),
            definitionCoordinate: '30009:${_pubkey(2)}:daily-diviner',
            recipients: [_pubkey(1)],
          ),
          _awardEvent(
            id: _eventId(88),
            issuerPubkey: _pubkey(2),
            definitionCoordinate: '30009:${_pubkey(2)}:weekly-diviner',
            recipients: [_pubkey(1)],
          ),
        ],
      });
      await repository.hideAward('30009:${_pubkey(2)}:weekly-diviner');

      final dashboard = await repository.loadDashboard();

      expect(dashboard.awarded.single.awardEventId, _eventId(87));
      expect(dashboard.hidden.single.awardEventId, _eventId(88));
    });

    group('hasCreatedBadges', () {
      Event definition() => _definitionEvent(
        id: _eventId(94),
        pubkey: _pubkey(1),
        dTag: 'scene-stealer',
        name: 'Scene Stealer',
      );

      test('is true once the user has published a badge', () async {
        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [definition()],
        });

        expect(repository.isKnownBadgeCreator, isFalse);
        expect(await repository.hasCreatedBadges(), isTrue);
        expect(repository.isKnownBadgeCreator, isTrue);
      });

      test('knows from a badge saved on this device', () async {
        nostrClient.saved = [definition()];

        expect(await repository.hasCreatedBadges(), isTrue);
        verifyNever(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        );
      });

      test('asks the relays when the cache cannot be read', () async {
        nostrClient.savedError = Exception('disk is full');
        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [definition()],
        });

        expect(await repository.hasCreatedBadges(), isTrue);
      });

      test('remembers a yes without reading again', () async {
        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [definition()],
        });
        expect(await repository.hasCreatedBadges(), isTrue);

        _stubQueries(nostrClient, {});

        expect(await repository.hasCreatedBadges(), isTrue);
      });

      test(
        'keeps a yes that a later read found while this one waited',
        () async {
          // The first read was sent before the relays connected.
          final early = Completer<List<Event>>();
          var reads = 0;
          when(
            () => nostrClient.queryEvents(
              any(),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer(
            (_) => ++reads == 1 ? early.future : Future.value([definition()]),
          );

          final first = repository.hasCreatedBadges();
          await pumpEventQueue();
          expect(await repository.hasCreatedBadges(), isTrue);
          early.complete(const []);

          expect(await first, isTrue);
        },
      );

      test('reads again after a no', () async {
        expect(await repository.hasCreatedBadges(), isFalse);
        expect(repository.isKnownBadgeCreator, isFalse);

        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [definition()],
        });

        expect(await repository.hasCreatedBadges(), isTrue);
      });

      test('knows about a badge the moment it is published here', () async {
        _stubCurrentVersion(nostrClient);
        await repository.createDefinition(
          identifier: 'scene-stealer',
          draft: const BadgeDefinitionDraft(
            name: 'Scene Stealer',
            imageUrl: _artworkUrl,
          ),
        );

        expect(repository.isKnownBadgeCreator, isTrue);
      });

      test('forgets a yes when a badge is deleted', () async {
        _stubCurrentVersion(nostrClient);
        await repository.createDefinition(
          identifier: 'scene-stealer',
          draft: const BadgeDefinitionDraft(
            name: 'Scene Stealer',
            imageUrl: _artworkUrl,
          ),
        );

        await repository.deleteBadge(
          BadgeCoordinate(pubkey: _pubkey(1), identifier: 'scene-stealer'),
        );

        expect(repository.isKnownBadgeCreator, isFalse);
        expect(await repository.hasCreatedBadges(), isFalse);
      });

      test('does not carry a yes over to another account', () async {
        var account = _pubkey(1);
        final switching = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => account,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );
        addTearDown(switching.dispose);
        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [definition()],
        });
        expect(await switching.hasCreatedBadges(), isTrue);

        account = _pubkey(2);

        expect(switching.isKnownBadgeCreator, isFalse);
        expect(await switching.hasCreatedBadges(), isFalse);
      });
    });

    group('loadCreatedIdentifiers', () {
      setUp(() => _stubFullAnswers(nostrClient));

      test('collapses replaced definitions to one identifier', () async {
        _stubQueries(nostrClient, {
          'created:${_pubkey(1)}': [
            _definitionEvent(
              id: _eventId(94),
              pubkey: _pubkey(1),
              dTag: 'scene-stealer',
              name: 'Scene Stealer',
            ),
            _definitionEvent(
              id: _eventId(95),
              pubkey: _pubkey(1),
              dTag: 'scene-stealer',
              name: 'Scene Stealer v2',
              createdAt: 3000,
            ),
            _definitionEvent(
              id: _eventId(96),
              pubkey: _pubkey(1),
              dTag: 'loop-of-the-week',
              name: 'Loop of the Week',
            ),
          ],
        });

        expect(await repository.loadCreatedIdentifiers(), {
          'scene-stealer',
          'loop-of-the-week',
        });
      });

      test('is empty when the user has published no badges', () async {
        expect(await repository.loadCreatedIdentifiers(), isEmpty);
      });

      test('frees the identifier of a badge published here once no relay has '
          'served it for five minutes', () async {
        final published = DateTime.utc(2026, 12, 22, 12);
        _stubCurrentVersion(nostrClient);
        await withClock(
          Clock.fixed(published),
          () => repository.createDefinition(
            identifier: 'scene-stealer',
            draft: const BadgeDefinitionDraft(
              name: 'Scene Stealer',
              imageUrl: _artworkUrl,
            ),
          ),
        );

        Future<Set<String>> identifiersAfter(Duration wait) => withClock(
          Clock.fixed(published.add(wait)),
          repository.loadCreatedIdentifiers,
        );

        expect(await identifiersAfter(const Duration(minutes: 4)), {
          'scene-stealer',
        });
        expect(await identifiersAfter(const Duration(minutes: 6)), isEmpty);
      });

      test('frees the identifier of a saved badge once no relay has served it '
          'for five minutes', () async {
        const createdAt = 2000;
        nostrClient.saved = [
          _definitionEvent(
            pubkey: _pubkey(1),
            dTag: 'scene-stealer',
            name: 'Scene Stealer',
            createdAt: createdAt,
          ),
        ];
        // No relay serves it, so only a read that may use the cache finds it.
        when(
          () =>
              nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
        ).thenAnswer((call) async {
          final useCache = call.namedArguments[#useCache] as bool? ?? true;
          return useCache ? nostrClient.saved : const [];
        });

        Future<Set<String>> identifiersAfter(Duration wait) => withClock(
          Clock.fixed(NostrTimestamp.toDateTime(createdAt).add(wait)),
          repository.loadCreatedIdentifiers,
        );

        expect(await identifiersAfter(const Duration(minutes: 4)), {
          'scene-stealer',
        });
        expect(await identifiersAfter(const Duration(minutes: 6)), isEmpty);
      });

      test('keeps the identifier of an older saved badge while a relay has '
          'not answered', () async {
        nostrClient.saved = [
          _definitionEvent(
            pubkey: _pubkey(1),
            dTag: 'scene-stealer',
            name: 'Scene Stealer',
          ),
        ];
        when(
          () => nostrClient.readEvents(
            any(),
            useCache: false,
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer(
          (_) async =>
              const QueryResult(events: [], endedBy: QueryEnd.deadline),
        );

        expect(await repository.loadCreatedIdentifiers(), {'scene-stealer'});
      });

      test('frees the identifier of an older saved badge when a slow relay '
          'does not hold it either', () async {
        nostrClient.saved = [
          _definitionEvent(
            pubkey: _pubkey(1),
            dTag: 'scene-stealer',
            name: 'Scene Stealer',
          ),
        ];
        // A read that does not wait for every relay ends before the slow one
        // has answered.
        when(
          () => nostrClient.readEvents(
            any(),
            useCache: false,
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).thenAnswer((call) async {
          final waits = call.namedArguments[#requireAllRelaysSettled] as bool;
          return QueryResult(
            events: const [],
            endedBy: waits ? QueryEnd.complete : QueryEnd.settledEarly,
          );
        });

        expect(await repository.loadCreatedIdentifiers(), isEmpty);
      });

      test('leaves out a badge another account published here', () async {
        _stubCurrentVersion(nostrClient);
        await repository.createDefinition(
          identifier: 'scene-stealer',
          draft: const BadgeDefinitionDraft(
            name: 'Scene Stealer',
            imageUrl: _artworkUrl,
          ),
        );
        expect(await repository.loadCreatedIdentifiers(), {'scene-stealer'});

        viewerPubkey = _pubkey(2);

        expect(await repository.loadCreatedIdentifiers(), isEmpty);
      });

      test(
        'lists what the relays hold when saved badges cannot be read',
        () async {
          nostrClient.savedError = Exception('disk full');
          _stubQueries(nostrClient, {
            'created:${_pubkey(1)}': [
              _definitionEvent(
                pubkey: _pubkey(1),
                dTag: 'scene-stealer',
                name: 'Scene Stealer',
              ),
            ],
          });

          expect(await repository.loadCreatedIdentifiers(), {'scene-stealer'});
        },
      );

      test('refuses work without a current pubkey', () async {
        final anonymous = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => null,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );

        await expectLater(
          anonymous.loadCreatedIdentifiers(),
          throwsA(isA<BadgeAccountUnavailableException>()),
        );
      });
    });

    group('loadViewerDetail', () {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'scene-stealer',
      );

      test("resolves the definition and the visitor's own award", () async {
        _stubQueries(nostrClient, {
          'definition:${coordinate.value}': [
            _signed(
              _definitionEvent(
                pubkey: _pubkey(2),
                dTag: 'scene-stealer',
                name: 'Scene Stealer',
              ),
            ),
          ],
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(70),
              issuerPubkey: _pubkey(2),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(1), _pubkey(3)],
            ),
          ],
          'profileCurrent:${_pubkey(1)}': [
            _profileBadgesEvent(
              id: _eventId(71),
              pubkey: _pubkey(1),
              tags: [
                ['a', coordinate.value],
                ['e', _eventId(70)],
              ],
            ),
          ],
        });

        final detail = await repository.loadViewerDetail(coordinate);

        expect(detail.definition?.name, 'Scene Stealer');
        expect(detail.isOwner, isFalse);
        expect(detail.recipients.map((r) => r.pubkey), [_pubkey(1)]);
        expect(detail.recipients.first.isAccepted, isTrue);
        expect(detail.recipients.first.awardEventId, _eventId(70));
        expect(detail.viewerAward?.awardEventId, _eventId(70));
        expect(detail.viewerAward?.isAccepted, isTrue);
      });

      test('a visitor only reads their own award and acceptance', () async {
        final calls = _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(70),
              issuerPubkey: coordinate.pubkey,
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(1), _pubkey(3)],
            ),
          ],
          'profileCurrent:${_pubkey(1)}': [
            _profileBadgesEvent(
              id: _eventId(71),
              pubkey: _pubkey(1),
              tags: [
                ['a', coordinate.value],
                ['e', _eventId(70)],
              ],
            ),
          ],
        });

        final detail = await repository.loadViewerDetail(coordinate);
        expect(detail.viewerAward?.awardEventId, _eventId(70));
        expect(detail.viewerAward?.isAccepted, isTrue);
        expect(detail.recipients.single.isAccepted, isTrue);
        expect(detail.recipients.map((r) => r.pubkey), [_pubkey(1)]);
        expect(calls.keys.where((key) => key.startsWith('profileCurrent')), [
          'profileCurrent:${_pubkey(1)}',
        ]);
        final filters = verify(
          () => nostrClient.queryEvents(captureAny()),
        ).captured.cast<List<Filter>>().expand((filters) => filters);
        final awards = filters.singleWhere(
          (filter) => filter.kinds?.contains(EventKind.badgeAward) ?? false,
        );
        expect(awards.p, [_pubkey(1)]);
      });

      for (final owner in [false, true]) {
        test(
          'detail profile reads use the configured public relay, issuer $owner',
          () async {
            const relay = 'wss://relay.example.test';
            if (owner) viewerPubkey = coordinate.pubkey;
            final configured = BadgeRepository(
              createAccountState: AccountStateRepository.new,
              nostrClient: nostrClient,
              signer: () => dismissalSigner,
              sharedPreferences: preferences,
              currentPubkey: () => viewerPubkey,
              definitionRelayUrl: relay,
              signEvent:
                  ({
                    required kind,
                    required content,
                    required tags,
                    createdAt,
                  }) async => null,
            );
            addTearDown(configured.dispose);
            _stubQueries(nostrClient, {
              'awardsFor:${coordinate.value}': [
                _awardEvent(
                  id: _eventId(70),
                  issuerPubkey: coordinate.pubkey,
                  definitionCoordinate: coordinate.value,
                  recipients: [viewerPubkey],
                ),
              ],
              'profileCurrent:$viewerPubkey': [
                _profileBadgesEvent(
                  id: _eventId(71),
                  pubkey: viewerPubkey,
                  tags: [
                    ['a', coordinate.value],
                    ['e', _eventId(70)],
                  ],
                ),
              ],
            });
            final detail = await configured.loadViewerDetail(coordinate);
            expect(detail.viewerAward?.isAccepted, isTrue);
            final captured = verify(
              () => nostrClient.queryEvents(
                captureAny(),
                tempRelays: captureAny(named: 'tempRelays'),
              ),
            ).captured;
            final profileKinds = <int>[];
            for (var i = 0; i < captured.length; i += 2) {
              final filters = captured[i] as List<Filter>;
              final kinds = filters.expand((f) => f.kinds ?? <int>[]).toList();
              if (kinds.contains(EventKind.profileBadges) ||
                  kinds.contains(EventKind.badgeSet)) {
                profileKinds.addAll(kinds);
                expect(captured[i + 1], [relay]);
              }
            }
            expect(profileKinds, [EventKind.profileBadges, EventKind.badgeSet]);
          },
        );
      }

      test('batches both profile badge kinds for the issuer roster', () async {
        final own = BadgeCoordinate(
          pubkey: _pubkey(1),
          identifier: 'community',
        );
        final recipients = [_pubkey(2), _pubkey(3)];
        final calls = _stubQueries(nostrClient, {
          'awardsFor:${own.value}': [
            _awardEvent(
              id: _eventId(70),
              issuerPubkey: own.pubkey,
              definitionCoordinate: own.value,
              recipients: recipients,
            ),
          ],
        });
        final detail = await repository.loadViewerDetail(own);
        expect(detail.isOwner, isTrue);
        expect(detail.recipients.map((r) => r.pubkey), recipients);
        expect(calls['profileCurrentBatch:${recipients.join(',')}'], 1);
        expect(calls['profileLegacyBatch:${recipients.join(',')}'], 1);
        final awardRead = verify(() => nostrClient.queryEvents(captureAny()))
            .captured
            .cast<List<Filter>>()
            .expand((filters) => filters)
            .singleWhere(
              (f) => f.kinds?.contains(EventKind.badgeAward) ?? false,
            );
        expect(awardRead.p, isNull);
      });

      test('reads each profile badge list kind as its own query', () async {
        // NostrClient answers only single-filter queries from its local cache,
        // so a combined read would lose acceptance when the relays are silent.
        final own = BadgeCoordinate(
          pubkey: _pubkey(1),
          identifier: 'community',
        );
        final award = _awardEvent(
          id: _eventId(70),
          issuerPubkey: own.pubkey,
          definitionCoordinate: own.value,
          recipients: [_pubkey(2), _pubkey(3)],
        );
        final tags = [
          ['a', own.value],
          ['e', award.id],
        ];
        _stubQueries(nostrClient, {
          'awardsFor:${own.value}': [award],
          'profileCurrentBatch:${_pubkey(2)},${_pubkey(3)}': [
            _profileBadgesEvent(
              id: _eventId(71),
              pubkey: _pubkey(2),
              tags: tags,
            ),
          ],
          'profileLegacyBatch:${_pubkey(2)},${_pubkey(3)}': [
            _profileBadgesEvent(
              id: _eventId(72),
              pubkey: _pubkey(3),
              kind: EventKind.badgeSet,
              tags: [
                ['d', 'profile_badges'],
                ...tags,
              ],
            ),
          ],
        });

        final detail = await repository.loadViewerDetail(own);

        expect(detail.recipients.map((r) => r.isAccepted), [true, true]);
        final reads = verify(
          () => nostrClient.queryEvents(captureAny()),
        ).captured.cast<List<Filter>>();
        expect(reads, everyElement(hasLength(1)));
      });

      test('marks the viewer among the recipients', () async {
        // The confirmation copy differs for your own award, and the UI should
        // not have to look up the signed-in pubkey to find that out.
        viewerPubkey = coordinate.pubkey;
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(79),
              issuerPubkey: coordinate.pubkey,
              definitionCoordinate: coordinate.value,
              recipients: [coordinate.pubkey, _pubkey(3)],
            ),
          ],
        });

        final detail = await repository.loadViewerDetail(coordinate);

        expect(
          {
            for (final recipient in detail.recipients)
              recipient.pubkey: recipient.isViewer,
          },
          {coordinate.pubkey: true, _pubkey(3): false},
        );
      });

      test('marks a newer viewer re-award accepted by coordinate', () async {
        _stubQueries(nostrClient, {
          'definition:${coordinate.value}': [
            _signed(
              _definitionEvent(
                pubkey: _pubkey(2),
                dTag: 'scene-stealer',
                name: 'Scene Stealer',
              ),
            ),
          ],
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(70),
              issuerPubkey: _pubkey(2),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(1)],
            ),
            _awardEvent(
              id: _eventId(71),
              issuerPubkey: _pubkey(2),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(1)],
              createdAt: 2000,
            ),
          ],
          'profileCurrent:${_pubkey(1)}': [
            _profileBadgesEvent(
              id: _eventId(72),
              pubkey: _pubkey(1),
              tags: [
                ['a', coordinate.value],
                ['e', _eventId(70)],
              ],
            ),
          ],
        });

        final detail = await repository.loadViewerDetail(coordinate);

        expect(detail.viewerAward?.awardEventId, _eventId(71));
        expect(detail.viewerAward?.isAccepted, isTrue);
      });

      test('marks the viewer as owner for their own badge', () async {
        final ownCoordinate = BadgeCoordinate(
          pubkey: _pubkey(1),
          identifier: 'scene-stealer',
        );
        _stubQueries(nostrClient, {
          'awardsFor:${ownCoordinate.value}': [
            _awardEvent(
              id: _eventId(72),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: ownCoordinate.value,
              recipients: [_pubkey(3)],
            ),
          ],
        });

        final detail = await repository.loadViewerDetail(ownCoordinate);

        expect(detail.isOwner, isTrue);
        expect(detail.definition, isNull);
        expect(detail.viewerAward, isNull);
      });

      test(
        'keeps the newest award when a recipient was awarded twice',
        () async {
          _stubQueries(nostrClient, {
            'awardsFor:${coordinate.value}': [
              _awardEvent(
                id: _eventId(73),
                issuerPubkey: _pubkey(2),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(1)],
              ),
              _awardEvent(
                id: _eventId(74),
                issuerPubkey: _pubkey(2),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(1)],
                createdAt: 5000,
              ),
            ],
          });

          final detail = await repository.loadViewerDetail(coordinate);

          expect(detail.recipients.single.awardEventId, _eventId(74));
        },
      );

      test('drops awards whose coordinate does not match', () async {
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(75),
              issuerPubkey: _pubkey(2),
              definitionCoordinate: '30009:${_pubkey(2)}:other-badge',
              recipients: [_pubkey(3)],
            ),
          ],
        });

        final detail = await repository.loadViewerDetail(coordinate);

        expect(detail.recipients, isEmpty);
      });

      test(
        'caps issuer acceptance checks but always includes the issuer',
        () async {
          viewerPubkey = coordinate.pubkey;
          final recipients = [
            for (var n = 3; n < 55; n++) _pubkey(n),
            viewerPubkey,
          ];
          _stubQueries(nostrClient, {
            'awardsFor:${coordinate.value}': [
              _awardEvent(
                id: _eventId(76),
                issuerPubkey: coordinate.pubkey,
                definitionCoordinate: coordinate.value,
                recipients: recipients,
              ),
            ],
            'profileCurrentBatch:${[...recipients.take(50), viewerPubkey].join(',')}':
                [
                  _profileBadgesEvent(
                    id: _eventId(77),
                    pubkey: viewerPubkey,
                    tags: [
                      ['a', coordinate.value],
                      ['e', _eventId(76)],
                    ],
                  ),
                ],
          });
          final detail = await repository.loadViewerDetail(coordinate);
          expect(detail.recipients.map((r) => r.pubkey), recipients);
          expect(
            detail.recipients.take(50).every((r) => r.isAccepted == false),
            isTrue,
          );
          expect(detail.recipients.skip(50).take(2).map((r) => r.isAccepted), [
            null,
            null,
          ]);
          expect(detail.recipients.last.isAccepted, isTrue);
          expect(detail.viewerAward?.isAccepted, isTrue);
        },
      );

      test('reports no viewer award when signed out', () async {
        final anonymous = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => null,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(78),
              issuerPubkey: _pubkey(2),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(3)],
            ),
          ],
        });

        final guestPage = await anonymous.loadViewerDetail(coordinate);
        expect(guestPage.recipients, isEmpty);
        expect(guestPage.viewerAward, isNull);
        final guestFilters = verify(
          () => nostrClient.queryEvents(captureAny()),
        ).captured.cast<List<Filter>>().expand((filters) => filters);
        expect(guestFilters.expand((filter) => filter.kinds ?? <int>[]), [
          EventKind.badgeDefinition,
        ]);
      });
    });

    group('loadClaimantPubkeys', () {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(2),
        identifier: 'scene-stealer',
      );

      test(
        'queries profile badge claims by coordinate across both kinds',
        () async {
          final callCounts = _stubQueries(nostrClient, {
            'profileClaims:${coordinate.value}': [
              _profileBadgesEvent(
                id: _eventId(80),
                pubkey: _pubkey(3),
                tags: [
                  ['a', coordinate.value],
                  ['e', _eventId(70)],
                ],
              ),
              _profileBadgesEvent(
                id: _eventId(81),
                pubkey: _pubkey(4),
                kind: EventKind.badgeSet,
                tags: [
                  ['d', 'profile_badges'],
                  ['a', coordinate.value],
                  ['e', _eventId(71)],
                ],
              ),
            ],
            'profileCurrentBatch:${_pubkey(3)},${_pubkey(4)}': [
              _profileBadgesEvent(
                id: _eventId(82),
                pubkey: _pubkey(3),
                tags: [
                  ['a', coordinate.value],
                  ['e', _eventId(70)],
                ],
              ),
            ],
            'profileLegacyBatch:${_pubkey(3)},${_pubkey(4)}': [
              _profileBadgesEvent(
                id: _eventId(83),
                pubkey: _pubkey(4),
                kind: EventKind.badgeSet,
                tags: [
                  ['d', 'profile_badges'],
                  ['a', coordinate.value],
                  ['e', _eventId(71)],
                ],
              ),
            ],
          });

          final claimants = await repository.loadClaimantPubkeys(coordinate);

          expect(claimants, {_pubkey(3), _pubkey(4)});
          final capturedFilters = verify(
            () => nostrClient.readAllEvents(
              captureAny(),
              timeout: any(named: 'timeout'),
            ),
          ).captured.cast<Filter>();
          final claimFilter = capturedFilters.first;
          expect(
            claimFilter.kinds,
            containsAll([EventKind.profileBadges, EventKind.badgeSet]),
          );
          expect(claimFilter.a, [coordinate.value]);
          expect(claimFilter.limit, isNull);
          expect(
            callCounts['profileCurrentBatch:${_pubkey(3)},${_pubkey(4)}'],
            1,
          );
          expect(
            callCounts['profileLegacyBatch:${_pubkey(3)},${_pubkey(4)}'],
            1,
          );
          expect(callCounts['profileCurrent:${_pubkey(3)}'], isNull);
        },
      );

      test(
        'drops candidates whose newest profile badges removed the badge',
        () async {
          final otherCoordinate = BadgeCoordinate(
            pubkey: _pubkey(2),
            identifier: 'other-badge',
          );
          final staleClaim = _profileBadgesEvent(
            id: _eventId(84),
            pubkey: _pubkey(3),
            tags: [
              ['a', coordinate.value],
              ['e', _eventId(70)],
            ],
          );
          _stubQueries(nostrClient, {
            'profileClaims:${coordinate.value}': [staleClaim],
            'profileCurrent:${_pubkey(3)}': [
              staleClaim,
              _profileBadgesEvent(
                id: _eventId(85),
                pubkey: _pubkey(3),
                createdAt: 2000,
                tags: [
                  ['a', otherCoordinate.value],
                  ['e', _eventId(72)],
                ],
              ),
            ],
          });

          final claimants = await repository.loadClaimantPubkeys(coordinate);

          expect(claimants, isEmpty);
        },
      );

      test(
        'excludes the current viewer before loading latest claim state',
        () async {
          _stubQueries(nostrClient, {
            'profileClaims:${coordinate.value}': [
              _profileBadgesEvent(
                id: _eventId(87),
                pubkey: _pubkey(1),
                tags: [
                  ['a', coordinate.value],
                  ['e', _eventId(70)],
                ],
              ),
              _profileBadgesEvent(
                id: _eventId(88),
                pubkey: _pubkey(3),
                tags: [
                  ['a', coordinate.value],
                  ['e', _eventId(71)],
                ],
              ),
            ],
            'profileCurrent:${_pubkey(3)}': [
              _profileBadgesEvent(
                id: _eventId(89),
                pubkey: _pubkey(3),
                tags: [
                  ['a', coordinate.value],
                  ['e', _eventId(71)],
                ],
              ),
            ],
          });

          final claimants = await repository.loadClaimantPubkeys(coordinate);

          expect(claimants, {_pubkey(3)});
          final capturedFilters = verify(
            () => nostrClient.readAllEvents(
              captureAny(),
              timeout: any(named: 'timeout'),
            ),
          ).captured.cast<Filter>();
          final verificationFilters = capturedFilters
              .where((filter) => filter.authors != null)
              .toList(growable: false);
          expect(verificationFilters, isNotEmpty);
          expect(
            verificationFilters.every(
              (filter) => !filter.authors!.contains(_pubkey(1)),
            ),
            isTrue,
          );
        },
      );

      test('checks claimant candidates in bounded author chunks', () async {
        final candidates = [
          for (var i = 0; i < 101; i++)
            _profileBadgesEvent(
              id: _eventId(1000 + i),
              pubkey: _pubkey(10 + i),
              tags: [
                ['a', coordinate.value],
                ['e', _eventId(2000 + i)],
              ],
            ),
        ];
        _stubQueries(nostrClient, {
          'profileClaims:${coordinate.value}': candidates,
          'profileCurrentBatch:${[for (var i = 0; i < 100; i++) _pubkey(10 + i)].join(',')}':
              candidates.take(100).toList(growable: false),
          'profileCurrent:${_pubkey(110)}': [candidates.last],
        });

        final claimants = await repository.loadClaimantPubkeys(coordinate);

        expect(claimants, hasLength(101));
        final capturedFilters = verify(
          () => nostrClient.readAllEvents(
            captureAny(),
            timeout: any(named: 'timeout'),
          ),
        ).captured.cast<Filter>();
        final currentFilters = capturedFilters
            .where(
              (filter) =>
                  filter.authors != null &&
                  filter.kinds?.contains(EventKind.profileBadges) == true,
            )
            .toList(growable: false);
        final legacyFilters = capturedFilters
            .where(
              (filter) =>
                  filter.authors != null &&
                  filter.kinds?.contains(EventKind.badgeSet) == true,
            )
            .toList(growable: false);
        expect(currentFilters, hasLength(2));
        expect(currentFilters.first.authors, hasLength(100));
        expect(currentFilters.last.authors, [_pubkey(110)]);
        expect(legacyFilters, hasLength(2));
        expect(legacyFilters.first.authors, hasLength(100));
        expect(legacyFilters.last.authors, [_pubkey(110)]);
      });

      test(
        'ignores non-profile legacy badge sets returned by the relay',
        () async {
          _stubQueries(nostrClient, {
            'profileClaims:${coordinate.value}': [
              _profileBadgesEvent(
                id: _eventId(86),
                pubkey: _pubkey(3),
                kind: EventKind.badgeSet,
                tags: [
                  ['d', 'not_profile_badges'],
                  ['a', coordinate.value],
                  ['e', _eventId(70)],
                ],
              ),
            ],
          });

          final claimants = await repository.loadClaimantPubkeys(coordinate);

          expect(claimants, isEmpty);
          final capturedFilters = verify(
            () => nostrClient.readAllEvents(
              captureAny(),
              timeout: any(named: 'timeout'),
            ),
          ).captured.cast<Filter>();
          expect(capturedFilters, hasLength(1));
          expect(capturedFilters.single.a, [coordinate.value]);
          expect(capturedFilters.single.authors, isNull);
        },
      );

      test('throws BadgeReadIncompleteException when claimant discovery is '
          'incomplete', () async {
        _stubPagedReads(
          nostrClient,
          (_) async => PagedQueryResult(
            events: [
              _profileBadgesEvent(
                id: _eventId(801),
                pubkey: _pubkey(3),
                tags: [
                  ['a', coordinate.value],
                  ['e', _eventId(70)],
                ],
              ),
            ],
            isComplete: false,
            pages: 1,
            stoppedBy: QueryEnd.deadline,
          ),
        );

        await expectLater(
          repository.loadClaimantPubkeys(coordinate),
          throwsA(isA<BadgeReadIncompleteException>()),
        );
      });

      test('throws BadgeReadIncompleteException instead of blocking on an '
          'incomplete current profile-badge read', () async {
        final staleClaim = _profileBadgesEvent(
          id: _eventId(802),
          pubkey: _pubkey(3),
          tags: [
            ['a', coordinate.value],
            ['e', _eventId(70)],
          ],
        );
        _stubPagedReads(nostrClient, (invocation) async {
          final filter = invocation.positionalArguments.single as Filter;
          if (filter.a?.contains(coordinate.value) == true) {
            return PagedQueryResult(
              events: [staleClaim],
              isComplete: true,
              pages: 1,
            );
          }
          if (filter.kinds?.contains(EventKind.profileBadges) == true) {
            return PagedQueryResult(
              events: [staleClaim],
              isComplete: false,
              pages: 1,
              stoppedBy: QueryEnd.settledEarly,
            );
          }
          return const PagedQueryResult(events: [], isComplete: true, pages: 1);
        });

        await expectLater(
          repository.loadClaimantPubkeys(coordinate),
          throwsA(isA<BadgeReadIncompleteException>()),
        );
      });

      test('throws BadgeReadIncompleteException when legacy profile-badge '
          'verification is incomplete', () async {
        final staleClaim = _profileBadgesEvent(
          id: _eventId(803),
          pubkey: _pubkey(3),
          tags: [
            ['a', coordinate.value],
            ['e', _eventId(70)],
          ],
        );
        _stubPagedReads(nostrClient, (invocation) async {
          final filter = invocation.positionalArguments.single as Filter;
          if (filter.a?.contains(coordinate.value) == true) {
            return PagedQueryResult(
              events: [staleClaim],
              isComplete: true,
              pages: 1,
            );
          }
          if (filter.kinds?.contains(EventKind.badgeSet) == true) {
            return const PagedQueryResult(
              events: [],
              isComplete: false,
              pages: 1,
              stoppedBy: QueryEnd.socketDropped,
            );
          }
          return PagedQueryResult(
            events: [staleClaim],
            isComplete: true,
            pages: 1,
          );
        });

        await expectLater(
          repository.loadClaimantPubkeys(coordinate),
          throwsA(isA<BadgeReadIncompleteException>()),
        );
      });

      for (final kind in [EventKind.profileBadges, EventKind.badgeSet]) {
        test(
          'rejects a missed relay during profile verification of kind $kind',
          () async {
            final claim = _profileBadgesEvent(
              id: _eventId(806),
              pubkey: _pubkey(3),
              tags: [
                ['a', coordinate.value],
                ['e', _eventId(70)],
              ],
            );
            _stubPagedReads(nostrClient, (invocation) async {
              final filter = invocation.positionalArguments.single as Filter;
              if (filter.a?.contains(coordinate.value) == true) {
                return PagedQueryResult(
                  events: [claim],
                  isComplete: true,
                  pages: 1,
                );
              }
              return PagedQueryResult(
                events: [if (filter.checkEvent(claim)) claim],
                isComplete: true,
                pages: 1,
                missedReadableRelay: filter.kinds!.single == kind,
              );
            });

            await expectLater(
              repository.loadClaimantPubkeys(coordinate),
              throwsA(isA<BadgeReadIncompleteException>()),
            );
          },
        );
      }

      test('throws BadgeReadIncompleteException when a later candidate chunk '
          'cannot be completely verified', () async {
        final candidates = [
          for (var i = 0; i < 101; i++)
            _profileBadgesEvent(
              id: _eventId(1500 + i),
              pubkey: _pubkey(10 + i),
              tags: [
                ['a', coordinate.value],
                ['e', _eventId(2500 + i)],
              ],
            ),
        ];
        _stubPagedReads(nostrClient, (invocation) async {
          final filter = invocation.positionalArguments.single as Filter;
          if (filter.a?.contains(coordinate.value) == true) {
            return PagedQueryResult(
              events: candidates,
              isComplete: true,
              pages: 1,
            );
          }
          if (filter.authors?.contains(_pubkey(110)) == true) {
            return PagedQueryResult(
              events: [candidates.last],
              isComplete: false,
              pages: 1,
              stoppedBy: QueryEnd.relayClosed,
            );
          }
          if (filter.kinds?.contains(EventKind.profileBadges) == true) {
            return PagedQueryResult(
              events: candidates.take(100).toList(growable: false),
              isComplete: true,
              pages: 1,
            );
          }
          return const PagedQueryResult(events: [], isComplete: true, pages: 1);
        });

        await expectLater(
          repository.loadClaimantPubkeys(coordinate),
          throwsA(isA<BadgeReadIncompleteException>()),
        );
      });

      test('throws BadgeReadIncompleteException when claimant discovery misses '
          'a readable relay', () async {
        _stubPagedReads(
          nostrClient,
          (_) async => const PagedQueryResult(
            events: [],
            isComplete: true,
            pages: 1,
            missedReadableRelay: true,
          ),
        );

        await expectLater(
          repository.loadClaimantPubkeys(coordinate),
          throwsA(isA<BadgeReadIncompleteException>()),
        );
      });

      test(
        'verifies all candidates across multi-page discovery past 1,000 claims',
        () async {
          final claims = [
            for (var i = 0; i < 1005; i++)
              _profileBadgesEvent(
                id: _eventId(3000 + i),
                pubkey: _pubkey(10 + i),
                tags: [
                  ['a', coordinate.value],
                  ['e', _eventId(4000 + i)],
                ],
              ),
          ];
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.a?.contains(coordinate.value) == true) {
              return PagedQueryResult(
                events: claims,
                isComplete: true,
                pages: 3,
              );
            }
            return PagedQueryResult(
              events: claims.where(filter.checkEvent).toList(),
              isComplete: true,
              pages: 1,
            );
          });

          final claimants = await repository.loadClaimantPubkeys(coordinate);

          expect(
            claimants,
            unorderedEquals(claims.map((event) => event.pubkey)),
          );
        },
      );
    });

    group('awardBadge', () {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(1),
        identifier: 'scene-stealer',
      );

      test('publishes a kind 8 award with deduplicated recipients', () async {
        final award = await repository.awardBadge(
          coordinate: coordinate,
          recipientPubkeys: [_pubkey(2), _pubkey(2), 'not-a-key', _pubkey(3)],
        );

        final event = lastSignedEvent()!;
        expect(event.kind, EventKind.badgeAward);
        expect(event.tags, [
          ['a', coordinate.value],
          ['p', _pubkey(2)],
          ['p', _pubkey(3)],
        ]);
        expect(award.recipientPubkeys, [_pubkey(2), _pubkey(3)]);
      });

      test("refuses to award someone else's badge", () async {
        await expectLater(
          repository.awardBadge(
            coordinate: BadgeCoordinate(
              pubkey: _pubkey(2),
              identifier: 'scene-stealer',
            ),
            recipientPubkeys: [_pubkey(3)],
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'Cannot award a badge issued by someone else',
            ),
          ),
        );
        expect(lastSignedEvent(), isNull);
      });

      test('rejects an award without a usable recipient', () async {
        await expectLater(
          repository.awardBadge(
            coordinate: coordinate,
            recipientPubkeys: const ['not-a-key'],
          ),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('refuses work without a current pubkey', () async {
        final anonymous = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => null,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );

        await expectLater(
          anonymous.awardBadge(
            coordinate: coordinate,
            recipientPubkeys: [_pubkey(2)],
          ),
          throwsA(isA<BadgeAccountUnavailableException>()),
        );
      });

      test('throws a BadgeSigningException when signing fails', () async {
        final unsigned = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => _pubkey(1),
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );

        await expectLater(
          unsigned.awardBadge(
            coordinate: coordinate,
            recipientPubkeys: [_pubkey(2)],
          ),
          throwsA(
            isA<BadgeSigningException>().having(
              (error) => error.message,
              'message',
              'Could not sign badge award event',
            ),
          ),
        );
      });

      test(
        'throws a StateError when the signed event is not an award',
        () async {
          final stripped = BadgeRepository(
            createAccountState: AccountStateRepository.new,
            nostrClient: nostrClient,
            signer: () => dismissalSigner,
            sharedPreferences: preferences,
            currentPubkey: () => _pubkey(1),
            signEvent:
                ({
                  required kind,
                  required content,
                  required tags,
                  createdAt,
                }) async =>
                    _event(id: _eventId(81), pubkey: _pubkey(1), kind: kind),
          );

          await expectLater(
            stripped.awardBadge(
              coordinate: coordinate,
              recipientPubkeys: [_pubkey(2)],
            ),
            throwsA(
              isA<StateError>().having(
                (error) => error.message,
                'message',
                'Signed badge award event is not parseable',
              ),
            ),
          );
        },
      );
    });

    group('revokeAward', () {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(1),
        identifier: 'scene-stealer',
      );

      test(
        'republishes for the others before deleting the shared award',
        () async {
          _stubQueries(nostrClient, {
            'awardsFor:${coordinate.value}': [
              _awardEvent(
                id: _eventId(60),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(2), _pubkey(3)],
              ),
              _awardEvent(
                id: _eventId(61),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(4)],
              ),
            ],
          });

          await repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(2),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          // The replacement goes first: a refused deletion then leaves
          // everybody holding what they already had.
          expect(published.map((event) => event.kind), [
            EventKind.badgeAward,
            EventKind.eventDeletion,
          ]);
          expect(published.first.tags, [
            ['a', coordinate.value],
            ['p', _pubkey(3)],
          ]);
          // Only the award naming the revoked recipient, and no `a` tag —
          // that would take the badge definition down with it.
          expect(published.last.tags, [
            ['e', _eventId(60)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );

      test('deletes outright when nobody else was named', () async {
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(62),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
            ),
          ],
        });

        await repository.revokeAward(
          coordinate: coordinate,
          recipientPubkey: _pubkey(2),
        );

        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published, hasLength(1));
        expect(published.single.kind, EventKind.eventDeletion);
        expect(published.single.tags, [
          ['e', _eventId(62)],
          ['k', '${EventKind.badgeAward}'],
        ]);
      });

      test(
        'ignores malformed bystanders and still deletes the award',
        () async {
          _stubQueries(nostrClient, {
            'awardsFor:${coordinate.value}': [
              _awardEvent(
                id: _eventId(72),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(2), 'npub1notavalidptag'],
              ),
            ],
          });

          await repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(2),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published, hasLength(1));
          expect(published.single.kind, EventKind.eventDeletion);
        },
      );

      test('keeps valid bystanders and drops malformed p tags', () async {
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(73),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2), 'npub1notavalidptag', _pubkey(3)],
            ),
          ],
        });

        await repository.revokeAward(
          coordinate: coordinate,
          recipientPubkey: _pubkey(2),
        );

        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published.first.tags, [
          ['a', coordinate.value],
          ['p', _pubkey(3)],
        ]);
      });

      test('reuses an existing replacement when retrying deletion', () async {
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(74),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2), _pubkey(3)],
            ),
            _awardEvent(
              id: _eventId(75),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(3)],
            ),
          ],
        });

        await repository.revokeAward(
          coordinate: coordinate,
          recipientPubkey: _pubkey(2),
        );

        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published, hasLength(1));
        expect(published.single.kind, EventKind.eventDeletion);
        expect(published.single.tags, [
          ['e', _eventId(74)],
          ['k', '${EventKind.badgeAward}'],
        ]);
      });

      test('revokes every award naming them, not just the newest', () async {
        // Leaving the older one behind would put them straight back on the
        // recipient list, which resolves someone through their newest award.
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(63),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
            ),
            _awardEvent(
              id: _eventId(64),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2), _pubkey(3)],
              createdAt: 2000,
            ),
          ],
        });

        await repository.revokeAward(
          coordinate: coordinate,
          recipientPubkey: _pubkey(2),
        );

        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published.last.tags, [
          ['e', _eventId(64)],
          ['e', _eventId(63)],
          ['k', '${EventKind.badgeAward}'],
        ]);
      });

      test('publishes nothing when no award names the recipient', () async {
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(65),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(3)],
            ),
          ],
        });

        await repository.revokeAward(
          coordinate: coordinate,
          recipientPubkey: _pubkey(2),
        );

        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('takes down your own pin when you revoke yourself', () async {
        // The award goes, but the pin is a separate event of the viewer's
        // own — left behind, the badge keeps rendering on their profile.
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(67),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(1)],
            ),
          ],
          'profileCurrent:${_pubkey(1)}': [
            _signed(
              _profileBadgesEvent(
                id: _eventId(68),
                pubkey: _pubkey(1),
                tags: [
                  ['a', coordinate.value],
                  ['e', _eventId(67)],
                ],
              ),
            ),
          ],
        });

        await repository.revokeAward(
          coordinate: coordinate,
          recipientPubkey: _pubkey(1),
        );

        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published.map((event) => event.kind), [
          EventKind.eventDeletion,
          EventKind.profileBadges,
        ]);
        expect(published.last.tags, isEmpty);
      });

      test(
        'leaves the next account pinned after a switch mid-revoke',
        () async {
          var owner = _pubkey(1);
          repository = BadgeRepository(
            createAccountState: AccountStateRepository.new,
            nostrClient: nostrClient,
            sharedPreferences: preferences,
            currentPubkey: () => owner,
            signer: () => dismissalSigner,
            signEvent:
                ({
                  required kind,
                  required content,
                  required tags,
                  createdAt,
                }) async {
                  final event = _event(
                    id: _eventId(900 + kind),
                    pubkey: owner,
                    kind: kind,
                    tags: tags,
                    content: content,
                    createdAt: createdAt ?? 1000,
                  );
                  // The user switches accounts once the deletion is signed.
                  if (kind == EventKind.eventDeletion) owner = _pubkey(4);
                  return event;
                },
          );
          _stubQueries(nostrClient, {
            'awardsFor:${coordinate.value}': [
              _awardEvent(
                id: _eventId(72),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(1)],
              ),
            ],
            // The account switched to has pinned the same badge itself.
            'profileCurrent:${_pubkey(4)}': [
              _signed(
                _profileBadgesEvent(
                  id: _eventId(73),
                  pubkey: _pubkey(4),
                  tags: [
                    ['a', coordinate.value],
                    ['e', _eventId(74)],
                  ],
                ),
              ),
            ],
          });

          await expectLater(
            repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(1),
            ),
            throwsA(isA<BadgeWriteRefusedException>()),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.map((event) => event.kind), [
            EventKind.eventDeletion,
          ]);
        },
      );

      test('unpins on a retry after the awards are already gone', () async {
        // The first attempt deleted the award but failed before the unpin,
        // so the retry finds no award to revoke and must still get there.
        _stubQueries(nostrClient, {
          'profileCurrent:${_pubkey(1)}': [
            _signed(
              _profileBadgesEvent(
                id: _eventId(69),
                pubkey: _pubkey(1),
                tags: [
                  ['a', coordinate.value],
                  ['e', _eventId(67)],
                ],
              ),
            ),
          ],
        });

        await repository.revokeAward(
          coordinate: coordinate,
          recipientPubkey: _pubkey(1),
        );

        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published.single.kind, EventKind.profileBadges);
      });

      test('leaves the profile badge list alone for anyone else', () async {
        // Their pin is their own event; publishing ours would not reach it.
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(70),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
            ),
          ],
        });

        await repository.revokeAward(
          coordinate: coordinate,
          recipientPubkey: _pubkey(2),
        );

        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published.single.kind, EventKind.eventDeletion);
      });

      test(
        'publishes no profile list when the badge was never pinned',
        () async {
          _stubQueries(nostrClient, {
            'awardsFor:${coordinate.value}': [
              _awardEvent(
                id: _eventId(71),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(1)],
              ),
            ],
          });

          await repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(1),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.single.kind, EventKind.eventDeletion);
        },
      );

      test("refuses to revoke someone else's badge", () async {
        await expectLater(
          repository.revokeAward(
            coordinate: BadgeCoordinate(
              pubkey: _pubkey(2),
              identifier: 'scene-stealer',
            ),
            recipientPubkey: _pubkey(3),
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'Cannot revoke a badge issued by someone else',
            ),
          ),
        );
        expect(lastSignedEvent(), isNull);
      });

      test('refuses a recipient that is not a hex pubkey', () async {
        await expectLater(
          repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: 'npub1notdecodedhere',
          ),
          throwsA(isA<ArgumentError>()),
        );
        expect(lastSignedEvent(), isNull);
      });

      test('refuses work without a current pubkey', () async {
        final anonymous = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => null,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );

        await expectLater(
          anonymous.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(2),
          ),
          throwsA(isA<BadgeAccountUnavailableException>()),
        );
      });

      test('throws a BadgePublishException when no relay accepts', () async {
        _stubQueries(nostrClient, {
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(66),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
            ),
          ],
        });
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
          invocation,
        ) async {
          return _rejectedPublishOutcome(
            invocation.positionalArguments.single as Event,
          );
        });

        await expectLater(
          repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(2),
          ),
          throwsA(isA<BadgePublishException>()),
        );
      });

      test(
        'does not report success when a relay missed the award walk',
        () async {
          _stubPagedReads(
            nostrClient,
            (_) async => const PagedQueryResult(
              events: [],
              isComplete: true,
              pages: 1,
              missedReadableRelay: true,
            ),
          );

          await expectLater(
            repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(2),
            ),
            throwsA(isA<BadgeReadIncompleteException>()),
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test('throws BadgeReadIncompleteException without reporting success when '
          'the award walk is incomplete', () async {
        _stubPagedReads(
          nostrClient,
          (_) async => const PagedQueryResult(
            events: [],
            isComplete: false,
            pages: 1,
            stoppedBy: QueryEnd.deadline,
          ),
        );

        await expectLater(
          repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(2),
          ),
          throwsA(isA<BadgeReadIncompleteException>()),
        );
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test(
        'publishes neither a replacement award nor a deletion when a partial '
        'award walk is incomplete',
        () async {
          final partialAward = _awardEvent(
            id: _eventId(810),
            issuerPubkey: _pubkey(1),
            definitionCoordinate: coordinate.value,
            recipients: [_pubkey(2), _pubkey(3)],
          );
          _stubQueries(nostrClient, {
            'awardsFor:${coordinate.value}': [partialAward],
          });
          _stubPagedReads(
            nostrClient,
            (_) async => PagedQueryResult(
              events: [partialAward],
              isComplete: false,
              pages: 1,
              stoppedBy: QueryEnd.socketDropped,
            ),
          );

          await expectLater(
            repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(2),
            ),
            throwsA(isA<BadgeReadIncompleteException>()),
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test(
        'does not unpin on self-revoke when the award walk is incomplete',
        () async {
          _stubQueries(nostrClient, {
            'profileCurrent:${_pubkey(1)}': [
              _signed(
                _profileBadgesEvent(
                  id: _eventId(811),
                  pubkey: _pubkey(1),
                  tags: [
                    ['a', coordinate.value],
                    ['e', _eventId(67)],
                  ],
                ),
              ),
            ],
          });
          _stubPagedReads(
            nostrClient,
            (_) async => const PagedQueryResult(
              events: [],
              isComplete: false,
              pages: 1,
              stoppedBy: QueryEnd.noRelay,
            ),
          );

          await expectLater(
            repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(1),
            ),
            throwsA(isA<BadgeReadIncompleteException>()),
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test('walks past 200 awards to revoke an older award', () async {
        final awards = [
          for (var i = 0; i < 205; i++)
            _awardEvent(
              id: _eventId(3000 + i),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [if (i == 204) _pubkey(2) else _pubkey(100 + i)],
              createdAt: 5000 - i,
            ),
        ];
        _stubQueries(nostrClient, {'awardsFor:${coordinate.value}': awards});

        await repository.revokeAward(
          coordinate: coordinate,
          recipientPubkey: _pubkey(2),
        );

        final capturedFilters = verify(
          () => nostrClient.readAllEvents(captureAny()),
        ).captured.cast<Filter>();
        expect(capturedFilters.first.kinds, [EventKind.badgeAward]);
        expect(capturedFilters.first.limit, isNull);
        final deletionFilters = capturedFilters
            .where(
              (filter) =>
                  filter.kinds?.contains(EventKind.eventDeletion) == true,
            )
            .toList(growable: false);
        expect(deletionFilters, hasLength(3));
        for (final filter in deletionFilters) {
          expect(filter.authors, [coordinate.pubkey]);
          expect(filter.e!.length, lessThanOrEqualTo(100));
        }
        expect(
          deletionFilters.expand((filter) => filter.e!),
          unorderedEquals(awards.map((award) => award.id)),
        );
        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published.single.kind, EventKind.eventDeletion);
        expect(published.single.tags, [
          ['e', _eventId(3204)],
          ['k', '${EventKind.badgeAward}'],
        ]);
      });
      test(
        'reuses a replacement award found past the first 200 awards',
        () async {
          final awards = [
            _awardEvent(
              id: _eventId(3500),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2), _pubkey(3)],
              createdAt: 6000,
            ),
            for (var i = 0; i < 200; i++)
              _awardEvent(
                id: _eventId(3501 + i),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(100 + i)],
                createdAt: 5999 - i,
              ),
            _awardEvent(
              id: _eventId(3800),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(3)],
            ),
          ];
          _stubQueries(nostrClient, {'awardsFor:${coordinate.value}': awards});

          await repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(2),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.single.kind, EventKind.eventDeletion);
          expect(published.single.tags, [
            ['e', _eventId(3500)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );

      test(
        'ignores awards signed by someone other than the badge issuer',
        () async {
          _stubPagedReads(
            nostrClient,
            (_) async => PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(3801),
                  issuerPubkey: _pubkey(9),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2)],
                ),
              ],
              isComplete: true,
              pages: 1,
            ),
          );

          await repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(2),
          );

          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test(
        'revokes a freshly saved award inside the grace window when relays do '
        'not serve it yet',
        () async {
          final now = DateTime.utc(2026, 12, 27, 21);
          final freshCreatedAt =
              now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
              1000;
          nostrClient.saved = [
            _awardEvent(
              id: _eventId(3802),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
              createdAt: freshCreatedAt,
            ),
          ];
          _stubPagedReads(
            nostrClient,
            (_) async =>
                const PagedQueryResult(events: [], isComplete: true, pages: 1),
          );

          await withClock(
            Clock.fixed(now),
            () => repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(2),
            ),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.single.kind, EventKind.eventDeletion);
          expect(published.single.tags, [
            ['e', _eventId(3802)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );

      test(
        'revokes a recent award despite a full second of stale saved awards',
        () async {
          final now = DateTime.utc(2026, 12, 27, 21);
          final cutoff = NostrTimestamp.fromDateTime(
            now.subtract(const Duration(minutes: 5)),
          );
          nostrClient.saved = [
            _awardEvent(
              id: _eventId(6000),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
              createdAt: cutoff,
            ),
            for (var i = 1; i <= 500; i++)
              _awardEvent(
                id: _eventId(6000 + i),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(2)],
                createdAt: cutoff - 1,
              ),
          ];

          await withClock(
            Clock.fixed(now),
            () => repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(2),
            ),
          );

          expect(lastSignedEvent()!.tags, [
            ['e', _eventId(6000)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );

      test(
        'ignores a stale saved award past the grace window when relays do not '
        'serve it',
        () async {
          final now = DateTime.utc(2026, 12, 27, 21);
          final staleCreatedAt =
              now
                  .subtract(const Duration(minutes: 10))
                  .millisecondsSinceEpoch ~/
              1000;
          nostrClient.saved = [
            _awardEvent(
              id: _eventId(3803),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
              createdAt: staleCreatedAt,
            ),
          ];
          _stubPagedReads(
            nostrClient,
            (_) async =>
                const PagedQueryResult(events: [], isComplete: true, pages: 1),
          );

          await withClock(
            Clock.fixed(now),
            () => repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(2),
            ),
          );

          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test(
        'reuses a freshly saved replacement award on retry without publishing '
        'a duplicate',
        () async {
          final now = DateTime.utc(2026, 12, 27, 21);
          final originalCreatedAt =
              now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch ~/
              1000;
          final replacementCreatedAt =
              now
                  .subtract(const Duration(seconds: 30))
                  .millisecondsSinceEpoch ~/
              1000;
          nostrClient.saved = [
            _awardEvent(
              id: _eventId(3805),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(3), _pubkey(4)],
              createdAt: replacementCreatedAt,
            ),
          ];
          _stubPagedReads(
            nostrClient,
            (_) async => PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(3804),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2), _pubkey(3), _pubkey(4)],
                  createdAt: originalCreatedAt,
                ),
              ],
              isComplete: true,
              pages: 1,
            ),
          );

          await withClock(
            Clock.fixed(now),
            () => repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(2),
            ),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.single.kind, EventKind.eventDeletion);
          expect(published.single.tags, [
            ['e', _eventId(3804)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );

      test('does not revive a freshly saved award deleted on another device '
          'when revoking a remaining recipient', () async {
        final now = DateTime.utc(2026, 12, 27, 21);
        final freshCreatedAt =
            now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
            1000;
        // Device 1 still has the original {A, B} award in local cache, while
        // Device 2 already revoked A by publishing replacement {B} and a
        // kind:5 deletion targeting the original award.
        nostrClient.saved = [
          _awardEvent(
            id: _eventId(3810),
            issuerPubkey: _pubkey(1),
            definitionCoordinate: coordinate.value,
            recipients: [_pubkey(2), _pubkey(3)],
            createdAt: freshCreatedAt,
          ),
        ];
        _stubPagedReads(nostrClient, (invocation) async {
          final filter = invocation.positionalArguments.single as Filter;
          if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
            return PagedQueryResult(
              events: [
                _event(
                  id: _eventId(3812),
                  pubkey: _pubkey(1),
                  kind: EventKind.eventDeletion,
                  tags: [
                    ['e', _eventId(3810)],
                    ['k', '${EventKind.badgeAward}'],
                  ],
                ),
              ],
              isComplete: true,
              pages: 1,
            );
          }
          return PagedQueryResult(
            events: [
              _awardEvent(
                id: _eventId(3811),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(3)],
                createdAt: freshCreatedAt + 10,
              ),
            ],
            isComplete: true,
            pages: 1,
          );
        });

        await withClock(
          Clock.fixed(now),
          () => repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(3),
          ),
        );

        // Must only delete the live {B} replacement; must NOT re-award A.
        final published = verify(
          () => nostrClient.publishEventAwaitOk(captureAny()),
        ).captured.cast<Event>();
        expect(published.single.kind, EventKind.eventDeletion);
        expect(published.single.tags, [
          ['e', _eventId(3811)],
          ['k', '${EventKind.badgeAward}'],
        ]);
      });

      test('excludes a freshly saved award that has a locally cached issuer '
          'deletion', () async {
        final now = DateTime.utc(2026, 12, 27, 21);
        final freshCreatedAt =
            now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
            1000;
        nostrClient.saved = [
          _awardEvent(
            id: _eventId(3813),
            issuerPubkey: _pubkey(1),
            definitionCoordinate: coordinate.value,
            recipients: [_pubkey(2)],
            createdAt: freshCreatedAt,
          ),
          _event(
            id: _eventId(3814),
            pubkey: _pubkey(1),
            kind: EventKind.eventDeletion,
            tags: [
              ['e', _eventId(3813)],
              ['k', '${EventKind.badgeAward}'],
            ],
          ),
        ];
        _stubPagedReads(
          nostrClient,
          (_) async =>
              const PagedQueryResult(events: [], isComplete: true, pages: 1),
        );

        await withClock(
          Clock.fixed(now),
          () => repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(2),
          ),
        );

        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test(
        'ignores a third-party deletion targeting a freshly saved award',
        () async {
          final now = DateTime.utc(2026, 12, 27, 21);
          final freshCreatedAt =
              now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
              1000;
          nostrClient.saved = [
            _awardEvent(
              id: _eventId(3815),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
              createdAt: freshCreatedAt,
            ),
          ];
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
              return PagedQueryResult(
                events: [
                  _event(
                    id: _eventId(3816),
                    pubkey: _pubkey(9),
                    kind: EventKind.eventDeletion,
                    tags: [
                      ['e', _eventId(3815)],
                    ],
                  ),
                ],
                isComplete: true,
                pages: 1,
              );
            }
            return const PagedQueryResult(
              events: [],
              isComplete: true,
              pages: 1,
            );
          });

          await withClock(
            Clock.fixed(now),
            () => repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(2),
            ),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.single.kind, EventKind.eventDeletion);
          expect(published.single.tags, [
            ['e', _eventId(3815)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );

      test('throws BadgeReadIncompleteException when checking deletions for a '
          'freshly saved award cannot complete', () async {
        final now = DateTime.utc(2026, 12, 27, 21);
        final freshCreatedAt =
            now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
            1000;
        nostrClient.saved = [
          _awardEvent(
            id: _eventId(3817),
            issuerPubkey: _pubkey(1),
            definitionCoordinate: coordinate.value,
            recipients: [_pubkey(2)],
            createdAt: freshCreatedAt,
          ),
        ];
        _stubPagedReads(nostrClient, (invocation) async {
          final filter = invocation.positionalArguments.single as Filter;
          if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
            return const PagedQueryResult(
              events: [],
              isComplete: true,
              pages: 1,
              missedReadableRelay: true,
            );
          }
          return const PagedQueryResult(events: [], isComplete: true, pages: 1);
        });

        await expectLater(
          withClock(
            Clock.fixed(now),
            () => repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(2),
            ),
          ),
          throwsA(isA<BadgeReadIncompleteException>()),
        );
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test(
        'does not re-award a revoked recipient when a lagging relay still '
        'serves the deleted shared award alongside its kind:5 deletion',
        () async {
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
              return PagedQueryResult(
                events: [
                  _event(
                    id: _eventId(3822),
                    pubkey: _pubkey(1),
                    kind: EventKind.eventDeletion,
                    tags: [
                      ['e', _eventId(3820)],
                      ['k', '${EventKind.badgeAward}'],
                    ],
                  ),
                ],
                isComplete: true,
                pages: 1,
              );
            }
            return PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(3820),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2), _pubkey(3)],
                ),
                _awardEvent(
                  id: _eventId(3821),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(3)],
                  createdAt: 1010,
                ),
              ],
              isComplete: true,
              pages: 1,
            );
          });

          await repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(3),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.single.kind, EventKind.eventDeletion);
          expect(published.single.tags, [
            ['e', _eventId(3821)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );

      test(
        'does not re-award a revoked recipient when a lagging relay still '
        'serves the deleted shared award and local cache holds its deletion',
        () async {
          nostrClient.saved = [
            _event(
              id: _eventId(3825),
              pubkey: _pubkey(1),
              kind: EventKind.eventDeletion,
              tags: [
                ['e', _eventId(3823)],
                ['k', '${EventKind.badgeAward}'],
              ],
            ),
          ];
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
              return const PagedQueryResult(
                events: [],
                isComplete: true,
                pages: 1,
              );
            }
            return PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(3823),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2), _pubkey(3)],
                ),
                _awardEvent(
                  id: _eventId(3824),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(3)],
                  createdAt: 1010,
                ),
              ],
              isComplete: true,
              pages: 1,
            );
          });

          await repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(3),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.single.kind, EventKind.eventDeletion);
          expect(published.single.tags, [
            ['e', _eventId(3824)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );

      test(
        'throws BadgeReadIncompleteException when local deletion cache read '
        'fails during revokeAward',
        () async {
          nostrClient
            ..savedError = Exception('db busy')
            ..savedErrorKind = EventKind.eventDeletion;
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
              return const PagedQueryResult(
                events: [],
                isComplete: true,
                pages: 1,
              );
            }
            return PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(3826),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2)],
                ),
              ],
              isComplete: true,
              pages: 1,
            );
          });

          await expectLater(
            repository.revokeAward(
              coordinate: coordinate,
              recipientPubkey: _pubkey(2),
            ),
            throwsA(isA<BadgeReadIncompleteException>()),
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
        },
      );

      test(
        'pages past the 100-row and 500-row local cache caps when checking '
        'cached deletions during revokeAward',
        () async {
          // 550 newer cached deletions targeting another award plus the older
          // deletion targeting the shared {A, B} award at createdAt=1000.
          nostrClient.saved = [
            _event(
              id: _eventId(3900),
              pubkey: _pubkey(1),
              kind: EventKind.eventDeletion,
              createdAt: 1005,
              tags: [
                ['e', _eventId(3830)],
                ['k', '${EventKind.badgeAward}'],
              ],
            ),
            for (var i = 0; i < 550; i++)
              _event(
                id: _eventId(4600 + i),
                pubkey: _pubkey(1),
                kind: EventKind.eventDeletion,
                createdAt: 1010 + i,
                tags: [
                  ['e', _eventId(3831)],
                  ['k', '${EventKind.badgeAward}'],
                ],
              ),
          ];
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
              return const PagedQueryResult(
                events: [],
                isComplete: true,
                pages: 1,
              );
            }
            return PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(3830),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2), _pubkey(3)],
                ),
                _awardEvent(
                  id: _eventId(3831),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(4)],
                  createdAt: 1001,
                ),
                _awardEvent(
                  id: _eventId(3832),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(3)],
                  createdAt: 1002,
                ),
              ],
              isComplete: true,
              pages: 1,
            );
          });

          await repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(3),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.single.kind, EventKind.eventDeletion);
          expect(published.single.tags, [
            ['e', _eventId(3832)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );

      for (final scenario in [
        (
          name: 'the same second repeats without new IDs',
          rows: 500,
          timestamp: (int _) => 2000,
        ),
        (
          // The first page contains 499 of the 500 events at the boundary.
          // The next adds an ID but cannot move the time cursor.
          name: 'a full second overlaps a newer deletion',
          rows: 501,
          timestamp: (int i) => i == 0 ? 2001 : 2000,
        ),
        (
          name: 'twenty full pages leave history unverified',
          rows: 10000,
          timestamp: (int i) => 20000 - i,
        ),
      ]) {
        test(
          'refuses to revoke when ${scenario.name}',
          () async {
            nostrClient.saved = [
              for (var i = 0; i < scenario.rows; i++)
                _event(
                  id: _eventId(5200 + i),
                  pubkey: _pubkey(1),
                  kind: EventKind.eventDeletion,
                  createdAt: scenario.timestamp(i),
                  tags: [
                    ['e', _eventId(3833)],
                  ],
                ),
            ];
            _stubPagedReads(nostrClient, (invocation) async {
              final filter = invocation.positionalArguments.single as Filter;
              if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
                return const PagedQueryResult(
                  events: [],
                  isComplete: true,
                  pages: 1,
                );
              }
              return PagedQueryResult(
                events: [
                  _awardEvent(
                    id: _eventId(3833),
                    issuerPubkey: _pubkey(1),
                    definitionCoordinate: coordinate.value,
                    recipients: [_pubkey(2)],
                  ),
                ],
                isComplete: true,
                pages: 1,
              );
            });

            await expectLater(
              repository.revokeAward(
                coordinate: coordinate,
                recipientPubkey: _pubkey(2),
              ),
              throwsA(isA<BadgeReadIncompleteException>()),
            );
            verifyNever(() => nostrClient.publishEventAwaitOk(any()));
          },
        );
      }

      test(
        'ignores a non-deletion issuer event referencing an award with an e tag',
        () async {
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
              return PagedQueryResult(
                events: [
                  _event(
                    id: _eventId(3835),
                    pubkey: _pubkey(1),
                    tags: [
                      ['e', _eventId(3834)],
                    ],
                  ),
                ],
                isComplete: true,
                pages: 1,
              );
            }
            return PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(3834),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2)],
                ),
              ],
              isComplete: true,
              pages: 1,
            );
          });

          await repository.revokeAward(
            coordinate: coordinate,
            recipientPubkey: _pubkey(2),
          );

          final published = verify(
            () => nostrClient.publishEventAwaitOk(captureAny()),
          ).captured.cast<Event>();
          expect(published.single.kind, EventKind.eventDeletion);
          expect(published.single.tags, [
            ['e', _eventId(3834)],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );
    });

    group('deleteBadge', () {
      final coordinate = BadgeCoordinate(
        pubkey: _pubkey(1),
        identifier: 'scene-stealer',
      );

      test('requests deletion of the definition and its awards', () async {
        _stubQueries(nostrClient, {
          'definition:${coordinate.value}': [
            _definitionEvent(
              id: _eventId(90),
              pubkey: _pubkey(1),
              dTag: 'scene-stealer',
              name: 'Scene Stealer',
            ),
          ],
          'awardsFor:${coordinate.value}': [
            _awardEvent(
              id: _eventId(91),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
            ),
            _awardEvent(
              id: _eventId(92),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(3)],
            ),
          ],
        });

        await repository.deleteBadge(coordinate);

        final event = lastSignedEvent()!;
        expect(event.kind, EventKind.eventDeletion);
        expect(event.tags, [
          ['a', coordinate.value],
          ['e', _eventId(90)],
          ['e', _eventId(91)],
          ['e', _eventId(92)],
          ['k', '${EventKind.badgeDefinition}'],
          ['k', '${EventKind.badgeAward}'],
        ]);
      });

      test('leaves out the award kind when nothing was awarded', () async {
        _stubQueries(nostrClient, {
          'definition:${coordinate.value}': [
            _definitionEvent(
              id: _eventId(93),
              pubkey: _pubkey(1),
              dTag: 'scene-stealer',
              name: 'Scene Stealer',
            ),
          ],
        });

        await repository.deleteBadge(coordinate);

        expect(lastSignedEvent()!.tags, [
          ['a', coordinate.value],
          ['e', _eventId(93)],
          ['k', '${EventKind.badgeDefinition}'],
        ]);
      });

      test('still deletes when no definition event was found', () async {
        await repository.deleteBadge(coordinate);

        expect(lastSignedEvent()!.tags, [
          ['a', coordinate.value],
          ['k', '${EventKind.badgeDefinition}'],
        ]);
      });

      test("refuses to delete someone else's badge", () async {
        await expectLater(
          repository.deleteBadge(
            BadgeCoordinate(pubkey: _pubkey(2), identifier: 'scene-stealer'),
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'Cannot delete a badge issued by someone else',
            ),
          ),
        );
        expect(lastSignedEvent(), isNull);
      });

      test('refuses work without a current pubkey', () async {
        final anonymous = BadgeRepository(
          createAccountState: AccountStateRepository.new,
          nostrClient: nostrClient,
          signer: () => dismissalSigner,
          sharedPreferences: preferences,
          currentPubkey: () => null,
          signEvent:
              ({
                required kind,
                required content,
                required tags,
                createdAt,
              }) async => null,
        );

        await expectLater(
          anonymous.deleteBadge(coordinate),
          throwsA(isA<BadgeAccountUnavailableException>()),
        );
      });

      test('throws a BadgePublishException when no relay accepts', () async {
        when(() => nostrClient.publishEventAwaitOk(any())).thenAnswer((
          invocation,
        ) async {
          return _rejectedPublishOutcome(
            invocation.positionalArguments.single as Event,
          );
        });

        await expectLater(
          repository.deleteBadge(coordinate),
          throwsA(isA<BadgePublishException>()),
        );
      });

      test(
        'throws BadgeReadIncompleteException without deleting when the award '
        'walk is incomplete',
        () async {
          _stubCurrentVersion(nostrClient);
          await repository.createDefinition(
            identifier: 'scene-stealer',
            draft: const BadgeDefinitionDraft(
              name: 'Scene Stealer',
              imageUrl: _artworkUrl,
            ),
          );
          clearInteractions(nostrClient);
          _stubPagedReads(
            nostrClient,
            (_) async => PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(820),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2)],
                ),
              ],
              isComplete: false,
              pages: 1,
              stoppedBy: QueryEnd.deadline,
            ),
          );

          await expectLater(
            repository.deleteBadge(coordinate),
            throwsA(isA<BadgeReadIncompleteException>()),
          );
          verifyNever(() => nostrClient.publishEventAwaitOk(any()));
          expect(repository.isKnownBadgeCreator, isTrue);
        },
      );

      test(
        'walks past 200 awards so none are left behind as nameless badges',
        () async {
          final awards = [
            for (var i = 0; i < 205; i++)
              _awardEvent(
                id: _eventId(4000 + i),
                issuerPubkey: _pubkey(1),
                definitionCoordinate: coordinate.value,
                recipients: [_pubkey(100 + i)],
                createdAt: 5000 - i,
              ),
          ];
          _stubPagedReads(
            nostrClient,
            (_) async => PagedQueryResult(
              events: [
                ...awards,
                awards.first,
                _awardEvent(
                  id: _eventId(4205),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: '30009:${_pubkey(1)}:other-badge',
                  recipients: [_pubkey(2)],
                ),
              ],
              isComplete: true,
              pages: 2,
            ),
          );

          await repository.deleteBadge(coordinate);

          final capturedFilter =
              verify(
                    () => nostrClient.readAllEvents(captureAny()),
                  ).captured.single
                  as Filter;
          expect(capturedFilter.limit, isNull);
          final eTags = lastSignedEvent()!.tags
              .where((tag) => tag.first == 'e')
              .map((tag) => tag[1])
              .toList();
          expect(eTags, unorderedEquals(awards.map((award) => award.id)));
        },
      );

      test(
        'ignores awards signed by someone other than the badge issuer',
        () async {
          _stubPagedReads(
            nostrClient,
            (_) async => PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(4500),
                  issuerPubkey: _pubkey(9),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2)],
                ),
              ],
              isComplete: true,
              pages: 1,
            ),
          );

          await repository.deleteBadge(coordinate);

          expect(lastSignedEvent()!.tags, [
            ['a', coordinate.value],
            ['k', '${EventKind.badgeDefinition}'],
          ]);
        },
      );

      test('includes a freshly saved award inside the grace window when relays '
          'do not serve it yet', () async {
        final now = DateTime.utc(2026, 12, 27, 21);
        final freshCreatedAt =
            now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
            1000;
        final staleCreatedAt =
            now.subtract(const Duration(minutes: 10)).millisecondsSinceEpoch ~/
            1000;
        _stubQueries(nostrClient, {'definition:${coordinate.value}': []});
        nostrClient.saved = [
          _awardEvent(
            id: _eventId(4501),
            issuerPubkey: _pubkey(1),
            definitionCoordinate: coordinate.value,
            recipients: [_pubkey(2)],
            createdAt: freshCreatedAt,
          ),
          _awardEvent(
            id: _eventId(4502),
            issuerPubkey: _pubkey(1),
            definitionCoordinate: coordinate.value,
            recipients: [_pubkey(3)],
            createdAt: staleCreatedAt,
          ),
        ];
        _stubPagedReads(
          nostrClient,
          (_) async =>
              const PagedQueryResult(events: [], isComplete: true, pages: 1),
        );

        await withClock(
          Clock.fixed(now),
          () => repository.deleteBadge(coordinate),
        );

        expect(lastSignedEvent()!.tags, [
          ['a', coordinate.value],
          ['e', _eventId(4501)],
          ['k', '${EventKind.badgeDefinition}'],
          ['k', '${EventKind.badgeAward}'],
        ]);
      });

      test(
        'omits a freshly saved award that was already deleted by the issuer',
        () async {
          final now = DateTime.utc(2026, 12, 27, 21);
          final freshCreatedAt =
              now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
              1000;
          _stubQueries(nostrClient, {'definition:${coordinate.value}': []});
          nostrClient.saved = [
            _awardEvent(
              id: _eventId(4503),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(2)],
              createdAt: freshCreatedAt,
            ),
          ];
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
              return PagedQueryResult(
                events: [
                  _event(
                    id: _eventId(4504),
                    pubkey: _pubkey(1),
                    kind: EventKind.eventDeletion,
                    tags: [
                      ['e', _eventId(4503)],
                      ['k', '${EventKind.badgeAward}'],
                    ],
                  ),
                ],
                isComplete: true,
                pages: 1,
              );
            }
            return const PagedQueryResult(
              events: [],
              isComplete: true,
              pages: 1,
            );
          });

          await withClock(
            Clock.fixed(now),
            () => repository.deleteBadge(coordinate),
          );

          expect(lastSignedEvent()!.tags, [
            ['a', coordinate.value],
            ['k', '${EventKind.badgeDefinition}'],
          ]);
        },
      );

      test(
        'keeps still-served relay awards in e tags while omitting a '
        'deleted freshly saved award',
        () async {
          final now = DateTime.utc(2026, 12, 27, 21);
          final freshCreatedAt =
              now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch ~/
              1000;
          _stubQueries(nostrClient, {'definition:${coordinate.value}': []});
          nostrClient.saved = [
            _awardEvent(
              id: _eventId(4506),
              issuerPubkey: _pubkey(1),
              definitionCoordinate: coordinate.value,
              recipients: [_pubkey(3)],
              createdAt: freshCreatedAt,
            ),
          ];
          _stubPagedReads(nostrClient, (invocation) async {
            final filter = invocation.positionalArguments.single as Filter;
            if (filter.kinds?.contains(EventKind.eventDeletion) == true) {
              return PagedQueryResult(
                events: [
                  _event(
                    id: _eventId(4507),
                    pubkey: _pubkey(1),
                    kind: EventKind.eventDeletion,
                    tags: [
                      ['e', _eventId(4505)],
                      ['e', _eventId(4506)],
                      ['k', '${EventKind.badgeAward}'],
                    ],
                  ),
                ],
                isComplete: true,
                pages: 1,
              );
            }
            return PagedQueryResult(
              events: [
                _awardEvent(
                  id: _eventId(4505),
                  issuerPubkey: _pubkey(1),
                  definitionCoordinate: coordinate.value,
                  recipients: [_pubkey(2)],
                ),
              ],
              isComplete: true,
              pages: 1,
            );
          });

          await withClock(
            Clock.fixed(now),
            () => repository.deleteBadge(coordinate),
          );

          expect(lastSignedEvent()!.tags, [
            ['a', coordinate.value],
            ['e', _eventId(4505)],
            ['k', '${EventKind.badgeDefinition}'],
            ['k', '${EventKind.badgeAward}'],
          ]);
        },
      );
    });

    test('loadDashboard reads the issued awards query once', () async {
      final callCounts = _stubQueries(nostrClient, {
        'created:${_pubkey(1)}': [
          _definitionEvent(
            id: _eventId(82),
            pubkey: _pubkey(1),
            dTag: 'scene-stealer',
            name: 'Scene Stealer',
          ),
        ],
        'issued': [
          _awardEvent(
            id: _eventId(83),
            issuerPubkey: _pubkey(1),
            definitionCoordinate: '30009:${_pubkey(1)}:scene-stealer',
            recipients: [_pubkey(2)],
          ),
        ],
      });

      final dashboard = await repository.loadDashboard();

      expect(dashboard.created.single.awardCount, 1);
      expect(dashboard.issued, hasLength(1));
      expect(callCounts['issued'], 1);
    });
  });

  group(ProfileBadgeViewData, () {
    test('exposes issuer, recipients, deduplicated unique recipients, and a '
        'coordinate-derived name when no definition is present', () {
      final coordinate = '30009:${_pubkey(5)}:daily-diviner';
      final award = Nip58BadgeParser.parseAward(
        _awardEvent(
          id: _eventId(40),
          issuerPubkey: _pubkey(5),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(6), _pubkey(6), _pubkey(7)],
        ),
      )!;
      final viewData = ProfileBadgeViewData(
        badge: Nip58ProfileBadgeRef(
          definitionCoordinate: coordinate,
          awardEventId: _eventId(40),
        ),
        award: award,
      );

      expect(viewData.issuerPubkey, _pubkey(5));
      expect(viewData.recipientPubkeys, [_pubkey(6), _pubkey(6), _pubkey(7)]);
      expect(viewData.uniqueRecipientPubkeys, [_pubkey(6), _pubkey(7)]);
      expect(viewData.displayName, 'daily-diviner');
      expect(viewData.description, isNull);
      expect(viewData.imageUrl, isNull);
    });

    // The coordinate comes from someone else's `a` tag, so the fallback name
    // is remote text too. The headless flutter_tester does not throw on a lone
    // surrogate — only the real engine does — so this asserts the value.
    test('replaces a lone surrogate in the coordinate-derived name', () {
      final coordinate =
          '30009:${_pubkey(5)}:daily${String.fromCharCode(0xD83D)}diviner';
      final viewData = ProfileBadgeViewData(
        badge: Nip58ProfileBadgeRef(
          definitionCoordinate: coordinate,
          awardEventId: _eventId(40),
        ),
      );

      expect(viewData.displayName, 'daily�diviner');
    });

    test('replaces a lone surrogate in a coordinate with no d-tag', () {
      final viewData = ProfileBadgeViewData(
        badge: Nip58ProfileBadgeRef(
          definitionCoordinate: 'broken${String.fromCharCode(0xDE00)}',
          awardEventId: _eventId(40),
        ),
      );

      expect(viewData.displayName, 'broken�');
    });
  });

  group(BadgeAwardViewData, () {
    test('exposes award id, coordinate, and a coordinate-derived name when no '
        'definition is present', () {
      final coordinate = '30009:${_pubkey(8)}:weekly-diviner';
      final award = Nip58BadgeParser.parseAward(
        _awardEvent(
          id: _eventId(41),
          issuerPubkey: _pubkey(8),
          definitionCoordinate: coordinate,
          recipients: [_pubkey(1)],
        ),
      )!;
      final viewData = BadgeAwardViewData(award: award);

      expect(viewData.awardEventId, _eventId(41));
      expect(viewData.definitionCoordinate, coordinate);
      expect(viewData.displayName, 'weekly-diviner');
      expect(viewData.imageUrl, isNull);
    });

    test(
      'prefers the definition name and image when a definition is present',
      () {
        final coordinate = '30009:${_pubkey(8)}:weekly-diviner';
        final award = Nip58BadgeParser.parseAward(
          _awardEvent(
            id: _eventId(41),
            issuerPubkey: _pubkey(8),
            definitionCoordinate: coordinate,
            recipients: [_pubkey(1)],
          ),
        )!;
        final definition = Nip58BadgeParser.parseDefinition(
          _definitionEvent(
            pubkey: _pubkey(8),
            dTag: 'weekly-diviner',
            name: 'Weekly Diviner',
            imageUrl: 'https://media.divine.video/weekly.png',
          ),
        )!;
        final viewData = BadgeAwardViewData(
          award: award,
          definition: definition,
        );

        expect(viewData.displayName, 'Weekly Diviner');
        expect(viewData.imageUrl, 'https://media.divine.video/weekly.png');
      },
    );
  });
}

// Exercise both public holder walks and subscribed walks with a remaining budget.
void _stubPagedReads(
  _MockNostrClient client,
  Future<PagedQueryResult> Function(Invocation) answer,
) {
  when(() => client.readAllEvents(any())).thenAnswer(answer);
  when(
    () => client.readAllEvents(any(), timeout: any(named: 'timeout')),
  ).thenAnswer(answer);
}

/// Stubs one-shot and paged reads by filter key and returns live invocation
/// counts for dedup assertions.
Map<String, int> _stubQueries(
  _MockNostrClient nostrClient,
  Map<String, List<Event>> eventsByQueryKey, {
  Map<String, Exception> errorsByQueryKey = const {},
}) {
  final callCounts = <String, int>{};
  List<Event> eventsFor(Filter filter) {
    final key = _queryKey(filter);
    callCounts.update(key, (count) => count + 1, ifAbsent: () => 1);
    final error = errorsByQueryKey[key];
    if (error != null) {
      throw error;
    }
    return eventsByQueryKey[key] ?? const <Event>[];
  }

  Future<List<Event>> answer(Invocation invocation) async {
    final filters = invocation.positionalArguments.single as List<Filter>;
    return [for (final filter in filters) ...eventsFor(filter)];
  }

  when(
    () => nostrClient.queryEvents(any(), useCache: any(named: 'useCache')),
  ).thenAnswer(answer);
  when(
    () => nostrClient.queryEvents(any(), tempRelays: any(named: 'tempRelays')),
  ).thenAnswer(answer);
  Future<QueryResult> read(Invocation call) async => QueryResult(
    events: await nostrClient.queryEvents(
      call.positionalArguments.single as List<Filter>,
      tempRelays: call.namedArguments[#tempRelays] as List<String>?,
    ),
    endedBy: QueryEnd.complete,
  );
  when(
    () => nostrClient.readEvents(
      any(),
      maxCollectedEvents: any(named: 'maxCollectedEvents'),
    ),
  ).thenAnswer(read);
  when(
    () => nostrClient.readEvents(
      any(),
      tempRelays: any(named: 'tempRelays'),
      maxCollectedEvents: any(named: 'maxCollectedEvents'),
    ),
  ).thenAnswer(read);
  when(
    () => nostrClient.readEvents(
      any(),
      useCache: false,
      requireAllRelaysSettled: true,
    ),
  ).thenAnswer(
    (call) async =>
        QueryResult(events: await answer(call), endedBy: QueryEnd.complete),
  );
  _stubPagedReads(nostrClient, (invocation) async {
    final filter = invocation.positionalArguments.single as Filter;
    return PagedQueryResult(
      events: eventsFor(filter),
      isComplete: true,
      pages: 1,
    );
  });
  return callCounts;
}

/// Has every relay answer [NostrClient.readEvents] in full, with what
/// [NostrClient.queryEvents] is stubbed to return.
void _stubFullAnswers(NostrClient nostrClient) {
  when(
    () => nostrClient.readEvents(
      any(),
      useCache: any(named: 'useCache'),
      requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
    ),
  ).thenAnswer(
    (call) async => QueryResult(
      events: await nostrClient.queryEvents(
        call.positionalArguments.single as List<Filter>,
        useCache: call.namedArguments[#useCache] as bool,
      ),
      endedBy: QueryEnd.complete,
    ),
  );
}

/// Has every relay answer a strict read: with [event], or with nothing.
void _stubCurrentVersion(NostrClient nostrClient, [Event? event]) {
  when(
    () => nostrClient.readCurrentVersion(
      kind: any(named: 'kind'),
      pubkey: any(named: 'pubkey'),
      dTag: any(named: 'dTag'),
      extraRelays: any(named: 'extraRelays'),
    ),
  ).thenAnswer(
    (_) async => event == null
        ? const CurrentVersionAbsent()
        : CurrentVersionFound(event),
  );
}

/// Has every relay answer a strict read in full, with the newest version among
/// what [held] returns, picked as [NostrClient.readCurrentVersion] picks it.
void _stubHeldVersions(
  NostrClient nostrClient,
  Future<List<Event>> Function(Filter filter) held,
) {
  when(
    () => nostrClient.readCurrentVersion(
      kind: any(named: 'kind'),
      pubkey: any(named: 'pubkey'),
      dTag: any(named: 'dTag'),
      extraRelays: any(named: 'extraRelays'),
    ),
  ).thenAnswer((call) async {
    final kind = call.namedArguments[#kind] as int;
    final pubkey = call.namedArguments[#pubkey] as String;
    final dTag = call.namedArguments[#dTag] as String?;
    final events = await held(
      Filter(
        kinds: [kind],
        authors: [pubkey],
        d: dTag == null ? null : [dTag],
      ),
    );
    final versions =
        [
          for (final event in events)
            if (event.kind == kind &&
                event.pubkey == pubkey &&
                (dTag == null || event.dTagValue == dTag) &&
                event.isValid &&
                event.isSigned)
              event,
        ]..sort((left, right) {
          final byCreatedAt = right.createdAt.compareTo(left.createdAt);
          return byCreatedAt != 0 ? byCreatedAt : left.id.compareTo(right.id);
        });
    return versions.isEmpty
        ? const CurrentVersionAbsent()
        : CurrentVersionFound(versions.first);
  });
}

String _queryKey(Filter filter) {
  if (filter.ids?.isNotEmpty == true) {
    return 'ids:${filter.ids!.join(',')}';
  }
  // Checked before `issued`: an issuer's own coordinate query carries both
  // `authors` and `a`, and only the `a` form is the detail-page lookup.
  if (filter.kinds?.contains(EventKind.badgeAward) == true &&
      filter.a?.isNotEmpty == true) {
    return 'awardsFor:${filter.a!.single}';
  }
  if (filter.kinds?.contains(EventKind.profileBadges) == true &&
      filter.kinds?.contains(EventKind.badgeSet) == true &&
      filter.a?.isNotEmpty == true) {
    return 'profileClaims:${filter.a!.single}';
  }
  if (filter.kinds?.contains(EventKind.badgeDefinition) == true &&
      filter.authors?.isNotEmpty == true &&
      filter.d == null) {
    return 'created:${filter.authors!.single}';
  }
  if (filter.kinds?.contains(EventKind.badgeAward) == true &&
      filter.authors?.isNotEmpty == true &&
      filter.p?.isNotEmpty == true) {
    return 'issuedTo:${filter.p!.single}';
  }
  if (filter.kinds?.contains(EventKind.badgeAward) == true &&
      filter.p?.contains(_pubkey(1)) == true) {
    return 'awarded';
  }
  if (filter.kinds?.contains(EventKind.badgeAward) == true &&
      filter.authors?.contains(_pubkey(1)) == true) {
    return 'issued';
  }
  if (filter.kinds?.contains(EventKind.profileBadges) == true &&
      filter.authors?.isNotEmpty == true) {
    return filter.authors!.length == 1
        ? 'profileCurrent:${filter.authors!.single}'
        : 'profileCurrentBatch:${filter.authors!.join(',')}';
  }
  if (filter.kinds?.contains(EventKind.badgeSet) == true &&
      filter.authors?.isNotEmpty == true &&
      filter.d?.contains('profile_badges') == true) {
    return filter.authors!.length == 1
        ? 'profileLegacy:${filter.authors!.single}'
        : 'profileLegacyBatch:${filter.authors!.join(',')}';
  }
  if (filter.kinds?.contains(EventKind.badgeDefinition) == true &&
      filter.authors?.isNotEmpty == true &&
      filter.d?.isNotEmpty == true) {
    return 'definition:${EventKind.badgeDefinition}:${filter.authors!.join(',')}:${filter.d!.join(',')}';
  }
  return 'unknown';
}

Event _awardEvent({
  required String id,
  required String issuerPubkey,
  required String definitionCoordinate,
  required List<String> recipients,
  int createdAt = 1000,
}) {
  return _event(
    id: id,
    pubkey: issuerPubkey,
    kind: EventKind.badgeAward,
    createdAt: createdAt,
    tags: [
      ['a', definitionCoordinate],
      for (final recipient in recipients) ['p', recipient],
    ],
  );
}

Event _profileBadgesEvent({
  required String id,
  required String pubkey,
  required List<List<String>> tags,
  int kind = EventKind.profileBadges,
  int createdAt = 1000,
}) {
  return _event(
    id: id,
    pubkey: pubkey,
    kind: kind,
    tags: tags,
    createdAt: createdAt,
  );
}

PublishOutcome _acceptedPublishOutcome(Event event) {
  return PublishOutcome(
    eventId: event.id,
    acceptedBy: const ['wss://relay.divine.video'],
    rejectedBy: const {},
    noResponseFrom: const [],
  );
}

PublishOutcome _rejectedPublishOutcome(Event event) {
  return PublishOutcome(
    eventId: event.id,
    acceptedBy: const [],
    rejectedBy: const {
      'wss://relay.divine.video': 'blocked: kind 10008 not in allowed list',
    },
    noResponseFrom: const [],
  );
}

Event _definitionEvent({
  required String pubkey,
  required String dTag,
  required String name,
  String? description,
  String? imageUrl,
  List<String> thumbnails = const [],
  String? id,
  int createdAt = 1000,
}) {
  return _event(
    id: id ?? _eventId(100),
    pubkey: pubkey,
    kind: EventKind.badgeDefinition,
    createdAt: createdAt,
    tags: [
      ['d', dTag],
      ['name', name],
      if (description != null) ['description', description],
      if (imageUrl != null) ['image', imageUrl],
      for (final thumbnail in thumbnails) ['thumb', thumbnail],
    ],
  );
}

Event _event({
  required String id,
  required String pubkey,
  int kind = 1,
  List<List<String>> tags = const [],
  int createdAt = 1000,
  String content = '',
}) {
  return Event.fromJson({
    'id': id,
    'pubkey': pubkey,
    'created_at': createdAt,
    'kind': kind,
    'tags': tags,
    'content': content,
    'sig': '',
  });
}

const _artworkUrl = 'https://media.divine.video/scene.png';

BadgeAwardViewData _byCoordinate(
  List<BadgeAwardViewData> awards,
  String coordinate,
) {
  return awards.firstWhere((award) => award.definitionCoordinate == coordinate);
}

/// [event] as its author's test key really signs it, the way a relay serves a
/// list the owner published. The fixture's own id is replaced by the real one.
Event _signed(Event event) {
  final seed = _pubkeys.entries
      .firstWhere((entry) => entry.value == event.pubkey)
      .key;
  return Event(
    event.pubkey,
    event.kind,
    event.tags,
    event.content,
    createdAt: event.createdAt,
  )..sign(_eventId(seed + 100));
}

String _eventId(int seed) => seed.toRadixString(16).padLeft(64, '0');

final _pubkeys = <int, String>{};
String _pubkey(int seed) =>
    _pubkeys.putIfAbsent(seed, () => getPublicKey(_eventId(seed + 100)));
