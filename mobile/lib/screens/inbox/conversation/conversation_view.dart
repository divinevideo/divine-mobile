// ABOUTME: Main view for a single DM conversation.
// ABOUTME: Displays grouped message bubbles and a bottom input bar.

import 'dart:async';
import 'dart:convert' show jsonDecode;
import 'dart:io';

import 'package:db_client/db_client.dart' show OutgoingWrapStatus;
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart'
    show
        CollabRoomMessageType,
        DmRepository,
        SoundRequestMessageKind,
        parseCollabRoomMessage,
        parseSoundRequestMessage;
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, HapticFeedback;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:follow_repository/follow_repository.dart'
    show FollowRelationship;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/blocs/dm/composer/dm_composer_cubit.dart';
import 'package:openvine/blocs/dm/conversation/conversation_bloc.dart';
import 'package:openvine/blocs/dm/conversation/dm_group_renames.dart';
import 'package:openvine/blocs/dm/conversation_actions/conversation_actions_cubit.dart';
import 'package:openvine/blocs/dm/dm_hidden_members.dart';
import 'package:openvine/blocs/dm/dm_peer_name.dart';
import 'package:openvine/blocs/dm/dm_thread_writability.dart';
import 'package:openvine/blocs/dm/encrypted_video_save/encrypted_video_save_cubit.dart';
import 'package:openvine/blocs/dm/reactions/conversation_reactions_cubit.dart';
import 'package:openvine/blocs/dm/restore_status/dm_restore_status_cubit.dart';
import 'package:openvine/blocs/dm/shared_video_save/shared_video_save_cubit.dart';
import 'package:openvine/blocs/dm/voice_playback/dm_voice_playback_cubit.dart';
import 'package:openvine/blocs/sound_requests/sound_requests_cubit.dart';
import 'package:openvine/collab_room/view/collab_room_invite_card.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/social_return/social_drafts.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/localized_time_formatter.dart';
import 'package:openvine/models/collaborator_invite.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/models/outgoing_video_dm.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/draft_transfer_provider.dart';
import 'package:openvine/providers/follow_relationship_provider.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/short_link_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/messaging_routes.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/screens/feed/dm_reply_context.dart';
import 'package:openvine/screens/inbox/conversation/dm_clip_picker.dart';
import 'package:openvine/screens/inbox/conversation/dm_clip_recorder.dart';
import 'package:openvine/screens/inbox/conversation/dm_draft_picker.dart';
import 'package:openvine/screens/inbox/conversation/dm_share_notice.dart';
import 'package:openvine/screens/inbox/conversation/dm_sticker_picker.dart';
import 'package:openvine/screens/inbox/conversation/dm_video_play_page.dart';
import 'package:openvine/screens/inbox/conversation/dm_video_target.dart';
import 'package:openvine/screens/inbox/conversation/typing_input.dart';
import 'package:openvine/screens/inbox/conversation/widgets/conversation_focus_list.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_composer_attachments.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_leaving_messages.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_send_flight.dart';
import 'package:openvine/screens/inbox/conversation/widgets/editable_draft_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/sound_request_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/widgets.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:openvine/screens/inbox/inbox_page.dart';
import 'package:openvine/screens/inbox/widgets/dm_group_rename_notice.dart';
import 'package:openvine/screens/inbox/widgets/dm_peer_identity.dart';
import 'package:openvine/screens/inbox/widgets/dm_peer_name_builder.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/collaborator_invite_parser.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/dm_video_preview.dart';
import 'package:openvine/services/draft_dm_sender.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/utils/clipboard_utils.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:openvine/utils/user_identifier_line_resolver.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_content.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_result.dart';
import 'package:openvine/widgets/report_content_dialog.dart';
import 'package:openvine/widgets/save_original_progress_sheet.dart';
import 'package:openvine/widgets/watermark_download_progress_sheet.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sound_service/sound_service.dart';
import 'package:unified_logger/unified_logger.dart';

/// View for a single DM conversation.
///
/// Reads the [ConversationBloc] from the widget tree and renders messages
/// in a reverse-scrolling list with a bottom input bar.
///
/// Uses [BlocSelector] for child widgets that depend on specific slices of
/// [ConversationState] to avoid unnecessary rebuilds.
class ConversationView extends ConsumerStatefulWidget {
  const ConversationView({
    required this.conversationId,
    required this.participantPubkeys,
    this.subject,
    this.messageId,
    super.key,
  });

  /// Deterministic conversation ID (SHA-256 of sorted pubkeys).
  final String conversationId;

  /// Pubkeys of the other participants (excludes current user).
  final List<String> participantPubkeys;
  final String? subject;
  final String? messageId;

  @override
  ConsumerState<ConversationView> createState() => _ConversationViewState();
}

/// The choice made on the recovery bottom sheet opened by
/// [_ConversationViewState._onFailedMessageTap].
enum _FailedMessageAction { resend, delete }

class _ConversationViewState extends ConsumerState<ConversationView> {
  bool _isOpeningOptions = false;

  /// The account this thread addresses. The route passes `participantPubkeys`
  /// as the counterparty list, so self is already excluded.
  String get _otherPubkey => widget.participantPubkeys.isNotEmpty
      ? widget.participantPubkeys.first
      : '';

