// ABOUTME: Explore "Lists" tab — the discovery gallery: a People / Videos
// ABOUTME: switch and a create button over a grid of the chosen kind of list.
// ABOUTME: My Lists live on the profile's Lists tab, not here.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart'
    show
        FloatingHeaderSnapConfiguration,
        RenderSliverFloatingPersistentHeader,
        ScrollDirection;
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
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/collapsing_toggle.dart';
import 'package:openvine/widgets/create_list_action.dart';
import 'package:openvine/widgets/curated_list_recovery_read_only_notice.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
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
    return _GalleryGround(
      child: RefreshIndicator(
        color: VineTheme.onPrimary,
        backgroundColor: VineTheme.vineGreen,
        // Comes out from under the switch, not over it.
        edgeOffset: _galleryMargin + CollapsingToggle.height,
        onRefresh: () => context.read<ListsDiscoveryCubit>().load(),
        child: _KindStack(
          people: const _PeopleListsGallery(),
          videos: _VideoListsGallery(
            onRetryInitialization: onRetryVideoInitialization,
          ),
        ),
      ),
    );
  }
}

/// Space between the gallery and the edges of the tab.
const double _galleryMargin = 16;

/// Half the space between the switch and the first cards: this much belongs to
/// the switch, so cards passing under it never touch it.
const double _switchGap = 8;

/// How far the create button's 48px tap area reaches past the 44px it shows,
/// on each side.
const double _createButtonOverhang = 2;

/// Space under the last row of cards.
const double _galleryBottomMargin = 24;

/// Horizontal gap between the cards in a row.
const double _columnGap = 16;

/// Vertical gap between the rows of cards.
const double _cardGap = 20;

/// The gallery's ground color, the design's darker container, same as the
/// list detail's grid panel.
class _GalleryGround extends StatelessWidget {
  const _GalleryGround({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.vineColors.surfaceContainerHigh,
    child: child,
  );
}

/// Shows the gallery of the chosen kind and keeps the other one as it was
/// left, so going back to it finds the same scroll position.
///
/// On a change the cards slide across like the pages of Explore's own tabs,
/// while the switch stays put.
class _KindStack extends StatefulWidget {
  const _KindStack({required this.people, required this.videos});

  final Widget people;
  final Widget videos;

  @override
  State<_KindStack> createState() => _KindStackState();
}

class _KindStackState extends State<_KindStack>
    with SingleTickerProviderStateMixin {
  /// The page on screen: a kind's index at rest, in between on the way.
  late final AnimationController _page;

  /// Moves the one header to the chosen gallery, so that a screen reader stays
  /// on the switch it has just used.
  final GlobalKey _headerKey = GlobalKey();

  /// Takes the place of the tab's own controller for the gallery not chosen,
  /// so that a tap on the iOS status bar scrolls only the one on screen.
  final _hiddenScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _page = AnimationController(
      vsync: this,
      duration: kTabScrollDuration,
      value: context.read<ListsGalleryKindCubit>().state.index.toDouble(),
      upperBound: ListsGalleryKind.values.length - 1,
    )..addStatusListener(_onStatusChanged);
  }

  @override
  void dispose() {
    _page.dispose();
    _hiddenScroll.dispose();
    super.dispose();
  }

  /// Shows both galleries on the way, and one at rest.
  void _onStatusChanged(AnimationStatus _) => setState(() {});

  void _onKindChanged(BuildContext context, ListsGalleryKind kind) {
    final target = kind.index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _page.value = target;
    } else {
      // The curve a tab page slides with.
      _page.animateTo(target, curve: Curves.ease);
    }

