// ABOUTME: What can be done with someone else's profile besides following it:
// ABOUTME: message them, and the More menu with what each of its choices does

import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/other_profile/other_profile_bloc.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/features/people_lists/models/people_list_entry_point.dart';
import 'package:openvine/features/people_lists/view/add_to_people_lists_sheet.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/messaging_routes.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/utils/clipboard_utils.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_content.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_result.dart';
import 'package:openvine/widgets/profile/new_people_list_sheet.dart';
import 'package:openvine/widgets/report_content_dialog.dart';
import 'package:unified_logger/unified_logger.dart';

/// Whether the current user may not DM [pubkey] (#176) — DM-restricted
/// (protected minor, or an unresolved status that fails closed) and this
/// pubkey is not an approved official recipient. Drives hiding the Message
/// affordance and guards the tap itself.
///
/// Pass a watched [isDmRestricted] from a build, so it follows the status.
bool isProfileMessagingRestricted(
  WidgetRef ref, {
  required String pubkey,
  bool? isDmRestricted,
}) {
  if (!(isDmRestricted ?? ref.read(isDmRestrictedProvider))) return false;
  return !ref
      .read(officialAccountsServiceProvider)
      .isApprovedMinorDmRecipientSync(pubkey);
}

/// Opens the viewer's conversation with [pubkey].
void openProfileConversation(
  BuildContext context,
  WidgetRef ref, {
  required String pubkey,
}) {
  // Defense-in-depth: the button is hidden when blocked, but a stale tap or
  // programmatic call must not open a conversation the minor can't use.
  if (isProfileMessagingRestricted(ref, pubkey: pubkey)) return;
  final currentPubkey = ref.read(authServiceProvider).currentPublicKeyHex;
  if (currentPubkey == null || currentPubkey.isEmpty) return;
  // The route id must be the canonical sha256 of the sorted participants —
  // the same id `sendMessage` persists under. Passing the raw peer pubkey
  // here opened a thread whose id matched no stored row, so history never
  // rendered and messages sent from this screen never appeared in it.
  runDetached(
    ConversationRouteData(
      id: DmRepository.computeConversationId([currentPubkey, pubkey]),
      $extra: [pubkey],
    ).push<void>(context),
    'open direct message from profile',
    logName: 'ProfileMoreActions',
    category: LogCategory.ui,
  );
}

String _displayNameOf(
  BuildContext context,
  WidgetRef ref, {
  required String pubkey,
  required String? displayNameHint,
}) =>
    ref.read(userProfileReactiveProvider(pubkey)).value?.bestDisplayName ??
    displayNameHint ??
    context.l10n.profileUserFallback;

/// Opens the More menu for the profile of [pubkey] and does what the viewer
/// chooses there.
///
/// Needs an [OtherProfileBloc] for [pubkey] above [context]. [onBlocked] runs
/// once the viewer has blocked the account, for a screen that then closes.
///
/// [onUnfollow] unfollows in place of the menu, which then neither unfollows
/// nor reports the outcome. It is for a caller whose follow button owns the
/// follow, and with it what follows the follow, such as a follower count and
/// the message for a failure.
Future<void> showProfileMoreActions(
  BuildContext context,
  WidgetRef ref, {
  required String pubkey,
  String? displayNameHint,
  VoidCallback? onBlocked,
  VoidCallback? onUnfollow,
}) async {
  final l10n = context.l10n;
  final otherProfileBloc = context.read<OtherProfileBloc>();
  final isBlocked = otherProfileBloc.isBlocked;
  final isFollowing = otherProfileBloc.isFollowing;
  final displayName = _displayNameOf(
    context,
    ref,
    pubkey: pubkey,
    displayNameHint: displayNameHint,
  );
  final isOwnProfile =
      pubkey == ref.read(authServiceProvider).currentPublicKeyHex;

  final result = await VineBottomSheet.show<MoreSheetResult>(
    context: context,
    scrollable: false,
    body: MoreSheetContent(
      userIdHex: pubkey,
      displayName: displayName,
      isFollowing: isFollowing,
      isBlocked: isBlocked,
      showAddToList: !isOwnProfile,
      showReport: !isOwnProfile,
      showAwardBadge: !isOwnProfile,
    ),
    children: const [], // Required but unused when body is provided
  );

  if (!context.mounted || result == null) return;

  switch (result) {
    case MoreSheetResult.copy:
      final npub = NostrKeyUtils.encodePubKey(pubkey);
      await ClipboardUtils.copyPubkey(context, npub);
    case MoreSheetResult.addToList:
      final profile = ref.read(userProfileReactiveProvider(pubkey)).value;
      final hasEditableLists = context.read<PeopleListsBloc>().state.lists.any(
        (list) => list.isEditable,
      );
      if (hasEditableLists) {
        await AddToPeopleListsSheet.show(
          context,
          pubkey: pubkey,
          entryPoint: PeopleListEntryPoint.profile,
          displayName: profile?.bestDisplayName,
          initialCollaborator: profile,
        );
      } else {
        await showNewPeopleListSheet(
          context,
          initialCollaborator: profile,
          initialPubkey: pubkey,
        );
      }
    case MoreSheetResult.unfollow:
      if (onUnfollow != null) {
        onUnfollow();
      } else {
        await _unfollow(
          context,
          ref,
          pubkey: pubkey,
          displayNameHint: displayNameHint,
        );
      }
    case MoreSheetResult.report:
      await ReportContentDialog.showForUser(context, userPubkey: pubkey);
    case MoreSheetResult.blockConfirmed:
      otherProfileBloc.add(const OtherProfileBlockRequested());
      final name = _displayNameOf(
        context,
        ref,
        pubkey: pubkey,
        displayNameHint: displayNameHint,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(l10n.profileBlockedUser(name)),
      );
      onBlocked?.call();
    case MoreSheetResult.unblockConfirmed:
      await _unblock(
        context,
        ref,
        pubkey: pubkey,
        displayNameHint: displayNameHint,
      );
    case MoreSheetResult.awardBadge:
      await ProfileBadgeAwardRouteData(
        npub: NostrKeyUtils.encodePubKey(pubkey),
      ).push<void>(context);
    case MoreSheetResult.embedCode:
      // Not surfaced here: MoreSheetContent above never sets
      // showEmbedCode, so this branch is unreachable on another user's
      // profile.
      break;
  }
}

