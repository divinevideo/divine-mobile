part of 'profile_feed_cubit.dart';

/// Lifecycle status for the profile/author feed.
enum ProfileFeedStatus {
  /// No load has started yet.
  initial,

  /// The cold load is in flight and no videos are available to show.
  loading,

  /// Videos are available (possibly still refreshing in the background).
  ready,

  /// The cold load failed with no videos to fall back on.
  failure,
}

/// One-shot outcome of the last pin mutation, consumed by a listener that
/// shows the snackbar. Reset to [none] when the next mutation starts so two
/// identical outcomes in a row still read as two transitions.
enum ProfileFeedPinFeedback {
  none,
  pinned,
  unpinned,
  pinLimitReached,
  pinConnectionFailed,
  pinFailed,
  unpinFailed,
}

/// Outcome of a creator removing an unavailable pinned coordinate.
enum ProfileFeedUnavailablePinFeedback {
  none,
  removed,
  connectionFailed,
  failed,
}

/// How far the check of the pinned videos against the relays has got.
enum ProfileFeedPinCheck {
  /// No check has finished since the pin list last arrived.
  pending,

  /// Every pin shows a video or was confirmed missing, so
  /// [ProfileFeedState.unavailablePinnedCoordinates] is the whole answer.
  complete,

  /// The pin list or a relay did not answer in full, so a pin that shows no
  /// video may still exist. Checked again on the next retry signal.
  incomplete,
}

/// State for [ProfileFeedCubit].
///
/// [videos] is the **filtered** list the UI renders. Errors are NOT stored as
/// strings — failures surface via [status] / [hasLoadMoreError] + `addError`
/// per `error_handling.md`.
class ProfileFeedState extends Equatable {
  const ProfileFeedState({
    this.status = ProfileFeedStatus.initial,
    this.videos = const [],
    this.hiddenReasons = const {},
    this.hasMoreContent = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.isInitialLoad = false,
    this.hasLoadMoreError = false,
    this.isFetchingTotalCount = false,
    this.totalVideoCount,
    this.nextBefore,
    this.lastUpdated,
    this.pinnedCoordinates = const [],
    this.unavailablePinnedCoordinates = const [],
    this.pinCheck = ProfileFeedPinCheck.pending,
    this.isPinMutationInFlight = false,
    this.pinFeedback = ProfileFeedPinFeedback.none,
    this.unavailablePinFeedback = ProfileFeedUnavailablePinFeedback.none,
  });

  /// Lifecycle status.
  final ProfileFeedStatus status;

  /// The filtered videos the UI renders.
  final List<VideoEvent> videos;

  /// The rules that hid all loaded videos. Empty when any tile is visible
  /// or there were no videos to judge.
  final Set<FeedHiddenReason> hiddenReasons;

  /// Whether more pages can be loaded.
  final bool hasMoreContent;

  /// A pagination load is in flight.
  final bool isLoadingMore;

  /// A full refresh is in flight (videos still shown).
  final bool isRefreshing;

  /// Cold load in flight with no videos yet — UI shows a loading state instead
  /// of the empty state (#4164).
  final bool isInitialLoad;

  /// The last pagination request failed; videos are retained. Drives a
  /// transient banner/snackbar, then is cleared on the next attempt.
  final bool hasLoadMoreError;

  /// A REST call that will resolve [totalVideoCount] is in flight.
  final bool isFetchingTotalCount;

  /// Total videos for this author (from the `X-Total-Count` header).
  final int? totalVideoCount;

  /// The next REST page holds the videos signed before this time, in Unix
  /// seconds. `null` ⇒ the list has ended, or is paged from the relays
  /// (Nostr-fallback mode, #3849).
  final int? nextBefore;

  /// Timestamp of the last successful update.
  final DateTime? lastUpdated;

  /// The author's pinned videos as kind-34236 coordinates, in stored order.
  /// [videos] already leads with the ones that resolved; this is what tells a
  /// tile to show the badge and the owner's sheet whether to offer Unpin.
  final List<String> pinnedCoordinates;

  /// Stored coordinates confirmed to show no video: every relay answered
  /// without one, or this device knows it was deleted. A pin that merely
  /// failed to resolve on a partial answer is not listed; see [pinCheck].
  final List<String> unavailablePinnedCoordinates;

  /// How far the check behind [unavailablePinnedCoordinates] has got.
  final ProfileFeedPinCheck pinCheck;

