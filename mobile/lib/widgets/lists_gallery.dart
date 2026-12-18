// ABOUTME: The lists gallery of Explore and the own profile: a People / Videos
// ABOUTME: switch and a create button over a grid of the chosen kind of list.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/lists_gallery_kind.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/collapsing_toggle.dart';
import 'package:openvine/widgets/create_list_action.dart';
import 'package:openvine/widgets/curated_list_recovery_read_only_notice.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:openvine/widgets/floating_header_sliver.dart';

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

/// A People / Videos switch and a create button over the lists of one kind.
///
/// Explore and the viewer's own profile show their lists in it.
///
/// Shows the gallery of the chosen kind and keeps the other one as it was
/// left, so going back to it finds the same scroll position. On a change the
/// cards slide across like the pages of a tab view, while the switch stays put.
class ListsGallery extends StatefulWidget {
  /// Creates the gallery. [people] and [videos] are [ListsGalleryPage]s.
  const ListsGallery({
    required this.selected,
    required this.onSelected,
    required this.people,
    required this.videos,
    required this.ground,
    this.physics = const AlwaysScrollableScrollPhysics(),
    this.onCreate,
    super.key,
  });

  /// Where the switch ends, from the top of the gallery.
  static const double switchBottom = _galleryMargin + CollapsingToggle.height;

  /// The kind on screen.
  final ListsGalleryKind selected;

  /// Called with the kind of a tapped segment, the one on screen included.
  final ValueChanged<ListsGalleryKind> onSelected;

  /// The people lists.
  final Widget people;

  /// The video lists.
  final Widget videos;

  /// The color behind the cards, and behind the switch they pass under.
  final Color ground;

  /// How the galleries scroll.
  final ScrollPhysics physics;

  /// Called with the kind of list the viewer starts to create.
  final ValueChanged<ListsGalleryKind>? onCreate;

  @override
  State<ListsGallery> createState() => _ListsGalleryState();
}