  void _showSnackbar(String message, {required bool error}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(DivineSnackbarContainer.snackBar(message, error: error));
    runDetached(
      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      ),
      'announce conversation status',
      logName: 'ConversationView',
      category: LogCategory.ui,
    );
  }

  /// Opens the list of the group's members (#11938).
  void _openGroupMembers() {
    runDetached(
      GroupMembersRouteData(
        id: widget.conversationId,
        $extra: widget.participantPubkeys,
      ).push<void>(context),
      'open group members',
      logName: 'ConversationView',
      category: LogCategory.ui,
    );
  }

  /// Opens the screen that renames the group, starting from its name.
  void _openRenameGroup() {
    runDetached(
      RenameGroupRouteData(
        id: widget.conversationId,
        $extra: {
          'participantPubkeys': widget.participantPubkeys,
          'subject': ?_currentSubject(),
        },
      ).push<void>(context),
      'open rename group',
      logName: 'ConversationView',
      category: LogCategory.ui,
    );
  }

  /// The group's name: the newest one in the thread, else the one the inbox
  /// row passed in.
  String? _currentSubject() =>
      context.read<ConversationBloc>().state.newestSubject ?? widget.subject;

  /// The "…" sheet of a group: its members, Rename, and Leave.
  ///
  /// A group gets its own sheet because the one-to-one sheet acts on a single
  /// account, and a group has none: it used to act on whichever member sorted
  /// first. Rename is offered only when [canRename].
  Future<void> _onGroupOptions({required bool canRename}) async {
    if (_isOpeningOptions) return;
    _isOpeningOptions = true;
    try {
      final result = await GroupOptionsSheet.show(
        context,
        canRename: canRename,
      );
      if (!mounted || result == null) return;
      switch (result) {
        case GroupOptionsResult.members:
          _openGroupMembers();
        case GroupOptionsResult.rename:
          _openRenameGroup();
        case GroupOptionsResult.leaveConfirmed:
          await _leaveGroup();
      }
    } finally {
      _isOpeningOptions = false;
    }
  }

  /// Leaves the group on this device, as the inbox's Leave group does, and
  /// returns to the inbox.
  Future<void> _leaveGroup() async {
    // Captured before the await: the snackbar outlives this screen.
    final messenger = ScaffoldMessenger.of(context);
    final leftText = context.l10n.inboxLeftGroup;
    final refusedText =
        context.l10n.messageRequestModerationNoticeCannotBeRemoved;
    final errorText = context.l10n.commonSomethingWentWrong;
    final outcome = await context
        .read<ConversationActionsCubit>()
        .removeConversation(widget.conversationId);
    if (!mounted) return;
    switch (outcome) {
      case RemoveConversationOutcome.removed:
        messenger.showSnackBar(DivineSnackbarContainer.snackBar(leftText));
        context.safePop(fallback: InboxPage.path);
      case RemoveConversationOutcome.refused:
        // A group is never removal-protected; kept for the enum's sake.
        messenger.showSnackBar(DivineSnackbarContainer.snackBar(refusedText));
      case RemoveConversationOutcome.failed:
        messenger.showSnackBar(
          DivineSnackbarContainer.snackBar(errorText, error: true),
        );
    }
  }

  Future<void> _onOptions(
    String otherPubkey, {
    required bool canRenameGroup,
  }) async {
    if (otherPubkey.isEmpty || _isOpeningOptions) return;
    // Self is already excluded from the route's counterparty list, so more
    // than one of them is a group, which has its own sheet.
    if (widget.participantPubkeys.length > 1) {
      return _onGroupOptions(canRename: canRenameGroup);
    }
    _isOpeningOptions = true;
    // In a note to yourself the counterparty is the viewer.
    final isNoteToSelf = isDmNoteToSelf(
      peerPubkeys: widget.participantPubkeys,
      currentUserPubkey:
          ref.read(authServiceProvider).currentPublicKeyHex ?? '',
    );
    try {
      bool isVanished;
      try {
        isVanished = await ref.read(
          profileVanishedSnapshotProvider(otherPubkey).future,
        );
      } catch (error, stackTrace) {
        Log.warning(
          'Could not read durable vanish state; opening conversation options '
          'with the live-account identity fallback',
          name: 'ConversationView',
          category: LogCategory.ui,
          error: error,
          stackTrace: stackTrace,
        );
        isVanished = false;
      }
      if (!mounted) return;

      final moderation = ref.read(moderationPresentationProvider(otherPubkey));
      final String displayName;
      final knownName = dmPeerNameWithoutProfile(
        context,
        isVanished: isVanished,
        moderation: moderation,
      );
      if (knownName != null) {
        displayName = knownName;
      } else {
        UserProfile? profile;
        try {
          profile = await ref.read(
            fetchUserProfileProvider(otherPubkey).future,
          );
        } catch (error, stackTrace) {
          Log.warning(
            'Could not read the conversation peer profile; opening '
            'conversation options with the generated identity fallback',
            name: 'ConversationView',
            category: LogCategory.ui,
            error: error,
            stackTrace: stackTrace,
          );
        }
        if (!mounted) return;
        displayName = dmPeerDisplayName(
          context,
          pubkeyHex: otherPubkey,
          isVanished: isVanished,
          moderation: moderation,
          profile: profile,
        );
      }

      final blocklistRepository = ref.read(contentBlocklistRepositoryProvider);
      final followRepository = ref.read(followRepositoryProvider);
      final isBlocked = blocklistRepository.isBlocked(otherPubkey);
      final isFollowing = followRepository.isFollowing(otherPubkey);

      final result = await VineBottomSheet.show<MoreSheetResult>(
        context: context,
        expanded: false,
        scrollable: false,
        isScrollControlled: true,
        body: MoreSheetContent(
          userIdHex: otherPubkey,
          displayName: displayName,
          isFollowing: isFollowing,
          isBlocked: isBlocked,
          // A note to yourself gets neither: they would act on the viewer's
          // own account.
          showReport: !isNoteToSelf,
          showBlock: !isNoteToSelf,
        ),
        children: const [],
      );

      if (!mounted || result == null) return;

      switch (result) {
        case MoreSheetResult.copy:
          final npub = NostrKeyUtils.encodePubKey(otherPubkey);
          await ClipboardUtils.copyPubkey(context, npub);
        case MoreSheetResult.unfollow:
          try {
            // The user chose Unfollow; don't decide again from a follow list
            // that can change while the sheet is open (#6903).
            await followRepository.unfollow(otherPubkey);
          } on Exception {
            // FollowRepository has already logged the failure and left the
            // follow in place; the user only needs to know it didn't happen.
            if (mounted) {
              _showSnackbar(
                context.l10n.followersUpdateFollowFailed,
                error: true,
              );
            }
          }
        case MoreSheetResult.report:
          if (!mounted) return;
          await ReportContentDialog.showForUser(
            context,
            userPubkey: otherPubkey,
            fromDirectMessages: true,
          );
        case MoreSheetResult.blockConfirmed:
          await _setBlocked(otherPubkey, blocked: true);
          if (mounted) context.safePop(fallback: InboxPage.path);
        case MoreSheetResult.unblockConfirmed:
          await _setBlocked(otherPubkey, blocked: false);
        case MoreSheetResult.addToList:
          // addToList is not surfaced from this caller (showAddToList defaults
          // to false on MoreSheetContent here), so this branch is unreachable.
          break;
        case MoreSheetResult.embedCode:
          // Not surfaced here: `showEmbedCode` defaults to false above.
          break;
        case MoreSheetResult.awardBadge:
          // Not surfaced here: `showAwardBadge` defaults to false above.
          break;
      }
    } finally {
      _isOpeningOptions = false;
    }
  }

  /// Blocks or unblocks [pubkey] for the viewer. The options sheet and a group
  /// message's long-press both go through here.
  Future<void> _setBlocked(String pubkey, {required bool blocked}) async {
    final blocklistRepository = ref.read(contentBlocklistRepositoryProvider);
    if (blocked) {
      await blocklistRepository.blockUser(
        pubkey,
        ourPubkey: ref.read(authServiceProvider).currentPublicKeyHex ?? '',
      );
    } else {
      await blocklistRepository.unblockUser(pubkey);
    }
  }

  /// Confirms, then blocks or unblocks the member who sent a group message.
  ///
  /// The thread stays open: blocking one member keeps the group and collapses
  /// that member's messages, where blocking a one-to-one's peer closes it
  /// (#10150).
  Future<void> _onSenderBlockAction(
    String pubkey,
    SenderBlockOption sender,
  ) async {
    final result = await VineBottomSheet.show<MoreSheetResult>(
      context: context,
      scrollable: false,
      body: MoreSheetContent(
        userIdHex: pubkey,
        displayName: sender.displayName,
        isFollowing: false,
        isBlocked: sender.isBlocked,
        initialMode: sender.isBlocked
            ? MoreSheetMode.unblockConfirmation
            : MoreSheetMode.blockConfirmation,
      ),
      children: const [],
    );
    if (!mounted) return;

    final l10n = context.l10n;
    switch (result) {
      case MoreSheetResult.blockConfirmed:
        await _setBlocked(pubkey, blocked: true);
        if (!mounted) return;
        _showSnackbar(
          sender.isVanished
              ? l10n.inboxBlockedVanishedAccount
              : l10n.inboxBlockedUser(sender.displayName),
          error: false,
        );
      case MoreSheetResult.unblockConfirmed:
        await _setBlocked(pubkey, blocked: false);
        if (!mounted) return;
        _showSnackbar(
          sender.isVanished
              ? l10n.inboxUnblockedVanishedAccount
              : l10n.inboxUnblockedUser(sender.displayName),
          error: false,
        );
      case _:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = ref.watch(authServiceProvider);
    final currentPubkey = authService.currentPublicKeyHex ?? '';
    // A rename sent or received while the thread is open retitles it at once.
    final subject =
        context.select(
          (ConversationBloc bloc) => bloc.state.newestSubject,
        ) ??
        widget.subject;

    // Reactors to hide from the reaction pill + who-reacted sheet: the
    // repository's DM-hide set (blocked ∪ muted), the same union
    // `shouldFilterFromDms` enforces across DM surfaces. Deliberately not
    // `feedHiddenPubkeys`, which also carries muted-by and blocked-by — a
    // third party must not be able to strip reactions out of the viewer's own
    // thread by publishing a list (#7345).
    // Watching blocklistVersionProvider rebuilds this view — re-reading the
    // set and re-passing it to every ReactionsRow — on any block/unblock/mute
    // change while the thread is open.
    ref.watch(blocklistVersionProvider);
    final blocklistRepository = ref.read(contentBlocklistRepositoryProvider);
    final blockedReactors = blocklistRepository.dmHiddenPubkeys;
    // Of those, the ones muted rather than blocked: a video card says which
    // of the two holds its preview back.
    final blockedSenders = {
      for (final pubkey in blockedReactors)
        if (blocklistRepository.isBlocked(pubkey)) pubkey.toLowerCase(),
    };
    final mutedSenders = {
      for (final pubkey in blockedReactors)
        if (!blockedSenders.contains(pubkey.toLowerCase())) pubkey,
    };

    final otherPubkey = _otherPubkey;
    // A group is titled for the room, and `otherPubkey` is then whichever
    // member sorted first — so the line under the title and the empty state
    // must not describe or link to that one member, and the title names the
    // room for another member when that one is a moderation key (#10151).
    // (`_onOptions` documents why its sheet still may.)
    final isGroup = widget.participantPubkeys.length > 1;
    // A one-to-one with a blocked account, and a group with every member
    // blocked, is readable but not writable: the block stays in force, so the
    // composer and the reaction affordance both go. Reading and
    // screenshotting is the point (#7025); replying would undo the block the
    // viewer deliberately set. A group with only some members blocked stays
    // writable under a banner, even a request the Blocked chip lists because
    // one member is blocked (#10150). Rebuilds off the
    // `blocklistVersionProvider` watch above, so unblocking from the kebab (a
    // one-to-one) or a member's profile (a group) brings the composer back,
    // and in a group drops the banner and expands the member's messages.
    final threadWritability = resolveDmThreadWritability(
      participantPubkeys: widget.participantPubkeys,
      isBlockedByUs: blocklistRepository.isBlocked,
    );
    // Whom the viewer blocked in a group: named in the banner above the
    // composer, or in the read-only notice once that is every member.
    final blockedMembers = isGroup
        ? dmThreadBlockedParticipants(
            participantPubkeys: widget.participantPubkeys,
            isBlockedByUs: blocklistRepository.isBlocked,
          )
        : const <String>[];
    final isRetiredModerationThread =
        threadWritability == DmThreadWritability.closedRetired;
    final isUnresolved = threadWritability == DmThreadWritability.unresolved;

    // The other participant's identity, or the room's for a group, for the
    // app bar and the empty state.
    final UserProfile? profile;
    final bool isResolving;
    final bool isDeleted;
    final ModerationPresentation moderation;
    final String conversationDisplayName;
    final bool isIdentityResolving;
    final String visualDisplayName;
    final String? claimedNip05;
    final String handle;

    if (isUnresolved) {
      // Nobody to resolve a profile for: skip every per-pubkey provider watch
      // so an unresolved thread can never send a relay an empty-author filter
      // (#8664, #8677), and show a neutral header instead of a generated
      // identity for the empty pubkey.
      profile = null;
      isResolving = false;
      isDeleted = false;
      moderation = ModerationPresentation.ordinary;
      conversationDisplayName = '';
      isIdentityResolving = false;
      visualDisplayName = '';
      claimedNip05 = null;
      handle = '';
    } else {
      // The member the title names: the counterparty of a one-to-one, and a
      // room's first visible member that is not a moderation key, without
      // Divine's branding (#10151). Sends, blocking and the options sheet
      // still act on `otherPubkey`.
      final named = dmConversationNamedPeer(
        participantPubkeys: widget.participantPubkeys,
        currentUserPubkey: currentPubkey,
        moderationPresentation: ref.watch(
          moderationPresentationResolverProvider,
        ),
        isHidden: blockedReactors.contains,
      );
      final namedPubkey = named.pubkey;
      final profileAsync = ref.watch(fetchUserProfileProvider(namedPubkey));
      profile = profileAsync.asData?.value;
      isResolving = ref.watch(profileIdentityResolvingProvider(namedPubkey));
      // The conversation and its history remain readable — they are the
      // viewer's own copy of messages a NIP-62 vanish cannot retract. Only
      // the header identity changes.
      isDeleted = ref.watch(profileVanishedProvider(namedPubkey));
      moderation = named.moderation;
      final displayName = dmPeerDisplayName(
        context,
        pubkeyHex: namedPubkey,
        isVanished: isDeleted,
        moderation: moderation,
        profile: profile,
        isResolving: isResolving,
        // A note to yourself is named "Me", not with the viewer's own name.
        displayNameOverride:
            isDmNoteToSelf(
              peerPubkeys: widget.participantPubkeys,
              currentUserPubkey: currentPubkey,
            )
            ? dmPeerLabels(context).noteToSelf
            : null,
      );
      conversationDisplayName = dmConversationDisplayTitle(
        context,
        isGroup: isGroup,
        peerName: displayName,
        otherMemberNames: isGroup
            ? watchDmGroupOtherMemberNames(
                context,
                ref.watch,
                peerPubkeys: widget.participantPubkeys,
                namedPubkey: namedPubkey,
                isHidden: blockedReactors.contains,
              )
            : const [],
        subject: subject,
      );
      // Derived from the room title, not the peer name: a titled group
      // resolves without a profile and must not skeleton, while an untitled
      // one is named for its peer and must.
      isIdentityResolving = isResolving && conversationDisplayName.isEmpty;
      visualDisplayName = conversationDisplayName.isEmpty
          ? UserProfile.defaultDisplayNameFor(namedPubkey)
          : conversationDisplayName;
      if (isGroup) {
        // No identity line under a room's name, and none of the per-member
        // lookups that feed one. The profile above is still needed: an
        // untitled room is named for one of its members.
        claimedNip05 = null;
        handle = '';
      } else {
        claimedNip05 = dmPeerHandle(
          isVanished: isDeleted,
          moderation: moderation,
          handle: profile?.shortDisplayNip05,
        );
        final verificationStatus =
            claimedNip05 != null && claimedNip05.isNotEmpty
            ? ref
                  .watch(nip05VerificationProvider(otherPubkey))
                  .whenOrNull(data: (status) => status)
            : null;
        // Counts live in the `profile_statistics` store, not on the profile.
        // `UserProfile.restFollowerCount` reads `rawData['follower_count']`,
        // which only the people-search shape ever writes and which is never
        // persisted to the cache this screen reads — so it was permanently
        // null here and the social-proof fallback never fired (#8403). The
        // repository routes `GET /api/users/{pubkey}`'s `social` block into
        // `profile_statistics` instead. A vanished account takes the branch
        // below and never reaches the resolver; `fetchFreshProfile`
        // short-circuits for it in any case.
        final followerCount = ref
            .watch(userProfileStatsReactiveProvider(otherPubkey))
            .asData
            ?.value
            ?.followers;

        // Prefer the profile's NIP-05 / divine handle when set, otherwise the
        // follow relationship — which tells the viewer which of several
        // same-named people they are messaging, as a truncated npub never
        // did. A former moderation key gets neither: social proof would vouch
        // for a key someone outside the team may hold (#9963).
        handle = isDeleted
            ? context.l10n.inboxConversationDeletedAccountSubtitle
            : moderation == ModerationPresentation.former
            ? ''
            : resolveUserIdentifierLine(
                    l10n: context.l10n,
                    locale: Localizations.localeOf(context).toLanguageTag(),
                    handle: claimedNip05,
                    verificationStatus: verificationStatus,
                    relationship:
                        ref
                            .watch(followRelationshipProvider(otherPubkey))
                            .value ??
                        FollowRelationship.none,
                    followerCount: followerCount,
                  ) ??
                  '';
      }
    }

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => SharedVideoSaveCubit(
            videosRepository: ref.read(videosRepositoryProvider),
            profileRepository: ref.read(profileRepositoryProvider),
            currentPubkey: currentPubkey,
            // The check the shared video's card makes, read when a save
            // starts so a block made since then counts.
            isHidden: (video) {
              final videosRepository = ref.read(videosRepositoryProvider);
              return videosRepository.isBlockedOrSourceHidden(video) ||
                  videosRepository.isVideoKnownDeleted(video);
            },
          ),
        ),
        // The kept videos are the signed-in account's, so the store is looked
        // up when a save starts; the gallery service is account-independent.
        BlocProvider(
          create: (_) => EncryptedVideoSaveCubit(
            resolveStore: () => ref.read(dmVideoStoreProvider),
            gallerySaveService: ref.read(gallerySaveServiceProvider),
          ),
        ),
        const DmClipSaveProvider(),
        // Voice messages play from the signed-in account's kept files, so
        // the store is looked up when one is played. Created with the first
        // voice message shown: a conversation with none makes no player.
        BlocProvider(
          create: (_) => DmVoicePlaybackCubit(
            resolveStore: () => ref.read(dmVideoStoreProvider),
            createPlayer: LocalAudioPlayer.new,
          ),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<SharedVideoSaveCubit, SharedVideoSaveState>(
            listener: _onSharedVideoSaveState,
          ),
          BlocListener<EncryptedVideoSaveCubit, EncryptedVideoSaveState>(
            listenWhen: (previous, current) =>
                previous.status != current.status,
            listener: _onEncryptedVideoSaveState,
          ),
        ],
        child: Scaffold(
          backgroundColor: context.vineColors.surface,
          body: MultiBlocListener(
            listeners: [
              BlocListener<ConversationBloc, ConversationState>(
                // A hard failure is shown on the bubble itself (tap → resend/delete),
                // so this listener only handles the toasts that have no bubble —
                // a policy block, a recipient-less send (#7335), and a partial
                // (self-wrap) delivery — plus a screen-reader announcement (no
                // toast) for hard failures, since the red in-bubble row is silent
                // to assistive tech until focused.
                // Also fire on a sentPartial → sentPartial transition whose rumor-id
                // set changed: with concurrent() sends, a second overlapping partial
                // keeps the same sendStatus and would otherwise never surface its
                // recovery snackbar.
                listenWhen: (previous, current) =>
                    (previous.sendStatus != current.sendStatus ||
                        (current.sendStatus == SendStatus.sentPartial &&
                            previous.lastPartialSend !=
                                current.lastPartialSend)) &&
                    (current.sendStatus == SendStatus.sentPartial ||
                        current.sendStatus == SendStatus.blocked ||
                        current.sendStatus == SendStatus.noRecipient ||
                        current.sendStatus == SendStatus.resendFailed ||
                        current.sendStatus == SendStatus.tooLong ||
                        current.sendStatus == SendStatus.failed),
                listener: _onSendOutcome,
              ),
              BlocListener<ConversationBloc, ConversationState>(
                // A shrink can mean refusal or confirmed delivery. Announce
                // only removed ids whose bubble is still visible as failed;
                // confirmed retractions leave the thread silently.
                listenWhen: (previous, current) {
                  final removed = previous.awaitingRetraction.difference(
                    current.awaitingRetraction,
                  );
                  return current.messages.any(
                    (message) =>
                        removed.contains(message.id) &&
                        message.retractionStatus == DmRetractionStatus.failed,
                  );
                },
                listener: _onRetractionRefused,
              ),
              BlocListener<ConversationBloc, ConversationState>(
                // The line under the bubble changes with no toast, so the
                // announcement is all a screen reader gets.
                listenWhen: (previous, current) =>
                    current.stoppedDeliverySince(previous),
                listener: _onDeliveryStopped,
              ),
              BlocListener<
                ConversationReactionsCubit,
                ConversationReactionsState
              >(
                listenWhen: (previous, current) {
                  return previous.removalRetries != current.removalRetries &&
                      current.removalRetries.values.any(
                        (status) =>
                            status !=
                                ReactionRemovalRetryLocalStatus.retrying &&
                            status != ReactionRemovalRetryLocalStatus.sent,
                      );
                },
                listener: (_, _) => _showSnackbar(
                  context.l10n.dmReactionRemovalRefusedTitle,
                  error: true,
                ),
              ),
              BlocListener<
                ConversationReactionsCubit,
                ConversationReactionsState
              >(
                listenWhen: (previous, current) =>
                    previous.blockedReactionAttempts !=
                    current.blockedReactionAttempts,
                listener: (_, _) => _showSnackbar(
                  context.l10n.dmReactionAddBlockedByRemoval,
                  error: true,
                ),
              ),
            ],
            child: DmSendFlightScope(
              child: Column(
                children: [
                  // Wrap the AppBar + messages region in a Listener so any
                  // tap above the input bar — back button, title, options,
                  // dead space in the messages area, a MessageBubble —
                  // dismisses the keyboard before any navigation or sheet
                  // animation begins. The `_SendBar` is intentionally
                  // OUTSIDE this Listener: wrapping the input would
                  // `unfocus` on pointer-down and race with the TextField's
                  // own focus request, producing a re-focus flicker on
                  // every input tap.
                  //
                  // `Listener` catches pointer-downs without entering the
                  // gesture arena, so descendant tap/long-press recognizers
                  // (MessageBubble.onLongPress, ConversationAppBar's buttons)
                  // still resolve normally afterwards. Matches the pattern
                  // shipped in `comments_list.dart`.
                  Expanded(
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      child: Column(
                        children: [
                          ConversationAppBar(
                            displayName: conversationDisplayName,
                            isResolving: isIdentityResolving,
                            loadingDisplayName: visualDisplayName,
                            handle: handle,
                            onBack: () =>
                                context.safePop(fallback: InboxPage.path),
                            onTitleTap: isGroup
                                ? _openGroupMembers
                                : otherPubkey.isNotEmpty
                                ? () => OtherProfileRouteData(
                                    npub: NostrKeyUtils.encodePubKey(
                                      otherPubkey,
                                    ),
                                  ).push<void>(context)
                                : null,
                            onOptions: otherPubkey.isNotEmpty
                                ? () => _onOptions(
                                    otherPubkey,
                                    // A rename is a message to every member,
                                    // so only a thread open to replies has it.
                                    canRenameGroup:
                                        threadWritability ==
                                        DmThreadWritability.writable,
                                  )
                                : null,
                          ),
                          Expanded(
                            // Force the messages card to fill the available width
                            // regardless of its content. Without this, the empty /
                            // loading state's SingleChildScrollView shrink-wraps the
                            // ClipRRect down to the EmptyConversation column's
                            // intrinsic width and the surface card renders as a
                            // narrow strip; the ListView (with messages) is fine on
                            // its own.
                            //
                            // A sent attachment flies up within the card, behind
                            // the app bar as the bubbles are.
                            child: DmSendFlightBounds(
                              radius: 32,
                              child: SizedBox(
                                width: double.infinity,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(32),
                                  child: ColoredBox(
                                    color:
                                        context.vineColors.surfaceContainerHigh,
                                    child: _ConversationContent(
                                      messageId: widget.messageId,
                                      currentPubkey: currentPubkey,
                                      otherPubkey: otherPubkey,
                                      participantPubkeys:
                                          widget.participantPubkeys,
                                      blockedPubkeys: blockedReactors,
                                      mutedPubkeys: mutedSenders,
                                      displayName: conversationDisplayName,
                                      moderation: moderation,
                                      isResolving: isIdentityResolving,
                                      isUnresolved: isUnresolved,
                                      isGroup: isGroup,
                                      reactionsEnabled:
                                          threadWritability ==
                                          DmThreadWritability.writable,
                                      retractionsEnabled:
                                          !isRetiredModerationThread &&
                                          !isUnresolved,
                                      sendRecoveryEnabled:
                                          threadWritability ==
                                          DmThreadWritability.writable,
                                      everyMemberBlocked:
                                          threadWritability ==
                                          DmThreadWritability.blockedByUs,
                                      isBlockedByUs:
                                          blocklistRepository.isBlocked,
                                      onBlockSender: _onSenderBlockAction,
                                      imageUrl: isDeleted
                                          ? null
                                          : profile?.picture,
                                      nip05: claimedNip05,
                                      onViewProfile: otherPubkey.isNotEmpty
                                          ? () {
                                              final npub =
                                                  NostrKeyUtils.encodePubKey(
                                                    otherPubkey,
                                                  );
                                              runDetached(
                                                OtherProfileRouteData(
                                                  npub: npub,
                                                ).push<void>(context),
                                                'open conversation profile',
                                                logName: 'ConversationView',
                                                category: LogCategory.ui,
                                              );
                                            }
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  switch (threadWritability) {
                    DmThreadWritability.closedRetired => _ClosedThreadNotice(
                      currentPubkey: currentPubkey,
                      isGroup: isGroup,
                    ),
                    DmThreadWritability.blockedByUs =>
                      blockedMembers.isEmpty
                          ? const _BlockedThreadNotice()
                          : _BlockedGroupNotice(blockedPubkeys: blockedMembers),
                    DmThreadWritability.unresolved =>
                      const _UnresolvedThreadNotice(),
                    // One Column whether or not the banner shows, so the
                    // composer keeps its draft when a member is unblocked.
                    DmThreadWritability.writable => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (blockedMembers.isNotEmpty)
                          _BlockedMembersBanner(
                            blockedPubkeys: blockedMembers,
                            onStartChatWithout: currentPubkey.isEmpty
                                ? null
                                : () => _openChatWithoutBlocked(currentPubkey),
                          ),
                        DmTypingIndicatorSlot(
                          conversationId: widget.conversationId,
                          participantPubkeys: widget.participantPubkeys,
                        ),
                        _SendBar(
                          participantPubkeys: widget.participantPubkeys,
                        ),
                      ],
                    ),
                  },
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Opens a chat with the group's members the viewer has not blocked: a new
  /// group, or a one-to-one when one is left (#10150).
  ///
  /// The id is derived from the people, as the inbox derives it, so an
  /// existing thread with them opens rather than a second one.
  void _openChatWithoutBlocked(String currentPubkey) {
    final remaining = dmPeersWithoutBlocked(
      participantPubkeys: widget.participantPubkeys,
      isBlockedByUs: ref.read(contentBlocklistRepositoryProvider).isBlocked,
    );
    runDetached(
      ConversationRouteData(
        id: DmRepository.computeConversationId([currentPubkey, ...remaining]),
        $extra: remaining,
      ).push<void>(context),
      'open DM conversation without blocked members',
      logName: 'ConversationView',
      category: LogCategory.ui,
    );
  }

  Future<void> _onSharedVideoSaveState(
    BuildContext context,
    SharedVideoSaveState state,
  ) async {
    switch (state.status) {
      case SharedVideoSaveStatus.idle:
        return;
      case SharedVideoSaveStatus.resolving:
        _showSnackbar(context.l10n.libraryPreparingVideo, error: false);
        return;
      case SharedVideoSaveStatus.unavailable:
        _showSnackbar(context.l10n.notificationsVideoUnavailable, error: true);
        context.read<SharedVideoSaveCubit>().reset();
        return;
      case SharedVideoSaveStatus.originalReady:
        final video = state.video;
        if (video == null) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        await showSaveOriginalSheet(context: context, video: video);
        if (context.mounted) context.read<SharedVideoSaveCubit>().reset();
        return;
      case SharedVideoSaveStatus.watermarkReady:
        final video = state.video;
        final watermarkText = state.watermarkText;
        if (video == null || watermarkText == null) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        await showWatermarkDownloadSheet(
          context: context,
          video: video,
          watermarkText: watermarkText,
        );
        if (context.mounted) context.read<SharedVideoSaveCubit>().reset();
        return;
    }
  }

  /// Reports the outcome of decrypting an encrypted video DM to the gallery.
  void _onEncryptedVideoSaveState(
    BuildContext context,
    EncryptedVideoSaveState state,
  ) {
    final l10n = context.l10n;
    final destination = GallerySaveService.destinationName;
    switch (state.status) {
      case DmVideoSaveStatus.idle:
        return;
      case DmVideoSaveStatus.saving:
        _showSnackbar(l10n.libraryPreparingVideo, error: false);
      case DmVideoSaveStatus.saved:
        _showSnackbar(
          l10n.libraryClipsSavedToDestination(1, destination),
          error: false,
        );
      case DmVideoSaveStatus.permissionDenied:
        _showSnackbar(
          l10n.libraryGalleryPermissionDenied(destination),
          error: true,
        );
      case DmVideoSaveStatus.failed:
        _showSnackbar(l10n.videoClipSaveFailed, error: true);
    }
  }

  /// Briefly announces an unconfirmed "Delete for everyone" (#8201).
  ///
  /// The durable affordance is the warning beside the visible bubble; this
  /// toast is only immediate feedback and dismisses on the standard timer.
  void _onRetractionRefused(BuildContext context, ConversationState state) {
    _showErrorToastAndAnnounce(context, context.l10n.dmDeleteRefusedMessage);
  }

  /// Announces that a group bubble now reads "Not sent to everyone" (#8180).
  void _onDeliveryStopped(BuildContext context, ConversationState state) {
    runDetached(
      SemanticsService.sendAnnouncement(
        View.of(context),
        context.l10n.dmStatusNotSentToEveryone,
        Directionality.of(context),
      ),
      'announce stopped DM delivery',
      logName: 'ConversationView',
      category: LogCategory.ui,
    );
  }

  void _onSendOutcome(BuildContext context, ConversationState state) {
    final l10n = context.l10n;

    // The send was refused by policy (#176, #6416). No bubble is created for a
    // blocked send, so surface it as a toast (no retry — retrying only re-hits
    // the same block). The reason is re-derived from the peer rather than
    // carried in state: `DmSendPolicyDecision` deliberately does not name it,
    // so that `dm_repository` stays free of Divine's policy semantics.
    if (state.sendStatus == SendStatus.blocked) {
      final message = isRetiredModerationAccount(_otherPubkey)
          ? l10n.dmSendBlockedRetiredMessage
          : l10n.dmSendBlockedMessage;
      _showErrorToastAndAnnounce(context, message);
      return;
    }

    // Nobody to send to (#7335). Like a block, this is refused before a queue
    // row exists, so there is no bubble to carry it — and unlike a block, the
    // thread itself is the broken thing, so the copy points back at the inbox
    // rather than at the peer. No retry action: the bloc guard behind this
    // status is now a backstop rather than a path the UI still reaches —
    // `_SendBar` is built only for a writable thread, which requires
    // participants.
    if (state.sendStatus == SendStatus.noRecipient) {
      final message = l10n.dmSendNoRecipientMessage;
      _showErrorToastAndAnnounce(context, message);
      return;
    }

    // Oversized rumor (#7331). Refused before the enqueue for the same reason
    // as the two above — a hard-failed row would be re-driven by the retry
    // sweep against content that can never succeed — so there is no bubble to
    // carry it. `_SendBar` puts the text back in the composer, and this names
    // the reason so the user knows shortening is the fix.
    if (state.sendStatus == SendStatus.tooLong) {
      _showErrorToastAndAnnounce(context, l10n.dmSendTooLongMessage);
      return;
    }

    // A resend that failed again (#8461). The bubble was already red when the
    // user tapped it, so — unlike the first-send case below — turning it red
    // is not a state change and the tap would otherwise produce no visible
    // result at all. Toast it so the attempt is legible; the bubble stays red
    // and re-tappable, and `resetRetryBudget` has re-armed the sweep.
    if (state.sendStatus == SendStatus.resendFailed) {
      final message = l10n.dmResendFailedMessage;
      _showErrorToastAndAnnounce(context, message);
      return;
    }

    // Hard failure: the red "Not delivered" row on the bubble is the visual
    // affordance, so no toast — but announce it, per `accessibility.md`,
    // because the bubble's state change is silent to assistive tech.
    if (state.sendStatus == SendStatus.failed) {
      runDetached(
        SemanticsService.sendAnnouncement(
          View.of(context),
          l10n.dmSendFailedMessage,
          Directionality.of(context),
        ),
        'announce failed DM send',
        logName: 'ConversationView',
        category: LogCategory.ui,
      );
      return;
    }

    // Partial delivery (#4102): the recipient got the message but our
    // self-addressed wrap didn't land, so it won't sync to our other devices.
    // Not a failure (the bubble shows delivered) — a one-tap self-wrap-only
    // recovery. Hard failures are surfaced on the bubble itself, not here.
    final partialSend = state.lastPartialSend;
    if (partialSend == null) return;

    final message = l10n.dmSendPartialMessage;
    final bloc = context.read<ConversationBloc>();
    final messenger = ScaffoldMessenger.of(context);
    var handled = false;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        DivineSnackbarContainer.snackBar(
          message,
          actionLabel: l10n.dmSendFailedRetry,
          // One-shot + dismiss + closed-bloc guard: the snackbar can outlive
          // the route (and its bloc), and the plain buttons in
          // DivineSnackbarContainer neither auto-dismiss nor debounce.
          onActionPressed: () {
            if (handled || bloc.isClosed) return;
            handled = true;
            messenger.hideCurrentSnackBar();
            bloc.add(
              ConversationSelfWrapRecoveryRequested(
                rumorIds: partialSend.rumorIds,
              ),
            );
          },
        ),
      );
    // Per `accessibility.md`, async visible state changes must announce
    // explicitly — Material's default SnackBar semantics are weaker than the
    // written rule and not guaranteed across platforms.
    runDetached(
      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      ),
      'announce partial DM send',
      logName: 'ConversationView',
      category: LogCategory.ui,
    );
  }
}

/// Shows [message] as an error snackbar and reads it out.
void _showErrorToastAndAnnounce(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(DivineSnackbarContainer.snackBar(message, error: true));
  runDetached(
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    ),
    'announce DM send error',
    logName: 'ConversationView',
    category: LogCategory.ui,
  );
}

/// Renders [MessageInputBar]. Deliberately NOT gated on
/// [ConversationState.sendStatus]: sends are optimistic (the bubble comes
/// from the durable queue row the instant the event is dispatched), and the
/// OK-confirmed publish can legitimately run for tens of seconds on a slow
/// relay or remote signer — freezing the composer for that window swallowed
/// every follow-up message the user tried to type.
///
/// The thread can also send videos, clips, drafts and stickers: they wait in
/// the field, held by a [DmComposerCubit], and go out with the text to the
/// peer, or to every other member of a group.
class _SendBar extends ConsumerWidget {
  const _SendBar({required this.participantPubkeys});

  final List<String> participantPubkeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A thread with nobody to send to gets the text and emoji only; the bloc
    // refuses its sends (`SendStatus.noRecipient`).
    if (participantPubkeys.isEmpty) {
      return _SendBarComposer(participantPubkeys: participantPubkeys);
    }

    final owner = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    final conversation = context.read<ConversationBloc>();
    return BlocProvider<DmComposerCubit>(
      // A new account gets a new composer, so a draft picked under one
      // account is never sent from another. Keyed on the members' text, not
      // the list, which a rebuild may hand over as a new instance.
      key: ValueKey((owner, participantPubkeys.join(','), conversation)),
      create: (_) {
        late final DmComposerCubit composer;
        bool ownsSession() =>
            owner != null &&
            !composer.isClosed &&
            ref.read(nostrSessionProvider).signedInPubkey == owner;

        // Built per send, from what the account has at that moment.
        Future<DraftDmSendOutcome> sendDraft(String draftId, int createdAt) {
          if (!ownsSession()) {
            return Future.value(DraftDmSendOutcome.accountChanged);
          }
          final storage = ref.read(draftStorageServiceProvider);
          final transfer = ref.read(draftTransferServiceProvider);
          final blocklist = ref.read(contentBlocklistRepositoryProvider);
          return DraftDmSender(
            senderPubkey: owner!,
            recipientPubkeys: participantPubkeys,
            conversationId: conversation.conversationId,
            loadDraft: (id) async {
              final draft = await storage.getDraftById(id);
              return draft != null && draft.canPost ? draft : null;
            },
            signDraft: (draft) =>
                transfer.signForTransfer(draft, senderPubkey: owner),
            exportDraft: (draft) async => transfer.exportDraft(
              draft,
              temporaryDirectory: await getTemporaryDirectory(),
            ),
            readCoverBlurhash: transfer.readCoverBlurhash,
            ownsSession: ownsSession,
            sendPolicy: ref.read(dmSendPolicyProvider),
            isBlocked: (pubkey) => blocklist.isBlocked(pubkey.toLowerCase()),
            outbox: ref.read(videoDmOutboxProvider),
          ).send(draftId, createdAt: createdAt);
        }

        return composer = DmComposerCubit(
          sendClips: (clips, createdAt) => conversation.add(
            ConversationClipsSendRequested(
              recipientPubkeys: participantPubkeys,
              clips: clips,
              createdAt: createdAt,
            ),
          ),
          sendVideo: (video, createdAt) => conversation.add(
            ConversationVideoSendRequested(
              recipientPubkeys: participantPubkeys,
              file: video,
              createdAt: createdAt,
            ),
          ),
          sendDraft: sendDraft,
          sendSticker: (sticker, createdAt) {
            final content = DmSticker.fromStickerData(sticker);
            if (content == null) return;
            conversation.add(
              ConversationMessageSent(
                historyMayBeIncomplete:
                    participantPubkeys.length > 1 &&
                    context.read<DmRestoreStatusCubit>().state.mayBeIncomplete,
                recipientPubkeys: participantPubkeys,
                content: DmSticker.contentFor(content.name),
                additionalTags: [
                  DmSticker.emojiTagFor(
                    content.name,
                    animated: content.animated,
                  ),
                ],
                createdAt: createdAt,
              ),
            );
          },
          readFrame: readDmVideoCardFrame,
        );
      },
      child: BlocListener<DmComposerCubit, DmComposerState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          final l10n = context.l10n;
          final message = switch (state.status) {
            DmComposerStatus.draftFailed => l10n.libraryDraftShareFailed,
            DmComposerStatus.draftTooLarge => l10n.libraryDraftShareTooLarge,
            DmComposerStatus.blocked => l10n.dmSendBlockedMessage,
            DmComposerStatus.recipientBlockedByUs => l10n.dmBlockedThreadTitle,
            DmComposerStatus.retiredRecipient =>
              l10n.dmSendBlockedRetiredMessage,
            DmComposerStatus.idle || DmComposerStatus.sending => null,
          };
          if (message != null) _showErrorToastAndAnnounce(context, message);
        },
        child: _SendBarComposer(
          participantPubkeys: participantPubkeys,
          hasComposer: true,
        ),
      ),
    );
  }
}

/// The message field, and when [hasComposer] the buttons that put videos,
/// clips, drafts and stickers in it.
class _SendBarComposer extends ConsumerStatefulWidget {
  const _SendBarComposer({
    required this.participantPubkeys,
    this.hasComposer = false,
  });

  final List<String> participantPubkeys;

  /// Whether attachments can be sent; a [DmComposerCubit] is then above.
  final bool hasComposer;

  @override
  ConsumerState<_SendBarComposer> createState() => _SendBarComposerState();
}

class _SendBarComposerState extends ConsumerState<_SendBarComposer> {
  final _controller = TextEditingController();

  SocialDraft? _socialDraft;

  static bool _hasQueuedClipWeekInvite(ConversationState thread) {
    final persistedIds = {for (final m in thread.messages) m.id};
    for (final row in thread.pendingOutgoing) {
      if (row.recipientWrapStatus != OutgoingWrapStatus.pending &&
          row.recipientWrapStatus != OutgoingWrapStatus.failed) {
        continue;
      }
      if (persistedIds.contains(row.rumorId)) continue;
      try {
        final decoded = jsonDecode(row.rumorEventJson);
        if (decoded is! Map<String, dynamic>) continue;
        final tags = decoded['tags'];
        if (tags is! List) continue;
        final hasInviteTag = tags.any(
          (tag) =>
              tag is List &&
              tag.length == 2 &&
              tag[0] == weekTag &&
              tag[1] == 'invite',
        );
        if (hasInviteTag) return true;
      } on FormatException {
        continue;
      }
    }
    return false;
  }

  Map<String, SocialDraft> _socialChoices() {
    final owner = ref.read(nostrSessionProvider).signedInPubkey;
    if (owner == null ||
        widget.participantPubkeys.length != 1 ||
        !widget.hasComposer) {
      return {};
    }
    final thread = context.read<ConversationBloc>().state;
    final composer = context.read<DmComposerCubit>().state;
    return socialDrafts(
      l10n: context.l10n,
      owner: owner,
      recipients: widget.participantPubkeys,
      hidden: ref
          .read(contentBlocklistRepositoryProvider)
          .isHiddenFromDmsForAccount(owner, widget.participantPubkeys.single),
      ready:
          thread.status == ConversationStatus.loaded &&
          thread.sendStatus != SendStatus.sending &&
          !thread.pendingOutgoing.any(
            (row) => row.recipientWrapStatus == OutgoingWrapStatus.pending,
          ) &&
          composer.attachments.isEmpty &&
          !composer.isSending &&
          !context.read<DmRestoreStatusCubit>().state.mayBeIncomplete,
      messages: thread.messages,
      now: DateTime.now(),
      allowInvite: !_hasQueuedClipWeekInvite(thread),
    );
  }

  Future<void> _onSocial() async {
    final choices = _socialChoices();
    if (choices.isEmpty || _controller.text.isNotEmpty) {
      _showErrorToastAndAnnounce(
        context,
        choices.isEmpty ? context.l10n.dmWeekClosed : context.l10n.dmWeekStale,
      );
      return;
    }
    final choice = await context.showVideoPausingSelectionMenu(
      title: Text(context.l10n.dmWatchTogether),
      options: [
        for (final label in choices.keys)
          VineBottomSheetSelectionOptionData(label: label, value: label),
      ],
    );
    if (!mounted || choice == null || _controller.text.isNotEmpty) return;
    final draft = choices[choice];
    if (draft == null || !_socialChoices().containsValue(draft)) return;
    _socialDraft = draft;
    // Choosing a draft isn't typing and never sends a typing indicator.
    _previousText = draft.text;
    _controller.value = TextEditingValue(
      text: draft.text,
      selection: TextSelection.collapsed(offset: draft.text.length),
    );
  }

  /// The text last sent, put back if the send is refused as too long.
  String? _lastSubmitted;

  /// The composer text the last change was compared against.
  String _previousText = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onComposerChanged);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onComposerChanged)
      ..dispose();
    super.dispose();
  }

  void _onComposerChanged() {
    final current = _controller.text;
    if (current != _socialDraft?.text) _socialDraft = null;
    final typed = isTypingInput(previous: _previousText, current: current);
    _previousText = current;
    // Only a 1:1 chat signals. In a group every keystroke would become the
    // bloc's last event, the one a crash report names.
    if (!typed || widget.participantPubkeys.length != 1) return;
    context.read<ConversationBloc>().add(
      ConversationComposerTyped(recipientPubkeys: widget.participantPubkeys),
    );
  }

  /// Records clips with the camera and puts them in the field.
  Future<void> _onRecord() async {
    final clips = await ref.read(dmClipRecorderProvider)(context, ref);
    if (clips == null || clips.isEmpty || !mounted) return;
    context.read<DmComposerCubit>().addClips(clips);
  }

  /// Picks clips from the library and puts them in the field.
  Future<void> _onPickClips() async {
    final clips = await ref.read(dmClipPickerProvider)(context);
    if (clips == null || clips.isEmpty || !mounted) return;
    context.read<DmComposerCubit>().addClips(clips);
  }

  /// Picks a video from the gallery and puts it in the field.
  ///
  /// The keyboard goes away first. On iOS 27 the system picker brings back on
  /// closing a keyboard that no longer belongs to the field, which nothing in
  /// the app can put away, and it stays over the sheets opened after it.
  Future<void> _onPickVideo() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final XFile? picked;
    try {
      picked = await ref
          .read(dmVideoPickerProvider)
          .pickVideo(source: ImageSource.gallery);
    } catch (error, stackTrace) {
      Log.error(
        'Picking a video to attach to a DM failed',
        name: 'ConversationView',
        category: LogCategory.ui,
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    if (picked == null || !mounted) return;
    await context.read<DmComposerCubit>().addGalleryVideo(File(picked.path));
  }

  /// Picks one of the person's drafts and puts it in the field.
  Future<void> _onPickDraft() async {
    final draft = await ref.read(dmDraftPickerProvider)(context, ref);
    if (draft == null || !mounted) return;
    context.read<DmComposerCubit>().addDraft(draft);
  }

  /// Picks a Divine sticker and puts it in the field.
  Future<void> _onPickSticker() async {
    final sticker = await ref.read(dmStickerPickerProvider)(context);
    if (sticker == null || !mounted) return;
    // Only the bundled Divine set has a public copy other clients can show.
    if (DmSticker.fromAssetPath(sticker.assetPath) == null) return;
    context.read<DmComposerCubit>().addSticker(sticker);
  }

  /// Sends what waits in the field, then the text. The text stays when an
  /// attachment cannot go, so nothing is sent out of order.
  ///
  /// The first clips or draft sent are held for a notice saying what the
  /// recipient can do with them, and stay in the field if it is dismissed.
  Future<void> _send(String text) async {
    final draft = _socialDraft;
    if (draft != null &&
        (draft.text != text || !_socialChoices().containsValue(draft))) {
      _showErrorToastAndAnnounce(context, context.l10n.dmWeekStale);
      return;
    }
    final composer = widget.hasComposer
        ? context.read<DmComposerCubit>()
        : null;
    // The text goes a second after the last attachment sent with it, so every
    // phone shows it below them, as the field did.
    int? textCreatedAt;
    if (composer != null) {
      final waiting = composer.state;
      final confirmed = await confirmDmShareNotices(
        context,
        ref.read(sharedPreferencesProvider),
        sendsClips: waiting.hasClips,
        sendsDrafts: waiting.hasDrafts,
      );
      if (!confirmed || !mounted) return;
      final attachmentCount = composer.state.attachments.length;
      final createdAt = _unixNow();
      if (!await composer.send(createdAt: createdAt)) return;
      if (attachmentCount > 0) textCreatedAt = createdAt + attachmentCount;
    }
    if (!mounted || text.isEmpty) return;
    if (draft != null &&
        (_socialDraft != draft || !_socialChoices().containsValue(draft))) {
      _showErrorToastAndAnnounce(context, context.l10n.dmWeekStale);
      return;
    }
    _lastSubmitted = text;
    _controller.clear();
    DmSendFlightScope.maybeOf(
      context,
    )?.launch(key: DmSendFlightKeys.message(text));
    context.read<ConversationBloc>().add(
      ConversationMessageSent(
        historyMayBeIncomplete:
            widget.participantPubkeys.length > 1 &&
            context.read<DmRestoreStatusCubit>().state.mayBeIncomplete,
        recipientPubkeys: widget.participantPubkeys,
        content: text,
        additionalTags: [
          if (draft?.action case final String action)
            [weekTag, action, ?draft?.invitation],
        ],
        createdAt: textCreatedAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final withAttachments = widget.hasComposer;
    final offersClips = ClipProvenanceVerifier.isSupportedPlatform;
    final (hasAttachments, sending) = withAttachments
        ? context.select(
            (DmComposerCubit composer) => (
              composer.state.attachments.isNotEmpty,
              composer.state.isSending,
            ),
          )
        : (false, false);

    // An oversized rumor is refused before the enqueue, so it leaves no queue
    // row and no bubble to carry the failure (#7331). The bar has already
    // cleared itself by then, so put the text back: it is the only copy the
    // user has, and the fix they need is to shorten it.
    return BlocListener<ConversationBloc, ConversationState>(
      listenWhen: (previous, current) =>
          previous.sendStatus != current.sendStatus &&
          current.sendStatus == SendStatus.tooLong,
      listener: (context, state) {
        final rejected = _lastSubmitted;
        if (rejected == null || _controller.text.isNotEmpty) return;
        // Putting the message back is not the person typing.
        _previousText = rejected;
        _controller.value = TextEditingValue(
          text: rejected,
          selection: TextSelection.collapsed(offset: rejected.length),
        );
      },
      child: MessageInputBar(
        controller: _controller,
        // Cleared once the attachments ahead of the text are queued.
        clearOnSend: false,
        attachments: withAttachments ? const DmComposerAttachments() : null,
        canSendWithoutText: hasAttachments,
        sending: sending,
        onSend: (text) => runDetached(
          _send(text),
          'send DM composer',
          logName: 'ConversationView',
          category: LogCategory.ui,
        ),
        actions: [
          if (socialPreview &&
              withAttachments &&
              widget.participantPubkeys.length == 1 &&
              !sending &&
              !hasAttachments)
            MessageInputButtonAction(
              icon: DivineIconName.users,
              semanticLabel: l10n.dmWatchTogether,
              semanticIdentifier: 'dm_composer_together_button',
              onPressed: _onSocial,
            ),
          if (withAttachments && offersClips)
            MessageInputButtonAction(
              icon: DivineIconName.videoCamera,
              semanticLabel: l10n.dmAttachRecordVideo,
              semanticIdentifier: 'dm_composer_record_button',
              onPressed: _onRecord,
            ),
          if (withAttachments && offersClips)
            MessageInputButtonAction(
              icon: DivineIconName.play,
              semanticLabel: l10n.dmAttachClipFromLibrary,
              semanticIdentifier: 'dm_composer_clips_button',
              onPressed: _onPickClips,
            ),
          if (withAttachments)
            MessageInputButtonAction(
              icon: DivineIconName.image,
              semanticLabel: l10n.dmAttachVideoFromGallery,
              semanticIdentifier: 'dm_composer_gallery_button',
              onPressed: _onPickVideo,
            ),
          if (withAttachments)
            MessageInputButtonAction(
              icon: DivineIconName.sticker,
              semanticLabel: l10n.dmAttachSticker,
              semanticIdentifier: 'dm_composer_sticker_button',
              onPressed: _onPickSticker,
            ),
          if (withAttachments && !kIsWeb)
            MessageInputButtonAction(
              icon: DivineIconName.videoDraft,
              semanticLabel: l10n.dmAttachDraftFromLibrary,
              semanticIdentifier: 'dm_composer_drafts_button',
              onPressed: _onPickDraft,
            ),
          // Last, beside send: the field's own action rather than a source
          // of something to attach.
          const MessageInputEmojiAction(),
        ],
      ),
    );
  }
}

/// Takes the composer's place in a thread keyed on a retired moderation
/// account, and offers the current one instead (#6416).
///
/// Nothing has read those keys since the rotation, so the composer was a silent
/// dead end: the gift wrap published, the bubble turned green, and the message
/// reached nobody. Worst on an enforcement notice, whose own copy invites a
/// reply as the appeal channel.
///
/// Replaces [MessageInputBar] rather than disabling it. `MessageInputBar` has
/// no disabled state, and adding one would leave a focusable text field that
/// still reads as "maybe this works".
///
/// A room that includes such a key is closed too, because a room send is
/// refused whole when any member is. It keeps only the closed line: the reason
/// and the way out describe Divine Moderation's move, and a room's members are
/// whoever its author listed (#10151).
class _ClosedThreadNotice extends StatelessWidget {
  const _ClosedThreadNotice({
    required this.currentPubkey,
    required this.isGroup,
  });

  final String currentPubkey;
  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return _ComposerSlotNotice(
      children: [
        Text(
          l10n.dmRetiredThreadClosedTitle,
          style: VineTheme.titleSmallFont(
            color: context.vineColors.primaryText,
          ),
        ),
        if (!isGroup) ...[
          Text(
            l10n.dmRetiredThreadClosedBody,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.onSurfaceVariant,
            ),
          ),
          DivineButton(
            label: l10n.dmRetiredThreadOpenSupport,
            type: DivineButtonType.secondary,
            expanded: true,
            onPressed: currentPubkey.isEmpty
                ? null
                : () => _openCurrentSupportThread(context),
          ),
        ],
      ],
    );
  }

  /// Opens the live moderation thread, replacing this route rather than
  /// stacking on it — backing out of the destination should reach the inbox,
  /// not return the user to the dead thread they were just moved off.
  ///
  /// The id is derived rather than looked up, so this works even when no
  /// current-key thread exists yet: `ConversationPage` renders an empty thread,
  /// which is the same state the pinned inbox row opens.
  void _openCurrentSupportThread(BuildContext context) {
    ConversationRouteData(
      id: DmRepository.computeConversationId([
        currentPubkey,
        kModerationPubkeyHex,
      ]),
      $extra: const [kModerationPubkeyHex],
    ).pushReplacement(context);
  }
}

/// Takes the composer's place in a thread with an account the viewer blocked
/// (#7025).
///
/// The thread is reachable from the inbox's Blocked chip so the viewer can
/// read — and screenshot — what was already sent to them without lifting the
/// block, which would re-expose them to the person they blocked. The block is
/// still in force, so there is nothing to compose with.
///
/// Replaces [MessageInputBar] rather than disabling it, for the same reason
/// [_ClosedThreadNotice] does: the input has no disabled state, and a
/// focusable text field reads as "maybe this works".
///
/// Carries no action of its own — unblocking is in the app bar's more-sheet,
/// and that is the deliberate route back to replying.
class _BlockedThreadNotice extends StatelessWidget {
  const _BlockedThreadNotice();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _ReadOnlyThreadNotice(
      title: l10n.dmBlockedThreadTitle,
      body: l10n.dmBlockedThreadBody,
    );
  }
}

/// [_BlockedThreadNotice] for a group with every member blocked (#10150).
///
/// A group's sheet has no Unblock, so this notice says how many members were
/// blocked, and that each is unblocked from their own profile.
class _BlockedGroupNotice extends ConsumerWidget {
  const _BlockedGroupNotice({required this.blockedPubkeys});

  final List<String> blockedPubkeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ReadOnlyThreadNotice(
      title: _blockedMembersTitle(context, ref, blockedPubkeys),
      body: context.l10n.dmBlockedGroupThreadBody,
    );
  }
}

/// Sits above the composer in a group where the viewer blocked some members
/// but not all (#10150).
///
/// The group stays writable, and every message is encrypted to every member,
/// so the blocked people still receive what the viewer sends. The banner says
/// so, and offers a chat with everyone else instead.
class _BlockedMembersBanner extends ConsumerWidget {
  const _BlockedMembersBanner({
    required this.blockedPubkeys,
    required this.onStartChatWithout,
  });

  final List<String> blockedPubkeys;
  final VoidCallback? onStartChatWithout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Picks one person or several in languages that tell them apart.
    final blockedCount = blockedPubkeys.length;
    // No bottom safe-area inset: the composer sits below and carries it.
    return Container(
      color: context.vineColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            _blockedMembersTitle(context, ref, blockedPubkeys),
            style: VineTheme.titleSmallFont(
              color: context.vineColors.primaryText,
            ),
          ),
          Text(
            l10n.dmBlockedGroupMembersBannerBody(blockedCount),
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.onSurfaceVariant,
            ),
          ),
          DivineButton(
            label: l10n.dmStartChatWithoutBlockedAction(blockedCount),
            type: DivineButtonType.secondary,
            size: DivineButtonSize.small,
            // A long translation wraps instead of losing "without them".
            maxLines: 2,
            onPressed: onStartChatWithout,
          ),
        ],
      ),
    );
  }
}

