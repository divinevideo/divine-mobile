// ABOUTME: Individual comment widget for flat list display
// ABOUTME: Renders a single comment with author info, content, voting controls,
// ABOUTME: and reply indicator. Long-press shows options (edit/delete or
// ABOUTME: flag/block).

import 'dart:async';
import 'dart:math';

import 'package:comments_repository/comments_repository.dart';
import 'package:count_formatter/count_formatter.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show UserProfile;
import 'package:openvine/blocs/comments/comment_composer/comment_composer_bloc.dart';
import 'package:openvine/blocs/comments/comment_reactions/comment_reactions_bloc.dart';
import 'package:openvine/blocs/comments/comments_list/comments_list_bloc.dart';
import 'package:openvine/blocs/comments/comments_list/comments_list_helpers.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/localized_time_formatter.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/nav_extensions.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/comments/comment_synthetic_video_event.dart';
import 'package:openvine/screens/comments/widgets/comment_options_modal.dart';
import 'package:openvine/screens/comments/widgets/pending_video_reply_tile.dart';
import 'package:openvine/screens/comments/widgets/video_comment_player.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_sticker_image.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/report_content_dialog.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/user_name.dart';
import 'package:unified_logger/unified_logger.dart';

/// Widget that renders a single comment in a flat list.
///
/// A reply nested under its parent is indented; one shown at the top level,
/// as every reply is in Top, names its parent's author on a "Re:" line
/// instead, unless the owner hid that parent.
/// Shows author avatar, name, timestamp, and content.
/// Includes reply and vote buttons in the actions row.
/// Long press opens options menu for any comment:
/// - Own comments: Edit, Delete
/// - Other users' comments: Flag Content, Block User, and for the video
///   owner Hide or Show comment
///
/// Uses [Comment] from the comments_repository package,
/// following clean architecture separation of UI and repository layers.
class CommentItem extends ConsumerStatefulWidget {
  const CommentItem({
    required this.comment,
    this.depth = 0,
    this.isHiddenByOwner = false,
    this.viewerOwnsVideo = false,
    this.supportsModeration = true,
    this.repliesToHiddenComment = false,
    super.key,
  });

  /// The comment to display.
  final Comment comment;

  /// Nesting depth (0 = top-level, 1+ = reply).
  final int depth;

  /// Whether the video owner hid this comment; it is then only shown because
  /// the viewer chose to see hidden comments, and says so.
  final bool isHiddenByOwner;

  /// Whether the viewer owns the video. Creator Hide/Show also requires
  /// [supportsModeration]; ownership labels do not.
  final bool viewerOwnsVideo;

  /// Whether the root has the coordinate required to save creator moderation.
  /// Ownership labels still apply when this is false, but Hide/Show does not.
  final bool supportsModeration;

  /// Whether the comment answers one the video owner hid, whose author the
  /// reply line then leaves out.
  final bool repliesToHiddenComment;

  @override
  ConsumerState<CommentItem> createState() => _CommentItemState();
}

class _CommentItemState extends ConsumerState<CommentItem> {
  bool _isHeld = false;

