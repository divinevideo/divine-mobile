// ABOUTME: Bottom sheet for sticker selection in the video editor: panels of
// ABOUTME: info, social and interactive stickers above the stickers by category.

import 'dart:math';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show StickerCategory, StickerData;
import 'package:openvine/blocs/video_editor/picker_search/video_editor_picker_search_cubit.dart';
import 'package:openvine/blocs/video_editor/sticker/video_editor_sticker_bloc.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/reduced_motion_tab_controller_mixin.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/repositories/recent_stickers_repository.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/local_search.dart';
import 'package:openvine/widgets/search_clear_button.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/sticker_sample_panels.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/sticker_samples.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_tabs.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// A bottom sheet with a search, the info, social and interactive stickers on
/// panels, and the photographic stickers by category.
///
/// Pops the selected [StickerData] when a sticker is tapped. A tapped info
/// or social sticker is first set up in a sheet over this one, and this one
/// pops with the [InfoStickerData] or [SocialStickerData] set up there, or
/// stays open when the creator backs out, so they can pick another.
class VideoEditorStickerSheet extends StatelessWidget {
  const VideoEditorStickerSheet({
    required this.setUpInfoSticker,
    required this.setUpSocialSticker,
    this.scrollController,
    this.sampleOptions = const StickerSampleOptions(),
    super.key,
  });

  final ScrollController? scrollController;

  /// Which info, social and interactive stickers the video and the account
  /// can take.
  final StickerSampleOptions sampleOptions;

  /// Sets up a new info sticker of the tapped kind, resolving to `null` when
  /// the creator backs out.
  final Future<InfoStickerData?> Function(InfoStickerKind kind)
  setUpInfoSticker;

  /// Sets up a new social or interactive sticker of the tapped kind,
  /// resolving to `null` when the creator backs out.
  final Future<SocialStickerData?> Function(SocialStickerKind kind)
  setUpSocialSticker;

