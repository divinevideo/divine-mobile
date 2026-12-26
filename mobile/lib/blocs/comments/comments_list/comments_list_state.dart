part of 'comments_list_bloc.dart';

/// A comment row and its thread depth in the current sort mode.
///
/// Not part of bloc state — produced by
/// [CommentsListState.displayCommentsWith] on demand.
@immutable
final class CommentNode {
  const CommentNode({
    required this.comment,
    this.replies = const [],
    this.depth = 0,
  });

  /// The comment this node represents.
  final Comment comment;

  /// Replies nested under this comment, in the order of the sort mode.
  final List<CommentNode> replies;

  /// Nesting depth: 0 for a top-level row, one more per reply level.
  final int depth;
}

/// Status of the list-loading lifecycle.
enum CommentsStatus {
  /// Initial state, no data loaded yet.
  initial,

  /// Currently loading comments.
  loading,

  /// Comments loaded successfully.
  success,

  /// An error occurred while loading comments.
  failure,
}

/// l10n-friendly list-side errors.
///
/// The UI layer maps these to localized strings via [BlocListener].
enum CommentsListError {
  /// Failed to load comments from relays.
  loadFailed,

  /// The video owner's hide or restore of a comment could not be saved.
  moderationFailed,
}

/// Sort mode for the comments list.
enum CommentsSortMode {
  /// Recent threads first, with replies nested under their parent.
  newest,

  /// Threads ranked by net votes, with replies nested under their parent and
  /// ranked the same way among themselves (default).
  topEngagement,
}

/// State for the [CommentsListBloc].
///
/// Holds the canonical [commentsById] store including any optimistic
/// placeholders inserted by [CommentComposerBloc] via the outbox bridge.
final class CommentsListState extends Equatable {
  const CommentsListState({
    this.status = CommentsStatus.initial,
    this.rootEventId = '',
    this.rootEventKind = 0,
    this.rootAuthorPubkey = '',
    this.rootAddressableId,
    this.commentsById = const {},
    this.error,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
    this.hasMoreContent = true,
    this.nextOffset,
    this.sortMode = CommentsSortMode.topEngagement,
    this.newCommentIds = const {},
    this.isBackfillComplete = false,
    this.scrollToCommentId,
    this.pendingFocusCommentId,
    this.viewerPubkey,
    this.viewerBlockedAuthors = const {},
    this.moderation = CommentModeration.empty,
    this.showHiddenComments = false,
    this.topOrder,
    this.hasDisplayedComments = false,
  });

  /// The current status of the list.
  final CommentsStatus status;

  /// The root event ID (video) for these comments.
  final String rootEventId;

  /// The kind of the root event (e.g., 34236 for videos).
  final int rootEventKind;

  /// The author pubkey of the root event (video).
  final String rootAuthorPubkey;

  /// Optional addressable identifier for the root event (`kind:pubkey:d-tag`).
  ///
  /// Used for Kind 34236 addressable events so comments can be found/created
  /// using both `E` and `A` tags — see #4478 for the cache-key fix this
  /// preserves.
  final String? rootAddressableId;

  /// Comments indexed by ID for O(1) deduplication.
  /// Uses [Comment] from the repository layer.
  final Map<String, Comment> commentsById;

  /// Current sort mode for the comments list.
  final CommentsSortMode sortMode;

  /// Comments received from the real-time subscription that the user has not
  /// yet acknowledged by scrolling to the top of Recent or tapping the pill.
  final Set<String> newCommentIds;

  /// How many new comments the pill shows; see [newCommentIds].
  int get newCommentCount => newCommentIds.length;

  /// `true` once the initial relay backfill has reached EOSE; subsequent
  /// stream events represent live (post-backfill) comments and bump the
  /// [newCommentCount] pill. Lifted into state (instead of a mutable bloc
  /// instance field) per rules/state_management.md so it is observable in
  /// `blocTest` and survives state restoration. Default `false` to prevent
  /// pre-load `NewCommentsBatchReceived` events from being mis-classified as live.
  final bool isBackfillComplete;

