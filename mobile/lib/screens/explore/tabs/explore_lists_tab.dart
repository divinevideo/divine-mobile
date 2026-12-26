// ABOUTME: Explore "Lists" tab — the discovery gallery: a People / Videos
// ABOUTME: switch and a create button over a grid of the chosen kind of list.
// ABOUTME: My Lists live on the profile's Lists tab, not here.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/config/screenshot_mode.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_discovery_cubit.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_gallery_kind_cubit.dart';
import 'package:openvine/features/lists_discovery/lists_discovery_screenshot_fixtures.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:openvine/widgets/lists_gallery.dart';
import 'package:people_lists_repository/people_lists_repository.dart'
    show PeopleListSearchResult;
import 'package:unified_logger/unified_logger.dart';

/// Shared content-policy filter injected into the discovery cubit.
final listsDiscoveryBlockFilterProvider = Provider<bool Function(String)>(
  createBlockedAuthorFilter,
);

/// The Lists tab shown inside `ExploreScreen`: the discovery gallery.
///
/// Page half of the Page/View split: bridges the Riverpod-provided service
/// and repositories into the [ListsDiscoveryCubit], re-keyed on their
/// identities so an auth flip rebuilds the cubit against the fresh
/// dependencies. The chosen [ListsGalleryKind] sits above that key, so it
/// survives the rebuild.
class ExploreListsTab extends ConsumerStatefulWidget {
  /// Creates the Lists tab.
  const ExploreListsTab({super.key});

  @override
  ConsumerState<ExploreListsTab> createState() => _ExploreListsTabState();
}

class _ExploreListsTabState extends ConsumerState<ExploreListsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // The state creates its service before awaiting initialization. Watching
    // the state re-keys discovery when a new service becomes available.
    final curatedState = ref.watch(curatedListsStateProvider);
    final service = ref.watch(curatedListsStateProvider.notifier).service;
    final curatedRepository = ref.watch(curatedListRepositoryProvider);
    final thumbnailPolicy = ref.watch(curatedListThumbnailFilterProvider);
    final peopleRepository = ref.watch(peopleListsRepositoryProvider);
    final blocklistVersion = ref.watch(blocklistVersionProvider);
    final blockFilter = ref.watch(listsDiscoveryBlockFilterProvider);
    ref.watch(currentAuthStateProvider);
    final viewerPubkey = ref.watch(authServiceProvider).currentPublicKeyHex;
    // Series have a tab of their own while they play in the series player.
    final excludeSeries = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.seriesPlayer),
    );

    return BlocProvider(
      create: (_) => ListsGalleryKindCubit(
        // The screenshot fixtures are video lists only.
        initialKind: ScreenshotMode.enabled
            ? ListsGalleryKind.videos
            : ListsGalleryKind.people,
      ),
      child: service == null && !curatedState.hasError
          ? const _LoadingGallery()
          : BlocProvider(
              key: ValueKey((
                service,
                curatedRepository,
                thumbnailPolicy,
                peopleRepository,
                viewerPubkey,
                blocklistVersion,
                curatedState.hasError,
                excludeSeries,
              )),
              create: (_) {
                final cubit = ListsDiscoveryCubit(
                  curatedListRepository: curatedRepository,
                  peopleListsRepository: peopleRepository,
                  viewerPubkey: viewerPubkey,
                  videoInitializationFailed: curatedState.hasError,
                  blockFilter: blockFilter,
                  excludeSeries: excludeSeries,
                  seed: ScreenshotMode.enabled
                      ? ListsDiscoveryState(
                          videoStatus: ListsDiscoveryColumnStatus.success,
                          peopleStatus: ListsDiscoveryColumnStatus.success,
                          videoLists: [
                            for (final list
                                in screenshotDiscoverListsFixtures())
                              CuratedListSearchResult(list),
                          ],
                        )
                      : null,
                );
                // Screenshot mode: deterministic fixtures instead of live relay
                // discovery, same pattern as the classics row in app_bootstrap.
                if (!ScreenshotMode.enabled) {
                  runDetached(
                    cubit.load(),
                    'load list discovery',
                    logName: 'ExploreListsTab',
                    category: LogCategory.ui,
                  );
                }
                return cubit;
              },
              child: ExploreListsView(
                onRetryVideoInitialization: () =>
                    ref.invalidate(curatedListsStateProvider),
              ),
            ),
    );
  }
}

