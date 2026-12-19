// ABOUTME: The comments sheet's composer: the DM composer's bar, with a row
// ABOUTME: of video reply, sticker and emoji under the text, and send at its end.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mentions/mention_suggestion.dart';
import 'package:openvine/mentions/mention_text_editing.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_composer_attachments.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_sticker_image.dart';
import 'package:openvine/screens/inbox/conversation/widgets/message_input_bar.dart';
import 'package:openvine/widgets/mentions/mention_overlay.dart';

/// Input for posting a comment, a reply to one, or an edit of one's own.
///
/// It is the same bar as the DM composer: the text, and, while the field is
/// in use, a row of actions under it with send at its end. A reply or an
/// edit says so under the text, with an X that cancels it, and mention
/// suggestions show above the bar.
class CommentInput extends StatelessWidget {
  const CommentInput({
    required this.controller,
    required this.onSubmit,
    this.onChanged,
    this.replyToDisplayName,
    this.onCancelReply,
    this.isEditing = false,
    this.onCancelEdit,
    this.focusNode,
    this.mentionSuggestions = const [],
    this.onMentionQuery,
    this.onMentionSelected,
    this.onVideoReplyPressed,
    this.onStickerPressed,
    this.pendingSticker,
    this.onRemoveSticker,
    super.key,
  });

  /// Text editing controller for the input field.
  final TextEditingController controller;

  /// Callback when the send button is pressed.
  final VoidCallback onSubmit;

  /// Callback when the text changes.
  final ValueChanged<String>? onChanged;

  /// Display name of the user being replied to (null if not a reply).
  final String? replyToDisplayName;

  /// Callback when the cancel reply button is pressed.
  final VoidCallback? onCancelReply;

  /// Whether the input is in edit mode.
  final bool isEditing;

  /// Callback when the cancel edit button is pressed.
  final VoidCallback? onCancelEdit;

  /// Focus node for the text field to allow programmatic focus.
  final FocusNode? focusNode;

  /// Mention suggestions for autocomplete overlay.
  final List<MentionSuggestion> mentionSuggestions;

  /// Callback fired with the query text after '@'.
  final ValueChanged<String>? onMentionQuery;

  /// Callback fired with (hex pubkey, displayName, start, exclusive end) when a
  /// mention is selected.
  final void Function(
    String pubkey,
    String displayName,
    int start,
    int end,
  )?
  onMentionSelected;

  /// Callback fired when the user wants to record a video comment.
  final VoidCallback? onVideoReplyPressed;

  /// Callback fired when the user wants to pick a sticker to send.
  final VoidCallback? onStickerPressed;

  /// The sticker waiting in the field, sent with the next send.
  final DmStickerContent? pendingSticker;

  /// Callback fired when the waiting sticker is taken out of the field.
  final VoidCallback? onRemoveSticker;

  /// The gap above the suggestions: the bar's own top padding, which is the
  /// gap below them.
  static const double _suggestionsGap = 16;

  static const double _dividerHeight = 2;

  /// Room always kept for the suggestions while they are open: about one row.
  static const double _suggestionRowHeight = 56;

  void _handleTextChanged(String text) {
    final cursorPos = controller.selection.baseOffset;
    if (cursorPos >= 0) {
      onMentionQuery?.call(activeMentionQuery(text, cursorPos) ?? '');
    }
    onChanged?.call(text);
  }