    // The destination may have been scrolled while a segment had keyboard
    // focus. Once the header has moved there, reveal it without moving the cards.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final header = _headerKey.currentContext
          ?.findAncestorRenderObjectOfType<
            RenderSliverFloatingPersistentHeader
          >();
      header?.maybeStartSnapAnimation(ScrollDirection.forward);
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<ListsGalleryKindCubit>().state;
    final tabScroll = PrimaryScrollController.maybeOf(context);
    return BlocListener<ListsGalleryKindCubit, ListsGalleryKind>(
      listener: _onKindChanged,
      // Keeps the cards that slide away off whatever is beside the tab.
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Two on a phone, more on a wider window with the large-screen
            // layouts.
            final columns = context.adaptiveLayout.gridColumns(
              compact: 2,
              width: constraints.maxWidth - 2 * _galleryMargin,
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                // The chosen one goes on top, so the cards scrolled up in the
                // other pass under the header.
                for (final kind in [
                  ...ListsGalleryKind.values.where((kind) => kind != selected),
                  selected,
                ])
                  _KindLayer(
                    key: ValueKey(kind),
                    isSelected: kind == selected,
                    isMoving: _page.isAnimating,
                    child: _PagePosition(
                      page: _page,
                      index: kind.index,
                      columns: columns,
                      header: kind == selected
                          ? _GalleryHeader(key: _headerKey)
                          : null,
                      child: PrimaryScrollController(
                        controller: kind == selected
                            ? tabScroll ?? _hiddenScroll
                            : _hiddenScroll,
                        child: switch (kind) {
                          ListsGalleryKind.people => widget.people,
                          ListsGalleryKind.videos => widget.videos,
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One gallery of the [_KindStack]. The one not chosen is seen only while the
/// cards slide, and never takes touches, focus or semantics.
class _KindLayer extends StatelessWidget {
  const _KindLayer({
    required this.isSelected,
    required this.isMoving,
    required this.child,
    super.key,
  });

  final bool isSelected;
  final bool isMoving;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isSeen = isSelected || isMoving;
    return Offstage(
      offstage: !isSeen,
      child: TickerMode(
        enabled: isSeen,
        child: IgnorePointer(
          ignoring: !isSelected,
          child: ExcludeSemantics(excluding: !isSelected, child: child),
        ),
      ),
    );
  }
}

/// Tells one gallery where it is, how many columns fit, and what goes above its
/// cards.
class _PagePosition extends InheritedWidget {
  const _PagePosition({
    required this.page,
    required this.index,
    required this.columns,
    required this.header,
    required super.child,
  });

  /// The page on screen, as in [_KindStackState._page].
  final Animation<double> page;

  /// The page this gallery is.
  final int index;

  /// The cards in a row. Measured here once: measured inside the scroll view it
  /// would rebuild every card on every frame of a scroll.
  final int columns;

  /// The shared [_GalleryHeader], when this gallery is selected.
  final Widget? header;

  static _PagePosition of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PagePosition>()!;

  @override
  bool updateShouldNotify(_PagePosition oldWidget) =>
      page != oldWidget.page ||
      index != oldWidget.index ||
      columns != oldWidget.columns ||
      header != oldWidget.header;
}

/// The part of a gallery under the switch, as wide as the tab, that slides a
/// page across when the kind changes.
class _SlidingCards extends StatelessWidget {
  const _SlidingCards({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final position = _PagePosition.of(context);
    final direction = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    return AnimatedBuilder(
      animation: position.page,
      builder: (context, child) => FractionalTranslation(
        translation: Offset(
          direction * (position.index - position.page.value),
          0,
        ),
        child: child,
      ),
      // Keep the moving header outside this focus boundary so switching
      // galleries doesn't unfocus the segment that triggered the switch.
      child: ExcludeFocus(excluding: position.header == null, child: child),
    );
  }
}

/// The scroll view of one kind of list: the switch on top, then the sliver
/// [sliverBuilder] makes for the number of columns that fit.
///
/// The switch scrolls away with the cards and comes back whole as soon as
/// the viewer scrolls up, wherever they are.
class _GalleryScrollView extends StatefulWidget {
  const _GalleryScrollView({required this.sliverBuilder});

  final Widget Function(BuildContext context, int columns) sliverBuilder;

  @override
  State<_GalleryScrollView> createState() => _GalleryScrollViewState();
}

class _GalleryScrollViewState extends State<_GalleryScrollView>
    with TickerProviderStateMixin {
  GlobalKey _floatingHeaderKey = GlobalKey();
  bool _reduceMotion = false;

  RenderSliverFloatingPersistentHeader? get _floatingHeader {
    final renderObject = _floatingHeaderKey.currentContext?.findRenderObject();
    return renderObject is RenderSliverFloatingPersistentHeader
        ? renderObject
        : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion == _reduceMotion) return;

    // Flutter caches the duration of the first snap. Recreate the header and
    // restore its visibility if it was floating over the scrolled cards.
    final wasVisible = _floatingHeader?.geometry?.visible ?? false;
    final newKey = GlobalKey();
    _floatingHeaderKey = newKey;
    _reduceMotion = reduceMotion;
    if (wasVisible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _floatingHeaderKey != newKey) return;
        _floatingHeader?.maybeStartSnapAnimation(ScrollDirection.forward);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final position = _PagePosition.of(context);
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPersistentHeader(
          key: _floatingHeaderKey,
          floating: true,
          delegate: _FloatingGalleryHeader(
            vsync: this,
            duration: _reduceMotion
                ? Duration.zero
                : CollapsingToggle.transitionDuration,
            child: _GalleryGround(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  _galleryMargin,
                  _galleryMargin,
                  _galleryMargin - _createButtonOverhang,
                  _switchGap,
                ),
                child:
                    position.header ??
                    const SizedBox(height: CollapsingToggle.height),
              ),
            ),
          ),
        ),
        const _GalleryRecoveryNotice(),
        widget.sliverBuilder(context, position.columns),
      ],
    );
  }
}

class _FloatingGalleryHeader extends SliverPersistentHeaderDelegate {
  const _FloatingGalleryHeader({
    required this.vsync,
    required this.duration,
    required this.child,
  });

  @override
  final TickerProvider vsync;
  final Duration duration;
  final Widget child;

  @override
  double get minExtent => _galleryMargin + CollapsingToggle.height + _switchGap;

  @override
  double get maxExtent => minExtent;

  @override
  FloatingHeaderSnapConfiguration get snapConfiguration =>
      FloatingHeaderSnapConfiguration(
        curve: Curves.easeInOut,
        duration: duration,
      );

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;

  @override
  bool shouldRebuild(_FloatingGalleryHeader oldDelegate) =>
      child != oldDelegate.child || duration != oldDelegate.duration;
}

class _GalleryRecoveryNotice extends ConsumerWidget {
  const _GalleryRecoveryNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(curatedListsStateProvider);
    final service = ref.read(curatedListsStateProvider.notifier).service;
    if (!(service?.recoveryNeedsRepair ?? false)) {
      return const SliverToBoxAdapter();
    }

    return const SliverToBoxAdapter(
      child: _SlidingCards(child: CuratedListRecoveryReadOnlyNotice()),
    );
  }
}

/// The kind switch, and the button that creates a list across from it.
class _GalleryHeader extends StatelessWidget {
  const _GalleryHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _KindSwitch(),
          ),
        ),
        CreateListAction(
          builder: (context, onCreate) => DivineIconButton(
            icon: DivineIconName.plus,
            type: DivineIconButtonType.secondary,
            size: DivineIconButtonSize.small,
            semanticLabel: context.l10n.listCreateNewList,
            onPressed: onCreate,
          ),
        ),
      ],
    );
  }
}