  @override
  Widget build(BuildContext context) {
    // The session knows who is signed in before the client's publicKey cache
    // is filled, and filling that cache rebuilds nothing (#7049).
    final signedInPubkey = ref.watch(
      nostrSessionProvider.select(
        (session) => switch (session.phase) {
          NostrSessionPhase.identityKnown ||
          NostrSessionPhase.nostrReady => session.pubkey,
          NostrSessionPhase.signedOut || NostrSessionPhase.tearingDown => null,
        },
      ),
    );
    final isCurrentUser = signedInPubkey == widget.comment.authorPubkey;
    final textScaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.5);
    final commentContent = widget.comment.content.trim();
    final showCommentText =
        commentContent.isNotEmpty && commentContent != widget.comment.videoUrl;
    // An in-flight video reply has no network videoUrl yet, so it cannot go
    // through VideoCommentPlayer — it renders as a pending tile instead
    // (#5862).
    final pendingDraftId = draftIdFromPendingVideoReplyId(widget.comment.id);
    final sticker = DmSticker.ofContent(
      widget.comment.content,
      widget.comment.emojiTags,
    );
    final isPendingComment = widget.comment.id.startsWith(
      commentPlaceholderIdPrefix,
    );
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: GestureDetector(
        onLongPressStart: isPendingComment
            ? null
            : (_) {
                setState(() {
                  _isHeld = true;
                });
              },
        onLongPress: isPendingComment
            ? null
            : () async {
                setState(() {
                  _isHeld = false;
                });
                await _showOptionsModal(context, isCurrentUser: isCurrentUser);
              },
        onLongPressCancel: isPendingComment
            ? null
            : () {
                setState(() {
                  _isHeld = false;
                });
              },
        child: ColoredBox(
          color: _isHeld
              ? context.vineColors.containerLow
              : VineTheme.transparent,
          child: _ThreadLines(
            depth: widget.depth,
            child: Padding(
              padding: EdgeInsets.only(
                left: widget.depth > 0 ? 8 : 16,
                right: 16,
                top: widget.depth > 0 ? 10 : 16,
                bottom: widget.depth > 0 ? 12 : 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CommentHeader(
                    authorPubkey: widget.comment.authorPubkey,
                    fallbackAuthorName: widget.comment.authorName,
                    fallbackAuthorAvatar: widget.comment.authorAvatar,
                    isCurrentUser: isCurrentUser,
                    relativeTime: LocalizedTimeFormatter.formatRelativeVerbose(
                      context.l10n,
                      widget.comment.createdAt.millisecondsSinceEpoch ~/ 1000,
                    ),
                    avatarSize: widget.depth >= 2 ? 28.0 : 36.0,
                  ),
                  if (widget.isHiddenByOwner) ...[
                    const SizedBox(height: 8),
                    _HiddenByOwnerLabel(
                      viewerOwnsVideo: widget.viewerOwnsVideo,
                    ),
                  ],
                  const SizedBox(height: 12),
                  // Name the parent when this reply is shown on its own.
                  if (widget.depth == 0 &&
                      widget.comment.replyToAuthorPubkey != null &&
                      !widget.repliesToHiddenComment)
                    _ReplyIndicator(
                      parentAuthorPubkey: widget.comment.replyToAuthorPubkey!,
                    ),
                  if (pendingDraftId != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PendingVideoReplyTile(
                        draftId: pendingDraftId,
                      ),
                    ),
                    if (showCommentText) ...[
                      const SizedBox(height: 12),
                      _CommentContent(
                        commentId: widget.comment.id,
                        content: commentContent,
                      ),
                    ],
                  ] else if (widget.comment.hasVideo) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 248),
                        child: VideoCommentPlayer(
                          videoUrl:
                              widget.comment
                                  .toSyntheticVideoEvent()
                                  .inlinePlayerVideoUrl ??
                              widget.comment.videoUrl!,
                          thumbnailUrl: widget.comment.thumbnailUrl,
                          blurhash: widget.comment.videoBlurhash,
                          borderRadius: BorderRadius.circular(12),
                          onOpenVideo: () => VideoDetailRouteData(
                            id: widget.comment.id,
                            $extra: VideoDetailRouteExtra(
                              initialVideo: widget.comment
                                  .toSyntheticVideoEvent(),
                            ),
                          ).push<void>(context),
                        ),
                      ),
                    ),
                    if (showCommentText) ...[
                      const SizedBox(height: 12),
                      _CommentContent(
                        commentId: widget.comment.id,
                        content: commentContent,
                      ),
                    ],
                  ] else if (sticker != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: _CommentSticker(sticker: sticker),
                      ),
                    )
                  else
                    Padding(
                      padding: EdgeInsets.only(
                        top:
                            widget.depth == 0 &&
                                widget.comment.replyToAuthorPubkey != null
                            ? 4
                            : 0,
                      ),
                      child: _CommentContent(
                        commentId: widget.comment.id,
                        content: commentContent,
                      ),
                    ),
                  if (!isPendingComment) ...[
                    const SizedBox(height: 12),
                    _ActionsRow(
                      commentId: widget.comment.id,
                      authorPubkey: widget.comment.authorPubkey,
                      addressableId: widget.comment.addressableId,
                      targetKind: widget.comment.eventKind,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showOptionsModal(
    BuildContext context, {
    required bool isCurrentUser,
  }) async {
    if (!mounted) return;

    // Capture BLoC references before async gap to avoid using context
    // after the widget may have been unmounted.
    final reactionsBloc = context.read<CommentReactionsBloc>();
    final composerBloc = context.read<CommentComposerBloc>();
    final listBloc = widget.viewerOwnsVideo
        ? context.read<CommentsListBloc>()
        : null;
    // The sheet's messenger and the root navigator outlive this row, which a
    // hide removes.
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final l10n = context.l10n;

    final CommentOptionResult? result;

    if (isCurrentUser) {
      result = await CommentOptionsModal.showForOwnComment(
        context,
        commentId: widget.comment.id,
        commentContent: widget.comment.content,
        // Edited as text, a sticker would lose its image.
        canEdit:
            DmSticker.ofContent(
              widget.comment.content,
              widget.comment.emojiTags,
            ) ==
            null,
      );
    } else {
      result = await CommentOptionsModal.showForOtherUserIntegrated(
        context,
        commentId: widget.comment.id,
        authorPubkey: widget.comment.authorPubkey,
        viewerOwnsVideo: listBloc != null && widget.supportsModeration,
        isHidden: widget.isHiddenByOwner,
      );
    }

    // Not gated on [mounted]: the author can delete the comment while the
    // sheet is open, which removes its row, and a block or delete chosen
    // then must still reach the sheet-level blocs captured above.
    if (result == null) return;

    switch (result) {
      case CommentDeleteResult():
        reactionsBloc.add(CommentDeleteRequested(widget.comment.id));
      case CommentBlockUserResult(:final authorPubkey):
        reactionsBloc.add(CommentBlockUserRequested(authorPubkey));
      case CommentModerationResult(:final hide):
        listBloc?.add(CommentModerationRequested(widget.comment, hide: hide));
        // Hiding keeps a comment out of Divine only; moderators never see it
        // unless it is reported too.
        if (hide && messenger != null) {
          _offerReport(messenger, navigator, l10n);
        }
      case CommentEditResult(:final commentId, :final content):
        // Editing a comment whose row is gone has nothing to edit.
        if (!mounted) return;
        composerBloc.add(
          CommentEditModeEntered(
            commentId: commentId,
            originalContent: content,
            originalComment: widget.comment,
            originalReplyToEventId: widget.comment.replyToEventId,
            originalReplyToAuthorPubkey: widget.comment.replyToAuthorPubkey,
          ),
        );
    }
  }

  void _offerReport(
    ScaffoldMessengerState messenger,
    NavigatorState navigator,
    AppLocalizations l10n,
  ) {
    final comment = widget.comment;
    messenger.showSnackBar(
      DivineSnackbarContainer.snackBar(
        l10n.commentHiddenReportPrompt,
        actionLabel: l10n.commentHiddenReportAction,
        duration: const Duration(seconds: 6),
        onActionPressed: () {
          // A plain button: unlike a SnackBarAction it does not dismiss the
          // banner itself.
          messenger.hideCurrentSnackBar();
          runDetached(
            ReportContentDialog.showForComment(
              navigator.context,
              commentId: comment.id,
              authorPubkey: comment.authorPubkey,
            ),
            'report a comment the owner hid',
            logName: 'CommentItem',
            category: LogCategory.ui,
          );
        },
      ),
    );
  }
}

/// Draws one [_columnWidth]-wide thread column per nesting level, up to
/// [_maxLines], on the start side of [child]; the line next to the comment is
/// the thicker one.
///
/// The lines fill a row behind the comment instead of sitting in an
/// intrinsic-height row, which measured the inline player at the full row
/// width rather than its 248 dp cap and left a gap below video replies. The
/// comment keeps one [Stack] slot at every depth, so a change of depth does
/// not rebuild it and stop a playing reply.
class _ThreadLines extends StatelessWidget {
  const _ThreadLines({required this.depth, required this.child});

  static const _maxLines = 4;
  static const _columnWidth = 24.0;

  final int depth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final lineCount = min(depth, _maxLines);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < lineCount; i++)
                SizedBox(
                  width: _columnWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: context.vineColors.containerLow,
                          width: i == lineCount - 1 ? 2 : 1,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(start: lineCount * _columnWidth),
          child: child,
        ),
      ],
    );
  }
}

