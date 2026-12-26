// ABOUTME: Bottom sheet for sticker selection in the video editor: rows of
// ABOUTME: info, social and interactive stickers above a grid of stickers.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show StickerData;
import 'package:openvine/blocs/video_editor/sticker/video_editor_sticker_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_kind_row.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_kind_row.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// A bottom sheet that displays the info, social and interactive stickers
/// and a searchable grid of stickers.
///
/// Pops the selected [StickerData] when a sticker is tapped. A tapped info
/// or social sticker is first set up in a sheet over this one, and this one
/// pops with the [InfoStickerData] or [SocialStickerData] set up there, or
/// stays open when the creator backs out, so they can pick another.
class VideoEditorStickerSheet extends StatelessWidget {
  const VideoEditorStickerSheet({
    required this.setUpInfoSticker,
    required this.setUpSocialSticker,
    this.enableSearchBar = false,
    super.key,
    this.scrollController,
    this.soundCredit,
    this.challenge,
    this.reply,
    this.hasInteractiveCard = false,
    this.canAskQuestion = true,
    this.canPlanEvent = true,
  });

  final ScrollController? scrollController;
  final bool enableSearchBar;

  /// Sets up a new info sticker of the tapped kind, resolving to `null` when
  /// the creator backs out.
  final Future<InfoStickerData?> Function(InfoStickerKind kind)
  setUpInfoSticker;

  /// Sets up a new social or interactive sticker of the tapped kind,
  /// resolving to `null` when the creator backs out.
  final Future<SocialStickerData?> Function(SocialStickerKind kind)
  setUpSocialSticker;

  /// The credit for the video's sound, offered as a social sticker; `null`
  /// when its sound has no title to credit.
  final SocialStickerData? soundCredit;

  /// The sticker pointing to the challenge the video is recorded for,
  /// offered as a social sticker; `null` when it is recorded for none.
  final SocialStickerData? challenge;

  /// The sticker showing what the video replies to, offered as an
  /// interactive sticker; `null` when it replies to nothing.
  final SocialStickerData? reply;

  /// Whether the video has an interactive card already, a poll, quiz,
  /// slider, question, Add yours or replies, which leaves them all out of
  /// the interactive stickers: a video carries one.
  final bool hasInteractiveCard;

  /// Whether the account may ask a question, whose answers come as private
  /// messages; see [InteractiveStickerKindRow.canAskQuestion].
  final bool canAskQuestion;

  /// Whether the account may plan an event with an RSVP sticker; see
  /// [InteractiveStickerKindRow.canPlanEvent].
  final bool canPlanEvent;