class _ListsGalleryState extends State<ListsGallery>
    with SingleTickerProviderStateMixin {
  /// The page on screen: a kind's index at rest, in between on the way.
  late final AnimationController _page;

  /// Moves the one header to the chosen gallery, so that a screen reader stays
  /// on the switch it has just used.
  final GlobalKey _headerKey = GlobalKey();

  /// The scroll of the tab the gallery is in, if it has one.
  ScrollController? _tabScroll;

  /// One per kind, in step with [_tabScroll] only while its kind is chosen.
  Map<ListsGalleryKind, _GalleryScrollController> _scrolls = const {};

  @override
  void initState() {
    super.initState();
    _page = AnimationController(
      vsync: this,
      duration: kTabScrollDuration,
      value: widget.selected.index.toDouble(),
      upperBound: ListsGalleryKind.values.length - 1,
    )..addStatusListener(_onStatusChanged);
  }

  @override
  void dispose() {
    _page.dispose();
    _disposeScrolls();
    super.dispose();
  }

  void _disposeScrolls() {
    for (final scroll in _scrolls.values) {
      scroll.dispose();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabScroll =
        PrimaryScrollController.shouldInherit(context, Axis.vertical)
        ? PrimaryScrollController.maybeOf(context)
        : null;
    if (_scrolls.isNotEmpty && tabScroll == _tabScroll) return;
    final replaced = _scrolls;
    if (replaced.isNotEmpty) {
      // Still attached to the scroll views that this build replaces.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final scroll in replaced.values) {
          scroll.dispose();
        }
      });
    }
    _tabScroll = tabScroll;
    _scrolls = {
      for (final kind in ListsGalleryKind.values)
        kind: _GalleryScrollController(
          tab: tabScroll,
          isChosen: kind == widget.selected,
        ),
    };
  }

  /// Shows both galleries on the way, and one at rest.
  void _onStatusChanged(AnimationStatus _) => setState(() {});

  @override
  void didUpdateWidget(ListsGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected == oldWidget.selected) return;
    _scrolls[oldWidget.selected]!.isChosen = false;
    _scrolls[widget.selected]!.isChosen = true;
    final target = widget.selected.index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _page.value = target;
    } else {
      // The curve a tab page slides with.
      _page.animateTo(target, curve: Curves.ease);
    }

    // The destination may have been scrolled while a segment had keyboard
    // focus. Once the header has moved there, reveal it without moving the cards.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final header = _headerKey.currentContext;
      if (!mounted || header == null) return;
      FloatingHeaderSliver.reveal(header);
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    // Only the width matters. The height changes on every frame in which the
    // profile header scrolls, and must not rebuild the cards.
    final byColumns = <int, Widget>{};
    return ColoredBox(
      color: widget.ground,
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
            return byColumns[columns] ??= Stack(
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
                    child: _GalleryScope(
                      page: _page,
                      index: kind.index,
                      columns: columns,
                      ground: widget.ground,
                      physics: widget.physics,
                      isSelected: kind == selected,
                      header: kind == selected
                          ? _GalleryHeader(
                              key: _headerKey,
                              selected: selected,
                              onSelected: widget.onSelected,
                              onCreate: widget.onCreate,
                            )
                          : null,
                      scroll: _scrolls[kind]!,
                      child: switch (kind) {
                        ListsGalleryKind.people => widget.people,
                        ListsGalleryKind.videos => widget.videos,
                      },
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

/// Scrolls one gallery, as part of the scroll of the tab it is in only while
/// its kind is chosen.
///
/// The tab's controller moves everything attached to it: a tap on the iOS
/// status bar, or a drag in the profile's nested scroll view, would move the
/// gallery not on screen too.
class _GalleryScrollController extends ScrollController {
  _GalleryScrollController({required this.tab, required bool isChosen})
    : _isChosen = isChosen;

  final ScrollController? tab;

  bool get isChosen => _isChosen;
  bool _isChosen;
  set isChosen(bool value) {
    if (value == _isChosen) return;
    _isChosen = value;
    for (final position in positions) {
      value ? tab?.attach(position) : tab?.detach(position);
    }
  }

  // A nested scroll view takes only the positions it makes itself.
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => tab == null
      ? super.createScrollPosition(physics, context, oldPosition)
      : tab!.createScrollPosition(physics, context, oldPosition);

  @override
  void attach(ScrollPosition position) {
    super.attach(position);
    if (_isChosen) tab?.attach(position);
  }

  @override
  void detach(ScrollPosition position) {
    if (_isChosen) tab?.detach(position);
    super.detach(position);
  }
}

/// One gallery of the [ListsGallery]. The one not chosen is seen only while the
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

/// Tells one gallery of a [ListsGallery] where it is, how many columns fit,
/// its ground, physics and scroll controller, and what goes above its cards.
class _GalleryScope extends InheritedWidget {
  const _GalleryScope({
    required this.page,
    required this.index,
    required this.columns,
    required this.ground,
    required this.physics,
    required this.scroll,
    required this.isSelected,
    required this.header,
    required super.child,
  });

  /// The page on screen, as in [_ListsGalleryState._page].
  final Animation<double> page;

  /// The page this gallery is.
  final int index;

  /// The cards in a row. Measured here once: measured inside the scroll view it
  /// would rebuild every card on every frame of a scroll.
  final int columns;

  /// As in [ListsGallery.ground].
  final Color ground;

  /// As in [ListsGallery.physics].
  final ScrollPhysics physics;

  /// Scrolls this gallery.
  final ScrollController scroll;

  /// Whether this gallery's kind is the one chosen.
  final bool isSelected;

  /// The shared [_GalleryHeader], when this gallery is selected.
  final Widget? header;

  static _GalleryScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_GalleryScope>();
    if (scope == null) {
      throw FlutterError(
        '${context.widget.runtimeType} must be inside a ListsGallery, as '
        'part of its people or videos page.',
      );
    }
    return scope;
  }

  @override
  bool updateShouldNotify(_GalleryScope oldWidget) =>
      page != oldWidget.page ||
      index != oldWidget.index ||
      columns != oldWidget.columns ||
      ground != oldWidget.ground ||
      physics != oldWidget.physics ||
      scroll != oldWidget.scroll ||
      isSelected != oldWidget.isSelected ||
      header != oldWidget.header;
}

/// The part of a gallery under the switch, as wide as the tab, that slides a
/// page across when the kind changes.
class _SlidingCards extends StatelessWidget {
  const _SlidingCards({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final position = _GalleryScope.of(context);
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
      child: ExcludeFocus(excluding: !position.isSelected, child: child),
    );
  }
}

/// The scroll view of one kind of list: the switch on top, then the sliver
/// [sliverBuilder] makes for the number of columns that fit.
///
/// The switch scrolls away with the cards and comes back whole as soon as
/// the viewer scrolls up, wherever they are.
class ListsGalleryPage extends StatelessWidget {
  /// Creates the gallery of one kind, inside a [ListsGallery].
  const ListsGalleryPage({required this.sliverBuilder, super.key});

  /// Builds the cards, or what stands in for them.
  final Widget Function(BuildContext context, int columns) sliverBuilder;

  @override
  Widget build(BuildContext context) {
    final gallery = _GalleryScope.of(context);
    return CustomScrollView(
      // A new one starts over: it may not take the old one's position.
      key: ObjectKey(gallery.scroll),
      controller: gallery.scroll,
      physics: gallery.physics,
      slivers: [
        FloatingHeaderSliver(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : CollapsingToggle.transitionDuration,
          child: ColoredBox(
            color: gallery.ground,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                _galleryMargin,
                _galleryMargin,
                _galleryMargin - _createButtonOverhang,
                _switchGap,
              ),
              child:
                  gallery.header ??
                  const SizedBox(height: CollapsingToggle.height),
            ),
          ),
        ),
        const _GalleryRecoveryNotice(),
        sliverBuilder(context, gallery.columns),
      ],
    );
  }
}

