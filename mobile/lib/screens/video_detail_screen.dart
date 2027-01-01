// ABOUTME: Screen for viewing a specific video by ID (from deep links)
// ABOUTME: Fetches video from Nostr and displays it in full-screen player

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_detail/video_detail_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/permalink_playback.dart';
import 'package:openvine/models/video_visibility.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/feed_viewer_preference_hints.dart';
import 'package:openvine/providers/hidden_video_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/repositories/single_video_feed_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/feed/dm_reply_context.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/safety_settings_screen.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/takeover_close_button.dart';
import 'package:openvine/widgets/tv_static_message_screen.dart';

export 'package:openvine/router/routes/route_extras.dart'
    show VideoDetailRouteExtra;

class VideoDetailScreen extends ConsumerWidget {
  /// Route name for this screen.
  static const routeName = 'video';

  /// Base path for video routes.
  static const String basePath = RoutePaths.videoDetailBase;

  /// Path pattern for this route.
  static const path = '/video/:id';

  /// Build path for a specific video route reference.
  ///
  /// The route segment may be a raw event ID, a stable ID / d-tag, or
  /// a NIP-19 reference such as `note1...`, `nevent1...`, or `naddr1...`.
  static String pathForId(String id, {String? author}) =>
      RoutePaths.videoDetailForId(id, author: author);

  /// Query that holds the lookup to one author's video.
  static const String authorQueryParameter =
      RoutePaths.videoAuthorQueryParameter;

  const VideoDetailScreen({
    required this.videoId,
    this.authorPubkey,
    this.autoOpenComments = false,
    this.fallbackVideoIds = const [],
    this.initialVideo,
    this.videoFeedBuilder,
    this.dmReplyContext,
    this.fromMessage = false,
    this.focusCommentId,
    super.key,
  });

  final String videoId;

  /// The author a link named for [videoId], when it named one.
  ///
  /// The lookup is held to this author, so a `d` tag that another account
  /// also posted under cannot open that account's video (#10929). A value
  /// that is not a hex pubkey is ignored.
  final String? authorPubkey;
  final bool autoOpenComments;
  final List<String> fallbackVideoIds;
  final VideoEvent? initialVideo;
  final Widget Function(VideoEvent video)? videoFeedBuilder;

  /// The comment the comments sheet [autoOpenComments] opens scrolls to.
  final String? focusCommentId;

  /// Present when opened from a DM thread — forwarded to the player for the
  /// in-player reply/reaction bar.
  final DmReplyContext? dmReplyContext;

  /// The user opened this clip from a private message.
  final bool fromMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BlocProvider(
      create: (_) => VideoDetailCubit(
        // Read at lookup time, not in create: the repository can change after
        // age verification or a filter toggle without resetting playback.
        videosRepository: () => ref.read(videosRepositoryProvider),
        isRelayReady: () {
          final client = ref.read(nostrServiceProvider);
          return client.isInitialized && client.connectedRelayCount > 0;
        },
        relayReadyStream: () => ref
            .read(nostrServiceProvider)
            .relayStatusStream
            .map(
              (statuses) => statuses.values.any((status) => status.isConnected),
            ),
        visibilityOf: (video) => ref.read(videoVisibilityProvider)(video),
        isAwaitingAccountStatus: () =>
            ref.read(ageVerificationServiceProvider).isAwaitingAccountStatus,
        askForAccountStatus: () =>
            ref.read(protectedMinorStatusRetryProvider).askNow(),
        loadTelemetry: ScreenLoadTelemetry(
          tracker: ref.read(surfacePerformanceTrackerProvider),
          surface: AnalyticsSurface.videoDetail,
          entryPoint: ScreenLoadEntryPoint.link,
        ),
      ),
      child: _VideoDetailView(screen: this),
    );
  }
}

class _VideoDetailView extends ConsumerStatefulWidget {
  const _VideoDetailView({required this.screen});

  final VideoDetailScreen screen;

  @override
  ConsumerState<_VideoDetailView> createState() => _VideoDetailViewState();
}

class _VideoDetailViewState extends ConsumerState<_VideoDetailView> {
  final _standaloneRepository = StaticFeedRepository();
  SingleVideoFeedRepository? _discoveryRepository;
  VideoEvent? _discoveryVideo;
  String? _discoveryUserPubkey;