/// View half: renders the discovery gallery from cubit state.
class ExploreListsView extends StatelessWidget {
  /// Creates the view. Requires a [ListsDiscoveryCubit] and a
  /// [ListsGalleryKindCubit] above it.
  @visibleForTesting
  const ExploreListsView({this.onRetryVideoInitialization, super.key});

  /// Rebuilds the saved-list service from acknowledged storage after recovery.
  final VoidCallback? onRetryVideoInitialization;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: VineTheme.onPrimary,
      backgroundColor: VineTheme.vineGreen,
      // Comes out from under the switch, not over it.
      edgeOffset: ListsGallery.switchBottom,
      onRefresh: () => context.read<ListsDiscoveryCubit>().load(),
      child: _ExploreGallery(
        people: const _PeopleListsGallery(),
        videos: _VideoListsGallery(
          onRetryInitialization: onRetryVideoInitialization,
        ),
      ),
    );
  }
}

/// The [ListsGallery] on Explore's ground color, showing the kind chosen in
/// the [ListsGalleryKindCubit].
class _ExploreGallery extends StatelessWidget {
  const _ExploreGallery({required this.people, required this.videos});

  final Widget people;
  final Widget videos;

  @override
  Widget build(BuildContext context) => ListsGallery(
    selected: context.watch<ListsGalleryKindCubit>().state,
    onSelected: context.read<ListsGalleryKindCubit>().select,
    people: people,
    videos: videos,
    // The design's darker container, same as the list detail's grid panel.
    ground: context.vineColors.surfaceContainerHigh,
  );
}

/// Discovered kind-30005 video lists.
class _VideoListsGallery extends StatelessWidget {
  const _VideoListsGallery({this.onRetryInitialization});

  final VoidCallback? onRetryInitialization;

  @override
  Widget build(BuildContext context) {
    final (
      initializationFailed,
      status,
      lists,
      awaitingThumbnails,
      hasMore,
      moreStatus,
    ) = context.select(
      (ListsDiscoveryCubit cubit) => (
        cubit.state.videoInitializationFailed,
        cubit.state.videoStatus,
        cubit.state.videoLists,
        cubit.state.videoListsAwaitingThumbnails,
        cubit.state.hasMoreVideoLists,
        cubit.state.videoMoreStatus,
      ),
    );
    if (initializationFailed) {
      return ListsGalleryPage(
        sliverBuilder: (context, _) => ListsGalleryMessage(
          text: context.l10n.listErrorLoading,
          onRetry: onRetryInitialization,
        ),
      );
    }
    final cubit = context.read<ListsDiscoveryCubit>();
    return _DiscoveryGrid(
      status: status,
      placeholder: const DivineListThumbnailSkeleton.videos(),
      itemCount: lists.length,
      hasMore: hasMore,
      moreStatus: moreStatus,
      onLoadMore: cubit.loadMoreVideoLists,
      onRetryMore: () => cubit.loadMoreVideoLists(retry: true),
      itemBuilder: (context, index) => _VideoListCard(
        // A list can drop out as it completes, so cards can change slots;
        // the key keeps one list's images from showing on another's card.
        key: ValueKey(lists[index].list.authorScopedId),
        result: lists[index],
        index: index,
        thumbnailsPending: awaitingThumbnails.contains(
          lists[index].list.authorScopedId,
        ),
      ),
    );
  }
}

class _VideoListCard extends StatelessWidget {
  const _VideoListCard({
    required this.result,
    required this.index,
    required this.thumbnailsPending,
    super.key,
  });

