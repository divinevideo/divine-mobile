// ABOUTME: State for VideoFeedBloc - unified feed with mode switching
// ABOUTME: Tracks videos, loading state, pagination, and current feed mode

part of 'video_feed_bloc.dart';

/// Feed modes for the unified video feed.
enum FeedMode {
  /// Personalized recommended videos.
  forYou,

  /// Videos from users the current user follows.
  following,

  /// Legacy persisted restore value. Home no longer exposes this mode.
  latest,

  /// Popular classic Vine archive videos.
  classic,
}

/// Typed source for the home video feed.
enum VideoFeedSourceType {
  /// Personalized recommended videos.
  forYou,

  /// Videos from followed creators.
  following,

  /// Videos from one subscribed curated list.
  subscribedList,

  /// Videos matching a followed hashtag.
  subscribedHashtag,

  /// Videos from the members of one followed people list.
  peopleList,

  /// Most recently published videos (chronological).
  newVideos,

  /// Popular classic Vine archive videos.
  classic,
}

extension VideoFeedSourceTypeAnalytics on VideoFeedSourceType {
  /// Stable analytics tag for this source type.
  ///
  /// Published as the third element of the kind-22236 `source` tag, which
  /// funnelcake stores in `view_traffic_sources.source_detail`. The `source`
  /// itself stays `home` for every mode, because a single feed page renders
  /// all of them — without this detail every mode collapses into one `home`
  /// bucket and re-serve rates cannot be attributed to a specific feed.
  ///
  /// These values are persisted analytics data. Renaming one silently splits
  /// its history in two, so add new values rather than repurposing existing
  /// ones.
  ///
  /// [VideoFeedSourceType.subscribedList] deliberately reports the bare `list`
  /// rather than the list id. A list id is unbounded in cardinality and close
  /// to user data, and the question this field answers — which of the home
  /// modes served the view — is answered without it.
  /// [VideoFeedSourceType.peopleList] reports the bare `peoplelist` for the
  /// same reason.
  String get analyticsTag => switch (this) {
    VideoFeedSourceType.forYou => 'foryou',
    VideoFeedSourceType.following => 'following',
    VideoFeedSourceType.subscribedList => 'list',
    VideoFeedSourceType.subscribedHashtag => 'hashtag',
    VideoFeedSourceType.peopleList => 'peoplelist',
    VideoFeedSourceType.newVideos => 'new',
    VideoFeedSourceType.classic => 'classic',
  };
}

/// Source selection for [VideoFeedBloc].
final class VideoFeedSource extends Equatable {
  /// Personalized recommended videos.
  const VideoFeedSource.forYou()
    : type = VideoFeedSourceType.forYou,
      listId = null,
      listName = null,
      hashtag = null,
      displayTag = null,
      listOwnerPubkey = null;

  /// Videos from followed creators.
  const VideoFeedSource.following()
    : type = VideoFeedSourceType.following,
      listId = null,
      listName = null,
      hashtag = null,
      displayTag = null,
      listOwnerPubkey = null;

  /// Videos from a subscribed curated list.
  const VideoFeedSource.subscribedList({
    required String this.listId,
    required String this.listName,
  }) : type = VideoFeedSourceType.subscribedList,
       hashtag = null,
       displayTag = null,
       listOwnerPubkey = null;

  /// Videos matching one followed hashtag.
  const VideoFeedSource.subscribedHashtag({
    required String this.hashtag,
    required String this.displayTag,
  }) : type = VideoFeedSourceType.subscribedHashtag,
       listId = null,
       listName = null,
       listOwnerPubkey = null;

  /// Videos from the members of a followed people list.
  ///
  /// A people list's id is its `d` tag, which two owners can share, so the
  /// source carries [listOwnerPubkey] to name the one list that was followed.
  const VideoFeedSource.peopleList({
    required String this.listId,
    required String this.listName,
    required String this.listOwnerPubkey,
  }) : type = VideoFeedSourceType.peopleList,
       hashtag = null,
       displayTag = null;

