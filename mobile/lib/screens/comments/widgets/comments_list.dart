// ABOUTME: Comments list widget with loading, error, and empty states
// ABOUTME: Renders comments in a flat list using CommentItem widget

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/comments/comment_reactions/comment_reactions_bloc.dart';
import 'package:openvine/blocs/comments/comments_list/comments_list_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/comments/widgets/widgets.dart';

class CommentsList extends StatefulWidget {
  const CommentsList({
    required this.showClassicVineNotice,
    required this.scrollController,
    super.key,
  });

  final bool showClassicVineNotice;
  final ScrollController scrollController;

  @override
  State<CommentsList> createState() => _CommentsListState();
}

class _CommentsListState extends State<CommentsList> {
  /// Attached to the single comment the list should scroll into view
  /// ([CommentsListState.scrollToCommentId]); lets us resolve its render
  /// object for `ensureVisible` even though the list is index-built (#5854).
  final GlobalKey _scrollTargetKey = GlobalKey();

  /// The ids of the comments the list shows, in order, as last built; the
  /// scroll target's place among them tells where to jump while it is not
  /// built yet.
  List<String> _shownIds = const [];

  /// How often the list jumps towards a scroll target it has not built yet.
  /// Each jump lays out more of the list, which sharpens the estimate of
  /// where the target lies.
  static const _maxJumpsTowardsTarget = 5;

  /// How far from the end of the list the next page of older comments is
  /// asked for, so it is usually in before the viewer gets there.
  static const _loadMoreExtent = 600.0;

  /// How long after opening Top waits for the vote totals before it lists
  /// the comments anyway. A relay that does not settle can hold a vote read
  /// for 20 seconds.
  static const _maxTopRankingWait = Duration(seconds: 3);