  /// l10n-friendly error code; null when no error is pending.
  final CommentsListError? error;

  /// Whether more comments are being loaded (pagination).
  final bool isLoadingMore;

  /// Whether the last request for older comments failed. The list asks again
  /// only when the viewer scrolls, so a page that keeps failing is not
  /// requested in a loop.
  final bool loadMoreFailed;

  /// Where the next REST page of comments starts, or `null` until REST has
  /// served a page.
  ///
  /// Paging by this position, rather than by the oldest loaded comment,
  /// keeps later pages on REST, which also lists comments scoped to an
  /// earlier revision of an edited video.
  final int? nextOffset;

  /// Whether there are more comments to load.
  final bool hasMoreContent;

  /// Transient one-shot signal: the id of a comment the UI should scroll into
  /// view, such as a just-posted comment that sorted off-screen. Set on
  /// optimistic insertion or when the requested [pendingFocusCommentId] loads.
  /// Cleared by [CommentsScrollHandled] for the matching comment.
  final String? scrollToCommentId;

  /// The comment the list was opened on or was later asked to show, such as
  /// the one a tapped reply sticker replies to, until it is loaded and handed
  /// to [scrollToCommentId].
  ///
  /// The search for it ends when it is found or gives up: no more pages, the
  /// comment cap, a page that adds nothing, or a failed load.
  final String? pendingFocusCommentId;

  /// The signed-in viewer, or `null` while signed out.
  final String? viewerPubkey;

  /// The viewer's current account-scoped blocks, including late hydration.
  final Set<String> viewerBlockedAuthors;

  /// The creator's decisions plus the owner's local blocks while syncing.
  CommentModeration get effectiveModeration => isViewerRootAuthor
      ? moderation.withAutoHiddenAuthors(viewerBlockedAuthors)
      : moderation;

  /// What the video owner hid from the thread's default view (#5044).
  ///
  /// For the owner it also covers everyone they blocked, so their comments
  /// stay reviewable here instead of being dropped.
  final CommentModeration moderation;

  /// Whether the viewer chose to see the comments the owner hid.
  final bool showHiddenComments;

  /// The ids of the comments Top holds in place, in display order, or `null`
  /// until [CommentsTopOrderFrozen] fixes them. A reply is listed under its
  /// parent, so its place only orders it among the parent's other replies.
  ///
  /// Held still so a vote never moves a row under the viewer's finger
  /// (#10921). Comments posted live or by the viewer go on top as they
  /// arrive, a reply on top of its thread; a later page waits below, ranked
  /// by votes, until the next freeze places it. A switch of sort mode lets
  /// Top rank again.
  final List<String>? topOrder;

  /// Rows have been exposed during this load. Later backfill, sort or filter
  /// changes must not hide them behind the initial vote-ranking loader.
  /// This does not freeze Top; its first settled totals still place the rows.
  final bool hasDisplayedComments;

  /// Whether Top holds the list back until the vote totals it ranks by have
  /// loaded, so the comments do not jump into place when they land.
  ///
  /// Only before rows are exposed or Top first holds its order, never while
  /// the list has a comment to bring into view, and never with at most one
  /// visible comment (whose order cannot change regardless of votes).
  bool awaitsTopRanking({required bool isLoadingVoteTotals}) =>
      isLoadingVoteTotals &&
      !hasDisplayedComments &&
      sortMode == CommentsSortMode.topEngagement &&
      topOrder == null &&
      scrollToCommentId == null &&
      pendingFocusCommentId == null &&
      shownCommentsById.length > 1;

  /// Whether this root has the coordinate required to persist moderation.
  bool get supportsModeration => rootAddressableId?.isNotEmpty ?? false;

  /// Whether the viewer owns the video, and so moderates its comments.
  bool get isViewerRootAuthor {
    final viewer = viewerPubkey;
    return viewer != null && viewer.isNotEmpty && viewer == rootAuthorPubkey;
  }

