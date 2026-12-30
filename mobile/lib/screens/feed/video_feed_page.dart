import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:feed_tuning_repository/feed_tuning_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/config/adaptive_classics.dart';
import 'package:openvine/features/creation_prompt/creation_prompt_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/social_return/following_catch_up.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart'
    show ViewTrafficSource;
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/feed_mode_persistence_provider.dart';
import 'package:openvine/providers/foreground_idle_warmup_provider.dart';
import 'package:openvine/providers/hashtag_subscription_repository_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/og_viner_cache_provider.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/providers/route_feed_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/shell_obscured_provider.dart';
import 'package:openvine/providers/startup_performance_provider.dart';
import 'package:openvine/repositories/onboarding_tutorial_feed.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/screens/feed/feed_immersive_cubit.dart';
import 'package:openvine/screens/feed/feed_mode_switch.dart';
import 'package:openvine/screens/feed/feed_people_interstitial_cubit.dart';
import 'package:openvine/screens/feed/feed_people_suggestions_host.dart';
import 'package:openvine/screens/feed/feed_tuning_snackbar.dart';
import 'package:openvine/screens/feed/home_feed_retap_cubit.dart';
import 'package:openvine/screens/feed/video_feed_page/feed_empty_widget.dart';
import 'package:openvine/screens/feed/video_feed_page/feed_error_widget.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/utils/video_nostr_enrichment.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage.dart';
import 'package:openvine/widgets/feed_tuning/feed_tuning_swipe_overlay.dart';
import 'package:openvine/widgets/nav_rounded_shell.dart';
import 'package:openvine/widgets/screen_frame_trace_scope.dart';
import 'package:openvine/widgets/video_feed_item/feed_comments_panel.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_frame.dart';
import 'package:openvine/widgets/video_feed_item/feed_videos.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

class VideoFeedPage extends ConsumerWidget {
  /// Route name for this screen.
  static const routeName = 'home';

  /// Path for this route with index.
  static const pathWithIndex = '/home/:index';

  /// Build path for a specific index.
  static String pathForIndex(int index) => RoutePaths.videoFeedForIndex(index);

  const VideoFeedPage({
    this.initialMode = FeedMode.forYou,
    this.forceInitialMode = false,
    this.initialIndex = 0,
    super.key,
  });

  /// The feed mode to start with when no source is saved.
  ///
  /// Defaults to [FeedMode.forYou], which an account in the Classics warmup
  /// replaces with Classics.
  final FeedMode initialMode;

  /// Whether [initialMode] must win over the persisted account-scoped source.
  ///
  /// Set by the campaign landing route (`/following/new`), which has to
  /// render the Following feed even when the account's saved home source is
  /// something else. A forced start never writes [initialMode] back to the
  /// stored preference.
  final bool forceInitialMode;

