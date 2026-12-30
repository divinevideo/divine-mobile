// ABOUTME: Fullscreen video feed using the shared native feed player
// ABOUTME: Displays videos with swipe navigation and shared feed chrome
// ABOUTME: Uses FullscreenFeedBloc for state management

import 'dart:async';
import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:feed_tuning_repository/feed_tuning_repository.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/fullscreen_feed/fullscreen_feed_bloc.dart';
import 'package:openvine/blocs/inline_comment_composer/inline_comment_composer_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/config/adaptive_classics.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish_format.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/feed_viewer_preference_hints.dart';
import 'package:openvine/providers/foreground_idle_warmup_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/shell_obscured_provider.dart';
import 'package:openvine/repositories/ranked_playback_feed_repository.dart';
import 'package:openvine/router/app_shell.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/comments/comments_panel_scope.dart';
import 'package:openvine/screens/comments/comments_screen.dart';
import 'package:openvine/screens/feed/classics_playback_page.dart';
import 'package:openvine/screens/feed/dm_reply_context.dart';
import 'package:openvine/screens/feed/feed_auto_advance_coordinator.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/screens/feed/feed_immersive_cubit.dart';
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/screens/feed/feed_tuning_snackbar.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/feed_tuning/feed_tuning_swipe_overlay.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:openvine/widgets/nav_rounded_shell.dart';
import 'package:openvine/widgets/screen_frame_trace_scope.dart';
import 'package:openvine/widgets/video_feed_item/feed_comments_panel.dart';
import 'package:openvine/widgets/video_feed_item/feed_immersive_chrome.dart';
import 'package:openvine/widgets/video_feed_item/feed_videos.dart';
import 'package:openvine/widgets/video_feed_item/fullscreen_sponsor_disclosure.dart';
import 'package:openvine/widgets/video_feed_item/inline_comment_composer_bar.dart';
import 'package:openvine/widgets/video_feed_item/reaction_overlay.dart';
import 'package:openvine/widgets/video_feed_item/reel_dm_reply_bar.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart'
    show FeedHiddenReason, VideoVisibilityRule;

/// Always centers — including contain-fit (non-portrait) videos.
/// Returning [Alignment.topCenter] for non-portrait used to jam 1 × 1
/// classic Vine reposts against the AppBar; centering keeps them
/// symmetric with the bands the caller paints around them (see
/// [_MaybeRoundFeedBottom] / [_PooledFullscreenItemContent] for the
/// canvas and [_BlurredVideoBackdrop] for the blurred-thumbnail
/// layer). Portrait videos cover the whole viewport so alignment is
/// a no-op for them.
@visibleForTesting
Alignment fullscreenVideoMediaAlignment({required bool isPortrait}) {
  return Alignment.center;
}

/// Clears both the expanded leading slot and the scaled back-button target.
double _sponsorDisclosureStartInset(
  BuildContext context,
  DiVineAppBarStyle style,
) => math.max(
  style.leadingWidth,
  style.horizontalPadding + DivineIcon.scaleSize(context, 48),
);

/// Clears the scaled trailing action target plus its app-bar edge padding.
double _sponsorDisclosureEndInset(
  BuildContext context,
  DiVineAppBarStyle style,
) => style.horizontalPadding + DivineIcon.scaleSize(context, 48);

/// Arguments for navigating to PooledFullscreenVideoFeedScreen.
///
/// The feed is described by a [source] and resolved through a
/// [feedRepository]. The repository owns a lifecycle-stable, filtered stream
/// so the fullscreen surface no longer depends on a caller-owned
/// `StreamController` (see issue #3383).
class PooledFullscreenVideoFeedArgs {
  const PooledFullscreenVideoFeedArgs({
    required this.source,
    required this.feedRepository,
    required this.initialIndex,
    this.initialVideoId,
    this.initialStableId,
    this.contextTitle,
    this.sponsorName,
    this.trafficSource = ViewTrafficSource.unknown,
    this.sourceDetail,
    this.autoOpenComments = false,
    this.onPageChanged,
    this.tileOrigin,
    this.isAddYoursSeries = false,
  });

  /// The feed to display, resolved via [feedRepository].
  final ViewSource source;

  /// Repository used to resolve [source] into a live, filtered feed.
  final FeedRepository feedRepository;

  /// Initial video index to start playback.
  final int initialIndex;

  /// Optional specific video identity to resolve against the first non-empty
  /// source list. This survives empty-first streams and source reordering.
  final String? initialVideoId;

  /// Optional stable id fallback for addressable videos whose event id may
  /// change after metadata updates.
  final String? initialStableId;

  /// Optional title for context display.
  final String? contextTitle;

  /// Already sanitized and clamped sponsor; null for non-sponsored feeds.
  final String? sponsorName;

  /// Traffic source for view event analytics.
  final ViewTrafficSource trafficSource;

  /// Additional context for the traffic source (e.g., a featured tab id).
  final String? sourceDetail;

  /// See [PooledFullscreenVideoFeedScreen.isAddYoursSeries].
  final bool isAddYoursSeries;

  /// Whether to open the comments sheet immediately after the first frame.
  ///
  /// Used when navigating from a comment/reply notification.
  final bool autoOpenComments;

  /// Called whenever the active video index changes.
  ///
  /// Used by embedded surfaces to keep the URL in sync.
  final void Function(int index)? onPageChanged;

  /// The grid tile the feed was opened from, which the player grows out of.
  /// `null` keeps the default page transition.
  final VideoTileOrigin? tileOrigin;
}

/// Profile-backed arguments for fullscreen playback.
///
/// Unlike [PooledFullscreenVideoFeedArgs], this keeps the fullscreen route
/// subscribed directly to the profile feed cubit so profile-specific metadata
/// updates (like loop counts) are not lost when the launching grid unmounts.
class ProfilePooledFullscreenVideoFeedArgs {
  const ProfilePooledFullscreenVideoFeedArgs({
    required this.userIdHex,
    required this.initialIndex,
    this.seedVideos = const [],
    this.initialVideoId,
    this.initialStableId,
    this.contextTitle,
    this.onPageChanged,
    this.tileOrigin,
  });

  final String userIdHex;
  final int initialIndex;
  final List<VideoEvent> seedVideos;
  final String? initialVideoId;
  final String? initialStableId;
  final String? contextTitle;
  final void Function(int index)? onPageChanged;

  /// See [PooledFullscreenVideoFeedArgs.tileOrigin].
  final VideoTileOrigin? tileOrigin;
}

/// What the player tells a [FullscreenFeedBottomBarBuilder].
class FullscreenFeedBottomBarState {
  /// Creates a [FullscreenFeedBottomBarState].
  const FullscreenFeedBottomBarState({
    required this.videos,
    required this.currentIndex,
    required this.jumpTo,
  });

  /// The videos the player can show, in its order.
  final List<VideoEvent> videos;

  /// The index in [videos] of the video playing.
  final int currentIndex;

  /// Moves the player to the video at an index in [videos], as a move the
  /// viewer made.
  final ValueChanged<int> jumpTo;
}

/// Builds a bar for under the video, in place of the comment bar.
typedef FullscreenFeedBottomBarBuilder = Widget Function(
  BuildContext context,
  FullscreenFeedBottomBarState player,
);

/// Fullscreen video feed screen using FeedVideos.
///
/// This screen is pushed outside the shell route so it doesn't show
/// the bottom navigation bar. It provides a fullscreen video viewing
/// experience with swipe up/down navigation.
///
/// Uses [FullscreenFeedBloc] for state management, receiving videos from
/// the source via a stream and delegating pagination back to the source.
class PooledFullscreenVideoFeedScreen extends ConsumerWidget {
  /// Route name for this screen.
  static const routeName = 'pooled-video-feed';

  /// Path for this route.
  static const String path = RoutePaths.pooledFullscreenVideoFeed;

  /// Query parameter carrying the selected video's durable identity.
  static const videoQueryParameter = 'video';

  const PooledFullscreenVideoFeedScreen({
    required this.source,
    required this.feedRepository,
    required this.initialIndex,
    this.initialVideoId,
    this.initialStableId,
    this.contextTitle,
    this.sponsorName,
    this.trafficSource = ViewTrafficSource.unknown,
    this.sourceDetail,
    this.autoOpenComments = false,
    this.focusCommentId,
    this.onPageChanged,
    this.onActiveVideoChanged,
    this.dmReplyContext,
    this.fromMessage = false,
    this.onBack,
    this.isAddYoursSeries = false,
    this.bottomBarBuilder,
    this.replaceInPlaceOnAdvance = false,
    this.autoAdvance = false,
    this.startPaused = false,
    this.filterOverriddenVideoId,
    super.key,
  });

  /// The feed to display, resolved via [feedRepository].
  final ViewSource source;

  /// Repository used to resolve [source] into a live, filtered feed.
  final FeedRepository feedRepository;
  final int initialIndex;
  final String? initialVideoId;
  final String? initialStableId;
  final String? contextTitle;

  /// Already sanitized and clamped sponsor; null for non-sponsored feeds.
  final String? sponsorName;
  final ViewTrafficSource trafficSource;
  final String? sourceDetail;

