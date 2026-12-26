// ABOUTME: Events for the ProfileVideoSearchBloc
// ABOUTME: Loading the profile's videos, typing a query, visibility changes

part of 'profile_video_search_bloc.dart';

/// Base class for all profile video search events.
sealed class ProfileVideoSearchEvent {
  const ProfileVideoSearchEvent();
}

/// Loads the profile's videos, on opening the search and on a retry.
final class ProfileVideoSearchStarted extends ProfileVideoSearchEvent {
  const ProfileVideoSearchStarted();
}

/// The text in the search field changed.
final class ProfileVideoSearchQueryChanged extends ProfileVideoSearchEvent {
  const ProfileVideoSearchQueryChanged(this.query);

  /// The text as typed.
  final String query;
}

/// A block, an unblock or a deletion may have changed which videos may show.
final class ProfileVideoSearchVisibilityChanged
    extends ProfileVideoSearchEvent {
  const ProfileVideoSearchVisibilityChanged();
}
