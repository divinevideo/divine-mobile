// ABOUTME: Composable video grid widget with automatic broken video filtering
// ABOUTME: Reusable component for Explore, Hashtag, and Search screens

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' hide AspectRatio;
import 'package:openvine/blocs/owner_video_actions/owner_video_actions_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/scroll_pagination_mixin.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/creator_delete_enforcement_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/safe_sliver_masonry_grid.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/feed_refresh_control.dart';
import 'package:openvine/widgets/owner_video_actions_sheet.dart';
import 'package:openvine/widgets/owner_video_actions_tile.dart';
import 'package:openvine/widgets/user_name.dart';
import 'package:openvine/widgets/video_grid_preview.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';

/// Extra off-screen distance the grid keeps built, expressed as a multiple of
/// the viewport height applied on each side of the visible area.
///
/// The grid's default cache extent is only 250px, so thumbnails just off-screen
/// are disposed and have to reload (re-flicker through their blurhash) the
/// moment they scroll back in during fast scrolling. Keeping a couple of
/// screens built on either side avoids that churn while still bounding memory.
const double _gridCacheExtentScreens = 2;

/// Called with the videos a grid shows and the tapped one's [index].
///
/// [captureOrigin] reads the tapped tile, for a player that grows out of it.
/// Call it during the callback, before navigating, and only to open such a
/// player: reading the tile copies its picture. It returns `null` when the
/// tile should not grow, as [VideoTileOrigin.captureVideo] decides, and in
/// [ComposableVideoGrid]'s selection mode, where a tap toggles the tile.
typedef VideoGridTapCallback = void Function(
  List<VideoEvent> videos,
  int index,
  ValueGetter<VideoTileOrigin?> captureOrigin,
);

/// Composable video grid that automatically filters broken videos
/// and provides consistent styling across Explore, Hashtag, and Search screens.
///
/// Supports infinite scroll pagination via [onLoadMore] callback.
class ComposableVideoGrid extends ConsumerStatefulWidget {
  const ComposableVideoGrid({
    required this.videos,
    required this.onVideoTap,
    super.key,
    this.crossAxisCount = 2,
    this.thumbnailAspectRatio = 1,
    this.useMasonryLayout = false,
    this.padding,
    this.emptyBuilder,
    this.onRefresh,
    this.onLoadMore,
    this.isLoadingMore = false,
    this.hasMoreContent = false,
    this.fillViewport = false,
    this.loadMoreThreshold = 5,
    this.headerSlivers = const [],
    this.selectedVideoIds,
    this.topOuterRadius,
    this.backgroundColor,
    this.episodeNumberOf,
    this.revealedVideo,
  });

  final List<VideoEvent> videos;
  final VideoGridTapCallback onVideoTap;
  final int crossAxisCount;
  final double thumbnailAspectRatio;

  /// When true, each item determines its own aspect ratio from video
  /// dimensions. Square videos use 1:1, vertical videos use 2:3.
  final bool useMasonryLayout;
  final EdgeInsets? padding;
  final Widget Function()? emptyBuilder;
  final Future<void> Function()? onRefresh;

  /// Loads the next page: called when the viewer scrolls near the bottom and,
  /// with [fillViewport], when the grid leaves no room to scroll.
  final Future<void> Function()? onLoadMore;

  /// Whether more content is currently being loaded.
  final bool isLoadingMore;

  /// Whether there is more content available to load.
  final bool hasMoreContent;

  /// Continue after layout when the page leaves no room to scroll.
  /// Only enable on successful loads with bounded pagination. Leave this
  /// off on errors so a failed request waits for the viewer to retry.
  final bool fillViewport;

  /// Number of items from the bottom to trigger load more.
  final int loadMoreThreshold;

  /// Slivers rendered above the grid inside its scroll view, so they scroll
  /// away with the content (e.g. a list detail hero header). They stay mounted
  /// while the grid is empty or waiting for the broken-video filter.
  final List<Widget> headerSlivers;