  /// Whether the feed is the series an Add yours collects, opened from its
  /// sticker: each answer carries the same sticker, and one only the player
  /// draws, which only some may answer, is left out here and shown in the
  /// other feeds.
  final bool isAddYoursSeries;

  /// Present when the reel was opened from a DM thread — drives the in-player
  /// reply/reaction bar. Null on feed/profile opens.
  final DmReplyContext? dmReplyContext;

  /// Whether the first clip was opened from a private message.
  final bool fromMessage;

  /// When true, opens the comments sheet immediately after the first frame.
  ///
  /// Used when navigating from a comment/reply notification.
  final bool autoOpenComments;

  /// The comment the sheet [autoOpenComments] opens scrolls to.
  final String? focusCommentId;

  /// Called whenever the active video index changes.
  ///
  /// Receives the active video's index in the player's list, or, on a ranked
  /// route, its index in [source] order. Used by embedded surfaces (e.g.
  /// explore, search) to keep the URL in sync for deep-linking.
  final void Function(int index)? onPageChanged;

  /// Reports stable active identity after fullscreen filtering/removals.
  final void Function(VideoEvent video)? onActiveVideoChanged;

  /// Overrides the app-bar back action.
  ///
  /// When the fullscreen feed is embedded as a "video mode" of a parent screen
  /// (e.g. a curated list grid) rather than pushed as its own route, the parent
  /// passes this to return to its grid instead of popping the whole route — so
  /// the feed's own app-bar back button is the single back affordance the user
  /// sees.
  final VoidCallback? onBack;

  /// Builds a bar under the video in place of the comment bar, such as a
  /// series' episode strip. Comments stay one tap away on the right rail.
  final FullscreenFeedBottomBarBuilder? bottomBarBuilder;

  /// Whether advancing from one video to the next replaces the active video in
  /// place rather than swiping between pages (used by series playback so
  /// transitions flow like one continuous video).
  final bool replaceInPlaceOnAdvance;

  /// Whether the feed opens with Auto on, each video moving on to the next
  /// when it ends, as a series does. The viewer can still turn it off.
  final bool autoAdvance;

  /// Preserves a playback hold when handing an episode over from another player.
  final bool startPaused;

  /// The video the viewer chose to see although their hosting, camera-verified
  /// or content choices hide it. Those choices still apply to the rest of the
  /// feed, and a block still applies to this video.
  final String? filterOverriddenVideoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (source case ClassicVinesViewSource(
      anchor: final anchor?,
      :final archiveSeed,
    )) {
      return _SelectedClassicRoute(
        anchor: anchor,
        archiveSeed: archiveSeed,
        screen: this,
      );
    }
    if (initialVideoId != null &&
        (source is CategoryViewSource ||
            source is PopularViewSource ||
            source is HashtagViewSource ||
            source is SearchViewSource ||
            source is ProfileViewSource)) {
      return _RankedPlaybackFeed(
        key: ValueKey((source, initialVideoId, initialStableId)),
        screen: this,
      );
    }
    return _FullscreenFeedBody(screen: this);
  }
}

/// The fullscreen feed for [screen], read through [ranking] when one is given.
class _FullscreenFeedBody extends ConsumerWidget {
  const _FullscreenFeedBody({required this.screen, this.ranking});

  final PooledFullscreenVideoFeedScreen screen;
  final RankedPlaybackFeedRepository? ranking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ranking = this.ranking;
    final source = screen.source;
    final isRecapPermalink =
        source is SingleVideoViewSource &&
        screen.feedRepository is StaticFeedRepository &&
        isYearInReviewVideo(source.video);
    final onPageChanged = screen.onPageChanged;
    final onActiveVideoChanged = screen.onActiveVideoChanged;
    final playbackRepository = ranking ?? screen.feedRepository;
    final mediaCache = kIsWeb ? null : ref.read(mediaCacheProvider);
    final blossomAuthService = ref.read(blossomAuthServiceProvider);
    // Resolved once and handed to the bloc as plain objects / bound methods.
    // The bloc outlives this element — a route pop closes it while its guard
    // round trip is still in flight — so nothing passed into `create:` may
    // close over `ref` (#9341). The repository can be replaced on client
    // recovery or account changes, so async removals use the reattaching gate
    // below. The existing filter and removal stream remain scoped to this feed.
    final videosRepository = ref.read(videosRepositoryProvider);
    // Both checks read the viewer's current blocks and settings on each call.
    // A video the viewer chose to see past their own filter keeps only the
    // block check.
    final overriddenId = screen.filterOverriddenVideoId;
    FeedHiddenReason? hideFilter(VideoEvent video) {
      if (screen.replaceInPlaceOnAdvance &&
          videosRepository.isVideoKnownDeleted(video)) {
        return FeedHiddenReason.unavailable;
      }
      if (video.id == overriddenId) {
        return videosRepository.isBlocked(video)
            ? FeedHiddenReason.blocked
            : null;
      }
      if (!videosRepository.isBlockedOrSourceHidden(video)) return null;
      if (videosRepository.isBlocked(video)) return FeedHiddenReason.blocked;
      return videosRepository.hiddenReasonFor(
        video,
        VideoVisibilityRule.source,
      );
    }

    // The removal bus is wired internally (no longer a per-caller parameter):
    // deletion / block / mute emit a removed id here and the bloc drops it,
    // independent of whichever widget opened the route. See #3383.
    final removedIdsStream = videosRepository.removedVideoIds;

    // Per-identity tracker + guard behind one object that never rebuilds and
    // reads live state on every call: before their async init resolves it
    // filters nothing and confirms nothing, and once it resolves every
    // subsequent source re-push is filtered. See #5237 / #6251.
    final unavailabilityGate = ref.read(feedUnavailabilityGateProvider);

    // Persist permanently-unavailable ids so the video stays filtered out of
    // every list surface (feed, profile, hashtag, grids) across restarts. The
    // bloc only fires this after DeadMediaFeedGuard confirms a
    // requester-independent, terminal moderation verdict explains the media
    // 404 (#6251). An API 404 is session-only.
    void persistConfirmedUnavailable(VideoEvent video) {
      unavailabilityGate.removeVideoEventCompletely(video);
      unawaited(
        unavailabilityGate.markVideoBroken(
          video.id,
          'Confirmed unavailable video in fullscreen feed',
        ),
      );
    }

    // Stable, keepAlive repository; reads `publicKey` live at publish time, so
    // capturing it once in `create:` stays correct across auth changes (no
    // ValueKey guard needed — see feedTuningRepositoryProvider).
    final feedTuningRepository = ref.watch(feedTuningRepositoryProvider);
    // Resolved per call: the analytics service is replaced at Nostr-ready for
    // the same account, and a tear-off would keep feeding the disposed one.
    void recommendationFeedback(ClassicFeedFeedback feedback) => ref
        .read(analyticsServiceProvider)
        .recordRecommendationInteraction(feedback);

    final feed = MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => FullscreenFeedBloc(
            videosStream: playbackRepository.watchView(source),
            initialIndex: screen.initialIndex,
            initialVideoId: screen.initialVideoId,
            initialStableId: screen.initialStableId,
            hasMoreStream: playbackRepository.watchHasMore(source),
            removedIdsStream: removedIdsStream,
            onLoadMore: () => unawaited(playbackRepository.loadMore(source)),
            onRemoveVideo: unavailabilityGate.removeVideoCompletely,
            onVideoConfirmedUnavailable: persistConfirmedUnavailable,
            confirmVideoUnavailable: unavailabilityGate.confirmVideoUnavailable,
            mediaCache: mediaCache,
            blossomAuthService: blossomAuthService,
            hideFilter: hideFilter,
            unavailableFilter: unavailabilityGate.isVideoBroken,
            onVideosFiltered: ranking?.recordFilterResult,
            onPlayableVideosChanged: ranking?.updatePlayableVideos,
            feedTuningRepository: feedTuningRepository,
            recommendationFeedback: recommendationFeedback,
          )..add(const FullscreenFeedStarted()),
        ),
        BlocProvider(
          create: (_) => VideoPlaybackStatusCubit(
            canAutoAuthorizeAgeRestrictedMedia: () => ref
                .read(mediaAuthInterceptorProvider)
                .canAutoAuthorizeAdultMedia(),
          ),
        ),
      ],
      child: FullscreenFeedContent(
        contextTitle: screen.contextTitle,
        sponsorName: screen.sponsorName,
        trafficSource: screen.trafficSource,
        sourceDetail: screen.sourceDetail,
        isAddYoursSeries: screen.isAddYoursSeries,
        autoOpenComments: screen.autoOpenComments,
        focusCommentId: screen.focusCommentId,
        onPageChanged: onPageChanged == null || ranking == null
            ? onPageChanged
            : (index) => onPageChanged(ranking.sourceIndexOf(index)),
        onActiveVideoChanged: ranking == null
            ? onActiveVideoChanged
            : (video) {
                ranking.activateVideo(video);
                onActiveVideoChanged?.call(video);
              },
        dmReplyContext: screen.dmReplyContext,
        fromMessage: screen.fromMessage,
        loadMoreOnEndSwipe:
            !isRecapPermalink &&
            (ranking != null ||
                source is SingleVideoViewSource ||
                source is CategoryViewSource ||
                source is HashtagViewSource ||
                source is ClassicVinesViewSource),
        maxPlaybackDuration: isRecapPermalink
            ? yearInReviewMaxPlaybackDuration
            : AppConstants.maxFeedPlaybackDuration,
        initialVideoKey: switch (source) {
          SingleVideoViewSource(:final video) => video.feedDedupKey,
          _ => null,
        },
        onBack: screen.onBack,
        bottomBarBuilder: screen.bottomBarBuilder,
        replaceInPlaceOnAdvance: screen.replaceInPlaceOnAdvance,
        autoAdvance: screen.autoAdvance,
        startPaused: screen.startPaused,
      ),
    );
    // Not around the classics page above, whose own feed lands here.
    return ScreenFrameTraceScope(screen: .fullscreenFeed, child: feed);
  }
}

