// ABOUTME: Video route search state, without user-facing strings or exceptions.

part of 'video_detail_cubit.dart';

/// The progress or outcome of resolving a video link.
enum VideoDetailStatus { searching, ready, hiddenBySettings, loadFailed }

/// What the age notice does after Verify age.
enum VerifyAgeOutcome {
  /// Opens Content & Safety, where the viewer confirms 18+.
  openSettings,

  /// Keycast still has not said whether the account is a protected minor;
  /// the notice offers to try again.
  noAnswer,

  /// Nothing for the notice to do: the answer changed what the screen shows,
  /// a check is already running, or the screen is gone.
  answered,
}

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
    this.overridden,
    this.isVerifyingAge = false,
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

  /// What hid [video] when the viewer chose to see it anyway, or null when
  /// they have not.
  final VideoVisibility? overridden;

  /// Whether the viewer chose to see [video] past the filter that hid it.
  bool get filterOverridden => overridden != null;

  /// Whether Verify age is waiting for the account's protected-minor status.
  final bool isVerifyingAge;

  /// Why an opened [video] is hidden now that the settings say [visibility]:
  /// null when nothing hides it, or only what the viewer already chose to see
  /// it past.
  HiddenVideoReason? hiddenReasonIn(VideoVisibility visibility) {
    final overridden = this.overridden;
    if (overridden == null ||
        !visibility.allowsOverride ||
        !overridden.hiddenLabels.containsAll(visibility.hiddenLabels)) {
      return visibility.hiddenReason;
    }
    return visibility.hiddenSources
        .difference(overridden.hiddenSources)
        .firstOrNull;
  }

  VideoDetailState copyWith({
    VideoDetailStatus? status,
    VideoEvent? video,
    int? retryCount,
    int? generation,
    bool? waitingForRelay,
    bool? hasRetriedAfterRelayReady,
    VideoVisibility? overridden,
    bool? isVerifyingAge,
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
    overridden: overridden ?? this.overridden,
    isVerifyingAge: isVerifyingAge ?? this.isVerifyingAge,
  );

  /// Metadata-sensitive signature for [video] so [Equatable] detects live stats
  /// hydration or label updates even though `VideoEvent.==` is ID-only.
  static String? _videoMetadataSignature(VideoEvent? video) {
    if (video == null) return null;
    return [
      video.id,
      video.stableId,
      '${video.originalLoops ?? ''}',
      '${video.liveLoops ?? ''}',
      '${video.loopCountSnapshot?.count ?? ''}',
      video.rawTags['views'] ?? '',
      '${video.nostrLikeCount ?? ''}',
      '${video.nostrCommentCount ?? ''}',
      '${video.nostrRepostCount ?? ''}',
      '${video.proofSummary?.status ?? ''}',
      ...video.warnLabels,
    ].join('|');
  }

  @override
  List<Object?> get props => [
    status,
    video,
    _videoMetadataSignature(video),
    routeId,
    expectedAuthor,
    fallbackRouteIds,
    retryCount,
    generation,
    waitingForRelay,
    hasRetriedAfterRelayReady,
    overridden,
    isVerifyingAge,
  ];
}
