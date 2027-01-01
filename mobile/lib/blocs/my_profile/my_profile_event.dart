// ABOUTME: Events for MyProfileBloc - own profile loading and watching
// ABOUTME: Supports one-shot load (edit screen) and stream watch (profile screen)

part of 'my_profile_bloc.dart';

/// Base class for all my profile events.
sealed class MyProfileEvent extends Equatable {
  const MyProfileEvent();

  @override
  List<Object?> get props => [];
}

/// Event triggered to load the current user's profile for editing.
///
/// Used by the own-profile editors (Edit Profile and the NIP-05 settings) for
/// one-shot loading: the cached profile first, then what
/// [ProfileReader.readProfileForEditing] answers. That can be two profiles, an
/// early one and the final one, and the editors refresh the fields the user has
/// not touched from the second.
final class MyProfileLoadRequested extends MyProfileEvent {
  const MyProfileLoadRequested();
}

/// Event triggered to watch the current user's profile reactively.
///
/// Subscribes to [ProfileRepository.watchProfile] for auto-updates
/// whenever the local DB changes (e.g., after relay fetch or profile edit).
///
/// Used by the main profile screen for live profile updates.
/// Pair with [MyProfileFetchRequested] to trigger an initial relay fetch.
final class MyProfileSubscriptionRequested extends MyProfileEvent {
  const MyProfileSubscriptionRequested();
}

/// Event triggered to fetch the current user's profile from relays.
///
/// The result is written to the local DB by [ProfileRepository], which
/// triggers the watch stream from [MyProfileSubscriptionRequested].
///
/// A null or failing fetch leaves a displayed profile intact. With nothing
/// displayed it settles to [MyProfileError] instead of staying in
/// [MyProfileLoading].
final class MyProfileFetchRequested extends MyProfileEvent {
  const MyProfileFetchRequested();
}

/// Event triggered when the current user explicitly refreshes their profile.
///
/// Unlike [MyProfileFetchRequested], this emits a loading state first and
/// completes [completer] when the refresh attempt finishes so pull-to-
/// refresh controls can stop their indicator without reaching into the
/// repository layer.
final class MyProfileRefreshRequested extends MyProfileEvent {
  const MyProfileRefreshRequested({this.completer});

  /// Optional completion signal for UI refresh affordances.
  final Completer<void>? completer;
}

/// Event triggered to fetch verifier-confirmed NIP-39 identity claims for
/// the currently loaded profile.
///
/// Auto-dispatched after a successful profile load. Keeps the last-known-good
/// claims if the verifier is unreachable or returns an error.
final class VerifiedClaimsRequested extends MyProfileEvent {
  const VerifiedClaimsRequested();
}
