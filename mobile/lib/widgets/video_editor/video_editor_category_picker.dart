// ABOUTME: Picker of the video editor's effects and filters: category tabs
// ABOUTME: over a grid of preview tiles, one titled section per category, and
// ABOUTME: a local search that shows what it finds in place of the sections.

import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/picker_search/video_editor_picker_search_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/reduced_motion_tab_controller_mixin.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/local_search.dart';
import 'package:openvine/widgets/search_clear_button.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_tabs.dart';
import 'package:unified_logger/unified_logger.dart';

/// A picker of items grouped into categories: a row of category tabs over a
/// grid of tiles, one titled section per category.
///
/// Scrolling the grid slides the tab highlight along and a tab scrolls the
/// grid to its section, as `VideoEditorFontList` does. Given an
/// [initialCategory], the grid starts at that category's section.
///
/// An item can be in more than one section, as an effect is in its category
/// and among the favourites. Picking it there leaves the grid where it is:
/// only the tile the user touched is pulled into view.
///
/// Sections can come and go while the picker is shown, and the tabs with
/// them: the section the grid was showing stays where it was on screen, so
/// the tile under the user's finger does not move.
///
/// Given a [search], a search button leads the tabs; see
/// [VideoEditorCategoryPickerSearch].
///
/// The picker reaches down under the system navigation bar, so the grid
/// scrolls on behind it; the editor must not pad it for the navigation bar.
class VideoEditorCategoryPicker<C, T> extends StatelessWidget {
  const VideoEditorCategoryPicker({
    required this.sections,
    required this.categoryLabel,
    required this.isSelected,
    required this.tileBuilder,
    this.initialCategory,
    this.sectionsWithoutTab = const {},
    this.singleRowSections = const {},
    this.sectionTileBuilders = const {},
    this.search,
    super.key,
  });

  /// The height the editor reserves for the picker above the system
  /// navigation bar: the tabs over three rows of tiles, growing with the text
  /// size.
  static double heightOf(BuildContext context) =>
      _PickerMetrics(_textScalerOf(context), context.vineColors).barExtent;

  /// The text size the picker lays out at, capped so large text cannot crowd
  /// out the preview.
  static TextScaler _textScalerOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.25);

  /// The items of each category, in picker order; one tab per key. Every
  /// section holds at least one item.
  final Map<C, List<T>> sections;

  /// The localized name of a category, on its tab and over its section.
  final String Function(BuildContext context, C category) categoryLabel;

  /// Whether an item is the picked one, which the grid reveals when it
  /// becomes so.
  final bool Function(T item) isSelected;

  /// The tile of an item, usually a [VideoEditorCategoryPickerTile].
  final Widget Function(BuildContext context, T item, bool isSelected)
  tileBuilder;

  /// The category the grid opens at. Only read when the picker is first
  /// built.
  final C? initialCategory;

  /// Sections with no tab of their own: they are titled in the grid like the
  /// others, but belong to the tab of the next section that has one, which
  /// scrolls to the first of them. Leave the last section a tab.
  final Set<C> sectionsWithoutTab;

  /// Sections that show only as many of their first items as fit in one row.
  final Set<C> singleRowSections;

  /// The tiles of the sections whose items do something else there than get
  /// picked, in place of [tileBuilder]'s.
  final Map<C, Widget Function(BuildContext context, T item)>
  sectionTileBuilders;

  /// The picker's local search, or null for a picker that cannot be
  /// searched.
  final VideoEditorCategoryPickerSearch<T>? search;

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: _textScalerOf(context)),
      child: _CategoryPicker<C, T>(picker: this),
    );
  }
}

/// The local search of a [VideoEditorCategoryPicker]: a search button before
/// the tabs opens a field in their place, and the items the field finds show
/// in one grid in place of the sections, the best match first, or
/// [noResultsText] when there are none. Until something is typed, the
/// sections stay.
///
/// What the search shows lives in a [VideoEditorPickerSearchCubit] of the
/// picker's item type above the picker, so it outlasts the picker giving way
/// to a pick's settings and back. The picker supplies it the [entries].
class VideoEditorCategoryPickerSearch<T> {
  const VideoEditorCategoryPickerSearch({
    required this.entries,
    required this.hintText,
    required this.noResultsText,
  });

  /// Every item the search can find, under the name its tile shows.
  final List<LocalSearchEntry<T>> entries;

  /// What the empty field asks for, which also names the search button.
  final String hintText;

  /// Shown when the field finds nothing.
  final String noResultsText;
}

const double _gridPadding = 16;
const double _gridBottomPadding = 8;
const double _rowSpacing = 12;
const double _columnSpacing = 8;
const double _minTileWidth = 64;

/// How far the tabs' shadow reaches down over the grid.
const double _shadowExtent = 16;

