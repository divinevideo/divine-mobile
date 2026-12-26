// ABOUTME: State for the ProfileCommentsBloc.
// ABOUTME: Maintains separate lists for video replies and text comments,
// ABOUTME: with pagination support via createdAt cursor.

part of 'profile_comments_bloc.dart';

/// Status of the profile comments loading.
enum ProfileCommentsStatus {
  /// Initial state before any data has been requested.
  initial,

  /// Comments are being loaded for the first time.
  loading,

  /// Comments have been loaded successfully.
  success,

  /// Loading comments failed.
  failure,
}

/// State containing a user's comments split into video replies and text.
final class ProfileCommentsState extends Equatable {
  /// Creates a new profile comments state.
  const ProfileCommentsState({
    this.status = ProfileCommentsStatus.initial,
    this.videoReplies = const [],
    this.textComments = const [],
    this.isLoadingMore = false,
    this.hasMoreContent = true,
    this.paginationCursor,
    this.activityCursor,
    this.unansweredPages = 0,
    this.firstTryCursor,
    this.answeringRelays = const {},
  });

  /// Current loading status.
  final ProfileCommentsStatus status;

  /// Comments that have attached video (hasVideo == true).
  final List<Comment> videoReplies;

  /// Comments that are text-only (hasVideo == false).
  final List<Comment> textComments;

  /// Whether more comments are being loaded (pagination).
  final bool isLoadingMore;

  /// Whether there are more comments to load.
  final bool hasMoreContent;

  /// Creation time the next page continues from, or null to start from the
  /// newest comment.
  final DateTime? paginationCursor;

  /// Exact index continuation, including ties on the same second, or null
  /// on relay pages and when starting from the newest comment.
  ///
  /// Travels with [paginationCursor]: kept when a page is asked for again,
  /// replaced whenever the list moves on.
  final String? activityCursor;

  /// How many pages in a row the same relays have left unanswered.
  ///
  /// The first of them is asked for again. A later one moves the list on
  /// without the relays if it has a cursor; otherwise the list keeps its
  /// place. The count starts again when another relay stops answering.
  final int unansweredPages;

  /// Where the page that is asked for again would have gone on after its first
  /// try, or null when no page is.
  final DateTime? firstTryCursor;

  /// The relays that finished the last page, in either try of it.
  final Set<String> answeringRelays;

  /// Whether comments have been loaded successfully.
  bool get isLoaded => status == ProfileCommentsStatus.success;

  /// Whether comments are currently loading.
  bool get isLoading => status == ProfileCommentsStatus.loading;

  /// Total number of comments (video + text).
  int get totalCount => videoReplies.length + textComments.length;

  /// Creates a copy with updated fields.
  ProfileCommentsState copyWith({
    ProfileCommentsStatus? status,
    List<Comment>? videoReplies,
    List<Comment>? textComments,
    bool? isLoadingMore,
    bool? hasMoreContent,
    DateTime? paginationCursor,
    int? unansweredPages,
    DateTime? firstTryCursor,
    Set<String>? answeringRelays,
  }) {
    return ProfileCommentsState(
      status: status ?? this.status,
      videoReplies: videoReplies ?? this.videoReplies,
      textComments: textComments ?? this.textComments,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMoreContent: hasMoreContent ?? this.hasMoreContent,
      paginationCursor: paginationCursor ?? this.paginationCursor,
      activityCursor: activityCursor,
      unansweredPages: unansweredPages ?? this.unansweredPages,
      firstTryCursor: firstTryCursor ?? this.firstTryCursor,
      answeringRelays: answeringRelays ?? this.answeringRelays,
    );
  }

  @override
  List<Object?> get props => [
    status,
    videoReplies,
    textComments,
    isLoadingMore,
    hasMoreContent,
    paginationCursor,
    activityCursor,
    unansweredPages,
    firstTryCursor,
    answeringRelays,
  ];
}
