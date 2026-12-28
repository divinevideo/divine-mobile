// ABOUTME: Events for VideoFeedBloc - unified feed with mode switching
// ABOUTME: Supports For You, Following, and New (latest) feed modes

part of 'video_feed_bloc.dart';

/// Base class for all video feed events.
sealed class VideoFeedEvent extends Equatable {
  const VideoFeedEvent();
}

final class VideoFeedSwipeMeasured extends VideoFeedEvent {
  const VideoFeedSwipeMeasured(
    this.id,
    this.index,
    this.watched, {
    required this.liked,
  });
  final bool liked;
  final String id;
  final int index;
  final Duration watched;

  @override
  List<Object?> get props => [id, index, watched, liked];
}

final class _VideoFeedClassicsWarmupProgressed extends VideoFeedEvent {
  const _VideoFeedClassicsWarmupProgressed();

  @override
  List<Object?> get props => [];
}

/// Start the video feed with a specific mode.
///
/// Dispatched when the feed screen initializes. Triggers initial
/// data loading for the specified [mode]. If a mode was previously persisted
/// to SharedPreferences, the bloc will restore that mode instead, unless
/// [forceMode] pins the start to [mode]. With nothing persisted, an account in
/// the Classics warmup starts a For You [mode] in Classics.
final class VideoFeedStarted extends VideoFeedEvent {
  const VideoFeedStarted({this.mode = FeedMode.forYou, this.forceMode = false});

  /// The feed mode to start with.
  final FeedMode mode;

  /// Whether [mode] must win over the persisted account-scoped source.
  ///
  /// The campaign landing route (`/following/new`) has to render the
  /// Following feed regardless of the account's saved home source, and it
  /// must not write the forced choice back: opening a campaign push cannot
  /// silently change the user's home feed. The normal restore-and-persist
  /// path runs only when this is false.
  final bool forceMode;

  @override
  List<Object?> get props => [mode, forceMode];
}

/// Switch to a different feed mode.
///
/// Triggers loading of videos for the new mode. Previous videos
/// are cleared and fresh data is fetched.
final class VideoFeedModeChanged extends VideoFeedEvent {
  const VideoFeedModeChanged(this.mode);

  /// The new feed mode to switch to.
  final FeedMode mode;

  @override
  List<Object?> get props => [mode];
}

/// Switch to a different typed feed source.
///
/// Triggers loading of videos for the new source. Previous videos are cleared
/// and fresh data is fetched.
final class VideoFeedSourceChanged extends VideoFeedEvent {
  const VideoFeedSourceChanged(this.source);

  /// The new feed source to switch to.
  final VideoFeedSource source;

  @override
  List<Object?> get props => [source];
}

/// Request to load more videos (pagination).
///
/// Only effective when in [VideoFeedStatus.success] state and
/// [hasMore] is true. Uses cursor-based pagination via the
/// oldest video's createdAt timestamp.
final class VideoFeedLoadMoreRequested extends VideoFeedEvent {
  const VideoFeedLoadMoreRequested();

  @override
  List<Object?> get props => [];
}

/// Request to refresh the current feed.
///
/// Clears existing videos and fetches fresh data from the beginning.
/// Used for pull-to-refresh functionality.
final class VideoFeedRefreshRequested extends VideoFeedEvent {
  const VideoFeedRefreshRequested();

  @override
  List<Object?> get props => [];
}

/// Request to show Following again with the videos the viewer has seen.
///
/// Sent from Following's caught-up state. Reloads Following from its first
/// page, which keeps the seen videos until another source is selected.
final class VideoFeedSeenVideosRequested extends VideoFeedEvent {
  const VideoFeedSeenVideosRequested();

  @override
  List<Object?> get props => [];
}

/// Request an auto-refresh of the home feed.
///
/// On app resume, refreshes Following, For You or New when the previous load
/// is old enough. Returning to the Home tab reopens New regardless of age.
///
/// Refreshing For You on resume addresses the "feed stays the same after
/// reopening the app" report (issue #3861).
final class VideoFeedAutoRefreshRequested extends VideoFeedEvent {
  const VideoFeedAutoRefreshRequested() : isHomeTabReturn = false;

