// ABOUTME: Video route search state, without user-facing strings or exceptions.

part of 'video_detail_cubit.dart';

/// The progress or outcome of resolving a video link.
enum VideoDetailStatus { searching, ready, hiddenBySettings, loadFailed }

/// The search target, recovery progress, and resolved video.
class VideoDetailState extends Equatable {
  const VideoDetailState({
    this.status = VideoDetailStatus.searching,
    this.video,
    this.routeId = '',
    this.expectedAuthor,
    this.fallbackRouteIds = const [],
    this.retryCount = 0,
    this.generation = 0,
    this.waitingForRelay = false,
    this.hasRetriedAfterRelayReady = false,
    this.filterOverridden = false,
    this.overriddenLabels = const {},
  });

  final VideoDetailStatus status;
  final VideoEvent? video;
  final String routeId;

  /// The author the lookup of [routeId] is held to, from a link that named
  /// one; see `VideosRepository.lookupVideoForRouteId`.
  final String? expectedAuthor;
  final List<String> fallbackRouteIds;
  final int retryCount;
  final int generation;
  final bool waitingForRelay;
  final bool hasRetriedAfterRelayReady;

  /// Whether the viewer chose to see [video] past the filter that hid it.
  final bool filterOverridden;

  /// The content categories that hid [video] when the viewer chose to see it.
  final Set<ContentLabel> overriddenLabels;

  /// Whether the content labels on an opened [video] hide it now: a category
  /// the viewer may not override, or one they have not overridden.
  bool isHiddenByLabels(VideoVisibility visibility) {
    if (visibility.hiddenLabels.isEmpty) return false;
    return !filterOverridden ||
        !visibility.allowsOverride ||
        !overriddenLabels.containsAll(visibility.hiddenLabels);
  }

  VideoDetailState copyWith({
    VideoDetailStatus? status,
    VideoEvent? video,
    int? retryCount,
    int? generation,
    bool? waitingForRelay,
    bool? hasRetriedAfterRelayReady,
    bool? filterOverridden,
    Set<ContentLabel>? overriddenLabels,
  }) => VideoDetailState(
    status: status ?? this.status,
    video: video ?? this.video,
    routeId: routeId,
    expectedAuthor: expectedAuthor,
    fallbackRouteIds: fallbackRouteIds,
    retryCount: retryCount ?? this.retryCount,
    generation: generation ?? this.generation,
    waitingForRelay: waitingForRelay ?? this.waitingForRelay,
    hasRetriedAfterRelayReady:
        hasRetriedAfterRelayReady ?? this.hasRetriedAfterRelayReady,
    filterOverridden: filterOverridden ?? this.filterOverridden,
    overriddenLabels: overriddenLabels ?? this.overriddenLabels,
  );

  @override
  List<Object?> get props => [
    status,
    video,
    routeId,
    expectedAuthor,
    fallbackRouteIds,
    retryCount,
    generation,
    waitingForRelay,
    hasRetriedAfterRelayReady,
    filterOverridden,
    overriddenLabels,
  ];
}
