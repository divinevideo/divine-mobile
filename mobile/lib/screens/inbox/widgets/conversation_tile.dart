// ABOUTME: Individual conversation list item for the inbox screen.
// ABOUTME: Shows avatar, display name, last message preview, and relative time.
// ABOUTME: Unread conversations show a red dot indicator next to the timestamp.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/blocs/dm/dm_hidden_members.dart';
import 'package:openvine/blocs/dm/dm_peer_name.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/localized_time_formatter.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/inbox/conversation/dm_video_target.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:openvine/screens/inbox/dm_file_preview_text.dart';
import 'package:openvine/screens/inbox/widgets/dm_group_rename_notice.dart';
import 'package:openvine/screens/inbox/widgets/dm_peer_identity.dart';
import 'package:openvine/screens/inbox/widgets/dm_peer_name_builder.dart';
import 'package:openvine/screens/inbox/widgets/group_conversation_avatar.dart';
import 'package:openvine/screens/inbox/widgets/moderation_identity.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:unified_logger/unified_logger.dart';

/// A single conversation row in the DM conversation list.
///
/// Layout matches the Figma "preview" component:
/// 40px avatar | 20px gap | content (name + timestamp row, message preview)
/// with a bottom border divider.
class ConversationTile extends ConsumerWidget {
  const ConversationTile({
    required this.conversation,
    required this.currentUserPubkey,
    required this.onTap,
    this.onLongPress,
    this.highlighted = false,
    this.displayNameOverride,
    this.subtitleOverride,
    super.key,
  });

  final DmConversation conversation;
  final String currentUserPubkey;

  /// Opens the thread, or null for a row with no thread to open — a blocked
  /// account the viewer never exchanged messages with. A null handler also
  /// drops the row's `button` semantics, so assistive tech stops promising an
  /// action that is not there.
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// When true, applies the semantic `containerLow` background tint to
  /// indicate this row is the target of an open long-press action sheet.
  final bool highlighted;

  /// Fixed display name, bypassing the kind-0 profile lookup.
  ///
  /// Needed for rows whose identity is known ahead of the network: the profile
  /// provider yields `null` until the relay client is ready, and the tile's
  /// fallback is a generated "Adjective Animal N" name, so a known account
  /// would otherwise render as a random user for the whole cold-start window.
  final String? displayNameOverride;

  /// Fixed preview line, bypassing [DmConversation.lastMessageContent].
  final String? subtitleOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuilds on any block, unblock or mute, so unblocking brings a hidden
    // member's name and last message back without a reload (#7025).
    ref.watch(blocklistVersionProvider);
    final blocklist = ref.read(contentBlocklistRepositoryProvider);

    // The member the row is named and pictured for: the peer of a one-to-one,
    // and a room's first visible member that is not a moderation key, without
    // Divine's branding (#10151).
    final named = dmConversationNamedPeer(
      participantPubkeys: conversation.participantPubkeys,
      currentUserPubkey: currentUserPubkey,
      moderationPresentation: ref.watch(moderationPresentationResolverProvider),
      isHidden: blocklist.shouldFilterFromDms,
    );
    final namedPubkey = named.pubkey;
    final peers = dmConversationPeerPubkeys(
      participantPubkeys: conversation.participantPubkeys,
      currentUserPubkey: currentUserPubkey,
    );
    // Any member, not the named one: a room is refused whole when any member
    // is, so a room that includes a retired key is closed wherever it sorts.
    final isClosedThread = peers.any(isRetiredModerationAccount);

    // A hidden member's last message hides here as it does in the thread.
    final previewHidden = dmPreviewHidden(
      conversation: conversation,
      currentUserPubkey: currentUserPubkey,
      isHidden: blocklist.shouldFilterFromDms,
      isBlockedByUs: blocklist.isBlocked,
    );

    final profileAsync = ref.watch(fetchUserProfileProvider(namedPubkey));
    final isResolving = ref.watch(
      profileIdentityResolvingProvider(namedPubkey),
    );

    // The thread and its history stay — the messages are the viewer's own copy
    // and a NIP-62 vanish cannot retract them. Only the counterparty's identity
    // is replaced.
    final isDeleted = ref.watch(profileVanishedProvider(namedPubkey));
    final moderation = named.moderation;

