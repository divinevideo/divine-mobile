// ABOUTME: Explore "Series" tab: every creator's public series, one row each,
// ABOUTME: with its episodes in order and where the viewer left off, newest or
// ABOUTME: most popular first, and a button that creates one.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/series_discovery/cubit/create_series_cubit.dart';
import 'package:openvine/features/series_discovery/cubit/series_discovery_cubit.dart';
import 'package:openvine/features/series_discovery/cubit/series_discovery_order_cubit.dart';
import 'package:openvine/features/series_discovery/view/series_discovery_header.dart';
import 'package:openvine/features/series_discovery/view/series_discovery_row.dart';
import 'package:openvine/features/series_discovery/view/show_create_series_sheet.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/gallery_switch_header.dart';
import 'package:unified_logger/unified_logger.dart';

/// The Series tab shown inside `ExploreScreen`.
///
/// Page half of the Page/View split: bridges the Riverpod-provided
/// repository and watch history into a [SeriesDiscoveryCubit], re-keyed on
/// their identities and on block changes, which decide whose series show.
///
/// While [FeatureFlag.seriesTabSelector] is on, a New / Popular switch and a
/// button that creates a series float over the series. The chosen order sits
/// above the discovery cubit, which it re-keys, so a reload keeps it.
class ExploreSeriesTab extends ConsumerStatefulWidget {
  /// Creates the Series tab.
  const ExploreSeriesTab({super.key});

  @override
  ConsumerState<ExploreSeriesTab> createState() => _ExploreSeriesTabState();
}

class _ExploreSeriesTabState extends ConsumerState<ExploreSeriesTab>
    with AutomaticKeepAliveClientMixin {
  /// Moves the one header between the scroll views each state builds, so the
  /// switch keeps animating and a screen reader stays on it.
  final GlobalKey _headerKey = GlobalKey();

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final showSelector = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.seriesTabSelector),
    );
    if (!showSelector) {
      return const _SeriesDiscoveryScope(
        order: SeriesDiscoveryOrder.newest,
        header: null,
      );
    }
    final createSeries = ref.watch(createSeriesForPublishProvider);
    return BlocProvider(
      create: (_) => SeriesDiscoveryOrderCubit(),
      child: BlocBuilder<SeriesDiscoveryOrderCubit, SeriesDiscoveryOrder>(
        builder: (context, order) => _SeriesDiscoveryScope(
          order: order,
          header: SeriesDiscoveryHeader(
            key: _headerKey,
            onCreate: createSeries == null
                ? null
                : () => runDetached(
                    _createSeries(context, createSeries),
                    'create a series',
                    logName: 'ExploreSeriesTab',
                    category: LogCategory.ui,
                  ),
          ),
        ),
      ),
    );
  }
}

/// The [SeriesDiscoveryCubit] for [order] over the view, re-keyed on what
/// decides which series show.
class _SeriesDiscoveryScope extends ConsumerWidget {
  const _SeriesDiscoveryScope({required this.order, required this.header});

  final SeriesDiscoveryOrder order;
  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(curatedListRepositoryProvider);
    final seenVideos = ref.watch(seenVideosServiceProvider);
    final blocklistVersion = ref.watch(blocklistVersionProvider);
    return BlocProvider(
      key: ValueKey((repository, seenVideos, blocklistVersion, order)),
      create: (_) {
        final cubit = SeriesDiscoveryCubit(
          curatedListRepository: repository,
          lastSeenAt: seenVideos.lastSeenAt,
          order: order,
        );
        runDetached(
          cubit.load(),
          'load series discovery',
          logName: 'ExploreSeriesTab',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: ExploreSeriesView(header: header),
    );
  }
}

/// Names a new series, creates it and opens its page, where its creator
/// adds the first episodes.
Future<void> _createSeries(
  BuildContext context,
  CreateSeries createSeries,
) async {
  final created = await showCreateSeriesSheet(
    context,
    createSeries: createSeries,
  );
  if (created == null || !context.mounted) return;
  Log.info(
    'Opening the new series ${created.coordinate}',
    category: LogCategory.ui,
  );
  await CuratedListByAuthorRouteData(
    pubkey: created.pubkey,
    listId: created.listId,
    $extra: CuratedListRouteExtra(
      listName: created.name ?? '',
      videoIds: const [],
      authorPubkey: created.pubkey,
    ),
  ).push<void>(context);
}

/// View half: renders the series rows from [SeriesDiscoveryCubit] state.
class ExploreSeriesView extends StatelessWidget {
  /// Creates the view. Requires a [SeriesDiscoveryCubit] above it, and a
  /// [SeriesDiscoveryOrderCubit] too when [header] is given.
  @visibleForTesting
  const ExploreSeriesView({this.header, super.key});

  /// What floats over the series, such as [SeriesDiscoveryHeader]; nothing
  /// when null.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final ground = context.vineColors.surfaceContainerHigh;
    final header = this.header;
    return ColoredBox(
      color: ground,
      child: RefreshIndicator(
        color: VineTheme.onPrimary,
        backgroundColor: VineTheme.vineGreen,
        // Comes out from under the header, not over it.
        edgeOffset: header == null ? 0 : GallerySwitchSliver.switchBottom,
        onRefresh: () => context.read<SeriesDiscoveryCubit>().load(),
        child: BlocBuilder<SeriesDiscoveryCubit, SeriesDiscoveryState>(
          builder: (context, state) => _SeriesScrollView(
            header: header == null
                ? null
                : GallerySwitchSliver(ground: ground, child: header),
            state: state,
          ),
        ),
      ),
    );
  }
}

/// The header, then the slivers for [state].
class _SeriesScrollView extends StatelessWidget {
  const _SeriesScrollView({required this.header, required this.state});

  final Widget? header;
  final SeriesDiscoveryState state;

  @override
  Widget build(BuildContext context) {
    final header = this.header;
    final (Key key, List<Widget> slivers) = switch (state.status) {
      SeriesDiscoveryStatus.initial || SeriesDiscoveryStatus.loading => (
        const Key('series-tab-loading'),
        const [SliverToBoxAdapter(child: SeriesDiscoveryRowsSkeleton())],
      ),
      SeriesDiscoveryStatus.failure => (
        const Key('series-tab-failure'),
        [
          _SeriesMessage(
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
        ],
      ),
      // A page whose series were all left out may still have more.
      SeriesDiscoveryStatus.success
          when state.series.isEmpty && !state.hasMore =>
        (
          const Key('series-tab-empty'),
          [
            _SeriesMessage(
              sticker: DivineStickerName.storyboard,
              title: context.l10n.seriesDiscoveryEmptyTitle,
              body: context.l10n.seriesDiscoveryEmptyBody,
            ),
          ],
        ),
      SeriesDiscoveryStatus.success => (
        const Key('series-tab-content'),
        _seriesSlivers(context, state),
      ),
    };
    return CustomScrollView(
      key: key,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [?header, ...slivers],
    );
  }
}

/// The series rows, then what asks for the next page.
List<Widget> _seriesSlivers(BuildContext context, SeriesDiscoveryState state) {
  final series = state.series;
  return [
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
  ];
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

/// A sliver with a sticker, a heading and a line under it, for when there
/// are no series to show, with a retry button when [onRetry] is given.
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
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: DivineSticker(sticker: sticker)),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: VineTheme.titleMediumFont(color: colors.onSurfaceMuted),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: VineTheme.bodyMediumFont(color: colors.onSurfaceMuted),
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
    );
  }
}