  /// A pin or unpin publish is in flight; the sheet disables the action.
  final bool isPinMutationInFlight;

  /// Outcome of the most recent pin mutation, for the feedback snackbar.
  final ProfileFeedPinFeedback pinFeedback;

  /// Outcome of the last coordinate removal from unavailable pins.
  final ProfileFeedUnavailablePinFeedback unavailablePinFeedback;

  /// How many videos the owner may pin.
  static const int maxPinnedVideos = ProfilePinsRepository.maxPins;

  /// Whether the Videos tab should show its loading skeleton rather than
  /// videos, the empty state or the load error.
  bool get isLoadingVideos => switch (status) {
    ProfileFeedStatus.initial || ProfileFeedStatus.loading => true,
    ProfileFeedStatus.ready || ProfileFeedStatus.failure => isInitialLoad,
  };

  /// Whether the owner may pin one more video.
  bool get canPinMore => pinnedCoordinates.length < maxPinnedVideos;

  /// Whether [video] is on the author's pin list.
  bool isPinned(VideoEvent video) {
    final coordinate = video.divineAddress;
    return coordinate != null && pinnedCoordinates.contains(coordinate);
  }

  /// The author's [count] newest videos among those loaded: [videos] without
  /// its pinned-first order, which can open with an old video.
  List<VideoEvent> newestVideos(int count) => pinnedCoordinates.isEmpty
      ? videos.take(count).toList()
      : ([...videos]..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
            .take(count)
            .toList();

  static const Object _unset = Object();

  ProfileFeedState copyWith({
    ProfileFeedStatus? status,
    List<VideoEvent>? videos,
    Set<FeedHiddenReason>? hiddenReasons,
    bool? hasMoreContent,
    bool? isLoadingMore,
    bool? isRefreshing,
    bool? isInitialLoad,
    bool? hasLoadMoreError,
    bool? isFetchingTotalCount,
    Object? totalVideoCount = _unset,
    Object? nextBefore = _unset,
    Object? lastUpdated = _unset,
    List<String>? pinnedCoordinates,
    List<String>? unavailablePinnedCoordinates,
    ProfileFeedPinCheck? pinCheck,
    bool? isPinMutationInFlight,
    ProfileFeedPinFeedback? pinFeedback,
    ProfileFeedUnavailablePinFeedback? unavailablePinFeedback,
  }) {
    return ProfileFeedState(
      status: status ?? this.status,
      videos: videos ?? this.videos,
      hiddenReasons: hiddenReasons ?? this.hiddenReasons,
      hasMoreContent: hasMoreContent ?? this.hasMoreContent,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isInitialLoad: isInitialLoad ?? this.isInitialLoad,
      hasLoadMoreError: hasLoadMoreError ?? this.hasLoadMoreError,
      isFetchingTotalCount: isFetchingTotalCount ?? this.isFetchingTotalCount,
      totalVideoCount: identical(totalVideoCount, _unset)
          ? this.totalVideoCount
          : totalVideoCount as int?,
      nextBefore: identical(nextBefore, _unset)
          ? this.nextBefore
          : nextBefore as int?,
      lastUpdated: identical(lastUpdated, _unset)
          ? this.lastUpdated
          : lastUpdated as DateTime?,
      pinnedCoordinates: pinnedCoordinates ?? this.pinnedCoordinates,
      unavailablePinnedCoordinates:
          unavailablePinnedCoordinates ?? this.unavailablePinnedCoordinates,
      pinCheck: pinCheck ?? this.pinCheck,
      isPinMutationInFlight:
          isPinMutationInFlight ?? this.isPinMutationInFlight,
      pinFeedback: pinFeedback ?? this.pinFeedback,
      unavailablePinFeedback:
          unavailablePinFeedback ?? this.unavailablePinFeedback,
    );
  }

  @override
  List<Object?> get props => [
    status,
    videos,
    hiddenReasons,
    hasMoreContent,
    isLoadingMore,
    isRefreshing,
    isInitialLoad,
    hasLoadMoreError,
    isFetchingTotalCount,
    totalVideoCount,
    nextBefore,
    lastUpdated,
    pinnedCoordinates,
    unavailablePinnedCoordinates,
    pinCheck,
    isPinMutationInFlight,
    pinFeedback,
    unavailablePinFeedback,
  ];
}
