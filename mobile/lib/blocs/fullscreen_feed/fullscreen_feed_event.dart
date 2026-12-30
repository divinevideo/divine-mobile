// ABOUTME: Events for FullscreenFeedBloc
// ABOUTME: Handles video list updates, pagination, and index changes

part of 'fullscreen_feed_bloc.dart';

/// Base class for all fullscreen feed events.
sealed class FullscreenFeedEvent extends Equatable {
  const FullscreenFeedEvent();
}

/// Start listening to the videos stream.
///
/// Dispatched when the fullscreen feed initializes.
final class FullscreenFeedStarted extends FullscreenFeedEvent {
  const FullscreenFeedStarted();

  @override
  List<Object?> get props => [];
}

/// Request to load more videos.
///
/// Triggers the onLoadMore callback provided by the source.
final class FullscreenFeedLoadMoreRequested extends FullscreenFeedEvent {
  const FullscreenFeedLoadMoreRequested();

  @override
  List<Object?> get props => [];
}

/// Source pagination availability changed.
final class FullscreenFeedHasMoreChanged extends FullscreenFeedEvent {
  const FullscreenFeedHasMoreChanged(this.hasMore);

  final bool hasMore;

  @override
  List<Object?> get props => [hasMore];
}

/// Current video index changed (user swiped).
final class FullscreenFeedIndexChanged extends FullscreenFeedEvent {
  const FullscreenFeedIndexChanged(this.index);

  /// The new current index.
  final int index;

  @override
  List<Object?> get props => [index];
}

/// Dispatched when a video is ready for playback.
///
/// BLoC triggers background caching for uncached videos.
final class FullscreenFeedVideoCacheStarted extends FullscreenFeedEvent {
  const FullscreenFeedVideoCacheStarted({required this.index});

  /// Index of the video that is ready.
  final int index;

  @override
  List<Object?> get props => [index];
}

/// Dispatched when a video appears to be unavailable (player reported
/// [PlaybackStatus.notFound], web HEAD 404, etc.).
///
/// The BLoC gates removal on the injected [ConfirmVideoUnavailable]. Production
/// requires a HEAD-confirmed 404 *and* a terminal moderation verdict, so a
/// transient player failure, a network error, or a recoverable withhold leaves
/// the video in place.
///
/// Dedupe is owned by the BLoC — repeated dispatches for the same
/// [videoId] are no-ops after the first confirmed removal.
final class FullscreenFeedVideoUnavailable extends FullscreenFeedEvent {
  const FullscreenFeedVideoUnavailable(this.videoId);

  /// Event ID of the video the player couldn't load.
  final String videoId;

  @override
  List<Object?> get props => [videoId];
}

/// Dispatched by the UI after it has consumed a pending skip signal emitted
/// by the BLoC (e.g. called `animateToPage`). Clears
/// [FullscreenFeedState.pendingSkipTarget] so a subsequent removal can
/// produce a new skip without being deduped by value-equality.
final class FullscreenFeedSkipAcknowledged extends FullscreenFeedEvent {
  const FullscreenFeedSkipAcknowledged();

  @override
  List<Object?> get props => [];
}

/// Dispatched when a video must be removed from the feed immediately,
/// without any availability check — user-initiated deletion (and, soon,
/// block / mute) propagates through this event.
///
/// Shares the removal tail with [FullscreenFeedVideoUnavailable]: the
/// id is added to [FullscreenFeedState.removedVideoIds], the video is
/// dropped from [FullscreenFeedState.videos], and the current index is
/// clamped. When the last video is removed the BLoC transitions to
/// [FullscreenFeedStatus.emptyAfterRemoval] so the screen can pop.
///
/// Dedupe is owned by the BLoC — repeated dispatches for the same
/// [videoId] are no-ops after the first removal.
final class FullscreenFeedVideoRemoved extends FullscreenFeedEvent {
  const FullscreenFeedVideoRemoved(this.videoId);

  /// Event ID of the video to remove.
  final String videoId;

  @override
  List<Object?> get props => [videoId];
}

/// Dispatched when `blocklistVersionProvider` changes (block / mute / account
/// switch / identity adoption / external relay sync). The BLoC re-filters its
/// current [FullscreenFeedState.videos] against the injected
/// [VideoHideFilter], dropping now-hidden videos and shifting the cursor;
/// an empty result transitions to [FullscreenFeedStatus.emptyAfterRemoval].
///
/// This covers BROAD blocklist changes that emit no granular `removedVideoIds`
/// — account switch / identity adoption bump the version via `onChanged` but
/// never fire the per-pubkey sweep, and the sweep is cache-scoped anyway, so a
/// static-snapshot fullscreen feed (curated list / liked videos) would
/// otherwise keep showing a blocked author until reopened. See #5041.
final class FullscreenFeedBlocklistChanged extends FullscreenFeedEvent {
  const FullscreenFeedBlocklistChanged();

  @override
  List<Object?> get props => [];
}

/// Recheck a fully hidden batch after the viewer returns from settings.
final class FullscreenFeedFiltersChanged extends FullscreenFeedEvent {
  const FullscreenFeedFiltersChanged();

  @override
  List<Object?> get props => [];
}

/// Dispatched when the user commits a feed-tuning swipe on [videoId]
/// ("more"/"less like this").
///
/// The BLoC publishes the signal via the injected `FeedTuningRepository` and
/// records the result in [FullscreenFeedState.lastTuningAction]. It does NOT
/// mutate the video list — advancing the feed is the UI's job (page forward).
final class FullscreenFeedTuningSwipeCommitted extends FullscreenFeedEvent {
  const FullscreenFeedTuningSwipeCommitted({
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

/// Dispatched when the user taps Undo on a just-published tuning signal. The
/// BLoC retracts it via a NIP-09 deletion.
final class FullscreenFeedTuningUndoRequested extends FullscreenFeedEvent {
  const FullscreenFeedTuningUndoRequested(this.feedTuningEventId);

  /// Event ID of the feed-tuning event to retract.
  final String feedTuningEventId;

  @override
  List<Object?> get props => [feedTuningEventId];
}