/// Chooses which kind of list the gallery shows.
class _KindSwitch extends StatelessWidget {
  const _KindSwitch();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return CollapsingToggle<ListsGalleryKind>(
      segments: [
        for (final kind in ListsGalleryKind.values)
          CollapsingSegment(
            value: kind,
            label: switch (kind) {
              ListsGalleryKind.people => l10n.peopleListsPeopleLabel,
              ListsGalleryKind.videos => l10n.searchVideosSectionHeader,
            },
            icon: switch (kind) {
              ListsGalleryKind.people => DivineIconName.users,
              ListsGalleryKind.videos => DivineIconName.play,
            },
          ),
      ],
      selected: context.watch<ListsGalleryKindCubit>().state,
      onChanged: context.read<ListsGalleryKindCubit>().select,
    );
  }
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
      thumbnailsPending,
    ) = context.select(
      (ListsDiscoveryCubit cubit) => (
        cubit.state.videoInitializationFailed,
        cubit.state.videoStatus,
        cubit.state.videoLists,
        cubit.state.videoThumbnailsPending,
      ),
    );
    if (initializationFailed) {
      return _GalleryScrollView(
        sliverBuilder: (context, _) => _GalleryMessage(
          text: context.l10n.listErrorLoading,
          onRetry: onRetryInitialization,
        ),
      );
    }
    return _DiscoveryGrid(
      status: status,
      placeholder: const DivineListThumbnailSkeleton.videos(),
      itemCount: lists.length,
      itemBuilder: (context, index) => _VideoListCard(
        // A list can drop out as it completes, so cards can change slots;
        // the key keeps one list's images from showing on another's card.
        key: ValueKey(lists[index].list.authorScopedId),
        result: lists[index],
        index: index,
        thumbnailsPending: thumbnailsPending,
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
    final (status, lists) = context.select(
      (ListsDiscoveryCubit cubit) =>
          (cubit.state.peopleStatus, cubit.state.peopleLists),
    );
    return _DiscoveryGrid(
      status: status,
      placeholder: const DivineListThumbnailSkeleton.people(),
      itemCount: lists.length,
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

/// One kind of list as a grid: card silhouettes while its source loads, and
/// a message when the source failed or found nothing.
class _DiscoveryGrid extends StatelessWidget {
  const _DiscoveryGrid({
    required this.status,
    required this.placeholder,
    required this.itemCount,
    required this.itemBuilder,
  });

  final ListsDiscoveryColumnStatus status;

  /// The card silhouette shown while the lists load.
  final DivineListThumbnailSkeleton placeholder;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return _GalleryScrollView(
      sliverBuilder: (context, columns) {
        if (itemCount > 0) {
          return _CardGrid(
            columns: columns,
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          );
        }
        return switch (status) {
          ListsDiscoveryColumnStatus.initial ||
          ListsDiscoveryColumnStatus.loading => _LoadingGrid(
            card: placeholder,
            columns: columns,
          ),
          ListsDiscoveryColumnStatus.failure => _GalleryMessage(
            text: context.l10n.exploreErrorLoadingLists,
          ),
          ListsDiscoveryColumnStatus.success => _GalleryMessage(
            text: context.l10n.listsDiscoveryEmpty,
          ),
        };
      },
    );
  }
}

/// Space above and below the cards, loaded or loading.
const _gridPadding = EdgeInsets.only(
  top: _switchGap,
  bottom: _galleryBottomMargin,
);

/// Space beside the cards, loaded or loading. It slides along with them.
const _gridSideMargins = EdgeInsets.symmetric(horizontal: _galleryMargin);

/// A sliver grid that builds its rows of cards as they come into view.
class _CardGrid extends StatelessWidget {
  const _CardGrid({
    required this.columns,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int columns;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: _gridPadding,
      sliver: SliverList.separated(
        itemCount: (itemCount / columns).ceil(),
        separatorBuilder: (_, _) => const SizedBox(height: _cardGap),
        itemBuilder: (context, row) => _SlidingCards(
          child: Padding(
            padding: _gridSideMargins,
            child: _CardRow(
              columns: columns,
              firstIndex: row * columns,
              itemCount: itemCount,
              itemBuilder: itemBuilder,
            ),
          ),
        ),
      ),
    );
  }
}

/// The cards from [firstIndex] on that fill one row of [columns] columns.
class _CardRow extends StatelessWidget {
  const _CardRow({
    required this.columns,
    required this.firstIndex,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int columns;
  final int firstIndex;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: _columnGap,
      children: [
        for (var i = firstIndex; i < firstIndex + columns; i++)
          Expanded(
            child: i < itemCount
                ? itemBuilder(context, i)
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

/// Rows of silhouettes while a grid loads: enough to fill a phone's height,
/// so the grid reads as "cards are coming" rather than as empty space.
const _loadingRowCount = 4;

/// A sliver grid of card silhouettes, shimmering, announced once as loading.
///
/// Stands in for the lists that have not arrived yet, with the same card
/// geometry, so nothing shifts when they do.
class _LoadingGrid extends StatelessWidget {
  const _LoadingGrid({required this.card, required this.columns});

  final DivineListThumbnailSkeleton card;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: _gridPadding,
      sliver: SliverToBoxAdapter(
        child: Semantics(
          label: context.l10n.listsDiscoveryLoadingLabel,
          child: _SlidingCards(
            child: Padding(
              padding: _gridSideMargins,
              child: ListSkeletonizer(
                child: Column(
                  spacing: _cardGap,
                  children: [
                    for (var row = 0; row < _loadingRowCount; row++)
                      _CardRow(
                        columns: columns,
                        firstIndex: row * columns,
                        itemCount: _loadingRowCount * columns,
                        itemBuilder: (_, _) => card,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The gallery as silhouettes when no curated-list service is available to
/// create the cubit.
class _LoadingGallery extends StatelessWidget {
  const _LoadingGallery();

  @override
  Widget build(BuildContext context) {
    return _GalleryGround(
      child: _KindStack(
        people: _GalleryScrollView(
          sliverBuilder: (_, columns) => _LoadingGrid(
            card: const DivineListThumbnailSkeleton.people(),
            columns: columns,
          ),
        ),
        videos: _GalleryScrollView(
          sliverBuilder: (_, columns) => _LoadingGrid(
            card: const DivineListThumbnailSkeleton.videos(),
            columns: columns,
          ),
        ),
      ),
    );
  }
}

/// Message centered in the space under the switch, with a retry button when
/// [onRetry] is given.
class _GalleryMessage extends StatelessWidget {
  const _GalleryMessage({required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final onRetry = this.onRetry;
    return SliverFillRemaining(
      hasScrollBody: false,
      child: _SlidingCards(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                Text(
                  text,
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.onSurfaceMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (onRetry != null)
                  DivineButton(
                    type: DivineButtonType.secondary,
                    size: DivineButtonSize.small,
                    label: context.l10n.searchTryAgain,
                    onPressed: onRetry,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
