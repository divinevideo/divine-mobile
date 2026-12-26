part of 'comments_list_bloc.dart';

/// A fresh snapshot of the viewer's account-scoped blocks.
final class _ViewerBlockedAuthorsChanged extends CommentsListEvent {
  const _ViewerBlockedAuthorsChanged(this.authors);
  final Set<String> authors;
}

/// Base class for all comments-list events.
sealed class CommentsListEvent {
  const CommentsListEvent();
}

/// Request to load (or refresh) comments for a video.
final class CommentsLoadRequested extends CommentsListEvent {
  const CommentsLoadRequested();
}

/// Request to load more (older) comments for pagination.
final class CommentsLoadMoreRequested extends CommentsListEvent {
  const CommentsLoadMoreRequested();
}

/// Change the sort order for comments.
final class CommentsSortModeChanged extends CommentsListEvent {
  const CommentsSortModeChanged(this.sortMode);

  final CommentsSortMode sortMode;
}

/// Fixes the Top position of every loaded comment that has none yet.
///
/// The UI sends it when the vote reads settle, when the viewer switches to
/// Top, and on each vote with the totals from before it, so a vote never
/// moves a row (#10921).
final class CommentsTopOrderFrozen extends CommentsListEvent {
  const CommentsTopOrderFrozen({
    required this.upvoteCounts,
    required this.downvoteCounts,
  });

  /// Upvotes per comment id that the comments are ranked by.
  final Map<String, int> upvoteCounts;

  /// Downvotes per comment id that the comments are ranked by.
  final Map<String, int> downvoteCounts;
}

/// Comments received from the real-time subscription within one window.
///
/// A burst arrives as one event, so it costs one state update and none of it
/// is dropped (#6744).
final class NewCommentsBatchReceived extends CommentsListEvent {
  const NewCommentsBatchReceived(this.comments);

  /// The comments received, in the order they arrived.
  final List<Comment> comments;
}

/// The view exposed nonempty rows after the initial loading/ranking gate.
/// Keeps later backfill from reopening that gate; does not freeze Top order.
final class CommentsRowsDisplayed extends CommentsListEvent {
  const CommentsRowsDisplayed();
}

/// The relay backfill reached EOSE; subsequent events are live.
///
/// Fires again each time the subscription is replayed, after a reconnect or
/// AUTH, once the relay has re-sent its stored comments.
final class CommentsInitialBackfillCompleted extends CommentsListEvent {
  const CommentsInitialBackfillCompleted();
}

/// User acknowledged the new comments (e.g., tapped the pill or scrolled to top).
final class NewCommentsAcknowledged extends CommentsListEvent {
  const NewCommentsAcknowledged();
}

/// The viewer shows or hides again the comments the video owner hid.
final class HiddenCommentsVisibilityToggled extends CommentsListEvent {
  const HiddenCommentsVisibilityToggled();
}

/// The video owner hides [comment] from the thread's default view, or shows
/// it again when [hide] is false.
final class CommentModerationRequested extends CommentsListEvent {
  const CommentModerationRequested(this.comment, {required this.hide});

  final Comment comment;
  final bool hide;
}

/// Clear any transient error.
final class CommentsListErrorCleared extends CommentsListEvent {
  const CommentsListErrorCleared();
}

/// The viewer asked to see [commentId] in a thread that is already open, such
/// as by clicking the comment shown over the video.
final class CommentsFocusRequested extends CommentsListEvent {
  const CommentsFocusRequested(this.commentId);

  final String commentId;
}

/// The UI has handled a scroll request for [commentId].
final class CommentsScrollHandled extends CommentsListEvent {
  const CommentsScrollHandled(this.commentId);

  final String commentId;
}

// Cross-bloc store-mutation intents. Dispatched by the UI in response to
// outbox signals from [CommentComposerBloc] and [CommentReactionsBloc]. The
// list bloc owns the canonical [Comment] store; these events are the only
// path through which other blocs can mutate it, preserving the rule that
// BLoCs do not depend on or dispatch to each other (see
// rules/state_management.md).

/// Insert an optimistic placeholder comment.
final class OptimisticCommentInserted extends CommentsListEvent {
  const OptimisticCommentInserted(this.placeholder);

  final Comment placeholder;
}

/// Replace a placeholder with its confirmed canonical comment.
///
/// Race-safe: if the canonical comment is already in the store (because the
/// relay echo arrived first via [NewCommentsBatchReceived]), the handler
/// removes any leftover placeholder and is otherwise a no-op.
final class OptimisticCommentConfirmed extends CommentsListEvent {
  const OptimisticCommentConfirmed({
    required this.placeholderId,
    required this.confirmed,
  });

  final String placeholderId;
  final Comment confirmed;
}

/// Roll back a placeholder after publish failed.
final class OptimisticCommentRolledBack extends CommentsListEvent {
  const OptimisticCommentRolledBack(this.placeholderId);

  final String placeholderId;
}

/// Replace an existing comment with a fresh canonical one (edit flow).
final class CommentReplacedInStore extends CommentsListEvent {
  const CommentReplacedInStore({required this.oldId, required this.newComment});

  final String oldId;
  final Comment newComment;
}

/// Remove a single comment from the store (post-delete cleanup).
final class CommentRemovedFromStore extends CommentsListEvent {
  const CommentRemovedFromStore(this.commentId);

  final String commentId;
}

/// A live NIP-09 deletion request named a comment. The comment is removed only
/// when the request applies to it, that is when its author signed it.
final class CommentDeletionReceived extends CommentsListEvent {
  const CommentDeletionReceived(this.deletion);

  final CommentDeletion deletion;
}

/// Remove every comment authored by [authorPubkey] (post-block cleanup).
///
/// On the viewer's own video the comments stay, hidden by default, because
/// the owner's block is comment moderation there (#5044).
final class CommentsRemovedByAuthorFromStore extends CommentsListEvent {
  const CommentsRemovedByAuthorFromStore(this.authorPubkey);

  final String authorPubkey;
}
