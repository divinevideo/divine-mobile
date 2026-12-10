// ABOUTME: Screen for viewing a specific video by ID (from deep links)
// ABOUTME: Fetches video from Nostr and displays it in full-screen player

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter/foundation.dart';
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
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/feed_viewer_preference_hints.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/repositories/single_video_feed_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/feed/dm_reply_context.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/safety_settings_screen.dart';
import 'package:openvine/services/nsfw_content_filter.dart';
import 'package:openvine/services/video_block_policy.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/takeover_close_button.dart';
import 'package:openvine/widgets/tv_static_message_screen.dart';

export 'package:openvine/router/routes/route_extras.dart'
    show VideoDetailRouteExtra;

/// Why the viewer's content-label preferences hide [video], resolved the way
/// the feeds decide it, so the age gate and the categories Divine always
/// filters are never offered as a per-video override.
ContentFilterHideReason _contentLabelHideReason(
  WidgetRef ref,
  VideoEvent video,
) => createContentFilterHideReason(
  ref.read(contentFilterServiceProvider),
  moderationLabelService: ref.read(moderationLabelServiceProvider),
  viewerPubkey: () => ref.read(nostrSessionProvider).signedInPubkey,
)(video);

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
        canShowHiddenVideo: (video) =>
            _contentLabelHideReason(ref, video).allowsOverride,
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
  SingleVideoFeedRepository? _discoveryRepository;
  String? _discoveryVideoId;
  String? _discoveryUserPubkey;

  @override
  void initState() {
    super.initState();
    _search();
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
    _discoveryVideoId = null;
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
    if (_discoveryVideoId != video.id || _discoveryUserPubkey != pubkey) {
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
            .read(videoEventServiceProvider)
            .filterVideoList(
              videos.where((v) => v.isSupportedOnCurrentPlatform).toList(),
            ),
      );
      _discoveryVideoId = video.id;
      _discoveryUserPubkey = pubkey;
    }
    return _discoveryRepository!..refreshFilters();
  }

  void _search() {
    final screen = widget.screen;
    context.read<VideoDetailCubit>().search(
      routeId: screen.videoId,
      expectedAuthor: screen.authorPubkey,
      fallbackRouteIds: screen.fallbackVideoIds,
      initialVideo: screen.initialVideo,
    );
  }

  _HiddenReason _hiddenReason(VideoEvent video) {
    switch (_contentLabelHideReason(ref, video)) {
      case ContentFilterHideReason.alwaysFiltered:
        return _HiddenReason.alwaysFiltered;
      case ContentFilterHideReason.protectedMinor:
        return _HiddenReason.protectedMinor;
      case ContentFilterHideReason.ageVerificationRequired:
        return _HiddenReason.ageVerificationRequired;
      case ContentFilterHideReason.viewerPreference:
      case ContentFilterHideReason.none:
        break;
    }
    if (ref
        .read(videoEventServiceProvider)
        .isHiddenByHostingPreference(video)) {
      return _HiddenReason.divineHostedOnly;
    }
    if (!video.hasProofMode &&
        !video.countsAsArchiveVine &&
        ref.read(videoProvenanceFilterServiceProvider).showVerifiedOnly) {
      return _HiddenReason.verifiedOnly;
    }
    return _HiddenReason.otherContentFilter;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(currentAuthStateProvider);
    ref.watch(blocklistVersionProvider);
    ref.watch(divineHostFilterVersionProvider);
    ref.watch(contentFilterVersionProvider);
    // Verifying age from the hidden-video notice changes which reason it
    // shows.
    ref.watch(adultContentVerificationVersionProvider);
    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    // Watched, not read: a read leaves the service without a listener once the
    // screen covers the feed, so Riverpod defers its post-sign-in rebuild to
    // the next read — this build — where it schedules a refresh mid-build.
    final videoEventService = ref.watch(videoEventServiceProvider);
    final screen = widget.screen;

    return BlocConsumer<VideoDetailCubit, VideoDetailState>(
      listenWhen: (previous, current) =>
          current.status == VideoDetailStatus.ready &&
          (previous.status != current.status ||
              previous.video != current.video),
      listener: (_, _) {
        ref.read(screenAnalyticsServiceProvider).markDataLoaded('video_detail');
      },
      builder: (context, state) {
        switch (state.status) {
          case VideoDetailStatus.searching:
            return _LoadingScreen(onClose: () => _handleExit(context));
          case VideoDetailStatus.hiddenBySettings:
            return _HiddenBySettingsScreen(
              video: state.video!,
              reason: _hiddenReason(state.video!),
              onShowAnyway: context
                  .read<VideoDetailCubit>()
                  .showHiddenVideoAnyway,
              onClose: () => _handleExit(context),
            );
          case VideoDetailStatus.loadFailed:
            return TvStaticMessageScreen(
              sticker: .alert,
              title: context.l10n.videoDetailLoadError,
              description: context.l10n.videoDetailLoadErrorBody,
              actionLabel: context.l10n.videoErrorRetry,
              onAction: context.read<VideoDetailCubit>().retry,
              onClose: () => _handleExit(context),
              closeSemanticLabel: context.l10n.videoDetailCloseSemanticLabel,
            );
          case VideoDetailStatus.ready:
            final video = state.video!;
            if (videoEventService.isVideoEventKnownDeleted(video)) {
              return _NotFoundScreen(onClose: () => _handleExit(context));
            }
            // The viewer already chose to see this video past their hosting
            // or camera-verified choice; a block still applies.
            final isHidden = state.filterOverridden
                ? VideoBlockPolicy.isHiddenByBlocklist(
                    video,
                    blocklistRepository,
                  )
                : videoEventService.shouldHideVideo(video);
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
            final builder = screen.videoFeedBuilder;
            if (builder != null) return builder(video);
            final repository = _repositoryFor(video);
            return PooledFullscreenVideoFeedScreen(
              key: ValueKey(repository),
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

/// Which preference or rule hid the video.
enum _HiddenReason {
  divineHostedOnly,
  verifiedOnly,
  otherContentFilter,

  /// The age gate, for a viewer who has not confirmed they are an adult.
  ageVerificationRequired,

  /// The age gate, for a protected minor.
  protectedMinor,

  /// A category Divine always filters.
  alwaysFiltered;

  /// Whether the viewer chose the filter and may override it for one video.
  bool get allowsOverride => switch (this) {
    divineHostedOnly || verifiedOnly || otherContentFilter => true,
    ageVerificationRequired || protectedMinor || alwaysFiltered => false,
  };
}

/// Explains that a content filter, not a missing video, is why nothing
/// played. For a filter the viewer chose, offers both ways out: change the
/// setting, or override it for this one video. The age gate offers age
/// verification instead, or names the website where the storefront keeps that
/// setting there. A protected minor or a category Divine always filters gets
/// no way past.
class _HiddenBySettingsScreen extends StatelessWidget {
  const _HiddenBySettingsScreen({
    required this.video,
    required this.reason,
    required this.onShowAnyway,
    required this.onClose,
  });

  final VideoEvent video;

  /// Drives which explanation is shown, so the copy never names a setting
  /// that is not the cause.
  final _HiddenReason reason;

  final VoidCallback onShowAnyway;
  final VoidCallback onClose;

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
        _HiddenReason.ageVerificationRequired ||
        _HiddenReason.protectedMinor => l10n.videoErrorAgeRestricted,
        _HiddenReason.alwaysFiltered => l10n.videoErrorContentRestricted,
        _ => l10n.videoDetailHiddenBySettingsTitle,
      },
      description: switch (reason) {
        _HiddenReason.divineHostedOnly =>
          l10n.videoDetailHiddenByHostFilterBody(_host()),
        _HiddenReason.verifiedOnly =>
          l10n.videoDetailHiddenByProvenanceFilterBody,
        _HiddenReason.otherContentFilter =>
          l10n.videoDetailHiddenByContentFilterBody,
        _HiddenReason.ageVerificationRequired =>
          usesWebOnlyNsfwControls
              ? l10n.videoErrorAgeRestrictedWebOnlyBody
              : l10n.videoErrorVerifyAgeBody,
        _HiddenReason.protectedMinor => l10n.videoErrorAdultContentLocked,
        _HiddenReason.alwaysFiltered => l10n.videoErrorUnavailableBody,
      },
      actionLabel: switch (reason) {
        _ when overridable => l10n.videoDetailHiddenShowAnyway,
        // Age verification lives in Safety settings, except where the
        // storefront keeps it on the website.
        _HiddenReason.ageVerificationRequired when !usesWebOnlyNsfwControls =>
          l10n.videoErrorVerifyAgeButton,
        _ => null,
      },
      onAction: switch (reason) {
        _ when overridable => onShowAnyway,
        _HiddenReason.ageVerificationRequired when !usesWebOnlyNsfwControls =>
          () => context.push(SafetySettingsScreen.path),
        _ => null,
      },
      onClose: onClose,
      closeSemanticLabel: l10n.videoDetailCloseSemanticLabel,
      footer: overridable
          ? DivineButton(
              label: l10n.videoDetailHiddenOpenSettings,
              type: DivineButtonType.secondary,
              onPressed: () => context.push(SafetySettingsScreen.path),
            )
          : null,
    );
  }
}
