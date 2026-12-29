// ABOUTME: Reusable tile widget for displaying user profile information in lists
// ABOUTME: Shows avatar, name, and follow button with tap handling for navigation

import 'package:clock/clock.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/features/people_lists/models/people_list_entry_point.dart';
import 'package:openvine/features/people_lists/view/add_to_people_lists_sheet.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/follow_relationship_provider.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/providers/recent_user_profiles_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/utils/user_identifier_line_resolver.dart';
import 'package:openvine/widgets/unfollow_confirmation_sheet.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/user_indicator_line.dart';
import 'package:openvine/widgets/vanished_account_identity.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// A tile widget for displaying user profile information in lists.
///
/// Uses callback mode for follow button behavior - the parent widget
/// controls the follow state via [isFollowing], [onFollow] and [onUnfollow].
///
/// Set [showFollowButton] to false to hide the follow button entirely, and
/// [showAddToListButton] to false to hide the add-to-list action even where
/// the profile-list features flag would show it. [trailing] renders after
/// both, for a surface whose row action is neither of them.
class UserProfileTile extends ConsumerWidget {
  const UserProfileTile({
    required this.pubkey,
    super.key,
    this.onTap,
    this.videoCount,
    this.lastPostedAt,
    this.showFollowButton = true,
    this.isFollowing,
    this.onFollow,
    this.onUnfollow,
    this.index,
    this.addToListEntryPoint = PeopleListEntryPoint.followersList,
    this.padding = const EdgeInsets.all(16),
    this.showAddToListButton = true,
    this.trailing,
  });

  /// The public key of the user to display.
  final String pubkey;

  /// Cached activity supplied by the owning list, when available.
  final int? videoCount;
  final DateTime? lastPostedAt;

  /// Callback when the tile (avatar or name) is tapped.
  final VoidCallback? onTap;

  /// Whether to show the follow button. Defaults to true.
  final bool showFollowButton;

  /// Whether the current user is following this user.
  /// Required when [showFollowButton] is true.
  final bool? isFollowing;

  /// Called when the user taps Follow.
  ///
  /// The follow button renders only when [isFollowing], [onFollow] and
  /// [onUnfollow] are all set.
  final VoidCallback? onFollow;

  /// Called after the user confirms Unfollow.
  ///
  /// Kept apart from [onFollow] so the action is the one the user chose on
  /// the row they saw, even if the follow list changes while the sheet is
  /// open.
  final VoidCallback? onUnfollow;

  /// Optional index for semantic labeling in lists (e.g., Maestro tests).
  final int? index;

  /// Entry point attributed to the "Add to list" action when opening the picker.
  /// Defaults to followers-list context.
  final PeopleListEntryPoint addToListEntryPoint;

  /// Inset around the row.
  ///
  /// Defaults to the list-row inset used by the follower, following, and
  /// engagement lists, whose scroll views add no padding of their own.
  /// Surfaces that already pad their container — the badge screens — pass a
  /// zero start inset so the avatar is not indented twice.
  final EdgeInsetsGeometry padding;

  /// Whether the add-to-list action may render at all. The people-list
  /// picker sets this to false: its own row action already edits a list.
  final bool showAddToListButton;

  /// An action rendered at the end of the row, after the follow button slot.
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The picker that feeds the badge screens resolves this; so must the rows
    // it hands off to, or awarding a badge to a deleted account shows their old
    // name on the screen that confirms it (#8421 adjacent).
    final isVanished = ref.watch(profileVanishedProvider(pubkey));
    // A row that comes back on screen draws the profile it showed last while
    // its provider reads it again.
    final profile = ref.watchUserProfileOrRecent(pubkey);
    // On a cache miss the reactive stream emits null while the fresh fetch is
    // still running, so null alone does not mean the account has no profile.
    // Until the lookup settles the name is a skeleton instead of a generated
    // name that the real one then replaces. A vanished account already has a
    // final presentation ("Deleted account"), so skip the resolving lookup.
    final isLoadingProfile =
        !isVanished &&
        profile == null &&
        ref.watch(profileIdentityResolvingProvider(pubkey));
    final authService = ref.watch(authServiceProvider);
    final isCurrentUser = pubkey == authService.currentPublicKeyHex;
    final showAddToList = showAddToListButton && !isCurrentUser;

    final displayName = vanishedAccountName(
      context,
      isVanished: isVanished,
      fallbackName:
          profile?.bestDisplayName ??
          (isLoadingProfile ? '' : UserProfile.defaultDisplayNameFor(pubkey)),
    );
    // What the skeleton is drawn from while the name loads, and what shows if
    // the profile never arrives and the skeleton gives up.
    final visualDisplayName = displayName.isEmpty
        ? UserProfile.defaultDisplayNameFor(pubkey)
        : displayName;

    // Dropped for a vanished account for the same reason as the name, and
    // nulling it also skips the NIP-05 verification lookup — there is nothing
    // left to verify a claim against.
    final claimedNip05 = isVanished ? null : profile?.shortDisplayNip05;
    // The whole second line goes with it. `resolveUserIdentifierLine` falls
    // through to relationship and follower count when it has no handle, so
    // dropping only the handle would have swapped "@alice" for "Follows you ·
    // 5K followers" on a deleted account — quieter than the name, and still
    // social proof about someone who asked to be erased.
    final verificationStatus = claimedNip05 != null && claimedNip05.isNotEmpty
        ? ref
              .watch(nip05VerificationProvider(pubkey))
              .whenOrNull(data: (status) => status)
        : null;

