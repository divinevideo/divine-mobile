// ABOUTME: Fullscreen playback mode for a video tapped in a list's grid.
// ABOUTME: Shared by the video-list and people-list screens.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/utils/continuous_series_playback.dart';
import 'package:openvine/widgets/series/series_continuous_player.dart';
import 'package:openvine/widgets/series/series_episode_strip.dart';
import 'package:openvine/widgets/video_feed_item/playback_progress.dart';
import 'package:rxdart/rxdart.dart';

/// Fullscreen playback of [videos] from [activeIndex], embedded as a list
/// screen's "video mode".
///
/// Both the feed's own app-bar back button and the system back gesture call
/// [onExit], which returns the screen to its grid instead of popping the
/// whole route, so the user sees a single back button and hardware back
/// stays consistent with it. The feed's bar carries [listName]; nothing else
/// is drawn over the player. Given a [series] and [lastSeenAt], its episode
/// strip takes the comment bar's place under the player, and with
/// [startNudges] it offers once per series to start from the first episode.
/// Given [seriesFollow], the strip ends in a bell that follows the series.
/// A series plays straight through its episodes: as one video with no gap
/// when [continuousPlaybackEnabled] and its episodes allow it, otherwise page
/// by page, each episode moving on to the next.
///
/// [unavailableMessage] takes the player's place when [activeIndex] no
/// longer names a video, as after the list shrank under it.
class ListVideoPlayerMode extends StatefulWidget {
  const ListVideoPlayerMode({
    required this.videos,
    required this.activeIndex,
    required this.listName,
    required this.onExit,
    required this.unavailableMessage,
    this.trafficSource = ViewTrafficSource.unknown,
    this.followListUpdates = false,
    this.series,
    this.lastSeenAt,
    this.startNudges,
    this.seriesFollow,
    this.isThumbnailWarned,
    this.continuousPlaybackEnabled = false,
    super.key,
  });

  final List<VideoEvent> videos;
  final int activeIndex;
  final String listName;
  final VoidCallback onExit;
  final String unavailableMessage;
  final ViewTrafficSource trafficSource;

  /// Feeds newly resolved videos into the existing playback session.
  final bool followListUpdates;

  /// The series [videos] are episodes of, for its episode strip.
  final CuratedList? series;

  /// When the viewer last watched a video, for the episode strip.
  final LastSeenLookup? lastSeenAt;

  /// Remembers which series offered to start from the first episode.
  final SeriesStartNudges? startNudges;

  /// Following the series from the end of its episode strip.
  final SeriesFollowControl? seriesFollow;

  /// Whether an episode's thumbnail must be withheld behind a content warning.
  final ThumbnailWarningCheck? isThumbnailWarned;

  /// Whether a [series] may play as one video. Off, its episodes play page by
  /// page, each moving on to the next.
  final bool continuousPlaybackEnabled;

  @override
  State<ListVideoPlayerMode> createState() => _ListVideoPlayerModeState();
}

class _ListVideoPlayerModeState extends State<ListVideoPlayerMode> {
  late final int _initialIndex;
  late final String _initialVideoId;
  BehaviorSubject<List<VideoEvent>>? _videoUpdates;
  FeedRepository? _liveRepository;
  final _playbackProgress = ValueNotifier<PlaybackProgress?>(null);

  /// Whether this series could not play as one video, so it plays one
  /// episode at a time instead.
  bool _continuousUnavailable = false;

  /// The episode playing as one video, so playing one episode at a time
  /// continues from it when that stops, because the player failed or an
  /// episode came to need a warning.
  VideoEvent? _continueFrom;

  bool get _hasSelectedVideo =>
      widget.activeIndex >= 0 && widget.activeIndex < widget.videos.length;

  @override
  void initState() {
    super.initState();
    _startLivePlayback();
    _checkContinuousPlayback();
  }

  bool _isThumbnailWarned(VideoEvent video) =>
      widget.isThumbnailWarned?.call(video) ?? video.warnLabels.isNotEmpty;