  /// Most recently published videos (chronological).
  const VideoFeedSource.newVideos()
    : type = VideoFeedSourceType.newVideos,
      listId = null,
      listName = null,
      hashtag = null,
      displayTag = null,
      listOwnerPubkey = null;

  /// Popular classic Vine archive videos.
  const VideoFeedSource.classic()
    : type = VideoFeedSourceType.classic,
      listId = null,
      listName = null,
      hashtag = null,
      displayTag = null,
      listOwnerPubkey = null;

  /// Compatibility conversion for legacy mode-based callers.
  factory VideoFeedSource.fromMode(FeedMode mode) => switch (mode) {
    FeedMode.following => const VideoFeedSource.following(),
    FeedMode.forYou => const VideoFeedSource.forYou(),
    FeedMode.latest => const VideoFeedSource.newVideos(),
    FeedMode.classic => const VideoFeedSource.classic(),
  };

  /// The source type.
  final VideoFeedSourceType type;

  /// Author-qualified curated-list identity for [type] subscribedList; the
  /// complete raw d-tag for peopleList, paired with [listOwnerPubkey].
  final String? listId;

  /// Selected list name when [type] is subscribedList or peopleList.
  final String? listName;

  /// Canonical selected hashtag.
  final String? hashtag;

  /// Original spelling for the selected hashtag.
  final String? displayTag;

  /// Full hex pubkey of the selected list's owner when [type] is peopleList.
  final String? listOwnerPubkey;

  /// Prefix of [persistenceValue] for a followed people list.
  static const peopleListPersistencePrefix = 'people:';

  /// Distinguishes new canonical choices from unversioned legacy raw d-tags.
  static const curatedListPersistencePrefix = 'curated:';

  static bool isCuratedListPreference(String value) =>
      value.startsWith(curatedListPersistencePrefix) ||
      value.startsWith('list:');

  /// The follow a people list's [persistenceValue] names, or `null` for a
  /// value that is not one.
  ///
  /// The owner is the hex pubkey between the prefix and the first separator
  /// after it; the rest is the `d` tag, separators and all.
  static FollowedPeopleListRef? peopleListRefFromValue(String value) {
    if (!value.startsWith(peopleListPersistencePrefix)) return null;
    final rest = value.substring(peopleListPersistencePrefix.length);
    final split = rest.indexOf(':');
    if (split <= 0 || split == rest.length - 1) return null;
    return FollowedPeopleListRef(
      ownerPubkey: rest.substring(0, split),
      listId: rest.substring(split + 1),
    );
  }

  /// Legacy mode projection for compatibility.
  FeedMode get mode => switch (type) {
    VideoFeedSourceType.forYou ||
    VideoFeedSourceType.subscribedHashtag => FeedMode.forYou,
    VideoFeedSourceType.newVideos => FeedMode.latest,
    VideoFeedSourceType.classic => FeedMode.classic,
    VideoFeedSourceType.following ||
    VideoFeedSourceType.subscribedList ||
    VideoFeedSourceType.peopleList => FeedMode.following,
  };

  /// Label fallback for UI surfaces that do not have localized copy.
  String get labelFallback => switch (type) {
    VideoFeedSourceType.forYou => FeedMode.forYou.name,
    VideoFeedSourceType.newVideos => FeedMode.latest.name,
    VideoFeedSourceType.following => FeedMode.following.name,
    VideoFeedSourceType.classic => FeedMode.classic.name,
    VideoFeedSourceType.subscribedList ||
    VideoFeedSourceType.peopleList => listName ?? '',
    VideoFeedSourceType.subscribedHashtag => '#${displayTag ?? hashtag}',
  };