  /// The video index restored from the Home route or last-tab position.
  final int initialIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(divineHostFilterVersionProvider);
    final contentFilterVersion = ref.watch(contentFilterVersionProvider);
    // The version is a rebuild signal; the key holds the fact it signals,
    // because start-up retires legacy keys and notifies without a change.
    ref.watch(adultContentVerificationVersionProvider);
    final adultContentVerified = ref
        .watch(ageVerificationServiceProvider)
        .isAdultContentVerified;
    final provenanceFilterVersion = ref.watch(
      videoProvenanceFilterVersionProvider,
    );
    final seenFilteringEnabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.clientSeenFiltering),
    );
    final videosRepository = ref.watch(videosRepositoryProvider);
    final followRepository = ref.watch(followRepositoryProvider);
    final hashtagRepository = ref.watch(hashtagSubscriptionRepositoryProvider);
    final curatedListRepository = ref.watch(curatedListRepositoryProvider);
    final peopleListsRepository = ref.watch(peopleListsRepositoryProvider);
    final profileRepository = ref.watch(profileRepositoryProvider);
    ref.watch(currentAuthStateProvider);
    final authService = ref.watch(authServiceProvider);
    final viewerPubkey = authService.currentPublicKeyHex;
    final sharedPreferences = ref.watch(sharedPreferencesProvider);
    final showDivineHostedOnly = ref
        .read(divineHostFilterServiceProvider)
        .showDivineHostedOnly;

    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    final feedTuningRepository = ref.watch(feedTuningRepositoryProvider);
    final badgeRepository = ref.watch(badgeRepositoryProvider);
    final enrichmentAttemptTracker = NostrTagEnrichmentAttemptTracker();
    // Stable for the app's lifetime and follows identity changes itself, so
    // a read here cannot go stale (#9341).
    final unavailabilityGate = ref.read(feedUnavailabilityGateProvider);

    final persistence = ref
        .watch(feedModePersistenceRegistryProvider)
        .forAccount(viewerPubkey);
    final feed = RepositoryProvider<FeedModePersistenceCoordinator>.value(
      key: ValueKey((viewerPubkey, sharedPreferences)),
      value: persistence,
      child: MultiBlocProvider(
        key: ValueKey((
          'video-feed',
          // Home captures its loader at construction. Replace it when this
          // filter changes so loads use the repository with the new policy.
          seenFilteringEnabled,
          hashtagRepository,
          badgeRepository,
          showDivineHostedOnly,
          contentFilterVersion,
          adultContentVerified,
          provenanceFilterVersion,
          curatedListRepository,
          peopleListsRepository,
          viewerPubkey,
        )),
        providers: [
          if (creationPromptEnabled &&
              viewerPubkey != null &&
              viewerPubkey.isNotEmpty)
            BlocProvider(
              create: (_) => CreationPromptCubit(
                preferences: sharedPreferences,
                owner: viewerPubkey,
                progress: ref
                    .read(classicsWarmupWriterProvider(viewerPubkey))
                    .progress,
                watchDraft: (id) {
                  final storage = ref.read(draftStorageServiceProvider);
                  if (storage.ownerPubkey != viewerPubkey) {
                    return const Stream<bool>.empty();
                  }
                  return storage.watchEditableDraft(id);
                },
              ),
            ),
          BlocProvider(
            create: (context) {
              final starterFeed = createOnboardingStarterFeed(
                videosRepository: () => ref.context.mounted
                    ? ref.read(videosRepositoryProvider)
                    : videosRepository,
                preferences: sharedPreferences,
                viewerPubkey: viewerPubkey,
              );
              return VideoFeedBloc(
                videosRepository: videosRepository,
                decorateClassicPage: starterFeed.prepare,
                isStarterClassic: starterFeed.isStarterClassic,
                classicsWarmupProgress: viewerPubkey == null
                    ? null
                    : ref
                          .read(classicsWarmupWriterProvider(viewerPubkey))
                          .progress,
                removedIdsStream: videosRepository.removedVideoIds,
                replacedVideosStream: videosRepository.replacedVideos,
                removalRepositoryStream: ref.read(
                  videosRepositoryIdentityStreamProvider,
                ),
                unavailableFilter: unavailabilityGate.isVideoBroken,
                unavailableVideoIds: unavailabilityGate.markedVideoIds,
                classicSession:
                    adaptiveClassicsEnabled &&
                        ref.read(adaptiveClassicsEnabledProvider)
                    ? _homeClassicSession(
                        ref,
                        viewerPubkey,
                        isUnavailable: unavailabilityGate.isVideoBroken,
                        decoratePage: starterFeed.prepare,
                        isProtectedPrefix: starterFeed.isStarterClassic,
                      )
                    : null,
                createClassicSession: adaptiveClassicsEnabled
                    ? () => ref.context.mounted
                          ? _homeClassicSession(
                              ref,
                              viewerPubkey,
                              isUnavailable: unavailabilityGate.isVideoBroken,
                              decoratePage: starterFeed.prepare,
                              isProtectedPrefix: starterFeed.isStarterClassic,
                            )
                          : null
                    : null,
                adaptiveClassicsEnabledStream: adaptiveClassicsEnabled
                    ? ref.read(adaptiveClassicsEnabledStreamProvider)
                    : null,
                isAdaptiveClassicsAllowed: adaptiveClassicsEnabled
                    ? () =>
                          ref.context.mounted &&
                          ref.read(adaptiveClassicsEnabledProvider)
                    : null,
                followRepository: followRepository,
                curatedListRepository: curatedListRepository,
                hashtagSubscriptionRepository: hashtagRepository,
                peopleListsRepository: peopleListsRepository,
                profileRepository: profileRepository,
                contentBlocklistRepository: blocklistRepository,
                userPubkey: viewerPubkey,
                sharedPreferences: sharedPreferences,
                persistenceCoordinator: context
                    .read<FeedModePersistenceCoordinator>(),
                feedTracker: ref.read(feedPerformanceTrackerProvider),
                feedTuningRepository: feedTuningRepository,
                badgeAuthors: badgeRepository.loadSubscribedHolders,
                badgeSubscriptionChanges: badgeRepository.subscriptionChanges,
                enrichVideos: (videos) => enrichVideosWithNostrTags(
                  videos,
                  nostrService: ref.read(nostrServiceProvider),
                  callerName: 'VideoFeedBloc',
                  attemptTracker: enrichmentAttemptTracker,
                ),
              )..add(
                VideoFeedStarted(
                  mode: initialMode,
                  forceMode: forceInitialMode,
                ),
              );
            },
          ),
          BlocProvider(
            create: (_) => VideoPlaybackStatusCubit(
              canAutoAuthorizeAgeRestrictedMedia: () => ref
                  .read(mediaAuthInterceptorProvider)
                  .canAutoAuthorizeAdultMedia(),
            ),
          ),
        ],
        child: VideoFeedView(initialIndex: initialIndex),
      ),
    );
    // Above the keyed providers, so a filter change, which replaces the
    // feed's blocs, does not split the visit.
    return ScreenFrameTraceScope(screen: .homeFeed, child: feed);
  }
}

@visibleForTesting
class VideoFeedView extends ConsumerStatefulWidget {
  const VideoFeedView({this.initialIndex = 0, super.key});

  /// The video index to show when the feed first mounts.
  final int initialIndex;

  @override
  ConsumerState<VideoFeedView> createState() => _VideoFeedViewState();
}