  final CuratedListSearchResult result;
  final int index;
  final bool thumbnailsPending;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: SemanticIds.listCard(index),
      container: true,
      child: DivineListThumbnail.videos(
        curatedList: result.list,
        videoCount: result.itemCount,
        thumbnailsPending: thumbnailsPending,
        onTap: () => _open(context),
      ),
    );
  }

  void _open(BuildContext context) {
    final list = result.list;
    final author = list.pubkey;
    if (author == null) return;
    Log.info(
      'Opening discovered video list: ${list.id}',
      category: LogCategory.ui,
    );
    runDetached(
      CuratedListByAuthorRouteData(
        pubkey: author,
        listId: list.id,
        // An index summary holds no video references, so the screen loads
        // the list by its address instead.
        $extra: CuratedListRouteExtra(
          listName: list.name,
          videoIds: result.isComplete ? list.videoEventIds : null,
          authorPubkey: list.pubkey,
          list: result.isComplete ? list : null,
        ),
      ).push<void>(context),
      'open discovered list',
      logName: 'VideoListsGallery',
      category: LogCategory.ui,
    );
  }
}

/// Discovered kind-30000 people lists.
class _PeopleListsGallery extends StatelessWidget {
  const _PeopleListsGallery();

  @override
  Widget build(BuildContext context) {
    final (status, lists, hasMore, moreStatus) = context.select(
      (ListsDiscoveryCubit cubit) => (
        cubit.state.peopleStatus,
        cubit.state.peopleLists,
        cubit.state.hasMorePeopleLists,
        cubit.state.peopleMoreStatus,
      ),
    );
    final cubit = context.read<ListsDiscoveryCubit>();
    return _DiscoveryGrid(
      status: status,
      placeholder: const DivineListThumbnailSkeleton.people(),
      itemCount: lists.length,
      hasMore: hasMore,
      moreStatus: moreStatus,
      onLoadMore: cubit.loadMorePeopleLists,
      onRetryMore: () => cubit.loadMorePeopleLists(retry: true),
      itemBuilder: (context, index) => _PeopleListCard(
        key: ValueKey(lists[index].addressableId),
        result: lists[index],
      ),
    );
  }
}

class _PeopleListCard extends StatelessWidget {
  const _PeopleListCard({required this.result, super.key});

  final PeopleListSearchResult result;

  @override
  Widget build(BuildContext context) {
    return DivineListThumbnail.people(
      userList: result.list,
      memberCount: result.memberCount,
      onTap: () {
        Log.info(
          'Opening discovered people list: ${result.list.id}',
          category: LogCategory.ui,
        );
        runDetached(
          PeopleListRouteData(
            listId: result.list.id,
            owner: result.ownerPubkey,
          ).push<void>(context),
          'open discovered people list',
          logName: 'PeopleListsGallery',
          category: LogCategory.ui,
        );
      },
    );
  }
}

/// How many cards before the end of a grid its next page starts loading.
const _loadMoreThreshold = 4;

/// One kind of list as a grid: card silhouettes while its source loads, and
/// a message when the source failed or found nothing.
///
/// Cards are built as they scroll into view. Building one of the last
/// [_loadMoreThreshold] asks for the next page, when there is
/// one; a spinner or a retry button stands under the cards while it loads or
/// after it failed.
class _DiscoveryGrid extends StatelessWidget {
  const _DiscoveryGrid({
    required this.status,
    required this.placeholder,
    required this.itemCount,
    required this.itemBuilder,
    required this.hasMore,
    required this.moreStatus,
    required this.onLoadMore,
    required this.onRetryMore,
  });

  final ListsDiscoveryColumnStatus status;

  /// The card silhouette shown while the lists load.
  final DivineListThumbnailSkeleton placeholder;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Whether another page follows the cards shown.
  final bool hasMore;

  /// Loading of the next page.
  final ListsDiscoveryMoreStatus moreStatus;

