// ABOUTME: Covers the series bell cubit: it reads the series from the notify
// ABOUTME: list, flips optimistically, and reverts when the publish fails.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/notify_bell/notify_bell_cubit.dart';
import 'package:openvine/blocs/series_notify_bell/series_notify_bell_cubit.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockNotifySubscriptionsRepository extends Mock
    implements NotifySubscriptionsRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

final String _viewer = testPubkeyFromSeed(1);
final String _creator = testPubkeyFromSeed(2);
final String _series = '30005:$_creator:road-trip';
final String _otherSeries = '30005:$_creator:cooking';
const _gap = RelaysUnanswered(['wss://silent.example']);

void main() {
  group(SeriesNotifyBellCubit, () {
    late _MockNotifySubscriptionsRepository repository;
    late StreamController<Set<String>> subscriptions;

    setUp(() {
      repository = _MockNotifySubscriptionsRepository();
      subscriptions = StreamController<Set<String>>.broadcast();
      when(
        () => repository.watchSeriesSubscriptions(ownerPubkey: _viewer),
      ).thenAnswer((_) => subscriptions.stream);
      when(
        () => repository.readSubscriptions(ownerPubkey: _viewer),
      ).thenAnswer((_) async => const {});
    });

    void stubSilentRelay() {
      when(() => repository.readSubscriptions(ownerPubkey: _viewer)).thenAnswer(
        (_) async => throw NotifySubscriptionsUnavailableException(
          _viewer,
          gap: _gap,
        ),
      );
    }

    tearDown(() async {
      await subscriptions.close();
    });

    SeriesNotifyBellCubit build() => SeriesNotifyBellCubit(
      repository: repository,
      viewerPubkey: _viewer,
      seriesCoordinate: _series,
    );

    const subscribed = NotifyBellState(
      status: NotifyBellStatus.ready,
      isSubscribed: true,
    );
    const unsubscribed = NotifyBellState(status: NotifyBellStatus.ready);
    const savingOn = NotifyBellState(
      status: NotifyBellStatus.saving,
      isSubscribed: true,
      saves: (running: 1, listed: false),
    );
    const savingOff = NotifyBellState(
      status: NotifyBellStatus.saving,
      saves: (running: 1, listed: true),
    );
    const unavailable = NotifyBellState(
      status: NotifyBellStatus.unavailable,
      relayGap: _gap,
    );
    const checking = NotifyBellState(status: NotifyBellStatus.checking);
    const confirmed = NotifyBellState(
      status: NotifyBellStatus.subscribed,
      isSubscribed: true,
    );

    group('load', () {
      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'is not interactive until the notify list is read',
        build: build,
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(cubit.state.isInteractive, isFalse);
          verify(
            () => repository.watchSeriesSubscriptions(ownerPubkey: _viewer),
          ).called(1);
        },
      );

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'is subscribed when the list holds this series',
        build: build,
        act: (cubit) async {
          await cubit.load();
          subscriptions.add({_otherSeries, _series});
        },
        expect: () => const [subscribed],
      );

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'is not subscribed when the list holds only other series',
        build: build,
        act: (cubit) async {
          await cubit.load();
          subscriptions.add({_otherSeries});
        },
        expect: () => const [unsubscribed],
      );
    });

    group('a list that cannot be read', () {
      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'can be tapped, and knows which relay is silent',
        build: build,
        setUp: stubSilentRelay,
        act: (cubit) => cubit.load(),
        expect: () => const [unavailable],
        verify: (cubit) => expect(cubit.state.isInteractive, isTrue),
      );

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'is read again by a tap, which only loads the bell',
        build: build,
        setUp: stubSilentRelay,
        act: (cubit) async {
          await cubit.load();
          when(
            () => repository.readSubscriptions(ownerPubkey: _viewer),
          ).thenAnswer((_) async {
            subscriptions.add({_series});
            return const {};
          });
          await cubit.toggle();
        },
        expect: () => const [unavailable, checking, subscribed],
        verify: (_) {
          verifyNever(
            () => repository.subscribeToSeries(
              ownerPubkey: any(named: 'ownerPubkey'),
              seriesCoordinate: any(named: 'seriesCoordinate'),
            ),
          );
        },
      );

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'stays tappable when the relay is still silent',
        build: build,
        setUp: stubSilentRelay,
        act: (cubit) async {
          await cubit.load();
          await cubit.toggle();
        },
        expect: () => const [unavailable, checking, unavailable],
      );
    });

    group('toggle', () {
      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'does nothing before the list is read',
        build: build,
        act: (cubit) => cubit.toggle(),
        expect: () => const <NotifyBellState>[],
        verify: (_) {
          verifyNever(
            () => repository.subscribeToSeries(
              ownerPubkey: any(named: 'ownerPubkey'),
              seriesCoordinate: any(named: 'seriesCoordinate'),
            ),
          );
        },
      );

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'subscribes to the series, stays on and confirms it',
        setUp: () {
          when(
            () => repository.subscribeToSeries(
              ownerPubkey: _viewer,
              seriesCoordinate: _series,
            ),
          ).thenAnswer(
            (_) async => const PeopleListPublishResult.submitted(eventId: 'e'),
          );
        },
        build: build,
        seed: () => unsubscribed,
        act: (cubit) => cubit.toggle(),
        expect: () => const [savingOn, confirmed],
        verify: (_) {
          verify(
            () => repository.subscribeToSeries(
              ownerPubkey: _viewer,
              seriesCoordinate: _series,
            ),
          ).called(1);
        },
      );

      test('confirms nothing before the publish goes through', () async {
        final publish = Completer<PeopleListPublishResult>();
        when(
          () => repository.subscribeToSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _series,
          ),
        ).thenAnswer((_) => publish.future);
        final cubit = build();
        await cubit.load();
        addTearDown(cubit.close);
        subscriptions.add(const {});
        await pumpEventQueue();

        final toggled = cubit.toggle();
        await pumpEventQueue();
        expect(cubit.state, savingOn);

        publish.complete(const PeopleListPublishResult.submitted(eventId: 'e'));
        await toggled;
        expect(cubit.state, confirmed);
      });

      test('does not confirm a bell turned off before its publish goes '
          'through', () async {
        final publish = Completer<PeopleListPublishResult>();
        when(
          () => repository.subscribeToSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _series,
          ),
        ).thenAnswer((_) => publish.future);
        when(
          () => repository.unsubscribeFromSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _series,
          ),
        ).thenAnswer((_) => publish.future);
        final cubit = build();
        await cubit.load();
        addTearDown(cubit.close);
        subscriptions.add(const {});
        await pumpEventQueue();
        final states = <NotifyBellState>[];
        final subscription = cubit.stream.listen(states.add);
        addTearDown(subscription.cancel);

        final taps = Future.wait([cubit.toggle(), cubit.toggle()]);
        publish.complete(const PeopleListPublishResult.submitted(eventId: 'e'));
        await taps;
        await pumpEventQueue();

        expect(states.last, unsubscribed);
        expect(
          states.map((state) => state.status),
          isNot(contains(NotifyBellStatus.subscribed)),
        );
        verifyInOrder([
          () => repository.subscribeToSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _series,
          ),
          () => repository.unsubscribeFromSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _series,
          ),
        ]);
      });

      test('goes back to a list that changed while the save was '
          'running', () async {
        when(
          () => repository.unsubscribeFromSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _series,
          ),
        ).thenAnswer((_) async {
          subscriptions.add(const {});
          await pumpEventQueue();
          return const PeopleListPublishResult.failed();
        });
        final cubit = build();
        await cubit.load();
        addTearDown(cubit.close);
        subscriptions.add({_series});
        await pumpEventQueue();
        expect(cubit.state, subscribed);

        await cubit.toggle();

        expect(
          cubit.state,
          const NotifyBellState(status: NotifyBellStatus.failure),
        );
      });

      test('saves a quick second tap even when the strip is left '
          'meanwhile', () async {
        final publish = Completer<PeopleListPublishResult>();
        const saved = PeopleListPublishResult.submitted(eventId: 'e');
        when(
          () => repository.subscribeToSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _series,
          ),
        ).thenAnswer((_) => publish.future);
        when(
          () => repository.unsubscribeFromSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _series,
          ),
        ).thenAnswer((_) => publish.future);
        final cubit = build();
        await cubit.load();
        subscriptions.add(const {});
        await pumpEventQueue();

        final taps = Future.wait([cubit.toggle(), cubit.toggle()]);
        await cubit.close();
        publish.complete(saved);
        await taps;

        verify(
          () => repository.unsubscribeFromSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _series,
          ),
        ).called(1);
      });

      // The repository re-reads the list before it publishes, and that read
      // reports the series as not subscribed yet.
      test('stays on and confirms while the repository re-reads the '
          'list', () async {
        registerFallbackValue(Event(_viewer, 1, const [], ''));
        final client = _MockNostrClient();
        when(
          () => client.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        ).thenAnswer((_) async => const CurrentVersionAbsent());
        when(() => client.publishEvent(any())).thenAnswer(
          (invocation) async => PublishSuccess(
            event: invocation.positionalArguments.first as Event,
          ),
        );
        final listRepository = NotifySubscriptionsRepositoryImpl(
          nostrClient: client,
        );
        addTearDown(listRepository.dispose);
        final cubit = SeriesNotifyBellCubit(
          repository: listRepository,
          viewerPubkey: _viewer,
          seriesCoordinate: _series,
        );
        addTearDown(cubit.close);
        await cubit.load();
        await pumpEventQueue();
        final states = <NotifyBellState>[];
        final subscription = cubit.stream.listen(states.add);
        addTearDown(subscription.cancel);

        await cubit.toggle();
        await pumpEventQueue();

        expect(states, const [savingOn, confirmed, subscribed]);
      });

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'unsubscribes when already subscribed',
        setUp: () {
          when(
            () => repository.unsubscribeFromSeries(
              ownerPubkey: _viewer,
              seriesCoordinate: _series,
            ),
          ).thenAnswer(
            (_) async => const PeopleListPublishResult.submitted(eventId: 'e'),
          );
        },
        build: build,
        seed: () => subscribed,
        act: (cubit) => cubit.toggle(),
        expect: () => const [savingOff, unsubscribed],
      );

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'reverts and reports a failure when the publish fails',
        setUp: () {
          when(
            () => repository.subscribeToSeries(
              ownerPubkey: _viewer,
              seriesCoordinate: _series,
            ),
          ).thenAnswer((_) async => const PeopleListPublishResult.failed());
        },
        build: build,
        seed: () => unsubscribed,
        act: (cubit) => cubit.toggle(),
        expect: () => const [
          savingOn,
          NotifyBellState(status: NotifyBellStatus.failure),
        ],
      );

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'reverts and names the relay that kept it from being saved',
        setUp: () {
          when(
            () => repository.subscribeToSeries(
              ownerPubkey: _viewer,
              seriesCoordinate: _series,
            ),
          ).thenAnswer(
            (_) async => PeopleListPublishResult.failed(
              error: NotifySubscriptionsUnavailableException(
                _viewer,
                gap: _gap,
              ),
            ),
          );
        },
        build: build,
        seed: () => unsubscribed,
        act: (cubit) => cubit.toggle(),
        expect: () => const [
          savingOn,
          NotifyBellState(status: NotifyBellStatus.failure, relayGap: _gap),
        ],
      );

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'reverts and reports an invariant break when the call throws',
        setUp: () {
          when(
            () => repository.subscribeToSeries(
              ownerPubkey: _viewer,
              seriesCoordinate: _series,
            ),
          ).thenThrow(StateError('malformed list'));
        },
        build: build,
        seed: () => unsubscribed,
        act: (cubit) => cubit.toggle(),
        expect: () => const [
          savingOn,
          NotifyBellState(status: NotifyBellStatus.failure),
        ],
        errors: () => [
          isA<Reportable<Object>>().having(
            (error) => error.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        ],
      );

      late Completer<PeopleListPublishResult> publish;
      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'logs why a save failed after the strip was left',
        setUp: () {
          publish = Completer<PeopleListPublishResult>();
          when(
            () => repository.subscribeToSeries(
              ownerPubkey: _viewer,
              seriesCoordinate: _series,
            ),
          ).thenAnswer((_) => publish.future);
        },
        build: build,
        seed: () => unsubscribed,
        act: (cubit) async {
          final toggle = cubit.toggle();
          await cubit.close();
          publish.completeError(StateError('malformed list'));
          await toggle;
        },
        errors: () => [isA<Reportable<Object>>()],
      );
    });
  });
}