  /// Stable source/selector value. The preference store versions curated-list
  /// records separately so unversioned raw d-tags cannot resemble coordinates.
  String get persistenceValue => switch (type) {
    VideoFeedSourceType.forYou => FeedMode.forYou.name,
    VideoFeedSourceType.newVideos => FeedMode.latest.name,
    VideoFeedSourceType.following => FeedMode.following.name,
    VideoFeedSourceType.classic => FeedMode.classic.name,
    VideoFeedSourceType.subscribedList => 'list:$listId',
    VideoFeedSourceType.subscribedHashtag => 'hashtag:$hashtag',
    // The hex pubkey has no separator in it, so the first one after the
    // prefix always ends the owner, whatever the `d` tag contains.
    VideoFeedSourceType.peopleList =>
      '$peopleListPersistencePrefix$listOwnerPubkey:$listId',
  };

  @override
  List<Object?> get props => [
    type,
    listId,
    listName,
    listOwnerPubkey,
    hashtag,
    displayTag,
  ];
}

/// Status of the video feed.
enum VideoFeedStatus {
  /// Currently loading videos.
  loading,

  /// Videos loaded successfully.
  success,

  /// An error occurred while loading videos.
  failure,
}

/// Error types for l10n-friendly error handling.
enum VideoFeedError {
  /// Failed to load videos from network.
  loadFailed,

  /// No followed users (home feed is empty by design).
  noFollowedUsers,
}

/// A just-committed home-feed tuning swipe, surfaced for the UI's Undo
/// snackbar.
final class VideoFeedTuningAction extends Equatable {
  const VideoFeedTuningAction({
    required this.videoId,
    required this.direction,
    required this.sequence,
    this.publishedEventId,
  });

  /// Event ID of the swiped video.
  final String videoId;

  /// The direction that was published.
  final FeedTuningDirection direction;

  /// Monotonic action id so identical consecutive swipes still notify
  /// listeners.
  final int sequence;

  /// Published feed-tuning event id, or `null` when nothing was published.
  final String? publishedEventId;

  @override
  List<Object?> get props => [videoId, direction, sequence, publishedEventId];
}

/// State for the VideoFeedBloc.
///
/// Contains:
/// - [videos]: The list of video events for the current mode
/// - [status]: The current loading status
/// - [mode]: The active feed mode (forYou, following, latest)
/// - [hasMore]: Whether more videos can be loaded
/// - [isLoadingMore]: Whether pagination is in progress
/// - [error]: Any error that occurred
final class VideoFeedBlocState extends Equatable {
  const VideoFeedBlocState({
    this.status = VideoFeedStatus.loading,
    this.videos = const [],
    FeedMode mode = FeedMode.forYou,
    VideoFeedSource? source,
    this.subscribedLists = const [],
    this.followedHashtags = const [],
    this.followedPeopleLists = const [],
    this.hasMore = true,
    this.isLoadingMore = false,
    this.error,
    this.videoListSources = const {},
    this.listOnlyVideoIds = const {},
    this.creatorProfiles = const {},
    this.paginationCursor,
    this.currentIndex = 0,
    this.enrichmentRevision = 0,
    this.feedSessionRevision = 0,
    this.tuningActionSequence = 0,
    this.lastTuningAction,
    this.hiddenReasons = const {},
    this.seenVideosHidden = false,
    this.includesSeenVideos = false,
    this.coordination = const VideoFeedCoordination(),
  }) : source =
           source ??
           (mode == FeedMode.following
               ? const VideoFeedSource.following()
               : mode == FeedMode.latest
               ? const VideoFeedSource.newVideos()
               : mode == FeedMode.classic
               ? const VideoFeedSource.classic()
               : const VideoFeedSource.forYou());

  /// Observable ordering and deferred work for overlapping feed operations.
  final VideoFeedCoordination coordination;

  /// The current loading status.
  final VideoFeedStatus status;

  /// The list of videos for the current feed mode.
  final List<VideoEvent> videos;

  /// The active feed source.
  final VideoFeedSource source;

  /// Subscribed curated lists available to Home.
  final List<CuratedList> subscribedLists;

  /// Followed hashtags available in the Home picker.
  final List<HashtagSubscription> followedHashtags;

