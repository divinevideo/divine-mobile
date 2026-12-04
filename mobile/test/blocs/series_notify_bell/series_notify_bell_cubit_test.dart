// ABOUTME: Covers the series bell cubit: it reads the series from the notify
// ABOUTME: list, flips optimistically, and reverts when the publish fails.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/notify_bell/notify_bell_cubit.dart';
import 'package:openvine/blocs/series_notify_bell/series_notify_bell_cubit.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockNotifySubscriptionsRepository extends Mock
    implements NotifySubscriptionsRepository {}

final String _viewer = testPubkeyFromSeed(1);
final String _creator = testPubkeyFromSeed(2);
final String _series = '30005:$_creator:road-trip';
final String _otherSeries = '30005:$_creator:cooking';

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
    });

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
          cubit.load();
          subscriptions.add({_otherSeries, _series});
        },
        expect: () => const [subscribed],
      );

      blocTest<SeriesNotifyBellCubit, NotifyBellState>(
        'is not subscribed when the list holds only other series',
        build: build,
        act: (cubit) async {
          cubit.load();
          subscriptions.add({_otherSeries});
        },
        expect: () => const [unsubscribed],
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
        'subscribes to the series and stays on',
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
        expect: () => const [subscribed],
        verify: (_) {
          verify(
            () => repository.subscribeToSeries(
              ownerPubkey: _viewer,
              seriesCoordinate: _series,
            ),
          ).called(1);
        },
      );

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
        expect: () => const [unsubscribed],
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
          subscribed,
          NotifyBellState(status: NotifyBellStatus.failure),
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
          subscribed,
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
    });
  });
}