  void _handleMentionSelected(String pubkey, String displayName) {
    final text = controller.text;
    final cursorPos = controller.selection.baseOffset;
    if (cursorPos < 0) return;

    // Replace @query with @displayName (human-readable). The BLoC keeps the
    // selected hex pubkey and canonicalizes the text on submit.
    final insertion = applyMentionSelection(
      text: text,
      cursor: cursorPos,
      display: displayName,
    );
    if (insertion == null) return;

    controller
      ..text = insertion.text
      ..selection = TextSelection.collapsed(offset: insertion.selection);

    onMentionSelected?.call(
      pubkey,
      displayName,
      insertion.start,
      insertion.end,
    );
    onChanged?.call(insertion.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isReplying = replyToDisplayName != null;
    final sticker = pendingSticker;
    // The room the bar may take: all the sheet gives, less this widget's own
    // top edge, and less one row of suggestions while they are open. Short of
    // room, the bar gives up lines of text before anything leaves the screen.
    final topEdge = mentionSuggestions.isEmpty
        ? _dividerHeight
        : _suggestionsGap + _suggestionRowHeight;
    return TextFieldTapRegion(
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The sheet leaves the composer's top edge to it: a divider under
            // the comments, or the suggestions with the same gap above them as
            // the bar keeps below.
            if (mentionSuggestions.isEmpty)
              Divider(
                height: _dividerHeight,
                color: context.vineColors.surfaceContainer,
              )
            else ...[
              const SizedBox(height: _suggestionsGap),
              Flexible(
                child: MentionOverlay(
                  suggestions: mentionSuggestions,
                  onSelect: _handleMentionSelected,
                  // The same fill as the field below it.
                  backgroundColor: context.vineColors.surfaceContainer,
                ),
              ),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(0, constraints.maxHeight - topEdge),
              ),
              child: MessageInputBar(
                controller: controller,
                focusNode: focusNode,
                // The comments sheet clears the field once the post is accepted.
                clearOnSend: false,
                onSend: (_) => onSubmit(),
                onChanged: _handleTextChanged,
                canSendWithoutText: sticker != null,
                textCapitalization: TextCapitalization.sentences,
                // A new comment is usually one line, so the keyboard's action
                // key posts it; a reply or an edit keeps it for new lines.
                sendsOnEnter: !isReplying && !isEditing,
                // Comments are not read as markdown, and have no DM size limit.
                offersFormatting: false,
                maxLength: null,
                checksSpelling: true,
                hintText: isEditing
                    ? l10n.commentsInputHintEdit
                    : l10n.commentsInputHint,
                fieldSemanticIdentifier: 'comment_text_field',
                fieldSemanticLabel: isEditing
                    ? l10n.commentsInputSemanticLabelEdit
                    : isReplying
                    ? l10n.commentsInputSemanticLabelReply
                    : l10n.commentsInputSemanticLabel,
                fieldSemanticHint: isEditing
                    ? l10n.commentsInputSemanticHintEdit
                    : isReplying
                    ? l10n.commentsInputSemanticHintReply
                    : l10n.commentsInputSemanticHint,
                sendSemanticLabel: l10n.videoOverlayCommentBarSendLabel,
                sendSemanticIdentifier: 'send_comment_button',
                // The waiting sticker steps aside while people are suggested, so
                // the list gets its room; it is still sent, and shows again once
                // the list closes.
                attachments: sticker == null || mentionSuggestions.isNotEmpty
                    ? null
                    : _PendingSticker(
                        sticker: sticker,
                        onRemove: onRemoveSticker,
                      ),
                footer: isEditing
                    ? _EditIndicator(onCancel: onCancelEdit!)
                    : isReplying
                    ? _ReplyIndicator(
                        displayName: replyToDisplayName!,
                        onCancel: onCancelReply!,
                      )
                    : null,
                // An edit changes only the text.
                actions: [
                  if (!isEditing && onVideoReplyPressed != null)
                    MessageInputButtonAction(
                      icon: DivineIconName.videoCamera,
                      semanticLabel: l10n.commentsRecordVideoButtonLabel,
                      semanticIdentifier: 'record_video_comment_button',
                      onPressed: onVideoReplyPressed,
                    ),
                  if (!isEditing && onStickerPressed != null)
                    MessageInputButtonAction(
                      icon: DivineIconName.sticker,
                      semanticLabel: l10n.dmAttachSticker,
                      semanticIdentifier: 'comment_sticker_button',
                      onPressed: onStickerPressed,
                    ),
                  const MessageInputEmojiAction(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The sticker waiting in the field, with an X that takes it out.
class _PendingSticker extends StatelessWidget {
  const _PendingSticker({required this.sticker, required this.onRemove});

  final DmStickerContent sticker;
  final VoidCallback? onRemove;

  static const double _size = 64;

  /// The X's tap area, centred on the sticker's top end corner, reaches this
  /// far past it, so the tile makes room for it.
  static const double _overhang = 22;

  @override
  Widget build(BuildContext context) {
    // Starts where the DM composer's attachments do.
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = math.min(_size + _overhang, constraints.maxHeight);
        final size = math.min(_size, height);
        return Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: SizedBox(
              width: _size + _overhang,
              height: height,
              child: Stack(
                children: [
                  PositionedDirectional(
                    start: 0,
                    top: height - size,
                    width: size,
                    height: size,
                    child: Semantics(
                      image: true,
                      label: context.l10n.dmSticker,
                      child: ExcludeSemantics(
                        child: DmStickerImage(sticker: sticker, size: size),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    end: 0,
                    top: 0,
                    child: ComposerRemoveButton(onPressed: onRemove),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Edit indicator showing the comment is being edited.
class _EditIndicator extends StatelessWidget {
  const _EditIndicator({required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onCancel,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: 16,
          end: 16,
          bottom: 8,
        ),
        child: Row(
          children: [
            Flexible(
              child: Text(
                context.l10n.commentsInputEditingLabel,
                style: VineTheme.bodySmallFont(
                  color: VineTheme.tabIndicatorGreen,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              child: const DivineIcon(
                icon: DivineIconName.x,
                size: 16,
                color: VineTheme.tabIndicatorGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reply indicator showing who is being replied to.
class _ReplyIndicator extends StatelessWidget {
  const _ReplyIndicator({required this.displayName, required this.onCancel});

  final String displayName;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onCancel,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: 16,
          end: 16,
          bottom: 8,
        ),
        child: Row(
          children: [
            Flexible(
              child: Text(
                '${context.l10n.commentReplyToPrefix} $displayName',
                style: VineTheme.bodySmallFont(
                  color: VineTheme.tabIndicatorGreen,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              child: const DivineIcon(
                icon: DivineIconName.x,
                size: 16,
                color: VineTheme.tabIndicatorGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