/// Asks the viewer to confirm, then unblocks [pubkey].
///
/// Needs an [OtherProfileBloc] for [pubkey] above [context].
Future<void> showProfileUnblockConfirmation(
  BuildContext context,
  WidgetRef ref, {
  required String pubkey,
  String? displayNameHint,
}) async {
  final result = await VineBottomSheet.show<MoreSheetResult>(
    context: context,
    scrollable: false,
    body: MoreSheetContent(
      userIdHex: pubkey,
      displayName: _displayNameOf(
        context,
        ref,
        pubkey: pubkey,
        displayNameHint: displayNameHint,
      ),
      isFollowing: false,
      isBlocked: true,
      initialMode: MoreSheetMode.unblockConfirmation,
    ),
    children: const [],
  );

  if (!context.mounted) return;

  if (result == MoreSheetResult.unblockConfirmed) {
    await _unblock(
      context,
      ref,
      pubkey: pubkey,
      displayNameHint: displayNameHint,
    );
  }
}

Future<void> _unfollow(
  BuildContext context,
  WidgetRef ref, {
  required String pubkey,
  required String? displayNameHint,
}) async {
  final displayName = _displayNameOf(
    context,
    ref,
    pubkey: pubkey,
    displayNameHint: displayNameHint,
  );

  final followRepository = ref.read(followRepositoryProvider);
  try {
    // The user chose Unfollow; don't decide again from a follow list that
    // can change while the sheet is open (#6903).
    await followRepository.unfollow(pubkey);
  } on Exception {
    // FollowRepository has already logged the failure and left the follow
    // in place; the user only needs to know the unfollow didn't happen.
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.followersUpdateFollowFailed,
          error: true,
        ),
      );
    }
    return;
  }

  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        context.l10n.profileUnfollowedUser(displayName),
      ),
    );
  }
}

Future<void> _unblock(
  BuildContext context,
  WidgetRef ref, {
  required String pubkey,
  required String? displayNameHint,
}) async {
  final l10n = context.l10n;
  // The publish can outlast this screen, so the receipt goes to the
  // app-level messenger rather than being dropped when the user leaves.
  final messenger = ScaffoldMessenger.of(context);
  final displayName = _displayNameOf(
    context,
    ref,
    pubkey: pubkey,
    displayNameHint: displayNameHint,
  );
  final confirmed = await context.read<OtherProfileBloc>().unblock();
  if (!messenger.mounted) return;

  messenger.showSnackBar(
    DivineSnackbarContainer.snackBar(
      confirmed
          ? l10n.profileUnblockedUser(displayName)
          : l10n.relaySettingsSavedLocallyPublishPending,
    ),
  );
}