  /// When non-null the grid is in selection mode: every tile shows a
  /// selection circle (checked for ids in this set), taps still go through
  /// [onVideoTap] — the caller decides they toggle — and the own-video
  /// long-press menu is suppressed.
  final Set<String>? selectedVideoIds;

  /// Panel color painted behind the grid content — and behind the empty
  /// state — below any [headerSlivers], with its top corners rounded by
  /// [topOuterRadius]. The panel extends to the bottom of the viewport when
  /// the content is shorter. `null` keeps the surface transparent.
  final Color? backgroundColor;

  /// Rounds the grid block's outer top corners by clipping the first row's
  /// outermost tiles (first tile's top-left, last first-row tile's
  /// top-right), so the grid reads as one container rounding into the
  /// surface above it. `null` keeps every tile on the default small radius.
  final double? topOuterRadius;

  /// The episode number a tile shows, for the episodes of a series, or null
  /// for a tile that is not one. Without it no tile shows a number.
  final int? Function(VideoEvent video)? episodeNumberOf;

  /// Names a video whose tile the grid scrolls into view, by the shortest way
  /// and without animating, each time it changes to one. A tile already in
  /// full view stays where it is. Going back to null scrolls to the last one
  /// again, in case the videos changed around it. For a grid kept behind a
  /// player, so it follows the videos played there.
  final ValueListenable<VideoEvent?>? revealedVideo;

  @override
  ConsumerState<ComposableVideoGrid> createState() =>
      _ComposableVideoGridState();
}

typedef _BuiltTile = ({BuildContext context, List<VideoEvent> videos});