  late final Timer _topRankingWait;

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
    _topRankingWait = Timer(_maxTopRankingWait, () => setState(() {}));
  }

  @override
  void dispose() {
    _topRankingWait.cancel();
    widget.scrollController.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (!widget.scrollController.hasClients) return;
    final bloc = context.read<CommentsListBloc>();
    final state = bloc.state;
    final position = widget.scrollController.position;
    // Scrolling to the top of Recent reveals the latest comments.
    if (position.pixels <= 0 &&
        state.sortMode == CommentsSortMode.newest &&
        state.newCommentCount > 0) {
      bloc.add(const NewCommentsAcknowledged());
    }
    _loadMoreNearEnd(position, scrolled: true);
  }

  /// Asks for the next page of older comments once the end of the list is
  /// within [_loadMoreExtent], including when the comments do not fill it.
  ///
  /// After a failed page only a scroll asks again: the failure takes the
  /// spinner row away, and that change of size alone would repeat the request.
  void _loadMoreNearEnd(ScrollMetrics metrics, {bool scrolled = false}) {
    final bloc = context.read<CommentsListBloc>();
    final state = bloc.state;
    if (metrics.extentAfter < _loadMoreExtent &&
        state.status == CommentsStatus.success &&
        state.hasMoreContent &&
        !state.isLoadingMore &&
        (scrolled || !state.loadMoreFailed)) {
      bloc.add(const CommentsLoadMoreRequested());
    }
  }

  /// Scrolls the flagged comment into view after the next frame (so the target
  /// item is laid out), then acks the one-shot signal, unless a newer target
  /// has replaced [commentId]. A target the list has not built yet, such as a
  /// comment far down that the list was opened on, is jumped towards first,
  /// [_maxJumpsTowardsTarget] times at most.
  void _scrollToTarget(String commentId, [int jumps = 0]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<CommentsListBloc>();
      if (bloc.state.scrollToCommentId != commentId) return;
      final targetContext = _scrollTargetKey.currentContext;
      if (targetContext == null &&
          jumps < _maxJumpsTowardsTarget &&
          _jumpTowardsTarget(commentId)) {
        _scrollToTarget(commentId, jumps + 1);
        return;
      }
      if (targetContext != null) {
        final reduceMotion = MediaQuery.of(context).disableAnimations;
        Scrollable.ensureVisible(
          targetContext,
          alignment: 0.3,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      bloc.add(CommentsScrollHandled(commentId));
    });
  }

  /// Jumps to where the scroll target should lie, estimated from its place
  /// among [_shownIds]; `false` when the list does not show it.
  bool _jumpTowardsTarget(String commentId) {
    final index = _shownIds.indexOf(commentId);
    if (index < 0 || !widget.scrollController.hasClients) return false;
    final position = widget.scrollController.position;
    final share = _shownIds.length < 2 ? 0.0 : index / (_shownIds.length - 1);
    position.jumpTo(
      (position.maxScrollExtent * share).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // Match TikTok / Instagram Reels: any interaction with the comments
    // area (tap on a comment, drag to scroll) dismisses the keyboard so
    // the user can read other comments unobstructed. Draft text in the
    // input is retained — re-tapping the input restores focus.
    //
    // The Listener catches taps anywhere in the list (including dead
    // space and on comment items themselves) without competing in the
    // gesture arena, so existing tap handlers (reply, vote, navigate to
    // profile) still run normally afterwards. The ListView's
    // [ScrollViewKeyboardDismissBehavior.onDrag] covers the scroll case
    // idiomatically.
    return BlocListener<CommentsListBloc, CommentsListState>(
      listenWhen: (prev, next) =>
          prev.scrollToCommentId != next.scrollToCommentId &&
          next.scrollToCommentId != null,
      listener: (_, state) => _scrollToTarget(state.scrollToCommentId!),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        child: BlocBuilder<CommentsListBloc, CommentsListState>(
          builder: (context, state) {
            if (state.status == CommentsStatus.loading) {
              return _LoadingState(scrollController: widget.scrollController);
            }

            if (state.status == CommentsStatus.failure) {
              return _ErrorState(scrollController: widget.scrollController);
            }

            return BlocSelector<
              CommentReactionsBloc,
              CommentReactionsState,
              ({
                Map<String, int> upvotes,
                Map<String, int> downvotes,
                bool isLoading,
              })
            >(
              selector: (s) => (
                upvotes: s.commentUpvoteCounts,
                downvotes: s.commentDownvoteCounts,
                isLoading: s.isLoadingFirstVoteTotals,
              ),
              builder: (context, votes) {
                // Focus and post reveals are one-shot signals. Once they
                // expose the list, acknowledging the scroll must not hide
                // it again while the initial vote read is still pending.
                if (state.scrollToCommentId != null ||
                    state.pendingFocusCommentId != null) {
                  _topRankingWait.cancel();
                }
                if (_topRankingWait.isActive &&
                    state.awaitsTopRanking(
                      isLoadingVoteTotals: votes.isLoading,
                    )) {
                  return _LoadingState(
                    scrollController: widget.scrollController,
                  );
                }
                final displayed = state.displayCommentsWith(
                  upvoteCounts: votes.upvotes,
                  downvoteCounts: votes.downvotes,
                );

                _shownIds = [for (final node in displayed) node.comment.id];
                if (displayed.isEmpty) {
                  return CommentsEmptyState(
                    isClassicVine: widget.showClassicVineNotice,
                    scrollController: widget.scrollController,
                  );
                }

                if (!state.hasDisplayedComments) {
                  context.read<CommentsListBloc>().add(
                    const CommentsRowsDisplayed(),
                  );
                }

                // While the viewer chose to see what the owner hid, say so
                // once above the list.
                final showNotice =
                    state.showHiddenComments && state.hiddenCommentCount > 0;
                final offset = showNotice ? 1 : 0;
                Key rowKey(String id) => id == state.scrollToCommentId
                    ? _scrollTargetKey
                    : ValueKey('comment_$id');
                final indexByKey = <Key, int>{
                  for (final (i, node) in displayed.indexed)
                    rowKey(node.comment.id): i + offset,
                };
                final rowCount = displayed.length + offset;
                // The list's size changes without a scroll when it is first
                // laid out and when a page arrives.
                return NotificationListener<ScrollMetricsNotification>(
                  onNotification: (notification) {
                    _loadMoreNearEnd(notification.metrics);
                    return false;
                  },
                  child: ListView.builder(
                    controller: widget.scrollController,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: rowCount + (state.isLoadingMore ? 1 : 0),
                    // Rows shift when Top ranks or new comments land above
                    // them. Without this a moved row is rebuilt from scratch,
                    // stopping an inline video reply and dropping
                    // screen-reader focus.
                    findChildIndexCallback: (key) => indexByKey[key],
                    itemBuilder: (context, index) {
                      if (index < offset) {
                        return HiddenCommentsNotice(
                          viewerOwnsVideo: state.isViewerRootAuthor,
                        );
                      }
                      if (index == rowCount) {
                        return const _LoadingMoreIndicator();
                      }
                      final node = displayed[index - offset];
                      return CommentItem(
                        key: rowKey(node.comment.id),
                        comment: node.comment,
                        depth: node.depth,
                        isHiddenByOwner: state.isHiddenByOwner(node.comment),
                        viewerOwnsVideo: state.isViewerRootAuthor,
                        supportsModeration: state.supportsModeration,
                        repliesToHiddenComment: state.repliesToHiddenComment(
                          node.comment,
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Tells the viewer that the comments the owner hid are shown because they
/// chose to see them: "You hid these comments…" to the owner, "The creator
/// hid these comments on purpose." to everyone else.
@visibleForTesting
class HiddenCommentsNotice extends StatelessWidget {
  const HiddenCommentsNotice({required this.viewerOwnsVideo, super.key});

  final bool viewerOwnsVideo;

  @override
  Widget build(BuildContext context) {
    final color = context.vineColors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        spacing: 8,
        children: [
          DivineIcon(icon: DivineIconName.info, size: 16, color: color),
          Expanded(
            child: Text(
              viewerOwnsVideo
                  ? context.l10n.commentsHiddenNoticeOwner
                  : context.l10n.commentsHiddenNotice,
              style: VineTheme.bodySmallFont(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown below the comments while the next page of older ones loads.
class _LoadingMoreIndicator extends StatelessWidget {
  const _LoadingMoreIndicator();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Center(
      child: DivineCircularProgressIndicator(
        semanticsLabel: context.l10n.commentsLoadingSemanticLabel,
      ),
    ),
  );
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) =>
      CommentsSkeletonLoader(scrollController: scrollController);
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.scrollController});

  final ScrollController scrollController;

  // A scroll view on the sheet's controller, filling the area, keeps the
  // sheet draggable and lets it grow when the composer takes focus.
  @override
  Widget build(BuildContext context) => CustomScrollView(
    controller: scrollController,
    physics: const AlwaysScrollableScrollPhysics(),
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            context.l10n.commentsErrorLoadFailed,
            style: VineTheme.bodyMediumFont(color: VineTheme.error),
          ),
        ),
      ),
    ],
  );
}