  /// Pops this sheet with the sticker of [kind] once it is set up, leaving it
  /// open when the creator backed out of that.
  void _setUp(BuildContext context, Enum kind) {
    runDetached(
      () async {
        final sticker = switch (kind) {
          final InfoStickerKind kind => await setUpInfoSticker(kind),
          final SocialStickerKind kind => await setUpSocialSticker(kind),
          _ => null,
        };
        if (sticker != null && context.mounted) context.pop(sticker);
      }(),
      'set up sticker',
      logName: 'VideoEditorStickerSheet',
      category: LogCategory.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    final samples = stickerSamplesOf(context, sampleOptions);
    return BlocProvider(
      create: (_) => VideoEditorPickerSearchCubit<Enum>()..openSearch(),
      child: Column(
        children: [
          _SearchRow(samples: samples),
          Expanded(
            child: Builder(
              builder: (context) {
                final isSearching = context.select(
                  (VideoEditorPickerSearchCubit<Enum> cubit) =>
                      cubit.state.showsResults,
                );
                return isSearching
                    ? _SearchResults(
                        scrollController: scrollController,
                        samples: samples,
                        onSampleSelected: (kind) => _setUp(context, kind),
                      )
                    : _Catalog(
                        scrollController: scrollController,
                        panels: StickerSamplePanels(
                          samples: samples,
                          onSelected: (kind) => _setUp(context, kind),
                        ),
                      );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Between the sheet's edges and what it holds.
const double _margin = 16;
const double _gridSpacing = 20;

/// Below the stickers of a category, much more than between its rows, so it is
/// clear where the next one starts.
const double _sectionGap = 48;

/// Stickers are decoded from WebP when their cell is built, so cells are built
/// a screen ahead; with the default 250 px they pop in while scrolling.
const _cacheExtent = ScrollCacheExtent.viewport(1);

double _bottomPaddingOf(BuildContext context) =>
    _margin +
    MediaQuery.viewInsetsOf(context).bottom +
    MediaQuery.viewPaddingOf(context).bottom;

/// The search field, and beside it the switch to the animated stickers when
/// there are some.
class _SearchRow extends StatefulWidget {
  const _SearchRow({required this.samples});

  /// What the search finds besides the photographic stickers.
  final Map<StickerSampleGroup, List<StickerSample>> samples;

  @override
  State<_SearchRow> createState() => _SearchRowState();
}

class _SearchRowState extends State<_SearchRow> {
  final _controller = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncEntries();
  }

  @override
  void didUpdateWidget(_SearchRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncEntries();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Hands the search the samples under their names in the current language.
  void _syncEntries() {
    context.read<VideoEditorPickerSearchCubit<Enum>>().updateEntries([
      for (final MapEntry(key: group, value: samples) in widget.samples.entries)
        for (final sample in samples)
          LocalSearchEntry(
            item: sample.kind,
            name: sample.label,
            keywords: [group.label(context.l10n)],
          ),
    ]);
  }

  void _search(String query) {
    context.read<VideoEditorPickerSearchCubit<Enum>>().search(query);
    context.read<VideoEditorStickerBloc>().add(VideoEditorStickerSearch(query));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .fromLTRB(_margin, 4, _margin, 0),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: DivineSearchBar(
              controller: _controller,
              hintText: context.l10n.videoEditorStickerSearchHint,
              onChanged: _search,
              suffixIcon: SearchClearButton(
                controller: _controller,
                onCleared: () => _search(''),
              ),
            ),
          ),
          const _AnimatedSwitch(),
        ],
      ),
    );
  }
}

class _AnimatedSwitch extends StatelessWidget {
  const _AnimatedSwitch();

  @override
  Widget build(BuildContext context) {
    final mode = context.select(
      (VideoEditorStickerBloc bloc) => switch (bloc.state) {
        VideoEditorStickerLoaded(offersAnimated: true, :final mode) => mode,
        _ => null,
      },
    );
    if (mode == null) return const SizedBox.shrink();

    final isAnimated = mode == VideoEditorStickerMode.animated;
    return DivineIconButton(
      icon: .animation,
      type: isAnimated ? .primary : .ghostSecondary,
      // Off, it matches the search field beside it.
      backgroundColor: isAnimated ? null : context.vineColors.surfaceContainer,
      foregroundColor: isAnimated ? null : context.vineColors.onSurfaceVariant,
      showShadow: false,
      tooltip: context.l10n.videoEditorStickersAnimated,
      semanticLabel: context.l10n.videoEditorStickersAnimated,
      semanticToggled: isAnimated,
      onPressed: () => context.read<VideoEditorStickerBloc>().add(
        VideoEditorStickerModeChanged(isAnimated ? .still : .animated),
      ),
    );
  }
}

/// The [panels], and below them the stickers used last and every category.
class _Catalog extends StatelessWidget {
  const _Catalog({required this.scrollController, required this.panels});

  final ScrollController? scrollController;
  final Widget panels;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<VideoEditorStickerBloc>().state;
    return _CatalogView(
      scrollController: scrollController,
      panels: panels,
      sections: switch (state) {
        VideoEditorStickerLoaded(:final recent, :final sections) => {
          if (recent.isNotEmpty) null: recent,
          ...sections,
        },
        _ => const {},
      },
      placeholder: switch (state) {
        VideoEditorStickerInitial() || VideoEditorStickerLoading() =>
          const Center(child: DivineCircularProgressIndicator()),
        VideoEditorStickerLoaded() => _Message(
          context.l10n.videoEditorNoStickersAvailable,
        ),
        VideoEditorStickerError() => _Message(
          context.l10n.videoEditorFailedLoadStickers,
        ),
      },
    );
  }
}

/// The stickers of [sections] under tabs that stay in view: a tap scrolls to
/// its section, and scrolling lights the tab of the section on top.
class _CatalogView extends StatefulWidget {
  const _CatalogView({
    required this.scrollController,
    required this.panels,
    required this.sections,
    required this.placeholder,
  });

  final ScrollController? scrollController;
  final Widget panels;

  /// The stickers of each category, in order; those used last are under
  /// `null`.
  final Map<StickerCategory?, List<StickerData>> sections;

  /// Shown when there are no [sections].
  final Widget placeholder;

  @override
  State<_CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<_CatalogView>
    with TickerProviderStateMixin, ReducedMotionTabControllerMixin {
  final Map<StickerCategory?, GlobalKey> _sectionKeys = {
    for (final category in [null, ...StickerCategory.values])
      category: GlobalKey(debugLabel: 'sticker section ${category?.name}'),
  };

  /// Whether scrolling picks the tab that is lit. A jump to a section stops it
  /// until the creator scrolls again: it passes other sections on its way, and
  /// one near the end cannot be brought to the top.
  bool _followScroll = true;

  List<StickerCategory?> get _categories => widget.sections.keys.toList();

  @override
  int get tabCount => widget.sections.length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncTabController();
  }

  @override
  void didUpdateWidget(_CatalogView oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncTabController();
  }

  /// How far down the section of [category] starts, once the tabs above it are
  /// taken off.
  double _offsetOf(StickerCategory? category) {
    final section = _sectionKeys[category]!.currentContext!.findRenderObject()!;
    return RenderAbstractViewport.of(section)
        .getOffsetToReveal(section, 0)
        .offset;
  }

  bool _onScroll(ScrollNotification notification) {
    // The tabs scroll sideways by themselves; only the list counts.
    if (notification.depth != 0) return false;
    if (notification is UserScrollNotification &&
        notification.direction != ScrollDirection.idle) {
      _followScroll = true;
    }
    if (_followScroll &&
        notification is ScrollUpdateNotification &&
        widget.sections.isNotEmpty) {
      final metrics = notification.metrics;
      final index = metrics.pixels >= metrics.maxScrollExtent
          ? tabCount - 1
          // Over the panels, above every section, the first tab stays lit.
          : max(
              0,
              _categories.lastIndexWhere(
                (category) => _offsetOf(category) <= metrics.pixels + 1,
              ),
            );
      if (index != tabController.index) tabController.animateTo(index);
    }
    return false;
  }

  void _scrollTo(int index) {
    _followScroll = false;
    final category = _categories[index];
    final position = Scrollable.of(
      _sectionKeys[category]!.currentContext!,
    ).position;
    final offset = _offsetOf(category).clamp(0.0, position.maxScrollExtent);
    if (context.reduceMotion) {
      position.jumpTo(offset);
      return;
    }
    runDetached(
      position.animateTo(
        offset,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      ),
      'scroll to a sticker category',
      logName: 'VideoEditorStickerSheet',
      category: LogCategory.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: CustomScrollView(
        controller: widget.scrollController,
        scrollCacheExtent: _cacheExtent,
        slivers: [
          SliverPadding(
            padding: const .only(bottom: _margin),
            sliver: SliverToBoxAdapter(child: widget.panels),
          ),
          if (widget.sections.isEmpty)
            SliverPadding(
              padding: const .all(_margin),
              sliver: SliverToBoxAdapter(child: widget.placeholder),
            )
          else
            PinnedHeaderSliver(
              child: ColoredBox(
                color: context.vineColors.surface,
                child: Padding(
                  padding: const .symmetric(vertical: 8),
                  child: VideoEditorCategoryTabs(
                    controller: tabController,
                    labels: [
                      for (final category in _categories) category.label(l10n),
                    ],
                    onTap: _scrollTo,
                  ),
                ),
              ),
            ),
          for (final MapEntry(key: category, value: stickers)
              in widget.sections.entries) ...[
            SliverToBoxAdapter(
              key: _sectionKeys[category],
              child: category == null
                  ? _RecentStickers(stickers: stickers)
                  : _SectionTitle(category.label(l10n)),
            ),
            if (category != null) _StickerGrid(stickers: stickers),
            const SliverPadding(padding: .only(bottom: _sectionGap)),
          ],
          SliverPadding(padding: .only(bottom: _bottomPaddingOf(context))),
        ],
      ),
    );
  }
}

extension on StickerCategory? {
  /// What the category is called, or "Recent" for the stickers used last.
  String label(AppLocalizations l10n) => switch (this) {
    null => l10n.videoEditorEffectCategoryRecent,
    StickerCategory.party => l10n.videoEditorStickerCategoryParty,
    StickerCategory.hands => l10n.videoEditorStickerCategoryHands,
    StickerCategory.animals => l10n.emojiCategoryAnimals,
    StickerCategory.food => l10n.emojiCategoryFood,
    StickerCategory.retro => l10n.videoEditorStickerCategoryRetro,
    StickerCategory.travel => l10n.videoEditorStickerCategoryTravel,
    StickerCategory.signs => l10n.videoEditorStickerCategorySigns,
    StickerCategory.everyday => l10n.videoEditorStickerCategoryEveryday,
  };
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .all(_margin),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: VineTheme.titleSmallFont(
            color: context.vineColors.primaryText,
          ),
        ),
      ),
    );
  }
}