class _ComposableVideoGridState extends ConsumerState<ComposableVideoGrid>
    with ScrollPaginationMixin {
  final ScrollController _scrollController = ScrollController();
  late final OwnerVideoActionsCubit _ownerVideoActionsCubit;

  /// The [VideoEvent.feedDedupKey] of the tile last asked for through
  /// [ComposableVideoGrid.revealedVideo].
  String? _revealKey;

  @override
  ScrollController get paginationScrollController => _scrollController;

  @override
  bool canLoadMore() =>
      widget.onLoadMore != null &&
      widget.hasMoreContent &&
      !widget.isLoadingMore;

  @override
  FutureOr<void> onLoadMore() => widget.onLoadMore?.call();

  @override
  void initState() {
    super.initState();
    _ownerVideoActionsCubit = OwnerVideoActionsCubit(
      contentDeletionService: () =>
          ref.read(contentDeletionServiceProvider.future),
      videoEventService: () => ref.read(videoEventServiceProvider),
      enforcementRepository: () =>
          ref.read(creatorDeleteEnforcementRepositoryProvider),
    );
    initPagination();
    widget.revealedVideo?.addListener(_onRevealRequested);
  }

  void _onRevealRequested() {
    // On release, once more for the last video: the list may have grown above
    // it since.
    final key = widget.revealedVideo?.value?.feedDedupKey ?? _revealKey;
    if (key == null) return;
    _revealKey = key;
    _revealAfterFrame(key);
  }

  /// Scrolls the tile of [key] into view once the frame is laid out, unless a
  /// newer request replaced it.
  ///
  /// The grid builds only the tiles near the viewport, so a tile further away
  /// is approached a step per frame until it is built.
  void _revealAfterFrame(String key) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || _revealKey != key || !_scrollController.hasClients) {
          return;
        }
        final position = _scrollController.position;
        final tiles = _builtTiles();
        if (tiles.isEmpty) return;
        final index = tiles.values.first.videos.indexWhere(
          (video) => video.feedDedupKey == key,
        );
        if (index < 0) return;

        final target = tiles[index]?.context.findRenderObject();
        if (target != null) {
          for (final policy in const [
            ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            ScrollPositionAlignmentPolicy.keepVisibleAtStart,
          ]) {
            position.ensureVisible(target, alignmentPolicy: policy);
          }
          return;
        }

        // No longer than what is built past the viewport, so no tile is
        // stepped over.
        final step = position.viewportDimension * _gridCacheExtentScreens;
        final from = position.pixels;
        position.jumpTo(
          (index > tiles.keys.first ? from + step : from - step).clamp(
            position.minScrollExtent,
            position.maxScrollExtent,
          ),
        );
        if (position.pixels != from) _revealAfterFrame(key);
      })
      ..ensureVisualUpdate();
  }

  /// The tiles the grid has built, by their index.
  Map<int, _BuiltTile> _builtTiles() {
    final tiles = <int, _BuiltTile>{};
    void visit(Element element) {
      final tile = element.widget;
      if (tile is _VideoItem) {
        tiles[tile.index] = (context: element, videos: tile.displayedVideos);
      } else {
        element.visitChildren(visit);
      }
    }

    context.visitChildElements(visit);
    return tiles;
  }

  @override
  void didUpdateWidget(ComposableVideoGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revealedVideo != widget.revealedVideo) {
      oldWidget.revealedVideo?.removeListener(_onRevealRequested);
      widget.revealedVideo?.addListener(_onRevealRequested);
    }
    if (widget.fillViewport && canLoadMore()) continuePagination();
  }

  @override
  void dispose() {
    widget.revealedVideo?.removeListener(_onRevealRequested);
    disposePagination();
    _scrollController.dispose();
    runDetached(
      _ownerVideoActionsCubit.close(),
      'close owner video actions cubit',
      logName: 'ComposableVideoGrid',
      category: LogCategory.ui,
    );
    super.dispose();
  }

  /// Pubkey of the signed-in viewer, or `null` when signed out.
  ///
  /// From the Nostr session, which knows the account as soon as its identity
  /// is: `NostrClient.publicKey` is `''` until the client's key refresh and
  /// notifies nobody when it fills (#6813, #8321), so an owner would lose the
  /// edit/delete affordance whenever that cache is cold.
  String? _resolveViewerPubkey() {
    // Read as a bool rather than comparing against `AuthState.authenticated`:
    // naming the enum would mean importing `services/auth_service.dart` into
    // the UI layer, which `check_ui_service_boundary.sh` forbids.
    // `AuthService.isAuthenticated` is defined as exactly that comparison.
    if (!ref.read(authServiceProvider).isAuthenticated) return null;
    return ref.read(nostrSessionProvider).signedInPubkey;
  }

  @override
  Widget build(BuildContext context) {
    // Identity gating for UI: auth state and the session's account are the
    // rebuild triggers.
    ref.watch(currentAuthStateProvider);
    ref.watch(nostrSessionProvider.select((s) => s.signedInPubkey));
    return VideoGridFilter(
      videos: widget.videos,
      builder: (context, videos) => _buildGrid(
        context,
        videos,
        _resolveViewerPubkey(),
        emptyBuilder: widget.emptyBuilder,
      ),
      loadingBuilder: widget.headerSlivers.isEmpty
          ? null
          : (context) => _buildGrid(
              context,
              const [],
              null,
              emptyBuilder: widget.videos.isEmpty && widget.emptyBuilder != null
                  ? widget.emptyBuilder
                  : () => const _VideoGridFilterLoadingIndicator(),
            ),
    );
  }

  Widget _buildGrid(
    BuildContext context,
    List<VideoEvent> videosToShow,
    String? viewerPubkey, {
    required Widget Function()? emptyBuilder,
  }) {
    final placeholderBuilder = videosToShow.isEmpty ? emptyBuilder : null;
    if (placeholderBuilder != null &&
        widget.onRefresh == null &&
        widget.headerSlivers.isEmpty) {
      return _withPanelBackground(placeholderBuilder());
    }

    // Starts the subscribed-list cache, which fetches subscribed lists'
    // videos into VideoEventService. The grid never reads its value.
    if (placeholderBuilder == null) {
      ref.watch(subscribedListVideoCacheProvider);
    }

    final screenSize = MediaQuery.sizeOf(context);
    final layout = context.adaptiveLayout;
    final cacheExtent = screenSize.height * _gridCacheExtentScreens;

    // Whether to render the load-more footer below the grid.
    final showLoadingIndicator =
        widget.isLoadingMore ||
        (widget.hasMoreContent && widget.onLoadMore != null);

    final gridPadding =
        widget.padding ??
        (widget.useMasonryLayout
            ? const EdgeInsets.all(4)
            : const EdgeInsets.all(12));

    // Keep one LayoutBuilder -> CustomScrollView tree across empty and
    // non-empty states so headerSlivers (e.g. an inline editor with focus)
    // keep their Element and State when videos arrive or clear.
    // The tiles need the column count to round the first row, so it is read
    // from the grid's width here rather than counted during layout. A box
    // builder does not run again while the grid scrolls.
    final scrollView = LayoutBuilder(
      builder: (context, constraints) {
        // 2 columns on a phone, and a column more at each breakpoint the grid
        // crosses.
        final responsiveCrossAxisCount = layout.gridColumns(
          compact: widget.crossAxisCount,
          width: constraints.maxWidth - gridPadding.horizontal,
        );
        // Masonry fills the shortest column start to end, so the first
        // [responsiveCrossAxisCount] items are the top row in column order.
        // Directional, not physical: under RTL the render object mirrors the
        // columns, so index 0 paints at the right — topStart follows it there,
        // while a physical topLeft would round mid-edge (#8453 review).
        BorderRadiusGeometry tileRadiusFor(int index) {
          const inner = Radius.circular(4);
          final outer = widget.topOuterRadius;
          if (outer == null || index >= responsiveCrossAxisCount) {
            return const BorderRadius.all(inner);
          }
          return BorderRadiusDirectional.only(
            topStart: index == 0 ? Radius.circular(outer) : inner,
            topEnd: index == responsiveCrossAxisCount - 1
                ? Radius.circular(outer)
                : inner,
            bottomStart: inner,
            bottomEnd: inner,
          );
        }

        Widget buildItem(BuildContext context, int index) {
          final video = videosToShow[index];
          final selectedIds = widget.selectedVideoIds;
          return _VideoItem(
            borderRadius: tileRadiusFor(index),
            video: video,
            aspectRatio: widget.thumbnailAspectRatio,
            onVideoTap: widget.onVideoTap,
            index: index,
            displayedVideos: videosToShow,
            viewerPubkey: viewerPubkey,
            onOwnerLongPress: () => _showVideoContextMenu(context, video),
            isSelected: selectedIds?.contains(video.id),
            episodeNumber: widget.episodeNumberOf?.call(video),
          );
        }

        final gridSliver = widget.useMasonryLayout
            ? SafeSliverMasonryGrid.count(
                crossAxisCount: responsiveCrossAxisCount,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childCount: videosToShow.length,
                itemBuilder: buildItem,
              )
            : SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: responsiveCrossAxisCount,
                  childAspectRatio: widget.thumbnailAspectRatio,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: videosToShow.length,
                itemBuilder: buildItem,
              );

        return CustomScrollView(
          controller: _scrollController,
          scrollCacheExtent: ScrollCacheExtent.pixels(cacheExtent),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ...widget.headerSlivers,
            if (placeholderBuilder != null)
              SliverFillRemaining(
                hasScrollBody: false,
                fillOverscroll: widget.backgroundColor != null,
                child: _withPanelBackground(placeholderBuilder()),
              )
            else if (widget.backgroundColor case final panelColor?) ...[
              DecoratedSliver(
                decoration: _panelDecoration(panelColor),
                sliver: SliverPadding(padding: gridPadding, sliver: gridSliver),
              ),
              if (showLoadingIndicator)
                SliverToBoxAdapter(
                  child: ColoredBox(
                    color: panelColor,
                    child: _LoadingMoreIndicator(
                      isLoading: widget.isLoadingMore,
                    ),
                  ),
                ),
              SliverFillRemaining(
                hasScrollBody: false,
                fillOverscroll: true,
                child: ColoredBox(color: panelColor),
              ),
            ] else ...[
              SliverPadding(padding: gridPadding, sliver: gridSliver),
              if (showLoadingIndicator)
                SliverToBoxAdapter(
                  child: _LoadingMoreIndicator(isLoading: widget.isLoadingMore),
                ),
            ],
          ],
        );
      },
    );

    return _wrapWithRefreshIndicator(
      context,
      NotificationListener<ScrollMetricsNotification>(
        onNotification: _handleGridResized,
        child: scrollView,
      ),
    );
  }

  /// Fills the viewport after a change in size that no widget update brings:
  /// the first layout, a loaded thumbnail's real shape or a taller window.
  bool _handleGridResized(ScrollMetricsNotification notification) {
    if (widget.fillViewport &&
        canLoadMore() &&
        notification.metrics.extentAfter == 0) {
      continuePagination();
      // The check waits for the end of a frame, and this one is already over.
      WidgetsBinding.instance.ensureVisualUpdate();
    }
    return false;
  }

  BoxDecoration _panelDecoration(Color color) => BoxDecoration(
    color: color,
    borderRadius: widget.topOuterRadius == null
        ? null
        : BorderRadius.vertical(top: Radius.circular(widget.topOuterRadius!)),
  );

  Widget _withPanelBackground(Widget child) {
    final panelColor = widget.backgroundColor;
    return panelColor == null
        ? child
        : DecoratedBox(
            decoration: _panelDecoration(panelColor),
            child: child,
          );
  }

  Widget _wrapWithRefreshIndicator(BuildContext context, Widget child) {
    if (widget.onRefresh == null) {
      return child;
    }

    return FeedRefreshControl(
      onRefresh: widget.onRefresh!,
      scrollController: _scrollController,
      child: child,
    );
  }

  /// Show the owner action sheet for a long-pressed video tile.
  ///
  /// [OwnerVideoActionsTile] decides ownership, so a non-owned tile never
  /// wires the gesture and never advertises the action to assistive tech.
  Future<void> _showVideoContextMenu(BuildContext context, VideoEvent video) =>
      showOwnerVideoActionsSheet(
        context: context,
        video: video,
        cubit: _ownerVideoActionsCubit,
        onEditRequested: () => VideoMetadataEditRouteData(
          videoId: video.id,
          $extra: video,
        ).push<void>(context),
      );
}