/// Says whom the viewer blocked in a group: the member when there is one,
/// otherwise how many.
///
/// Falls back to the count while the one name is loading, so a generated
/// placeholder never stands in for the person who was blocked, and for a
/// deleted account, which has no name to give.
String _blockedMembersTitle(
  BuildContext context,
  WidgetRef ref,
  List<String> blockedPubkeys,
) {
  final l10n = context.l10n;
  final count = l10n.dmBlockedGroupMembersTitle(blockedPubkeys.length);
  if (blockedPubkeys case [final pubkey]) {
    if (ref.watch(profileVanishedProvider(pubkey))) return count;
    final name = dmPeerDisplayName(
      context,
      pubkeyHex: pubkey,
      isVanished: false,
      moderation: ref.watch(moderationPresentationProvider(pubkey)),
      profile: ref.watch(fetchUserProfileProvider(pubkey)).asData?.value,
      isResolving: ref.watch(profileIdentityResolvingProvider(pubkey)),
    );
    return name.isEmpty ? count : l10n.dmBlockedGroupMemberTitle(name);
  }
  return count;
}

/// Takes the composer's place in a thread whose participants could not be
/// resolved (#8664, #8677).
///
/// `ConversationParticipantsCubit` emits an empty participant list when the
/// conversation row has no stored counterparty yet or the read failed, and
/// `resolveDmThreadWritability` treats that as
/// `DmThreadWritability.unresolved`. There is nobody left to address, so
/// leaving the composer up would silently address no one; hiding it with no
/// explanation would read as a stuck loading state instead.
///
/// Replaces [MessageInputBar] rather than disabling it, for the same reason
/// [_ClosedThreadNotice] does: the input has no disabled state, and a
/// focusable text field reads as "maybe this works".
///
/// Carries no action of its own — the fix is leaving and reopening the
/// conversation, which the back button already offers.
class _UnresolvedThreadNotice extends StatelessWidget {
  const _UnresolvedThreadNotice();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _ReadOnlyThreadNotice(
      title: l10n.dmUnresolvedThreadTitle,
      body: l10n.dmUnresolvedThreadBody,
    );
  }
}