/// The TabBar's default; each tab is padded by it below its label.
const double _tabIndicatorWeight = VideoEditorCategoryTabs.indicatorWeight;

/// Between a tile's preview and its name.
const double _previewLabelGap = 4;

/// Around a section title; the first sits close under the tabs, every other
/// one leaves a gap to the section above.
const EdgeInsets _firstHeaderPadding = EdgeInsets.fromLTRB(16, 5, 16, 8);
const EdgeInsets _headerPadding = EdgeInsets.fromLTRB(16, 43, 16, 8);

/// The search field's height, the least a [DivineSearchBar] keeps, and the
/// space above and below it, where the tabs were.
const double _searchFieldHeight = 48;
const double _searchFieldMargin = 8;

/// Above the first row of search results, where the first section's title
/// would sit.
const double _resultsTopPadding = 12;

/// How long the search field takes to take the tabs' place, and to give it
/// back.
const Duration _searchRevealDuration = Duration(milliseconds: 250);

/// How far the tabs and the search field slide sideways as one gives way to
/// the other.
const double _searchRevealSlide = 16;

/// The width and height of a tile's preview frame, border included.
const double _previewSize = 52;

class _CategoryPicker<C, T> extends StatefulWidget {
  const _CategoryPicker({required this.picker});

  final VideoEditorCategoryPicker<C, T> picker;

  @override
  State<_CategoryPicker<C, T>> createState() => _CategoryPickerState<C, T>();
}