class _VideoItem extends StatelessWidget {
  const _VideoItem({
    required this.video,
    required this.aspectRatio,
    required this.onVideoTap,
    required this.index,
    required this.displayedVideos,
    required this.viewerPubkey,
    required this.onOwnerLongPress,
    this.isSelected,
    this.episodeNumber,
    this.borderRadius = const BorderRadius.all(Radius.circular(4)),
  });

  final VideoEvent video;
  final double aspectRatio;
  final VideoGridTapCallback onVideoTap;

  /// The signed-in viewer, resolved once per grid build.
  final String? viewerPubkey;

  /// Opens the own-video actions sheet; the tile wires it only for the owner.
  final VoidCallback onOwnerLongPress;
  final int index;
  final List<VideoEvent> displayedVideos;

  /// Selection-mode state: `null` outside selection mode, otherwise whether
  /// this tile is currently selected.
  final bool? isSelected;

  /// The episode number this tile shows, when it is an episode of a series.
  final int? episodeNumber;

  /// Clip radius for this tile; the grid enlarges the outer top corners of
  /// the first row when [ComposableVideoGrid.topOuterRadius] is set.
  final BorderRadiusGeometry borderRadius;

  /// Room the selection circle or episode number takes at the top.
  static const double _badgeHeight = 34;

