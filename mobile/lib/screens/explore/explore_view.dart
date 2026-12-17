// ABOUTME: Explore view — owns the tab bar/controller and delegates tab
// ABOUTME: configuration to ExploreTabsCubit and content to tab widgets.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/explore_tabs/explore_tabs_cubit.dart';
import 'package:openvine/blocs/featured_tabs/featured_tabs_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/reduced_motion_tab_controller_mixin.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/classic_vines_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/featured_tabs_providers.dart';
import 'package:openvine/providers/for_you_provider.dart';
import 'package:openvine/providers/route_feed_providers.dart';
import 'package:openvine/providers/tab_visibility_provider.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/router/routes/find_people_routes.dart';
import 'package:openvine/router/routes/search_routes.dart';
import 'package:openvine/screens/explore/explore_screen.dart';
import 'package:openvine/screens/explore/widgets/explore_feed_content.dart';
import 'package:openvine/screens/explore/widgets/explore_tab_bar.dart';
import 'package:openvine/screens/explore/widgets/explore_tab_view.dart';
import 'package:openvine/screens/search_results/view/search_results_page.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_apps_platform_support.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/nav_rounded_shell.dart';
import 'package:openvine/widgets/screen_frame_trace_scope.dart';
import 'package:unified_logger/unified_logger.dart';

/// The explore screen body. Provided an [ExploreTabsCubit] by [ExploreScreen].
class ExploreView extends ConsumerStatefulWidget {
  /// Creates the explore view, optionally selecting [initialTabName].
  const ExploreView({this.initialTabName, this.initialTabSlug, super.key});

  /// Optional tab name to select on first build.
  final String? initialTabName;

  /// Raw URL slug, resolved against the featured tab once its configuration
  /// arrives. Unmatched slugs leave the default tab selected.
  final String? initialTabSlug;

  @override
  ConsumerState<ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends ConsumerState<ExploreView>
    with TickerProviderStateMixin, ReducedMotionTabControllerMixin {
  // Feed mode and videos are derived from URL + providers - no internal state.

  /// Launch slug that matched no compiled tab name; kept until the featured
  /// configuration arrives so a deep link can still land on it.
  String? _pendingFeaturedSlug;

  /// Launch tab name, kept only until it has actually been selected.
  ///
  /// Launch intent must outlive the first frame, because a deep-linked
  /// optional tab (Classics, For You, Apps, featured) may not exist yet when
  /// the controller is first built. It must not outlive *landing* on that tab:
  /// availability now keeps changing for the whole session — the featured
  /// configuration polls and refetches on every foreground — and a launch name
  /// that still wins on the tenth availability change drags the user back off
  /// whatever tab they since chose.
  String? _pendingInitialTabName;

  /// Refetches the featured configuration on foreground so a backend kill
  /// switch lands without waiting out the poll interval.
  late final AppLifecycleListener _lifecycleListener;
  ProviderSubscription<FeaturedTabAudience>? _featuredTabAgeGateSubscription;

  ExploreTabsCubit get _tabs => context.read<ExploreTabsCubit>();
  ExploreTabsState get _tabsState => _tabs.state;

  @override
  int get tabCount => _tabsState.tabCount;

  @override
  int get initialTabIndex => _indexForTabName();

  /// Index the controller should open on, resolved by name.
  ///
  /// [previousTabName] is the tab the user was on before a rebuild (resolved
  /// while the old availability flags were still in effect). Resolution order:
  /// unspent launch tab > previous tab > persisted tab. Falls back by name —
  /// never by raw index, because indices shift when optional tabs appear or
  /// disappear.
  int _indexForTabName({String? previousTabName}) {
    final persistedTabName = ref.read(exploreTabNameProvider);
    final targetTabName =
        _pendingInitialTabName ?? previousTabName ?? persistedTabName;
    final index = _tabsState.indexForName(targetTabName);

    Log.info(
      '🎯 ExploreScreen: Using tab "$targetTabName" -> index $index',
      name: 'ExploreScreen',
      category: LogCategory.ui,
    );

    return index;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncTabController();
  }

  @override
  void initState() {
    super.initState();

    _pendingInitialTabName = widget.initialTabName;

    // Only a slug the compiled tab names did not claim can be the featured
    // one; anything else was already resolved into initialTabName.
    if (widget.initialTabName == null) {
      _pendingFeaturedSlug = widget.initialTabSlug;
    }

    // The first controller is built in didChangeDependencies; release the
    // launch tab as soon as that build could have landed on it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _consumePendingInitialTabName();
    });

    _lifecycleListener = AppLifecycleListener(
      onResume: () => runDetached(
        context.read<FeaturedTabsCubit>().refresh(),
        'refresh featured tabs on resume',
        logName: 'ExploreView',
        category: LogCategory.ui,
      ),
    );
    _featuredTabAgeGateSubscription = ref.listenManual(
      featuredTabAgeGateProvider,
      (previous, next) {
        if (previous != next) {
          runDetached(
            context.read<FeaturedTabsCubit>().refresh(),
            'refresh featured tabs after age gate change',
            logName: 'ExploreView',
            category: LogCategory.ui,
          );
        }
      },
    );