  /// People lists the viewer follows, available to Home as feeds of their
  /// members' videos.
  final List<PeopleListSearchResult> followedPeopleLists;

  /// Whether more videos can be loaded via pagination.
  final bool hasMore;

  /// Opaque cursor for cursor-backed feeds.
  final String? paginationCursor;

  /// Whether a load-more operation is in progress.
  final bool isLoadingMore;

  /// Index of the currently active video in [videos].
  ///
  /// Tracked here (not just in the widget) so the BLoC can splice fresh
  /// results in *after* the active video and persist the resume position
  /// across app restarts.
  final int currentIndex;

  /// Error that occurred during loading, if any.
  final VideoFeedError? error;

  /// Maps videoId to the set of curated list IDs that reference it.
  ///
  /// Populated when the home feed includes videos from subscribed lists.
  /// Empty for non-home modes and when no lists are subscribed.
  final Map<String, Set<String>> videoListSources;

  /// Video IDs present only because of list subscriptions.
  ///
  /// These videos are not from followed authors — the UI shows
  /// list attribution for them (Phase 4).
  final Set<String> listOnlyVideoIds;

  /// Creator profiles keyed by pubkey.
  ///
  /// Populated by batch-fetching profiles for video creators after
  /// videos load. Warms the repository's Drift cache so individual
  /// profile lookups are instant hits.
  final Map<String, UserProfile> creatorProfiles;

  /// Monotonic revision bumped when background Nostr enrichment replaces
  /// videos with the same IDs but richer tag data.
  ///
  /// [VideoEvent] equality is ID-based, so without a separate revision the
  /// BLoC can suppress an otherwise valid state emission.
  final int enrichmentRevision;

  /// Monotonic boundary for unique-video feed-depth analytics.
  ///
  /// Full source loads and collection refreshes increment this value. Pagination
  /// and in-place enrichment keep it stable so depth continues within a session.
  final int feedSessionRevision;

  /// The most recently committed feed-tuning swipe, for the UI's Undo
  /// snackbar. `null` until the user tunes a video.
  final VideoFeedTuningAction? lastTuningAction;

  /// Monotonic counter for feed-tuning actions.
  ///
  /// Kept in state so every BLoC mutation remains observable through the state
  /// stream while still letting identical consecutive swipes notify listeners.
  final int tuningActionSequence;

  /// Whether the first page left out videos the viewer has already seen.
  final bool seenVideosHidden;

  /// Why the videos of an empty feed are hidden. Empty while [videos] has any.
  final Set<FeedHiddenReason> hiddenReasons;

  /// Whether Following shows videos the viewer has already seen, as asked
  /// from its caught-up state. Selecting another source turns it off.
  final bool includesSeenVideos;

  /// Whether the first page is empty only because every video it read had
  /// been seen, not because nothing was posted or nobody is followed.
  bool get isCaughtUp => isEmpty && seenVideosHidden && error == null;

  /// Whether data has been successfully loaded.
  bool get isLoaded => status == VideoFeedStatus.success;

  /// Whether the state is currently loading initial data.
  bool get isLoading => status == VideoFeedStatus.loading;

  /// Whether the feed is empty after successful load.
  bool get isEmpty => status == VideoFeedStatus.success && videos.isEmpty;

  /// Legacy mode projection for compatibility with existing callers.
  FeedMode get mode => source.mode;

  /// Human-readable title for the active feed context.
  ///
  /// A followed people list shows its live name, as the source menu does, so a
  /// rename by its owner reaches the title without reselecting the source.
  String get feedContextTitle =>
      followedPeopleListFor(source)?.list.name ?? source.labelFallback;

  /// Whether a subscribed curated list is currently selected.
  bool get isSubscribedListSelected =>
      source.type == VideoFeedSourceType.subscribedList;