  /// Room the author's name and the title take at the bottom.
  static const double _infoHeight = 44;

  @override
  Widget build(BuildContext context) {
    return OwnerVideoActionsTile(
      video: video,
      viewerPubkey: viewerPubkey,
      index: index,
      onTap: () => onVideoTap(displayedVideos, index, () {
        // In selection mode a tap toggles the tile rather than opening it.
        if (isSelected != null) return null;
        return VideoTileOrigin.captureVideo(
          context,
          video,
          borderRadius: borderRadius,
        );
      }),
      onOwnerLongPress: onOwnerLongPress,
      // In selection mode a long-press menu would fight the toggle gesture.
      ownerActionsEnabled: isSelected == null,
      selected: isSelected,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            VideoGridPreview(
              video: video,
              topInset: isSelected != null || episodeNumber != null
                  ? _badgeHeight
                  : 0,
              bottomInset: _infoHeight,
              captureThumbnail: !(isSelected ?? false),
              child: (isSelected ?? false)
                  ? ColoredBox(
                      color: context.vineColors.surface,
                      child: Opacity(
                        opacity: 0.5,
                        child: _VideoThumbnail(video: video),
                      ),
                    )
                  : _VideoThumbnail(video: video),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: VideoTileScrimBoundary(
                opacity: VineTheme.scrim50.a,
                child: _VideoInfoSection(video: video, index: index),
              ),
            ),
            if (isSelected case final isSelected?)
              PositionedDirectional(
                top: 10,
                end: 10,
                child: _SelectionBadge(isSelected: isSelected),
              ),
            if (episodeNumber case final episodeNumber?)
              PositionedDirectional(
                top: 8,
                start: 8,
                child: _EpisodeBadge(number: episodeNumber),
              ),
          ],
        ),
      ),
    );
  }
}