  /// Whether the video owner hid [comment] from the default view.
  ///
  /// Never true for the viewer's own comments: their authors keep seeing
  /// them as they posted them.
  bool isHiddenByOwner(Comment comment) =>
      comment.authorPubkey != viewerPubkey &&
      effectiveModeration.hides(comment);

  /// Whether [comment] answers a comment the list leaves out because the
  /// video owner hid it, so its reply line must not name that comment's
  /// author.
  bool repliesToHiddenComment(Comment comment) {
    if (showHiddenComments) return false;
    final parentId = comment.replyToEventId;
    final parent = parentId == null ? null : commentsById[parentId];
    if (parent != null) return isHiddenByOwner(parent);
    // Not loaded: its author tells whether the owner hides it.
    final author = comment.replyToAuthorPubkey;
    return author != null &&
        author != viewerPubkey &&
        effectiveModeration.autoHiddenAuthors.contains(author);
  }

  /// The authors of the comments the list shows, for mention suggestions:
  /// the authors of comments the owner hid stay out.
  Iterable<String> get shownAuthorPubkeys =>
      shownCommentsById.values.map((comment) => comment.authorPubkey);

  /// The authors of every loaded comment, hidden ones included: the only
  /// accounts whose deletion requests can remove one of them.
  Set<String> get commentAuthors => {
    for (final comment in commentsById.values) comment.authorPubkey,
  };

  /// How many loaded comments the video owner hid.
  int get hiddenCommentCount =>
      commentsById.values.where(isHiddenByOwner).length;

  /// The comments the list shows: all of them while [showHiddenComments],
  /// otherwise those the video owner did not hide.
  Map<String, Comment> get shownCommentsById {
    if (showHiddenComments || hiddenCommentCount == 0) return commentsById;
    return {
      for (final entry in commentsById.entries)
        if (!isHiddenByOwner(entry.value)) entry.key: entry.value,
    };
  }

  /// Visible comments in display order, with replies nested under their
  /// visible parent.
  ///
  /// Recent orders each level by recency. Top orders each level by
  /// [topOrder], then ranks the comments it has not placed yet by net votes
  /// below them, so a reply stays with the comment it answers.
  List<CommentNode> displayCommentsWith({
    Map<String, int> upvoteCounts = const {},
    Map<String, int> downvoteCounts = const {},
  }) {
    final shown = shownCommentsById;
    final childrenMap = <String, List<Comment>>{};
    final rootComments = <Comment>[];
    for (final comment in shown.values) {
      final parentId = comment.replyToEventId;
      if (parentId == null ||
          parentId.isEmpty ||
          !shown.containsKey(parentId)) {
        rootComments.add(comment);
      } else {
        childrenMap.putIfAbsent(parentId, () => []).add(comment);
      }
    }

    final siblingOrder = sortMode == CommentsSortMode.topEngagement
        ? _topSiblingOrder(
            upvoteCounts: upvoteCounts,
            downvoteCounts: downvoteCounts,
          )
        : (Comment a, Comment b) => b.createdAt.compareTo(a.createdAt);

    List<CommentNode> buildNodes(List<Comment> comments, int depth) {
      final sorted = List<Comment>.from(comments)..sort(siblingOrder);
      return sorted.map((comment) {
        final children = childrenMap[comment.id] ?? [];
        return CommentNode(
          comment: comment,
          depth: depth,
          replies: buildNodes(children, depth + 1),
        );
      }).toList();
    }

    final result = <CommentNode>[];
    void flatten(List<CommentNode> nodes) {
      for (final node in nodes) {
        result.add(node);
        flatten(node.replies);
      }
    }

    flatten(buildNodes(rootComments, 0));
    return result;
  }

