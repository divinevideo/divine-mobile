// ABOUTME: View for the message request preview screen.
// ABOUTME: Shows sender profile info, message count, and accept/decline actions.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/blocs/dm/dm_peer_name.dart';
import 'package:openvine/blocs/dm/message_requests/message_request_actions_cubit.dart';
import 'package:openvine/blocs/dm/message_requests/request_preview_cubit.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/collaborator_invite.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/route_arrival.dart';
import 'package:openvine/router/routes/messaging_routes.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/screens/inbox/conversation/widgets/widgets.dart';
import 'package:openvine/screens/inbox/inbox_page.dart';
import 'package:openvine/screens/inbox/message_requests/widgets/widgets.dart';
import 'package:openvine/screens/inbox/widgets/conversation_triage_bar.dart';
import 'package:openvine/screens/inbox/widgets/dm_peer_identity.dart';
import 'package:openvine/screens/inbox/widgets/dm_peer_name_builder.dart';
import 'package:openvine/screens/inbox/widgets/group_conversation_avatar.dart';
import 'package:openvine/services/collaborator_invite_parser.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// View for the message request preview screen.
///
/// Displays the sender's profile (avatar, name, NIP-05, stats),
/// a "View profile" button, message count text, and two action buttons:
/// "View messages" (accept) and "Decline and remove". A group request shows
/// the room instead, with a row per member that opens their profile.
class RequestPreviewView extends ConsumerWidget {
  const RequestPreviewView({this.subject, super.key});

  final String? subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = context.select(
      (RequestPreviewCubit cubit) => cubit.state.status,
    );
    // #176 preview gate: a DM-restricted user reaching this route directly is
    // bounced to the inbox and nothing renders, mirroring the ConversationPage
    // route guard. A build-time branch (not a BlocListener) because the lazy
    // cubit emits `denied` synchronously during its `create:`/`load()`, before
    // any listener could subscribe.
    if (status == RequestPreviewStatus.denied) {
      return const RouteArrivalRedirect(
        location: InboxPage.path,
        child: Scaffold(body: SizedBox.shrink()),
      );
    }

    final participantPubkeys = context.select(
      (RequestPreviewCubit cubit) => cubit.state.participantPubkeys,
    );

    final otherPubkey = participantPubkeys.isNotEmpty
        ? participantPubkeys.first
        : '';

    // #7335 unresolved-counterparty gate. Everything past this point either
    // identifies the sender or acts on them, and neither is possible until the
    // load resolves a counterparty. Falling through was not cosmetic:
    // `_ActionButtons` went live over an empty `participantPubkeys`, and its
    // "View messages" opened a conversation whose composer cleared the text
    // field and then threw before writing a queue row — no bubble, no toast,
    // no error, so the message looked sent. The header meanwhile named the
    // sender `UserProfile.defaultDisplayNameFor('')`, a generated "Adjective
    // Animal N", above a message count of 0.
    //
    // Returning before the profile watch below also stops the fetch for `''`
    // seen repeatedly in the August iOS release log, where the REST profile
    // fallback rejects it with "Pubkey cannot be empty" and the relay fallback
    // then goes looking for the empty string.
    //
    // `loaded` is gated on the pubkey rather than the status because the
    // cubit resolves no participants for a conversation the local database
    // does not have, reaching this same layout without ever failing.
    if (status == RequestPreviewStatus.loading) {
      return _UnresolvedRequestScaffold(
        child: DivineCircularProgressIndicator(
          color: context.vineColors.accentPositive,
        ),
      );
    }
    if (status == RequestPreviewStatus.error || otherPubkey.isEmpty) {
      return const _UnresolvedRequestScaffold(child: _LoadFailedMessage());
    }

    final messageCount = context.select(
      (RequestPreviewCubit cubit) => cubit.state.messageCount,
    );
    final messages = context.select(
      (RequestPreviewCubit cubit) => cubit.state.messages,
    );
    final currentPubkey =
        ref.watch(authServiceProvider).currentPublicKeyHex ?? '';

    // Rebuilds on any block, unblock or mute, so blocking a member from the
    // profile this card links to stops that member naming the room.
    ref.watch(blocklistVersionProvider);
    final blocklist = ref.read(contentBlocklistRepositoryProvider);

