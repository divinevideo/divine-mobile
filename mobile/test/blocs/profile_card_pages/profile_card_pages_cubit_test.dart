// ABOUTME: Tests the page turns inside the profile card's sheet.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/profile_card_pages/profile_card_pages_cubit.dart';

import '../../helpers/test_pubkeys.dart';

void main() {
  group(ProfileCardPagesCubit, () {
    const menu = ProfileCardPagesState(
      page: ProfileCardPage.menu,
      isFollowing: true,
      forYouCreator: syntheticTestPubkey,
    );
    const confirmation = ProfileCardPagesState(
      page: ProfileCardPage.confirmation,
      isFollowing: true,
      forYouCreator: syntheticTestPubkey,
    );
    const card = ProfileCardPagesState(
      isFollowing: true,
      forYouCreator: syntheticTestPubkey,
    );

    group('menuOpened', () {
      blocTest<ProfileCardPagesCubit, ProfileCardPagesState>(
        'keeps a block the menu opened with through the confirmation',
        build: ProfileCardPagesCubit.new,
        act: (pages) => pages
          ..menuOpened(isFollowing: false, isBlocked: true)
          ..confirmationOpened(),
        expect: () => const [
          ProfileCardPagesState(page: ProfileCardPage.menu, isBlocked: true),
          ProfileCardPagesState(
            page: ProfileCardPage.confirmation,
            isBlocked: true,
          ),
        ],
      );
    });

    group('confirmationOpened', () {
      test('does nothing on the card, which has not read the block', () {
        final pages = ProfileCardPagesCubit()..confirmationOpened();
        addTearDown(pages.close);

        expect(pages.state, const ProfileCardPagesState());
      });
    });

    group('wentBack', () {
      blocTest<ProfileCardPagesCubit, ProfileCardPagesState>(
        'goes back one page at a time, keeping what the menu opened with',
        build: ProfileCardPagesCubit.new,
        act: (pages) => pages
          ..menuOpened(
            isFollowing: true,
            isBlocked: false,
            forYouCreator: syntheticTestPubkey,
          )
          ..confirmationOpened()
          ..wentBack()
          ..wentBack(),
        expect: () => const [menu, confirmation, menu, card],
      );

      test('stays on the card when there is nothing to go back to', () {
        final pages = ProfileCardPagesCubit()..wentBack();
        addTearDown(pages.close);

        expect(pages.state, const ProfileCardPagesState());
      });
    });

    group('cardShown', () {
      blocTest<ProfileCardPagesCubit, ProfileCardPagesState>(
        'returns from the confirmation straight to the card',
        build: ProfileCardPagesCubit.new,
        act: (pages) => pages
          ..menuOpened(
            isFollowing: true,
            isBlocked: false,
            forYouCreator: syntheticTestPubkey,
          )
          ..confirmationOpened()
          ..cardShown(),
        expect: () => const [menu, confirmation, card],
      );
    });
  });
}
