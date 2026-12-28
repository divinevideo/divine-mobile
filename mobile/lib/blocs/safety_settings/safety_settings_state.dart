// ABOUTME: State for SafetySettingsCubit — toggle prefs + reactive blocklist
// ABOUTME: and labeler lists for the safety settings moderation hub.

import 'package:badge_repository/badge_repository.dart';
import 'package:equatable/equatable.dart';

/// Load lifecycle of the safety settings screen.
enum SafetySettingsStatus { loading, ready }

/// State for `SafetySettingsCubit`.
///
/// The cubit owns independent toggles ([isAgeVerified],
/// [isPeopleIFollowEnabled], [showDivineHostedOnly], [showVerifiedOnly],
/// [blurDmVideoPreviews]) plus two reactive lists
/// ([customLabelers], [blockedUsers]) that the cubit refreshes from streams
/// and after every mutation (label add/remove, block/unblock), and
/// [badgeRules], which it reads on load and after removing one. The previous
/// `_buildBlockedUsersSection` `ref.watch(blocklistVersionProvider)` rebuild
/// hook is replaced by a `stateStream` subscription on
/// `ContentBlocklistRepository` so the UI no longer needs to read the
/// repository imperatively in `build`.
class SafetySettingsState extends Equatable {
  const SafetySettingsState({
    this.status = SafetySettingsStatus.loading,
    this.isAgeVerified = false,
    this.isAdultContentLocked = false,
    this.isAgeVerificationManagedOnWeb = false,
    this.isAwaitingAccountStatus = false,
    this.isCheckingAccountStatus = false,
    this.isPeopleIFollowEnabled = false,
    this.showDivineHostedOnly = true,
    this.showVerifiedOnly = false,
    this.blurDmVideoPreviews = false,
    this.customLabelers = const <String>{},
    this.badgeRules = const <BadgeCoordinate>{},
    this.blockedUsers = const <String>{},
  });

  final SafetySettingsStatus status;
  final bool isAgeVerified;

  /// True when the account is a protected minor: the adult-content toggle is
  /// locked off and cannot be enabled (#175).
  final bool isAdultContentLocked;

  /// True on an Apple storefront once 18+ was confirmed on divine.video: that
  /// confirmation covers the in-app one, so the toggle shows it and cannot be
  /// changed here.
  final bool isAgeVerificationManagedOnWeb;

  /// True while it is not known whether the account is a protected minor: the
  /// adult-content toggle cannot be changed until it is.
  final bool isAwaitingAccountStatus;

  /// True while the viewer's Try again asks Keycast for the account's status.
  final bool isCheckingAccountStatus;
  final bool isPeopleIFollowEnabled;
  final bool showDivineHostedOnly;

  /// Whether to hide videos the backend has not verified as human-made,
  /// including ones it has not checked yet (archive exempt).
  final bool showVerifiedOnly;

  /// Whether video DM previews from trusted senders stay blurred until the
  /// video is played. Always false when no account is signed in.
  final bool blurDmVideoPreviews;

  /// Subscribed labeler pubkeys excluding the built-in Divine labeler.
  final Set<String> customLabelers;

  /// Pubkeys currently blocked at runtime
  /// (from `ContentBlocklistRepository.runtimeBlockedUsers`).
  final Set<String> blockedUsers;

  /// Badges this device checks for new claimants.
  final Set<BadgeCoordinate> badgeRules;

  SafetySettingsState copyWith({
    SafetySettingsStatus? status,
    bool? isAgeVerified,
    bool? isAdultContentLocked,
    bool? isAgeVerificationManagedOnWeb,
    bool? isAwaitingAccountStatus,
    bool? isCheckingAccountStatus,
    bool? isPeopleIFollowEnabled,
    bool? showDivineHostedOnly,
    bool? showVerifiedOnly,
    bool? blurDmVideoPreviews,
    Set<String>? customLabelers,
    Set<BadgeCoordinate>? badgeRules,
    Set<String>? blockedUsers,
  }) {
    return SafetySettingsState(
      status: status ?? this.status,
      isAgeVerified: isAgeVerified ?? this.isAgeVerified,
      isAdultContentLocked: isAdultContentLocked ?? this.isAdultContentLocked,
      isAgeVerificationManagedOnWeb:
          isAgeVerificationManagedOnWeb ?? this.isAgeVerificationManagedOnWeb,
      isAwaitingAccountStatus:
          isAwaitingAccountStatus ?? this.isAwaitingAccountStatus,
      isCheckingAccountStatus:
          isCheckingAccountStatus ?? this.isCheckingAccountStatus,
      isPeopleIFollowEnabled:
          isPeopleIFollowEnabled ?? this.isPeopleIFollowEnabled,
      showDivineHostedOnly: showDivineHostedOnly ?? this.showDivineHostedOnly,
      showVerifiedOnly: showVerifiedOnly ?? this.showVerifiedOnly,
      blurDmVideoPreviews: blurDmVideoPreviews ?? this.blurDmVideoPreviews,
      customLabelers: customLabelers ?? this.customLabelers,
      badgeRules: badgeRules ?? this.badgeRules,
      blockedUsers: blockedUsers ?? this.blockedUsers,
    );
  }

  @override
  List<Object?> get props => [
    status,
    isAgeVerified,
    isAdultContentLocked,
    isAgeVerificationManagedOnWeb,
    isAwaitingAccountStatus,
    isCheckingAccountStatus,
    isPeopleIFollowEnabled,
    showDivineHostedOnly,
    showVerifiedOnly,
    blurDmVideoPreviews,
    customLabelers,
    badgeRules,
    blockedUsers,
  ];
}