/// How many recommendations one ranking request asks for.
const _rankingRequestLimit = 50;

/// Ranks the source for this route when the viewer is eligible as it opens.
///
/// A later change of eligibility, viewer, consent or analytics service returns
/// the videos after the prepared clip to source order for the rest of the
/// route.
class _RankedPlaybackFeed extends ConsumerStatefulWidget {
  const _RankedPlaybackFeed({required this.screen, super.key});

  final PooledFullscreenVideoFeedScreen screen;

  @override
  ConsumerState<_RankedPlaybackFeed> createState() =>
      _RankedPlaybackFeedState();
}

class _RankedPlaybackFeedState extends ConsumerState<_RankedPlaybackFeed> {
  RankedPlaybackFeedRepository? _ranking;
  String? _viewer;

  @override
  void initState() {
    super.initState();
    if (!ref.read(confirmedNotProtectedMinorProvider)) return;
    final viewer = ref.read(nostrSessionProvider).pubkey;
    if (viewer == null || viewer.isEmpty) return;
    final analytics = ref.read(analyticsServiceProvider);
    if (!analytics.initializedAnalyticsConsent) return;

    _viewer = viewer;
    final container = ProviderScope.containerOf(context, listen: false);
    final privacyGeneration = analytics.privacyGeneration;
    final screen = widget.screen;
    bool isCurrent() =>
        mounted &&
        identical(container.read(analyticsServiceProvider), analytics) &&
        analytics.privacyGeneration == privacyGeneration &&
        analytics.initializedAnalyticsConsent &&
        container.read(nostrSessionProvider).pubkey == viewer &&
        container.read(confirmedNotProtectedMinorProvider);

    _ranking = RankedPlaybackFeedRepository(
      source: screen.source,
      sourceRepository: screen.feedRepository,
      initialVideoId: screen.initialVideoId!,
      initialStableId: screen.initialStableId,
      feedback: analytics.recommendationFeedback,
      privacyChanges: analytics.privacyChanges,
      loadRanking: (seedVideoId) async {
        if (!isCurrent()) return const [];
        final hints = await readFeedViewerPreferenceHints(container.read);
        if (!isCurrent()) return const [];
        final page = await container
            .read(videosRepositoryProvider)
            .getVideoDiscoveryPage(
              userPubkey: viewer,
              limit: _rankingRequestLimit,
              seedVideoId: seedVideoId,
              preferredLanguages: hints.preferredLanguages,
              viewerCountry: hints.viewerCountry,
            );
        return isCurrent() ? page.videos : const [];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ranking = _ranking;
    if (ranking != null) {
      ref.listen<bool>(confirmedNotProtectedMinorProvider, (_, allowed) {
        if (!allowed) ranking.revokeRanking();
      });
      ref.listen(nostrSessionProvider.select((session) => session.pubkey), (
        _,
        viewer,
      ) {
        if (viewer != _viewer) ranking.revokeRanking();
      });
      ref.listen(
        analyticsServiceProvider,
        (_, _) => ranking.revokeRanking(),
      );
    }
    return _FullscreenFeedBody(screen: widget.screen, ranking: ranking);
  }

  @override
  void dispose() {
    final ranking = _ranking;
    if (ranking != null) {
      runDetached(
        ranking.dispose(),
        'dispose playback ranking',
        logName: 'PooledFullscreenVideoFeedScreen',
        category: LogCategory.video,
      );
    }
    super.dispose();
  }
}

/// Chooses a selected classic's playback mode once, when the route opens.
///
/// Watching the account gate instead rebuilt the route into the other mode
/// whenever Keycast's answer changed, which restarted playback at the tapped
/// classic. An adaptive route that loses eligibility moves its own queue to
/// the archive ([ClassicsPlaybackPage]); an archive route stays on the archive
/// until the viewer opens another classic.
class _SelectedClassicRoute extends ConsumerStatefulWidget {
  const _SelectedClassicRoute({
    required this.anchor,
    required this.archiveSeed,
    required this.screen,
  });

  final VideoEvent anchor;
  final List<VideoEvent> archiveSeed;
  final PooledFullscreenVideoFeedScreen screen;

  @override
  ConsumerState<_SelectedClassicRoute> createState() =>
      _SelectedClassicRouteState();
}

class _SelectedClassicRouteState extends ConsumerState<_SelectedClassicRoute> {
  late final bool _adaptive;

  @override
  void initState() {
    super.initState();
    _adaptive = ref.read(adaptiveClassicsEnabledProvider);
  }

  @override
  Widget build(BuildContext context) => ClassicsPlaybackPage(
    anchor: widget.anchor,
    archiveSeed: widget.archiveSeed,
    screen: widget.screen,
    adaptive: _adaptive,
  );
}

/// Content widget for the fullscreen video feed.
///
/// Wires feed playback hooks to dispatch BLoC events for caching and loop
/// enforcement.
@visibleForTesting
class FullscreenFeedContent extends ConsumerStatefulWidget {
  /// Creates fullscreen feed content.
  @visibleForTesting
  const FullscreenFeedContent({
    this.contextTitle,
    this.sponsorName,
    this.trafficSource = ViewTrafficSource.unknown,
    this.sourceDetail,
    this.autoOpenComments = false,
    this.focusCommentId,
    this.onPageChanged,
    this.onActiveVideoChanged,
    this.dmReplyContext,
    this.fromMessage = false,
    this.initialVideoKey,
    this.loadMoreOnEndSwipe = false,
    this.maxPlaybackDuration = AppConstants.maxFeedPlaybackDuration,
    this.onBack,
    this.isAddYoursSeries = false,
    this.bottomBarBuilder,
    this.replaceInPlaceOnAdvance = false,
    this.autoAdvance = false,
    this.startPaused = false,
    super.key,
  });

  /// Optional title for context display.
  final String? contextTitle;

  /// Already sanitized and clamped sponsor; null for non-sponsored feeds.
  final String? sponsorName;

  /// Traffic source for view event analytics.
  final ViewTrafficSource trafficSource;

  /// Additional context for the traffic source (e.g., a featured tab id).
  final String? sourceDetail;

  /// See [PooledFullscreenVideoFeedScreen.isAddYoursSeries].
  final bool isAddYoursSeries;

  /// When true, opens the comments sheet immediately after the first frame.
  ///
  /// Used when navigating from a comment/reply notification.
  final bool autoOpenComments;

  /// The comment the sheet [autoOpenComments] opens scrolls to.
  final String? focusCommentId;

  /// Called whenever the active video index changes.
  ///
  /// Used by embedded surfaces to keep the URL in sync.
  final void Function(int index)? onPageChanged;
  final void Function(VideoEvent video)? onActiveVideoChanged;

  /// Present when the reel was opened from a DM thread — drives the in-player
  /// reply/reaction bar in the body footer.
  final DmReplyContext? dmReplyContext;

  /// Whether the first clip was opened from a private message.
  final bool fromMessage;

  /// Logical identity of the opened video, for DM controls and attribution.
  final String? initialVideoKey;

  /// Whether a swipe past the last video requests another page.
  ///
  /// Each new swipe retries when a page added no playable video. With an
  /// [initialVideoKey], every other video is attributed to For You.
  final bool loadMoreOnEndSwipe;

  /// Native clip end for each video; null plays the whole file.
  final Duration? maxPlaybackDuration;

  /// Overrides the app-bar back action when the feed is embedded as a parent
  /// screen's video mode (see [PooledFullscreenVideoFeedScreen.onBack]).
  final VoidCallback? onBack;

  /// See [PooledFullscreenVideoFeedScreen.bottomBarBuilder].
  final FullscreenFeedBottomBarBuilder? bottomBarBuilder;

  /// See [PooledFullscreenVideoFeedScreen.replaceInPlaceOnAdvance].
  final bool replaceInPlaceOnAdvance;

  /// See [PooledFullscreenVideoFeedScreen.autoAdvance].
  final bool autoAdvance;

  /// See [PooledFullscreenVideoFeedScreen.startPaused].
  final bool startPaused;

  @override
  ConsumerState<FullscreenFeedContent> createState() =>
      _FullscreenFeedContentState();
}

class _FullscreenFeedContentState extends ConsumerState<FullscreenFeedContent>
    with WidgetsBindingObserver {
  late final ValueNotifier<double> _pagePosition;
  final _feedVideosKey = GlobalKey<FeedVideosState>();

  /// Whether the in-player DM reply composer is focused.
  bool _replyComposerFocused = false;

  /// Whether the inline comment composer is focused.
  bool _inlineComposerFocused = false;
  bool _requestedPageForDrag = false;

  /// Whether this screen's own inline comment or DM reply composer has focus.
  ///
  /// Pauses the reel, keeping its neighbours warm, and lets it resize for the
  /// keyboard. A keyboard opened by a modal on top, such as the share sheet's
  /// message field, must not resize the reel: re-laying out the full-screen
  /// video and overlay janks badly on older devices (Galaxy S10, #5758).
  bool get _ownComposerFocused =>
      _replyComposerFocused || _inlineComposerFocused;

  /// Emoji currently being animated by the full-screen reaction overlay (null
  /// when idle). [_reactionNonce] remounts the overlay so repeated taps replay.
  String? _reactionEmoji;
  int _reactionNonce = 0;

  /// Feed-scoped Auto playback state; exposed to descendants via
  /// `BlocProvider.value` in [build].
  late final FeedAutoAdvanceCubit _autoAdvanceCubit = FeedAutoAdvanceCubit(
    enabled: widget.autoAdvance,
  );

  /// Feed-scoped immersive (hold-to-peek and pinch-to-pin) state. Owned here
  /// so it sits above both [FeedVideos] — which raises it on a long press or a
  /// pinch — and this screen's app bar, which fades out against it.
  final FeedImmersiveCubit _immersiveCubit = FeedImmersiveCubit();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initialIndex = context.read<FullscreenFeedBloc>().state.currentIndex;
    _pagePosition = ValueNotifier<double>(initialIndex.toDouble());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pagePosition.dispose();
    unawaited(_autoAdvanceCubit.close());
    unawaited(_immersiveCubit.close());
    super.dispose();
  }

  void _handleBack(BuildContext context) {
    final onBack = widget.onBack;
    if (onBack != null) {
      onBack();
      return;
    }
    // safePop: a /video/:id deep link renders this screen with a one-entry
    // stack and no onBack, and the old `go('/')` fallback matched no route.
    context.safePop();
  }

  void _resumeAutoAdvanceAfterSwipe() => _autoAdvanceCubit.resumeAfterSwipe();

  void _moveToPage(int index) {
    final feedVideosState = _feedVideosKey.currentState;
    if (feedVideosState != null) {
      if (widget.replaceInPlaceOnAdvance) {
        feedVideosState.jumpToPage(index);
        return;
      }
      unawaited(feedVideosState.animateToPage(index));
      return;
    }
  }

  /// A move asked for from the bar under the video, such as an episode
  /// tapped in a series' strip. A player held paused plays the video it lands
  /// on, and Auto goes on from there like after a swipe.
  void _jumpFromBottomBar(int index) {
    _resumeAutoAdvanceAfterSwipe();
    unawaited(_feedVideosKey.currentState?.advanceFromUserAction(index));
  }

  FeedAutoAdvanceSnapshot _autoAdvanceSnapshot(FullscreenFeedState state) {
    return FeedAutoAdvanceSnapshot(
      currentIndex: state.currentIndex,
      itemCount: state.videos.length,
      hasMore: state.canLoadMore,
      isLoadingMore: state.isLoadingMore,
    );
  }

  /// Video IDs for which [FullscreenFeedVideoUnavailable] has already been
  /// dispatched during their current broken streak, so repeated status updates
  /// or rejected confirmations do not issue redundant HEAD probes.
  final Set<String> _dispatchedUnavailableIds = {};

  bool _isUnavailableProbeCandidate(PlaybackStatus status) =>
      status == PlaybackStatus.notFound || status == PlaybackStatus.generic;

  /// Dispatch [FullscreenFeedVideoUnavailable] for any video in the active +
  /// preload window (`currentIndex .. currentIndex + 2`) whose playback status
  /// became [PlaybackStatus.notFound] or [PlaybackStatus.generic].
  ///
  /// Inspecting preloaded upcoming items lets confirmed-unavailable videos be
  /// spliced out before the viewer swipes onto them, using only the player
  /// preload that already ran (no extra upfront requests). Including `generic`
  /// catches platform-stripped 404s (e.g. Android `TYPE_SOURCE`) while
  /// `DeadMediaFeedGuard` keeps transient failures untouched.
  void _dispatchVideoUnavailableInWindow(VideoPlaybackStatusState state) {
    // Clear any previously dispatched IDs that have since healed (or moved to
    // a non-probe status) even when outside the current + 2 window so a later
    // distinct failure is not suppressed by a stale rejected streak.
    _dispatchedUnavailableIds.removeWhere(
      (videoId) => !_isUnavailableProbeCandidate(state.statusFor(videoId)),
    );

    final bloc = context.read<FullscreenFeedBloc>();
    final videos = bloc.state.videos;
    if (videos.isEmpty) return;

    final start = bloc.state.currentIndex.clamp(0, videos.length - 1);
    final end = (start + 2).clamp(0, videos.length - 1);
    for (var i = start; i <= end; i++) {
      final video = videos[i];
      if (!_isUnavailableProbeCandidate(state.statusFor(video.id))) continue;
      if (bloc.state.removedVideoIds.contains(video.id)) continue;
      if (!_dispatchedUnavailableIds.add(video.id)) continue;
      bloc.add(FullscreenFeedVideoUnavailable(video.id));
    }
  }

  /// React to a pending skip target emitted by the BLoC after a confirmed
  /// 404. Moves the active feed to the target and acknowledges the signal so
  /// the BLoC clears it.
  Future<void> _handlePendingSkip(int nextIndex) async {
    try {
      _moveToPage(nextIndex);
    } on Exception catch (error, stackTrace) {
      Log.error(
        'FullscreenFeedContent: moveToPage failed during skip',
        name: 'FullscreenFeedContent',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (!mounted) return;
    context.read<FullscreenFeedBloc>().add(
      const FullscreenFeedSkipAcknowledged(),
    );
  }

  void _continuePendingAutoAdvance(FullscreenFeedState state) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _autoAdvanceCubit.clearPendingPaginationAdvance();
      return;
    }
    continueFeedAutoAdvanceAfterPagination(
      cubit: _autoAdvanceCubit,
      snapshot: _autoAdvanceSnapshot(state),
      animateToPage: _moveToPage,
    );
  }

  bool _onEndSwipe(ScrollNotification notification) {
    if (!widget.loadMoreOnEndSwipe ||
        notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (notification is ScrollStartNotification ||
        notification is ScrollEndNotification) {
      _requestedPageForDrag = false;
    }
    // Clamping physics reports an overscroll; bouncing physics reports a
    // scroll update beyond the end. Only user drags request another page.
    if (isFeedEndSwipe(notification) && !_requestedPageForDrag) {
      _requestedPageForDrag = _requestAtForwardBoundary();
    }
    return false;
  }

  bool _requestAtForwardBoundary() {
    final state = context.read<FullscreenFeedBloc>().state;
    if (!state.canLoadMore ||
        state.isLoadingMore ||
        state.currentIndex != state.videos.length - 1) {
      return false;
    }
    _triggerLoadMore();
    return true;
  }

  ViewTrafficSource _trafficSourceForVideo(VideoEvent video) {
    final initialVideoKey = widget.initialVideoKey;
    if (widget.loadMoreOnEndSwipe &&
        initialVideoKey != null &&
        video.feedDedupKey != initialVideoKey) {
      return ViewTrafficSource.discoveryForYou;
    }
    return widget.trafficSource;
  }

  void _clearComposerFocus() {
    if (!_replyComposerFocused && !_inlineComposerFocused) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _replyComposerFocused = false;
      _inlineComposerFocused = false;
    });
  }