  /// The followed people list [source] names, or `null` when it is not a
  /// people-list source or that list is no longer followed.
  PeopleListSearchResult? followedPeopleListFor(VideoFeedSource source) {
    if (source.type != VideoFeedSourceType.peopleList) return null;
    for (final followed in followedPeopleLists) {
      if (followed.ownerPubkey == source.listOwnerPubkey &&
          followed.list.id == source.listId) {
        return followed;
      }
    }
    return null;
  }

  /// The followed people list the active source names, if any.
  PeopleListSearchResult? get selectedPeopleList =>
      followedPeopleListFor(source);

  /// Create a copy with updated values.
  VideoFeedBlocState copyWith({
    VideoFeedStatus? status,
    List<VideoEvent>? videos,
    FeedMode? mode,
    VideoFeedSource? source,
    List<CuratedList>? subscribedLists,
    List<HashtagSubscription>? followedHashtags,
    List<PeopleListSearchResult>? followedPeopleLists,
    bool? hasMore,
    bool? isLoadingMore,
    VideoFeedError? error,
    bool clearError = false,
    Map<String, Set<String>>? videoListSources,
    Set<String>? listOnlyVideoIds,
    Map<String, UserProfile>? creatorProfiles,
    String? paginationCursor,
    bool clearPaginationCursor = false,
    int? currentIndex,
    int? enrichmentRevision,
    int? feedSessionRevision,
    int? tuningActionSequence,
    VideoFeedTuningAction? lastTuningAction,
    Set<FeedHiddenReason>? hiddenReasons,
    bool? seenVideosHidden,
    bool? includesSeenVideos,
    VideoFeedCoordination? coordination,
  }) {
    return VideoFeedBlocState(
      coordination: coordination ?? this.coordination,
      status: status ?? this.status,
      hiddenReasons:
          hiddenReasons ?? (videos == null ? this.hiddenReasons : const {}),
      videos: videos ?? this.videos,
      source:
          source ??
          (mode != null ? VideoFeedSource.fromMode(mode) : this.source),
      subscribedLists: subscribedLists ?? this.subscribedLists,
      followedHashtags: followedHashtags ?? this.followedHashtags,
      followedPeopleLists: followedPeopleLists ?? this.followedPeopleLists,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      videoListSources: videoListSources ?? this.videoListSources,
      listOnlyVideoIds: listOnlyVideoIds ?? this.listOnlyVideoIds,
      creatorProfiles: creatorProfiles ?? this.creatorProfiles,
      paginationCursor: clearPaginationCursor
          ? null
          : (paginationCursor ?? this.paginationCursor),
      currentIndex: currentIndex ?? this.currentIndex,
      enrichmentRevision: enrichmentRevision ?? this.enrichmentRevision,
      feedSessionRevision: feedSessionRevision ?? this.feedSessionRevision,
      tuningActionSequence: tuningActionSequence ?? this.tuningActionSequence,
      lastTuningAction: lastTuningAction ?? this.lastTuningAction,
      seenVideosHidden: seenVideosHidden ?? this.seenVideosHidden,
      includesSeenVideos: includesSeenVideos ?? this.includesSeenVideos,
    );
  }

  @override
  List<Object?> get props => [
    status,
    videos,
    source,
    subscribedLists,
    followedHashtags,
    followedPeopleLists,
    hasMore,
    isLoadingMore,
    error,
    videoListSources,
    listOnlyVideoIds,
    creatorProfiles,
    paginationCursor,
    currentIndex,
    enrichmentRevision,
    feedSessionRevision,
    tuningActionSequence,
    lastTuningAction,
    hiddenReasons,
    seenVideosHidden,
    includesSeenVideos,
    coordination,
  ];
}

/// Immutable operation ownership and deferred snapshots for Home.
final class VideoFeedCoordination extends Equatable {
  const VideoFeedCoordination({
    this.sourceSelectionSequence = 0,
    this.activeSourceSelection,
    this.deferredCuratedSnapshot,
    this.deferredFollowedPeopleLists,
    this.followedListsSequence = 0,
    this.isClosing = false,
    this.pendingRestoredPeopleList,
    this.pendingRestoredCuratedList,
    this.paginationGeneration = 0,
    this.loadGeneration = 0,
    this.newVideosUntil,
    this.classicsSliceFromSession = false,
  });