    // A note to yourself is named "Me", not with the viewer's own name.
    final isNoteToSelf =
        !conversation.isGroup &&
        isDmNoteToSelf(
          peerPubkeys: peers,
          currentUserPubkey: currentUserPubkey,
        );
    final peerName = dmPeerDisplayName(
      context,
      pubkeyHex: namedPubkey,
      isVanished: isDeleted,
      moderation: moderation,
      displayNameOverride:
          displayNameOverride ??
          (isNoteToSelf ? dmPeerLabels(context).noteToSelf : null),
      profile: profileAsync.asData?.value,
      isResolving: isResolving,
    );
    // A group is named for the room, not for one member: naming the row after
    // `namedPubkey` alone would hide that anyone else is in it.
    final displayName = dmConversationDisplayTitle(
      context,
      isGroup: conversation.isGroup,
      peerName: peerName,
      otherMemberNames: conversation.isGroup
          ? watchDmGroupOtherMemberNames(
              context,
              ref.watch,
              peerPubkeys: peers,
              namedPubkey: namedPubkey,
              isHidden: blocklist.shouldFilterFromDms,
            )
          : const [],
      subject: conversation.subject,
    );
    // Derived from the room title, not the peer name: a titled group resolves
    // without a profile and must not skeleton, while an untitled one is named
    // for its peer and must.
    final isIdentityResolving = isResolving && displayName.isEmpty;
    final accessibilityName = isIdentityResolving
        ? context.l10n.commonLoading
        : displayName;
    final visualDisplayName = displayName.isEmpty
        ? UserProfile.defaultDisplayNameFor(namedPubkey)
        : displayName;

    // The name above and the artwork here resolve through the same pair of
    // helpers so a row cannot name a peer one way and picture it another.
    final avatar = dmPeerAvatar(
      isVanished: isDeleted,
      moderation: moderation,
      pictureUrl: profileAsync.maybeWhen(
        data: (profile) => profile?.picture,
        orElse: () => null,
      ),
    );

    // A rename has no text: the preview says who renamed the group instead.
    final renamePreview = previewHidden ? null : _renamePreview(context, ref);
    // No "Name: " on a hidden preview: it would name the person hidden, nor on
    // a rename, whose sentence names them already.
    final senderPrefix = previewHidden || renamePreview != null
        ? null
        : _lastSenderPrefix(context, ref);

    final relativeTime = conversation.lastMessageTimestamp != null
        ? LocalizedTimeFormatter.formatConversationTimestamp(
            context.l10n,
            conversation.lastMessageTimestamp!,
            locale: Localizations.localeOf(context).toLanguageTag(),
          )
        : '';
    final openThread = onTap;

