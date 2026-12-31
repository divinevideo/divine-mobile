// ABOUTME: Covers the bell cubit's optimistic toggle, revert-on-failure, and
// ABOUTME: unfollow teardown.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/notify_bell/notify_bell_cubit.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockNotifySubscriptionsRepository extends Mock
    implements NotifySubscriptionsRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

const _viewer = 'viewer_pubkey_hex';
const _creator = 'creator_pubkey_hex';
const _gap = RelaysUnanswered(['wss://silent.example']);

void main() {
  group(NotifyBellCubit, () {
    late _MockNotifySubscriptionsRepository repository;
    late StreamController<Set<String>> subscriptions;

    setUp(() {
      repository = _MockNotifySubscriptionsRepository();
      subscriptions = StreamController<Set<String>>.broadcast();
      when(
        () => repository.watchSubscriptions(
          ownerPubkey: any(named: 'ownerPubkey'),
        ),
      ).thenAnswer((_) => subscriptions.stream);
      when(
        () => repository.reconcile(ownerPubkey: any(named: 'ownerPubkey')),
      ).thenAnswer((_) async => const PeopleListPublishResult.noop());
      when(
        () => repository.readSubscriptions(ownerPubkey: _viewer),
      ).thenAnswer((_) async => const {});
    });

    void stubSilentRelay() {
      when(() => repository.readSubscriptions(ownerPubkey: _viewer)).thenAnswer(
        (_) async => throw const NotifySubscriptionsUnavailableException(
          _viewer,
          gap: _gap,
        ),
      );
    }

    const unavailable = NotifyBellState(
      status: NotifyBellStatus.unavailable,
      relayGap: _gap,
    );
    const checking = NotifyBellState(status: NotifyBellStatus.checking);
    const savingOn = NotifyBellState(
      status: NotifyBellStatus.saving,
      isSubscribed: true,
      saves: (running: 1, listed: false),
    );
    const savingOnThenOff = NotifyBellState(
      status: NotifyBellStatus.saving,
      saves: (running: 2, listed: false),
    );

    tearDown(() async {
      await subscriptions.close();
    });

    NotifyBellCubit build() => NotifyBellCubit(
      repository: repository,
      viewerPubkey: _viewer,
      creatorPubkey: _creator,
    );

    blocTest<NotifyBellCubit, NotifyBellState>(
      'is not interactive until the subscription list loads',
      build: build,
      verify: (cubit) {
        expect(cubit.state.isInteractive, isFalse);
        expect(cubit.state.isSubscribed, isFalse);
      },
    );

    blocTest<NotifyBellCubit, NotifyBellState>(
      'becomes subscribed when the list contains this creator',
      build: build,
      act: (cubit) async {
        await cubit.load();
        subscriptions.add({_creator});
      },
      expect: () => const [
        NotifyBellState(status: NotifyBellStatus.ready, isSubscribed: true),
      ],
    );

    blocTest<NotifyBellCubit, NotifyBellState>(
      'drains an unfollow teardown that never reached the relays',
      build: build,
      act: (cubit) => cubit.load(),
      verify: (_) {
        verify(() => repository.reconcile(ownerPubkey: _viewer)).called(1);
      },
    );

    blocTest<NotifyBellCubit, NotifyBellState>(
      'ignores a list containing only other creators',
      build: build,
      act: (cubit) async {
        await cubit.load();
        subscriptions.add({'someone_else_pubkey_hex'});
      },
      expect: () => const [NotifyBellState(status: NotifyBellStatus.ready)],
    );

    group('a list that cannot be read', () {
      blocTest<NotifyBellCubit, NotifyBellState>(
        'can be tapped, and knows which relay is silent',
        build: build,
        setUp: stubSilentRelay,
        act: (cubit) => cubit.load(),
        expect: () => const [unavailable],
        verify: (cubit) => expect(cubit.state.isInteractive, isTrue),
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'is read again by a tap, which only loads the bell',
        build: build,
        setUp: stubSilentRelay,
        act: (cubit) async {
          await cubit.load();
          when(
            () => repository.readSubscriptions(ownerPubkey: _viewer),
          ).thenAnswer((_) async {
            subscriptions.add(const {_creator});
            return const {_creator};
          });
          await cubit.toggle();
        },
        expect: () => const [
          unavailable,
          checking,
          NotifyBellState(status: NotifyBellStatus.ready, isSubscribed: true),
        ],
        verify: (_) {
          verifyNever(
            () => repository.subscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          );
        },
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'stays tappable when the relay is still silent',
        build: build,
        setUp: stubSilentRelay,
        act: (cubit) async {
          await cubit.load();
          await cubit.toggle();
        },
        expect: () => const [unavailable, checking, unavailable],
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'is read once however often the bell is tapped meanwhile',
        build: build,
        setUp: stubSilentRelay,
        act: (cubit) async {
          await cubit.load();
          clearInteractions(repository);
          await Future.wait([cubit.toggle(), cubit.toggle()]);
        },
        verify: (_) {
          verify(
            () => repository.readSubscriptions(ownerPubkey: _viewer),
          ).called(1);
        },
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'does not take away a bell that another change already loaded',
        build: build,
        setUp: () {
          when(
            () => repository.readSubscriptions(ownerPubkey: _viewer),
          ).thenAnswer((_) async {
            subscriptions.add(const {_creator});
            await pumpEventQueue();
            throw const NotifySubscriptionsUnavailableException(
              _viewer,
              gap: _gap,
            );
          });
        },
        act: (cubit) => cubit.load(),
        expect: () => const [
          NotifyBellState(status: NotifyBellStatus.ready, isSubscribed: true),
        ],
      );
    });

    group('toggle', () {
      late Completer<PeopleListPublishResult> publish;
      blocTest<NotifyBellCubit, NotifyBellState>(
        'flips on optimistically before the publish resolves',
        build: build,
        setUp: () {
          publish = Completer<PeopleListPublishResult>();
          when(
            () => repository.subscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          ).thenAnswer((_) => publish.future);
        },
        act: (cubit) async {
          await cubit.load();
          subscriptions.add(const <String>{});
          await pumpEventQueue();
          final toggle = cubit.toggle();
          expect(cubit.state.isSubscribed, isTrue);
          publish.complete(
            const PeopleListPublishResult.submitted(eventId: 'e1'),
          );
          await toggle;
        },
        expect: () => const [
          NotifyBellState(status: NotifyBellStatus.ready),
          savingOn,
          NotifyBellState(status: NotifyBellStatus.ready, isSubscribed: true),
        ],
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'reverts and reports failure when the publish fails',
        build: build,
        setUp: () {
          when(
            () => repository.subscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          ).thenAnswer((_) async => const PeopleListPublishResult.failed());
        },
        act: (cubit) async {
          await cubit.load();
          subscriptions.add(const <String>{});
          await pumpEventQueue();
          await cubit.toggle();
        },
        expect: () => const [
          NotifyBellState(status: NotifyBellStatus.ready),
          savingOn,
          NotifyBellState(status: NotifyBellStatus.failure),
        ],
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'reverts and names the relay that kept it from being saved',
        build: build,
        setUp: () {
          when(
            () => repository.subscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          ).thenAnswer(
            (_) async => const PeopleListPublishResult.failed(
              error: NotifySubscriptionsUnavailableException(
                _viewer,
                gap: _gap,
              ),
            ),
          );
        },
        act: (cubit) async {
          await cubit.load();
          subscriptions.add(const <String>{});
          await pumpEventQueue();
          await cubit.toggle();
        },
        expect: () => const [
          NotifyBellState(status: NotifyBellStatus.ready),
          savingOn,
          NotifyBellState(status: NotifyBellStatus.failure, relayGap: _gap),
        ],
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'goes back to what the list holds when two quick taps are refused',
        build: build,
        setUp: () {
          const refused = PeopleListPublishResult.failed(
            error: NotifySubscriptionsUnavailableException(_viewer, gap: _gap),
          );
          when(
            () => repository.subscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          ).thenAnswer((_) async => refused);
          when(
            () => repository.unsubscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          ).thenAnswer((_) async => refused);
        },
        act: (cubit) async {
          await cubit.load();
          subscriptions.add(const <String>{});
          await pumpEventQueue();
          await Future.wait([cubit.toggle(), cubit.toggle()]);
        },
        expect: () => const [
          NotifyBellState(status: NotifyBellStatus.ready),
          savingOn,
          savingOnThenOff,
          NotifyBellState(
            status: NotifyBellStatus.failure,
            relayGap: _gap,
            saves: (running: 1, listed: false),
          ),
          NotifyBellState(status: NotifyBellStatus.failure, relayGap: _gap),
        ],
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'stays on while a save reads the old list again',
        build: build,
        setUp: () {
          when(
            () => repository.subscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          ).thenAnswer((_) async {
            subscriptions.add(const <String>{});
            await pumpEventQueue();
            return const PeopleListPublishResult.submitted(eventId: 'e1');
          });
        },
        act: (cubit) async {
          await cubit.load();
          subscriptions.add(const <String>{});
          await pumpEventQueue();
          await cubit.toggle();
        },
        expect: () => const [
          NotifyBellState(status: NotifyBellStatus.ready),
          savingOn,
          NotifyBellState(status: NotifyBellStatus.ready, isSubscribed: true),
        ],
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'goes back to a list that changed while the save was running',
        build: build,
        setUp: () {
          when(
            () => repository.unsubscribe(
              ownerPubkey: _viewer,
              creatorPubkey: _creator,
            ),
          ).thenAnswer((_) async {
            subscriptions.add(const <String>{});
            await pumpEventQueue();
            return const PeopleListPublishResult.failed();
          });
        },
        act: (cubit) async {
          await cubit.load();
          subscriptions.add(const {_creator});
          await pumpEventQueue();
          await cubit.toggle();
        },
        verify: (cubit) => expect(
          cubit.state,
          const NotifyBellState(status: NotifyBellStatus.failure),
        ),
      );

      group('a second tap before the first is saved', () {
        late Completer<PeopleListPublishResult> firstPublish;
        const saved = PeopleListPublishResult.submitted(eventId: 'e1');
        const refused = PeopleListPublishResult.failed(
          error: NotifySubscriptionsUnavailableException(_viewer, gap: _gap),
        );

        // The repository saves in order, so the second waits for the first.
        void stubSecondSave(PeopleListPublishResult result) => when(
          () => repository.unsubscribe(
            ownerPubkey: _viewer,
            creatorPubkey: _creator,
          ),
        ).thenAnswer((_) => firstPublish.future.then((_) => result));

        setUp(() {
          firstPublish = Completer<PeopleListPublishResult>();
          when(
            () => repository.subscribe(
              ownerPubkey: _viewer,
              creatorPubkey: _creator,
            ),
          ).thenAnswer((_) => firstPublish.future);
          stubSecondSave(saved);
        });

        void verifyTurnedOnThenOff() => verifyInOrder([
          () => repository.subscribe(
            ownerPubkey: _viewer,
            creatorPubkey: _creator,
          ),
          () => repository.unsubscribe(
            ownerPubkey: _viewer,
            creatorPubkey: _creator,
          ),
        ]);

        blocTest<NotifyBellCubit, NotifyBellState>(
          'is saved after it',
          build: build,
          seed: () => const NotifyBellState(status: NotifyBellStatus.ready),
          act: (cubit) async {
            final taps = Future.wait([cubit.toggle(), cubit.toggle()]);
            firstPublish.complete(saved);
            await taps;
          },
          expect: () => const [
            savingOn,
            savingOnThenOff,
            NotifyBellState(
              status: NotifyBellStatus.saving,
              saves: (running: 1, listed: true),
            ),
            NotifyBellState(status: NotifyBellStatus.ready),
          ],
          verify: (_) => verifyTurnedOnThenOff(),
        );

        blocTest<NotifyBellCubit, NotifyBellState>(
          'goes back to what the first saved when it is refused',
          build: build,
          seed: () => const NotifyBellState(status: NotifyBellStatus.ready),
          setUp: () => stubSecondSave(const PeopleListPublishResult.failed()),
          act: (cubit) async {
            final taps = Future.wait([cubit.toggle(), cubit.toggle()]);
            firstPublish.complete(saved);
            await taps;
          },
          expect: () => const [
            savingOn,
            savingOnThenOff,
            NotifyBellState(
              status: NotifyBellStatus.saving,
              saves: (running: 1, listed: true),
            ),
            NotifyBellState(
              status: NotifyBellStatus.failure,
              isSubscribed: true,
            ),
          ],
        );

        test('is still saved after the first is refused, which shows at '
            'once', () async {
          final secondPublish = Completer<PeopleListPublishResult>();
          final thirdPublish = Completer<PeopleListPublishResult>();
          final turnedOn = [firstPublish, thirdPublish];
          when(
            () => repository.subscribe(
              ownerPubkey: _viewer,
              creatorPubkey: _creator,
            ),
          ).thenAnswer((_) => turnedOn.removeAt(0).future);
          when(
            () => repository.unsubscribe(
              ownerPubkey: _viewer,
              creatorPubkey: _creator,
            ),
          ).thenAnswer((_) => secondPublish.future);
          final cubit = build();
          addTearDown(cubit.close);
          await cubit.load();
          subscriptions.add(const <String>{});
          await pumpEventQueue();
          const firstRefused = NotifyBellState(
            status: NotifyBellStatus.failure,
            relayGap: _gap,
            saves: (running: 2, listed: false),
          );

          final taps = Future.wait([
            cubit.toggle(),
            cubit.toggle(),
            cubit.toggle(),
          ]);
          firstPublish.complete(refused);
          await pumpEventQueue();
          expect(cubit.state, firstRefused);

          // The next save reads the list again.
          subscriptions.add(const <String>{});
          await pumpEventQueue();
          expect(cubit.state, firstRefused);

          secondPublish.complete(const PeopleListPublishResult.noop());
          thirdPublish.complete(saved);
          await taps;
          expect(
            cubit.state,
            const NotifyBellState(
              status: NotifyBellStatus.ready,
              isSubscribed: true,
            ),
          );
        });

        blocTest<NotifyBellCubit, NotifyBellState>(
          'and a third are all saved, even when one is refused',
          build: build,
          seed: () => const NotifyBellState(status: NotifyBellStatus.ready),
          setUp: () => stubSecondSave(refused),
          act: (cubit) async {
            final taps = Future.wait([
              cubit.toggle(),
              cubit.toggle(),
              cubit.toggle(),
            ]);
            firstPublish.complete(saved);
            await taps;
          },
          expect: () => const [
            savingOn,
            savingOnThenOff,
            NotifyBellState(
              status: NotifyBellStatus.saving,
              isSubscribed: true,
              saves: (running: 3, listed: false),
            ),
            NotifyBellState(
              status: NotifyBellStatus.saving,
              isSubscribed: true,
              saves: (running: 2, listed: true),
            ),
            NotifyBellState(
              status: NotifyBellStatus.failure,
              isSubscribed: true,
              relayGap: _gap,
              saves: (running: 1, listed: true),
            ),
            NotifyBellState(status: NotifyBellStatus.ready, isSubscribed: true),
          ],
        );

        test('is saved even when the profile is left meanwhile', () async {
          final cubit = build();
          await cubit.load();
          subscriptions.add(const <String>{});
          await pumpEventQueue();

          final taps = Future.wait([cubit.toggle(), cubit.toggle()]);
          await cubit.close();
          firstPublish.complete(saved);
          await taps;

          verifyTurnedOnThenOff();
        });

        test('leaves no bell behind when the creator is unfollowed before the '
            'first is saved', () async {
          final viewer = testPubkeyFromSeed(1);
          final creator = testPubkeyFromSeed(2);
          var list = Event(viewer, 30000, [
            ['d', 'notify'],
            ['p', creator],
          ], '');
          registerFallbackValue(list);
          final relaysAnswer = Completer<void>();
          final client = _MockNostrClient();
          when(
            () => client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
            ),
          ).thenAnswer((_) async => CurrentVersionFound(list));
          when(() => client.publishEvent(any())).thenAnswer((call) async {
            list = call.positionalArguments.first as Event;
            return PublishSuccess(event: list);
          });
          final listRepository = NotifySubscriptionsRepositoryImpl(
            nostrClient: client,
          );
          addTearDown(listRepository.dispose);
          final cubit = NotifyBellCubit(
            repository: listRepository,
            viewerPubkey: viewer,
            creatorPubkey: creator,
          );
          addTearDown(cubit.close);
          await cubit.load();
          await pumpEventQueue();
          expect(cubit.state.isSubscribed, isTrue);
          when(
            () => client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
            ),
          ).thenAnswer((_) async {
            await relaysAnswer.future;
            return CurrentVersionFound(list);
          });

          final turnedOff = cubit.toggle();
          final turnedOnAgain = cubit.toggle();
          final unfollowed = listRepository.unsubscribe(
            ownerPubkey: viewer,
            creatorPubkey: creator,
            retryLater: true,
          );
          relaysAnswer.complete();
          await Future.wait([turnedOff, turnedOnAgain, unfollowed]);

          expect(
            list.tags,
            equals([
              ['d', 'notify'],
            ]),
          );
        });
      });

      blocTest<NotifyBellCubit, NotifyBellState>(
        'logs why a save failed after the profile was left',
        build: build,
        seed: () => const NotifyBellState(status: NotifyBellStatus.ready),
        setUp: () {
          publish = Completer<PeopleListPublishResult>();
          when(
            () => repository.subscribe(
              ownerPubkey: _viewer,
              creatorPubkey: _creator,
            ),
          ).thenAnswer((_) => publish.future);
        },
        act: (cubit) async {
          final toggle = cubit.toggle();
          await cubit.close();
          publish.completeError(StateError('no signer'));
          await toggle;
        },
        errors: () => [isA<Reportable<Object>>()],
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'unsubscribes when already subscribed',
        build: build,
        setUp: () {
          when(
            () => repository.unsubscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          ).thenAnswer(
            (_) async => const PeopleListPublishResult.submitted(eventId: 'e1'),
          );
        },
        act: (cubit) async {
          await cubit.load();
          subscriptions.add({_creator});
          await pumpEventQueue();
          await cubit.toggle();
        },
        verify: (_) {
          verify(
            () => repository.unsubscribe(
              ownerPubkey: _viewer,
              creatorPubkey: _creator,
            ),
          ).called(1);
        },
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'does nothing before the list has loaded',
        build: build,
        act: (cubit) => cubit.toggle(),
        expect: () => const <NotifyBellState>[],
        verify: (_) {
          verifyNever(
            () => repository.subscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          );
        },
      );

      blocTest<NotifyBellCubit, NotifyBellState>(
        'reverts and reports when the repository throws',
        build: build,
        setUp: () {
          when(
            () => repository.subscribe(
              ownerPubkey: any(named: 'ownerPubkey'),
              creatorPubkey: any(named: 'creatorPubkey'),
            ),
          ).thenThrow(StateError('no signer'));
        },
        act: (cubit) async {
          await cubit.load();
          subscriptions.add(const <String>{});
          await pumpEventQueue();
          await cubit.toggle();
        },
        expect: () => const [
          NotifyBellState(status: NotifyBellStatus.ready),
          savingOn,
          NotifyBellState(status: NotifyBellStatus.failure),
        ],
        errors: () => [
          isA<Reportable<Object>>().having(
            (r) => r.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        ],
      );
    });
  });
}
