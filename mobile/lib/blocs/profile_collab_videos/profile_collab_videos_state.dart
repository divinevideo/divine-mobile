// ABOUTME: State class for the ProfileCollabVideosBloc
// ABOUTME: Represents the loading state and video list for profile collab videos

part of 'profile_collab_videos_bloc.dart';

/// Enum representing the status of collab videos loading.
enum ProfileCollabVideosStatus {
  /// Initial state, no data loaded yet.
  initial,

  /// Currently loading collab videos.
  loading,

  /// Collab videos loaded successfully.
  success,

  /// An error occurred while loading collab videos.
  failure,
}

/// State class for the ProfileCollabVideosBloc.
///
/// Contains:
/// - [videos]: The list of collab video events
/// - [status]: The current loading status
/// - [isLoadingMore]: Whether more videos are being loaded (pagination)
/// - [hasMoreContent]: Whether there are more videos to load
/// - [listedCount]: How many of the videos the loaded pages brought
/// - [nextOffset]: Where the next page starts
/// - [emptyPages]: How many pages in a row brought no video
final class ProfileCollabVideosState extends Equatable {
  const ProfileCollabVideosState({
    this.status = ProfileCollabVideosStatus.initial,
    this.videos = const [],
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.hasMoreContent = true,
    this.listedCount = 0,
    this.nextOffset,
    this.emptyPages = 0,
  });

  /// The current loading status.
  final ProfileCollabVideosStatus status;

  /// The list of collab videos.
  final List<VideoEvent> videos;

  /// Whether more videos are being loaded (pagination).
  final bool isLoadingMore;

  /// Whether a background revalidation is in progress while cached content is
  /// already on screen. Drives the sticky progress bar in the tab bar.
  final bool isRefreshing;

  /// Whether there are more videos to load.
  final bool hasMoreContent;

  /// How many of [videos], from the start, came in the pages loaded since the
  /// last refresh. The rest is from before it.
  final int listedCount;

  /// Where the next page starts in the server's list, if there is one
  /// ([hasMoreContent]).
  final int? nextOffset;

  /// How many pages in a row, up to the last one, brought no video to show.
  final int emptyPages;

  /// Whether data has been successfully loaded.
  bool get isLoaded => status == ProfileCollabVideosStatus.success;

  /// Whether the state is currently loading.
  bool get isLoading => status == ProfileCollabVideosStatus.loading;

  /// The videos counted by [listedCount].
  List<VideoEvent> get listedVideos => videos.take(listedCount).toList();

  /// Create a copy with updated values.
  ProfileCollabVideosState copyWith({
    ProfileCollabVideosStatus? status,
    List<VideoEvent>? videos,
    bool? isLoadingMore,
    bool? isRefreshing,
    bool? hasMoreContent,
    int? listedCount,
    int? nextOffset,
    int? emptyPages,
  }) {
    return ProfileCollabVideosState(
      status: status ?? this.status,
      videos: videos ?? this.videos,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      hasMoreContent: hasMoreContent ?? this.hasMoreContent,
      listedCount: listedCount ?? this.listedCount,
      nextOffset: nextOffset ?? this.nextOffset,
      emptyPages: emptyPages ?? this.emptyPages,
    );
  }

  @override
  List<Object?> get props => [
    status,
    videos,
    isLoadingMore,
    isRefreshing,
    hasMoreContent,
    listedCount,
    nextOffset,
    emptyPages,
  ];
}