/// Says that the video owner hid the comment: "Hidden by you" to the owner,
/// "Hidden by the creator" to everyone else.
class _HiddenByOwnerLabel extends StatelessWidget {
  const _HiddenByOwnerLabel({required this.viewerOwnsVideo});

  final bool viewerOwnsVideo;

  @override
  Widget build(BuildContext context) {
    final color = context.vineColors.onSurfaceVariant;
    return Row(
      spacing: 4,
      children: [
        DivineIcon(icon: DivineIconName.eyeSlash, size: 14, color: color),
        Flexible(
          child: Text(
            viewerOwnsVideo
                ? context.l10n.commentHiddenByYou
                : context.l10n.commentHiddenByCreator,
            style: VineTheme.labelSmallFont(color: color),
          ),
        ),
      ],
    );
  }
}

/// Header for a comment showing avatar, user info, timestamp, and "You" indicator.
///
/// Fetches the author profile; [isCurrentUser] comes from the parent row so the
/// marker and the long-press menu always agree.
class _CommentHeader extends ConsumerWidget {
  const _CommentHeader({
    required this.authorPubkey,
    required this.isCurrentUser,
    required this.relativeTime,
    this.fallbackAuthorName,
    this.fallbackAuthorAvatar,
    this.avatarSize = 36,
  });