    // Track Explore-specific data load completion from child tabs. A
    // featured-tab link opens on a tab whose configuration is still loading,
    // so its launch tab is not known yet.
    _tabs.trackScreenLoad(
      initialTabName: _pendingFeaturedSlug != null
          ? null
          : _pendingInitialTabName ?? ref.read(exploreTabNameProvider),
    );

    // Load top hashtags for trending navigation
    runDetached(
      _loadHashtags(),
      'load explore hashtags',
      logName: 'ExploreView',
      category: LogCategory.ui,
    );

    // Listen for tab changes - no need to clear active video (router-driven).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return; // Don't use ref if widget is disposed

      ref.listenManual(tabVisibilityProvider, (prev, next) {
        if (next != 2) {
          // This tab (Explore = tab 2) is no longer visible
          Log.info(
            '🔄 Tab 2 (Explore) hidden',
            name: 'ExploreScreen',
            category: LogCategory.ui,
          );
        }
      });
    });
  }

  /// Returns the featured tab name when the launch URL named its configured
  /// slug.
  String? _resolvePendingFeaturedSlug(FeaturedTabConfig? featuredTab) {
    final slug = _pendingFeaturedSlug;
    if (slug == null || featuredTab == null) return null;
    return slug == featuredTab.slug ? exploreFeaturedTabName : null;
  }

  void _consumePendingFeaturedSlug() {
    _pendingFeaturedSlug = null;
  }

  /// Drops both launch targets once the user has chosen a tab themselves.
  ///
  /// The featured slug is the more damaging of the two to leave pending: its
  /// configuration can resolve a whole poll interval later — or whenever
  /// `starts_at` opens — so an unspent slug pulls the user off their tab long
  /// after they moved.
  void _spendLaunchIntent() {
    _pendingInitialTabName = null;
    _pendingFeaturedSlug = null;
  }

  /// Releases the launch tab once it exists to be selected.
  ///
  /// A launch name for a tab that has not appeared yet is kept, so a deep link
  /// to an optional tab still lands when its availability resolves.
  void _consumePendingInitialTabName() {
    final pending = _pendingInitialTabName;
    if (pending == null) return;
    if (!_tabsState.tabNames.contains(pending)) return;
    _pendingInitialTabName = null;
  }

  Future<void> _loadHashtags() async {
    await _tabs.loadHashtags();
    // Trigger UI update to show loaded hashtags immediately
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _featuredTabAgeGateSubscription?.close();
    super.dispose();
  }

  void _openSearchPage() {
    runDetached(
      _navigateToSearchResults(),
      'open explore search',
      logName: 'ExploreView',
      category: LogCategory.ui,
    );
  }

  Future<void> _navigateToSearchResults() async {
    await const SearchRouteData(
      focus: SearchResultsPage.requestFocusQueryValue,
    ).push<void>(context);
  }

  @override
  void onTabChanged() {
    if (!mounted) return;

    // Reached by a tap and by a swipe across TabBarView, but not by the
    // programmatic resyncs — those install a fresh controller, which does not
    // notify. So this is the point where a choice is known to be the user's.
    _spendLaunchIntent();

    final index = tabController.index;
    final tabName = _tabsState.nameForIndex(index);

    // Persist the selected tab by stable name because optional tabs can shift
    // raw indices while Explore is alive.
    ref.read(exploreTabNameProvider.notifier).state = tabName;

    // Track tab change
    _tabs.trackTabChange(tabName);

    // Exit feed or hashtag mode when user switches tabs
    _resetToDefaultState();
  }

  void _resetToDefaultState() {
    if (!mounted) return;

    final pageContext = ref.read(pageContextProvider);
    final shouldReset =
        pageContext.whenOrNull(data: (ctx) => ctx.videoIndex != null) ?? false;

    if (shouldReset) {
      // Navigate back to grid mode (no videoIndex) — URL drives UI state.
      // TabController's index persists across route changes.
      context.go(ExploreScreen.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(exploreTabVideoUpdateListenerProvider);

    // Keep optional tabs in the list while their last availability is
    // rechecked.
    final classicsAvailable =
        ref.watch(classicVinesAvailableProvider).value ?? false;
    // Production serves creators=new. Other deployments must opt in after
    // verification because older APIs ignore the filter.
    final usesProductionApi = ref.watch(
      currentEnvironmentProvider.select(
        (config) => config.apiBaseUrl == productionApiBaseUrl,
      ),
    );
    final newCreatorsAvailable =
        (usesProductionApi ||
            ref.watch(buildConfigurationProvider).newDivinersBackendVerified) &&
        (ref.watch(funnelcakeAvailableProvider).value ?? false);
    final forYouAvailable = ref.watch(forYouAvailableProvider);
    final appsAvailable =
        nostrAppsSandboxSupported &&
        ref.watch(isFeatureEnabledProvider(FeatureFlag.integratedApps));
    final seriesAvailable = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.seriesPlayer),
    );

    // The audience listener clears the cubit's tab synchronously. Rebuild in
    // that same frame rather than waiting for its asynchronous stream event.
    ref.watch(featuredTabAgeGateProvider);
    final featuredTab = context.select(
      (FeaturedTabsCubit cubit) => cubit.state.tab,
    );

    final previousState = _tabsState;
    _tabs.updateAvailability(
      classicsAvailable: classicsAvailable,
      newCreatorsAvailable: newCreatorsAvailable,
      forYouAvailable: forYouAvailable,
      appsAvailable: appsAvailable,
      seriesAvailable: seriesAvailable,
      featuredTab: featuredTab,
    );

    if (_tabsState != previousState) {
      // Resolve the current tab name using the PREVIOUS state, because indices
      // are about to shift.
      final previousTabName = previousState.nameForIndex(tabController.index);
      // A deep link to the configured featured slug can only resolve once the
      // configuration has arrived, so honour it on the rebuild that adds the
      // tab rather than on first build.
      final shouldConsumePendingFeaturedSlug =
          _pendingFeaturedSlug != null && featuredTab != null;
      final resolvedFeaturedSlug = _resolvePendingFeaturedSlug(featuredTab);
      syncTabController(
        index: _indexForTabName(
          previousTabName: resolvedFeaturedSlug ?? previousTabName,
        ),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (shouldConsumePendingFeaturedSlug) _consumePendingFeaturedSlug();
        _consumePendingInitialTabName();
      });
    }

    // Derive feed mode from URL
    final isInFeedMode =
        ref
            .watch(pageContextProvider)
            .whenOrNull(
              data: (ctx) =>
                  ctx.type == RouteType.explore && ctx.videoIndex != null,
            ) ??
        false;

    // Hide tabs when in feed mode (watching a video)
    if (isInFeedMode) {
      return _buildContent();
    }

    final grid = NavRoundedShell(
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _ExploreSearchHeader(
                showFindPeople: ref.watch(
                  isFeatureEnabledProvider(FeatureFlag.findPeople),
                ),
                onSearch: _openSearchPage,
              ),
            ),
          ),
          // Inner top radius is 2 px larger than the outer shell corners (30)
          // so the tabs container visibly sits inside the nav-rounded shell.
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(VineTheme.shellInnerCornerRadius),
              ),
              child: ColoredBox(
                color: context.vineColors.isLight
                    ? context.vineColors.surface
                    : context.vineColors.surfaceContainerHigh,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    ExploreTabBar(
                      controller: tabController,
                      tabsState: _tabsState,
                      onTap: _onTabTap,
                    ),
                    Expanded(child: _buildContent()),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    // The feed mode above has the fullscreen feed's own trace.
    return ScreenFrameTraceScope(screen: .explore, child: grid);
  }

  void _onTabTap(int index) {
    // Covers tapping the already-active tab, which changes no index and so
    // never reaches onTabChanged.
    _spendLaunchIntent();

    // Tapping the active tab exits feed/hashtag mode; otherwise switching tabs
    // resets to grid mode if needed.
    if (index == tabController.index) {
      final isInFeedMode =
          ref
              .read(pageContextProvider)
              .whenOrNull(data: (ctx) => ctx.videoIndex != null) ??
          false;
      if (isInFeedMode) {
        _resetToDefaultState();
      }
    } else {
      _resetToDefaultState();
    }
  }

  Widget _buildContent() {
    // Derive mode from URL (single source of truth) instead of internal state.
    return ref
        .watch(pageContextProvider)
        .when(
          data: (ctx) {
            final isInFeedMode =
                ctx.type == RouteType.explore && ctx.videoIndex != null;

            if (isInFeedMode) {
              return ExploreFeedContent(
                key: const Key('explore-feed'),
                startIndex: ctx.videoIndex ?? 0,
              );
            }

            return ExploreTabView(
              controller: tabController,
              tabsState: _tabsState,
            );
          },
          loading: () => const Center(child: BrandedLoadingIndicator()),
          error: (_, _) => Center(
            child: Text(
              context.l10n.commonSomethingWentWrong,
              style: VineTheme.bodyMediumFont(color: VineTheme.error),
            ),
          ),
        );
  }
}

/// Keeps discovery alongside search, stacking only when space or text needs it.
class _ExploreSearchHeader extends StatelessWidget {
  const _ExploreSearchHeader({
    required this.showFindPeople,
    required this.onSearch,
  });

  final bool showFindPeople;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final search = DivineSearchBar(
      hintText: context.l10n.exploreSearchHint,
      readOnly: true,
      onTap: onSearch,
      semanticIdentifier: SemanticIds.exploreSearchBar,
    );
    if (!showFindPeople) return search;
    final people = DivineButton(
      label: context.l10n.findPeopleTitle,
      leadingIcon: DivineIconName.userPlus,
      type: DivineButtonType.secondary,
      size: DivineButtonSize.small,
      maxLines: 2,
      onPressed: () =>
          unawaited(const FindPeopleRouteData().push<void>(context)),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
        if (constraints.maxWidth < 480 || largeText) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              search,
              Align(alignment: AlignmentDirectional.centerEnd, child: people),
            ],
          );
        }
        return Row(
          spacing: 12,
          children: [
            Expanded(child: search),
            people,
          ],
        );
      },
    );
  }
}
