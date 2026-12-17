// ABOUTME: Tests the page turns inside the profile card's sheet.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/profile_card_pages/profile_card_pages_cubit.dart';

void main() {
  group(ProfileCardPagesCubit, () {
    const menu = ProfileCardPagesState(
      page: ProfileCardPage.menu,
      isFollowing: true,
    );
    const confirmation = ProfileCardPagesState(
      page: ProfileCardPage.confirmation,
      isFollowing: true,
    );
    const card = ProfileCardPagesState(isFollowing: true);

    blocTest<ProfileCardPagesCubit, ProfileCardPagesState>(
      'goes back one page at a time, keeping what the menu opened with',
      build: ProfileCardPagesCubit.new,
      act: (pages) => pages
        ..menuOpened(isFollowing: true, isBlocked: false)
        ..confirmationOpened()
        ..wentBack()
        ..wentBack(),
      expect: () => const [menu, confirmation, menu, card],
    );

    blocTest<ProfileCardPagesCubit, ProfileCardPagesState>(
      'returns from the confirmation straight to the card',
      build: ProfileCardPagesCubit.new,
      act: (pages) => pages
        ..menuOpened(isFollowing: true, isBlocked: false)
        ..confirmationOpened()
        ..cardShown(),
      expect: () => const [menu, confirmation, card],
    );

    test('stays on the card when there is nothing to go back to', () {
      final pages = ProfileCardPagesCubit()..wentBack();
      addTearDown(pages.close);

      expect(pages.state, const ProfileCardPagesState());
    });
  });
}