/// Selection-mode circle drawn on a tile: an outlined circle when
/// unselected, a filled check when selected.
///
/// Sits on a video frame, so its colors are fixed media chrome
/// ([VineTheme] constants), not adaptive tokens. The state is announced via
/// the tile's `Semantics(selected:)`, so the badge itself stays decorative.
class _SelectionBadge extends StatelessWidget {
  const _SelectionBadge({required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected
              ? VineTheme.vineGreen
              : VineTheme.whiteText.withValues(alpha: 0.25),
          border: isSelected
              ? null
              : Border.all(color: VineTheme.whiteText, width: 2),
          // Figma's shadow-10 pair, so the circle reads on bright frames.
          boxShadow: const [
            BoxShadow(
              color: VineTheme.innerShadow,
              offset: Offset(0.343, 0.343),
              blurRadius: 0.514,
            ),
            BoxShadow(
              color: VineTheme.innerShadow,
              offset: Offset(0.857, 0.857),
              blurRadius: 0.857,
            ),
          ],
        ),
        // The design's selected checkbox, exported as one two-tone asset
        // (brand fill, dark ink), so it is rendered untinted.
        child: Visibility(
          visible: isSelected,
          child: const DivineIcon(icon: DivineIconName.checkboxSelected),
        ),
      ),
    );
  }
}