  const VideoFeedAutoRefreshRequested.homeTabReturn() : isHomeTabReturn = true;

  final bool isHomeTabReturn;

  @override
  List<Object?> get props => [isHomeTabReturn];
}

/// The following list changed.
///
/// Dispatched internally when the [FollowRepository.followingStream]
/// emits a new list. Triggers a refresh of the home feed so the user
/// sees videos from their updated following list.
final class VideoFeedFollowingListChanged extends VideoFeedEvent {
  const VideoFeedFollowingListChanged(this.followingPubkeys);

  /// The updated list of followed pubkeys.
  final List<String> followingPubkeys;

  @override
  List<Object?> get props => [followingPubkeys];
}

/// The account saved or discovered a change to its badge subscriptions.
///
/// Following reloads its merged authors; other sources are unaffected.
final class VideoFeedBadgeSubscriptionsChanged extends VideoFeedEvent {
  const VideoFeedBadgeSubscriptionsChanged();

  @override
  List<Object?> get props => [];
}

/// The subscribed curated lists changed.
///
/// Dispatched internally when the [CuratedListRepository.subscribedListsStream]
/// emits updated lists. Triggers a refresh of the home feed so list videos
/// are merged in.
final class VideoFeedCuratedListsChanged extends VideoFeedEvent {
  const VideoFeedCuratedListsChanged([this.subscribedLists = const []])
    : isAuthoritative = true,
      snapshot = null;

  VideoFeedCuratedListsChanged.snapshot(CuratedListSubscriptionSnapshot value)
    : subscribedLists = value.lists,
      isAuthoritative = value.isComplete,
      snapshot = value;

  /// The exact repository snapshot, used to reject obsolete queued emissions.
  final CuratedListSubscriptionSnapshot? snapshot;

  /// Updated subscribed curated lists.
  final List<CuratedList> subscribedLists;

  /// Whether the snapshot includes all known subscriptions, including copies.
  final bool isAuthoritative;

  @override
  List<Object?> get props => [subscribedLists, isAuthoritative];
}

/// The people lists the viewer follows changed.
///
/// Dispatched internally when `PeopleListsRepository.watchFollowedLists`
/// emits: a follow, an unfollow, or a followed list whose members changed.
final class VideoFeedFollowedPeopleListsChanged extends VideoFeedEvent {
  const VideoFeedFollowedPeopleListsChanged(this.followedPeopleLists);

  /// The lists now followed, oldest follow first.
  final List<PeopleListSearchResult> followedPeopleLists;

  @override
  List<Object?> get props => [followedPeopleLists];
}

/// The active (visible) video changed as the user swipes the feed.
///
/// Dispatched by the UI on each page change. The bloc records the index in
/// state so it can splice fresh results in *after* the active video, and
/// persists it so the position can be restored on the next cold start.
final class VideoFeedActiveIndexChanged extends VideoFeedEvent {
  const VideoFeedActiveIndexChanged(this.index);

  /// The index of the now-active video in the feed.
  final int index;

  @override
  List<Object?> get props => [index];
}

/// Full Nostr tags arrived for REST-sourced feed videos.
final class VideoFeedEnrichmentReady extends VideoFeedEvent {
  const VideoFeedEnrichmentReady({
    required this.source,
    required this.enrichedVideos,
    required this.sourceIds,
    this.baselineById = const <String, VideoEvent>{},
  });

  /// Feed source that requested enrichment.
  final VideoFeedSource source;

  /// Enriched videos returned by the injected enrichment function.
  final List<VideoEvent> enrichedVideos;

  /// IDs present in the source snapshot that was enriched.
  final Set<String> sourceIds;

  /// Snapshot instances captured when enrichment started so delayed enrichment
  /// callbacks do not overwrite newer same-ID replacements (e.g. API warning
  /// updates applied by a subsequent page).
  final Map<String, VideoEvent> baselineById;

  @override
  List<Object?> get props => [source, enrichedVideos, sourceIds, baselineById];
}

