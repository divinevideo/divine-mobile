// ABOUTME: Unit tests for ProfileActionType.pending() logic
// ABOUTME: Verifies correct action list for all flag combinations

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/profile/profile_actions_sheet/profile_action_type.dart';

void main() {
  group(ProfileActionType, () {
    group('pending', () {
      test('asks to confirm the email right after a restriction', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: true,
          isAnonymous: false,
          isEmailUnconfirmed: true,
          hasAnyProfileInfo: false,
          canBecomeSupporter: true,
        );

        expect(
          actions,
          equals([
            ProfileActionType.accountRestricted,
            ProfileActionType.confirmEmail,
            ProfileActionType.completeProfile,
            ProfileActionType.becomeSupporter,
          ]),
        );
      });

      test('asks an account with no email to add one', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: false,
          isAnonymous: false,
          hasAnyProfileInfo: true,
          canBecomeSupporter: false,
          isEmailMissing: true,
        );

        expect(actions, equals([ProfileActionType.addEmail]));
      });

      test('never asks another profile to confirm its email', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: false,
          isAccountEnforced: false,
          isAnonymous: false,
          isEmailUnconfirmed: true,
          hasAnyProfileInfo: true,
          canBecomeSupporter: false,
        );

        expect(actions, isEmpty);
      });

      test('replaces secureAccount after a registered-key conflict', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: false,
          isAnonymous: true,
          hasAnyProfileInfo: true,
          hasRegisteredKeyConflict: true,
          canBecomeSupporter: false,
        );

        expect(actions, [ProfileActionType.recoverAccount]);
      });

      test('keeps restriction first and supporter last during recovery', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: true,
          isAnonymous: true,
          hasAnyProfileInfo: false,
          hasRegisteredKeyConflict: true,
          canBecomeSupporter: true,
        );

        expect(actions, [
          ProfileActionType.accountRestricted,
          ProfileActionType.recoverAccount,
          ProfileActionType.completeProfile,
          ProfileActionType.becomeSupporter,
        ]);
      });

      test('returns both actions when anonymous without profile info', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: false,
          isAnonymous: true,
          hasAnyProfileInfo: false,
          canBecomeSupporter: false,
        );

        expect(actions, hasLength(2));
        expect(actions[0], equals(ProfileActionType.secureAccount));
        expect(actions[1], equals(ProfileActionType.completeProfile));
      });

      test('returns only secureAccount when anonymous with profile info', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: false,
          isAnonymous: true,
          hasAnyProfileInfo: true,
          canBecomeSupporter: false,
        );

        expect(actions, equals([ProfileActionType.secureAccount]));
      });

      test(
        'returns only completeProfile when not anonymous without profile info',
        () {
          final actions = ProfileActionType.pending(
            isOwnProfile: true,
            isAccountEnforced: false,
            isAnonymous: false,
            hasAnyProfileInfo: false,
            canBecomeSupporter: false,
          );

          expect(actions, equals([ProfileActionType.completeProfile]));
        },
      );

      test('returns empty when not anonymous and has profile info', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: false,
          isAnonymous: false,
          hasAnyProfileInfo: true,
          canBecomeSupporter: false,
        );

        expect(actions, isEmpty);
      });

      test('returns empty for other profiles', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: false,
          isAccountEnforced: true,
          isAnonymous: true,
          hasAnyProfileInfo: false,
          canBecomeSupporter: false,
        );

        expect(actions, isEmpty);
      });

      test('a confirmed restriction is ordered before setup actions', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: true,
          isAnonymous: true,
          hasAnyProfileInfo: false,
          canBecomeSupporter: false,
        );

        expect(
          actions,
          equals([
            ProfileActionType.accountRestricted,
            ProfileActionType.secureAccount,
            ProfileActionType.completeProfile,
          ]),
        );
      });

      test('orders the supporter invitation after every other action', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: true,
          isAnonymous: true,
          hasAnyProfileInfo: false,
          canBecomeSupporter: true,
        );

        expect(
          actions,
          equals([
            ProfileActionType.accountRestricted,
            ProfileActionType.secureAccount,
            ProfileActionType.completeProfile,
            ProfileActionType.becomeSupporter,
          ]),
        );
      });

      test('returns only becomeSupporter for a complete, secured account', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: true,
          isAccountEnforced: false,
          isAnonymous: false,
          hasAnyProfileInfo: true,
          canBecomeSupporter: true,
        );

        expect(actions, equals([ProfileActionType.becomeSupporter]));
      });

      test('never invites to become a supporter on another profile', () {
        final actions = ProfileActionType.pending(
          isOwnProfile: false,
          isAccountEnforced: false,
          isAnonymous: false,
          hasAnyProfileInfo: true,
          canBecomeSupporter: true,
        );

        expect(actions, isEmpty);
      });
    });
  });
}