  final int sourceSelectionSequence;
  final int? activeSourceSelection;
  final VideoFeedCuratedListsChanged? deferredCuratedSnapshot;
  final VideoFeedFollowedPeopleListsChanged? deferredFollowedPeopleLists;
  final int followedListsSequence;
  final bool isClosing;
  final FollowedPeopleListRef? pendingRestoredPeopleList;
  final String? pendingRestoredCuratedList;

  /// A fresh first page invalidates continuations of the old window.
  final int paginationGeneration;

  /// Refreshing the same source invalidates its previous first page.
  final int loadGeneration;

  /// The next New-feed page's `until`: the oldest row of the last page or
  /// cached window read, counted before the creator limit, or null when that
  /// read was empty. Only meaningful while the source is New.
  final int? newVideosUntil;

  /// Whether the Classics videos still on screen came from the adaptive
  /// session that the account gate has since detached. Such a slice is
  /// personalized, so it must not be persisted as the archive resume window.
  final bool classicsSliceFromSession;

  VideoFeedCoordination copyWith({
    int? sourceSelectionSequence,
    Object? activeSourceSelection = _unchanged,
    Object? deferredCuratedSnapshot = _unchanged,
    Object? deferredFollowedPeopleLists = _unchanged,
    int? followedListsSequence,
    bool? isClosing,
    Object? pendingRestoredPeopleList = _unchanged,
    Object? pendingRestoredCuratedList = _unchanged,
    int? paginationGeneration,
    int? loadGeneration,
    Object? newVideosUntil = _unchanged,
    bool? classicsSliceFromSession,
  }) => VideoFeedCoordination(
    sourceSelectionSequence:
        sourceSelectionSequence ?? this.sourceSelectionSequence,
    activeSourceSelection: identical(activeSourceSelection, _unchanged)
        ? this.activeSourceSelection
        : activeSourceSelection as int?,
    deferredCuratedSnapshot: identical(deferredCuratedSnapshot, _unchanged)
        ? this.deferredCuratedSnapshot
        : deferredCuratedSnapshot as VideoFeedCuratedListsChanged?,
    deferredFollowedPeopleLists:
        identical(deferredFollowedPeopleLists, _unchanged)
        ? this.deferredFollowedPeopleLists
        : deferredFollowedPeopleLists as VideoFeedFollowedPeopleListsChanged?,
    followedListsSequence: followedListsSequence ?? this.followedListsSequence,
    isClosing: isClosing ?? this.isClosing,
    pendingRestoredPeopleList: identical(pendingRestoredPeopleList, _unchanged)
        ? this.pendingRestoredPeopleList
        : pendingRestoredPeopleList as FollowedPeopleListRef?,
    pendingRestoredCuratedList:
        identical(pendingRestoredCuratedList, _unchanged)
        ? this.pendingRestoredCuratedList
        : pendingRestoredCuratedList as String?,
    paginationGeneration: paginationGeneration ?? this.paginationGeneration,
    loadGeneration: loadGeneration ?? this.loadGeneration,
    newVideosUntil: identical(newVideosUntil, _unchanged)
        ? this.newVideosUntil
        : newVideosUntil as int?,
    classicsSliceFromSession:
        classicsSliceFromSession ?? this.classicsSliceFromSession,
  );

  static const _unchanged = Object();

  @override
  List<Object?> get props => [
    sourceSelectionSequence,
    activeSourceSelection,
    deferredCuratedSnapshot,
    deferredFollowedPeopleLists,
    followedListsSequence,
    isClosing,
    pendingRestoredPeopleList,
    pendingRestoredCuratedList,
    paginationGeneration,
    loadGeneration,
    newVideosUntil,
    classicsSliceFromSession,
  ];
}
