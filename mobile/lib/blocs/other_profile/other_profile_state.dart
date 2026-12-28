// ABOUTME: States for OtherProfileBloc - viewing another user's profile
// ABOUTME: Supports cache+fresh pattern with optional profile in loading/error states

part of 'other_profile_bloc.dart';

/// Error types for profile fetching operations.
enum OtherProfileErrorType {
  /// Profile does not exist on relay or in cache.
  notFound,

  /// Network or relay error occurred.
  networkError,
}

/// Base class for all other profile states.
sealed class OtherProfileState extends Equatable {
  const OtherProfileState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any profile loading has started.
final class OtherProfileInitial extends OtherProfileState {
  const OtherProfileInitial();
}

/// Loading state - may contain cached profile while fetching fresh.
final class OtherProfileLoading extends OtherProfileState {
  const OtherProfileLoading({
    this.profile,
    this.verifiedClaims = const [],
    this.isConfirmed = false,
  });

  /// Cached profile to display while loading fresh data.
  /// Null if no cached profile exists.
  final UserProfile? profile;

  /// Claims carried over from the previous state so chips do not vanish
  /// during a refresh (#3936).
  final List<IdentityClaim> verifiedClaims;

  /// Whether this profile holds Divine Confirmation and verified links.
  final bool isConfirmed;

  @override
  List<Object?> get props => [profile, verifiedClaims, isConfirmed];
}

/// Successfully loaded profile state.
final class OtherProfileLoaded extends OtherProfileState {
  const OtherProfileLoaded({
    required this.profile,
    required this.isFresh,
    this.verifiedClaims = const [],
    this.isConfirmed = false,
  });

  /// The loaded user profile.
  final UserProfile profile;

  /// Whether this profile was freshly fetched from relay (true)
  /// or loaded from cache (false).
  final bool isFresh;

  /// Verifier-confirmed NIP-39 identity claims for this profile. Carried over
  /// from the previous state while [VerifiedClaimsRequested] revalidates; kept
  /// at last-known-good when the verifier fails, rate-limits or can't check the
  /// platform, and cleared only by a confirmed negative resolve or the claim's
  /// removal.
  final List<IdentityClaim> verifiedClaims;

  /// Whether this profile holds Divine Confirmation (standalone or Supporter)
  /// backed by at least one verified external link.
  final bool isConfirmed;

  /// Returns a copy of this state with the given fields replaced.
  OtherProfileLoaded copyWith({
    UserProfile? profile,
    List<IdentityClaim>? verifiedClaims,
    bool? isConfirmed,
  }) => OtherProfileLoaded(
    profile: profile ?? this.profile,
    isFresh: isFresh,
    verifiedClaims: verifiedClaims ?? this.verifiedClaims,
    isConfirmed: isConfirmed ?? this.isConfirmed,
  );

  @override
  // UserProfile equality uses only pubkey/eventId. Optional support metadata
  // can arrive later for that same event and must still rebuild the profile.
  List<Object?> get props => [
    profile,
    isFresh,
    verifiedClaims,
    isConfirmed,
    profile.rawData[divineMonetizationLinksKey],
    profile.rawTags,
  ];
}

/// Error state - may still contain cached profile to display.
final class OtherProfileError extends OtherProfileState {
  const OtherProfileError({required this.errorType, this.profile});

  /// The type of error that occurred.
  final OtherProfileErrorType errorType;

  /// Cached profile to display despite the error.
  /// Null if no cached profile exists.
  final UserProfile? profile;

  @override
  List<Object?> get props => [errorType, profile];
}
