// ABOUTME: Grid of the videos watched on this device, most recent first.
// ABOUTME: Opens them in the fullscreen feed and can clear the history.

import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/watch_history/watch_history_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/hidden_video_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/watch_history/clear_watch_history_sheet.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:rxdart/rxdart.dart';

/// The videos the viewer watched on this device.
class WatchHistoryScreen extends ConsumerWidget {
  /// Creates the screen.
  const WatchHistoryScreen({super.key});

  /// Route name.
  static const routeName = 'watchHistory';

  /// Route path.
  static const String path = RoutePaths.watchHistory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seenVideosService = ref.watch(seenVideosServiceProvider);
    final videosRepository = ref.watch(videosRepositoryProvider);
    // Never rebuilds; it follows the signed-in account by itself.
    final unavailabilityGate = ref.read(feedUnavailabilityGateProvider);
    return BlocProvider<WatchHistoryCubit>(
      key: ValueKey((seenVideosService, videosRepository)),
      create: (_) {
        final cubit = WatchHistoryCubit(
          seenVideosService: seenVideosService,
          videosRepository: videosRepository,
          isVideoBroken: unavailabilityGate.isVideoBroken,
        );
        runDetached(
          cubit.load(),
          'load watch history',
          logName: 'WatchHistoryScreen',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: const _BlocklistListener(child: WatchHistoryView()),
    );
  }
}

/// Takes the videos of a creator blocked from the player out of the grid
/// behind it.
///
/// The cubit has to survive that: the player pages through it.
class _BlocklistListener extends ConsumerWidget {
  const _BlocklistListener({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<int>(blocklistVersionProvider, (previous, next) {
      if (previous == next) return;
      runDetached(
        context.read<WatchHistoryCubit>().applyBlocklist(
          isBlocked: ref.read(blockedVideoFilterProvider),
        ),
        'apply blocklist to watch history',
        logName: 'WatchHistoryScreen',
        category: LogCategory.ui,
      );
    });
    return child;
  }
}

/// The watch history grid, driven by [WatchHistoryCubit].
class WatchHistoryView extends StatelessWidget {
  /// Creates the view.
  @visibleForTesting
  const WatchHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canClear = context.select(
      (WatchHistoryCubit cubit) => cubit.state.canClear,
    );
    return MultiBlocListener(
      listeners: [
        BlocListener<WatchHistoryCubit, WatchHistoryState>(
          listenWhen: (previous, current) =>
              current.clearFailures > previous.clearFailures,
          listener: (context, _) =>
              _showError(context, context.l10n.watchHistoryClearFailed),
        ),
        BlocListener<WatchHistoryCubit, WatchHistoryState>(
          listenWhen: (previous, current) =>
              current.loadFailures > previous.loadFailures,
          listener: (context, _) =>
              _showError(context, context.l10n.feedFailedToLoadVideos),
        ),
      ],
      child: Scaffold(
        appBar: DiVineAppBar(
          title: l10n.watchHistoryTitle,
          showBackButton: true,
          onBackPressed: context.safePop,
          actions: [
            if (canClear)
              DiVineAppBarAction(
                icon: SvgIconSource(DivineIconName.trash.assetPath),
                tooltip: l10n.watchHistoryClearLabel,
                semanticLabel: l10n.watchHistoryClearLabel,
                onPressed: () => runDetached(
                  _confirmAndClear(context),
                  'clear watch history',
                  logName: 'WatchHistoryScreen',
                  category: LogCategory.ui,
                ),
              ),
          ],
        ),
        backgroundColor: context.vineColors.background,
        body: const _WatchHistoryBody(),
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(DivineSnackbarContainer.snackBar(message, error: true));
  }

  Future<void> _confirmAndClear(BuildContext context) async {
    final cubit = context.read<WatchHistoryCubit>();
    if (await confirmClearWatchHistory(context)) await cubit.clear();
  }
}

class _WatchHistoryBody extends StatelessWidget {
  const _WatchHistoryBody();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WatchHistoryCubit>().state;
    final cubit = context.read<WatchHistoryCubit>();
    return switch (state.status) {
      WatchHistoryStatus.loading => const Center(
        child: BrandedLoadingIndicator(size: 60),
      ),
      WatchHistoryStatus.failure => _WatchHistoryMessage(
        title: context.l10n.feedFailedToLoadVideos,
        action: DivineButton(
          onPressed: cubit.load,
          label: context.l10n.commonRetry,
        ),
      ),
      WatchHistoryStatus.loaded => ComposableVideoGrid(
        videos: state.videos,
        useMasonryLayout: true,
        isLoadingMore: state.isLoadingMore,
        hasMoreContent: state.hasMore,
        onLoadMore: cubit.loadMore,
        onRefresh: cubit.load,
        emptyBuilder: () => _WatchHistoryMessage(
          title: context.l10n.watchHistoryEmptyTitle,
          message: context.l10n.watchHistoryEmptyMessage,
        ),
        onVideoTap: (videos, index, captureOrigin) =>
            _openVideo(context, videos, index, captureOrigin()),
      ),
    };
  }

  void _openVideo(
    BuildContext context,
    List<VideoEvent> videos,
    int index,
    VideoTileOrigin? tileOrigin,
  ) {
    final cubit = context.read<WatchHistoryCubit>();
    final video = videos[index];
    runDetached(
      PooledFullscreenVideoFeedRouteData(
        video: video.id,
        $extra: PooledFullscreenVideoFeedArgs(
          source: VideoListViewSource(videos),
          feedRepository: StreamFeedRepository(
            videos: cubit.stream.map((state) => state.videos).startWith(videos),
            hasMore: cubit.stream
                .map((state) => state.hasMore)
                .startWith(cubit.state.hasMore),
            onLoadMore: cubit.loadMore,
          ),
          initialIndex: index,
          initialVideoId: video.id,
          tileOrigin: tileOrigin,
        ),
      ).push<void>(context),
      'open watched video',
      logName: 'WatchHistoryScreen',
      category: LogCategory.ui,
    );
  }
}

/// A centered message shown instead of the grid.
class _WatchHistoryMessage extends StatelessWidget {
  const _WatchHistoryMessage({required this.title, this.message, this.action});

  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: VineTheme.titleMediumFont(
              color: context.vineColors.primaryText,
            ),
          ),
          if (message case final message?)
            Text(
              message,
              textAlign: TextAlign.center,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.secondaryText,
              ),
            ),
          ?action,
        ],
      ),
    ),
  );
}