  /// What the last build showed, to tell whether a later change matters.
  VideoVisibility _visibility = const VideoVisibility();

  /// The categories behind the notice this video was last given, or null when
  /// it has had none since its search started or it last played.
  Set<ContentLabel>? _noticeLabels;

  @override
  void initState() {
    super.initState();
    _search();
    // A setting, an age verification or a label can change while the video or
    // its notice is open. Subscribed once when the screen opens: a listener
    // registered in build never heard the answer Verify age asks for. The
    // builder can be what recomputes the visibility, so a change seen
    // mid-build is handled after the frame.
    ref.listenManual(videoVisibilityProvider, (_, visibilityOf) {
      if (SchedulerBinding.instance.schedulerPhase !=
          SchedulerPhase.persistentCallbacks) {
        // Not always deferred: a post-frame callback does not schedule a
        // frame, so the change could wait for an unrelated one.
        _onVisibilityMayHaveChanged(visibilityOf);
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _onVisibilityMayHaveChanged(ref.read(videoVisibilityProvider));
        }
      });
    });
    if (widget.screen.initialVideo != null) {
      ref.read(screenAnalyticsServiceProvider).markDataLoaded('video_detail');
    }
  }

  @override
  void didUpdateWidget(covariant _VideoDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.screen;
    final current = widget.screen;
    if (previous.videoId != current.videoId ||
        previous.authorPubkey != current.authorPubkey ||
        !listEquals(previous.fallbackVideoIds, current.fallbackVideoIds) ||
        previous.initialVideo != current.initialVideo) {
      _disposeDiscoveryRepository();
      _search();
    }
  }

  @override
  void dispose() {
    _disposeDiscoveryRepository();
    super.dispose();
  }

  void _disposeDiscoveryRepository() {
    final repository = _discoveryRepository;
    _discoveryRepository = null;
    _discoveryVideo = null;
    _discoveryUserPubkey = null;
    if (repository != null) {
      runDetached(
        repository.dispose(),
        'dispose single-video discovery feed',
        logName: 'VideoDetailScreen',
        category: LogCategory.video,
      );
    }
  }

  SingleVideoFeedRepository _repositoryFor(VideoEvent video) {
    final pubkey = ref.read(authServiceProvider).currentPublicKeyHex;
    if (_discoveryVideo != video || _discoveryUserPubkey != pubkey) {
      _disposeDiscoveryRepository();
      // Page loading can outlive this widget, so callbacks retain the app
      // container rather than WidgetRef and read current services after recovery.
      final container = ProviderScope.containerOf(context, listen: false);
      _discoveryRepository = SingleVideoFeedRepository(
        video: video,
        loadPage: ({cursor}) async {
          final hints = await readFeedViewerPreferenceHints(container.read);
          return container
              .read(videosRepositoryProvider)
              .getVideoDiscoveryPage(
                userPubkey: pubkey,
                cursor: cursor,
                preferredLanguages: hints.preferredLanguages,
                viewerCountry: hints.viewerCountry,
              );
        },
        filter: (videos) => container
            .read(videosRepositoryProvider)
            .applyContentPreferences(
              videos.where((v) => v.isSupportedOnCurrentPlatform).toList(),
            ),
      );
      _discoveryVideo = video;
      _discoveryUserPubkey = pubkey;
    }
    // Videos compare by id, so a warning that arrives later is handed to the
    // open feed here, and the viewer keeps their place in it.
    return _discoveryRepository!..updateVideo(video);
  }

  void _search() {
    _noticeLabels = null;
    final screen = widget.screen;
    context.read<VideoDetailCubit>().search(
      routeId: screen.videoId,
      expectedAuthor: screen.authorPubkey,
      fallbackRouteIds: screen.fallbackVideoIds,
      initialVideo: screen.initialVideo,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(currentAuthStateProvider);
    ref.watch(blocklistVersionProvider);
    ref.watch(divineHostFilterVersionProvider);
    ref.watch(videoProvenanceFilterVersionProvider);
    ref.watch(contentFilterVersionProvider);
    ref.watch(adultContentVerificationVersionProvider);
    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    // Watched, not read: signing in can replace the repository while a tapped
    // notification already shows this screen, and the new one is asked again.
    final videosRepository = ref.watch(videosRepositoryProvider);
    final screen = widget.screen;

    return BlocConsumer<VideoDetailCubit, VideoDetailState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          (current.status == VideoDetailStatus.ready &&
              previous.video != current.video),
      listener: (_, state) {
        switch (state.status) {
          case VideoDetailStatus.searching:
            _noticeLabels = null;
          case VideoDetailStatus.ready:
            ref
                .read(screenAnalyticsServiceProvider)
                .markDataLoaded('video_detail');
          case VideoDetailStatus.hiddenBySettings:
          case VideoDetailStatus.loadFailed:
            break;
        }
      },
      builder: (context, state) {
        final resolved = state.video;
        final visibility = _visibility = resolved == null
            ? const VideoVisibility()
            : ref.read(videoVisibilityProvider)(resolved);
        switch (state.status) {
          case VideoDetailStatus.searching:
            return _LoadingScreen(onClose: () => _handleExit(context));
          case VideoDetailStatus.hiddenBySettings:
            final reason = visibility.hiddenReason;
            // Nothing known explains it, so there is no choice to name or
            // override.
            if (reason == null ||
                _lostLabels(state, ref.read(videoVisibilityProvider))) {
              return _LoadFailedScreen(onClose: () => _handleExit(context));
            }
            return _noticeFor(state, reason, visibility);
          case VideoDetailStatus.loadFailed:
            return _LoadFailedScreen(onClose: () => _handleExit(context));
          case VideoDetailStatus.ready:
            final video = _withWarnLabels(state.video!, visibility.warnLabels);
            if (videosRepository.isVideoKnownDeleted(video)) {
              return _NotFoundScreen(onClose: () => _handleExit(context));
            }
            // The notice below explains a hosting or camera-verified choice,
            // unless the viewer chose to see the video past it; a block
            // applies either way.
            final isHidden =
                visibility.hiddenReason != null || state.filterOverridden
                ? videosRepository.isBlocked(video)
                : videosRepository.isBlockedOrSourceHidden(video);
            if (isHidden) {
              if (video.pubkey.isNotEmpty &&
                  blocklistRepository.canUnblock(video.pubkey)) {
                final profilePath = NostrKeyUtils.isValidKey(video.pubkey)
                    ? OtherProfileScreen.pathForNpub(
                        NostrKeyUtils.encodePubKey(video.pubkey),
                      )
                    : null;
                return _BlockedAuthorScreen(
                  onClose: () => _handleExit(context),
                  onViewProfile: profilePath == null
                      ? null
                      : () => context.push(profilePath),
                );
              }
              return _NotFoundScreen(onClose: () => _handleExit(context));
            }
            if (_lostLabels(state, ref.read(videoVisibilityProvider))) {
              return _LoadFailedScreen(onClose: () => _handleExit(context));
            }
            final reason = state.hiddenReasonIn(visibility);
            if (reason != null) {
              return _noticeFor(state, reason, visibility);
            }
            _noticeLabels = null;
            final builder = screen.videoFeedBuilder;
            if (builder != null) return builder(video);
            final repository =
                PermalinkPlayback.forVideo(video) == PermalinkPlayback.loop
                ? _repositoryFor(video)
                : _standaloneRepository;
            return PooledFullscreenVideoFeedScreen(
              key: ValueKey((repository, video.id)),
              source: SingleVideoViewSource(video),
              filterOverriddenVideoId: state.filterOverridden ? video.id : null,
              feedRepository: repository,
              initialIndex: 0,
              contextTitle: context.l10n.videoDetailContextTitle,
              trafficSource: ViewTrafficSource.share,
              autoOpenComments: screen.autoOpenComments,
              focusCommentId: screen.focusCommentId,
              dmReplyContext: screen.dmReplyContext,
              fromMessage: screen.fromMessage,
            );
        }
      },
    );
  }

  /// Rebuilds only for a change to the video on screen: labels for others
  /// arrive all the time.
  void _onVisibilityMayHaveChanged(
    VideoVisibility Function(VideoEvent) visibilityOf,
  ) {
    final cubit = context.read<VideoDetailCubit>();
    final video = cubit.state.video;
    if (video == null) return;
    final visibility = visibilityOf(video);
    if (visibility != _visibility) setState(() => _visibility = visibility);
    // The lookup starts a new search, so a video that nothing explains is not
    // looked up over and over.
    if (visibility.hiddenReason == null &&
        _noticeLabels != null &&
        !_lostLabels(cubit.state, visibilityOf)) {
      cubit.searchAgainIfHidden();
    }
  }

  Widget _noticeFor(
    VideoDetailState state,
    HiddenVideoReason reason,
    VideoVisibility visibility,
  ) {
    _noticeLabels = visibility.hiddenLabels;
    return _HiddenBySettingsScreen(
      video: state.video!,
      reason: reason,
      onClose: () => _handleExit(context),
    );
  }

  /// Whether labels behind the current notice are gone that would still change
  /// why the settings hide the video. A replaced label service starts empty,
  /// so until they are back the video does not play on its own, and no notice
  /// names only what is left; Retry looks the video up again.
  bool _lostLabels(
    VideoDetailState state,
    VideoVisibility Function(VideoEvent) visibilityOf,
  ) {
    final labels = _noticeLabels;
    final video = state.video;
    if (video == null || labels == null || labels.isEmpty) return false;
    final labeled = video.copyWith(
      moderationLabels: [
        ...video.moderationLabels,
        for (final label in labels) label.value,
      ],
    );
    return state.hiddenReasonIn(visibilityOf(labeled)) !=
        state.hiddenReasonIn(visibilityOf(video));
  }

  VideoEvent _withWarnLabels(VideoEvent video, List<String> labels) =>
      listEquals(video.warnLabels, labels)
      ? video
      : video.copyWith(warnLabels: labels);

  void _handleExit(BuildContext context) {
    context.read<VideoDetailCubit>().cancelSearch();
    context.safePop();
  }
}