/// Says why no video list can be created while the saved ones await repair.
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
  const _GalleryHeader({
    required this.selected,
    required this.onSelected,
    required this.onCreate,
    super.key,
  });

  final ListsGalleryKind selected;
  final ValueChanged<ListsGalleryKind> onSelected;
  final ValueChanged<ListsGalleryKind>? onCreate;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _KindSwitch(selected: selected, onSelected: onSelected),
          ),
        ),
        CreateListAction(
          onCreate: onCreate,
          builder: (context, startCreate) => DivineIconButton(
            icon: DivineIconName.plus,
            type: DivineIconButtonType.secondary,
            size: DivineIconButtonSize.small,
            semanticLabel: context.l10n.listCreateNewList,
            onPressed: startCreate,
          ),
        ),
      ],
    );
  }
}

/// Chooses which kind of list the gallery shows.
class _KindSwitch extends StatelessWidget {
  const _KindSwitch({required this.selected, required this.onSelected});

  final ListsGalleryKind selected;
  final ValueChanged<ListsGalleryKind> onSelected;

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
      selected: selected,
      onChanged: onSelected,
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
class ListsGalleryCards extends StatelessWidget {
  /// Creates the cards. [columns] is what [ListsGalleryPage] passes along.
  const ListsGalleryCards({
    required this.columns,
    required this.itemCount,
    required this.itemBuilder,
    super.key,
  });

  /// The cards in a row.
  final int columns;

  /// How many cards there are.
  final int itemCount;

  /// Builds the card at an index.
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

/// A sliver under the cards of a [ListsGalleryPage], centered and sliding with
/// them: what stands at the end of a grid that loads more.
class ListsGalleryFooter extends StatelessWidget {
  /// Creates the footer.
  const ListsGalleryFooter({required this.child, super.key});

  /// What the footer shows.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: _SlidingCards(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _galleryMargin,
            0,
            _galleryMargin,
            _galleryBottomMargin,
          ),
          child: Center(child: child),
        ),
      ),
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
class ListsGalleryLoading extends StatelessWidget {
  /// Creates the silhouettes.
  const ListsGalleryLoading({
    required this.card,
    required this.columns,
    super.key,
  });

  /// The silhouette of one card.
  final DivineListThumbnailSkeleton card;

  /// The cards in a row.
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

/// Message centered in the space under the switch, with a retry button when
/// [onRetry] is given.
class ListsGalleryMessage extends StatelessWidget {
  /// Creates the message.
  const ListsGalleryMessage({required this.text, this.onRetry, super.key});

  /// What the message says.
  final String text;

  /// Called by the retry button.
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