/// The stickers used last, in one row.
class _RecentStickers extends StatelessWidget {
  const _RecentStickers({required this.stickers});

  final List<StickerData> stickers;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .fromLTRB(_margin, 8, _margin, 0),
      child: Row(
        spacing: _gridSpacing,
        children: [
          for (var i = 0; i < RecentStickersRepository.maxCount; i++)
            Flexible(
              child: SizedBox(
                width: stickerPickerCellExtent,
                child: i < stickers.length
                    ? AspectRatio(
                        aspectRatio: 1,
                        child: _StickerCell(sticker: stickers[i]),
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// What the search finds: info, social and interactive stickers first, then
/// the photographic ones.
class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.scrollController,
    required this.samples,
    required this.onSampleSelected,
  });

  final ScrollController? scrollController;
  final Map<StickerSampleGroup, List<StickerSample>> samples;
  final ValueChanged<Enum> onSampleSelected;

  @override
  Widget build(BuildContext context) {
    final kinds = context.select(
      (VideoEditorPickerSearchCubit<Enum> cubit) => cubit.state.results,
    );
    final byKind = {
      for (final sample in samples.values.expand((group) => group))
        sample.kind: sample,
    };
    final state = context.watch<VideoEditorStickerBloc>().state;
    final stickers = switch (state) {
      VideoEditorStickerLoaded(:final stickers) => stickers,
      _ => const <StickerData>[],
    };
    return CustomScrollView(
      controller: scrollController,
      scrollCacheExtent: _cacheExtent,
      slivers: [
        const SliverPadding(padding: .only(top: _margin)),
        if (kinds.isEmpty && stickers.isEmpty)
          SliverToBoxAdapter(
            child: _Message(context.l10n.videoEditorNoStickersFound),
          ),
        if (kinds.isNotEmpty)
          SliverPadding(
            padding: const .fromLTRB(_margin, 0, _margin, _margin),
            sliver: SliverToBoxAdapter(
              child: StickerSampleResults(
                samples: [for (final kind in kinds) ?byKind[kind]],
                onSelected: onSampleSelected,
              ),
            ),
          ),
        _StickerGrid(stickers: stickers),
        SliverPadding(padding: .only(bottom: _bottomPaddingOf(context))),
      ],
    );
  }
}

/// The title of the sticker grid, with the choice between the still and the
/// animated stickers beside it when there is one.
class DivineOriginalsStickerHeader extends StatelessWidget {
  const DivineOriginalsStickerHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.select(
      (VideoEditorStickerBloc bloc) => switch (bloc.state) {
        VideoEditorStickerLoaded(offersAnimated: true, :final mode) => mode,
        _ => null,
      },
    );
    final title = Text(
      context.l10n.videoEditorStickersDivineOriginals,
      style: VineTheme.titleSmallFont(color: context.vineColors.onSurfaceMuted),
    );
    if (mode == null) return Padding(padding: const .all(16), child: title);

    return Padding(
      padding: const .symmetric(horizontal: 16, vertical: 4),
      // Puts the choice below the title where they do not fit side by side.
      child: Wrap(
        alignment: .spaceBetween,
        crossAxisAlignment: .center,
        spacing: 12,
        children: [
          title,
          DivineSegmentedControl<VideoEditorStickerMode>(
            semanticLabel: context.l10n.videoEditorStickersModeSemanticLabel,
            size: .small,
            segments: [
              DivineSegment(
                value: .still,
                label: context.l10n.videoEditorStickersStill,
              ),
              DivineSegment(
                value: .animated,
                label: context.l10n.videoEditorStickersAnimated,
              ),
            ],
            selected: mode,
            onChanged: (mode) => context.read<VideoEditorStickerBloc>().add(
              VideoEditorStickerModeChanged(mode),
            ),
          ),
        ],
      ),
    );
  }
}

/// The [stickers] in rows, each to tap.
class _StickerGrid extends StatelessWidget {
  const _StickerGrid({required this.stickers});

  final List<StickerData> stickers;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const .symmetric(horizontal: _margin),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: stickerPickerCellExtent,
          mainAxisSpacing: _gridSpacing,
          crossAxisSpacing: _gridSpacing,
        ),
        itemCount: stickers.length,
        itemBuilder: (context, index) => _StickerCell(sticker: stickers[index]),
      ),
    );
  }
}

