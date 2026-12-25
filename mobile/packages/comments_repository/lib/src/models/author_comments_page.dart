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
  });

  /// Comments in this page, newest first.
  final List<Comment> comments;

  /// Creation time to continue from, or `null` when this page found nothing
  /// older to go on to.
  final DateTime? nextCursor;

  /// Whether every relay was asked for this page and answered it in full.
  ///
  /// When false, comments newer than [nextCursor] can be missing, so ask for
  /// the same page again before going on.
  final bool relaysAnswered;

  /// Whether a further request can bring more comments.
  bool get hasMore => nextCursor != null || !relaysAnswered;

  @override
  List<Object?> get props => [comments, nextCursor, relaysAnswered];
}