  void _triggerLoadMore() {
    context.read<FullscreenFeedBloc>().add(
      const FullscreenFeedLoadMoreRequested(),
    );
  }

  /// Publish a feed-tuning signal for the active video and page forward.
  void _onTuned(FeedTuningDirection direction) {
    final bloc = context.read<FullscreenFeedBloc>();
    final video = bloc.state.currentVideo;
    if (video == null) return;
    bloc.add(
      FullscreenFeedTuningSwipeCommitted(
        videoId: video.id,
        direction: direction,
      ),
    );
    final nextIndex = bloc.state.currentIndex + 1;
    if (nextIndex < bloc.state.videos.length) {
      unawaited(_feedVideosKey.currentState?.advanceFromUserAction(nextIndex));
    }
  }

  void _showTuningSnackbar(FullscreenFeedTuningAction action) {
    final eventId = action.publishedEventId;
    showFeedTuningSnackbar(
      context,
      direction: action.direction,
      onUndo: eventId == null
          ? null
          : () => _undoTuning(eventId, action.videoId),
    );
  }

  void _undoTuning(String feedTuningEventId, String videoId) {
    // The Undo receipt lives in the app-level ScaffoldMessenger, so it can
    // fire after this screen was popped and its State unmounted — touching
    // `context` then throws a null-check on the dead element. Bail if gone.
    if (!mounted) return;
    final bloc = context.read<FullscreenFeedBloc>()
      ..add(FullscreenFeedTuningUndoRequested(feedTuningEventId));
    final videos = bloc.state.videos;
    for (var i = 0; i < videos.length; i++) {
      if (videos[i].id == videoId) {
        _moveToPage(i);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final branchSelected = AppShellBranchActivity.selectionOf(context);
    final overlay = ref.watch(overlayVisibilityProvider);
    // A root route or sheet leaves a branch route current, so branch feeds
    // also pause on the shell signals. Root feeds skip them: the pause-aware
    // push that opened one can still hold its page token while it plays.
    final branchCovered =
        branchSelected != null &&
        (ref.watch(shellObscuredProvider) || overlay.hasVisibleOverlay);
    final routeCurrent = ModalRoute.isCurrentOf(context) ?? true;
    final feedExposed =
        routeCurrent && branchSelected != false && !branchCovered;
    // A sheet keeps the pool warm while it is on screen. An opaque route
    // above that sheet also covers the feed and mutes its route's tickers.
    // A root feed can sit under the page token of the push that opened it,
    // so any open sheet keeps its neighbours.
    final sheetRetainsPlayer = branchSelected == null
        ? overlay.isBottomSheetOpen
        : overlay.shouldRetainPlayer;
    final keepNeighbours =
        ref.watch(appForegroundProvider) &&
        branchSelected != false &&
        TickerMode.valuesOf(context).enabled &&
        (sheetRetainsPlayer || (feedExposed && _ownComposerFocused));

    // Refilter the open feed when the blocklist changes broadly (block / mute
    // / account switch / identity adoption / external relay sync). This listen
    // lives in the fullscreen's OWN state — which is mounted whenever the feed
    // is visible — so it survives the launching widget unmounting on a
    // shell-route push (the same reason the `removedIdsStream` bus exists).
    // Broad changes bump `blocklistVersionProvider` but emit no granular
    // removal, so the static-snapshot routes (curated list / liked videos)
    // would otherwise keep showing a blocked author until reopened. See #5041.
    ref.listen<int>(blocklistVersionProvider, (previous, next) {
      if (previous != null && next > previous) {
        context.read<FullscreenFeedBloc>().add(
          const FullscreenFeedBlocklistChanged(),
        );
      }
    });

    // When the per-identity dead-media guard finishes initializing (or is
    // replaced on account switch), any failure dispatched while the guard was
    // still null returned FeedUnavailability.none without running a real check.
    // Attach the resolved guard eagerly so listener ordering cannot race,
    // clear the pre-guard dedupe set, and re-scan the active + preload window
    // once so still-failed videos get their confirmation.
    ref.listen(deadMediaFeedGuardProvider, (previous, next) {
      final previousGuard = previous?.asData?.value;
      final nextGuard = next.asData?.value;
      if (nextGuard != null && !identical(previousGuard, nextGuard)) {
        ref.read(feedUnavailabilityGateProvider).attachGuard(nextGuard);
        _dispatchedUnavailableIds.clear();
        _dispatchVideoUnavailableInWindow(
          context.read<VideoPlaybackStatusCubit>().state,
        );
      }
    });

    // Owned at the screen level so the inline comment composer bar at the
    // bottom of the Scaffold has a single cubit shared across page swipes —
    // re-creating it per-item would lose any in-flight publish during a
    // swipe. Keyed on the comments repository so an auth flip / account
    // switch closes the cubit and a fresh one captures the new repo
    // identity (see `rules/state_management.md`).
    final commentsRepository = ref.watch(commentsRepositoryProvider);

    // Swipe-to-tune is off by default; flip the flag on once the relay
    // allow-lists the kind and the recommendation backend ships.
    final feedTuningEnabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.feedTuning),
    );

    return BlocProvider<InlineCommentComposerCubit>(
      key: ValueKey(commentsRepository),
      create: (_) => InlineCommentComposerCubit(
        commentsRepository: commentsRepository,
        consumptionAnalytics: ref.read(consumptionAnalyticsTrackerProvider),
      ),
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _autoAdvanceCubit),
          BlocProvider.value(value: _immersiveCubit),
        ],
        child: MultiBlocListener(
          listeners: [
            // Reactions hold the viewer on each video, so turning them on
            // turns Auto off.
            if (context.read<FeedReactionsCubit?>() case final reactionsCubit?)
              BlocListener<FeedReactionsCubit, bool>(
                bloc: reactionsCubit,
                listenWhen: (previous, current) => !previous && current,
                listener: (_, _) =>
                    _autoAdvanceCubit.setEnabled(enabled: false),
              ),
            BlocListener<FullscreenFeedBloc, FullscreenFeedState>(
              listenWhen: (previous, current) =>
                  previous.currentVideo?.feedDedupKey !=
                  current.currentVideo?.feedDedupKey,
              listener: (_, _) => _clearComposerFocus(),
            ),
            BlocListener<FullscreenFeedBloc, FullscreenFeedState>(
              listenWhen: (prev, curr) =>
                  prev.videos.length != curr.videos.length ||
                  prev.isLoadingMore != curr.isLoadingMore ||
                  prev.canLoadMore != curr.canLoadMore,
              listener: (context, state) => _continuePendingAutoAdvance(state),
            ),
            // Open comments sheet once the first video is ready (notification deep-link)
            if (widget.autoOpenComments)
              BlocListener<FullscreenFeedBloc, FullscreenFeedState>(
                listenWhen: (prev, curr) =>
                    prev.currentVideo == null && curr.currentVideo != null,
                listener: (context, state) {
                  final video = state.currentVideo;
                  if (video == null) return;
                  runDetached(
                    Future<void>.sync(
                      () => CommentsScreen.show(
                        context,
                        video,
                        focusCommentId: widget.focusCommentId,
                      ),
                    ),
                    'open comments from fullscreen feed',
                    logName: 'FullscreenFeedContent',
                    category: LogCategory.video,
                  );
                },
              ),
            // Dispatch FullscreenFeedVideoUnavailable when an active or
            // preloaded video's playback status becomes notFound or generic.
            // The BLoC owns the confirm, removal, and dedupe logic — this
            // listener is the screen-level bridge that replaces the per-item
            // post-frame callback.
            BlocListener<VideoPlaybackStatusCubit, VideoPlaybackStatusState>(
              listener: (context, state) =>
                  _dispatchVideoUnavailableInWindow(state),
            ),
            // Re-scan the preload window when the active index moves so any
            // video that failed just outside the prior window is checked as
            // soon as it enters range.
            BlocListener<FullscreenFeedBloc, FullscreenFeedState>(
              listenWhen: (prev, curr) =>
                  prev.currentIndex != curr.currentIndex,
              listener: (context, _) => _dispatchVideoUnavailableInWindow(
                context.read<VideoPlaybackStatusCubit>().state,
              ),
            ),
            // Move the feed when the BLoC signals a pending skip after a
            // confirmed 404 removal.
            BlocListener<FullscreenFeedBloc, FullscreenFeedState>(
              listenWhen: (prev, curr) =>
                  prev.pendingSkipTarget != curr.pendingSkipTarget &&
                  curr.pendingSkipTarget != null,
              listener: (context, state) {
                final target = state.pendingSkipTarget;
                if (target != null) unawaited(_handlePendingSkip(target));
              },
            ),
            // Pop the route when the last visible video has been removed
            // by deletion (or, soon, block / mute). When `maybePop`
            // returns false (cold deep-link into the fullscreen with no
            // parent route in the stack), the BlocBuilder below renders
            // an explicit `emptyAfterRemoval` branch so the user is not
            // left looking at a perpetual loading spinner.
            BlocListener<FullscreenFeedBloc, FullscreenFeedState>(
              listenWhen: (prev, curr) =>
                  prev.status != curr.status &&
                  curr.status == FullscreenFeedStatus.emptyAfterRemoval,
              listener: (context, _) {
                // Embedded video mode: hand back to the parent (grid) instead
                // of popping the whole route, matching the app-bar back button.
                final onBack = widget.onBack;
                if (onBack != null) {
                  onBack();
                  return;
                }
                Navigator.of(context).maybePop();
              },
            ),
            // Show an Undo snackbar after a feed-tuning swipe commits.
            BlocListener<FullscreenFeedBloc, FullscreenFeedState>(
              listenWhen: (prev, curr) =>
                  prev.lastTuningAction != curr.lastTuningAction &&
                  curr.lastTuningAction != null,
              listener: (context, state) {
                final action = state.lastTuningAction;
                if (action != null) _showTuningSnackbar(action);
              },
            ),
          ],
          child: BlocBuilder<FullscreenFeedBloc, FullscreenFeedState>(
            builder: (context, state) {
              // The BlocListener above tries to pop on this status; when
              // it can (parent route exists) the route is gone before this
              // branch renders. When `maybePop` is a no-op, we land here
              // and show an explicit empty-state with a back button rather
              // than the loading spinner below.
              if (state.status == FullscreenFeedStatus.emptyAfterRemoval) {
                return Scaffold(
                  backgroundColor: context.vineColors.background,
                  appBar: DiVineAppBar(
                    title: widget.contextTitle ?? '',
                    showBackButton: true,
                    // The BlocListener above already tried `maybePop` and
                    // failed (otherwise we wouldn't be rendering this
                    // branch), so this back button is the only way out.
                    onBackPressed: () => _handleBack(context),
                    backgroundMode: DiVineAppBarBackgroundMode.transparent,
                    forceMaterialTransparency: true,
                  ),
                  body: Center(
                    child: Text(
                      context.l10n.fullscreenFeedRemovedMessage,
                      style: VineTheme.bodyMediumFont(
                        color: context.vineColors.primaryText,
                      ),
                    ),
                  ),
                );
              }

              // The source drained or all its videos were hidden. Keep the
              // route open so a live source or a setting change can refill it.
              if (state.status == FullscreenFeedStatus.empty) {
                return Scaffold(
                  backgroundColor: context.vineColors.background,
                  appBar: DiVineAppBar(
                    title: widget.contextTitle ?? '',
                    showBackButton: true,
                    onBackPressed: () => _handleBack(context),
                    backgroundMode: DiVineAppBarBackgroundMode.transparent,
                    forceMaterialTransparency: true,
                  ),
                  body: Semantics(
                    identifier: SemanticIds.fullscreenFeedEmpty,
                    child: state.hiddenReasons.isNotEmpty
                        ? FilteredFeedNotice(
                            reasons: state.hiddenReasons,
                            onRetry: state.canRetryHiddenVideos
                                ? () => context.read<FullscreenFeedBloc>().add(
                                    const FullscreenFeedFiltersChanged(),
                                  )
                                : null,
                          )
                        : _DrainedFeedNotice(
                            onBack: () => _handleBack(context),
                          ),
                  ),
                );
              }

              if (state.status == FullscreenFeedStatus.initial ||
                  !state.hasVideos) {
                return Scaffold(
                  backgroundColor: context.vineColors.background,
                  appBar: DiVineAppBar(
                    title: widget.contextTitle ?? '',
                    showBackButton: true,
                    onBackPressed: () => _handleBack(context),
                    backgroundMode: DiVineAppBarBackgroundMode.transparent,
                    forceMaterialTransparency: true,
                  ),
                  body: Semantics(
                    identifier: SemanticIds.fullscreenFeedLoading,
                    child: const Center(
                      child: BrandedLoadingIndicator(size: 60),
                    ),
                  ),
                );
              }

              final authService = ref.watch(authServiceProvider);
              final currentUserPubkey = authService.currentPublicKeyHex;

              // The inline comment composer bar sits at the bottom of the
              // Scaffold body (inside a Column with `Expanded(child:
              // feed)`) whenever there's an active video AND a signed-in
              // user. The bar lives in the body — NOT in
              // `Scaffold.bottomNavigationBar` — because Scaffold pins
              // bottomNavigationBar to `size.height - barHeight` and does
              // not push it above the keyboard. Putting the bar inside the
              // body lets `resizeToAvoidBottomInset` shrink the body when the
              // keyboard opens, which slides the bar up with it — which is
              // why that flag is gated on [_ownComposerFocused] (true while
              // this bar or the DM reply bar is focused). The feed's
              // MediaQuery is intentionally
              // left untouched: the home feed's overlays sit at
              // `bottom: 20 + viewPadding.bottom (= 34) = 54` above the
              // nav bar, and the fullscreen overlays use the same formula
              // so the action column / author info land at the same gap
              // above the comment bar. The bar's own `SafeArea`-style
              // padding handles the home-indicator visually.
              // While viewing the original reel opened from a DM, the private reply
              // bar is shown — the public comment composer is suppressed so a
              // private-context reply can't be mistaken for (or accidentally
              // posted as) a public comment. Public commenting is still one
              // tap away via the right-rail comment button. Matches TikTok/IG.
              final isSharedDmVideo =
                  widget.dmReplyContext != null &&
                  (widget.initialVideoKey == null ||
                      widget.initialVideoKey ==
                          state.currentVideo?.feedDedupKey);
              final bottomBarBuilder = widget.bottomBarBuilder;
              final showBottomBar =
                  bottomBarBuilder != null && state.currentVideo != null;
              final showCommentBar =
                  !isSharedDmVideo &&
                  bottomBarBuilder == null &&
                  currentUserPubkey != null &&
                  state.currentVideo != null;

              final showDmReplyBar =
                  isSharedDmVideo &&
                  currentUserPubkey != null &&
                  state.currentVideo != null;

              final appBarStyle = DiVineAppBarStyle.overMediaStyle.copyWith(
                horizontalPadding: 12,
                // With the default 48 px icon button and 12 px
                // [horizontalPadding], a 72 px leading slot leaves
                // 12 px between the back button's right edge and
                // the title text (72 − 12 − 48 = 12).
                leadingWidth: 72,
                // Figma `title/medium` token (Bricolage Grotesque
                // 800, 16 / 24 / 0.15) — overrides the default
                // [VineTheme.titleLargeFont] (22) used by the
                // shared app bar.
                titleStyle: VineTheme.titleMediumFont(
                  color: VineTheme.whiteText,
                ),
              );
              final appBar = DiVineAppBar(
                title: widget.contextTitle ?? '',
                showBackButton: true,
                onBackPressed: () => _handleBack(context),
                backgroundMode: DiVineAppBarBackgroundMode.transparent,
                forceMaterialTransparency: true,
                // This bar really does sit on the player, unlike the
                // transparent bars over themed pages, so it opts into the
                // fixed white treatment and light status-bar icons.
                systemOverlayStyle: VineTheme.statusBarStyle,
                // Stretch the back-button tap target to the full
                // leading slot. The fullscreen feed sits over playing
                // video so a small icon hit-target is easy to miss.
                expandLeadingHitArea: true,
                customActions: [
                  FeedSettingsMenu(
                    video: state.currentVideo,
                    allowAutoAdvanceWithReducedMotion:
                        widget.replaceInPlaceOnAdvance,
                    onOpenChanged: _autoAdvanceCubit.setSettingsMenuOpen,
                  ),
                ],
                style: appBarStyle,
              );

              // In wide landscape windows comments open in a panel beside the
              // reel; it wraps the app bar too, so the bar stays over the reel.
              return FeedCommentsPanelHost(
                child: Scaffold(
                  // Only resize for a keyboard that one of OUR OWN bottom
                  // composers opened (inline comment bar, DM reply bar). A
                  // keyboard owned by a modal on top — most importantly the
                  // share sheet's message field — must NOT shrink this Scaffold,
                  // because that re-lays-out the full-screen reel + overlay every
                  // keyboard frame and janks on older devices (#5758). See
                  // [_ownComposerFocused].
                  resizeToAvoidBottomInset: _ownComposerFocused,
                  // Paint the Scaffold with [VineTheme.surfaceBackground]
                  // (`#00150D`, the same green the comment bar uses).
                  // This is what shows wherever the Scaffold body leaks
                  // around its content — most importantly the strip
                  // below the soft keyboard (above the home indicator)
                  // and the device's curved-corner cutouts at the
                  // bottom edges. Keeping it green continues the comment
                  // bar's surface visually around the keyboard. The
                  // video item's own [ColoredBox] paints
                  // [VineTheme.surfaceContainerHigh] on top of this so
                  // the video area itself reads as a darker canvas.
                  backgroundColor: context.vineColors.surface,
                  // Always edge-to-edge: the video fills the screen and the
                  // (transparent) AppBar overlays it, matching the home feed.
                  // 1 × 1 / landscape / dimensions-less videos are rendered
                  // with `BoxFit.contain`, so their letterbox bars sit on
                  // the [VineTheme.surfaceContainerHigh] above — the
                  // transparent AppBar reads cleanly against that surface
                  // colour, no carve-out needed.
                  extendBodyBehindAppBar: true,
                  // Wrap the AppBar in a [TextFieldTapRegion] so taps on
                  // the back button / title / [FeedSettingsMenu] popover
                  // trigger don't dismiss the inline composer's keyboard.
                  // That lets users toggle playback (mute, captions, ...)
                  // mid-comment without losing what they're typing.
                  // [TapRegion] is independent of the gesture arena, so
                  // the back button and the More popover still fire their
                  // own handlers — only the "tap outside" unfocus
                  // callback is suppressed for taps inside this region.
                  // The popover's pill content is wrapped in its own
                  // [TextFieldTapRegion] inside [_FeedSettingsOverlay] so
                  // taps on the playback controls (which render outside
                  // this widget tree via [OverlayPortal]) are covered too.
                  // [FeedImmersiveChrome] fades the bar out while the chrome is
                  // hidden (a hold or a pinch), matching the per-item overlay
                  // below. The slot keeps its height either way, which is what
                  // the already-`extendBodyBehindAppBar` body expects.
                  appBar: PreferredSize(
                    preferredSize: appBar.preferredSize,
                    child: Semantics(
                      sortKey: const OrdinalSortKey(0),
                      child: FeedImmersiveChrome(
                        child: TextFieldTapRegion(child: appBar),
                      ),
                    ),
                  ),
                  body: StatusBarColumnSafeArea(
                    // Where the window runs its status bar down a side (the
                    // iPhone Duo's outer display), the reel ends before it,
                    // as Apple's own apps do and as the home feed does.
                    child: Stack(
                      children: [
                        Semantics(
                          sortKey: const OrdinalSortKey(2),
                          child: Column(
                            children: [
                              Expanded(
                                // Match the home feed: when the comment bar is on
                                // screen, the video carries the same rounded
                                // bottom corners as `video_feed_page.dart`, so
                                // the corners reveal the semantic nav surface (the
                                // outer color [NavRoundedShell] paints). It
                                // shares its hex (`#00150D`) with the comment
                                // bar's [VineTheme.surfaceBackground], so the
                                // rounded cutouts seam continuously into the bar.
                                child: Stack(
                                  children: [
                                    FeedTuningSwipeGate(
                                      enabled: feedTuningEnabled,
                                      onTuned: _onTuned,
                                      child: VideoTapShield(
                                        child: _MaybeRoundFeedBottom(
                                          roundCorners:
                                              showCommentBar || showBottomBar,
                                          child: NotificationListener<ScrollNotification>(
                                            onNotification: _onEndSwipe,
                                            child: _ReelBottomInset(
                                              commentBarBelow: showCommentBar,
                                              child: FeedVideos(
                                                key: _feedVideosKey,
                                                startPaused: widget.startPaused,
                                                maxPlaybackDuration:
                                                    widget.maxPlaybackDuration,
                                                isActive:
                                                    feedExposed &&
                                                    !_ownComposerFocused,
                                                releaseNeighboursWhenInactive:
                                                    !keepNeighbours,
                                                // The app bar sits over the video.
                                                showTopScrim: true,
                                                videos: state.videos,
                                                contextTitle:
                                                    widget.contextTitle,
                                                currentIndex:
                                                    state.currentIndex,
                                                scrollPhysics:
                                                    widget.loadMoreOnEndSwipe
                                                    ? const AlwaysScrollableScrollPhysics()
                                                    : null,
                                                onForwardBoundary:
                                                    widget.loadMoreOnEndSwipe &&
                                                        state.canLoadMore &&
                                                        !state.isLoadingMore
                                                    ? _requestAtForwardBoundary
                                                    : null,
                                                hasMore: state.canLoadMore,
                                                isLoadingMore:
                                                    state.isLoadingMore,
                                                trafficSource:
                                                    widget.trafficSource,
                                                messageVideoKey:
                                                    widget.fromMessage
                                                    ? widget.initialVideoKey
                                                    : null,
                                                trafficSourceForVideo:
                                                    _trafficSourceForVideo,
                                                sourceDetail:
                                                    widget.sourceDetail,
                                                isAddYoursSeries:
                                                    widget.isAddYoursSeries,
                                                replaceInPlaceOnAdvance: widget
                                                    .replaceInPlaceOnAdvance,
                                                // FullscreenFeedBloc owns
                                                // unavailability confirmation,
                                                // pruning, and skip navigation
                                                // for this surface.
                                                confirmUnavailableMedia: false,
                                                onActiveVideoChanged: (video, index) {
                                                  ref
                                                      .read(
                                                        foregroundFeedActivityGateProvider,
                                                      )
                                                      .markActive();
                                                  _resumeAutoAdvanceAfterSwipe();
                                                  context
                                                      .read<
                                                        FullscreenFeedBloc
                                                      >()
                                                      .add(
                                                        FullscreenFeedIndexChanged(
                                                          index,
                                                        ),
                                                      );
                                                  widget.onActiveVideoChanged
                                                      ?.call(video);
                                                  widget.onPageChanged?.call(
                                                    index,
                                                  );
                                                },
                                                onNearEnd: () {
                                                  if (state.canLoadMore) {
                                                    _triggerLoadMore();
                                                  }
                                                },
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 16,
                                      child: LoadingMorePill(
                                        isVisible:
                                            state.isLoadingMore &&
                                            state.currentIndex >=
                                                state.videos.length - 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (showBottomBar)
                                bottomBarBuilder(
                                  context,
                                  FullscreenFeedBottomBarState(
                                    videos: state.videos,
                                    currentIndex: state.currentIndex,
                                    jumpTo: _jumpFromBottomBar,
                                  ),
                                ),
                              if (showCommentBar)
                                HiddenBesideCommentsPanel(
                                  child: InlineCommentComposerBar(
                                    onFocusChanged: (focused) {
                                      if (mounted &&
                                          focused != _inlineComposerFocused) {
                                        setState(
                                          () =>
                                              _inlineComposerFocused = focused,
                                        );
                                      }
                                    },
                                  ),
                                ),
                              if (showDmReplyBar)
                                ReelReplyBridge(
                                  setComposerFocused: (focused) {
                                    if (mounted &&
                                        focused != _replyComposerFocused) {
                                      setState(
                                        () => _replyComposerFocused = focused,
                                      );
                                    }
                                  },
                                  playReaction: (emoji) {
                                    if (mounted) {
                                      setState(() {
                                        _reactionEmoji = emoji;
                                        _reactionNonce++;
                                      });
                                    }
                                  },
                                  child: ReelDmReplyBarHost(
                                    dmReplyContext: widget.dmReplyContext!,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Deliberately not wrapped in [FeedImmersiveChrome]: every
                        // other chrome layer fades while the chrome is hidden, but
                        // a commercial disclosure has to stay up for the whole
                        // reel. It keeps the app bar's slot height as
                        // its offset even once that bar has faded, so the pill
                        // does not jump when immersive mode toggles.
                        if (widget.sponsorName case final sponsorName?)
                          PositionedDirectional(
                            top:
                                MediaQuery.paddingOf(context).top +
                                (appBar.preferredSize.height -
                                        FullscreenSponsorDisclosure.singleLineHeight(
                                          context,
                                        )) /
                                    2,
                            start: _sponsorDisclosureStartInset(
                              context,
                              appBarStyle,
                            ),
                            end: _sponsorDisclosureEndInset(
                              context,
                              appBarStyle,
                            ),
                            child: IgnorePointer(
                              child: Semantics(
                                sortKey: const OrdinalSortKey(1),
                                child: FullscreenSponsorDisclosure(
                                  sponsorName: sponsorName,
                                ),
                              ),
                            ),
                          ),
                        // Full-screen TikTok/IG-style reaction pop, centered over
                        // the reel.
                        if (_reactionEmoji != null)
                          Positioned.fill(
                            child: ReactionOverlay(
                              key: ValueKey(_reactionNonce),
                              emoji: _reactionEmoji!,
                              onComplete: () {
                                if (mounted) {
                                  setState(() => _reactionEmoji = null);
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The source itself is empty, e.g. after unliking the last liked video.
class _DrainedFeedNotice extends StatelessWidget {
  const _DrainedFeedNotice({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n.fullscreenFeedEmptyMessage,
            textAlign: TextAlign.center,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.primaryText,
            ),
          ),
          const SizedBox(height: 16),
          DivineButton(
            label: context.l10n.commonBack,
            type: DivineButtonType.secondary,
            onPressed: onBack,
          ),
        ],
      ),
    ),
  );
}

/// Wraps the fullscreen video feed in a [NavRoundedShell] when the
/// inline comment composer bar, or a bar given in its place, is on screen,
/// so the bottom of the video carries the same rounded-corner treatment as
/// the home feed.
/// Without the bar there's nothing to seam into, so the shell is
/// skipped and the feed renders edge-to-edge.
class _MaybeRoundFeedBottom extends StatelessWidget {
  const _MaybeRoundFeedBottom({
    required this.roundCorners,
    required this.child,
  });

  final bool roundCorners;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!roundCorners) return child;
    // Inside the rounded shell, paint
    // [VineTheme.surfaceContainerHigh] (`#000A06`) — a near-black with
    // a faint green tint. That's the canvas around contain-fit videos
    // (1 × 1 classics, landscape, anything without dimensions
    // metadata) which leave letterbox bands the user can see. The
    // shell's outer colour is the semantic nav surface (the color
    // [NavRoundedShell] paints by construction); it shares its hex
    // (`#00150D`) with the comment bar's [VineTheme.surfaceBackground],
    // so the rounded bottom corners reveal a colour that seams
    // continuously into the bar.
    return NavRoundedShell(
      innerColor: context.vineColors.surfaceContainerHigh,
      child: child,
    );
  }
}

/// Takes the home indicator's inset off the reel, whose bottom bar keeps
/// clear of it.
///
/// The reel gets the inset back beside the comments panel, as far as it has
/// slid in: the comment bar folds away there, and the reel reaches the
/// window's bottom edge.
class _ReelBottomInset extends StatelessWidget {
  const _ReelBottomInset({required this.commentBarBelow, required this.child});

  final bool commentBarBelow;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final slide = CommentsPanelScope.slideOf(context);
    final media = MediaQuery.of(context);
    final removed = media.removePadding(removeBottom: true);
    return AnimatedBuilder(
      animation: slide,
      builder: (context, child) {
        final kept = commentBarBelow ? slide.value : 0.0;
        return MediaQuery(
          data: removed.copyWith(
            padding: EdgeInsets.lerp(removed.padding, media.padding, kept),
            viewPadding: EdgeInsets.lerp(
              removed.viewPadding,
              media.viewPadding,
              kept,
            ),
          ),
          child: child!,
        );
      },
      child: child,
    );
  }
}

/// Bottom-center pill shown while the fullscreen feed is fetching the
/// next page of videos and the user is already on the last item.
/// Hidden (with a short fade) otherwise so it doesn't sit on top of
/// the video chrome during normal scrolling.
@visibleForTesting
class LoadingMorePill extends StatelessWidget {
  @visibleForTesting
  const LoadingMorePill({required this.isVisible, super.key});

  final bool isVisible;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isVisible ? 1 : 0,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: VineTheme.surfaceBackground.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  // The label beside it already announces the wait.
                  TickerMode(
                    enabled: isVisible,
                    child: const SizedBox(
                      width: 16,
                      height: 16,
                      child: ExcludeSemantics(
                        child: BrandedLoadingIndicator(size: 16),
                      ),
                    ),
                  ),
                  Text(
                    context.l10n.feedLoadingMore,
                    style: VineTheme.bodyMediumFont(color: VineTheme.whiteText),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wraps the video feed so that taps on the video are *consumed*
/// while a text input on this screen has primary focus.
///
/// Without this shield, tapping outside the inline comment composer's
/// text field while the keyboard is up both (a) dismisses the
/// keyboard — the intended effect — and (b) reaches the video's
/// play / pause gesture recognizer underneath, toggling playback as
/// a side-effect of typing.
///
/// The fix is layered:
///
/// * The shield's `GestureDetector(behavior: opaque)` claims the tap
///   in the gesture arena, so the video's recognizer never sees it.
/// * Keyboard dismissal still happens because [TextField.onTapOutside]
///   is wired through [TapRegion] / `TapRegionSurface`, which reads
///   pointer events at the surface level *independent* of the
///   gesture arena — so the claim above does not prevent the
///   onTapOutside callback from firing on the inline composer.
///
/// The shield only mounts the overlay while a text input has primary
/// focus, so it's a passthrough on the steady-state feed.
@visibleForTesting
class VideoTapShield extends StatefulWidget {
  @visibleForTesting
  const VideoTapShield({required this.child, super.key});

  final Widget child;

  @override
  State<VideoTapShield> createState() => _VideoTapShieldState();
}

class _VideoTapShieldState extends State<VideoTapShield> {
  bool _textInputFocused = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocusChanged);
    // Sync initial state in case a text input is already focused
    // when this widget mounts (rare — e.g. screen recreated mid-
    // composition).
    _onFocusChanged();
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusChanged);
    super.dispose();
  }

  void _onFocusChanged() {
    if (!mounted) return;
    final focused = _primaryFocusIsTextInput();
    if (focused == _textInputFocused) return;
    setState(() => _textInputFocused = focused);
  }

  /// Mirror the check used by [KeyboardAwareTopFade] /
  /// `_primaryFocusIsTextInput` over in this file's other helpers:
  /// the primary focus is "text input" iff its FocusNode's context
  /// has an [EditableText] ancestor (the widget that actually owns
  /// the platform TextInput connection).
  static bool _primaryFocusIsTextInput() {
    final focus = FocusManager.instance.primaryFocus;
    final ctx = focus?.context;
    if (ctx == null) return false;
    return ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_textInputFocused)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // Empty handler — see class docstring. The GD's job
              // is to claim the tap so the video's play / pause
              // recognizer never sees it; keyboard dismissal is
              // delivered by the composer's onTapOutside via
              // TapRegionSurface.
              onTap: () {},
            ),
          ),
      ],
    );
  }
}

/// Wraps the right-side action column so that its top fades to
/// transparent while the soft keyboard is on screen.
///
/// When the inline comment composer pulls the keyboard up,
/// [Scaffold.resizeToAvoidBottomInset] shrinks the body and the action
/// column slides up toward the transparent app bar — the Like button
/// can end up sitting under the More popover and the back button. The
/// [ShaderMask] erases the top of the column with a [BlendMode.dstIn]
/// gradient: fully transparent through the top 20 %, then a linear
/// fade to fully opaque at the bottom edge. The mask snaps on when
/// the keyboard begins to show, and fades out linearly over 100 ms
/// the moment the keyboard begins to hide, then drops the ShaderMask
/// wrapper entirely so the steady-state feed doesn't carry a save
/// layer.
///
/// The trigger is the *direction* of `viewInsets.bottom`, not whether
/// it's zero. On iOS and Android the platform animates the keyboard
/// inset over the OS's own animation curve (~250 ms) and Flutter
/// fires [WidgetsBindingObserver.didChangeMetrics] each frame.
/// "First decrease after a steady non-zero" is the start of the hide
/// animation, "first rise from zero" is the start of the show
/// animation — that lines the column fade up with the platform
/// keyboard animation in parallel rather than running it sequentially
/// after the keyboard is already gone.
///
/// Focus alone isn't a usable signal: on macOS / desktop a text
/// input can take focus by click without the platform keyboard ever
/// appearing, so a focus-driven mask would activate when the column
/// hasn't actually slid up.
///
/// We read the inset off the [FlutterView] rather than `MediaQuery`
/// because Scaffold's `resizeToAvoidBottomInset: true` strips
/// `viewInsets.bottom` from the body's MediaQuery (the body has
/// already shrunk to avoid the keyboard, so "the body shouldn't need
/// to know").
@visibleForTesting
class KeyboardAwareTopFade extends StatefulWidget {
  @visibleForTesting
  const KeyboardAwareTopFade({required this.child, super.key});

  final Widget child;

  @override
  State<KeyboardAwareTopFade> createState() => _KeyboardAwareTopFadeState();
}

class _KeyboardAwareTopFadeState extends State<KeyboardAwareTopFade>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  /// Linear fade-out applied to the mask when the keyboard begins to
  /// hide. Picked to overlap the platform keyboard's dismiss
  /// animation (~250 ms) — the column is fully unmasked well before
  /// the keyboard finishes sliding off-screen. The fade-in is
  /// instantaneous because the AppBar collision happens immediately
  /// as the column slides up.
  static const Duration _fadeOutDuration = Duration(milliseconds: 100);

  /// Last sampled keyboard inset, used to infer the direction of
  /// change between [didChangeMetrics] frames.
  double _lastInset = 0;

  /// Whether the keyboard is currently visible (or animating in).
  /// Flips back to `false` the moment the inset starts decreasing
  /// from a non-zero value.
  bool _keyboardVisible = false;

  late final AnimationController _maskStrength;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _maskStrength = AnimationController(
      vsync: this,
      duration: _fadeOutDuration,
      value: 0,
    )..addStatusListener(_onMaskStatusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sync initial state in case the keyboard is already up when
    // this widget mounts (rare — screen recreated mid-animation).
    final inset = View.of(context).viewInsets.bottom;
    if (inset > 0 && !_keyboardVisible) {
      _lastInset = inset;
      _keyboardVisible = true;
      _maskStrength.value = 1;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _maskStrength
      ..removeStatusListener(_onMaskStatusChanged)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final inset = View.of(context).viewInsets.bottom;
    final previous = _lastInset;
    _lastInset = inset;

    if (_keyboardVisible) {
      // Already up — only react to the first decrease, which is the
      // start of the hide animation. Subsequent decreasing frames
      // during the same animation no-op.
      if (inset < previous) {
        setState(() => _keyboardVisible = false);
        _maskStrength.reverse();
      }
    } else {
      // Hidden — any rise from a lower value into the positive range
      // is the start of the show animation. Snap the mask on so the
      // column is masked by the time it finishes sliding up.
      if (inset > previous && inset > 0) {
        setState(() => _keyboardVisible = true);
        _maskStrength.value = 1;
      }
    }
  }

  void _onMaskStatusChanged(AnimationStatus status) {
    // Drop the ShaderMask wrapper once the fade-out completes so the
    // steady-state feed isn't paying for an idle save layer.
    if (status == AnimationStatus.dismissed && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_maskStrength.value == 0) return widget.child;

    return AnimatedBuilder(
      animation: _maskStrength,
      child: widget.child,
      builder: (context, child) {
        // Only the alpha matters with BlendMode.dstIn. Interpolating the
        // top stop between opaque-white (no fade) and transparent
        // (full fade) lets a single animation value drive the strength
        // of the mask without changing the gradient shape.
        final topColor = Color.lerp(
          VineTheme.whiteText,
          Colors.transparent,
          _maskStrength.value,
        )!;
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (Rect bounds) {
            return LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topColor, VineTheme.whiteText],
              stops: const [0.2, 1.0],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}