class _CategoryPickerState<C, T> extends State<_CategoryPicker<C, T>>
    with TickerProviderStateMixin, ReducedMotionTabControllerMixin {
  final _gridController = ScrollController();

  /// The tab of the category the grid opens at, if any.
  late final int? _initialIndex = switch (widget.picker.initialCategory) {
    final category? when _categories.contains(category) => _tabs.tabOf(
      _categories.indexOf(category),
    ),
    _ => null,
  };

  /// The section whose tile the user last put a finger on, if any: a pick
  /// pulls only that section's tile into view.
  C? _touchedSection;

  /// Whether scrolling moves the tab highlight. A jump to a section, from a
  /// tab tap or on opening at [VideoEditorCategoryPicker.initialCategory],
  /// stops it until the user scrolls again, because the grid passes other
  /// sections on its way and a jump to one of the last sections is clamped at
  /// the end of the grid.
  bool _followScroll = true;

  /// Whether the grid has scrolled under the tabs, which then cast a shadow
  /// on it.
  bool _scrolledUnder = false;

  /// Whether the grid is being moved to keep its sections in place, which
  /// must not move the tab highlight; see [didUpdateWidget].
  bool _keepingInPlace = false;

  /// Set by [build], from the text size and width it lays out at, and read
  /// by [_onScroll] and [_scrollGridTo] in between.
  late _GridLayout _layout;

  /// The search field's focus, asked for when the search button opens it.
  final _searchFocusNode = FocusNode(debugLabel: 'video-editor-picker-search');

  /// Runs from the tabs (0) to the search field (1) as the search opens, and
  /// back as it closes.
  late final AnimationController _searchReveal = AnimationController(
    vsync: this,
    duration: _searchRevealDuration,
  );
  late final Animation<double> _searchProgress = CurvedAnimation(
    parent: _searchReveal,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  /// The finger that last touched the grid, and where, until it lifts: if it
  /// lifts without having moved, it tapped, and the keyboard goes down. The
  /// start is forgotten once the finger moves, so a drag that comes back to
  /// where it began is no tap.
  int? _gridPointer;
  Offset? _gridPointerStart;

  /// The width [build] last laid the grid out across.
  double? _width;

  List<C> get _categories => widget.picker.sections.keys.toList();

  _SectionTabs get _tabs => _SectionTabs([
    for (final category in _categories)
      !widget.picker.sectionsWithoutTab.contains(category),
  ]);

  @override
  int get tabCount => _tabs.count;

  @override
  int get initialTabIndex => _initialIndex ?? 0;

  @override
  void initState() {
    super.initState();
    _gridController.addListener(_onScroll);
    // A search left open when the picker gave way to a pick's settings is
    // open from the start.
    if (widget.picker.search != null &&
        context.read<VideoEditorPickerSearchCubit<T>>().state.isOpen) {
      _searchReveal.value = 1;
    }
    if (_initialIndex case final index?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollGridTo(index, animate: false);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncTabController();
    _syncSearchEntries();
    _syncSearchReveal();
  }

  @override
  void didUpdateWidget(_CategoryPicker<C, T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSearchEntries();
    final width = _width;
    if (width == null) return;
    final old = oldWidget.picker;
    final oldCategories = old.sections.keys.toList();
    final oldTab = tabController.index;
    final oldLayout = _layout;
    _layout = _layoutOf(context, width);
    if (_touchedSection case final touched?
        when !widget.picker.sections.containsKey(touched)) {
      _touchedSection = null;
    }
    final categories = _categories;
    // The tab that was highlighted stays so, or the one the grid is kept at
    // when its section went away.
    final keptCategory =
        oldCategories[_SectionTabs([
          for (final category in oldCategories)
            !old.sectionsWithoutTab.contains(category),
        ]).sectionOf(oldTab)];
    if (!_gridController.hasClients) {
      syncTabController(
        index: categories.contains(keptCategory)
            ? _tabs.tabOf(categories.indexOf(keptCategory))
            : null,
      );
      return;
    }
    final pixels = _gridController.position.pixels;
    final (anchor, past) = oldLayout.anchorAt(pixels);
    // The section the grid shows, or the first after it that is still there.
    final kept = oldCategories
        .skip(anchor)
        .where(categories.contains)
        .firstOrNull;
    final target = kept == null
        ? pixels
        : _layout.offsetOf(categories.indexOf(kept)) +
              (kept == oldCategories[anchor] ? past : 0);
    syncTabController(
      index: _tabs.tabOf(
        categories.indexOf(
          categories.contains(keptCategory)
              ? keptCategory
              : kept ?? categories.first,
        ),
      ),
    );
    if (target == pixels) return;
    _keepingInPlace = true;
    _gridController.jumpTo(max(0, target));
    _keepingInPlace = false;
  }

  @override
  void dispose() {
    _gridController
      ..removeListener(_onScroll)
      ..dispose();
    _searchFocusNode.dispose();
    _searchReveal.dispose();
    super.dispose();
  }

  /// Hands the search the items it finds, under their names in the current
  /// language.
  void _syncSearchEntries() {
    final search = widget.picker.search;
    if (search == null) return;
    context.read<VideoEditorPickerSearchCubit<T>>().updateEntries(
      search.entries,
    );
  }

  /// Moves the header towards the search field while the search is open, and
  /// back to the tabs once it closes. Called whenever the search opens or
  /// closes, as [build] depends on that.
  void _syncSearchReveal() {
    if (widget.picker.search == null) return;
    _searchReveal.duration = _searchRevealDuration.autoReduceMotion(context);
    final isOpen = context.read<VideoEditorPickerSearchCubit<T>>().state.isOpen;
    if (isOpen == _searchReveal.isForwardOrCompleted) return;
    runDetached(
      isOpen ? _searchReveal.forward() : _searchReveal.reverse(),
      isOpen ? 'reveal the picker search' : 'hide the picker search',
      logName: 'VideoEditorCategoryPicker',
      category: LogCategory.video,
    );
  }

  void _onGridPointerDown(PointerDownEvent event) {
    if (_gridPointer != null) return;
    _gridPointer = event.pointer;
    _gridPointerStart = event.position;
  }

  void _onGridPointerMove(PointerMoveEvent event) {
    if (event.pointer != _gridPointer) return;
    final start = _gridPointerStart;
    if (start != null && (event.position - start).distance >= kTouchSlop) {
      _gridPointerStart = null;
    }
  }

  void _onGridPointerUp(PointerUpEvent event) {
    if (event.pointer != _gridPointer) return;
    final start = _gridPointerStart;
    _gridPointer = null;
    _gridPointerStart = null;
    if (start != null && (event.position - start).distance < kTouchSlop) {
      _searchFocusNode.unfocus();
    }
  }

  void _onGridPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _gridPointer) return;
    _gridPointer = null;
    _gridPointerStart = null;
  }

  void _openSearch() {
    context.read<VideoEditorPickerSearchCubit<T>>().openSearch();
    // Taken once the field it belongs to is built.
    _searchFocusNode.requestFocus();
  }

  /// How the sections lay out across [width] at the text size of [context].
  _GridLayout _layoutOf(BuildContext context, double width) {
    final picker = widget.picker;
    return _GridLayout(
      _PickerMetrics(MediaQuery.textScalerOf(context), context.vineColors),
      sectionLengths: [
        for (final items in picker.sections.values) items.length,
      ],
      singleRow: [
        for (final category in _categories)
          picker.singleRowSections.contains(category),
      ],
      width: width,
    );
  }

  void _onScroll() {
    if (!_gridController.hasClients) return;
    final position = _gridController.position;
    final scrolledUnder = position.pixels > 0;
    if (scrolledUnder != _scrolledUnder) {
      setState(() => _scrolledUnder = scrolledUnder);
    }
    if (!_followScroll || _keepingInPlace) return;
    final index = _tabs.tabOf(
      _layout.sectionAt(position.pixels, maxOffset: position.maxScrollExtent),
    );
    if (tabController.index != index) tabController.animateTo(index);
  }

  /// Scrolls the grid to the first section of the tab at [index].
  void _scrollGridTo(int index, {required bool animate}) {
    _followScroll = false;
    if (!_gridController.hasClients) return;
    final target = min(
      _layout.offsetOf(_tabs.firstSectionOf(index)),
      _gridController.position.maxScrollExtent,
    );
    if (!animate || context.reduceMotion) {
      _gridController.jumpTo(target);
      return;
    }
    runDetached(
      _gridController.animateTo(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      ),
      'scroll the picker grid to a category',
      logName: 'VideoEditorCategoryPicker',
      category: LogCategory.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    final picker = widget.picker;
    final metrics = _PickerMetrics(
      MediaQuery.textScalerOf(context),
      context.vineColors,
    );
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final search = picker.search;
    final isSearchOpen =
        search != null &&
        context.select(
          (VideoEditorPickerSearchCubit<T> cubit) => cubit.state.isOpen,
        );
    final showsResults =
        search != null &&
        context.select(
          (VideoEditorPickerSearchCubit<T> cubit) => cubit.state.showsResults,
        );
    // The grid fills the bar, which beside the preview of a wide window is
    // narrower than the screen.
    return LayoutBuilder(
      builder: (context, constraints) {
        final categories = _categories;
        _width = constraints.maxWidth;
        _layout = _layoutOf(context, constraints.maxWidth);
        final tabs = _tabs;
        final tabBar = VideoEditorCategoryTabs(
          controller: tabController,
          labels: [
            for (var tab = 0; tab < tabs.count; tab++)
              picker.categoryLabel(context, categories[tabs.sectionOf(tab)]),
          ],
          tabHeight: metrics.tabHeight,
          highlightHeight: metrics.highlightHeight,
          onTap: (index) => _scrollGridTo(index, animate: true),
        );
        final grid = Stack(
          fit: .expand,
          children: [
            // Kept, though hidden, while the search shows what it found, so
            // closing the search finds the grid where it was left.
            Visibility(
              visible: !showsResults,
              maintainState: true,
              child: NotificationListener<UserScrollNotification>(
                onNotification: (notification) {
                  if (notification.direction != ScrollDirection.idle) {
                    _followScroll = true;
                  }
                  return false;
                },
                child: CustomScrollView(
                  controller: _gridController,
                  slivers: [
                    // Keyed, so a section that comes or goes above
                    // keeps the others' tiles, and the state they
                    // hold.
                    for (final (index, category) in categories.indexed) ...[
                      SliverToBoxAdapter(
                        key: ValueKey(('title', category)),
                        child: SizedBox(
                          height: metrics.headerExtentOf(index),
                          child: _SectionHeader(
                            label: picker.categoryLabel(
                              context,
                              category,
                            ),
                            isFirst: index == 0,
                          ),
                        ),
                      ),
                      SliverPadding(
                        key: ValueKey(('items', category)),
                        padding: const .symmetric(
                          horizontal: _gridPadding,
                        ),
                        sliver: SliverGrid.builder(
                          gridDelegate: VideoEditorCategoryPickerTile.grid(
                            columns: _layout.columns,
                            rowExtent: metrics.rowExtent,
                          ),
                          itemCount: _layout.itemCountOf(index),
                          itemBuilder: (context, itemIndex) {
                            final item = picker.sections[category]![itemIndex];
                            if (picker.sectionTileBuilders[category]
                                case final builder?) {
                              return builder(context, item);
                            }
                            final isSelected = picker.isSelected(item);
                            return Listener(
                              onPointerDown: (_) => _touchedSection = category,
                              child: _RevealWhenSelected(
                                isSelected: isSelected,
                                // Not while hidden behind what the
                                // search found, where the pick was.
                                mayReveal:
                                    !showsResults &&
                                    (_touchedSection == null ||
                                        _touchedSection == category),
                                child: picker.tileBuilder(
                                  context,
                                  item,
                                  isSelected,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    // The last row can scroll clear of the navigation
                    // bar.
                    SliverPadding(
                      padding: .only(
                        bottom: _gridBottomPadding + bottomInset,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (search != null && showsResults)
              _SearchResults<C, T>(
                picker: picker,
                columns: _layout.columns,
                rowExtent: metrics.rowExtent,
                noResultsText: search.noResultsText,
              ),
          ],
        );
        // A touch on the grid is not one outside the search field, which would
        // put the keyboard down as soon as a scroll starts; only a tap does.
        final gridArea = search == null
            ? grid
            : TextFieldTapRegion(
                child: Listener(
                  onPointerDown: _onGridPointerDown,
                  onPointerMove: _onGridPointerMove,
                  onPointerUp: _onGridPointerUp,
                  onPointerCancel: _onGridPointerCancel,
                  child: grid,
                ),
              );
        // The tabs' shadow on the tiles scrolled under them. A gradient rather
        // than a box shadow: a soft drop shadow is lost on the dark surface.
        final shadow = IgnorePointer(
          child: AnimatedOpacity(
            opacity: _scrolledUnder && !showsResults ? 1 : 0,
            duration: const Duration(milliseconds: 150).autoReduceMotion(
              context,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: .topCenter,
                  end: .bottomCenter,
                  colors: [
                    VineTheme.scrim50,
                    VineTheme.scrim50.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        );
        final searchButton = search == null
            ? null
            : Row(
                crossAxisAlignment: .end,
                children: [
                  // The whole height of the tabs, indicator included, so the
                  // button keeps its 48 dp tap target.
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4),
                    child: SizedBox(
                      height: metrics.tabsExtent,
                      child: Center(
                        child: _PickerHeaderButton(
                          icon: .search,
                          label: search.hintText,
                          onPressed: _openSearch,
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: tabBar),
                ],
              );
        final searchField = search == null
            ? null
            : _SearchField<T>(
                hintText: search.hintText,
                focusNode: _searchFocusNode,
              );
        return SizedBox(
          height: metrics.barExtent + bottomInset,
          child: AnimatedBuilder(
            animation: _searchProgress,
            builder: (context, _) {
              final progress = _searchProgress.value;
              final headerExtent = lerpDouble(
                metrics.tabsExtent,
                metrics.searchExtent,
                progress,
              )!;
              final slide =
                  _searchRevealSlide *
                  (Directionality.of(context) == .rtl ? -1 : 1);
              return Stack(
                children: [
                  Positioned.fill(top: headerExtent, child: gridArea),
                  Positioned(
                    top: headerExtent,
                    left: 0,
                    right: 0,
                    height: _shadowExtent,
                    child: shadow,
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: headerExtent,
                    child: ColoredBox(
                      color: context.vineColors.surfaceContainerHigh,
                      child: searchButton == null || searchField == null
                          ? Align(alignment: .bottomCenter, child: tabBar)
                          // Both stay at the foot of the header as it grows
                          // and shrinks; the field, which is taller than the
                          // tabs, is cut off at the top until it has room.
                          : Stack(
                              children: [
                                if (!_searchReveal.isCompleted)
                                  // Keyed, so the field keeps its state, and
                                  // its focus, as the tabs leave.
                                  Positioned(
                                    key: const ValueKey('tabs'),
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    height: metrics.tabsExtent,
                                    child: IgnorePointer(
                                      ignoring: isSearchOpen,
                                      child: Opacity(
                                        opacity: 1 - progress,
                                        child: Transform.translate(
                                          offset: Offset(slide * progress, 0),
                                          child: searchButton,
                                        ),
                                      ),
                                    ),
                                  ),
                                if (isSearchOpen || !_searchReveal.isDismissed)
                                  Positioned(
                                    key: const ValueKey('search'),
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    height: metrics.searchExtent,
                                    child: IgnorePointer(
                                      ignoring: !isSearchOpen,
                                      child: Opacity(
                                        opacity: progress,
                                        child: Transform.translate(
                                          offset: Offset(
                                            -slide * (1 - progress),
                                            0,
                                          ),
                                          child: searchField,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// The items the picker's search finds, in one grid laid out like the
/// sections' rows, or [noResultsText] when it finds none.
class _SearchResults<C, T> extends StatefulWidget {
  const _SearchResults({
    required this.picker,
    required this.columns,
    required this.rowExtent,
    required this.noResultsText,
  });

  final VideoEditorCategoryPicker<C, T> picker;
  final int columns;
  final double rowExtent;
  final String noResultsText;

  @override
  State<_SearchResults<C, T>> createState() => _SearchResultsState<C, T>();
}

class _SearchResultsState<C, T> extends State<_SearchResults<C, T>> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picker = widget.picker;
    final results = context.select(
      (VideoEditorPickerSearchCubit<T> cubit) => cubit.state.results,
    );
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return BlocListener<
      VideoEditorPickerSearchCubit<T>,
      VideoEditorPickerSearchState<T>
    >(
      listenWhen: (previous, current) => previous.query != current.query,
      // Every new query starts from its best match.
      listener: (context, state) {
        if (_controller.hasClients) _controller.jumpTo(0);
      },
      child: results.isEmpty
          ? _NoResults(text: widget.noResultsText)
          : CustomScrollView(
              controller: _controller,
              slivers: [
                SliverPadding(
                  // The last row can scroll clear of the navigation bar, or
                  // the keyboard.
                  padding: .fromLTRB(
                    _gridPadding,
                    _resultsTopPadding,
                    _gridPadding,
                    _gridBottomPadding + bottomInset,
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate: VideoEditorCategoryPickerTile.grid(
                      columns: widget.columns,
                      rowExtent: widget.rowExtent,
                    ),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final item = results[index];
                      final isSelected = picker.isSelected(item);
                      return _RevealWhenSelected(
                        isSelected: isSelected,
                        mayReveal: true,
                        child: picker.tileBuilder(context, item, isSelected),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

/// Says the search found nothing, centred in the part of the grid the
/// navigation bar or the keyboard leaves visible.
class _NoResults extends StatelessWidget {
  const _NoResults({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: .only(bottom: MediaQuery.viewPaddingOf(context).bottom),
      child: Center(
        child: Padding(
          padding: const .symmetric(horizontal: 24),
          child: Text(
            text,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.onSurfaceMuted,
            ),
            textAlign: .center,
          ),
        ),
      ),
    );
  }
}

/// The search field, in place of the tabs, after a button that closes the
/// search and puts the tabs back.
class _SearchField<T> extends StatefulWidget {
  const _SearchField({required this.hintText, required this.focusNode});

  final String hintText;
  final FocusNode focusNode;

  @override
  State<_SearchField<T>> createState() => _SearchFieldState<T>();
}

class _SearchFieldState<T> extends State<_SearchField<T>> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    // What was typed before the picker last gave way to a pick's settings.
    _controller = TextEditingController(
      text: context.read<VideoEditorPickerSearchCubit<T>>().state.query,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String query) =>
      context.read<VideoEditorPickerSearchCubit<T>>().search(query);

  void _close() {
    widget.focusNode.unfocus();
    context.read<VideoEditorPickerSearchCubit<T>>().closeSearch();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<
      VideoEditorPickerSearchCubit<T>,
      VideoEditorPickerSearchState<T>
    >(
      listenWhen: (previous, current) => !previous.isOpen && current.isOpen,
      // Opened again while the field was still fading out with what it held
      // when the search closed.
      listener: (context, state) => _controller.text = state.query,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          4,
          _searchFieldMargin,
          _gridPadding,
          _searchFieldMargin,
        ),
        child: Row(
          spacing: 4,
          children: [
            _PickerHeaderButton(
              icon: .caretLeft,
              label: context.l10n.videoEditorPickerSearchClose,
              onPressed: _close,
            ),
            Expanded(
              child: DivineSearchBar(
                controller: _controller,
                focusNode: widget.focusNode,
                hintText: widget.hintText,
                onChanged: _search,
                suffixIcon: SearchClearButton(
                  controller: _controller,
                  onCleared: () => _search(''),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A bare icon button in the picker's header, tinted like the tab labels
/// beside it.
class _PickerHeaderButton extends StatelessWidget {
  const _PickerHeaderButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final DivineIconName icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DivineIconButton(
      icon: icon,
      size: .small,
      backgroundColor: VineTheme.transparent,
      foregroundColor: context.vineColors.onSurfaceVariant,
      semanticLabel: label,
      onPressed: onPressed,
    );
  }
}

/// Extents of the picker. They are fixed, so a tab can scroll to a section
/// the grid has not built yet, and grow with the text size.
class _PickerMetrics {
  /// Measured in the styles the tabs, the section titles and the tile names
  /// are drawn in; their colours only keep each style complete.
  factory _PickerMetrics(TextScaler textScaler, VineThemeColors colors) {
    // Measured rather than worked out from the font size: the text engine
    // rounds a line to whole pixels, so at a text size such as 19 / 17 the
    // product fell short and a tile overflowed its row.
    double lineOf(TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(style: style),
        textDirection: .ltr,
        textScaler: textScaler,
      );
      final height = painter.preferredLineHeight;
      painter.dispose();
      return height;
    }

    final tabs = VideoEditorCategoryTabs.extentsOf(textScaler, colors);
    final titleLine = lineOf(
      VineTheme.labelSmallFont(color: colors.onSurfaceMuted),
    );
    return _PickerMetrics._(
      highlightHeight: tabs.highlightHeight,
      tabHeight: tabs.tabHeight,
      firstHeaderExtent: titleLine + _firstHeaderPadding.vertical,
      headerExtent: titleLine + _headerPadding.vertical,
      // A tile is its preview over one line of its name.
      rowExtent: VideoEditorCategoryPickerTile.rowExtent(textScaler, colors),
    );
  }

  const _PickerMetrics._({
    required this.highlightHeight,
    required this.tabHeight,
    required this.firstHeaderExtent,
    required this.headerExtent,
    required this.rowExtent,
  });

  final double highlightHeight;

  /// A tab without the padding [TabBar] keeps below it, which makes up the
  /// rest of its tap target.
  final double tabHeight;
  final double firstHeaderExtent;
  final double headerExtent;
  final double rowExtent;

  double get tabsExtent => tabHeight + _tabIndicatorWeight;

  /// The header while the search is open: the search field in the tabs'
  /// place, with room around it.
  double get searchExtent =>
      max(tabsExtent, _searchFieldHeight + 2 * _searchFieldMargin);

  /// The height of the title over the section at [index].
  double headerExtentOf(int index) =>
      index == 0 ? firstHeaderExtent : headerExtent;

  /// The first section's title over three rows of tiles.
  double get gridViewportExtent =>
      firstHeaderExtent + 3 * rowExtent + 2 * _rowSpacing + _gridBottomPadding;

  double get barExtent => tabsExtent + gridViewportExtent;
}

/// Which sections have a tab, and which tab each section is under: a section
/// without one is under the tab of the next section that has one.
class _SectionTabs {
  /// [hasTab] says of each section, in order, whether it has a tab.
  factory _SectionTabs(List<bool> hasTab) {
    final tabSections = [
      for (final (section, has) in hasTab.indexed)
        if (has) section,
    ];
    assert(tabSections.isNotEmpty, 'The picker needs a tab.');
    var tab = 0;
    final tabOfSection = <int>[];
    for (final has in hasTab) {
      tabOfSection.add(min(tab, tabSections.length - 1));
      if (has) tab++;
    }
    return _SectionTabs._(tabSections, tabOfSection);
  }

  const _SectionTabs._(this._tabSections, this._tabOfSection);

  /// By tab index, the section whose tab it is.
  final List<int> _tabSections;

  /// By section index.
  final List<int> _tabOfSection;

  int get count => _tabSections.length;

  /// The tab the section at [section] is under.
  int tabOf(int section) => _tabOfSection[section];

  /// The section the tab at [tab] is named after.
  int sectionOf(int tab) => _tabSections[tab];

  /// The first section under the tab at [tab], which it scrolls to.
  int firstSectionOf(int tab) => _tabOfSection.indexOf(tab);
}

/// How the sections lay out across [width]: as many columns as fit, how many
/// items each shows, and the scroll offset that shows each section's title
/// at the top.
///
/// A section in a [singleRow] shows only the items that fit in one row.
class _GridLayout {
  factory _GridLayout(
    _PickerMetrics metrics, {
    required List<int> sectionLengths,
    required List<bool> singleRow,
    required double width,
  }) {
    final usable = width - 2 * _gridPadding;
    final columns = VideoEditorCategoryPickerTile.columnsFor(usable);
    // A title is shown at the top where the first one sits, just under the
    // tabs, not where the gap above it starts.
    final gapAboveTitle = _headerPadding.top - _firstHeaderPadding.top;
    final titleOffsets = <double>[];
    final itemCounts = <int>[];
    var offset = 0.0;
    for (final (index, length) in sectionLengths.indexed) {
      titleOffsets.add(index == 0 ? 0 : offset + gapAboveTitle);
      assert(length > 0, 'Every section of the picker holds an item.');
      final shown = singleRow[index] ? min(length, columns) : length;
      itemCounts.add(shown);
      final rows = (shown / columns).ceil();
      offset +=
          metrics.headerExtentOf(index) +
          rows * metrics.rowExtent +
          (rows - 1) * _rowSpacing;
    }
    return _GridLayout._(columns, titleOffsets, itemCounts);
  }

  const _GridLayout._(this.columns, this._titleOffsets, this._itemCounts);

  final int columns;

  /// By section index.
  final List<double> _titleOffsets;

  /// By section index.
  final List<int> _itemCounts;

  /// How many of its items the section at [index] shows.
  int itemCountOf(int index) => _itemCounts[index];

  /// Where a tab scrolls the grid to: the title of the section at [index] at
  /// the top.
  double offsetOf(int index) => _titleOffsets[index];

  /// The section at [offset], by where its title reaches the top, and how
  /// far past that [offset] is: what keeps the grid in place when a section
  /// above it comes or goes.
  (int, double) anchorAt(double offset) {
    var section = 0;
    for (final (index, start) in _titleOffsets.indexed) {
      if (start <= offset) section = index;
    }
    return (section, offset - _titleOffsets[section]);
  }

  /// The index of the section whose title has scrolled to the top of the
  /// grid at [offset], in a grid that scrolls up to [maxOffset].
  ///
  /// The last sections can be too short for their titles to reach the top.
  /// They share the scroll left after the last title that does, in order, so
  /// every tab still gets its turn and the last one is highlighted at the
  /// end.
  int sectionAt(double offset, {required double maxOffset}) {
    final starts = List.of(_titleOffsets);
    final firstUnreachable = starts.indexWhere((start) => start > maxOffset);
    if (firstUnreachable > 0) {
      final from = starts[firstUnreachable - 1];
      final step = (maxOffset - from) / (starts.length - firstUnreachable);
      for (var i = firstUnreachable; i < starts.length; i++) {
        starts[i] = from + (i - firstUnreachable + 1) * step;
      }
    }
    var section = 0;
    for (final (index, start) in starts.indexed) {
      if (start <= offset + 1) section = index;
    }
    return section;
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.isFirst});

  final String label;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Align(
        alignment: AlignmentDirectional.bottomStart,
        child: Padding(
          padding: isFirst ? _firstHeaderPadding : _headerPadding,
          child: Text(
            label,
            style: VineTheme.labelSmallFont(
              color: context.vineColors.onSurfaceMuted,
            ),
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ),
      ),
    );
  }
}

/// Scrolls [child] fully into view when it becomes selected, clear of the
/// system navigation bar the grid scrolls on under, so a tile picked at the
/// edge of the grid shows whole.
///
/// Only on becoming selected: the grid builds lazily, so a picked tile is
/// built again whenever it scrolls back in, and must not pull the grid then.
/// And only a tile the grid shows, and that [mayReveal]: the same item in
/// another section, or built ahead out of sight, becomes selected with it,
/// and must not pull the grid away from the tile that was tapped.
class _RevealWhenSelected extends StatefulWidget {
  const _RevealWhenSelected({
    required this.isSelected,
    required this.mayReveal,
    required this.child,
  });

  final bool isSelected;
  final bool mayReveal;
  final Widget child;

  @override
  State<_RevealWhenSelected> createState() => _RevealWhenSelectedState();
}

class _RevealWhenSelectedState extends State<_RevealWhenSelected> {
  @override
  void didUpdateWidget(_RevealWhenSelected oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !oldWidget.isSelected && widget.mayReveal) {
      _reveal();
    }
  }

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tile = context.findRenderObject();
      final grid = Scrollable.maybeOf(context)?.context.findRenderObject();
      if (tile is! RenderBox || grid is! RenderBox) return;
      final shown = MatrixUtils.transformRect(
        grid.getTransformTo(null),
        Offset.zero & grid.size,
      );
      final rect = MatrixUtils.transformRect(
        tile.getTransformTo(null),
        Offset.zero & tile.size,
      );
      if (!shown.overlaps(rect)) return;
      final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
      // The grid scrolls only when an edge of this rect is cut off.
      tile.showOnScreen(
        rect:
            Offset.zero & Size(tile.size.width, tile.size.height + bottomInset),
        duration: const Duration(milliseconds: 200).autoReduceMotion(context),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A tile of a [VideoEditorCategoryPicker]: [preview] in a rounded, bordered
/// frame over the item's [label]; the border turns the positive accent while
/// [isSelected].
class VideoEditorCategoryPickerTile extends StatelessWidget {
  const VideoEditorCategoryPickerTile({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.preview,
    this.onLongPress,
    this.longPressHint,
    super.key,
  });

  /// The width and height of the frame [preview] is drawn in, border
  /// included.
  static const double previewSize = _previewSize;

  /// The number of columns that fit inside the grid padding.
  static int columnsFor(double width) => max(
    1,
    ((width + _columnSpacing) / (_minTileWidth + _columnSpacing)).floor(),
  );

  /// The preview and its label, measured at the system text size.
  static double rowExtent(TextScaler textScaler, VineThemeColors colors) {
    final painter = TextPainter(
      text: TextSpan(style: VineTheme.bodySmallFont(color: colors.onSurface)),
      textDirection: .ltr,
      textScaler: textScaler,
    );
    final labelHeight = painter.preferredLineHeight;
    painter.dispose();
    return _previewSize + _previewLabelGap + labelHeight;
  }

  /// The grid spacing and dimensions used by the editor's preview tiles.
  static SliverGridDelegate grid({
    required int columns,
    required double rowExtent,
  }) => SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisExtent: rowExtent,
    mainAxisSpacing: _rowSpacing,
    crossAxisSpacing: _columnSpacing,
  );

  /// The item's name, shown under the frame and read by screen readers.
  final String label;

  /// Whether this is the picked item.
  final bool isSelected;

  /// Picks the item.
  final VoidCallback onTap;

  /// Called when the tile is pressed and held, if anything is.
  final VoidCallback? onLongPress;

  /// What pressing and holding the tile does, for screen readers.
  final String? longPressHint;

  /// Fills the frame, inside its border.
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      selected: isSelected,
      onLongPressHint: longPressHint,
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          mainAxisAlignment: .end,
          spacing: _previewLabelGap,
          children: [
            Container(
              width: _previewSize,
              height: _previewSize,
              decoration: BoxDecoration(
                color: context.vineColors.surfaceContainer,
                borderRadius: .circular(20),
                border: .all(
                  color: isSelected
                      ? context.vineColors.accentPositive
                      : context.vineColors.outlineMuted,
                  width: 2,
                ),
              ),
              child: ClipRRect(borderRadius: .circular(18), child: preview),
            ),
            // The tile's Semantics already carries the name.
            ExcludeSemantics(
              child: Text(
                label,
                style: VineTheme.bodySmallFont(
                  color: context.vineColors.onSurface,
                ),
                maxLines: 1,
                textAlign: .center,
                overflow: .ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