/// Fetches creator profiles independently of the feed load.
final class _VideoFeedCreatorProfilesRequested extends VideoFeedEvent {
  const _VideoFeedCreatorProfilesRequested(this.videos);

  final List<VideoEvent> videos;

  @override
  List<Object?> get props => [videos];
}

/// A user was blocked or the blocklist changed.
///
/// When [blockedPubkey] is provided, the handler removes that user's videos
/// from the current state without a network round-trip. When null, the handler
/// filters current videos against the full blocklist in-memory.
final class VideoFeedBlocklistChanged extends VideoFeedEvent {
  const VideoFeedBlocklistChanged({this.blockedPubkey});

  /// The pubkey that was just blocked, or null for a general blocklist change.
  final String? blockedPubkey;

  @override
  List<Object?> get props => [blockedPubkey];
}

/// Dispatched when the user commits a feed-tuning swipe on [videoId]
/// ("more"/"less like this").
final class VideoFeedTuningSwipeCommitted extends VideoFeedEvent {
  const VideoFeedTuningSwipeCommitted({
    required this.videoId,
    required this.direction,
  });

  /// Event ID of the swiped video.
  final String videoId;

  /// Swipe direction — more or less like this.
  final FeedTuningDirection direction;

  @override
  List<Object?> get props => [videoId, direction];
}

/// Dispatched when the user taps Undo on a just-published tuning signal.
final class VideoFeedTuningUndoRequested extends VideoFeedEvent {
  const VideoFeedTuningUndoRequested(this.feedTuningEventId);

  /// Event ID of the feed-tuning event to retract.
  final String feedTuningEventId;

  @override
  List<Object?> get props => [feedTuningEventId];
}

/// Confirmed followed hashtags changed for this account.
final class VideoFeedHashtagsChanged extends VideoFeedEvent {
  const VideoFeedHashtagsChanged(this.hashtags);
  final List<HashtagSubscription> hashtags;
  @override
  List<Object?> get props => [hashtags];
}

/// A video id announced on [VideosRepository.removedVideoIds]: a deletion,
/// or a block or mute sweep of its author.
final class VideoFeedVideoRemoved extends VideoFeedEvent {
  const VideoFeedVideoRemoved(this.videoId, {this.removalGeneration});

  /// Event id of the removed video.
  final String videoId;

  /// Subscription epoch, so queued notifications from a retired service cannot
  /// remove a video from the current feed. Omitted for directly dispatched ids.
  final int? removalGeneration;

  @override
  List<Object?> get props => [videoId, removalGeneration];
}

/// A video its owner republished from this device, announced on
/// [VideosRepository.replacedVideos], to show in place of an older revision
/// the feed holds (#11250).
final class VideoFeedVideoReplaced extends VideoFeedEvent {
  const VideoFeedVideoReplaced(this.video);

  /// The republished revision.
  final VideoEvent video;

  @override
  List<Object?> get props => [video];
}

/// A video whose media was confirmed unavailable. Home drops it only while the
/// viewer has not reached it: removing the current or an earlier video would
/// restart the one being watched, and later reads leave it out anyway.
final class VideoFeedVideoUnavailable extends VideoFeedEvent {
  const VideoFeedVideoUnavailable(this.videoId);

  final String videoId;

  @override
  List<Object?> get props => [videoId];
}

/// Independent Classics queue changed after request-only feedback.
final class _VideoFeedClassicsSessionChanged extends VideoFeedEvent {
  const _VideoFeedClassicsSessionChanged(this.session);

  final ClassicFeedSession session;

  @override
  List<Object?> get props => [session];
}

/// Whether Home is visible, independent of transient player overlays.
final class VideoFeedVisibilityChanged extends VideoFeedEvent {
  const VideoFeedVisibilityChanged(this.visible);

  final bool visible;

  @override
  List<Object?> get props => [visible];
}

/// Adaptive Classics account gate opened or closed for this Home feed.
final class _VideoFeedAdaptiveClassicsChanged extends VideoFeedEvent {
  const _VideoFeedAdaptiveClassicsChanged(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}