/// A sticker that closes the sheet with itself when tapped.
class _StickerCell extends StatelessWidget {
  const _StickerCell({required this.sticker});

  final StickerData sticker;

  @override
  Widget build(BuildContext context) {
    final cell = VideoEditorSticker(
      onTap: () => context.pop(sticker),
      sticker: sticker,
    );
    return sticker.animation == null
        ? cell
        : StickerMovesOnScreen(key: ValueKey(sticker.assetPath), child: cell);
  }
}

/// Holds the animated sticker in [child] still while it is scrolled out of
/// sight.
///
/// Cells are built a screen ahead, and decoding the frames of dozens
/// of stickers nobody sees keeps a processor core busy.
class StickerMovesOnScreen extends StatefulWidget {
  const StickerMovesOnScreen({required this.child, required super.key});

  final Widget child;

  @override
  State<StickerMovesOnScreen> createState() => _StickerMovesOnScreenState();
}

class _StickerMovesOnScreenState extends State<StickerMovesOnScreen> {
  /// Starts out hidden: the detector reports a cell built out of sight only
  /// once it is scrolled into view.
  bool _isOnScreen = false;

  /// The detector's own for this state: it remembers the last visibility per
  /// key, even of a cell that is gone, and would not report to one built again
  /// at the same place.
  final _detectorKey = UniqueKey();

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: _detectorKey,
      onVisibilityChanged: (info) {
        final isOnScreen = info.visibleFraction > 0;
        if (!mounted || isOnScreen == _isOnScreen) return;
        setState(() => _isOnScreen = isOnScreen);
      },
      child: TickerMode(enabled: _isOnScreen, child: widget.child),
    );
  }
}

/// Says that there are no stickers to show, or none found.
class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: VineTheme.bodyLargeFont(color: context.vineColors.onSurfaceMuted),
      textAlign: .center,
    );
  }
}
