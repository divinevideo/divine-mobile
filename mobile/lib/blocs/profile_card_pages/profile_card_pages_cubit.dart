// ABOUTME: Cubit for the pages inside the profile card's sheet: the card, its
// ABOUTME: More menu, and the block or unblock confirmation.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'profile_card_pages_state.dart';

/// Turns the profile card's sheet between its pages.
class ProfileCardPagesCubit extends Cubit<ProfileCardPagesState> {
  /// Starts on the card.
  ProfileCardPagesCubit() : super(const ProfileCardPagesState());

  /// Opens the More menu.
  ///
  /// [isFollowing], [isBlocked] and [forYouCreator] hold for as long as the menu
  /// is open, so a row does not change under the viewer's finger.
  void menuOpened({
    required bool isFollowing,
    required bool isBlocked,
    String? forYouCreator,
  }) => emit(
    ProfileCardPagesState(
      page: ProfileCardPage.menu,
      isFollowing: isFollowing,
      isBlocked: isBlocked,
      forYouCreator: forYouCreator,
    ),
  );

  /// Asks to confirm blocking the person, or unblocking them if blocked.
  ///
  /// Only from the menu: what it asks depends on
  /// [ProfileCardPagesState.isBlocked], which only the menu sets.
  void confirmationOpened() {
    if (state.page != ProfileCardPage.menu) return;
    emit(state.copyWith(page: ProfileCardPage.confirmation));
  }

  /// Goes back one page. On the card there is nowhere to go.
  void wentBack() => emit(
    state.copyWith(
      page: switch (state.page) {
        ProfileCardPage.confirmation => ProfileCardPage.menu,
        ProfileCardPage.menu || ProfileCardPage.card => ProfileCardPage.card,
      },
    ),
  );

  /// Returns to the card, whichever page is showing.
  void cardShown() => emit(state.copyWith(page: ProfileCardPage.card));
}