/// Shown while the route's video is still being resolved.
///
/// Carries the same top-left close affordance as the dead-end states, so a slow
/// or relay-stalled lookup never strands the user on a spinner with no way out.
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Semantics(
              identifier: SemanticIds.videoDetailLoading,
              child: const BrandedLoadingIndicator(),
            ),
          ),
          SafeArea(
            child: TakeoverCloseButton(
              onPressed: onClose,
              semanticLabel: context.l10n.videoDetailCloseSemanticLabel,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the lookup failed, or the video is hidden for a reason that
/// cannot be named any more.
class _LoadFailedScreen extends StatelessWidget {
  const _LoadFailedScreen({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return TvStaticMessageScreen(
      sticker: .alert,
      title: context.l10n.videoDetailLoadError,
      description: context.l10n.videoDetailLoadErrorBody,
      actionLabel: context.l10n.videoErrorRetry,
      onAction: context.read<VideoDetailCubit>().retry,
      onClose: onClose,
      closeSemanticLabel: context.l10n.videoDetailCloseSemanticLabel,
    );
  }
}

/// Shown when an already-resolved video is hidden or known to be deleted.
class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return TvStaticMessageScreen(
      sticker: .alert,
      title: context.l10n.videoErrorNotFound,
      description: context.l10n.videoDetailNotFoundBody,
      onClose: onClose,
      closeSemanticLabel: context.l10n.videoDetailCloseSemanticLabel,
    );
  }
}

/// Shown when the viewer opened a video from an account they have blocked or
/// muted, instead of collapsing it into the generic "Video not found" screen.
class _BlockedAuthorScreen extends StatelessWidget {
  const _BlockedAuthorScreen({required this.onClose, this.onViewProfile});

  final VoidCallback onClose;
  final VoidCallback? onViewProfile;

  @override
  Widget build(BuildContext context) {
    return TvStaticMessageScreen(
      sticker: .blocked,
      title: context.l10n.videoDetailBlockedAuthorTitle,
      description: context.l10n.videoDetailBlockedAuthorBody,
      actionLabel: onViewProfile == null
          ? null
          : context.l10n.videoDetailBlockedAuthorViewProfile,
      onAction: onViewProfile,
      onClose: onClose,
      closeSemanticLabel: context.l10n.videoDetailCloseSemanticLabel,
    );
  }
}

/// Explains that a content filter, not a missing video, is why nothing
/// played. For a filter the viewer chose, offers both ways out: change the
/// setting, or override it for this one video. Where the storefront keeps
/// adult content settings on the website, a choice about adult content names
/// the website instead. So does the age gate there; elsewhere it offers age
/// verification. A protected minor or a category Divine always filters gets
/// no way past.
class _HiddenBySettingsScreen extends StatelessWidget {
  const _HiddenBySettingsScreen({
    required this.video,
    required this.reason,
    required this.onClose,
  });

  final VideoEvent video;

  /// Drives which explanation is shown, so the copy never names a setting
  /// that is not the cause.
  final HiddenVideoReason reason;

  final VoidCallback onClose;

  /// Opens Safety settings, unless confirming 18+ still waits on whether the
  /// account is a protected minor; then the cubit asks first.
  Future<void> _verifyAge(BuildContext context) async {
    final outcome = await context.read<VideoDetailCubit>().verifyAge();
    if (!context.mounted) return;
    switch (outcome) {
      case VerifyAgeOutcome.openSettings:
        unawaited(context.push(SafetySettingsScreen.path));
      case VerifyAgeOutcome.noAnswer:
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            context.l10n.videoErrorVerifyAgeFailed,
          ),
        );
      case VerifyAgeOutcome.answered:
        break;
    }
  }

  String _host() {
    final url = video.videoUrl;
    if (url == null || url.isEmpty) return '';
    return Uri.tryParse(url)?.host ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final overridable = reason.allowsOverride;
    return TvStaticMessageScreen(
      sticker: .alert,
      title: switch (reason) {
        HiddenVideoReason.adultPreferenceOnWebsite ||
        HiddenVideoReason.ageVerificationRequired ||
        HiddenVideoReason.protectedMinor => l10n.videoErrorAgeRestricted,
        HiddenVideoReason.alwaysFiltered => l10n.videoErrorContentRestricted,
        _ => l10n.videoDetailHiddenBySettingsTitle,
      },
      description: switch (reason) {
        HiddenVideoReason.divineHostedOnly =>
          l10n.videoDetailHiddenByHostFilterBody(_host()),
        HiddenVideoReason.verifiedOnly =>
          l10n.videoDetailHiddenByProvenanceFilterBody,
        HiddenVideoReason.otherContentFilter =>
          l10n.videoDetailHiddenByContentFilterBody,
        HiddenVideoReason.ageVerificationRequired =>
          usesWebOnlyNsfwControls
              ? l10n.videoErrorAgeRestrictedWebOnlyBody
              : l10n.videoErrorVerifyAgeBody,
        HiddenVideoReason.adultPreferenceOnWebsite =>
          l10n.videoErrorAgeRestrictedWebOnlyBody,
        HiddenVideoReason.protectedMinor => l10n.videoErrorAdultContentLocked,
        HiddenVideoReason.alwaysFiltered => l10n.videoErrorUnavailableBody,
      },
      actionLabel: switch (reason) {
        _ when overridable => l10n.videoDetailHiddenShowAnyway,
        // Age verification lives in Safety settings, except where the
        // storefront keeps it on the website.
        HiddenVideoReason.ageVerificationRequired
            when !usesWebOnlyNsfwControls =>
          l10n.videoErrorVerifyAgeButton,
        _ => null,
      },
      onAction: switch (reason) {
        _ when overridable =>
          context.read<VideoDetailCubit>().showHiddenVideoAnyway,
        HiddenVideoReason.ageVerificationRequired
            when !usesWebOnlyNsfwControls =>
          () => _verifyAge(context),
        _ => null,
      },
      actionLoading:
          reason == HiddenVideoReason.ageVerificationRequired &&
          context.select(
            (VideoDetailCubit cubit) => cubit.state.isVerifyingAge,
          ),
      onClose: onClose,
      closeSemanticLabel: l10n.videoDetailCloseSemanticLabel,
      footer: overridable
          ? SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 16),
              child: DivineButton(
                label: l10n.videoDetailHiddenOpenSettings,
                type: DivineButtonType.secondary,
                onPressed: () => context.push<void>(
                  switch (reason) {
                    HiddenVideoReason.verifiedOnly =>
                      SettingsSearchItem
                          .safetySettingsShowVerifiedOnly
                          .location,
                    HiddenVideoReason.divineHostedOnly =>
                      SettingsSearchItem
                          .safetySettingsShowDivineHostedOnly
                          .location,
                    _ => SafetySettingsScreen.path,
                  },
                ),
              ),
            )
          : null,
    );
  }
}