/// The episode number drawn on a series' tile, such as `Ep 3`.
///
/// Sits on a video frame, so its colors are fixed media chrome, and it keeps
/// its size at any text scale, like the other badges on a thumbnail.
class _EpisodeBadge extends StatelessWidget {
  const _EpisodeBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final episode = NumberFormat.decimalPattern(l10n.localeName).format(number);
    return Semantics(
      label: l10n.videoSeriesEpisodeBadgeSemanticLabel(episode),
      child: ExcludeSemantics(
        child: MediaQuery.withNoTextScaling(
          child: DecoratedBox(
            decoration: const ShapeDecoration(
              color: VineTheme.scrim65,
              shape: StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                l10n.videoSeriesEpisodeBadge(episode),
                style: VineTheme.labelSmallFont(color: VineTheme.whiteText),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VideoInfoSection extends StatelessWidget {
  const _VideoInfoSection({required this.video, required this.index});

  final VideoEvent video;
  final int index;

  @override
  Widget build(BuildContext context) {
    final hasDescription =
        (video.displayTitle ?? video.displayContent).isNotEmpty;

    // Always show the info section with username (using bestDisplayName
    // fallback). UserName.fromPubKey handles fallback to truncated npub when
    // no profile name.
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8, top: 50),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [VineTheme.transparent, VineTheme.scrim50],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Always show username - UserName.fromPubKey uses bestDisplayName
          // which falls back to truncated npub when no profile name is set
          Semantics(
            identifier: 'video_thumbnail_author_$index',
            container: true,
            explicitChildNodes: true,
            label: context.l10n.videoGridAuthorSemanticLabel(
              video.displayAuthorName ?? '',
            ),
            child: UserName.fromPubKey(
              video.pubkey,
              embeddedName: video.displayAuthorName,
              maxLines: 1,
              style: VineTheme.titleTinyFont(color: VineTheme.whiteText)
                  .copyWith(
                    decoration: TextDecoration.none,
                    shadows: const [
                      Shadow(
                        offset: Offset(0, 1),
                        blurRadius: 2,
                        color: VineTheme.scrim15,
                      ),
                    ],
                  ),
            ),
          ),
          if (hasDescription)
            Semantics(
              identifier: 'video_thumbnail_description_$index',
              container: true,
              explicitChildNodes: true,
              label: context.l10n.videoGridDescriptionSemanticLabel(
                video.displayTitle ?? video.displayContent,
              ),
              child: Text(
                video.displayTitle ?? video.displayContent,
                style: VineTheme.bodyMediumFont(color: VineTheme.whiteText)
                    .copyWith(
                      decoration: TextDecoration.none,
                      shadows: const [
                        Shadow(
                          offset: Offset(0, 1),
                          blurRadius: 2,
                          color: VineTheme.scrim15,
                        ),
                      ],
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}

class _VideoThumbnail extends StatelessWidget {
  const _VideoThumbnail({required this.video});

  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    // Unlabeled, so it would only turn the tile's button into an image for
    // assistive tech; the tile's own label already names the video.
    return ExcludeSemantics(
      child: ColoredBox(
        color: context.vineColors.card,
        child: VideoThumbnailWidget(video: video),
      ),
    );
  }
}

/// Loading indicator shown centered below the grid during pagination.
class _LoadingMoreIndicator extends StatelessWidget {
  const _LoadingMoreIndicator({required this.isLoading});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (!isLoading) {
      return const SizedBox.shrink();
    }

    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(child: BrandedLoadingIndicator(size: 48)),
    );
  }
}

/// Shares broken-video visibility between full-page and embedded video grids.
class VideoGridFilter extends ConsumerWidget {
  /// Creates a filter, optionally with a sliver-compatible loading widget.
  const VideoGridFilter({
    required this.videos,
    required this.builder,
    this.loadingBuilder,
    super.key,
  });

  /// Candidate videos in their original feed order.
  final List<VideoEvent> videos;

  /// Builds the grid and its navigation source from the same visible videos.
  final Widget Function(BuildContext, List<VideoEvent>) builder;

  /// Overrides the normal box loading indicator for embedded sliver grids.
  final WidgetBuilder? loadingBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(brokenVideoTrackerProvider)
      .when(
        loading: () =>
            loadingBuilder?.call(context) ??
            const _VideoGridFilterLoadingIndicator(),
        error: (_, _) => builder(context, videos),
        data: (tracker) => builder(
          context,
          videos.where((video) => !tracker.isVideoBroken(video.id)).toList(),
        ),
      );
}

class _VideoGridFilterLoadingIndicator extends StatelessWidget {
  const _VideoGridFilterLoadingIndicator();

  @override
  Widget build(BuildContext context) => Center(
    child: DivineCircularProgressIndicator(
      color: context.vineColors.accentPositive,
    ),
  );
}
