// ABOUTME: Explore "Series" tab: every creator's public series, one row each,
// ABOUTME: with its episodes in order and where the viewer left off.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/features/series_discovery/cubit/series_discovery_cubit.dart';
import 'package:openvine/features/series_discovery/view/series_discovery_row.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// The Series tab shown inside `ExploreScreen`.
///
/// Page half of the Page/View split: bridges the Riverpod-provided
/// repository and watch history into a [SeriesDiscoveryCubit], re-keyed on
/// their identities and on block changes, which decide whose series show.
class ExploreSeriesTab extends ConsumerStatefulWidget {
  /// Creates the Series tab.
  const ExploreSeriesTab({super.key});

  @override
  ConsumerState<ExploreSeriesTab> createState() => _ExploreSeriesTabState();
}

class _ExploreSeriesTabState extends ConsumerState<ExploreSeriesTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final repository = ref.watch(curatedListRepositoryProvider);
    final seenVideos = ref.watch(seenVideosServiceProvider);
    final blocklistVersion = ref.watch(blocklistVersionProvider);
    return BlocProvider(
      key: ValueKey((repository, seenVideos, blocklistVersion)),
      create: (_) {
        final cubit = SeriesDiscoveryCubit(
          curatedListRepository: repository,
          lastSeenAt: seenVideos.lastSeenAt,
        );
        runDetached(
          cubit.load(),
          'load series discovery',
          logName: 'ExploreSeriesTab',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: const ExploreSeriesView(),
    );
  }
}

/// View half: renders the series rows from [SeriesDiscoveryCubit] state.
class ExploreSeriesView extends StatelessWidget {
  /// Creates the view. Requires a [SeriesDiscoveryCubit] above it.
  @visibleForTesting
  const ExploreSeriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.vineColors.surfaceContainerHigh,
      child: RefreshIndicator(
        color: VineTheme.onPrimary,
        backgroundColor: VineTheme.vineGreen,
        onRefresh: () => context.read<SeriesDiscoveryCubit>().load(),
        child: BlocBuilder<SeriesDiscoveryCubit, SeriesDiscoveryState>(
          builder: (context, state) => switch (state.status) {
            SeriesDiscoveryStatus.initial ||
            SeriesDiscoveryStatus.loading => const _LoadingSeries(),
            SeriesDiscoveryStatus.failure => _SeriesMessage(
              sticker: DivineStickerName.vintageTvTestPattern,
              title: context.l10n.seriesDiscoveryErrorTitle,
              body: context.l10n.seriesDiscoveryErrorBody,
              onRetry: () => runDetached(
                context.read<SeriesDiscoveryCubit>().load(),
                'retry series discovery',
                logName: 'ExploreSeriesView',
                category: LogCategory.ui,
              ),
            ),
            // A page whose series were all left out may still have more.
            SeriesDiscoveryStatus.success
                when state.series.isEmpty && !state.hasMore =>
              _SeriesMessage(
                sticker: DivineStickerName.storyboard,
                title: context.l10n.seriesDiscoveryEmptyTitle,
                body: context.l10n.seriesDiscoveryEmptyBody,
              ),
            SeriesDiscoveryStatus.success => _SeriesList(state: state),
          },
        ),
      ),
    );
  }
}

class _LoadingSeries extends StatelessWidget {
  const _LoadingSeries();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      key: Key('series-tab-loading'),
      physics: AlwaysScrollableScrollPhysics(),
      child: SeriesDiscoveryRowsSkeleton(),
    );
  }
}

class _SeriesList extends StatelessWidget {
  const _SeriesList({required this.state});

  final SeriesDiscoveryState state;

  @override
  Widget build(BuildContext context) {
    final series = state.series;
    return CustomScrollView(
      key: const Key('series-tab-content'),
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverList.builder(
          itemCount: series.length,
          itemBuilder: (context, index) {
            final found = series[index];
            return SeriesDiscoveryRow(
              key: ValueKey(found.list.authorScopedId),
              series: found,
              watchedVideoIds: state.watchedVideoIds,
              nextEpisodeNumber: state.nextEpisodeNumberOf(found),
              onOpenSeries: () => _openSeries(context, found),
              onOpenEpisode: (episode) =>
                  _openSeries(context, found, episode: episode),
            );
          },
        ),
        if (state.loadMoreFailed)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: DivineButton(
                  type: DivineButtonType.secondary,
                  size: DivineButtonSize.small,
                  label: context.l10n.seriesDiscoveryRetry,
                  onPressed: () => runDetached(
                    context.read<SeriesDiscoveryCubit>().retryLoadMore(),
                    'retry the next series page',
                    logName: 'ExploreSeriesView',
                    category: LogCategory.ui,
                  ),
                ),
              ),
            ),
          )
        else
          SliverPaginationTrigger(
            hasMore: state.hasMore,
            isLoadingMore: state.isLoadingMore,
            onLoadMore: () => runDetached(
              context.read<SeriesDiscoveryCubit>().loadMore(),
              'load the next series page',
              logName: 'ExploreSeriesView',
              category: LogCategory.ui,
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

/// Opens [series]: its page, or the series player at [episode].
///
/// Before the series is read from its own event, where an episode sits in
/// the list is not known, so it opens at the episode's own place. That is
/// right unless the list holds other videos before it, which put a different
/// video there. Once read, an episode the list no longer holds opens the
/// page instead.
void _openSeries(
  BuildContext context,
  DiscoveredSeries series, {
  DiscoveredSeriesEpisode? episode,
}) {
  final list = series.list;
  final author = list.pubkey;
  if (author == null) return;
  final cubit = context.read<SeriesDiscoveryCubit>();
  final position = episode == null
      ? null
      : series.isComplete
      ? series.listPositionOf(episode)
      : episode.number - 1;
  Log.info(
    'Opening discovered series ${list.id} by ${pubkeyForLogs(author)}'
    '${position == null ? '' : ' at $position'}',
    category: LogCategory.ui,
  );
  runDetached(
    () async {
      await CuratedListByAuthorRouteData(
        pubkey: author,
        listId: list.id,
        play: position?.toString(),
        $extra: CuratedListRouteExtra(
          listName: list.name,
          videoIds: series.isComplete ? list.videoEventIds : null,
          authorPubkey: author,
          list: series.isComplete ? list : null,
        ),
      ).push<void>(context);
      // The viewer may have watched episodes there.
      cubit.refreshProgress();
    }(),
    'open discovered series',
    logName: 'ExploreSeriesView',
    category: LogCategory.ui,
  );
}

/// A sticker with a heading and a line under it, for when there are no
/// series to show, with a retry button when [onRetry] is given.
class _SeriesMessage extends StatelessWidget {
  const _SeriesMessage({
    required this.sticker,
    required this.title,
    required this.body,
    this.onRetry,
  });

  final DivineStickerName sticker;
  final String title;
  final String body;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final onRetry = this.onRetry;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 48,
                vertical: 32,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(child: DivineSticker(sticker: sticker)),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: VineTheme.titleMediumFont(
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: VineTheme.bodyMediumFont(
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: 24),
                    DivineButton(
                      type: DivineButtonType.secondary,
                      size: DivineButtonSize.small,
                      label: context.l10n.seriesDiscoveryRetry,
                      onPressed: onRetry,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