/// Shared read-only composer-slot layout for [_BlockedThreadNotice],
/// [_BlockedGroupNotice] and [_UnresolvedThreadNotice].
///
/// Drawn in [_ComposerSlotNotice], so it keeps the composer's slot geometry.
/// A group with only some members blocked keeps the composer, with
/// [_BlockedMembersBanner] above it instead.
class _ReadOnlyThreadNotice extends StatelessWidget {
  const _ReadOnlyThreadNotice({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return _ComposerSlotNotice(
      children: [
        Text(
          title,
          style: VineTheme.titleSmallFont(
            color: context.vineColors.primaryText,
          ),
        ),
        Text(
          body,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// The most of the screen's height a composer-slot notice's content may take.
///
/// The notices grow with the text, and the thread above them is what gives
/// way: at the largest text sizes they pushed the header and the messages off
/// screen (#11005). Past this share the notice scrolls instead.
const double _composerSlotNoticeMaxHeightFactor = 0.4;

/// The frame every notice that replaces [MessageInputBar] shares.
///
/// Matches the composer's slot geometry so swapping the composer for a notice
/// does not shift the layout, and caps the content's height so the notice can
/// never crowd out the thread it closes.
class _ComposerSlotNotice extends StatelessWidget {
  const _ComposerSlotNotice({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.vineColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(context).height *
                _composerSlotNoticeMaxHeightFactor,
          ),
          child: SingleChildScrollView(
            // The thread above owns the route's primary scroll controller;
            // sharing it would make keyboard scrolling throw.
            primary: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// Selects status, messages and pending video sends from the bloc and
/// switches between loading, error, empty, and message-list states.
class _ConversationContent extends StatelessWidget {
  final String? messageId;
  const _ConversationContent({
    required this.messageId,
    required this.currentPubkey,
    required this.otherPubkey,
    required this.participantPubkeys,
    required this.blockedPubkeys,
    required this.mutedPubkeys,
    required this.displayName,
    required this.moderation,
    required this.isResolving,
    required this.isUnresolved,
    required this.isGroup,
    required this.reactionsEnabled,
    required this.retractionsEnabled,
    required this.sendRecoveryEnabled,
    required this.everyMemberBlocked,
    required this.isBlockedByUs,
    required this.onBlockSender,
    this.imageUrl,
    this.nip05,
    this.onViewProfile,
  });

  final String currentPubkey;
  final String otherPubkey;
  final List<String> participantPubkeys;

  /// Effective block/mute set; reactions from these pubkeys are hidden.
  final Set<String> blockedPubkeys;

  /// The part of [blockedPubkeys] the user muted rather than blocked.
  final Set<String> mutedPubkeys;
  final String displayName;

  /// How the counterparty is presented; the empty state's artwork follows it
  /// so it cannot present a key more officially than [displayName] does.
  final ModerationPresentation moderation;
  final bool isResolving;

  /// Whether the thread's participants could not be resolved (#8664, #8677).
  ///
  /// An empty message list renders nothing here rather than a peer card for
  /// the empty pubkey — [_UnresolvedThreadNotice] in the composer slot is the
  /// only explanation shown.
  final bool isUnresolved;

  /// Whether the thread is a group, whose empty state is the room's card:
  /// the first member's [imageUrl], [nip05] and [onViewProfile] are not shown
  /// on it.
  final bool isGroup;
  final bool reactionsEnabled;

  /// Whether the viewer may retract something already delivered here.
  final bool retractionsEnabled;

  /// Whether tapping a failed own bubble may offer to resend it.
  final bool sendRecoveryEnabled;

  /// Whether the viewer blocked every member, which shows a group's messages
  /// in full like a blocked one-to-one (#10150).
  final bool everyMemberBlocked;

  /// Whether the viewer explicitly blocked a pubkey; a mute alone does not.
  final bool Function(String pubkey) isBlockedByUs;

  /// Blocks or unblocks the member who sent a group message, once confirmed.
  final Future<void> Function(String pubkey, SenderBlockOption sender)
  onBlockSender;
  final String? imageUrl;
  final String? nip05;
  final VoidCallback? onViewProfile;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      ConversationBloc,
      ConversationState,
      ({
        ConversationStatus status,
        List<DmMessage> messages,
        _PendingVideoSends videoSends,
      })
    >(
      selector: (state) => (
        status: state.status,
        messages: state.displayedMessages,
        videoSends: _PendingVideoSends(state.displayedVideoSlots),
      ),
      builder: (context, selected) {
        return switch (selected.status) {
          ConversationStatus.initial || ConversationStatus.loading => Center(
            child: DivineCircularProgressIndicator(
              color: context.vineColors.accentPositive,
            ),
          ),
          ConversationStatus.error => Center(
            child: Text(
              context.l10n.dmConversationLoadError,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.onSurfaceMuted,
              ),
            ),
          ),
          ConversationStatus.loaded =>
            messageId == null &&
                    selected.messages.isEmpty &&
                    selected.videoSends.slots.isEmpty
                ? (isUnresolved
                      ? const SizedBox.shrink()
                      : EmptyConversation(
                          displayName: isResolving
                              ? UserProfile.defaultDisplayNameFor(otherPubkey)
                              : displayName,
                          pubkey: otherPubkey,
                          moderation: moderation,
                          imageUrl: imageUrl,
                          nip05: nip05,
                          onViewProfile: onViewProfile,
                          isGroup: isGroup,
                          memberPubkeys: participantPubkeys,
                          isIdentityResolving: isResolving,
                          mayBeIncomplete: context
                              .select<DmRestoreStatusCubit, bool>(
                                (cubit) => cubit.state.mayBeIncomplete,
                              ),
                        ))
                : DmLeavingMessages(
                    messages: selected.messages,
                    builder: (_, messages, leaving) => _MessageList(
                      messageId: messageId,
                      messages: messages,
                      leaving: leaving,
                      pendingVideoSlots: selected.videoSends.slots,
                      currentPubkey: currentPubkey,
                      participantPubkeys: participantPubkeys,
                      blockedPubkeys: blockedPubkeys,
                      mutedPubkeys: mutedPubkeys,
                      senderDisplayName: displayName,
                      reactionsEnabled: reactionsEnabled,
                      retractionsEnabled: retractionsEnabled,
                      sendRecoveryEnabled: sendRecoveryEnabled,
                      everyMemberBlocked: everyMemberBlocked,
                      isBlockedByUs: isBlockedByUs,
                      onBlockSender: onBlockSender,
                    ),
                  ),
        };
      },
    );
  }
}

/// The pending video bubbles a thread shows, compared by contents.
///
/// [ConversationState.displayedVideoSlots] builds a fresh list on every read,
/// so selecting it bare would rebuild the thread on every emit.
class _PendingVideoSends extends Equatable {
  const _PendingVideoSends(this.slots);

  final List<PendingVideoSlot> slots;

  @override
  List<Object?> get props => [slots];
}

/// The video reference to render as a compact quoted preview above a reply's
/// text: the parent shared-reel's video (resolved via `replyToId` from
/// [messagesById]), falling back to the reply's own self-carried citation when
/// the parent isn't in the local store (cross-device / reinstall). A file that
/// cites a video quotes it too, reply or not. Returns `null` for any other
/// [message] that is not a reply.
@visibleForTesting
DmSharedVideoRef? resolveQuotedVideoRef(
  DmMessage message,
  Map<String, DmMessage> messagesById,
) {
  final replyToId = message.replyToId;
  if (replyToId == null) {
    return message.isFileMessage ? message.sharedVideoRef : null;
  }
  return messagesById[replyToId]?.sharedVideoRef ?? message.sharedVideoRef;
}

/// The video reference to render as [message]'s own full share card: its
/// `sharedVideoRef` only when it is NOT a reply or a file. Those render a
/// compact quote (via [resolveQuotedVideoRef]) instead of the full card, so
/// this returns `null` for them to keep the two paths mutually exclusive.
@visibleForTesting
DmSharedVideoRef? resolveOwnShareVideoRef(DmMessage message) =>
    message.replyToId == null && !message.isFileMessage
    ? message.sharedVideoRef
    : null;

/// Whether [message] shows on its own rather than as a bubble in a run: a
/// sticker, or a video or draft card, as [MessageBubble] draws it.
bool _standsAlone(DmMessage message) {
  final file = message.fileMetadata;
  if (file?.isVideo == true || file?.isEditableDraft == true) return true;
  // Its sender picks its address, which must not make it a video card.
  if (message.isFileMessage) return false;
  if (DmSticker.of(message) != null) return true;
  // Read as the bubble reads it, from the part it shows first.
  final shown = sliceDmDisplayText(message.content, dmInitialDisplayCodeUnits);
  return resolveDmVideoTarget(
        content: shown.text,
        sharedVideoRef: resolveOwnShareVideoRef(message),
        contentIsTruncated: shown.hasMore,
      ) !=
      null;
}

/// Now, in Unix seconds, as messages are dated.
int _unixNow() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

/// The list key of [entry]'s pending bubble; prefixed so it can never match
/// a message id.
String _pendingVideoKey(OutgoingVideoDm entry) => 'pending-video-${entry.id}';

/// The emoji a double-tap-to-like publishes: the ❤️ that heads the DM quick
/// reaction row ([kDefaultDmReactionEmojis]), reused verbatim so a double-tap
/// and a picker ❤️ collapse to one reaction instead of two distinct rows
/// (there is no emoji normalization on the reaction path).
final String _doubleTapLikeEmoji = kDefaultDmReactionEmojis.first;

class _MessageList extends StatelessWidget {
  final String? messageId;
  const _MessageList({
    required this.messageId,
    required this.messages,
    required this.leaving,
    required this.pendingVideoSlots,
    required this.currentPubkey,
    required this.participantPubkeys,
    required this.blockedPubkeys,
    required this.mutedPubkeys,
    required this.senderDisplayName,
    required this.reactionsEnabled,
    required this.retractionsEnabled,
    required this.sendRecoveryEnabled,
    required this.everyMemberBlocked,
    required this.isBlockedByUs,
    required this.onBlockSender,
  });

  final List<DmMessage> messages;

  /// The [messages] on their way out of the thread, by id, with how far each
  /// is still there.
  final Map<String, Animation<double>> leaving;

  /// Outgoing videos that have not landed as a message row yet, from the
  /// newest end, each above the messages that came after it stopped.
  final List<PendingVideoSlot> pendingVideoSlots;
  final String currentPubkey;
  final List<String> participantPubkeys;

  /// Effective block/mute set; reactions from these pubkeys are hidden, and
  /// in a group their messages collapse behind Show unless
  /// [everyMemberBlocked] (#10150).
  final Set<String> blockedPubkeys;

  /// The part of [blockedPubkeys] the user muted rather than blocked.
  final Set<String> mutedPubkeys;
  final String senderDisplayName;
  final bool reactionsEnabled;

  /// Whether the viewer may retract something this thread already delivered:
  /// "Delete for everyone" on an own bubble, and "Remove" on an own reaction
  /// in the reactions detail sheet.
  ///
  /// False on a retired moderation thread, and false while a thread's
  /// participants cannot be resolved (`DmThreadWritability.unresolved`),
  /// where there is no participant to notify at all. Both retractions
  /// publish a NIP-09 kind-5 through the same send path the composer uses,
  /// so `DmSendPolicy` refuses them for a retired recipient — but each one
  /// has *already* dropped the local row by then, so the message or
  /// reaction disappears for the viewer while the copy the recipient
  /// received before the rotation stays exactly where it was. A button
  /// reading "Delete for everyone" that deletes for one person is the same
  /// false success `[_ClosedThreadNotice]` removes the composer to avoid.
  ///
  /// Only the write goes. The bubble, the pill, and the detail sheet all stay
  /// readable — a closed thread is an archive, and the viewer keeps their own
  /// copy of an enforcement notice either way.
  final bool retractionsEnabled;

  /// Whether tapping a failed own bubble may offer to resend it (#7025).
  ///
  /// False in a thread with an account the viewer blocked, on a retired
  /// moderation thread, and while a thread's participants cannot be resolved
  /// (`DmThreadWritability.unresolved`) — a resend needs a recipient the
  /// unresolved state does not have. Removing the composer is not enough on
  /// its own: a message that hard-failed before the block or rotation is
  /// still on screen as a red bubble, and its tap opens a recovery sheet
  /// whose primary action republishes the rumor. On a blocked thread that
  /// delivers a DM to the account the viewer blocked, from the one screen
  /// built to make that impossible. On a retired thread the send policy
  /// refuses the kind-14, so the resend is a dead affordance either way.
  ///
  /// This flag removes the affordance only — the bubble itself stays rendered,
  /// so the evidence is intact and nothing is force-deleted here. On a blocked
  /// thread that holds end to end, and unblocking restores the sheet along with
  /// the composer. On a retired thread a terminal queue state preserves the
  /// bubble without exposing a retry action.
  ///
  /// This closes the user-initiated path. The background retries cannot
  /// deliver either: blocking withholds the thread's queued sends, which keep
  /// only the sender's own copy owed, and stops its queued reactions (#8353).
  final bool sendRecoveryEnabled;

  /// Whether the viewer blocked every member. The thread is then read-only
  /// like a blocked one-to-one, so nothing collapses (#10150, #7025).
  final bool everyMemberBlocked;

  /// Whether the viewer explicitly blocked a pubkey; a mute alone does not.
  final bool Function(String pubkey) isBlockedByUs;

  /// Blocks or unblocks the member who sent a group message, once confirmed.
  final Future<void> Function(String pubkey, SenderBlockOption sender)
  onBlockSender;

  // participantPubkeys excludes self, so a length > 1 is a group.
  bool get _isGroup => participantPubkeys.length > 1;

  /// The block row a received group message offers for its sender.
  ///
  /// Null in a one-to-one, which a block closes as a whole, on the viewer's
  /// own message, and on a message with no sender. [author] names the sender;
  /// [build] resolves it for every other message.
  SenderBlockOption? _senderBlockFor(
    BuildContext context,
    DmMessage message, {
    required bool isSent,
    required DmPeerNameResolution? author,
  }) {
    if (!_isGroup || isSent || message.senderPubkey.isEmpty) return null;
    final name = author?.name ?? '';
    return SenderBlockOption(
      displayName: name.isEmpty ? context.l10n.profileUserFallback : name,
      isBlocked: isBlockedByUs(message.senderPubkey),
      isVanished: author?.isVanished ?? false,
    );
  }

  Future<void> _onMessageLongPress(
    BuildContext context,
    DmMessage message,
    bool isSent,
    DmDeliveryStatus deliveryStatus,
    DmRetractionStatus retractionStatus,
    bool isPersisted,
    DmPeerNameResolution? author,
  ) async {
    final text = message.readableText;
    // The sender of a file picks its address, which must not pass for a share.
    final videoTarget = message.isFileMessage
        ? null
        : resolveDmVideoTarget(
            content: StringUtils.sanitizeUtf16(message.content),
            sharedVideoRef: resolveOwnShareVideoRef(message),
          );
    // Reaction picker hidden on failed-send own DMs and messages whose
    // retraction is unresolved — reacting to a message the recipient may not
    // have is meaningless (#4633 round 25, #8201).
    // A failed bubble's resend/delete affordance lives on a single TAP
    // (see [_onFailedMessageTap]), not this long-press menu.
    final showPicker =
        reactionsEnabled &&
        retractionStatus == DmRetractionStatus.none &&
        !(isSent &&
            (deliveryStatus == DmDeliveryStatus.failed ||
                deliveryStatus == DmDeliveryStatus.blocked ||
                deliveryStatus == DmDeliveryStatus.notSent));
    // Offered for every received encrypted video, not only tagged clips:
    // the tag is sender-asserted, and the C2PA check decides admission.
    final canAddToClips =
        !isSent &&
        message.fileMetadata?.isVideo == true &&
        ClipProvenanceVerifier.isSupportedPlatform;
    final senderBlock = _senderBlockFor(
      context,
      message,
      isSent: isSent,
      author: author,
    );
    final result = await ReactionPickerOverlay.show(
      context: context,
      isSent: isSent,
      isVideoShare: videoTarget != null,
      isEncryptedVideo: message.fileMetadata?.isVideo == true,
      isEditableDraft: message.fileMetadata?.isEditableDraft == true,
      isSticker: DmSticker.of(message) != null,
      hasText: text != null,
      canAddToClips: canAddToClips,
      senderBlock: senderBlock,
      showPicker: showPicker,
      showDelete:
          (retractionsEnabled || !isPersisted) &&
          retractionStatus == DmRetractionStatus.none,
      showReport: !isCurrentModerationAccount(message.senderPubkey),
      deleteForEveryone: isPersisted,
    );
    if (result == null) return;
    if (!context.mounted) return;

    if (result.emoji != null) {
      _toggleReaction(context, message, result.emoji!);
      return;
    }
    if (result.openFullPicker) {
      final emoji = await FullReactionEmojiPickerSheet.show(context: context);
      if (emoji == null || !context.mounted) return;
      _toggleReaction(context, message, emoji);
      return;
    }
    final action = result.action;
    if (action == null) return;
    switch (action) {
      case MessageAction.copy:
        // The action sheet offers this only for a message with text.
        if (text == null) return;
        await ClipboardUtils.copy(context, text);
      case MessageAction.copyVideoUrl:
        if (videoTarget == null) return;
        final canonical = videoTarget.canonicalUrl;
        final shortener = ProviderScope.containerOf(
          context,
          listen: false,
        ).read(shortLinkClientProvider);
        final url =
            await (shortener?.shorten(canonical) ?? Future.value(canonical));
        if (context.mounted) {
          await ClipboardUtils.copy(context, url);
        } else {
          // The chat closed while the link was shortening; still copy it.
          await Clipboard.setData(ClipboardData(text: url));
        }
      case MessageAction.playVideo:
        await DmVideoPlayPage.open(
          context,
          message,
          canAddToClips: canAddToClips,
        );
      case MessageAction.addToClips:
        runDetached(
          addReceivedClipToLibrary(context, message),
          'add DM clip to library',
          logName: 'ConversationView',
          category: LogCategory.video,
        );
      case MessageAction.saveVideo:
        if (message.fileMetadata?.isVideo == true && videoTarget == null) {
          runDetached(
            context.read<EncryptedVideoSaveCubit>().save(message),
            'save encrypted DM video',
            logName: 'ConversationView',
            category: LogCategory.video,
          );
          return;
        }
        if (videoTarget == null) return;
        runDetached(
          context.read<SharedVideoSaveCubit>().save(videoTarget),
          'save shared DM video',
          logName: 'ConversationView',
          category: LogCategory.ui,
        );
      case MessageAction.delete:
        context.read<ConversationBloc>().add(
          ConversationMessageDeleted(rumorId: message.id),
        );
      case MessageAction.report:
        if (!context.mounted) return;
        await ReportContentDialog.showForMessage(
          context,
          messageId: message.id,
          senderPubkey: message.senderPubkey,
          messageText: text,
        );
      case MessageAction.blockSender:
      case MessageAction.unblockSender:
        // Only returned by a row built from [senderBlock].
        if (senderBlock == null) return;
        await onBlockSender(message.senderPubkey, senderBlock);
    }
  }

  Future<void> _onFailedRetractionTap(
    BuildContext context,
    DmMessage message,
  ) async {
    final bloc = context.read<ConversationBloc>();
    final navigator = Navigator.of(context);
    final retry = await VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: DivineStickerName.alert,
      title: context.l10n.dmDeleteRefusedMessage,
      subtitle: context.l10n.dmDeleteRefusedDetails,
      primaryButtonText: context.l10n.authTryAgain,
      onPrimaryPressed: () => navigator.pop(true),
      secondaryButtonText: context.l10n.commonCancel,
      onSecondaryPressed: () => navigator.pop(false),
    );
    if (retry != true || bloc.isClosed) return;
    bloc.add(ConversationMessageDeletionRetryRequested(rumorId: message.id));
  }

  /// Tapping a failed own bubble opens a recovery bottom sheet offering a
  /// queue-aware resend or a delete. Resend replays the batch's FAILED
  /// row(s) via [ConversationFullSendRecoveryRequested] (a manual retry
  /// bypasses the sweep's retry-count cap) — never the siblings that
  /// already delivered. Delete ("cancel send") drops every UNDELIVERED
  /// sibling row (pending + failed) via [ConversationOutgoingSendCancelled]:
  /// cancelling only the failed ones left pending siblings for the retry
  /// sweep to publish after the user said give up. Delivered-awaiting-
  /// self-wrap rows are excluded — those recipients already have the
  /// message. The sheet is modal, so both actions are inherently one-shot;
  /// the bloc is still checked for closure before dispatching, since the
  /// route (and its bloc) can be torn down while the sheet is open.
  Future<void> _onFailedMessageTap(
    BuildContext context,
    DmMessage message,
  ) async {
    final l10n = context.l10n;
    final bloc = context.read<ConversationBloc>();
    final failedIds = bloc.state.failedSiblingRumorIdsFor(message.id);
    final resendIds = failedIds.isEmpty ? [message.id] : failedIds;
    final undeliveredIds = bloc.state.undeliveredSiblingRumorIdsFor(message.id);
    final cancelIds = undeliveredIds.isEmpty ? [message.id] : undeliveredIds;

    // Per `accessibility.md`, async visible state changes must announce
    // explicitly — same rule as the blocked/partial snackbars in
    // [_onSendOutcome].
    runDetached(
      SemanticsService.sendAnnouncement(
        View.of(context),
        l10n.dmSendFailedMessage,
        Directionality.of(context),
      ),
      'announce failed DM send options',
      logName: 'ConversationView',
      category: LogCategory.ui,
    );

    // The prompt must stay open until the user picks resend or stop-trying
    // (#6092): block both barrier-tap and drag-to-dismiss so a stray gesture
    // can't return null and silently leave the failed send untouched.
    final navigator = Navigator.of(context);
    final action = await VineBottomSheetPrompt.show<_FailedMessageAction>(
      context: context,
      sticker: DivineStickerName.alert,
      title: l10n.dmSendFailedMessage,
      subtitle: l10n.dmSendFailedSubtitle,
      isDismissible: false,
      enableDrag: false,
      primaryButtonText: l10n.dmMessageActionRetrySend,
      onPrimaryPressed: () => navigator.pop(_FailedMessageAction.resend),
      secondaryButtonText: l10n.dmMessageActionCancelSend,
      onSecondaryPressed: () => navigator.pop(_FailedMessageAction.delete),
    );

    if (bloc.isClosed) return;
    switch (action) {
      case _FailedMessageAction.resend:
        bloc.add(ConversationFullSendRecoveryRequested(rumorIds: resendIds));
      case _FailedMessageAction.delete:
        for (final id in cancelIds) {
          bloc.add(ConversationOutgoingSendCancelled(rumorId: id));
        }
      case null:
        return;
    }
  }

  void _toggleReaction(BuildContext context, DmMessage message, String emoji) {
    context.read<ConversationReactionsCubit>().add(
      ConversationReactionToggled(
        conversationId: message.conversationId,
        messageId: message.id,
        messageAuthorPubkey: message.senderPubkey,
        emoji: emoji,
      ),
    );
  }

  /// Double-tap-to-like (Instagram-style). Fires a light haptic and adds a ❤️
  /// via [ConversationReactionSet] (add-only: a repeat double-tap never
  /// un-likes — removal stays on the long-press picker). The chip itself
  /// animates in via [ReactionsRow]. Dedup lives in the cubit's
  /// [ConversationReactionSet] handler — including the pre-persist optimistic
  /// window — so a rapid double-tap burst can't fan out duplicate gift-wrapped
  /// reactions; the UI just dispatches.
  void _likeOnDoubleTap(BuildContext context, DmMessage message) {
    runDetached(
      HapticFeedback.lightImpact(),
      'play DM reaction haptic',
      logName: 'ConversationView',
      category: LogCategory.ui,
    );
    context.read<ConversationReactionsCubit>().add(
      ConversationReactionSet(
        conversationId: message.conversationId,
        messageId: message.id,
        messageAuthorPubkey: message.senderPubkey,
        emoji: _doubleTapLikeEmoji,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Index built once per render pass so a reply bubble can resolve its
    // parent shared-reel message (and thus the quoted video) in O(1).
    final messagesById = {for (final m in messages) m.id: m};
    // The rows from the newest end, which the reversed list draws at the
    // bottom: each pending video above the messages that came after it
    // stopped, and every message by its index in [messages].
    final rows = <({OutgoingVideoDm? pending, int message})>[];
    var slot = 0;
    // A message on its way out no longer counts towards a video's place.
    var staying = 0;
    for (var index = 0; index <= messages.length; index++) {
      while (slot < pendingVideoSlots.length &&
          pendingVideoSlots[slot].newerMessageCount <= staying) {
        rows.add((pending: pendingVideoSlots[slot].entry, message: -1));
        slot++;
      }
      if (index < messages.length) {
        rows.add((pending: null, message: index));
        if (!leaving.containsKey(messages[index].id)) staying++;
      }
    }
    // Rows are keyed by message id or pending video and located through
    // findChildIndexCallback so a bubble's State (its Show more expansion)
    // survives the index shift every newer message causes in this reversed
    // list. Without the callback the keyed rows are index-matched, every
    // shifted row is inflated afresh, and an expanded bubble collapses.
    final rowIndexByKey = {
      for (final (rowIndex, row) in rows.indexed)
        switch (row.pending) {
          final entry? => _pendingVideoKey(entry),
          null => messages[row.message].id,
        }: rowIndex,
    };
    final isGroup = _isGroup;
    final standsAloneById = <String, bool>{};
    bool standsAlone(DmMessage message) =>
        standsAloneById.putIfAbsent(message.id, () => _standsAlone(message));
    // Each message that renames the group, and the name it gives (NIP-17).
    final renames = isGroup
        ? dmGroupRenames(messages)
        : const <String, String>{};

    // A 1:1 thread's title is the author, so [senderDisplayName] names them.
    // A group's title names the room, so a message from someone else resolves
    // its own author instead.
    Widget withAuthor(
      DmMessage message, {
      required bool isSent,
      required Widget Function(DmPeerNameResolution? author) builder,
    }) {
      if (!isGroup || isSent || message.senderPubkey.isEmpty) {
        return builder(null);
      }
      return DmPeerNameBuilder(
        pubkey: message.senderPubkey,
        builder: (_, author) => builder(author),
      );
    }

    // Once the user has posted in a 1:1 chat it is not a request, so its
    // videos download as soon as they show. Posting in a group does not vouch
    // for members the user does not know: only the ones they follow load.
    // Nor does posting in a thread whose members did not load.
    final hasOwnMessage = messages.any(
      (message) => pubkeysEqual(message.senderPubkey, currentPubkey),
    );
    bool isOneToOneWith(String sender) =>
        participantPubkeys.length == 1 &&
        pubkeysEqual(participantPubkeys.single, sender);
    // A note to yourself carries drafts between your own devices, so its
    // drafts open although every one of them is your own.
    final isNoteToSelf = isOneToOneWith(currentPubkey);
    // In lowercase: a seal can spell its signer's key in uppercase and still
    // verify, and an exact lookup would then miss a blocked or muted sender.
    final blockedSenders = {
      for (final pubkey in blockedPubkeys) pubkey.toLowerCase(),
    };
    final mutedSenders = {
      for (final pubkey in mutedPubkeys) pubkey.toLowerCase(),
    };

    // A pending video's bubble, or a message.
    Widget buildRow(BuildContext context, int itemIndex) {
      final row = rows[itemIndex];
      if (row.pending case final entry?) {
        // Read now: a bubble that shrinks away as the thread closes still
        // removes its send, after this context is gone.
        final bloc = context.read<ConversationBloc>();
        return PendingVideoBubble(
          key: ValueKey(_pendingVideoKey(entry)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          entry: entry,
          onRetry: () => bloc.add(ConversationVideoSendRetried(entry.id)),
          onRemove: () => bloc.add(ConversationVideoSendRemoved(entry.id)),
          onSendAnyway: () => bloc.add(ConversationClipSentAnyway(entry.id)),
        );
      }
      final index = row.message;
      final message = messages[index];
      final isSent = pubkeysEqual(message.senderPubkey, currentPubkey);
      final soundRequest = parseSoundRequestMessage(
        message,
        ownerPubkey: currentPubkey,
        isGroup: isGroup,
      );
      if (soundRequest != null && context.read<SoundRequestsCubit?>() != null) {
        if (soundRequest.kind == SoundRequestMessageKind.ready &&
            messages.take(index).any((newer) {
              final parsed = parseSoundRequestMessage(
                newer,
                ownerPubkey: currentPubkey,
                isGroup: isGroup,
              );
              return parsed?.kind == SoundRequestMessageKind.ready &&
                  parsed?.requestId == soundRequest.requestId &&
                  parsed?.senderPubkey == soundRequest.senderPubkey;
            })) {
          return const SizedBox.shrink();
        }
        return SoundRequestCard(
          message: soundRequest,
          isSent: isSent,
        );
      }

      // A hidden member's row collapses behind Show. Its message stays in
      // [messagesById], so a reply quoting it still resolves its video.
      final isCollapsed = dmMessageHiddenByDefault(
        isGroup: isGroup,
        everyMemberBlocked: everyMemberBlocked,
        senderPubkey: message.senderPubkey,
        currentUserPubkey: currentPubkey,
        isHidden: blockedPubkeys.contains,
      );
      Widget keyedRow(WidgetBuilder builder) =>
          isCollapsed ? _HiddenMessageGate(builder: builder) : builder(context);

      // A rename is a line across the thread. One with no text is only the
      // line; one with text keeps its bubble, under the line.
      final renamedTo = renames[message.id];
      if (renamedTo != null && message.content.trim().isEmpty) {
        if (!isSent) {
          return keyedRow(
            (_) => DmGroupRenameNotice(
              name: renamedTo,
              senderPubkey: message.senderPubkey,
              isMine: false,
            ),
          );
        }
        return BlocSelector<
          ConversationBloc,
          ConversationState,
          DmDeliveryStatus
        >(
          selector: (state) => state.statusFor(message.id),
          builder: (context, status) => DmGroupRenameNotice(
            name: renamedTo,
            senderPubkey: message.senderPubkey,
            isMine: true,
            deliveryStatus: status,
            onTap: sendRecoveryEnabled && status == DmDeliveryStatus.failed
                ? () => _onFailedMessageTap(context, message)
                : null,
          ),
        );
      }
      Widget underRenameLine(Widget bubble) => renamedTo == null
          ? bubble
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DmGroupRenameNotice(
                  name: renamedTo,
                  senderPubkey: message.senderPubkey,
                  isMine: isSent,
                ),
                bubble,
              ],
            );

      // A collaborative room's invite shows as a card; the rest of its
      // traffic (answers, snapshots, parts) is room bookkeeping and stays
      // out of the chat.
      final roomMessage = isGroup
          ? null
          : parseCollabRoomMessage(message, ownerPubkey: currentPubkey);
      if (roomMessage != null) {
        if (roomMessage.type != CollabRoomMessageType.invite) {
          return const SizedBox.shrink();
        }
        return keyedRow(
          (_) => CollabRoomInviteCard(
            roomId: roomMessage.roomId,
            isSent: isSent,
          ),
        );
      }

      final invite = CollaboratorInviteParser.parse(message);
      if (invite != null) {
        return keyedRow(
          (_) => withAuthor(
            message,
            isSent: isSent,
            builder: (author) => CollaboratorInviteCard(
              invite: invite,
              isSent: isSent,
              collaboratorPubkey: CollaboratorInvite.collaboratorPubkeyFor(
                isSent: isSent,
                currentPubkey: currentPubkey,
                counterpartyPubkeys: participantPubkeys,
              ),
              senderDisplayName: isSent
                  ? null
                  : author?.name ?? senderDisplayName,
            ),
          ),
        );
      }

      // Suppress legacy NIP-04 invite plaintext duplicates (#3559).
      // Phase 1 stopped new sends from emitting this fallback, but
      // older app builds and cross-client senders can still produce
      // bubbles that read "Open Divine to review and accept" (or its
      // pre-#7915 "diVine" spelling) — useless copy inside Divine, and
      // the structured fields needed to render an actionable card are
      // not recoverable from plaintext alone.
      if (CollaboratorInviteService.hasInvitePlaintextSuffix(
        message.content,
      )) {
        return const SizedBox.shrink();
      }

      // Grouping: in a reversed list, index 0 is newest (bottom of screen).
      // "Above" = index + 1 (older), "below" = index - 1 (newer). A sticker
      // or card stands alone, so the bubbles either side of it start and end
      // their runs there, and keep their time and tail when it arrives. A
      // message being deleted for everyone has folded away, so it is skipped.
      bool joins(DmMessage neighbour) =>
          neighbour.senderPubkey == message.senderPubkey &&
          !standsAlone(neighbour);
      DmMessage? shownNeighbor(int from, int step) {
        for (var i = from; i >= 0 && i < messages.length; i += step) {
          if (messages[i].retractionStatus != DmRetractionStatus.pending) {
            return messages[i];
          }
        }
        return null;
      }

      final above = shownNeighbor(index + 1, 1);
      final below = shownNeighbor(index - 1, -1);
      final isFirstInGroup = above == null || !joins(above);
      final isLastInGroup = below == null || !joins(below);

      // Context for the in-player reply/reaction bar when this bubble's
      // shared reel is opened. Carries the reel's structured video ref so a
      // text reply can self-carry the NIP-18 `q` citation (cross-device /
      // other-client durability).
      final dmReplyContext = DmReplyContext(
        conversationId: message.conversationId,
        participantPubkeys: participantPubkeys,
        isGroup: isGroup,
        sharedReelMessageId: message.id,
        messageAuthorPubkey: message.senderPubkey,
        hintName: senderDisplayName,
        isOwnMessage: isSent,
        sharedVideoRef: message.sharedVideoRef,
      );

      // A non-reply share renders the full card; a reply that references a
      // video renders a compact quote above its text (mutually exclusive).
      final ownShareVideoRef = resolveOwnShareVideoRef(message);
      final quotedVideoRef = resolveQuotedVideoRef(message, messagesById);

      Widget buildBubbleWithReactions(
        DmDeliveryStatus status, {
        DmPeerNameResolution? author,
      }) {
        final isDraft = message.fileMetadata?.isEditableDraft == true;
        final isVoiceMessage = message.fileMetadata?.isAudio == true;
        Widget bubbleWith({
          String? encryptedVideoFramePath,
          DmVideoHold? encryptedVideoHold,
          String? encryptedVideoFrameBlurhash,
          DmVoicePlaybackState? voicePlayback,
        }) => MessageBubble(
          message: isDraft
              ? context.l10n.dmSharedDraft
              : message.readableText ?? '',
          isFileMessage: message.isFileMessage,
          sticker: DmSticker.of(message),
          timestamp: LocalizedTimeFormatter.formatMessageTime(
            context.l10n,
            message.createdAt,
            locale: Localizations.localeOf(context).toLanguageTag(),
            use24Hour: MediaQuery.of(context).alwaysUse24HourFormat,
            nowForLastMinute: false,
          ),
          isSent: isSent,
          isFirstInGroup: isFirstInGroup,
          isLastInGroup: isLastInGroup,
          onLongPress: () => _onMessageLongPress(
            context,
            message,
            isSent,
            status,
            message.retractionStatus,
            context.read<ConversationBloc>().state.messages.any(
              (persisted) => persisted.id == message.id,
            ),
            author,
          ),
          // A single tap on a failed own bubble opens the resend/stop-trying
          // recovery bottom sheet; every other bubble keeps its default tap.
          // Withheld in a blocked thread, where resending would publish to
          // the blocked account (see [sendRecoveryEnabled]).
          //
          // The retraction arm is gated on [retractionsEnabled] for the same
          // reason `showDelete` is: on a retired moderation thread the send
          // policy refuses every kind 5, so offering Try again would loop
          // straight back to failed.
          onTap:
              retractionsEnabled &&
                  message.retractionStatus == DmRetractionStatus.failed
              ? () => _onFailedRetractionTap(context, message)
              : sendRecoveryEnabled &&
                    isSent &&
                    status == DmDeliveryStatus.failed
              ? () => _onFailedMessageTap(context, message)
              : null,
          // Double-tap-to-like, hidden on failed own sends to mirror the
          // long-press picker guard (reacting to a message the recipient
          // never received is meaningless).
          onDoubleTap:
              !reactionsEnabled ||
                  message.retractionStatus != DmRetractionStatus.none ||
                  (isSent &&
                      (status == DmDeliveryStatus.failed ||
                          status == DmDeliveryStatus.blocked ||
                          status == DmDeliveryStatus.notSent))
              ? null
              : () => _likeOnDoubleTap(context, message),
          deliveryStatus: status,
          retractionStatus: message.retractionStatus,
          dmReplyContext: dmReplyContext,
          sharedVideoRef: ownShareVideoRef,
          quotedVideoRef: quotedVideoRef,
          fileMetadata: message.fileMetadata,
          draftAttachment: isDraft
              ? EditableDraftCard(
                  message: message,
                  isOnSentFill: isSent,
                  showPreview:
                      !blockedSenders.contains(
                        message.senderPubkey.toLowerCase(),
                      ) &&
                      !mutedSenders.contains(
                        message.senderPubkey.toLowerCase(),
                      ),
                  canOpen:
                      !kIsWeb &&
                      (!isSent || isNoteToSelf) &&
                      (isGroup || isOneToOneWith(message.senderPubkey)) &&
                      !blockedSenders.contains(
                        message.senderPubkey.toLowerCase(),
                      ) &&
                      message.retractionStatus == DmRetractionStatus.none,
                )
              : null,
          senderName: author?.visualName,
          isSenderNameResolving: author?.isResolving ?? false,
          // A received (or own) encrypted video DM opens a decrypt-and-play
          // page on tap. A failed own send ignores this and keeps the outer
          // resend affordance.
          onOpenEncryptedVideo: message.fileMetadata?.isVideo == true
              ? () => DmVideoPlayPage.open(
                  context,
                  message,
                  canAddToClips:
                      !isSent && ClipProvenanceVerifier.isSupportedPlatform,
                )
              : null,
          encryptedVideoFramePath: encryptedVideoFramePath,
          encryptedVideoHold: encryptedVideoHold,
          encryptedVideoFrameBlurhash: encryptedVideoFrameBlurhash,
          // Nothing of a voice message is downloaded until it is played. A
          // failed own send ignores the tap and keeps the outer resend
          // affordance.
          voicePlayback: voicePlayback,
          onToggleVoiceMessage: isVoiceMessage
              ? () => runDetached(
                  context.read<DmVoicePlaybackCubit>().toggle(message),
                  'play or pause a voice message',
                  logName: 'ConversationView',
                  category: LogCategory.ui,
                )
              : null,
          onSeekVoiceMessage: isVoiceMessage
              ? (position) => runDetached(
                  context.read<DmVoicePlaybackCubit>().seek(
                    message.id,
                    position,
                  ),
                  'seek in a voice message',
                  logName: 'ConversationView',
                  category: LogCategory.ui,
                )
              : null,
        );
        final sender = message.senderPubkey.toLowerCase();
        final isOwn = pubkeysEqual(sender, currentPubkey);
        final bubble = message.fileMetadata?.isVideo == true
            ? DmVideoPreviewScope(
                message: message,
                isOwn: isOwn,
                accepted: isOwn || (hasOwnMessage && isOneToOneWith(sender)),
                blocked:
                    blockedSenders.contains(sender) &&
                    !mutedSenders.contains(sender),
                muted: mutedSenders.contains(sender),
                builder: (_, framePath, hold, frameBlurhash) => bubbleWith(
                  encryptedVideoFramePath: framePath,
                  encryptedVideoHold: hold,
                  encryptedVideoFrameBlurhash: frameBlurhash,
                ),
              )
            : isVoiceMessage
            // Only the bubble of the message that plays follows playback.
            ? BlocSelector<
                DmVoicePlaybackCubit,
                DmVoicePlaybackState,
                DmVoicePlaybackState
              >(
                selector: (state) => state.forMessage(message.id),
                builder: (_, playback) => bubbleWith(voicePlayback: playback),
              )
            : bubbleWith();
        return Column(
          crossAxisAlignment: isSent
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (message.answeredQuestion != null)
              DmQuestionAnswerHeader(
                message: message,
                isSent: isSent,
                viewerPubkey: currentPubkey,
              ),
            bubble,
            // One combined reaction pill (distinct emoji glyphs + reactor
            // avatars) for both 1:1 and group; tapping it opens the
            // "who reacted" sheet.
            ReactionsRow(
              conversationId: message.conversationId,
              messageId: message.id,
              messageAuthorPubkey: message.senderPubkey,
              ownerPubkey: currentPubkey,
              isSentByMe: isSent,
              blockedPubkeys: blockedPubkeys,
              removalEnabled: retractionsEnabled,
            ),
          ],
        );
      }

      // Per-row BlocSelector scopes rebuilds to just the indicator's
      // status — the bubble body stays cached across watchOutgoing
      // ticks affecting other rows. Received bubbles never read the
      // outgoing queue, so they bypass the selector and short-circuit
      // to `delivered`.
      if (!isSent) {
        return keyedRow(
          (_) => underRenameLine(
            withAuthor(
              message,
              isSent: isSent,
              builder: (author) => buildBubbleWithReactions(
                DmDeliveryStatus.delivered,
                author: author,
              ),
            ),
          ),
        );
      }
      // Opens up from the bottom when it was just sent from the field.
      // Deleted for everyone, it folds away at once and comes back only if
      // the delete does not reach everyone.
      return RetractingMessage(
        visible: message.retractionStatus != DmRetractionStatus.pending,
        child: DmSendFlightTarget(
          flightKey: DmSendFlightKeys.message(message.content),
          canShowFirst: false,
          child: underRenameLine(
            BlocSelector<ConversationBloc, ConversationState, DmDeliveryStatus>(
              selector: (state) => state.statusFor(message.id),
              builder: (_, status) => buildBubbleWithReactions(status),
            ),
          ),
        ),
      );
    }

    return ConversationFocusList(
      owner: currentPubkey,
      conversation: messages.firstOrNull?.conversationId,
      messageId: messageId,
      highlightColor: context.vineColors.primaryContainer,
      onUnavailable: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.dmNotificationMessageUnavailable)),
      ),
      itemCount: rows.length,
      findChildIndexCallback: (key) =>
          key is ValueKey<String> ? rowIndexByKey[key.value] : null,
      itemBuilder: (context, itemIndex) {
        final row = rows[itemIndex];
        if (row.pending != null) return buildRow(context, itemIndex);
        final id = messages[row.message].id;
        return DmLeavingRow(
          key: ValueKey(id),
          leaving: leaving[id],
          child: buildRow(context, itemIndex),
        );
      },
    );
  }
}

/// A message from a group member the viewer blocked or muted, collapsed
/// until the viewer taps Show (#10150).
///
/// The collapsed row has no tap, long-press or double-tap handler, so reply,
/// react and delete stay out of reach until it is revealed. The key of the
/// row around it keeps the revealed State across the index shifts newer
/// messages cause.
class _HiddenMessageGate extends StatefulWidget {
  const _HiddenMessageGate({required this.builder});

  /// Builds the row this gate stands in for, once revealed.
  final WidgetBuilder builder;

  @override
  State<_HiddenMessageGate> createState() => _HiddenMessageGateState();
}

class _HiddenMessageGateState extends State<_HiddenMessageGate> {
  bool _isRevealed = false;

  @override
  Widget build(BuildContext context) {
    if (_isRevealed) return widget.builder(context);
    final l10n = context.l10n;
    // Sits where a received [MessageBubble] standing alone in its run would.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        // One button reading "Hidden message, Show": a thread can hold several
        // of these, and a bare "Show" would not say what it reveals.
        child: MergeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Flexible(
                child: Text(
                  l10n.dmHiddenMessageLabel,
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.onSurfaceVariant,
                  ),
                ),
              ),
              DivineButton(
                type: DivineButtonType.link,
                size: DivineButtonSize.small,
                label: l10n.dmHiddenMessageShowAction,
                onPressed: () => setState(() => _isRevealed = true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