  /// Loads the next page.
  final Future<void> Function() onLoadMore;

  /// Loads the next page after it failed.
  final Future<void> Function() onRetryMore;

  Widget _buildCard(BuildContext context, int index) {
    if (hasMore &&
        moreStatus == ListsDiscoveryMoreStatus.idle &&
        index >= itemCount - _loadMoreThreshold) {
      // Not during the build: loading emits, and rebuilds this grid.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => runDetached(
          onLoadMore(),
          'load more discovered lists',
          logName: 'ExploreListsTab',
          category: LogCategory.ui,
        ),
      );
    }
    return itemBuilder(context, index);
  }

  @override
  Widget build(BuildContext context) {
    return ListsGalleryPage(
      sliverBuilder: (context, columns) {
        final footer = switch (moreStatus) {
          ListsDiscoveryMoreStatus.idle when itemCount > 0 || !hasMore => null,
          ListsDiscoveryMoreStatus.idle ||
          ListsDiscoveryMoreStatus.paused => DivineButton(
            type: DivineButtonType.secondary,
            size: DivineButtonSize.small,
            label: context.l10n.findPeopleLoadMore,
            onPressed: () => runDetached(
              onLoadMore(),
              'continue discovering lists',
              logName: 'ExploreListsTab',
              category: LogCategory.ui,
            ),
          ),
          ListsDiscoveryMoreStatus.loading => DivineCircularProgressIndicator(
            semanticsLabel: context.l10n.listsDiscoveryLoadingLabel,
          ),
          ListsDiscoveryMoreStatus.failure => _LoadMoreFailure(
            onRetry: onRetryMore,
          ),
        };
        if (itemCount > 0) {
          return SliverMainAxisGroup(
            slivers: [
              ListsGalleryCards(
                columns: columns,
                itemCount: itemCount,
                itemBuilder: _buildCard,
              ),
              if (footer != null) ListsGalleryFooter(child: footer),
            ],
          );
        }
        if (footer != null && status == ListsDiscoveryColumnStatus.success) {
          return ListsGalleryFooter(child: footer);
        }
        return switch (status) {
          ListsDiscoveryColumnStatus.initial ||
          ListsDiscoveryColumnStatus.loading => ListsGalleryLoading(
            card: placeholder,
            columns: columns,
          ),
          ListsDiscoveryColumnStatus.failure => ListsGalleryMessage(
            text: context.l10n.exploreErrorLoadingLists,
          ),
          ListsDiscoveryColumnStatus.success => ListsGalleryMessage(
            text: context.l10n.listsDiscoveryEmpty,
          ),
        };
      },
    );
  }
}

/// Says the next page failed, with a button that asks for it again.
class _LoadMoreFailure extends StatelessWidget {
  const _LoadMoreFailure({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Text(
          context.l10n.exploreErrorLoadingLists,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.onSurfaceMuted,
          ),
          textAlign: TextAlign.center,
        ),
        DivineButton(
          type: DivineButtonType.secondary,
          size: DivineButtonSize.small,
          label: context.l10n.searchTryAgain,
          onPressed: () => runDetached(
            onRetry(),
            'retry discovered lists page',
            logName: 'ExploreListsTab',
            category: LogCategory.ui,
          ),
        ),
      ],
    );
  }
}

/// The gallery as silhouettes when no curated-list service is available to
/// create the cubit.
class _LoadingGallery extends StatelessWidget {
  const _LoadingGallery();

  @override
  Widget build(BuildContext context) {
    return _ExploreGallery(
      people: ListsGalleryPage(
        sliverBuilder: (_, columns) => ListsGalleryLoading(
          card: const DivineListThumbnailSkeleton.people(),
          columns: columns,
        ),
      ),
      videos: ListsGalleryPage(
        sliverBuilder: (_, columns) => ListsGalleryLoading(
          card: const DivineListThumbnailSkeleton.videos(),
          columns: columns,
        ),
      ),
    );
  }
}