    // The member the card is named for: the peer of a one-to-one, and a
    // room's first visible member that is not a moderation key, without
    // Divine's branding (#10151). A room's card describes no single member; it
    // lists them all (#10018).
    final isGroup = participantPubkeys.length > 1;
    final named = dmConversationNamedPeer(
      participantPubkeys: participantPubkeys,
      currentUserPubkey: currentPubkey,
      moderationPresentation: ref.watch(moderationPresentationResolverProvider),
      isHidden: blocklist.shouldFilterFromDms,
    );
    final namedPubkey = named.pubkey;

    final profileAsync = ref.watch(userProfileReactiveProvider(namedPubkey));

    final profile = profileAsync.asData?.value;
    final isResolving = ref.watch(
      profileIdentityResolvingProvider(namedPubkey),
    );

    // Same treatment as [ConversationTile]. This screen also links straight
    // through to [OtherProfileScreen], which already names a vanished account
    // for the state — so without this the same tap sequence showed a generated
    // handle and then "Deleted account" (#8185).
    final isDeleted = ref.watch(profileVanishedProvider(namedPubkey));
    final moderation = named.moderation;

    // Suppressing the profile object as well as the name matches
    // [OtherProfileScreen], which nulls its own header profile on a vanish
    // rather than pass a deleted account's avatar, handle and counts
    // downstream.
    final visibleProfile = isDeleted ? null : profile;

    // Counts come from the profile-statistics store, not from the profile.
    // `UserProfile.rawData` only carries `follower_count` / `video_count` on
    // the people-search shape (`ProfileSearchResult.toUserProfile`), which is
    // never written to the Drift cache this screen reads — so the REST-only
    // getters are structurally null here and the Kind 0 `vine_*` fallback is
    // dead too (the archive importer writes those as tags, not content).
    // `_cacheProfileStatsFromResult` routes `social` / `stats` from
    // `GET /api/users/{pubkey}` into `profile_statistics`, which is where the
    // numbers actually live (#7486).
    final stats = isDeleted || isGroup
        ? null
        : ref
              .watch(userProfileStatsReactiveProvider(namedPubkey))
              .asData
              ?.value;

    final peerName = dmPeerDisplayName(
      context,
      pubkeyHex: namedPubkey,
      isVanished: isDeleted,
      moderation: moderation,
      profile: visibleProfile,
      isResolving: isResolving,
    );
    final displayName = dmConversationDisplayTitle(
      context,
      isGroup: isGroup,
      peerName: peerName,
      otherMemberNames: isGroup
          ? watchDmGroupOtherMemberNames(
              context,
              ref.watch,
              peerPubkeys: participantPubkeys,
              namedPubkey: namedPubkey,
              isHidden: blocklist.shouldFilterFromDms,
              profileOf: userProfileReactiveProvider.call,
            )
          : const [],
      subject: subject,
    );
    // Derived from the room title, not the peer name: a titled group resolves
    // without a profile and must not skeleton, while an untitled one is named
    // for its peer and must.
    final isIdentityResolving = isResolving && displayName.isEmpty;
    final visualDisplayName = displayName.isEmpty
        ? UserProfile.defaultDisplayNameFor(namedPubkey)
        : displayName;

