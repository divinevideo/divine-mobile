import 'package:comments_repository/src/models/comment.dart';
import 'package:equatable/equatable.dart';

/// One page of a user's comments, plus the cursor needed to ask for the next.
///
/// [comments] has deleted comments removed, so it can hold fewer comments
/// than the relays returned. Paging decided on [comments] would stop early, or
/// never advance past a page whose comments were all deleted, so the cursor
/// comes from the unfiltered page.
class AuthorCommentsPage extends Equatable {
  /// Creates a page of comments.
  const AuthorCommentsPage({
    required this.comments,
    this.nextCursor,
    this.relaysAnswered = true,
    this.answeringRelays = const {},
    this.deletedCommentIds = const {},
  });

  /// Comments in this page, newest first.
  final List<Comment> comments;

  /// Creation time to continue from, or `null` when this page found nothing
  /// older to go on to.
  final DateTime? nextCursor;

  /// Whether at least one relay finished this page and every other one
  /// finished it or refused it for good.
  ///
  /// When false, comments newer than [nextCursor] can be missing, so ask for
  /// the same page again before going on.
  final bool relaysAnswered;

  /// The relays that finished this page.
  ///
  /// One that finished the page before and is missing here can still have
  /// comments newer than [nextCursor].
  final Set<String> answeringRelays;

  /// The comments the relays returned for this page that their author deleted.
  ///
  /// Pages can overlap, and an earlier one may have listed them before the
  /// deletion was found.
  final Set<String> deletedCommentIds;

  /// Whether a further request can bring more comments.
  bool get hasMore => nextCursor != null || !relaysAnswered;

  @override
  List<Object?> get props => [
    comments,
    nextCursor,
    relaysAnswered,
    answeringRelays,
    deletedCommentIds,
  ];
}
