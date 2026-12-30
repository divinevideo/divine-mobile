// ABOUTME: Tests for PendingProfileSaveBannerCubit (#8389): the banner shows
// ABOUTME: only for a profile save that failed, and Retry re-queues it.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:db_client/db_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/widgets/profile/pending_profile_save_banner_cubit.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  final pubkey = testPubkeyFromSeed(1);

  const silentRelays = UnansweredProfileRelays(['wss://silent.example']);

  PendingProfileSaveEntry entry(
    PendingProfileSaveStatus status, {
    UnansweredProfileRelays? unansweredRelays,
  }) => PendingProfileSaveEntry(
    userPubkey: pubkey,
    payloadJson: PendingProfileSave(
      pubkey: pubkey,
      displayName: 'After',
      unansweredRelays: unansweredRelays,
    ).encode(),
    claimConfirmed: true,
    status: status,
    queuedAt: DateTime.utc(2026, 12, 19),
  );

  group(PendingProfileSaveBannerCubit, () {
    late _MockProfileRepository repository;
    late StreamController<PendingProfileSaveEntry?> slot;

    setUp(() {
      repository = _MockProfileRepository();
      slot = StreamController<PendingProfileSaveEntry?>.broadcast();
      when(
        () => repository.watchPendingSave(pubkey),
      ).thenAnswer((_) => slot.stream);
    });

    tearDown(() => slot.close());

    PendingProfileSaveBannerCubit build() => PendingProfileSaveBannerCubit(
      profileRepository: repository,
      pubkey: pubkey,
    );

    test('starts hidden', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state.status, PendingProfileSaveBannerStatus.hidden);
    });

    group('slot changes', () {
      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        'shows a failed save, and hides it once the slot moves on',
        build: build,
        act: (_) async {
          slot.add(entry(PendingProfileSaveStatus.failed));
          await pumpEventQueue();
          slot.add(null);
        },
        expect: () => const [
          PendingProfileSaveBannerState(
            status: PendingProfileSaveBannerStatus.failed,
          ),
          PendingProfileSaveBannerState(),
        ],
      );

      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        'names the relays that held the failed save back',
        build: build,
        act: (_) => slot.add(
          entry(
            PendingProfileSaveStatus.failed,
            unansweredRelays: silentRelays,
          ),
        ),
        expect: () => const [
          PendingProfileSaveBannerState(
            status: PendingProfileSaveBannerStatus.failed,
            unansweredRelays: silentRelays,
          ),
        ],
      );

      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        'still shows a failed save it cannot decode',
        build: build,
        act: (_) => slot.add(
          PendingProfileSaveEntry(
            userPubkey: pubkey,
            payloadJson: '{}',
            claimConfirmed: true,
            status: PendingProfileSaveStatus.failed,
            queuedAt: DateTime.utc(2026, 12, 19),
          ),
        ),
        expect: () => const [
          PendingProfileSaveBannerState(
            status: PendingProfileSaveBannerStatus.failed,
          ),
        ],
        errors: () => [isA<TypeError>()],
      );

      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        'reports a failing slot watch instead of letting the error escape',
        build: build,
        act: (_) => slot.addError(StateError('database closed')),
        expect: () => const <PendingProfileSaveBannerState>[],
        errors: () => [isA<StateError>()],
      );

      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        'stays hidden for a save that is still queued',
        build: build,
        act: (_) {
          slot
            ..add(entry(PendingProfileSaveStatus.pending))
            ..add(entry(PendingProfileSaveStatus.syncing));
        },
        expect: () => const <PendingProfileSaveBannerState>[],
      );
    });

    group('retry', () {
      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        're-queues the failed save, then hides once it is queued again',
        build: build,
        setUp: () {
          when(() => repository.retryFailedPendingSave(pubkey)).thenAnswer((
            _,
          ) async {
            slot.add(entry(PendingProfileSaveStatus.pending));
            return true;
          });
        },
        seed: () => const PendingProfileSaveBannerState(
          status: PendingProfileSaveBannerStatus.failed,
        ),
        act: (cubit) => cubit.retry(),
        expect: () => const [
          PendingProfileSaveBannerState(
            status: PendingProfileSaveBannerStatus.retrying,
          ),
          PendingProfileSaveBannerState(),
        ],
        verify: (_) {
          verify(() => repository.retryFailedPendingSave(pubkey)).called(1);
        },
      );

      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        'keeps showing Retrying when the slot still reads failed mid-retry',
        build: build,
        setUp: () {
          when(() => repository.retryFailedPendingSave(pubkey)).thenAnswer((
            _,
          ) async {
            slot.add(entry(PendingProfileSaveStatus.failed));
            await pumpEventQueue();
            slot.add(entry(PendingProfileSaveStatus.pending));
            return true;
          });
        },
        seed: () => const PendingProfileSaveBannerState(
          status: PendingProfileSaveBannerStatus.failed,
        ),
        act: (cubit) => cubit.retry(),
        expect: () => const [
          PendingProfileSaveBannerState(
            status: PendingProfileSaveBannerStatus.retrying,
          ),
          PendingProfileSaveBannerState(),
        ],
      );

      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        'shows the current slot when there was nothing left to re-queue',
        build: build,
        setUp: () {
          when(
            () => repository.retryFailedPendingSave(pubkey),
          ).thenAnswer((_) async => false);
          when(
            () => repository.getPendingSave(pubkey),
          ).thenAnswer((_) async => null);
        },
        seed: () => const PendingProfileSaveBannerState(
          status: PendingProfileSaveBannerStatus.failed,
        ),
        act: (cubit) => cubit.retry(),
        expect: () => const [
          PendingProfileSaveBannerState(
            status: PendingProfileSaveBannerStatus.retrying,
          ),
          PendingProfileSaveBannerState(),
        ],
      );

      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        'returns to failed and reports the error when re-queueing throws',
        build: build,
        setUp: () {
          when(
            () => repository.retryFailedPendingSave(pubkey),
          ).thenThrow(StateError('database closed'));
        },
        seed: () => const PendingProfileSaveBannerState(
          status: PendingProfileSaveBannerStatus.failed,
          unansweredRelays: silentRelays,
        ),
        act: (cubit) => cubit.retry(),
        expect: () => const [
          PendingProfileSaveBannerState(
            status: PendingProfileSaveBannerStatus.retrying,
            unansweredRelays: silentRelays,
          ),
          PendingProfileSaveBannerState(
            status: PendingProfileSaveBannerStatus.failed,
            unansweredRelays: silentRelays,
          ),
        ],
        errors: () => [isA<StateError>()],
      );

      blocTest<PendingProfileSaveBannerCubit, PendingProfileSaveBannerState>(
        'does nothing unless a save has failed',
        build: build,
        act: (cubit) => cubit.retry(),
        expect: () => const <PendingProfileSaveBannerState>[],
        verify: (_) {
          verifyNever(() => repository.retryFailedPendingSave(any()));
        },
      );
    });
  });
}