  /// Orders comments that share a parent in Top: the ones [topOrder] placed
  /// keep their place, and the rest follow, ranked by net votes.
  Comparator<Comment> _topSiblingOrder({
    required Map<String, int> upvoteCounts,
    required Map<String, int> downvoteCounts,
  }) {
    final position = {
      for (final (index, id) in (topOrder ?? const <String>[]).indexed)
        id: index,
    };
    final byVotes = commentVoteComparator(
      upvoteCounts: upvoteCounts,
      downvoteCounts: downvoteCounts,
    );
    return (a, b) => switch ((position[a.id], position[b.id])) {
      (final int pa, final int pb) => pa.compareTo(pb),
      (int(), null) => -1,
      (null, int()) => 1,
      (null, null) => byVotes(a, b),
    };
  }

  CommentsListState copyWith({
    CommentsStatus? status,
    String? rootEventId,
    int? rootEventKind,
    String? rootAuthorPubkey,
    String? rootAddressableId,
    Map<String, Comment>? commentsById,
    CommentsListError? error,
    bool? isLoadingMore,
    bool? loadMoreFailed,
    bool? hasMoreContent,
    int? nextOffset,
    CommentsSortMode? sortMode,
    Set<String>? newCommentIds,
    bool? isBackfillComplete,
    String? scrollToCommentId,
    CommentModeration? moderation,
    Set<String>? viewerBlockedAuthors,
    bool? showHiddenComments,
    List<String>? topOrder,
    bool? hasDisplayedComments,
    String? pendingFocusCommentId,
    bool clearError = false,
    bool clearScrollTo = false,
    bool clearPendingFocus = false,
    bool clearTopOrder = false,
  }) {
    return CommentsListState(
      status: status ?? this.status,
      rootEventId: rootEventId ?? this.rootEventId,
      rootEventKind: rootEventKind ?? this.rootEventKind,
      rootAuthorPubkey: rootAuthorPubkey ?? this.rootAuthorPubkey,
      rootAddressableId: rootAddressableId ?? this.rootAddressableId,
      commentsById: commentsById ?? this.commentsById,
      // Aligns with CommentComposerState / CommentReactionsState: `error` is
      // sticky until either replaced or explicitly cleared, so unrelated
      // emits (sort change, store mutation, stream tick) don't silently null
      // a pending failure before the snackbar listener can read it.
      error: clearError ? null : (error ?? this.error),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      hasMoreContent: hasMoreContent ?? this.hasMoreContent,
      nextOffset: nextOffset ?? this.nextOffset,
      sortMode: sortMode ?? this.sortMode,
      newCommentIds: newCommentIds ?? this.newCommentIds,
      isBackfillComplete: isBackfillComplete ?? this.isBackfillComplete,
      scrollToCommentId: clearScrollTo
          ? null
          : (scrollToCommentId ?? this.scrollToCommentId),
      pendingFocusCommentId: clearPendingFocus
          ? null
          : (pendingFocusCommentId ?? this.pendingFocusCommentId),
      viewerPubkey: viewerPubkey,
      viewerBlockedAuthors: viewerBlockedAuthors ?? this.viewerBlockedAuthors,
      moderation: moderation ?? this.moderation,
      showHiddenComments: showHiddenComments ?? this.showHiddenComments,
      topOrder: clearTopOrder ? null : (topOrder ?? this.topOrder),
      hasDisplayedComments: hasDisplayedComments ?? this.hasDisplayedComments,
    );
  }

  @override
  List<Object?> get props => [
    status,
    rootEventId,
    rootEventKind,
    rootAuthorPubkey,
    rootAddressableId,
    commentsById,
    error,
    isLoadingMore,
    loadMoreFailed,
    hasMoreContent,
    nextOffset,
    sortMode,
    newCommentIds,
    isBackfillComplete,
    scrollToCommentId,
    pendingFocusCommentId,
    viewerPubkey,
    viewerBlockedAuthors,
    moderation,
    showHiddenComments,
    topOrder,
    hasDisplayedComments,
  ];
}