  // Once the feed owns the session, switching back to a new player would
  // restart the original episode and discard the viewer's pause or Auto choice.
  // A new visit evaluates eligibility again.
  void _checkContinuousPlayback() {
    if (_continuousUnavailable || widget.series == null) return;
    if (_liveRepository == null && !_hasSelectedVideo) return;
    _continuousUnavailable =
        !widget.continuousPlaybackEnabled ||
        !canPlaySeriesContinuously(widget.videos, isWarned: _isThumbnailWarned);
  }

  void _startLivePlayback() {
    if (!widget.followListUpdates || !_hasSelectedVideo) return;
    _initialIndex = widget.activeIndex;
    _initialVideoId = widget.videos[_initialIndex].id;
    final updates = BehaviorSubject.seeded(widget.videos);
    _videoUpdates = updates;
    _liveRepository = StreamFeedRepository(videos: updates.stream);
  }

  @override
  void didUpdateWidget(covariant ListVideoPlayerMode oldWidget) {
    super.didUpdateWidget(oldWidget);
    final updates = _videoUpdates;
    if (updates == null) {
      _startLivePlayback();
    } else if (!identical(oldWidget.videos, widget.videos)) {
      updates.add(widget.videos);
    }
    _checkContinuousPlayback();
  }

  @override
  void dispose() {
    unawaited(_videoUpdates?.close());
    _playbackProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final liveRepository = _liveRepository;
    final Widget content;
    if (liveRepository == null && !_hasSelectedVideo) {
      final message = Center(
        child: Text(
          widget.unavailableMessage,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.secondaryText,
          ),
        ),
      );
      if (!widget.followListUpdates) return message;
      content = Scaffold(
        appBar: DiVineAppBar(
          title: widget.listName,
          showBackButton: true,
          onBackPressed: widget.onExit,
        ),
        body: message,
      );
    } else {
      final series = widget.series;
      final lastSeenAt = widget.lastSeenAt;
      final FullscreenFeedBottomBarBuilder? bottomBarBuilder =
          series == null || lastSeenAt == null
          ? null
          : (context, player) => SeriesEpisodeStrip(
              series: series,
              player: player,
              onOpenSeries: widget.onExit,
              follow: widget.seriesFollow,
              isThumbnailWarned: _isThumbnailWarned,
            );
      final startIndex = liveRepository == null
          ? widget.activeIndex
          : _initialIndex;
      // Only the start: the player follows the episode playing as the list
      // changes, so a list that shrinks below the start keeps it.
      final playsAsOneVideo =
          series != null && !_continuousUnavailable && startIndex >= 0;
      final continueFrom = _continueFrom;
      final continueIndex = continueFrom == null
          ? -1
          : widget.videos.indexWhere((video) => video.id == continueFrom.id);
      final player = playsAsOneVideo
          ? SeriesContinuousPlayer(
              episodes: widget.videos,
              startIndex: startIndex,
              listName: widget.listName,
              onExit: widget.onExit,
              onUnavailable: (index) => setState(() {
                _continuousUnavailable = true;
                _continueFrom = widget.videos[index];
              }),
              // A warning that arrives while it plays hands the series to the
              // page-by-page player, which goes on from the episode playing.
              onEpisodeShown: (episode) => _continueFrom = episode,
              trafficSource: widget.trafficSource,
              bottomBarBuilder: bottomBarBuilder,
            )
          : PooledFullscreenVideoFeedScreen(
              source: VideoListViewSource(widget.videos),
              feedRepository: liveRepository ?? StaticFeedRepository(),
              initialIndex: continueIndex >= 0 ? continueIndex : startIndex,
              initialVideoId: liveRepository == null
                  ? null
                  : continueFrom?.id ?? _initialVideoId,
              contextTitle: widget.listName,
              trafficSource: widget.trafficSource,
              onBack: widget.onExit,
              bottomBarBuilder: bottomBarBuilder,
              replaceInPlaceOnAdvance: series != null,
              autoAdvance: series != null,
            );
      content = series == null || lastSeenAt == null
          ? player
          : BlocProvider(
              create: (_) => SeriesEpisodeStripCubit(
                lastSeenAt: lastSeenAt,
                startNudges: widget.startNudges,
              ),
              child: PlaybackProgressScope(
                progress: _playbackProgress,
                child: player,
              ),
            );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        widget.onExit();
      },
      child: content,
    );
  }
}
