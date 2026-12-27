part of 'profile_card_pages_cubit.dart';

/// A page of the profile card's sheet.
enum ProfileCardPage {
  /// The person: name, counts, badges and the way into the full profile.
  card,

  /// What else the viewer can do about this person.
  menu,

  /// Asks before blocking or unblocking.
  confirmation,
}

/// Which page is showing, and what the menu was opened with.
class ProfileCardPagesState extends Equatable {
  /// Creates the state, on the card by default.
  const ProfileCardPagesState({
    this.page = ProfileCardPage.card,
    this.isFollowing = false,
    this.isBlocked = false,
    this.forYouCreator,
  });

  /// The page showing.
  final ProfileCardPage page;

  /// Whether the viewer followed the person when the menu opened.
  final bool isFollowing;

  /// Whether the viewer had blocked the person when the menu opened.
  final bool isBlocked;

  /// The creator that the menu's For You row is about, or null for no row.
  final String? forYouCreator;

  /// Copies the state onto another [page].
  ProfileCardPagesState copyWith({ProfileCardPage? page}) =>
      ProfileCardPagesState(
        page: page ?? this.page,
        isFollowing: isFollowing,
        isBlocked: isBlocked,
        forYouCreator: forYouCreator,
      );

  @override
  List<Object?> get props => [page, isFollowing, isBlocked, forYouCreator];
}