  /// Pops this sheet with the sticker [setUp] resolves to, leaving it open
  /// when the creator backed out of setting it up.
  void _popWithSetUp(BuildContext context, Future<Object?> setUp) {
    runDetached(
      () async {
        final sticker = await setUp;
        if (sticker != null && context.mounted) context.pop(sticker);
      }(),
      'set up sticker',
      logName: 'VideoEditorStickerSheet',
      category: LogCategory.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.viewPaddingOf(context).bottom;

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: CustomScrollView(
        controller: scrollController,
        // Stickers are decoded from WebP when their cell is built, so cells
        // are built a screen ahead; with the default 250 px they pop in
        // while scrolling.
        scrollCacheExtent: const ScrollCacheExtent.viewport(1),
        slivers: [
          // Floating Search Bar Header
          if (enableSearchBar) const _SearchBar(),

          SliverToBoxAdapter(
            child: Padding(
              padding: const .fromLTRB(16, 16, 16, 12),
              child: Text(
                context.l10n.videoEditorInfoStickersTitle,
                style: VineTheme.titleSmallFont(
                  color: context.vineColors.onSurfaceMuted,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: InfoStickerKindRow(
              onSelected: (kind) =>
                  _popWithSetUp(context, setUpInfoSticker(kind)),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const .fromLTRB(16, 16, 16, 12),
              child: Text(
                context.l10n.videoEditorSocialStickersTitle,
                style: VineTheme.titleSmallFont(
                  color: context.vineColors.onSurfaceMuted,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SocialStickerKindRow(
              soundCredit: soundCredit,
              challenge: challenge,
              onSelected: (kind) =>
                  _popWithSetUp(context, setUpSocialSticker(kind)),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const .fromLTRB(16, 16, 16, 12),
              child: Text(
                context.l10n.videoEditorInteractiveStickersTitle,
                style: VineTheme.titleSmallFont(
                  color: context.vineColors.onSurfaceMuted,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: InteractiveStickerKindRow(
              reply: reply,
              hasInteractiveCard: hasInteractiveCard,
              canAskQuestion: canAskQuestion,
              canPlanEvent: canPlanEvent,
              onSelected: (kind) =>
                  _popWithSetUp(context, setUpSocialSticker(kind)),
            ),
          ),

          const SliverToBoxAdapter(child: DivineOriginalsStickerHeader()),
          // Grid with Sticker Icons
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
            sliver:
                BlocBuilder<VideoEditorStickerBloc, VideoEditorStickerState>(
                  builder: (context, state) {
                    return switch (state) {
                      VideoEditorStickerInitial() ||
                      VideoEditorStickerLoading() => const SliverToBoxAdapter(
                        child: Center(child: DivineCircularProgressIndicator()),
                      ),
                      VideoEditorStickerLoaded(:final stickers)
                          when stickers.isNotEmpty =>
                        _StickerGrid(stickers: stickers),
                      VideoEditorStickerLoaded(:final hasSearchQuery) =>
                        _EmptyState(
                          message: hasSearchQuery
                              ? context.l10n.videoEditorNoStickersFound
                              : context.l10n.videoEditorNoStickersAvailable,
                        ),
                      VideoEditorStickerError() => _EmptyState(
                        message: context.l10n.videoEditorFailedLoadStickers,
                      ),
                    };
                  },
                ),
          ),
        ],
      ),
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

/// A responsive grid displaying stickers with tap-to-select functionality.
class _StickerGrid extends StatelessWidget {
  const _StickerGrid({required this.stickers});

  /// The list of stickers to display in the grid.
  final List<StickerData> stickers;

  @override
  Widget build(BuildContext context) {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: stickerPickerCellExtent,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
      ),
      delegate: SliverChildBuilderDelegate((context, index) {
        final sticker = stickers[index];
        final cell = VideoEditorSticker(
          onTap: () => context.pop(sticker),
          sticker: sticker,
        );
        return sticker.animation == null
            ? cell
            : StickerMovesOnScreen(
                key: ValueKey(sticker.assetPath),
                child: cell,
              );
      }, childCount: stickers.length),
    );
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

/// Empty state widget shown when no stickers are available or found.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  /// The message to display (e.g., "No stickers found").
  final String message;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Text(
        message,
        style: VineTheme.bodyLargeFont(
          color: context.vineColors.onSurfaceMuted,
        ),
        textAlign: .center,
      ),
    );
  }
}

/// A floating search bar for filtering stickers by name or tags.
class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    _focusNode.requestFocus();
    _setQuery('');
  }

  void _setQuery(String value) {
    context.read<VideoEditorStickerBloc>().add(VideoEditorStickerSearch(value));
  }

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      floating: true,
      snap: true,
      automaticallyImplyLeading: false,
      backgroundColor: context.vineColors.surface,
      surfaceTintColor: VineTheme.transparent,
      toolbarHeight: 64,
      flexibleSpace: Padding(
        padding: const .symmetric(horizontal: 16, vertical: 8),
        child: TextField(
          controller: _searchController,
          focusNode: _focusNode,
          keyboardType: .text,
          textInputAction: .search,
          style: VineTheme.bodyLargeFont(color: context.vineColors.primaryText),
          onChanged: _setQuery,
          onSubmitted: (_) => _focusNode.unfocus(),
          decoration: InputDecoration(
            hintText: context.l10n.videoEditorStickerSearchHint,
            hintStyle: VineTheme.bodyLargeFont(
              color: context.vineColors.onSurfaceMuted,
            ),
            filled: true,
            fillColor: context.vineColors.surfaceContainer,
            border: OutlineInputBorder(
              borderRadius: .circular(20),
              borderSide: .none,
            ),
            contentPadding: const .symmetric(horizontal: 16, vertical: 12),
            prefixIcon: Padding(
              padding: const .only(left: 16, right: 12),
              child: DivineIcon(
                icon: .search,
                color: context.vineColors.onSurfaceMuted,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 24,
              minHeight: 24,
            ),
            suffixIcon:
                BlocSelector<
                  VideoEditorStickerBloc,
                  VideoEditorStickerState,
                  bool
                >(
                  selector: (state) =>
                      state is VideoEditorStickerLoaded && state.hasSearchQuery,
                  builder: (context, hasSearchQuery) {
                    return hasSearchQuery
                        ? IconButton(
                            tooltip:
                                context.l10n.userPickerClearSearchSemantics,
                            icon: DivineIcon(
                              icon: .x,
                              color: context.vineColors.onSurfaceMuted,
                            ),
                            onPressed: _clearSearch,
                          )
                        : const SizedBox.shrink();
                  },
                ),
          ),
        ),
      ),
    );
  }
}