    return Scaffold(
      backgroundColor: context.vineColors.surface,
      appBar: DiVineAppBar(
        title: isIdentityResolving ? null : displayName,
        titleWidget: isIdentityResolving
            ? Semantics(
                label: context.l10n.commonLoading,
                child: IdentitySkeletonizer(
                  isLoading: true,
                  excludeSemantics: true,
                  child: Text(
                    visualDisplayName,
                    style: VineTheme.titleMediumFont(
                      color: context.vineColors.primaryText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
            : null,
        showBackButton: true,
        // Same one-entry-stack exposure as the unresolved states below:
        // `loading` is only the first frame of a cold deep-link entry, and
        // resolving to `loaded` does not put an entry behind it (#6112).
        onBackPressed: () => context.safePop(fallback: InboxPage.path),
      ),
      body: _PreviewBackdrop(
        child: Column(
          children: [
            ConversationTriageBar(
              conversationId: context
                  .read<RequestPreviewCubit>()
                  .conversationId,
              participantPubkeys: participantPubkeys,
              isRead: context.select(
                (RequestPreviewCubit cubit) => cubit.state.isRead,
              ),
              onMarkedRead: context.read<RequestPreviewCubit>().markedRead,
            ),
            Expanded(
              child: _ProfileContent(
                displayName: displayName,
                profile: visibleProfile,
                stats: stats,
                // A vanished account shows no counts and no shimmer waiting
                // for counts that will never arrive.
                statsPending: !isDeleted && stats == null,
                otherPubkey: namedPubkey,
                currentPubkey: currentPubkey,
                messageCount: messageCount,
                messages: messages,
                isResolving: isIdentityResolving,
                isVanished: isDeleted,
                moderation: moderation,
                // A room is refused whole when any member is, so a room that
                // includes a retired key is as closed as the one-to-one.
                isClosedThread: participantPubkeys.any(
                  isRetiredModerationAccount,
                ),
                isGroup: isGroup,
                participantPubkeys: participantPubkeys,
              ),
            ),
            _ActionButtons(
              participantPubkeys: participantPubkeys,
              // A room's title is not one person's name to decline.
              displayName: isGroup ? null : displayName,
              subject: subject,
            ),
          ],
        ),
      ),
    );
  }
}

/// The rounded panel every state of this screen sits on.
class _PreviewBackdrop extends StatelessWidget {
  const _PreviewBackdrop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(VineTheme.bottomSheetBorderRadius),
      ),
      child: ColoredBox(
        color: context.vineColors.surfaceContainerHigh,
        child: child,
      ),
    );
  }
}

/// Chrome for the states that have no counterparty to name yet (#7335).
///
/// Offers no accept action — that one hands the participant list to the
/// conversation route, and the whole point of this branch is that there isn't
/// one. Decline stays, because `declineRequest` keys off the conversation ID
/// alone: a preview read that fails is no reason to make an unwanted request
/// undismissable. Unlike the loaded state, this branch cannot check whether
/// the peer is a Divine moderation identity — there is no counterparty to
/// test, and the id is a hash of the participants — so the cubit answers that
/// for it and refuses (#6971). The app bar falls back to the section title,
/// since the loaded header's name would be a generated placeholder here.
class _UnresolvedRequestScaffold extends StatelessWidget {
  const _UnresolvedRequestScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.surface,
      appBar: DiVineAppBar(
        title: context.l10n.inboxMessageRequestsTitle,
        showBackButton: true,
        // safePop, not pop: `loading` is the first frame of *every* entry to
        // this route, deep links included, and a cold deep link leaves a
        // one-entry stack that plain `pop()` throws on (#6112).
        onBackPressed: () => context.safePop(fallback: InboxPage.path),
      ),
      body: _PreviewBackdrop(
        child: Column(
          children: [
            Expanded(child: Center(child: child)),
            const _ActionBar(children: [_DeclineAndRemoveButton()]),
          ],
        ),
      ),
    );
  }
}