    final uniqueIdentifier = isVanished
        ? null
        : resolveUserIdentifierLine(
            l10n: context.l10n,
            locale: Localizations.localeOf(context).toLanguageTag(),
            handle: claimedNip05,
            verificationStatus: verificationStatus,
            isOwnProfile: isCurrentUser,
            relationship:
                ref.watch(followRelationshipProvider(pubkey)).value ??
                FollowRelationship.none,
            followerCount: profile?.restFollowerCount,
          );

    final indicators = UserIndicatorLine(
      identifier: uniqueIdentifier,
      videoCount: isVanished ? null : videoCount,
      lastPostedAt: isVanished ? null : lastPostedAt,
      now: clock.now(),
    );

    return Semantics(
      identifier: 'user_profile_tile_$pubkey',
      label: isLoadingProfile ? context.l10n.commonLoading : null,
      container: true,
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              // Avatar with border (matching video player style)
              UserAvatar(
                // The row already names the person. Keep the unwatched
                // videos announcement without repeating the name.
                semanticLabel: '',
                imageUrl: vanishedAccountPictureUrl(
                  isVanished: isVanished,
                  pictureUrl: profile?.picture,
                ),
                name: displayName,
                // Seeded by pubkey, so the figure shown while the profile and
                // its picture load keeps its colour until the picture fades in.
                pubkey: pubkey,
                size: 48,
              ),
              const SizedBox(width: 12),

              // Name and unique identifier, switched together so the handle
              // does not appear before the name it belongs to.
              Expanded(
                child: IdentitySkeletonizer(
                  isLoading: isLoadingProfile,
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visualDisplayName,
                        style: VineTheme.titleSmallFont(
                          color: context.vineColors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (isLoadingProfile)
                        // A bone where the second line goes, so the name does
                        // not move up when it arrives. Nothing once the
                        // skeleton gives up on a profile that never comes.
                        Skeleton.replace(
                          // Drawn as a bone, never as text: a text bone takes
                          // the line height of the real second line.
                          replacement: Text(
                            visualDisplayName,
                            style: VineTheme.bodySmallFont(
                              color: context.vineColors.onSurfaceVariant,
                            ),
                            maxLines: 1,
                          ),
                          child: const SizedBox.shrink(),
                        )
                      else if (indicators.hasContent)
                        indicators,
                    ],
                  ),
                ),
              ),

              // Add-to-list action (curated lists feature)
              if (showAddToList) ...[
                const SizedBox(width: 4),
                IconButton(
                  icon: DivineIcon(
                    icon: DivineIconName.listPlus,
                    color: context.vineColors.onSurfaceVariant,
                  ),
                  color: context.vineColors.onSurfaceVariant,
                  tooltip: context.l10n.peopleListsAddToList,
                  onPressed: () => AddToPeopleListsSheet.show(
                    context,
                    pubkey: pubkey,
                    entryPoint: addToListEntryPoint,
                  ),
                ),
              ],

              // Follow button
              if ((isFollowing, onFollow, onUnfollow)
                  case (
                    final following?,
                    final follow?,
                    final unfollow?,
                  )
                  when showFollowButton && !isCurrentUser) ...[
                const SizedBox(width: 12),
                _FollowButton(
                  isFollowing: following,
                  onFollow: follow,
                  onUnfollow: unfollow,
                  displayName: displayName,
                  index: index,
                ),
              ],
              if (trailing case final trailing?) ...[
                const SizedBox(width: 12),
                trailing,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Follow button widget for user profile tiles.
class _FollowButton extends StatelessWidget {
  const _FollowButton({
    required this.isFollowing,
    required this.onFollow,
    required this.onUnfollow,
    required this.displayName,
    this.index,
  });

  final bool isFollowing;
  final VoidCallback onFollow;
  final VoidCallback onUnfollow;
  final String displayName;
  final int? index;

  Future<void> _confirmUnfollow(BuildContext context) async {
    final result = await showUnfollowConfirmation(
      context,
      displayName: displayName,
    );

    if (result == true && context.mounted) {
      onUnfollow();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final position = index;

    // Both states map onto a design-system button: `secondary` already is the
    // surface-container fill with a muted border and a green icon, and
    // `primary` at `small` is the 40px green chip inside a 48px tap target.
    if (isFollowing) {
      return DivineIconButton(
        icon: .userMinus,
        type: .secondary,
        semanticIdentifier: 'unfollow_user',
        semanticLabel: position == null
            ? l10n.unfollowUserSemanticLabel
            : l10n.unfollowUserIndexedSemanticLabel('$position'),
        onPressed: () => _confirmUnfollow(context),
      );
    }

    return DivineIconButton(
      icon: .userPlus,
      size: .small,
      semanticIdentifier: 'follow_user',
      semanticLabel: position == null
          ? l10n.followUserSemanticLabel
          : l10n.followUserIndexedSemanticLabel('$position'),
      onPressed: onFollow,
    );
  }
}
