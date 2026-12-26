part of 'comment_composer_bloc.dart';

/// l10n-friendly composer-side errors. The UI maps these to localized
/// strings via [BlocListener].
enum ComposerError {
  /// User must sign in to post or edit comments.
  notAuthenticated,

  /// Failed to post a new top-level comment.
  postCommentFailed,

  /// Failed to post a reply to a comment.
  postReplyFailed,

  /// Failed to edit a comment (delete + repost).
  editFailed,
}

/// One-shot signal from [CommentComposerBloc] to UI: dispatch the
/// corresponding event onto [CommentsListBloc] then ack via
/// [ComposerOutboxConsumed].
///
/// Each instance is uniquely identified by its payload — Equatable comparison
/// ensures sequential outbox emissions during a single submit flow each
/// trigger the bridging listener (insert → confirm or insert → rollback).
sealed class ComposerOutbox extends Equatable {
  const ComposerOutbox();

  @override
  bool? get stringify => true;
}

/// Inserts an optimistic placeholder into the canonical list store.
final class ComposerOutboxInsertPlaceholder extends ComposerOutbox {
  const ComposerOutboxInsertPlaceholder(this.placeholder);

  final Comment placeholder;

  @override
  List<Object?> get props => [placeholder.id, placeholder.content];
}

/// Replaces the placeholder with the confirmed canonical comment from the
/// relay's broadcast.
final class ComposerOutboxConfirmPlaceholder extends ComposerOutbox {
  const ComposerOutboxConfirmPlaceholder({
    required this.placeholderId,
    required this.confirmed,
  });

  final String placeholderId;
  final Comment confirmed;

  @override
  List<Object?> get props => [placeholderId, confirmed.id];
}

/// Rolls back the placeholder after publish failed.
final class ComposerOutboxRollbackPlaceholder extends ComposerOutbox {
  const ComposerOutboxRollbackPlaceholder(this.placeholderId);

  final String placeholderId;

  @override
  List<Object?> get props => [placeholderId];
}

/// Replaces the original comment with the newly posted one (edit flow).
final class ComposerOutboxReplaceComment extends ComposerOutbox {
  const ComposerOutboxReplaceComment({
    required this.oldId,
    required this.newComment,
  });

  final String oldId;
  final Comment newComment;

  @override
  List<Object?> get props => [oldId, newComment.id];
}

/// A sticker picked to comment with, waiting in the field to be sent.
final class PendingCommentSticker extends Equatable {
  const PendingCommentSticker({required this.content, required this.emojiTag});

  /// The sticker's `:shortcode:`.
  final String content;

  /// The NIP-30 `emoji` tag pointing at the sticker's image.
  final List<String> emojiTag;

  @override
  List<Object?> get props => [content, emojiTag];
}

/// State for the [CommentComposerBloc].
final class CommentComposerState extends Equatable {
  const CommentComposerState({
    this.mainInputText = '',
    this.replyInputText = '',
    this.activeReplyCommentId,
    this.activeEditCommentId,
    this.activeEditOriginalReplyToEventId,
    this.activeEditOriginalReplyToAuthorPubkey,
    this.activeEditOriginalComment,
    this.editInputText = '',
    this.draftRevision = 0,
    this.mentionQuery = '',
    this.mentionSuggestions = const [],
    this.activeMentions = const {},
    this.activeMentionBindings = const [],
    this.error,
    this.outbox,
    this.mainPendingSticker,
    this.replyPendingSticker,
  });

  /// Text content of the main comment input.
  final String mainInputText;

  /// Text content of the active reply input.
  final String replyInputText;

  /// ID of the comment currently being replied to (shows reply input).
  final String? activeReplyCommentId;

  /// ID of the comment currently being edited (null = not editing).
  final String? activeEditCommentId;

  /// `replyToEventId` of the comment being edited (preserved across the
  /// delete + repost so the new comment retains the same threading).
  final String? activeEditOriginalReplyToEventId;

  /// `replyToAuthorPubkey` of the comment being edited.
  final String? activeEditOriginalReplyToAuthorPubkey;

  /// Snapshot of the canonical comment being edited.
  final Comment? activeEditOriginalComment;

  /// Text content of the edit input buffer.
  final String editInputText;

  /// Advances on `copyWith(replaceDraft: true)` and never on typing, so a late
  /// echo of typed text cannot reset the field's text or cursor. Reply and
  /// edit switches reach the field through their ids instead.
  final int draftRevision;

  /// Draft currently visible in the composer.
  String get activeInputText {
    if (activeEditCommentId != null) return editInputText;
    if (activeReplyCommentId != null) return replyInputText;
    return mainInputText;
  }

  /// Current @mention query text (after the @ symbol).
  final String mentionQuery;

  /// Mention suggestions for autocomplete overlay.
  final List<MentionSuggestion> mentionSuggestions;

  /// Active mention mappings: displayName -> full hex pubkey.
  /// Populated when user selects a mention suggestion; consumed on submit
  /// to canonicalize `@displayName` through `MentionResolutionService`.
  final Map<String, String> activeMentions;

  /// Selected mention bindings tied to the visible token range at selection
  /// time. These prevent deleted or cross-input stale selections from
  /// publishing mention tags.
  final List<MentionBinding> activeMentionBindings;

  /// Error type for l10n-friendly error handling.
  /// UI layer maps this to a localized string via BlocListener.
  final ComposerError? error;

