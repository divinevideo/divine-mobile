import 'package:badge_repository/badge_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/badges/profile_badge_award_cubit.dart';

import '../../helpers/badge_fixtures.dart';
import '../../helpers/test_pubkeys.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

final String _issuer = badgeTestPubkey(1);
final String _recipient = testPubkeyFromSeed(7);
final String _heldCoordinate = '30009:$_issuer:scene-stealer';
final String _openCoordinate = '30009:$_issuer:night-owl';

void main() {
  group(ProfileBadgeAwardCubit, () {
    late _MockBadgeRepository repository;

    setUpAll(() {
      registerFallbackValue(const BadgeCoordinate(pubkey: '', identifier: ''));
    });

    setUp(() {
      repository = _MockBadgeRepository();
    });

    ProfileBadgeAwardCubit buildCubit() => ProfileBadgeAwardCubit(
      repository: repository,
      recipientPubkey: _recipient,
    );

    final loadedState = ProfileBadgeAwardState(
      status: ProfileBadgeAwardStatus.loaded,
      badges: [
        _created('scene-stealer', recipients: {_recipient}),
        _created('night-owl'),
      ],
      awardedCoordinates: {_heldCoordinate},
    );

    group('load', () {
      setUp(() {
        when(
          () => repository.loadCoordinatesAwardedTo(_recipient),
        ).thenAnswer((_) async => const {});
      });

      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'marks a badge held when only the recipient-scoped read has its award',
        setUp: () {
          // The created-badge rollup missed this award: it fell outside the
          // capped window of every award the viewer published.
          when(() => repository.loadCreatedBadges()).thenAnswer(
            (_) async => [_created('scene-stealer'), _created('night-owl')],
          );
          when(
            () => repository.loadCoordinatesAwardedTo(_recipient),
          ).thenAnswer((_) async => {_heldCoordinate});
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        skip: 1,
        expect: () => [
          isA<ProfileBadgeAwardState>()
              .having(
                (state) => state.awardedCoordinates,
                'awardedCoordinates',
                {_heldCoordinate},
              )
              .having(
                (state) => {
                  for (final badge in state.badges)
                    badge.coordinate: badge.recipientPubkeys,
                },
                'recipients by badge',
                {
                  _heldCoordinate: {_recipient},
                  _openCoordinate: <String>{},
                },
              ),
        ],
      );

      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'leaves a badge awardable when only the unverified rollup lists them',
        setUp: () {
          when(() => repository.loadCreatedBadges()).thenAnswer(
            (_) async => [
              _created('night-owl', recipients: {_recipient}),
            ],
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        skip: 1,
        expect: () => [
          isA<ProfileBadgeAwardState>()
              .having(
                (state) => state.status,
                'status',
                ProfileBadgeAwardStatus.loaded,
              )
              .having(
                (state) => state.awardedCoordinates,
                'awardedCoordinates',
                isEmpty,
              ),
        ],
      );

      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'emits failure when the recipient-scoped read fails',
        setUp: () {
          when(
            () => repository.loadCreatedBadges(),
          ).thenAnswer((_) async => [_created('night-owl')]);
          when(
            () => repository.loadCoordinatesAwardedTo(_recipient),
          ).thenThrow(StateError('no current pubkey'));
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => const [
          ProfileBadgeAwardState(status: ProfileBadgeAwardStatus.loading),
          ProfileBadgeAwardState(status: ProfileBadgeAwardStatus.failure),
        ],
        errors: () => [isA<StateError>()],
      );

      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'emits the viewer badges and marks the ones the recipient holds',
        setUp: () {
          when(() => repository.loadCreatedBadges()).thenAnswer(
            (_) async => [
              _created('scene-stealer', recipients: {_recipient}),
              _created('night-owl', recipients: {testPubkeyFromSeed(8)}),
            ],
          );
          when(
            () => repository.loadCoordinatesAwardedTo(_recipient),
          ).thenAnswer((_) async => {_heldCoordinate});
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const ProfileBadgeAwardState(status: ProfileBadgeAwardStatus.loading),
          isA<ProfileBadgeAwardState>()
              .having(
                (state) => state.status,
                'status',
                ProfileBadgeAwardStatus.loaded,
              )
              .having(
                (state) => state.badges.map((badge) => badge.coordinate),
                'badges',
                [_heldCoordinate, _openCoordinate],
              )
              .having(
                (state) => state.awardedCoordinates,
                'awardedCoordinates',
                {_heldCoordinate},
              ),
        ],
      );

      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'emits failure when the badges cannot be loaded',
        setUp: () {
          when(() => repository.loadCreatedBadges())
              .thenThrow(StateError('no current pubkey'));
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => const [
          ProfileBadgeAwardState(status: ProfileBadgeAwardStatus.loading),
          ProfileBadgeAwardState(status: ProfileBadgeAwardStatus.failure),
        ],
        errors: () => [isA<StateError>()],
      );
    });

    group('award', () {
      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'publishes the badge for the recipient and marks it awarded',
        setUp: () {
          when(
            () => repository.awardBadge(
              coordinate: any(named: 'coordinate'),
              recipientPubkeys: any(named: 'recipientPubkeys'),
            ),
          ).thenAnswer((_) async => _award(_openCoordinate));
        },
        build: buildCubit,
        seed: () => loadedState,
        act: (cubit) => cubit.award(_openCoordinate),
        expect: () => [
          loadedState.copyWith(
            actionStatus: ProfileBadgeAwardActionStatus.awarding,
            actionCoordinate: _openCoordinate,
          ),
          isA<ProfileBadgeAwardState>()
              .having(
                (state) => state.actionStatus,
                'actionStatus',
                ProfileBadgeAwardActionStatus.completed,
              )
              .having(
                (state) => state.actionCoordinate,
                'actionCoordinate',
                _openCoordinate,
              )
              .having(
                (state) => state.awardedCoordinates,
                'awardedCoordinates',
                {_heldCoordinate, _openCoordinate},
              )
              .having(
                (state) => {
                  for (final badge in state.badges)
                    badge.coordinate: badge.recipientPubkeys,
                },
                'recipients by badge',
                {
                  _heldCoordinate: {_recipient},
                  _openCoordinate: {_recipient},
                },
              ),
        ],
        verify: (_) {
          verify(
            () => repository.awardBadge(
              coordinate: BadgeCoordinate(
                pubkey: _issuer,
                identifier: 'night-owl',
              ),
              recipientPubkeys: [_recipient],
            ),
          ).called(1);
        },
      );

      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'emits failure and keeps the badge awardable when publishing fails',
        setUp: () {
          when(
            () => repository.awardBadge(
              coordinate: any(named: 'coordinate'),
              recipientPubkeys: any(named: 'recipientPubkeys'),
            ),
          ).thenThrow(Exception('no relay accepted'));
        },
        build: buildCubit,
        seed: () => loadedState,
        act: (cubit) => cubit.award(_openCoordinate),
        skip: 1,
        expect: () => [
          loadedState.copyWith(
            actionStatus: ProfileBadgeAwardActionStatus.failure,
            actionCoordinate: _openCoordinate,
          ),
        ],
        errors: () => [isA<Exception>()],
      );

      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'does not award a badge the recipient already holds',
        build: buildCubit,
        seed: () => loadedState,
        act: (cubit) => cubit.award(_heldCoordinate),
        expect: () => const <ProfileBadgeAwardState>[],
        verify: (_) {
          verifyNever(
            () => repository.awardBadge(
              coordinate: any(named: 'coordinate'),
              recipientPubkeys: any(named: 'recipientPubkeys'),
            ),
          );
        },
      );

      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'does not start a second award while one is publishing',
        build: buildCubit,
        seed: () => loadedState.copyWith(
          actionStatus: ProfileBadgeAwardActionStatus.awarding,
          actionCoordinate: _heldCoordinate,
        ),
        act: (cubit) => cubit.award(_openCoordinate),
        expect: () => const <ProfileBadgeAwardState>[],
        verify: (_) {
          verifyNever(
            () => repository.awardBadge(
              coordinate: any(named: 'coordinate'),
              recipientPubkeys: any(named: 'recipientPubkeys'),
            ),
          );
        },
      );

      blocTest<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
        'ignores a coordinate that is not a badge address',
        build: buildCubit,
        seed: () => loadedState,
        act: (cubit) => cubit.award('not-a-coordinate'),
        expect: () => const <ProfileBadgeAwardState>[],
        verify: (_) {
          verifyNever(
            () => repository.awardBadge(
              coordinate: any(named: 'coordinate'),
              recipientPubkeys: any(named: 'recipientPubkeys'),
            ),
          );
        },
      );
    });
  });
}

CreatedBadgeViewData _created(
  String dTag, {
  Set<String> recipients = const {},
}) {
  return CreatedBadgeViewData(
    definition: Nip58BadgeDefinition(
      event: badgeTestEvent(
        id: badgeTestEventId(dTag.length),
        pubkey: _issuer,
        kind: EventKind.badgeDefinition,
      ),
      coordinate: '30009:$_issuer:$dTag',
      dTag: dTag,
      name: dTag,
    ),
    awardCount: recipients.length,
    recipientPubkeys: recipients,
  );
}

Nip58BadgeAward _award(String coordinate) {
  return Nip58BadgeAward(
    event: badgeTestEvent(
      id: badgeTestEventId(42),
      pubkey: _issuer,
      kind: EventKind.badgeAward,
      tags: [
        ['a', coordinate],
        ['p', _recipient],
      ],
    ),
    definitionCoordinate: coordinate,
    recipientPubkeys: [_recipient],
  );
}
