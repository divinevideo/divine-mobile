// ABOUTME: The ⋮ menu actions for another user's profile: lists, copy,
// ABOUTME: unfollow, report, block and award. Shared by every profile surface.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/other_profile/other_profile_bloc.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/features/people_lists/models/people_list_entry_point.dart';
import 'package:openvine/features/people_lists/view/add_to_people_lists_sheet.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/utils/clipboard_utils.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_content.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_result.dart';
import 'package:openvine/widgets/profile/new_people_list_sheet.dart';
import 'package:openvine/widgets/report_content_dialog.dart';

/// Carries out the ⋮ menu actions on the profile at [actionsPubkey].
///
/// The widget using it must have an [OtherProfileBloc] for that profile
/// above it.
mixin OtherProfileActions<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  /// Hex pubkey of the profile acted on.
  String get actionsPubkey;

  /// Name to use while the profile has none of its own.
  String? get actionsDisplayNameHint;

  /// Where a message about work that outlives this surface goes once the
  /// surface is gone. While it is open, the message shows on it.
  ScaffoldMessengerState get lastingMessenger => ScaffoldMessenger.of(context);

  /// Shows [receipt] for a finished block and leaves this surface, which is
  /// about someone the viewer no longer wants to see.
  void showBlockedReceipt(SnackBar receipt);

  /// Whether a More menu offers a For You choice about this person.
  ///
  /// Not for a deleted account, nor for someone who blocked or muted the
  /// viewer, whose videos the viewer's feeds leave out anyway.
  bool get offersForYouChoice =>
      ref.read(canTargetUserProvider(actionsPubkey)) &&
      !ref.read(profileVanishedProvider(actionsPubkey));

  /// Opens the ⋮ menu and carries out the action picked in it.
  Future<void> showMoreActions() async {
    final fallbackName = context.l10n.profileUserFallback;
    final otherProfileBloc = context.read<OtherProfileBloc>();
    final isBlocked = otherProfileBloc.isBlocked;
    final isFollowing = otherProfileBloc.isFollowing;

    final profile = ref.read(userProfileReactiveProvider(actionsPubkey)).value;
    final displayName =
        profile?.bestDisplayName ?? actionsDisplayNameHint ?? fallbackName;

    final isOwnProfile =
        actionsPubkey == ref.read(authServiceProvider).currentPublicKeyHex;
    final showAddToList = !isOwnProfile;
    final offersForYou = offersForYouChoice;

    final result = await VineBottomSheet.show<MoreSheetResult>(
      context: context,
      scrollable: false,
      contentWrapper: (_, sheet) => _MenuMessenger(sheet: sheet),
      body: StatefulBuilder(
        builder: (context, setState) {
          return MoreSheetContent(
            userIdHex: actionsPubkey,
            displayName: displayName,
            isFollowing: isFollowing,
            isBlocked: isBlocked,
            showAddToList: showAddToList,
            showReport: !isOwnProfile,
            showForYouPreference: !isOwnProfile && offersForYou,
            showAwardBadge: !isOwnProfile,
          );
        },
      ),
    );

    if (!mounted || result == null) return;
    await carryOut(result);
  }

  /// Carries out [result], picked in a More menu.
  Future<void> carryOut(MoreSheetResult result) async {
    final l10n = context.l10n;
    final fallbackName = l10n.profileUserFallback;
    switch (result) {
      case MoreSheetResult.copy:
        final npub = NostrKeyUtils.encodePubKey(actionsPubkey);
        await ClipboardUtils.copyPubkey(context, npub);
      case MoreSheetResult.addToList:
        final profile = ref
            .read(userProfileReactiveProvider(actionsPubkey))
            .value;
        final hasEditableLists = context
            .read<PeopleListsBloc>()
            .state
            .lists
            .any((list) => list.isEditable);
        if (hasEditableLists) {
          await AddToPeopleListsSheet.show(
            context,
            pubkey: actionsPubkey,
            entryPoint: PeopleListEntryPoint.profile,
            displayName: profile?.bestDisplayName,
            initialCollaborator: profile,
          );
        } else {
          await showNewPeopleListSheet(
            context,
            initialCollaborator: profile,
            initialPubkey: actionsPubkey,
          );
        }
      case MoreSheetResult.unfollow:
        await unfollowFromMenu();
      case MoreSheetResult.report:
        await ReportContentDialog.showForUser(
          context,
          userPubkey: actionsPubkey,
        );
      case MoreSheetResult.blockConfirmed:
        context.read<OtherProfileBloc>().add(
          const OtherProfileBlockRequested(),
        );
        if (mounted) {
          final profile = ref
              .read(userProfileReactiveProvider(actionsPubkey))
              .value;
          final name =
              profile?.bestDisplayName ??
              actionsDisplayNameHint ??
              fallbackName;
          showBlockedReceipt(
            DivineSnackbarContainer.snackBar(l10n.profileBlockedUser(name)),
          );
        }
      case MoreSheetResult.unblockConfirmed:
        await _unblock();
      case MoreSheetResult.awardBadge:
        await ProfileBadgeAwardRouteData(
          npub: NostrKeyUtils.encodePubKey(actionsPubkey),
        ).push<void>(context);
      case MoreSheetResult.embedCode:
        // Not surfaced here: MoreSheetContent above never sets
        // showEmbedCode, so this branch is unreachable on another user's
        // profile.
        break;
    }
  }

  /// Unfollows for a tap on Unfollow in the menu, and reports the outcome.
  ///
  /// Override it where a follow button owns the follow and what comes after,
  /// such as a follower count and the message for a failure.
  Future<void> unfollowFromMenu() async {
    final fallbackName = context.l10n.profileUserFallback;
    final profile = ref.read(userProfileReactiveProvider(actionsPubkey)).value;
    final displayName =
        profile?.bestDisplayName ?? actionsDisplayNameHint ?? fallbackName;

    final followRepository = ref.read(followRepositoryProvider);
    try {
      // The user chose Unfollow; don't decide again from a follow list that
      // can change while the sheet is open (#6903).
      await followRepository.unfollow(actionsPubkey);
    } on Exception {
      // FollowRepository has already logged the failure and left the follow
      // in place; the user only needs to know the unfollow didn't happen.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            context.l10n.followersUpdateFollowFailed,
            error: true,
          ),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.profileUnfollowedUser(displayName),
        ),
      );
    }
  }

  /// Asks before unblocking, for a tap on the Blocked button.
  Future<void> confirmUnblock() async {
    final fallbackName = context.l10n.profileUserFallback;
    final profile = ref.read(userProfileReactiveProvider(actionsPubkey)).value;
    final displayName =
        profile?.bestDisplayName ?? actionsDisplayNameHint ?? fallbackName;

    final result = await VineBottomSheet.show<MoreSheetResult>(
      context: context,
      scrollable: false,
      body: MoreSheetContent(
        userIdHex: actionsPubkey,
        displayName: displayName,
        isFollowing: false,
        isBlocked: true,
        initialMode: MoreSheetMode.unblockConfirmation,
      ),
      children: const [],
    );

    if (!mounted) return;

    if (result == MoreSheetResult.unblockConfirmed) {
      await _unblock();
    }
  }

  Future<void> _unblock() async {
    final l10n = context.l10n;
    // The publish can outlast this screen, so once the user has left the
    // receipt goes to [lastingMessenger] rather than being dropped. The
    // messenger is read before the await: this widget can be rebuilt under
    // a surface that is still open.
    final here = ScaffoldMessenger.of(context);
    final lasting = lastingMessenger;
    final profile = ref.read(userProfileReactiveProvider(actionsPubkey)).value;
    final displayName =
        profile?.bestDisplayName ??
        actionsDisplayNameHint ??
        l10n.profileUserFallback;
    final confirmed = await context.read<OtherProfileBloc>().unblock();
    final messenger = here.mounted ? here : lasting;
    if (!messenger.mounted) return;

    messenger.showSnackBar(
      DivineSnackbarContainer.snackBar(
        confirmed
            ? l10n.profileUnblockedUser(displayName)
            : l10n.relaySettingsSavedLocallyPublishPending,
      ),
    );
  }
}

/// Shows messages raised in the ⋮ menu over the menu.
///
/// The page's own messenger would draw them underneath. The [Scaffold] that
/// shows them takes no taps and, being positioned, does not stretch [sheet] to
/// the height of the screen.
class _MenuMessenger extends StatelessWidget {
  const _MenuMessenger({required this.sheet});

  final Widget sheet;

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      child: Stack(
        children: [
          sheet,
          const Positioned.fill(
            child: IgnorePointer(
              child: Scaffold(
                backgroundColor: VineTheme.transparent,
                resizeToAvoidBottomInset: false,
                body: SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