    return Semantics(
      button: openThread != null,
      // Unread state is conveyed to sighted users by the red dot + emphasized
      // preview; mirror it for assistive tech by prefixing the unread status
      // to the row label (same pattern as the notification rows).
      label: conversation.isRead
          ? context.l10n.inboxConversationTileLabel(accessibilityName)
          : context.l10n.inboxConversationTileLabelUnread(accessibilityName),
      // Only advertise the long-press affordance when there is one: the hint
      // is a promise to assistive tech, and rows built without a handler
      // (a blocked account with no chat) have no action sheet to open.
      onLongPressHint: onLongPress == null
          ? null
          : context.l10n.inboxConversationTileLongPressHint,
      child: GestureDetector(
        onTap: openThread == null
            ? null
            : () {
                Log.debug(
                  '🎯 ConversationTile tapped: ${conversation.id}',
                  name: 'ConversationTile',
                  category: LogCategory.ui,
                );
                openThread();
              },
        onLongPress: onLongPress,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: highlighted ? context.vineColors.containerLow : null,
            border: Border(
              bottom: BorderSide(color: context.vineColors.outlineDisabled),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Row(
              // Top-anchored so the avatar lines up with the name on the
              // first line whether the preview wraps to a second line or
              // not, instead of drifting down with a centered column.
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IdentitySkeletonizer(
                  isLoading: isIdentityResolving,
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: conversation.isGroup
                        ? GroupConversationAvatar(memberPubkeys: peers)
                        : UserAvatar(
                            imageUrl: avatar.imageUrl,
                            name: visualDisplayName,
                            placeholderSeed: namedPubkey,
                            size: 40,
                            contentOverride: avatar.contentOverride,
                          ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name + timestamp row
                      Row(
                        children: [
                          Expanded(
                            child: IdentitySkeletonizer(
                              isLoading: isIdentityResolving,
                              excludeSemantics: true,
                              child: DivineHeartText(
                                visualDisplayName,
                                style: VineTheme.titleMediumFont(
                                  color: context.vineColors.primaryText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          if (relativeTime.isNotEmpty) ...[
                            const SizedBox(width: 16),
                            Text(
                              relativeTime,
                              style: VineTheme.bodyMediumFont(
                                color: context.vineColors.onSurfaceMuted,
                              ),
                            ),
                          ],
                          if (!conversation.isRead) ...[
                            const SizedBox(width: 8),
                            const _UnreadDot(),
                          ],
                        ],
                      ),
                      // The closed marker ranks under an explicit override,
                      // unchanged from #6416: the one caller that can pass
                      // both is the Blocked slice's synthesised row, where
                      // "you blocked this account" is the more urgent claim.
                      if (subtitleOverride case final subtitle?) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: VineTheme.bodyMediumFont(
                            color: context.vineColors.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ] else if (isClosedThread) ...[
                        const SizedBox(height: 4),
                        const ClosedThreadSubtitle(maxLines: 2),
                      ] else if (conversation.lastMessageContent != null) ...[
                        const SizedBox(height: 4),
                        _ConversationPreviewText(
                          payload: previewHidden
                              ? _PreviewPayload(
                                  text: context.l10n.dmHiddenMessageLabel,
                                  isDivineVideoShare: false,
                                )
                              : renamePreview != null
                              ? _PreviewPayload(
                                  text: renamePreview,
                                  isDivineVideoShare: false,
                                )
                              : _previewPayload(
                                  context,
                                  conversation.lastMessageContent!,
                                  structuredShare:
                                      conversation.lastMessageIsVideoShare,
                                ),
                          emphasized: !conversation.isRead,
                          senderPrefix: senderPrefix,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The preview of a group whose last message renamed it, or null.
  ///
  /// A rename is a message with no text that carries a name (NIP-17). The
  /// sentence names what that message named the group, which differs from
  /// the row's title while the rename is still sending or when it landed
  /// after a newer one.
  String? _renamePreview(BuildContext context, WidgetRef ref) {
    final name = conversation.lastMessageSubject?.trim();
    final content = conversation.lastMessageContent;
    if (!conversation.isGroup ||
        name == null ||
        name.isEmpty ||
        content == null ||
        content.trim().isNotEmpty) {
      return null;
    }
    final sender = conversation.lastMessageSenderPubkey;
    final isMine = sender != null && pubkeysEqual(sender, currentUserPubkey);
    return dmGroupRenameText(
      context.l10n,
      name: name,
      isMine: isMine,
      senderName: isMine || sender == null || sender.isEmpty
          ? null
          : watchDmPeerName(context, ref, sender).name,
    );
  }

  /// The "Name: " that leads a group row's preview when someone other than the
  /// viewer wrote the last message, or null when the preview needs no author.
  ///
  /// A group row is titled for the room, so without it the preview reads as if
  /// the room said it. While the author's identity resolves it is null rather
  /// than a generated name, which would present a placeholder as the person.
  String? _lastSenderPrefix(BuildContext context, WidgetRef ref) {
    final sender = conversation.lastMessageSenderPubkey;
    if (!conversation.isGroup ||
        sender == null ||
        sender.isEmpty ||
        pubkeysEqual(sender, currentUserPubkey)) {
      return null;
    }
    final author = watchDmPeerName(context, ref, sender);
    if (author.isResolving) return null;
    return context.l10n.inboxConversationPreviewSenderPrefix(author.name);
  }
}

class _PreviewPayload {
  const _PreviewPayload({required this.text, required this.isDivineVideoShare});

  final String text;
  final bool isDivineVideoShare;
}

_PreviewPayload _previewPayload(
  BuildContext context,
  String rawContent, {
  required bool structuredShare,
}) {
  // This is an endsWith check against fixed short suffixes, so it can safely
  // inspect the original string without doing work proportional to its length.
  // Run it before slicing so a long legacy invite still gets the localized
  // preview instead of exposing its plaintext fallback.
  if (CollaboratorInviteService.hasInvitePlaintextSuffix(rawContent)) {
    return _PreviewPayload(
      text: context.l10n.inboxConversationCollabInvitePreview,
      isDivineVideoShare: false,
    );
  }
  if (DmSticker.isShortcode(rawContent)) {
    return _PreviewPayload(
      text: context.l10n.dmSticker,
      isDivineVideoShare: false,
    );
  }

  // A file message has no words of its own: its stored preview names the
  // kind of file, and the words are written here.
  final filePreview = DmFilePreview.fromStoredPreview(rawContent);
  if (filePreview != null) {
    return _PreviewPayload(
      text: dmFilePreviewText(context.l10n, filePreview),
      isDivineVideoShare: false,
    );
  }

  // Sender-controlled text straight from a rumor body, so it can carry
  // unpaired UTF-16 surrogates that crash the paragraph builder during
  // layout. This preview renders through plain `Text`/`Text.rich` rather than
  // `LinkifiedText`, so it does not inherit the span builder's guard and
  // sanitizes once here, ahead of every split and both output paths.
  final slice = sliceDmDisplayText(
    rawContent,
    dmPreviewDisplayCodeUnits,
  );
  final content = StringUtils.sanitizeUtf16(slice.text);

  // Drop blank lines and trim each remaining line. Shared-video DMs and
  // similar payloads arrive with a blank line between title and URL —
  // without this, `Text(maxLines: 2)` reserves height for the empty line
  // and the tile renders taller than a true one-line preview.
  final lines = content
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  final urlIndex = lines.indexWhere(divineVideoUrlLineRegex.hasMatch);
  final completeUrl =
      urlIndex >= 0 &&
      !(slice.hasMore && content.trimRight().endsWith(lines[urlIndex]));
  if (structuredShare || completeUrl) {
    final note = [
      for (final line in lines)
        if (!divineVideoUrlLineRegex.hasMatch(line) &&
            !dmVideoCitationLine.hasMatch(line))
          line,
    ];
    return _PreviewPayload(
      text: [context.l10n.inboxSharedVideoPreview, ...note].join('\n'),
      isDivineVideoShare: true,
    );
  }
  return _PreviewPayload(text: lines.join('\n'), isDivineVideoShare: false);
}

/// Two-line preview text with an optional inline camera icon prefix when
/// the last message in the conversation is a divine-video share.
class _ConversationPreviewText extends StatelessWidget {
  const _ConversationPreviewText({
    required this.payload,
    required this.emphasized,
    this.senderPrefix,
  });

  final _PreviewPayload payload;

  /// True for unread conversations: the preview renders white and semibold
  /// so unread rows stand out beyond the small dot alone.
  final bool emphasized;

  /// Names who wrote the message, ahead of everything else in the preview.
  final String? senderPrefix;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? VineTheme.labelLargeFont(color: context.vineColors.primaryText)
        : VineTheme.bodyMediumFont(color: context.vineColors.onSurfaceVariant);
    if (!payload.isDivineVideoShare) {
      return DivineHeartText(
        '${senderPrefix ?? ''}${payload.text}',
        style: style,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }
    // Icon sized to the preview text's line height so it occupies exactly
    // one line of vertical space; rendered white per design.
    final iconSize = style.fontSize! * (style.height ?? 1);
    return Text.rich(
      TextSpan(
        children: [
          if (senderPrefix != null) TextSpan(text: senderPrefix),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: DivineIcon(
                icon: DivineIconName.cameraRetro,
                color: context.vineColors.primaryText,
                size: iconSize,
              ),
            ),
          ),
          if (payload.text.isNotEmpty) TextSpan(text: payload.text),
        ],
      ),
      style: style,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _UnreadDot extends StatelessWidget {
  const _UnreadDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: VineTheme.error,
        shape: BoxShape.circle,
      ),
    );
  }
}