  /// One-shot signal for the UI to bridge into [CommentsListBloc].
  ///
  /// The UI listener fires when this transitions from null → non-null or
  /// from one value to another. After dispatching the corresponding list
  /// event, the listener emits [ComposerOutboxConsumed] which clears this
  /// back to null.
  final ComposerOutbox? outbox;

  /// Stickers belong to their respective draft, just like the text buffers.
  final PendingCommentSticker? mainPendingSticker;
  final PendingCommentSticker? replyPendingSticker;

  /// The sticker in the visible composer. Editing never offers stickers.
  PendingCommentSticker? get pendingSticker {
    if (activeEditCommentId != null) return null;
    return activeReplyCommentId == null
        ? mainPendingSticker
        : replyPendingSticker;
  }

  /// Returns a copy with input/reply/edit state and outbox optionally updated.
  ///
  /// Pass `replaceDraft: true` when the bloc rewrites a draft itself, so the
  /// field picks up the change.
  /// Pass `clearError: true` to clear [error] explicitly. `clearOutbox: true`
  /// clears the outbox (used by the [ComposerOutboxConsumed] handler).
  CommentComposerState copyWith({
    String? mainInputText,
    String? replyInputText,
    String? activeReplyCommentId,
    String? activeEditCommentId,
    String? activeEditOriginalReplyToEventId,
    String? activeEditOriginalReplyToAuthorPubkey,
    Comment? activeEditOriginalComment,
    String? editInputText,
    String? mentionQuery,
    List<MentionSuggestion>? mentionSuggestions,
    Map<String, String>? activeMentions,
    List<MentionBinding>? activeMentionBindings,
    ComposerError? error,
    ComposerOutbox? outbox,
    PendingCommentSticker? mainPendingSticker,
    PendingCommentSticker? replyPendingSticker,
    bool replaceDraft = false,
    bool clearError = false,
    bool clearOutbox = false,
    bool clearMainSticker = false,
    bool clearReplySticker = false,
  }) {
    return CommentComposerState(
      mainInputText: mainInputText ?? this.mainInputText,
      replyInputText: replyInputText ?? this.replyInputText,
      activeReplyCommentId: activeReplyCommentId ?? this.activeReplyCommentId,
      activeEditCommentId: activeEditCommentId ?? this.activeEditCommentId,
      activeEditOriginalReplyToEventId:
          activeEditOriginalReplyToEventId ??
          this.activeEditOriginalReplyToEventId,
      activeEditOriginalReplyToAuthorPubkey:
          activeEditOriginalReplyToAuthorPubkey ??
          this.activeEditOriginalReplyToAuthorPubkey,
      activeEditOriginalComment:
          activeEditOriginalComment ?? this.activeEditOriginalComment,
      editInputText: editInputText ?? this.editInputText,
      draftRevision: replaceDraft ? draftRevision + 1 : draftRevision,
      mentionQuery: mentionQuery ?? this.mentionQuery,
      mentionSuggestions: mentionSuggestions ?? this.mentionSuggestions,
      activeMentions: activeMentions ?? this.activeMentions,
      activeMentionBindings:
          activeMentionBindings ?? this.activeMentionBindings,
      error: clearError ? null : (error ?? this.error),
      outbox: clearOutbox ? null : (outbox ?? this.outbox),
      mainPendingSticker: clearMainSticker
          ? null
          : (mainPendingSticker ?? this.mainPendingSticker),
      replyPendingSticker: clearReplySticker
          ? null
          : (replyPendingSticker ?? this.replyPendingSticker),
    );
  }

  /// Clears the active reply: drops [activeReplyCommentId],
  /// [replyInputText], the reply sticker, the mention overlay state, and the
  /// reply's selected mentions. The autocomplete overlay collapses with the
  /// reply input.
  CommentComposerState clearActiveReply() {
    return CommentComposerState(
      mainInputText: mainInputText,
      activeEditCommentId: activeEditCommentId,
      activeEditOriginalReplyToEventId: activeEditOriginalReplyToEventId,
      activeEditOriginalReplyToAuthorPubkey:
          activeEditOriginalReplyToAuthorPubkey,
      activeEditOriginalComment: activeEditOriginalComment,
      editInputText: editInputText,
      draftRevision: draftRevision,
      error: error,
      outbox: outbox,
      mainPendingSticker: mainPendingSticker,
    );
  }

  /// Clears edit mode: drops [activeEditCommentId], [editInputText], the
  /// preserved original threading info, AND the edit composer's mention
  /// overlay/selection state. Matches the pre-split behavior — selected
  /// mentions are scoped to one composer and don't carry across edit close.
  CommentComposerState clearEditMode() {
    return CommentComposerState(
      mainInputText: mainInputText,
      replyInputText: replyInputText,
      activeReplyCommentId: activeReplyCommentId,
      draftRevision: draftRevision,
      error: error,
      outbox: outbox,
      mainPendingSticker: mainPendingSticker,
      replyPendingSticker: replyPendingSticker,
    );
  }

  @override
  List<Object?> get props => [
    mainInputText,
    replyInputText,
    activeReplyCommentId,
    activeEditCommentId,
    activeEditOriginalReplyToEventId,
    activeEditOriginalReplyToAuthorPubkey,
    activeEditOriginalComment,
    editInputText,
    draftRevision,
    mentionQuery,
    mentionSuggestions,
    activeMentions,
    activeMentionBindings,
    error,
    outbox,
    mainPendingSticker,
    replyPendingSticker,
  ];
}
