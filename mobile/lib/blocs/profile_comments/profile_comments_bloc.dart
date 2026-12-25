// ABOUTME: BLoC for loading a user's comments across all videos.
// ABOUTME: Splits results into video replies and text comments for UI display.
// ABOUTME: Supports lazy loading and cursor-based pagination.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:openvine/blocs/profile_shared/profile_tab_sync_completion.dart';

part 'profile_comments_event.dart';
part 'profile_comments_state.dart';

/// BLoC that loads and paginates a user's comments (text + video replies).
class ProfileCommentsBloc
    extends Bloc<ProfileCommentsEvent, ProfileCommentsState> {
  /// Creates a new profile comments BLoC.
  ///
  /// Parameters:
  /// - [commentsRepository]: Repository for querying comments
  /// - [targetUserPubkey]: Hex public key of the user whose comments
  ///   to load
  ProfileCommentsBloc({
    required CommentsRepository commentsRepository,
    required String targetUserPubkey,
  }) : _commentsRepository = commentsRepository,
       _targetUserPubkey = targetUserPubkey,
       super(const ProfileCommentsState()) {
    on<ProfileCommentsSyncRequested>(
      _onSyncRequested,
      // Sequential so every sync runs — and therefore completes its completer,
      // which is what holds the profile pull-to-refresh indicator.
      transformer: sequential(),
    );
    on<ProfileCommentsLoadMoreRequested>(_onLoadMoreRequested);
  }

  final CommentsRepository _commentsRepository;
  final String _targetUserPubkey;

  /// Incremented on each sync so an older in-flight load-more can be dropped;
  /// drives no UI state.
  int _syncGeneration = 0;

  /// Loads the target user's comments, completing
  /// [ProfileCommentsSyncRequested.completer] once the load has settled so the
  /// profile pull-to-refresh can release its indicator.
  Future<void> _onSyncRequested(
    ProfileCommentsSyncRequested event,
    Emitter<ProfileCommentsState> emit,
  ) async {
    try {
      await _sync(emit);
    } finally {
      completeProfileTabSync(event.completer);
    }
  }

  Future<void> _sync(Emitter<ProfileCommentsState> emit) async {
    _syncGeneration++;
    emit(
      state.copyWith(
        status: ProfileCommentsStatus.loading,
        unansweredPages: 0,
      ),
    );

    try {
      final page = await _commentsRepository.loadCommentsByAuthor(
        authorPubkey: _targetUserPubkey,
        includeVideoReplies: true,
      );
      final comments = page.comments;

      final videoReplies = comments.where((c) => c.hasVideo).toList();
      final textComments = comments.where((c) => !c.hasVideo).toList();

      // Not copyWith, which cannot clear the cursor of the list this replaces
      // or end a page still loading for it.
      emit(
        ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: videoReplies,
          textComments: textComments,
          hasMoreContent: page.hasMore,
          paginationCursor: page.relaysAnswered ? page.nextCursor : null,
          unansweredPages: page.relaysAnswered ? 0 : 1,
        ),
      );
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(state.copyWith(status: ProfileCommentsStatus.failure));
    }
  }

  Future<void> _onLoadMoreRequested(
    ProfileCommentsLoadMoreRequested event,
    Emitter<ProfileCommentsState> emit,
  ) async {
    if (state.status != ProfileCommentsStatus.success ||
        state.isLoadingMore ||
        !state.hasMoreContent) {
      return;
    }

    emit(state.copyWith(isLoadingMore: true));

    final generation = _syncGeneration;
    final cursor = state.paginationCursor;
    // Whether a refresh replaced the list this page was asked for.
    bool isStale() => generation != _syncGeneration;

    try {
      // Subtract 1 second to avoid re-fetching the last comment
      // (Nostr `until` filter is inclusive)
      final before = cursor?.subtract(const Duration(seconds: 1));

      final page = await _commentsRepository.loadCommentsByAuthor(
        authorPubkey: _targetUserPubkey,
        before: before,
        includeVideoReplies: true,
      );
      if (isStale()) return;
      final comments = page.comments;

      final newVideoReplies = comments.where((c) => c.hasVideo).toList();
      final newTextComments = comments.where((c) => !c.hasVideo).toList();

      // Deduplicate against existing comments
      final existingIds = {
        ...state.videoReplies.map((c) => c.id),
        ...state.textComments.map((c) => c.id),
      };
      final uniqueVideoReplies = newVideoReplies
          .where((c) => !existingIds.contains(c.id))
          .toList();
      final uniqueTextComments = newTextComments
          .where((c) => !existingIds.contains(c.id))
          .toList();

      final unansweredPages = page.relaysAnswered
          ? 0
          : state.unansweredPages + 1;
      emit(
        state.copyWith(
          videoReplies: _newestFirst(state.videoReplies, uniqueVideoReplies),
          textComments: _newestFirst(state.textComments, uniqueTextComments),
          isLoadingMore: false,
          hasMoreContent: page.hasMore,
          // Null keeps the place, so the same page is asked for once more.
          paginationCursor: unansweredPages == 1 ? null : page.nextCursor,
          unansweredPages: unansweredPages,
        ),
      );
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      if (isStale()) return;
      emit(
        state.copyWith(
          // With nothing to show, the tab would claim there are no comments.
          status: state.totalCount == 0 ? ProfileCommentsStatus.failure : null,
          isLoadingMore: false,
        ),
      );
    }
  }

  /// [shown] with [added] sorted in: a page can hold comments newer than the
  /// oldest one shown.
  static List<Comment> _newestFirst(List<Comment> shown, List<Comment> added) =>
      [...shown, ...added]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}