class _VideoFeedViewState extends ConsumerState<VideoFeedView>
    with WidgetsBindingObserver {
  /// Tracks whether the new native player feed should be active.
  ///
  /// Drives [FeedVideos] pause/resume on tab switches, route pushes, and
  /// overlay open/close. Kept in sync by [_syncFeedActive].
  bool _isNewFeedActive = true;
  bool _isPeopleCardVisible = false;

  /// Guards so the UI-ready startup milestone fires only once. Video
  /// readiness comes from the first rendered frame instead
  /// (`FeedPlaybackPerformance`), because [FeedVideos.onActiveVideoChanged]
  /// does not fire for the initial page.
  bool _hasMarkedUIReady = false;

  /// Whether the app has actually been backgrounded since the last resume.
  ///
  /// The launch `resumed` lifecycle event would otherwise trigger an
  /// auto-refresh that wipes the just-served cached feed and resets the
  /// resume index back to the first video. Only a genuine background →
  /// foreground transition should auto-refresh.
  bool _wasBackgrounded = false;

  /// Tracks the current fractional page position for scroll-driven overlay opacity.
  late final ValueNotifier<double> _pagePosition;

  /// Tracks the active Home video without forcing route updates while swiping.
  late int _currentIndex;

  // Own the cutoff above the transient feed loading and empty states.
  late final _followingVisits = FollowingVisits(
    ref.read(sharedPreferencesProvider),
  );

  final _feedVideosKey = GlobalKey<FeedVideosState>();
  int? _pendingTuningAutoAdvanceIndex;

  /// Feed-scoped Auto playback state. Owned by this state so tests can drive
  /// the screen without also wiring the cubit externally; exposed to children
  /// via `BlocProvider.value` in [build] so the rail control and feed items
  /// can observe/read it.
  final FeedAutoAdvanceCubit _autoAdvanceCubit = FeedAutoAdvanceCubit();

  /// Feed-scoped immersive (hold-to-peek and pinch-to-pin) state. Owned here
  /// so it sits above both [FeedVideos] — which raises it on a long press or a
  /// pinch — and [FeedModeSwitch], which fades out against it.
  final FeedImmersiveCubit _immersiveCubit = FeedImmersiveCubit();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex < 0 ? 0 : widget.initialIndex;
    _pagePosition = ValueNotifier<double>(_currentIndex.toDouble());
    WidgetsBinding.instance.addObserver(this);
    // Seed playback from the current signals once mounted, in case this view is
    // first built on a non-home route (e.g. a deep link) where no later change
    // fires the [build] listeners. Deferred so the providers can resolve.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncFeedActive();
      if (!mounted) return;
      if (socialPreview) {
        final owner = ref.read(nostrSessionProvider).signedInPubkey;
        if (owner != null) {
          runDetached(
            _followingVisits.clearOtherAccounts(owner),
            'clear old Following visit',
            logName: 'VideoFeedView',
            category: LogCategory.ui,
          );
        }
      }
      final initialVideos = context.read<VideoFeedBloc>().state.videos;
      if (initialVideos.isNotEmpty) {
        runDetached(
          ref.read(ogVinerCacheServiceProvider).learnFromVideos(initialVideos),
          'learn OG Viners from initial home feed',
          logName: 'VideoFeedView',
          category: LogCategory.ui,
        );
      }
    });
  }

  int _clampIndexForItemCount(int index, int itemCount) {
    if (itemCount == 0) return 0;
    return index.clamp(0, itemCount - 1);
  }

  @override
  void dispose() {
    _pagePosition.dispose();
    unawaited(_autoAdvanceCubit.close());
    unawaited(_immersiveCubit.close());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasBackgrounded = true;
      // A hold in progress ends here whether or not the platform delivers a
      // pointer cancel. Without this, a touch lost to backgrounding leaves
      // the item's pointer set non-empty, and that item can never lower the
      // flag again — the header and app bar would stay hidden for the life
      // of the page.
      _immersiveCubit.exit();
      return;
    }
    // Only auto-refresh on a genuine background → foreground transition. The
    // spurious `resumed` event during cold start must not fire, or it would
    // wipe the just-served cached feed and reset the resume index.
    if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      if (creationPromptEnabled) {
        context.read<CreationPromptCubit?>()?.refreshReminder();
      }
      context.read<VideoFeedBloc>().add(const VideoFeedAutoRefreshRequested());
    }
  }

  void _resumeAutoAdvanceAfterSwipe() => _autoAdvanceCubit.resumeAfterSwipe();

  bool _hiddenForCatchUp(String viewer, VideoEvent video) {
    if (ref.read(nostrSessionProvider).signedInPubkey != viewer) return true;
    final repository = ref.read(videosRepositoryProvider);
    return repository.isBlockedOrSourceHidden(video) ||
        repository.isVideoKnownDeleted(video);
  }

  void _animateToPage(int index) {
    final feedVideosState = _feedVideosKey.currentState;
    if (feedVideosState != null) {
      unawaited(feedVideosState.animateToPage(index));
    }
  }

  /// Publish a feed-tuning signal for the active home-feed video and page
  /// forward.
  void _onTuned(FeedTuningDirection direction) {
    final bloc = context.read<VideoFeedBloc>();
    final videos = bloc.state.videos;
    if (_currentIndex < 0 || _currentIndex >= videos.length) return;
    final video = videos[_currentIndex];

    bloc.add(
      VideoFeedTuningSwipeCommitted(videoId: video.id, direction: direction),
    );

    final nextIndex = _currentIndex + 1;
    if (nextIndex < videos.length) {
      _pendingTuningAutoAdvanceIndex = nextIndex;
      unawaited(_feedVideosKey.currentState?.advanceFromUserAction(nextIndex));
    }
  }

  void _showTuningSnackbar(VideoFeedTuningAction action) {
    final eventId = action.publishedEventId;
    showFeedTuningSnackbar(
      context,
      direction: action.direction,
      onUndo: eventId == null
          ? null
          : () => _undoTuning(eventId, action.videoId),
    );
  }

  void _dismissTuningSnackbar() {
    ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
  }

  void _undoTuning(String feedTuningEventId, String videoId) {
    // The Undo receipt lives in the app-level ScaffoldMessenger, so it can
    // fire after this screen was popped and its State unmounted — touching
    // `context` then throws a null-check on the dead element. Bail if gone.
    if (!mounted) return;
    final bloc = context.read<VideoFeedBloc>()
      ..add(VideoFeedTuningUndoRequested(feedTuningEventId));
    final videos = bloc.state.videos;
    for (var i = 0; i < videos.length; i++) {
      if (videos[i].id == videoId) {
        _animateToPage(i);
        return;
      }
    }
  }

  /// Recomputes whether the home feed should be playing and updates
  /// [_isNewFeedActive] if it changed. The feed is active only when the home
  /// route is current, nothing is pushed over the shell, and no overlay is
  /// open. See the listeners in [build] for the rationale.
  void _syncFeedActive() {
    if (!mounted) return;
    // Home is the first bottom-nav branch (index 0). Use the authoritative
    // active-branch index (set by AppShell from navigationShell) rather than
    // the URL-derived route: the latter can lag on web for StatefulShellRoute
    // branch switches, which left the feed playing on other tabs there.
    final isHomeRoute = ref.read(activeBranchIndexProvider) == 0;
    final isObscured = ref.read(shellObscuredProvider);
    final hasOverlay = ref.read(overlayVisibilityProvider).hasVisibleOverlay;

    context.read<VideoFeedBloc>().add(
      VideoFeedVisibilityChanged(isHomeRoute && !isObscured),
    );
    final shouldBeActive = isHomeRoute && !isObscured && !hasOverlay;
    if (shouldBeActive == _isNewFeedActive) return;
    if (creationPromptEnabled && shouldBeActive) {
      context.read<CreationPromptCubit?>()?.refreshReminder();
    }
    setState(() => _isNewFeedActive = shouldBeActive);
  }

  @override
  Widget build(BuildContext context) {
    // The home feed plays only while it is the visible top-level screen: the
    // home route is current, no full-screen route covers the shell, and no
    // overlay (page/bottom sheet) is open. Each signal lives in its own
    // provider, so re-evaluate playback whenever any of them changes. Some
    // pushed routes keep this widget mounted, so playback must follow these
    // signals instead of assuming disposal handles every transition.
    //
    // Uses activeBranchIndexProvider (the authoritative active tab from
    // navigationShell), NOT pageContextProvider: inside the StatefulShellRoute
    // home branch the latter is scoped to "home" and never flips when the tab
    // is backgrounded, and the URL-derived route can lag on web — both would
    // leave the feed playing on other tabs. [shellObscuredProvider] — driven by
    // AppShell's RouteAware subscription to the root navigator — covers the
    // orthogonal case where a full-screen route covers the shell (e.g. profile
    // → fullscreen video → pop back to profile), which the active tab alone
    // cannot detect.
    ref.listen(activeBranchIndexProvider, (previous, current) {
      if (socialPreview && current != 0) _followingVisits.leave();
      _syncFeedActive();
      if (previous != null &&
          previous != 0 &&
          current == 0 &&
          !ref.read(shellObscuredProvider)) {
        context.read<VideoFeedBloc>().add(
          const VideoFeedAutoRefreshRequested.homeTabReturn(),
        );
      }
    });
    ref.listen(shellObscuredProvider, (_, _) => _syncFeedActive());
    ref.listen(overlayVisibilityProvider, (_, _) => _syncFeedActive());

    // Refresh feed when blocklist changes (block from profile, DM, or relay).
    ref.listen(blocklistVersionProvider, (previous, current) {
      if (previous != null && current > previous) {
        context.read<VideoFeedBloc>().add(const VideoFeedBlocklistChanged());
      }
    });

    // Comments/Share bottom sheets pause the current player but keep the
    // neighbours and disk prefetch warm for instant resume
    // ([OverlayVisibilityState.shouldRetainPlayer]). Only a real backgrounding
    // — tab switch, pushed route, or a full-screen page overlay — releases the
    // off-screen players. Watched (not read) so the flag stays coherent with
    // the overlay state across rebuilds.
    final overlayVisibility = ref.watch(overlayVisibilityProvider);
    final shouldRetainPlayer = overlayVisibility.shouldRetainPlayer;
    final isHomeTab = ref.watch(
      activeBranchIndexProvider.select((index) => index == 0),
    );
    final isShellObscured = ref.watch(shellObscuredProvider);
    // The root navigator reports a comments/share sheet as obscuring the
    // shell too. Its underlying video still needs to repaint on foreground.
    final isSurfaceVisible =
        isHomeTab &&
        !overlayVisibility.isPageOpen &&
        (!isShellObscured || shouldRetainPlayer);
    final feedTuningEnabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.feedTuning),
    );
    final retapCubit = _maybeRetapCubit(context);
    // The desktop layout shows the feed's loop on a stage beside a panel for
    // its details and comments, under a bar of its own.
    final desktopLayout = DesktopLayoutScope.isActiveOf(context);
    final desktopEnabled =
        desktopLayout ||
        (isDesktopLayoutPlatform &&
            ref.watch(isFeatureEnabledProvider(FeatureFlag.desktopLayout)));
    final viewer = (desktopEnabled || socialPreview)
        ? ref.watch(nostrSessionProvider.select((s) => s.signedInPubkey))
        : null;
    Widget onStage(
      Widget body, {
      bool canPage = false,
      bool suspended = false,
    }) => DesktopStage(
      key: ValueKey(viewer),
      suspended: suspended,
      topBar: const DesktopStageTopBar(),
      onPreviousVideo: canPage
          ? () => _feedVideosKey.currentState?.showPreviousVideo()
          : null,
      onNextVideo: canPage
          ? () => _feedVideosKey.currentState?.showNextVideo()
          : null,
      feed: body,
    );

    final content = AnnotatedRegion<SystemUiOverlayStyle>(
      // Video runs full-bleed under the status bar here, so its icons stay
      // light in both appearance modes — the app-level style in main.dart
      // follows the palette and would turn them dark on a light theme.
      value: VineTheme.statusBarStyle,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _autoAdvanceCubit),
          BlocProvider.value(value: _immersiveCubit),
        ],
        child: NavRoundedShell(
          innerColor: context.vineColors.background,
          child: MultiBlocListener(
            listeners: [
              // Refresh and scroll to top when the user re-taps the home tab
              // while already on it (TikTok-style). VineBottomNav flips the
              // cubit to refreshing; [_onHomeRetap] settles it again. Skipped
              // when no cubit is provided (direct construction in tests).
              if (retapCubit != null)
                BlocListener<HomeFeedRetapCubit, HomeFeedRetapState>(
                  bloc: retapCubit,
                  listenWhen: (previous, current) =>
                      !previous.isRefreshing && current.isRefreshing,
                  listener: (context, _) => _onHomeRetap(context, retapCubit),
                ),
              // Reactions hold the viewer on each video, so turning them on
              // turns Auto off. Listens here rather than in [FeedVideos]
              // because Auto outlives it: the empty and error states offer
              // the toggles with no feed mounted.
              if (context.read<FeedReactionsCubit?>()
                  case final reactionsCubit?)
                BlocListener<FeedReactionsCubit, bool>(
                  bloc: reactionsCubit,
                  listenWhen: (previous, current) => !previous && current,
                  listener: (_, _) =>
                      _autoAdvanceCubit.setEnabled(enabled: false),
                ),
              BlocListener<VideoFeedBloc, VideoFeedBlocState>(
                listenWhen: (previous, current) =>
                    current.source.type ==
                        VideoFeedSourceType.subscribedHashtag &&
                    current.videos.isNotEmpty &&
                    current.status == VideoFeedStatus.failure &&
                    previous.status != VideoFeedStatus.failure,
                listener: (context, state) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.l10n.feedFailedToLoadVideos),
                      action: SnackBarAction(
                        label: context.l10n.commonRetry,
                        onPressed: () {
                          // The snackbar outlives this view in the app-level
                          // ScaffoldMessenger, so Retry can fire after unmount.
                          if (!context.mounted) return;
                          context.read<VideoFeedBloc>().add(
                            const VideoFeedRefreshRequested(),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
              // Reset page position when mode changes.
              BlocListener<VideoFeedBloc, VideoFeedBlocState>(
                listenWhen: (previous, current) =>
                    previous.source != current.source,
                listener: (_, state) {
                  _isPeopleCardVisible = false;
                  if (state.source.type == VideoFeedSourceType.following &&
                      ref.read(
                        isFeatureEnabledProvider(FeatureFlag.findPeople),
                      )) {
                    ref.read(peopleDiscoveryFollowingVisitRecorderProvider)();
                  }
                  _currentIndex = 0;
                  _pagePosition.value = 0;
                  ref
                      .read(lastTabPositionProvider.notifier)
                      .recordPosition(RouteType.home, 0);
                },
              ),
              // Seed the page position from the BLoC's restored index (cold-start
              // resume / mode switch). Runs before the builder, so [FeedVideos]
              // mounts at the right page. Echoes of the user's own swipe are
              // ignored because [_currentIndex] already matches.
              BlocListener<VideoFeedBloc, VideoFeedBlocState>(
                listenWhen: (previous, current) =>
                    previous.currentIndex != current.currentIndex,
                listener: (_, state) {
                  if (state.currentIndex == _currentIndex) return;
                  _currentIndex = state.currentIndex;
                  _pagePosition.value = state.currentIndex.toDouble();
                },
              ),
              if (socialPreview)
                BlocListener<VideoFeedBloc, VideoFeedBlocState>(
                  listenWhen: (previous, current) =>
                      previous.source.type == VideoFeedSourceType.following &&
                      current.source.type != VideoFeedSourceType.following,
                  listener: (_, _) => _followingVisits.leave(),
                ),
              // Mark UI ready when videos first become available.
              BlocListener<VideoFeedBloc, VideoFeedBlocState>(
                listenWhen: (previous, current) =>
                    !previous.isLoaded &&
                    current.isLoaded &&
                    current.videos.isNotEmpty,
                listener: (_, _) {
                  if (!_hasMarkedUIReady) {
                    _hasMarkedUIReady = true;
                    ref.read(startupPerformanceServiceProvider).markUIReady();
                  }
                },
              ),
              BlocListener<VideoFeedBloc, VideoFeedBlocState>(
                listenWhen: (previous, current) =>
                    previous.videos != current.videos,
                listener: (_, state) => runDetached(
                  ref
                      .read(ogVinerCacheServiceProvider)
                      .learnFromVideos(state.videos),
                  'learn OG Viners from home feed',
                  logName: 'VideoFeedView',
                  category: LogCategory.ui,
                ),
              ),
              BlocListener<VideoFeedBloc, VideoFeedBlocState>(
                listenWhen: (previous, current) =>
                    previous.lastTuningAction != current.lastTuningAction &&
                    current.lastTuningAction != null,
                listener: (context, state) {
                  final action = state.lastTuningAction;
                  if (action != null) _showTuningSnackbar(action);
                },
              ),
            ],
            child: BlocBuilder<VideoFeedBloc, VideoFeedBlocState>(
              // The builder renders from the widget's own [_currentIndex], never
              // [state.currentIndex], so a per-swipe index emit must not rebuild
              // the whole feed. Operation ordering snapshots do not change
              // presentation either. Rebuild only when a rendered field changes.
              buildWhen: (previous, current) =>
                  current !=
                  previous.copyWith(
                    currentIndex: current.currentIndex,
                    coordination: current.coordination,
                  ),
              builder: (context, state) {
                final itemCount = state.videos.length;
                final isForYou =
                    state.source.type == VideoFeedSourceType.forYou;
                final clampedIndex = _clampIndexForItemCount(
                  _currentIndex,
                  itemCount,
                );
                if (clampedIndex != _currentIndex) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    if (_currentIndex >= 0 && _currentIndex < itemCount) return;
                    final normalized = _clampIndexForItemCount(
                      _currentIndex,
                      itemCount,
                    );
                    if (_currentIndex == normalized) return;
                    _currentIndex = normalized;
                    _pagePosition.value = normalized.toDouble();
                    ref
                        .read(lastTabPositionProvider.notifier)
                        .recordPosition(RouteType.home, normalized);
                  });
                }

                // Loading state (including initial state before first load)
                final keepHashtagVideos =
                    state.source.type ==
                        VideoFeedSourceType.subscribedHashtag &&
                    state.videos.isNotEmpty;
                if (state.isLoading && !keepHashtagVideos) {
                  const loading = Center(child: BrandedLoadingIndicator());
                  return desktopLayout ? onStage(loading) : loading;
                }

                // Error state
                if (state.status == VideoFeedStatus.failure &&
                    !keepHashtagVideos) {
                  final error = FeedErrorWidget(
                    onRetry: () => _refreshFeed(context),
                  );
                  if (desktopLayout) return onStage(error);
                  return Stack(children: [error, const FeedModeSwitch()]);
                }

                // Empty state
                if (state.isEmpty) {
                  final canContinueEmptyFeed =
                      (isForYou ||
                          state.source.type == VideoFeedSourceType.newVideos) &&
                      state.hasMore &&
                      state.paginationCursor != null;
                  final Widget empty =
                      canContinueEmptyFeed && state.isLoadingMore
                      ? const Center(child: BrandedLoadingIndicator())
                      : FeedEmptyWidget(
                          state: state,
                          onRetry: canContinueEmptyFeed
                              ? () => context.read<VideoFeedBloc>().add(
                                  const VideoFeedLoadMoreRequested(),
                                )
                              : state.hiddenReasons.isNotEmpty
                              ? () => _refreshFeed(context)
                              : null,
                          onSettingsClosed: state.hiddenReasons.isNotEmpty
                              ? () => _refreshFeed(context)
                              : null,
                        );
                  if (desktopLayout) return onStage(empty);
                  return Stack(children: [empty, const FeedModeSwitch()]);
                }

                // Pull-to-refresh: a [RefreshIndicator] wraps the feed and
                // listens for overscroll notifications from the inner
                // [PageView]. The default predicate (depth == 0) restricts the
                // gesture to the outermost scrollable, so inner overlay
                // scrollables can't trigger a refresh.
                // The video overlay positions its author block and action
                // column against `viewPadding.bottom`.
                // [_KeyboardStableBottomInset] holds that inset steady while the
                // share sheet's keyboard is open, so the overlay does not slide
                // when the keyboard closes (#5758 follow-up).
                //
                // In wide landscape windows comments open in a panel beside
                // the feed. It wraps the refresh indicator, so a scroll in the
                // panel never pulls the feed to refresh, and the mode switch,
                // so the feed's top bar stays over the feed.
                final peopleBoundary =
                    state.source.type == VideoFeedSourceType.forYou &&
                        state.videos.firstOrNull?.homePlacement?.cold == true
                    ? 5
                    : FeedPeopleInterstitialCubit.insertBeforeIndex;
                Widget feedVideos({
                  required bool staged,
                }) => FeedTuningSwipeGate(
                  enabled: feedTuningEnabled && !_isPeopleCardVisible,
                  onTuned: _onTuned,
                  child: FeedPeopleSuggestionsHost(
                    boundary: peopleBoundary,
                    sessionKey: (
                      state.source,
                      state.feedSessionRevision,
                    ),
                    currentVideoIndex: () => _currentIndex,
                    isFeedActive: _isNewFeedActive,
                    onContinue: (index) => unawaited(
                      _feedVideosKey.currentState?.advanceFromUserAction(
                            index,
                          ) ??
                          Future<void>.value(),
                    ),
                    builder: (context, peopleSlot) => FeedVideos(
                      key: _feedVideosKey,
                      interstitialIndex: peopleSlot.index,
                      interstitialBuilder: peopleSlot.builder,
                      onInterstitialChanged: (visible) {
                        peopleSlot.onVisibilityChanged?.call(visible);
                        if (mounted && _isPeopleCardVisible != visible) {
                          setState(
                            () => _isPeopleCardVisible = visible,
                          );
                        }
                      },
                      videos: state.videos,
                      contextTitle: state.feedContextTitle,
                      currentIndex: clampedIndex,
                      isActive: _isNewFeedActive,
                      stageStyle: staged ? const FeedStageStyle() : null,
                      // The home feed stays mounted across tab switches and
                      // pushed routes (StatefulShellRoute keep-alive), so
                      // release the off-screen neighbour players and pause
                      // disk prefetch while it is backgrounded. Bottom sheets
                      // (comments/share) only pause the current player — they
                      // keep neighbours and prefetch warm via
                      // shouldRetainPlayer.
                      releaseNeighboursWhenInactive: !shouldRetainPlayer,
                      hasMore: state.hasMore,
                      isLoadingMore: state.isLoadingMore,
                      prefetchOnMount: isForYou,
                      loadMoreOnEndSwipe:
                          isForYou ||
                          state.source.type == VideoFeedSourceType.classic,
                      trafficSource: ViewTrafficSource.home,
                      // Every feed mode renders through this one page and
                      // reports source=home, so without this detail the
                      // For You, following, list, new and classic feeds
                      // are indistinguishable in view_traffic_sources.
                      sourceDetail: state.source.type.analyticsTag,
                      feedSessionRevision: state.feedSessionRevision,
                      onPlaybackSwipe: (id, index, watched) {
                        if (state.source.type == VideoFeedSourceType.forYou &&
                            state.videos
                                    .elementAtOrNull(index)
                                    ?.homePlacement
                                    ?.cold ==
                                true) {
                          final bloc = context.read<VideoFeedBloc>();
                          final video = state.videos[index];
                          unawaited(
                            ref
                                .read(likesRepositoryProvider)
                                .isLikedResolvingCoordinate(
                                  eventId: id,
                                  addressableId: video.addressableId,
                                )
                                .onError((_, _) => false)
                                .then((liked) {
                                  if (mounted &&
                                      !bloc.isClosed &&
                                      bloc.state.feedSessionRevision ==
                                          state.feedSessionRevision) {
                                    bloc.add(
                                      VideoFeedSwipeMeasured(
                                        id,
                                        index,
                                        watched,
                                        liked: liked,
                                      ),
                                    );
                                  }
                                }),
                          );
                        }
                      },
                      onActiveVideoChanged: (_, index) {
                        peopleSlot.onVideoChanged?.call(index);
                        final isTuningAutoAdvance =
                            _pendingTuningAutoAdvanceIndex == index;
                        _pendingTuningAutoAdvanceIndex = null;
                        if (!isTuningAutoAdvance) {
                          _dismissTuningSnackbar();
                        }
                        ref
                            .read(foregroundFeedActivityGateProvider)
                            .markActive();
                        _currentIndex = index;
                        context.read<VideoFeedBloc>().add(
                          VideoFeedActiveIndexChanged(index),
                        );
                        ref
                            .read(lastTabPositionProvider.notifier)
                            .recordPosition(RouteType.home, index);
                        _resumeAutoAdvanceAfterSwipe();
                      },
                      onNearEnd: () {
                        if (state.hasMore) {
                          context.read<VideoFeedBloc>().add(
                            const VideoFeedLoadMoreRequested(),
                          );
                        }
                      },
                    ),
                  ),
                );
                Widget refresh(Widget child) => RefreshIndicator(
                  color: VineTheme.onPrimary,
                  backgroundColor: VineTheme.vineGreen,
                  onRefresh: () => _refreshFeed(context),
                  child: child,
                );
                final compact = refresh(
                  _KeyboardStableBottomInset(
                    child: Stack(
                      children: [
                        feedVideos(staged: false),
                        FeedModeSwitch(
                          catchUp:
                              socialPreview &&
                                  viewer != null &&
                                  isHomeTab &&
                                  (!isShellObscured ||
                                      overlayVisibility.hasVisibleOverlay) &&
                                  state.source.type ==
                                      VideoFeedSourceType.following
                              ? FollowingCatchUp(
                                  owner: viewer,
                                  visits: _followingVisits,
                                  hidden: (video) =>
                                      _hiddenForCatchUp(viewer, video),
                                  open: _animateToPage,
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                );
                return FeedCommentsPanelHost(
                  key: ValueKey(viewer),
                  layoutWhenClosed: desktopLayout
                      ? onStage(
                          refresh(feedVideos(staged: true)),
                          canPage: true,
                        )
                      : null,
                  child: desktopEnabled
                      ? onStage(compact, suspended: true)
                      : compact,
                );
              },
            ),
          ),
        ),
      ),
    );

    return FeedSurfaceVisibility(isVisible: isSurfaceVisible, child: content);
  }

  /// Nearest [HomeFeedRetapCubit], or null when the view is constructed
  /// without one (e.g. widget tests pumping [VideoFeedView] directly). In
  /// the app the cubit is provided above `AppShell` — see `shell.dart`.
  ///
  /// The nullable lookup returns null instead of throwing when no provider
  /// is found, so no try/catch is needed.
  HomeFeedRetapCubit? _maybeRetapCubit(BuildContext context) =>
      context.read<HomeFeedRetapCubit?>();

  /// Handles a home-tab retap: refreshes the feed, scrolls back to the top,
  /// and announces the result to screen readers.
  ///
  /// [HomeFeedRetapCubit.completeRefresh] runs in `finally` on the captured
  /// cubit — not through [BuildContext] — so the nav spinner always settles
  /// even when this view unmounts mid-refresh (the cubit outlives this view
  /// and would otherwise stay `refreshing` forever).
  Future<void> _onHomeRetap(
    BuildContext context,
    HomeFeedRetapCubit retapCubit,
  ) async {
    try {
      final status = await _refreshFeed(context);
      if (!context.mounted) return;
      await _feedVideosKey.currentState?.animateToPage(0);
      if (!context.mounted) return;
      // Only announce success. A failed refresh settles on
      // [VideoFeedStatus.failure] too, and announcing "Feed refreshed" then
      // would mislead screen-reader users — the visible failure state
      // already carries its own copy.
      if (status == VideoFeedStatus.success) {
        announceDetached(
          context,
          context.l10n.feedRefreshed,
          description: 'announce feed refresh complete',
          logName: 'VideoFeedPage',
        );
      }
    } finally {
      if (!retapCubit.isClosed) retapCubit.completeRefresh();
    }
  }

  /// Dispatches a refresh and resolves when the bloc settles.
  ///
  /// The [RefreshIndicator] keeps its spinner visible until the returned
  /// future completes, so we await the next non-loading state instead of
  /// resolving immediately on dispatch. If the bloc is disposed before
  /// settling (e.g. the user leaves the screen mid-refresh) the stream
  /// closes without matching and [Stream.firstWhere] returns the bloc's
  /// last known state via `orElse`.
  Future<VideoFeedStatus> _refreshFeed(BuildContext context) async {
    final bloc = context.read<VideoFeedBloc>();
    _currentIndex = 0;
    _pagePosition.value = 0;
    ref
        .read(lastTabPositionProvider.notifier)
        .recordPosition(RouteType.home, 0);
    bloc.add(const VideoFeedRefreshRequested());
    final settled = await bloc.stream.firstWhere(
      (s) =>
          s.status == VideoFeedStatus.success ||
          s.status == VideoFeedStatus.failure,
      orElse: () => bloc.state,
    );
    return settled.status;
  }
}

/// Holds the child subtree's bottom safe-area inset steady while a modal
/// keyboard is open over the home feed.
///
/// The shell [Scaffold] has a `bottomNavigationBar`, so it strips the body's
/// bottom padding: at rest the feed subtree reads `viewPadding.bottom == 0`.
/// While the share sheet's keyboard is up, the shell keeps its layout (it does
/// not resize for a modal route), so the window's keyboard inset zeroes the
/// shell's own `padding.bottom` — the strip then subtracts nothing and
/// `viewPadding.bottom` springs back up to the raw safe-area value, sliding the
/// overlay's action column up and then back down on keyboard close.
///
/// Latch the at-rest inset whenever the keyboard is down and hold it while the
/// keyboard is up, so the overlay positions against a stable inset. Holding the
/// real at-rest value (rather than a recomputed one) keeps the resting layout
/// pixel-identical. Scoped to the home feed; the fullscreen feed removes the
/// bottom padding outright and never springs.
class _KeyboardStableBottomInset extends StatefulWidget {
  const _KeyboardStableBottomInset({required this.child});

  final Widget child;

  @override
  State<_KeyboardStableBottomInset> createState() =>
      _KeyboardStableBottomInsetState();
}

class _KeyboardStableBottomInsetState
    extends State<_KeyboardStableBottomInset> {
  double? _restingBottom;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Latch the at-rest inset whenever nothing is consuming the safe area, and
    // hold the last latched value while a keyboard is up. This fires on every
    // MediaQuery change, so `build` stays free of the caching side effect.
    final mediaQuery = MediaQuery.of(context);
    if (mediaQuery.viewInsets.bottom == 0) {
      _restingBottom = mediaQuery.viewPadding.bottom;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final stableBottom = _restingBottom ?? mediaQuery.viewPadding.bottom;

    return MediaQuery(
      data: mediaQuery.copyWith(
        viewPadding: mediaQuery.viewPadding.copyWith(bottom: stableBottom),
      ),
      child: widget.child,
    );
  }
}

/// Builds Home's Classics session against the current analytics service.
///
/// [analyticsServiceProvider] rebuilds, disposing the old service, at
/// Nostr-ready for the same account, and Home keeps its feed across that. The
/// session therefore follows [analyticsServiceIdentityStreamProvider] rather
/// than the instance built with the page. Reads use the tracked instance, not
/// the provider: the old service emits a privacy change synchronously while it
/// is disposed, and Riverpod rejects re-reading the provider inside that
/// disposal. Such a read sees the disposed service and sends no identity.
ClassicFeedSession _homeClassicSession(
  WidgetRef ref,
  String? viewerPubkey, {
  required bool Function(String videoId) isUnavailable,
  required ClassicFeedPageDecorator decoratePage,
  required bool Function(VideoEvent video) isProtectedPrefix,
}) {
  var analytics = ref.read(analyticsServiceProvider);
  bool isAdaptiveAllowed() =>
      ref.context.mounted && ref.read(adaptiveClassicsEnabledProvider);
  return ClassicFeedSession(
    highlights: createOnboardingHighlights(
      videosRepository: () => ref.read(videosRepositoryProvider),
      preferences: ref.read(sharedPreferencesProvider),
      viewerPubkey: viewerPubkey,
    ),
    decoratePage: decoratePage,
    isProtectedPrefix: isProtectedPrefix,
    loadPage: (request) {
      final requestAnalytics = analytics;
      final contextId = requestAnalytics.privacyGeneration;
      final allowed = requestAnalytics.initializedAnalyticsConsent;
      return ref
          .read(videosRepositoryProvider)
          .getClassicRecommendations(
            request: request,
            userPubkey: allowed ? viewerPubkey : null,
            isCurrent: () =>
                isAdaptiveAllowed() &&
                contextId == requestAnalytics.privacyGeneration &&
                allowed == requestAnalytics.initializedAnalyticsConsent,
          );
    },
    canPersonalize: () =>
        isAdaptiveAllowed() && analytics.initializedAnalyticsConsent,
    // Each listener tracks the current service; transforms of the identity
    // stream are single-subscription, so one chain per listener.
    feedback: ref
        .read(analyticsServiceIdentityStreamProvider)
        .doOnData((current) => analytics = current)
        .switchMap((current) => current.recommendationFeedback),
    privacyChanges: ref
        .read(analyticsServiceIdentityStreamProvider)
        .doOnData((current) => analytics = current)
        .switchMap((current) => current.privacyChanges),
    isUnavailable: isUnavailable,
    // [isUnavailable] keeps a video found gone after the viewer reached it.
    filter: (videos) => ref
        .read(videosRepositoryProvider)
        .applyContentPreferences(videos, includeUnavailable: true),
  )..setActive(active: false);
}