  /// Public key of the comment author
  final String authorPubkey;

  /// Whether the signed-in user wrote this comment.
  final bool isCurrentUser;

  /// Relative time string (e.g., "2h ago")
  final String relativeTime;

  /// Display name returned by REST comments before the Kind 0 profile loads.
  final String? fallbackAuthorName;

  /// Avatar URL returned by REST comments before the Kind 0 profile loads.
  final String? fallbackAuthorAvatar;

  /// Avatar size (smaller for deeply nested comments)
  final double avatarSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileReactiveProvider(authorPubkey)).value;

    final trimmedFallbackName = fallbackAuthorName == null
        ? null
        : UserProfile.sanitizeDisplayName(fallbackAuthorName!).trim();
    final hasFallbackName =
        trimmedFallbackName != null && trimmedFallbackName.isNotEmpty;
    final trimmedFallbackAvatar = fallbackAuthorAvatar?.trim();
    final resolvedAvatar = profile != null
        ? profile.picture
        : (trimmedFallbackAvatar != null && trimmedFallbackAvatar.isNotEmpty
              ? trimmedFallbackAvatar
              : null);

    final profileLabel =
        profile?.bestDisplayName ??
        (hasFallbackName
            ? trimmedFallbackName
            : UserProfile.generatedNameFor(authorPubkey));
    final openProfileLabel = context.l10n.commentAuthorAvatarSemanticLabel(
      profileLabel,
    );

    void openAuthorProfile() => context.pushOtherProfile(authorPubkey);

    return IdentitySkeletonizer(
      isLoading: profile == null && !hasFallbackName,
      child: Row(
        spacing: 8,
        children: [
          UserAvatar(
            size: avatarSize,
            imageUrl: resolvedAvatar,
            placeholderSeed: authorPubkey,
            onTap: openAuthorProfile,
            semanticLabel: openProfileLabel,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      relativeTime,
                      style: VineTheme.labelSmallFont(
                        color: context.vineColors.onSurfaceMuted,
                      ),
                    ),
                    if (isCurrentUser) ...[
                      Text(
                        ' • ',
                        style: VineTheme.labelSmallFont(
                          color: context.vineColors.onSurfaceMuted,
                        ),
                      ),
                      Text(
                        context.l10n.commentAuthorYouIndicator,
                        style: VineTheme.labelSmallFont(
                          color: context.vineColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ],
                ),
                Semantics(
                  button: true,
                  label: openProfileLabel,
                  child: GestureDetector(
                    onTap: openAuthorProfile,
                    child: profile == null
                        ? Text(
                            hasFallbackName
                                ? trimmedFallbackName
                                : UserProfile.generatedNameFor(authorPubkey),
                            style: VineTheme.titleSmallFont(
                              color: context.vineColors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                        : UserName.fromUserProfile(
                            profile,
                            style: VineTheme.titleSmallFont(
                              color: context.vineColors.onSurface,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Returns true if [text] contains only emoji characters (up to 3 grapheme
/// clusters) with no text, mentions, or other content.
///
/// Handles compound emojis correctly: Dart's `.characters` segments ZWJ
/// sequences (e.g. 👨‍👩‍👧‍👦), skin-tone variants (👋🏿), flags (🇺🇸),
/// and keycap sequences (1️⃣) as single grapheme clusters. The regex then
/// validates that each grapheme consists only of emoji-related code points.
bool _isEmojiOnly(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  final graphemes = trimmed.characters;
  if (graphemes.length > 3) return false;
  // Check each grapheme is emoji (no ASCII text, no nostr: mentions).
  // Includes Emoji_Component for keycap (\u20e3) and tag sequences,
  // and Regional_Indicator for flag emojis.
  final emojiRegex = RegExp(
    // Emoji component chars (ZWJ, VS-16, keycap, skin tones, digits/#/*)
    r'^[\u200d\ufe0f\u20e30-9#*\u{1F3FB}-\u{1F3FF}'
    // BMP emoji symbols and dingbats
    r'\u00a9\u00ae\u203c\u2049'
    r'\u2194-\u2199\u21a9-\u21aa\u231a-\u231b\u2328\u23cf'
    r'\u23e9-\u23f3\u23f8-\u23fa\u24c2\u25aa-\u25ab\u25b6\u25c0'
    r'\u25fb-\u25fe\u2600-\u27bf\u2934-\u2935\u2b05-\u2b07'
    r'\u2b1b-\u2b1c\u2b50\u2b55\u3030\u303d\u3297\u3299'
    // Supplementary plane emoji (plane 1: mahjong through symbols extended-a)
    r'\u{1F000}-\u{1FFFF}'
    r']+$',
    unicode: true,
  );
  // Exclude bare ASCII digits/symbols that have \p{Emoji} but aren't
  // visually emoji (e.g. "0"-"9", "#", "*").
  final asciiTextRegex = RegExp(r'^[0-9#*]$');
  return graphemes.every(
    (g) => emojiRegex.hasMatch(g) && !asciiTextRegex.hasMatch(g),
  );
}

/// Font size for emoji-only comments (1-3 emoji with no text).
const _emojiOnlyFontSize = 40.0;

/// The size a sticker comment is drawn at.
const double _commentStickerSize = 120;

/// A comment that is a Divine sticker, drawn as the sticker instead of its
/// `:shortcode:`.
class _CommentSticker extends StatelessWidget {
  const _CommentSticker({required this.sticker});

  final DmStickerContent sticker;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: context.l10n.dmSticker,
      child: ExcludeSemantics(
        child: DmStickerImage(sticker: sticker, size: _commentStickerSize),
      ),
    );
  }
}

/// Content section of a comment showing text with parsed @mentions.
class _CommentContent extends StatelessWidget {
  const _CommentContent({required this.commentId, required this.content});

  /// ID of the comment (for reply targeting)
  final String commentId;

  /// Text content of the comment
  final String content;

  @override
  Widget build(BuildContext context) {
    final isEmoji = _isEmojiOnly(content);
    final baseStyle = isEmoji
        // Raw style: no VineTheme helper exists at the 40px emoji-only display
        // size (_emojiOnlyFontSize).
        ? TextStyle(
            color: context.vineColors.onSurface,
            fontSize: _emojiOnlyFontSize,
          )
        : VineTheme.bodyMediumFont(color: context.vineColors.onSurface);
    return LinkifiedText(
      text: content,
      style: baseStyle,
      linkStyle: baseStyle.copyWith(
        color: context.vineColors.link,
        fontWeight: FontWeight.w500,
        decoration: TextDecoration.underline,
        decorationColor: context.vineColors.link,
      ),
      mentionStyle: baseStyle.copyWith(
        color: context.vineColors.link,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline,
        decorationColor: context.vineColors.link,
      ),
    );
  }
}

class _ActionsRow extends StatelessWidget {
  const _ActionsRow({
    required this.commentId,
    required this.authorPubkey,
    this.addressableId,
    this.targetKind,
  });

  /// ID of the comment (for reply targeting and vote toggling)
  final String commentId;

  /// Pubkey of the comment author (for vote toggling)
  final String authorPubkey;

  /// The comment's own addressable coordinate, when it has one (#6124).
  final String? addressableId;

  /// The kind of the event being voted on, for NIP-25's `k` tag.
  final int? targetKind;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 20,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          identifier: 'reply_button',
          button: true,
          label: context.l10n.commentReplySemanticLabel,
          child: InkWell(
            onTap: () {
              // Bring the replied-to comment up into a keyboard-safe position
              // so the reply (which nests directly below it) lands on-screen
              // instead of behind the keyboard / below the fold (#5854). The
              // tapped comment is guaranteed on-screen here, so ensureVisible
              // reliably works. A follow-up scroll to the inserted reply itself
              // is driven by CommentsList once the placeholder appears.
              final reduceMotion = MediaQuery.of(context).disableAnimations;
              Scrollable.ensureVisible(
                context,
                alignment: 0.35,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
              context.read<CommentComposerBloc>().add(
                CommentReplyToggled(commentId),
              );
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DivineIcon(
                    icon: DivineIconName.arrowBendDownRight,
                    size: 11,
                    color: context.vineColors.onSurface,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.commentReply,
                    style: VineTheme.labelLargeFont(
                      color: context.vineColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        _CommentVoteButtons(
          commentId: commentId,
          authorPubkey: authorPubkey,
          addressableId: addressableId,
          targetKind: targetKind,
        ),
      ],
    );
  }
}

/// Upvote and downvote buttons with their respective counts.
class _CommentVoteButtons extends StatelessWidget {
  const _CommentVoteButtons({
    required this.commentId,
    required this.authorPubkey,
    this.addressableId,
    this.targetKind,
  });

  final String commentId;
  final String authorPubkey;
  final String? addressableId;
  final int? targetKind;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      CommentReactionsBloc,
      CommentReactionsState,
      ({bool isUpvoted, bool isDownvoted, int? upvotes, int? downvotes})
    >(
      selector: (state) => (
        isUpvoted: state.upvotedCommentIds.contains(commentId),
        isDownvoted: state.downvotedCommentIds.contains(commentId),
        upvotes: state.commentUpvoteCounts[commentId],
        downvotes: state.commentDownvoteCounts[commentId],
      ),
      builder: (context, voteState) {
        void toggle(Vote vote) {
          context.read<CommentReactionsBloc>().add(
            CommentVoteToggled(
              commentId: commentId,
              authorPubkey: authorPubkey,
              addressableId: addressableId,
              targetKind: targetKind,
              vote: vote,
            ),
          );
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            _CommentVoteButton(
              vote: Vote.up,
              count: voteState.upvotes,
              isSelected: voteState.isUpvoted,
              onTap: () => toggle(Vote.up),
            ),
            _CommentVoteButton(
              vote: Vote.down,
              count: voteState.downvotes,
              isSelected: voteState.isDownvoted,
              onTap: () => toggle(Vote.down),
            ),
          ],
        );
      },
    );
  }
}

class _CommentVoteButton extends StatelessWidget {
  const _CommentVoteButton({
    required this.vote,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final Vote vote;
  final int? count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (id, icon, label, selectedColor) = switch (vote) {
      Vote.up => (
        'upvote_button',
        DivineIconName.arrowFatUp,
        isSelected ? l10n.commentRemoveUpvoteLabel : l10n.commentUpvoteLabel,
        context.vineColors.accentPositive,
      ),
      Vote.down => (
        'downvote_button',
        DivineIconName.arrowFatDown,
        isSelected
            ? l10n.commentRemoveDownvoteLabel
            : l10n.commentDownvoteLabel,
        VineTheme.likeRed,
      ),
    };
    final color = isSelected
        ? selectedColor
        : context.vineColors.onSurfaceMuted;

    return Semantics(
      identifier: id,
      button: true,
      label: label,
      value: count?.toString(),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                DivineIcon(icon: icon, size: 16, color: color),
                if (count case final value?)
                  Text(
                    CountFormatter.formatCompact(
                      value,
                      locale: l10n.localeName,
                    ),
                    style: VineTheme.labelMediumFont(color: color),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows "Re: {display_name}" indicator for replies
/// Fetches parent author profile and displays their name
class _ReplyIndicator extends ConsumerWidget {
  const _ReplyIndicator({required this.parentAuthorPubkey});

  final String parentAuthorPubkey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref
        .watch(userProfileReactiveProvider(parentAuthorPubkey))
        .value;

    // bestDisplayName is the same displayName -> name chain, but sanitized:
    // a lone UTF-16 surrogate in either field crashes the paragraph builder
    // when this renders.
    final displayName =
        profile?.bestDisplayName ??
        UserProfile.generatedNameFor(parentAuthorPubkey);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.commentReplyToPrefix,
          style: VineTheme.bodySmallFont(color: VineTheme.tabIndicatorGreen),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Container(
            decoration: BoxDecoration(
              color: context.vineColors.containerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
            child: Text(
              displayName,
              style: VineTheme.bodySmallFont(
                color: VineTheme.tabIndicatorGreen,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ),
      ],
    );
  }
}