/// The read failed. Offers a retry rather than a dead end — the cubit's own
/// `load()` is idempotent, and a Drift read failure is usually transient.
class _LoadFailedMessage extends StatelessWidget {
  const _LoadFailedMessage();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Text(
            l10n.messageRequestLoadFailed,
            style: VineTheme.titleMediumFont(
              color: context.vineColors.onSurfaceMuted,
            ),
            textAlign: TextAlign.center,
          ),
          _OutlinedActionButton(
            label: l10n.commonRetry,
            onTap: () => context.read<RequestPreviewCubit>().load(),
          ),
        ],
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({
    required this.displayName,
    required this.profile,
    required this.stats,
    required this.statsPending,
    required this.otherPubkey,
    required this.currentPubkey,
    required this.messageCount,
    required this.messages,
    required this.isResolving,
    required this.isVanished,
    required this.moderation,
    required this.isClosedThread,
    required this.isGroup,
    required this.participantPubkeys,
  });

  final String displayName;
  final UserProfile? profile;
  final ProfileStats? stats;
  final bool isClosedThread;
  final bool isGroup;

  /// The request's counterparties, self excluded.
  final List<String> participantPubkeys;

  /// Whether counts are still expected to arrive for this account.
  ///
  /// False for a vanished account, whose stats are suppressed outright rather
  /// than awaited.
  final bool statsPending;
  final String otherPubkey;
  final String currentPubkey;
  final int messageCount;
  final List<DmMessage> messages;
  final bool isResolving;
  final bool isVanished;
  final ModerationPresentation moderation;

  @override
  Widget build(BuildContext context) {
    final visualDisplayName = displayName.isEmpty
        ? UserProfile.defaultDisplayNameFor(otherPubkey)
        : displayName;
    // Resolved with the name above, so the avatar cannot present a key more
    // officially than its name does.
    final avatar = dmPeerAvatar(
      isVanished: isVanished,
      moderation: moderation,
      pictureUrl: profile?.picture,
    );
    final nip05 = dmPeerHandle(
      isVanished: isVanished,
      moderation: moderation,
      handle: profile?.shortDisplayNip05,
    );
    // A zero is not data on any of the three. Funnelcake collapses a stats
    // failure into zeros behind an HTTP 200 — `get_social_stats` never
    // surfaces an error, and `get_user_stats` maps both a miss and a failure
    // to a default — so "never indexed", "genuinely zero" and "the summary
    // table is down" are indistinguishable. The repository already withholds
    // a zero follower/following count for that reason; videos get the same
    // treatment here (#7486).
    final followerCount = (stats?.followers ?? 0) > 0 ? stats!.followers : null;
    final videoCount = (stats?.videoCount ?? 0) > 0 ? stats!.videoCount : null;

    return ColoredBox(
      color: VineTheme.scrim15,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 64),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                label: isResolving ? context.l10n.commonLoading : null,
                child: IdentitySkeletonizer(
                  isLoading: isResolving,
                  excludeSemantics: true,
                  child: isGroup
                      ? GroupConversationAvatar(
                          memberPubkeys: participantPubkeys,
                          size: 96,
                        )
                      : UserAvatar(
                          imageUrl: avatar.imageUrl,
                          name: visualDisplayName,
                          placeholderSeed: otherPubkey,
                          size: 96,
                          contentOverride: avatar.contentOverride,
                        ),
                ),
              ),
              const SizedBox(height: 32),
              IdentitySkeletonizer(
                isLoading: isResolving,
                excludeSemantics: true,
                child: Text(
                  visualDisplayName,
                  style: VineTheme.titleLargeFont(
                    color: context.vineColors.primaryText,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isGroup) ...[
                const SizedBox(height: 32),
                RequestGroupMembers(memberPubkeys: participantPubkeys),
              ] else ...[
                if (nip05 != null && nip05.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    nip05,
                    style: VineTheme.bodySmallFont(
                      color: context.vineColors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                _RequestStatsLine(
                  followerCount: followerCount,
                  videoCount: videoCount,
                  totalViews: stats?.totalViews,
                  isLoading: statsPending,
                ),
                const SizedBox(height: 16),
                _OutlinedActionButton(
                  label: context.l10n.messageRequestViewProfileButton,
                  onTap: () => OtherProfileRouteData(
                    npub: NostrKeyUtils.encodePubKey(otherPubkey),
                  ).push<void>(context),
                ),
              ],
              const SizedBox(height: 32),
              if (isClosedThread)
                _ClosedNoticeDescription(isGroup: isGroup)
              else
                _MessageCountDescription(
                  displayName: displayName,
                  messageCount: messageCount,
                  isGroup: isGroup,
                ),
              _InvitePreview(
                messages: messages,
                senderDisplayName: displayName,
                currentPubkey: currentPubkey,
                participantPubkeys: participantPubkeys,
                isGroup: isGroup,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InvitePreview extends ConsumerWidget {
  const _InvitePreview({
    required this.messages,
    required this.senderDisplayName,
    required this.currentPubkey,
    required this.participantPubkeys,
    required this.isGroup,
  });

  final List<DmMessage> messages;

  /// The one-to-one's peer. A room's title names no sender, so a room's
  /// invite names the member who sent it, as the thread does (#10018).
  final String senderDisplayName;
  final String currentPubkey;
  final List<String> participantPubkeys;
  final bool isGroup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ({DmMessage message, CollaboratorInvite invite})? inviteMessage;
    for (final message in messages) {
      final invite = CollaboratorInviteParser.parse(message);
      if (invite == null) continue;
      inviteMessage = (message: message, invite: invite);
      break;
    }
    if (inviteMessage == null) return const SizedBox.shrink();

    final isSent =
        currentPubkey.isNotEmpty &&
        pubkeysEqual(inviteMessage.message.senderPubkey, currentPubkey);
    final invite = inviteMessage.invite;
    final collaboratorPubkey = CollaboratorInvite.collaboratorPubkeyFor(
      isSent: isSent,
      currentPubkey: currentPubkey,
      counterpartyPubkeys: participantPubkeys,
    );
    final senderPubkey = inviteMessage.message.senderPubkey;
    final authorName = isGroup && !isSent && senderPubkey.isNotEmpty
        ? watchDmPeerName(context, ref, senderPubkey).name
        : senderDisplayName;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: CollaboratorInviteCard(
        invite: invite,
        isSent: isSent,
        collaboratorPubkey: collaboratorPubkey,
        senderDisplayName: authorName,
      ),
    );
  }
}

/// The follower · videos · loops line for a request, gated by the viewer's
/// stats visibility choice.
///
/// The sender of a message request is never the viewer, so there is no owner
/// exemption here: whether the loops total appears is the viewer's choice
/// alone, and it is withheld entirely when that choice is off.
class _RequestStatsLine extends ConsumerWidget {
  const _RequestStatsLine({
    required this.followerCount,
    required this.videoCount,
    required this.totalViews,
    required this.isLoading,
  });

  final int? followerCount;
  final int? videoCount;
  final int? totalViews;
  final bool isLoading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsVisibility = ref.watch(statsVisibilityPreferencesProvider);

    return ListenableBuilder(
      listenable: statsVisibility,
      builder: (context, _) {
        // A zero is not data (see [_ProfileContent]), so it is withheld the
        // same way a missing count is.
        final loopCount =
            statsVisibility.showTotalLoops && (totalViews ?? 0) > 0
            ? totalViews
            : null;
        if (!isLoading &&
            followerCount == null &&
            videoCount == null &&
            loopCount == null) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: _StatsLine(
            followerCount: followerCount,
            videoCount: videoCount,
            loopCount: loopCount,
            isLoading: isLoading,
          ),
        );
      },
    );
  }
}

/// Followers · videos · loops for the account behind a message request.
///
/// Mirrors the profile header's loading vocabulary — a Skeletonizer shimmer
/// while the counts are still arriving, bounded by [_skeletonTimeout] so a
/// pubkey the stats store never answers for does not shimmer forever. Where
/// the header then degrades each column to a `—`, this line hides instead:
/// its counts are ICU plurals whose number and noun are one string, so there
/// is no numeral to swap out without picking a plural form for a dash.
class _StatsLine extends StatefulWidget {
  const _StatsLine({
    this.followerCount,
    this.videoCount,
    this.loopCount,
    this.isLoading = false,
  });

  final int? followerCount;
  final int? videoCount;
  final int? loopCount;

  /// Whether counts are still expected. Drives the shimmer, and the timeout
  /// that eventually gives up on it.
  final bool isLoading;

  @override
  State<_StatsLine> createState() => _StatsLineState();
}

class _StatsLineState extends State<_StatsLine> {
  /// Matches the profile header's stats row, so the two surfaces give up on a
  /// silent stats store at the same moment.
  static const _skeletonTimeout = Duration(seconds: 7);

  /// Painted behind the shimmer only. The number is never legible — it exists
  /// to give the skeleton bar a realistic width.
  static const _skeletonPlaceholderCount = 99;

  Timer? _timer;
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    if (widget.isLoading) _startTimer();
  }

  @override
  void didUpdateWidget(_StatsLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading && !oldWidget.isLoading) {
      _timedOut = false;
      _startTimer();
    } else if (!widget.isLoading && oldWidget.isLoading) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(_skeletonTimeout, () {
      if (mounted) setState(() => _timedOut = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showSkeleton = widget.isLoading && !_timedOut;

    final parts = <String>[];
    if (showSkeleton) {
      // Two placeholder parts set the shimmer's width. Followers and videos
      // are the pair every account can have; loops can be withheld (viewer
      // choice, or a zero total), so a third bar could shimmer into nothing.
      parts
        ..add(
          StringUtils.compactPlural(
            _skeletonPlaceholderCount,
            l10n.messageRequestFollowersCount,
          ),
        )
        ..add(
          StringUtils.compactPlural(
            _skeletonPlaceholderCount,
            l10n.messageRequestVideosCount,
          ),
        );
    } else {
      final followerCount = widget.followerCount;
      final videoCount = widget.videoCount;
      final loopCount = widget.loopCount;
      if (followerCount != null) {
        parts.add(
          StringUtils.compactPlural(
            followerCount,
            l10n.messageRequestFollowersCount,
          ),
        );
      }
      if (videoCount != null) {
        parts.add(
          StringUtils.compactPlural(
            videoCount,
            l10n.messageRequestVideosCount,
          ),
        );
      }
      if (loopCount != null) {
        // `videoFeedLoopCountLine` declares its display string before its
        // plural selector, the reverse of the two keys above, so it cannot be
        // handed to `compactPlural` directly. Reused rather than duplicated
        // into a new key because it already carries this wording in all 22
        // locales.
        parts.add(
          StringUtils.compactPlural(
            loopCount,
            (value, display) => l10n.videoFeedLoopCountLine(display, value),
          ),
        );
      }
    }

    if (parts.isEmpty) return const SizedBox.shrink();

    return Skeletonizer(
      enabled: showSkeleton,
      effect: vineSkeletonEffectOf(context),
      child: ExcludeSemantics(
        excluding: showSkeleton,
        child: Text(
          parts.join(' \u2022 '),
          style: VineTheme.bodySmallFont(
            color: context.vineColors.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// Replaces the overture on a retired moderation notice, whose key nobody is
/// behind. "Wants to message you" is wrong twice over there: the account was
/// retired, and an enforcement notice is not a social approach.
///
/// Reuses the two ARB keys `_ClosedThreadNotice` renders in
/// `conversation_view.dart`, which the request row also already shows, so the
/// three surfaces a user crosses in one tap sequence cannot drift onto
/// different wording (#6971).
///
/// Deliberately copy only. The thread behind "View messages" carries the
/// redirect to the live support account, and this screen has been kept light
/// on controls since #8090 pulled one back out of it.
///
/// A room keeps only the closed line: the reason describes Divine
/// Moderation's move, and a room's members are whoever its author listed
/// (#10151).
class _ClosedNoticeDescription extends StatelessWidget {
  const _ClosedNoticeDescription({required this.isGroup});

  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        spacing: 8,
        children: [
          Text(
            l10n.dmRetiredThreadClosedTitle,
            style: VineTheme.titleSmallFont(
              color: context.vineColors.primaryText,
            ),
            textAlign: TextAlign.center,
          ),
          if (!isGroup)
            Text(
              l10n.dmRetiredThreadClosedBody,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}

class _MessageCountDescription extends StatelessWidget {
  const _MessageCountDescription({
    required this.displayName,
    required this.messageCount,
    required this.isGroup,
  });

  final String displayName;
  final int messageCount;

  /// A room's title is not one sender, so a room gets its own sentence.
  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final msgText = context.l10n.messageRequestMessageCount(messageCount);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        isGroup
            ? context.l10n.messageRequestGroupWantsToMessageYou(msgText)
            : context.l10n.messageRequestWantsToMessageYou(
                displayName,
                msgText,
              ),
        style: VineTheme.bodyLargeFont(
          color: context.vineColors.onSurfaceVariant,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// The bottom action strip, in the same place on every state of this screen so
/// decline does not move when the load resolves.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: children,
        ),
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({
    required this.participantPubkeys,
    required this.displayName,
    this.subject,
  });

  final List<String> participantPubkeys;

  /// The person the decline snackbar names; null for a room.
  final String? displayName;
  final String? subject;

  @override
  Widget build(BuildContext context) {
    final conversationId = context.read<RequestPreviewCubit>().conversationId;
    final isRemovalProtected = context.select(
      (RequestPreviewCubit cubit) => cubit.state.isRemovalProtected,
    );

    return _ActionBar(
      children: [
        _PrimaryActionButton(
          label: context.l10n.messageRequestViewMessagesButton,
          onTap: () {
            ConversationRouteData(
              id: conversationId,
              $extra: subject == null
                  ? participantPubkeys
                  : {
                      'participantPubkeys': participantPubkeys,
                      'subject': subject,
                    },
            ).pushReplacement(context);
          },
        ),
        // An enforcement notice is not a request to decline. Removing it is
        // permanent and it is the user's only copy of why they were actioned,
        // so the action is not offered (#6971). Which conversations those are
        // is the repository's answer, not the participants' identities: a
        // room that names the moderation account is not its notice (#10151).
        // The cubit refuses it too, for the unresolved states below.
        if (!isRemovalProtected)
          _DeclineAndRemoveButton(displayName: displayName),
      ],
    );
  }
}

/// The one action that survives an unresolved counterparty: `declineRequest`
/// takes the conversation ID, not the participants.
///
/// Not rendered at all once the repository reports the conversation protected
/// — see [_ActionButtons]. It stays on the unresolved branches, which have no
/// such answer yet, so a refusal comes back from the cubit instead.
///
/// [displayName] is null on the unresolved-counterparty states, where there is
/// no name to put in the confirmation snackbar, and for a room, whose title is
/// not one person's name (#10018); the decline still runs.
class _DeclineAndRemoveButton extends StatelessWidget {
  const _DeclineAndRemoveButton({this.displayName});

  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final conversationId = context.read<RequestPreviewCubit>().conversationId;

    return _SecondaryActionButton(
      label: context.l10n.messageRequestDeclineAndRemoveButton,
      onTap: () async {
        final cubit = context.read<MessageRequestActionsCubit>();
        if (cubit.state.status == MessageRequestActionsStatus.processing) {
          return;
        }
        final messenger = ScaffoldMessenger.of(context);
        final errorText = context.l10n.commonSomethingWentWrong;
        final name = displayName;
        // Group and unresolved requests use the generic confirmation.
        final successText = name == null
            ? context.l10n.inboxRemovedConversation
            : context.l10n.messageRequestDeclinedSnackbar(name);
        // Not an error: the row is a Divine moderation notice the cubit
        // protects. Only the unresolved states can reach it, since the action
        // bar drops this button once the peer resolves (#6971).
        final refusedText =
            context.l10n.messageRequestModerationNoticeCannotBeRemoved;
        final outcome = await cubit.declineRequest(conversationId);
        switch (outcome) {
          case DeclineRequestOutcome.failed:
            messenger.showSnackBar(
              DivineSnackbarContainer.snackBar(errorText, error: true),
            );
            return;
          case DeclineRequestOutcome.refused:
            messenger.showSnackBar(
              DivineSnackbarContainer.snackBar(refusedText),
            );
            return;
          case DeclineRequestOutcome.removed:
            break;
        }
        // safePop for the same reason as the app-bar back button above: this
        // route is deep-linkable, and a cold entry has nothing to pop (#6112).
        if (context.mounted) context.safePop(fallback: InboxPage.path);
        messenger.showSnackBar(DivineSnackbarContainer.snackBar(successText));
      },
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: double.infinity,
        child: GestureDetector(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: VineTheme.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Text(
                label,
                style: VineTheme.titleMediumFont(color: VineTheme.onPrimary),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OutlinedActionButton extends StatelessWidget {
  const _OutlinedActionButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.vineColors.surfaceContainer,
            border: Border.all(
              color: context.vineColors.outlineMuted,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              label,
              style: VineTheme.titleMediumFont(
                color: context.vineColors.accentPositive,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryActionButton extends StatelessWidget {
  const _SecondaryActionButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: double.infinity,
        child: GestureDetector(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.vineColors.surfaceContainer,
              border: Border.all(
                color: context.vineColors.outlineMuted,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Text(
                label,
                style: VineTheme.titleMediumFont(
                  color: context.vineColors.accentPositive,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
